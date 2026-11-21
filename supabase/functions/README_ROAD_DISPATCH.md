# Phân công theo quãng đường

- PostgreSQL kiểm tra tài xế online, approved, GPS trong 3 phút, khóa nhận đơn,
  đơn đang giao/hoàn, lời mời khác, rejected_by và số dư ví.
- PostGIS lọc rộng 2,2 km; 200 m bổ sung phục vụ sai lệch snap của routing.
  Khoảng cách này chỉ giảm số tọa độ gửi OSRM.
- RPC lấy tối đa `dispatch_candidate_limit` tài xế đủ điều kiện gần điểm lấy nhất
  theo đường chim bay, mặc định 20. Admin chỉnh từ 1 đến 100 ở Phân công đơn.
  Giá trị được chốt theo snapshot đơn mới, snapshot cũ thiếu khóa dùng mặc định 20.
- OSRM Table tính hướng **tài xế → điểm lấy**, xử lý nhóm ứng viên đã chọn theo batch.
  Xếp theo độ dài tuyến được OSRM đề xuất, thời gian rồi user ID khi bằng nhau.
  Profile driving của server công cộng tìm tuyến nhanh; không khẳng định tuyến
  có độ dài nhỏ nhất tuyệt đối hoặc ETA có dữ liệu giao thông thời gian thực.
- RPC commit khóa đơn và tài xế, xác minh quote còn trong 30 giây và tài xế chưa
  di chuyển quá 30 m, rồi kiểm tra lại điều kiện nhận đơn. Giới hạn tự động 2 km
  là quãng đường; lời mời 45 giây và thời hạn tìm tài xế 15 phút được giữ lại.
- Trigger đơn mới, reject, retry, online và cron timeout gọi cùng dispatcher.
  pg_net chỉ gửi request sau khi transaction commit. Cron hiện có chạy mỗi 5 giây.
  Vault giữ secret xác thực giữa PostgreSQL và Edge; không đưa xuống app.
- Dispatcher nhận `order_id` của đơn cần xử lý. RPC `road_dispatch_batch` lấy
  tối đa 20 đơn và snapshot ứng viên trong cùng lượt DB; đơn được chỉ định có
  chỗ trong lô. Cron bỏ qua đơn chưa có ứng viên để tránh chiếm hết lượt thử lại.
- Các đơn liên tiếp dùng chung ứng viên chia sẻ OSRM Table, tối đa 10 điểm lấy
  và 50 tọa độ mỗi request. Mỗi đơn chọn riêng người gần nhất còn khả dụng theo
  thứ tự tạo trong lô. RPC commit tiếp tục kiểm tra điều kiện dưới khóa DB.
- Redis dùng lease riêng từng đơn 55 giây, cache theo tọa độ trong 20 giây và giới hạn gọi OSRM.
  Dispatcher mất lease không được commit. OSRM lỗi thì đơn chờ cron thử lại;
  không fallback sang đường chim bay.
- FreePick tìm đơn trong vòng trên 2 đến 3 km theo đường, cập nhật lại sau 25 giây.
  Bản đồ không vẽ vòng tròn đường chim bay để biểu diễn giới hạn quãng đường.
  Edge kiểm tra JWT và lấy quote mới khi nhận đơn; RPC trực tiếp không có proof
  không thể nhận FreePick. Quote là dữ liệu tạm, không thêm cột hoặc bảng.

## Triển khai

Các function dùng secrets Supabase và Upstash đã có. Có thể đặt OSRM_BASE_URL
để dùng routing server riêng; mặc định dùng router.project-osrm.org.

Deploy các Edge Functions và áp dụng migration
20261009004506_road_distance_driver_dispatch.sql và migration
free_pick_three_km_road_limit. dispatch-road-orders tắt
gateway JWT vì tự xác thực bằng secret Vault; các endpoint app bật JWT.

## Kiểm tra tập trung

node tool/check_fast_dispatch.mjs

SQL regression: supabase/tests/road_distance_dispatch_regression.sql.
Transaction dùng các account tài xế/khách có sẵn và rollback toàn bộ dữ liệu thử.
Kiểm tra HTTP transport qua net._http_response mà không xuất request headers.

Thiết lập, kiểm chứng bản điều phối theo lô và khôi phục được ghi tại
`docs/handoff/fast_road_dispatch.md`.
