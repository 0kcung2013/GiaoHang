# LightGBM dự đoán ba thành phần của ETA giao hàng

Đề xuất và kế hoạch đánh giá ngoại tuyến, tiếp nối [tài liệu bàn giao](../handoff/eta_lightgbm_pickup_duration.md). Dữ liệu rà ngày 13/12/2026. Mục tiêu là lúc tính ETA đầu tiên của lần phân công, trả ba dự báo dựa trên LightGBM bằng phút: **tài xế chạy đến điểm lấy**, **xử lý lấy hàng** và **tài xế chạy đến điểm giao**. Cộng ba thành phần với 5 phút bàn giao để ra ETA ban đầu theo chính sách hiện tại.

**Trạng thái:** Đích của V1 là ba dự báo thời lượng trực tiếp, dùng OSRM để lấy tuyến và thời gian cơ sở của hai chặng chạy. Đã huấn luyện và ghép hai mô hình LightGBM vào bản thử cục bộ. Đánh giá trên đơn thật và triển khai còn chờ dữ liệu đủ điều kiện và phê duyệt riêng.

## Kiến trúc dự báo

| Thành phần | Phương án V1 | Nhãn thực tế để đánh giá |
| --- | --- | --- |
| Chạy đến điểm lấy (`approach.travel_minutes`) | OSRM cung cấp tuyến và thời gian cơ sở từ vị trí tài xế đến điểm lấy. LightGBM trả trực tiếp số phút dự báo cho chặng. | `pickup_arrived_at − departed_at` từ snapshot cùng lần phân công. Mốc xuất phát được xác nhận sau khi tài xế đã dịch chuyển đủ điều kiện, còn mốc đến dựa trên xác nhận của tài xế. Đây là xấp xỉ thời gian chạy. Đo thêm `pickup_arrived_at − assigned_at` để đánh giá giờ đến từ góc nhìn khách, gồm cả thời gian trước khi xuất phát. |
| Xử lý lấy hàng (`pickup_minutes`) | LightGBM hồi quy thời lượng dựa trên điểm lấy và giờ đến dự kiến từ chặng đầu. Đây là vị trí thay hồi quy tuyến tính. | `actual_picked_up_at − pickup_arrived_at`. |
| Chạy đến điểm giao (`delivery.travel_minutes`) | OSRM cung cấp tuyến và thời gian cơ sở từ điểm lấy đến điểm giao. LightGBM trả trực tiếp số phút dự báo cho chặng, dùng giờ dự kiến lấy hàng xong làm mốc bắt đầu. | Giờ xác nhận đến điểm giao trừ `actual_picked_up_at`. Mốc đến lấy từ `order_status_logs` với sự kiện tài xế đã đến điểm giao, khớp tài xế và nằm trong lần phân công. Khoảng thời gian có thể gồm dừng sau khi nhận hàng và độ trễ xác nhận. |

Luồng thử có một LightGBM hồi quy thời lượng chạy dùng cho hai chặng và một LightGBM hồi quy thời lượng lấy hàng. Mỗi chặng dùng thời lượng dự báo một lần trong ETA. Khi dự báo thời lượng chạy thiếu độ phủ hoặc lỗi, dùng thời lượng cơ sở OSRM của chặng đó. Mô hình vận tốc theo đoạn đang dùng là đối chứng. [Cách tính ETA](../../supabase/functions/_shared/delivery_eta.mjs) · [Mô hình vận tốc hiện hành](../../experiments/README.md) · [Nhật ký đến điểm giao](../../supabase/migrations/20261003131306_driver_delivery_arrival_wait.sql)

**Huấn luyện trên dữ liệu nghiệp vụ.** Khi có đủ nhãn đã xác minh, so một LightGBM hồi quy chung cho hai chặng với hai mô hình riêng để kiểm tra ảnh hưởng của định nghĩa nhãn mỗi chặng. Dùng chiều dài tuyến, thời lượng OSRM và giờ tại mốc dự báo. Chỉ bổ sung thuộc tính tuyến khi có thể tái dựng từ dữ liệu đã có lúc tính ETA. So với LightGBM vận tốc hiện hành và thời lượng OSRM trên cùng tuyến. Quyết định thay từng chặng dựa trên sai số nhãn thực và tiêu chí ETA cả đơn.

Giờ khởi hành dự kiến của chặng giao bằng giờ nhận đơn cộng hai dự báo trước đó theo chính sách 0 phút chuẩn bị. Khi huấn luyện từ dữ liệu thật, tạo các dự báo đầu vào cho chặng giao bằng mô hình chỉ học trên các khoảng thời gian sớm hơn. Với validation và test, dùng đầu ra của chuỗi mô hình đã khóa. Các mốc thực tế dùng làm nhãn. Trong phép so chỉ thay phương pháp tính lấy hàng, giữ hai thời lượng chạy cố định để đo riêng tác động của mô hình lấy hàng.

## Dữ liệu có thể dùng

| Kiểm tra chỉ đọc trên Supabase | Số lượng |
| --- | ---: |
| Tổng số dòng trong `private.warehouse_pickup_samples` | 92 |
| Mẫu `synthetic` tại hai kho demo | 48 |
| Mẫu `observed` | 44 |
| Trong nhóm `observed`, có `traffic_demo_key` trên đơn hoặc snapshot | 17 |
| Thuộc kho demo và thiếu dấu `traffic_demo_key` | 1 |
| Còn lại sau khi lọc hai dấu demo, từ 10/10 đến 10/12/2026 | 26 mẫu tại 18 điểm |
| Có snapshot ETA khớp lần phân công, tính trước lúc đến và đủ thành phần chặng đi lấy | 25 mẫu tại 18 điểm |
| Trong 25 mẫu đó, có mốc xuất phát hợp lệ trước khi đến điểm lấy | 20 |
| Trong 25 mẫu đó, có nhật ký xác nhận đến điểm giao sau khi lấy hàng | 25 |
| Có mốc cho cả ba thành phần, tính trong 25 mẫu trên | 20 |
| Trong 25 mẫu đó, có mốc giao thành công và đủ thành phần ETA để đối chiếu ETA cả đơn | 23 |

- Trong 25 snapshot, 4 mẫu có thời gian chuẩn bị ban đầu bằng 0 như chính sách hiện tại, gồm 3 mẫu có mốc cho cả ba thành phần. 21 mẫu có 5 phút chuẩn bị ban đầu. Có 11/18 điểm chỉ xuất hiện một lần. Có 13/26 lượt lấy hàng dưới một phút, trong đó 12 lượt có snapshot dùng được. Giữ các lượt ngắn nếu nguồn xác nhận hợp lệ và báo riêng sai số do mức sàn 1 phút.
- `observed` cho biết cặp mốc lấy từ luồng nghiệp vụ, gồm cả các đơn lịch sử được nạp lại. Đơn thử chưa đánh dấu vẫn có thể nằm trong 26 ứng viên. Trước khi dùng, đối chiếu dấu demo trên đơn và snapshot, hai mã kho cấu hình, cùng danh sách đơn hoặc tài khoản thử đã được xác nhận nếu có. Giữ riêng các mẫu chưa rõ nguồn. Chỉ đưa đơn thực đã xác minh vào train, validation và test chính.
- Một mẫu ứng với `(order_id, assigned_at)`. Cặp giờ server phải thỏa `assigned_at ≤ arrived_at < collected_at`. Nhãn là `(collected_at - arrived_at) / 60 giây`, giữ phần lẻ. Ảnh và GPS không cần thiết để tạo nhãn. Mốc lấy hàng vẫn hợp lệ nếu đơn gặp sự cố sau khi đã lấy. Với lượt hủy, thu hồi hoặc thiếu xác nhận trước khi lấy, báo riêng số lượt thiếu nhãn; tránh gán thời gian chờ bằng 0 hay thời gian đến lúc hủy. Bảng hiện tại loại các khoảng chờ trên 60 phút. Nếu đối soát được bằng mốc nghiệp vụ, báo tỷ lệ riêng với mẫu số tương ứng để thấy giới hạn của tập đánh giá.
- 48 mẫu lấy hàng mô phỏng có thể kết hợp với fixture hai tuyến để thử toàn bộ phép tính. Chỉ dùng mô phỏng và demo để kiểm tra kỹ thuật. Các con số về chặng chạy ở trên giới hạn trong 25 lượt kiểm tra của tập lấy hàng. Khi được phép chuẩn bị tập cho hai chặng chạy, rà toàn bộ lần phân công có snapshot khớp và nhãn của từng chặng, để không giới hạn dữ liệu chạy xe vào các đơn đủ điều kiện ghi mẫu lấy hàng. Dữ liệu đã rà chưa đủ để chọn mô hình hoặc kết luận về điểm lấy mới.

Truy xuất theo đúng khóa lần phân công và lưu số dòng ở từng bước lọc. Kết quả chạy thử sau khi được duyệt chỉ cần mã điểm và mã nhóm đơn đã thay thế, mốc nghiệp vụ cần cho phép đo, phiên bản snapshot và các đặc trưng đã chọn. Loại địa chỉ, tên, số điện thoại, mã tài xế và tọa độ thô khỏi dữ liệu thí nghiệm lưu cục bộ. Giữ dữ liệu ngoài Git, theo quyền truy cập hiện có và quy định về GPS trong [AGENTS.md](../../AGENTS.md).

## Đầu vào tại thời điểm dự đoán

| Trường | Cách dựng ngoại tuyến |
| --- | --- |
| Điểm lấy | Dùng `warehouse_key` đã ghi theo lần phân công. Khi suy luận sau này, dùng đúng quy tắc `private.warehouse_pickup_key` của migration hiện tại. Khớp cả ngưỡng tọa độ và quy tắc làm tròn 4 chữ số. Mã tọa độ làm tròn đại diện cho điểm lấy trong mô hình, có thể gộp hai địa chỉ gần nhau hoặc tách một địa chỉ ở ranh giới. |
| Giờ dự kiến đến | Theo [delivery_eta.mjs](../../supabase/functions/_shared/delivery_eta.mjs), lấy `assigned_at + (preparation_minutes ban đầu + approach.travel_minutes)`. Tính tới mili giây như runtime trước khi đổi sang `Asia/Ho_Chi_Minh` (UTC+7). |
| Ngày trong tuần | Lấy từ cùng giờ đến dự kiến sau khi đổi múi giờ. V1 dùng phút trong ngày, ngày trong tuần và mã điểm lấy. Mốc qua nửa đêm chuyển cả ngày trong tuần. |

1. Chỉ khôi phục giờ đến từ snapshot `assignment_once_v1` có `assigned_at` khớp mẫu, `computed_at` nằm từ lúc nhận đơn đến trước lúc xác nhận đến, và `approach.travel_minutes` hữu hạn, không âm. Kiểm tra các thành phần cộng lại khớp `initial_total_minutes` trong sai số số học. Nếu snapshot đã bị thay bằng lần phân công khác, lượt cũ thiếu đầu vào và chỉ được tính vào thống kê độ phủ.
2. Trên snapshot cũ có trừ chuẩn bị khi xuất phát sớm, khôi phục chuẩn bị gốc bằng `preparation_minutes + preparation_removed_minutes`. Tổng hai trường phục hồi đầu vào ban đầu, còn sự kiện xuất phát không đi vào mô hình.
3. Dùng snapshot chính sách 0 phút cho train, validation và test của phép đánh giá chính. Thử bổ sung snapshot cũ 5 phút vào train như một phép kiểm tra độ nhạy trên validation. Một phép chuẩn hóa tùy chọn bỏ 5 phút trên snapshot cũ vẫn mang sai lệch có thể có từ dự báo chặng đi lấy của phiên bản cũ, nên chỉ dùng để thăm dò. `arrived_at` thực tế dùng tính nhãn và kiểm tra giờ dự kiến lệch bao nhiêu. Các mốc xác nhận thực tế, trạng thái cuối, kết quả của hồi quy đang chạy, và vị trí tài xế hiện tại đều nằm ngoài đầu vào LightGBM.

## Mô hình lấy hàng và đối chứng

- **LightGBM.** Thử một mô hình hồi quy gộp cho các điểm đủ dữ liệu với `objective=regression_l1` và MAE để chọn số vòng trên validation. Dùng cây nông, số lá ít và ngưỡng số mẫu trên lá đủ lớn. Có thể bắt đầu với `max_depth=3`, `num_leaves=7`, `min_data_in_leaf=20`, `learning_rate=0.05` và tối đa 300 vòng. Học từ điển mã điểm trong train, khai báo mã điểm và ngày trong tuần là biến phân loại. So thêm phiên bản chỉ có giờ và ngày để đo phần cải thiện do điểm lấy. Phiên bản này vẫn phải qua phép thử điểm mới riêng nếu sau này dùng cho nhóm đó. [LightGBM Parameters](https://lightgbm.readthedocs.io/en/stable/Parameters.html) · [LightGBM Advanced Topics](https://lightgbm.readthedocs.io/en/stable/Advanced-Topics.html)
- **Mặc định.** Dự báo 5 phút trên mọi dòng.
- **Hồi quy tuyến tính hiện tại.** Phát lại logic của [migration mở rộng mẫu](../../supabase/migrations/20261210044700_capture_all_order_pickup_samples.sql) trong môi trường ngoại tuyến. Chọn tối đa 200 mẫu gần nhất theo `arrived_at`, ưu tiên ít nhất 5 mẫu `observed` cùng điểm. Kho demo thiếu mẫu dùng `synthetic` cùng kho. Điểm khác thiếu mẫu cùng điểm dùng ít nhất 5 mẫu `observed` toàn hệ thống. Dùng biến cao điểm 07–09h và 17–19h theo giờ địa phương, học từ giờ đến thực tế của **mẫu lịch sử** và dự báo bằng giờ đến **dự kiến** của lượt đang chấm. Nếu có ít hơn 2 mẫu ở một trong hai nhóm giờ thì lấy trung bình. Làm tròn, giới hạn 1–60 phút, dùng 5 phút khi không có dự báo.
- **Mốc thời gian của đối chứng.** Mỗi dự báo hồi quy chỉ được đọc mẫu hoàn tất và đã có trong bảng trước thời điểm tính ETA của lượt đang chấm. Bản ghi nạp lại chỉ khả dụng từ lúc migration nạp lại chạy, dù `collected_at` sớm hơn. Bảng không lưu giờ chèn riêng cho mỗi dòng, nên dùng mốc áp dụng migration và bằng chứng nguồn nếu xác minh được. Trước rollout tương ứng, dùng kết quả đã lưu trên snapshot nếu cần mô tả lịch sử vận hành. Khi thiếu bằng chứng mẫu nào đã khả dụng, có thể chạy phép so hồi quy hiện hành giả lập trên mẫu hoàn tất trước thời điểm dự đoán và ghi rõ giả định về thời điểm có mẫu. Báo thêm phép so dùng cùng tập đơn thực đã xác minh để đo ảnh hưởng của việc lọc demo lên hồi quy. Các phép so giả lập không thay cho phép đo đối chứng có nguồn dữ liệu xác minh được khi quyết định tích hợp.

Ở lượt được phép huấn luyện, lưu cùng kết quả phiên bản Python/LightGBM, seed, thời điểm trích xuất, mốc chia tập, số mẫu theo từng bước lọc, danh mục và ngưỡng độ phủ, tham số, thứ tự đặc trưng và phiên bản mô hình. Chạy bằng môi trường thí nghiệm cục bộ và fixture. Chỉ cần mô hình Python đã khóa phiên bản để đánh giá lần đầu.

## Đánh giá ngoại tuyến

1. **Chia theo thời gian tính ETA**, dùng các khoảng thời gian liên tiếp cho train, validation và test. Với mỗi mốc cắt, chỉ huấn luyện bằng nhãn đã hoàn tất và có thể sử dụng trước mốc. Toàn bộ lần phân công của cùng một đơn ở cùng phân vùng. Nếu một đơn cắt qua ranh giới, loại đơn đó khỏi phép so và báo số dòng. Dùng validation theo các cửa sổ thời gian tiến dần để chọn mô hình và ngưỡng độ phủ. Khóa các lựa chọn trước khi mở test cuối.
2. **Chấm trên cùng lượt dự báo.** So ba cách trên cùng tập test có nhãn và đủ đầu vào tái dựng. Báo riêng toàn bộ tập và phần LightGBM đủ độ phủ. Trong toàn bộ tập, tính cả dự báo 5 phút khi LightGBM từ chối. Đếm lượt thiếu snapshot, thiếu nhãn và các lý do dùng 5 phút ở các mẫu số tương ứng. Đo điểm lấy chưa xuất hiện trong train bằng phần phát sinh tự nhiên trên test và một phép thử giữ hẳn một nhóm điểm ngoài train, vẫn theo thứ tự thời gian.
3. **Đo pickup.** MAE theo phút là chỉ số chính, tính sau chuyển đổi sang số nguyên `pickup_minutes` cho cả ba cách. Báo thêm MAE của LightGBM trước lượng tử hóa, phân vị 90 của lỗi tuyệt đối, sai lệch có dấu `dự báo − thực tế` và tỷ lệ dự báo thấp hơn thực tế trên 5 phút. Ghi số mẫu/số điểm theo giờ cao điểm, điểm đã gặp, điểm mới hoặc hiếm, lượt dưới 1 phút và lượt chờ từ 10 phút. Báo cả MAE bình quân theo điểm để một điểm có nhiều đơn không chi phối kết quả. Tính khoảng tin cậy 95% của chênh lệch MAE trên các dự báo ghép cặp, lấy mẫu lại theo khối thời gian 7 ngày và giữ các lượt của cùng một đơn cùng nhau. Nhóm nhỏ chỉ báo mô tả kèm cỡ mẫu.
4. **Đo từng chặng chạy.** Trên cùng tuyến và lượt có nhãn, so thời lượng OSRM, LightGBM vận tốc hiện hành và LightGBM hồi quy trực tiếp nếu có. Báo riêng MAE, phân vị 90 lỗi tuyệt đối, sai lệch có dấu, độ phủ mô hình, tỷ lệ có nhãn và số lượt ở từng chặng. Kiểm tra theo giờ cao điểm và dải quãng đường. Với chặng đi lấy, báo thêm sai số giờ đến dự kiến tính từ lúc nhận đơn. Nếu thiếu mốc đến điểm giao thì lượt đó vẫn có thể chấm ETA cả đơn khi có mốc giao thành công.
5. **Đo ETA cả đơn.** Trên các đơn có `actual_delivered_at` hợp lệ và snapshot khớp lần phân công, tính `assigned_at + chuẩn bị ban đầu + thời gian hai chặng + pickup + bàn giao đã lưu`. Bắt đầu với ba cấu hình chỉ khác cách ước tính lấy hàng là hồi quy tuyến tính, 5 phút và LightGBM. Sau đó, nếu có mô hình dự đoán trực tiếp, dùng phiên bản lấy hàng đã khóa rồi đổi từng chặng chạy, cuối cùng đổi cả hai chặng để đo tác động kết hợp. So với `actual_delivered_at` trên cùng đơn và báo MAE, phân vị 90 lỗi tuyệt đối, sai lệch có dấu và số đơn. Có thể tính riêng số đơn sẽ đổi phía quanh ngưỡng ETA ban đầu cộng 25 phút để đánh giá tác động ngoại tuyến.

### Điều kiện đề xuất để trình duyệt tích hợp

Chốt trước test cuối. Các mốc dưới đây là ngưỡng sàng lọc đề xuất và cần được kiểm tra lại dựa trên độ biến động ở validation.

| Điều kiện | Ngưỡng đề xuất ban đầu |
| --- | --- |
| Dữ liệu đủ cho quyết định | Tối thiểu 300 mẫu thực đủ đầu vào trong train, 75 trong validation và 100 trong test, với test có ít nhất 8 tuần có quan sát. Trong test cần ít nhất 75 đơn đủ dữ liệu đánh giá ETA cả đơn. Báo riêng các nhóm thời gian còn thưa. |
| Điểm đủ độ phủ cho V1 | Có ít nhất 15 mẫu train tại điểm, trên ít nhất 3 ngày, và ít nhất 3 mẫu train ở nhóm cao điểm hoặc ngoài cao điểm tương ứng. Ngưỡng áp dụng phải được khóa từ train và validation. Điểm mới và điểm thiếu độ phủ dùng 5 phút. |
| Sai số pickup | Trên toàn bộ test, phương án LightGBM kèm mặc định giảm MAE ít nhất 0,5 phút và 10% so với cả hai đối chứng. Khoảng tin cậy 95% ghép cặp cho mức giảm MAE phải nằm trên 0. Phân vị 90 lỗi tuyệt đối tăng tối đa 1 phút so với đối chứng có MAE tốt hơn. Báo thêm kết quả trên phần mô hình thực sự trả dự báo. |
| Độ phủ và ETA cả đơn | LightGBM trả dự báo hợp lệ cho ít nhất 60% tập test có thể phát lại. MAE ETA cả đơn được phép tăng tối đa 0,5 phút và phân vị 90 lỗi tuyệt đối tăng tối đa 1 phút so với đối chứng có MAE ETA thấp hơn. |

Nếu thiếu mẫu hoặc chưa đạt ngưỡng, kết quả chỉ đủ để mô tả khả năng của dữ liệu hiện có và các nhóm cần đánh giá thêm. Để cân nhắc cho điểm mới, yêu cầu một tập test riêng đủ mẫu để ước lượng sai số của phiên bản dùng giờ/ngày và so với 5 phút trên chính nhóm đó.

Với mỗi mô hình dự đoán trực tiếp thời gian chạy, chốt cỡ mẫu và mức cải thiện cần thiết dựa trên độ biến động của validation trước khi mở test. Điều kiện tối thiểu đề xuất là khoảng tin cậy 95% của mức giảm MAE ghép cặp so với LightGBM vận tốc hiện hành nằm trên 0, có kết quả trên các dải quãng đường chính, và phiên bản dùng mô hình mới đạt giới hạn sai số ETA cả đơn ở trên.

## Hợp đồng dự báo và ca kiểm tra sau khi được duyệt

Vị trí tích hợp dự kiến là `getPickupPrediction(order, expectedArrival)` trong [delivery_eta.mjs](../../supabase/functions/_shared/delivery_eta.mjs), dùng chung cho `accept-driver-order` và `refresh-order-eta`. Bộ thử ngoại tuyến trả `pickup_minutes` cùng thông tin nguồn để ghép vào ETA thử nghiệm. Số thực hữu hạn trong khoảng `(0, 60]` được làm tròn đến phút rồi lấy tối thiểu 1 phút. Kết quả thiếu, lỗi, hết thời gian hoặc nằm ngoài khoảng hợp lệ dùng 5 phút. Đầu vào thiếu giờ hoặc mã điểm, điểm mới hoặc nhóm giờ thiếu độ phủ cũng dùng 5 phút. Lỗi OSRM hay dữ liệu GPS khiến hệ thống không tính được chặng đi lấy vẫn là lỗi của bước tính ETA, riêng với giá trị mặc định của thành phần lấy hàng.

Trong kết quả ngoại tuyến, lưu thời lượng, nguồn, phiên bản và lý do dùng dự phòng cho từng thành phần. Với lấy hàng, ghi thêm giờ đến dự kiến và phân biệt `lightgbm`, `warehouse_regression` và `default_5m`. Với hai chặng chạy, ghi cả tỷ lệ chiều dài tuyến được mô hình vận tốc dự báo. [Hàm commit hiện tại](../../supabase/migrations/20261209040354_warehouse_pickup_duration_training.sql) chỉ công nhận nguồn hồi quy hiện hành cho ngưỡng tổng dưới 10 phút ở luồng thông thường. Dự báo LightGBM từ 1 đến 4 phút ở chặng ngắn cần ca kiểm tra và thay đổi được duyệt riêng nếu muốn dùng trên luồng phát hành.

| Ca kiểm tra | Kết quả mong đợi |
| --- | --- |
| Hai tuyến fixture có độ dài khác nhau, một chặng dùng dự phòng định tuyến | Trả đủ ba giá trị đúng thứ tự và ghi nguồn riêng. Mỗi thời lượng chạy chỉ được cộng một lần vào ETA. |
| Thay dự báo chặng đi lấy trong một lần phát lại | Tính lại giờ đến dự kiến đưa vào mô hình lấy hàng. Dự báo cả ba thành phần chỉ đọc dữ liệu có sẵn lúc tính ETA ban đầu. |
| Đầu vào giống nhau trong Python và bộ suy luận dự kiến, kể cả giờ qua nửa đêm | Đồng nhất mã điểm, phút trong ngày, thứ trong tuần và `pickup_minutes` sau làm tròn. |
| Dự báo 0,4 hoặc 60 phút | Lần lượt nhận 1 và 60. Kiểm tra thêm ranh giới làm tròn ở nửa phút. |
| Thiếu đầu vào, điểm mới, nhóm giờ thiếu mẫu, mô hình lỗi hoặc trả NaN, vô cực, 0, số âm, trên 60 | Nhận 5 phút kèm lý do mặc định. |
| Snapshot trước/sau khi xuất phát ở phiên bản có 5 phút chuẩn bị | Khôi phục cùng giờ đến dự kiến ban đầu ở cả hai snapshot. |
| Thu hồi, nhận lại hoặc phân công sang tài xế khác, kể cả phản hồi ETA đến trễ | Khóa đối chiếu theo đơn và mốc phân công. Không tái dùng kết quả hay ghép nhãn của lượt cũ vào lượt mới. Lần commit hợp lệ đầu tiên giữ quyền cấp ETA chính thức của từng lượt. |
| Dự báo thử khác dự báo chính thức | Chỉ ghép vào bản sao ngoại tuyến. Nếu sau này có bản xem trước, nó đọc dữ liệu đã lưu và hiển thị dự báo thử mà không gọi `commit_order_delivery_eta`. Luồng phát hành tiếp tục cấp `estimated_delivery_at = initial_predicted_at + 25 phút` và dùng hạn đó cho xử lý giao muộn. |

Lượt thiết kế này đã đối chiếu mã, migration và thống kê tổng hợp qua truy vấn chỉ đọc. Huấn luyện, xuất bộ dữ liệu, thiết lập pipeline và tích hợp vào hệ thống là các bước cần duyệt riêng theo [tài liệu bàn giao](../handoff/eta_lightgbm_pickup_duration.md).

## Kết quả kiểm thử ngoại tuyến ngày 13/12/2026

- 35/35 kiểm thử Node hiện có về ETA, demo và vùng phủ đã đạt. Chạy bằng `node --test supabase/functions/_shared/delivery_eta_demo_test.mjs supabase/functions/_shared/delivery_eta_coverage_test.mjs supabase/functions/_shared/delivery_eta_test.mjs`.
- Năm nhóm kiểm tra bổ sung chạy cục bộ, gồm 48 giá trị lấy hàng mô phỏng từ seed của hai kho. Hai chặng dùng tuyến fixture và mô hình vận tốc hiện có. Phần lấy hàng trả kết quả giả lập để kiểm tra cách ghép, gồm các biên làm tròn, dự phòng 5 phút khi thiếu kết quả hoặc lỗi, tuyến ngoài vùng phủ, giờ đến qua nửa đêm và phân công lại.
- Với cùng cặp tuyến fixture và giờ tính, hai chặng lần lượt là 1,91 và 20,97 phút. Khi giá trị giả lập lấy hàng tăng từ 3 lên 10 phút, ETA gồm bàn giao tăng đúng 7 phút, từ 30,88 lên 37,88 phút.

Đây là kết quả kiểm tra phép tính và điểm nối trên fixture trước khi huấn luyện mô hình lấy hàng.

## Huấn luyện LightGBM lấy hàng cục bộ

[Script huấn luyện](../../experiments/eta_pickup/train.py) dựng lại 48 nhãn mô phỏng từ seed của hai kho trong migration `20261209040354`. Giờ đến dự kiến là fixture riêng với độ lệch mô phỏng tối đa 2 phút so với mốc đến dùng để tính nhãn. Chia theo ngày thành 28 mẫu train, 8 validation và 12 test. Dùng `regression_l1`, mã hoá điểm lấy và thứ bằng cột chỉ thị, giới hạn cây ở độ sâu 3 và dùng `min_data_in_leaf=5` cho tập mô phỏng nhỏ. Đối chứng hồi quy lấy các mẫu mô phỏng cùng kho đã hoàn tất trước lúc dự báo giả lập.

| Trên 12 mẫu test mô phỏng | MAE sau làm tròn (phút) | Phân vị 90 lỗi tuyệt đối (phút) |
| --- | ---: | ---: |
| LightGBM lấy hàng | 0,33 | 0,50 |
| Hồi quy theo kho và giờ cao điểm | 0,33 | 0,50 |
| Mặc định 5 phút | 3,50 | 5,45 |

Mô hình cho kết quả ngang hồi quy trên tập mô phỏng. Các số này chỉ đánh giá seed hai kho. [Bộ suy luận thời lượng lấy hàng](../../supabase/functions/_shared/delivery_eta_pickup_model.mjs) chỉ nhận hai điểm lấy demo trong artifact. Kết quả ngoài phạm vi hoặc lỗi dùng 5 phút khi ghép ETA. Snapshot thử ghi riêng nguồn và phiên bản LightGBM lấy hàng. Hai Edge Function đã nối bản thử trong repo, với RPC hồi quy theo mặc định khi cờ demo tắt.

Chạy từ thư mục gốc bằng Python 3.14.6, LightGBM 4.7.0 và Node.js 22. Dùng môi trường Python sẵn có của thí nghiệm ETA. Nếu thiếu thư viện, cài từ [requirements đã ghim phiên bản](../../experiments/utraffic_speed/requirements.txt) vào venv cục bộ.

```powershell
$etaPython = 'experiments/utraffic_speed/.venv/Scripts/python.exe'
& $etaPython experiments/eta_pickup/train.py
node --test experiments/eta_pickup/pickup_eta_test.mjs supabase/functions/_shared/delivery_eta_demo_test.mjs supabase/functions/_shared/delivery_eta_coverage_test.mjs supabase/functions/_shared/delivery_eta_test.mjs
```

Artifact nằm trong `output/eta_pickup/` ngoài Git. `model.txt` là mô hình LightGBM gốc, `model.json` là bản xuất cây JavaScript, `benchmark.json` chứa chỉ số và `parity_vectors.json` chứa 50 đầu vào đối chiếu Python/JavaScript, gồm hai mốc qua nửa đêm. Nếu thiếu artifact hoặc kiểm tra phiên bản thất bại sau khi đổi mã, chạy lại script huấn luyện trước khi chạy Node. Đã đạt 41/41 kiểm thử Node tập trung, gồm đối chiếu Python/JavaScript, ghép ba thời lượng, dự phòng từng thành phần và phân công lại. Chưa chạy SQL hay đo sai số trên đơn thật.

## Huấn luyện và ghép dự báo trực tiếp hai chặng

[Script huấn luyện thời lượng chạy](../../experiments/eta_pickup/train_travel.py) dùng 160 trường hợp từ 40 tuyến OSRM đã lưu và nhãn thời lượng mô phỏng. Đầu vào gồm thời lượng OSRM, quãng đường, phút trong ngày và cờ cuối tuần. Chia theo tuyến thành 28 train, 6 validation và 6 test. Trên 24 trường hợp test, MAE là **1,04 phút** với dự báo trực tiếp, **2,27 phút** với LightGBM vận tốc hiện hành và **4,59 phút** với OSRM. Kết quả đo trên nhãn mô phỏng của sáu tuyến giữ lại.

Dùng cùng venv đã nêu, chạy thêm `& $etaPython experiments/eta_pickup/train_travel.py` rồi `node experiments/eta_pickup/package_demo_models.mjs` trước lệnh kiểm thử Node. Script đọc `output/eta_simulation/osrm_predictions.csv` và các phản hồi OSRM đã lưu trong `output/eta_simulation/osrm_routes/`. Bốn artifact đầu ra có tiền tố `travel_` trong `output/eta_pickup/`. [Bộ suy luận thời lượng chạy](../../supabase/functions/_shared/delivery_eta_travel_model.mjs) kiểm tra vùng tuyến và khoảng thời lượng/quãng đường đã gặp trong train. Kiểm thử Node đạt 45/45, gồm đối chiếu Python/JavaScript, dự phòng theo từng chặng, giờ khởi hành chặng giao và giới hạn của cờ demo.

Truy vấn tổng hợp chỉ đọc bằng connector `supabase` trên toàn bộ snapshot ứng viên, sau khi loại dấu demo đã biết, tìm được 21 nhãn chặng đi lấy, 25 nhãn lấy hàng và 25 nhãn chặng đi giao có đầu vào tương ứng. Nhóm chính sách hiện tại có lần lượt 3, 4 và 4 mẫu. Chưa xuất dữ liệu đơn thật hoặc huấn luyện trên nhóm đó. Bản cục bộ gọi bộ suy luận qua `getTravelPrediction` và `getPickupPrediction`. Hai Edge Function phát hành chưa chuyển sang bản mới. Hạn giao đang dùng snapshot chính thức và = ETA ban đầu + 25 phút.

## Demo để trình chiếu

Mở `output/eta_pickup/demo/GiaoHang-ETA-demo.html` bằng Chrome hoặc Edge. File chứa sẵn bản đồ, tuyến OSRM và hai mô hình LightGBM đã xuất. Trình duyệt gọi hàm tính ETA cục bộ khi đổi kho hoặc giờ nhận đơn. Có thể chọn **Kho 1**, chuyển sang **Kho 2**, rồi đổi giờ từ **11:55** sang **17:55**. Cột OSRM cho thấy số phút cơ sở của hai chặng. Cột dự báo hiển thị ba thời lượng LightGBM. Số liệu MAE là kết quả giữ lại trên dữ liệu mô phỏng.

Video `output/eta_pickup/demo/GiaoHang-ETA-demo.mp4` quay lại các thao tác trên và có phụ đề tiếng Việt. Khi thuyết trình, có thể nói: “OSRM trả tuyến đường và thời gian cơ sở của hai chặng. LightGBM dự báo trực tiếp số phút chạy. Mô hình lấy hàng dự báo khoảng thời gian giữa hai lần xác nhận của tài xế. Ba dự báo cộng với 5 phút bàn giao thành ETA. Số liệu kiểm thử trên màn hình được đo trên nhãn mô phỏng.”

Để dựng lại từ repo, chạy hai script huấn luyện ở trên trước. Demo còn dùng `output/eta_simulation/graph.pkl` của pipeline OSM để vẽ nền đường; lệnh tải tuyến chỉ gửi tọa độ của kịch bản demo tới OSRM công cộng. Sau khi dựng, file HTML mở ngoại tuyến và video phát độc lập. Không cần cấu hình Supabase hoặc bí mật cho demo.

```powershell
npm install --prefix output/eta_pickup/demo_tools --no-audit --no-fund esbuild@0.25.12 fflate@0.8.2 playwright-core@1.56.1
node experiments/eta_pickup/demo/source_routes.mjs
node experiments/eta_pickup/demo/build.mjs
npm exec --prefix output/eta_pickup/demo_tools -- playwright-core install ffmpeg
node experiments/eta_pickup/demo/record.mjs
```

Để quay lại, cần Chrome/Edge và `ffmpeg` trên PATH. Nếu trình duyệt đặt ở đường dẫn khác, đặt `BROWSER_EXECUTABLE` hoặc dùng Chromium cài bằng Playwright.

## Tự kiểm thử trong app Customer và Driver

Lệnh `flutter run` mặc định dùng hai mô hình đóng gói trong thẻ **Dự kiến giao · LightGBM** nếu snapshot của lần phân công có đủ dữ liệu. **Chi tiết thời gian** cho thấy dự báo từng thành phần và thời gian cơ sở OSRM trên hai chặng. Thời gian chạy hiển thị theo phút và giây, làm tròn đến giây gần nhất. App dùng giờ nhận đơn thật cho đơn thường và khung giờ mô phỏng đã chọn cho tuyến demo. Bản release nhận dự báo từ backend. Hạn giao của mọi bản vẫn lấy theo snapshot chính thức đã cấp.

Chạy mỗi app trong một terminal từ thư mục gốc và chọn thiết bị tương ứng nếu Flutter hỏi.

```powershell
cd apps/customer_app
flutter run
```

```powershell
cd apps/driver_app
flutter run
```

1. Đăng nhập tài khoản demo ở mỗi app. Trên Customer, chọn **Kho hàng 1** hoặc **Kho hàng 2** trong phần tuyến mẫu khi tạo đơn.
2. Trên Driver, bật nhận đơn và cho phép cập nhật vị trí như quy trình demo hiện có. Nhận đơn từ tài khoản Driver.
3. Trong **Theo dõi** của Customer hoặc màn hình giao hàng của Driver, xem giờ dự kiến giao và mở **Chi tiết thời gian** để đối chiếu từng thời lượng với nguồn dự báo tương ứng.

Chặng ngoài độ phủ dùng thời gian OSRM. Điểm lấy ngoài hai kho trong mô hình dùng 5 phút. Nếu cả ba thành phần đều thiếu kết quả LightGBM hoặc snapshot thiếu dữ liệu tuyến, app hiển thị ETA chính thức. Để thấy đủ ba dự báo, dùng hai kho mẫu và tài xế ở khu vực TP.HCM, với tuyến đủ dài để có thời gian cơ sở nằm trong phạm vi mô hình.

Hai Edge Function cũng đã được nối với các mô hình đã đóng gói. Trên môi trường kiểm thử Supabase có schema đầy đủ, áp dụng migration [ngưỡng ETA ngắn cho kho demo](../../supabase/migrations/20261213061025_eta_lightgbm_demo_pickup_allowance.sql), bật `ETA_LIGHTGBM_DEMO=true` và triển khai `accept-driver-order`, `refresh-order-eta`. Cờ server chỉ áp dụng cho đơn đánh dấu tuyến demo. Có thể hướng bản app thử tới môi trường đó bằng cả hai cờ `GIAOHANG_TEST_SUPABASE_URL` và `GIAOHANG_TEST_SUPABASE_ANON_KEY`. PostgreSQL thử với fixture cục bộ đã xác nhận ETA ngắn hợp lệ, phạm vi đơn demo, phút lấy hàng nguyên, snapshot cố định và hạn giao cộng 25 phút. Phiên bản triển khai đang vận hành chưa được thay đổi.
