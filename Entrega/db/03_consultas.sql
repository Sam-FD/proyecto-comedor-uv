-- =============================================================================
-- 03_consultas.sql
-- Consultas SQL del proyecto Comedor Universitario UV
-- Incluye: 5 filtros WHERE (Q01-Q05), 2 funciones PostgreSQL (Q06-Q07),
--          3 JOIN (Q08-Q10) y 2 subconsultas (Q11-Q12)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Q01 | Recurso: WHERE (1/5)
-- Necesidad: Consultar el menú regular disponible para el turno matutino.
-- -----------------------------------------------------------------------------
SELECT id, nombre, precio, turno, disponible
FROM platillos
WHERE tipo_menu = 'regular'
  AND disponible = TRUE
  AND turno IN ('matutino', 'ambos')
ORDER BY precio ASC, nombre ASC;

-- -----------------------------------------------------------------------------
-- Q02 | Recurso: WHERE (2/5)
-- Necesidad: Identificar estudiantes con faltas acumuladas o restricción activa.
-- -----------------------------------------------------------------------------
SELECT credencial_institucional, nombre, faltas_abandono, nivel_restriccion, restriccion_hasta
FROM usuarios
WHERE rol = 'estudiante'
  AND (faltas_abandono > 0 OR nivel_restriccion <> 'ninguna')
ORDER BY faltas_abandono DESC, nombre ASC;

-- -----------------------------------------------------------------------------
-- Q03 | Recurso: WHERE (3/5)
-- Necesidad: Consultar órdenes entregadas y cobradas con tarjeta en los últimos 7 días.
-- -----------------------------------------------------------------------------
SELECT id, fecha_operativa, referencia, turno, total, estado_pago, fecha_cierre
FROM pedidos
WHERE estado_pedido = 'entregado'
  AND modalidad_pago = 'app_tarjeta'
  AND fecha_operativa >= CURRENT_DATE - INTERVAL '7 days'
ORDER BY fecha_operativa DESC, id DESC;

-- -----------------------------------------------------------------------------
-- Q04 | Recurso: WHERE (4/5)
-- Necesidad: Listar pedidos activos de la cola operativa ordenados por llegada.
-- -----------------------------------------------------------------------------
SELECT id, referencia, turno, total, modalidad_pago, estado_pedido, fecha_creacion, fecha_limite_recoleccion
FROM pedidos
WHERE estado_pedido IN ('recibido', 'en_preparacion', 'listo_para_recoger')
ORDER BY fecha_creacion ASC;

-- -----------------------------------------------------------------------------
-- Q05 | Recurso: WHERE (5/5)
-- Necesidad: Localizar una orden específica de la jornada actual por su referencia.
-- -----------------------------------------------------------------------------
SELECT id, referencia, usuario_id, turno, total, modalidad_pago, estado_pago, estado_pedido
FROM pedidos
WHERE fecha_operativa = CURRENT_DATE
  AND referencia = 'A001';

-- -----------------------------------------------------------------------------
-- Q06 | Recurso: Funciones incorporadas de PostgreSQL (1/2)
-- Necesidad: Normalizar identificadores y calcular días restantes de sanción.
-- Funciones: UPPER, LOWER, COALESCE, TO_CHAR, EXTRACT, GREATEST
-- -----------------------------------------------------------------------------
SELECT UPPER(credencial_institucional)                                    AS credencial,
       LOWER(correo)                                                      AS correo_normalizado,
       nivel_restriccion,
       COALESCE(TO_CHAR(restriccion_hasta, 'DD/MM/YYYY HH24:MI'), 'Sin sanción') AS vigencia_texto,
       GREATEST(0, COALESCE(EXTRACT(DAY FROM restriccion_hasta - NOW())::INT, 0)) AS dias_restantes
FROM usuarios
WHERE rol = 'estudiante'
ORDER BY credencial_institucional;

-- -----------------------------------------------------------------------------
-- Q07 | Recurso: Funciones incorporadas de PostgreSQL (2/2)
-- Necesidad: Obtener resumen diario de ingresos cobrados y ticket promedio por modalidad.
-- Funciones: TO_CHAR, COUNT, SUM, ROUND, AVG
-- -----------------------------------------------------------------------------
SELECT TO_CHAR(fecha_operativa, 'YYYY-MM-DD') AS jornada,
       modalidad_pago,
       COUNT(*)                               AS pedidos_cobrados,
       SUM(total)                             AS ingreso_total,
       ROUND(AVG(total), 2)                   AS ticket_promedio
FROM pedidos
WHERE estado_pedido = 'entregado'
  AND estado_pago = 'cobrado'
GROUP BY fecha_operativa, modalidad_pago
ORDER BY fecha_operativa DESC, modalidad_pago ASC;

-- -----------------------------------------------------------------------------
-- Q08 | Recurso: JOIN (1/3)
-- Necesidad: Mostrar la cola activa de cocina con los datos del estudiante solicitante.
-- -----------------------------------------------------------------------------
SELECT p.referencia,
       u.credencial_institucional,
       u.nombre AS estudiante,
       p.turno,
       p.modalidad_pago,
       p.estado_pago,
       p.estado_pedido,
       p.total
FROM pedidos p
INNER JOIN usuarios u ON u.id = p.usuario_id
WHERE p.estado_pedido IN ('recibido', 'en_preparacion', 'listo_para_recoger')
ORDER BY p.fecha_creacion ASC;

-- -----------------------------------------------------------------------------
-- Q09 | Recurso: JOIN (2/3)
-- Necesidad: Desglosar el detalle de platillos vendidos en cada orden con su precio congelado.
-- -----------------------------------------------------------------------------
SELECT p.fecha_operativa,
       p.referencia,
       p.estado_pedido,
       pl.nombre         AS platillo,
       pl.tipo_menu,
       dp.cantidad,
       dp.precio_unitario AS precio_congelado,
       dp.subtotal
FROM pedidos p
INNER JOIN detalle_pedidos dp ON dp.pedido_id = p.id
INNER JOIN platillos pl       ON pl.id = dp.platillo_id
ORDER BY p.fecha_operativa DESC, p.referencia ASC, pl.nombre ASC;

-- -----------------------------------------------------------------------------
-- Q10 | Recurso: JOIN (3/3)
-- Necesidad: Ranking de demanda e ingreso por platillo (incluyendo platillos sin ventas).
-- -----------------------------------------------------------------------------
SELECT pl.id,
       pl.nombre,
       pl.tipo_menu,
       COALESCE(SUM(CASE WHEN p.estado_pedido = 'entregado' THEN dp.cantidad ELSE 0 END), 0) AS unidades_entregadas,
       COALESCE(SUM(CASE WHEN p.estado_pedido = 'entregado' THEN dp.subtotal ELSE 0 END), 0.00) AS ingreso_generado
FROM platillos pl
LEFT JOIN detalle_pedidos dp ON dp.platillo_id = pl.id
LEFT JOIN pedidos p          ON p.id = dp.pedido_id
GROUP BY pl.id, pl.nombre, pl.tipo_menu
ORDER BY ingreso_generado DESC, unidades_entregadas DESC, pl.nombre ASC;

-- -----------------------------------------------------------------------------
-- Q11 | Recurso: Subconsulta escalar (1/2)
-- Necesidad: Detectar órdenes entregadas cuyo monto supera el promedio histórico de entregas.
-- -----------------------------------------------------------------------------
SELECT p.fecha_operativa,
       p.referencia,
       u.nombre AS estudiante,
       p.total
FROM pedidos p
INNER JOIN usuarios u ON u.id = p.usuario_id
WHERE p.estado_pedido = 'entregado'
  AND p.total > (
      SELECT AVG(p2.total)
      FROM pedidos p2
      WHERE p2.estado_pedido = 'entregado'
  )
ORDER BY p.total DESC;

-- -----------------------------------------------------------------------------
-- Q12 | Recurso: Subconsulta correlacionada con NOT EXISTS (2/2)
-- Necesidad: Listar estudiantes habilitados que actualmente no tienen ningún pedido activo.
-- -----------------------------------------------------------------------------
SELECT u.id,
       u.credencial_institucional,
       u.nombre,
       u.nivel_restriccion
FROM usuarios u
WHERE u.rol = 'estudiante'
  AND u.nivel_restriccion <> 'sin_pedidos_en_linea'
  AND NOT EXISTS (
      SELECT 1
      FROM pedidos p
      WHERE p.usuario_id = u.id
        AND p.estado_pedido IN ('recibido', 'en_preparacion', 'listo_para_recoger')
  )
ORDER BY u.credencial_institucional;
