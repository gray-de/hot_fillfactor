-- Запускать в SQL Shell, подключившись к базе fillfactor
-- Сначала выполнить подготовку из preparation.sql
-- Запускать на новой серии с пустой results
-- Создаются тестовые таблицы; перед каждым прогоном они очищаются и загружаются
\set ON_ERROR_STOP on
\set AUTOCOMMIT on

-- Таблицы создаются один раз для каждого сочетания fillfactor и режима
CALL hot_fillfactor.prepare_table('e1_ff60_whole', 60, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff60_batch', 60, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff70_whole', 70, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff70_batch', 70, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff80_whole', 80, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff80_batch', 80, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff90_whole', 90, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff90_batch', 90, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff100_whole', 100, 1, false);
CALL hot_fillfactor.prepare_table('e1_ff100_batch', 100, 1, false);

-- Пять повторов каждого варианта
\set table_name e1_ff60_whole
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

\set table_name e1_ff60_batch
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

\set table_name e1_ff70_whole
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

\set table_name e1_ff70_batch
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

\set table_name e1_ff80_whole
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

\set table_name e1_ff80_batch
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

\set table_name e1_ff90_whole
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

\set table_name e1_ff90_batch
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

\set table_name e1_ff100_whole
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

\set table_name e1_ff100_batch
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

-- Проверка результатов после серии и медианы.
SELECT 
    variant, 
    mode,
    count(*) AS repeats,
    percentile_cont(0.5) WITHIN GROUP (ORDER BY hot_percent) AS hot_percent_median,
    percentile_cont(0.5) WITHIN GROUP (ORDER BY time_all_ms) AS time_all_ms_median,
    min(time_all_ms) AS time_all_ms_min, 
    max(time_all_ms) AS time_all_ms_max,
    percentile_cont(0.5) WITHIN GROUP (ORDER BY cluster_wal_bytes) AS cluster_wal_bytes_median
FROM hot_fillfactor.results WHERE experiment='e1'
GROUP BY variant, mode ORDER BY variant;
