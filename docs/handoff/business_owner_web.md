# Khu điều hành doanh nghiệp trên Web

Chạy Customer App trên Chrome theo cấu hình thường dùng. Khi đăng nhập bằng tài khoản chủ đã hoàn tất hồ sơ doanh nghiệp, `/customer-home` tự mở `/business` trên cùng máy chủ. Trong menu hồ sơ của cổng doanh nghiệp, chọn **Tài khoản GiaoHang** để mở hồ sơ Customer. Các liên kết đơn hàng và theo dõi trong Customer App vẫn khả dụng. Operations Web cũng dùng chung cổng này cho chủ, cùng với lối vào riêng dành cho CSKH và Admin. Nếu môi trường dùng hash, URL có dạng `/#/business`.

| Khu vực | Đường dẫn | Tác vụ |
| --- | --- | --- |
| Tổng quan | `/business` | Sơ đồ isometric, tìm mã đơn/thành viên/chức năng, bốn biểu đồ tổng quan và hoạt động gần đây. Mặc định xem hôm nay theo giờ Việt Nam; có thể đổi kỳ hoặc làm mới. |
| Phòng nhân sự | `/business/members` | Biểu đồ đơn theo nhân viên, thành viên và lời mời. Mời, hủy lời mời, thu hồi quyền và mở danh sách đơn theo nhân viên. Nhân viên nhận lời mời trong Customer App. |
| Trung tâm đơn hàng | `/business/orders` | Biểu đồ thời gian và trạng thái. Bấm thẻ hoặc biểu đồ trạng thái để lọc. Lọc theo kỳ, người tạo, trạng thái và mã vận đơn trên cả tập kết quả; 50 đơn mỗi lượt tải. |
| Phòng tài chính | `/business/finance` | Chi phí, COD theo mốc hoàn tất dịch vụ, số dư khả dụng, lịch sử đối chứng và giao dịch ví. Bộ lọc loại giao dịch và tìm kiếm áp dụng cho toàn kỳ. |
| Báo cáo & Bảng kê | `/business/reports` | Xem chi phí gửi hàng, tiền thu hộ từ đơn đã giao và số đơn theo trạng thái trong khoảng ngày đã chọn. Bảng kê hiển thị mã đơn, ngày ghi nhận, trạng thái, chi phí gửi hàng và tiền thu hộ. Mở một dòng để xem bên thanh toán phí giao. |

Chủ sử dụng khu vực doanh nghiệp với quyền của tài khoản Customer. Nhân viên vẫn tạo, thanh toán và theo dõi đơn trong Customer App theo quyền hiện có. Web giữ chính sách một phiên đang hoạt động của dự án. Khi đăng nhập Web bằng cùng tài khoản, phiên cũ có thể bị đăng xuất.

Web trên điện thoại dùng lưới bấm thay bản đồ rộng, bảng đổi thành danh sách và biểu đồ xếp dọc. Customer App Android/iOS giữ luồng thao tác riêng, với thẻ tổng quan gọn và hình minh họa dùng chung ở lối tắt quản lý.

## Tra cứu trong từng khu vực

Bộ lọc trên Web dùng nhãn phía trên ô nhập và menu mở cạnh ô đang chọn. Có thể mở menu bằng Enter, dùng phím mũi tên để chọn và đóng bằng Escape.

| Khu vực | Cách tra cứu |
| --- | --- |
| Tổng quan | Tìm mã vận đơn trên mọi ngày, email thành viên hoặc tên chức năng ngay cạnh menu Chủ doanh nghiệp. Mã vận đơn tra được cả đơn cá nhân của chính chủ chưa gắn doanh nghiệp. Sơ đồ dẫn đường nằm trước dãy chỉ số. Danh sách gần đây dẫn vào đơn trong cùng kỳ. |
| Nhân sự | Tìm theo tên hoặc email trong mục đang chọn. Hồ sơ hiện lịch sử của lần mời, kể cả lời mời bị từ chối. Số đơn dùng ngày tạo trong kỳ. Chi phí dùng mốc hoàn tất dịch vụ và cách tính chi phí người gửi của bảng kê hiện có. |
| Đơn hàng | Kết quả cập nhật khi nhập mã vận đơn, tên hoặc điện thoại người nhận. Tra mã theo tiền tố, ví dụ `GH-105`, trên lịch sử doanh nghiệp và các đơn cá nhân của chính chủ. Kết quả ghi nhãn **Đơn cá nhân** nếu đơn chưa gắn doanh nghiệp. Bộ lọc kỳ, trạng thái và người tạo áp dụng khi tra tên hoặc điện thoại. Chi tiết có trạng thái, ETA nếu đã được ghi nhận, dòng thời gian, bằng chứng và yêu cầu CSKH. Đơn doanh nghiệp có lối sang đối soát. **Mở bản đồ** hiển thị ngay trong chi tiết đơn của cổng doanh nghiệp. |
| Tài chính | Tìm giao dịch ví và đối chứng theo mã đơn, mã tham chiếu, nội dung hoặc người thực hiện. Nếu kỳ đang xem chưa có kết quả, có thể mở rộng riêng danh sách tra cứu đến 365 ngày gần nhất. Lọc loại giao dịch hoặc một đơn cụ thể. Số dư ví là số hiện tại. COD đã ghi có và chờ ghi có là phần đối chiếu theo sổ ví của các đơn đã giao trong kỳ, kể cả khi bút toán ghi có thuộc kỳ khác. |
| Báo cáo & Bảng kê | Tìm theo mã và lọc người tạo, trạng thái hoặc phương thức thanh toán. Bộ lọc áp dụng cho đơn và biến động ví liên kết với các đơn phù hợp. **Tải kết quả lọc** xuất PDF/Excel từ cùng tập chi tiết đang hiển thị. Các biểu đồ ở đầu trang dùng toàn bộ dữ liệu của khoảng ngày đã chọn. |

## Kiểm tra trước khi demo

1. Trong **Trung tâm đơn hàng**, chọn **Đơn cần xử lý**. Danh sách lấy đơn đang giao quá giờ dự kiến đã lưu và đơn đã duyệt hoàn hoặc đang hoàn, kể cả khi đơn được tạo trước kỳ đang xem. Sau khi đơn chuyển trạng thái, bấm **Làm mới** để cập nhật danh sách.
2. Trong **Phòng tài chính**, chọn kỳ có đơn đã giao rồi bấm **Chờ ghi có**. Danh sách xếp theo ngày giao, đưa đơn giao lâu hơn lên trước. Mỗi dòng cho biết COD phải thu, đã ghi có và còn chờ. Tổng phần còn chờ bằng số tiền trên thẻ. Bấm mã vận đơn để mở chi tiết.
3. Mở bộ chọn khoảng ngày trên Web, chọn hai mốc trên lịch hoặc nhập tay, sau đó bấm **Áp dụng**. Bộ chọn dùng tiếng Việt và hỗ trợ kỳ tối đa 366 ngày.

Hai mục đọc dữ liệu qua quyền chủ doanh nghiệp hiện có. Bộ chọn lịch dùng `flutter_localizations` từ Flutter SDK. Phát hành cùng bản Web theo quy trình hiện hành.

## Nạp ví doanh nghiệp qua payOS

- Trong **Phòng tài chính**, thẻ **Ví doanh nghiệp** hiển thị số dư khả dụng hiện tại. Chọn **Nạp tiền qua payOS**, nhập số tiền hoặc chọn mức có sẵn, rồi mở trang thanh toán để quét QR. Giữ cửa sổ nạp tiền mở để theo dõi xác nhận, hoặc bấm **Làm mới** khi quay lại. Giao dịch đã ghi có xuất hiện dưới loại **Nạp ví** và tìm được bằng mã payOS.
- Chỉ chủ doanh nghiệp tạo được liên kết. Hạn mức đọc từ cấu hình nghiệp vụ `topup_min` và `topup_max`. Liên kết có hiệu lực 15 phút. Trong cùng phiên trang, **Tiếp tục nạp tiền** mở lại liên kết đã tạo. Số dư chỉ tăng khi webhook xác nhận đúng mã, liên kết và số tiền qua API payOS.
- Áp dụng `20261208045014_payos_business_wallet_topup.sql` rồi triển khai `payos-wallet-webhook` và `payos-create-wallet-topup`. Giữ cấu hình JWT của hai hàm theo `supabase/config.toml`. Dùng kênh, webhook và các secret `PAYOS_CLIENT_ID`, `PAYOS_API_KEY`, `PAYOS_CHECKSUM_KEY` đang dùng cho Driver. Có thể đặt `PAYOS_BUSINESS_WALLET_RETURN_URL` để trả về địa chỉ Web chính thức.
- Kiểm tra bằng test cổng Business và hai script trong `supabase/tests` mang tên `payos_business_wallet_topup.sql` và `payos_driver_wallet_topup.sql`. SQL rollback các ghi nhận ví và đối chứng. Giao dịch ngân hàng thật là bước nghiệm thu riêng. Khi cần đối chiếu, tra mã giao dịch payOS trong nhật ký `PAYOS_WEBHOOK_FAILED` hoặc `PAYOS_TOPUP_RECONCILIATION_REQUIRED`. Khi khôi phục bản giao diện trước, giữ webhook mới hoạt động để xử lý các liên kết đã cấp.

## Phát hành bản quản lý

1. Áp dụng `20261206070234_business_portal_management_reads.sql` cho Supabase trước khi phát hành hai app Web. Migration thêm các RPC đọc dành cho chủ doanh nghiệp và cho phép chủ gửi yêu cầu CSKH gắn với đơn của doanh nghiệp. Hạn gửi đối với đơn đã giao là 168 giờ. Yêu cầu dùng bảng, phân quyền và chuỗi hội thoại CSKH hiện có.
2. Chạy `flutter pub get` ở gốc workspace. Bản đồ trong chi tiết đơn dùng `flutter_map`, `latlong2` và nền OpenStreetMap. Chủ mở bản đồ ngay trong cổng doanh nghiệp và có thể làm mới vị trí. Điểm lấy, giao và hoàn lấy từ hồ sơ đơn. Vị trí tài xế xuất hiện khi API hiện có cấp quyền và trả tọa độ. Ảnh bằng chứng dùng cấu hình R2 hiện có qua `GIAOHANG_R2_GATEWAY_URL` và đọc ảnh cũ qua bucket `delivery-proofs` theo quyền đang áp dụng. Nếu ảnh lỗi, thử mở lại để lấy URL mới rồi kiểm tra quyền đơn và cấu hình media.
3. Kiểm tra bằng tài khoản chủ có đơn do nhân viên tạo và một tài khoản ngoài doanh nghiệp. Tạo yêu cầu thử cho đơn còn hạn, đối chiếu bút toán COD và xuất một bảng kê đã lọc. Bản Web trước vẫn đọc được các hợp đồng RPC cũ nếu cần khôi phục giao diện.

Kiểm tra nhanh bằng `flutter test test/business_portal_test.dart` trong `apps/operations_web` và `flutter test test/business_report_test.dart` trong `packages/giaohang_reporting`. Kiểm tra SQL bằng `node tool/business_portal_management_reads_test.mjs <pglite/dist/index.js> supabase/migrations/20261206070234_business_portal_management_reads.sql`. Nếu chưa thấy bản ghi tài chính, kiểm tra kỳ ghi sổ, mục đang mở và bộ lọc đơn.

## Nguồn số liệu và giới hạn

- Số đơn và trạng thái hiện tại lấy theo ngày **tạo đơn** trong giờ Việt Nam. Đơn hoàn hàng gồm đã duyệt hoàn, đang hoàn và đã hoàn. Các truy vấn đọc theo `orders.business_owner_id` và RLS. Trang Tổng quan đọc theo yêu cầu, làm mới khi mở lại hoặc bấm nút làm mới.
- Biểu đồ chi tiết Nhân sự và Đơn hàng đọc tối đa 5.000 bản ghi gọn trong kỳ; nếu vượt giới hạn, chọn kỳ ngắn hơn. Bộ lọc danh sách đơn vẫn hoạt động độc lập. Tra mã vận đơn của chủ dùng quyền đọc đơn hiện có và chỉ mở rộng thêm đơn có `customer_id` là chính chủ khi `business_owner_id` còn trống. Thành viên tìm được theo email hoặc tên nếu có trong dữ liệu đã tải.
- Chi phí dịch vụ do người gửi chịu và COD của đơn đã giao dùng dữ liệu từ báo cáo hiện có, theo mốc hoàn tất dịch vụ trong kỳ. Tổng quan và Tài chính chỉ tính đơn có `business_owner_id` của workspace. Dòng giao dịch ví dùng thời điểm ghi nhận của giao dịch và có thể thuộc kỳ khác. COD là tiền thu hộ. Bảng kê chung vẫn giữ cách đọc lịch sử trước khi có workspace theo [bàn giao bảng kê](customer_business_reporting.md).
- Trong bảng kê của chủ, mở đơn hoặc tab **Giao dịch tiền** để đối chiếu số đã thanh toán, thực tế đã hoàn vào ví và số đã chi sau hoàn. Ví dụ bút toán thu 15.450 đ và bút toán hoàn 450 đ cho ra 15.000 đ. Các số tiền giao dịch lấy theo ngày ghi sổ và bộ lọc đang chọn. Nếu khoản hoàn ở ngày khác, mở rộng khoảng ngày để xem cả hai bút toán. PDF/Excel của cổng chủ có cùng tổng dòng tiền. Các màn hình dùng chung của vai trò khác vẫn dùng định dạng mặc định.
- Thành viên và lời mời dùng `get_business_workspace` và `business_membership_command`. Hoạt động gần đây, sổ giao dịch doanh nghiệp và đối chứng dùng `get_business_activity`. Báo cáo dùng `get_customer_business_report` qua `giaohang_reporting`.
- Nếu chỉ số lỗi, Web hiển thị dấu gạch và nút làm mới. Nếu thiếu dữ liệu đối chứng lịch sử, Web hiển thị dấu gạch. Tiếp tục dùng luồng hỗ trợ hiện có trong Customer App để gửi yêu cầu đối soát.

## Chạy, triển khai và kiểm tra

```powershell
flutter pub get
Push-Location packages/giaohang_mobile
flutter test test/mobile_app_separation_test.dart
Pop-Location
Push-Location apps/operations_web
flutter test test/business_portal_test.dart test/support_router_test.dart test/operations_app_router_lifecycle_test.dart
Pop-Location
```

Customer App và Operations Web dùng chung package nội bộ `giaohang_business`. Sơ đồ và icon chỉ số Web nằm trong `packages/giaohang_business/assets/business/`. Bộ hình bốn phòng nằm trong `packages/giaohang_design/assets/business/room_icons.webp`. Tên phòng, chỉ số và vùng bấm là widget Flutter. Nếu đang chạy Flutter từ trước thay đổi dependency, dừng tiến trình và chạy lại Customer App từ điểm vào hiện có. Triển khai bằng quy trình build của app đang dùng. Phần này dùng cấu hình, biến môi trường, secret, migration, Edge Function và lưu trữ hiện có. Các migration doanh nghiệp đã áp dụng được liệt kê trong [bàn giao workspace](business_workspace.md).

Nghiệm thu trên môi trường thử nghiệm bằng tài khoản chủ có đơn, giao dịch và lời mời. Đối chiếu kỳ hiển thị theo UTC+7, trạng thái trả hàng và dòng ví. Kiểm tra cả tài khoản nhân viên/cá nhân và CSKH/Admin. Nếu biểu đồ hoặc chỉ số không tải, thử làm mới rồi kiểm tra tài khoản, hồ sơ, RPC và policy đã nêu. Để khôi phục, phát hành lại bản Web trước thay đổi. Dữ liệu và các hoạt động đã ghi nhận vẫn nằm ở backend.
