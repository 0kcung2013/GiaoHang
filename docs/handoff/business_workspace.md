# Doanh nghiệp và ví chính

Trạng thái ngày 2026-11-15: đã áp dụng các migration doanh nghiệp và onboarding nhân viên lên Supabase được liên kết,
ghi history cùng transaction, kiểm tra RLS hai bảng và chạy lại SQL doanh nghiệp
sau deploy. Flutter đã triển khai trong mã nguồn, chưa build/phát hành.

## Nghiệp vụ

- Tài khoản có `users.customer_type=business` là chủ. Vào **Tài khoản → Doanh nghiệp** để mời nhân viên bằng email.
- Đăng ký mới có ba lựa chọn: **Cá nhân · Chủ doanh nghiệp · Nhân viên doanh nghiệp**. Chọn nhân viên lưu `users.business_employee_mode=true` qua RPC `choose_business_employee`; không dùng giá trị này để cấp quyền thành viên.
- Nhân viên mới chỉ vào `/employee-invitations` và Hỗ trợ. Chưa có lời mời thì thấy email nhận lời mời, tải lại, chọn lại loại tài khoản và đăng xuất. Không mở đặt đơn/đơn hàng/tab tài khoản qua deep link khi đang chờ.
- Chấp nhận thành công mới hoàn tất phân loại nền tảng `individual` và mở ứng dụng; quyền chi hộ/mức phí lấy từ membership doanh nghiệp. Từ chối hoặc lỗi mạng giữ màn chờ. Không cần nhập hồ sơ kinh doanh cho nhân viên.
- Chọn lại chỉ dành cho hồ sơ chưa hoàn tất, chưa từng nhận membership; tài khoản đã có đơn/phiên thanh toán không chuyển sang chế độ nhân viên mới bằng RPC này. Không đổi hàng loạt tài khoản cá nhân/nhân viên cũ.
- Sau thu hồi membership, tài khoản đã chọn chế độ nhân viên quay lại màn chờ khi điều hướng; backend chặn tạo đơn ngay. Đơn đang giao và ví vẫn xử lý theo snapshot cũ. Màn đang mở không bị cưỡng chế đóng theo Realtime.
- Sau đăng ký hồ sơ doanh nghiệp, chuyển về tab Tài khoản. Nếu onboarding đọc được hồ sơ đã hoàn tất, tự thoát màn chọn loại khách hàng; không giữ người dùng ở trang hồ sơ khóa. Trang hồ sơ kinh doanh cũng có nút **Quản lý doanh nghiệp**. Làm mới workspace sau khi lưu phân loại.
- Nhân viên phải đăng nhập bằng email đã xác thực và chấp nhận trong cùng mục. Lời mời nằm trong app; không gửi email tự động.
- Một nhân viên chỉ thuộc một doanh nghiệp đang hoạt động. Không có duyệt từng đơn, hạn mức chi hoặc chi nhánh.
- Chủ xem đơn, dòng tiền, bảng kê, lịch sử đối chứng và thu hồi nhân viên. Màn chi tiết đơn của chủ chỉ đọc; thao tác giao nhận/hủy đơn vẫn theo luồng người đặt và CSKH hiện hành.
- Trang chủ của chủ đưa **Hoạt động nhân viên** lên đầu, hiển thị tối đa ba nhân viên đang hoạt động. Không hiển thị khối tên doanh nghiệp hoặc avatar chữ cái không có thao tác. **Đơn tạo hôm nay** chỉ hiện số lượng, bấm mở danh sách đầy đủ của ngày Việt Nam (50 dòng/trang, bấm Xem thêm). Chạm nhân viên mở đơn lọc theo người tạo. Mở **Quản lý nhân viên** để xem toàn bộ thành viên, mời, thu hồi hoặc mở đơn theo từng người. **Dòng tiền** mở giao dịch trong ngày và cho đổi khoảng thời gian. **Đơn doanh nghiệp** mở từ đầu tháng đến hôm nay, giữ lựa chọn kỳ/người tạo. Nút **Tạo đơn** vẫn dùng được khi chủ cần tạo thay.
- Nhân viên tạo đơn như trước. Đơn mới dùng mức phí doanh nghiệp; trả trước bằng ví cần **PIN của nhân viên** nhưng ghi nợ **ví chủ doanh nghiệp**. Nhân viên không có quyền xem số dư/sổ ví chủ hoặc nạp/rút/điều chỉnh ví chủ.
- “Tiền hàng đã thanh toán” có nghĩa COD bằng 0; phí giao vẫn được thu riêng. COD là tiền thu hộ, không gọi là lợi nhuận doanh nghiệp.
- Thu hồi chặn đơn mới trong ngữ cảnh doanh nghiệp cũ. Người tạo vẫn đọc/xử lý đơn mình đã tạo theo quyền hiện hành, kể cả đơn đang giao; không được đọc đơn nhân viên khác. Chủ giữ lịch sử để đối chứng.
- Không đưa đơn cá nhân cũ của nhân viên vào doanh nghiệp. Bảng kê hiện có vẫn giữ dữ liệu lịch sử của chính chủ như trước rollout.

## Lưu trữ và quyền

Tái sử dụng `users`, `orders`, `order_payment_sessions`, `customer_wallet_transactions`, RPC báo cáo và ticket CSKH. Không có sổ ví thứ hai.

Hai bảng mới cần thiết vì có vòng đời và quyền độc lập:

- `business_memberships`: lời mời/chấp nhận/thu hồi; unique một thành viên hoạt động, email chuẩn hóa.
- `business_audit_events`: sự kiện không cho client sửa/xóa, tồn tại sau thu hồi; tham chiếu người thao tác, đơn và giao dịch. Đây là nhật ký, không phải nguồn tính số dư.

Cả hai bật RLS, không cho truy cập bảng trực tiếp; RPC kiểm tra người đăng nhập và trạng thái tài khoản. `get_business_activity` chỉ dành cho chủ hoặc Support/Admin; tối đa 50 dòng/trang, khoảng ngày tối đa 366 ngày, lọc người tạo/người thao tác.

Trang chủ doanh nghiệp dùng `get_business_workspace` và phép HEAD count chính xác
trên `orders`, lọc `business_owner_id` và cận ngày UTC được chuyển từ ngày Việt Nam.
RLS `orders_business_owner_select` hiện có tiếp tục giới hạn chủ đọc đơn doanh nghiệp.
Không tải các trang đơn chỉ để đếm, không lấy số dòng trang đầu làm tổng. Nút làm mới
đọc lại số lượng; quay về từ danh sách/quản lý cũng làm mới số lượng và workspace.
Số lượng là snapshot, không có subscription Realtime mới.

Danh sách dùng `get_business_activity` như trước: chọn kỳ, người tạo, Hôm nay hoặc
Tháng này; dòng số lượng ghi **Đã tải** khi còn trang sau. Giá trên dòng đơn là phí
giao và phí dịch vụ của riêng đơn đó. Dùng **Dòng tiền** để đối chiếu phát sinh ví và
**Bảng kê** để xem báo cáo theo kỳ. Màn chi tiết giữ mã tham chiếu, snapshot số dư và
luồng Yêu cầu đối soát. Không thay phân quyền thành viên, PIN, ví, RPC hay pipeline media.

UI cập nhật ngày 2026-11-21 dùng token `giaohang_design`, các component trong
`business/widgets/` và formatter trong `business/utils/`. Chỉ cập nhật Customer App
(hot restart phiên phát triển); không có migration, dependency, biến môi trường hoặc
secret mới. Nếu không đọc được số lượng, dùng nút làm mới; kiểm tra session và policy
SELECT hiện có, không nới RLS hoặc hiển thị 0 để che lỗi. Có thể quay lại bản app trước
để khôi phục UI, giữ nguyên dữ liệu và backend.

`orders.customer_id` giữ người đặt/liên hệ. `business_owner_id` và `created_by_user_id` chốt khi tạo và không cho đổi. Session VNPAY cũng chốt chủ ví. Trigger sổ ví dùng snapshot này cho cả hoàn phí/COD/bồi hoàn, kể cả khi thành viên đã bị thu hồi. Balance trước/sau và tác giả nằm trong metadata do server ghi; audit lưu bản sao sự kiện.

Khóa giao dịch ví theo chủ, membership khóa khi tạo đơn. Idempotency giữ theo người đặt và request ID. Client gửi ngữ cảnh đã xem; nếu membership thay đổi thì phải xem lại đơn, không tự chuyển sang ví cá nhân.

Callback VNPAY thành công sau khi đổi quyền/hết hạn: hoàn vào ví chốt của session, không tạo đơn; callback lặp không hoàn trùng. Callback chỉ cho server gọi. Không ghi PIN hay toàn bộ payload đơn vào audit.

## Setup và triển khai

Không thêm package, biến môi trường hay secret. Giữ cấu hình Supabase, VNPAY, R2 hiện hành. Không thay Edge Functions hoặc pipeline ảnh.

Áp dụng theo thứ tự, trước khi phát hành Flutter:

1. `20261115123716_business_memberships_and_audit.sql`
2. `20261115123850_business_shared_wallet.sql`
3. `20261115124111_business_workspace_read_api.sql`
4. `20261115132332_business_employee_onboarding.sql`

Thông thường dùng `supabase db push --linked --dry-run`, sau đó `supabase db push --linked`. Đối chiếu migration history trước khi áp dụng; không chạy lại CREATE TABLE khi migration đã có.

Trong phiên triển khai này CLI 2.109.1 gặp lỗi `Unsupported Config Type ""` ở `db push`; `db query --linked` vẫn hoạt động. Cách thay thế: một transaction có kiểm tra phiên bản history và định nghĩa RPC gốc, áp dụng SQL, ghi đúng ba bản ghi `supabase_migrations.schema_migrations`, thông báo PostgREST reload schema; thử toàn bộ bằng ROLLBACK trước COMMIT. Không ghi migration history riêng nếu SQL chưa thành công.

## Kiểm tra và giới hạn

UI ngày 2026-11-21 được kiểm tra từ `packages/giaohang_mobile`:

```sh
flutter analyze --no-pub lib/features/customer/business lib/features/customer/screens/dashboard/dashboard_screen.dart lib/features/customer/screens/dashboard/widgets/dashboard_header.dart test/business_activity_ui_test.dart test/business_dashboard_count_test.dart test/customer_dashboard_ui_test.dart test/employee_invitation_test.dart
flutter test --no-pub test/business_activity_ui_test.dart test/business_dashboard_count_test.dart test/business_workspace_test.dart test/customer_dashboard_ui_test.dart test/customer_home_navigation_test.dart test/employee_invitation_test.dart
```

Kiểm tra số đếm 137 đơn bằng một request HEAD; cận ngày Việt Nam, mở danh sách
hôm nay, lọc người tạo/ngày, tải tiếp, lỗi/thử lại, chi tiết, xác nhận thu hồi và
validation mời. Bố cục kiểm tra ở 320×568, 390×844, 844×390 và 1200×800, chữ đến
160%; dialog mời có bàn phím giả lập. Xem render fixture tại
`artifacts/business_home_390.png`, `business_orders_390.png`,
`business_transactions_390.png` và `business_members_390.png`.
Chưa kiểm tra end-to-end trên tài khoản thật hoặc build phát hành cho lần sửa UI này.

- `supabase/tests/business_shared_wallet.sql`: fixture tổng hợp, luôn ROLLBACK; mời/nhận sai email, phân quyền ví, PIN riêng, thanh toán/retry, snapshot, thu hồi, hoàn, VNPAY sau thu hồi và callback lặp.
- `supabase/tests/business_employee_onboarding.sql`: chọn/chọn lại, chặn tự sửa cờ/phân loại, chặn tạo đơn khi chờ, chấp nhận hoàn tất hồ sơ và khóa chọn lại sau tham gia; luôn rollback.
- `employee_invitation_test.dart`: ba lựa chọn, chờ/rỗng, chọn lại, chấp nhận lỗi rồi thành công, từ chối và chặn route. Đã kiểm tra render màn chờ, 320/390/1200px ở text scale 1.6.
- Chạy cùng migration trong transaction kiểm thử với `customer_wallet_payment_pin.sql` và `platform_fee_collection_regression.sql` để bảo vệ luồng cá nhân.
- `customer_wallet_prepaid_delivery_regression.sql` là test cũ gọi RPC hai tham số, không còn phù hợp yêu cầu PIN hiện hành; hiện báo `CUSTOMER_WALLET_PIN_REQUIRED`. Không bỏ PIN để làm test cũ chạy.
- Widget test dashboard/lời mời ở 320×568, 390×844 và 1200×800, chữ 1.6; kiểm tra không có snackbar thành công, nhân viên không thấy chức năng chủ, panel ví doanh nghiệp không đọc số dư cá nhân.
- Không thử giao dịch ngân hàng thật, không chạy tải đồng thời nhiều thiết bị, không build phát hành trong phiên này.
- Bảng kê là báo cáo vận hành hiện có, chưa có phát hành hóa đơn điện tử. Chưa thêm màn xem ảnh chứng từ riêng cho chủ; quyền tải ảnh R2 giữ nguyên.
- Không tự sửa các cảnh báo bảo mật tồn tại từ trước ở chức năng ngoài phạm vi.

## Vận hành và khôi phục

- Nhân viên không thấy lời mời: kiểm tra email Auth đã xác thực, email mời khớp, trạng thái pending và tài khoản chủ không bị khóa; kéo để tải lại.
- Ví thiếu tiền: chủ xem ví chính; nhân viên liên hệ chủ hoặc chọn VNPAY. Không nạp bằng bút toán giả.
- Có sai lệch: mở dòng tiền/lịch sử → chi tiết → **Yêu cầu đối soát**, ticket lưu mã tham chiếu. CSKH/Admin dùng quyền tra cứu hiện có; không có quyền sửa tiền mới.
- Thu hồi không xóa đơn/bút toán/audit. Nếu cần dừng dùng tính năng, thu hồi nhân viên và giữ backend để hoàn tất/hoàn tiền các đơn cũ; không rollback bằng DROP bảng hoặc sửa bút toán gốc. Sửa lỗi dữ liệu bằng migration tiến tới và bút toán bù qua luồng quản trị được cho phép.
