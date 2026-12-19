-- Запуск из SQL Shell (psql), база fillfactor.
-- Сначала выполните общую подготовку из preparation.sql.
\set ON_ERROR_STOP on
\set AUTOCOMMIT on
\! chcp 65001
\encoding UTF8

\ir 3_1_fillfactor/2_execute.sql
\ir 3_2_index_balance/2_execute.sql
\ir 3_3_index_number/2_execute.sql
\ir 3_4_autovacuum/2_execute.sql
