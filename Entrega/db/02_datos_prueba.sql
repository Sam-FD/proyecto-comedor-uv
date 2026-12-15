-- =============================================================================
-- 02_datos_prueba.sql
-- Carga reproducible de datos de prueba para el Comedor Universitario UV
-- Contraseña de todas las cuentas de prueba: uv2026 (hash BCrypt real)
-- =============================================================================

-- 1. Configuración operativa global
INSERT INTO configuracion_operacion (clave, valor, fecha_actualizacion)
VALUES ('recepcion_abierta', 'true', NOW())
ON CONFLICT (clave) DO NOTHING;

-- 2. Usuarios (1 personal administrativo y 6 estudiantes en distintos niveles)
INSERT INTO usuarios (
    credencial_institucional, nombre, correo, password_hash, rol,
    faltas_abandono, fecha_ultima_falta, nivel_restriccion, restriccion_hasta
) VALUES
    ('P10001', 'Rosa Ramirez Ortega', 'r.ramirez@uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'personal', 0, NULL, 'ninguna', NULL),

    ('S24010001', 'Laura Mendoza Cruz', 's24010001@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 0, NULL, 'ninguna', NULL),

    ('S24010002', 'Diego Navarro Perez', 's24010002@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 1, NOW() - INTERVAL '4 days', 'ninguna', NULL),

    ('S24010003', 'Valeria Soto Jimenez', 's24010003@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 2, NOW() - INTERVAL '65 days', 'ninguna', NULL),

    ('S24010004', 'Mateo Rios Castillo', 's24010004@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 3, NOW() - INTERVAL '1 day', 'sin_mostrador', NOW() + INTERVAL '20 days'),

    ('S24010005', 'Andrea Morales Luna', 's24010005@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 4, NOW() - INTERVAL '2 days', 'sin_pedidos_en_linea', NOW() + INTERVAL '25 days'),

    ('S24010006', 'Jorge Herrera Diaz', 's24010006@estudiantes.uv.mx',
     '$2a$10$NK/3vob7danbJEhha.ccMu3tjVYfr3i.3Yybs0nFADLK.zNoUTZS.',
     'estudiante', 0, NULL, 'ninguna', NULL);

-- 3. Platillos del menú permanente (regular) y comidas del día (hoy y jornadas previas)
INSERT INTO platillos (nombre, descripcion, precio, tipo_menu, turno, fecha_operativa, disponible) VALUES
    ('Chilaquiles verdes con pollo', 'Totopos banados en salsa verde, pollo deshebrado, crema y queso fresco', 48.00, 'regular', 'matutino', NULL, TRUE),
    ('Molletes gratinados (3 pzas)', 'Bolillo con frijoles refritos, queso manchego gratinado y pico de gallo', 38.00, 'regular', 'ambos', NULL, TRUE),
    ('Torta de milanesa de res', 'Telera con milanesa, frijoles, aguacate, jitomate y chile chipotle', 52.00, 'regular', 'ambos', NULL, TRUE),
    ('Tacos dorados de pollo (4 pzas)', 'Acompanados de lechuga, crema, queso y salsa verde', 45.00, 'regular', 'vespertino', NULL, TRUE),
    ('Ensalada con pechuga asada', 'Mezcla de lechugas, pepino, jitomate, croutones y aderezo ligero', 55.00, 'regular', 'ambos', NULL, TRUE),
    ('Agua fresca del dia (500 ml)', 'Vaso de 500 ml de jamaica, horchata o limon con chia', 15.00, 'regular', 'ambos', NULL, TRUE),
    ('Cafe americano de olla', 'Taza de cafe recien colado con un toque de canela', 18.00, 'regular', 'ambos', NULL, FALSE),

    ('Arroz con pollo y agua de jamaica', 'Plato fuerte del turno matutino con guarnicion de arroz y agua del dia', 30.00, 'comida_del_dia', 'matutino', CURRENT_DATE, TRUE),
    ('Guisado de res con frijoles y agua de horchata', 'Plato fuerte del turno vespertino con frijoles refritos y agua fresca', 30.00, 'comida_del_dia', 'vespertino', CURRENT_DATE, TRUE),
    ('Pechuga a la plancha con arroz', 'Comida del dia de la jornada anterior con ensalada fresca', 30.00, 'comida_del_dia', 'matutino', CURRENT_DATE - 1, FALSE),
    ('Picadillo con ensalada y agua', 'Comida del dia de hace dos jornadas con arroz rojo', 30.00, 'comida_del_dia', 'vespertino', CURRENT_DATE - 2, FALSE);

-- 4. Pedidos (10 órdenes en distintos estados, turnos, jornadas y modalidades de pago)
INSERT INTO pedidos (
    referencia, usuario_id, turno, fecha_operativa, total,
    modalidad_pago, estado_pago, estado_pedido,
    fecha_creacion, fecha_listo, fecha_limite_recoleccion, fecha_cierre
) VALUES
    -- Jornada actual (CURRENT_DATE)
    ('A001', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010001'),
     'matutino', CURRENT_DATE, 78.00, 'app_tarjeta', 'retenido', 'en_preparacion',
     NOW() - INTERVAL '12 minutes', NULL, NULL, NULL),

    ('A002', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010002'),
     'matutino', CURRENT_DATE, 67.00, 'mostrador', 'pendiente_mostrador', 'listo_para_recoger',
     NOW() - INTERVAL '10 minutes', NOW() - INTERVAL '1 minute', NOW() + INTERVAL '14 minutes', NULL),

    ('A003', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010004'),
     'matutino', CURRENT_DATE, 68.00, 'app_tarjeta', 'retenido', 'recibido',
     NOW() - INTERVAL '3 minutes', NULL, NULL, NULL),

    ('A004', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010006'),
     'matutino', CURRENT_DATE, 85.00, 'mostrador', 'cobrado', 'entregado',
     NOW() - INTERVAL '2 hours', NOW() - INTERVAL '110 minutes', NOW() - INTERVAL '95 minutes', NOW() - INTERVAL '105 minutes'),

    ('A005', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010003'),
     'matutino', CURRENT_DATE, 38.00, 'app_tarjeta', 'liberado', 'cancelado',
     NOW() - INTERVAL '3 hours', NULL, NULL, NOW() - INTERVAL '175 minutes'),

    -- Jornada de ayer (CURRENT_DATE - 1)
    ('A001', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010001'),
     'matutino', CURRENT_DATE - 1, 106.00, 'app_tarjeta', 'cobrado', 'entregado',
     (CURRENT_DATE - 1)::timestamp + TIME '10:15:00',
     (CURRENT_DATE - 1)::timestamp + TIME '10:24:00',
     (CURRENT_DATE - 1)::timestamp + TIME '10:39:00',
     (CURRENT_DATE - 1)::timestamp + TIME '10:29:00'),

    ('A002', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010006'),
     'vespertino', CURRENT_DATE - 1, 90.00, 'mostrador', 'cobrado', 'entregado',
     (CURRENT_DATE - 1)::timestamp + TIME '16:10:00',
     (CURRENT_DATE - 1)::timestamp + TIME '16:19:00',
     (CURRENT_DATE - 1)::timestamp + TIME '16:34:00',
     (CURRENT_DATE - 1)::timestamp + TIME '16:25:00'),

    ('A003', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010004'),
     'vespertino', CURRENT_DATE - 1, 52.00, 'mostrador', 'cancelado', 'no_reclamado',
     (CURRENT_DATE - 1)::timestamp + TIME '17:00:00',
     (CURRENT_DATE - 1)::timestamp + TIME '17:08:00',
     (CURRENT_DATE - 1)::timestamp + TIME '17:23:00',
     (CURRENT_DATE - 1)::timestamp + TIME '17:23:30'),

    -- Jornada de hace dos días (CURRENT_DATE - 2)
    ('A001', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010002'),
     'vespertino', CURRENT_DATE - 2, 75.00, 'app_tarjeta', 'cobrado', 'entregado',
     (CURRENT_DATE - 2)::timestamp + TIME '15:30:00',
     (CURRENT_DATE - 2)::timestamp + TIME '15:40:00',
     (CURRENT_DATE - 2)::timestamp + TIME '15:55:00',
     (CURRENT_DATE - 2)::timestamp + TIME '15:45:00'),

    ('A002', (SELECT id FROM usuarios WHERE credencial_institucional = 'S24010005'),
     'vespertino', CURRENT_DATE - 2, 55.00, 'app_tarjeta', 'liberado', 'no_reclamado',
     (CURRENT_DATE - 2)::timestamp + TIME '18:00:00',
     (CURRENT_DATE - 2)::timestamp + TIME '18:09:00',
     (CURRENT_DATE - 2)::timestamp + TIME '18:24:00',
     (CURRENT_DATE - 2)::timestamp + TIME '18:24:30');

-- 5. Detalle de pedidos (precios congelados al momento de la orden)
INSERT INTO detalle_pedidos (pedido_id, platillo_id, cantidad, precio_unitario, subtotal) VALUES
    -- Hoy A001 ($30 + $48 = $78)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Arroz con pollo y agua de jamaica' AND fecha_operativa = CURRENT_DATE),
     1, 30.00, 30.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Chilaquiles verdes con pollo'),
     1, 48.00, 48.00),

    -- Hoy A002 ($52 + $15 = $67)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A002'),
     (SELECT id FROM platillos WHERE nombre = 'Torta de milanesa de res'),
     1, 52.00, 52.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A002'),
     (SELECT id FROM platillos WHERE nombre = 'Agua fresca del dia (500 ml)'),
     1, 15.00, 15.00),

    -- Hoy A003 ($30 + $38 = $68)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A003'),
     (SELECT id FROM platillos WHERE nombre = 'Arroz con pollo y agua de jamaica' AND fecha_operativa = CURRENT_DATE),
     1, 30.00, 30.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A003'),
     (SELECT id FROM platillos WHERE nombre = 'Molletes gratinados (3 pzas)'),
     1, 38.00, 38.00),

    -- Hoy A004 ($55 + 2*$15 = $85)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A004'),
     (SELECT id FROM platillos WHERE nombre = 'Ensalada con pechuga asada'),
     1, 55.00, 55.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A004'),
     (SELECT id FROM platillos WHERE nombre = 'Agua fresca del dia (500 ml)'),
     2, 15.00, 30.00),

    -- Hoy A005 ($38)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE AND referencia = 'A005'),
     (SELECT id FROM platillos WHERE nombre = 'Molletes gratinados (3 pzas)'),
     1, 38.00, 38.00),

    -- Ayer A001 (2*$30 + $46 histórico = $106)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 1 AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Pechuga a la plancha con arroz' AND fecha_operativa = CURRENT_DATE - 1),
     2, 30.00, 60.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 1 AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Chilaquiles verdes con pollo'),
     1, 46.00, 46.00),

    -- Ayer A002 (2*$45 = $90)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 1 AND referencia = 'A002'),
     (SELECT id FROM platillos WHERE nombre = 'Tacos dorados de pollo (4 pzas)'),
     2, 45.00, 90.00),

    -- Ayer A003 ($52)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 1 AND referencia = 'A003'),
     (SELECT id FROM platillos WHERE nombre = 'Torta de milanesa de res'),
     1, 52.00, 52.00),

    -- Antier A001 ($30 + $45 = $75)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 2 AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Picadillo con ensalada y agua' AND fecha_operativa = CURRENT_DATE - 2),
     1, 30.00, 30.00),
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 2 AND referencia = 'A001'),
     (SELECT id FROM platillos WHERE nombre = 'Tacos dorados de pollo (4 pzas)'),
     1, 45.00, 45.00),

    -- Antier A002 ($55)
    ((SELECT id FROM pedidos WHERE fecha_operativa = CURRENT_DATE - 2 AND referencia = 'A002'),
     (SELECT id FROM platillos WHERE nombre = 'Ensalada con pechuga asada'),
     1, 55.00, 55.00);
