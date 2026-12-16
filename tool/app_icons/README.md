# Biểu tượng Giao Hàng

![Ba biểu tượng ở kích thước lớn, dạng tròn và favicon](../../docs/design/previews/app_icons.png)

| Nguồn | Ứng dụng | Nền tảng |
| --- | --- | --- |
| `customer.svg` | Khách hàng | Android, iOS, web |
| `driver.svg` | Tài xế | Android, iOS, web |
| `operations.svg` | Vận hành | Web |

Các app dùng trực tiếp tài nguyên đã xuất trong `apps/`. Chỉ cần Node.js và
Sharp khi thay thiết kế. Từ thư mục gốc, chạy hai lệnh sau với Node.js 22.

```sh
npm install --prefix tool/app_icons --no-save --no-package-lock sharp@0.34.5
node tool/app_icons/generate.mjs
```

Giữ khung SVG 256 × 256, phần `defs` và hình chữ nhật `id="background"` trước
phần hình chính. Lệnh xuất cả logo đăng nhập tài xế ở
`packages/giaohang_mobile/assets/images/driver_auth_mark.png`
và ghi đè 65 PNG theo danh sách trong `Contents.json` của
iOS, `manifest.json` của web, favicon và năm mật độ Android. iOS dùng ảnh
vuông không có kênh alpha. Web có bản thu nhỏ phần hình chính cho chế độ
`maskable`.

Android 8 trở lên dùng `mipmap-anydpi-v26/ic_launcher.xml` ghép lớp hình
trong suốt với nền chuyển màu. Khi đổi màu nền SVG, cập nhật cả
`android/app/src/main/res/drawable/ic_launcher_background.xml` trong app
tương ứng. Giữ hình chính trong vòng tròn đường kính 66 dp ở tâm lớp 108 dp.
Android cũ dùng PNG bo góc ở `mipmap-*`.

Sau khi đổi hình, kiểm tra ở kích thước nhỏ, mặt nạ tròn và vuông bo góc.
Cập nhật ảnh xem trước trong tài liệu này riêng. Phát hành cùng bản app hoặc
bản web kế tiếp. Nếu còn thấy icon cũ, kiểm tra bản cài trên máy, tải lại
trang bỏ qua cache hoặc ghim lại lối tắt web. Để hoàn tác, khôi phục SVG,
XML và PNG cùng phiên bản rồi đóng gói lại.
