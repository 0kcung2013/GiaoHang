# Digital Twin cho CSKH

**Công việc (`/support-home`).** Mở mặc định ở **Toàn cảnh**. Các chỉ số, bản đồ
và danh sách theo cùng bộ lọc khu vực và mốc quan sát. Chọn chỉ số để lọc theo
hạn phản hồi. Trên bản đồ toàn quốc, một khối có số biểu diễn nhóm hồ sơ của
khu vực. Chọn khối để thu hẹp khu vực. Chọn hồ sơ để xem các mốc đã ghi nhận,
rồi chọn **Mở hồ sơ** để chuyển sang chế độ **Xử lý hồ sơ**.

- Mốc quan sát mặc định là hiện tại, trong khoảng 24 giờ. Có thể chọn 7 ngày.
  Thanh thời gian dùng thời điểm tạo, phản hồi đầu tiên và chuyển Admin của
  các hồ sơ hiện đang mở. Các chỉ số ở mốc quá khứ được tính trên tập hồ sơ
  này. Biểu đồ hiển thị số mốc đã ghi nhận theo từng khoảng thời gian trong
  khu vực đang chọn. Trạng thái phản hồi tại mốc dựa vào hạn phản hồi và thời
  điểm phản hồi đầu tiên, không phát lại GPS hay tái dựng hàng đợi đã đóng.
- Vị trí là điểm lấy có trong bản chụp Giám sát, ghép theo hồ sơ rồi đến mã đơn.
  Hồ sơ thiếu vị trí vẫn xuất hiện trong danh sách toàn quốc và trong khu vực
  **Chưa có tọa độ**. Tab **Xử lý hồ sơ** giữ hội thoại đang mở khi đổi chế độ.
- Dashboard dùng luồng đọc hồ sơ và RPC Giám sát hiện có. Không cần cấu hình,
  secrets hoặc migration bổ sung. Phát hành cả `digital_twin/`, gồm `work.html`
  và các file tĩnh đi kèm. Khi báo gián đoạn, chọn **Làm mới** để tải lại hồ sơ
  và bản chụp vị trí. Nếu khung trống, kiểm tra HTTP 200 cho `work.html` và
  các script trong trang.

Vào **Giám sát** trong menu CSKH hoặc mở `/support-monitoring` để mở **Trung tâm điều hành CSKH** (`digital_twin/command_center.html`). Chọn **Kho hành trình**
để xem lịch sử (`?view=archives`). Liên kết `?order=<id>` mở hành trình của đơn.
Đường dẫn cũ `/support-digital-twin` chuyển về tab Giám sát.
Dashboard dùng RPC chỉ-đọc `public.support_dashboard_snapshot(p_range)` (`today` | `7d` | `30d` | `all`, mặc định `all`), đăng ký Supabase Realtime trên 4 bảng (`orders`, `support_tickets`, `risk_reports`, `case_messages`, debounce 2,5 giây) kèm fallback polling mỗi 30 giây và khi bấm **Làm mới**. Thời điểm chốt số liệu do server cấp, mọi mốc giờ hiển thị theo `Asia/Ho_Chi_Minh` (GMT+7). Không hiển thị PII công khai trên màn tổng quan; chi tiết liên hệ chỉ mở khi bấm mở hồ sơ đầy đủ.

## Dữ liệu và cách đọc

- Tổng tài xế hoạt động gồm tài xế Online đã duyệt có tài khoản hoạt động và tài xế đang giữ đơn, mỗi người tính một lần. GPS cũ hoặc thiếu vẫn tính vào tổng; tọa độ thiếu vào nhóm riêng.
- Tài xế bận là tài xế đang giữ ít nhất một đơn đã phân công, đang lấy, giao,
  giữ để xử lý rủi ro hoặc hoàn. Tài xế sẵn sàng đã duyệt, bật nhận đơn, có
  vị trí hợp lệ gần đây (3 phút), có quyền hoạt động và hết thời hạn khóa nhận
  đơn. Chỉ số khu vực dùng để theo dõi cung cầu. Điều phối từng đơn còn có
  các điều kiện về khoảng cách, vùng hoạt động, ví và loại đơn.
- Đơn chờ nhận đã đủ điều kiện thanh toán, chưa có tài xế và còn trong hạn
  tìm tài xế. Một người có
  thể giữ nhiều đơn nên số đơn có tài xế được đếm riêng với số tài xế bận.
- Bấm vào vùng trên bản đồ toàn quốc hoặc chọn một trong 34 tỉnh, thành để chuyển sang **chế độ tách riêng địa giới tỉnh**: camera phóng mượt ~420 ms vào vùng đất liền chính, làm mờ rồi ẩn sạch 33 tỉnh/thành còn lại và đùn nổi khối địa giới 3D của tỉnh được chọn, kèm ô định vị **Toàn quốc** góc trái dưới và ô **Toàn địa giới / Đảo** góc phải dưới khi tỉnh có hải đảo xa bờ (ví dụ Côn Đảo của TP. Hồ Chí Minh). Đồng thời, **dải 6 KPI đầu trang và toàn bộ các biểu đồ xung quanh** (nguồn lực đội xe tỉnh, sóng kép 24h, cột & đường xu hướng khung giờ cao điểm, mật độ cụm nội tỉnh, 5 huy hiệu lục giác trạng thái, vòng Donut cơ cấu 3 chế độ, Radar chất lượng 5 trục & đồng hồ vòng cung SLA/Đội xe, Top 5 loại hàng, bảng đơn/hồ sơ và cảnh báo trực tiếp) tự động tính lại theo các bản ghi thuộc tỉnh trong bản chụp. Bấm **← Toàn quốc (Esc)**, ô mini-map, vùng trống ngoài địa giới hoặc phím `Esc` để quay về toàn quốc. Đơn hàng phân theo điểm lấy, tài xế theo GPS cuối. Dashboard kiểm tra điểm nằm trong đa giác đã giản lược; điểm sát biên có thể được phân khác bản đồ gốc. Điểm ngoài địa giới và bản ghi thiếu tọa độ có nhóm riêng.
- Nút **Bản đồ 3D** mở toàn địa giới của tỉnh, thành đã chọn. Dữ liệu đường, nước
  và công trình được tải theo khung nhìn và mức zoom từ OpenFreeMap. Công trình
  hiện ở mức zoom chi tiết tùy dữ liệu OpenStreetMap. Các KPI tiếp tục lọc theo tỉnh.
- Đa giác cấp tỉnh đóng gói trong `digital_twin/provinces.js`, giản lược
  ở ngưỡng 0,0012 độ từ Vietnamese Provinces Database, bản
  [8b78ba5](https://github.com/thanglequoc/vietnamese-provinces-database/tree/8b78ba5118715e1fa81769286724db79346abf52/json/geojson).
  Giấy phép kèm theo ở `provinces-license.txt`.
- Biểu đồ 30 phút dùng sáu khoảng 5 phút theo giờ server, đếm đơn mới tạo và
  đơn có nhật ký nhận/phân công trong cửa sổ. Mỗi đơn nhận lại trong cửa sổ
  được tính ở lần gần nhất. Biểu đồ và bốn chỉ số đầu trang lọc theo vùng đang chọn.
- Danh sách khu vực xếp theo số tài xế hoặc đơn, tùy lớp bản đồ. Khối **Tra cứu
  hành trình** dưới bản đồ tìm theo mã đơn trong khu vực đang xem. Có thể bỏ qua
  dấu gạch và nhấn Enter khi chỉ còn một kết quả. Bộ lọc chỉ liệt kê tài xế có
  đơn trong khu vực và dùng mã ngắn từ bản chụp dữ liệu. Chọn điểm đơn trên bản
  đồ đưa đơn đó lên đầu kết quả. **Xem hành trình** và **Tra lịch sử** mở cùng
  kho GPS theo đơn. Đơn đang chờ phân công lại có thể còn bản ghi GPS trước đó.
  Dùng **Kho hành trình** để tra các đơn cũ.
- Địa giới và nền quốc gia dùng tài nguyên cục bộ. Lớp chi tiết cần HTTPS tới
  `tiles.openfreemap.org` (TileJSON `/planet`, vector tiles theo mẫu URL do nguồn trả về).
  CSP của trang phải cho phép host này trong connect-src. Không cần API key.
  Khi nguồn lỗi, địa giới và điểm nghiệp vụ vẫn được vẽ. Kiểm tra mạng, CSP và thử
  **Làm mới** sau 15 giây. Bộ giải mã MVT đóng gói cùng web dùng
  @mapbox/vector-tile 2.0.4 và pbf 4.0.1; giấy phép ở vector_decoder.LICENSE.txt.

## Cài đặt và phát hành

**Giám sát hành trình trong hồ sơ CSKH.** Trong đơn liên kết, mở **Giám sát
hành trình** để xem tóm tắt phân công, GPS thực tế và mốc trạng thái. Màn
rộng đặt bản đồ cạnh mốc trạng thái. Khung hẹp xếp theo chiều dọc và cuộn về
bản đồ khi chọn mốc. Mốc trạng thái chọn mẫu GPS gần nhất theo thời gian.
Kéo thanh mẫu để xem từng vị trí, dùng **Về mẫu GPS cuối** để tới mẫu cuối
và **Xem toàn hành trình** để căn lại khung bản đồ. Ghim kiện hàng xanh lục
đánh dấu điểm lấy, ghim ngôi nhà xanh dương đánh dấu điểm giao, chấm cam là
mẫu đang xem. Đường GPS giữ nguyên các khoảng gián đoạn của dữ liệu.

Hai ghim WebP nền trong suốt nằm tại `apps/operations_web/assets/journeys/`,
được Flutter đóng gói theo `pubspec.yaml`. Phát hành cùng bản Operations Web
thông thường. Tính năng dùng các endpoint đọc GPS và nhật ký hiện có, cùng
tile OpenStreetMap. Không cần migration, secrets hoặc cấu hình thêm. Nếu ghim
ảnh lỗi, bản đồ có icon dự phòng. Nếu lớp nền trống, kiểm tra mạng tới tile
server. Nếu không tải được hành trình, dùng **Thử lại** và kiểm tra quyền đọc
đơn và kết nối GPS lưu trữ. Kiểm tra tập trung bằng
`flutter test test/support_order_information_test.dart test/risk_journey_map_test.dart test/support_monitoring_journey_test.dart`
từ `apps/operations_web`.

Ghim được tạo bằng ImageGen tích hợp với cùng chỉ dẫn hình học và hai
chủ thể riêng.

```text
Asset for an operations logistics map, visible at 36 to 42 CSS pixels.
[Subject]. Flat crisp front-facing app map marker, rounded circular upper body
tapering to one short centered sharp anchor tip, centered on a transparent square
canvas with about 8% padding. Strong simple silhouette, thin opaque white outer
keyline separating the pin from busy map tiles, no shadow beyond the perimeter,
no gradients, no letters/numbers, no extra objects, no background, genuine
transparent alpha. Single finished polished pin.
```

- `pickup_pin.webp` dùng subject “Single emerald teal (#087960) location pin
  with a thick white inset pictogram of a compact closed shipping parcel with
  one tape fold”.
- `delivery_pin.webp` dùng subject “Single royal blue (#2557CB) location pin
  with a thick white inset pictogram of a destination house with a roof and an
  open doorway”.

**Kho hành trình và phát lại.** Trên màn hình rộng, các điểm lấy hàng của danh sách
đang lọc xuất hiện trên bản đồ. Chọn điểm hoặc thẻ đơn để tải GPS lưu trữ của
riêng đơn đó. Màn hình hẹp mở danh sách trước rồi chuyển sang bản đồ khi chọn đơn.
Màn phát lại căn theo toàn bộ tuyến. Đường xanh thể hiện các mẫu tới thời điểm
đang xem, đường xám là phần còn lại của bản ghi. Thanh thời gian hiển thị giờ
và số thứ tự mẫu trong tập đang lọc. Các đoạn thiếu tín hiệu hoặc đổi tài xế
tiếp tục được tách. Kho dùng repository và chính sách lưu GPS 14 ngày hiện có.

1. Áp dụng migration `20261125113050_support_digital_twin_snapshot.sql`, `support_twin_online_fleet` và `20261127063500_support_dashboard_snapshot.sql` cho môi
   trường đích trước khi phát hành web. Hàm riêng kiểm tra role CSKH và trạng thái
   tài khoản trước khi đọc. RPC công khai chạy theo quyền gọi, cấp EXECUTE cho
   authenticated. Chỉ trả các trường cần cho vận hành (không PII). Dùng cấu hình Supabase và
   JWT hiện có của Flutter. Trang bản đồ chỉ nhận snapshot qua thông điệp cùng origin.
2. Tại `apps/operations_web`, chạy `flutter pub get` và `flutter run -d chrome`
   để kiểm tra local. Khi phát hành chạy `flutter build web` và triển khai toàn bộ
   `build/web`, gồm thư mục `digital_twin/` (`command_center.html`, `command_center.css`, `command_center.js`, `command_center_charts.js`, `command_center_map.js`, `work.html`, `provinces.js`, `geography.js`). Khi phục vụ dưới đường dẫn con,
   đặt `--base-href` tương ứng. Hosting cần ưu tiên file tĩnh trước SPA fallback
   và cho phép nhúng frame cùng origin.
3. Chạy `supabase/tests/support_digital_twin_snapshot.sql` và `supabase/tests/support_dashboard_snapshot.sql` bằng tài khoản kiểm thử
   SQL trên database đã có tài khoản CSKH đang hoạt động. Script kiểm tra grant,
   từ chối người dùng ngoài role, hợp đồng kết quả, không lộ PII và rollback.
4. Kiểm tra route và workspace bằng `flutter test --no-pub test/support_router_test.dart test/support_command_center_test.dart test/support_workspace_presentation_test.dart test/support_workflow_test.dart`.

Khi mất mạng, dashboard hiển thị giờ của lần đồng bộ thành công. Khi lần tải đầu
lỗi, kiểm tra phiên CSKH, migration và nút **Làm mới**. Nếu frame trống, kiểm tra
  HTTP 200 và content type của `digital_twin/index.html`, `live.js`,
  `journey_lookup.js` và `geography.js`.
Để quay về giao diện trước, phát hành lại gói Operations Web trước đó. RPC chỉ
đọc và có thể giữ tại chỗ trong quá trình khôi phục.


Trên bản đồ, lăn chuột để thu/phóng quanh con trỏ và giữ kéo để di chuyển.
Có thể dùng các nút +, −, Đặt lại hoặc đặt tiêu điểm vào bản đồ rồi dùng phím mũi tên, +/− và Home.
Góc nhìn được giữ khi đồng bộ và đổi lớp dữ liệu. Khi đổi tỉnh hoặc chuyển chế độ, bản đồ tự căn lại toàn địa giới.
