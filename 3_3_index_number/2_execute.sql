-- Запускать в SQL Shell, подключившись к базе fillfactor
-- Сначала выполнить подготовку из preparation.sql
-- Запускать на новой серии с пустой results
-- Создаются тестовые таблицы; перед каждым прогоном они очищаются и загружаются
\set ON_ERROR_STOP on
\set AUTOCOMMIT on

-- Создать таблицы один раз
CALL hot_fillfactor.prepare_table('e3_ff60_idx1_whole', 60, 1, false);
CALL hot_fillfactor.prepare_table('e3_ff60_idx1_batch', 60, 1, false);
CALL hot_fillfactor.prepare_table('e3_ff60_idx4_whole', 60, 4, false);
CALL hot_fillfactor.prepare_table('e3_ff60_idx4_batch', 60, 4, false);
CALL hot_fillfactor.prepare_table('e3_ff100_idx1_whole', 100, 1, false);
CALL hot_fillfactor.prepare_table('e3_ff100_idx1_batch', 100, 1, false);
CALL hot_fillfactor.prepare_table('e3_ff100_idx4_whole', 100, 4, false);
CALL hot_fillfactor.prepare_table('e3_ff100_idx4_batch', 100, 4, false);

\set table_name e3_ff60_idx1_whole
\set update_mode whole
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff60_idx1_batch
\set update_mode batch
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff60_idx4_whole
\set update_mode whole
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff60_idx4_batch
\set update_mode batch
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff100_idx1_whole
\set update_mode whole
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff100_idx1_batch
\set update_mode batch
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff100_idx4_whole
\set update_mode whole
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

\set table_name e3_ff100_idx4_batch
\set update_mode batch
\set repeat_number 1
\ir 1_one_loop.sql
\set repeat_number 2
\ir 1_one_loop.sql
\set repeat_number 3
\ir 1_one_loop.sql
\set repeat_number 4
\ir 1_one_loop.sql
\set repeat_number 5
\ir 1_one_loop.sql

SELECT 
    variant, 
    mode, 
    cycle, 
    count(*) AS repeats, 
    percentile_cont(0.5) WITHIN GROUP (ORDER BY hot_percent) AS hot_percent_median, 
    percentile_cont(0.5) WITHIN GROUP (ORDER BY time_all_ms) AS time_all_ms_median, 
    min(time_all_ms) AS time_min, 
    max(time_all_ms) AS time_max, 
    percentile_cont(0.5) WITHIN GROUP (ORDER BY cluster_wal_bytes) AS cluster_wal_bytes_median 
FROM hot_fillfactor.results 
WHERE experiment='e3' 
GROUP BY variant, mode, cycle 
ORDER BY variant, cycle;
