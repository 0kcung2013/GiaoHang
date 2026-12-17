# Báo cáo kiểm toán độc lập LightGBM dự đoán ETA — 17/12/2026

Phạm vi: giai đoạn 1 theo `YEU_CAU_KIEM_TOAN_LIGHTGBM_ETA.md`. Không sửa mã vận
hành, mô hình, dữ liệu gốc, Supabase hay Word. Mã kiểm tra nằm ở
`experiments/eta_audit/`, kết quả ở `output/eta_audit_2026_12_17/`.

## Kết luận ngắn

1. **Kiến trúc đáng giữ, nhưng chưa có bằng chứng về độ chính xác.** Luồng OSRM →
   chia đoạn → vận tốc từng đoạn → `T = Σ dᵢ/vᵢ × 60` → tô màu và mô phỏng là thiết
   kế hợp lý, dễ giải thích. Tuy vậy, hiện chưa có con số nào đo được độ chính xác
   của nó so với giao thông thật.
2. **LightGBM hiện chỉ học lại công thức sinh nhãn.** Nhãn bằng một hàm tất định
   của chính 8 đặc trưng, cộng nhiễu N(0; 0,35). MAE kiểm thử 0,290 km/h gần bằng
   mức sàn của nhiễu (0,279 km/h). So với công thức chưa cộng nhiễu, sai lệch chỉ
   còn 0,077 km/h. Trên 160 chặng OSRM, thời gian từ LightGBM chênh với thời gian
   tính thẳng bằng công thức trung bình 0,48 giây/chặng, tối đa 2,1 giây.
3. **Không con số so sánh với OSRM nào hiện có dùng được làm bằng chứng.** Thời
   gian tham chiếu đến từ một bộ mô phỏng thứ hai (`simulator.py`), lấy chính thời
   gian OSRM nhân hệ số rồi cộng phạt. OSRM ngắn hơn tham chiếu ở cả 160/160
   trường hợp, vì tham chiếu luôn bằng 1,08–2,36 lần OSRM. Một đối chứng tầm
   thường "OSRM × hệ số theo khung giờ" có MAE 49,8 giây, thấp hơn LightGBM theo
   đoạn (207,6 giây) khoảng bốn lần. Chỉ cần đổi ba hệ số giả định của bộ tham
   chiếu, tỷ lệ "thay đổi MAE so với OSRM" đã dao động từ −56,5% đến +658%.
4. **Cả ba con số 77,43%, +8,04% và −44,56% đều cần bỏ khỏi báo cáo** với vai trò
   thước đo hiệu quả. Con số 77,43% thuộc một mô hình khác: mô hình này học trên 28
   tuyến của chính bộ 40 tuyến, chỉ có 112 mẫu, với nhãn lấy từ cùng công thức
   tham chiếu. Con số +8,04% có khoảng tin cậy 95% theo tuyến là [−8,0; +12,9] giây,
   chứa 0. Con số −44,56% chỉ là kết quả thăm dò sau khi đã xem dữ liệu.
5. **Có thể xử lý mà không làm lại hệ thống.** Phần lớn việc cần làm thuộc khâu
   đánh giá và cách trình bày: định nghĩa lại câu hỏi nghiên cứu, thêm đối chứng
   đúng và có một tập xác nhận cuối chưa từng xem. Nếu muốn tuyên bố về độ chính
   xác thực tế, cần thêm một lượng nhỏ thời gian di chuyển đo thật (xem mục 6–8).

## 1. Kiến trúc thực tế

```mermaid
flowchart LR
  PBF[Geofabrik vietnam-latest.osm.pbf<br/>replication 2026-10-11T20:21Z] --> G[osm_routes.py<br/>đồ thị 594.603 nút, 1.219.059 cạnh có hướng<br/>bbox 10,65–10,95 / 106,5–106,9]
  PBF --> N[extract_speed_roads.py<br/>byte thuộc tính nút: lớp đường, độ cong, giao lộ, đèn]
  G --> R[2.400 tuyến Dijkstra ngoại tuyến]
  R --> H[80 tuyến giữ riêng]
  N & G --> S[train_segment_speed.py<br/>18.000 cạnh × 12 mẫu<br/>nhãn = expected() + N 0;0,35]
  S --> M[LightGBM hcm_synthetic_segment_speed_v2<br/>360 cây, 31 lá]
  M --> E[delivery_eta_sim_*.mjs<br/>Edge Functions accept-driver-order v26, refresh-order-eta v24]
  OSRM[router.project-osrm.org<br/>profile driving] --> E
  E -->|ngoài bbox hoặc lỗi| F[OSRM duration → 25 km/h]
  E --> P[speed_profile + travel_minutes]
  PK[LightGBM lấy hàng pickup_lgbm_unified_v1<br/>hoặc mặc định 5 phút] --> V[ETA v11 = chặng đến lấy + lấy hàng + chặng giao]
  P --> V --> DB[(orders.delivery_eta)]
  DB --> APP[Flutter: màu tuyến, xe mô phỏng demo, ETA]
  SIM[simulator.py v1<br/>OSRM × hệ số + phạt rẽ/đèn/giao lộ] -.->|chỉ để đánh giá| EV[40 tuyến × 4 thời điểm]
```

Những điểm đã xác minh:

- **Một mô hình di chuyển cho đơn thường và đơn demo.** Trong mã cục bộ,
  `delivery_eta_predictors.mjs` chỉ còn hàm dự đoán lấy hàng. Còn
  `delivery_eta.mjs:89-101` gọi `buildRouteSpeedProfile` cho mọi đơn; đơn demo chỉ
  khác ở mốc giờ cố định 12:00 hoặc 18:00 ngày 16/12/2020, một thứ Tư
  (`delivery_eta_speed_profile.mjs:2-5`). Trong commit HEAD, đơn demo còn dùng
  `TravelDurationModel` (mô hình dự đoán trực tiếp). Thay đổi này chưa được commit.
- **Phiên bản đã triển khai.** Supabase báo `accept-driver-order` v26 và
  `refresh-order-eta` v24 đang ACTIVE, có bật JWT. Kiểm toán không tải mã nguồn đã
  triển khai về (gói dữ liệu khoảng 6 MB), nên chưa so được từng byte với mã cục
  bộ. Đến thời điểm truy vấn chưa có đơn nào ghi ETA `version = 11`, nghĩa là đường
  chạy v11 chưa có bằng chứng từ dữ liệu vận hành.
- **Đơn thường thực tế hầu như không dùng LightGBM.** Có 4/33 snapshot đơn thường
  v10 dùng AI. 29/33 đơn có điểm đầu hoặc cuối nằm ngoài bbox huấn luyện (vĩ độ
  trung bình khoảng 11,01, khu vực Bình Dương) nên rơi về thời gian OSRM
  (`fallback_reason = outside_training_area`). Toàn bộ 11 đơn demo off_peak v10
  dùng AI.
- **ETA, màu tuyến và xe mô phỏng dùng cùng một `speed_profile`.** Phía máy chủ,
  `travel_minutes` là tổng thời gian các đoạn (`delivery_eta_sim_profile.mjs:29`).
  Flutter đọc profile từ snapshot của đơn (`tracking_map.dart`,
  `driver_navigation_screen.dart`). Bản xem trước khi đặt đơn dùng bản port sang
  Dart (`core/ml/eta_simulation/profile.dart`). Tệp parity ngày 13/10 có tồn tại,
  nhưng kiểm toán này chưa chạy lại kiểm tra parity Dart.
- **Mô hình lấy hàng và ETA v11 không bị thay đổi.** Ngoài phạm vi kiểm toán, chỉ
  ghi nhận cách tổng hợp: `total = 0 + chặng đến lấy + lấy hàng + chặng giao`, còn
  thời gian bàn giao 5 phút chỉ dùng khi tính hạn hoàn thành.

## 2. Nguồn gốc và chất lượng dữ liệu từng trường

| Trường | Nguồn | Đơn vị | Cách tính | Khi thiếu | Lúc huấn luyện và lúc triển khai |
|---|---|---|---|---|---|
| Mạng đường | OSM Geofabrik (ODbL), sha256 `d954e0…`, replication 11/10/2026 | – | Lấy cạnh `highway` thuộc 13 loại, bỏ motorway, `access=no/private`, `motorcycle=no` | – | Đồ thị ngoại tuyến không xét cấm rẽ (`provenance.json`); OSRM thật có xét |
| `road_class` | OSM `highway` → 0/1/2; `width ≤ 3,5` → 0 | nhãn | Lớp của nút là lớp lớn nhất của các way đi qua; lớp của đoạn là min của hai nút | Huấn luyện dùng lớp của cạnh. Triển khai dùng vận tốc annotation OSRM (`<20`, `<35`) hoặc tỷ lệ đường nhỏ theo ô | Lệch phân bố: huấn luyện chia đều mỗi lớp 33%, còn trên 40 tuyến OSRM lớp 2 chiếm 86% chiều dài |
| `bend` | Góc giữa ba nút liên tiếp trong cùng way, chia 4 mức | 0–1 | max của hai nút / 3 | 0 | Như nhau |
| `junction` | Bậc nút ≥ 3, đếm theo đoạn way | 0; 0,5; 1 | Trung bình hai nút | 0 | Như nhau. Đây là xấp xỉ, chưa phải nút giao được kiểm chứng |
| `signal` | Nút có `highway=traffic_signals` | 0/1 | max của hai nút | 0 (OSM thiếu thì coi như không có đèn) | Như nhau. Độ phủ tag đèn trong OSM chưa được đo |
| `peak` | Công thức hai đỉnh Gauss (7,8 h; 17,5 h), cuối tuần × 0,65 | 0–1 | Giờ làm tròn xuống bội 15 phút | – | Như nhau. Đây là giả định, không phải số đo |
| `weekend` | Lịch | 0/1 | – | – | Thừa: đã nằm sẵn trong `peak`; độ quan trọng (gain) chỉ 58 |
| `road_variation` | **Hàm băm tọa độ** theo ô 0,002° | 0–1 | `(x·73856093 + y·19349663) mod 1009 / 1008` | – | Là số giả ngẫu nhiên theo vị trí, không phải thuộc tính quan sát được. Báo cáo không nên gọi là "biến thiên theo vị trí" như một dữ kiện |
| `turn_intensity` | Huấn luyện: **gán theo số thứ tự mẫu** `[0×6; 0,15…1]`. Triển khai: tính từ góc rẽ trên hình học tuyến OSRM | 0–1 | – | – | Lệch giữa huấn luyện và triển khai: huấn luyện 50% bằng 0, triển khai 87% chiều dài bằng 0. Huấn luyện không gắn với hình học thật |
| `speed_kmh` (nhãn) | `expected()` + N(0; 0,35), cắt về 15–50 | km/h | `train_segment_speed.py:54-61` | – | **Mô phỏng 100%**, không có quan sát nào |
| Thời gian tham chiếu 40 tuyến | `simulator.py` v1 trên phản hồi OSRM lưu sẵn | giây | `OSRM × (0,98 + 0,1m + p(0,35 + 0,35m))` + phạt rẽ, đèn, giao lộ; cuối tuần × 0,48 | – | Khác hẳn quy luật sinh nhãn vận tốc |
| Thời gian OSRM | router.project-osrm.org, profile `driving` (ô tô) | giây | – | Rơi về 25 km/h | Không phải profile xe máy |
| Maxspeed OSM | OSM | km/h | Chỉ dùng trong đồ thị ngoại tuyến | – | Mô hình vận tốc không dùng |

Ba bộ tuyến cần phân biệt:

- **80 tuyến giữ riêng.** Sinh ngoại tuyến bằng Dijkstra trên đồ thị OSM, loại mọi
  cạnh của chúng khỏi tập học. Nhãn tính bằng `expected()`, cùng công thức với nhãn
  vận tốc. Bộ này chỉ kiểm tra khả năng tái tạo công thức (MAE 0,38 giây/chặng).
- **40 tuyến OSRM.** Lấy cặp điểm đầu–cuối từ tập kiểm thử của mô hình trực tiếp
  cũ, gọi OSRM thật, nhãn tính bằng `simulator.py`. Đây là một "thế giới" mô phỏng
  khác.
- **Hành trình thực đo: không có.**

## 3. Danh sách vấn đề theo mức độ nghiêm trọng

### Nghiêm trọng (phải sửa trước khi bảo vệ kết luận định lượng)

**N1. Đánh giá so với OSRM thực chất đo độ khớp giữa hai công thức tự đặt.**
Tham chiếu bằng 1,08–2,36 lần OSRM, nên OSRM thua ở cả 160/160 trường hợp. Đối
chứng `osrm_x_slot_loro` chỉ dùng thời gian OSRM và khung giờ, với hệ số hiệu chỉnh
leave-one-route-out. Đối chứng này đạt MAE 49,8 giây, so với 207,6 giây của
LightGBM. Trên 11 tuyến của bản v4, con số tương ứng là 10,5 và 56,6 giây
(`controls_summary.csv`). Ba hệ số giả định gồm phần cao điểm của thời gian chạy,
phần phạt dừng và hệ số cuối tuần quyết định toàn bộ kết luận. Trên 40 tuyến, tỷ
lệ dao động từ −56,5% đến +658%; trên 11 tuyến từ +4,8% đến +257,5%
(`reference_sensitivity.csv`). *Tác động:* mọi tỷ lệ "giảm hoặc tăng MAE so với
OSRM" phản ánh giả định của bộ tham chiếu chứ không phản ánh chất lượng mô hình.

**N2. LightGBM không tạo thêm giá trị so với công thức sinh nhãn.** Nhãn là
f(đặc trưng) cộng nhiễu độc lập, không có yếu tố ẩn nào cần học. Mô hình đạt tới
mức sàn của nhiễu (0,290 so với 0,279 km/h) và chỉ lệch công thức 0,077 km/h. Trên
40 tuyến, "dùng công thức trực tiếp" và "dùng LightGBM" cho MAE lần lượt 207,70 và
207,62 giây. *Tác động:* không thể lập luận "LightGBM học được quy luật giao
thông". Lập luận trung thực duy nhất là LightGBM xấp xỉ được một hàm đã biết và
chạy được trong hệ thống.

**N3. Con số 77,43% không thuộc mô hình mặc định và không độc lập.**
`experiments/eta_pickup/train_travel.py` huấn luyện mô hình trực tiếp 4 đặc trưng
(phút OSRM, km, phút trong ngày, cuối tuần) trên 28 tuyến (112 mẫu), xác thực trên
6 tuyến và kiểm thử trên 6 tuyến (24 trường hợp, `travel_benchmark.json`). Cả ba
phần đều lấy từ cùng bộ 40 tuyến. Nhãn là `simulator.py`, trong đó thành phần
chính là phút OSRM nhân hệ số theo giờ, nên mô hình gần như chỉ cần học hệ số đó.
Mô hình này chỉ chạy cho đơn demo trong commit HEAD và đã bị bỏ trong mã cục bộ.
Nhận xét của giảng viên là đúng.

**N4. Không có dữ liệu thời gian di chuyển quan sát được.** Mọi tham số 23 / 37,5 /
48 km/h, 6 / 9 / 13, 2,5, 1,2, 0,35, khoảng 15–50, hệ số cuối tuần 0,65 và 0,48,
cùng các hệ số của `simulator.py`, đều không có nguồn trích dẫn trong repository.
Tìm kiếm trong `docs/` và `experiments/` không thấy căn cứ nào, và chính mã ghi chú
*"Coefficients define a demo, not measured Vietnamese motorcycle behavior"*
(`simulator.py:14`). Đây là giả định. Ngoài ra, OSRM công cộng dùng profile ô tô
chứ không phải xe máy.

### Cao

**C1. Lọc 29 tuyến sau khi đã xem kết quả là thiên lệch chọn mẫu, và lý do lọc
không đúng bản chất.** Với nhãn chỉ phụ thuộc đặc trưng, mã cạnh OSM không phải
kênh rò rỉ thông tin. Bằng chứng: bỏ 141 + 39 cạnh rồi huấn luyện lại chỉ làm dự
đoán thay đổi tối đa 1,25 giây (`AUDIT_ISOLATION.md`). Việc lọc vô tình giữ lại
các tuyến ngắn (trung bình 0,52 km so với 8,75 km) vì tuyến dài dễ trùng cạnh hơn.
Kết quả +8,04% có khoảng tin cậy bootstrap theo tuyến là [−8,0; +12,9] giây, tức
không phân biệt được với 0. *Đây là chỗ chính yêu cầu kiểm toán diễn đạt chưa
đúng:* mục 4.2 và 6.5 coi trùng cạnh là rò rỉ chính. Thực ra rò rỉ chính là việc
bộ đánh giá và bộ sinh nhãn chia sẻ giả định, và OSRM vừa là đối chứng vừa nằm
trong tham chiếu (N1).

**C2. Ngưỡng 15 km/h không phải nguyên nhân chính gây sai số ở chặng ngắn.**
Thả ngưỡng dưới của công thức từ 15 xuống 1 km/h chỉ đổi MAE từ 207,6 xuống 206,8
giây. Có 32/160 trường hợp (26/44 trong v4) có vận tốc trung bình tham chiếu dưới
15 km/h. Nguyên nhân là `simulator.py` cộng thời gian dừng cố định theo mỗi km rẽ,
đèn và giao lộ, trong khi mô hình vận tốc không có thành phần "thời gian chờ" nào.
Sai số đến từ cấu trúc mô hình, không phải từ việc cắt ngưỡng; hạ ngưỡng sẽ không
giải quyết được. Ở đây cần phân biệt **vận tốc khi xe đang chạy** với **vận tốc
hành trình trung bình, có tính thời gian dừng**.

**C3. Đơn thường ngoài vùng hộp 10,65–10,95 / 106,5–106,9 không dùng mô hình.**
Số liệu ở mục 1 cho thấy phần lớn đơn thử nghiệm thực tế nằm ngoài vùng này. Nhãn
`travel_duration_source: 'segment_speed_lightgbm_v1'` trong khi mô hình là v2 là
sai lệch tên nhỏ, nhưng dễ gây hiểu nhầm khi đối chiếu.

### Trung bình

- **TB1. Dùng đi dùng lại bộ 40 tuyến** cho benchmark v1, huấn luyện và kiểm thử
  mô hình trực tiếp, đánh giá v4 và thử nghiệm tách cạnh. Không còn tập xác nhận
  cuối chưa từng xem.
- **TB2. Lệch phân bố giữa huấn luyện và triển khai** ở `turn_intensity` và
  `road_class` (mục 2). Có thêm đường dự phòng của lớp đường từ annotation OSRM,
  vốn không xuất hiện khi huấn luyện.
- **TB3. Đơn vị độc lập là tuyến, không phải trường hợp.** 160 trường hợp chỉ là
  40 tuyến, 44 trường hợp chỉ là 11 tuyến. Các tuyến có thể chung đoạn, nên khoảng
  tin cậy bootstrap theo tuyến vẫn còn lạc quan.
- **TB4. `road_variation` là số giả ngẫu nhiên do mã sinh ra**, không phải đặc
  điểm đường.

### Thấp

- Đặc trưng `weekend` thừa.
- Không dùng tag `maxspeed` và `oneway` của OSM cho mô hình vận tốc.
- Độ phủ tag `traffic_signals` trong OSM tại TP.HCM chưa được đo.
- Mô hình lấy hàng (ngoài phạm vi): 12 lượt kiểm thử dao động ±0,5 phút quanh một
  hằng số cho mỗi kho, nên bước làm tròn chi phối kết quả. Báo cáo đã tự nêu điểm
  này.

## 4. Cơ sở khoa học, tính nhất quán, khả năng kiểm chứng

- **Phần mềm:** nhất quán. Python, JS và Dart cho cùng dự đoán; ETA, màu tuyến và
  xe mô phỏng dùng cùng profile; có đường dự phòng rõ ràng. Đây là bằng chứng phần
  mềm chạy đúng, **không** phải bằng chứng mô hình dự đoán chính xác (nguyên tắc
  9.10).
- **Học máy:** quy trình tách tập theo cạnh và chọn mô hình bằng tập xác thực là
  đúng thủ tục. Nhưng bài toán là học lại một hàm tất định đã biết, nên kết quả
  kiểm thử vận tốc chỉ chứng minh khả năng xấp xỉ hàm.
- **Giao thông:** chưa có căn cứ. Vận tốc cơ sở, mức giảm giờ cao điểm và thời gian
  trễ ở đèn hay giao lộ là giả định. Theo lý thuyết đường đô thị (HCM 7th ed.,
  TRB 2022), thời gian chặng gồm thời gian chạy cộng trễ tại nút giao. Mô hình
  "chỉ có vận tốc" như hiện nay thiếu thành phần thứ hai.
- **Kiểm chứng:** hiện không thể kiểm chứng độ chính xác thực tế. Điều có thể kiểm
  chứng là tính nội tại nhất quán và độ nhạy của kết luận với giả định.

## 5. So sánh phương án (cùng tiêu chí)

| Phương án | Giá trị nghiên cứu | Dữ liệu | Triển khai | Rủi ro | Công sức |
|---|---|---|---|---|---|
| A. Giữ nguyên, chỉ sửa câu chữ | Thấp: LightGBM bằng công thức | Có sẵn | Không đổi | Hội đồng hỏi "sao không dùng công thức?" | Rất thấp |
| B. Phương án của bạn (mục 7): OSM thật, chỉ giả lập vận tốc | Thấp–trung bình: vẫn học lại giả định | Có sẵn | Không đổi | Nếu không có thêm gì thì giống A; nếu ẩn bớt biến khỏi mô hình thì sinh ra phần "cần học" giả tạo | Thấp |
| C. **B + một ít dữ liệu đo thật để hiệu chỉnh và đánh giá** (khuyến nghị) | Trung bình: có một kết luận kiểm chứng được | 30–60 chặng tự bấm giờ (không lấy từ GPS ứng dụng) và/hoặc UTraffic để kiểm tra phân bố | Không đổi kiến trúc; có thể chỉ đổi tham số | Mẫu nhỏ, cần trình bày khoảng tin cậy | Trung bình |
| D. Huấn luyện trên UTraffic | Trung bình nếu dữ liệu tốt | 2020–2021; trung vị 5 nhãn/đoạn; đơn vị suy luận; tệp gốc **không còn trong `data/`** | Cần ghép UTraffic với OSM | Lần trước đã thất bại: dự đoán dồn về giữa, không thắng hằng số 25 km/h theo đoạn, khoảng tin cậy chứa 0 | Cao |
| E. Thêm thành phần trễ tại nút giao vào mô hình | Trung bình | Giả định | Phải thay hợp đồng mô hình | Vẫn là giả định | Trung bình; **cần duyệt riêng** vì đổi mô hình di chuyển |

## 6. Khuyến nghị

**Chọn phương án C**: giữ kiến trúc vận tốc từng đoạn và thay đổi cách đặt câu hỏi
nghiên cứu:

- Không tuyên bố "LightGBM giảm X% sai số so với OSRM".
- Nêu đóng góp thực tế: (1) một pipeline tái lập được, từ OSM đến profile vận tốc
  dùng chung cho ETA, bản đồ màu và mô phỏng; (2) LightGBM xấp xỉ được quy luật
  vận tốc với sai số ở mức nhiễu, chạy trên máy chủ và thiết bị có kiểm tra
  parity; (3) phân tích độ nhạy cho thấy kết luận phụ thuộc vào giả định; (4) một
  phép đo nhỏ trên chặng thật, nếu làm, được báo cáo kèm khoảng tin cậy.
- Ghi rõ giới hạn: nhãn mô phỏng, OSRM profile ô tô, vùng hỗ trợ hẹp, chưa có
  thành phần thời gian chờ.

**Bằng chứng có thể làm thay đổi kết luận:**

- Nếu có dữ liệu đo thật cho thấy profile vận tốc theo giờ thắng "OSRM × hệ số
  khung giờ" và "vận tốc trung bình theo lớp đường × giờ" trên tập xác nhận chốt
  trước, phương án đáng được trình bày như một đóng góp dự đoán.
- Nếu dữ liệu thật cho thấy OSRM không hiệu chỉnh đã đủ tốt, nên trình bày LightGBM
  như một công cụ minh họa, không phải công cụ cải thiện ETA.

**Về phương án của bạn ở mục 7:**

- *Ưu điểm:* tận dụng dữ liệu bản đồ thật, minh bạch nguồn và tái lập được.
- *Nhược điểm cốt lõi:* nếu vận tốc mô phỏng là hàm của chính các đặc trưng đưa
  vào mô hình, LightGBM sẽ luôn chỉ học lại hàm đó (N2). Muốn mô hình có "việc"
  thật thì nhãn phải chứa thông tin không suy ra được từ công thức. Thông tin đó
  chỉ đến từ quan sát, chẳng hạn chặng bấm giờ hoặc UTraffic. Cố tình giấu bớt biến
  khỏi mô hình thì chỉ tạo ra bài toán giả.
- *Thời gian di chuyển "suy ra từ vận tốc tham chiếu":* đúng về mặt hình thức.
  Nhưng khi tham chiếu cũng sinh từ cùng công thức thì phép so sánh mất tính độc
  lập.

**Về UTraffic.** Dữ liệu này đã ngừng dùng vì đánh giá ngày 12/10 cho thấy:

- MAE vận tốc 16,87 km/h; với nhãn trên 40 km/h, chỉ 4,45% dự đoán vượt 40 km/h.
- Tính trên từng đoạn có trọng số bằng nhau, LightGBM kém hằng số 25 km/h.
- Khoảng tin cậy của lợi thế so với trung bình lịch sử chứa 0.
- Dữ liệu từ 07/2020 đến 04/2021, không liên tục, trung vị 5 nhãn mỗi đoạn.
- Đơn vị km/h chỉ là suy luận; nhà xuất bản không ghi.
- Nhóm BKTraffic (ĐH Bách khoa TP.HCM) cung cấp, giấy phép Kaggle ghi CC0. Data
  card không nêu loại phương tiện hay phương pháp đo.
- Tệp CSV gốc hiện không còn trong `data/hcm_traffic_raw/`; chỉ còn checksum trong
  `output/utraffic_speed/audit/audit.json`.

Nên dùng UTraffic **để kiểm tra miền giá trị và hình dạng theo giờ** của tham số mô
phỏng, ví dụ phân phối vận tốc theo lớp đường và theo giờ, chứ không dùng làm nhãn
huấn luyện chính.

## 7. Thiết kế thực nghiệm tái lập được

**Đã chạy trong kiểm toán.** Không có lệnh nào gọi mạng hay ghi đè dữ liệu gốc.

```powershell
node experiments/eta_audit/replay_segment_eta.mjs
experiments/utraffic_speed/.venv/Scripts/python.exe experiments/eta_audit/controls.py
experiments/utraffic_speed/.venv/Scripts/python.exe experiments/eta_audit/reference_sensitivity.py
```

- **Môi trường:** Node v22.15.0; Python venv với LightGBM 4.7.0, pandas 2.3.3,
  numpy 2.5.1; seed bootstrap 20261217.
- **Đầu vào:** `output/eta_simulation/osrm_predictions.csv`, `osrm_routes/*.json`
  và `segment_ai/{training_speeds,test_predictions}.csv`. Mô hình lấy từ
  `delivery_eta_sim_data.mjs` (v2).
- **Đầu ra:** `output/eta_audit_2026_12_17/{replay_profiles.json,
  controls_summary.csv, controls_cases.csv, controls_extra.json,
  reference_sensitivity.csv}`.
- **Kiểm tra chéo:** mã tự xác nhận 160 tham chiếu khớp `simulator.py` với sai
  lệch dưới 10⁻⁶ giây, và thời gian OSRM khớp CSV.
- **Truy vấn Supabase (chỉ đọc):** danh sách Edge Functions và thống kê
  `orders.delivery_eta` theo phiên bản và đường dự phòng.

**Chưa xác minh:**

- Mã đã triển khai có giống byte-by-byte với mã cục bộ không.
- Parity Dart.
- Độ phủ tag đèn trong OSM.
- Nguồn gốc bất kỳ tham số nào.

**Quy trình đề xuất cho vòng tiếp theo.** Chốt trước bằng văn bản và commit trước
khi xem kết quả:

1. **Đại lượng đích:** thời gian di chuyển một chặng, từ lúc xe lăn bánh đến lúc
   tới điểm, tính bằng giây. Không gồm lấy hàng hay bàn giao. Chỉ số chính là MAE
   theo tuyến; phụ là MAPE, sai số có dấu và P90.
2. **Chọn tuyến:** phân tầng theo độ dài (≤1, 1–3, 3–5, 5–10, >10 km) × khung giờ
   (07:30, 12:00, 18:00 ngày thường; 18:00 thứ Bảy). Chọn cặp điểm ngẫu nhiên với
   seed mới trong vùng hỗ trợ. Tiêu chí loại chỉ gồm "OSRM không trả tuyến" hoặc
   "ra khỏi vùng". **Không loại theo trùng cạnh.**
3. **Tách tập:** tập phát triển dùng bộ 40 tuyến cũ, được phép xem. Tập xác nhận
   cuối là các tuyến mới, chỉ mở một lần. Nếu đã nhìn vào tập xác nhận thì ghi rõ
   kết quả là thăm dò.
4. **Đối chứng bắt buộc,** chỉ dùng thông tin có tại thời điểm dự đoán: OSRM;
   hằng số 25 km/h; vận tốc trung bình theo lớp đường × bậc cao điểm (bảng tra từ
   tập huấn luyện); OSRM × hệ số khung giờ; công thức gốc không qua LightGBM.
5. **Tham chiếu công bằng:**
   - *Có thể chứng minh:* thứ hạng các phương pháp trên một tham chiếu độc lập.
     Tham chiếu độc lập nghĩa là thời gian bấm giờ thật, không lấy từ GPS ứng
     dụng; việc dùng GPS ứng dụng để đánh giá cần bạn quyết định riêng theo
     AGENTS.md.
   - *Không thể chứng minh:* độ chính xác thực tế từ bất kỳ tham chiếu mô phỏng
     nào.
   - Nếu chỉ có mô phỏng: báo cáo **bảng độ nhạy** thay cho một tỷ lệ duy nhất, và
     không để OSRM nằm trong công thức tham chiếu.
6. **Độ bất định:** bootstrap theo tuyến 10.000 lần. Báo cáo số tuyến độc lập, không
   chỉ số trường hợp.
7. **Độ nhạy tham số:** thay đổi từng tham số ±20–50% theo kiểu one-at-a-time, rồi
   báo cáo khoảng của ETA và của thứ hạng phương pháp.

## 8. Kế hoạch theo thứ tự ưu tiên

| # | Việc | Phạm vi | Nghiệm thu | Điều kiện dừng |
|---|---|---|---|---|
| 1 | Sửa báo cáo Word theo mục 9 | Word (sau khi bạn duyệt) | Không còn tỷ lệ so với OSRM thiếu căn cứ; có bảng giả định và bảng độ nhạy | – |
| 2 | Thêm đối chứng và bảng độ nhạy vào chương 4 | Dùng kết quả kiểm toán này | Bảng gồm 6 phương pháp với khoảng tin cậy theo tuyến | – |
| 3 | Chốt giao thức đánh giá (mục 7) | Tài liệu và script mới | Commit trước khi thu dữ liệu | – |
| 4 | (Tùy chọn) bấm giờ 30–60 chặng thật | Ngoại tuyến | Đủ mẫu ở mỗi tầng độ dài | Nếu không thu được ≥30 chặng thì chỉ trình bày mô phỏng |
| 5 | (Tùy chọn, cần duyệt) hiệu chỉnh tham số theo dữ liệu thật | Thay đổi mô hình | Thắng các đối chứng trên tập xác nhận | Không thắng thì giữ nguyên và báo cáo trung thực |
| 6 | Sửa nhãn `segment_speed_lightgbm_v1`; cân nhắc mở rộng vùng hỗ trợ | Mã vận hành, cần duyệt | – | – |

Không cần làm lại ứng dụng, cơ sở dữ liệu, mô hình lấy hàng hay pipeline GPS/R2.

## 9. Câu hỏi phản biện và cách trả lời trung thực

| Câu hỏi có thể gặp | Trả lời trung thực |
|---|---|
| Nếu đã có công thức vận tốc, LightGBM để làm gì? | Trên dữ liệu hiện tại, LightGBM không thêm độ chính xác so với công thức (chênh 0,077 km/h). Giá trị của nó là khung kỹ thuật: khi có nhãn quan sát, chỉ cần thay nhãn mà không đổi đường chạy. |
| Vì sao bỏ con số 77,43%? | Đó là mô hình khác, học và kiểm thử trên cùng bộ tuyến, với nhãn từ cùng công thức tham chiếu. |
| Mô hình có tốt hơn OSRM không? | Chưa biết. Tỷ lệ phụ thuộc giả định của bộ tham chiếu, dao động từ −56% đến +658%. |
| Vì sao loại 29 tuyến? | Đó là quyết định sau khi đã xem dữ liệu và không cần thiết. Báo cáo mới giữ đủ tuyến và trình bày theo nhóm độ dài. |
| Các tham số lấy từ đâu? | Đều là giả định của kịch bản mô phỏng, được trình bày kèm phân tích độ nhạy. |
| Có kiểm thử trên đơn thật không? | Chưa. Kết quả chỉ có giá trị trong môi trường mô phỏng. |

**Những tuyên bố cần bỏ hoặc sửa khi chưa có bằng chứng:**

- "giảm 77,43%", "giảm 44,56%" và "tăng 8,04%" như thước đo hiệu quả.
- "LightGBM học được quy luật giao thông TP.HCM".
- "biến thiên theo vị trí" như một đặc điểm đường thật.
- Mọi câu ngụ ý ETA đạt độ chính xác trên chuyến thật.
- Câu ở chương 5 về MAE 0,944 / 0,874 phút như một kết luận chính.

## Tài liệu tham khảo

Các trích dẫn này chưa được kiểm tra lại trực tuyến trong phiên kiểm toán. Cần đối
chiếu bản gốc trước khi đưa vào báo cáo.

- Ke G. et al. *LightGBM: A Highly Efficient Gradient Boosting Decision Tree.* NeurIPS 2017.
- Luxen D., Vetter C. *Real-time routing with OpenStreetMap data.* ACM SIGSPATIAL GIS 2011. doi:10.1145/2093973.2094062
- Wang Z., Fu K., Ye J. *Learning to Estimate the Travel Time.* KDD 2018. doi:10.1145/3219819.3219900
- Roberts D.R. et al. *Cross-validation strategies for data with temporal, spatial, hierarchical, or phylogenetic structure.* Ecography 40 (2017). doi:10.1111/ecog.02881
- Kapoor S., Narayanan A. *Leakage and the reproducibility crisis in machine-learning-based science.* Patterns 4(9) (2023). doi:10.1016/j.patter.2023.100804
- Transportation Research Board. *Highway Capacity Manual, 7th ed.* (2022): chương về đoạn đường đô thị (thời gian chạy và trễ tại nút giao).
- Bộ GTVT. *Thông tư 38/2024/TT-BGTVT* về tốc độ tối đa cho phép. Đây là tốc độ pháp lý, khác với vận tốc di chuyển quan sát được.
