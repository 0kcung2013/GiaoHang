# Truy thu hàng hóa và kháng cáo

## Quy trình vận hành

- CSKH và Admin mở **Tra cứu đơn hàng → Chi tiết đơn → Xử lý truy thu**. Đối
  chiếu tài xế giữ hàng, bằng chứng giao nhận, giá trị thiệt hại và thời điểm
  phát sinh. Sau khi lưu đề xuất, có thể yêu cầu giải trình qua hồ sơ CSKH.
  Từ **Báo cáo sự cố → Chi tiết báo cáo**, nút **Xử lý truy thu** mở hồ sơ
  của cùng đơn hàng.
- Mức gợi ý là 1 điểm cho hư hỏng, 2 điểm cho mất hàng hoặc giao sai và 10
  điểm khi xác minh cố ý chiếm giữ. Ngưỡng 10 điểm gợi ý khóa nhận đơn mới
  3 ngày. Người xử lý chọn biện pháp và ghi căn cứ. Các mốc nhanh là 1, 3
  và 7 ngày. Có thể nhập từ 1 đến 30 ngày.
- Admin duyệt đề xuất sau khi trạng thái đơn và tiền giữ của đơn đã chốt.
  Mốc này bảo đảm có thể đối chiếu đầy đủ các khoản bù COD/sự cố. Quyết định
  có hiệu lực tại thời điểm duyệt. Điểm hết
  hiệu lực 336 giờ sau thời điểm phát sinh sự cố. Khóa của hồ sơ chỉ hạn chế
  nhận đơn mới và được theo dõi độc lập với các khóa vận hành.
- App tài xế báo qua Realtime khi có quyết định, lưu thông báo vào hộp thư và
  mở hồ sơ từ **Điểm vi phạm** hoặc **Ví**. Tài xế có 168 giờ kể từ lúc duyệt
  để gửi kháng cáo. Có thể chọn tối đa ba ảnh đã có trong đơn và dùng hội
  thoại CSKH để gửi thêm bằng chứng.
- **Truy thu hàng hóa** trong màn hình đơn hàng có các bộ lọc chờ duyệt, có
  kháng cáo, hồ sơ tôi lập và tất cả. Người lập nhận thông báo khi
  có kháng cáo hoặc khi tài xế rút kháng cáo. Dòng hồ sơ trong hàng đợi và
  phần truy thu ở chi tiết đơn hiển thị trạng thái.
- Khi chờ xét, hệ thống tạm dừng thu số còn thiếu, tạm ngừng tính điểm và
  tạm dừng khóa của hồ sơ. CSKH mở **Có kháng cáo**, đối chiếu bằng chứng,
  ghi căn cứ và gửi đề xuất. Admin mở **Chờ duyệt kháng cáo** để xem đề
  xuất và quyết định. Tài xế có thể rút kháng cáo trước khi Admin ra quyết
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
- Chạy `supabase/tests/driver_goods_recovery.sql` trên cơ sở dữ liệu kiểm thử
  đã áp dụng migration. Script tạo dữ liệu tổng hợp trong transaction có
  rollback. Đối chiếu cả phân quyền, thu một phần, điểm, khóa độc lập,
  realtime, giảm và hoàn tiền. Các kiểm thử hồi quy phân công được liệt kê
  trong `docs/handoff/fast_road_dispatch.md`.
- Kiểm tra với hai phiên đang mở. CSKH lập hồ sơ, Admin duyệt và tài xế nhận
  thông báo. Khi tài xế gửi và rút kháng cáo, kiểm tra số lượng hồ sơ cần xử
  lý trên Operations Web. Nếu luồng cập nhật chậm, dùng nút tải lại và kiểm
  tra subscription, publication và quyền đọc đối với hồ sơ.
- Khi sự cố ảnh hưởng luồng ví, dừng duyệt mới, giữ sổ giao dịch và nhật ký
  để đối soát. Hoàn một quyết định đã áp dụng bằng thao tác hủy của Admin
  để hệ thống ghi giao dịch bù và dọn trạng thái khóa của chính hồ sơ đó.
