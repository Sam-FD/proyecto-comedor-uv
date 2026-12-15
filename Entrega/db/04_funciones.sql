-- =============================================================================
-- 04_funciones.sql
-- Funciones definidas por el usuario en PL/pgSQL para el Comedor Universitario UV
-- =============================================================================

-- -----------------------------------------------------------------------------
-- F01: fn_siguiente_referencia_diaria
-- Calcula la siguiente referencia diaria secuencial (A001..Z999) para una fecha.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_siguiente_referencia_diaria(
    p_fecha DATE DEFAULT CURRENT_DATE
)
RETURNS VARCHAR(4)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ultima VARCHAR(4);
    v_letra  CHAR(1);
    v_numero INT;
BEGIN
    SELECT referencia
      INTO v_ultima
      FROM pedidos
     WHERE fecha_operativa = p_fecha
     ORDER BY referencia DESC
     LIMIT 1;

    IF v_ultima IS NULL THEN
        RETURN 'A001';
    END IF;

    v_letra  := SUBSTRING(v_ultima FROM 1 FOR 1);
    v_numero := SUBSTRING(v_ultima FROM 2 FOR 3)::INT;

    IF v_numero < 999 THEN
        v_numero := v_numero + 1;
    ELSE
        IF v_letra = 'Z' THEN
            RAISE EXCEPTION 'Se alcanzó el límite diario de referencias para %', p_fecha;
        END IF;
        v_letra  := CHR(ASCII(v_letra) + 1);
        v_numero := 1;
    END IF;

    RETURN v_letra || LPAD(v_numero::TEXT, 3, '0');
END;
$$;

-- -----------------------------------------------------------------------------
-- F02: fn_total_gastado_estudiante
-- Calcula el monto acumulado cobrado en pedidos entregados de un estudiante.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_total_gastado_estudiante(
    p_usuario_id INT
)
RETURNS DECIMAL(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total DECIMAL(10,2);
BEGIN
    SELECT COALESCE(SUM(total), 0.00)
      INTO v_total
      FROM pedidos
     WHERE usuario_id = p_usuario_id
       AND estado_pedido = 'entregado'
       AND estado_pago = 'cobrado';

    RETURN v_total;
END;
$$;

-- -----------------------------------------------------------------------------
-- F03: fn_puede_ordenar_estudiante
-- Evalúa si un estudiante puede crear un pedido en la modalidad solicitada,
-- verificando recepción global, restricciones vigentes y pedido activo único.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_puede_ordenar_estudiante(
    p_usuario_id INT,
    p_modalidad  VARCHAR(20)
)
RETURNS TABLE (
    permitido BOOLEAN,
    motivo    TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_recepcion      VARCHAR(100);
    v_usuario        usuarios%ROWTYPE;
    v_tiene_activo   BOOLEAN;
    v_modalidad_norm VARCHAR(20);
BEGIN
    v_modalidad_norm := LOWER(TRIM(COALESCE(p_modalidad, '')));

    IF v_modalidad_norm NOT IN ('app_tarjeta', 'mostrador') THEN
        RETURN QUERY SELECT FALSE, 'Modalidad de pago no válida.';
        RETURN;
    END IF;

    SELECT valor
      INTO v_recepcion
      FROM configuracion_operacion
     WHERE clave = 'recepcion_abierta';

    IF COALESCE(LOWER(v_recepcion), 'true') <> 'true' THEN
        RETURN QUERY SELECT FALSE, 'La recepción de pedidos en línea se encuentra pausada.';
        RETURN;
    END IF;

    SELECT *
      INTO v_usuario
      FROM usuarios
     WHERE id = p_usuario_id;

    IF NOT FOUND THEN
        RETURN QUERY SELECT FALSE, 'Usuario no encontrado.';
        RETURN;
    END IF;

    IF v_usuario.nivel_restriccion = 'sin_pedidos_en_linea'
       AND (v_usuario.restriccion_hasta IS NULL OR v_usuario.restriccion_hasta > NOW()) THEN
        RETURN QUERY SELECT FALSE,
            'Cuenta suspendida para pedidos en línea hasta ' ||
            TO_CHAR(v_usuario.restriccion_hasta, 'DD/MM/YYYY HH24:MI') || '.';
        RETURN;
    END IF;

    IF v_usuario.nivel_restriccion = 'sin_mostrador'
       AND v_modalidad_norm = 'mostrador'
       AND (v_usuario.restriccion_hasta IS NULL OR v_usuario.restriccion_hasta > NOW()) THEN
        RETURN QUERY SELECT FALSE,
            'Pago en mostrador restringido hasta ' ||
            TO_CHAR(v_usuario.restriccion_hasta, 'DD/MM/YYYY HH24:MI') ||
            '; solo se permite pago con tarjeta en app.';
        RETURN;
    END IF;

    SELECT EXISTS (
        SELECT 1
          FROM pedidos
         WHERE usuario_id = p_usuario_id
           AND estado_pedido IN ('recibido', 'en_preparacion', 'listo_para_recoger')
    ) INTO v_tiene_activo;

    IF v_tiene_activo THEN
        RETURN QUERY SELECT FALSE, 'El estudiante ya cuenta con un pedido activo en curso.';
        RETURN;
    END IF;

    RETURN QUERY SELECT TRUE, 'Habilitado para registrar el pedido.';
END;
$$;
