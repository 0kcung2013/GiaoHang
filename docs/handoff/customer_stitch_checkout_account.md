# Customer · Tạo đơn và Tài khoản theo mẫu Stitch

- [Tạo đơn](../design/previews/stitch_customer/create_order/index.html) gồm chọn
  điểm và địa chỉ, báo giá, nhập thông tin, thanh toán, kiểm tra đơn và kết quả
  đặt đơn. Các mẫu thanh toán bao gồm COD, Ví và VNPAY.
- [Tài khoản](../design/previews/stitch_customer/account/index.html) gồm hồ sơ,
  loại khách hàng, địa chỉ, Ví chính, lịch sử và chi tiết giao dịch, rút tiền
  mô phỏng, bảo mật và PIN, đăng xuất, yêu cầu hỗ trợ.
- Các màn Flutter nằm ở `packages/giaohang_mobile/lib/features/customer/screens`.
  Luồng PIN nằm trong `features/customer/wallet_pin`. Bảng màu và bán kính
  dùng chung nằm trong `packages/giaohang_design/lib/src/app_theme.dart`.

## Dữ liệu và cấu hình

Không cần thiết lập biến môi trường, secret, dependency hay migration mới.
Dùng cấu hình Customer hiện tại theo README. Thời gian giao trước khi có
tài xế dùng trạng thái chờ và thông tin hệ thống đang có. Ví hiển thị số dư
khả dụng, tổng đã nhận và trạng thái của từng giao dịch theo dữ liệu hiện có.
Luồng rút tiền mô phỏng không tạo giao dịch. Nút sửa, lưu, hủy, tìm lại tài xế
và thanh toán gọi các hành động hiện có.

## Thông báo hỗ trợ

Nút chat nổi mặc định ẩn và xuất hiện khi có phản hồi CSKH chưa đọc. Khách có
thể xem lại hội thoại từ **Thông báo** hoặc **Tài khoản → Yêu cầu hỗ trợ**.
Chi tiết triển khai và kiểm tra nằm trong [luồng thông báo dùng chung](driver_ui_stitch_rollout.md#icon-chat-nổi-cskh-trên-customer-và-driver).

## Kiểm tra

Từ `packages/giaohang_mobile`, chạy kiểm tra tập trung.

```powershell
flutter analyze --no-pub lib/features/customer/screens/create_order lib/features/customer/screens/account lib/features/customer/wallet_pin lib/features/customer/business/widgets/business_workspace_links.dart lib/features/customer/widgets/order_assignment_status_card.dart
flutter test --no-pub test/create_order_form_ui_test.dart test/create_order_payment_step_test.dart test/create_order_required_fields_test.dart test/address_picker_ui_test.dart test/address_picker_controller_test.dart test/traffic_demo_selection_test.dart test/order_confirmation_action_state_test.dart test/order_confirmation_collection_test.dart test/customer_order_wallet_panel_test.dart test/customer_account_ui_test.dart test/customer_wallet_ui_test.dart test/customer_wallet_pin_ui_test.dart test/customer_support_inbox_ui_test.dart
```

Khi cần quay lại giao diện trước, hoàn tác thay đổi UI và test tương ứng trong
cùng lần triển khai. Giữ các token dùng chung nếu màn khác đã tham chiếu.
