-- Rationale for new table (Database Change Rules):
-- Policy document chunks and vector embeddings for RAG have an independent
-- lifecycle (re-indexed whenever docs/handoff policies change), independent
-- role-based read access (all / customer / driver), and vector similarity
-- indexing that cannot be reasonably stored in operational tables (orders,
-- drivers, support_tickets, or case_messages).

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA extensions;

CREATE TABLE IF NOT EXISTS public.assistant_policy_chunks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  doc_path text NOT NULL,
  section_title text NOT NULL,
  role_scope text NOT NULL CHECK (role_scope IN ('all', 'customer', 'driver')),
  content text NOT NULL CHECK (char_length(trim(content)) > 0),
  content_hash text NOT NULL,
  embedding extensions.vector(768) NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT assistant_policy_chunks_doc_section_unique UNIQUE (doc_path, section_title)
);

CREATE INDEX IF NOT EXISTS assistant_policy_chunks_role_idx
  ON public.assistant_policy_chunks (role_scope);

CREATE INDEX IF NOT EXISTS assistant_policy_chunks_embedding_hnsw_idx
  ON public.assistant_policy_chunks
  USING hnsw (embedding extensions.vector_cosine_ops);

ALTER TABLE public.assistant_policy_chunks ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.assistant_policy_chunks FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.assistant_policy_chunks TO authenticated;

DROP POLICY IF EXISTS "assistant_policy_chunks_select_by_role" ON public.assistant_policy_chunks;
CREATE POLICY "assistant_policy_chunks_select_by_role"
  ON public.assistant_policy_chunks
  FOR SELECT
  TO authenticated
  USING (
    role_scope = 'all'
    OR role_scope = (
      SELECT u.role::text
      FROM public.users u
      WHERE u.id = (SELECT auth.uid())
    )
  );

-- SECURITY INVOKER ensures caller RLS policy above is enforced automatically.
CREATE OR REPLACE FUNCTION public.match_assistant_policy_chunks(
  p_query_embedding extensions.vector(768),
  p_match_count integer DEFAULT 4,
  p_min_similarity double precision DEFAULT 0.35
)
RETURNS TABLE (
  id uuid,
  doc_path text,
  section_title text,
  content text,
  similarity double precision
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
  SELECT
    c.id,
    c.doc_path,
    c.section_title,
    c.content,
    1 - (c.embedding <=> p_query_embedding) AS similarity
  FROM public.assistant_policy_chunks c
  WHERE 1 - (c.embedding <=> p_query_embedding) >= p_min_similarity
  ORDER BY c.embedding <=> p_query_embedding
  LIMIT GREATEST(1, LEAST(COALESCE(p_match_count, 4), 8));
$$;

REVOKE ALL ON FUNCTION public.match_assistant_policy_chunks(extensions.vector, integer, double precision)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.match_assistant_policy_chunks(extensions.vector, integer, double precision)
  TO authenticated;
