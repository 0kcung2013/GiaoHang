# Hạn giao hàng

Ngoại lệ giữ đơn theo yêu cầu người nhận được triển khai ngày 2026-10-29:
[quy tắc khoảng chờ và hạn gốc](handoff/driver_recipient_hold.md).
Khoảng giữ được ghi trên server mới được miễn; chờ người nhận thông thường
không tự động kéo dài hạn giao.

Chính sách ngày 13/12/2026 (giữ nguyên giá trị hạn ở ETA v11 `eta_target = 'delivery_arrival'`):

```
T = đi đến điểm lấy + lấy hàng + đi từ điểm lấy đến điểm giao
H = 5 phút bàn giao (chỉ phục vụ tính hạn hoàn thành, không cộng vào ETA v11)
ETA (v11) = giờ nhận đơn trên server + T
Dự phòng B (phút) = min(15, max(5, ceil(0,30 × (T + H))))
Hạn hoàn thành đơn = ETA + H + B
```

Với snapshot v10 trở về trước (`initial_total_minutes` đã gồm sẵn `H = 5`), `Hạn hoàn thành = initial_predicted_at + min(15, max(5, ceil(initial_total_minutes × 0,30)))`. Trên cùng đầu vào, hạn hoàn thành đơn v11 và v10 bằng nhau tuyệt đối đến từng mili-giây.

Ví dụ: nhận đơn lúc **17:00**, đi lấy 4 phút + lấy hàng 5 phút + đi giao 6 phút (`T = 15`, `H = 5`, `T + H = 20`) → **ETA đến điểm giao 17:15**, dự phòng `B = 6 phút`, **Hạn hoàn thành đơn 17:26**. Với `T + H` bằng 10, 20, 21 và 60 phút, hạn hoàn thành lần lượt sau 15, 26, 28 và 75 phút kể từ lúc nhận đơn.
Thẻ điều hướng tài xế đọc hạn từ `orders.estimated_delivery_at` theo giờ Việt Nam.
Khách chỉ thấy ETA đến điểm giao. Đến điểm giao đúng hoặc sau ETA nhưng hoàn tất bàn giao trước `estimated_delivery_at` không bị tính giao muộn.
Mốc so sánh của server giữ độ chính xác đến giây dù giao diện hiện giờ và phút.

accept-driver-order nhận đơn qua RPC hiện có, sau đó tính ETA dùng chung
với refresh-order-eta. commit_order_delivery_eta khóa dòng, lưu ETA và hạn
trong cùng transaction; kết quả đầu tiên thắng. RPC nhận đơn giữ tham số
route_duration_s để tương thích nhưng không dùng nó tính hạn nữa.
Nếu GPS cũ hoặc OSRM lỗi, nhận đơn vẫn thành công, ETA/hạn chờ dữ liệu;
refresh-order-eta thử lại. Không phát sinh hạn giả từ công thức cũ.

Hạn được tính từ initial_predicted_at, không từ predicted_at đã giảm.
Khởi hành sớm chỉ trừ 5 phút khỏi ETA; hạn không đổi. Đến sớm, đổi trạng thái,
mở lại app hay gọi lại API không kéo dài hạn. Phân công lại xóa ETA/hạn cũ
và tính mốc mới cho lượt nhận mới. JWT, quyền RPC server và FreePick giữ nguyên.

Triển khai migration `20261213131708_adaptive_delivery_deadline.sql` trước khi
cập nhật app. Không cần secrets hay Edge Function mới. Hạn đã cấp theo chính
sách cũ (+25 phút) và các khóa đã phát sinh giữ nguyên. Nếu migration báo
sai biểu thức, đối chiếu định nghĩa RPC đang chạy với bản trong repo trước khi
thử lại. Để khôi phục, tạo migration đảo hai thay đổi công thức và mô tả
nhật ký trong RPC, giữ nguyên hạn đã cấp. Chạy hai kiểm thử SQL rollback
`driver_delivery_deadline_lightgbm.sql` và `staged_delivery_eta.sql` cho bản mới.

Đã duyệt quy tắc tự khóa nhận đơn ngày 2026-10-02: 3 đơn giao muộn hoàn tất
trong 2 giờ gần nhất khóa nhận đơn mới 30 phút. Trigger dùng giờ server,
chỉ tính đơn có nhật ký backend cấp hạn, ghi sự kiện trong order_status_logs
và đánh dấu 3 đơn đã dùng để không khóa lại từ các đơn đó. Đơn chưa hoàn tất,
hủy/hoàn hàng, thiếu hạn hoặc ETA cũ không được tính. Không có phạt hồi tố.

Dùng lại drivers.acceptance_locked_until; giữ nguyên khóa đang có nếu còn
hiệu lực, ý định online và đơn đang giao. Thông báo khóa dùng notifications
hiện có. Không mở lại form quy định đã được người dùng yêu cầu bỏ.

Quy tắc này không kết luận nguyên nhân/lỗi tài xế và không tạo điểm vi phạm
14 ngày. Không cần CSKH xác nhận từng đơn; CSKH vẫn xử lý khiếu nại theo
luồng hiện có. Các thời gian dự phòng/fallback do backend cấp hiện cũng áp
dụng quy tắc này. Chưa có cơ chế miễn trừ tự động do chờ người nhận.

Chưa triển khai trạng thái đến điểm giao. Thời gian trên Flutter là phần
hiển thị theo đồng hồ thiết bị; bộ kiểm tra quá hạn chạy hoàn toàn trên server.

Kiểm chứng: 25 kiểm thử Node ETA và hai kịch bản SQL rollback
(staged_delivery_eta.sql, driver_delivery_deadline_lightgbm.sql) đạt.
Edge accept-driver-order v5 ACTIVE, JWT bật. Chưa kiểm thử trên thiết bị.
