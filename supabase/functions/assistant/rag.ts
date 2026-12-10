import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

export interface PolicyRagHit {
  id: string;
  doc_path: string;
  section_title: string;
  content: string;
  similarity: number;
}

const EMBEDDING_MODEL = Deno.env.get('GEMINI_EMBEDDING_MODEL') || 'gemini-embedding-001';
const EMBEDDING_DIM = 768;

async function embedQuery(apiKey: string, query: string): Promise<number[] | null> {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(EMBEDDING_MODEL)}:embedContent?key=${encodeURIComponent(apiKey)}`;
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 8000);
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: `models/${EMBEDDING_MODEL}`,
        taskType: 'RETRIEVAL_QUERY',
        outputDimensionality: EMBEDDING_DIM,
        content: { parts: [{ text: query.slice(0, 500) }] },
      }),
      signal: controller.signal,
    });
    if (!res.ok) return null;
    const data = await res.json();
    const values = data?.embedding?.values;
    if (!Array.isArray(values) || values.length !== EMBEDDING_DIM) return null;
    return values;
  } catch {
    return null;
  } finally {
    clearTimeout(timeout);
  }
}

/**
 * Semantic search over `public.assistant_policy_chunks` via RLS-enforced
 * `match_assistant_policy_chunks` RPC. Returns [] gracefully if embedding key
 * is unset, migration is not yet applied, or no chunks exceed similarity threshold.
 */
export async function searchPolicyRag(params: {
  query: string;
  userClient: SupabaseClient;
  matchCount?: number;
}): Promise<PolicyRagHit[]> {
  const apiKey = Deno.env.get('GEMINI_API_KEY')?.trim();
  const trimmed = params.query.trim();
  if (!apiKey || !trimmed) return [];

  const vector = await embedQuery(apiKey, trimmed);
  if (!vector) return [];

  const { data, error } = await params.userClient.rpc('match_assistant_policy_chunks', {
    p_query_embedding: `[${vector.join(',')}]`,
    p_match_count: params.matchCount ?? 3,
    p_min_similarity: 0.68,
  });

  if (error || !Array.isArray(data)) {
    return [];
  }

  return data.map((row: Record<string, unknown>) => ({
    id: String(row.id ?? ''),
    doc_path: String(row.doc_path ?? ''),
    section_title: String(row.section_title ?? ''),
    content: String(row.content ?? ''),
    similarity: Number(row.similarity ?? 0),
  }));
}
