# CSKH · Công việc

Tab Công việc trong Operations Web dùng bố cục hai vùng từ [mẫu Stitch](https://stitch.withgoogle.com/projects/14210413675234688454?screen=8bdb39aee3a643e7ab9fb1970d88b3f4).
Ô tìm kiếm và bộ chọn nhóm nằm trên hàng đợi. **Cần xử lý** mặc định hiện
hồ sơ chưa có người nhận và hồ sơ của nhân viên đang cần hành động.
Nút **Lọc thêm** chứa các bộ lọc chi tiết và số hồ sơ trong từng nhóm.
**Toàn cảnh** nằm trong thanh hàng đợi và có đường trở lại hồ sơ đang xem.
Yêu cầu quá hạn hoặc sắp tới hạn phản hồi đứng trước. **Tôi phụ trách**
hiện cả việc đang chờ. **Nhận hồ sơ tiếp theo** nhận yêu cầu đầu hàng đợi
chưa có người phụ trách và mở ngay hội thoại.
**Dùng mẫu trả lời** tập hợp mẫu theo hồ sơ và các mẫu thường dùng.
Trên màn hình rộng, hội thoại và **Tra cứu và đối soát** chia đều vùng hồ sơ.
Các mục trong khung mở màn chi tiết của đúng đơn. **Thông tin đơn** mở địa chỉ,
liên hệ và cuộc trao đổi từng bên. **Giám sát hành trình** mở bản đồ, thanh tua
mẫu GPS và nhật ký trạng thái. Chọn một mốc để xem mẫu GPS gần thời điểm đó.
Nếu lịch sử GPS rỗng, gặp lỗi hoặc thiếu đoạn, màn hình báo tình trạng dữ liệu
và vẫn hiện điểm lấy/giao cùng các mốc đã có. Lịch sử GPS dùng R2 theo thời hạn
hiện có. **Thanh toán và khoản thu** hiển thị khoản thu và giao dịch thanh toán,
hoàn tiền gắn với đơn. Bấm giao dịch để mở hồ sơ giao dịch. **Thời gian và dịch vụ**
hiển thị ETA, hạn giao, giờ hẹn và nhật ký. **Hàng hóa đã khai báo** mở ảnh và bằng
chứng lấy, giao, hoàn đã ghi nhận. **Thông tin hồ sơ** mở sự cố liên quan nếu có.
Đóng màn chi tiết để trở lại khung tra cứu và bản nháp chat.
Hồ sơ thanh toán đưa mục đối soát lên trước hành trình. Nếu còn việc cản trở
kết thúc hồ sơ, ô **Việc cần làm** hiển thị ngay đầu khung.
Nhập mã đơn đầy đủ trong ô **Tra cứu đơn**, kể cả khi hồ sơ chưa gắn đơn.
Kết quả hiển thị ngay bên cạnh chat. Nút **Xóa kết quả tra cứu** quay về thông tin
đơn của hồ sơ. Tra cứu chỉ đọc, dùng quyền xem đơn của nhân viên và RPC liên hệ
hiện có. Tính năng dùng cấu hình Supabase hiện tại và không cần chạy migration.
Ở màn hình hẹp, nút **Tra cứu và đối soát** mở phần dữ liệu của hồ sơ.
Khi đóng khung để quay lại chat, kết quả được giữ đến khi rời hồ sơ.
Thanh hồ sơ hiển thị
**Nhận xử lý** hoặc **Kết thúc hồ sơ** theo trạng thái và
quyền phụ trách. Sau khi CSKH trả lời và đang chờ người gửi cung cấp thêm
thông tin, chọn **Chờ người gửi phản hồi** ngay trên thanh hồ sơ. Dùng
**Tiếp tục xử lý** để quay lại xử lý chủ động. Khi việc liên quan còn mở,
**Xem việc còn vướng** mở đúng mục điều kiện kết thúc. Menu **⋯** chứa
thao tác bổ sung như chuyển báo cáo sự cố, tiếp quản và tải lại. Màn hẹp
mở hồ sơ toàn chiều rộng và đặt nút xử lý dưới tiêu đề.

**Nhận và gửi** nhận hồ sơ đang mở rồi gửi một phản hồi công khai
cho người yêu cầu. Hai lệnh dùng hợp đồng hiện có. Nếu nhận thành công
nhưng gửi lỗi, nhân viên giữ quyền phụ trách và bản nháp để bấm **Gửi** lại.
Nếu người khác nhận trước, ứng dụng tải lại quyền phụ trách và khóa ô gửi.
**Nhận xử lý** phục vụ trường hợp cần xác minh trước khi trả lời.
Ghi chú nội bộ dùng chế độ riêng khi đã nhận hồ sơ.

Sau khi CSKH xác nhận kết thúc, CSKH và người gửi vẫn xem được các tin nhắn
công khai của hội thoại. Nội dung nhập ở **Kết quả xử lý** được lưu trong hồ sơ,
đăng vào hội thoại và gửi thông báo cho người yêu cầu. Ghi chú nội bộ chỉ hiển
thị cho nhân viên có quyền. Customer xem lại ở **Tài khoản → Yêu cầu hỗ trợ →
Đã kết thúc**. Customer và Driver có thể mở hội thoại theo đơn từ mục **Hỗ trợ**
hoặc mở hồ sơ qua thông báo kết thúc khi thông báo còn hiển thị.
Nếu cần tiếp tục được hỗ trợ, người dùng gửi yêu cầu mới. Trạng thái
**Đang chờ** vẫn quay về **Đang xử lý** khi người gửi phản hồi.

Trong Operations Web, vào **Công việc → Hồ sơ mẫu** để mở yêu cầu hỏi
giờ giao của đơn `GH-MAU-001`. Nhập mã này để thử ô tra cứu bằng dữ liệu mẫu.
Có thể thử nhận, phản hồi, đặt chờ và ghi
kết luận trên dữ liệu giả lập trong bộ nhớ. Đóng và mở lại để đặt lại hồ sơ.
Trên localhost, hàng đợi mặc định có dòng `GH-MAU-001` gắn nhãn **Mẫu**
để mở trực tiếp. Khi tìm kiếm hoặc lọc, dùng nút **Hồ sơ mẫu**.

## Vị trí chờ trên Customer và Driver

Sau tin nhắn đầu tiên, yêu cầu mới chưa gán người phụ trách có vị trí trong
hàng đợi tiếp nhận. RPC `support_ticket_queue_position` chỉ trả vị trí của
hồ sơ người gọi sở hữu. Hệ thống xét nhóm quá hạn hoặc còn tối đa 5 phút
phản hồi đầu, sau đó xét mức ưu tiên, thời điểm tạo và mã hồ sơ khi trùng mốc.
RPC `accept_next_support_ticket` dùng cùng thứ tự, khóa hồ sơ khi nhận và
tái sử dụng lệnh tiếp nhận hiện có. Hồ sơ đang xử lý, đang chờ bổ sung và
thông báo giám sát tự động nằm ngoài hàng đợi tiếp nhận mới.

App làm mới vị trí mỗi 10 giây khi đang mở hội thoại và app ở tiền cảnh.
Vị trí từ thứ 2 hiển thị **Bạn ở hàng đợi thứ n**. Khi đứng đầu hoặc chưa có
vị trí, app hiện **Đang kết nối với CSKH**. Sau khi tiếp nhận, Realtime cập
nhật người phụ trách và app kết thúc lần làm mới vị trí định kỳ.

## Cấu hình và kiểm tra

Áp dụng các migration `support_live_intake_queue` và
`support_conversation_terminal_status` trước khi phát hành Customer,
Driver và Operations Web. Các migration dùng `support_tickets`, `case_messages`
và cấu hình Supabase hiện có. Chạy `supabase/tests/support_live_intake_queue.sql`
để kiểm tra thứ tự, phân quyền và việc nhận hồ sơ. Chạy
`supabase/tests/support_workflow_regression.sql` để kiểm tra kết thúc hội thoại
và quyền đọc lịch sử. Dữ liệu thử được rollback.

```powershell
cd apps/operations_web
flutter analyze --no-pub lib/features/support test/support_workflow_test.dart
flutter test --no-pub test/support_workflow_test.dart test/support_home_screen_test.dart test/support_guidance_test.dart test/support_workspace_presentation_test.dart test/support_case_conversation_test.dart
```

Tại `packages/giaohang_mobile`, chạy `flutter test --no-pub test/support_chat_queue_status_test.dart`
để kiểm tra đổi vị trí chờ và chuyển vào trao đổi trên hai vai trò.

Nếu hàng đợi mất đồng bộ, bấm **Thử lại** tại thông báo đồng bộ.
Nếu đã nhận hồ sơ nhưng ô gửi còn khóa, bấm **Tải lại hồ sơ** để cập nhật
người phụ trách. Có thể khôi phục phiên bản Operations Web trước nếu cần.
