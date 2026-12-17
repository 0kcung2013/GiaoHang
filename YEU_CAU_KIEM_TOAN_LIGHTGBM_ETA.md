# Yêu cầu kiểm toán độc lập bài toán LightGBM dự đoán ETA

**Gửi Claude — giai đoạn 1 chỉ kiểm toán, nghiên cứu và đề xuất.** Hãy đọc `AGENTS.md` và làm việc từ thư mục gốc của repository GiaoHang. Chưa sửa hệ thống, triển khai hay cập nhật Word. Phạm vi được phép nằm ở mục 12.

## 1. Bối cảnh và quyết định tôi cần đưa ra

Tôi đang làm đồ án tốt nghiệp Công nghệ thông tin về hệ thống giao hàng thông minh, dùng Flutter, Supabase, OpenStreetMap (OSM), OSRM và LightGBM. Sau nhiều tháng phát triển, các lần thay đổi mô hình và cách đánh giá đã cho những kết quả trái chiều. Tôi cần quyết định liệu có nên tiếp tục hướng dự đoán vận tốc từng đoạn, cần sửa phần nào và có thể bảo vệ kết luận nào trước hội đồng.

Hãy đánh giá độc lập từ ba góc nhìn của chuyên gia học máy, chuyên gia hệ thống giao thông thông minh và giảng viên phản biện. Đối chiếu từng nhận định dưới đây với mã nguồn và dữ liệu. Nếu thiếu bằng chứng, ghi rõ điều chưa thể xác minh. Nếu phát hiện sai sót trong chính yêu cầu này, hãy chỉ ra và giải thích.

## 2. Mục tiêu và kiến trúc cần xác minh

1. OSRM tìm tuyến đường. Hệ thống phân tích đặc điểm từng đoạn từ OSM và kết quả định tuyến.
2. Một mô hình LightGBM dự đoán vận tốc từng đoạn cho cả đơn thường và demo, có xét giờ cao điểm, thấp điểm, ngày thường và cuối tuần.
3. Hệ thống cộng thời gian các đoạn, hiển thị màu theo vận tốc và mô phỏng tài xế di chuyển. Kiểm tra xem các chức năng có thực sự dùng cùng dữ liệu và dự đoán hay không.
4. Mô hình LightGBM riêng dự đoán thời gian lấy hàng tại kho. ETA v11 tổng hợp các thành phần và áp dụng quy tắc nghiệp vụ.

Công thức thời gian di chuyển dự kiến của một chặng là `T = Σᵢ (dᵢ / vᵢ) × 60`, với khoảng cách tính bằng km, vận tốc tính bằng km/h và thời gian tính bằng phút. Phân biệt thời gian di chuyển, thời gian lấy hàng, ETA hiển thị và hạn giao. Tách đánh giá từng đại lượng.

## 3. Hai góp ý của giảng viên

**Mô hình triển khai và mô hình đánh giá chưa thống nhất.** Báo cáo cũ ở mục 2.6 và 3.7.3 mô tả vận tốc từng đoạn là phương pháp mặc định. Mục 4.9 lại đánh giá mô hình dự đoán trực tiếp thời gian cả chặng và công bố giảm sai số 77,43%. Chưa có căn cứ gán kết quả đó cho mô hình mặc định.

**Phương pháp huấn luyện và đánh giá chưa đủ rõ.** Giảng viên yêu cầu trình bày cách sinh dữ liệu giả lập, xác định biến mục tiêu, số lượng mẫu, cách chia tập và bảo đảm tính độc lập, tham số LightGBM, nguồn thời gian tham chiếu của 24 trường hợp ban đầu, giới hạn và phạm vi áp dụng.

Giảng viên cho biết không nhất thiết phải thu thập lại toàn bộ dữ liệu thực tế. Cần giải thích rõ giới hạn của dữ liệu mô phỏng. Điều này chưa xác nhận tính phù hợp của từng công thức hoặc tham số hiện có.

## 4. Lịch sử thực nghiệm cần đối soát

Các số liệu sau lấy từ những lần kiểm tra trước. Hãy tái lập khi có thể và ghi rõ phiên bản mô hình, nguồn nhãn, tập đánh giá và đơn vị. Không so sánh trực tiếp các tỷ lệ giữa những thiết kế khác nhau.

| Giai đoạn | Mô hình và mẫu | MAE OSRM | MAE LightGBM | Thay đổi MAE so với OSRM |
|---|---|---:|---:|---:|
| Báo cáo cũ | Dự đoán trực tiếp, 24 trường hợp | 4,591 phút | 1,036 phút | Giảm 77,43% |
| Word v4 | Vận tốc từng đoạn, 11 tuyến × 4 thời điểm | 0,874 phút | 0,944 phút | Tăng 8,04% |
| Thử nghiệm ngoại tuyến | Huấn luyện lại, 40 tuyến × 4 thời điểm | 6,242 phút | 3,461 phút | Giảm 44,56% |

### 4.1. Chuyển sang một mô hình di chuyển

Theo lần triển khai đã ghi nhận, `accept-driver-order` v26 và `refresh-order-eta` v24 dùng vận tốc từng đoạn cho cả đơn thường và demo. Mô hình lấy hàng và ETA v11 được giữ nguyên. Kiểm tra riêng đường chạy thực tế, trường hợp dự phòng, dữ liệu đơn cũ, bản demo ngoại tuyến và các tệp lịch sử. Phân biệt bằng chứng từ mã cục bộ với bằng chứng về phiên bản đã triển khai.

### 4.2. Vì sao Word v4 chỉ còn 44 trường hợp?

Trong 40 tuyến, 29 tuyến bị loại vì có cạnh đường trùng với tập huấn luyện hoặc xác thực. 11 tuyến còn lại dài trung bình 518 m, trong đó 10 tuyến dưới 1 km. 29 tuyến bị loại dài trung bình 8,755 km. RMSE trên 44 trường hợp là 1,170 phút với OSRM và 1,121 phút với LightGBM. Kiểm tra tác động của việc lọc tuyến sau huấn luyện và phạm vi kết luận còn hợp lệ.

### 4.3. Thử nghiệm loại cạnh trùng từ phía huấn luyện

Giữ 40 tuyến, bỏ 141 cạnh khỏi tập huấn luyện và 39 cạnh khỏi tập xác thực trước khi huấn luyện lại. Mỗi cạnh có 12 mẫu. Còn 149.508 mẫu huấn luyện và 31.932 mẫu xác thực. Theo báo cáo trước, bản thử thắng 27/40 tuyến theo MAE trung bình bốn thời điểm, nhưng dự đoán thời gian ngắn hơn tham chiếu ở 152/160 trường hợp.

| Chiều dài | Số tuyến | Thay đổi MAE của bản thử so với OSRM |
|---|---:|---:|
| Đến 1 km | 12 | Tăng 19,61% |
| Trên 1 đến 3 km | 4 | Giảm 12,90% |
| Trên 3 đến 5 km | 7 | Giảm 23,97% |
| Trên 5 đến 10 km | 7 | Giảm 43,61% |
| Trên 10 km | 10 | Giảm 56,71% |

**Bản thử chưa triển khai.** Đã xem kết quả 40 tuyến trước khi thiết kế thử nghiệm này. Mức giảm 44,56% chỉ là kết quả thăm dò. Hãy tách tác động của thay đổi tập tuyến và tác động của huấn luyện lại bằng đối chứng trên cùng mẫu.

## 5. Dữ liệu và đặc trưng cần xác minh

Dự án trích xuất mạng lưới OSM Việt Nam từ Geofabrik trong phạm vi TP.HCM. Kiểm tra nguồn, thời điểm trích xuất, vùng bao phủ, cách lọc và các hạn chế khi định tuyến.

| Thành phần | Số lượng được ghi nhận |
|---|---:|
| Nút đường | 594.603 |
| Cạnh đường có hướng | 1.219.059 |
| Tuyến mẫu tạo trên mạng lưới OSM | 2.400 |
| Đoạn đường chọn sinh dữ liệu vận tốc | 18.000 |
| Mẫu vận tốc | 216.000 |
| Huấn luyện / xác thực / kiểm thử ban đầu | 151.200 / 32.400 / 32.400 |

Các đặc trưng được ghi nhận gồm `road_class`, `bend`, `junction`, `signal`, `peak`, `weekend`, `road_variation`, `turn_intensity`. Biến mục tiêu là `speed_kmh`.

Với mỗi trường, ghi rõ nguồn, đơn vị, công thức, cách xử lý thiếu dữ liệu, mức độ sẵn có khi dự đoán và khác biệt giữa huấn luyện với triển khai. Phân biệt tuyến tạo ngoại tuyến, tuyến OSRM lưu sẵn và hành trình thực đo. Đối chiếu riêng bộ 80 tuyến giữ lại với bộ 40 tuyến OSRM, cách tạo nhãn và phương pháp đối chứng của từng bộ.

## 6. Những vấn đề cần kiểm toán sâu

### 6.1. Cơ sở chọn tham số

| Tham số | Giá trị cần truy nguyên |
|---|---:|
| Vận tốc cơ sở theo nhóm đường | 23, 37,5 và 48 km/h |
| Giới hạn vận tốc dự đoán | 15–50 km/h |
| Mức giảm giờ cao điểm | 6, 9 và 13 km/h |
| Mức giảm do đèn giao thông | 2,5 km/h |
| Mức giảm do nút giao | 1,2 km/h |
| Độ lệch chuẩn nhiễu vận tốc | 0,35 km/h |

Xác định giá trị nào có căn cứ thực nghiệm, tài liệu nghiên cứu hoặc quy chuẩn, giá trị nào là giả định. Phân biệt tốc độ tối đa được phép với vận tốc di chuyển quan sát được. Đề xuất cách phân tích độ nhạy nếu chưa có căn cứ đủ mạnh.

### 6.2. Hai quy luật mô phỏng

Nhãn huấn luyện vận tốc được sinh từ đặc điểm đoạn đường. Thời gian tham chiếu ở bộ 40 tuyến được sinh từ thời gian OSRM cộng các hiệu chỉnh. Hai công thức khác nhau về cao điểm, cuối tuần, giao lộ và rẽ đường.

Hãy xác định hai bộ mô phỏng có cùng đại lượng mục tiêu không, khác biệt nào hợp lý cho kiểm tra khả năng tổng quát hóa, khác biệt nào gây sai lệch. Đánh giá nguy cơ thiên vị khi OSRM vừa là đối chứng vừa tham gia tạo tham chiếu. Đề xuất cách xác định tham chiếu công bằng, nêu rõ điều có thể và không thể chứng minh.

### 6.3. Nguy cơ học lại công thức

Khi so với chính công thức sinh vận tốc, bản thử từng đạt MAE khoảng 0,49 giây cho cả chặng. Hãy kiểm tra ý nghĩa thực sự của con số này. Nếu có sẵn công thức, dùng LightGBM mang lại giá trị gì? Cần thêm đối chứng nào ngoài OSRM, chẳng hạn công thức gốc, vận tốc cố định hay vận tốc trung bình theo nhóm đường và thời điểm? Mọi đối chứng cần dùng thông tin sẵn có tại thời điểm dự đoán.

### 6.4. Chặng ngắn và tốc độ tối thiểu

Có 26/44 trường hợp trong v4 có vận tốc trung bình tham chiếu dưới 15 km/h. Kiểm tra giới hạn ở cả bước tạo nhãn và suy luận. Phân biệt vận tốc khi xe chạy với vận tốc trung bình bao gồm thời gian dừng. Xem xét ảnh hưởng của đèn đỏ, rẽ đường, ùn tắc và thời gian chờ. Không hạ ngưỡng chỉ để cải thiện điểm số.

### 6.5. Tính độc lập và độ tin cậy

Kiểm tra trùng cạnh cùng chiều và ngược chiều, tương quan không gian giữa các đoạn gần nhau, tuyến dùng chung đoạn, một tuyến lặp lại nhiều thời điểm, rò rỉ từ OSRM hoặc nhãn, thiên lệch chọn tuyến và điều chỉnh nhiều lần trên tập kiểm thử. Phân biệt số tuyến độc lập với số lần dự đoán.

Đề xuất quy trình chốt trước mục tiêu, cách chọn tuyến, phân tầng khoảng cách và thời điểm, tiêu chí loại trừ, cách chia tập, seed, chỉ số chính và cách ước lượng độ bất định. Tách tập dùng để phát triển khỏi tập xác nhận cuối cùng. Nếu chưa có dữ liệu chưa từng xem, hãy nói rõ.

## 7. Phương án tôi muốn được phản biện

Tôi đang cân nhắc tận dụng tối đa dữ liệu bản đồ và chỉ giả lập những yếu tố còn thiếu, chủ yếu là vận tốc.

| Thành phần | Nguồn dự kiến |
|---|---|
| Tọa độ, loại đường, đường một chiều | OSM |
| Giới hạn tốc độ, đèn giao thông | OSM khi có thông tin |
| Chiều dài, độ cong, góc rẽ | Tính từ hình học tuyến |
| Nút giao | Phân tích mạng lưới đường |
| Giờ và ngày di chuyển | Kịch bản thực nghiệm |
| Vận tốc | Mô phỏng theo đặc điểm đường và thời gian |
| Thời gian di chuyển | Suy ra từ vận tốc tham chiếu và quãng đường |

Đừng đồng ý chỉ vì tôi đề xuất. Hãy phản biện ưu điểm, nhược điểm, khả năng kiểm chứng và rủi ro của phương án này. Nếu có hướng phù hợp hơn, hãy giải thích bằng chứng.

Đánh giá cả khả năng dùng dữ liệu vận tốc công khai tại TP.HCM. Dự án từng nghiên cứu UTraffic. Hãy kiểm tra lý do ngừng sử dụng, nguồn và chất lượng nhãn, độ phủ, thời gian, loại phương tiện, quyền sử dụng, khả năng ghép với OSM và tình trạng tệp gốc. Không mặc định dữ liệu công khai là phù hợp hoặc vẫn có sẵn.

## 8. Điểm bắt đầu khi kiểm tra repository

Các đường dẫn sau là gợi ý. Hãy tự truy vết dependency, mã gọi thực tế và hiện vật huấn luyện. Ghi rõ nếu tệp thiếu hoặc lỗi thời.

```text
data/vietnam_osm/
experiments/eta_simulation/
experiments/utraffic_speed/
experiments/eta_pickup/
output/eta_simulation/
output/eta_simulation/segment_ai/
output/utraffic_speed/
```

Trong `experiments/eta_simulation/`, ưu tiên đọc các tệp sau.

```text
osm_routes.py
extract_speed_roads.py
train_segment_speed.py
simulator.py
features.py
probe_osrm.py
evaluate_segment_eta.mjs
audit_profiles.mjs
audit_isolation.py
AUDIT_ISOLATION.md
```

Đối chiếu với đường chạy triển khai và tài liệu bàn giao.

```text
supabase/functions/_shared/delivery_eta.mjs
supabase/functions/_shared/delivery_eta_predictors.mjs
supabase/functions/_shared/delivery_eta_speed_profile.mjs
supabase/functions/_shared/delivery_eta_synthetic.mjs
supabase/functions/_shared/delivery_eta_sim_profile.mjs
supabase/functions/_shared/delivery_eta_sim_segment_speeds.mjs
supabase/functions/_shared/delivery_eta_sim_speed_features.mjs
supabase/functions/_shared/delivery_eta_sim_model.mjs
supabase/functions/_shared/delivery_eta_sim_data.mjs
supabase/functions/accept-driver-order/
supabase/functions/refresh-order-eta/
packages/giaohang_mobile/lib/features/delivery_eta/
docs/staged_delivery_eta.md
docs/handoff/eta_lightgbm_pickup_duration.md
```

Đọc `2224802010601_LeNguyenTanDat_D22CNTT05_CapNhat_LightGBM_v4.docx`, đặc biệt các mục 2.6, 3.7.3, 4.9 và chương 5. Chỉ đối chiếu nội dung, chưa chỉnh sửa. Khi đề xuất cập nhật sau này, lưu ý giới hạn 70 trang từ Mở đầu đến hết Tài liệu tham khảo.

## 9. Nguyên tắc đánh giá bắt buộc

1. Không giả định LightGBM phải tốt hơn OSRM hoặc đặt trước tỷ lệ cải thiện mong muốn.
2. Không thay đổi bộ giả lập, chọn tuyến hay loại trường hợp chỉ vì điểm số có lợi cho một phương pháp.
3. Phân biệt dữ liệu bản đồ, dữ liệu giao thông quan sát được, giá trị suy ra và dữ liệu giả lập.
4. Không suy rộng kết quả mô phỏng thành độ chính xác thực tế.
5. Không sử dụng lịch sử GPS tài xế của ứng dụng để huấn luyện.
6. Không tự ý thêm mô hình dự đoán thời gian di chuyển thứ hai.
7. Không thay đổi mô hình lấy hàng, ETA v11, phân công tài xế hay pipeline GPS/R2.
8. Công khai giả định, tham số chưa có căn cứ, dữ liệu thiếu và giới hạn tái lập.
9. Với kết luận quan trọng, dẫn đường dẫn tệp và dòng mã, dữ liệu hoặc kết quả kiểm tra. Khi cần nghiên cứu bên ngoài, ưu tiên bài báo và tài liệu kỹ thuật gốc, cung cấp đường dẫn hoặc DOI có thể xác minh.
10. Phân biệt kiểm thử phần mềm chạy đúng với bằng chứng mô hình dự đoán chính xác.

## 10. Câu hỏi cần trả lời trực tiếp

1. Dự đoán vận tốc từng đoạn bằng LightGBM có phù hợp với mục tiêu và dữ liệu hiện có không?
2. Kiến trúc hiện tại có đáng tiếp tục phát triển không?
3. LightGBM tạo thêm giá trị gì so với áp dụng trực tiếp công thức giả lập?
4. Dữ liệu hiện có đủ cho một đồ án ứng dụng học máy có cơ sở khoa học ở phạm vi nào?
5. Những phần nào đang đúng và nên giữ nguyên?
6. Những phần nào bắt buộc phải sửa? Bằng chứng là gì?
7. Những phần nào chỉ cần giải thích rõ hơn trong báo cáo?
8. Nên tiếp tục giả lập vận tốc hay kết hợp dữ liệu giao thông công khai?
9. Nên xác định thời gian di chuyển tham chiếu thế nào để so sánh công bằng?
10. Quy trình huấn luyện và kiểm thử nào đủ chặt chẽ để giải trình trước hội đồng?
11. Có thể xử lý vấn đề mà không làm lại toàn bộ hệ thống không?
12. Nếu là giảng viên phản biện, bạn sẽ chất vấn và đánh giá đồ án này thế nào?

## 11. Báo cáo đầu ra

Hãy trình bày kết luận ngắn gọn trước, sau đó viết báo cáo gồm chín phần.

1. Sơ đồ kiến trúc thực tế từ dữ liệu gốc đến ETA trên ứng dụng.
2. Bảng kiểm kê nguồn gốc và chất lượng từng trường dữ liệu.
3. Danh sách vấn đề theo mức độ nghiêm trọng, kèm bằng chứng và tác động.
4. Đánh giá cơ sở khoa học, tính nhất quán và khả năng kiểm chứng.
5. So sánh các phương án theo cùng tiêu chí về giá trị nghiên cứu, dữ liệu, khả năng triển khai, rủi ro và công sức.
6. Khuyến nghị một hướng cuối cùng, lý do, giới hạn và bằng chứng nào có thể làm thay đổi kết luận.
7. Thiết kế thực nghiệm có thể tái lập, chống rò rỉ và hạn chế thiên lệch. Ghi rõ lệnh đã chạy, tệp đầu vào, phiên bản, seed và kết quả chưa xác minh.
8. Kế hoạch triển khai theo thứ tự ưu tiên, phạm vi thay đổi, tiêu chí nghiệm thu và điều kiện dừng.
9. Câu hỏi phản biện có thể gặp, cách trả lời trung thực và những tuyên bố cần bỏ khỏi báo cáo nếu chưa có bằng chứng.

## 12. Phạm vi được phép trong giai đoạn này

**Được phép** đọc mã nguồn và tài liệu, phân tích dữ liệu, nghiên cứu nguồn công khai, chạy lại thực nghiệm hiện có, viết script kiểm tra riêng và thử nghiệm ngoại tuyến. Đặt mã kiểm tra, báo cáo và kết quả mới trong thư mục riêng. Nếu script hiện có ghi đè kết quả, hãy chạy trên bản sao hoặc chuyển đầu ra sang thư mục riêng.

**Chưa được phép** sửa mã đang vận hành, ghi đè mô hình hoặc dữ liệu gốc, triển khai Supabase, thay đổi cơ sở dữ liệu, chỉnh sửa Word hoặc quy tắc nghiệp vụ. Sau khi có báo cáo, tôi sẽ quyết định phương án triển khai.

Tôi cần đánh giá độc lập, kể cả khi phát hiện phương pháp hiện tại có vấn đề nghiêm trọng. Đừng trấn an hoặc bảo vệ một quyết định cũ khi chưa có đủ bằng chứng. Hãy chỉ rõ điều đã biết, điều chưa biết và bước kiểm chứng cần thiết trước khi tiếp tục viết mã.
