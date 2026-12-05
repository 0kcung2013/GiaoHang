# Trang Đánh giá xấu — mô hình 3D (CSKH)

## Nghiệp vụ & giao diện
- Trang `/support-reviews` (role `support`) mở mặc định ở chế độ **Mô hình 3D** với phong cách **dark navy + neon cyan HUD Command Center** đồng bộ với tab **Giám sát** (`#050D1F`, viền góc HUD cyan, 4 thẻ KPI `Tổng 1–3★` / `Cần xử lý` / `Chưa nhận` / `Kháng cáo`, sàn lưới 3D phát sáng và khung xử lý hồ sơ bên phải cũng theo bảng màu `ReviewOpsPalette.commandHud`); nút **Danh sách** đưa về hàng đợi sáng cũ mà không đổi luồng xử lý.
- **Tổng quan**: sàn radar đồng tâm 3D có tia quét + Lõi 1–3★ ở tâm nối năng lượng ra 3 **Trạm Tinh Thể Pha Lê Nổi** (`1★` trái, `2★` giữa, `3★` phải). Mỗi trạm gồm bệ lục giác 3D, vòng năng lượng chia cung màu theo tỷ lệ Chưa nhận (đỏ) / Đang xử lý (cam) / Đã kết luận (xanh) và tinh thể 12 mặt nổi (dạng wireframe hologram mảnh khi 0 hồ sơ, khối phát sáng khi có hồ sơ).
- **Chi tiết**: bấm một trạm tinh thể sao → mở các **Đảo Lục Giác Lý Do** với từng hồ sơ là một **Viên Pha Lê 3D** lơ lửng trên tia laser (nổi cao hơn = chờ lâu hơn; màu = trạng thái; tím = kháng cáo). Chip phạm vi (Cần xử lý / Của tôi / Chưa nhận / Đã kết luận / Kháng cáo) lọc phía máy chủ.
- **Xử lý**: bấm viên pha lê hồ sơ → khóa khung ngắm cyan quanh viên pha lê và mở `SupportReviewCaseScreen` bên phải theo bảng màu `ReviewOpsPalette.commandHud` (nhận xử lý, kết luận, chuyển phụ trách, trao đổi, ghi chú…). Sau khi lưu, mô hình tải lại số liệu.
- Thao tác: kéo ngang để xoay, cuộn chuột để phóng/thu, nút Xoay/Zoom/Đặt lại góc nhìn ở góc phải.

## Dữ liệu và cấu hình
- Không có migration, bảng hay RPC mới. Dùng RPC hiện có `list_support_review_cases` với `p_rating` = 1, 2, 3 (số liệu lấy từ trường `scopes`), và `p_scope`/`p_rating` khi xem chi tiết.
- Mỗi lần xem chi tiết hiển thị tối đa 25 hồ sơ mới nhất theo bộ lọc của RPC (giới hạn trang của RPC); tổng số vẫn hiển thị đúng trên chip.
- Đoạn "Đang xử lý" = `active − new`; bấm đoạn này mở phạm vi "Cần xử lý" (bao gồm cả hồ sơ chưa nhận).

## Mã nguồn
`apps/operations_web/lib/features/support_reviews/twin/` — `review_twin_data.dart` (số liệu), `review_twin_models.dart` (dựng khối 3D), `review_twin_scene.dart` (phép chiếu/hit-test), `review_twin_painter.dart`, `review_twin_view.dart`, `review_view_switch.dart`.

## Kiểm tra
`flutter test test/support_review_twin_test.dart test/support_review_queue_test.dart` (queue test dùng `initialTwin: false`).

## Giới hạn
Chưa kiểm tra render trực tiếp trên trình duyệt; 3D dạng đẳng cự vẽ bằng Canvas (không dùng WebGL). Admin (`/admin-review`) vẫn dùng danh sách.
