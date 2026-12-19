-- Media.Slax PostgreSQL Security Hardening
-- Executa na inicialização do container (via docker-entrypoint-initdb.d)

-- Revoke public schema privileges from PUBLIC (prevent unauthorized object creation)
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON DATABASE mediaslax-db FROM PUBLIC;

-- Create dedicated read-only user for monitoring/backups (optional)
-- CREATE USER mediaslax_readonly WITH PASSWORD 'changeme';
-- GRANT CONNECT ON DATABASE mediaslax-db TO mediaslax_readonly;
-- GRANT USAGE ON SCHEMA public TO mediaslax_readonly;
-- GRANT SELECT ON ALL TABLES IN SCHEMA public TO mediaslax_readonly;
-- ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO mediaslax_readonly;

-- Ensure mediaslax_user has minimal required privileges
-- (already owner of database, but restrict further if needed)
-- REVOKE CREATE ON SCHEMA public FROM mediaslax_user;

-- Enable row-level security (RLS) - tables must be created by app first
-- ALTER TABLE IF EXISTS public.* ENABLE ROW LEVEL SECURITY;

-- Log all connections (requires postgresql.conf: log_connections = on)
-- This is informational - actual config in postgresql.conf

-- Set statement timeout to prevent runaway queries (default 0 = no limit)
-- ALTER DATABASE mediaslax-db SET statement_timeout = '30s';

-- Set idle transaction timeout
-- ALTER DATABASE mediaslax-db SET idle_in_transaction_session_timeout = '60s';

-- Audit: log all DDL statements
-- ALTER DATABASE mediaslax-db SET log_statement = 'ddl';
