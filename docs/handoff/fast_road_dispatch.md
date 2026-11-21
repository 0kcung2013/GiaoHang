# Điều phối nhanh tới tài xế gần điểm lấy

Ngày triển khai 2026-11-20 trên DATN. Edge `dispatch-road-orders` hiện là v6.
Migration `20261120082145_fast_road_dispatch_batches.sql` đã áp dụng và có cùng
version với lịch sử migration trên server.

Migration `20261120111754_configurable_dispatch_candidate_limit.sql` bổ sung
giới hạn 20 ứng viên và cấu hình Admin, đã áp dụng trên DATN ngày 2026-11-20.

## Hành vi

Đơn sẵn sàng phân công gọi dispatcher sau khi transaction tạo đơn/thanh toán
commit. Request mang `order_id`. RPC service-role `road_dispatch_batch` xác thực
secret Vault, lấy tối đa 20 đơn chờ và snapshot ứng viên theo điều kiện hiện có.
Mỗi đơn lấy tối đa `dispatch_candidate_limit` người gần điểm lấy nhất theo khoảng
cách địa lý PostGIS trước khi gửi OSRM, mặc định 20, phân xử bằng user ID khi bằng nhau.
Đơn được chỉ định có chỗ trong lô kể cả khi nằm sau 20 đơn cũ. Trong lô, thứ tự
chọn là `created_at`, rồi `id`. Cron mỗi 5 giây tiếp tục tìm lại các đơn còn chờ.
Nhánh cron bỏ qua đơn chưa có ứng viên để các đơn đó không chiếm hết lô.

Các đơn liên tiếp có chung ứng viên được tính khoảng cách trong cùng OSRM Table.
Một nhóm có tối đa 10 điểm lấy. Mỗi yêu cầu có tối đa 50 tọa độ, phần còn lại
sau các điểm lấy dùng cho vị trí tài xế. Nếu nhiều hơn thì chia phần vị trí
tài xế thành các request và xét đủ nhóm ứng viên đã giới hạn trước khi chọn. 20 tài xế chung cho
5 điểm lấy tạo một ma trận 20 × 5 trong một request.

Mỗi đơn chỉ xét danh sách ứng viên đủ điều kiện của chính nó. Quy tắc quãng
đường, rating khi bằng nhau, chế độ về điểm đến, vùng hoạt động, giới hạn độ dài
giao và snapshot cấu hình trên từng đơn đều đi qua logic hiện có. Khoảng cách
là độ dài tuyến OSRM đề xuất theo profile driving. Với chế độ nearby mặc định,
giới hạn tự động là 2 km đường bộ.

RPC `commit_road_driver_offer` khóa và kiểm tra lại đơn/tài xế khi ghi lời mời.
Nếu tài xế đầu danh sách vừa có lời mời của đơn khác, RPC xét người kế tiếp còn
hợp lệ. Lời mời giữ thời hạn theo snapshot, mặc định 45 giây. Người nhận cần
bấm nhận để hoàn tất phân công. Thứ tự giữa các worker chạy đồng thời phụ thuộc
giao dịch nào giữ được tài xế trước, thứ tự cũ-trước được thực thi trong từng lô.

Redis lease được cấp riêng theo `road:dispatch:order:{order_id}` với TTL 55 giây.
Một Lua request nhận các đơn chưa có worker giữ, kiểm tra chủ lease trước khi
commit và chỉ xóa lease của đúng chủ khi kết thúc. Worker xử lý các đơn khác
có thể chạy đồng thời. DB vẫn là nơi quyết định việc ghi lời mời cuối cùng.

Lỗi routing của một nhóm để cả nhóm thử lại, vì chọn từ một ma trận bị thiếu
có thể bỏ sót người gần nhất. Nhóm ứng viên độc lập tiếp theo vẫn được xử lý.
Lỗi commit riêng một đơn được ghi log và tiếp tục với các đơn còn lại. Ngân sách
xử lý mỗi lượt là 18 giây, kiểm tra giữa nhóm/chunk/đơn. Request routing đang
chạy có timeout 5 giây nên tổng thời gian có thể vượt nhẹ ngân sách.

## Cấu hình và vận hành

Admin vào Cấu hình hệ thống → Phân công đơn → Số tài xế xét mỗi lượt để nhập số
nguyên 1–100, mặc định 20. Các trường phạm vi tự động, phạm vi tự chọn, thời hạn
tìm và thời hạn lời mời đã có trong cùng nhóm. Chạy bản Operations Web đã cập nhật
để hiện trường mới. Việc lưu đi qua RPC chỉ cấp Admin, kiểm tra revision và lý do,
lưu audit trong `system_settings` như các cấu hình nghiệp vụ khác.

Giới hạn là snapshot theo từng đơn mới. Đơn cũ thiếu khóa đọc mặc định 20.
Bản Admin cũ gửi cấu hình thiếu khóa sẽ giữ giá trị giới hạn đang có trên server.
Kiểu dữ liệu sai, số lẻ, giá trị dưới 1 hoặc trên 100 bị chặn ở cả UI và SQL.
Phần giới hạn chỉ cần migration SQL, Edge v6 dùng danh sách đã giới hạn do RPC trả về.

Tài xế được mời là người phù hợp gần nhất theo tuyến OSRM trong nhóm đã xét.
Ứng viên ngoài nhóm có thể có đường chạy ngắn hơn do cầu/đường một chiều. Mỗi
lượt thử lại tính lại nhóm gần nhất theo GPS và eligibility hiện tại. Nếu cả
nhóm bị loại theo đường bộ hoặc mode, đơn tiếp tục chờ lượt thử lại. Cơ chế hiện
tại có thể xét lại cùng nhóm nếu vị trí và điều kiện của các tài xế chưa thay đổi.

Các secrets đang sử dụng là `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`,
`UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`, và tùy chọn `OSRM_BASE_URL`.
Vault giữ `road_dispatch_secret` và `road_dispatch_url`. Không ghi giá trị secret
vào log. Tái sử dụng Supabase, Redis và OSRM đang có, không cần biến môi trường
hoặc dependency mới. Endpoint tự xác thực secret Vault, `verify_jwt=false`
theo cấu hình trước rollout. RPC snapshot chỉ cấp `service_role`.

Khi cài một môi trường mới, cấu hình các secrets/Vault/cron theo
`supabase/functions/README_ROAD_DISPATCH.md`, áp migration, rồi deploy duy nhất
`dispatch-road-orders` cùng các import tương đối trong `_shared`. Lệnh CLI từ
root repository là `supabase functions deploy dispatch-road-orders --use-api`.
Không cần cập nhật Flutter để dùng backend này.

Giới hạn gọi OSRM hiện có vẫn là một request mới mỗi giây dùng chung với các
endpoint routing liên quan. Cache ma trận theo tọa độ sống 20 giây. Nhiều vùng
đông đơn, nhiều ứng viên hoặc nhiều chế độ về điểm đến vẫn có thể chờ routing.
Routing server và Redis lỗi được thử lại. Các mức tải lớn cần benchmark trên
hạ tầng triển khai thực tế trước khi công bố cam kết độ trễ.

Log `road_dispatch_order` giữ `order_id`, tuổi đơn, số ứng viên và kết quả
`no_candidates`, `no_road_match`, `offered`, `eligibility_changed`,
`routing_failed`, `commit_or_mode_failed`, `budget_exhausted`.
`no_candidates` bao gồm mọi điều kiện eligibility như GPS, ví, online và nhiệm
vụ đang thực hiện. Log tổng `road_dispatch` thêm `routing_ms`, `elapsed_ms`,
`failed`, `deferred`, `busy_orders`. Thời gian tổng của HTTP invocation gồm cả
lượt RPC lấy snapshot và Redis, có thể đọc qua Edge logs.

Khi đơn chậm, đối chiếu giờ tạo đơn, log `road_dispatch_order`, lần đầu ghi
`Đã gửi lời mời tài xế` và giờ app hiển thị. Mục tiêu đánh giá là 95% đơn có
sẵn ứng viên hợp lệ thấy lời mời đầu tiên trong 10 giây. Mốc này cần đo end-to-end.
GPS stale vẫn khiến tài xế bị loại ở eligibility. Rollout này tập trung bộ
điều phối, việc khôi phục thu thập GPS trên thiết bị cần kiểm chứng riêng.

## Kiểm chứng đã chạy

- 43 Node tests đạt, gồm entrypoint HTTP, chia sẻ ma trận 20 × 5, xét ứng viên
  ngoài chunk đầu, routing lỗi từng khu vực, lỗi commit, lease tranh chấp/hết
  hạn, snapshot bán kính, null route, snap quá xa, giới hạn giao và chế độ về B.
- Bốn SQL regression scripts đạt trên DATN, mọi fixture/notification rollback.
  Test mới dùng 22 đơn để kiểm tra target sau lô đầu, FIFO trong lô, snapshot
  ứng viên, chọn gần nhất rồi người gần nhất còn rảnh, idempotency, ACL và request
  HTTP có `order_id`. Cũng kiểm tra đơn cũ không có ứng viên không chặn lượt sau.
- Một phép đo dùng 20 tọa độ tài xế giả lập và 5 điểm lấy giả lập, gọi OSRM public
  thật, pacing tối thiểu 1.05 giây giữa request. Bản cũ gọi 5 lần, mất 4.408 giây.
  Bản mới gọi 1 lần, mất 0.198 giây, cùng kết quả chọn tài xế. Commit được mô phỏng
  trong RAM. Đây là một mẫu đo phần tính tuyến từ máy phát triển, lượt mới chạy
  sau lượt cũ, không thay thế benchmark end-to-end hoặc tải lớn.
- Sau deploy, request thật từ pg_net tới v6 trả HTTP 200, `failed=0`,
  `busy_orders=0`, khi không có đơn hợp lệ đang chờ. Fixture còn lại bằng 0.
  Security Advisor không xuất hiện finding mới cho các hàm vừa triển khai.
- Chưa đo tạo đơn đến hiển thị lời mời trên hai thiết bị thật, chưa chạy full
  Flutter suite hoặc build app vì thay đổi nằm ở SQL/Edge.

Chạy kiểm tra tập trung từ root repository.

```sh
node tool/check_fast_dispatch.mjs
```

Node 24 có `node:module.stripTypeScriptTypes` dùng cho test entrypoint. Các file
runtime không phụ thuộc API Node này. Chạy riêng từng SQL script trong một session
có quyền vận hành DB. Các script dùng hai tài xế nhàn rỗi, khóa ngắn trong transaction.

```text
supabase/tests/fast_road_dispatch_batches.sql
supabase/tests/road_distance_dispatch_regression.sql
supabase/tests/driver_rating_tiebreak_regression.sql
supabase/tests/driver_dispatch_preferences.sql
supabase/tests/dispatch_candidate_limit.sql
```

Khi sửa chế độ Về điểm đến hoặc RPC lưu chế độ, chạy thêm
`supabase/tests/destination_mode_daily_usage.sql`. Giới hạn từ 2026-11-20 là
2 lượt bắt đầu mỗi ngày theo giờ Việt Nam, làm mới ngày lúc 00:00; quy tắc
đếm/retry và triển khai nằm trong `docs/handoff/driver_dispatch_preferences.md`.
Không thêm điều kiện giới hạn đường vòng khi sửa các phần khác của phân công.

## Mốc kiểm thử bảo vệ giới hạn và tốc độ

`AGENTS.md` có mục bảo vệ điều phối cho các lần làm việc tiếp theo. Khi nhiệm vụ
khác không liên quan tới phân công, giữ phạm vi sửa ngoài các hàm điều phối.
Khi thay đổi liên quan tới tìm tài xế, chạy lệnh kiểm tra tập trung ở trên và
cập nhật tài liệu nếu tiêu chí đã duyệt thay đổi.

`dispatch_performance_test.mjs` kiểm tra số lượt gọi mạng với 1, 5 và 20 đơn,
cùng 20 tài xế. Kỳ vọng lần lượt 1, 1 và 2 request OSRM, mỗi đơn có một lượt
commit. Thời gian mạng được mô phỏng 500 ms cho routing và 50 ms cho commit,
ngân sách dưới 10 giây. Test này phát hiện việc vô tình gọi OSRM riêng từng đơn,
và phân biệt rõ với số đo độ trễ thiết bị thật.

Lượt kiểm tra khi bổ sung giới hạn đã đạt 46 Node tests, 22 kiểm thử Flutter cấu
hình Admin và analyze 3 file Dart liên quan. Đã xem render trường cấu hình ở
390 × 640 và 1440 × 900. Năm script SQL trong danh sách trên đều đạt, fixture
rollback gồm 25 tài xế giả lập, Admin/Customer, đổi giới hạn 20 → 10, snapshot
đơn và tương thích bản Admin cũ. Các tài khoản/đơn fixture còn lại bằng 0.

`business_system_configuration_regression.sql` cũ vẫn cố định cước 18.000đ cho
2 km, trong khi cấu hình Admin hiện tại là 15.000đ. Script này dừng tại assertion
`Base fee`. Đây là giới hạn fixture của script giá cước, cần chuẩn hóa dữ liệu
đầu vào riêng khi kiểm thử pricing. Không dùng kết quả đó làm số đo tốc độ phân công.
Chưa đo E2E trên hai thiết bị thật, chưa chạy full Flutter suite hoặc build phát hành.

## Khôi phục

Nếu v6 lỗi trên môi trường triển khai, đóng gói và deploy lại mã dispatcher v5
từ phiên bản Git trước rollout, gồm `index.ts`, `destination_dispatch.mjs`,
`road_distance.mjs`, `road_redis.mjs`. RPC cũ `road_dispatch_work(text)` vẫn có
thể phục vụ v5, và request mang `order_id` vẫn được v5 tiếp nhận. Giữ migration
đã áp dụng để bảo toàn lịch sử deploy. Lease từng đơn tự hết hạn sau tối đa
55 giây nếu worker chết. Các ràng buộc DB tiếp tục bảo vệ đơn/lời mời đang có.

## Khoảng cách trên lời mời GH-10539

Ngày 2026-11-20, GH-10539 được tìm lại lúc 11:37:22 UTC và gửi lời mời lúc
11:37:25 UTC, log OSRM ghi 183 m. App hiển thị 9.2 km tới điểm lấy vì tự tính
lại từ vị trí local. Cache hiển thị còn giữ kết quả theo mã đơn/tài xế/hạn lời
mời dù một quote server mới đã xuất hiện. Hai nguồn vị trí có thể lệch khi đổi
chế độ GPS hoặc mô phỏng. 183 m là số đo dùng để phát lời mời ở lần đó.

Migration `20261120114355_persist_offered_pickup_route.sql` đã áp dụng, lưu
`orders.offered_pickup_route` cùng transaction ghi lời mời. Snapshot chứa tài
xế, tọa độ gốc/điểm lấy, khoảng cách, thời gian và mốc lấy quote đã được RPC
commit xác minh. Cột là dữ liệu do server quản lý. Trigger chặn client ghi,
xóa snapshot khi lời mời bị gỡ, khi nhận đơn hoặc đổi điểm lấy/người được mời
mà chưa có quote mới. RLS của orders tiếp tục quản lý quyền đọc từng đơn.

Flutter đọc snapshot của đúng người được mời vào các trường pickup road quote
đã có. Lời mời có snapshot dùng khoảng cách này và chỉ gọi OSRM cho chặng
lấy → giao, bỏ qua GPS local ở bước hiển thị chặng tiếp cận. Quote server mới
thay thế cache local cũ. Snapshot đã nhận đơn tiếp tục đi qua delivery ETA đã
có. Các lời mời trước migration chưa có snapshot dùng luồng ước tính cũ.

Cập nhật/hot restart app tài xế để dùng phần đọc mới, kiểm tra trên lời mời
được phát sau migration. Khi cần đối soát, so khoảng cách trong
`offered_pickup_route.distance_meters` với log phát lời mời và nhãn trên app.
Không cần secret hoặc dependency mới. Nếu khôi phục UI, có thể dùng bản Flutter
cũ trong khi giữ cột và migration để bảo toàn lịch sử schema.

Đã tái hiện trường hợp 9.200 m local so với quote server 183 m bằng regression
trước sửa và xác nhận sau sửa. 34 Flutter tests trong bốn file bên dưới đạt,
analyze 4 file sửa sạch. 46 Node tests điều phối đạt. SQL snapshot, quyền ghi,
xóa snapshot, đường bộ/rating/chế độ nhận đơn và giới hạn 20 ứng viên đều đạt,
fixture rollback. Chưa xác nhận trên phiên app đang mở của người dùng hoặc
đo GPS thiết bị thật. Không chạy full suite/build phát hành.

```sh
cd packages/giaohang_mobile
flutter test --no-pub test/driver_order_route_distance_test.dart test/driver_order_distance_summary_test.dart test/driver_incoming_offer_layout_test.dart test/driver_demo_offer_acceptance_test.dart
```

SQL regression mới nằm ở `supabase/tests/offered_pickup_route.sql`.
