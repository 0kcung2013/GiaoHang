# Chính sách lưu trữ dữ liệu (Tiered Data Retention) & Tự động dọn dẹp

Tài liệu bàn giao cấu hình lưu trữ phân tầng giữa **Supabase (PostgreSQL)** và **Cloudflare R2** cho hệ thống GiaoHang.

## 1. Tổng quan phân tầng dữ liệu

| Tầng | Dữ liệu / Bảng | Thời hạn giữ | Cơ chế | Trạng thái |
|---|---|---|---|---|
| **Tầng 1 — Xóa sau 14 ngày** | GPS hành trình (`giaohang-gps-private`, prefix `orders/`) | 14 ngày | Cloudflare R2 lifecycle rule `gps14` (`1209600s`) | Đã tự động hóa |
| **Tầng 1 — Xóa sau 14 ngày** | Chat trong đơn (`order_messages`, `order_message_reads`) | 14 ngày sau khi đơn kết thúc | `pg_cron` `cleanup-expired-order-messages` (03:15 UTC) | Đã tự động hóa |
| **Tầng 1 — Xóa sau 14–30 ngày** | Thông báo thường (`notifications` có `system_announcement_id IS NULL`) | 14 ngày (đã đọc) / 30 ngày (chưa đọc) | `pg_cron` `cleanup-expired-notifications` (03:20 UTC) | Đã tự động hóa |
| **Tầng 1 — Xóa sau 14 ngày** | Phiên thanh toán lỗi/hết hạn (`order_payment_sessions` có `status IN ('failed','expired')` và `order_id IS NULL`) | 14 ngày | `pg_cron` `cleanup-stale-payment-sessions` (03:25 UTC) | Đã tự động hóa |
| **Tầng 2 — Tự đóng hồ sơ treo, giữ lịch sử** | Hồ sơ `Giám sát:%` chưa có người tiếp nhận (`support_tickets`) | Tự đóng ngay khi đơn `delivered`/`cancelled` (giữ bản ghi `resolved`) | Trigger `orders_close_terminal_monitoring_tickets` + `pg_cron` `close-terminal-monitoring-tickets` (03:30 UTC) | Đã tự động hóa |
| **Tầng 2 — Media nghiệp vụ & KYC** | Ảnh đơn hàng / bằng chứng / KYC (`giaohang-media-private`) | Không xóa theo rule 14 ngày GPS | Bucket private, chỉ có `Default Multipart Abort Rule` (7 ngày) | Đã tách biệt khỏi GPS |
| **Tầng 3 & 4 — Giữ dài hạn** | `orders`, `order_items`, `order_returns`, sổ cái ví, `risk_reports*`, `reviews`, `users`, `drivers`, `business_audit_events` | Không xóa tự động | Giữ trên PostgreSQL + Supabase backup | Bảo toàn dữ liệu |

## 2. Quy tắc an toàn khi tự đóng hồ sơ Giám sát

Hàm `private.close_terminal_monitoring_tickets(p_order_id uuid)` chỉ chuyển `status` từ `open` sang `resolved` (không xóa bản ghi) khi thỏa **tất cả** điều kiện:

- `subject LIKE 'Giám sát:%'`
- `status = 'open'`, `assigned_to IS NULL`, `risk_report_id IS NULL`
- Đơn hàng đã đạt `delivered` hoặc `cancelled`
- Chưa có tin nhắn từ người thật trong `case_messages` (`sender_role_snapshot <> 'system'`)
- Đơn hàng không có `risk_reports` đang mở (`status NOT IN ('resolved', 'dismissed')`)
- Đơn hàng không có `risk_report_interventions` ở trạng thái `return_required` hoặc `handoff_required`

Hàm ghi rõ `resolved_at = now()` và `resolution` nêu trạng thái đơn, đồng thời dùng biến phiên giao dịch nội bộ `giaohang.auto_close_monitoring_ticket` được kiểm tra chặt trong `private.validate_support_ticket_write()`. Toàn bộ hàm `private.*` đã `REVOKE ALL` khỏi `public`, `anon`, `authenticated`, `service_role`.

### Tự đóng hồ sơ khi hoàn tất đơn có sự cố

Ngoài tác vụ dọn hồ sơ giám sát, hai trigger tự đóng yêu cầu hỗ trợ khi đơn
kết thúc hoặc khi sự cố được giải quyết. Trong lúc đóng yêu cầu của đơn,
`guard_support_ticket_completion` có thể giải quyết sự cố và kích hoạt đóng
một yêu cầu khác. Hai hàm phải lưu và khôi phục giá trị trước của
`giaohang.auto_close_order_ticket` sau mỗi lần cập nhật để bộ kiểm tra quyền
nhận đúng mã hồ sơ. Xóa trắng biến trong hàm lồng cũng làm mất mã của hàm gọi.

- Áp dụng `supabase/migrations/20261216062215_scope_auto_close_ticket_context.sql`
  sau các migration tự đóng hồ sơ ngày 11/12. Không cần biến môi trường,
  dependency hay bản ứng dụng mới. Không cập nhật hồi tố hoặc duyệt truy thu.
- Chạy `supabase/tests/delivery_nested_ticket_closure.sql` bằng vai trò migration.
  Script dùng dữ liệu thử và rollback, kiểm tra quyền sửa hồ sơ, đóng lồng,
  gửi lại cùng ảnh, quyết toán một lần và giữ nguyên đề xuất truy thu chờ duyệt.
- Nếu gặp `42501 Requester can only update activity by replying` khi giao hàng,
  kiểm tra ngữ cảnh lỗi có `auto_close_support_tickets_on_order_finish` và xác
  nhận cả hai hàm đã được cập nhật. Đối chiếu trạng thái, bằng chứng và sổ ví
  trước khi thử lại bằng ứng dụng tài xế. Không tự đánh dấu đã giao bằng SQL.
  Nếu cần khôi phục, lấy riêng định nghĩa hàm từ hai migration
  `20261211100500` và `20261211110500` trong migration mới, bỏ phần xử lý dữ
  liệu cũ. Việc này có thể khiến lỗi đóng lồng xuất hiện lại.

## 3. Migration & triển khai

- Migration: `supabase/migrations/20261127142000_data_retention_and_terminal_monitoring_cleanup.sql`
- Indexes hỗ trợ xóa theo lô (`FOR UPDATE SKIP LOCKED`):
  - `notifications_cleanup_idx` trên `public.notifications (created_at, id) WHERE system_announcement_id IS NULL`
  - `order_payment_sessions_cleanup_idx` trên `public.order_payment_sessions (updated_at, id) WHERE status IN ('failed', 'expired') AND order_id IS NULL`
- Không cần thêm biến môi trường hoặc secrets mới cho các job PostgreSQL.

## 4. Phần chưa tự động hóa (Hướng mở rộng Cold Archive R2)

- **Cold Archive sang Cloudflare R2** (xuất dữ liệu đã đóng > 90–180 ngày như `order_status_logs`, `support_tickets`/`case_messages` đã đóng sang prefix `archives/YYYY-MM/{table}.json.gz` trước khi dọn bảng nóng) **chưa triển khai** — cần phê duyệt riêng trước khi tạo bucket/prefix hoặc Worker/Edge Function xuất dữ liệu.
- **Lọc hiển thị 14 ngày phía người dùng** trên app mobile cho lịch sử thông báo/hỗ trợ: bảng `notifications` đã tự sạch sau 14–30 ngày; lịch sử đơn/hỗ trợ vẫn giữ đủ trên DB để đối soát.

## 5. Kiểm tra & xử lý sự cố

Kiểm tra danh sách cron retention đang bật:

```sql
SELECT jobname, schedule, command, active
FROM cron.job
WHERE jobname IN (
  'cleanup-expired-order-messages',
  'cleanup-expired-notifications',
  'cleanup-stale-payment-sessions',
  'close-terminal-monitoring-tickets'
)
ORDER BY jobname;
```

Kiểm tra lịch sử chạy gần nhất của `pg_cron`:

```sql
SELECT j.jobname, d.status, d.return_message, d.start_time, d.end_time
FROM cron.job_run_details d
JOIN cron.job j ON j.jobid = d.jobid
WHERE j.jobname LIKE 'cleanup-%' OR j.jobname = 'close-terminal-monitoring-tickets'
ORDER BY d.start_time DESC
LIMIT 20;
```

Khôi phục an toàn:
- Nếu cần tạm dừng một job dọn dẹp, gọi `SELECT cron.unschedule('<jobname>');`.
- Các hồ sơ giám sát được đóng tự động vẫn giữ nguyên bản ghi ở trạng thái `resolved` (không bị xóa) nên CSKH/Admin vẫn mở lại được bất cứ lúc nào.
