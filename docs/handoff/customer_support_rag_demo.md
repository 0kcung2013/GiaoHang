# Trợ lý hỗ trợ GiaoHang cho bản demo Chrome

Customer Web có nút **Trợ lý GiaoHang** trong **Hỗ trợ** khi được bật cho demo
cục bộ. Trợ lý dùng bài hỏi đáp hiện có và hướng dẫn hoàn tiền đã đối chiếu
với [chính sách phí sàn](platform_fee_collection.md). Khách có thể mở đoạn
hướng dẫn đã dùng từ mục **Nguồn tham khảo**. Với câu hỏi về một mã đơn, câu hỏi
thiếu căn cứ hoặc khi mô hình lỗi, khách có thể chọn **Chat với CSKH**.

## Chạy trên Windows

Cần Flutter SDK trên `PATH`, Chrome, `llama-server.exe` và một mô hình GGUF
hỗ trợ chat. Mặc định launcher tìm [llama.cpp b6324](https://github.com/ggml-org/llama.cpp/releases/tag/b6324)
bản Windows CPU x64 đã giải nén và mô hình
[Qwen2.5 1.5B Instruct Q4_K_M](https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF)
ở hai đường dẫn dưới đây, tính từ root repository.

```text
.tmp/customer-support-rag/runtime/llama-server.exe
.tmp/customer-support-rag/qwen2.5-1.5b-q4.gguf
```

Từ root, chạy `flutter pub get` nếu workspace chưa cài dependencies, rồi mở
PowerShell và chạy:

```powershell
powershell -ExecutionPolicy Bypass -File tool/run_customer_rag_demo.ps1
```

Nếu đã tải tệp vào thư mục khác, truyền hai đường dẫn qua `-LlamaServer` và
`-ModelPath`. Khi Flutter báo sẵn sàng, mở `http://127.0.0.1:8075` bằng Chrome,
đăng nhập khách hàng rồi chọn **Hỗ trợ → Trợ lý GiaoHang**. Dừng bằng `Ctrl+C`.
Mô hình chạy trên máy. Việc đăng nhập và chat với CSKH tiếp tục dùng backend
hiện có của Customer App.

## Luồng và giới hạn

1. Flutter Web gửi câu hỏi hiện tại đến Dart HTTP server cục bộ ở cổng `8794`.
2. Server chuẩn hóa tiếng Việt có dấu/không dấu, xếp hạng theo mức khớp từ khóa
   có trọng số và chọn tối đa ba bài hướng dẫn. Đây là bước truy xuất của RAG.
3. `llama-server` ở cổng `8795` nhận câu hỏi và các đoạn truy xuất, rồi sinh câu
   trả lời ngắn kèm ID nguồn. API đối chiếu ID với tập nguồn của chính lượt hỏi
   trước khi trả nội dung cho ứng dụng. Kiểm tra ID nguồn giúp giữ căn cứ hiển
   thị, vẫn cần kiểm thử nội dung mô hình diễn đạt.
4. Mỗi lượt hỏi dùng câu hỏi đang gửi. Ba câu gợi ý có thể dùng lại câu trả lời
   đã được mô hình tạo và API đối chiếu nguồn trong phiên server. Lịch sử hiển
   thị chỉ nằm trong phiên màn hình. Trợ lý hướng dẫn nghiệp vụ chung. Chat CSKH dùng để kiểm tra
   tình trạng, tài khoản hoặc xử lý giao dịch và đơn cụ thể.

Tính năng được bật bằng `--dart-define=GIAOHANG_LOCAL_RAG=true`, trên Customer Web
mở qua `localhost` hoặc `127.0.0.1`. Cả hai server chỉ lắng nghe loopback. API
chấp nhận origin ở cổng `8075`, không đọc Supabase, không cần API key hay
migration, không ghi câu hỏi vào log và không lưu hội thoại trợ lý.
`GIAOHANG_RAG_MODEL_PORT` và `GIAOHANG_RAG_MODEL` là tùy chọn cho người chạy
Dart server riêng. Launcher dùng cổng `8795` và alias `giaohang-rag`.

## Kiểm tra và quay video

- Hỏi **Hủy đơn trả trước thì hoàn tiền ở đâu?** một lượt trước khi quay. Khi
  quay, chọn lại câu gợi ý, mở nguồn và so điều kiện hủy
  trước khi lấy hàng cùng ví nhận hoàn.
- Hỏi **Vì sao bản đồ lâu chưa thấy tài xế di chuyển?**. Đối chiếu hướng dẫn
  về GPS, theo dõi và liên hệ.
- Hỏi **Đơn GH-12345 đã hoàn tiền chưa?**. Chọn **Chat với CSKH** để đi vào
  luồng hỗ trợ và kiểm tra đây là một cuộc trao đổi riêng.
- Thử dừng mô hình hoặc API, hỏi lại, rồi kiểm tra trạng thái lỗi và nút thử
  lại. Ghi thời gian thực tế trên máy quay sau khi hỏi thử một lượt.

Chạy `flutter test --no-pub test/support_rag_retrieval_test.dart test/support_rag_test.dart test/help_center_test.dart`
trong `packages/giaohang_mobile` để kiểm tra truy xuất, hợp lệ nguồn, chuyển
CSKH, thử lại và các luồng Hỗ trợ đã có. Nếu gặp lỗi cổng, dừng phiên demo
trước. Xem `model.stderr.log` và `rag.stderr.log` trong `.tmp/customer-support-rag`
khi cần xác định dịch vụ chưa khởi động. Bản demo có thể quay đoạn trợ lý trong
20–30 giây với một câu trả lời có nguồn và một câu chuyển CSKH.
