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