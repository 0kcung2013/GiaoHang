# Nhóm vị trí demo quanh GPS hiện tại và TP.HCM

Triển khai frontend ngày 2026-11-03, theo yêu cầu: `taixe` giữ điểm gốc,
`taixe2` và `taixe3` lệch quanh điểm đó. Người dùng chọn chế độ riêng trên
từng phiên tài xế; không tự chuyển tài xế theo thao tác ở app khách.

## Hai chế độ

| Chế độ | taixe | taixe2 | taixe3 |
|---|---|---|---|
| Demo hiện tại, mặc định build demo | GPS hiện tại | GPS + độ lệch khoảng 160 m | GPS + độ lệch khoảng 320 m |
| Demo TP.HCM, chọn riêng từng phiên | 10.8905489, 106.7029642 | 10.8915997, 106.703963 | 10.892724, 106.7048774 |

`GeoUtils.applyCurrentPositionDriverOffset` cộng độ lệch riêng vào GPS thiết bị.
`taixe` giữ GPS đầu vào, `taixe2` lệch `(+0.001386, +0.000391)` và `taixe3` lệch
`(+0.002770, +0.000807)` theo vĩ độ/kinh độ. Các độ lệch có cấu hình riêng với
ba điểm cố định của TP.HCM. Khi GPS thiết bị thay đổi, cả nhóm di chuyển theo.
Tên tài khoản được trim và so sánh không phân biệt hoa thường.
Tài khoản ngoài ba email demo không nhận độ lệch.

Đây là cự ly địa lý xấp xỉ tại Việt Nam, không bảo đảm điểm dịch nằm đúng tim
đường. Phân đơn vẫn xét khoảng cách đường bộ OSRM, bán kính, GPS mới, ví, khóa
nhận đơn và nhiệm vụ hiện có. Ba điểm cố định ngày 2026-12-04 phục vụ tuyến
GH-10643 theo thứ tự `taixe → taixe2 → taixe3`, xem [cách demo chuyển đơn](../driver_demo_transfer.md).

## Đồng bộ vị trí

`LocationIngestCoordinateSpace.currentDemoGps` phân biệt GPS cần dịch quanh vị
trí hiện tại với GPS cần đưa về nhóm TP.HCM và tọa độ map/server đã xử lý.
Phép dịch áp dụng đúng một lần tại ranh giới GPS:

- Bật nhận đơn bằng PIN: vị trí publish và tham số RPC online dùng cùng điểm.
- Heartbeat chờ đơn: vị trí server, marker chung và fix dùng cùng điểm đã dịch.
- Màn kiểm tra: map so sánh GPS thiết bị với điểm demo của chế độ đang chọn;
  đối chiếu server theo điểm đã dịch, không so với GPS thô của tài xế 2/3.
- Mô phỏng đã di chuyển, vị trí server và session dùng `mapCoordinates`, không
  cộng lại độ lệch mỗi tick hoặc mỗi lần mở map.

Nguồn GPS vẫn giữ timestamp/accuracy và kiểm tra độ mới như trước. Fix của chế
độ demo được đánh dấu simulated. Không thay quy tắc bằng chứng GPS thực tế.
Khi đổi chế độ có chủ đích và server xác nhận, marker chung chuyển tới điểm
đã chọn; fix cũ bị xóa để không khôi phục chứng cứ của chế độ trước.

## Setup và mặc định

- Không thêm dependency, biến môi trường hoặc secret. Tiếp tục dùng flag
  `ENABLE_TEST_DRIVER_OFFSETS`, mặc định true trong build phục vụ demo.
- Khi chưa có lựa chọn được lưu, build demo bắt đầu ở `demoCurrentPosition`.
  Với `--dart-define=ENABLE_TEST_DRIVER_OFFSETS=false`, mặc định là `deviceGps`
  và cả hai phép dịch tọa độ đều bị tắt.
- Giữ lựa chọn đã lưu trong `driver.location_mode.v1`. Phiên từng lưu GPS thật
  vẫn dùng GPS thật; chọn **Mô phỏng từ vị trí hiện tại** một lần nếu muốn demo.
  Phiên đã chọn TP.HCM vẫn giữ TP.HCM sau restart.
- Ba phiên đăng nhập nên chạy trên cùng máy để cùng dùng một GPS nền. Nếu chạy
  trên các thiết bị khác nhau thì mỗi thiết bị có GPS nền riêng; chọn nhóm
  TP.HCM để có các điểm cố định chung khi trình diễn.
- Cần hot restart app tài xế hoặc phát hành client mới. Không cần migration,
  deploy Edge Function hoặc chỉnh tay dữ liệu tài xế trên server.

## Kiểm tra và khôi phục

### Bản đồ kiểm tra vị trí

Khi mở **Kiểm tra vị trí**, bản đồ lấy khung theo GPS thiết bị và điểm demo nếu
cả hai khác nhau. Ghim xanh có biểu tượng định vị, ghim cam có biểu tượng xe.
Đường nét đứt thể hiện khoảng cách thẳng giữa hai điểm. Màn hình cũng có chú
giải dưới bản đồ.

Bấm **+** hoặc **−** để đổi một mức zoom, kéo bản đồ để di chuyển và chụm hai
ngón tay để đổi tỷ lệ. Bản web cũng hỗ trợ con lăn. Nút **Xem cả hai vị trí**
đưa hai ghim trở lại khung nhìn. Khi chỉ có một ghim, dùng **Về vị trí GPS**.
Các điều khiển chỉ đổi góc nhìn bản đồ. Thay đổi được nạp cùng bản Driver App
và dùng nguồn bản đồ OpenStreetMap đã có.

### Demo trên trình duyệt

Từ `apps/driver_app`, chạy
`flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8789`.
Từ thư mục gốc, chạy `node tool/driver_browser_demo.mjs` với Node.js 22 trở lên.
Lệnh mở cửa sổ trình duyệt riêng cho app tài xế và phát một mẫu định vị thử
ở Linh Đông mỗi 4 giây theo mặc định. Với chế độ GPS hiện tại, có thể phát mẫu
tại điểm xuất phát mới bằng `node tool/driver_browser_demo.mjs http://127.0.0.1:8789 10.8905489 106.7029642`.
Để trình diễn đúng ba vị trí đã đo đường bộ, chọn **Dùng vị trí demo TP.HCM**
riêng trên từng phiên. Đăng nhập tài khoản demo và nhập PIN Online trong cửa sổ đó.
Trong CSKH, mở **Giám sát** rồi bấm **Làm mới** để xem tài xế.

Cửa sổ demo dùng hồ sơ trình duyệt tạm riêng. Khi đóng cửa sổ hoặc dừng lệnh,
nguồn phát mẫu dừng. Các mẫu được dùng qua API định vị của trình duyệt và
có thể đồng bộ qua luồng nghiệp vụ bình thường khi tài khoản đã Online.
Hãy dùng tài khoản thử nghiệm. Nếu mở app bằng trình duyệt thông thường thì
phiên đó dùng nguồn định vị đã cấu hình trong trình duyệt đó.

Test `driver_demo_relative_positions_test.dart` kiểm tra mốc hiện tại, khoảng
cách và việc dịch cả nhóm; `driver_demo_position_pipeline_test.dart` đi qua
auth fixture, service bật online, provider heartbeat và HTTP ingest cho cả ba
tài khoản ở ba chế độ. Kiểm tra marker, tham số online và điểm server khớp nhau,
và tọa độ map không bị cộng độ lệch lần nữa.

Các test GeoUtils, lưu chế độ, dashboard, navigation source, nhận lời mời,
publisher, chất lượng GPS và widget chọn chế độ chạy kèm. Replay Node dùng
dispatcher thật với fixture OSRM để kiểm tra thứ tự mời ở nhóm TP.HCM.
Kết quả cuối: 55 test Flutter tập trung trong 14 file và 1 test riêng với flag
demo tắt đều đạt; 1 replay Node đạt; analyze 19 file không có vấn đề.

Kiểm tra riêng build tắt demo:

```powershell
flutter test --no-pub --dart-define=ENABLE_TEST_DRIVER_OFFSETS=false test/driver_demo_production_flag_test.dart
```

Widget được render ở 320×568 và 390×844, chữ 160%; ảnh kiểm tra:
`artifacts/driver_demo_relative_controls.png`. Chưa chạy E2E ba tài khoản thật
hoặc full suite/build phát hành trong lần sửa này.

Nếu hai tài xế vẫn trùng vị trí, kiểm tra chế độ đã lưu, flag build, đúng email
tài khoản và tuổi GPS. Nếu marker khác tọa độ server, chờ heartbeat xác nhận
hoặc chọn lại chế độ; không cập nhật tay timestamp/lat/lng để ép phân công.
Rollback bằng bản Flutter trước; lựa chọn lưu không thay key/schema và không
có dữ liệu server cần migrate ngược.
