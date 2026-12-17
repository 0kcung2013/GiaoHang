import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { checkRoleScope } from './faq_kb.mjs';
import { type ChatHistoryTurn, generateAssistantReply } from './gemini.ts';
import {
  classifyIssue,
  isIssueType,
  issueLabel,
  issueOptions,
  issueOptionsForStatus,
  renderPlaybookAnswer,
} from './playbooks.mjs';

/** Luồng "Hỗ trợ đơn hàng": chọn đơn -> phân loại sự cố -> playbook -> đóng gói CSKH. */

const UUID_RE = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

const STATUS_LABELS: Record<string, string> = {
  pending: 'Chờ xác nhận',
  confirmed: 'Đang tìm tài xế',
  assigned: 'Đã có tài xế',
  picking_up: 'Đang lấy hàng',
  delivering: 'Đang giao hàng',
  delivered: 'Đã giao thành công',
  cancelled: 'Đã hủy',
  return_approved: 'Đã duyệt hoàn hàng',
  returning: 'Đang hoàn hàng',
  returned: 'Đã hoàn hàng',
  risk_hold: 'Đang xử lý sự cố',
};

const FINISHED_STATUSES = ['delivered', 'cancelled', 'returned'];

const ORDER_COLUMNS =
  'id, tracking_code, status, pickup_address, delivery_address, delivery_fee, ' +
  'cod_collection_amount, receiver_collection_amount, payment_method, payment_status, driver_id, updated_at';

type Ctx = { userClient: SupabaseClient; userId: string; role: string };

export interface SupportSuggestion {
  id: string;
  label: string;
}

export interface OrderSupportReply {
  answer: string;
  cards: Array<Record<string, unknown>>;
  tools_used: string[];
  needs_support: boolean;
  provider: 'playbook' | 'gemini' | 'fallback';
  issue_type?: string;
  issue_label?: string;
  order_id?: string;
  suggestions?: SupportSuggestion[];
}

const PAYMENT_METHOD_LABELS: Record<string, string> = {
  cash: 'Tiền mặt',
  wallet: 'Ví GiaoHang',
  bank_transfer: 'Chuyển khoản',
  cod: 'COD',
};

const PAYMENT_STATUS_LABELS: Record<string, string> = {
  paid: 'Đã thanh toán',
  pending: 'Chờ thanh toán',
  held: 'Đang tạm giữ',
  refunded: 'Đã hoàn tiền',
};

function formatPayment(method: unknown, status: unknown): string {
  const m = String(method ?? '').trim();
  const s = String(status ?? '').trim();
  const methodLabel = PAYMENT_METHOD_LABELS[m] ?? (m || '—');
  const statusLabel = PAYMENT_STATUS_LABELS[s];
  return statusLabel ? `${methodLabel} (${statusLabel})` : methodLabel;
}

function vnd(value: unknown): string {
  const n = Number(value ?? 0);
  return `${Math.round(Number.isFinite(n) ? n : 0).toLocaleString('vi-VN')} đ`;
}

export function isUuid(value: unknown): value is string {
  return typeof value === 'string' && UUID_RE.test(value);
}

async function fetchOrder(ctx: Ctx, orderId: string): Promise<Record<string, unknown> | null> {
  let query = ctx.userClient.from('orders').select(ORDER_COLUMNS).eq('id', orderId);
  query = ctx.role === 'driver' ? query.eq('driver_id', ctx.userId) : query.eq('customer_id', ctx.userId);
  const { data, error } = await query.maybeSingle();
  if (error || !data) return null;
  return data as Record<string, unknown>;
}

function orderCard(order: Record<string, unknown>) {
  const status = String(order.status ?? '');
  const rows = [
    { label: 'Điểm lấy', value: String(order.pickup_address ?? '—') },
    { label: 'Điểm giao', value: String(order.delivery_address ?? '—') },
    { label: 'Phí giao', value: vnd(order.delivery_fee) },
  ];
  if (Number(order.receiver_collection_amount ?? 0) > 0) {
    rows.push({ label: 'Người nhận trả', value: vnd(order.receiver_collection_amount) });
  }
  return {
    type: 'order',
    title: `Đơn ${order.tracking_code ?? ''}`,
    badge: STATUS_LABELS[status] ?? status,
    badgeTone: 'info',
    orderId: String(order.id ?? ''),
    trackingCode: String(order.tracking_code ?? ''),
    rows,
  };
}

/** Danh sách đơn chưa hoàn tất của người dùng để chọn trước khi hỗ trợ. */
export async function listActiveOrdersForSupport(ctx: Ctx) {
  let query = ctx.userClient
    .from('orders')
    .select(ORDER_COLUMNS)
    .not('status', 'in', `(${FINISHED_STATUSES.join(',')})`)
    .order('updated_at', { ascending: false })
    .limit(10);
  query = ctx.role === 'driver' ? query.eq('driver_id', ctx.userId) : query.eq('customer_id', ctx.userId);
  const { data, error } = await query;
  if (error) return { ok: false as const, error: 'ORDER_LOOKUP_FAILED' };
  const orders = (Array.isArray(data) ? data : []).map((row: Record<string, unknown>) => {
    const status = String(row.status ?? '');
    return {
      id: String(row.id),
      tracking_code: String(row.tracking_code ?? ''),
      status,
      status_label: STATUS_LABELS[status] ?? status,
      pickup_address: String(row.pickup_address ?? ''),
      delivery_address: String(row.delivery_address ?? ''),
      issue_options: issueOptionsForStatus(ctx.role, status),
    };
  });
  return { ok: true as const, orders, issue_options: issueOptions(ctx.role) };
}

/** Trả lời cho đơn đã chọn bằng playbook cố định (không để LLM tự sáng tác quy trình). */
export async function generateOrderSupportReply(
  ctx: Ctx & {
    orderId: string;
    message: string;
    issueType?: string | null;
    history?: ChatHistoryTurn[];
  },
): Promise<OrderSupportReply> {
  const scope = checkRoleScope(ctx.message, ctx.role);
  if (!scope.allowed && scope.reason === 'OPS_INTERNAL_BLOCKED') {
    return { answer: scope.refusal, cards: [], tools_used: [], needs_support: false, provider: 'playbook' };
  }

  const order = await fetchOrder(ctx, ctx.orderId);
  if (!order) {
    return {
      answer: 'Mình không tìm thấy đơn này trong tài khoản của bạn. Bạn vui lòng chọn lại đơn cần hỗ trợ.',
      cards: [],
      tools_used: ['get_order_support_context'],
      needs_support: false,
      provider: 'playbook',
    };
  }

  const issueType = isIssueType(ctx.issueType) ? ctx.issueType : classifyIssue(ctx.message, ctx.role);
  const status = String(order.status ?? '');
  const statusLabel = STATUS_LABELS[status] ?? status;
  const trackingCode = String(order.tracking_code ?? '');
  const card = orderCard(order);
  const statusSuggestions = issueOptionsForStatus(ctx.role, status);

  if (!issueType) {
    // Câu mô tả tự do ngoài 6 playbook cố định -> nhờ AI/RAG trả lời kèm ngữ cảnh đơn đang chọn.
    const aiReply = await generateAssistantReply({
      message: ctx.message,
      history: ctx.history ?? [],
      screenContext: trackingCode ? `tracking:${trackingCode}` : undefined,
      userClient: ctx.userClient,
      userId: ctx.userId,
      role: ctx.role,
    });
    const hasUsefulAiAnswer =
      aiReply.provider === 'gemini' ||
      (aiReply.tools_used.includes('search_faq') &&
        !aiReply.answer.includes('Mình chưa tìm thấy hướng dẫn khớp'));
    if (hasUsefulAiAnswer) {
      return {
        answer: aiReply.answer,
        cards: [card, ...aiReply.cards.filter((c) => c.type !== 'order')].slice(0, 3),
        tools_used: ['get_order_support_context', ...aiReply.tools_used],
        needs_support: aiReply.needs_support || true,
        provider: aiReply.provider,
        order_id: String(order.id),
        suggestions: statusSuggestions,
      };
    }
    return {
      answer:
        `Mình chưa xác định rõ vấn đề của đơn ${trackingCode} (${statusLabel}). ` +
        'Bạn chọn một lý do phù hợp bên dưới, mô tả cụ thể hơn hoặc bấm "Chuyển CSKH".',
      cards: [card],
      tools_used: ['get_order_support_context'],
      needs_support: true,
      provider: 'playbook',
      order_id: String(order.id),
      suggestions: statusSuggestions,
    };
  }

  const rendered = renderPlaybookAnswer({
    role: ctx.role,
    issueType,
    status,
    trackingCode: String(order.tracking_code ?? ''),
    statusLabel,
  });
  if (!rendered) {
    return {
      answer: 'Mình chưa có hướng dẫn cho tình huống này. Bạn bấm "Chuyển CSKH" để được hỗ trợ.',
      cards: [card],
      tools_used: ['get_order_support_context'],
      needs_support: true,
      provider: 'playbook',
      order_id: String(order.id),
    };
  }

  return {
    answer: rendered.text,
    cards: [card],
    tools_used: ['get_order_support_context', 'order_playbook'],
    needs_support: rendered.book.escalate,
    provider: 'playbook',
    issue_type: issueType,
    issue_label: rendered.label,
    order_id: String(order.id),
  };
}

/** Dựng nội dung ticket có cấu trúc từ dữ liệu đơn thật (kể cả khi chưa chọn lý do cụ thể). */
export async function buildStructuredHandoff(
  ctx: Ctx & { orderId: string; issueType?: string | null; summary: string },
): Promise<{ subject: string; body: string; priority: 'normal' | 'high'; orderId: string } | null> {
  const order = await fetchOrder(ctx, ctx.orderId);
  if (!order) return null;

  const status = String(order.status ?? '');
  const statusLabel = STATUS_LABELS[status] ?? status;
  const tracking = String(order.tracking_code ?? '');
  const validIssue = isIssueType(ctx.issueType) ? ctx.issueType : null;
  const rendered = validIssue
    ? renderPlaybookAnswer({
        role: ctx.role,
        issueType: validIssue,
        status,
        trackingCode: tracking,
        statusLabel,
      })
    : null;
  const label = (validIssue ? issueLabel(ctx.role, validIssue) : null) ?? 'Hỗ trợ đơn hàng';
  const roleLabel = ctx.role === 'driver' ? 'Tài xế' : 'Khách hàng';
  const codAmount = Number(order.receiver_collection_amount ?? 0);
  const codSummary = codAmount > 0 ? ` · Thu người nhận ${vnd(codAmount)}` : '';

  // Dòng 1 phải là tóm tắt 1 dòng rõ nghĩa để hiển thị làm preview trong hàng đợi CSKH.
  const headline = `${roleLabel}: ${label} · ${statusLabel}${codSummary}`;
  const lines = [
    headline,
    `• Đơn: ${tracking} (${statusLabel})`,
    `• Tuyến: ${order.pickup_address ?? '—'} → ${order.delivery_address ?? '—'}`,
    `• Thanh toán: ${formatPayment(order.payment_method, order.payment_status)} · Phí giao ${vnd(order.delivery_fee)}${codAmount > 0 ? ` · Người nhận trả ${vnd(codAmount)}` : ''}`,
  ];
  const note = ctx.summary.trim();
  if (note && note !== label) {
    lines.push(`• Ghi chú: ${note.slice(0, 600)}`);
  }
  lines.push('• Nguồn: Chuyển từ Trợ lý AI');

  // Bỏ tiền tố [AI] và mã đơn trùng vì Operations Web đã hiển thị mã đơn + thẻ nguồn riêng.
  const subject = label.slice(0, 160);
  return {
    subject,
    body: lines.join('\n').slice(0, 3900),
    priority: rendered?.book.priority ?? 'normal',
    orderId: String(order.id),
  };
}
