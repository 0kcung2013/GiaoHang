# Thiết kế LightGBM dự đoán thời gian lấy hàng

Tài liệu bàn giao cho phiên Codex tiếp theo trong repo GiaoHang. Đọc [AGENTS.md](../../AGENTS.md) và rà luồng ETA hiện tại trước khi đề xuất thiết kế. Phạm vi của tài liệu là thiết kế và lập kế hoạch kiểm thử ngoại tuyến. Mô hình lấy hàng mới đang ở giai đoạn đề xuất.

## Ý tưởng đã thống nhất

- Giữ mô hình LightGBM hiện có cho hai chặng chạy xe: từ vị trí tài xế đến điểm lấy và từ điểm lấy đến điểm giao. OSRM cung cấp tuyến đường và quãng đường. LightGBM dự đoán vận tốc từng đoạn, rồi hệ thống cộng thời gian của các đoạn. Nhãn vận tốc dùng để huấn luyện mô hình này là dữ liệu mô phỏng dựa trên đặc điểm mạng đường OpenStreetMap.
- Thiết kế một mô hình hồi quy LightGBM riêng để dự đoán thời gian từ lúc tài xế xác nhận **Đã đến điểm lấy** đến lúc xác nhận **Đã lấy hàng**. Mô hình có thể thay nguồn dự đoán hồi quy tuyến tính hiện tại sau khi được đánh giá và khi người dùng duyệt tích hợp.
- ETA của đơn gồm thời gian chạy hai chặng, thời gian lấy hàng và thời gian bàn giao tại điểm giao. Trong phương án mới, dùng **5 phút** cho phần lấy hàng nếu chưa có mô hình đủ điều kiện, đầu vào nằm ngoài phạm vi đã đánh giá, suy luận lỗi hoặc đầu ra không hợp lệ. Luồng hiện tại nhận `pickup_minutes` là số nguyên từ 1 đến 60.

## Dữ liệu và cách đánh giá

Kết quả truy vấn chỉ đọc ngày **13/12/2026** trên `private.warehouse_pickup_samples` ghi nhận 92 dòng. Có 48 mẫu `synthetic` tại hai kho demo và 44 mẫu `observed` có khoảng thời gian trên 0 và không quá 60 phút. Trong 44 mẫu, 17 đơn có `traffic_demo_key` và một mẫu khác thuộc kho demo đã cấu hình. Còn **26 mẫu ứng viên tại 18 điểm lấy** trong giai đoạn 10/10–10/12/2026. Đơn thử chưa gắn dấu demo có thể vẫn nằm trong nhóm này.

1. **Thử quy trình.** Có thể dùng 48 mẫu mô phỏng có sẵn để thử đọc dữ liệu, huấn luyện và ghép đầu ra vào ETA ngoại tuyến. Dùng các lượt lấy hàng thực tế đã xác minh nguồn để đánh giá độ chính xác khi vận hành.
2. **Xây dựng đầu vào.** Nhãn là `collected_at - arrived_at`, tính bằng phút. Đầu vào đề xuất là điểm lấy, giờ đến điểm lấy dự kiến theo UTC+7 và ngày trong tuần. Kiểm tra khả năng khôi phục giờ đến dự kiến từ snapshot lúc phân công để dữ liệu huấn luyện khớp với dữ liệu khi suy luận. Hai mốc xác nhận thực tế dùng để tính nhãn.
3. **So sánh trên cùng dữ liệu.** Khi có đủ mẫu xác minh được, tách tập kiểm thử theo thời gian và so LightGBM, hồi quy tuyến tính hiện tại và mặc định 5 phút. Chỉ dùng dữ liệu có trước thời điểm dự đoán khi dựng lại kết quả hồi quy. Báo cáo số mẫu và sai số tuyệt đối trung bình theo phút. Khi so ETA toàn đơn, dùng cùng dự đoán thời gian chạy và thời gian bàn giao cho cả ba cách. Kiểm tra riêng điểm lấy mới trước khi áp dụng mô hình cho nhóm này.

## Việc cần thiết kế tiếp

1. Đối chiếu nguồn mẫu, cách nhận diện đơn demo, dữ liệu còn thiếu và điều kiện để mô hình đủ cơ sở đánh giá. Nếu cần xác minh Supabase, dùng truy vấn chỉ đọc.
2. Đề xuất quy trình huấn luyện và suy luận, vị trí tích hợp với `pickup_minutes`, cách nhận biết điểm lấy ngoài phạm vi đã đánh giá và cách ghi nguồn dự đoán. Liệt kê ca kiểm thử cho đầu ra hợp lệ, thiếu dữ liệu, lỗi mô hình và đơn được phân công lại.
3. Bảo toàn quy tắc hạn giao đang dùng `initial_predicted_at + 25 phút` và snapshot theo lần phân công. Nếu đề xuất tích hợp thử vào ETA hiển thị, nêu rõ cách giữ kết quả thử nghiệm ngoài luồng cấp hạn và xử lý giao muộn.

Phiên tiếp theo chỉ thiết kế. Việc tạo dữ liệu nghiệp vụ, huấn luyện hoặc triển khai mô hình và sửa luồng đang chạy cần được thống nhất riêng. Tuân thủ phạm vi dữ liệu và quy định GPS/R2 trong [AGENTS.md](../../AGENTS.md).

## Mã và tài liệu tham chiếu

- [Luồng ETA hiện tại](../staged_delivery_eta.md) mô tả cách tính ETA, hạn giao và dữ liệu lấy hàng.
- [delivery_eta.mjs](../../supabase/functions/_shared/delivery_eta.mjs) có `predictWarehousePickup`, `pickup_minutes` và logic tính ETA.
- [Migration thu mẫu lấy hàng](../../supabase/migrations/20261210044700_capture_all_order_pickup_samples.sql) có cấu trúc mẫu và hàm `predict_warehouse_pickup_minutes`.
- [Tài liệu mô hình vận tốc](../../experiments/README.md) mô tả mô hình LightGBM đang dùng.
- Kiểm tra trong phiên trước với `node --test supabase/functions/_shared/delivery_eta_demo_test.mjs` đạt 6/6 cho luồng ETA hiện có, gồm mặc định 5 phút.

## Suggested skills

- `supabase` khi rà dữ liệu, RPC và phương án tích hợp.
- `request-refactor-plan` khi đề xuất các bước thay nguồn dự đoán thời gian lấy hàng.
