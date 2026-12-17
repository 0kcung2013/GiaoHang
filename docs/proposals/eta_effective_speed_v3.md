# Kế hoạch: LightGBM vận tốc hành trình v3 (có thời gian dừng)

Ngày lập: 18/12/2026. Người dùng đã duyệt hướng và bảng tham số (cổng 1) ngày 18/12/2026.
**Đã thực hiện:** kết quả, khác biệt so với kế hoạch và cách chạy lại ở
[bàn giao v3](../handoff/eta_segment_speed_v3.md). Khác biệt khi cài đặt: thời gian chờ rải theo
trọng số 0,5 + p thay cho tam giác thuần (để ít bị cắt ở ngưỡng 5 km/h); độ gần làm tròn 0,1;
vùng nút giao cắt mỗi 15 m. Mục dưới giữ nguyên bản kế hoạch. Các bước có đánh dấu **[cổng]**
cần người dùng xác nhận trước khi đi tiếp.

## 1. Vấn đề và mục tiêu

Đơn GH-10670 (1,33 km, thấp điểm) có thời gian di chuyển dự đoán 2 phút, vận tốc
trung bình khoảng 40 km/h. Mô hình v2 chỉ dự đoán **vận tốc khi xe đang chạy đều**.
Nhãn của nó không có thời gian dừng ở đèn đỏ, giảm tốc ở nút giao, khởi hành và đỗ
xe ở đầu/cuối chặng. Ngoài ra, ngưỡng dưới 15 km/h làm vận tốc không thể xuống thấp
như thực tế quanh các điểm dừng.

**Mục tiêu:** mô hình v3 dự đoán **vận tốc hành trình hiệu dụng**, tức vận tốc trung
bình đã tính cả thời gian dừng, trên từng đoạn. Ràng buộc:

- Vẫn đúng một mô hình LightGBM thời gian di chuyển. Không thêm mô hình thứ hai.
- Giữ nguyên công thức `T = Σ dᵢ/vᵢ`, cùng một `speed_profile` cho ETA, màu đường
  và xe mô phỏng.
- Không đổi ETA v11, mô hình lấy hàng, phân công tài xế, pipeline GPS/R2 hay cơ sở
  dữ liệu.

**Không phải mục tiêu:** chứng minh v3 chính xác hơn trên đường thật. Tham số vẫn là
giả định; v3 chỉ hợp lý hơn về cấu trúc. Báo cáo phải nêu đúng như vậy.

## 2. Thiết kế nhãn

### 2.1. Vận tốc chạy (giữ từ v2, bỏ trừ cố định cho đèn và giao lộ)

```
cruise = clip(base[class] + (variation − 0,5)·spread[class] − peak·reduction[class] − 6·bend, 8, 50)
cruise = cruise − turn·(cruise − min(cruise, corner))      # giữ logic cua của v2
```

Hai số hạng `−1,2·junction − 2,5·signal` của v2 bị bỏ, vì phần dừng giờ được tính
bằng thời gian chờ ở mục 2.2, tránh tính hai lần.

### 2.2. Thời gian chờ rải theo vùng tiếp cận

Mỗi loại điểm dừng có một thời gian chờ trung bình Δ (giây) và một vùng tiếp cận dài
L (mét). Trong vùng đó, thời gian chờ được rải theo hàm tam giác: càng gần điểm dừng,
thời gian thêm càng nhiều. Gọi p ∈ [0, 1] là độ gần, với p = 1 tại điểm dừng và
p = 0 ở mép vùng. Thời gian thêm trên mỗi mét là `2·p·Δ/L`. Khi lấy tích phân trên cả
vùng, tổng thời gian thêm đúng bằng Δ.

```
giây/mét = 3,6/cruise + 2·p_sig·Δ_sig/L_sig + 2·p_jct·Δ_jct/L_jct + 2·p_end·Δ_end/L_end
speed_kmh = clip(3,6 / giây_mét, 5, 50)          # ngưỡng dưới 15 → 5 km/h
```

Δ tăng theo mức cao điểm: `Δ = Δ_thấp + peak·(Δ_cao − Δ_thấp)`.

### 2.3. Tham số giả định (chưa có căn cứ đo, phải công khai)

| Tham số | Thấp điểm | Cao điểm | Vùng L | Ghi chú |
|---|---:|---:|---:|---|
| Đèn tín hiệu (`Δ_sig`) | 12 s | 30 s | 60 m trước nút | Nút có `highway=traffic_signals` trên tuyến |
| Nút giao không đèn (`Δ_jct`) | 2 s | 5 s | 30 m trước nút | Nút bậc ≥ 3 |
| Đầu chặng và cuối chặng (`Δ_end`) | 12 s mỗi đầu | 12 s | 80 m | Khởi hành, ra hẻm; tìm địa chỉ, đỗ xe |
| Ngưỡng vận tốc | 5–50 km/h | | | Thay khoảng 15–50 |
| Nhiễu nhãn | N(0; 0,35) km/h | | | Giữ như v2 |

Khi nhiều vùng chồng nhau, mỗi loại lấy p lớn nhất chứ không cộng dồn, để các nút
dày đặc không làm vận tốc sụp. Tất cả giá trị trên sẽ đi kèm bảng độ nhạy ±50% ở bước
5. **[cổng 1]** Người dùng xem và chấp nhận các giá trị trước khi huấn luyện.

## 3. Đặc trưng v3 (11 đặc trưng)

Giữ nguyên thứ tự 8 đặc trưng cũ để phần đọc snapshot không đổi, thêm 3 đặc trưng
cuối:

| # | Tên | Cách tính khi chạy |
|---|---|---|
| 1–8 | `road_class, bend, junction, signal, peak, weekend, road_variation, turn_intensity` | Như v2 |
| 9 | `signal_proximity` | Từ các nút annotation OSRM có bit đèn trong chỉ mục OSM: `max(0, 1 − khoảng cách dọc tuyến tới đèn phía trước / 60)` |
| 10 | `junction_proximity` | Tương tự với nút bậc ≥ 3, vùng 30 m |
| 11 | `endpoint_proximity` | `max(1 − s/80, 1 − (D − s)/80, 0)`, với s là vị trí dọc chặng và D là chiều dài chặng |

Ba đặc trưng mới được làm tròn tới 0,05 để `segment_id` không vỡ thành quá nhiều đoạn.
Hàm tạo điểm cắt thêm điểm cắt mỗi 10 m trong vùng tiếp cận, giống `turnCuts`.

## 4. Dữ liệu huấn luyện (sửa luôn lỗi lệch phân bố của v2)

v2 gán `turn_intensity` theo số thứ tự mẫu, nên phân bố lúc huấn luyện khác lúc chạy.
v3 lấy đặc trưng **bằng chính bộ trích xuất của máy chủ**:

1. Dùng 2.400 tuyến ngoại tuyến sẵn có (`routes.json`). Giữ riêng 80 tuyến như v2
   (seed 20261013).
2. Script Node chạy `buildSegmentSpeeds` với mô hình giả, trên mỗi tuyến ở 6 thời điểm
   ngẫu nhiên (seed mới 20261218), rồi xuất vector đặc trưng và chiều dài từng đoạn.
   Script cũ `export_speed_route_features.mjs` đang trỏ tới đường dẫn
   `apps/delivery_app` đã không còn tồn tại, sẽ được sửa.
3. Python sinh nhãn bằng `expected_v3()` cộng nhiễu, lấy mẫu tối đa 30 đoạn cho mỗi
   cặp tuyến–thời điểm (khoảng 400 nghìn mẫu).
4. Chia tập **theo vùng xuất phát của tuyến** (ô 0,01°, tỷ lệ 70/15/15) để tuyến gần
   nhau không rơi vào hai tập khác nhau.
5. LightGBM giữ cấu hình như v2: thử hai cấu hình (15 lá/độ sâu 5 và 31 lá/độ sâu 6),
   chọn bằng MAE tập xác thực, 360 cây và early stopping 35. Chỉ đọc tập kiểm thử sau
   khi đã chọn.

## 5. Kiểm tra và tiêu chí nghiệm thu (chốt trước khi chạy)

| # | Kiểm tra | Đạt khi |
|---|---|---|
| 1 | MAE vận tốc trên tập kiểm thử | ≤ 0,279 + 0,10 km/h (mức sàn nhiễu cộng sai số xấp xỉ) |
| 2 | Thời gian chặng trên 80 tuyến giữ riêng, so với công thức không nhiễu | P90 sai số tương đối ≤ 3% |
| 3 | Khớp Python, JS và Dart | 1.000 vector lệch < 1e-9; profile của các fixture tuyến trùng nhau |
| 4 | Bảng hợp lý | Báo cáo vận tốc trung bình theo lớp đường × giờ và theo độ dài chặng. **[cổng 2]** Người dùng xem bảng. Không tự chỉnh tham số theo một con số mục tiêu |
| 5 | Độ nhạy | Thay mỗi Δ và L ±50%, báo cáo mức thay đổi của ETA |
| 6 | Phát lại mô tả | Tuyến GH-10670 và 40 tuyến OSRM: so v2 với v3. Chỉ mô tả, không tính là độ chính xác |
| 7 | Hiệu năng | `calculateEta` cho chặng dài nhất trong fixture chạy < 1 s; số đoạn và kích thước snapshot không tăng quá 2 lần so với v2 |
| 8 | Kiểm thử hồi quy tập trung | Node: `delivery_eta_test`, `delivery_eta_demo_test`, `delivery_eta_coverage_test`. Flutter: các test `eta_simulation_*`, `segment_speed_*`, `eta_turn_speed_*`, `order_eta*`, `traffic_demo_*` |
| 9 | Phân công tài xế | `node tool/check_fast_dispatch.mjs` vẫn đạt. Chỉ để chắc chắn không đụng tới phân công |

**Điều kiện dừng:** nếu tiêu chí 1–3 không đạt sau một lần sửa lỗi cài đặt, giữ v2 và
báo cáo lý do. Không nới tiêu chí.

## 6. Các file cần sửa

| Nhóm | File |
|---|---|
| Huấn luyện | `experiments/eta_simulation/train_segment_speed.py`, hoặc file mới `train_segment_speed_v3.py` để giữ v2 tái lập được; `export_speed_route_features.mjs`; `install_segment_model.py` |
| Bản gốc runtime | `experiments/eta_simulation/runtime/segment_speeds.mjs`, `turn_features.mjs`, hoặc file mới `stop_features.mjs` |
| Máy chủ (sinh bằng `install_segment_model.py`) | `_shared/delivery_eta_sim_segment_speeds.mjs`, `delivery_eta_sim_turn_features.mjs`, file mới `delivery_eta_sim_stop_features.mjs`, `delivery_eta_sim_data.mjs` |
| Snapshot | `_shared/delivery_eta.mjs`: chuỗi `velocity_unit_status` ghi "vận tốc hành trình hiệu dụng, tối thiểu 5 km/h". Giữ `travel_duration_source = segment_speed_lightgbm_v1` vì app đang nhận diện chuỗi này; phiên bản mô hình nằm ở `model_version = hcm_synthetic_segment_speed_v3` |
| Flutter | `lib/core/ml/eta_simulation/segment_speeds.dart`, `turn_features.dart`, file mới `stop_features.dart`, `core/services/eta_forecast_service.dart` (chuỗi phiên bản), assets `eta_simulation_model.json` và `eta_simulation_context.json`, fixture `test/fixtures/eta_simulation_vectors.json` |
| Tài liệu | `AGENTS.md` (ghi phê duyệt ngày 18/12/2026), `docs/staged_delivery_eta.md`, `docs/ETA_MO_PHONG_LIGHTGBM.md`, `experiments/eta_simulation/README.md` |

Không đổi: SQL, RLS, `commit_order_delivery_eta`, mô hình lấy hàng, phân công.

## 7. Thứ tự thực hiện

| Bước | Việc | Ước lượng |
|---|---|---|
| 0 | Cập nhật AGENTS.md với phạm vi đã duyệt; tạo nhánh làm việc | 15 phút |
| 1 | Viết `expected_v3()` và bảng giả định. **[cổng 1]** | 1 giờ |
| 2 | Đặc trưng mới trong runtime JS và script xuất đặc trưng | 2–3 giờ |
| 3 | Sinh dữ liệu, huấn luyện, chạy kiểm tra 1–2 và 4–6. **[cổng 2]** | 2–3 giờ |
| 4 | Port sang Dart, kiểm tra khớp (kiểm tra 3) | 2–3 giờ |
| 5 | Cài mô hình vào `_shared` và assets; chạy kiểm thử hồi quy (kiểm tra 7–9) | 1–2 giờ |
| 6 | **[cổng 3]** Xin duyệt triển khai `accept-driver-order` và `refresh-order-eta`. Sau khi triển khai, tạo một đơn demo để đọc snapshot v3 | 30 phút |
| 7 | Cập nhật tài liệu bàn giao; soạn nội dung mục 3.7.3 và 4.9 cho Word (bước riêng) | 1–2 giờ |

Tổng cộng khoảng 1,5–2 ngày làm việc.

## 8. Tương thích và khôi phục

- Đơn đã nhận giữ nguyên snapshot cũ, vì ETA tính một lần khi nhận đơn. Snapshot v2
  và v3 phân biệt bằng `model_version`.
- App bản cũ vẫn dùng mô hình v2 cho phần xem trước khi đặt đơn cho đến khi được cập
  nhật. Tracking đọc snapshot của máy chủ nên không bị ảnh hưởng.
- Màu đường: nhiều đoạn gần đèn sẽ đỏ hơn. Ngưỡng màu giữ nguyên; cần xem lại trên
  thiết bị.
- **Khôi phục:** artifact v2 giữ trong `output/eta_simulation/segment_ai/`; triển khai
  lại hai hàm từ commit trước thay đổi và hoàn nguyên assets. Không cần thao tác dữ
  liệu.

## 9. Cách trình bày trong báo cáo

"Mô hình dự đoán vận tốc hành trình hiệu dụng của từng đoạn, gồm cả thời gian dừng ở
đèn tín hiệu, nút giao và đầu/cuối chặng. Thời gian dừng là tham số giả định của kịch
bản mô phỏng (Bảng …), được phân tích độ nhạy. Hướng phát triển: hiệu chỉnh các tham
số này từ vận tốc thực tế do tài xế gửi về."
