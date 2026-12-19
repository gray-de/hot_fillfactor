-- Подготовка. Выполняется один раз перед всеми прогонами
-- Создание схемы
CREATE SCHEMA hot_fillfactor;

-- Исходная таблица: один общий набор для всех вариантов и повторов.
CREATE TABLE hot_fillfactor.accounts_source_300k (
  account_id integer PRIMARY KEY, 
  customer_id integer NOT NULL,
  balance numeric(14,2) NOT NULL, 
  currency varchar(3) NOT NULL,
  account_type varchar(12) NOT NULL, 
  status varchar(12) NOT NULL, 
  created_at date NOT NULL
);


-- Генерация данных и заполнение таблицы с помощью ИИ
-- Задаём начальное число для генератора
SELECT setseed(0.42);

WITH random_values AS MATERIALIZED (
  SELECT 
    n AS account_id, 
    floor(random() * 90000)::integer AS customer_slot,
    random() AS balance_roll, 
    random() AS currency_roll,
    random() AS account_type_roll, 
    random() AS status_roll, 
    random() AS date_roll
FROM generate_series(1,300000) AS g(n)
)
INSERT INTO hot_fillfactor.accounts_source_300k
(
  account_id,
  customer_id,
  balance,
  currency,
  account_type,
  status,
  created_at
)
SELECT 
  account_id, 100000 + (customer_slot * 7919) % 900000,
  round((500 + power(balance_roll,3) * 500000)::numeric,2),
  CASE WHEN currency_roll < 0.80 THEN 'RUB' WHEN currency_roll < 0.95 THEN 'USD' ELSE 'EUR' END,
   CASE WHEN account_type_roll < 0.70 THEN 'current' ELSE 'savings' END,
  CASE WHEN status_roll < 0.95 THEN 'active' ELSE 'dormant' END,
  DATE '2025-12-01' - floor(date_roll * 3650)::integer
FROM random_values ORDER BY account_id;
SELECT count(*) AS source_rows, min(account_id), max(account_id)
FROM hot_fillfactor.accounts_source_300k;

-- Создание таблицы результатов - одна запись один прогон 
CREATE TABLE hot_fillfactor.results (
  experiment text, 
  variant text, 
  repetition integer, 
  cycle integer, 
  mode text, 
  table_name text,
  updates bigint, 
  hot_updates bigint, 
  hot_percent numeric, 
  dead_before bigint, 
  dead_after bigint,
  heap_before_mb numeric, 
  heap_after_mb numeric, 
  index_before_mb numeric, 
  index_after_mb numeric,
  total_before_mb numeric, 
  total_after_mb numeric, 
  update_ms numeric, 
  time_all_ms numeric,
  update_wal_bytes bigint, 
  update_fpi bigint, 
  cluster_wal_bytes numeric,
  av_before bigint, 
  av_after bigint, 
  last_av_before timestamptz, 
  last_av_after timestamptz,
  captured_at timestamptz
);

-- Процедура для создания таблицы конкретного опыта в эксперименте
CREATE PROCEDURE hot_fillfactor.prepare_table(table_name text, ff integer, index_count integer, av boolean)
LANGUAGE plpgsql AS $$
BEGIN
 EXECUTE format('CREATE TABLE hot_fillfactor.%I (account_id integer PRIMARY KEY, customer_id integer NOT NULL, balance numeric(14,2) NOT NULL, currency varchar(3) NOT NULL, account_type varchar(12) NOT NULL, status varchar(12) NOT NULL, created_at date NOT NULL) WITH (fillfactor=%s, autovacuum_enabled=%s)', table_name, ff, av);
 IF index_count=2 THEN EXECUTE format('CREATE INDEX ON hot_fillfactor.%I (balance)',table_name); END IF;
 IF index_count=4 THEN
  EXECUTE format('CREATE INDEX ON hot_fillfactor.%I (customer_id)',table_name);
  EXECUTE format('CREATE INDEX ON hot_fillfactor.%I (currency)',table_name);
  EXECUTE format('CREATE INDEX ON hot_fillfactor.%I (status)',table_name);
 END IF;
 IF av THEN EXECUTE format('ALTER TABLE hot_fillfactor.%I SET (autovacuum_vacuum_threshold=50, autovacuum_vacuum_scale_factor=0.01)',table_name); END IF;
 EXECUTE format('INSERT INTO hot_fillfactor.%I SELECT * FROM hot_fillfactor.accounts_source_300k ORDER BY account_id', table_name);
END $$;

-- Временные таблицы создаются в текущем подключении SQL Shell.
-- Создание временных таблиц для замеров до и после нагрузки
CREATE TEMP TABLE IF NOT EXISTS lab_before (
  table_id oid, 
  upd bigint, 
  hot bigint, 
  dead bigint, 
  av bigint, 
  last_av timestamptz,
  heap bigint, 
  indexes bigint, 
  total bigint
);
CREATE TEMP TABLE IF NOT EXISTS lab_measure (
  mode text, 
  time_all_ms numeric, 
  update_ms numeric, 
  update_wal bigint, 
  fpi bigint,
  wal_start pg_lsn, 
  wal_end pg_lsn, 
  finished timestamptz
);


-- Запуск нагрузки в зависимости от режима
-- whole - один большой UPDATE на 300000 строк
-- batch - много маленьких обновлений по 1000 строк, всего таких обновлений 300, в сумме также 300000
CREATE PROCEDURE hot_fillfactor.run_work(table_name text, update_mode text)
LANGUAGE plpgsql AS $$
DECLARE i integer; p json; t0 timestamptz; t1 timestamptz; l0 pg_lsn; l1 pg_lsn;
BEGIN
  TRUNCATE pg_temp.lab_measure;
  l0 := pg_current_wal_insert_lsn(); t0 := clock_timestamp();
  IF update_mode='whole' THEN
    EXECUTE format('EXPLAIN (ANALYZE, BUFFERS, WAL, TIMING OFF, FORMAT JSON) UPDATE hot_fillfactor.%I SET balance=balance+100.00',table_name) INTO p;
  ELSE
    FOR i IN 0..299 LOOP
      EXECUTE format('UPDATE hot_fillfactor.%I SET balance=balance+100.00 WHERE account_id BETWEEN $1 AND $2',table_name)
        USING i*1000+1, (i+1)*1000;
      COMMIT;
    END LOOP;
  END IF;
  t1 := clock_timestamp(); l1 := pg_current_wal_insert_lsn();
  INSERT INTO pg_temp.lab_measure VALUES(update_mode,extract(epoch FROM t1-t0)*1000,
    (p->0->>'Execution Time')::numeric,(p->0->'Plan'->>'WAL Bytes')::bigint,
    CASE WHEN update_mode='whole' THEN coalesce((p->0->'Plan'->>'WAL FPI')::bigint,0) END,l0,l1,t1);
END $$;

-- Сохранение результатов
CREATE PROCEDURE hot_fillfactor.save_result(exp text,variant text,rep integer,cyc integer,n text)
LANGUAGE plpgsql AS $$
DECLARE s record; b record; m record; id oid;
BEGIN
  id:=format('hot_fillfactor.%I',n)::regclass;
  PERFORM pg_stat_clear_snapshot(); SELECT * INTO b FROM pg_temp.lab_before;
  SELECT * INTO m FROM pg_temp.lab_measure;
  SELECT * INTO s FROM pg_stat_user_tables WHERE relid=id;
  IF b.table_id IS DISTINCT FROM id OR m.mode IS NULL THEN RAISE EXCEPTION 'Нет снимка или результата нагрузки для этой таблицы'; END IF;
  IF s.n_tup_upd-b.upd <> 300000 THEN RAISE EXCEPTION 'Учтено % обновлений вместо 300000. Подождите и повторите только CALL save_result.',s.n_tup_upd-b.upd; END IF;
  IF EXISTS(SELECT 1 FROM hot_fillfactor.results AS r WHERE r.experiment=exp AND r.variant=save_result.variant AND r.repetition=rep AND r.cycle=cyc) THEN RAISE EXCEPTION 'Такая запись уже сохранена'; END IF;
  INSERT INTO hot_fillfactor.results (
    experiment, variant, repetition, cycle, mode, table_name,
    updates, hot_updates, hot_percent, dead_before, dead_after,
    heap_before_mb, heap_after_mb, index_before_mb, index_after_mb,
    total_before_mb, total_after_mb, update_ms, time_all_ms,
    update_wal_bytes, update_fpi, cluster_wal_bytes,
    av_before, av_after, last_av_before, last_av_after, captured_at
  ) VALUES (exp,variant,rep,cyc,m.mode,n,
    s.n_tup_upd-b.upd,s.n_tup_hot_upd-b.hot,round(100.0*(s.n_tup_hot_upd-b.hot)/nullif(s.n_tup_upd-b.upd,0),2),b.dead,s.n_dead_tup,
    round(b.heap::numeric/1000000,3),round(pg_relation_size(id)::numeric/1000000,3),
    round(b.indexes::numeric/1000000,3),round(pg_indexes_size(id)::numeric/1000000,3),
    round(b.total::numeric/1000000,3),round(pg_total_relation_size(id)::numeric/1000000,3),
    m.update_ms,m.time_all_ms,m.update_wal,m.fpi,pg_wal_lsn_diff(m.wal_end,m.wal_start),
    b.av,s.autovacuum_count,b.last_av,s.last_autovacuum,clock_timestamp());
END $$;

-- Очистка текущей таблицы от данных и статистики, также заполнение тестовыми данными
CREATE PROCEDURE hot_fillfactor.reload_table(table_name text) LANGUAGE plpgsql AS $$
DECLARE id oid;
BEGIN
  id:=format('hot_fillfactor.%I',table_name)::regclass;
  EXECUTE format('TRUNCATE TABLE hot_fillfactor.%I',table_name);
  PERFORM pg_stat_reset_single_table_counters(id);
  EXECUTE format('INSERT INTO hot_fillfactor.%I SELECT * FROM hot_fillfactor.accounts_source_300k ORDER BY account_id',table_name);
END $$;

-- Снимки счётчиков и состояния до и после ожидания autovacuum
CREATE TABLE hot_fillfactor.av_wait (
  repetition integer, cycle integer, table_name text, moment text,
  observed_at timestamptz, dead_estimate bigint, autovacuum_count bigint,
  last_autovacuum timestamptz, cluster_wal_lsn pg_lsn
);

