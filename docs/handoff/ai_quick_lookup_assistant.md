# Trợ lý AI tra cứu nhanh (Customer & Driver — Đợt 1 MVP)

Tài liệu bàn giao cho tính năng chatbot AI tra cứu nhanh dùng chung cho
`apps/customer_app` và `apps/driver_app`, triển khai trên Supabase Edge Function
`assistant` kết hợp Gemini Flash (có chế độ fallback không cần key).

## 1. Phạm vi & nguyên tắc nghiệp vụ

- **Chỉ tra cứu và hướng dẫn**: Trợ lý không tự hoàn tiền, không tự miễn/điều
  chỉnh điểm vi phạm, không tự mở khóa tài khoản hay hủy đơn. Mọi thao tác can
  thiệp nghiệp vụ đều chuyển sang CSKH có audit.
- **Bảo vệ phân quyền bằng RLS**: Edge Function xác thực Supabase JWT của người
  dùng (`verify_jwt = true`), tạo client mang chính JWT đó để gọi bảng/RPC hiện
  có. Khách hàng chỉ đọc được đơn/ví của mình; tài xế chỉ đọc được đơn/ví/khóa
  nhận đơn/vi phạm/KYC của mình.
- **Không tạo bảng database mới** ở Đợt 1 MVP. Tái sử dụng `orders`,
  `support_tickets`, `case_messages` và các RPC hiện có:
  - `get_customer_wallet_summary`, `get_customer_wallet_transactions`, `get_business_workspace`
  - `get_driver_wallet_summary`, `get_driver_wallet_transactions`
  - `get_driver_acceptance_state`
  - `list_my_review_violations`
  - `get_my_driver_account_profile`
  - `post_support_ticket_message`
- **Không lộ dữ liệu nhạy cảm**: Tool KYC chỉ đọc trạng thái duyệt, lý do từ
  chối, ngày gửi/duyệt và phương tiện; không đưa số CCCD hay URL ảnh KYC vào
  prompt.

## 2. Thành phần đã triển khai

### Backend (`supabase/functions/assistant/`)
- `index.ts`: Xác thực JWT, giới hạn tốc độ (20 lượt / 60 giây / user trong mỗi
  isolate), kiểm tra vai trò (`customer` / `driver`), định tuyến `action: 'chat'`
  và `action: 'handoff'`.
- `tools.ts`: 6 tool chỉ đọc (`get_order_status`, `get_wallet_summary`,
  `get_driver_acceptance_lock`, `get_driver_violations`, `get_driver_kyc_status`,
  `search_faq`) và hàm `createSupportHandoffTicket` tạo ticket + ghi tóm tắt vào
  `case_messages`.
- `gemini.ts`: Tích hợp Gemini Flash function calling kèm hệ thống chống prompt
  injection. Khi chưa cấu hình `GEMINI_API_KEY` hoặc Gemini gặp lỗi/timeout, tự
  động fallback sang bộ định tuyến ý định theo từ khóa tiếng Việt + trả thẻ dữ
  liệu thật từ 6 tool trên.
- `faq_kb.mjs`: Bộ hỏi đáp & chính sách cố định cho Customer và Driver (có chuẩn
  hóa tiếng Việt không dấu).
- `supabase/config.toml`: Đã bật `[functions.assistant] verify_jwt = true`.

### Mobile dùng chung (`packages/giaohang_mobile/lib/features/assistant/`)
- `screens/assistant_chat_screen.dart`: Màn hình chat hỗ trợ chip gợi ý theo
  vai trò, thẻ dữ liệu trực quan (`order`, `wallet`, `lock`, `violations`, `kyc`,
  `faq`), nút **Theo dõi đơn** (Customer), thử lại khi lỗi và nút **Chuyển CSKH**.
- `widgets/assistant_entry_card.dart`: Thẻ mở Trợ lý AI gắn trong
  `HelpCenterScreen` cho cả Customer và Driver.
- Route `/assistant` trong `core/router.dart` và `core/mobile_route_policy.dart`
  (cho phép truy cập ngay cả khi tài xế đang chờ duyệt KYC hoặc nhân viên doanh
  nghiệp đang chờ lời mời).

## 3. Cấu hình secrets & Deploy (cần vận hành thực hiện)

Không commit giá trị API key vào Git.

1. Đặt secret cho Supabase Edge Function (tùy chọn — nếu chưa đặt, trợ lý vẫn
   chạy ở chế độ fallback dùng 6 tool thật + FAQ cố định):
   ```bash
   supabase secrets set GEMINI_API_KEY="<your-gemini-api-key>"
   # Tùy chọn đổi model (mặc định: gemini-2.5-flash)
   supabase secrets set GEMINI_MODEL="gemini-2.5-flash"
   ```
2. Deploy Edge Function `assistant`:
   ```bash
   supabase functions deploy assistant
   ```

## 4. Kiểm tra

- Test logic FAQ & fallback intent router (Node):
  ```bash
  node --test supabase/functions/assistant/faq_kb_test.mjs
  ```
- Analyze & widget test Flutter tập trung:
  ```bash
  cd packages/giaohang_mobile
  flutter analyze lib/features/assistant lib/features/help_center/screens/help_center_screen.dart lib/core/router.dart lib/core/mobile_route_policy.dart test/assistant_chat_test.dart
  flutter test test/assistant_chat_test.dart test/help_center_test.dart
  ```

## 5. Đợt 2 — RAG trên tài liệu chính sách (`pgvector`) & Ngữ cảnh màn hình

### Database & RLS
- Migration: `supabase/migrations/20261210100336_assistant_policy_rag.sql`
  - Bật extension `vector` trong schema `extensions`.
  - Tạo bảng `public.assistant_policy_chunks` lưu từng đoạn chính sách và vector
    768 chiều (`gemini-embedding-001`), có chỉ mục HNSW (`vector_cosine_ops`).
  - Lý do tạo bảng mới: dữ liệu chunk/vector có vòng đời cập nhật theo tài liệu
    chính sách, phân quyền đọc theo vai trò (`all`/`customer`/`driver`) và cần
    chỉ mục vector độc lập với các bảng nghiệp vụ.
  - Bật RLS chỉ cho phép `SELECT` theo vai trò của `auth.uid()`; không cấp quyền
    ghi cho `anon`/`authenticated`.
  - RPC `public.match_assistant_policy_chunks` dùng `SECURITY INVOKER` để luôn
    áp dụng RLS của người gọi.

### Nạp tài liệu chính sách (`tool/ingest_assistant_policies.mjs`)
- Chỉ đọc danh sách tài liệu hướng dẫn/chính sách cho Customer/Driver trong
  `docs/handoff/` (không nạp tài liệu nội bộ Admin/backup), loại bỏ code block,
  cắt theo tiêu đề Markdown và upsert idempotent theo `(doc_path, section_title)`.
- Kiểm tra cắt chunk cục bộ không cần key:
  ```bash
  node tool/ingest_assistant_policies.mjs --dry-run
  ```
- Nạp vector lên Supabase (sau khi push migration):
  ```cmd
  supabase db push
  set SUPABASE_URL=https://erlpzwfbpjogvaulcxni.supabase.co
  set SUPABASE_SERVICE_ROLE_KEY=<service-role-key>
  set GEMINI_API_KEY=<your-gemini-api-key>
  node tool/ingest_assistant_policies.mjs
  supabase functions deploy assistant --project-ref erlpzwfbpjogvaulcxni
  ```
- Khi chưa nạp bảng vector hoặc embedding API gặp lỗi, tool `search_faq` trong
  `supabase/functions/assistant/tools.ts` tự động fallback về `faq_kb.mjs`.

### Ngữ cảnh màn hình đang mở
- `HelpCenterButton` tự động lấy route đang mở (`captureAssistantScreenContext`)
  và truyền sang `/help?from=...` → `AssistantChatScreen(screenContext: ...)`.
- Màn hình chat hiển thị thanh ngữ cảnh (ví dụ *Ngữ cảnh: Theo dõi đơn GH-1001*),
  ưu tiên chip gợi ý phù hợp màn hình và gửi `screen_context` lên Edge Function
  để bot hiểu các câu hỏi ngắn như *"đơn này sao lâu thế?"*.

### Giới hạn hiện tại
- Rate limit là per-isolate trên Edge Function; khi lưu lượng lớn cần bổ sung bộ
  đếm tập trung.
- Lịch sử hội thoại trợ lý chỉ lưu trong phiên màn hình; khi người dùng chọn
  **Chuyển CSKH**, tóm tắt hội thoại được lưu vào `support_tickets` và
  `case_messages`.
