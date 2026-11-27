"use strict";

const demoCases = [
  {
    id: "GH-24018", title: "Mất tín hiệu GPS sau lấy hàng",
    kind: "Sự cố giám sát", area: "Bến Thành", point: [-166, -128],
    due: -2, adminDue: 7, orderStatus: "Đang giao", driver: "TX-5012",
    lastGps: "14:13 · Bến Thành",
    summary: "Đơn đã được lấy. Hệ thống mở hồ sơ lúc 14:23 sau 10 phút mất GPS hợp lệ và giữ tài xế đang phụ trách đơn.",
    next: "Liên hệ tài xế để xác minh vị trí và tình trạng hàng.",
    adminNext: "Đối chiếu thời điểm lấy hàng và nhật ký giám sát trước khi ghi kết quả rà soát.",
    events: [
      ["14:23", "Hệ thống mở hồ sơ sau 10 phút mất GPS"],
      ["14:22", "Cảnh báo sau 9 phút mất GPS"],
      ["14:18", "Nhắc kiểm tra GPS sau 5 phút"],
      ["14:13", "Nhận vị trí GPS hợp lệ cuối cùng"],
      ["14:10", "Tài xế xác nhận đã lấy hàng"]
    ]
  },
  {
    id: "GH-23982", title: "Cần xác minh điểm giao",
    kind: "Hỗ trợ đơn hàng", area: "Đa Kao", point: [90, -340],
    due: 3, orderStatus: "Đang giao", driver: "TX-5071", lastGps: "14:29 · Đa Kao",
    summary: "Người nhận báo rằng số nhà trên đơn không trùng với điểm nhận đã trao đổi.",
    next: "Xác minh số nhà và hướng dẫn tài xế qua kênh hỗ trợ.",
    events: [["14:25", "Người nhận gửi yêu cầu xác minh địa chỉ"], ["14:18", "Đơn chuyển sang đang giao"]]
  },
  {
    id: "GH-24031", title: "Đối chiếu yêu cầu hoàn phí",
    kind: "Hỗ trợ đơn hàng", area: "Thủ Thiêm", point: [490, 115],
    due: 5, adminDue: -4, orderStatus: "Đã hủy", driver: "—", lastGps: "—",
    summary: "Khách yêu cầu đối chiếu khoản phí sau khi hủy đơn. Hồ sơ đã được chuyển rà soát.",
    next: "Kiểm tra giao dịch gốc và bổ sung nội dung đối chiếu.",
    adminNext: "Đối chiếu khoản thu và yêu cầu hoàn phí trước khi ghi nhận kết quả.",
    events: [["14:24", "CSKH chuyển hồ sơ để rà soát"], ["14:21", "Khách gửi yêu cầu đối chiếu phí"]]
  },
  {
    id: "GH-23961", title: "Tài xế cần hỗ trợ giao hàng",
    kind: "Hỗ trợ đơn hàng", area: "Cầu Ông Lãnh", point: [-400, 210],
    due: 9, orderStatus: "Đang giao", driver: "TX-5037", lastGps: "14:28 · Cầu Ông Lãnh",
    summary: "Tài xế báo rằng lối vào điểm giao đang bị chặn và cần xác nhận điểm gặp.",
    next: "Nhờ người nhận xác nhận lối vào hoặc điểm gặp phù hợp.",
    events: [["14:23", "Tài xế báo khó tiếp cận điểm giao"], ["14:13", "Tài xế xác nhận đã lấy hàng"]]
  },
  {
    id: "GH-23944", title: "Kiểm tra phản ánh giao muộn",
    kind: "Đánh giá xấu", area: "Bến Nghé", point: [190, 100],
    due: 14, adminDue: 11, orderStatus: "Đã giao", driver: "TX-5047", lastGps: "14:04 · Bến Nghé",
    summary: "Khách phản ánh đơn đến muộn và yêu cầu xác minh thời điểm bàn giao.",
    next: "Đối chiếu hạn giao, giờ hoàn tất và trao đổi liên quan.",
    adminNext: "Rà soát nhật ký trước khi ghi kết quả xác minh.",
    events: [["14:16", "Khách gửi phản ánh giao muộn"], ["14:05", "Đơn được xác nhận đã giao"]]
  },
  {
    id: "CS-5812", title: "Hỏi cách tải biên nhận",
    kind: "Hỗ trợ chung", area: "Chưa gắn đơn",
    due: 18, orderStatus: "—", driver: "—", lastGps: "—",
    summary: "Khách cần lấy biên nhận để đối chiếu khoản thanh toán.",
    next: "Xác minh mã đơn và hướng dẫn tải biên nhận.",
    events: [["14:20", "Khách gửi yêu cầu hỗ trợ chung"]]
  }
];
