import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { conciseExcerpt, searchFaq, stripMarkdown } from './faq_kb.mjs';
import { searchPolicyRag } from './rag.ts';

export interface AssistantCard {
  type: 'order' | 'wallet' | 'lock' | 'violations' | 'kyc' | 'faq' | 'profile';
  title: string;
  subtitle?: string;
  badge?: string;
  badgeTone?: 'info' | 'success' | 'warning' | 'error';
  orderId?: string;
  trackingCode?: string;
  rows: Array<{ label: string; value: string }>;
}

export interface ToolExecutionResult {
  tool: string;
  ok: boolean;
  data: Record<string, unknown>;
  cards: AssistantCard[];
}

const ORDER_STATUS_LABELS: Record<string, string> = {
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

const KYC_STATUS_LABELS: Record<string, string> = {
  pending: 'Đang chờ duyệt',
  approved: 'Đã được duyệt',
  rejected: 'Bị từ chối',
};

function formatVnd(value: unknown): string {
  const num = typeof value === 'number' ? value : Number(value ?? 0);
  if (!Number.isFinite(num)) return '0 đ';
  return `${Math.round(num).toLocaleString('vi-VN')} đ`;
}

function formatGmt7(iso: unknown): string | null {
  if (typeof iso !== 'string' || !iso) return null;
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return null;
  const gmt7 = new Date(date.getTime() + 7 * 60 * 60 * 1000);
  const hh = String(gmt7.getUTCHours()).padStart(2, '0');
  const mm = String(gmt7.getUTCMinutes()).padStart(2, '0');
  const dd = String(gmt7.getUTCDate()).padStart(2, '0');
  const mo = String(gmt7.getUTCMonth() + 1).padStart(2, '0');
  return `${hh}:${mm} ${dd}/${mo}`;
}

function orderBadgeTone(status: string): 'info' | 'success' | 'warning' | 'error' {
  switch (status) {
    case 'delivered':
      return 'success';
    case 'cancelled':
    case 'risk_hold':
      return 'error';
    case 'pending':
    case 'confirmed':
    case 'return_approved':
    case 'returning':
      return 'warning';
    default:
      return 'info';
  }
}

export async function runReadOnlyTool(
  toolName: string,
  args: Record<string, unknown>,
  ctx: { userClient: SupabaseClient; userId: string; role: string },
): Promise<ToolExecutionResult> {
  switch (toolName) {
    case 'get_my_profile':
      return getMyProfile(ctx);
    case 'get_order_status':
      return getOrderStatus(args, ctx);
    case 'get_wallet_summary':
      return getWalletSummary(ctx);
    case 'get_driver_acceptance_lock':
      return getDriverAcceptanceLock(ctx);
    case 'get_driver_violations':
      return getDriverViolations(ctx);
    case 'get_driver_kyc_status':
      return getDriverKycStatus(ctx);
    case 'search_faq':
      return runFaqSearch(args, ctx);
    default:
      return {
        tool: toolName,
        ok: false,
        data: { error: 'UNKNOWN_TOOL' },
        cards: [],
      };
  }
}

function maskPhone(raw: unknown): string | null {
  const s = String(raw ?? '').replace(/\s+/g, '').trim();
  if (s.length < 7) return s || null;
  return `${s.slice(0, 3)}***${s.slice(-4)}`;
}

function maskEmail(raw: unknown): string | null {
  const s = String(raw ?? '').trim();
  const at = s.indexOf('@');
  if (at <= 1) return s || null;
  return `${s.slice(0, 2)}***${s.slice(at)}`;
}

async function getMyProfile(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
}): Promise<ToolExecutionResult> {
  const { data: userRow, error: userErr } = await ctx.userClient
    .from('users')
    .select('full_name, email, phone, role, created_at')
    .eq('id', ctx.userId)
    .maybeSingle();

  if (userErr || !userRow) {
    return { tool: 'get_my_profile', ok: false, data: { error: 'PROFILE_UNAVAILABLE' }, cards: [] };
  }

  const roleLabel = ctx.role === 'driver' ? 'Tài xế' : 'Khách hàng';
  const rows: Array<{ label: string; value: string }> = [
    { label: 'Họ tên', value: String(userRow.full_name ?? 'Chưa cập nhật') },
    { label: 'Vai trò', value: roleLabel },
  ];
  const maskedPhone = maskPhone(userRow.phone);
  if (maskedPhone) rows.push({ label: 'Số điện thoại', value: maskedPhone });
  const maskedEmail = maskEmail(userRow.email);
  if (maskedEmail) rows.push({ label: 'Email', value: maskedEmail });

  const safeData: Record<string, unknown> = {
    full_name: userRow.full_name ?? null,
    role: ctx.role,
    role_label: roleLabel,
    phone_masked: maskedPhone,
    email_masked: maskedEmail,
  };

  let badge = 'Đang hoạt động';
  let badgeTone: 'info' | 'success' | 'warning' | 'error' = 'success';

  if (ctx.role === 'driver') {
    const { data: driverRow } = await ctx.userClient
      .from('drivers')
      .select('approval_status, vehicle_type, license_plate, rating, total_deliveries, is_available')
      .eq('user_id', ctx.userId)
      .maybeSingle();

    if (driverRow) {
      const kycStatus = String(driverRow.approval_status ?? 'pending');
      const kycLabel = KYC_STATUS_LABELS[kycStatus] ?? kycStatus;
      badge = kycLabel;
      badgeTone = kycStatus === 'approved' ? 'success' : kycStatus === 'rejected' ? 'error' : 'warning';
      safeData.approval_status = kycStatus;
      safeData.approval_status_label = kycLabel;
      safeData.vehicle_type = driverRow.vehicle_type ?? null;
      safeData.license_plate = driverRow.license_plate ?? null;
      safeData.rating = driverRow.rating ?? null;
      safeData.total_deliveries = driverRow.total_deliveries ?? 0;
      safeData.is_available = Boolean(driverRow.is_available);

      const vehicle = [driverRow.vehicle_type, driverRow.license_plate].filter(Boolean).join(' · ');
      if (vehicle) rows.push({ label: 'Phương tiện', value: vehicle });
      if (driverRow.rating != null) {
        rows.push({
          label: 'Đánh giá & lượt giao',
          value: `${Number(driverRow.rating).toFixed(1)}★ · ${driverRow.total_deliveries ?? 0} đơn`,
        });
      }
      rows.push({
        label: 'Trạng thái trực tuyến',
        value: driverRow.is_available ? 'Đang bật nhận đơn' : 'Đang tắt nhận đơn',
      });
    }
  }

  return {
    tool: 'get_my_profile',
    ok: true,
    data: safeData,
    cards: [
      {
        type: 'kyc',
        title: `Thông tin ${roleLabel.toLowerCase()}`,
        badge,
        badgeTone,
        rows,
      },
    ],
  };
}

async function getOrderStatus(
  args: Record<string, unknown>,
  ctx: { userClient: SupabaseClient; userId: string; role: string },
): Promise<ToolExecutionResult> {
  const trackingCode = typeof args.tracking_code === 'string' ? args.tracking_code.trim() : '';
  const columns =
    'id, tracking_code, status, pickup_address, delivery_address, delivery_fee, ' +
    'cod_collection_amount, receiver_collection_amount, payment_method, payment_status, ' +
    'estimated_pickup_at, estimated_delivery_at, delivery_eta, driver_net_earning, updated_at';

  let query = ctx.userClient
    .from('orders')
    .select(columns)
    .order('updated_at', { ascending: false })
    .limit(5);

  if (ctx.role === 'driver') {
    query = query.eq('driver_id', ctx.userId);
  } else {
    query = query.eq('customer_id', ctx.userId);
  }

  if (trackingCode) {
    query = query.ilike('tracking_code', `%${trackingCode}%`);
  }

  const { data, error } = await query;
  if (error) {
    return { tool: 'get_order_status', ok: false, data: { error: 'ORDER_LOOKUP_FAILED' }, cards: [] };
  }

  const rows = Array.isArray(data) ? data : [];
  if (rows.length === 0) {
    return {
      tool: 'get_order_status',
      ok: true,
      data: { orders: [], message: trackingCode ? `Không tìm thấy đơn có mã ${trackingCode}.` : 'Bạn chưa có đơn hàng nào.' },
      cards: [],
    };
  }

  const orders = rows.map((row: Record<string, unknown>) => {
    const status = String(row.status ?? 'unknown');
    const etaObj = row.delivery_eta as Record<string, unknown> | null;
    const isArrivalEta = etaObj?.eta_target === 'delivery_arrival';
    const etaIso = etaObj?.predicted_at ?? etaObj?.eta_at ?? row.estimated_pickup_at;
    const deadlineIso = row.estimated_delivery_at;
    return {
      id: row.id,
      tracking_code: row.tracking_code,
      status,
      status_label: ORDER_STATUS_LABELS[status] ?? status,
      pickup_address: row.pickup_address,
      delivery_address: row.delivery_address,
      delivery_fee: row.delivery_fee,
      cod_collection_amount: row.cod_collection_amount,
      receiver_collection_amount: row.receiver_collection_amount,
      payment_method: row.payment_method,
      payment_status: row.payment_status,
      driver_net_earning: ctx.role === 'driver' ? row.driver_net_earning : undefined,
      eta_is_arrival: isArrivalEta,
      eta_label: formatGmt7(etaIso),
      deadline_label: ctx.role !== 'customer' ? formatGmt7(deadlineIso) : null,
      updated_at_label: formatGmt7(row.updated_at),
    };
  });

  const cards: AssistantCard[] = orders.slice(0, 3).map((o) => {
    const cardRows: Array<{ label: string; value: string }> = [
      { label: 'Điểm lấy', value: String(o.pickup_address ?? '—') },
      { label: 'Điểm giao', value: String(o.delivery_address ?? '—') },
      { label: 'Phí giao', value: formatVnd(o.delivery_fee) },
    ];
    if (Number(o.receiver_collection_amount ?? 0) > 0) {
      cardRows.push({ label: 'Người nhận trả', value: formatVnd(o.receiver_collection_amount) });
    }
    if (ctx.role === 'driver' && Number(o.driver_net_earning ?? 0) > 0) {
      cardRows.push({ label: 'Thu nhập dự kiến', value: formatVnd(o.driver_net_earning) });
    }
    if (o.eta_label) {
      cardRows.push({
        label: o.eta_is_arrival ? 'Dự kiến đến điểm giao (GMT+7)' : 'Dự kiến giao (GMT+7)',
        value: o.eta_label,
      });
    }
    if (o.deadline_label) {
      cardRows.push({ label: 'Hạn hoàn thành đơn (GMT+7)', value: o.deadline_label });
    }
    return {
      type: 'order',
      title: `Đơn ${o.tracking_code ?? ''}`,
      subtitle: o.updated_at_label ? `Cập nhật ${o.updated_at_label}` : undefined,
      badge: o.status_label,
      badgeTone: orderBadgeTone(o.status),
      orderId: String(o.id ?? ''),
      trackingCode: String(o.tracking_code ?? ''),
      rows: cardRows,
    };
  });

  return { tool: 'get_order_status', ok: true, data: { orders }, cards };
}

async function getWalletSummary(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
}): Promise<ToolExecutionResult> {
  if (ctx.role === 'driver') {
    const [{ data: summary, error: sumErr }, { data: txs }] = await Promise.all([
      ctx.userClient.rpc('get_driver_wallet_summary'),
      ctx.userClient.rpc('get_driver_wallet_transactions', { p_limit: 5 }),
    ]);
    if (sumErr || !summary) {
      return { tool: 'get_wallet_summary', ok: false, data: { error: 'WALLET_UNAVAILABLE' }, cards: [] };
    }
    const row = Array.isArray(summary) ? summary[0] : summary;
    const recent = Array.isArray(txs)
      ? txs.slice(0, 5).map((t: Record<string, unknown>) => ({
          type: t.transaction_type,
          amount: t.amount,
          available_delta: t.available_delta,
          created_at: formatGmt7(t.created_at),
        }))
      : [];

    const card: AssistantCard = {
      type: 'wallet',
      title: 'Ví tài xế',
      badge: 'Đang hoạt động',
      badgeTone: 'success',
      rows: [
        { label: 'Số dư khả dụng', value: formatVnd(row.available_balance) },
        { label: 'Đang giữ (COD / làm tin)', value: formatVnd(row.held_balance) },
        { label: 'Thu nhập hôm nay', value: formatVnd(row.today_income) },
      ],
    };
    return {
      tool: 'get_wallet_summary',
      ok: true,
      data: {
        role: 'driver',
        available_balance: row.available_balance,
        held_balance: row.held_balance,
        today_income: row.today_income,
        recent_transactions: recent,
      },
      cards: [card],
    };
  }

  const [{ data: summary, error: sumErr }, { data: txs }, { data: workspace }] = await Promise.all([
    ctx.userClient.rpc('get_customer_wallet_summary'),
    ctx.userClient.rpc('get_customer_wallet_transactions', { p_limit: 5 }),
    ctx.userClient.rpc('get_business_workspace').then(
      (res) => res,
      () => ({ data: null }),
    ),
  ]);
  if (sumErr || !summary) {
    return { tool: 'get_wallet_summary', ok: false, data: { error: 'WALLET_UNAVAILABLE' }, cards: [] };
  }
  const row = Array.isArray(summary) ? summary[0] : summary;
  const recent = Array.isArray(txs)
    ? txs.slice(0, 5).map((t: Record<string, unknown>) => ({
        type: t.transaction_type,
        amount: t.amount,
        available_delta: t.available_delta,
        created_at: formatGmt7(t.created_at),
      }))
    : [];

  const cardRows: Array<{ label: string; value: string }> = [
    { label: 'Số dư khả dụng', value: formatVnd(row.available_balance) },
    { label: 'Tổng đã nhận', value: formatVnd(row.total_received) },
  ];
  if (workspace && typeof workspace === 'object' && 'business_name' in workspace && workspace.business_name) {
    cardRows.push({ label: 'Doanh nghiệp', value: String(workspace.business_name) });
  }

  return {
    tool: 'get_wallet_summary',
    ok: true,
    data: {
      role: 'customer',
      available_balance: row.available_balance,
      total_received: row.total_received,
      business_workspace: workspace ?? null,
      recent_transactions: recent,
    },
    cards: [
      {
        type: 'wallet',
        title: 'Ví khách hàng',
        badge: 'Đang hoạt động',
        badgeTone: 'success',
        rows: cardRows,
      },
    ],
  };
}

async function getDriverAcceptanceLock(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
}): Promise<ToolExecutionResult> {
  if (ctx.role !== 'driver') {
    return {
      tool: 'get_driver_acceptance_lock',
      ok: false,
      data: { error: 'DRIVER_ONLY' },
      cards: [],
    };
  }
  const { data, error } = await ctx.userClient.rpc('get_driver_acceptance_state');
  if (error || !data) {
    return { tool: 'get_driver_acceptance_lock', ok: false, data: { error: 'LOCK_LOOKUP_FAILED' }, cards: [] };
  }
  const row = Array.isArray(data) ? data[0] : data;
  const serverNow = row.server_now ? new Date(String(row.server_now)) : new Date();
  const lockedUntil = row.locked_until ? new Date(String(row.locked_until)) : null;
  const isLocked = Boolean(lockedUntil && lockedUntil.getTime() > serverNow.getTime());
  const remainingMinutes = isLocked && lockedUntil
    ? Math.max(1, Math.ceil((lockedUntil.getTime() - serverNow.getTime()) / 60000))
    : 0;

  const lockRows: Array<{ label: string; value: string }> = [
    { label: 'Trạng thái', value: isLocked ? 'Đang tạm khóa nhận đơn mới' : 'Bình thường (không bị khóa)' },
  ];
  if (isLocked) {
    lockRows.push({ label: 'Mở lại lúc (GMT+7)', value: formatGmt7(row.locked_until) ?? '—' });
    lockRows.push({ label: 'Còn lại', value: `Khoảng ${remainingMinutes} phút` });
    if (row.lock_reason) {
      lockRows.push({ label: 'Lý do', value: String(row.lock_reason) });
    }
  }
  if (typeof row.transfer_count === 'number') {
    lockRows.push({ label: 'Số lần từ chối trong 30 phút', value: `${row.transfer_count} / 4` });
  }

  return {
    tool: 'get_driver_acceptance_lock',
    ok: true,
    data: {
      is_locked: isLocked,
      locked_until: row.locked_until ?? null,
      locked_until_gmt7: formatGmt7(row.locked_until),
      remaining_minutes: remainingMinutes,
      lock_reason: row.lock_reason ?? null,
      transfer_count: row.transfer_count ?? null,
      goods_recovery_until: row.goods_recovery_until ?? null,
      operational_lock_until: row.operational_lock_until ?? null,
    },
    cards: [
      {
        type: 'lock',
        title: 'Trạng thái nhận đơn',
        badge: isLocked ? 'Đang tạm khóa' : 'Sẵn sàng',
        badgeTone: isLocked ? 'warning' : 'success',
        rows: lockRows,
      },
    ],
  };
}

async function getDriverViolations(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
}): Promise<ToolExecutionResult> {
  if (ctx.role !== 'driver') {
    return { tool: 'get_driver_violations', ok: false, data: { error: 'DRIVER_ONLY' }, cards: [] };
  }
  const { data, error } = await ctx.userClient.rpc('list_my_review_violations', { p_offset: 0 });
  if (error || !data) {
    return { tool: 'get_driver_violations', ok: false, data: { error: 'VIOLATIONS_LOOKUP_FAILED' }, cards: [] };
  }
  const activePoints = Number(data.active_points ?? 0);
  const total = Number(data.total ?? 0);
  const items = Array.isArray(data.items)
    ? data.items.slice(0, 5).map((item: Record<string, unknown>) => ({
        points: item.points,
        active: item.active,
        appeal_state: item.appeal_state ?? null,
        reason: item.reason ?? item.comment ?? null,
        created_at: formatGmt7(item.created_at),
        expires_at: formatGmt7(item.expires_at),
      }))
    : [];

  return {
    tool: 'get_driver_violations',
    ok: true,
    data: { active_points: activePoints, total, items },
    cards: [
      {
        type: 'violations',
        title: 'Điểm vi phạm (hiệu lực 14 ngày)',
        badge: activePoints > 0 ? `${activePoints} điểm hiệu lực` : '0 điểm hiệu lực',
        badgeTone: activePoints > 0 ? 'warning' : 'success',
        rows: [
          { label: 'Điểm đang hiệu lực', value: `${activePoints} điểm` },
          { label: 'Tổng bản ghi', value: `${total} mục` },
          ...(items[0]?.expires_at
            ? [{ label: 'Mục gần nhất hết hạn', value: `${items[0].expires_at} (GMT+7)` }]
            : []),
        ],
      },
    ],
  };
}

async function getDriverKycStatus(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
}): Promise<ToolExecutionResult> {
  if (ctx.role !== 'driver') {
    return { tool: 'get_driver_kyc_status', ok: false, data: { error: 'DRIVER_ONLY' }, cards: [] };
  }
  const { data, error } = await ctx.userClient.rpc('get_my_driver_account_profile');
  if (error || !data) {
    return { tool: 'get_driver_kyc_status', ok: false, data: { error: 'KYC_LOOKUP_FAILED' }, cards: [] };
  }
  const status = String(data.approval_status ?? 'pending');
  const statusLabel = KYC_STATUS_LABELS[status] ?? status;
  // Never expose CCCD numbers or KYC document URLs to LLM prompts.
  const safeData = {
    approval_status: status,
    approval_status_label: statusLabel,
    rejection_reason: data.rejection_reason ?? null,
    submitted_at: formatGmt7(data.submitted_at),
    verified_at: formatGmt7(data.verified_at),
    vehicle_type: data.vehicle_type ?? null,
    license_plate: data.license_plate ?? null,
  };

  const rows: Array<{ label: string; value: string }> = [
    { label: 'Trạng thái duyệt', value: statusLabel },
  ];
  if (safeData.vehicle_type || safeData.license_plate) {
    rows.push({
      label: 'Phương tiện',
      value: [safeData.vehicle_type, safeData.license_plate].filter(Boolean).join(' · '),
    });
  }
  if (safeData.submitted_at) rows.push({ label: 'Ngày gửi hồ sơ', value: safeData.submitted_at });
  if (safeData.verified_at) rows.push({ label: 'Ngày duyệt', value: safeData.verified_at });
  if (safeData.rejection_reason) {
    rows.push({ label: 'Lý do từ chối', value: String(safeData.rejection_reason) });
  }

  return {
    tool: 'get_driver_kyc_status',
    ok: true,
    data: safeData,
    cards: [
      {
        type: 'kyc',
        title: 'Hồ sơ KYC tài xế',
        badge: statusLabel,
        badgeTone: status === 'approved' ? 'success' : status === 'rejected' ? 'error' : 'warning',
        rows,
      },
    ],
  };
}

async function runFaqSearch(
  args: Record<string, unknown>,
  ctx: { userClient: SupabaseClient; role: string },
): Promise<ToolExecutionResult> {
  const query = typeof args.query === 'string' ? args.query : '';

  // Try semantic RAG over pgvector policy chunks first (enforces role RLS),
  // and blend with curated FAQ hits when RAG has fewer than 2 matches.
  const [ragHits, curatedHits] = await Promise.all([
    searchPolicyRag({
      query,
      userClient: ctx.userClient,
      matchCount: 3,
    }),
    Promise.resolve(searchFaq(query, ctx.role, 2)),
  ]);

  if (ragHits.length > 0 || curatedHits.length > 0) {
    const mergedHits = [
      ...curatedHits.map((h) => ({
        title: h.title,
        doc_path: 'faq_kb',
        answer: h.answer,
        similarity: 1,
      })),
      ...ragHits.map((h) => ({
        title: h.section_title,
        doc_path: h.doc_path,
        answer: h.content,
        similarity: Number(h.similarity.toFixed(3)),
      })),
    ].slice(0, 4);

    const cards: AssistantCard[] = [
      ...curatedHits.slice(0, 1).map((h) => ({
        type: 'faq' as const,
        title: h.title,
        badge: 'Hướng dẫn',
        badgeTone: 'info' as const,
        rows: [{ label: 'Nội dung', value: h.answer }],
      })),
      ...ragHits.slice(0, curatedHits.length > 0 ? 1 : 2).map((h) => ({
        type: 'faq' as const,
        title: stripMarkdown(h.section_title),
        subtitle: `Nguồn: ${h.doc_path}`,
        badge: 'Tài liệu chính sách',
        badgeTone: 'info' as const,
        rows: [{ label: 'Trích dẫn', value: conciseExcerpt(h.content, 240) }],
      })),
    ];

    return {
      tool: 'search_faq',
      ok: true,
      data: {
        source: ragHits.length > 0 ? 'pgvector_rag+faq_kb' : 'faq_kb',
        hits: mergedHits,
      },
      cards,
    };
  }

  return {
    tool: 'search_faq',
    ok: true,
    data: { source: 'faq_kb', hits: [] },
    cards: [],
  };
}

export async function createSupportHandoffTicket(ctx: {
  userClient: SupabaseClient;
  userId: string;
  role: string;
  summary: string;
  orderId?: string | null;
  /** Nội dung đã đóng gói có cấu trúc (luồng Hỗ trợ đơn hàng). */
  structured?: { subject: string; body: string; priority: 'normal' | 'high' };
}): Promise<{ ok: true; ticketId: string; subject: string } | { ok: false; error: string }> {
  const trimmedSummary = ctx.summary.trim().slice(0, 1500);
  if (!trimmedSummary && !ctx.structured) {
    return { ok: false, error: 'EMPTY_SUMMARY' };
  }

  let validatedOrderId: string | null = null;
  if (ctx.orderId && /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(ctx.orderId)) {
    const { data: ownedOrder } = await ctx.userClient
      .from('orders')
      .select('id')
      .eq('id', ctx.orderId)
      .maybeSingle();
    if (ownedOrder?.id) validatedOrderId = String(ownedOrder.id);
  }

  const subject = ctx.structured?.subject ?? 'Yêu cầu hỗ trợ từ Trợ lý AI';
  const body =
    ctx.structured?.body ?? `${trimmedSummary}\n• Nguồn: Chuyển từ Trợ lý AI`;
  const priority = ctx.structured?.priority ?? 'normal';

  // Chống tạo nhiều ticket trùng cho cùng một đơn (hoặc cùng yêu cầu hỗ trợ chung đang mở).
  const activeStatuses = ['open', 'in_progress', 'waiting_customer', 'waiting_admin'];
  let existingQuery = ctx.userClient
    .from('support_tickets')
    .select('id, subject, message, priority')
    .eq('requester_id', ctx.userId)
    .in('status', activeStatuses)
    .order('updated_at', { ascending: false })
    .limit(1);

  if (validatedOrderId) {
    existingQuery = existingQuery.eq('order_id', validatedOrderId);
  } else {
    const thirtyMinAgo = new Date(Date.now() - 30 * 60 * 1000).toISOString();
    existingQuery = existingQuery
      .is('order_id', null)
      .eq('subject', subject)
      .gte('created_at', thirtyMinAgo);
  }

  const { data: existingList } = await existingQuery;
  const existing = Array.isArray(existingList) ? existingList[0] : null;
  if (existing?.id) {
    if (String(existing.message ?? '').trim() !== body.trim()) {
      await ctx.userClient.rpc('post_support_ticket_message', {
        p_ticket_id: existing.id,
        p_body: body,
        p_visibility: 'public',
      });
    }
    return {
      ok: true,
      ticketId: String(existing.id),
      subject: String(existing.subject ?? subject),
    };
  }

  const { data: ticket, error } = await ctx.userClient
    .from('support_tickets')
    .insert({
      requester_id: ctx.userId,
      created_by: ctx.userId,
      order_id: validatedOrderId,
      subject,
      message: body,
      priority,
    })
    .select('id, subject')
    .single();

  if (error || !ticket?.id) {
    return { ok: false, error: 'TICKET_CREATE_FAILED' };
  }

  // Trigger DB `support_tickets_seed_message` đã tự động chèn tin đầu tiên vào `case_messages`.
  return { ok: true, ticketId: String(ticket.id), subject: String(ticket.subject ?? subject) };
}
