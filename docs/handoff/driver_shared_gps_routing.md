# GPS chung và chuyển tuyến giao lại

Triển khai Flutter ngày 2026-10-30, theo luồng được người dùng duyệt: tài xế đang
ở X khi giao B, khách A gọi nhận hàng sớm, bấm **Bắt đầu giao lại A** thì marker
giữ tại X và tuyến mới đi từ X đến điểm giao A. Trạng thái, thời hạn và giới hạn
hai đơn dùng các RPC đã triển khai trước đó.

## Nguồn vị trí

- `driverActiveGpsProvider` chạy ở Driver Shell: một subscription GPS cho phiên
  tài xế, nhận thay đổi thiết bị và lấy mẫu bổ sung mỗi 5 giây. Mở/đóng MAP hoặc
  chuyển đơn không tạo lại subscription.
- `driverPositionPublisherProvider` giữ tọa độ/capture chung, ingest cho đơn ưu
  tiên và broadcast cả hai đơn đang nhận với nguyên tọa độ và timestamp capture.
  Các lần gửi được tuần tự hóa; phản hồi cũ không phát lại marker cũ sau mẫu mới.
- Màn giao giữ tiến độ/tuyến riêng; không khôi phục lat/lng hay index của session
  riêng thành vị trí hiện tại. Khi nạp lại app, đọc mẫu dùng chung cuối cùng từ
  SharedPreferences trước tọa độ hồ sơ. Chỉ khôi phục mẫu còn hợp lệ và đúng
  tài xế, chế độ GPS và kịch bản demo của nhiệm vụ đang mở. Giữ giờ capture
  gốc. Mẫu mới từ thiết bị vẫn cập nhật vị trí và tính lại vùng đến nơi.
- Nếu thiếu mẫu hợp lệ, tọa độ hồ sơ chỉ là vị trí cuối đã biết. GPS thực
  chưa đủ mới thì chờ mẫu thiết bị. Demo có thể bắt đầu thủ công từ bản đồ.
  Heartbeat mô phỏng chỉ làm mới mẫu mô phỏng đang giữ đúng vị trí và kịch bản.
  GPS chờ nhận đơn bắt đầu sau khi có kết quả tải danh sách đơn hoặc lỗi tải,
  để tránh lấy nhầm tọa độ lúc app đang xác định nhiệm vụ active.
- Web ở `deviceGps` dùng GPS trình duyệt. Chỉ mô phỏng khi tài xế chọn demo hoặc
  đơn thuộc kịch bản traffic demo rõ ràng. Mô phỏng tiếp từ vị trí chung hiện tại.
- Marker tài xế giữ nguyên GPS, không snap vào polyline. Màn khách hàng cũng giữ
  tọa độ nhận được; animation chỉ nội suy giữa hai mẫu, không chiếu sang tuyến.

## Polyline

Chỉ vẽ một tuyến xanh từ vị trí chung đến điểm cần đến của đơn đang ưu tiên:
điểm giao khi `delivering`, điểm lấy khi chưa nhận hàng. Điểm đến của đơn còn
lại có marker xám, không vẽ thêm đường. Khi chuyển đơn hoặc lệch tuyến trên
60 m, bỏ tuyến không còn phù hợp và gọi OSRM từ vị trí hiện tại. Marker giữ
tọa độ capture trong lúc **Đang tìm đường**.

Kết quả OSRM cũ bị bỏ qua sau khi đổi đơn/chặng. Nếu tài xế đã di chuyển khỏi
tuyến khi kết quả về, tính lại từ điểm mới. Không có đường hoặc mất mạng thì
báo thử lại, không dùng đường thẳng thay đường bộ. Traffic demo chỉ tái sử dụng
geometry dự báo khi vị trí hiện tại còn nằm trên geometry phù hợp.

Khi bản đồ dùng tuyến OSRM mới, mô phỏng dùng tốc độ mặc định 25 km/h. Tốc độ
dự báo chỉ áp dụng cho tuyến lấy từ chính geometry của dự báo. Bấm **Start**
sau **Stop** tiếp tục tới đỉnh phía trước của đoạn đang đi, kể cả đoạn cuối.
Nút **Stop** hiển thị khi bộ đếm di chuyển đang chạy. Việc kết thúc mô phỏng
vẫn cần vị trí nằm trong vùng đến nơi để ghi nhận hoàn tất lộ trình.

## Setup và xử lý sự cố

Từ 2026-11-19, app lưu một mẫu vị trí gần nhất của tài xế trên thiết bị, tối đa
một lần mỗi 5 giây khi chạy bình thường và lưu ngay ở lần đồng bộ bắt buộc
khi gạt đến nơi. Đây là mẫu khôi phục khi reload. Lịch sử vẫn theo pipeline R2.
Mốc đã đến điểm giao lấy từ RPC hiện có. Sau khi mở lại, nút **Đã giao hàng**
vẫn kiểm tra mẫu trong bán kính 100 m và giữ thời gian chờ theo giờ server.
Đơn mở dở từ bản cũ sẽ dùng vị trí thật mới hoặc cần tiếp tục mô phỏng nếu
thiết bị chưa có mẫu hợp lệ để khôi phục.

Không thêm dependency, biến môi trường hay secret. Không thay schema, RPC, RLS,
Edge Function hoặc cấu trúc GPS/R2 trong lần sửa này. Lịch sử ingest gắn đơn ưu
tiên, không nhân bản chunk sang đơn kia. Giám sát hai đơn dùng RPC hiện có.

Cần hot restart hai app dùng `giaohang_mobile` hoặc phát hành bản Flutter mới;
không áp dụng lại migration giữ đơn. Cấp quyền GPS cho trình duyệt/điện thoại.
Muốn thử di chuyển ảo thì chọn demo trong công cụ kiểm tra vị trí; chạy Web
không tự bật mô phỏng. Ngưỡng active GPS vẫn là accuracy ≤50 m, capture không
cũ quá 90 giây/tương lai quá 15 giây. Tolerance 200 m của online chờ đơn không
được dùng để xác nhận giao nhận.

Marker đứng yên: kiểm tra quyền, chế độ, accuracy và timestamp capture chung.
Marker đúng nhưng thiếu tuyến: kiểm tra kết nối OSRM. Không reset tọa độ, thời
hạn hay tiền của đơn thật để ép hiện đường. Nếu cần rollback, giữ dữ liệu server
và xử lý client; quay lại code khôi phục tọa độ từng đơn sẽ tái tạo lỗi này.

## Kiểm chứng

Test dùng widget/provider thật với routing/transport được kiểm soát; không thao
tác giao nhận hay thay đổi vị trí của tài xế thật.

Lần sửa reload ngày 2026-11-19 chạy 50 test tập trung và analyze 12 tệp. Test
khởi động lại xác nhận marker ở điểm giao và nút **Đã giao hàng** mở khi server
đã ghi nhận đến nơi. Test nguồn vị trí kiểm tra mẫu quá hạn, sai tài khoản,
khác chế độ/kịch bản và GPS mới hơn.

Lần sửa mô phỏng đứng yên chạy 50 test tập trung và analyze 7 tệp. Widget test
bấm **Start/Stop** trên màn 320 dp và 390 dp với tuyến giả lập, bao gồm OSRM
trả kết quả muộn sau khi xe đã đến đích.

82 test tập trung trong 12 file đã đạt (lượt cuối chạy lại file render sau khi
nạp font fixture); analyze 12 mục vừa sửa không có vấn đề. Không dùng tổng số
test này để kết luận độ chính xác GPS ngoài thực địa.

| Trường hợp | Kết quả |
|---|---|
| B → A → B → A, GPS thực và demo được chọn | Marker giữ X; request bắt đầu từ X, kết thúc đúng đích |
| Session A còn GPS/cờ đến nơi cũ, danh sách đơn chưa tải | Không dùng tọa độ A làm vị trí tài xế |
| Tuyến B về muộn sau khi mở A | Không ghi đè tuyến A |
| Lệch tuyến, OSRM lỗi | Marker ở GPS mới; bỏ tuyến cũ, không dựng đường thẳng |
| Reload sau khi đã đến, mẫu chung còn mới | Giữ marker ở điểm giao, không tính tuyến từ tọa độ hồ sơ cũ |
| Tính lại tuyến sau khi tuyến dự báo đã hết, hoặc Start giữa đoạn cuối | Marker tiến theo tuyến đang vẽ |
| Cold start chưa có capture hợp lệ | Chờ GPS; capture mới mở tuyến từ điểm mới |
| Đổi đơn, mở/đóng MAP | Một subscription GPS tiếp tục hoạt động |
| GPS cũ, sai số lớn, mẫu sai thứ tự | Không cập nhật bằng mẫu không hợp lệ |
| Mạng chậm, hai đơn cùng tài xế | Cùng tọa độ và timestamp trong broadcast hai đơn |
| Demo B mất quyền ưu tiên | Không phát vị trí đè lên A |
| Polyline khách hàng nằm ở đường khác | Marker giữ tọa độ tài xế nhận được |
| Lấy hàng → giao hàng, retry bàn giao | Giữ luồng xác nhận hiện có |

Ảnh widget: `artifacts/driver_shared_gps_route_a.png`, 390×844 với tile fixture.
Chưa thử di chuyển ngoài thực địa, app bị hệ điều hành kill, nền Android/iOS
hoặc E2E hai tài khoản thật. Không chạy full suite/build phát hành.

## Bật lại Online sau Offline — 2026-11-20

Trong test giả lập, đã tái hiện mẫu GPS mới sai số 5.000 m ghi đè cache vị trí trước đó có sai số
126 m. Khi bật Online lại, cache hiển thị chỉ có thời hạn 5 giây hoặc đã chứa
mẫu kém, khiến bước xác minh phải chờ định vị lại và có thể báo chưa đủ chính xác.

`LocationService` giữ riêng mẫu raw GPS hợp lệ gần nhất cho xác minh Online.
Mẫu dùng được khi sai số tối đa 200 m, tuổi tối đa 90 giây và thời điểm capture
trong mức cho phép của `PhysicalGpsPolicy`. Khi dùng lại, giữ nguyên timestamp
và accuracy đo được. Mẫu sai số lớn hoặc cũ hơn không ghi đè mẫu đã đạt chuẩn.
Cache được giải phóng khi service dispose.

Phiên GPS chờ đơn chia sẻ capture hợp lệ với service xác minh qua
`rememberOnlinePosition`, từng subscription có vòng đời riêng. Trước khi dùng
cache để bật Online, kiểm tra lại quyền vị trí, và trên thiết bị native kiểm
tra dịch vụ GPS. Các lần kiểm tra có deadline 8 giây. Sau khi mẫu hết 90 giây,
quy trình yêu cầu vị trí mới. Trình duyệt chỉ trả mẫu sai số lớn trong suốt thời
gian chờ vẫn có thể báo lỗi chất lượng vị trí.

Triển khai bằng mã Flutter dùng chung, hot restart hoặc cập nhật bản app đang
chạy. Sử dụng các dependency định vị và quy tắc chất lượng hiện có.

Đã chạy analyze 3 file sửa, sạch. Bảy file test tập trung đạt, gồm OFF→ON khi
có mẫu coarse mới, cache ở giây 30/hết hạn sau giây 90, quyền bị thu hồi, GPS
native bị tắt, timeout, GPS chờ đơn, PIN retry và bố cục ở nhiều viewport.
Chưa xác minh bằng phiên trình duyệt trong ảnh hoặc đo GPS trên điện thoại thật.
Chưa chạy full suite hoặc build phát hành.

```sh
cd packages/giaohang_mobile
flutter test --no-pub test/driver_online_location_test.dart test/location_acquisition_timeout_test.dart test/location_service_recovery_test.dart test/driver_presence_pin_test.dart test/driver_presence_session_test.dart test/driver_online_pin_verification_sheet_test.dart test/driver_presence_host_test.dart
flutter analyze --no-pub lib/core/services/location_service.dart lib/core/providers/driver_online_presence_provider.dart test/driver_online_location_test.dart
```

### Chẩn đoán khi khởi động lại vẫn không bật được Online

Người dùng xác nhận lỗi xảy ra trên Chrome/Edge máy tính, kể cả sau khi khởi
động lại. Bản sửa giữ cache ở trên chỉ áp dụng khi còn mẫu hợp lệ trong phiên;
không kết luận đó là nguyên nhân của lỗi cold start. Công cụ điều khiển trình
duyệt chưa kết nối được với phiên người dùng, nên chưa đo được capture thực tế.

`online_position_quality.dart` phân biệt tọa độ không hợp lệ, mẫu quá cũ, giờ
capture đi trước giới hạn, thiếu accuracy và sai số vượt 200 m. Lời báo sai số
hiện giá trị đo cùng giới hạn; Web có hướng dẫn kiểm tra quyền vị trí/thử điện
thoại. Không gộp mẫu quá 90 giây thành lỗi "chưa đủ chính xác" nữa. PIN vẫn
giữ khi retry, RPC bật Online chỉ được gọi sau capture hợp lệ. Không nâng giới
hạn để cho vị trí sai nhiều km tham gia tìm tài xế; chất lượng bằng chứng giao
nhận vẫn theo giới hạn 50 m riêng.

Để đối chiếu lỗi thực tế: chạy bản Flutter mới, thử bật Online và ghi lại loại
thông báo cùng sai số hiển thị (nếu có). Không cần thu thập PIN, tọa độ chính
xác hay session token. Nếu chỉ nhận vị trí gần đúng trong suốt 30 giây thì
restart app không tạo ra một nguồn định vị chính xác hơn. Việc kết luận hoặc
thay đổi luồng demo phải dựa vào số liệu/chế độ thực tế, không tự động thay GPS
thiết bị bằng vị trí giả vì chạy trên Web.

Đã tái hiện lỗi báo sai/chung nguyên nhân với cold start trong test trước sửa;
sau sửa 23 test trong 4 file đạt và analyze 7 file sạch. Widget test dùng mẫu
sai số 5.000 m, giữ PIN, retry thành công khi nhận capture hợp lệ và kiểm tra
ở 320×568, 360×800 và 1024×768 với text scale 1.6. Ảnh fixture:
`artifacts/driver_online_pin_location_retry.png`. Chưa xác nhận Online thành
công trên phiên Chrome/Edge của người dùng. Không chạy full suite/build.

```sh
cd packages/giaohang_mobile
flutter test --no-pub test/driver_online_location_test.dart test/driver_online_gps_quality_test.dart test/driver_presence_pin_test.dart test/driver_online_pin_verification_sheet_test.dart
flutter analyze --no-pub lib/core/location/online_position_quality.dart lib/core/location/online_location_request.dart lib/core/location/physical_gps_policy.dart lib/core/location/driver_presence_strings.dart lib/core/services/location_service.dart test/driver_online_location_test.dart test/driver_online_pin_verification_sheet_test.dart
```
