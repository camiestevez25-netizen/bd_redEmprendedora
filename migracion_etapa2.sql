--======================================================================
-- Etapa 2: mejoras antes del final 
-- Cambios para la base que YA EXISTE (Railway, servicio Postgres-5ZI3).
-- Para armar una base nueva no hace falta: alcanza con red_emprendedora_db.sql.
-- Correr UNA sola vez en PgAdmin, después de mergear el backend nuevo
-- y justo antes de hacer el Sync fork (si se corre antes, el backend 
-- publicado hoy no puede crear ni editar ferias).
-- ====================================================================

-- 1) Control: tiene que devolver 0 filas.
-- Si devulve alguna, corregirla con un UPDATE (paso 2) antes de seguir.
-- Revisar también que los valores tengas sentido (por ejemplo, que '1.000' no signifique mil).
SELECT ID_EVENTO, NOMBRE, METROS_CUADRADOS
FROM EVENTO
WHERE METROS_CUADRADOS !~ '^[0-9]+(\.[0-9]+)?$';

-- 2) Solo si el control devolvió filas. ejemplo:
-- UPDATE EVENTO SET METROS_CUADRADOS = '120' WHERE ID_EVENTO = 1;

-- 3) Metros cuadrados: de texto a número
ALTER TABLE EVENTO
ALTER COLUMN METROS_CUADRADOS TYPE NUMERIC(10, 2) USING METROS_CUADRADOS::NUMERIC(10, 2);

-- 4) Columnas y tabla nuevas.
-- El backend también las crea solo al arrancar (ddl-auto=update);
-- con IF NOT EXISTS no pasa nada si ya están
ALTER TABLE EVENTO ADD COLUMN IF NOT EXISTS FILAS_MAPA INT;
ALTER TABLE EVENTO ADD COLUMN IF NOT EXISTS COLUMNAS_MAPA INT;
ALTER TABLE EVENTO ADD COLUMN IF NOT EXISTS PRECIO_STAND NUMERIC(10, 2);

ALTER TABLE STAND ADD COLUMN IF NOT EXISTS FILA INT;
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS COLUMNA INT;

CREATE TABLE IF NOT EXISTS CELDA_MAPA (
    ID_CELDA SERIAL PRIMARY KEY,
    ID_EVENTO INT NOT NULL,
    FILA INT NOT NULL,
    COLUMNA INT NOT NULL,
    TIPO VARCHAR(30) NOT NULL,
    CONSTRAINT FK_CELDA_EVENTO FOREIGN KEY (ID_EVENTO) REFERENCES EVENTO (ID_EVENTO),
    CONSTRAINT UQ_CELDA_POSICION UNIQUE (ID_EVENTO, FILA, COLUMNA)
);

-- 5) Tokens de "Olvidé mi contraseña" 
CREATE TABLE IF NOT EXISTS TOKEN_RECUPERACION (
    ID_TOKEN SERIAL PRIMARY KEY,
    TOKEN_HASH VARCHAR(64) NOT NULL UNIQUE,
    ID_USUARIO INT NOT NULL,
    FECHA_VENCIMIENTO TIMESTAMP NOT NULL,
    USADO BOOLEAN NOT NULL DEFAULT FALSE,
    FECHA_CREACION TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_TOKEN_USUARIO FOREIGN KEY (ID_USUARIO)
        REFERENCES USUARIO (ID_USUARIO) ON DELETE CASCADE
);

-- 6) Fotos de la feria (Lou): solo el link de Cloudinary y su código para borrarla
CREATE TABLE IF NOT EXISTS FOTO_EVENTO (
    ID_FOTO SERIAL PRIMARY KEY,
    URL VARCHAR(500) NOT NULL,
    ID_PUBLICO VARCHAR(255) NOT NULL,
    FECHA_SUBIDA TIMESTAMP NOT NULL DEFAULT NOW(),
    ID_EVENTO INT NOT NULL REFERENCES EVENTO (ID_EVENTO) ON DELETE CASCADE,
    ID_USUARIO INT NOT NULL REFERENCES USUARIO (ID_USUARIO)
);

-- 7) Localidades: partido (Lou)
--    La restricción da error si ya existe: en ese caso no pasa nada, ya estaba.
ALTER TABLE LOCALIDAD ADD COLUMN IF NOT EXISTS PARTIDO VARCHAR(50);
ALTER TABLE LOCALIDAD ADD CONSTRAINT UQ_LOCALIDAD_NOMBRE_PARTIDO
    UNIQUE (NOMBRE_LOCALIDAD, PARTIDO);

-- 8) Después de esta migración, correr carga_localidades_ba.sql


-- 9) Pago de stands con Mercado Pago (Cami)
--    Reserva pendiente 30 min, luego pagada
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS ESTADO_PAGO VARCHAR(25) NOT NULL DEFAULT 'SIN_PAGO'; -- SIN_PAGO | PENDIENTE | PAGADO | CANCELACION_SOLICITADA
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS RESERVADO_HASTA TIMESTAMPTZ;
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS ID_PREFERENCIA_MP VARCHAR(100);
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS ID_PAGO_MP VARCHAR(50);
ALTER TABLE STAND ADD COLUMN IF NOT EXISTS FECHA_PAGO TIMESTAMPTZ;

-- 10) Cupo por rubro (Cami): máximo de stands del mismo rubro por feria, editable por la organizadora
ALTER TABLE EVENTO ADD COLUMN IF NOT EXISTS CUPO_POR_RUBRO INTEGER NOT NULL DEFAULT 3;

-- 11) Las reservas hechas antes del pago se marcan como pagadas.
--     Solo las que siguen en SIN_PAGO: si se vuelve a correr, no toca las pendientes.
UPDATE STAND SET ESTADO_PAGO = 'PAGADO'
WHERE ESTADO_STAND = false AND ID_USUARIO IS NOT NULL AND ESTADO_PAGO = 'SIN_PAGO';

-- 12) Rubros (Canu): el backend solo acepta estos tipos de emprendimiento
-- 12a) Control: usuarias con un rubro que no está en la lista
SELECT ID_USUARIO, NOMBRE, TIPO_EMPRENDIMIENTO
FROM USUARIO
WHERE TIPO_EMPRENDIMIENTO IS NOT NULL
  AND TIPO_EMPRENDIMIENTO NOT IN ('Gastronomía', 'Indumentaria', 'Artesanías', 'Decoración',
                                  'Cosmética natural', 'Plantas', 'Accesorios', 'Otro');

-- 12b) Si el control devolvió filas: pasarlas a 'Otro' para que el cupo las cuente
UPDATE USUARIO SET TIPO_EMPRENDIMIENTO = 'Otro'
WHERE TIPO_EMPRENDIMIENTO IS NOT NULL
  AND TIPO_EMPRENDIMIENTO NOT IN ('Gastronomía', 'Indumentaria', 'Artesanías', 'Decoración',
                                  'Cosmética natural', 'Plantas', 'Accesorios', 'Otro');