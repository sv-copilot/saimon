-- Document frequency for the coverage gate.
--
-- The gate weights matched query terms by how rare they are; a term in one chunk
-- says far more about a passage than a term in fifteen hundred. Counting is
-- cached here so each term is measured once rather than on every query.
--
-- The grants are guarded: a fresh database (CI) has no service roles, and an
-- unguarded GRANT aborts the whole migration there.

CREATE TABLE IF NOT EXISTS corpus_term_df (
    term text PRIMARY KEY,
    df integer NOT NULL,
    computed_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS corpus_term_df_df_idx ON corpus_term_df (df);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'search_mcp') THEN
        EXECUTE 'GRANT SELECT ON corpus_term_df TO search_mcp';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'explore_mcp') THEN
        EXECUTE 'GRANT SELECT ON corpus_term_df TO explore_mcp';
    END IF;
END
$$;
