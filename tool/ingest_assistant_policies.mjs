#!/usr/bin/env node
/**
 * Chunk curated GiaoHang policy docs and upsert Gemini 768-dim embeddings into
 * Supabase `public.assistant_policy_chunks`.
 *
 * Usage:
 *   node tool/ingest_assistant_policies.mjs --dry-run
 *
 * Live ingestion (requires env vars, never commit keys):
 *   set SUPABASE_URL=https://<project>.supabase.co
 *   set SUPABASE_SERVICE_ROLE_KEY=<service-role-key>
 *   set GEMINI_API_KEY=<gemini-api-key>
 *   node tool/ingest_assistant_policies.mjs
 */

import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

// Explicitly allowlisted user-facing policy documents (excludes admin/internal ops docs).
export const POLICY_SOURCES = [
  { path: 'docs/handoff/platform_fee_collection.md', roleScope: 'all' },
  { path: 'docs/handoff/cargo_pricing.md', roleScope: 'all' },
  { path: 'docs/handoff/delivery_discount_campaigns.md', roleScope: 'customer' },
  { path: 'docs/handoff/customer_wallet_payment_pin.md', roleScope: 'customer' },
  { path: 'docs/handoff/business_workspace.md', roleScope: 'customer' },
  { path: 'docs/handoff/recreate_cancelled_order.md', roleScope: 'customer' },
  { path: 'docs/handoff/customer_order_feedback.md', roleScope: 'customer' },
  { path: 'docs/handoff/order_contact_workflow.md', roleScope: 'all' },
  { path: 'docs/handoff/return_disputes.md', roleScope: 'all' },
  { path: 'docs/handoff/review_moderation.md', roleScope: 'driver' },
  { path: 'docs/handoff/driver_incoming_offers.md', roleScope: 'driver' },
  { path: 'docs/handoff/driver_goods_recovery.md', roleScope: 'driver' },
  { path: 'docs/handoff/driver_return_direct_journey.md', roleScope: 'driver' },
  { path: 'docs/handoff/driver_recipient_hold.md', roleScope: 'driver' },
  { path: 'docs/handoff/weather_support.md', roleScope: 'driver' },
  { path: 'docs/handoff/data_retention_policy.md', roleScope: 'all' },
];

const MAX_CHUNK_CHARS = 900;
const EMBEDDING_MODEL = process.env.GEMINI_EMBEDDING_MODEL || 'gemini-embedding-001';
const EMBEDDING_DIM = 768;

/**
 * Strip fenced code blocks and collapse whitespace so embeddings focus on policy prose.
 */
export function cleanMarkdownProse(markdown) {
  return String(markdown ?? '')
    .replace(/```[\s\S]*?```/g, '')
    .replace(/\r\n/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

/**
 * Split a markdown document into heading-scoped chunks of <= MAX_CHUNK_CHARS.
 */
export function chunkMarkdownDocument(docPath, roleScope, rawMarkdown) {
  const cleaned = cleanMarkdownProse(rawMarkdown);
  if (!cleaned) return [];

  const lines = cleaned.split('\n');
  let docTitle = path.basename(docPath, '.md');
  let currentHeading = 'Tổng quan';
  let buffer = [];
  const rawSections = [];

  const flushSection = () => {
    const text = buffer.join('\n').trim();
    if (text.length >= 60) {
      rawSections.push({ heading: `${docTitle} — ${currentHeading}`, text });
    }
    buffer = [];
  };

  for (const line of lines) {
    const h1 = line.match(/^#\s+(.+)$/);
    if (h1) {
      flushSection();
      docTitle = h1[1].trim();
      currentHeading = 'Tổng quan';
      continue;
    }
    const h2 = line.match(/^#{2,3}\s+(.+)$/);
    if (h2) {
      flushSection();
      currentHeading = h2[1].trim();
      continue;
    }
    buffer.push(line);
  }
  flushSection();

  const chunks = [];
  for (const section of rawSections) {
    if (section.text.length <= MAX_CHUNK_CHARS) {
      chunks.push(makeChunk(docPath, section.heading, roleScope, section.text));
      continue;
    }
    const paragraphs = section.text.split(/\n\n+/);
    let part = '';
    let partIndex = 1;
    for (const para of paragraphs) {
      if ((part + '\n\n' + para).trim().length > MAX_CHUNK_CHARS && part.trim().length > 0) {
        chunks.push(
          makeChunk(docPath, `${section.heading} (${partIndex})`, roleScope, part.trim()),
        );
        part = para;
        partIndex++;
      } else {
        part = part ? `${part}\n\n${para}` : para;
      }
    }
    if (part.trim().length >= 40) {
      chunks.push(
        makeChunk(
          docPath,
          partIndex > 1 ? `${section.heading} (${partIndex})` : section.heading,
          roleScope,
          part.trim(),
        ),
      );
    }
  }
  return chunks;
}

function makeChunk(docPath, sectionTitle, roleScope, content) {
  const contentHash = createHash('sha256')
    .update(`${docPath}|${sectionTitle}|${roleScope}|${content}`)
    .digest('hex');
  return {
    doc_path: docPath,
    section_title: sectionTitle,
    role_scope: roleScope,
    content,
    content_hash: contentHash,
  };
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function fetchWithRetry(url, options, label) {
  let lastError;
  for (let attempt = 1; attempt <= 4; attempt++) {
    try {
      const res = await fetch(url, options);
      if (res.status === 429 || res.status >= 500) {
        const errText = await res.text();
        lastError = new Error(`${label} HTTP ${res.status}: ${errText.slice(0, 200)}`);
      } else {
        return res;
      }
    } catch (err) {
      lastError = err;
    }
    const waitMs = attempt * 1500;
    console.warn(`[retry ${attempt}/4] ${label} failed, retrying in ${waitMs}ms...`);
    await sleep(waitMs);
  }
  throw lastError;
}

function supabaseHeaders(serviceRoleKey, extra = {}) {
  const headers = {
    'Content-Type': 'application/json',
    apikey: serviceRoleKey,
    ...extra,
  };
  // New `sb_secret_` keys authenticate via `apikey` alone; legacy JWT keys also use Bearer.
  if (!serviceRoleKey.startsWith('sb_secret_')) {
    headers.Authorization = `Bearer ${serviceRoleKey}`;
  }
  return headers;
}

async function fetchExistingHashes(supabaseUrl, serviceRoleKey) {
  const endpoint = `${supabaseUrl.replace(/\/$/, '')}/rest/v1/assistant_policy_chunks?select=doc_path,section_title,content_hash`;
  const res = await fetchWithRetry(
    endpoint,
    { method: 'GET', headers: supabaseHeaders(serviceRoleKey) },
    'Supabase select existing',
  );
  if (!res.ok) return new Map();
  const rows = await res.json();
  const map = new Map();
  for (const row of Array.isArray(rows) ? rows : []) {
    map.set(`${row.doc_path}|${row.section_title}`, row.content_hash);
  }
  return map;
}

async function embedText(apiKey, title, content) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(EMBEDDING_MODEL)}:embedContent?key=${encodeURIComponent(apiKey)}`;
  const res = await fetchWithRetry(
    url,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: `models/${EMBEDDING_MODEL}`,
        taskType: 'RETRIEVAL_DOCUMENT',
        title,
        outputDimensionality: EMBEDDING_DIM,
        content: { parts: [{ text: `${title}\n\n${content}` }] },
      }),
    },
    'Gemini embed',
  );
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Gemini embed failed (${res.status}): ${errText.slice(0, 200)}`);
  }
  const data = await res.json();
  const values = data?.embedding?.values;
  if (!Array.isArray(values) || values.length !== EMBEDDING_DIM) {
    throw new Error(`Unexpected embedding length: ${values?.length}`);
  }
  return values;
}

async function upsertChunks(supabaseUrl, serviceRoleKey, rows) {
  const endpoint = `${supabaseUrl.replace(/\/$/, '')}/rest/v1/assistant_policy_chunks?on_conflict=doc_path,section_title`;
  const res = await fetchWithRetry(
    endpoint,
    {
      method: 'POST',
      headers: supabaseHeaders(serviceRoleKey, {
        Prefer: 'resolution=merge-duplicates,return=minimal',
      }),
      body: JSON.stringify(rows),
    },
    'Supabase upsert',
  );
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Supabase upsert failed (${res.status}): ${errText.slice(0, 300)}`);
  }
}

async function main() {
  const dryRun = process.argv.includes('--dry-run');
  const allChunks = [];

  for (const source of POLICY_SOURCES) {
    const absPath = path.join(REPO_ROOT, source.path);
    if (!existsSync(absPath)) {
      console.warn(`[skip] Missing file: ${source.path}`);
      continue;
    }
    const md = await readFile(absPath, 'utf8');
    const chunks = chunkMarkdownDocument(source.path, source.roleScope, md);
    allChunks.push(...chunks);
  }

  console.log(`Prepared ${allChunks.length} policy chunks from ${POLICY_SOURCES.length} sources.`);

  if (dryRun) {
    const byRole = allChunks.reduce((acc, c) => {
      acc[c.role_scope] = (acc[c.role_scope] ?? 0) + 1;
      return acc;
    }, {});
    console.log('Dry-run breakdown by role_scope:', byRole);
    console.log('Sample chunk:', {
      doc_path: allChunks[0]?.doc_path,
      section_title: allChunks[0]?.section_title,
      role_scope: allChunks[0]?.role_scope,
      chars: allChunks[0]?.content.length,
    });
    return;
  }

  const supabaseUrl = process.env.SUPABASE_URL?.trim();
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim();
  const geminiKey = process.env.GEMINI_API_KEY?.trim();

  if (!supabaseUrl || !serviceRoleKey || !geminiKey) {
    console.error('Missing required env vars: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, GEMINI_API_KEY');
    process.exit(1);
  }

  const existingHashes = await fetchExistingHashes(supabaseUrl, serviceRoleKey);
  const pending = allChunks.filter(
    (c) => existingHashes.get(`${c.doc_path}|${c.section_title}`) !== c.content_hash,
  );
  if (pending.length === 0) {
    console.log('All policy chunks are already up to date.');
    return;
  }
  console.log(
    `Skipping ${allChunks.length - pending.length} unchanged chunks; ingesting ${pending.length} remaining...`,
  );

  const batch = [];
  for (let i = 0; i < pending.length; i++) {
    const chunk = pending[i];
    const values = await embedText(geminiKey, chunk.section_title, chunk.content);
    batch.push({
      ...chunk,
      embedding: `[${values.join(',')}]`,
      updated_at: new Date().toISOString(),
    });
    await sleep(150);
    if (batch.length >= 20 || i === pending.length - 1) {
      await upsertChunks(supabaseUrl, serviceRoleKey, batch.splice(0, batch.length));
      console.log(`Upserted ${i + 1}/${pending.length} remaining chunks...`);
    }
  }
  console.log('Policy RAG ingestion completed successfully.');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((err) => {
    console.error(err instanceof Error ? err.message : err);
    process.exit(1);
  });
}
