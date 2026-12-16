# Hướng dẫn và mẫu UI

Các quy ước bố cục, nội dung và tương tác dưới đây bổ sung cho
[`DESIGN.md`](../../DESIGN.md) và áp dụng cho Customer và Driver.
Phần Operations Web ghi lại luồng và mẫu hiện có để tham khảo khi làm
dashboard CSKH hoặc Admin.

## Hướng thiết kế

Ưu tiên thông tin giúp người dùng hiểu trạng thái và quyết định bước tiếp theo.
Dùng hình ảnh, icon và khoảng trắng khi chúng giúp đọc hoặc thao tác nhanh hơn.

## Phân cấp nội dung

- Làm rõ thao tác ưu tiên. Màn nghiệp vụ có thể đặt nhiều thao tác thường dùng
  cạnh nhau khi mỗi thao tác có mục đích và ngữ cảnh rõ ràng.
- Viết tiêu đề và mô tả đủ để hiểu tác vụ. Chọn số dòng và lượng nội dung theo
  chiều rộng, cỡ chữ và mức độ quan trọng của thông tin.
- Không thêm tiêu đề section nếu icon và nội dung đã tự giải thích.
- Không lặp lại cùng một ý ở hero, CTA và phần mô tả.
- Thông tin chi tiết, hướng dẫn và tùy chọn nâng cao dùng progressive disclosure:
  mở bottom sheet, màn hình chi tiết hoặc trạng thái mở rộng khi người dùng cần.
- Nội dung nghiệp vụ bắt buộc như địa chỉ, trạng thái, giá và lỗi không được ẩn
  chỉ để đạt mục tiêu ít chữ.

## Hình minh họa và icon

- Dùng hình minh họa cho hero, onboarding và empty state khi hình giúp nhận diện
  tác vụ nhanh hơn chữ.
- Hình hero không chứa text, logo hoặc CTA raster; Flutter phải render chữ và
  nút để đảm bảo sắc nét, localization và Dynamic Type.
- Hình có subject ở một phía phải chừa negative space cho nội dung ở phía còn lại.
- Mọi hình có ý nghĩa cần `semanticLabel`; hình trang trí phải được loại khỏi
  semantics.
- Khai báo kích thước/aspect ratio để tránh layout shift; ảnh lớn cần `cacheWidth`
  phù hợp với kích thước hiển thị.
- Dùng `Icons.*` Material theo cùng một phong cách rounded. Không dùng emoji làm
  icon cấu trúc.
- Icon là tín hiệu bổ trợ, không thay thế nhãn cho hành động khó đoán.

## Bố cục và tương tác

- Kiểm tra trên kích thước màn hình và phương thức nhập phù hợp với vai trò.
  Với mobile, kiểm tra thêm viewport hẹp, chữ phóng lớn và chiều ngang.
- Touch target tối thiểu 48×48dp ở giao diện chạm.
- Ưu tiên token màu, chữ, khoảng cách và bán kính hiện có khi phù hợp.
- Cho phản hồi khi người dùng thao tác và khi trạng thái thay đổi.
- Không dùng màu làm tín hiệu duy nhất; kết hợp icon, hình dạng hoặc text ngắn.
- Hỗ trợ `SafeArea`, Dynamic Type, reduced motion và thứ tự focus hợp lý.

## Phản hồi thao tác

- Thao tác thông thường dùng ripple, loading, trạng thái chọn, dữ liệu cập nhật
  hoặc điều hướng để phản hồi. Không bật snackbar/toast chỉ để kể lại thao tác.
- Không hiện thông báo thành công ở đáy màn hình sau khi chọn/lưu địa chỉ, lưu
  tài khoản/PIN/tùy chọn, sao chép, nhận/chuyển đơn, gửi đánh giá hoặc cập nhật
  hồ sơ khi kết quả đã thể hiện trên giao diện.
- Giữ lỗi, validation, cảnh báo hạn mức/khóa nhận đơn và thông báo tin nhắn mới
  có hành động. Không tắt `ScaffoldMessenger` toàn cục hoặc nuốt lỗi.
- Luồng mô phỏng vẫn phải ghi rõ giới hạn ngay trong màn hình/sheet; không cần
  thêm snackbar sau khi đóng. Log kỹ thuật chỉ thuộc console, không đưa lên UI.
- Tính năng chưa triển khai như rút tiền của tài xế dùng nút disabled, không cho
  bấm chỉ để hiện thông báo “đang hoàn thiện”.
- Khi kiểm tra trên Customer hoặc Driver, xác nhận thao tác cập nhật dữ liệu,
  lỗi vẫn đọc được và phản hồi thành công phù hợp với kết quả hiển thị.

## Mẫu theo màn hình

Các mục dưới đây ghi lại bố cục đang dùng và hành vi nghiệp vụ liên quan. Khi
thiết kế lại, đối chiếu hành vi với code và chọn bố cục theo yêu cầu hiện tại.

### Customer Home

- Header dùng tên GiaoHang, giữ Hỗ trợ và thông báo; không đặt avatar chữ cái
  không có thao tác. Thông tin cá nhân vẫn nằm ở tab Tài khoản.
- Hero nền ấm, đặt tiêu đề **Gửi hàng** và hai điểm trên cùng một cột. Hình
  tài xế nằm bên phải. **Tạo đơn** chiếm cả hàng dưới, chữ navy trên nền cam.
  Toàn khối dùng chung một vùng chạm để mở luồng tạo đơn.
- Khi không còn đủ chiều ngang cho cả chữ và hình, ưu tiên toàn chiều ngang
  cho nội dung và nút tạo đơn.
- Không hiển thị cụm nút Tạo đơn / Theo dõi / Đơn hàng trên Trang chủ;
  tạo đơn từ hero, xem đơn và theo dõi bằng các tab tương ứng.
- Không hiển thị khối marketing/cam kết dịch vụ khi không hỗ trợ quyết định tức thời.
- Hero chibi luôn ở trên, kể cả khi danh sách đơn đang tải hoặc cần thử lại.
  Ngay bên dưới là số đơn đang hoạt động và thẻ đơn ưu tiên gồm trạng thái,
  địa chỉ, ETA và lối tắt theo dõi. Khi chưa có đơn, hiển thị một dòng trạng thái.
- Lịch sử giao hàng chỉ hiển thị ở tab Đơn hàng, không lặp lại trên Trang chủ.
- Trang chủ chủ doanh nghiệp bắt đầu bằng **Hoạt động nhân viên**, không có
  khối tên doanh nghiệp. Từng nhân viên nằm trong cùng một danh sách có đường
  phân cách. **Đơn tạo hôm nay** chỉ hiện số lượng chính xác theo ngày Việt Nam;
  chạm vào mở danh sách ngày đó, không dựng thẻ đơn trên trang chủ.
- Đơn doanh nghiệp, Dòng tiền và danh sách theo nhân viên dùng chung bộ lọc
  ngày/người tạo trên nền `bgCard`, nút chọn nhanh Hôm nay/Tháng này và danh sách
  bên dưới. Đơn giữ mã, trạng thái, hai địa chỉ, người tạo, thời gian và phí.
  Dòng tiền nhấn số biến động có dấu, mã đơn và trạng thái giữ phí khi có.
- Quản lý nhân viên ưu tiên nút mời, email, trạng thái và thao tác xem đơn/thu hồi.
  Mời và xác nhận thu hồi dùng dialog theo token hệ thống, cuộn được khi mở bàn phím.
- Thanh điều hướng đánh dấu tab hiện tại bằng biểu tượng sáng trên nền navy.
  Nhãn được phép xuống dòng khi người dùng phóng chữ.
- Kiểm tra ở 320dp và 390dp, với cỡ chữ đến 160%. Chạy
  `test/customer_dashboard_ui_test.dart` và `test/customer_home_navigation_test.dart`
  từ `packages/giaohang_mobile` để xác nhận bố cục và các lối điều hướng.

### Customer Create Order

- Màn chọn lộ trình giữ bản đồ và hai điểm lấy/giao. Nút tiếp tục phân biệt
  rõ trạng thái thiếu điểm, đang tìm đường và có thể tiếp tục.
- Customer tải ảnh nền từ `https://tile.openstreetmap.org/{z}/{x}/{y}.png`.
  Khi lớp nền chưa hiển thị do tải lỗi, hiện **Chưa tải được bản đồ** và
  nút **Tải lại**. Tải lại chỉ dựng lại lớp ảnh, giữ camera và điểm đã chọn.
- Bản Customer native dùng DNS của hệ điều hành trước. Khi kết nối trực
  tiếp và tên miền tile không phân giải được, app hỏi Google Public DNS
  qua HTTPS bằng tên miền `tile.openstreetmap.org`. Cache địa chỉ theo TTL
  tối đa 5 phút. Ảnh vẫn được tải qua HTTPS và xác thực chứng chỉ của
  OpenStreetMap. Trường hợp chạy bằng trình duyệt dùng DNS của trình duyệt.
  Trên Windows, chạy `powershell -ExecutionPolicy Bypass -File tool/run_customer_web.ps1`
  từ thư mục gốc để mở phiên Customer Chrome phát triển. Thêm `-Browser edge`
  để dùng Edge. Khi DNS hệ thống không phân giải được tên miền tile, lệnh
  hỏi Google Public DNS lúc khởi chạy và gán IP chỉ cho tên miền đó trong
  phiên trình duyệt mới. HTTPS vẫn dùng tên miền OpenStreetMap.
- Nếu Customer Web đang chạy trong profile Chrome tạm của Flutter và DevTools
  báo `ERR_NAME_NOT_RESOLVED`, mở `chrome://settings/security` trong cùng
  cửa sổ, chọn Google Public DNS cho **Use secure DNS**, rồi bấm **Tải lại**
  trong app. Flutter có thể dùng profile tạm mới ở lần chạy tiếp theo.
- Tính năng dùng cấu hình app hiện có. Khi lỗi tiếp diễn trên native, kiểm
  tra thiết bị có truy cập HTTPS tới `dns.google` và
  `tile.openstreetmap.org` qua mạng hiện tại hay không. Chạy
  `flutter test test/traffic_demo_selection_test.dart --plain-name "tile failure"`
  để kiểm tra giao diện khi lớp ảnh lỗi rồi phục hồi.
- Các bước sau hiển thị tên bước và tiến độ ở thanh trên. Nút dưới dùng
  câu hành động cụ thể, chữ navy trên nền cam, cho phép xuống dòng theo
  cỡ chữ hệ thống. Chạy `test/create_order_form_ui_test.dart` và
  `test/traffic_demo_selection_test.dart` từ `packages/giaohang_mobile`.

### Customer Orders — Đang xử lý và Lịch sử

- Header gọn gồm tìm kiếm, nút tạo đơn 48×48dp và hai tab có chữ: **Đang xử lý / Lịch sử**.
  Không lặp tiêu đề hoặc dùng hình trang trí chiếm chiều cao. Bố cục tự tăng chiều cao khi phóng chữ.
- Ô tìm kiếm và nút tạo đơn ở hàng trên. Hai tab ở hàng dưới, chung viền
  `border`, tab đang chọn dùng nền navy và chữ sáng.
- Tab Đang xử lý là mặc định; giữ đơn hết thời gian tìm tài xế, đang hoàn hoặc đang xử lý sự cố
  để khách vẫn truy cập được hành động hiện có. Đơn đã giao, đã hủy, đã hoàn hàng nằm trong Lịch sử.
- Lịch sử mặc định tất cả thời gian, mới nhất trước. Lọc theo **ngày tạo đơn**:
  Tất cả / Hôm nay / 7 ngày qua / Tháng này / một ngày / khoảng ngày, tính cả ngày cuối.
  Bộ lọc ngày kết hợp tìm kiếm và trạng thái, hiển thị khoảng ngày đã chọn và cho phép bỏ lọc.
- Bộ lọc lịch sử cuộn cùng danh sách; nhóm theo ngày cho khoảng ngắn (tối đa 31 ngày),
  theo tháng cho tất cả lịch sử hoặc khoảng dài.
- Đơn đang xử lý giữ card chi tiết, đơn đầu có nhấn mạnh. Thẻ lịch sử phẳng, viền nhẹ,
  không ảnh lớn, không panel lồng nhau, không badge giá hoặc status rail.
- Thẻ lịch sử giữ mã đơn, icon + nhãn trạng thái, địa chỉ lấy/giao tối đa hai dòng,
  người nhận, ngày tạo, giá bằng chữ đậm. Ảnh và mô tả hàng xem trong chi tiết.
- Dùng `markerPickup`/`markerDrop` cho địa chỉ; không chỉ dùng màu để phân biệt trạng thái.
- Ghim lấy/giao trên bản đồ dùng chung `DeliveryStopMarker`: L xanh, G cam, viền trắng và nhãn tương phản. Mũi ghim neo đúng tọa độ (widget dịch lên nửa chiều cao so với marker/camera center); không đổi tọa độ để bù phần hình. Kích thước 40×50dp, không kéo giãn chữ bên trong ghim theo text scale; nhãn ngữ nghĩa đọc đầy đủ điểm lấy/giao. Kiểm tra bằng `delivery_picker_pickup_context_test.dart` và `delivery_map_markers_test.dart` khi chỉnh mẫu ghim.
  Toàn card có phản hồi nhấn, semantics và mở luồng chi tiết hiện có.
- Chi tiết đơn đưa trạng thái lên trước mã đơn và thời gian. Điểm giao và
  tổng tiền nằm trong khối tóm tắt. Các mục ảnh, thông tin và lịch sử mở riêng
  khi cần. Nút theo dõi dùng chữ navy trên nền cam, tăng chiều cao theo cỡ chữ.
  Nút sao chép trong khối tóm tắt lấy mã vận đơn đầy đủ và hiện dấu tích trong
  hai giây. Chỉ hiện nút khi đơn có mã vận đơn.
- Danh sách đơn dùng thẻ gọn: mã/trạng thái, tên hàng, hai dòng địa chỉ và người nhận/tổng tiền.
  Ảnh và mô tả dài nằm trong chi tiết. Tải 5 đơn/trang từ backend, giữ thanh chuyển trang dưới danh sách.
  Nút **Chỉnh sửa** trong chi tiết chỉ mở trước khi tài xế nhận; đổi vị trí cần tính lại phí.
  Quyền sửa, thanh toán, migration và kiểm tra xem `docs/handoff/customer_order_hub.md`.
- Dùng token chung; kiểm tra mobile 320/390dp, chữ 160%, trạng thái rỗng, lịch ngày và khoảng ngày.

### Onboarding

- Full-screen gradient: `primary` → navy sáng hơn.
- Text màu `textOnDark`, illustration dùng Lottie hoặc asset có semantic rõ ràng.
- Page indicator dạng pill, màu `accent`.

### Login

- Customer dùng nền `bgLight`; đăng nhập/đăng ký Driver dùng nền trắng `bgCard`,
  chữ navy, ô nhập `bgLight` và nút cam theo theme chính của app.
  Form email/mật khẩu là luồng chính; nhãn luôn hiển thị, có hiện/ẩn mật khẩu.
  Driver dùng logo mũ bảo hiểm với nét đường đi, nền trắng và form một cột.
  Nút đăng ký viền nằm dưới nút đăng nhập. Khi thiếu chiều cao, thu gọn logo
  để ưu tiên ô nhập và thao tác chính.
- Google button là phương thức bổ sung, màu trắng với `border` và `shadow.subtle`.
- Giữ validation, trạng thái loading/lỗi và khả năng nhập bằng bàn phím.

### Register

- Giữ lựa chọn Customer/Driver, các trường và quy tắc validation hiện có.
- Với Driver, hành động tiếp tục mở wizard; với Customer, hành động đăng ký hoàn tất luồng hiện có.
- Đảm bảo form dùng được trên màn hình ngắn khi bàn phím mở, có autofill, focus và thông báo lỗi rõ ràng.
- Driver App có wizard riêng 5 bước: Tài khoản / Cá nhân / Phương tiện / Giấy tờ / Xác nhận.
  Giữ quy tắc prefill và validation. Thanh tiến độ chia đoạn theo số bước
  thực tế (4 nếu bỏ qua bước tài khoản). Hiện lỗi cạnh mục cần sửa,
  ảnh giấy tờ dùng hàng gọn có thumbnail và đổi ảnh. Nút tiếp tục nằm dưới vùng nội dung cuộn.

### Driver — Không gian làm việc

- Không có thanh điều hướng dưới. Menu bên trái mở **Tổng quan / Chế độ nhận đơn /
  Đơn hàng / FreePick / Ví & Thu nhập / Tài khoản / Hỗ trợ**; Tổng quan là mục đầu
  và màn mặc định. Menu giữ công tắc nhận đơn và đăng xuất.
- Không đặt chú thích mô tả chức năng thường trực dưới form hoặc nút. Chế độ
  nhận đơn chỉ giữ tên chế độ, trường chọn, giá trị hiện tại, số lượt còn lại và
  thao tác lưu/kết thúc. Không hiển thị các dòng hướng dẫn chọn địa chỉ, bán kính
  điểm lấy, mô tả mode, thời hạn 8 giờ hoặc ghi chú áp dụng cho lời mời mới.
  Lỗi, trạng thái hết hạn, cảnh báo hạn mức và thông tin đối soát vẫn hiển thị.
- Tổng quan ưu tiên việc đang giao và cảnh báo khóa. Mỗi thẻ đơn hiển thị mã,
  trạng thái, điểm đến của chặng hiện tại, khoản thu hoặc ứng, thực nhận và nút
  tiếp tục. Xem cả hành trình, thông tin hàng và chi tiết thanh toán trong luồng
  mở đơn hiện có. Điểm hoàn xem trong nhiệm vụ hoàn hàng.
  Khi không gian theo chiều dọc hạn chế, đặt nút tiếp tục ngay sau địa chỉ.
- Giám sát GPS bình thường hiển thị một dòng. Cảnh báo, lỗi và nút khôi phục
  hiển thị đầy đủ khi có vấn đề. Hàng trạng thái nhận đơn mở menu để đổi trạng thái.
- Đơn hàng đặt bộ lọc và số lượng trên một hàng cố định. Danh sách bên dưới
  giữ thông tin trạng thái, chế độ cuộn, giới hạn lịch sử và các hành động hiện có.
- Ví và Thu nhập dùng cùng kiểu nút lọc với Đơn hàng. Thẻ ví đặt số dư khả dụng
  trước khoản giữ và nút nạp tiền. Rút tiền hiển thị theo khả năng của luồng hiện có.
- Bản đồ chiếm ưu tiên khi đang giao. Các control overlay chừa không gian cho route.
- FreePick vẽ vòng tròn địa lý quanh vị trí tài xế, dùng đúng số mét của phạm vi
  đang chọn. Nền mờ 8%, viền 2dp; màu info ở mức mặc định và accent khi mở rộng,
  đặt dưới marker. Bấm +/− đổi vòng tròn cùng nhãn; chưa có GPS thì không vẽ.
  Vòng tròn hỗ trợ quan sát, bộ lọc đơn vẫn dùng quãng đường bộ đã chốt.
- Dùng cấu hình Driver hiện có và chạy từ `apps/driver_app`. Bố cục này dùng các
  token Flutter hiện có, không phát sinh dependency, biến môi trường hay migration.
- Từ `packages/giaohang_mobile`, kiểm tra `test/driver_shell_screen_test.dart`,
  `test/driver_dashboard_offer_visibility_test.dart`,
  `test/driver_orders_ui_test.dart` và `test/driver_earnings_screen_test.dart`.
  Dùng 320dp ở 160%, 390dp ở cỡ chữ mặc định và kiểm tra landscape.

### Driver Incoming Offer

- Lời mời nhận đơn phủ toàn màn hình trên mọi tab, drawer và màn hình phụ đang mở.
  Dùng nền `bgCard`, chữ navy và CTA cam theo hướng giao diện đã duyệt.
- Tổng quan không dựng banner hoặc card nhận lời mời, kể cả frame trước khi
  màn hình lời mời mở. Danh sách công việc tại đây chỉ chứa đơn đã nhận.
- Thứ tự đọc: Đơn mới + mã đơn → thu nhập dự kiến → COD/khoản giữ ví →
  khoảng cách hai chặng → điểm lấy và điểm giao. Lấy số tiền từ snapshot tài chính;
  chỉ hiện thời gian dự kiến khi đơn đã có dữ liệu. Giữ thông tin hàng hóa sau bước nhận đơn.
- Nội dung cuộn được; nút nhận kèm đồng hồ và nút Bỏ qua cố định trong SafeArea.
  Màn hình ngắn, chữ 160% và landscape vẫn phải chạm được cả hai thao tác.
- Bỏ qua dùng luồng chuyển đơn và xác nhận hạn mức từ chối hiện có. Nút back
  không tự đóng hoặc ngầm từ chối lời mời. Thời hạn lấy từ giờ server, không khởi động lại.
- Một lời mời chỉ có một màn hình và một lượt âm báo/rung; cập nhật snapshot
  không tạo lớp mới. Hết hạn hoặc bị rút thì đóng cả sheet của lời mời và trở lại
  màn hình trước đó. Nhận thành công mở đơn được backend xác nhận.
- Khi app ở nền/khóa màn hình, tiếp tục dùng cơ chế thông báo hiện có của hệ điều hành.

### Order Tracking

- Map full-screen với bottom sheet.
- Route `routeLine`, pickup `markerPickup`, drop `markerDrop`.
- Driver marker có icon hoặc pulse; không chỉ phân biệt bằng màu.
- Bottom sheet ưu tiên ETA, tài xế và trạng thái; chi tiết khác mở theo nhu cầu.

## Operations Web — Luồng và mẫu tham khảo

CSKH và Admin chọn bố cục, thành phần và mật độ theo tác vụ. Các mô tả dưới
đây ghi lại luồng và giao diện hiện có để đối chiếu khi thiết kế.

### CSKH — Công việc

- Khi đăng nhập, mở **Cần xử lý**. Hàng đợi hỗ trợ tra cứu và chuyển giữa các nhóm công việc.
- Mẫu hiện tại đặt danh sách và hồ sơ cạnh nhau trên desktop. Có thể thêm vùng
  ngữ cảnh như bản đồ hoặc dòng sự kiện nếu tác vụ cần đối chiếu đồng thời.
  Giữ bản nháp khi người dùng đổi bố cục hoặc mở vùng ngữ cảnh.
- Hàng đợi giúp nhận diện vấn đề, đơn và người gửi. Giữ lối **Xem đơn** và các
  thao tác xử lý hồ sơ trong tầm truy cập.
- Cho biết tình trạng đồng bộ và cung cấp **Thử lại** khi mất đồng bộ.

### Admin Dashboard

- Admin ưu tiên tổng quan hệ thống, phê duyệt tài xế và quản trị tài khoản.
- CSKH quyết định xử lý sự cố, không phân mức độ hoặc chuyển Admin theo mức độ.
- Menu chính gồm tổng quan, phê duyệt tài xế và người dùng. Đơn hàng, sự cố,
  hành trình và giao dịch nằm trong nhóm tra cứu phụ.
- CSKH có tab Người dùng, được vô hiệu hóa Customer/Driver kèm thời hạn và lý do.
  Admin xem cùng nhật ký, điều chỉnh thời hạn hoặc gỡ với lý do mới.
- Vô hiệu hóa tài khoản là quyết định độc lập với khóa nhận đơn tự động. Hiển thị
  trạng thái, thời hạn, lý do, người xử lý và lịch sử; không thêm nhãn mức độ.
- Mẫu tổng quan hiện có đặt KYC, hồ sơ thay đổi và tài khoản vô hiệu hóa trước
  số liệu. Chọn cách trình bày các nhóm dữ liệu theo tác vụ của dashboard.

## Icon tham khảo cho Customer và Driver

```dart
// Navigation
Icons.home_rounded
Icons.list_alt_rounded
Icons.map_rounded
Icons.history_rounded
Icons.person_rounded

// Order
Icons.add_location_alt_rounded
Icons.local_shipping_rounded
Icons.check_circle_rounded
Icons.cancel_rounded
Icons.access_time_rounded

// Driver / Admin
Icons.directions_car_rounded
Icons.navigation_rounded
Icons.radio_button_on_rounded
Icons.dashboard_rounded
Icons.people_alt_rounded
Icons.inventory_2_rounded
```

Kích thước chuẩn: 20px inline, 24px standalone, 28px header action.

## Mẫu cần tránh trên Customer và Driver

| Tránh | Dùng |
|---|---|
| Nhiều đoạn mô tả ở Trang chủ | Một headline ngắn + CTA |
| Lặp tiêu đề section không cần thiết | Icon và nhãn trực tiếp |
| Text hoặc logo nằm trong ảnh | Flutter text + asset không chữ |
| `Colors.*` hoặc hex rải rác | `AppColors.*` |
| Font/spacing hardcode | `AppTextStyles.*`, `AppSpacing.*` |
| Emoji làm icon | Material `Icons.*` |
| `CircularProgressIndicator` mặc định | Skeleton hoặc Lottie |
| `AlertDialog` mặc định | Custom dialog hoặc bottom sheet |
| UI không xử lý text scale | Layout co giãn, wrap hoặc progressive disclosure |
