-- =============================================================================
-- 05_procedimientos.sql
-- Procedimientos almacenados en PL/pgSQL para procesos del Comedor UV
-- =============================================================================

-- -----------------------------------------------------------------------------
-- P01: sp_cerrar_pedido_no_reclamado
-- Marca un pedido 'listo_para_recoger' como 'no_reclamado', libera o cancela su
-- estado de pago, suma la falta al estudiante y aplica restricciones escalonadas.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_cerrar_pedido_no_reclamado(
    IN p_pedido_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_pedido       pedidos%ROWTYPE;
    v_usuario      usuarios%ROWTYPE;
    v_nuevas_faltas INT;
    v_base_fecha   TIMESTAMP;
BEGIN
    SELECT *
      INTO v_pedido
      FROM pedidos
     WHERE id = p_pedido_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Pedido con id % no encontrado', p_pedido_id;
    END IF;

    IF v_pedido.estado_pedido <> 'listo_para_recoger' THEN
        RAISE EXCEPTION 'Solo se puede vencer un pedido en estado listo_para_recoger (estado actual: %)', v_pedido.estado_pedido;
    END IF;

    UPDATE pedidos
       SET estado_pedido = 'no_reclamado',
           fecha_cierre  = NOW(),
           estado_pago   = CASE
                               WHEN modalidad_pago = 'app_tarjeta' THEN 'liberado'
                               ELSE 'cancelado'
                           END
     WHERE id = p_pedido_id;

    SELECT *
      INTO v_usuario
      FROM usuarios
     WHERE id = v_pedido.usuario_id
       FOR UPDATE;

    -- Restablecimiento automático si la sanción previa ya venció
    IF v_usuario.nivel_restriccion <> 'ninguna'
       AND v_usuario.restriccion_hasta IS NOT NULL
       AND v_usuario.restriccion_hasta <= NOW() THEN
        v_usuario.nivel_restriccion := 'ninguna';
        v_usuario.restriccion_hasta := NULL;
        v_usuario.faltas_abandono   := 0;
        v_usuario.fecha_ultima_falta := NULL;
    END IF;

    -- Prescripción tras 60 días sin reincidencia (1 o 2 faltas previas)
    IF v_usuario.nivel_restriccion = 'ninguna'
       AND v_usuario.faltas_abandono > 0
       AND v_usuario.fecha_ultima_falta IS NOT NULL
       AND v_usuario.fecha_ultima_falta + INTERVAL '60 days' <= NOW() THEN
        v_usuario.faltas_abandono    := 0;
        v_usuario.fecha_ultima_falta := NULL;
    END IF;

    v_nuevas_faltas := v_usuario.faltas_abandono + 1;

    IF v_usuario.nivel_restriccion = 'ninguna' AND v_nuevas_faltas >= 3 THEN
        v_usuario.nivel_restriccion := 'sin_mostrador';
        v_usuario.restriccion_hasta := NOW() + INTERVAL '1 month';
    ELSIF v_usuario.nivel_restriccion = 'sin_mostrador' AND v_nuevas_faltas >= 4 THEN
        v_base_fecha := COALESCE(v_usuario.restriccion_hasta, NOW() + INTERVAL '1 month');
        v_usuario.nivel_restriccion := 'sin_pedidos_en_linea';
        v_usuario.restriccion_hasta := v_base_fecha + INTERVAL '15 days';
    END IF;

    UPDATE usuarios
       SET faltas_abandono    = v_nuevas_faltas,
           fecha_ultima_falta = NOW(),
           nivel_restriccion  = v_usuario.nivel_restriccion,
           restriccion_hasta  = v_usuario.restriccion_hasta
     WHERE id = v_usuario.id;
END;
$$;

-- -----------------------------------------------------------------------------
-- P02: sp_publicar_comida_del_dia
-- Desactiva cualquier comida del día vigente para la fecha y turno actuales
-- e inserta el nuevo registro sin borrado físico para preservar el histórico.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_publicar_comida_del_dia(
    IN p_nombre      VARCHAR(100),
    IN p_descripcion TEXT,
    IN p_turno       VARCHAR(20),
    IN p_precio      DECIMAL(8,2) DEFAULT 30.00
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_turno VARCHAR(20);
BEGIN
    v_turno := LOWER(TRIM(COALESCE(p_turno, '')));
    IF v_turno NOT IN ('matutino', 'vespertino') THEN
        RAISE EXCEPTION 'La comida del día solo puede publicarse en turno matutino o vespertino';
    END IF;

    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        RAISE EXCEPTION 'El nombre de la comida del día es obligatorio';
    END IF;

    UPDATE platillos
       SET disponible = FALSE
     WHERE tipo_menu       = 'comida_del_dia'
       AND fecha_operativa = CURRENT_DATE
       AND turno           = v_turno
       AND disponible      = TRUE;

    INSERT INTO platillos (
        nombre, descripcion, precio, tipo_menu, turno, fecha_operativa, disponible
    ) VALUES (
        TRIM(p_nombre),
        NULLIF(TRIM(COALESCE(p_descripcion, '')), ''),
        p_precio,
        'comida_del_dia',
        v_turno,
        CURRENT_DATE,
        TRUE
    );
END;
$$;
