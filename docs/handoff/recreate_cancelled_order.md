# Bàn giao chức năng: Tạo lại đơn từ đơn đã hủy (có xác nhận & chỉnh sửa trước khi tạo)

## 1. Nghiệp vụ & Quy tắc áp dụng

- **Phạm vi:** Ứng dụng Customer (`apps/customer_app`, triển khai trong `packages/giaohang_mobile`).
- **Điều kiện hiển thị (`canRecreateCustomerOrder`):** Chỉ hiển thị khi `order.status == 'cancelled'` và đơn thuộc chính tài khoản khách hàng hiện tại (`order.customerId == currentCustomerId`). Không áp dụng cho đơn đang xử lý, đã giao, hoàn hàng hoặc quá hạn tìm tài xế (`assignment_timeout`, vốn đã có nút *Tìm lại*).
- **Bản chất dữ liệu:** Luôn tạo **một đơn hàng mới độc lập** (`status = 'pending'`, `id`/`tracking_code` mới, hạn tìm tài xế 15 phút mới, báo giá & ETA tính lại theo `BusinessSettings` hiện hành). Bản ghi đơn đã hủy cũ giữ nguyên để đối soát tài chính, lịch sử trạng thái và hồ sơ CSKH/rủi ro.
- **Luồng Review-first (Xác nhận & chỉnh sửa trước khi tạo):**
  1. Từ điểm vào trên đơn hủy, nạp `OrderRecreateDraft.fromCancelledOrder(order)` và điều hướng tới `/customer/create-order` (truyền draft qua `GoRouterState.extra`).
  2. `CreateOrderScreen` tự tính lại báo giá mới nhất qua `OrderQuoteController`.
  3. Nếu dữ liệu đầy đủ và hợp lệ theo cấu hình hiện hành, mở thẳng `OrderConfirmationScreen` ở chế độ **Xác nhận tạo lại đơn** kèm `OrderRecreateBanner` (hiển thị mã đơn cũ và chênh lệch phí nếu biểu phí thay đổi) cùng các nút **Chỉnh sửa** theo từng nhóm (*Lộ trình*, *Liên hệ / Kiện hàng*, *Thanh toán*).
  4. Khi khách chọn **Chỉnh sửa** một nhóm, màn chuyển về đúng bước tương ứng trong `CreateOrderScreen` đã điền sẵn; bấm **Lưu & Xem lại đơn** sẽ kiểm tra dữ liệu, tự tính lại phí/phụ phí (nếu đổi lộ trình/khối lượng/kích thước) và quay thẳng về màn Xác nhận.
  5. Với đơn cũ thiếu dữ liệu bắt buộc (ví dụ thiếu khối lượng, thiếu nhóm kích thước khi bật phụ phí hàng hóa, thiếu ảnh hoặc vượt hạn mức COD/hàng trả trước mới), màn dừng thẳng tại bước thiếu đầu tiên kèm banner hướng dẫn.
- **Tài chính & Doanh nghiệp:** Không sao chép `businessOwnerId`, `paymentStatus`, `driverId`, `rejectedBy` hay `trafficDemoKey` từ đơn cũ. Luôn tải tư cách Cá nhân / Doanh nghiệp hiện tại qua `loadSenderContact` + `businessWorkspaceProvider`; đơn trả trước luôn yêu cầu xác thực lại (nhập PIN ví hoặc mở phiên VNPAY mới).
- **Ảnh kiện hàng trên R2:** Nếu khách giữ nguyên ảnh kiện hàng cũ (`existingItemImageUrl`), ảnh được xem trước qua `StoredMediaImage` và tái sử dụng trực tiếp object reference khi tạo đơn mới (không re-upload trùng), phù hợp chính sách đọc `order-cargo` của `cloudflare/r2_gateway/src/media.js` và lưu trữ `giaohang-media-private`. Nếu khách thay ảnh mới thì upload ảnh mới lên R2; nếu xóa ảnh thì bắt buộc chọn ảnh mới.

## 2. Điểm vào UI & Thành phần chính

- **Điểm vào:**
  - Chi tiết đơn: `packages/giaohang_mobile/lib/features/customer/screens/order/dialogs/order_detail_sheet.dart` (`OrderRecreateAction`)
  - Lịch sử đơn: `packages/giaohang_mobile/lib/features/customer/screens/order/widgets/order_history_card.dart` & `order_hub_list.dart`
  - Theo dõi đơn: `packages/giaohang_mobile/lib/features/customer/screens/tracking/tracking_screen.dart` & `widgets/tracking_order_hero.dart`
- **Luồng tạo lại & chỉnh sửa:**
  - Model & kiểm tra hợp lệ: `packages/giaohang_mobile/lib/features/customer/screens/create_order/models/order_recreate_draft.dart`
  - Điều phối bước tạo/sửa lại: `packages/giaohang_mobile/lib/features/customer/screens/create_order/create_order_screen.dart` & `packages/giaohang_mobile/lib/core/router.dart`
  - Màn xác nhận & banner: `packages/giaohang_mobile/lib/features/customer/screens/create_order/order_confirmation_screen.dart`, `widgets/order_confirmation_content.dart`, `widgets/order_recreate_banner.dart`, `widgets/delivery_quote_card.dart`
  - Hỗ trợ ảnh cũ: `packages/giaohang_mobile/lib/features/customer/screens/create_order/widgets/cargo_image_picker.dart`, `widgets/order_cargo_sections.dart`

## 3. Cấu hình, Dependencies & Migration

- **Database / Migration:** Không cần migration mới; tái sử dụng nguyên các RPC tạo đơn hiện có (`create_customer_order_v2`, `create_customer_order_with_wallet`, `vnpay-create-order-payment`).
- **Biến môi trường / Secrets / Dependencies:** Không thêm biến môi trường, secret hay package mới.
- **Phần tự động hóa & giới hạn:** Không tự liên kết chéo `source_order_id` trong DB ở phiên bản này (mã đơn cũ chỉ dùng hiển thị ngữ cảnh trong phiên tạo lại). Nếu ảnh đơn cũ trên storage cũ bị xóa thủ công hoặc hỏng link, người dùng có thể bấm **Thay ảnh** trong bước chỉnh sửa thông tin kiện hàng.

## 4. Kiểm tra & Khôi phục

Chạy kiểm tra tập trung trong `packages/giaohang_mobile`:

```bash
cd packages/giaohang_mobile
flutter analyze --no-pub lib/core/router.dart lib/features/customer/screens/create_order lib/features/customer/screens/order lib/features/customer/screens/tracking test/customer_order_recreate_test.dart
flutter test --no-pub test/customer_order_recreate_test.dart test/customer_order_detail_sheet_test.dart test/customer_order_history_test.dart test/customer_tracking_ui_test.dart test/order_confirmation_collection_test.dart test/create_order_form_ui_test.dart
```

**Xử lý sự cố / Khôi phục:**
- Nếu báo giá lại lỗi mạng/OSRM khi mở từ đơn hủy, ứng dụng hiển thị thông báo lỗi và rơi về Bước 1 (đã điền sẵn 2 địa chỉ) để khách bấm thử lại mà không mất dữ liệu.
- Vì không thay đổi schema DB hay RPC, việc rollback chỉ cần hoàn nguyên các thay đổi UI/client mà không ảnh hưởng dữ liệu đơn hàng đang chạy.
