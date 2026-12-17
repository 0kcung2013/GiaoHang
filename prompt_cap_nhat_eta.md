Hãy triển khai thay đổi ETA trong dự án GiaoHang. Đọc AGENTS.md và rà soát code, migration mới nhất cùng cấu hình Supabase đang chạy. Chỉ sửa mã, kiểm thử và tài liệu kỹ thuật liên quan. Tôi đã cập nhật Word riêng, không sửa bất kỳ file Word nào.

Mục tiêu
ETA là giờ dự kiến tài xế đến điểm giao. Khách hàng cần biết lúc nào nên ra nhận hàng. Bỏ riêng 5 phút bàn giao cuối khỏi ETA. Giữ nguyên hạn hoàn thành đơn của tài xế, quy tắc giao muộn và thời gian lấy hàng.

Công thức tính bằng phút
- T = thời gian đi đến điểm lấy + thời gian lấy hàng + thời gian đi từ điểm lấy đến điểm giao.
- ETA = thời điểm nhận đơn trên server + T.
- Bàn giao H = 5 phút, chỉ phục vụ tính hạn hoàn thành.
- Dự phòng B = min(15, max(5, ceil(0,30 × (T + H)))).
- Hạn hoàn thành = ETA + H + B. Tính bằng thời lượng chính xác, không làm tròn từng chặng hoặc lấy số phút đã làm tròn trên UI. Giữ nguyên cách làm tròn dự phòng của backend.
- Ví dụ nhận đơn 17:00, đi lấy 4 phút, lấy hàng 5 phút, đi giao 6 phút. ETA 17:15, dự phòng 6 phút, hạn hoàn thành 17:26. Không cộng lại H vào ETA và không trừ 5 phút thêm ở client.
- Giữ nguyên LightGBM cho thời gian lấy hàng, mặc định 5 phút nếu không có dự đoán hợp lệ. Không thay đổi hai mô hình di chuyển, GitHub Actions, dữ liệu huấn luyện, quy tắc phân công, GPS/R2 hoặc chế tài.

Triển khai
1. Kiểm tra supabase/functions/_shared/delivery_eta.mjs, accept-driver-order, refresh-order-eta, RPC commit_order_delivery_eta và tất cả chỗ tính hoặc đọc ETA, hạn giao, tổng số phút, số phút còn lại. Backend là nguồn duy nhất. Đừng đặt handoff_minutes bằng 0 ở mọi nơi vì hạn giao vẫn cần 5 phút.
2. Phân biệt phiên bản ETA mới và cũ bằng hợp đồng dữ liệu rõ ràng. Giữ nguyên snapshot đã chốt và hạn đã cấp của đơn đang chạy, không sửa hàng loạt đơn cũ. Tính một lần cho mỗi lần phân công, chỉ tạo dự đoán mới khi phân công lại. Bảo đảm tương thích trong lúc triển khai từng phần, không làm sai hạn nếu phiên bản cũ và mới cùng hoạt động.
3. Kiểm tra điều kiện tối thiểu của tổng thời gian trong SQL, nhất là tuyến ngắn và điểm lấy dùng LightGBM dưới 5 phút. Không bỏ kiểm tra hợp lệ, không dùng lại migration cũ làm hạn giao trở về +25 phút. Mọi thay đổi SQL dùng migration mới dựa trên hàm đang chạy.
4. Đối chiếu giao diện khách hàng, tài xế, Operations Web và thông báo. Dùng nhãn “Dự kiến đến điểm giao” và “Hạn hoàn thành đơn” phù hợp từng mốc. Phần chi tiết ETA mới chỉ cộng ba thành phần, thời gian bàn giao nằm ở phần hạn nếu cần giải thích. Với đơn cũ hiển thị đúng ý nghĩa mốc cũ. Đến nơi rồi thì ngừng đếm ngược đến điểm giao, hiển thị trạng thái đang chờ bàn giao khi phù hợp. Chưa đến hạn hoàn thành thì không báo vi phạm giao muộn dù đã qua ETA. Giữ nguyên quy tắc xác nhận hoàn tất đơn. Kiểm tra cả màn báo giá để không nhầm 5 phút lấy hàng với bàn giao.
5. Chạy kiểm thử tập trung cho backend, SQL rollback và Flutter. Bao gồm ví dụ trên, hai kho mẫu, điểm mới, tuyến ngắn, số phút lẻ, dự phòng chạm min/max, nhận đơn lại, snapshot cũ, đến đúng ETA nhưng hoàn tất muộn hơn ETA trước hạn. Chứng minh hạn mới bằng hạn cũ với cùng đầu vào. Ghi rõ phần chưa kiểm tra.
6. Cập nhật tài liệu bàn giao, ví dụ, quy trình triển khai và rollback. Theo AGENTS.md, trình bày phạm vi và xin duyệt riêng trước khi thay đổi Edge Functions hoặc hợp đồng dữ liệu cần phê duyệt. Không tự commit, push hay triển khai lên server khi chưa được cho phép. Báo cáo rõ phần đã sửa cục bộ và phần đã có hiệu lực trên server.
