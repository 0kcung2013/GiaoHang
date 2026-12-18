# CSKH: xử lý "Mất GPS khi đang giữ hàng" theo bước

Ngày duyệt: 2026-12-18 (bản mẫu `docs/design/previews/support_case_cockpit.html`,
phương án "A kết hợp B").

## Nghiệp vụ

Khi tài xế đã nhận hàng mà mất GPS hợp lệ 10 phút, backend tạo hồ sơ giám sát
`Giám sát: mất GPS khi đang giữ hàng` cho kênh Tài xế và kênh Khách (luồng sẵn có,
không đổi). Hồ sơ trong tab **Giám sát → Cần xử lý** giờ có thêm hai thẻ ở cột
tra cứu:

1. **Các bước xử lý theo thời gian**, tính từ lúc hệ thống tạo hồ sơ:

   | Mốc | Việc | Xong khi |
   |---|---|---|
   | Phút 0 | Hệ thống phát hiện | Luôn xong |
   | Phút 10 | Gọi tài xế xác minh | Kênh Tài xế có phản hồi đầu tiên, hoặc CSKH/Admin để lại tin nhắn hay ghi chú (vd. ghi chú cuộc gọi) |
   | Phút 30 | Báo khách và Admin | Kênh Khách có phản hồi đầu tiên **và** kênh Tài xế có ghi chú `[Đã báo Admin]` |
   | Phút 60 | Gợi ý lập truy thu | Có kết luận "Hàng an toàn" hoặc "Nghi chiếm giữ" |

   Bước đang chờ hiện vàng, quá hạn hiện đỏ. Kết luận "Hàng an toàn" dừng các bước còn lại.
2. **Kết luận xác minh**: Hàng an toàn / Chưa liên lạc được / Nghi chiếm giữ, kèm
   căn cứ. Chọn "Nghi chiếm giữ" thì hiện lối vào **truy thu** (`GoodsRecoveryEntry`,
   luồng `driver_goods_recovery.md`).

Quy tắc đóng hồ sơ: **kênh Tài xế** của vụ này chỉ kết thúc được khi kết luận mới
nhất là "Hàng an toàn" hoặc "Nghi chiếm giữ". Kênh Khách đóng như trước.

## Lưu dữ liệu

- Không có bảng, cột, RLS hay Edge Function mới. Có một migration cho hàm nhắc và cron (xem bên dưới).
- Kết luận và việc "đã báo Admin" được lưu thành ghi chú nội bộ (`case_messages`,
  `visibility = internal`) trên kênh Tài xế qua RPC `post_support_ticket_message`
  sẵn có. Tiền tố cố định trong `custody_strings.dart`:
  - `[Kết luận xác minh] <Hàng an toàn|Chưa liên lạc được|Nghi chiếm giữ> — <căn cứ>`
  - `[Đã báo Admin] ...`

  Đổi tiền tố sẽ làm giao diện không đọc được ghi chú cũ.
- Mốc thời gian lấy từ `created_at` của ticket (giờ server). Trạng thái từng bước
  được tính trên giao diện mỗi 30 giây.

## Nhắc tự động phía server

Migration `supabase/migrations/20261218060439_custody_gps_escalation_reminders.sql`
tạo `private.remind_custody_escalation(p_now)` và cron `remind-custody-escalation`
chạy mỗi phút. Hàm chỉ xét kênh Tài xế đang mở của vụ mất GPS khi giữ hàng:

- **Phút 30:** nếu chưa đủ cả "kênh Khách có phản hồi" và ghi chú `[Đã báo Admin]` thì nhắc.
- **Phút 60:** nếu chưa có kết luận, hoặc kết luận mới nhất là "Chưa liên lạc được", thì nhắc.
- Đã có kết luận "Hàng an toàn" hoặc hồ sơ đã đóng thì không nhắc.

Mỗi mốc nhắc một lần. Dấu đánh là tin hệ thống nội bộ `[Nhắc phút 30]` hoặc
`[Nhắc phút 60]` trên kênh Tài xế, và thanh các bước hiện "Hệ thống đã nhắc ... lúc HH:mm".
Thông báo `support_ticket_sla_overdue` (gắn `support_ticket_id`) gửi cho CSKH phụ trách,
hoặc toàn bộ CSKH nếu chưa ai nhận, và cho toàn bộ Admin.

Hàm không thu hồi tài xế, không đổi trạng thái hồ sơ hay đơn hàng. Hàm không áp dụng
hồi tố: chỉ xét hồ sơ tạo từ `2026-12-18 06:00 UTC` trở đi.

Tắt hoặc bật lại cron:

```sql
select cron.unschedule('remind-custody-escalation');
select cron.schedule('remind-custody-escalation', '* * * * *', 'select private.remind_custody_escalation();');
```

## Giới hạn hiện tại

- Nút "Ghi đã báo Admin" chỉ ghi lại việc CSKH đã báo Admin qua kênh nội bộ của đội.
  Thông báo đẩy cho Admin chỉ đến từ cron ở phút 30 và 60.
- Phải nhận xử lý kênh Tài xế thì mới ghi được ghi chú hoặc kết luận (theo quyền của
  RPC hiện có).

## Mã nguồn

- `apps/operations_web/lib/features/support_monitoring/models/custody_escalation.dart`: tính các bước và đọc/ghi kết luận.
- `.../widgets/custody_case_cockpit.dart`: theo dõi ghi chú kênh Tài xế, nút thao tác.
- `.../widgets/custody_escalation_card.dart`, `.../widgets/custody_verdict_card.dart`: giao diện.
- `.../constants/custody_strings.dart`: chuỗi và tiền tố ghi chú.
- `support/dialogs/support_ticket_detail_dialog.dart` (`_custodyVerdictMissing`): chặn đóng hồ sơ khi chưa có kết luận.
- Hồ sơ đã đóng hiện băng tóm tắt màu trung tính; nhãn sự cố đã đóng (vd. "Mất GPS") không còn màu xanh lá.

## Kiểm tra

```powershell
cd apps/operations_web; flutter test test/support_custody_escalation_test.dart test/support_monitoring_hud_test.dart test/support_monitoring_workflow_test.dart
```

SQL (rollback dữ liệu thử): `supabase/tests/custody_gps_escalation_reminders.sql`.

Lưu ý: test `2-tab Style A ... fits 1440/1024/390` trong `support_monitoring_hud_test.dart`
đang lỗi ngay trên commit `f1d51e5`, do cột chat tràn 8.8px ở khổ 390×844. Lỗi này có
từ trước, không do thay đổi này gây ra.
