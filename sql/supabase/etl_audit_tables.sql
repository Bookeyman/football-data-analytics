-- FDAP: data warning lifecycle + ETL audit tables
DO $$
DECLARE s text;
BEGIN
  FOREACH s IN ARRAY ARRAY['epl','rpl'] LOOP
    EXECUTE format('ALTER TABLE %I.data_warnings
      ADD COLUMN IF NOT EXISTS source text NOT NULL DEFAULT ''TRIGGER'',
      ADD COLUMN IF NOT EXISTS check_name text,
      ADD COLUMN IF NOT EXISTS severity text NOT NULL DEFAULT ''WARNING'',
      ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT ''ACTIVE'',
      ADD COLUMN IF NOT EXISTS fingerprint text,
      ADD COLUMN IF NOT EXISTS details jsonb,
      ADD COLUMN IF NOT EXISTS last_seen_at timestamptz NOT NULL DEFAULT now(),
      ADD COLUMN IF NOT EXISTS resolved_at timestamptz',s);
    EXECUTE format('CREATE UNIQUE INDEX IF NOT EXISTS %I ON %I.data_warnings(fingerprint) WHERE fingerprint IS NOT NULL',
      s || '_data_warnings_fingerprint_uidx',s);
    EXECUTE format('CREATE INDEX IF NOT EXISTS %I ON %I.data_warnings(status,severity,created_at DESC)',
      s || '_data_warnings_status_idx',s);
  END LOOP;
END $$;

CREATE TABLE IF NOT EXISTS epl.etl_runs (
  run_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  etl_name text NOT NULL DEFAULT 'direct_postgresql_etl',
  status text NOT NULL DEFAULT 'RUNNING' CHECK(status IN ('RUNNING','SUCCESS','PARTIAL','FAILED')),
  started_at timestamptz NOT NULL DEFAULT now(), finished_at timestamptz,
  matches_processed integer NOT NULL DEFAULT 0 CHECK(matches_processed>=0),
  summary jsonb NOT NULL DEFAULT '{}'::jsonb, error_message text,
  executed_by text NOT NULL DEFAULT current_user, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS epl.etl_run_details (
  detail_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  run_id bigint NOT NULL REFERENCES epl.etl_runs(run_id) ON DELETE CASCADE,
  step_name text NOT NULL,
  status text NOT NULL DEFAULT 'RUNNING' CHECK(status IN ('RUNNING','SUCCESS','PARTIAL','FAILED','SKIPPED')),
  started_at timestamptz NOT NULL DEFAULT now(), finished_at timestamptz,
  rows_read bigint NOT NULL DEFAULT 0 CHECK(rows_read>=0),
  rows_inserted bigint NOT NULL DEFAULT 0 CHECK(rows_inserted>=0),
  rows_updated bigint NOT NULL DEFAULT 0 CHECK(rows_updated>=0),
  rows_deleted bigint NOT NULL DEFAULT 0 CHECK(rows_deleted>=0),
  rows_replaced bigint NOT NULL DEFAULT 0 CHECK(rows_replaced>=0),
  rows_skipped bigint NOT NULL DEFAULT 0 CHECK(rows_skipped>=0),
  error_count integer NOT NULL DEFAULT 0 CHECK(error_count>=0),
  warning_count integer NOT NULL DEFAULT 0 CHECK(warning_count>=0),
  details jsonb NOT NULL DEFAULT '{}'::jsonb, error_message text
);
CREATE INDEX IF NOT EXISTS epl_etl_runs_started_at_idx ON epl.etl_runs(started_at DESC);
CREATE INDEX IF NOT EXISTS epl_etl_runs_status_idx ON epl.etl_runs(status,started_at DESC);
CREATE INDEX IF NOT EXISTS epl_etl_run_details_run_idx ON epl.etl_run_details(run_id,started_at);

CREATE TABLE IF NOT EXISTS rpl.etl_runs (
  run_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  etl_name text NOT NULL DEFAULT 'direct_postgresql_etl',
  status text NOT NULL DEFAULT 'RUNNING' CHECK(status IN ('RUNNING','SUCCESS','PARTIAL','FAILED')),
  started_at timestamptz NOT NULL DEFAULT now(), finished_at timestamptz,
  matches_processed integer NOT NULL DEFAULT 0 CHECK(matches_processed>=0),
  summary jsonb NOT NULL DEFAULT '{}'::jsonb, error_message text,
  executed_by text NOT NULL DEFAULT current_user, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS rpl.etl_run_details (
  detail_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  run_id bigint NOT NULL REFERENCES rpl.etl_runs(run_id) ON DELETE CASCADE,
  step_name text NOT NULL,
  status text NOT NULL DEFAULT 'RUNNING' CHECK(status IN ('RUNNING','SUCCESS','PARTIAL','FAILED','SKIPPED')),
  started_at timestamptz NOT NULL DEFAULT now(), finished_at timestamptz,
  rows_read bigint NOT NULL DEFAULT 0 CHECK(rows_read>=0),
  rows_inserted bigint NOT NULL DEFAULT 0 CHECK(rows_inserted>=0),
  rows_updated bigint NOT NULL DEFAULT 0 CHECK(rows_updated>=0),
  rows_deleted bigint NOT NULL DEFAULT 0 CHECK(rows_deleted>=0),
  rows_replaced bigint NOT NULL DEFAULT 0 CHECK(rows_replaced>=0),
  rows_skipped bigint NOT NULL DEFAULT 0 CHECK(rows_skipped>=0),
  error_count integer NOT NULL DEFAULT 0 CHECK(error_count>=0),
  warning_count integer NOT NULL DEFAULT 0 CHECK(warning_count>=0),
  details jsonb NOT NULL DEFAULT '{}'::jsonb, error_message text
);
CREATE INDEX IF NOT EXISTS rpl_etl_runs_started_at_idx ON rpl.etl_runs(started_at DESC);
CREATE INDEX IF NOT EXISTS rpl_etl_runs_status_idx ON rpl.etl_runs(status,started_at DESC);
CREATE INDEX IF NOT EXISTS rpl_etl_run_details_run_idx ON rpl.etl_run_details(run_id,started_at);

ALTER TABLE epl.etl_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE epl.etl_run_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE rpl.etl_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE rpl.etl_run_details ENABLE ROW LEVEL SECURITY;
