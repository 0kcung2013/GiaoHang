# Demo chuyển đơn tại TP.HCM

Trong app khách, nút **Tuyến mẫu ETA** điền hai điểm từ đơn mẫu **GH-10643**.
**Điểm lấy mẫu · TP.HCM** ở `(10.8909426410856, 106.701318121305)` và
**Điểm giao mẫu · TP.HCM** ở `(10.8867033446086, 106.696797467404)`.
Hai lựa chọn **Cao điểm · 18:00** và **Ngoài cao điểm · 12:00** dùng cùng hai điểm.

OSRM đo chặng giao 979,6 m. Khi chạy lại LightGBM với tuyến này, cả hai giờ đều
có dự đoán tốc độ toàn chặng. Phần đường màu xanh tăng từ khoảng 173 m lên 680 m
khi đổi từ 18:00 sang 12:00. Thời gian chạy chặng giao giảm từ khoảng 122 giây
xuống 95 giây. Đây là thời gian di chuyển mô phỏng của chặng giao. ETA toàn đơn
còn tính chặng tài xế đến lấy và thời gian thao tác.

## Vị trí tài xế

Từ 2026-11-03, build demo mặc định dùng **Mô phỏng từ vị trí hiện tại**:
`taixe` giữ GPS của thiết bị, `taixe2` và `taixe3` lệch khoảng 160 m và 320 m
về phía đông bắc. Trên cùng một máy, ba phiên không còn cùng một tọa độ.
Chọn **Dùng vị trí demo TP.HCM** riêng trên từng phiên để dùng nhóm điểm cố định
bên dưới. Lựa chọn được lưu qua lần khởi động lại. Nút ở app khách chỉ điền
tuyến, nên cần chọn chế độ GPS trên từng phiên tài xế.

Chi tiết setup, công thức và giới hạn:
[driver_demo_relative_positions.md](handoff/driver_demo_relative_positions.md).

Tọa độ được khai báo tập trung trong
`packages/giaohang_mobile/lib/core/utils/geo_utils.dart`.
Khoảng cách đo bằng bảng OSRM ngày 2026-12-04.

| Tài khoản | GPS demo TP.HCM | Quãng đường đến điểm lấy |
| --- | --- | --- |
| `taixe@gmail.com` | `(10.8905489, 106.7029642)` | 423,9 m |
| `taixe2@gmail.com` | `(10.8915997, 106.703963)` | 583,6 m |
| `taixe3@gmail.com` | `(10.892724, 106.7048774)` | 743,1 m |

Cả ba đều bắt đầu ngoài vùng đến lấy 100 m và trong bán kính phân công mặc định
**2 km đường bộ**. Dữ liệu OSRM dùng trong kiểm thử nằm ở hai fixture
`traffic_demo_eta_route.json` và `traffic_demo_transfer_dispatch.json` trong
`packages/giaohang_mobile/test/fixtures/`.

## Cách thử

1. Khởi động lại Customer App và Driver App để nạp tuyến và tọa độ mới. Thay đổi
   chỉ cần cập nhật hai app. Không có migration, Edge Function, dependency hay
   biến môi trường mới. Khi cần khôi phục, dùng lại hai bản app trước thay đổi.
2. Dùng ba phiên đăng nhập riêng cho ba tài khoản. Trong **Kiểm tra vị trí**,
   chọn **Dùng vị trí demo TP.HCM** trên từng phiên và chờ thông báo đồng bộ
   thành công. Thao tác này gửi vị trí mới qua pipeline hiện có và kiểm tra
   vị trí đã lưu trên server.
3. Bật **Online** cho cả ba, giữ ứng dụng hoạt động và cấp quyền GPS. Tài xế
   phải đã được duyệt, không có đơn đang giao/trả, không có lời mời khác và
   không đang khóa nhận đơn. Ví phải đủ phần ứng hàng/giữ COD của đơn thử;
   có thể chọn đơn thử không yêu cầu phần giữ này để kiểm tra vị trí trước.
4. Khách chọn **Tuyến mẫu ETA**, chọn khung giờ rồi tạo **đơn mới**. Chờ lời mời
   tới `taixe@gmail.com`, bấm **Chuyển đơn** trong thời hạn lời mời. Đây là
   chuyển lời mời trước khi nhận đơn.
5. Chờ bộ phân công gửi lời mời tới `taixe2@gmail.com`. Tiếp tục chuyển từ
   `taixe2` để nhận lời mời tại `taixe3`, rồi nhận đơn tại `taixe3`.

GPS dùng để phân công phải mới trong **3 phút**. Các phiên online gửi heartbeat
qua luồng hiện có; đóng app hoặc không lấy được GPS có thể làm tài xế bị loại.
Tài xế đã chuyển bị loại khỏi lời mời tiếp theo của cùng đơn. Bộ phân công đường
bộ chạy bất đồng bộ, vì vậy cần chờ lời mời mới sau khi bấm chuyển.

Chuyển/bỏ qua **4 đơn khác nhau trong 30 phút** vẫn khóa nhận đơn mới 30 phút
theo quy tắc hiện có. Demo nhiều lượt phải tính đến giới hạn này.

## Kiểm thử tập trung

Chạy từ `packages/giaohang_mobile`:

```powershell
flutter test --no-pub test/traffic_demo_route_test.dart test/traffic_demo_selection_test.dart test/traffic_demo_driver_availability_test.dart test/driver_demo_relative_positions_test.dart test/driver_demo_position_pipeline_test.dart
node --test test/traffic_demo_transfer_dispatch_test.mjs
```

Flutter kiểm tra hai ghim và màu tốc độ ở hai khung giờ, cách áp tọa độ GPS theo
tài khoản và sự khớp với bảng OSRM. Node chạy lại hàm xếp hạng sau mỗi lần loại
tài xế đã chuyển. Muốn xác nhận nhận/chuyển lời mời với dữ liệu đang chạy, thực
hiện các bước ở trên với ba phiên đã Online và đồng bộ GPS.
