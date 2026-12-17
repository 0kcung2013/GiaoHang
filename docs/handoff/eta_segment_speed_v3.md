# ETA: LightGBM vận tốc hành trình từng đoạn (v3)

Phê duyệt ngày 2026-12-18. Kế hoạch và tham số: [eta_effective_speed_v3.md](../proposals/eta_effective_speed_v3.md).
Trạng thái: đã huấn luyện, cài vào mã máy chủ (`supabase/functions/_shared`) và app
(`packages/giaohang_mobile`). Đã triển khai ngày 2026-12-18 theo chấp thuận của người dùng:
`accept-driver-order` v27 và `refresh-order-eta` v25 (verify_jwt bật). Trước khi deploy đã
tải bản v26/v24 về đối chiếu: khác mã cục bộ đúng ở các file v3. Sau deploy, nguồn tải về
khớp mã cục bộ và cả hai hàm khởi động được (gọi không đăng nhập trả `AUTH_REQUIRED`).
App mobile cần build lại để phần xem trước dùng v3.

## Thay đổi so với v2

| | v2 | v3 |
|---|---|---|
| Mô hình học | Vận tốc khi xe chạy đều | Vận tốc hành trình, gồm thời gian dừng trung bình |
| Đặc trưng | 8 | 11: thêm `signal_proximity`, `junction_proximity`, `endpoint_proximity` |
| Vận tốc giới hạn | 15–50 km/h | 5–50 km/h |
| Dữ liệu huấn luyện | Cạnh đồ thị OSM, `turn_intensity` gán theo thứ tự mẫu | Đoạn trích bằng chính runtime máy chủ trên 2.400 tuyến OSRM ngoại tuyến |
| Chia tập | Theo mã đường | Theo ô 0,01° của điểm xuất phát tuyến |

Không đổi: OSRM, vùng hỗ trợ (bbox), công thức `T = Σ d/v`, ETA v11, mô hình lấy hàng,
hạn hoàn thành, phân công tài xế, GPS/R2, SQL/RLS. Snapshot vẫn ghi
`travel_duration_source = segment_speed_lightgbm_v1`; phiên bản nằm ở
`model_version = hcm_synthetic_segment_speed_v3`, `dataset_version = 4`.

Xe mô phỏng của tài xế và màu đường đọc `speed_profile` của snapshot nên tự chậm lại
trước đèn, nút giao và đầu/cuối chặng, và vẫn đến nơi đúng thời gian ETA. Không sửa mã
giả lập.

**Tua nhanh khi demo (2026-12-18):** bản đồ tài xế có nút `×1 / ×5 / ×10` cạnh Start, mặc
định ×10. Xe mô phỏng đi quãng đường của N giây dự đoán trong mỗi giây thật, vẫn chậm lại
theo đúng tỉ lệ ở đèn, nút giao và cuối chặng. ETA, hạn hoàn thành và nhãn tốc độ AI giữ
nguyên giá trị mô hình, nên ở ×10 xe sẽ đến sớm hơn ETA hiển thị. Không cần deploy; cần
build lại app tài xế. Mã: `DriverNavigationMotion.playbackRates`,
`DriverMapPlaybackRateControl`.

## Nhãn (giả định của kịch bản mô phỏng)

```
giây/mét = 3,6/vận_tốc_chạy + Σ (0,5 + p)·Δ/L     (chỉ khi p > 0)
vận_tốc  = clip(3,6/giây_mét, 5, 50) + nhiễu N(0; 0,35)
Δ        = Δ_thấp + mức_cao_điểm·(Δ_cao − Δ_thấp)
```

`p` là độ gần điểm dừng (0 ở mép vùng, 1 tại điểm dừng, làm tròn 0,1). Trọng số
`0,5 + p` có tích phân trên vùng bằng 1, nên tổng thời gian thêm đúng bằng Δ,
nhiều hơn ở gần điểm dừng.

| Điểm dừng | Thấp điểm | Cao điểm | Vùng trước điểm dừng | Bước cắt |
|---|---:|---:|---:|---:|
| Đèn tín hiệu | 12 s | 30 s | 60 m | 10 m |
| Nút giao không đèn | 2 s | 5 s | 30 m | 15 m |
| Đầu chặng, cuối chặng | 12 s mỗi đầu | 12 s | 80 m | 10 m |

Vận tốc chạy giữ công thức v2 (loại đường, cong, cao điểm, biến thiên vị trí, cua), bỏ hai
khoản trừ cố định cho đèn và nút giao để không tính hai lần. Đèn và nút giao lấy từ các nút
OSM trên tuyến (`highway=traffic_signals`, bậc ≥ 3); các nút cách nhau dưới 30 m tính là
một điểm dừng; nút giao trùng đèn chỉ tính đèn.

## Kết quả (`output/eta_simulation/segment_v3/`)

| Kiểm tra | Kết quả | Tiêu chí |
|---|---|---|
| MAE vận tốc tập kiểm thử | 0,337 km/h | ≤ 0,380 (sàn nhiễu 0,280 + 0,10) |
| So với công thức không nhiễu | 0,173 km/h | – |
| P90 sai số thời gian 80 tuyến giữ riêng | 1,2% | ≤ 3% |
| Khớp Python ↔ JS (1.000 vector) | sai số 0 | < 1e-8 |
| Khớp JS ↔ Dart (fixture profile) | đạt | Flutter test |
| Tính một chặng | p50 15 ms, p90 53 ms, lớn nhất 300 ms | < 1 s |
| Số đoạn trong snapshot | ×1,45 (17 km) đến ×2,2 (tuyến nội thành ngắn) | ≤ ×2: **vượt nhẹ ở tuyến ngắn**; kích thước tuyệt đối nhỏ |

Tập dữ liệu: 866 tuyến (bỏ 1.534 tuyến dùng chung cạnh với 80 tuyến giữ riêng),
110.388 / 22.146 / 22.260 mẫu train / validation / test. Cấu hình chọn: 31 lá, độ sâu 6,
360 cây.

Độ nhạy (thay Δ ±50%, tổng thời gian 240 ca giữ riêng): đèn −5,1% / +2,4%;
nút giao ±12,5%; đầu/cuối chặng ±1,4%. **Nút giao không đèn là giả định ảnh hưởng nhiều
nhất**, vì tuyến nội thành đi qua nhiều nút.

Phát lại mô tả trên tuyến OSRM thật (`compare_v2_v3_routes.json`, không phải độ chính xác):

| Tuyến | Giờ | v2 | v3 |
|---|---|---:|---:|
| GH-10670 chặng giao 0,9 km | 12h | 1,34 phút (40,6 km/h) | 2,32 phút (23,4 km/h) |
| Q1 → Q3 2,9 km | 18h | 5,8 phút (30,3 km/h) | 13,3 phút (13,2 km/h) |
| Q10 → Tân Bình 5,4 km | 12h | 7,8 phút | 11,2 phút (28,9 km/h) |
| Kho 1 → 17 km | 18h | 33,4 phút | 40,0 phút (25,7 km/h) |

## Chạy lại

```powershell
experiments/utraffic_speed/.venv/Scripts/python.exe experiments/eta_simulation/train_segment_speed_v3.py
experiments/utraffic_speed/.venv/Scripts/python.exe experiments/eta_simulation/install_segment_model_v3.py
node experiments/eta_simulation/verify_segment_v3.mjs
```

`install_segment_model_v3.py` từ chối cài khi `benchmark.json` chưa `accepted`. Nó chép
model và fixture vector vào app, sinh lại các file `delivery_eta_sim_*.mjs` từ
`experiments/eta_simulation/runtime/` và chỉ thay dòng `modelMetadata` trong
`delivery_eta_sim_data.mjs` (road context giữ nguyên). `verify_segment_v3.mjs` sinh lại
fixture `eta_simulation_profiles.json` và `eta_turn_profile.json` cho Flutter test.

Kiểm thử tập trung: `node --test delivery_eta_test.mjs delivery_eta_demo_test.mjs
delivery_eta_coverage_test.mjs` trong `supabase/functions/_shared`,
`node tool/check_fast_dispatch.mjs`, và các Flutter test `eta_simulation_*`,
`segment_speed_*`, `eta_turn_speed_*`, `order_eta*`, `traffic_demo_*`.

## Triển khai và khôi phục

- Triển khai: deploy lại `accept-driver-order` và `refresh-order-eta` (verify_jwt bật), rồi
  tạo một đơn demo và đọc `delivery_eta->>'model_version'` phải là
  `hcm_synthetic_segment_speed_v3`.
- Đơn đã nhận giữ snapshot cũ. App bản cũ vẫn xem trước bằng v2 cho tới khi cập nhật;
  tracking đọc snapshot máy chủ nên không bị ảnh hưởng.
- Khôi phục: artifact v2 vẫn ở `output/eta_simulation/segment_ai/`; hoàn nguyên các file
  `delivery_eta_sim_*.mjs`, assets và fixture về commit trước v3 rồi deploy lại. Không cần
  thao tác dữ liệu.

## Giới hạn cần nêu trong báo cáo

Thời gian dừng là tham số giả định của kịch bản mô phỏng, chưa đo trên đường thật. v3 hợp
lý hơn về cấu trúc (chặng ngắn không còn quá nhanh, cao điểm chậm hơn ở nút có đèn) nhưng
không chứng minh chính xác hơn so với thực tế. Hướng phát triển: hiệu chỉnh các tham số
này từ vận tốc thực tế do tài xế gửi về.
