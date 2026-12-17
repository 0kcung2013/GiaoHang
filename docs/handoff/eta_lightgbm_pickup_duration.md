# Bàn giao: LightGBM thống nhất dự đoán thời gian lấy hàng (Pickup Duration)

Cập nhật ngày **17/12/2026** sau khi người dùng phê duyệt ngoại lệ huấn luyện lại riêng mô hình thời gian lấy hàng (không dùng lịch sử GPS, giữ nguyên phân công tài xế, hạn giao thích ứng 30% [5..15 phút] và pipeline GPS/R2).

## 1. Quy tắc nghiệp vụ và phạm vi

- **Một phương pháp duy nhất cho thời gian lấy hàng:**
  - Dùng **LightGBM** (`pickup_duration_source = 'warehouse_pickup_lightgbm_v1'`) khi địa điểm lấy hàng thuộc danh sách địa điểm đủ điều kiện trong phiên bản mô hình đang kích hoạt và đầu ra hợp lệ trong `(0, 60]` phút (làm tròn nguyên `1..60`).
  - Dùng **mặc định 5 phút** (`pickup_duration_source = 'default_5m'`) kèm `pickup_fallback_reason` khi địa điểm mới (`location_new`), chưa đủ mẫu (`insufficient_samples`), chưa đủ số ngày (`insufficient_days`), chưa qua đợt huấn luyện (`pending_training`), đầu vào không hợp lệ (`invalid_input`), mô hình lỗi (`model_unavailable` / `inference_error`) hoặc giá trị dự đoán bất hợp lệ (`invalid_prediction`).
  - **Không gọi hồi quy tuyến tính** (`predict_warehouse_pickup_minutes`) trong luồng ETA mới (chỉ giữ logic đối chứng ngoại tuyến trong script đánh giá).
  - **Không phân biệt đơn thường và đơn demo** về nguyên tắc chọn phương pháp dự đoán thời gian lấy hàng.
  - **Hai kho demo (`warehouse_1` ~3 phút, `warehouse_2` ~10 phút)** tiếp tục được hỗ trợ bằng LightGBM với nhãn `sample_source = 'synthetic'` để phục vụ bảo vệ đồ án.
- **Nhận diện địa điểm lấy hàng (không gom bán kính rộng 40m):**
  1. Hai kho mẫu: khớp tọa độ `±0.000001°` → `warehouse_1`, `warehouse_2`.
  2. Đơn doanh nghiệp có `business_owner_id`: `biz:<business_owner_id>@<lat_4dp>,<lng_4dp>` (tránh gộp nhầm hai cửa hàng khác chủ nằm sát nhau).
  3. Đơn cá nhân không có `business_owner_id`: `loc:<lat_4dp>,<lng_4dp>` (~11m, làm tròn nửa lên khớp giữa SQL `round(numeric, 4)`, Python `Decimal.ROUND_HALF_UP` và JS).
  4. Không xác định được hoặc chưa nằm trong danh sách địa điểm của mô hình → mặc định **5 phút**.
- **Chống rò rỉ dữ liệu:**
  - Chia tập theo thứ tự thời gian nhận đơn (`assigned_at`), giữ mọi lần phân công của cùng đơn hàng trong cùng phân vùng.
  - Mọi đặc trưng thống kê lịch sử của địa điểm khi huấn luyện chỉ tính từ các mẫu đã hoàn thành **trước thời điểm nhận đơn** (`collected_at < assigned_at`).
  - Loại trừ đơn có `traffic_demo_key`, mã đơn thử nghiệm (`TEST-`/`DEMO-`/`QA-`), thao tác bấm nhanh dưới ngưỡng cấu hình (`min_observed_duration_seconds = 30`) và hai kho demo khỏi tập `observed`.

## 2. Cấu hình mặc định và ngưỡng có thể điều chỉnh

Ngưỡng ban đầu (cấu hình được qua tham số dòng lệnh của `experiments/eta_pickup/train.py` và `experiments/eta_pickup/retrain_pipeline.py`, chưa coi là ngưỡng đã chứng minh thực nghiệm trên đơn vận hành thương mại):

| Tham số | Giá trị mặc định | Ý nghĩa |
| --- | --- | --- |
| `--min-samples` | `20` | Số mẫu `observed` hợp lệ tối thiểu tại một địa điểm |
| `--min-days` | `3` | Số ngày lịch Việt Nam (UTC+7) tối thiểu có mẫu |
| `--min-observed-seconds` | `30` | Sàn loại thao tác bấm thử quá nhanh |
| `--min-new-samples` | `10` | Số mẫu mới tối thiểu ở các điểm đã hỗ trợ để kích hoạt huấn luyện lại |

**Hiện trạng dữ liệu Supabase ngày 17/12/2026:**
- `private.warehouse_pickup_samples`: 96 mẫu (48 `synthetic` tại 2 kho demo; 48 `observed` tại 27 địa điểm, trong đó 18 mẫu có dấu demo, 1 mẫu tại `warehouse_2`, 29 mẫu ứng viên không dấu demo tại 20 địa điểm với 14/29 mẫu dưới 1 phút).
- Số địa điểm `observed` đạt ngưỡng 20 mẫu: **0/27**. Do đó hiện tại chỉ có 2 kho demo chạy LightGBM; mọi địa điểm khác mặc định 5 phút và tiếp tục tự động tích lũy mẫu qua trigger `warehouse_pickup_sample_after_collection`.

## 3. Kiến trúc triển khai và các thành phần

- **Database Migration:** `supabase/migrations/20261217123000_unified_lightgbm_pickup_duration.sql` (đã áp dụng lên Supabase `erlpzwfbpjogvaulcxni`).
  - Bảng mới `private.pickup_duration_models` (RLS bật, thu hồi toàn bộ quyền từ `PUBLIC`/`anon`/`authenticated`, chỉ `service_role`; partial unique index đảm bảo tối đa 1 mô hình `is_active = true`).
  - Role quyền tối thiểu `pickup_model_trainer` (`NOLOGIN` mặc định): không có quyền đọc bất kỳ bảng nghiệp vụ nào (`users`, `orders`, `drivers`, `warehouse_pickup_samples`); chỉ được `EXECUTE` 3 hàm `private.export_pickup_training_samples()` (không chứa PII), `private.get_active_pickup_duration_model_summary()` và `private.publish_pickup_duration_model(...)`.
  - Hàm `public.get_active_pickup_duration_model()` (chỉ `service_role`) cho Edge Functions tải mô hình đang kích hoạt.
  - Hàm `private.activate_pickup_duration_model(p_version)` (chỉ `service_role`) để rollback tức thì về bất kỳ phiên bản cũ hợp lệ nào.
  - Hàm `public.commit_order_delivery_eta`: giữ nguyên hoàn toàn hạn giao thích ứng `30%` (tối thiểu 5 phút, tối đa 15 phút), mở điều kiện chấp nhận `pickup_duration_source = 'warehouse_pickup_lightgbm_v1'` có `pickup_minutes` nguyên trong `[1, 60]` cho cả đơn thường và đơn demo. **Không áp dụng** migration cũ `20261213061025_eta_lightgbm_demo_pickup_allowance.sql`.
- **Backend Edge Functions:**
  - `supabase/functions/_shared/delivery_eta_pickup_model.mjs`
  - `supabase/functions/_shared/delivery_eta_pickup_registry.mjs` (cache RAM 5 phút, timeout 1 giây, fallback sang bản đóng gói sẵn)
  - `supabase/functions/_shared/delivery_eta_predictors.mjs` (bỏ gọi `predict_warehouse_pickup_minutes`, dùng LightGBM thống nhất cho mọi đơn, dùng [vận tốc từng đoạn](../staged_delivery_eta.md) cho cả đơn thường và demo)
  - `supabase/functions/_shared/delivery_eta.mjs`
  - `supabase/functions/accept-driver-order/index.ts` và `supabase/functions/refresh-order-eta/index.ts` (đọc thêm `business_owner_id`)
- **Flutter Mobile:**
  - `packages/giaohang_mobile/lib/features/delivery_eta/order_eta_providers.dart`: bỏ ghi đè cục bộ ở chế độ Debug để Debug, Release và Backend luôn hiển thị cùng 1 ETA.
  - `packages/giaohang_mobile/lib/features/delivery_eta/models/order_eta.dart` và `widgets/order_eta_panel.dart`: hiển thị nguồn `LightGBM` / `Mặc định` khớp backend.
- **Huấn luyện & Tự động hóa hàng ngày:**
  - `experiments/eta_pickup/pickup_features.py`, `train.py`, `retrain_pipeline.py`, `requirements-retrain.txt`
  - `.github/workflows/retrain-pickup-lightgbm.yml`: chạy định kỳ hằng ngày lúc 03:00 giờ Việt Nam (`0 20 * * *` UTC) + chạy tay `workflow_dispatch` (hỗ trợ `dry_run` và `force`).

## 4. Phân biệt phần đã tự động hóa và phần cần vận hành cấu hình

### Đã hoàn tất
- Migration DB + seed phiên bản đầu tiên `pickup_lgbm_unified_v1` đang `active` trong `private.pickup_duration_models`.
- Code Backend, Flutter, Python pipeline, GitHub Actions workflow và kiểm thử tập trung.

### Phần cần người vận hành thiết lập thủ công
1. **Deploy lại 2 Edge Functions bằng đúng tài khoản Supabase của dự án DATN (`erlpzwfbpjogvaulcxni`):**
   ```powershell
   supabase login
   supabase functions deploy accept-driver-order refresh-order-eta --project-ref erlpzwfbpjogvaulcxni --use-api
   ```
2. **Kích hoạt tự động huấn luyện hằng ngày trên GitHub Actions (khi sẵn sàng):**
   - Trong Supabase SQL Editor, cấp quyền đăng nhập và đặt mật khẩu mạnh cho role tối thiểu quyền `pickup_model_trainer`:
     ```sql
     ALTER ROLE pickup_model_trainer WITH LOGIN PASSWORD '<mat_khau_manh_tu_tao>';
     ```
   - Trên GitHub → *Settings → Secrets and variables → Actions*:
     - **Variables:**
       - `PICKUP_TRAINER_PGHOST`: host Session Pooler Supabase (vd `aws-0-ap-southeast-1.pooler.supabase.com`)
       - `PICKUP_TRAINER_PGPORT`: `5432`
       - `PICKUP_TRAINER_PGDATABASE`: `postgres`
       - `PICKUP_TRAINER_PGUSER`: `pickup_model_trainer.erlpzwfbpjogvaulcxni`
     - **Secrets:**
       - `PICKUP_TRAINER_PGPASSWORD`: mật khẩu vừa đặt cho `pickup_model_trainer` (không ghi vào Git hay tài liệu).
   - Push workflow `.github/workflows/retrain-pickup-lightgbm.yml` lên nhánh mặc định. Chạy thử bằng *Actions → Run workflow* với `dry_run = true` (mặc định) và `force = true` để kiểm tra cả khi chưa đủ mẫu mới. Kiểm tra kết quả đánh giá trong log trước khi bật lịch.
   - Đặt biến GitHub Actions `PICKUP_TRAINER_ENABLED=true` để bật lịch. Đổi thành `false` để tạm dừng các lần chạy theo lịch. Chạy tay vẫn hoạt động khi tắt lịch.

- **Lưu ý tích hợp với ETA v11 (`eta_target = 'delivery_arrival'`):**
  - Mô hình LightGBM thời gian lấy hàng, ngưỡng 20 mẫu / 3 ngày, bảng `private.pickup_duration_models`, hai kho mẫu và GitHub Actions giữ nguyên hoàn toàn.
  - Ở ETA v11 (`supabase/migrations/20261217133000_eta_delivery_arrival_target.sql`), ETA chỉ cộng 3 thành phần (`đi lấy + lấy hàng + đi giao`, bỏ 5 phút bàn giao khỏi ETA nhưng giữ `handoff_minutes = 5` để tính hạn hoàn thành đơn không đổi). Với tuyến ngắn có LightGBM dự đoán lấy hàng dưới 5 phút (ví dụ 3 phút), ngưỡng kiểm tra sàn `initial_total_minutes` trong `commit_order_delivery_eta` là `pickup_minutes` (thay vì `5 + pickup_minutes`). Xem chi tiết triển khai và rollback tại [docs/staged_delivery_eta.md](../staged_delivery_eta.md).

## 5. Kiểm tra và khôi phục an toàn (Rollback)

- **Chạy kiểm thử tập trung:**
  ```powershell
  $py = 'experiments/utraffic_speed/.venv/Scripts/python.exe'
  & $py -m unittest discover -s experiments/eta_pickup -p "test_*.py" -v
  node --test experiments/eta_pickup/pickup_eta_test.mjs supabase/functions/_shared/delivery_eta_demo_test.mjs supabase/functions/_shared/delivery_eta_coverage_test.mjs supabase/functions/_shared/delivery_eta_test.mjs
  cd packages/giaohang_mobile
  flutter analyze lib/features/delivery_eta test/order_eta_lightgbm_test.dart test/order_eta_test.dart
  flutter test test/order_eta_lightgbm_test.dart test/order_eta_test.dart
  ```
  Và chạy script SQL rollback `supabase/tests/unified_lightgbm_pickup_duration.sql`.
- **Rollback mô hình (không cần deploy lại Edge Functions):**
  ```sql
  SELECT private.activate_pickup_duration_model('<ten_phien_ban_cu>');
  ```
  Mọi Edge Function tự cập nhật sau tối đa 5 phút (hết TTL cache). Các ETA lịch sử đã chốt trên `orders.delivery_eta` không bao giờ bị thay đổi.
- **Sự cố thường gặp:**
  - Nếu `retrain_pipeline.py` báo `skipped` (`insufficient_new_data`): bình thường khi chưa có cửa hàng mới đạt ngưỡng hoặc chưa đủ mẫu mới.
  - Nếu mô hình mới bị ghi `status = 'rejected'`: xem cột `rejection_reason` và `metrics` trong `private.pickup_duration_models`; mô hình cũ vẫn tiếp tục hoạt động bình thường.
  - Đánh giá thời gian lấy hàng riêng. Kết quả dự đoán trực tiếp thời gian di chuyển trước đây không áp dụng cho phiên bản hiện tại. Dữ liệu `observed` chưa xác minh không dùng để kết luận về hiệu quả thương mại.
