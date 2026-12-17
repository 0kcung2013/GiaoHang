/**
 * Playbook xử lý sự cố đơn hàng cho Trợ lý AI (Customer & Driver).
 *
 * Nội dung hướng dẫn là DỮ LIỆU CỐ ĐỊNH theo (vai trò, loại sự cố, giai đoạn đơn),
 * không để LLM tự sáng tác quy trình. Trợ lý chỉ hướng dẫn và đóng gói yêu cầu cho
 * CSKH; không tự hoàn tiền, hủy đơn hay điều chỉnh điểm vi phạm.
 */
import { normalizeVietnamese } from './faq_kb.mjs';

export const ISSUE_TYPES = [
  'cargo_mismatch',
  'receiver_refused',
  'receiver_unreachable',
  'pickup_issue',
  'address_issue',
  'goods_damaged_lost',
  'driver_delay',
  'payment_cod',
];

const ISSUE_LABELS = {
  customer: {
    cargo_mismatch: 'Hàng sai kích thước / quá tải / sai khai báo',
    receiver_refused: 'Người nhận từ chối nhận hàng',
    receiver_unreachable: 'Không liên lạc được người nhận',
    pickup_issue: 'Điểm lấy hàng đóng cửa / chưa có hàng',
    address_issue: 'Sai hoặc thiếu địa chỉ',
    goods_damaged_lost: 'Hàng hỏng hoặc thất lạc',
    driver_delay: 'Tài xế chậm hoặc không đến',
    payment_cod: 'Vấn đề thanh toán / COD',
  },
  driver: {
    cargo_mismatch: 'Hàng sai kích thước / quá khổ / không vừa xe',
    receiver_refused: 'Người nhận từ chối nhận hàng',
    receiver_unreachable: 'Không liên lạc được người nhận',
    pickup_issue: 'Shop đóng cửa / không lấy được hàng',
    address_issue: 'Sai hoặc thiếu địa chỉ',
    goods_damaged_lost: 'Hàng hỏng hoặc thất lạc',
    driver_delay: 'Tôi bị chậm / gặp sự cố trên đường',
    payment_cod: 'Vấn đề thanh toán / COD',
  },
};

export function issueLabel(role, issueType) {
  const table = role === 'driver' ? ISSUE_LABELS.driver : ISSUE_LABELS.customer;
  return table[issueType] ?? null;
}

export function issueOptions(role) {
  return ISSUE_TYPES.map((id) => ({ id, label: issueLabel(role, id) }));
}

/** Lọc và sắp xếp gợi ý sự cố theo giai đoạn thực tế của đơn hàng. */
export function issueOptionsForStatus(role, status) {
  const phase = orderPhase(status);
  const ids =
    phase === 'pre_pickup'
      ? [
          'pickup_issue',
          'cargo_mismatch',
          'driver_delay',
          'address_issue',
          'payment_cod',
          'goods_damaged_lost',
        ]
      : [
          'receiver_refused',
          'receiver_unreachable',
          'address_issue',
          'goods_damaged_lost',
          'driver_delay',
          'payment_cod',
        ];
  return ids.map((id) => ({ id, label: issueLabel(role, id) }));
}

const GENERAL_ACCOUNT_PATTERN =
  /\b(khoa nhan don|tam khoa|mo khoa|diem vi pham|vi pham|14 ngay|het han|kyc|ho so|duyet ho so|so du vi|vi cua toi|vi tai xe|vi khach hang|thu nhap hom nay|nap tien|rut tien|doanh nghiep|loi moi|ma giam gia|voucher)\b/;

/**
 * Nhận diện câu hỏi tài khoản/chính sách chung (khóa nhận đơn, vi phạm, ví, KYC...)
 * để không bị kẹt vào luồng xử lý sự cố đơn hàng khi đang ghim một đơn.
 */
export function isGeneralAccountQuestion(message, role) {
  const q = normalizeVietnamese(message);
  if (!q) return false;
  if (GENERAL_ACCOUNT_PATTERN.test(q)) return true;
  if (role === 'driver' && /\b(vi sao|tai sao).*(khoa|vi pham|kyc)\b/.test(q)) {
    return true;
  }
  return false;
}

export function isIssueType(value) {
  return ISSUE_TYPES.includes(value);
}

/** Nhóm trạng thái đơn thành giai đoạn xử lý. */
export function orderPhase(status) {
  switch (status) {
    case 'pending':
    case 'confirmed':
    case 'assigned':
    case 'picking_up':
      return 'pre_pickup';
    case 'delivering':
      return 'delivering';
    case 'return_approved':
    case 'returning':
      return 'returning';
    case 'risk_hold':
      return 'hold';
    default:
      return 'other';
  }
}

const RULES = [
  [
    'cargo_mismatch',
    /\b(sai kich thuoc|kich thuoc (sai|lon|to|qua|vuot|khong dung)|qua kho|qua tai|qua can|qua nang|cong kenh|khong vua xe|vuot kich thuoc|sai khoi luong|sai trong luong|khong dung (loai hang|khai bao|mo ta)|hang (qua to|qua lon|qua nang|qua kho|cong kenh|sai kich thuoc|sai loai|vuot muc))\b/,
  ],
  ['pickup_issue', /\b(dong cua|khong mo cua|nghi ban|het hang|chua (co hang|xong hang|chuan bi xong)|khong lay duoc hang|(shop|quan|cua hang|kho|nguoi gui) (dong|nghi|het|khong (nghe|mo|co)))\b/],
  ['address_issue', /\b(sai dia chi|dia chi sai|thieu dia chi|sai so nha|khong tim (thay|ra|duoc) (dia chi|duong|nha)|doi dia chi|nham dia chi)\b/],
  ['goods_damaged_lost', /\b(hu hong|hong hang|vo hang|bi vo|bi dap|mat hang|mat do|that lac|thieu hang|bi mat|lam roi|roi hang|hang bi)\b/],
  ['payment_cod', /\b(cod|thu tien|thu sai|sai tien|tru tien|thanh toan|hoan tien|tien hang|phi giao|phi san|tien thu)\b/],
  ['receiver_unreachable', /\b(khong (nghe|bat) may|tat may|khong lien (lac|he) (duoc )?(voi )?(nguoi nhan|khach)|nguoi nhan (khong|ko) (nghe|bat|lien|tra loi|co nha)|vang nha|khong co nguoi nhan|goi (khong|ko) (duoc|nghe))\b/],
  ['receiver_refused', /\b(tu choi nhan|khong (chiu )?nhan hang|khong lay hang|boom|bom hang|nguoi nhan (tu choi|khong (muon|lay|nhan)|doi y|huy)|khach (tu choi|khong (muon|lay|nhan)|doi y)|tra lai hang)\b/],
  ['driver_delay', /\b(cham|tre|lau qua|chua den|khong den|khong thay tai xe|tai xe (khong|ko|chua)|ket xe|hong xe|xe hong|tai nan|het xang|thung lop|mat hang doi)\b/],
];

/**
 * Phân loại câu mô tả tự do thành loại sự cố. Trả null khi không đủ chắc chắn để
 * trợ lý hỏi lại bằng danh sách lựa chọn.
 */
export function classifyIssue(message, role) {
  const q = normalizeVietnamese(message);
  if (!q) return null;
  // Khách nói về tài xế không liên lạc được => sự cố tài xế, không phải người nhận.
  if (role !== 'driver' && /\btai xe\b/.test(q) && /\b(khong|ko|chua) (lien|nghe|bat|tra loi|den)/.test(q)) {
    return 'driver_delay';
  }
  for (const [type, re] of RULES) {
    if (re.test(q)) return type;
  }
  return null;
}

const MANUAL = 'Bạn bấm "Chuyển CSKH" để gửi hồ sơ đã đóng gói; CSKH quyết định phương án cuối cùng.';

/**
 * @returns {{summary: string, steps: string[], escalate: boolean, priority: 'normal'|'high'}}
 */
export function getPlaybook(role, issueType, status) {
  const phase = orderPhase(status);
  const isDriver = role === 'driver';
  const book = isDriver ? DRIVER_BOOK : CUSTOMER_BOOK;
  const entry = book[issueType];
  if (!entry) return null;
  const variant = entry[phase] ?? entry.default;
  return { ...variant };
}

const CUSTOMER_BOOK = {
  cargo_mismatch: {
    pre_pickup: {
      summary: 'Nếu hàng thực tế lớn hơn kích thước, cân nặng hoặc khác khai báo trên đơn, tài xế có thể không chở được bằng phương tiện hiện tại.',
      steps: [
        'Kiểm tra lại kích thước, cân nặng và số kiện thực tế so với thông tin đã khai báo trên đơn.',
        'Trao đổi trực tiếp với tài xế; nếu cần đổi phương tiện phù hợp, hủy đơn (khi chưa lấy hàng) rồi tạo lại đơn đúng kích thước.',
        'Nếu không còn nút Hủy hoặc cần hỗ trợ đối soát, bấm "Chuyển CSKH" kèm mã đơn.',
      ],
      escalate: true,
      priority: 'normal',
    },
    default: {
      summary: 'Đơn đã lấy hàng nên mọi điều chỉnh hoặc hoàn hàng do sai kích thước/khai báo sẽ do CSKH xác nhận.',
      steps: [
        'Giữ liên lạc với tài xế để xác nhận tình trạng kiện hàng.',
        'Cung cấp ảnh hoặc thông tin thực tế của kiện hàng khi CSKH yêu cầu đối chiếu.',
        'Bấm "Chuyển CSKH" để được hỗ trợ phương án giao tiếp hoặc hoàn hàng phù hợp.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  receiver_refused: {
    pre_pickup: {
      summary: 'Đơn chưa được lấy hàng nên bạn còn quyền chủ động xử lý.',
      steps: [
        'Xác nhận lại với người nhận lý do từ chối để tránh hiểu nhầm.',
        'Nếu không còn nhu cầu giao, mở chi tiết đơn và chọn Hủy đơn (khoản trả trước được hoàn theo chính sách).',
        'Nếu không còn nút Hủy, chuyển CSKH để được xử lý.',
      ],
      escalate: false,
      priority: 'normal',
    },
    default: {
      summary: 'Hàng đã nằm trong quá trình giao nên bạn không tự hủy được; CSKH sẽ xác nhận phương án hoàn hàng.',
      steps: [
        'Giữ liên lạc với người nhận để xác nhận lý do từ chối và địa điểm nhận hàng hoàn.',
        'Không yêu cầu tài xế bỏ hàng hoặc giao cho người khác.',
        'Chuyển CSKH để xác nhận hoàn hàng và đối soát chi phí/COD theo chính sách.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  receiver_unreachable: {
    default: {
      summary: 'Tài xế sẽ thử liên lạc và chờ theo quy định; bạn có thể hỗ trợ bằng cách liên hệ người nhận.',
      steps: [
        'Liên hệ người nhận, nhờ họ nghe máy và sẵn sàng nhận hàng.',
        'Kiểm tra số điện thoại người nhận trong chi tiết đơn; nếu sai, báo ngay cho CSKH.',
        'Dùng nút gọi/nhắn tin trong màn Theo dõi để trao đổi với tài xế.',
        'Nếu vẫn không liên lạc được, chuyển CSKH để cùng tài xế chọn phương án giao lại hoặc hoàn hàng.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  pickup_issue: {
    default: {
      summary: 'Điểm lấy hàng đóng cửa hoặc chưa có hàng nên cần xác nhận sớm với tài xế.',
      steps: [
        'Liên hệ điểm lấy hàng và tài xế để xác nhận thời gian mở cửa hoặc tình trạng hàng.',
        'Nếu chưa thể gửi hàng lúc này, mở chi tiết đơn chọn Hủy đơn (đơn chưa lấy sẽ được hoàn khoản trả trước theo chính sách).',
        'Nếu không còn nút Hủy hoặc cần hỗ trợ, chuyển CSKH kèm mã đơn.',
      ],
      escalate: false,
      priority: 'normal',
    },
  },
  address_issue: {
    pre_pickup: {
      summary: 'Đơn chưa lấy hàng, nên sửa địa chỉ sớm nhất có thể.',
      steps: [
        'Nhắn cho tài xế (nếu đã có) địa chỉ đúng và điểm dễ nhận biết.',
        'Nếu địa chỉ sai nặng, hủy đơn rồi tạo lại đơn với địa chỉ đúng.',
        'Chuyển CSKH nếu không thể hủy hoặc cần hỗ trợ đổi thông tin.',
      ],
      escalate: false,
      priority: 'normal',
    },
    default: {
      summary: 'Hàng đang giao nên cần phối hợp trực tiếp với tài xế.',
      steps: [
        'Gọi hoặc nhắn tài xế ngay, cung cấp địa chỉ đúng và điểm dễ nhận biết.',
        'Giữ liên lạc với người nhận để hỗ trợ tài xế tìm điểm giao.',
        'Nếu tài xế không giao được, chuyển CSKH để xác nhận phương án giao lại hoặc hoàn hàng.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  goods_damaged_lost: {
    default: {
      summary: 'Sự cố hàng hóa cần đối soát bằng bằng chứng; trợ lý không tự quyết định bồi hoàn.',
      steps: [
        'Giữ nguyên hiện trạng hàng và bao bì, chụp ảnh rõ ràng.',
        'Không ký xác nhận hoặc xử lý thêm với tài xế khi chưa chụp ảnh.',
        'Chuyển CSKH kèm mã đơn để tạo hồ sơ xử lý và đối soát.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  driver_delay: {
    pre_pickup: {
      summary: 'Đơn chưa lấy hàng; hệ thống có giám sát thời gian xuất phát và tự thu hồi nếu tài xế không di chuyển.',
      steps: [
        'Mở màn Theo dõi để xem vị trí và thời gian dự kiến của tài xế.',
        'Gọi hoặc nhắn tài xế để hỏi tình hình.',
        'Nếu đơn chưa có tài xế quá lâu, chọn tìm lại hoặc hủy đơn khi ứng dụng cho phép.',
        'Nếu vẫn không có tiến triển, chuyển CSKH kèm mã đơn.',
      ],
      escalate: false,
      priority: 'normal',
    },
    default: {
      summary: 'Đơn đang trên đường giao; hãy kiểm tra vị trí thực tế của tài xế.',
      steps: [
        'Mở màn Theo dõi để xem vị trí và ETA mới nhất.',
        'Gọi hoặc nhắn tài xế để xác nhận tình hình.',
        'Nếu không liên lạc được tài xế hoặc ETA quá hạn nhiều, chuyển CSKH.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  payment_cod: {
    default: {
      summary: 'Mọi khoản thu/chi được ghi nhận trong đơn và ví; chênh lệch sẽ do CSKH đối soát.',
      steps: [
        'Mở chi tiết đơn để xem phí giao, số tiền người nhận trả (COD) và phương thức thanh toán.',
        'Chụp lại màn hình khoản thu hoặc biên nhận nếu có chênh lệch.',
        'Chuyển CSKH kèm mã đơn để đối soát; trợ lý không tự hoàn tiền hoặc điều chỉnh số dư.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
};

const DRIVER_BOOK = {
  cargo_mismatch: {
    pre_pickup: {
      summary: 'Không bấm "Đã lấy hàng" khi hàng sai kích thước, quá khổ hoặc quá tải; CSKH sẽ đối chiếu và hỗ trợ Hủy đơn cho tài xế không tính lượt từ chối.',
      steps: [
        'Giữ nguyên trạng thái chưa lấy hàng; không cố chở hàng quá khổ, cồng kềnh gây mất an toàn.',
        'Chụp ảnh rõ kiện hàng thực tế (đặt cạnh xe hoặc vật đối chiếu kích thước) làm bằng chứng.',
        'Bấm "Chuyển CSKH" ngay bên dưới để CSKH đối chiếu thông tin khai báo và thực hiện Hủy đơn cho tài xế (hoàn phần giữ COD, không tính lỗi từ chối).',
      ],
      escalate: true,
      priority: 'high',
    },
    default: {
      summary: 'Đơn đã chuyển sang giai đoạn giao nên không tự hủy được; giữ hàng an toàn và báo CSKH phối hợp xử lý.',
      steps: [
        'Dừng xe an toàn, chụp ảnh hiện trạng kiện hàng và đối chiếu thông tin khai báo trên đơn.',
        'Không tự ý bỏ hàng hoặc tiếp tục vận chuyển nếu không đảm bảo an toàn.',
        'Bấm "Chuyển CSKH" để nhân viên phối hợp với khách hàng xác nhận phương án bàn giao hoặc hoàn hàng.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  receiver_refused: {
    pre_pickup: {
      summary: 'Bạn chưa lấy hàng; đừng nhận hàng nếu người gửi/người nhận đã báo hủy.',
      steps: [
        'Không lấy hàng khi đã có xác nhận người nhận từ chối.',
        'Chụp ảnh/ghi lại tin nhắn trao đổi nếu có.',
        'Chuyển CSKH để được hướng dẫn hủy hoặc gỡ phân công, tránh bị tính từ chối lời mời.',
      ],
      escalate: true,
      priority: 'high',
    },
    default: {
      summary: 'Không tự ý bỏ hàng hoặc giao cho người khác; giữ hàng và chờ CSKH xác nhận phương án hoàn.',
      steps: [
        'Đánh dấu đã đến điểm giao, gọi và nhắn tin cho người nhận, chờ theo thời gian quy định.',
        'Chụp ảnh bằng chứng: điểm giao, hàng hóa và lịch sử cuộc gọi/tin nhắn.',
        'Gửi yêu cầu hỗ trợ trên đơn và giữ hàng cho đến khi CSKH xác nhận hoàn hàng.',
        'Thao tác theo hướng dẫn CSKH để việc hoàn hàng được ghi nhận đúng và đối soát COD.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  receiver_unreachable: {
    default: {
      summary: 'Làm đúng quy trình chờ và bằng chứng trước khi CSKH xác nhận hoàn hàng.',
      steps: [
        'Đánh dấu đến điểm giao, gọi nhiều lần và nhắn tin cho người nhận.',
        'Chờ đủ thời gian quy định tại điểm giao, chụp ảnh bằng chứng theo hướng dẫn trên đơn.',
        'Nếu vẫn không giao được, gửi yêu cầu hỗ trợ trên đơn và chờ CSKH xác nhận phương án hoàn hàng.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  pickup_issue: {
    default: {
      summary: 'Không bấm "Đã lấy hàng" khi shop đóng cửa hoặc chưa giao hàng; lưu bằng chứng để CSKH hỗ trợ gỡ đơn an toàn.',
      steps: [
        'Gọi và nhắn tin cho người gửi/shop để xác nhận tình trạng mở cửa và hàng hóa.',
        'Chụp ảnh mặt tiền shop/điểm lấy đang đóng cửa và lịch sử cuộc gọi làm bằng chứng.',
        'Bấm "Chuyển CSKH" để CSKH xác nhận hủy hoặc gỡ phân công, tránh bị tính lượt từ chối lời mời.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  address_issue: {
    default: {
      summary: 'Xác minh địa chỉ trực tiếp với người nhận trước khi tìm tiếp.',
      steps: [
        'Gọi người nhận để xác nhận địa chỉ, số nhà và điểm dễ nhận biết.',
        'Chụp ảnh vị trí/biển số nhà nếu không tìm thấy địa chỉ.',
        'Nếu không xác minh được, gửi yêu cầu hỗ trợ trên đơn để CSKH xác nhận giao lại hoặc hoàn hàng.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
  goods_damaged_lost: {
    default: {
      summary: 'Ghi nhận ngay bằng ảnh để bảo vệ bạn khi đối soát; không tự thỏa thuận bồi thường.',
      steps: [
        'Dừng xe an toàn, chụp ảnh hàng và bao bì ở hiện trạng.',
        'Không tự ý giao hàng đã hỏng hoặc thỏa thuận bồi thường với khách.',
        'Gửi yêu cầu hỗ trợ trên đơn kèm ảnh; nếu có hồ sơ truy thu, bạn có thể kháng cáo kèm minh chứng trong mục Điểm vi phạm.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  driver_delay: {
    pre_pickup: {
      summary: 'Sau khi nhận đơn bạn cần xuất phát trong 10 phút đầu, nếu không đơn có thể bị thu hồi (không tính điểm vi phạm).',
      steps: [
        'Nếu có sự cố xe, báo ngay để CSKH hỗ trợ trước khi hết thời gian.',
        'Bật GPS và để ứng dụng hoạt động để hệ thống ghi nhận di chuyển hợp lệ.',
        'Gọi người gửi báo chậm nếu cần.',
      ],
      escalate: true,
      priority: 'normal',
    },
    default: {
      summary: 'Giữ GPS bật và liên hệ người nhận để báo tình hình; đơn giao muộn có thể ảnh hưởng quyền nhận đơn.',
      steps: [
        'Gọi hoặc nhắn người nhận báo thời gian dự kiến.',
        'Giữ GPS bật; mất GPS hợp lệ 10 phút liên tục có thể khiến đơn bị xử lý theo giám sát.',
        'Nếu sự cố nghiêm trọng (tai nạn, hỏng xe), gửi yêu cầu hỗ trợ trên đơn để CSKH phối hợp.',
      ],
      escalate: true,
      priority: 'high',
    },
  },
  payment_cod: {
    default: {
      summary: 'Khoản thu/COD được ghi trong đơn và ví tài xế; chênh lệch cần CSKH đối soát.',
      steps: [
        'Mở chi tiết đơn để xem số tiền cần thu của người nhận và phương thức thanh toán.',
        'Mở Ví & Thu nhập để xem khoản đang giữ (COD/tiền làm tin) và giao dịch gần đây.',
        'Chụp màn hình khoản chênh lệch và chuyển CSKH kèm mã đơn; trợ lý không tự điều chỉnh số dư.',
      ],
      escalate: true,
      priority: 'normal',
    },
  },
};

export function renderPlaybookAnswer({ role, issueType, status, trackingCode, statusLabel }) {
  const label = issueLabel(role, issueType);
  const book = getPlaybook(role, issueType, status);
  if (!label || !book) return null;
  const head = `Đơn ${trackingCode || ''} (${statusLabel || status}) - ${label}.`.replace('  ', ' ');
  const steps = book.steps.map((s, i) => `${i + 1}. ${s}`).join('\n');
  const tail = book.escalate ? MANUAL : 'Nếu cách trên không giải quyết được, hãy bấm "Chuyển CSKH".';
  return { text: [head, book.summary, steps, tail].join('\n'), book, label };
}
