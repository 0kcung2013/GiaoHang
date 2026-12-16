# Sáu tab CSKH trong Operations Web

Mẫu đã duyệt nằm trong [bản xem trước sáu tab](../design/previews/support_tabs.html) và [dự án Stitch](https://stitch.withgoogle.com/projects/14210413675234688454).

| Tab | Luồng thao tác |
| --- | --- |
| Sự cố | Chọn hồ sơ để xem nội dung báo cáo và việc cần làm. Các bộ lọc chi tiết nằm trong **Lọc thêm**. **Kết thúc sự cố** ghi kết quả xử lý hồ sơ. |
| Đánh giá xấu | Chọn phản ánh hoặc kháng cáo ở hàng đợi. Nút chính theo trạng thái và quyền trên hồ sơ. Bộ lọc bổ sung, đối chiếu và trao đổi mở khi cần. |
| Giám sát | Chọn đơn đã có hành trình lưu trữ. Xem bản đồ, phát lại GPS và mở lịch sử sự kiện ngay dưới bản đồ. |
| Tra cứu đơn | Tìm theo mã đơn, lọc trạng thái và bấm một dòng để xem hành trình, bằng chứng và lịch sử trạng thái ở khung bên phải. |
| Giao dịch | Chọn nhóm giao dịch và lọc theo mã, trạng thái hoặc thời gian. Khung bên phải giữ thao tác ghi nhận yêu cầu hỗ trợ khi giao dịch đủ điều kiện. |
| Người dùng | Tìm tài khoản, lọc theo vai trò hoặc trạng thái và mở hồ sơ. Phân loại khách tiếp tục có trong bộ lọc khi tra cứu khách hàng. |

Trên màn hẹp, hồ sơ trong hàng đợi mở toàn chiều rộng và có nút về danh sách. Các bảng chuyển sang các dòng tự xuống hàng. Khung chi tiết tra cứu dùng chiều rộng sẵn có.

Trong **Tra cứu đơn**, bốn bộ lọc dưới ô tìm kiếm hiển thị số đơn trong
kết quả tra cứu theo mã. **Đang xử lý** gồm cả đơn chờ xác nhận, đã xác nhận,
đã phân công, đang lấy và đang giao. **Làm mới** và **Truy thu hàng hóa**
nằm ở đầu trang. Mở đơn để sao chép mã bằng nút bên cạnh mã đơn. Nếu trình
duyệt chặn clipboard, có thể chọn trực tiếp mã để sao chép. Đóng chi tiết
để về tổng quan và giữ bộ lọc. Trên màn hẹp, mở **Hàng hóa, thanh toán và
thời gian** dưới hành trình để xem thêm.

Trong **Sự cố**, khối **Xử lý đơn** hiện ngay dưới báo cáo khi đơn cần
can thiệp hoặc theo dõi hoàn, bàn giao hàng. Khi trọng tâm là phản hồi,
hội thoại mở sẵn cho người có quyền gửi. **Thông tin đối chiếu** gom
liên hệ, bằng chứng, hành trình GPS, thông tin đơn và lịch sử xử lý.
Khi cần hỏi người báo cáo về
một sự cố mở chưa có người phụ trách, **Nhận và gửi** nhận hồ sơ rồi gửi
phản hồi công khai bằng hai lệnh hiện có. Nếu gửi lỗi sau khi nhận thành
công, bản nháp được giữ, nút đổi thành **Gửi phản hồi** và nhân viên có thể
gửi lại. Nếu người khác nhận trước, hệ thống cập nhật người phụ trách và
khóa gửi. Trường hợp đang hoàn hoặc bàn giao hàng, thanh thao tác nhắc lý do
hồ sơ chưa thể kết thúc. Lỗi tải hoặc cập nhật hồ sơ hiện ngay dưới tiêu đề.

**Sự cố → Hồ sơ mẫu** mở báo cáo kiện hàng quá khổ của đơn `GH-MAU-002`.
Có thể thử trao đổi, xác nhận gỡ tài xế và ghi kết luận trên dữ liệu giả lập
trong bộ nhớ. Hồ sơ mẫu được đặt lại khi đóng. Hai nút **Hồ sơ mẫu** nằm
trong giao diện CSKH đã đăng nhập và dùng chung phiên bản Operations Web.
Trên localhost, hàng đợi mặc định có dòng `GH-MAU-002` gắn nhãn **Mẫu**
để mở trực tiếp. Số lượng trong bộ lọc được tính từ hồ sơ nghiệp vụ.

## Cấu hình và kiểm tra

Dùng cấu hình Operations Web hiện có. Triển khai bản giao diện bằng quy trình phát hành Operations Web hiện hành. Bản này không yêu cầu migration, dependency, biến môi trường hoặc secret mới.

```powershell
cd apps/operations_web
flutter analyze --no-pub lib/features/account_controls lib/features/risk_reports lib/features/support lib/features/support_monitoring lib/features/support_orders lib/features/support_reviews lib/features/support_transactions
flutter test --no-pub test/support_sample_test.dart test/risk_reports_view_test.dart test/support_risk_workspace_test.dart test/risk_report_detail_evidence_test.dart test/risk_intervention_actions_test.dart test/support_review_queue_test.dart test/support_journey_workspace_test.dart test/support_orders_screen_test.dart test/support_transactions_screen_test.dart test/account_controls_test.dart test/customer_dossier_test.dart
```

Nếu một danh sách hoặc hồ sơ tải lỗi, dùng **Thử lại** hoặc nút làm mới trong vùng tương ứng. Trong Giám sát, hành trình có thể thiếu điểm GPS theo thời hạn lưu trữ hoặc tình trạng đồng bộ và giao diện sẽ hiển thị trạng thái tương ứng. Khi cần khôi phục giao diện cũ, phát hành lại phiên bản Operations Web trước.
