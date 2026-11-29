-- Least privilege for the service roles.
--
-- Every MCP service held SELECT/INSERT/UPDATE/DELETE on every table, and most
-- held CREATE on the schema. A read-only service compromised through a query
-- parameter could therefore delete the corpus, and any of them could add tables.
--
-- The policy follows what each service's code actually does:
--   search, evaluate, domain, export   read only
--   explore                            inserts knowledge_graph_edges
--   crew                               inserts observations
--   verify, generate, api              unchanged; their code writes
--
-- Every statement is guarded on the role existing: a fresh database (CI) has no
-- service roles, and an unguarded REVOKE aborts the migration there.
-- Reversible — each REVOKE can be granted back.

DO $$
DECLARE
    role_name text;
    read_only text[] := ARRAY['search_mcp', 'evaluate_mcp', 'domain_mcp', 'export_mcp'];
    insert_only text[] := ARRAY['explore_mcp', 'crew_mcp'];
BEGIN
    FOREACH role_name IN ARRAY read_only LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = role_name) THEN
            EXECUTE format(
                'REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM %I',
                role_name
            );
            EXECUTE format('REVOKE CREATE ON SCHEMA public FROM %I', role_name);
            EXECUTE format(
                'ALTER DEFAULT PRIVILEGES IN SCHEMA public '
                'REVOKE INSERT, UPDATE, DELETE ON TABLES FROM %I',
                role_name
            );
        END IF;
    END LOOP;

    FOREACH role_name IN ARRAY insert_only LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = role_name) THEN
            EXECUTE format(
                'REVOKE UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM %I',
                role_name
            );
            EXECUTE format('REVOKE CREATE ON SCHEMA public FROM %I', role_name);
            EXECUTE format(
                'ALTER DEFAULT PRIVILEGES IN SCHEMA public '
                'REVOKE UPDATE, DELETE ON TABLES FROM %I',
                role_name
            );
        END IF;
    END LOOP;

    -- The two insert-only services keep exactly their one write.
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'explore_mcp') THEN
        EXECUTE 'GRANT INSERT ON knowledge_graph_edges TO explore_mcp';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'crew_mcp') THEN
        EXECUTE 'GRANT INSERT ON observations TO crew_mcp';
    END IF;

    -- The search service reads corpus statistics through this table.
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'search_mcp')
       AND to_regclass('public.corpus_term_df') IS NOT NULL THEN
        EXECUTE 'GRANT SELECT ON corpus_term_df TO search_mcp';
    END IF;
END
$$;
