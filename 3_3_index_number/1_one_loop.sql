-- Один прогон. Вызывается основным файлом через \ir
-- Переменные table_name, update_mode и repeat_number задаёт основной файл
\echo table_name: :table_name mode: :update_mode repeat: :repeat_number

CALL hot_fillfactor.reload_table(:'table_name');
CHECKPOINT;

SELECT pg_stat_clear_snapshot();
TRUNCATE pg_temp.lab_before;
INSERT INTO pg_temp.lab_before
SELECT 
    s.relid, 
    s.n_tup_upd, 
    s.n_tup_hot_upd, 
    s.n_dead_tup,
    s.autovacuum_count, 
    s.last_autovacuum,
    pg_relation_size(s.relid), 
    pg_indexes_size(s.relid),
    pg_total_relation_size(s.relid)
FROM pg_stat_user_tables s
WHERE s.relid = ('hot_fillfactor.' || :'table_name')::regclass;

CALL hot_fillfactor.run_work(:'table_name', :'update_mode');
SELECT pg_sleep(2);
CALL hot_fillfactor.save_result('e3', :'table_name', :repeat_number, 1, :'table_name');
