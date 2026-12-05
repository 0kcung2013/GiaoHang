# Đơn hoàn và tranh chấp bàn giao

## Phạm vi

- CSKH có mục **Đơn hoàn** trong nhóm xử lý, đường dẫn `/support-returns`.
- Đọc `order_returns`, đơn gốc và các hồ sơ CSKH được phép xem. Đọc theo trang khóa `id`, không bỏ qua đơn cũ chỉ vì giới hạn 200 dòng. Sắp tranh chấp mở trước, sau đó theo thời điểm cập nhật nhiệm vụ hoàn.
- Lọc Tất cả / Đang hoàn / Đã hoàn / Tranh chấp mở; tìm mã đơn, tài xế, người tiếp nhận hoặc địa chỉ hoàn. Đơn hủy hoàn vẫn nằm trong Tất cả.
- Chi tiết có điểm hoàn, người tiếp nhận, tài xế thực hiện chặng hoàn, phí, mốc thời gian và ảnh/chữ ký thực sự đã lưu. Có lối mở hồ sơ yêu cầu hoàn, hành trình GPS và chi tiết đơn.
- Ghi nhận tranh chấp dùng `support_tickets` và `case_messages` hiện có. Chủ đề ổn định là `Tranh chấp hoàn hàng`; chọn đúng người yêu cầu trong khách tạo đơn hoặc tài xế chặng hoàn. Không tự tạo tranh chấp hoặc quy lỗi khi một đơn được hoàn.
- Hồ sơ do CSKH tạo được backend gán cho người tạo và chuyển `in_progress` ngay. Với nhiệm vụ đã hủy mà đơn đổi tài xế, biểu mẫu không cho chọn tài xế cũ không còn thuộc đơn; hồ sơ yêu cầu hoàn gốc vẫn mở xem để đối chiếu lịch sử.
- Hồ sơ mở cùng người yêu cầu được mở lại để xử lý, giao diện chặn tạo thêm từ cùng snapshot. Hai nhân viên mở biểu mẫu đồng thời vẫn có thể tạo trùng; cơ chế này không phải unique constraint trên database.
- Các yêu cầu có chủ đề khác vẫn xuất hiện ở phần yêu cầu liên quan và hàng đợi CSKH; không tự suy đoán nội dung đó là tranh chấp hoàn hàng. Hồ sơ đã đóng vẫn giữ lịch sử và mở xem được.
- Tiếp nhận, trao đổi riêng từng bên, ghi chú nội bộ, chuyển Admin và kết thúc bằng kết luận dùng quy trình hồ sơ hiện có. Tab không tự đổi trạng thái vật lý của đơn, hoàn tiền hoặc cộng điểm vi phạm.
- Danh sách được làm mới bằng nút Làm mới, sau khi ghi nhận hồ sơ và khi quay lại từ hồ sơ/hành trình. Không có subscription realtime riêng cho cả danh sách này.

## Xác nhận của tài xế

1. Gạt Đã trả hàng mở biểu mẫu, chưa hoàn tất nhiệm vụ.
2. Bước 1 chụp từ 1 đến 5 ảnh bằng camera, có dấu thời gian/vị trí theo bộ chụp ảnh hiện có. Có thể xóa/chụp bổ sung.
3. Bước 2 nhập tên người tiếp nhận hàng hoàn, lấy chữ ký và ghi chú tùy chọn. Quay lại vẫn giữ ảnh, tên và chữ ký.
4. Hoàn tất trả hàng upload các object riêng và gọi `confirm_order_return_with_proofs`. Lỗi gửi giữ nguyên biểu mẫu để thử lại, tái sử dụng các upload đã thành công trong lần mở biểu mẫu đó.
5. RPC kiểm tra tài xế, trạng thái, 1–5 đường dẫn riêng đúng đơn, chữ ký PNG và tọa độ từng ảnh trong 150 m. Lưu tất cả ảnh/chữ ký rồi gọi `confirm_order_return` cũ trong cùng transaction để giữ cơ chế phí hoàn, hoàn khoản ứng, nhật ký và giải phóng tài xế. Gọi lại cùng bộ bằng chứng không cộng tiền lần hai; không thay bộ ảnh của nhiệm vụ đã hoàn tất.

Chữ ký là ảnh nét ký người tiếp nhận vẽ trên máy tài xế; không phải xác thực danh tính qua OTP hay chữ ký số. Thời gian lưu dòng chữ ký là giờ server lúc lưu, không phải thời điểm được xác thực độc lập từ thiết bị người nhận. Lưu lỗi trước RPC có thể để lại object upload chưa tham chiếu, theo giới hạn hiện có của upload R2; không có cleanup ảnh mới trong thay đổi này.

## Dữ liệu và triển khai

- Không tạo bảng, bucket, Worker mới hoặc secret mới. Không đổi pipeline lịch sử GPS.
- Migration: `supabase/migrations/20261205133532_return_handoff_proof_sets.sql`, mở rộng stage ảnh hoàn và thêm RPC. Tái sử dụng `order_delivery_proofs` cho `return`, `return_2`…`return_5`, `return_signature`; `order_returns.proof_storage_path` vẫn là ảnh đầu để tương thích.
- R2 Gateway hiện có: thêm cờ `separateReturnPhoto` và `separateReturnSignature`, object riêng không ghi đè, chỉ tài xế đang `returning` được xin upload. Prefix tương ứng `orders/{id}/delivery-proofs/return/photos/` và `orders/{id}/delivery-proofs/return_signature/photos/`.
- Thứ tự rollout: kiểm tra và áp dụng migration đích danh, triển khai Gateway hiện có theo `cloudflare/r2_gateway/README.md`, sau đó cập nhật Driver và Operations Web. Không chạy đẩy toàn bộ migrations chưa triển khai trong workspace dùng chung.
- Migration/Gateway chưa triển khai sẽ khiến client mới giữ ở biểu mẫu với lỗi gửi. Không bỏ qua chữ ký hoặc tự đánh dấu hoàn thành để né lỗi.
- Khách cũ dùng lệnh một ảnh vẫn tương thích. Đơn hoàn cũ chỉ hiện bằng chứng thực sự đã có; không tạo ảnh/chữ ký hồi tố.
- Biến môi trường và secret giữ theo cấu hình hiện có của Supabase/R2. Không có giá trị secret trong tài liệu này.
- Nếu cần khôi phục, quay lại client trước khi rollback server; không xóa stage đã có ảnh mới. RPC cũ được giữ nguyên, có thể duy trì migration bổ sung để bảo toàn bằng chứng.

## Kiểm tra tập trung

- Operations: `flutter test --no-pub test/support_returns_test.dart test/support_orders_screen_test.dart test/support_router_test.dart` trong `apps/operations_web`.
- Mobile: `flutter test --no-pub test/return_confirmation_sheet_test.dart test/return_proof_service_test.dart test/return_navigation_resume_test.dart test/return_completion_guard_test.dart test/driver_return_ui_test.dart` trong `packages/giaohang_mobile`.
- Gateway: `node --test test/media_evidence.test.js` trong `cloudflare/r2_gateway`.
- SQL: `node tool/return_handoff_proofs_test.mjs <absolute-path-to-pglite/dist/index.js>` từ repo root. Dùng `@electric-sql/pglite@0.6.1` cài ngoài workspace; test chạy migration và lệnh settlement thật trong database tách biệt, không ghi database đang dùng.
- Biến `CAPTURE_RETURNS_UI_DIR` trong hai widget test mới xuất ảnh giao diện để đối chiếu. Capture dùng font test; vẫn cần QA camera/GPS/chữ ký và phiên CSKH thật trên thiết bị sau rollout. Không chạy full suite hoặc build phát hành cho thay đổi này.

## Trạng thái triển khai 2026-12-05

- Đã áp dụng migration đích danh vào project `erlpzwfbpjogvaulcxni`; version server và tên file repository khớp `20261205133532_return_handoff_proof_sets`.
- Đã cập nhật nội dung Worker đang chạy qua API `PUT .../workers/scripts/giaohang-r2-gateway/content`, chỉ thêm upload ảnh hoàn/chữ ký vào bundle hiện hành. Version `799523ff-c5b1-4f4b-887c-90bd72d2ed73` nhận 100% lưu lượng; deployment `86febee2-ce20-4d65-876d-33421136385a`.
- Đối chiếu source tải lại khớp bản đã kiểm tra. Bindings, secrets và compatibility date giữ nguyên. Cron GPS vẫn `* * * * *`, với thời điểm sửa lịch giữ nguyên từ 2026-10-08. Bản nguồn trước/sau ở `artifacts/return_rollout/worker_before.mjs` và `worker_after.mjs` (artifact local).
- Kiểm tra bundle triển khai: 6 test media qua, gồm ảnh/chữ ký riêng và chống ghi đè. `/health` trả 200; yêu cầu upload không JWT bị chặn 401.
- `node tool/check_return_rollout.mjs` kiểm tra đọc mạng: Gateway, chặn request chưa đăng nhập, RPC mới có trong Data API và không cho anon gọi, quan hệ lồng của danh sách Đơn hoàn được Data API phân tích thành công. Script chỉ dùng anon key public từ cấu hình app hiện có, không kiểm tra bàn giao có đăng nhập.
- Đã chạy `supabase/tests/return_handoff_proof_sets.sql` trên schema thật trong transaction rollback: tài xế hoàn bằng 5 ảnh/chữ ký; gửi lại không trả tiền hai lần; chặn người gọi sai, quá 5 ảnh, thiếu chữ ký và ảnh ngoài geofence; CSKH đọc đủ 6 dòng bằng chứng, tạo hồ sơ trên đơn đã hoàn, ghi chú nội bộ và kết thúc hồ sơ. Khách không đọc được ghi chú nội bộ. Toàn bộ fixture và giao dịch thử được rollback.
- Quyền RPC mới: public wrapper là `SECURITY INVOKER`; implementation trong `private` có `search_path` cố định, kiểm tra người được phân công và tài khoản. Anon không có EXECUTE. Hash lệnh settlement cũ giữ nguyên trước/sau; không thay quy tắc phí hay hoàn khoản ứng.
- Chưa kiểm tra camera, nét ký và GPS bằng phiên đăng nhập trên thiết bị thật. Chạy lại/hot restart bản Driver và CSKH từ workspace để nhận code giao diện mới; việc triển khai server không tự cập nhật binary hoặc tab Flutter đang dùng bản cũ.
