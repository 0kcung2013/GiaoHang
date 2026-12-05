# Âm báo lời mời tài xế

Khi `DriverIncomingOfferHost` hiển thị lời mời hợp lệ, phát chuông
`packages/giaohang_mobile/assets/audio/driver_invitation.wav` theo vòng lặp
3 giây (âm chuông khoảng 1,4 giây, phần còn lại là khoảng nghỉ).
Giữ rung một lần khi xuất hiện lời mời mới. Cập nhật lại cùng lời mời không
tạo player mới hoặc khởi động lại chuông.

Chuông dừng khi nhận/chuyển đơn thành công, lời mời bị thu hồi hoặc hết hạn,
đăng xuất hoặc host bị tháo. Lỗi nhận/chuyển đơn vẫn giữ chuông nếu lời mời
còn hiệu lực. Hạn dùng đồng hồ server đã hiệu chỉnh của luồng lời mời hiện có.
Không thay đổi tìm/phân công tài xế, giới hạn chuyển đơn hay RPC.

## Setup và triển khai

- Dependency mới: `audioplayers: 6.5.1`, khóa dependency trong `pubspec.lock`.
- Chạy `flutter pub get` từ workspace và khởi động lại app hoàn toàn để đăng ký
  native plugin; hot reload không đủ sau lần thêm plugin đầu tiên.
- Asset đã khai báo trong pubspec của `giaohang_mobile`, dùng đường dẫn package
  để cả app mobile nạp đúng. Không có migration, biến môi trường hay secret mới.
- Player dùng `ReleaseMode.loop`; lệnh start/stop/dispose được xử lý nối tiếp
  để việc nạp âm thanh trả về chậm không bật chuông lại sau khi lời mời kết thúc.

## Giới hạn và kiểm tra

Âm báo này dành cho app đang mở. Khi app chuyển nền/inactive, chuông dừng;
khi quay lại, chỉ reo tiếp nếu lời mời còn hạn. Chưa bổ sung push notification
hoặc âm báo lúc app bị hệ điều hành đóng. Âm lượng/mute vẫn do thiết bị quản lý.
Web có thể chặn autoplay cho đến khi người dùng tương tác/cho phép âm thanh;
lỗi phát âm thanh không chặn thao tác nhận/chuyển đơn.

Chạy tại `packages/giaohang_mobile`:

```sh
flutter test test/driver_offer_sound_test.dart test/driver_incoming_offer_host_test.dart
```

Các test kiểm tra loop, cập nhật trùng, nhận/chuyển/hết hạn, lỗi thao tác,
đóng host, lifecycle, và nạp âm thanh chậm. Test dùng player giả; cần nghe thử
trên Android/iOS đích để xác nhận âm lượng, phát file và hành vi audio focus.
Nếu không nghe được: kiểm tra âm lượng, khởi động lại app sau `pub get`, kiểm tra
asset trong bản build và log `[DriverOfferSound]`. Nếu cần tắt tạm tính năng,
bỏ lời gọi `_sound.start()` trong host; không can thiệp dữ liệu lời mời.

API tham khảo: [audioplayers ReleaseMode](https://pub.dev/documentation/audioplayers/latest/audioplayers/ReleaseMode.html).
