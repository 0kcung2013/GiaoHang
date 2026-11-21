# Chủ doanh nghiệp, nhân viên và ví chính

Trạng thái: người dùng đã duyệt phương án backend và cho phép tạo bảng Supabase
mới khi thật sự cần. Đã triển khai backend và giao diện bản đơn giản ngày 2026-11-15.
Chi tiết phần đã làm, giới hạn và vận hành: [bàn giao](../handoff/business_workspace.md).
Phạm vi nghiệp vụ đã được người dùng đồng ý trong hội thoại: chủ xem/quản lý
đơn, thành viên, bảng kê và chứng từ; nhân viên tạo đơn theo luồng hiện tại,
chọn cách thanh toán; các khoản ví của đơn doanh nghiệp thuộc ví doanh nghiệp.
Không thêm bước chủ duyệt đơn, hạn mức chi, chi nhánh hoặc công nợ.

## Hiện trạng đã đối chiếu

- Hồ sơ doanh nghiệp nằm trên `users`; thông tin phân loại được khóa sau lần lưu
  đầu. Không đổi trigger này để cho phép nhân viên sửa hồ sơ chủ.
- `orders.customer_id` đang gắn người đặt hàng với chủ thể thanh toán.
- `customer_wallet_transactions` là sổ ví hiện có, có `customer_id`, `order_id`,
  `idempotency_key`, `available_delta`, `metadata`. Không cần sổ ví thứ hai.
- Thanh toán ví hiện kiểm tra PIN của người đăng nhập; không thể chỉ truyền ID
  chủ từ Flutter để trừ ví chủ. Xem `docs/handoff/customer_wallet_payment_pin.md`.
- Báo cáo dùng `get_customer_business_report`; dữ liệu hiện theo customer_id.
- Bảng kê PDF/Excel hiện có không phải hóa đơn điện tử. Không dựng hóa đơn giả.

## Phương án dữ liệu tối thiểu đã duyệt

1. Thêm quan hệ thành viên/lời mời `business_memberships`: chủ, thành viên,
   email mời đã chuẩn hóa, trạng thái pending/active/revoked/declined, người
   thao tác và các thời điểm server. Một nhân viên có tối đa một doanh nghiệp
   hoạt động trong bản đầu. Chỉ chấp nhận bằng tài khoản có email đã xác thực
   khớp lời mời; không công khai tìm kiếm danh bạ email.
   Cần quan hệ mới vì `users` không biểu diễn được vòng đời mời/chấp nhận/thu hồi
   và lịch sử tái gia nhập. Không dùng JSON hồ sơ hoặc ticket làm quyền tài chính.
2. Bổ sung snapshot chủ doanh nghiệp và người tạo vào đơn (dự kiến
   `business_owner_id`, `created_by_user_id`); tên/email người tạo tại thời điểm
   thao tác được lưu cùng dữ liệu audit. Khóa thay đổi chủ thể sau tạo đơn.
   Chốt ngữ nghĩa `customer_id` và kiểm tra mọi policy/RPC liên quan trước viết
   migration: không đổi ngầm để các luồng thanh toán, chat, ảnh và hỗ trợ lệch nhau.
3. Tái sử dụng sổ ví chủ, bổ sung metadata được server tạo: actor, doanh nghiệp,
   request_id, lựa chọn thanh toán, số dư trước/sau, giao dịch gốc và nguyên nhân.
   Báo cáo doanh nghiệp lọc đơn doanh nghiệp, không trộn lịch sử cá nhân cũ của chủ.
4. Audit không sửa/xóa: tái sử dụng nhật ký đơn cho sự kiện gắn đơn. Đề xuất
   `business_audit_events` cho sự kiện thành viên và thao tác thanh toán thất bại
   không tạo được đơn. Cần vòng đời/quyền độc lập: không ghi giao dịch tài chính
   giả chỉ để chứa lỗi và không gán sự kiện thành viên vào một đơn bất kỳ.
5. RLS và RPC xác thực quyền trực tiếp từ quan hệ hiện tại; không tin owner_id,
   actor_id, giá, số dư hoặc vai trò do client gửi. Nhân viên không đọc toàn bộ
   sổ ví, không nạp/rút/chuyển/điều chỉnh ví chủ.

## Luồng tiền và quyền

- Nhãn trên đơn nhân viên: `Ví doanh nghiệp · <tên doanh nghiệp>`.
- Hàng đã thanh toán nghĩa là COD bằng 0, không phải trừ tiền hàng vào ví.
- Phí người gửi trả bằng ví: server xác nhận thành viên còn hoạt động, kiểm tra
  báo giá và số dư, tạo đơn và bút toán trong cùng giao dịch.
- Dùng PIN riêng của người thao tác khi xác nhận, không chia sẻ PIN chủ. PIN là
  xác thực người dùng; quyền sử dụng ví lấy từ tư cách thành viên. Cần endpoint
  riêng cho chi hộ để luồng PIN ví cá nhân không bị mở rộng quyền ngoài ý muốn.
- Phí người nhận trả không đồng thời trừ phí tương ứng vào ví chủ.
- Khoản COD/hoàn phí/bồi hoàn của đơn doanh nghiệp về ví chủ theo snapshot đơn,
  kể cả sau khi nhân viên bị thu hồi quyền. Đối chiếu tất cả nhánh hủy/hoàn/rủi ro.
- Giữ phương thức VNPAY hiện tại nếu được chọn; phải lưu người khởi tạo và chủ
  thể đơn, không đồng thời thu ví. Không thay provider hoặc tạo nguồn nạp mới.
- Khóa đồng thời theo ví chủ, không theo nhân viên. Retry cùng khóa và payload
  trả cùng biên nhận; payload khác bị từ chối. Quy định thứ tự lock thống nhất
  với hủy/hoàn để tránh deadlock. Quyền thu hồi cạnh tranh với tạo đơn phải được
  tuần tự hóa: hoặc đơn đã commit hợp lệ, hoặc yêu cầu bị từ chối không mất tiền.
- Sau thu hồi, nhân viên không tạo đơn mới bằng ví doanh nghiệp. Người đặt vẫn
  theo dõi/xử lý đơn mình đã tạo theo luồng cũ; chủ giữ quyền tra cứu đối chứng.
- Chủ không được xem đơn cá nhân cũ của nhân viên; không chuyển lịch sử hàng loạt.

## Giao diện

- Chủ: Tổng quan, Đơn hàng, Bảng kê & chứng từ, Nhân viên.
- Mời bằng email trong app, nhận/chấp nhận lời mời trong app; không cần dịch vụ
  gửi email mới. Không tự gửi thư ra ngoài trong quá trình triển khai.
- Nhân viên vẫn dùng luồng tạo đơn; hiển thị rõ ngữ cảnh doanh nghiệp trước khi
  xác nhận. Không có đơn nháp chờ chủ duyệt.
- Ví thiếu tiền: lỗi ngay phần thanh toán, hướng dẫn liên hệ chủ, không fallback
  sang ví cá nhân. Không hiển thị toàn bộ số dư/lịch sử cho nhân viên.
- Chủ xem lịch sử lọc ngày/người tạo; chi tiết có mã đơn, số tiền, số dư
  trước/sau, loại giao dịch, giờ server, người thao tác, tham chiếu và diễn biến.
- Giữ bút toán gốc, hoàn/điều chỉnh bằng bút toán mới; không suy ra dòng lịch sử
  bất biến từ metadata trạng thái bị cập nhật. Dữ liệu cũ thiếu snapshot ghi
  `Chưa có dữ liệu`, không tự tính lại thành số dư lịch sử chắc chắn.
- Báo sai lệch mở ticket hiện có kèm tham chiếu giao dịch; CSKH tiếp nhận và
  Admin xem/duyệt theo quyền hiện hành. Không tự thêm quyền sửa tiền cho CSKH.
- Chứng từ: bảng kê, giao dịch và bằng chứng hiện có. Hóa đơn chỉ hiện khi có
  nguồn phát hành thật; tích hợp nhà cung cấp hóa đơn nằm ngoài phạm vi.
- Phản hồi tại chỗ, không snackbar thành công dư; dùng token thiết kế hiện có.

## Thứ tự triển khai

1. Migration tương thích dữ liệu cũ, RLS, lời mời/thành viên và audit.
2. RPC đơn doanh nghiệp và thanh toán, hoàn/COD/đối soát cùng ví chủ; kiểm tra
   PIN cá nhân, idempotency, quyền thu hồi và các đường thanh toán cũ.
3. Domain/repository/provider dùng chung, màn chủ và lời mời nhân viên.
4. Nối tạo đơn, lịch sử đối chứng, báo cáo và tra cứu Operations.
5. Kiểm tra tập trung, hướng dẫn setup/deploy/khôi phục và nghiệm thu.

## Tiêu chí nghiệm thu

- Người ngoài không đọc đơn/ví; nhân viên A không xem sổ ví hay đơn riêng B.
- Email sai/chưa xác thực không nhận lời mời; thu hồi không xóa lịch sử.
- Hai nhân viên thanh toán đồng thời không làm âm số dư; nhấn lặp/mất phản hồi
  tạo một đơn và một lần thu; client cũ không vượt quyền chi hộ.
- Thiếu tiền, PIN sai, báo giá đổi và tạo đơn lỗi không thu tiền; lỗi đọc lại
  biên nhận không bị coi là chắc chắn chưa thanh toán.
- Hủy trước/sau nhận hàng, hoàn hàng, sự cố và retry hoàn không hoàn trùng;
  tiền về đúng chủ ví gốc và được đối chứng.
- Tổng sổ khớp số dư và báo cáo; không cộng hai chỉ tiêu COD thành thu nhập.
- Đơn cá nhân, thanh toán cá nhân, driver và hỗ trợ hiện tại vẫn hoạt động.
- Widget test viewport 320/390dp và web, chữ lớn, loading/lỗi/rỗng; kiểm tra
  render thực khi có môi trường. Không dùng tài khoản/tiền thật để thử thu phí.

## Deploy và khôi phục

Đã áp dụng ba migration ngày 2026-11-15 và ghi migration history trong cùng
transaction; kiểm tra định nghĩa RPC gốc trước áp dụng. Không đổi secrets, R2,
Edge Functions hay cấu hình runtime. Giao diện Flutter đã sửa trong workspace,
chưa build/phát hành ứng dụng. Hướng dẫn kiểm tra và giới hạn ở tài liệu bàn giao.
Chỉ mở chức năng sau kiểm tra quyền và tiền. Khi cần dừng rollout, khóa thao tác
tạo mới cho doanh nghiệp nhưng vẫn cho hoàn tất/hoàn phí và tra cứu đơn đã có;
không drop dữ liệu quan hệ/audit hoặc đảo bút toán đã phát sinh.
