# Driver: mở thẳng hành trình hoàn hàng

Khi tài xế mở một nhiệm vụ hoàn đã được CSKH duyệt (`approved`), màn hoàn
chuẩn bị lộ trình rồi tự gọi `start_order_return` qua repository hiện có.
Không còn bước “Gạt để hoàn hàng”. Nhiệm vụ đã `returning` không gọi lại bước
bắt đầu khi mở lại màn hình. RPC hiện có kiểm tra tài xế được phân công,
khóa bản ghi, xử lý gọi lại và giữ nhật ký/notification chuyển trạng thái.

Nếu bắt đầu thất bại, giữ trạng thái đã duyệt, hiển thị lỗi và khóa xác nhận
trả hàng. Nút cập nhật thử lại cùng thao tác; không tự coi là đã bắt đầu và
không ghi trạng thái thành công chỉ ở client.

Màn chi tiết chỉ có một thanh **Gạt đã trả hàng**. Chỉ bật khi nhiệm vụ đang
hoàn và tải dữ liệu xong. Giữ hành vi mở sheet ảnh trước khi đến nơi; chỉ cho
hoàn tất khi kiểm tra lại vị trí trong bán kính 150 m. Vẫn yêu cầu ảnh bằng
chứng, tên người nhận và RPC xác nhận hoàn.
Giữ hủy hoàn/giao lại theo quyền hiện có. Tab Điểm giao chỉ để tham khảo địa
chỉ giao ban đầu; không còn thanh gạt giao thành công bị khóa.

UI dùng token Driver thông qua `MobileUiStyle`: nền sáng, chữ navy, nút cam,
thẻ địa chỉ trắng và thanh hành động dưới cùng. Thông tin hàng hóa, ghi chú,
hướng dẫn CSKH và phí hoàn được giữ. Màn nhỏ/cỡ chữ lớn có thể cuộn nội dung
và thanh hành động, không ép nội dung trong chiều cao cố định.

## Setup / deploy

- Thay đổi Flutter; không thêm dependency, secret, migration hoặc Edge Function.
- Backend cần các RPC hoàn hàng đã triển khai (`start_order_return`,
  `confirm_order_return`, các RPC hủy hoàn hiện hành). Không sửa schema hay
  quy tắc thanh toán, GPS/R2 hoặc phân công tài xế.
- Mở màn tự chuyển trạng thái nghiệp vụ; **không tự chạy mô phỏng GPS**.
  Nút Start trên bản đồ và luồng vị trí thực tế giữ nguyên.
- Nếu hành trình chưa mở được, kiểm tra mạng, nhiệm vụ còn hiệu lực và tài xế
  còn được phân công rồi dùng nút cập nhật. Không bỏ kiểm tra server để khắc phục.

## Kiểm tra

Từ `packages/giaohang_mobile`:

```sh
flutter test test/return_navigation_resume_test.dart test/driver_return_ui_test.dart test/return_completion_guard_test.dart
```

Kiểm tra mở nhiệm vụ approved không cần gạt, lỗi bắt đầu/thử lại, mở lại nhiệm
vụ returning, Start mô phỏng, khôi phục GPS, hủy hoàn, bằng chứng và xác nhận
tại điểm trả. UI kiểm tra 390×844, 320×568 và ngang 844×390, cỡ chữ tới 160%.
Đặt `CAPTURE_RETURN_UI_DIR` để lưu ảnh render kiểm tra; đây là widget test,
không thay thế kiểm tra GPS/camera trên điện thoại thật.
# Luồng bằng chứng cập nhật

Luồng xác nhận ảnh và chữ ký mới, tab Đơn hoàn của CSKH và thứ tự triển khai
được mô tả tại [return_disputes.md](return_disputes.md).
