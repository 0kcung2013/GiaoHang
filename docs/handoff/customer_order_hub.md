# Danh sách và chỉnh sửa đơn khách hàng

Triển khai ngày 2026-11-20 tại `packages/giaohang_mobile/lib/features/customer/screens/order/`.

## Luồng sử dụng

- Thẻ đang xử lý giữ mã đơn, trạng thái, tên hàng, hai địa chỉ, người nhận và tổng tiền.
  Ảnh và mô tả dài đọc trong chi tiết. Toàn thẻ mở luồng chi tiết hiện có.
- Danh sách đang xử lý và lịch sử tải **5 đơn mỗi trang từ backend**, sắp xếp theo
  `created_at DESC, id DESC`. Thanh dưới hiển thị phạm vi, tổng số, trang trước/sau.
  Đổi từ khóa, tab hoặc bộ lọc đưa về trang đầu; tìm kiếm chờ 300 ms sau lần gõ cuối.
  Backend đếm toàn bộ kết quả, không phụ thuộc giới hạn 1.000 dòng của REST.
- Bấm thẻ → **Chỉnh sửa** trong chi tiết. Chỉ sửa `pending`/`confirmed`, chưa có tài xế
  nhận và chưa lấy hàng. Server khóa dòng và kiểm tra lại ngay khi lưu.
- Sửa tên/số điện thoại người nhận, tên/mô tả hàng, ghi chú; chọn lại điểm lấy/giao
  bằng bộ chọn địa chỉ hiện có, gồm bản đồ, tìm kiếm và địa chỉ đã lưu.
- Đổi tọa độ phải bấm **Tính lại phí**, đọc phí giao, phí dịch vụ và tổng mới rồi lưu.
  Lỗi hoặc phiên bản đơn cũ giữ nguyên form để người dùng đọc và xử lý.
- Sửa liên hệ, hàng hóa hoặc ghi chú có thể lưu ngay khi giữ nguyên điểm lấy/giao.
  App chỉ gửi những trường địa chỉ hoặc tọa độ đã đổi. RPC giữ tọa độ gốc của
  các trường được bỏ qua, kể cả khi tọa độ hiển thị đã được làm tròn qua JSON.
- Khi bàn phím mở, nút lưu chuyển vào vùng cuộn để form dùng được trên màn hình ngang.
  Lưu thành công đóng form, cập nhật chi tiết/danh sách; không thêm toast thành công.

## Hợp đồng và giới hạn

- `list_customer_order_page` là `SECURITY INVOKER`, yêu cầu `auth.uid()` đúng khách hàng
  và tiếp tục dùng RLS `orders` hiện có. Tìm kiếm mã đơn, địa chỉ và người nhận theo
  chuỗi thực; `%` không trở thành wildcard. Khoảng ngày dùng cận đầu bao gồm/cận cuối
  không bao gồm, client gửi mốc UTC theo ngày địa phương.
- `update_customer_order` là lệnh `SECURITY DEFINER` có `search_path=''`, whitelist
  trường, xác thực chủ đơn, membership doanh nghiệp còn hiệu lực, tài khoản còn hoạt
  động, trạng thái và `updated_at`. Client không truyền chủ đơn, tài xế hay số tiền chốt.
- Lộ trình được client lấy từ OSRM; mất route phải thử lại, không tự dùng khoảng cách
  chim bay cho lần sửa. Server kiểm tra phạm vi tọa độ/khoảng cách và tính lại phí theo
  **snapshot chính sách của đơn**, giữ các tỷ lệ phí sàn cũ. Khoảng cách quote vẫn là
  dữ liệu từ client, tương tự luồng tạo đơn; chưa có xác minh OSRM độc lập phía server.
  Đơn cũ chưa có snapshot dùng công thức legacy ở cả Flutter và SQL, gồm bậc giá sau 10 km.
- Đơn tiền mặt chưa yêu cầu thanh toán được cập nhật phí và các khoản thu/thực nhận
  trong cùng transaction. Trigger tài chính chỉ cho ngoại lệ trong phạm vi RPC này;
  hết lệnh thì khôi phục phạm vi cũ.
- Phí đơn ví/VNPAY giữ nguyên hợp đồng: có thể sửa liên hệ và đổi vị trí nếu phí
  không đổi. Nếu phí thay đổi, UI/server chặn và hướng dẫn hủy/tạo đơn mới. Chưa có
  luồng thu thêm/hoàn chênh lệch khi sửa. Không thay đổi thanh toán, COD, giá trị hàng,
  loại/kích thước/cân nặng hàng hoặc ảnh trong form này.
- Đổi vị trí gỡ lời mời/quote cũ, xóa ETA cũ và gọi lại `request_road_dispatch(order_id)`
  hiện có. Không thay tiêu chí xếp hạng, số ứng viên, cửa sổ tìm, danh sách từ chối hay
  điểm vi phạm. Việc gỡ lời mời do sửa đơn không tính là tài xế từ chối.
- Mỗi lần sửa có `order_status_logs.details` lưu giá trị trước/sau và phí cũ/mới;
  `description` chỉ chứa câu nghiệp vụ đọc được. Không tạo bảng mới, không đổi GPS/R2.

## Đối soát quãng đường khi đặt đơn

- Màn đặt đơn thành công ghi **Lấy → giao**: khoảng cách của tuyến dùng để báo
  phí, không bao gồm chặng tài xế đến điểm lấy. Nhãn được làm rõ ngày 2026-11-21.
- Lời mời tài xế ghi **Tổng 2 chặng**, gồm **Đến điểm lấy** + **Lấy → giao**.
  Khi đối soát hai app, kiểm tra cùng mã vận đơn rồi so sánh chặng **Lấy → giao**;
  tổng hành trình tài xế có thể lớn hơn vì có thêm chặng đến lấy hàng.
- Thay đổi nhãn chỉ cần cập nhật Customer App/hot reload phiên phát triển;
  không có migration, dependency, biến môi trường hay secret mới.

## Setup / triển khai

Các migration đã áp dụng vào project Supabase đã liên kết:

1. `20261120121738_customer_order_edit.sql`: RPC, guard và cột audit trên nhật ký.
2. `20261120122621_customer_order_pagination.sql`: RPC phân trang và index theo khách/ngày/ID.
3. `20261120123036_harden_customer_order_edit.sql`: kiểm tra tài khoản và sửa câu mô tả audit.
4. `20261120123425_protect_customer_order_edit_audit.sql`: chặn client giả mạo audit chỉnh sửa.

Chạy migration trước khi cập nhật Customer App. Không có dependency, biến môi trường,
secret, bucket hay Edge Function mới. Cần OSRM và pipeline dispatch hiện có hoạt động.
Hot restart phiên Flutter để cập nhật code/provider; không cần tạo lại tài khoản.
Với bản sửa lưu thông tin hàng hóa và liên hệ, chỉ cần cập nhật Customer App trên
backend đã có `update_customer_order`.

## Kiểm tra và xử lý sự cố

Từ `packages/giaohang_mobile`:

```sh
flutter analyze --no-pub lib/features/customer/screens/order lib/core/providers/customer_providers.dart
flutter test --no-pub test/customer_order_card_test.dart test/customer_order_history_test.dart test/customer_order_pagination_test.dart test/customer_order_edit_test.dart test/customer_order_detail_sheet_test.dart
```

SQL hồi quy chạy bằng kết nối quản trị và tự rollback fixtures:
`supabase/tests/customer_order_edit.sql`, `supabase/tests/customer_order_pagination.sql`.
Phân trang kiểm tra với 1.006 đơn; sửa đơn kiểm tra quyền, phiên bản cũ, sau nhận đơn,
quote, phí sàn, tiền mặt, snapshot ví/VNPAY, audit và gỡ lời mời. Khi chạm vào điều phối,
chạy `node tool/check_fast_dispatch.mjs` cùng SQL regression trong `fast_road_dispatch.md`.

Đã đạt analyze tập trung, 36 kiểm thử Flutter của năm file ở trên; sau đó kiểm tra lại
10 bài trong file sửa đơn khi bổ sung style nhãn và quote legacy. Tổng hiện tại là
37 bài. 46 bài Node và bảy script SQL (hai script mới, năm script điều phối) đạt,
fixture rollback và không còn tài khoản fixture. Đã xem render danh sách/form ở 390px,
kiểm tra 320px, landscape, bàn phím và text scale 160% bằng widget tests. Chưa kiểm tra
end-to-end trên phiên app đang mở hoặc thiết bị thật; không chạy full suite/build.
Ảnh render: `artifacts/customer_orders_compact_390.png`, `artifacts/customer_order_edit_390.png`.

- `ORDER_EDIT_STALE`: đóng form và mở lại; không tự ghi đè thông tin mới.
- `ORDER_EDIT_LOCKED`: tải lại đơn, dùng thông tin tài xế đã nhận; không cố sửa trực tiếp bảng.
- `ORDER_EDIT_PAID_FEE_LOCKED`: giữ đơn cũ hoặc hủy/tạo lại qua luồng hoàn tiền hiện có.
- Lỗi RPC không tồn tại: kiểm tra migration trên đúng project trước khi chạy lại client.
- Chưa tìm được đường: kiểm tra kết nối OSRM và chọn điểm nằm trên tuyến đường hợp lệ.
- Danh sách lỗi: thử lại/kéo làm mới; kiểm tra session, RPC và quyền SELECT `orders`.

Có thể khôi phục giao diện bằng bản Customer App trước thay đổi, giữ migration và audit.
Muốn tắt riêng chỉnh sửa, thu hồi quyền `EXECUTE` của RPC bằng một migration mới; không
xóa audit hay tắt trigger tài chính. Không chạy full suite/build phát hành cho thay đổi này.
