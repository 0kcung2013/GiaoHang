import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { type ChatHistoryTurn, generateAssistantReply } from './gemini.ts';
import { createSupportHandoffTicket } from './tools.ts';
import {
  buildStructuredHandoff,
  generateOrderSupportReply,
  isUuid,
  listActiveOrdersForSupport,
} from './order_support.ts';
import { classifyIssue, isGeneralAccountQuestion } from './playbooks.mjs';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json',
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: corsHeaders });

// Lightweight per-isolate rate limiter (20 requests / 60s per user).
const RATE_WINDOW_MS = 60_000;
const RATE_LIMIT = 20;
const rateBuckets = new Map<string, number[]>();

function isRateLimited(userId: string): boolean {
  const now = Date.now();
  const recent = (rateBuckets.get(userId) ?? []).filter((ts) => now - ts < RATE_WINDOW_MS);
  if (recent.length >= RATE_LIMIT) {
    rateBuckets.set(userId, recent);
    return true;
  }
  recent.push(now);
  rateBuckets.set(userId, recent);
  return false;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'METHOD_NOT_ALLOWED' }, 405);

  try {
    const authorization = req.headers.get('Authorization');
    if (!authorization?.startsWith('Bearer ')) {
      return json({ error: 'AUTH_REQUIRED' }, 401);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false },
    });

    const {
      data: { user },
      error: authError,
    } = await userClient.auth.getUser();
    if (authError || !user) return json({ error: 'AUTH_REQUIRED' }, 401);

    if (isRateLimited(user.id)) {
      return json({ error: 'RATE_LIMITED' }, 429);
    }

    const { data: profile, error: profileError } = await userClient
      .from('users')
      .select('role')
      .eq('id', user.id)
      .maybeSingle();

    if (profileError || !profile?.role) {
      return json({ error: 'PROFILE_UNAVAILABLE' }, 403);
    }

    const role = String(profile.role);
    if (role !== 'customer' && role !== 'driver') {
      return json({ error: 'ROLE_NOT_SUPPORTED' }, 403);
    }

    const body = await req.json().catch(() => null);
    if (!body || typeof body !== 'object') {
      return json({ error: 'INVALID_BODY' }, 400);
    }

    const action = typeof body.action === 'string' ? body.action : 'chat';

    if (action === 'list_active_orders') {
      const listed = await listActiveOrdersForSupport({ userClient, userId: user.id, role });
      if (!listed.ok) return json({ error: listed.error }, 400);
      return json({ orders: listed.orders, issue_options: listed.issue_options });
    }

    if (action === 'handoff') {
      const summary = typeof body.summary === 'string' ? body.summary : '';
      const orderId = typeof body.order_id === 'string' ? body.order_id : null;
      const issueType = typeof body.issue_type === 'string' ? body.issue_type : null;
      const structured = isUuid(orderId)
        ? await buildStructuredHandoff({
            userClient,
            userId: user.id,
            role,
            orderId,
            issueType,
            summary,
          })
        : null;
      const result = await createSupportHandoffTicket({
        userClient,
        userId: user.id,
        role,
        summary,
        orderId,
        structured: structured ?? undefined,
      });
      if (!result.ok) {
        return json({ error: result.error }, 400);
      }
      return json({
        ticket_id: result.ticketId,
        subject: result.subject,
      });
    }

    const message = typeof body.message === 'string' ? body.message.trim() : '';
    if (!message || message.length > 500) {
      return json({ error: 'INVALID_MESSAGE' }, 400);
    }

    const rawHistory = Array.isArray(body.history) ? body.history : [];
    const history: ChatHistoryTurn[] = rawHistory
      .filter(
        (item: unknown): item is ChatHistoryTurn =>
          Boolean(item) &&
          typeof item === 'object' &&
          ((item as Record<string, unknown>).role === 'user' ||
            (item as Record<string, unknown>).role === 'assistant') &&
          typeof (item as Record<string, unknown>).text === 'string',
      )
      .slice(-6);

    const screenContext =
      typeof body.screen_context === 'string' ? body.screen_context.trim().slice(0, 120) : undefined;

    const supportOrderId = isUuid(body.order_id) ? body.order_id : null;
    const explicitIssueType = typeof body.issue_type === 'string' ? body.issue_type : null;
    const isGeneralQ = isGeneralAccountQuestion(message, role);
    const routeToOrderSupport =
      Boolean(supportOrderId) && (Boolean(explicitIssueType) || !isGeneralQ);

    const startedAt = Date.now();
    let reply: Record<string, unknown>;
    if (routeToOrderSupport && supportOrderId) {
      reply = await generateOrderSupportReply({
        userClient,
        userId: user.id,
        role,
        orderId: supportOrderId,
        message,
        issueType: explicitIssueType,
        history,
      });
    } else if (!supportOrderId && !isGeneralQ) {
      // Người dùng nhập thẳng sự cố đơn (vd. "người nhận không nghe máy") mà chưa bấm "Hỗ trợ đơn hàng".
      const detectedIssue = classifyIssue(message, role);
      const active = detectedIssue
        ? await listActiveOrdersForSupport({ userClient, userId: user.id, role })
        : null;
      if (detectedIssue && active?.ok && active.orders.length === 1) {
        const onlyOrder = active.orders[0];
        const orderReply = await generateOrderSupportReply({
          userClient,
          userId: user.id,
          role,
          orderId: onlyOrder.id,
          message,
          issueType: detectedIssue,
          history,
        });
        reply = { ...orderReply, selected_order: onlyOrder };
      } else {
        reply = await generateAssistantReply({
          message,
          history,
          screenContext,
          userClient,
          userId: user.id,
          role,
        });
      }
    } else {
      reply = await generateAssistantReply({
        message,
        history,
        screenContext,
        userClient,
        userId: user.id,
        role,
      });
    }

    console.info(
      JSON.stringify({
        event: 'assistant_reply',
        role,
        provider: reply.provider,
        model: reply.model,
        latency_ms: Date.now() - startedAt,
        tools_used: reply.tools_used,
        card_count: Array.isArray(reply.cards) ? reply.cards.length : 0,
        needs_support: reply.needs_support,
      }),
    );

    return json(reply);
  } catch (err) {
    console.error('[Assistant] Unhandled error:', err instanceof Error ? err.message : err);
    return json({ error: 'ASSISTANT_UNAVAILABLE' }, 500);
  }
});
