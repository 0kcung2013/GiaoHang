# Dữ liệu và mô hình AI

Mô hình ETA đang dùng là `hcm_synthetic_segment_speed_v2`. LightGBM học tốc độ
mô phỏng trên các đoạn đường OpenStreetMap ở TP.HCM. Bộ dữ liệu có 216.000 mẫu
trên 18.000 đoạn đường, chia theo đoạn thành 151.200 mẫu huấn luyện, 32.400 mẫu
chọn mô hình và 32.400 mẫu kiểm thử. Xem [cách tái lập pipeline](eta_simulation/README.md).

| Cần tìm gì? | Vị trí chính |
| --- | --- |
| Nguồn hình học và thuộc tính đường | `data/vietnam_osm/vietnam-latest.osm.pbf` |
| Bộ mẫu tốc độ và cột `split` | `output/eta_simulation/segment_ai/training_speeds.csv` |
| Script tạo nhãn tốc độ và huấn luyện | `experiments/eta_simulation/train_segment_speed.py` |
| Model Python và báo cáo kiểm thử | `output/eta_simulation/segment_ai/model.joblib`, `output/eta_simulation/segment_ai/benchmark.json` |
| Model app đang đọc | `packages/giaohang_mobile/assets/ml/eta_simulation_model.json` |
| Bối cảnh OSM app đang đọc | `packages/giaohang_mobile/assets/ml/eta_simulation_context.json` |
| Trọng số và bối cảnh OSM của Edge Functions | `supabase/functions/_shared/delivery_eta_sim_data.mjs` |

App và Edge Functions dùng trọng số đã xuất để dự đoán. `speed_kmh` trong CSV
là nhãn tốc độ mô phỏng do script tạo từ loại đường, độ cong, giao lộ, đèn tín
hiệu và các đặc trưng mô phỏng theo vị trí, góc rẽ và thời gian.

## Các bộ dữ liệu lịch sử

- `output/eta_simulation/simulated_trips.csv` thuộc mô hình ETA toàn tuyến cũ.
  Để tái lập bộ này bằng `experiments/eta_simulation/train.py`, làm theo
  [ghi chép ETA toàn tuyến](../docs/ETA_MO_PHONG_LIGHTGBM.md).
- `output/eta_simulation_preview/`, `output/hcm_traffic_eta/`,
  `output/hcm_traffic_eta_v2/` và `output/smarttraffic_eta/` là kết quả thử nghiệm cũ.
- [UTraffic](utraffic_speed/README.md) là pipeline đối chiếu lịch sử. Khi cần
  huấn luyện lại UTraffic, đặt CSV gốc vào `data/hcm_traffic_raw/`. Một số bài
  kiểm tra ETA dùng tuyến đường lưu trong `output/utraffic_speed/routes/`.

Dữ liệu gốc, kết quả tạo cục bộ và venv nằm ngoài Git. Pipeline ETA dùng chung
venv `experiments/utraffic_speed/.venv`.
