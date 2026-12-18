# Truy thu hàng hóa và kháng cáo

## Quy trình vận hành

- CSKH mở **Tra cứu đơn hàng → Chi tiết đơn → Xử lý truy thu**. Đối
  chiếu tài xế giữ hàng, bằng chứng giao nhận, giá trị thiệt hại và thời điểm
  phát sinh. Sau khi lưu đề xuất, có thể yêu cầu giải trình qua hồ sơ CSKH.
  Từ **Báo cáo sự cố → Chi tiết báo cáo**, nút **Xử lý truy thu** mở hồ sơ
  của cùng đơn hàng.
- Khi khách chọn **Người nhận báo chưa nhận được hàng**, CSKH mở **Bằng chứng và truy thu** ngay trong phần tra cứu đơn của yêu cầu. Ảnh bàn giao phục vụ xác minh, sau đó CSKH có thể mở **Xử lý truy thu** để lập đề xuất cho cùng đơn. [Luồng báo của khách](customer_order_feedback.md).
- Với hồ sơ giám sát **Mất GPS khi đang giữ hàng**, khi CSKH chọn kết luận **Nghi chiếm giữ** thì lối vào truy thu hiện ngay trong hồ sơ. [Các bước xử lý](support_custody_gps_escalation.md).
- Mức gợi ý là 1 điểm cho hư hỏng, 2 điểm cho mất hàng hoặc giao sai và 10
  điểm khi xác minh cố ý chiếm giữ. Ngưỡng 10 điểm gợi ý khóa nhận đơn mới
  3 ngày. Người xử lý chọn biện pháp và ghi căn cứ. Các mốc nhanh là 1, 3
  và 7 ngày. Có thể nhập từ 1 đến 30 ngày.
- Admin duyệt đề xuất sau khi trạng thái đơn và tiền giữ của đơn đã chốt.
  Mốc này bảo đảm có thể đối chiếu đầy đủ các khoản bù COD/sự cố. Quyết định
  có hiệu lực tại thời điểm duyệt. Điểm hết
  hiệu lực 336 giờ sau thời điểm phát sinh sự cố. Khóa của hồ sơ chỉ hạn chế
  nhận đơn mới và được theo dõi độc lập với các khóa vận hành.
- App tài xế đang mở hiển thị biểu mẫu **Thông báo truy thu** khi nhận quyết
  định qua Realtime. Lúc đăng nhập, mở lại app hoặc kết nối lại, app đọc các
  thông báo truy thu chưa xem trong hộp thư. Nếu có nhiều cập nhật chưa xem
  cùng hồ sơ, biểu mẫu hiển thị sự kiện mới nhất và số tiền hiện tại.
  **Đã xem** và **Xem hồ sơ truy thu** đánh dấu các cập nhật đã hiển thị là
  đã đọc. Nếu tải hồ sơ chi tiết lỗi, biểu mẫu dùng nội dung đã lưu trong
  thông báo.
- Mở lại hồ sơ từ hộp thư, **Điểm vi phạm** hoặc **Ví**. Hồ sơ hiển thị số
  tiền đã trừ, phần còn phải thu, đối soát, điểm, bằng chứng giao nhận và
  hạn kháng cáo theo giờ Việt Nam. Nút **Gửi kháng cáo** nằm ở cuối vùng
  hiển thị khi hồ sơ đủ điều kiện. Tài xế có 168 giờ kể từ lúc duyệt
  để gửi kháng cáo. Biểu mẫu nhận tối đa năm ảnh minh chứng, mỗi ảnh tối đa
  5 MB. Trong năm ảnh đó có thể chọn tối đa ba ảnh giao nhận đã lưu trong
  đơn. Nút **Hướng dẫn minh chứng** gợi ý ảnh bàn giao, biên nhận, ảnh tình
  trạng kiện hàng và các trao đổi có mốc giờ. Tài xế có thể gửi lý do mà
  không kèm ảnh.
- Admin mở **Cần Admin → Truy thu hàng hóa**. Tab **Xác nhận truy thu** có
  hai danh sách **Chờ duyệt** và **Đã xác nhận**. Chọn hồ sơ để mở bằng chứng,
  kiểm tra số tiền và duyệt qua hộp xác nhận hiện có. Tab **Kháng cáo** mở
  mặc định ở **Có kháng cáo**, gồm cả hồ sơ **Chờ CSKH** và **Chờ Admin
  duyệt**. Admin có thể lọc từng giai đoạn hoặc xem **Đã xử lý**. Danh sách
  cập nhật qua Realtime và có nút tải lại.
- Admin nhận thông báo khi tài xế gửi kháng cáo và khi CSKH gửi đề xuất
  đầu tiên. Chuông trên thanh đầu trang giữ thông báo chưa đọc khi mở lại
  Operations Web. Chọn thông báo để mở đúng hồ sơ và đánh dấu đã đọc.
- CSKH vẫn mở hàng đợi **Truy thu hàng hóa** từ màn hình đơn hàng. Người lập
  nhận thông báo khi có kháng cáo hoặc khi tài xế rút kháng cáo. Dòng hồ sơ
  trong hàng đợi và phần truy thu ở chi tiết đơn hiển thị trạng thái.
- Khi chờ xét, hệ thống tạm dừng thu số còn thiếu, tạm ngừng tính điểm và
  tạm dừng khóa của hồ sơ. CSKH mở **Có kháng cáo**, đối chiếu bằng chứng,
  ghi căn cứ và gửi đề xuất. Admin mở **Kháng cáo → Chờ Admin duyệt** để xem
  đề xuất và quyết định. Nút **Ảnh minh chứng và trao đổi** mở ảnh tài xế tải
  lên cùng kháng cáo trong hội thoại của hồ sơ. Tài xế có thể rút kháng cáo trước khi Admin ra quyết
  định. Khi rút hoặc giữ nguyên, thời gian khóa còn lại tiếp tục chạy.
  Admin có thể giảm tiền, điểm hoặc thời hạn. Khi giảm thời hạn, số ngày đã
  chấp hành được tính vào thời hạn mới. Khi hủy, hệ thống hoàn số đã thu và
  gỡ điểm, khóa của hồ sơ.

## Tiền và đối soát

- Số tiền gốc là 100% thiệt hại hoặc 150% khi xác minh cố ý chiếm giữ. Khoản
  bổ sung 50% làm tròn tới đồng gần nhất. Hệ thống đối chiếu phần đã bù theo
  sổ COD/sự cố, sau đó trừ tối đa số dư khả dụng tại thời điểm ghi sổ.
- Khi khoản ứng lúc lấy hàng đã trừ ví nhưng còn thiếu bút toán cấn trừ hoặc
  hoàn tiền, thao tác duyệt dừng ở bước đối soát. App tài xế hiển thị giá trị
  thiệt hại, phần bổ sung, khoản đã cấn trừ và số thực trừ thêm trong cùng bảng.
- Mỗi đơn có một hồ sơ truy thu. Đơn đã ghi khoản bồi hoàn qua hồ sơ đánh
  giá cần xử lý khoản đó trong luồng đánh giá trước khi duyệt truy thu.
- Số còn thiếu ở trạng thái phải thu. Admin chủ động bấm **Thu phần còn
  thiếu** khi đã đối chiếu ví. Khi quyết định giảm dẫn tới thu thừa, RPC ghi
  giao dịch hoàn tiền tương ứng.
- Hai loại giao dịch của sổ ví là `goods_recovery_charge` và
  `goods_recovery_refund`. Metadata lưu mã hồ sơ. Mỗi lệnh đối chiếu phiên bản
  và ghi thay đổi, giao dịch, nhật ký, thông báo trong cùng transaction.
- Luồng trừ ví chỉ ghi nhận tiền đã thu từ tài xế. Bộ phận vận hành cần chốt
  nơi nhận tiền bồi hoàn và hạch toán riêng phần bổ sung 50% trước khi thu thật.
  Các giá trị được lưu để đối soát theo từng hồ sơ.

## Triển khai và kiểm tra

- Migration `20261208075730_driver_goods_recovery.sql` phụ thuộc vào sổ ví,
  hồ sơ đánh giá, hỗ trợ, thông báo và phân công hiện có. Áp dụng migration
  trên môi trường kiểm thử trước khi phát hành đồng thời Operations Web và
  app tài xế. Dùng cấu hình Supabase hiện có. Migration đưa bảng hồ sơ vào
  publication `supabase_realtime`. Thông báo trong app dùng publication
  của bảng `notifications` đã có.
- Áp dụng tiếp migration `20261208080426_reconcile_driver_goods_recovery_advance.sql`
  để chặn thu trùng khoản ứng, và `20261208114727_staff_review_goods_recovery_appeals.sql`
  để lưu đề xuất CSKH và kiểm tra bước này trước khi Admin duyệt kháng cáo.
- Áp dụng `20261208140659_driver_appeal_image_attachments.sql` trước khi phát
  hành bản Driver có tải ảnh từ thư viện. RPC mới kiểm tra chủ ảnh, mã đơn,
  tổng số ảnh và ghi kháng cáo cùng tin nhắn đính kèm trong một giao dịch.
  Ảnh đi qua R2 Gateway hiện có với `order_cargo` và `support-chat`. Năm ảnh
  mới được hiển thị trong hai tin để dùng cùng định dạng chat hiện có. Không
  có cấu hình, biến môi trường hay bảng mới. Nếu gửi lỗi, biểu mẫu giữ ảnh
  đã chọn và tái sử dụng các URI đã tải thành công trong lần thử lại.
- Chạy `supabase/tests/driver_appeal_image_attachments.sql` để kiểm tra giới
  hạn, quyền xem và thử lại. Kiểm tra thủ công với đơn thử bằng cách chọn ảnh
  trong bản Driver mới, xem ảnh trong hội thoại từ tài khoản CSKH và Admin.
  Nếu cần quay về bản Driver trước, RPC kháng cáo cũ vẫn dùng được và các
  ảnh đã gửi vẫn nằm trong hội thoại.
- Migration `20261208143659_admin_goods_recovery_appeal_notifications.sql`
  lưu thông báo Admin theo giai đoạn hiện tại của các kháng cáo đang chờ,
  rồi sinh thông báo cho các lần gửi và chuyển bước mới. Dùng bảng
  `notifications`, quyền đọc của người nhận và publication hiện có.
  Cập nhật Operations Web để hiện chuông và danh sách mặc định. Nếu cập
  nhật chậm, kiểm tra kháng cáo đã lưu, bản ghi thông báo của Admin và
  subscription của `notifications` cùng `driver_goods_recoveries`.
- Chạy `supabase/tests/driver_goods_recovery.sql` trên cơ sở dữ liệu kiểm thử
  đã áp dụng migration. Script tạo dữ liệu tổng hợp trong transaction có
  rollback. Đối chiếu cả phân quyền, thu một phần, điểm, khóa độc lập,
  realtime, giảm và hoàn tiền. Các kiểm thử hồi quy phân công được liệt kê
  trong `docs/handoff/fast_road_dispatch.md`.
- Kiểm tra với hai phiên đang mở. CSKH lập hồ sơ, Admin duyệt và tài xế nhận
  thông báo. Khi tài xế gửi và rút kháng cáo, kiểm tra số lượng hồ sơ cần xử
  lý trên Operations Web. Nếu luồng cập nhật chậm, dùng nút tải lại và kiểm
  tra subscription, publication và quyền đọc đối với hồ sơ.
- Trang riêng của Admin đi cùng bản Operations Web và dùng bảng, RPC và
  cấu hình hiện có. Chạy `flutter test test/admin_goods_recovery_screen_test.dart`
  từ `apps/operations_web` để kiểm tra cả hai tab. Khi cần khôi phục giao diện,
  có thể dùng lại bản Operations Web trước đó cùng các hồ sơ hiện có.
- Biểu mẫu đi cùng bản Driver mới. Dùng bảng thông báo và quyền hiện có, không
  cần migration hay biến môi trường bổ sung. Biểu mẫu xuất hiện trong ứng dụng
  khi có kết nối. Chạy `flutter test test/driver_goods_recovery_notices_test.dart test/driver_violation_appeal_test.dart`
  từ `packages/giaohang_mobile` để kiểm tra Realtime, mở lại app và kháng
  cáo ở kích thước màn hình nhỏ. Khi kiểm tra thủ công, duyệt một hồ sơ thử
  với Driver đang mở, sau đó dùng hồ sơ thử khác với Driver đã tắt. Mở lại
  Driver để kiểm tra thông báo còn chờ và kiểm tra trạng thái sau **Đã xem**.
- Khi sự cố ảnh hưởng luồng ví, dừng duyệt mới, giữ sổ giao dịch và nhật ký
  để đối soát. Hoàn một quyết định đã áp dụng bằng thao tác hủy của Admin
  để hệ thống ghi giao dịch bù và dọn trạng thái khóa của chính hồ sơ đó.
