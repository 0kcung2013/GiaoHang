# ETA cố định khi nhận đơn — OSRM và LightGBM

## Bản triển khai ngày 17/12/2026

Đơn thường và Demo TP.HCM dùng cùng LightGBM dự đoán vận tốc từng đoạn. Cộng thời gian các đoạn để tính từng chặng. Đơn thường dùng giờ nhận đơn. Demo dùng 12 giờ hoặc 18 giờ ngày thường theo giờ Việt Nam. Hai chặng dùng chung mốc dự đoán, chia theo khoảng 15 phút. Thời gian lấy hàng và quy tắc ETA v11 giữ nguyên. Xem [hướng dẫn lấy hàng](handoff/eta_lightgbm_pickup_duration.md).

Kiểm tra `travel_duration_source` trên từng chặng của đơn mới. Giá trị kỳ vọng là `segment_speed_lightgbm_v1`. Khi gặp `osrm`, kiểm tra dữ liệu đoạn đường. Khi gặp `distance_25_kmh`, kiểm tra cả thời gian định tuyến OSRM. Đơn đã nhận vẫn đọc được bản ghi ETA cũ. Các công cụ huấn luyện và tệp mô hình dự đoán trực tiếp thời gian chỉ phục vụ đối chiếu lịch sử.

### Kiểm tra và triển khai

Giữ các migration ETA v11 và lấy hàng hiện có. Không cần migration hoặc secret mới. Hai hàm không còn dùng `ETA_LIGHTGBM_DEMO`. Dùng Node.js và Supabase CLI đã đăng nhập tài khoản có quyền triển khai.

```sh
node --test --test-reporter=spec experiments/eta_pickup/pickup_eta_test.mjs supabase/functions/_shared/delivery_eta_demo_test.mjs supabase/functions/_shared/delivery_eta_coverage_test.mjs supabase/functions/_shared/delivery_eta_test.mjs supabase/functions/assistant/faq_kb_test.mjs supabase/functions/assistant/playbooks_test.mjs supabase/functions/accept-driver-order/deadline_test.mjs
node tool/check_fast_dispatch.mjs
supabase functions deploy accept-driver-order refresh-order-eta --project-ref erlpzwfbpjogvaulcxni --use-api
```

Đợt này triển khai `accept-driver-order` v26 và `refresh-order-eta` v24. Kiểm tra cả hai ACTIVE, bật xác minh JWT và từ chối POST thiếu phiên người dùng. Chạy hai bộ SQL có rollback trong `supabase/tests` gồm `eta_delivery_arrival_target.sql` và `unified_lightgbm_pickup_duration.sql`. Nếu cần khôi phục, triển khai lại cả hai hàm cùng mã dùng chung từ bản ổn định trước đợt này. Giữ nguyên dữ liệu ETA đã ghi.

### Thực nghiệm và demo ngoại tuyến

Chạy `node experiments/eta_simulation/evaluate_segment_eta.mjs` với dữ liệu lưu sẵn trong `output/eta_simulation`. Cần `osrm_predictions.csv`, các tệp JSON trong `osrm_routes` và bốn tệp trong `segment_ai` gồm `training_speeds.csv`, `reserved_routes.json`, `held_out_route_features.json` và `held_out_routes.csv`. Nếu thiếu, khôi phục đúng bộ dữ liệu thí nghiệm. Không dùng lịch sử GPS.

Xem `segment_ai/osrm_segment_report.json`. Trong 40 tuyến, 29 tuyến trùng đoạn đường với tập huấn luyện hoặc xác thực. Trên 11 tuyến còn lại ở 4 thời điểm, MAE của OSRM là 0,874 phút và của LightGBM là 0,944 phút, tăng 8,04%. Kết quả chỉ áp dụng cho 44 trường hợp mô phỏng này.

Dùng Python và esbuild để tạo demo, playwright-core cùng Chrome hoặc Edge để kiểm tra. Mở `output/eta_pickup/demo/GiaoHang-ETA-demo.html` khi trình bày. Video MP4 cũ mô tả phiên bản trước.

```sh
node experiments/eta_pickup/demo/build.mjs
node experiments/eta_pickup/demo/check.mjs
```

### Kiểm tra bản đồ và thời gian giao trong Demo TP.HCM

Mở cùng đơn trên hai app. Chọn Demo TP.HCM bằng tài khoản có điểm
mô phỏng đã cấu hình, mở điều hướng và chưa bấm Start. App tài xế gửi
điểm đã chọn cho đơn ngay khi mở điều hướng. Nếu thiếu mẫu GPS phù hợp,
chỉ dùng lại tọa độ trùng điểm demo của tài khoản. Khi nhận tọa độ mới
cách vị trí cũ hơn 1 km trên đơn có `trafficDemoKey`, bản đồ khách đặt
lại khung nhìn. Nếu vẫn thấy vị trí cũ, kiểm tra tài khoản, đơn đang
điều hướng và kết nối Realtime của khách.

Thẻ tài xế hiển thị giờ dự kiến giao xong, thời gian còn lại và tổng
thời gian dự kiến từ khi nhận đơn. Mỗi chặng hiển thị một thời lượng.
Di chuột hoặc nhấn giữ dòng có nguồn dự báo để xem nguồn và thời gian
OSRM nếu có. Thay đổi này chỉ cần cập nhật hai app, không cần migration
hay cấu hình mới.

Quy tắc hiện tại: các thành phần ETA chỉ được tính một lần cho mỗi lần phân
công tài xế. Từ ngày 06/12/2026, bỏ **5 phút chuẩn bị xuất phát** khỏi ETA
(`preparation_minutes = 0`) để hiển thị sát thời gian thực tế nhất; xuất phát
sớm không còn trừ 5 phút trên snapshot mới (chỉ ghi `departed_at`). Các quy tắc
giám sát chưa xuất phát (nhắc phút 5, cảnh báo phút 8, thu hồi phút 10) giữ
nguyên độc lập.

Trước khi có tài xế, khách hàng chưa thấy số phút hoặc giờ giao dự kiến.
Khi có tài xế, lần tính hợp lệ đầu tiên lấy vị trí tài xế và hai tuyến OSRM,
chạy LightGBM rồi lưu kết quả trên đơn. Hai vai trò dùng cùng kết quả này.

Với mỗi chặng:

`T_chặng = OSRM.distance_meters / 1000 / 25 × 60 × K_LightGBM`

`T_ban_đầu = T_tài_xế_đến_lấy + T_nhận_hàng + T_lấy_đến_giao + 5 phút bàn giao`

Thời gian nhận hàng mặc định là 5 phút. Hai điểm lấy đã cấu hình có dự báo
theo kho và giờ đến dự kiến từ mô hình hồi quy trong PostgreSQL.

`Giờ_giao_ban_đầu = giờ nhận đơn trên server + T_ban_đầu`

OSRM cung cấp tuyến và khoảng cách đường bộ. Duration OSRM được lưu để
đối chiếu, không cộng thêm vào thời gian tính từ 25 km/h. Mốc dự kiến bám
thời điểm nhận đơn, không chuyển thành “giờ mở màn hình + toàn bộ thời gian”.

| Sự kiện | Hành vi ETA |
| --- | --- |
| Chờ sau khi nhận đơn | Giữ nguyên thời gian nhận hàng, 5 phút bàn giao và thời gian hai chặng đã tính (`preparation_minutes = 0`). Chỉ số phút còn lại giảm theo thời gian thực. |
| GPS xác nhận xuất phát (đơn mới) | Chỉ ghi `departed_at`, không trừ thêm 5 phút khỏi mốc dự kiến ban đầu (vì không còn cộng 5 phút chuẩn bị). Snapshot cũ trước ngày 06/12/2026 có `preparation_minutes = 5` vẫn giữ tương thích trừ 5 phút một lần nếu xuất phát trong 5 phút đầu. |
| Đến lấy, nhận hàng, đến giao, chờ lấy/giao | Không bỏ thành phần đã hoàn thành, không tính lại tuyến/model, không tự thêm thời gian. |
| Mở lại app, chuyển màn hình | Đọc lại dự báo đã lưu; không bắt đầu một phép tính mới. |
| Qua giờ dự kiến nhưng chưa giao xong | Giữ nguyên giờ dự kiến, báo **Đã quá giờ giao dự kiến**. Không tự kéo dài hoặc báo sắp đến. |
| Đã giao, hủy, chuyển luồng trả hàng | Ngừng hiển thị ETA giao của đơn đang hoạt động. |
| Phân công lại | Xóa ETA của lần phân công cũ, tạo mốc nhận đơn và phép tính riêng cho lần mới. |

Ví dụ: nhận đơn lúc 17:00, di chuyển lấy 2,4 phút + nhận hàng 5 phút + di chuyển
giao 12 phút + bàn giao 5 phút → tổng 24,4 phút → dự kiến giao 17:24. GPS xác
nhận xuất phát lúc 17:02 vẫn giữ mốc 17:24 và không trừ thêm 5 phút.

Thời gian nhận hàng và bàn giao giữ mức 5 phút mỗi phần; thời gian chuẩn bị
xuất phát đã được bỏ từ 06/12/2026 (`preparation_minutes = 0`). Áp dụng cho lần
tính ETA đầu tiên sau khi deploy migration và Edge Functions; snapshot đã lưu
trước rollout giữ nguyên giá trị đã chốt.

Bộ nhận diện xuất phát vẫn yêu cầu các mẫu GPS di chuyển liên tiếp, tổng
dịch chuyển ít nhất 30 m; loại mẫu cũ, sai số lớn và nhảy GPS. RPC chỉ cho
tài xế được phân công ghi mốc xuất phát theo giờ server. Bấm Start chưa phải
là bằng chứng di chuyển; mô phỏng phải tạo đủ mẫu hợp lệ. Các trạng thái,
bằng chứng lấy/giao và giám sát hành trình giữ luồng hiện có.

Tái sử dụng model `hcm_utraffic_lgbm_v2_road_profile`; không retrain và không
thu thập dataset mới. Tuyến được chia đoạn khoảng 250 m; model dùng vị trí,
đặc trưng đường, giờ và thứ trong tuần ở UTC+7. Hệ số tổng hợp theo chiều dài
nằm trong khoảng 1–2,2, chỉ nhân thời gian di chuyển. Dự báo giao thông cho
chặng lấy → giao dùng thời điểm bắt đầu chặng dự kiến trong phép tính ban
đầu. Khi trừ 5 phút, không chạy lại model theo thời điểm mới.

Ngoài vùng dữ liệu model, dùng hệ số 1 và công khai ước tính tuyến ở 25 km/h.
Không cộng thêm hệ số giờ cao điểm khác. Đây là dự báo giao thông lịch sử,
không phải quan trắc kẹt xe realtime.

Chỉ tái sử dụng `orders.delivery_eta` (JSONB), không thêm bảng hoặc cột.
Snapshot phiên bản 2 có `calculation_mode=assignment_once_v1`, mốc nhận/
xuất phát, `computed_at` của lần tính đầu, hai chặng và hệ số đã tính,
`initial_total_minutes`, `initial_predicted_at`, `predicted_at` và
`preparation_removed_minutes` bằng 0 hoặc 5. Trường `remaining_minutes`
trong snapshot giữ tổng thời lượng kế hoạch sau ngoại lệ; số phút còn lại
trên UI được tính từ `predicted_at` và giờ server. Thẻ trên chi tiết và bản đồ
tài xế hiển thị thêm tổng thời gian dự kiến từ lúc nhận đơn, làm tròn lên phút.
Nếu thiếu tổng hợp lệ, dùng chênh lệch `predicted_at` và `assigned_at`. Ẩn dòng
này khi thiếu mốc. Cập nhật app Driver để áp dụng, không cần migration. Không lưu tọa độ, polyline hay lịch sử GPS trong snapshot và không đổi
pipeline R2.

Trigger giữ snapshot khi đổi trạng thái lấy/giao. RPC commit chỉ chấp nhận
kết quả đầu tiên trong cùng lần phân công; những phép tính về sau không ghi
đè, kể cả có `computed_at` mới hơn. Nếu GPS xác nhận xuất phát trong lúc
OSRM đang chạy, commit áp dụng ngoại lệ lên kết quả gốc. Lặp RPC xuất phát
không đổi mốc và không trừ thêm. Đổi tài xế/lần phân công hoặc kết thúc đơn
vẫn ngăn phản hồi cũ ghi sai ngữ cảnh.

Client tiếp tục đồng bộ mỗi 20 giây khi quan sát đơn để nhận ngoại lệ 5 phút
và hiệu chỉnh đồng hồ. Khi đã có snapshot cố định, Edge trả ngay kết quả
đã lưu, không đọc GPS, gọi OSRM hoặc LightGBM lần nữa. `computed_at` cũ
không làm một dự báo cố định bị coi là lỗi. GPS cũ hơn 3 phút hoặc OSRM lỗi
chỉ chặn phép tính đầu nếu chưa có ETA. Sau khi có ETA, mất GPS không đổi
dự báo. Mất kết nối đồng bộ được báo riêng trên dự báo đang giữ trong phiên.

`orders.estimated_delivery_at` là hạn nghiệp vụ do backend cấp cho quy
tắc giao muộn hiện có. Từ 13/12/2026, khi lưu ETA đầu tiên, server cộng vào
`initial_predicted_at` phần dự phòng bằng 30% của `initial_total_minutes`,
làm tròn lên theo phút, tối thiểu 5 và tối đa 15 phút. Hạn đã cấp giữ nguyên
kể cả khi ETA được trừ thời gian chuẩn bị.
Chưa có ETA thì chưa cấp hạn; refresh có thể thử lại khi GPS/OSRM phục hồi. Xem
[công thức hạn giao](driver_delivery_deadline.md).

Kiểm chứng ngày 10/10/2026: 24 kiểm thử Node; 45 kiểm thử Flutter tập trung
cho ETA, dashboard, tracking, chat và luồng tài xế đã đạt. Analyze feature
ETA và test không có issue. SQL regression đã kiểm tra lưu một lần, đến
sớm không đổi dự báo, trừ đủ 5 phút đúng một lần, ranh giới phút thứ 5,
xuất phát đồng thời với phản hồi tuyến, phân công lại, quyền RPC và bảo
toàn hạn giao; fixture được rollback.

Đã kiểm tra ảnh render bằng font thiết kế ở 320 dp với chữ 160%, 390 dp và
1024 dp; cả trạng thái đủ 5 phút và đã trừ 5 phút hiển thị rõ. Số bảng public
trước/sau là 25; không còn đơn fixture `TEST-ETA`, không tạo lại `driver_locations`.

Migration đầu `20261010135805_staged_delivery_eta.sql` đã thêm cột ETA.
Migration `20261010145042_fixed_assignment_eta.sql` đã áp dụng để sửa các hàm
trên cột có sẵn. Edge `refresh-order-eta` phiên bản 3 đang ACTIVE, kiểm tra JWT
vẫn bật. SQL regression đã đạt trước và sau triển khai, rollback fixture. Xem
[kịch bản kiểm thử đã chỉnh](staged_delivery_eta_test_plan.md) để kiểm tra
trên thiết bị thật. Các test logic/mô hình không thay thế số liệu MAE/RMSE
của ETA giao hàng thực tế; chưa chạy full suite hoặc giao đơn thật để xác
nhận toàn bộ luồng.

Lượt điều chỉnh bỏ thời gian chuẩn bị xuất phát (06/12/2026):
- Backend ETA (`supabase/functions/_shared/delivery_eta.mjs`): đặt
  `preparation_minutes = 0`, giữ `pickup_minutes = 5`, `handoff_minutes = 5`;
  `applyEarlyDeparture` không trừ 5 phút cho snapshot mới.
- Migration `supabase/migrations/20261206083500_remove_eta_preparation_minutes.sql`:
  cập nhật `private.apply_fixed_eta_departure` để không trừ 5 phút hoặc ghi lại
  `preparation_minutes = 5` trên snapshot mới khi nhận GPS xuất phát hoặc khi
  `commit_order_delivery_eta` chạy với `departed_at = NULL`; giữ tương thích
  ngược cho snapshot cũ còn `preparation_minutes = 5`.
- Cần áp dụng migration lên Supabase và deploy lại hai Edge Functions dùng
  chung `_shared/delivery_eta.mjs`: `accept-driver-order` và
  `refresh-order-eta`. Không đổi biến môi trường, secrets, RLS hay lịch cron
  giám sát phân công.
- Khôi phục an toàn: nếu cần hoàn tác, đặt lại `preparation_minutes: 5` trong
  `delivery_eta.mjs`, deploy lại 2 Edge Functions (hàm SQL
  `apply_fixed_eta_departure` tự đọc `preparation_minutes` từ snapshot nên tự
  tương thích cả 0 và 5 phút).

### Dự đoán thời gian lấy hàng theo kho

`private.warehouse_pickup_samples` lưu hai mốc giờ server từ “Đã đến nơi
lấy hàng” đến “Đã lấy hàng”. Trigger trên `orders` ghi một mẫu hợp lệ mỗi
lần phân công, dùng `order_id` và `delivery_eta.assigned_at` để chống trùng.
Hai mã kho được đối chiếu với tọa độ điểm lấy mẫu bằng
`private.warehouse_pickup_key`. Nếu đổi tọa độ demo, cập nhật cả hàm nhận
diện kho trong migration mới và `traffic_demo_scenario.dart`.

Migration tạo 24 cặp mốc mô phỏng cho mỗi kho, có nhãn `synthetic`. RPC
`predict_warehouse_pickup_minutes` khớp hồi quy tuyến tính theo kho với
biến cao điểm 07–09h và 17–19h theo giờ Việt Nam. Khi một kho có từ 5 mẫu
`observed`, RPC dùng tối đa 200 mẫu thật gần nhất ở kho đó. Nếu một
nhóm giờ có ít hơn 2 mẫu, dùng trung bình của tập đang xét. Thời gian dự
báo được làm tròn đến phút và giới hạn từ 1 đến 60 phút. Các lượt thiếu mốc
hoặc chờ hơn 60 phút không được dùng để huấn luyện.

Hai Edge Functions lấy giờ dự kiến đến kho từ thời gian nhận đơn và
chặng đi lấy, gọi RPC bằng quyền server rồi lưu số phút cùng nguồn và số
mẫu vào `orders.delivery_eta`. Mặc định 5 phút khi RPC lỗi hoặc điểm lấy
nằm ngoài hai kho. Màn Theo dõi hiển thị số phút đã lưu trong ETA của lần
phân công. Bản xem trước báo giá vẫn là demo với 5 phút giả định đến kho
và thời gian nhận hàng mô phỏng.

Áp dụng migration `20261209040354_warehouse_pickup_duration_training.sql`
trước khi deploy `accept-driver-order` và `refresh-order-eta`. Dùng cấu hình
Supabase và OSRM hiện có. Kiểm tra bằng `delivery_eta_demo_test.mjs`,
`supabase/tests/warehouse_pickup_duration_training.sql` và
`supabase/tests/staged_delivery_eta.sql`. Trên app, tạo một đơn mới ở mỗi
kho, cho tài xế nhận đơn và mở “Chi tiết thời gian” trên màn Theo dõi.
Để quay lại bản trước, triển khai lại hai Edge Functions của bản trước.
Dữ liệu đã thu có thể tiếp tục lưu trong bảng. Nếu cần dừng thu mẫu, gỡ
trigger qua migration hoàn tác.


Lượt mở rộng thu mẫu mọi điểm lấy hàng (10/12/2026):
- Migration `20261210044700_capture_all_order_pickup_samples.sql`:
  - Mở rộng `warehouse_pickup_samples_warehouse_key_check` và `private.warehouse_pickup_key` để ngoài 2 kho demo (`warehouse_1`, `warehouse_2`), mọi tọa độ lấy hàng hợp lệ khác được gán key theo cụm tọa độ ~11m (`loc:<lat_4dp>,<lng_4dp>`).
  - Trigger `warehouse_pickup_sample_after_collection` tự động ghi mẫu `observed` cho mọi đơn hoàn tất lấy hàng hợp lệ (≤ 60 phút), đồng thời nạp lại các đơn lịch sử hợp lệ có sẵn.

Lượt thống nhất LightGBM cho thời gian lấy hàng (17/12/2026):
- Migration `20261217123000_unified_lightgbm_pickup_duration.sql`:
  - Tạo bảng `private.pickup_duration_models` lưu phiên bản mô hình LightGBM, chỉ số đánh giá và rollback tức thì qua `private.activate_pickup_duration_model`.
  - Hỗ trợ định danh điểm lấy ổn định theo doanh nghiệp `biz:<business_owner_id>@<lat_4dp>,<lng_4dp>`, giữ nguyên 2 kho demo và lưới chặt ~11m cho đơn cá nhân (không gộp bán kính rộng).
  - Cập nhật `public.commit_order_delivery_eta` chấp nhận `warehouse_pickup_lightgbm_v1` cho cả đơn thường lẫn đơn demo, giữ nguyên hoàn toàn hạn giao thích ứng `30%` (5–15 phút).
- Luồng ETA mới (`delivery_eta_predictors.mjs`, `delivery_eta_pickup_registry.mjs`, `delivery_eta.mjs`) bỏ hồi quy tuyến tính, dùng thống nhất LightGBM + mặc định 5 phút cho mọi đơn.
- Flutter Debug và Release hiển thị thống nhất theo snapshot backend (`order_eta_providers.dart`). Xem chi tiết vận hành, GitHub Actions và rollback tại [docs/handoff/eta_lightgbm_pickup_duration.md](handoff/eta_lightgbm_pickup_duration.md).

### Lượt điều chỉnh ETA v11: Dự kiến đến điểm giao (`eta_target = 'delivery_arrival'`)

Từ phiên bản snapshot `version = 11` (`eta_target = 'delivery_arrival'`), ETA biểu diễn **giờ dự kiến tài xế đến điểm giao** (bỏ riêng 5 phút bàn giao cuối `H = 5` khỏi ETA, nhưng giữ nguyên `handoff_minutes = 5` trong snapshot để tính hạn hoàn thành đơn):

- `T = T_tài_xế_đến_lấy + T_lấy_hàng + T_lấy_đến_giao` (`preparation_minutes = 0`).
- `ETA = giờ nhận đơn trên server + T` (tính bằng thời lượng thực chính xác đến mili-giây, không làm tròn từng chặng).
- `H = handoff_minutes = 5` phút (chỉ dùng cho hạn hoàn thành đơn).
- `B = min(15, max(5, ceil(0,30 × (T + H))))` (phút dự phòng, làm tròn lên ở backend).
- `Hạn hoàn thành đơn = ETA + H + B` (trùng khớp tuyệt đối với công thức hạn cũ trên cùng đầu vào).

Ví dụ: tài xế nhận đơn lúc **17:00**, đi đến điểm lấy **4 phút**, lấy hàng **5 phút**, đi đến điểm giao **6 phút**:
- `T = 15 phút` → **Dự kiến đến điểm giao (ETA): 17:15**.
- `T + H = 20 phút` → `B = ceil(0,30 × 20) = 6 phút`.
- **Hạn hoàn thành đơn (`estimated_delivery_at`): 17:26** (`17:15 + 5 + 6`).

Tương thích phiên bản và giao diện:
- Snapshot mới có `version = 11` và `eta_target = 'delivery_arrival'`. Snapshot cũ (`version <= 10`, không có `eta_target = 'delivery_arrival'`) giữ nguyên giá trị đã chốt, nhãn cũ và hạn cũ; không cập nhật hàng loạt đơn đang chạy hoặc đơn lịch sử.
- Khi tài xế xác nhận đã đến điểm giao (`confirm_driver_delivery_arrival` ghi log `'Tài xế đã đến điểm giao'`), `refresh-order-eta` trả thêm `delivery_arrived_at` trong response (không sửa snapshot `orders.delivery_eta`) để ứng dụng dừng đếm ngược đến điểm giao và hiển thị **Đang chờ bàn giao**.
- Quá giờ ETA nhưng chưa quá `estimated_delivery_at`: hiển thị **Đã qua giờ dự kiến đến** (cảnh báo nhẹ, không tính vi phạm giao muộn). Chỉ quá `estimated_delivery_at` khi hoàn tất đơn mới tính giao muộn theo quy tắc hiện có.
- Chi tiết ETA v11 chỉ liệt kê 3 thành phần (`Đi đến điểm lấy`, `Lấy hàng`, `Đi đến điểm giao`); 5 phút bàn giao được giải thích ở phần **Hạn hoàn thành đơn** (trên app Tài xế).

Thứ tự triển khai an toàn (rolling deploy) và khôi phục:
1. Áp dụng migration `supabase/migrations/20261217133000_eta_delivery_arrival_target.sql` **trước** khi deploy Edge Functions. Hàm `commit_order_delivery_eta` mới đồng thời hỗ trợ cả snapshot v10 lẫn v11 nên không gây lệch hạn trong lúc nâng cấp từng phần.
2. Deploy lại các Edge Functions liên quan: `accept-driver-order`, `refresh-order-eta` và `assistant` (trợ lý đọc riêng `predicted_at` và `estimated_delivery_at`).
3. Cập nhật ứng dụng Flutter (`customer_app`, `driver_app`, `operations_web`).
4. **Rollback:** chỉ cần deploy lại phiên bản cũ (v10) của `accept-driver-order` và `refresh-order-eta`; không bắt buộc hạ cấp SQL ngay vì `commit_order_delivery_eta` v11 vẫn xử lý chuẩn snapshot v10. Không dùng lại migration cũ `20261213061025_eta_lightgbm_demo_pickup_allowance.sql` (đặt hạn về +25 phút).
