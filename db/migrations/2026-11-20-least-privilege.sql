-- Least privilege for the service roles.
--
-- Every MCP service held SELECT/INSERT/UPDATE/DELETE on every table, and most
-- held CREATE on the schema. A read-only service compromised through a query
-- parameter could therefore delete the corpus, and any of them could add tables.
-- The grants below follow what each service's code actually does:
--
--   search    reads only                      (no INSERT/UPDATE/DELETE anywhere)
--   evaluate  reads only
--   explore   inserts edges, otherwise reads
--   crew      inserts observations, otherwise reads
--   verify    writes observations, verifications, evidence, ledger, and updates nodes
--   generate  inserts nodes/observations/seed requests
--   api       owns users, sessions, messages, documents, refresh tokens
--
-- Reversible: every REVOKE here can be granted back. Applied by
-- scripts/apply_migrations.sh, so a re-run is a no-op.

-- Read-only services.
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM search_mcp;
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM evaluate_mcp;
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM domain_mcp;
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM export_mcp;
REVOKE CREATE ON SCHEMA public FROM search_mcp;
REVOKE CREATE ON SCHEMA public FROM evaluate_mcp;
REVOKE CREATE ON SCHEMA public FROM generate_mcp;
REVOKE CREATE ON SCHEMA public FROM export_mcp;
REVOKE CREATE ON SCHEMA public FROM verify_mcp;
REVOKE CREATE ON SCHEMA public FROM explore_mcp;
REVOKE CREATE ON SCHEMA public FROM domain_mcp;
REVOKE CREATE ON SCHEMA public FROM crew_mcp;

-- Services that write one thing keep that one thing.
REVOKE UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM explore_mcp;
GRANT INSERT ON knowledge_graph_edges TO explore_mcp;

REVOKE UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM crew_mcp;
GRANT INSERT ON observations TO crew_mcp;

-- The search service reads corpus statistics through this table.
GRANT SELECT ON corpus_term_df TO search_mcp;

-- Future tables must not silently restore the old grants: db/init-roles.sh sets
-- ALTER DEFAULT PRIVILEGES for every role, so a new table would arrive with
-- DELETE for the read-only services.
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE INSERT, UPDATE, DELETE ON TABLES FROM search_mcp;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE INSERT, UPDATE, DELETE ON TABLES FROM evaluate_mcp;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE INSERT, UPDATE, DELETE ON TABLES FROM domain_mcp;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE INSERT, UPDATE, DELETE ON TABLES FROM export_mcp;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE UPDATE, DELETE ON TABLES FROM explore_mcp;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    REVOKE UPDATE, DELETE ON TABLES FROM crew_mcp;
