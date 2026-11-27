# Sáu tab CSKH trong Operations Web

Mẫu đã duyệt nằm trong [bản xem trước sáu tab](../design/previews/support_tabs.html) và [dự án Stitch](https://stitch.withgoogle.com/projects/14210413675234688454).

| Tab | Luồng thao tác |
| --- | --- |
| Sự cố | Chọn hồ sơ ở hàng đợi để xem nội dung và xử lý bên cạnh. Mở các mục bằng chứng và đối soát khi cần. |
| Đánh giá xấu | Chọn phản ánh hoặc kháng cáo ở hàng đợi. Nút chính theo trạng thái và quyền trên hồ sơ. Bộ lọc bổ sung, đối chiếu và trao đổi mở khi cần. |
| Giám sát | Chọn đơn đã có hành trình lưu trữ. Xem bản đồ, phát lại GPS và mở lịch sử sự kiện ngay dưới bản đồ. |
| Tra cứu đơn | Tìm theo mã đơn, lọc trạng thái và bấm một dòng để xem hành trình, bằng chứng và lịch sử trạng thái ở khung bên phải. |
| Giao dịch | Chọn nhóm giao dịch và lọc theo mã, trạng thái hoặc thời gian. Khung bên phải giữ thao tác ghi nhận yêu cầu hỗ trợ khi giao dịch đủ điều kiện. |
| Người dùng | Tìm tài khoản, lọc theo vai trò hoặc trạng thái và mở hồ sơ. Phân loại khách tiếp tục có trong bộ lọc khi tra cứu khách hàng. |

Trên màn hẹp, hồ sơ trong hàng đợi mở toàn chiều rộng và có nút về danh sách. Các bảng chuyển sang các dòng tự xuống hàng. Khung chi tiết tra cứu dùng chiều rộng sẵn có.

## Cấu hình và kiểm tra

Dùng cấu hình Operations Web hiện có. Triển khai bản giao diện bằng quy trình phát hành Operations Web hiện hành. Bản này không yêu cầu migration, dependency, biến môi trường hoặc secret mới.

```powershell
cd apps/operations_web
flutter analyze --no-pub lib/features/account_controls lib/features/risk_reports lib/features/support lib/features/support_monitoring lib/features/support_orders lib/features/support_reviews lib/features/support_transactions
flutter test --no-pub test/risk_reports_view_test.dart test/support_risk_workspace_test.dart test/support_review_queue_test.dart test/support_journey_workspace_test.dart test/support_orders_screen_test.dart test/support_transactions_screen_test.dart test/account_controls_test.dart test/customer_dossier_test.dart
```

Nếu một danh sách hoặc hồ sơ tải lỗi, dùng **Thử lại** hoặc nút làm mới trong vùng tương ứng. Trong Giám sát, hành trình có thể thiếu điểm GPS theo thời hạn lưu trữ hoặc tình trạng đồng bộ và giao diện sẽ hiển thị trạng thái tương ứng. Khi cần khôi phục giao diện cũ, phát hành lại phiên bản Operations Web trước.
