# Icon hỗ trợ đơn hàng

Bộ icon tạo bằng ImageGen tích hợp với tùy chọn nền trong suốt. Tách từng ô
theo thứ tự từ trái sang phải và từ trên xuống dưới. Giữ tỉ lệ, căn giữa trên
nền trong suốt và xuất WebP 192 × 192 px, riêng `support` là 256 × 256 px.

| Hàng | Trái | Giữa | Phải |
| --- | --- | --- | --- |
| 1 | missing | delay | contact |
| 2 | cargo | payment | other |
| 3 | safety | support | report |

Các tên trên khớp với [thư mục ảnh trong app](../../packages/giaohang_mobile/assets/images/order_help/).
Câu lệnh tạo ảnh gốc được lưu bên dưới để có thể dựng lại cùng phong cách.

```text
Create a single production-ready mobile app icon sprite sheet, square format, transparent background. EXACT 3 by 3 invisible equal grid, 9 individual object icons in row-major order. Each icon centered within its own cell (center coordinates 1/6, 1/2, 5/6 of canvas in each axis), each fits within the middle 72% of the cell with generous TRANSPARENT margins on all sides. No grid lines or tiles. No text, no words, no labels, no numbers or letters.
Beautiful highly polished, exceptionally crisp premium 3D miniature product icons for a Vietnamese parcel delivery app, like a designer iOS emoji collection. Bold simple silhouettes legible at 44px, high contrast saturated glossy enamel and soft matte silicone with defined bevels, precise specular highlights on the upper left, subtle ambient occlusion inside the objects, no ground, no drop shadows. Slightly angled front view. Consistent family, studio lighting and scale, visually rich, refined. Use a clear distinctive dominant hue per object, deep midnight navy as the dark detail.
TOP ROW left to right:
1. A small sealed golden-orange parcel with cream tape and a large blue magnifying glass overlapping its lower right corner (locate missing parcel).
2. A bright cobalt blue round alarm clock with a white face, bold dark navy hands, two small orange bells, NO digits.
3. A tilted emerald green telephone handset with a small red circular badge with a white X at the bottom right (call failed).
MIDDLE ROW left to right:
4. An open coral-orange cardboard box with lifted flaps, a dramatic jagged dark crack in its front face and a small white tape patch (damaged goods).
5. A violet purple wallet with a gold clasp, gold coin and pale lavender card peeking out (payment), no currency symbols.
6. Two overlapping cyan and royal blue speech bubbles, one with three white dots (other questions).
BOTTOM ROW left to right:
7. A rich vermilion red safety shield with a bold white exclamation mark (safety concern).
8. An adorable compact smiling customer support robot head, white shell, glossy dark navy face screen with two glowing cyan eyes, wearing bright orange headset earphones with a microphone. Head only, no body.
9. A yellow-orange folder containing a white incident report with a red alert triangle in front (file a report).
Important: Each is a freestanding cutout, equal visual size. True transparent background with empty gutters and generous outer margin. No backplates, no confetti, no decorative extras. The 3x3 alignment is essential for automatic slicing.
```
