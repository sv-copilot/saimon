-- Restore the write grants the search service's ingest path needs.
--
-- 2026-11-20-least-privilege.sql made search_mcp read-only on the premise that
-- no search code writes. That missed /tools/ingest_document, which is not in
-- the bot-facing MCP proxy: it inserts the document and its chunks, deletes
-- stale chunks and derived claims on re-ingest, writes part_of edges, registers
-- the fulltext content types, drives the document status lifecycle, caches
-- term document frequencies, and records an audit line. With the grant gone
-- every ingest 500s at the first lifecycle UPDATE ("permission denied for table
-- knowledge_graph_nodes").
--
-- The grants are table-scoped to what that path touches; the read-only services
-- (evaluate, domain, export) stay read-only. Guarded on the role existing so a
-- fresh database (CI) applies cleanly. Reversible in one REVOKE.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'search_mcp') THEN
        GRANT INSERT, UPDATE, DELETE ON knowledge_graph_nodes TO search_mcp;
        GRANT INSERT, DELETE ON knowledge_graph_edges TO search_mcp;
        GRANT INSERT ON content_type_registry TO search_mcp;
        GRANT INSERT ON audit_log TO search_mcp;
        GRANT INSERT, UPDATE ON corpus_term_df TO search_mcp;
        GRANT INSERT, UPDATE ON shadow_sources_cache TO search_mcp;
    END IF;
END
$$;
