# Thiết kế quản lý đánh giá xấu cho CSKH

Trạng thái: thiết kế nghiệp vụ cập nhật ngày 2026-11-18. Xem hướng dẫn bàn giao
để biết phạm vi mã đã triển khai và các bước phát hành. Các ví dụ dùng dữ liệu
minh họa. [Hướng dẫn bàn giao](../handoff/review_moderation.md)

## 1. Mục tiêu và phạm vi đề xuất

CSKH có một hàng đợi để tiếp nhận đánh giá xấu, đối chiếu thông tin, liên hệ
hai bên và lưu kết luận có căn cứ. Không phải chuyển qua nhiều trang để hiểu
một phản ánh; vẫn mở được công cụ tra cứu đơn và hành trình hiện có.

- Thêm mục **Đánh giá xấu** trong workspace CSKH, cạnh Hỗ trợ.
- Đưa đánh giá **1–3 sao** vào hàng đợi, gồm cả khách → tài xế và
  tài xế → khách. Bộ lọc chiều đánh giá luôn hiển thị.
- Mỗi đánh giá có một hồ sơ xử lý; hai chiều của cùng đơn là hai hồ sơ riêng,
  có liên kết đối chiếu. Không coi đánh giá qua lại là bằng chứng trả đũa.
- Không có nút tạo đánh giá xấu thủ công. Phản ánh ngoài đánh giá dùng Hỗ trợ
  hoặc Sự cố hiện có; liên kết hồ sơ khi cần để tránh xử lý trùng.
- Không sửa/xóa lời đánh giá, số sao, hoặc thay đổi điểm trung bình qua thao tác
  kết luận. Kiểm duyệt nội dung và tính lại sao là phạm vi riêng.
- Số sao chỉ đưa hồ sơ vào hàng đợi. Nếu xác minh tài xế chịu trách nhiệm về
  tổn thất đủ điều kiện, CSKH ghi nhận khoản bồi hoàn qua Ví Tài Xế.
- Tài xế có hướng dẫn chụp ảnh tại điểm lấy và giao hàng. Khi bị xác nhận vi
  phạm, tài xế xem lý do, gửi kháng cáo và theo dõi kết quả trong app.

## 2. Cơ sở từ repository

- `packages/giaohang_mobile/lib/features/reviews/widgets/review_form_sheet.dart`
  đang gửi số sao, nhận xét và tags qua service cho cả hai chiều.
- `supabase/migrations/20261024024001_review_reliability.sql` chứa API gửi
  đánh giá hai chiều; các migration trước định nghĩa `reviews` và tính sao.
- `apps/operations_web/lib/features/support/widgets/support_workspace_scaffold.dart`
  hiện có các mục Sự cố, Đơn hàng, Hỗ trợ, Giám sát, Giao dịch và Người dùng;
  chưa có mục đánh giá riêng trong enum điều hướng.
- Workspace hỗ trợ, hồ sơ sự cố, hội thoại và tra cứu đơn đã có sẵn để tái sử dụng.
- Driver App đã yêu cầu ảnh khi **Xác nhận lấy hàng** và **Xác nhận giao hàng**
  qua `DriverProofPhotoField`. Ảnh có dấu thời gian, GPS và địa chỉ theo luồng
  hiện có. `DeliveryProofService` lưu ảnh và gắn ảnh với đúng đơn, tài xế và mốc
  bàn giao. Bản thiết kế bổ sung hướng dẫn theo từng mốc và dùng lại các ảnh đó
  khi xác minh hoặc kháng cáo.
- Quy tắc AGENTS.md: đánh giá xấu tạo điểm chờ xác minh; điểm chỉ có hiệu lực
  14 ngày từ lúc phát sinh; xác nhận, miễn, điều chỉnh phải có audit trail.

Đã đối chiếu source trong repository, chưa kiểm tra schema live. Không giả định
các RPC quản lý đánh giá hoặc sổ điểm đã triển khai chỉ vì có quy tắc nghiệp vụ.

## 3. Màn hình danh sách

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ Đánh giá xấu                                               [Làm mới]   │
│ [Cần xử lý · 18] [Của tôi · 5] [Chưa nhận · 7] [Đã kết luận]           │
│ [Tìm mã đơn, tên, SĐT…] [Hai chiều ▾] [1–3 sao ▾] [Ngày gửi ▾]         │
│ [Trạng thái ▾]                                         Bỏ bộ lọc       │
├──────────┬──────────────────┬──────────────────┬────────────┬───────────┤
│ Đánh giá │ Người gửi → nhận │ Nội dung         │ Xử lý      │ Phụ trách │
├──────────┼──────────────────┼──────────────────┼────────────┼───────────┤
│ 1/5 sao │ Khách → Tài xế   │ Hàng bị móp…     │ Chưa nhận  │ Chưa có   │
│ GH…1042 │ Lan → Minh       │ Hàng hư hỏng     │ Chờ 2 giờ  │           │
│ 09:30   │                  │                  │            │           │
├──────────┼──────────────────┼──────────────────┼────────────┼───────────┤
│ 3/5 sao │ Tài xế → Khách   │ Không liên lạc…  │ Đang xác   │ Thảo      │
│ GH…1038 │ Hùng → An        │                  │ minh       │           │
└──────────┴──────────────────┴──────────────────┴────────────┴───────────┘
```

- Mặc định Cần xử lý, hồ sơ cũ nhất trước. Cho đổi mới nhất/cũ nhất; ngày lọc
  là ngày gửi đánh giá, tính cả ngày cuối theo múi giờ Việt Nam.
- Tab là phạm vi công việc; bộ lọc trạng thái gồm Chưa nhận, Đang xác minh,
  Chờ khách phản hồi, Chờ tài xế phản hồi. Đã kết luận lọc thêm kết quả.
- Số đếm lấy từ cùng phạm vi và bộ lọc; phân trang phía server, không giả
  tổng số bằng số dòng đã tải. Giữ bộ lọc/vị trí khi quay lại từ chi tiết.
- Mỗi dòng hiển thị số sao bằng chữ/số và icon, mã đơn, ngày giờ, chiều đánh
  giá, tên hai bên, tối đa hai dòng nhận xét, tags, trạng thái, người phụ trách.
- Không có nhận xét: ghi “Không có nhận xét”, vẫn xử lý được.
- Nhấn dòng mở hồ sơ. Không đặt nút xác nhận vi phạm ngay trên danh sách,
  không hỗ trợ kết luận hàng loạt.
- Hiển thị thời gian chờ để ưu tiên; chưa gắn nhãn quá SLA vì chưa có SLA đã duyệt.
  Có bộ lọc lý do để tìm hồ sơ **Nghi mất hàng** sau khi CSKH phân loại.

## 4. Trang chi tiết hồ sơ

```text
← Đánh giá xấu    GH…1042 · Khách → Tài xế       Đang xác minh
                                                  Phụ trách: Thảo
┌──────────────────────────────────────┬──────────────────────────────────┐
│ 1/5 sao · 09:30, 16/11/2026          │ Xử lý hồ sơ                       │
│ Lan đánh giá Minh                    │ Trạng thái: Đang xác minh         │
│ “Hàng bị móp khi nhận…”              │ [Đổi trạng thái ▾]                │
│ [Hàng hư hỏng]                       │ Điểm: Chờ xác minh                │
│                                      │ Hết hiệu lực: …                   │
│ [Đối chiếu] [Trao đổi] [Nhật ký]      │                                  │
│                                      │ [Kết luận xử lý]                  │
│ Đơn hàng · Đã giao                   │                                  │
│ Mốc lấy/giao · Bằng chứng giao nhận  │ Liên quan                         │
│ [Xem đơn] [Xem hành trình]           │ [Hồ sơ hỗ trợ]                    │
│                                      │ [Đánh giá chiều ngược lại]        │
│ Liên hệ khách / tài xế               │                                  │
│ Kết quả đối chiếu đã ghi nhận        │                                  │
└──────────────────────────────────────┴──────────────────────────────────┘
```

**Đánh giá gốc** luôn ở đầu: số sao, nội dung nguyên văn, tags, thời gian,
người gửi và người nhận. Đọc đủ nội dung bằng mở rộng; không suy diễn nội dung
từ tags hoặc từ điểm sao thấp.

**Đối chiếu**: tóm tắt đơn, mốc giao nhận theo dữ liệu thực tế, ảnh bằng chứng,
liên hệ hai bên và liên kết tra cứu. Hành trình chỉ dùng dữ liệu GPS còn hạn;
thiếu hoặc hết hạn ghi rõ “Không còn dữ liệu hành trình”, không hiểu là không
di chuyển hay là bằng chứng vi phạm. Không tạo bản sao GPS mới.
Khi có kháng cáo, hiển thị lý do và bằng chứng của tài xế cạnh căn cứ ban đầu.
Mục **Kháng cáo** có trạng thái riêng để CSKH lọc những hồ sơ đã kết luận có
kháng cáo đang chờ xem xét.

**Trao đổi**: tách rõ Khách hàng / Tài xế / Ghi chú nội bộ. Mỗi luồng hiển thị
người được đọc ngay trên ô nhập. Không gộp hai bên vào một cuộc trò chuyện và
không gửi ghi chú nội bộ ra ngoài. Nút Ghi nhận liên hệ mở form thời gian,
kênh liên hệ, kết quả và ghi chú; gọi không thành công không tự kết luận lỗi.

**Nhật ký** ghi ai nhận hồ sơ, đổi phụ trách, đổi trạng thái, ghi nhận xác minh,
kết luận, điều chỉnh điểm, ghi nợ bồi hoàn, gửi và giải quyết kháng cáo hoặc mở
lại. Mỗi mục có người thực hiện, giờ server, lý do và giá trị trước/sau. Bút
toán đã ghi mở được từ hồ sơ.

Panel xử lý chỉ có một hành động chính theo trạng thái:

| Tình huống | Hành động chính | Hành động phụ |
|---|---|---|
| Chưa nhận | Nhận xử lý | Xem đơn |
| Tôi phụ trách, đang mở | Kết luận xử lý | Đổi trạng thái, chuyển phụ trách |
| Người khác phụ trách | Xem tiến độ | Chuyển phụ trách có lý do |
| Đã kết luận | Xem kết luận | Mở lại có lý do |

Người được giao mới thực hiện kết luận; quyền chuyển/ghi đè người phụ trách
phải được xác định và kiểm tra ở server khi triển khai. Không ghi đè im lặng.

## 5. Luồng trạng thái và kết luận

```mermaid
flowchart LR
  A[Đánh giá 1–3 sao] --> B[Chưa nhận]
  B --> C[Đang xác minh]
  C --> D[Chờ khách phản hồi]
  C --> E[Chờ tài xế phản hồi]
  D --> C
  E --> C
  C --> F[Đã kết luận]
  F -->|Mở lại có lý do| C
```

Chờ phản hồi cần ghi rõ thông tin cần bổ sung. Không tự kết luận khi hết thời
gian chờ; không đặt thời gian tự đóng trong phiên bản này.

Form **Kết luận xử lý** gồm:

1. Kết quả: **Xác nhận phản ánh / Không xác nhận phản ánh / Chưa đủ căn cứ**.
2. Căn cứ xác minh: nội dung bắt buộc, chọn các bằng chứng/liên hệ đã đối chiếu.
3. Với đánh giá khách → tài xế: quyết định điểm **Xác nhận / Miễn / Điều chỉnh**
   khi phù hợp với kết luận và chính sách điểm được duyệt. Hiển thị tác động
   trước/sau, ngày phát sinh và hết hiệu lực; không mặc định mức điểm mới.
4. Với tổn thất đã được xác minh thuộc trách nhiệm tài xế, mở phần **Bồi hoàn
   hàng hóa** trong mục 6 để tính và xác nhận số tiền.
5. Tóm tắt kết luận để lưu hồ sơ. Khi xác nhận vi phạm tài xế, app tài xế nhận
   thông báo kèm đường dẫn xem lý do và kháng cáo. Nội dung gửi cho các bên dùng
   bản tóm tắt phù hợp với quyền xem của từng bên.
6. Nút **Lưu kết luận**, loading chống nhấn lặp; thành công thay panel bằng
   kết quả đã lưu và người xử lý, không cần snackbar thành công.

Quy tắc nhất quán:

- Chưa đủ căn cứ không xác nhận điểm vi phạm. Hồ sơ vẫn mở lại được khi có bằng chứng.
- Không xác nhận phản ánh không có nghĩa khách/tài xế cố tình đánh giá sai.
- Xác nhận phản ánh không mặc nhiên xác nhận lỗi tài xế: phải chỉ rõ trách nhiệm
  và có thể miễn điểm khi có ngoại lệ được xác minh.
- Điểm chờ xác minh tách khỏi tổng điểm đã xác nhận còn hiệu lực.
- Hiệu lực 14 ngày tính từ thời điểm phát sinh được backend ghi nhận theo quy tắc
  nghiệp vụ, không tính lại từ ngày CSKH kết luận hoặc mở lại. Định nghĩa mốc
  phát sinh cụ thể cần đối chiếu backend khi triển khai.
- Hồ sơ hết hạn điểm vẫn xử lý/lưu kết luận được nhưng không hồi sinh điểm hết hạn.
- Với tài xế → khách, chỉ kết luận phản ánh; không áp dụng sổ điểm tài xế cho khách.
- Vô hiệu hóa tài khoản là quyết định riêng trong Người dùng, không có checkbox
  “Khóa tài khoản” trong form kết luận đánh giá.

## 6. Bồi hoàn hàng hóa từ Ví Tài Xế

| Lý do ghi nhận | Cách xử lý |
|---|---|
| Nghi tài xế lấy hoặc giữ hàng, hoặc báo chưa nhận hàng | CSKH kiểm tra người giữ hàng, mốc lấy/giao/trả, bằng chứng và phản hồi hai bên. Liên kết hồ sơ Sự cố của cùng đơn để xác minh. Khi còn nghi ngờ, chưa có bút toán. |
| Xác minh hàng thất lạc hoặc bị giữ và tài xế chịu trách nhiệm | CSKH có quyền thực hiện mở mục **Bồi hoàn hàng hóa**. Mất toàn bộ dùng giá trị hàng đã xác minh. Đề xuất cho phép mất một phần hoặc hư hỏng có bằng chứng, với số tiền tối đa bằng phần thiệt hại đã xác minh và trong giới hạn giá trị hàng. |
| Giao chậm, thái độ, liên lạc kém hoặc phản ánh chưa đủ căn cứ | CSKH lưu kết luận và xử lý điểm nếu đủ điều kiện. Khoản bồi hoàn chỉ xuất hiện khi có tổn thất hàng hóa đã xác minh thuộc trách nhiệm tài xế. |

Màn xác nhận hiển thị mã đơn, tài xế chịu trách nhiệm, căn cứ, bên nhận bồi hoàn,
giá trị hàng theo đơn, thiệt hại được công nhận, khoản đã dùng bù cho cùng tổn
thất, số trừ thêm và số dư khả dụng trước/sau. `orders.goods_value` là giá trị
đối chiếu mặc định. Khi thiếu hoặc mâu thuẫn với bằng chứng, cần xác minh giá trị
theo quy trình Sự cố trước khi ghi nợ. Cước giao và phí nền tảng có luồng riêng.

**Ví dụ** với hàng mất toàn bộ trị giá **150.000 ₫**, ví khả dụng **50.000 ₫**,
và chưa có khoản nào bù cho tổn thất này:

```text
Giá trị cần bồi hoàn       150.000 ₫
Đã bù từ tiền giữ/COD            0 ₫
Trừ thêm Ví Tài Xế        −150.000 ₫
Số dư khả dụng              50.000 ₫ → −100.000 ₫
Khoản tài xế còn thiếu      100.000 ₫
```

- Khoản âm là nợ trong Ví Tài Xế. Tiền nạp hoặc thu nhập ghi có vào ví làm
  giảm khoản nợ. Quy tắc kiểm tra số dư hiện có áp dụng khi nhận đơn mới, kể cả
  đơn không cần ứng tiền. Tài xế vẫn đăng nhập và hoàn thành đơn đang giao.
- Chỉ tính tiền giữ/COD đã được đối soát và dùng cho đúng tổn thất của đơn.
  Khoản treo chỉ được dùng sau khi xác nhận xử lý trên sổ ví. Ví dụ nếu đã dùng
  80.000 ₫ tiền giữ của chính đơn, chỉ trừ thêm 70.000 ₫ từ số dư khả dụng.
  Khoản hoàn/bồi hoàn cho khách đã ghi nhận cũng phải được đối soát ở phía chi
  trả để khách không nhận hai lần. Tiền giữ của đơn khác vẫn theo luồng của đơn đó.
- Ghi nợ tài xế và chi trả khách có trạng thái riêng. Đề xuất ghi có đúng ví
  nhận theo quyền sở hữu của đơn, gồm ví chủ doanh nghiệp nếu có. Nếu chi đủ
  150.000 ₫ ngay trong ví dụ, nền tảng phải ứng phần thiếu 100.000 ₫. Phương án
  ứng tiền cần được duyệt trước khi triển khai. Khi khoản chi chưa được ghi có,
  hồ sơ hiển thị **Chờ chi trả** và khách chỉ thấy số đã thực nhận.
- Chỉ người có quyền bồi hoàn mới được ghi nợ, với lý do và bằng chứng bắt buộc.
  Server xác định tài xế từ hồ sơ bàn giao đã đối chiếu, tính lại số tiền, kiểm
  tra số dư và các khoản bù trước khi xác nhận. Nếu số liệu thay đổi, CSKH xem
  lại màn xác nhận trước khi ghi. Phía tài xế xem được mã đơn, lý do đã xác minh,
  số tiền và cách liên hệ CSKH về quyết định.
- Cùng một tổn thất dùng chung một quyết định tài chính giữa Đánh giá xấu và
  Sự cố. Nhấn lại, mất mạng, xử lý đồng thời hoặc mở lại hồ sơ trả về bút toán đã
  tạo. Nếu quyết định thay đổi sau đối chiếu, ghi bút toán điều chỉnh có lý do và
  liên kết bút toán gốc. Thời hạn 14 ngày áp dụng cho điểm vi phạm, khoản nợ theo
  các bút toán ví cho đến khi được bù hoặc điều chỉnh.

## 7. Hướng dẫn chụp ảnh và kháng cáo trên Driver App

**Khi lấy hàng**, ngay trên ô chụp ảnh, hướng dẫn “Chụp rõ toàn bộ kiện hàng,
tem hoặc mã đơn nếu có, và tình trạng niêm phong”. **Khi giao hàng**, hướng dẫn
“Chụp rõ kiện hàng tại điểm bàn giao. Chỉ xác nhận đã giao sau khi bàn giao
thực tế”. Ưu tiên khung hình có kiện và bối cảnh phù hợp, tránh chụp khuôn mặt
hoặc giấy tờ cá nhân. Cho xem trước và chụp lại khi ảnh mờ, tối hoặc thiếu
kiện. Giữ luồng chụp ảnh và kiểm tra giao nhận đang dùng. CSKH đối chiếu ảnh
với mã đơn, mốc bàn giao và các bằng chứng khác khi hai bên báo khác nhau.

**Khi có quyết định vi phạm**, tài xế nhận thông báo trong app. Chạm thông báo
mở **Tài khoản → Điểm vi phạm → Chi tiết**. Trang chi tiết hiển thị mã đơn,
lý do đã xác minh, tóm tắt căn cứ được phép xem, số điểm, ngày hết hiệu lực và
bồi hoàn nếu có. Nút **Gửi kháng cáo** mở form lý do và cho chọn ảnh giao nhận
có sẵn của đơn, bổ sung ảnh/tài liệu qua luồng bằng chứng phù hợp, hoặc chỉ ra
dữ liệu cần CSKH kiểm tra. Bằng chứng gốc của đơn vẫn được lưu để đối chiếu.

| Trạng thái | Tài xế nhìn thấy | CSKH xử lý |
|---|---|---|
| Đang xem xét | Ngày gửi, nội dung và bằng chứng đã nộp | Đối chiếu hồ sơ gốc, ảnh giao nhận và nội dung kháng cáo. Có thể yêu cầu bổ sung thông tin. |
| Giữ nguyên vi phạm | Lý do giữ kết luận và tình trạng hiệu lực điểm | Giữ kết luận khi căn cứ ban đầu vẫn đủ và kháng cáo chưa có căn cứ để thay đổi. |
| Đã gỡ vi phạm | Lý do gỡ, số điểm cập nhật và trạng thái điều chỉnh ví nếu có | Gỡ điểm khỏi tổng hiệu lực khi có căn cứ bác bỏ vi phạm hoặc phát hiện kết luận ban đầu thiếu căn cứ. Giữ lịch sử quyết định. |

- Thiếu ảnh bổ sung không chặn gửi kháng cáo. Tài xế có thể dẫn ảnh hoặc mốc
  bàn giao đã lưu. Nếu sau khi xem lại cả hai bên vẫn còn đủ căn cứ xác nhận
  vi phạm, CSKH giữ kết luận và nêu lý do. Việc tài xế thiếu chứng cứ phản bác
  không thay thế được căn cứ xác nhận vi phạm ban đầu.
- Mỗi lần xem xét có một kháng cáo đang mở cho cùng quyết định. Gửi lại do lỗi
  mạng truy cập kháng cáo đã tạo. Lỗi gửi giữ nội dung đã nhập để thử lại.
- Sau khi xử lý, hệ thống gửi thông báo **Đã gỡ vi phạm** hoặc **Giữ nguyên vi
  phạm**. Tài xế mở lại được kết quả và lý do trong **Điểm vi phạm** sau khi
  đọc thông báo. Điểm đã gỡ không tính vào tổng điểm, lịch sử ghi rõ đã gỡ.
- Nếu kết quả kháng cáo bác bỏ trách nhiệm làm căn cứ cho khoản bồi hoàn đã
  ghi, người có quyền thực hiện bút toán điều chỉnh liên kết giao dịch gốc.
  Hồ sơ thể hiện trạng thái xử lý ví. Khoản đã chi cho khách cần đối soát riêng,
  việc gỡ điểm không tự trừ tiền của khách. Điểm hết hiệu lực vẫn tra cứu được
  và có thể xem xét kháng cáo khi bút toán bồi hoàn liên quan còn cần xử lý.

## 8. Thiết kế thị giác và trạng thái biên

- Dùng `AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius` từ package chung:
  nền `bgLight`, surface `bgCard`, chữ navy, một CTA accent. Không đổi theme toàn app.
- Icon rounded đồng bộ; trạng thái có chữ, không chỉ phân biệt bằng màu đỏ/xanh.
- Desktop: nội dung tối đa khoảng 1280dp; chi tiết hai cột theo không gian thực
  còn lại sau sidebar. Panel thao tác khoảng 320dp, phần chứng cứ chiếm phần còn lại.
- Dưới khoảng 1000dp vùng nội dung: một cột, panel xử lý đặt sau đánh giá gốc;
  danh sách thành card, filter wrap. Không ép bảng cuộn ngang để đọc nhận xét.
- Mọi nội dung cuộn được khi màn hình thấp hoặc chữ 160%; target ít nhất 48dp,
  focus bàn phím rõ, thứ tự đọc đánh giá → đối chiếu → kết luận.
- Loading dùng skeleton; rỗng có “Không có đánh giá cần xử lý”; lọc rỗng có Bỏ bộ lọc.
- Lỗi tải lần đầu có Thử lại. Lỗi refresh giữ dữ liệu cũ và ghi trạng thái chưa cập nhật.
- Lỗi lưu giữ form và nội dung đang nhập. Người khác đã xử lý thì hiển thị xung đột,
  yêu cầu tải trạng thái mới trước khi tiếp tục, không ghi đè quyết định.
- Không có quyền hoặc hồ sơ không còn truy cập được: thông báo rõ và quay lại danh sách.
- Đang nhập mà rời trang: cảnh báo mất nội dung; không hiển thị kết luận thành công
  nếu server chưa xác nhận.

## 9. Hướng tái sử dụng dữ liệu khi triển khai

Đây là định hướng thiết kế, chưa phải schema/migration được thực thi.

- `reviews` giữ đánh giá gốc; ưu tiên liên kết một hồ sơ `support_tickets` theo
  review thay vì tạo bảng chỉ cho tab quản lý.
- `case_messages` giữ trao đổi và ghi chú nội bộ, theo visibility hiện có.
  Phải kiểm tra mô hình người tham gia trước khi mở kênh thứ hai. Nếu cần hai
  ticket để bảo vệ hội thoại, liên kết chúng vào cùng hồ sơ review và chỉ có
  một kết luận nghiệp vụ có hiệu lực; không tạo hai lần điểm.
- Tái sử dụng dữ liệu đơn, bằng chứng, nhật ký, thông báo và sổ điểm hiện có
  sau khi kiểm tra schema thực tế. Không coi `risk_report_evidence` là kho
  ảnh chung cho review nếu không có risk report liên quan.
- Liên kết kháng cáo với quyết định vi phạm và các ảnh gốc trong
  `order_delivery_proofs`. Tài xế chỉ mở được kháng cáo và bằng chứng được
  phép xem của mình. CSKH nhận ảnh bổ sung qua cơ chế bằng chứng riêng tư hiện
  có nếu đáp ứng đúng quyền hồ sơ. Dùng tham chiếu ảnh đã lưu thay vì sao chép
  file. Tái sử dụng thông báo trong app để mở chi tiết quyết định/kháng cáo.
- `support_tickets` tiếp tục giữ hội thoại riêng với mỗi bên. Quyết định và
  lịch sử kháng cáo dùng bảng trong schema riêng vì quyền xem và vòng đời khác
  với hội thoại, đồng thời phải liên kết một quyết định duy nhất với đánh giá
  và bút toán ví.
- Nhận xử lý, kết luận và quyết định điểm cần atomic, chống lặp, kiểm tra vai trò
  và xung đột tại server; không chỉ vô hiệu nút trên UI.
- Dùng sổ `driver_wallet_transactions` để ghi nợ bằng biến động số dư khả dụng
  và `customer_wallet_transactions` để ghi có khi thực chi. Đây là giao dịch
  bồi hoàn hàng, ghi riêng với phí nền tảng, COD và tiền giữ. Repository đã hỗ
  trợ số dư khả dụng âm để thu phí và có `risk_credit` trong luồng bàn giao sự cố.
  Hai luồng đó là cơ sở tái sử dụng sổ ví, còn bồi hoàn từ hồ sơ đánh giá cần
  nghiệp vụ ghi nợ và đối soát riêng. Mỗi lần quyết toán cần khóa theo đơn và ví,
  có mã chống trùng theo tổn thất và mã giao dịch để đối soát số tiền, căn cứ,
  người duyệt, tài xế và ví nhận.
- Triển khai sau duyệt cần migration lưu repo, kiểm tra quyền và test tập trung.
  Không yêu cầu dịch vụ, secrets hay pipeline R2 mới trong bản thiết kế.
- Đề xuất rollout nhận đánh giá mới từ thời điểm bật tính năng; dữ liệu cũ chỉ
  tra cứu, chưa tự tạo hàng loạt hồ sơ hoặc điểm hồi tố.

## 10. Tiêu chí nghiệm thu khi triển khai

1. Đánh giá 1–3 sao xuất hiện đúng chiều, một hồ sơ duy nhất khi gửi lại. 4–5 sao nằm ngoài hàng đợi.
2. Nhận/chuyển xử lý và kết luận đồng thời không ghi đè hoặc cộng điểm hai lần.
3. CSKH tra cứu được đánh giá nguyên văn, đơn, bằng chứng và liên hệ đúng người.
4. Khách/tài xế không thấy ghi chú nội bộ hay hội thoại của bên còn lại.
5. Kết luận bắt buộc có căn cứ; mọi quyết định điểm có lịch sử trước/sau.
6. Sau 14 ngày điểm không còn hiệu lực; mở lại không gia hạn điểm.
7. Sao trung bình và nội dung gốc không đổi sau xử lý; không tự khóa tài khoản.
8. Chỉ nghi mất hàng hoặc chưa đủ căn cứ thì chưa ghi nợ. Xác minh mất 150.000 ₫
   với ví 50.000 ₫, chưa có bù trừ, cho kết quả −100.000 ₫ và một bút toán ghi nợ.
9. Đối chiếu tiền giữ/COD và khoản đã chi cho cùng tổn thất. Hồ sơ Sự cố song song,
   gửi lại yêu cầu hoặc mở lại hồ sơ không tạo thêm bút toán cho cùng quyết định.
10. Hồ sơ hiển thị chính xác trạng thái chi trả. Tài xế có ví âm vẫn hoàn thành
    đơn đang giao, nạp bù hoặc được ghi có và chỉ nhận đơn mới khi đủ số dư yêu cầu.
11. Kiểm tra danh sách, detail, form tại desktop 1440×900, laptop thấp 1280×600,
   mobile 390×844 và chữ 160%, gồm loading/rỗng/lỗi/xung đột/quyền truy cập.
12. Cả bước lấy và giao hàng có hướng dẫn riêng. Tài xế xem trước và chụp lại
    được. CSKH tìm được đúng ảnh của đơn và mốc bàn giao trong hồ sơ kháng cáo.
13. Thông báo vi phạm mở đúng hồ sơ tài xế. Tài xế kháng cáo được bằng ảnh cũ,
    ảnh bổ sung hoặc lý do đề nghị đối chiếu. Tài khoản khác không xem hồ sơ đó.
14. Giữ hay gỡ đều có lý do và thông báo. Gỡ cập nhật tổng điểm, giữ lịch sử và
    xử lý bút toán liên quan đúng một lần khi kết luận trách nhiệm bị thay đổi.

## 11. Các lựa chọn cần duyệt trước khi triển khai

- Ngưỡng **1–3 sao** và ví được ghi âm khi bồi hoàn thiếu số dư đã cập nhật theo
  yêu cầu. Bồi hoàn chỉ áp dụng sau khi xác minh tổn thất và trách nhiệm.
- Cần chốt nền tảng ứng phần thiếu để trả đủ ngay hay chi trả theo số đã thu.
- Hư hỏng/mất một phần, giới hạn bồi hoàn và người có quyền xác nhận ghi nợ là
  các đề xuất cần duyệt cùng chính sách mức điểm vi phạm.

Wireframe minh họa luồng. Xem tài liệu bàn giao để đối chiếu giao diện và
nghiệp vụ được triển khai.
