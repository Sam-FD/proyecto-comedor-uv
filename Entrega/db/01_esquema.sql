-- =============================================================================
-- 01_esquema.sql
-- Esquema relacional e integridad para el Comedor Universitario UV
-- Motor: PostgreSQL 17
-- =============================================================================

CREATE TABLE IF NOT EXISTS usuarios (
    id                       SERIAL PRIMARY KEY,
    credencial_institucional VARCHAR(30)  UNIQUE NOT NULL,
    nombre                   VARCHAR(100) NOT NULL,
    correo                   VARCHAR(100) UNIQUE NOT NULL,
    password_hash            VARCHAR(255) NOT NULL,
    rol                      VARCHAR(20)  NOT NULL,
    faltas_abandono          INT          NOT NULL DEFAULT 0,
    fecha_ultima_falta       TIMESTAMP,
    nivel_restriccion        VARCHAR(30)  NOT NULL DEFAULT 'ninguna',
    restriccion_hasta        TIMESTAMP,
    CONSTRAINT chk_usuarios_rol
        CHECK (rol IN ('estudiante', 'personal')),
    CONSTRAINT chk_usuarios_faltas
        CHECK (faltas_abandono >= 0),
    CONSTRAINT chk_usuarios_nivel_restriccion
        CHECK (nivel_restriccion IN ('ninguna', 'sin_mostrador', 'sin_pedidos_en_linea'))
);

CREATE TABLE IF NOT EXISTS platillos (
    id              SERIAL PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    descripcion     TEXT,
    precio          DECIMAL(8,2) NOT NULL,
    tipo_menu       VARCHAR(20)  NOT NULL,
    turno           VARCHAR(20)  NOT NULL,
    fecha_operativa DATE,
    disponible      BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_platillos_precio
        CHECK (precio > 0),
    CONSTRAINT chk_platillos_tipo_menu
        CHECK (tipo_menu IN ('comida_del_dia', 'regular')),
    CONSTRAINT chk_platillos_turno
        CHECK (turno IN ('matutino', 'vespertino', 'ambos')),
    CONSTRAINT chk_platillos_comida_dia_fecha
        CHECK (
            (tipo_menu = 'comida_del_dia' AND fecha_operativa IS NOT NULL)
            OR (tipo_menu = 'regular' AND fecha_operativa IS NULL)
        )
);

CREATE TABLE IF NOT EXISTS pedidos (
    id                       SERIAL PRIMARY KEY,
    referencia               VARCHAR(4)   NOT NULL,
    usuario_id               INT          NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
    turno                    VARCHAR(20)  NOT NULL,
    fecha_operativa          DATE         NOT NULL DEFAULT CURRENT_DATE,
    total                    DECIMAL(8,2) NOT NULL,
    modalidad_pago           VARCHAR(20)  NOT NULL,
    estado_pago              VARCHAR(20)  NOT NULL,
    estado_pedido            VARCHAR(20)  NOT NULL,
    fecha_creacion           TIMESTAMP    NOT NULL DEFAULT NOW(),
    fecha_listo              TIMESTAMP,
    fecha_limite_recoleccion TIMESTAMP,
    fecha_cierre             TIMESTAMP,
    CONSTRAINT uq_pedidos_fecha_referencia
        UNIQUE (fecha_operativa, referencia),
    CONSTRAINT chk_referencia_formato
        CHECK (referencia ~ '^[A-Z][0-9]{3}$'),
    CONSTRAINT chk_pedidos_turno
        CHECK (turno IN ('matutino', 'vespertino')),
    CONSTRAINT chk_pedidos_total
        CHECK (total >= 0),
    CONSTRAINT chk_pedidos_modalidad_pago
        CHECK (modalidad_pago IN ('app_tarjeta', 'mostrador')),
    CONSTRAINT chk_pedidos_estado_pago
        CHECK (estado_pago IN ('pendiente_mostrador', 'retenido', 'cobrado', 'liberado', 'cancelado')),
    CONSTRAINT chk_pedidos_estado_pedido
        CHECK (estado_pedido IN ('recibido', 'en_preparacion', 'listo_para_recoger', 'entregado', 'no_reclamado', 'cancelado'))
);

CREATE TABLE IF NOT EXISTS detalle_pedidos (
    id              SERIAL PRIMARY KEY,
    pedido_id       INT          NOT NULL REFERENCES pedidos(id)   ON DELETE CASCADE,
    platillo_id     INT          NOT NULL REFERENCES platillos(id) ON DELETE RESTRICT,
    cantidad        INT          NOT NULL DEFAULT 1,
    precio_unitario DECIMAL(8,2) NOT NULL,
    subtotal        DECIMAL(8,2) NOT NULL,
    CONSTRAINT chk_detalle_cantidad
        CHECK (cantidad > 0),
    CONSTRAINT chk_detalle_precio_unitario
        CHECK (precio_unitario > 0),
    CONSTRAINT chk_detalle_subtotal
        CHECK (subtotal >= 0)
);

CREATE TABLE IF NOT EXISTS configuracion_operacion (
    clave               VARCHAR(50)  PRIMARY KEY,
    valor               VARCHAR(100) NOT NULL,
    fecha_actualizacion TIMESTAMP    NOT NULL DEFAULT NOW()
);

-- Índices compuestos para acelerar consultas operativas frecuentes
CREATE INDEX IF NOT EXISTS idx_pedidos_usuario_estado ON pedidos (usuario_id, estado_pedido);
CREATE INDEX IF NOT EXISTS idx_pedidos_fecha_estado   ON pedidos (fecha_operativa, estado_pedido);
CREATE INDEX IF NOT EXISTS idx_platillos_tipo_fecha   ON platillos (tipo_menu, fecha_operativa);
