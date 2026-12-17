# Kiểm tra sai số thời gian di chuyển ngày 17/12/2026

## Kết quả và phạm vi

Chỉ đánh giá thời gian di chuyển. Không tính thời gian lấy hàng, hạn ETA v11 hoặc GPS của tài xế. Dữ liệu gồm 40 phản hồi OSRM lưu sẵn, mỗi tuyến có 4 thời điểm. Thời gian tham chiếu do simulator.py tính từ OSRM, đặc điểm tuyến và thời điểm. Kiểm tra lại cả 160 giá trị khớp với CSV. Các thời điểm trên cùng tuyến có liên quan với nhau.

Bản v4 đánh giá mô hình đang dùng trên 11 tuyến không chung cạnh OSM với tập huấn luyện hoặc xác thực. MAE của OSRM là 52,43 giây và LightGBM là 56,64 giây. 10 trong 11 tuyến dài dưới 1 km. Trung bình 11 tuyến dài 518 m, còn 29 tuyến bị loại dài 8.755 m. Tuyến dài có nhiều cơ hội trùng cạnh hơn. Do đó kết quả v4 mô tả chủ yếu hành trình ngắn.

## Thử nghiệm tách dữ liệu từ phía huấn luyện

Giữ cả 40 tuyến. Xác định cạnh bằng cặp mã nút OSM không phân biệt chiều. Bỏ 141 cạnh khỏi tập huấn luyện và 39 cạnh khỏi tập xác thực, mỗi cạnh có 12 mẫu. Còn 149.508 và 31.932 mẫu tương ứng. Không dùng tập kiểm thử vận tốc để chọn mô hình. Lặp lại so sánh 15 và 31 lá với cùng seed 20261013. MAE xác thực tương ứng là 0,2954 và 0,2883 km/h. Mô hình 31 lá, 360 cây được chọn. Mô hình đối chứng huấn luyện trên dữ liệu ban đầu tái tạo đúng vận tốc đã làm tròn của mã máy chủ trên mọi đoạn.

| Nhóm theo chiều dài | Số tuyến | MAE OSRM (giây) | MAE bản thử (giây) | Thay đổi MAE |
|---|---:|---:|---:|---:|
| Đến 1 km | 12 | 55,06 | 65,86 | tăng 19,61% |
| Trên 1 đến 3 km | 4 | 179,57 | 156,41 | giảm 12,90% |
| Trên 3 đến 5 km | 7 | 270,19 | 205,41 | giảm 23,97% |
| Trên 5 đến 10 km | 7 | 416,55 | 234,89 | giảm 43,61% |
| Trên 10 km | 10 | 879,52 | 380,79 | giảm 56,71% |
| Tất cả | 40 | 374,53 | 207,65 | giảm 44,56% |

Tính MAE trên từng trường hợp rồi lấy trung bình, dùng số chưa làm tròn để tính tỷ lệ. Bản thử có MAE thấp hơn trên 27/40 tuyến khi lấy trung bình bốn thời điểm từng tuyến. Chênh lệch MAE bản thử trừ OSRM có khoảng bootstrap 95% từ −238,2 đến −101,5 giây khi lấy mẫu lại 10.000 lần theo tuyến. Các tuyến có thể chung đoạn với nhau, nên khoảng này chỉ mô tả độ nhạy trong bộ mẫu.

Trên cùng 160 trường hợp, bản hiện hành có MAE 207,62 giây nhưng có trùng cạnh. Việc huấn luyện lại làm thay đổi dự đoán từng trường hợp tối đa 1,25 giây. Kết quả đổi chiều chủ yếu do thành phần tuyến. Trên riêng 11 tuyến cũ, bản thử vẫn có MAE 56,65 giây.

## Hạn chế khi diễn giải

- 152/160 dự đoán của bản thử ngắn hơn thời gian tham chiếu. Vận tốc bị chặn dưới ở 15 km/h cả khi tạo nhãn và dự đoán. Với 26/44 trường hợp của v4, vận tốc trung bình tham chiếu dưới 15 km/h. Ví dụ HCM_01057 lúc 12 giờ dài khoảng 303 m, thời gian tham chiếu 101 giây. Đi cả chặng ở 15 km/h cũng chỉ mất khoảng 73 giây.
- Bộ sinh nhãn vận tốc dùng loại đường, độ cong, giao lộ, tín hiệu, giờ và mức độ rẽ. Bộ mô phỏng thời gian dùng thời gian OSRM cộng các hiệu chỉnh, kể cả phạt khi rẽ. Ngay hệ số cuối tuần cũng khác nhau (0,65 và 0,48). Sai số 0,49 giây khi so với chính công thức tạo vận tốc chỉ chứng minh khả năng tái tạo quy tắc.
- Đã xem kết quả của 40 tuyến trước khi thiết kế kiểm tra bổ sung. Đây là phân tích thăm dò trên dữ liệu mô phỏng. Chưa thể suy rộng cho các đơn thật hoặc công bố 44,56% là mức cải thiện của máy chủ đang chạy.
- Khi đánh giá tiếp, chốt trước tập tuyến mới theo độ dài, khung giờ và chỉ số. Tách cạnh trước huấn luyện. Giữ kết quả tuyến ngắn trong báo cáo. Đánh giá riêng ảnh hưởng của tốc độ tối thiểu và thời gian chờ tại giao lộ trên tập xác thực.

## Tái lập từ thư mục gốc

Dùng bộ dữ liệu đã lưu theo docs/staged_delivery_eta.md và môi trường Python có LightGBM 4.7.0, pandas, numpy, joblib. Không gọi mạng hoặc ghi đè mô hình.

```powershell
node experiments/eta_simulation/audit_profiles.mjs
experiments/utraffic_speed/.venv/Scripts/python.exe experiments/eta_simulation/audit_isolation.py
```

Trong output/eta_simulation/segment_ai, xem audit_cases_seconds.csv cho từng trường hợp và audit_summary_seconds.csv cho các nhóm. Cột baseline_s là OSRM, current là bản hiện hành, isolated là bản thử, simulated_travel_s là tham chiếu. Cột reduction dương biểu thị giảm MAE. Cột n đếm tuyến, below_floor đếm trường hợp dưới ngưỡng vận tốc.
