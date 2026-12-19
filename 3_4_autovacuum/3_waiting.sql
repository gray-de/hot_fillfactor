-- Снимки показывают факт очистки во время одинакового ожидания;
-- LSN относится ко всему кластеру
SELECT pg_stat_clear_snapshot();
INSERT INTO hot_fillfactor.av_wait 
SELECT 
    :repeat_number,
    :cycle_number,
    :'table_name',
    'до',
    clock_timestamp(),
    n_dead_tup,autovacuum_count,
    last_autovacuum,
    pg_current_wal_insert_lsn() 
FROM pg_stat_user_tables 
WHERE relid=('hot_fillfactor.'||:'table_name')::regclass;

SELECT pg_sleep(20);

SELECT pg_stat_clear_snapshot();
INSERT INTO hot_fillfactor.av_wait 
SELECT 
    :repeat_number,
    :cycle_number,
    :'table_name',
    'после',
    clock_timestamp(),
    n_dead_tup,autovacuum_count,
    last_autovacuum,
    pg_current_wal_insert_lsn() 
FROM pg_stat_user_tables 
WHERE relid=('hot_fillfactor.'||:'table_name')::regclass;
