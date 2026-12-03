# bd_redEmprendedora

Script de la base de datos de Red Emprendedora (PostgreSQL).

- `red_emprendedora_db.sql`: arma la base completa desde cero. Crear la base, conectarse y correr desde `CREATE TABLE EVENTO` hasta el final.
- `migracion_etapa2.sql`: cambios de la etapa 2 (mapa de stands) para una base que ya existe. Se corre una sola vez.
- `carga_localidades_ba.sql`: carga todas las localidades de la provincia de Buenos Aires (fuente: Georef). Correr después de la migración; se puede correr más de una vez sin duplicar.