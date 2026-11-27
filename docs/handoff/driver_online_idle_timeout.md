# Tự chuyển Offline sau 2 giờ chờ đơn

## Quy tắc

- Máy chủ mở lượt chờ 2 giờ khi tài xế bật Online bằng PIN hoặc hoàn tất nhiệm
  vụ cuối cùng trong lúc vẫn Online. Khi rollout, tài xế đang Online và rảnh
  nhận đủ 2 giờ tính từ thời điểm migration. GPS và việc mở lại app không gia
  hạn lượt chờ.
- Nhận đơn thành công tạm dừng lượt chờ, gồm cả nhận qua lời mời và FreePick.
  Tài xế còn lấy hàng, giao hàng, giữ kiện, có đơn `risk_hold` hoặc làm nhiệm vụ
  trả hàng tiếp tục xử lý đơn. Chỉ bắt đầu lượt chờ mới khi hết nhiệm vụ.
- Hết hạn chờ thì dừng tạo lời mời mới. Lời mời đã gửi giữ nguyên thời hạn và
  vẫn nhận được qua luồng hiện tại. Nếu không nhận, job sẽ chuyển tài xế sang
  Offline khi lời mời hết hạn hoặc được đóng.
- Driver App dùng thẻ trạng thái và nút **Bật Online** sẵn có. App lấy lại hồ sơ
  khi nhận sự kiện Realtime, kết nối lại hoặc quay về tiền cảnh. Khi hồ sơ chuyển
  Offline, phiên GPS chờ đơn kết thúc. Tài xế vẫn đăng nhập và có thể xem ví,
  lịch sử và các tab khác. Không gửi đếm ngược, popup, thông báo đẩy hoặc bản ghi
  vi phạm cho việc hết lượt chờ. Lời mời hết hạn vẫn theo quy tắc từ chối hiện có.

## Triển khai và kiểm tra

Migration `driver_online_idle_timeout` thêm hạn chờ trên `drivers`, các trigger
quản lý vòng đời và job `driver-online-idle-timeout` trong `pg_cron`. Job chạy mỗi
15 giây, xử lý tối đa 200 tài xế mỗi lượt và kiểm tra lại nhiệm vụ và lời mời sau
khi lấy khóa phân công. Máy chủ có thể chuyển Offline ở lượt cron kế tiếp nếu
đang có giao dịch phân công. Quy tắc chạy cả khi app hoặc tab đã đóng.

Áp dụng migration lên Supabase có `pg_cron` và `drivers` trong publication
`supabase_realtime`, sau đó chạy lại hoặc phát hành Driver App để cập nhật trạng
thái và dừng GPS ngay khi app nhận sự kiện. Backend áp dụng hạn chờ cả với client
cũ. Không thêm dependency, biến môi trường, secret hoặc Edge Function. Dọn vị
trí cache tiếp tục dùng quy trình `flush-gps-history` hiện có, đọc trạng thái
Offline từ PostgreSQL.

- Chạy `supabase/tests/driver_online_idle_timeout.sql` trong giao dịch rollback.
  Script kiểm tra PIN, GPS, thời hạn lời mời, nhiệm vụ chưa xong, chuyển Offline,
  bật lại, quyền sửa hạn chờ và việc không gửi thông báo.
- Chạy `node tool/check_fast_dispatch.mjs` và các SQL điều phối trong
  [tài liệu bàn giao điều phối](fast_road_dispatch.md). Test Flutter tập trung ở
  `driver_presence_host_test.dart`, `driver_presence_session_test.dart`,
  `driver_presence_pin_test.dart`, `driver_service_online_test.dart` và
  `driver_online_gps_quality_test.dart`.
- Nếu app chưa đổi trạng thái, đối chiếu `drivers.is_available` và trạng thái lần
  chạy gần nhất của job trong `cron.job_run_details`. Nếu máy chủ đã Offline,
  kiểm tra kết nối Realtime hoặc đưa app về tiền cảnh để đọc lại hồ sơ.

### Đồng bộ hồ sơ trong phiên

Màn **Đang chuẩn bị phiên làm việc** chỉ chờ lần tải hồ sơ khởi động. Sau đó,
việc đồng bộ qua Realtime hoặc lúc quay về app cập nhật hồ sơ trên nền. Nội
dung tab đang mở và kênh Realtime tiếp tục hoạt động trong lúc chờ phản hồi,
kể cả khi lần đồng bộ tạm thời lỗi. Nếu lần tải đầu thất bại, **Thử lại** gửi
yêu cầu hồ sơ mới. Bản sửa nằm trong Driver App, cần chạy lại hoặc phát hành
client đã cập nhật.

`driver_presence_host_test.dart` kiểm tra tab **Điểm vi phạm** khi Realtime làm
mới hồ sơ thành công hoặc thất bại. Tab giữ nội dung và chỉ tải điểm một lần.
`driver_cold_start_availability_test.dart` kiểm tra nút thử lại ở lần tải đầu.

## Khôi phục

Để tạm dừng tính năng, tắt job `driver-online-idle-timeout` và vô hiệu trigger
`orders_guard_offer_driver_idle_deadline` trong cùng một migration. Những tài xế
đã Offline có thể chủ động bật Online bằng PIN. Khi bật lại tính năng sau khi tắt,
cấp đủ 2 giờ mới cho tài xế Online đang rảnh trước khi khôi phục job và trigger.
