# CSKH · Công việc

Tab Công việc trong Operations Web dùng bố cục hai vùng từ [mẫu Stitch](https://stitch.withgoogle.com/projects/14210413675234688454?screen=8bdb39aee3a643e7ab9fb1970d88b3f4).
Ô tìm kiếm và bộ chọn nhóm nằm trên hàng đợi. **Cần xử lý** mặc định hiện
hồ sơ chưa có người nhận và hồ sơ của nhân viên đang cần hành động.
Yêu cầu quá hạn hoặc sắp tới hạn phản hồi đứng trước. **Tôi phụ trách**
hiện cả việc đang chờ. Hồ sơ có tiêu đề cố định, hội thoại và ô trả lời.
**Xem đơn** mở thông tin liên quan ngay tại chỗ. Menu **⋯** chứa thao tác
phụ, gồm đặt chờ và kết thúc. Màn hẹp mở hồ sơ toàn chiều rộng.

**Nhận và gửi** nhận hồ sơ đang mở rồi gửi một phản hồi công khai
cho người yêu cầu. Hai lệnh dùng hợp đồng hiện có. Nếu nhận thành công
nhưng gửi lỗi, nhân viên giữ quyền phụ trách và bản nháp để bấm **Gửi** lại.
Nếu người khác nhận trước, ứng dụng tải lại quyền phụ trách và khóa ô gửi.
**Nhận xử lý** phục vụ trường hợp cần xác minh trước khi trả lời.
Ghi chú nội bộ dùng chế độ riêng khi đã nhận hồ sơ.

## Cấu hình và kiểm tra

Dùng cấu hình Operations Web hiện có, cùng các lệnh nhận hồ sơ và gửi tin
của Supabase đang triển khai. Bản này chỉ yêu cầu cập nhật ứng dụng web.

```powershell
cd apps/operations_web
flutter analyze --no-pub lib/features/support test/support_workflow_test.dart
flutter test --no-pub test/support_workflow_test.dart test/support_home_screen_test.dart test/support_guidance_test.dart test/support_workspace_presentation_test.dart test/support_case_conversation_test.dart
```

Nếu hàng đợi mất đồng bộ, bấm **Thử lại** tại thông báo đồng bộ.
Nếu đã nhận hồ sơ nhưng ô gửi còn khóa, bấm **Tải lại hồ sơ** để cập nhật
người phụ trách. Có thể khôi phục phiên bản Operations Web trước nếu cần.
