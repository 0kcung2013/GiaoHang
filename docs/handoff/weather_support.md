# Hỗ trợ thời tiết cho tài xế

## Nghiệp vụ

- Admin mở **Tổng quan → Bản đồ phân bố vận hành → Thời tiết**. Chọn tỉnh để xem
  mẫu thời tiết đại diện, giờ cập nhật, tiền đã chi, tiền giữ chỗ và trần trong
  ngày. Mẫu đại diện phục vụ quan sát. Hệ thống xét đơn bằng mẫu ở ô thời tiết
  của tọa độ lấy hàng và tra tỉnh qua `driver_operating_areas`.
- Admin bật hỗ trợ, đặt số tiền theo từng tỉnh và nhập lý do. Khi mở cấu hình
  lần đầu, biểu mẫu gợi ý 5.000đ khi mưa, 3.000đ khi nóng và trần 100.000đ/ngày.
  Chương trình mặc định tắt ở tất cả các tỉnh. Mưa đủ điều kiện dùng mã WMO
  63, 65, 81 và 82. Ngưỡng nắng gắt là nhiệt độ cảm nhận từ 40°C. Nếu đủ cả
  hai điều kiện, lấy mức cao nhất. Dông và dữ liệu quá 30 phút tạm ngừng cấp mới.
- Thẻ trên màn Hoạt động dùng vị trí mới nhất của tài xế đang trực tuyến.
  Lời mời ghi mức thực tế theo điểm lấy. Giữ chỗ ngân sách khi phát lời mời,
  chuyển sang cam kết khi tài xế nhận và ghi có khi giao thành công. Hết hạn,
  đổi phân công, hủy hoặc hoàn hàng giải phóng phần chưa chi. Thay cấu hình
  hoặc mất nguồn thời tiết giữ mức đã chốt cho lời mời còn hiệu lực.
- Trần tính theo ngày nhận lời mời, múi giờ Việt Nam, gồm cả khoản đã trả và
  khoản giữ chỗ. Có thể trả cam kết đã nhận vào ngày sau. Sau khi giảm trần,
  cam kết cũ vẫn được chi. Hệ thống dừng cấp mới đến khi còn đủ ngân sách.
- Bút toán `weather_support_credit` cộng trực tiếp vào số dư và thu nhập ví
  tài xế. Mỗi đơn chỉ được cộng một lần. Cước khách, COD, tỷ lệ phí sàn và
  công thức xếp hạng tài xế tiếp tục dùng các quy tắc hiện hành.

## Thiết lập

1. Backend cần các migration ví tài xế, phân công và danh mục vùng hoạt động
   hiện tại, cùng `pg_cron` và `pg_net`. Danh mục vùng phải có dữ liệu cho
   các tỉnh cần chạy. Kiểm tra số tỉnh bằng
   `select count(*) from private.weather_anchor_points();` sau khi áp dụng
   migration. Kết quả là 34 nếu danh mục phủ cả nước. Hệ thống quy đổi mã
   của danh mục vận hành cũ sang 34 mã Admin theo Nghị quyết 202/2025/QH15.
2. Áp dụng migration `20261209150407_weather_support.sql`, rồi cập nhật
   Operations Web và Driver. Không cần package, biến môi trường, Edge Function
   hay Worker mới.
3. Nguồn mặc định `off`. Trên môi trường thử nghiệm **phi thương mại**, người
   vận hành có quyền SQL bật nguồn công khai bằng:

   ```sql
   update public.system_settings set value = '{"mode":"demo"}'
   where key = 'weather_source';
   ```

   Khi dùng Open-Meteo thương mại, tạo secret `weather_open_meteo_key` trong
   Supabase Vault và đặt mode `commercial`. Giữ giá trị key ở phía server.
   Chọn gói theo [điều khoản của Open-Meteo](https://open-meteo.com/en/pricing).
4. Vào Admin và bật hỗ trợ cho từng tỉnh đã duyệt mức chi. Một số khu vực mới
   hoạt động cần đợi lần lấy mẫu đầu tiên trước khi có đề nghị hỗ trợ.

## Vận hành và kiểm tra

- Cron thử lấy dữ liệu mỗi 5 phút và cập nhật lại một ô khoảng 15 phút một
  lần. Nó lấy tối đa 30 ô mỗi lượt ở chế độ demo hoặc 60 ô ở chế độ thương
  mại. Dữ liệu gửi ra ngoài là tọa độ đã làm tròn 0,1 độ. Tác vụ lấy mẫu
  ưu tiên điểm đại diện tỉnh rồi các điểm lấy hàng đang chờ và vùng tài xế
  đang hoạt động. Mẫu cache được dọn sau hai ngày. Nhà cung cấp cung cấp dữ
  liệu mô hình, vì vậy dấu mưa/nắng trên bản đồ là mức quan sát tham khảo.
- Kiểm tra tập trung màn Admin Digital Twin, lời mời Driver ở các kích thước
  màn hình và sổ ví. Trên môi trường thử nghiệm, phát hai lời mời khi ngân
  sách chỉ đủ một, làm hết hạn lời mời thứ nhất, rồi nhận và hoàn tất lời
  mời thứ hai. Kiểm tra ngân sách được giải phóng và ví chỉ có một khoản hỗ
  trợ. Lặp lại với hoàn hàng, mẫu hết hạn và tỉnh đang tắt.
- Lớp báo chờ dữ liệu khi ô chưa có mẫu mới. Kiểm tra dữ liệu địa giới,
  mode nguồn, lịch Cron và mã HTTP gần nhất của `pg_net`. Không ghi URL
  kèm API key vào nội dung hỗ trợ.
- Đặt `weather_source` về `off` để dừng thu thập và cấp hỗ trợ mới. Có thể
  tắt từng tỉnh trong Admin. Giữ lại các tác vụ giải phóng chỗ và bút toán đã
  ghi, cùng trigger chốt khoản đã hứa, khi tạm dừng chương trình.
