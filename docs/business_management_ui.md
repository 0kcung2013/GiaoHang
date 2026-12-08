# Giao diện quản lý doanh nghiệp (Customer app)

Thiết kế lại trang chủ chủ doanh nghiệp và các trang con. **Không đổi schema,
RPC, RLS, route hay quyền**; chỉ dùng cột đã có trên `orders`.

## Cấu trúc màn hình

| Màn | File | Nội dung |
| --- | --- | --- |
| Trang chủ chủ doanh nghiệp | `business/widgets/business_owner_dashboard.dart` | Thẻ tổng quan (đơn hôm nay, đơn tháng này, đang xử lý, số dư ví chính) → Cần xử lý (chỉ hiện khi có việc) → Hoạt động nhân viên → Biểu đồ 7 ngày → Lối tắt → Tạo đơn |
| Quản lý nhân viên | `business/business_workspace_screen.dart`, `widgets/business_members.dart` | Tóm tắt + Mời nhân viên, tìm kiếm (khi > 3 nhân viên), nhóm Đang hoạt động / Lời mời đang chờ, số đơn hôm nay & tháng này theo nhân viên, Thu hồi, Lối tắt quản lý |
| Danh sách đơn / Dòng tiền / Đối chứng | `business/business_activity_screen.dart`, `dialogs/business_record_sheet.dart` | Bộ lọc thời gian + người tạo như cũ; thêm lọc nhanh theo trạng thái và tìm mã vận đơn cho danh sách đơn; chi tiết bản ghi phân tách từng mục rõ ràng |
| Lời mời nhân viên | `business/employee_invitation_screen.dart` | Huy hiệu biểu tượng, thẻ email tài khoản đăng ký, danh sách lời mời kèm avatar và trạng thái tải/lỗi đồng nhất |

Tên doanh nghiệp vẫn không hiển thị trên trang chủ (giữ quyết định cũ).

## Dữ liệu

- `BusinessRepository.recentOrders` chọn `created_at,status,created_by_user_id`
  của các đơn `business_owner_id = chủ` kể từ đầu tháng hoặc 6 ngày trước
  (lấy mốc sớm hơn), tối đa **1.000** dòng.
- `BusinessOverview.fromRows` (`business/models/business_overview.dart`) tổng
  hợp phía client theo giờ Việt Nam: hôm nay, tháng này, đang xử lý, hủy hôm
  nay, 7 ngày, theo người tạo.
- `businessOverviewProvider(ownerId)` cung cấp số liệu; lỗi chỉ ẩn phần số
  liệu, không chặn phần còn lại của trang chủ.
- Số dư ví chính dùng `businessWalletSummaryProvider` (qua `BusinessRepository.walletSummary()`).
- Số đơn hôm nay vẫn dùng `businessDashboardOrderCountProvider` (đếm chính xác).

## Quy tắc hiển thị cần lưu ý

- **Cần xử lý** hiện khi: có lời mời nhân viên đang chờ; có đơn bị hủy hôm nay;
  số dư ví chính dưới `BusinessOverview.lowWalletThreshold` (100.000đ). Ngưỡng này
  chỉ là nhắc nạp ví, **không chặn tạo đơn**; đổi hằng số nếu cần.
- Nếu đơn trong khung thời gian vượt 1.000, giao diện báo "Số liệu dựa trên
  1.000 đơn gần nhất"; số đơn hôm nay vẫn chính xác.
- Lọc trạng thái / mã vận đơn chỉ áp dụng cho các đơn **đã tải** (50 đơn mỗi lần,
  nút Xem thêm), không thêm truy vấn.

## Chưa làm (cần backend, sẽ xin duyệt riêng)

- Hạn mức chi tiêu theo nhân viên, vai trò/quyền chi tiết cho nhân viên.
- Thông báo đẩy cho chủ khi nhân viên tạo đơn hoặc ví thấp.
- Xuất CSV báo cáo / lọc trạng thái phía server.

## Kiểm tra

```bash
cd packages/giaohang_mobile
flutter analyze lib/features/customer/business
flutter test test/business_overview_test.dart test/business_workspace_test.dart \
  test/business_activity_ui_test.dart test/customer_dashboard_ui_test.dart
```

Khôi phục: thay đổi chỉ ở client; hoàn tác bằng git revert các file trong
`features/customer/business/` và các test liên quan.
