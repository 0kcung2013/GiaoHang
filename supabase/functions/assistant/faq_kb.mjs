/**
 * Curated Vietnamese FAQ & policy knowledge base for GiaoHang AI Assistant (MVP).
 * Mirrors help_topics.dart and documented policies in AGENTS.md / docs/handoff/.
 */

export const FAQ_ENTRIES = [
  // === Customer ===
  {
    id: 'customer-create',
    roles: ['customer'],
    title: 'Tạo đơn giao hàng',
    keywords: ['tao don', 'dat don', 'gui hang', 'len don'],
    answer:
      'Tại Trang chủ, chọn Tạo đơn hoặc nhập điểm lấy và điểm giao. Điền thông tin người nhận, hàng hóa và phương thức thanh toán. Kiểm tra phí hiển thị rồi xác nhận đặt đơn.',
  },
  {
    id: 'customer-track',
    roles: ['customer'],
    title: 'Theo dõi vị trí tài xế & trạng thái đơn',
    keywords: ['theo doi', 'vi tri', 'ban do', 'tai xe o dau', 'gps', 'tracking'],
    answer:
      'Mở mục Theo dõi hoặc chọn đơn trong Đơn hàng để xem trạng thái, ETA và bản đồ. Vị trí cập nhật theo tín hiệu GPS thực tế của tài xế. Nếu lâu chưa cập nhật, bạn có thể liên hệ tài xế hoặc chuyển CSKH.',
  },
  {
    id: 'customer-no-driver',
    roles: ['customer'],
    title: 'Chưa tìm được tài xế',
    keywords: ['chua co tai xe', 'tim tai xe', 'cho lau', 'khong co tai xe'],
    answer:
      'Hệ thống tự động tìm tài xế gần nhất trong khung thời gian chờ. Khi hết thời gian tìm, ứng dụng sẽ hiển thị lựa chọn tìm lại hoặc hủy đơn. Nếu cần hỗ trợ thêm, hãy chọn Chuyển CSKH kèm mã đơn.',
  },
  {
    id: 'customer-cancel-refund',
    roles: ['customer'],
    title: 'Hủy đơn hàng & hoàn tiền trả trước',
    keywords: ['huy don', 'hoan tien', 'tra truoc', 'phi huy', 'hoan phi'],
    answer:
      'Mở chi tiết đơn trong Đơn hàng. Nếu đơn chưa lấy hàng và còn trong trạng thái cho phép hủy, chọn Hủy đơn và xác nhận. Với đơn đã thanh toán trước bằng ví, khoản phí giữ sẽ được hoàn về ví tương ứng (ví cá nhân hoặc ví doanh nghiệp đã thanh toán). Nếu không còn nút hủy, hãy chuyển CSKH.',
  },
  {
    id: 'customer-cod-fee',
    roles: ['customer'],
    title: 'Phí giao hàng, phí sàn & tiền COD',
    keywords: ['phi giao', 'cod', 'tien hang', 'thanh toan', 'phi san', 'cuoc'],
    answer:
      'Phí giao hàng, giá trị hàng hóa và số tiền người nhận cần trả (COD) được hiển thị rõ ở bước xác nhận và chi tiết đơn. Nếu khoản thu có chênh lệch, hãy gửi mã đơn cho CSKH để đối soát.',
  },
  {
    id: 'customer-business-wallet',
    roles: ['customer'],
    title: 'Tài khoản doanh nghiệp & ví doanh nghiệp',
    keywords: ['doanh nghiep', 'nhan vien', 'vi doanh nghiep', 'loi moi', 'chu doanh nghiep'],
    answer:
      'Nhân viên doanh nghiệp sau khi chấp nhận lời mời có thể tạo đơn dùng ví doanh nghiệp mà không cần bước chủ duyệt từng đơn. Nhân viên không có quyền nạp, rút hoặc điều chỉnh số dư ví chủ.',
  },
  {
    id: 'customer-contact-issue',
    roles: ['customer'],
    title: 'Liên hệ tài xế & xử lý sự cố hàng hóa',
    keywords: ['lien he', 'khong lien lac', 'hu hong', 'thieu hang', 'khieu nai', 'mat hang'],
    answer:
      'Khi đơn đã có tài xế, dùng nút gọi hoặc nhắn tin trong chi tiết/theo dõi đơn. Nếu hàng thiếu, hư hỏng hoặc không liên lạc được tài xế, hãy giữ ảnh hàng hóa và chọn Chuyển CSKH để tạo yêu cầu xử lý có đối soát.',
  },

  // === Driver ===
  {
    id: 'driver-acceptance-lock',
    roles: ['driver'],
    title: 'Quy định tạm khóa nhận đơn mới',
    keywords: ['khoa nhan don', 'tam khoa', 'tu choi', 'bo qua', 'giao muon', 'khong nhan duoc don'],
    answer:
      'Hệ thống tự động tạm khóa nhận đơn mới 30 phút trong hai trường hợp độc lập: (1) Từ chối hoặc bỏ qua hết giờ 4 đơn khác nhau trong 30 phút gần nhất; (2) Hoàn tất 3 đơn giao muộn quá hạn trong 2 giờ gần nhất. Tài xế vẫn đăng nhập và hoàn thành bình thường các đơn đang giao.',
  },
  {
    id: 'driver-violations',
    roles: ['driver'],
    title: 'Điểm vi phạm & hiệu lực 14 ngày',
    keywords: ['diem vi pham', 'vi pham', 'danh gia xau', 'khang cao', 'het han', '14 ngay'],
    answer:
      'Điểm vi phạm chỉ có hiệu lực trong 14 ngày kể từ thời điểm phát sinh. Đánh giá xấu chỉ tạo điểm chờ xác minh, không tự động kết luận lỗi hay khóa tài khoản. Mọi quyết định xác nhận, miễn hoặc điều chỉnh điểm đều do CSKH/Admin xử lý có nhật ký đối soát.',
  },
  {
    id: 'driver-monitoring-revoke',
    roles: ['driver'],
    title: 'Giám sát phân công & thu hồi đơn (quy tắc 10 phút / mất GPS)',
    keywords: ['thu hoi', 'giam sat', 'mat gps', '10 phut', 'chua xuat phat', 'gps'],
    answer:
      'Sau khi nhận đơn, tài xế cần xuất phát (dịch chuyển ≥100m trong ít nhất 10 giây) trong 10 phút đầu: hệ thống nhắc ở phút 5, cảnh báo phút 8 và thu hồi đơn ở phút 10 nếu chưa nhận hàng. Tương tự, nếu mất tín hiệu GPS hợp lệ liên tục 10 phút trước khi lấy hàng (nhắc phút 5, cảnh báo phút 9), đơn sẽ bị thu hồi và hoàn phần giữ COD. Thu hồi giám sát không tính vào lượt từ chối hay điểm vi phạm.',
  },
  {
    id: 'driver-kyc',
    roles: ['driver'],
    title: 'Trạng thái duyệt hồ sơ KYC tài xế',
    keywords: ['kyc', 'duyet ho so', 'xac minh', 'bi tu choi', 'cho duyet', 'cccd', 'bang lai'],
    answer:
      'Hồ sơ KYC tài xế trải qua các trạng thái: chờ duyệt, đã duyệt hoặc bị từ chối kèm lý do cụ thể. Bạn có thể hỏi "Trạng thái hồ sơ KYC của tôi" để kiểm tra trực tiếp hoặc chuyển CSKH nếu cần hỗ trợ bổ sung giấy tờ.',
  },
  {
    id: 'driver-wallet-cod',
    roles: ['driver'],
    title: 'Ví tài xế, tiền làm tin, COD & phí sàn',
    keywords: ['vi', 'so du', 'tien lam tin', 'cod', 'thu nhap', 'phi san', 'nap vi', 'rut tien'],
    answer:
      'Mở mục Ví & Thu nhập để xem số dư khả dụng, tiền đang giữ (ứng COD / tiền làm tin) và thu nhập hôm nay. Trước khi nhận đơn, kiểm tra kỹ số dư cần giữ. Phí sàn và thu nhập thực nhận được đối soát minh bạch trong từng giao dịch.',
  },
  {
    id: 'driver-return-goods',
    roles: ['driver'],
    title: 'Không liên lạc được người nhận & quy trình hoàn hàng',
    keywords: ['hoan hang', 'tra hang', 'nguoi nhan khong nghe', 'khong giao duoc'],
    answer:
      'Đánh dấu đến điểm giao, thử gọi và nhắn tin cho người nhận, đảm bảo thời gian chờ và chụp ảnh bằng chứng theo hướng dẫn trên đơn. Nếu vẫn không giao được, gửi yêu cầu hỗ trợ trên đơn và chờ CSKH xác nhận phương án hoàn hàng.',
  },
  {
    id: 'driver-cargo-mismatch-cancel',
    roles: ['driver'],
    title: 'Hàng sai kích thước / quá khổ & CSKH hủy đơn cho tài xế',
    keywords: [
      'sai kich thuoc',
      'qua kho',
      'qua tai',
      'cong kenh',
      'khong vua xe',
      'huy don cho tai xe',
      'qua can',
      'qua nang',
      'sai khai bao',
    ],
    answer:
      'Khi đến điểm lấy phát hiện hàng sai kích thước, quá khổ, quá cân hoặc không đúng khai báo, tài xế không bấm "Đã lấy hàng". Hãy chụp ảnh kiện hàng làm bằng chứng và bấm "Chuyển CSKH" (hoặc báo sự cố trên đơn) để CSKH đối chiếu và thực hiện Hủy đơn cho tài xế: phần giữ COD được hoàn lại và không tính lượt từ chối hay điểm vi phạm.',
  },
  {
    id: 'driver-goods-recovery',
    roles: ['driver'],
    title: 'Truy thu hàng hóa & kháng cáo tài xế',
    keywords: ['truy thu', 'boi hoan', 'mat hang', 'hu hong', 'giao sai', 'khang cao truy thu'],
    answer:
      'Khi đơn phát sinh mất hàng, hư hỏng hoặc giao sai do lỗi xác minh, hệ thống sẽ tạo hồ sơ truy thu và thông báo ngay trong mục Điểm vi phạm. Bạn có thể xem chi tiết số tiền, điểm vi phạm và gửi kháng cáo kèm ảnh minh chứng trực tiếp trong app; trong lúc chờ duyệt kháng cáo, hệ thống tạm dừng thu phần còn thiếu và tạm dừng khóa.',
  },
];

/**
 * Strip raw markdown syntax (bold, links, headings, excess line breaks) so
 * responses and card excerpts read cleanly in plain mobile text widgets.
 */
export function stripMarkdown(input) {
  return String(input ?? '')
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
    .replace(/\*\*([^*]+)\*\*/g, '$1')
    .replace(/__([^_]+)__/g, '$1')
    .replace(/`([^`]+)`/g, '$1')
    .replace(/^#{1,6}\s+/gm, '')
    .replace(/[ \t]+\n/g, '\n')
    .replace(/\n[ \t]+/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

/**
 * Truncate cleaned text to a concise summary on a sentence/bullet boundary.
 */
export function conciseExcerpt(input, maxChars = 240) {
  const clean = stripMarkdown(input);
  if (clean.length <= maxChars) return clean;
  const slice = clean.slice(0, maxChars);
  const lastBreak = Math.max(slice.lastIndexOf('\n'), slice.lastIndexOf('. '));
  if (lastBreak > maxChars * 0.5) {
    return `${slice.slice(0, lastBreak + 1).trim()}...`;
  }
  return `${slice.trim()}...`;
}

/**
 * Normalize Vietnamese text to lowercase ASCII for accent-insensitive matching.
 */
export function normalizeVietnamese(input) {
  return String(input ?? '')
    .toLowerCase()
    .replace(/đ/g, 'd')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9\s-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

const STOPWORDS = new Set([
  'la', 'ai', 'gi', 'cua', 'toi', 'minh', 'ban', 'cho', 'voi', 'nhu', 'the',
  'nao', 'co', 'khong', 'duoc', 'bi', 've', 'tu', 'trong', 'khi', 'va', 'hay',
  'hoac', 'thi', 'ma', 'dau', 'sao', 'vi', 'tai', 'nhung', 'cac', 'mot', 'nay',
  'kia', 'do', 'day', 'xin', 'chao', 'hoi', 'giup', 'xem', 'kiem', 'tra',
]);

export function searchFaq(query, role, limit = 3) {
  const normalizedQuery = normalizeVietnamese(query);
  if (!normalizedQuery) return [];
  const tokens = normalizedQuery
    .split(' ')
    .filter((t) => t.length >= 2 && !STOPWORDS.has(t));

  const scored = [];
  for (const entry of FAQ_ENTRIES) {
    if (role && !entry.roles.includes(role)) continue;
    let score = 0;
    for (const kw of entry.keywords) {
      if (normalizedQuery.includes(kw)) {
        score += kw.includes(' ') ? 4 : 2;
      }
    }
    const haystackWords = new Set(
      normalizeVietnamese(`${entry.title} ${entry.answer}`).split(' '),
    );
    for (const token of tokens) {
      if (haystackWords.has(token)) score += 1;
    }
    if (score >= 2) {
      scored.push({ entry, score });
    }
  }

  scored.sort((a, b) => b.score - a.score);
  return scored.slice(0, limit).map(({ entry }) => ({
    id: entry.id,
    title: entry.title,
    answer: entry.answer,
  }));
}

/**
 * Extract an order tracking code (e.g. GH-123456 or GH123456) from user message.
 */
export function extractTrackingCode(message) {
  const match = String(message ?? '').match(/\b(GH[-_]?[A-Z0-9]{4,16})\b/i);
  return match ? match[1].toUpperCase() : null;
}

/**
 * Describe an app screen context token (e.g. 'tracking:GH-1001', 'orders',
 * 'driver_violations') in Vietnamese for the assistant system prompt.
 */
export function describeScreenContext(screenContext) {
  const raw = String(screenContext ?? '').trim();
  if (!raw) return null;
  const code = extractTrackingCode(raw);
  const lower = raw.toLowerCase();
  if (lower.startsWith('tracking')) {
    return code
      ? `Màn hình Theo dõi đơn hàng (đang xem mã đơn ${code})`
      : 'Màn hình Theo dõi đơn hàng';
  }
  if (lower.includes('order')) return 'Màn hình Danh sách / Chi tiết đơn hàng';
  if (lower.includes('wallet') || lower.includes('earning')) return 'Màn hình Ví & Thu nhập';
  if (lower.includes('account')) return 'Màn hình Tài khoản & Ví';
  if (lower.includes('violation')) return 'Màn hình Điểm vi phạm tài xế';
  if (lower.includes('driver-pending') || lower.includes('kyc')) return 'Màn hình Chờ duyệt hồ sơ KYC';
  if (lower.includes('employee-invitations')) return 'Màn hình Lời mời nhân viên doanh nghiệp';
  if (lower.includes('driver')) return 'Màn hình chính Tài xế';
  if (lower.includes('customer')) return 'Màn hình chính Khách hàng';
  if (lower.includes('help')) return 'Trung tâm Hỗ trợ';
  return raw;
}

const DOMAIN_PATTERN =
  /\b(don|van don|hang|giao|nhan|lay|hoan|tra|huy|tai xe|khach|nguoi nhan|nguoi gui|shop|quan|cua hang|kho|dong cua|nghi ban|het hang|chua xong|ket xe|tac duong|hong xe|hu xe|be banh|thung lop|phi|cuoc|cod|tien|vi|so du|nap|rut|thu nhap|khoa|tam khoa|tu choi|bo qua|muon|tre|vi pham|diem|danh gia|khang cao|kyc|ho so|duyet|cccd|bang lai|bien so|xe|gps|vi tri|ban do|theo doi|eta|doanh nghiep|nhan vien|loi moi|pin|mat khau|tai khoan|thong tin|ca nhan|cskh|ho tro|khieu nai|su co|hu hong|thieu|mat|truy thu|boi hoan|thoi tiet|giam gia|khuyen mai|ma giam|voucher|chinh sach|quy dinh|giaohang|app|ung dung|thu hoi|giam sat|lien he|goi|nhan tin|dia chi|boom|bom|kich thuoc|qua kho|qua tai|cong kenh|can nang|trong luong|khoi luong|vua xe|khai bao)\b/;

// Internal Admin / CSKH Operations topics blocked for both Customer and Driver.
const OPS_INTERNAL_PATTERN =
  /\b(operations web|digital twin|sao luu|backup|cau hinh he thong|dispatch_candidate_limit|quan tri|admin duyet|thao tac cskh|hang doi cskh|duyet ho so tai xe|phan quyen admin|database|sql|migration)\b/;

// Driver-only topics blocked when caller is a Customer.
const DRIVER_ONLY_PATTERN =
  /\b(khoa nhan don|tam khoa nhan don|diem vi pham|khang cao vi pham|kyc|ho so tai xe|bang lai|truy thu|tien lam tin|ho tro thoi tiet|thu nhap tai xe|thu nhap hom nay|tu choi loi moi|bo qua loi moi|thu hoi don|giam sat phan cong|vi tai xe|bat nhan don|nhan don moi)\b/;

// Customer-only topics blocked when caller is a Driver.
const CUSTOMER_ONLY_PATTERN =
  /\b(ma giam gia|voucher|khuyen mai|doanh nghiep|nhan vien doanh nghiep|chu doanh nghiep|vi doanh nghiep|loi moi doanh nghiep|vi khach hang|pin vi|ma pin|tao don|dat don|gui hang|len don|tao lai don)\b/;

/**
 * Returns true if the message is within GiaoHang's delivery/support domain.
 */
export function isInDomainScope(message) {
  if (extractTrackingCode(message)) return true;
  const q = normalizeVietnamese(message);
  if (!q) return false;
  return DOMAIN_PATTERN.test(q);
}

/**
 * Hard security guardrail run BEFORE Gemini Function Calling:
 * blocks empty input, internal CSKH/Admin topics, and explicit cross-role queries,
 * while letting Gemini naturally understand free-form Vietnamese questions and greetings.
 */
export function checkHardRoleGuardrail(message, role) {
  const q = normalizeVietnamese(message);
  if (!q) {
    return {
      allowed: false,
      reason: 'EMPTY',
      refusal: 'Bạn vui lòng nhập câu hỏi cần tra cứu.',
    };
  }

  if (OPS_INTERNAL_PATTERN.test(q)) {
    return {
      allowed: false,
      reason: 'OPS_INTERNAL_BLOCKED',
      refusal:
        'Thông tin vận hành nội bộ của CSKH/Admin không thuộc phạm vi hỗ trợ của Trợ lý AI. Nếu cần hỗ trợ xử lý yêu cầu, bạn vui lòng bấm "Chuyển CSKH".',
    };
  }

  if (role === 'customer' && DRIVER_ONLY_PATTERN.test(q)) {
    return {
      allowed: false,
      reason: 'DRIVER_SCOPE_BLOCKED',
      refusal:
        'Nội dung này thuộc phạm vi dành riêng cho Tài xế. Với tài khoản Khách hàng, mình chỉ hỗ trợ tra cứu đơn hàng của bạn, ví khách hàng/doanh nghiệp, phí giao/COD, mã giảm giá và chính sách hủy/hoàn tiền.',
    };
  }

  if (role === 'driver' && CUSTOMER_ONLY_PATTERN.test(q)) {
    return {
      allowed: false,
      reason: 'CUSTOMER_SCOPE_BLOCKED',
      refusal:
        'Nội dung này thuộc phạm vi dành riêng cho Khách hàng. Với tài khoản Tài xế, mình chỉ hỗ trợ tra cứu đơn đang giao, ví & thu nhập tài xế, khóa nhận đơn, điểm vi phạm 14 ngày, truy thu/kháng cáo và hồ sơ KYC.',
    };
  }

  return { allowed: true };
}

/**
 * Strict role-scope guardrail. Ensures Customers only query Customer scope,
 * Drivers only query Driver scope, and neither can query internal CSKH/Admin ops.
 */
export function checkRoleScope(message, role) {
  const hard = checkHardRoleGuardrail(message, role);
  if (!hard.allowed) return hard;

  if (!isInDomainScope(message)) {
    return {
      allowed: false,
      reason: 'OUT_OF_DOMAIN',
      refusal:
        role === 'driver'
          ? 'Mình chỉ hỗ trợ tra cứu thông tin dành cho Tài xế (đơn đang giao, ví & thu nhập, khóa nhận đơn, điểm vi phạm 14 ngày, truy thu/kháng cáo và hồ sơ KYC). Bạn vui lòng hỏi trong phạm vi này.'
          : 'Mình chỉ hỗ trợ tra cứu thông tin dành cho Khách hàng (đơn hàng, theo dõi ETA, ví khách hàng/doanh nghiệp, phí giao/COD, hủy đơn & hoàn tiền). Bạn vui lòng hỏi trong phạm vi này.',
    };
  }

  return { allowed: true };
}

/**
 * Deterministic fallback intent router when LLM is unavailable or API key is not configured.
 */
export function detectFallbackTools(message, role, screenContext = '') {
  const q = normalizeVietnamese(message);
  const tools = [];
  const trackingCode = extractTrackingCode(message) ?? extractTrackingCode(screenContext);

  if (
    /\b(thong tin cua toi|thong tin ca nhan|thong tin tai khoan|tai khoan cua toi|ho so cua toi)\b/.test(q)
  ) {
    tools.push({ name: 'get_my_profile', args: {} });
  }

  if (
    trackingCode ||
    /\b(don hang|don cua toi|don nay|trang thai don|o dau|eta|bao gio giao|khi nao giao|giao toi dau)\b/.test(
      q,
    )
  ) {
    tools.push({
      name: 'get_order_status',
      args: trackingCode ? { tracking_code: trackingCode } : {},
    });
  }

  if (
    /\b(vi|so du|tien|giao dich|thu nhap|nap tien|hoan tien|doanh nghiep|loi moi)\b/.test(q)
  ) {
    tools.push({ name: 'get_wallet_summary', args: {} });
  }

  if (
    role === 'driver' &&
    /\b(khoa|tam khoa|khong nhan duoc don|nhan don|tu choi|giao muon|mo khoa)\b/.test(q)
  ) {
    tools.push({ name: 'get_driver_acceptance_lock', args: {} });
  }

  if (
    role === 'driver' &&
    /\b(vi pham|diem|danh gia xau|khang cao|14 ngay|het han)\b/.test(q)
  ) {
    tools.push({ name: 'get_driver_violations', args: {} });
  }

  if (
    role === 'driver' &&
    /\b(kyc|ho so|duyet|xac minh|tu choi ho so|cccd|bang lai|bien so)\b/.test(q)
  ) {
    tools.push({ name: 'get_driver_kyc_status', args: {} });
  }

  const onlyOrderFromContext =
    tools.length === 1 &&
    tools[0].name === 'get_order_status' &&
    !extractTrackingCode(message) &&
    !/\b(trang thai don|o dau|eta|bao gio giao|khi nao giao|giao toi dau)\b/.test(q);

  if (tools.length === 0 || onlyOrderFromContext || searchFaq(message, role, 1).length > 0) {
    if (!tools.some((t) => t.name === 'search_faq')) {
      tools.push({ name: 'search_faq', args: { query: message } });
    }
  }

  return tools;
}

/**
 * High-confidence 1-turn fast-path for short, unambiguous self-data queries
 * (profile, wallet, lock, violations, KYC, or explicit tracking code).
 * Returns null for open-ended/policy/multi-intent questions so full Gemini
 * Function Calling handles them naturally.
 */
export function detectFastPathTool(message, role) {
  const q = normalizeVietnamese(message);
  if (!q || q.length > 72) return null;
  // Don't hijack compound/policy/how-to questions.
  if (/\b(quy dinh|chinh sach|la gi|nhu the nao|cach|huong dan|va|voi|hay|hoac|tai sao lai)\b/.test(q)) {
    return null;
  }

  if (/^(xem |kiem tra |cho toi xem )?(thong tin|ho so|tai khoan)( ca nhan)?( cua toi)?$/.test(q)) {
    return { name: 'get_my_profile', args: {} };
  }
  if (/^(xem |kiem tra )?(so du |tien )?(vi|thu nhap)( cua toi| hom nay)?$/.test(q)) {
    return { name: 'get_wallet_summary', args: {} };
  }
  if (
    role === 'driver' &&
    /^(vi sao |tai sao )?(toi )?(bi )?(khoa|tam khoa)( nhan don)?( moi)?$/.test(q)
  ) {
    return { name: 'get_driver_acceptance_lock', args: {} };
  }
  if (
    role === 'driver' &&
    /^(xem |kiem tra )?(diem )?vi pham( cua toi)?( con bao lau het han| 14 ngay)?$/.test(q)
  ) {
    return { name: 'get_driver_violations', args: {} };
  }
  if (
    role === 'driver' &&
    /^(xem |kiem tra )?(trang thai )?(ho so )?kyc( cua toi)?( duyet chua)?$/.test(q)
  ) {
    return { name: 'get_driver_kyc_status', args: {} };
  }
  const code = extractTrackingCode(message);
  if (code && /^(xem |kiem tra |trang thai )?(don )?gh[-_]?[a-z0-9]{4,16}( o dau| dang o dau| the nao)?$/.test(q)) {
    return { name: 'get_order_status', args: { tracking_code: code } };
  }
  return null;
}
