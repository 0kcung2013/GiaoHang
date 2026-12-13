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
- `gemini.ts`: Pipeline một lượt: `checkRoleScope` chặn phạm vi → `detectFallbackTools` chọn tool bằng
  regex từ khóa tiếng Việt → tool chạy song song → **một** lần gọi Gemini Flash để tóm tắt dữ
  liệu (không dùng function calling). Khi chưa cấu hình `GEMINI_API_KEY` hoặc Gemini lỗi/timeout, trả câu
  tóm tắt cố định + thẻ dữ liệu thật từ 6 tool trên.
- `playbooks.mjs`, `order_support.ts`: luồng **Hỗ trợ đơn hàng** (mục 6).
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


## 6. Lu\u1ed3ng "H\u1ed7 tr\u1ee3 \u0111\u01a1n h\u00e0ng" (Customer & Driver)

**Nghi\u1ec7p v\u1ee5.** Ng\u01b0\u1eddi d\u00f9ng b\u1ea5m chip *H\u1ed7 tr\u1ee3 \u0111\u01a1n h\u00e0ng* \u2192 ch\u1ecdn m\u1ed9t \u0111\u01a1n ch\u01b0a ho\u00e0n t\u1ea5t c\u1ee7a m\u00ecnh \u2192 ch\u1ecdn/nh\u1eadp l\u00fd do
(vd. *Ng\u01b0\u1eddi nh\u1eadn t\u1eeb ch\u1ed1i nh\u1eadn h\u00e0ng*) \u2192 tr\u1ee3 l\u00fd tr\u1ea3 h\u01b0\u1edbng x\u1eed l\u00fd theo **vai tr\u00f2, lo\u1ea1i s\u1ef1 c\u1ed1 v\u00e0 tr\u1ea1ng th\u00e1i \u0111\u01a1n** \u2192
n\u1ebfu b\u1ea5m *Chuy\u1ec3n CSKH*, server \u0111\u00f3ng g\u00f3i h\u1ed3 s\u01a1 c\u00f3 c\u1ea5u tr\u00fac v\u00e0o `support_tickets` + `case_messages`.

- 6 lo\u1ea1i s\u1ef1 c\u1ed1: `receiver_refused`, `receiver_unreachable`, `address_issue`, `goods_damaged_lost`,
  `driver_delay`, `payment_cod`.
- N\u1ed9i dung h\u01b0\u1edbng d\u1eabn l\u00e0 **playbook c\u1ed1 \u0111\u1ecbnh** trong `supabase/functions/assistant/playbooks.mjs` (kh\u00f4ng d\u00f9ng LLM
  \u0111\u1ec3 b\u1ecba quy tr\u00ecnh). Nh\u1eadn di\u1ec7n s\u1ef1 c\u1ed1 b\u1eb1ng t\u1eeb kh\u00f3a (`classifyIssue`); kh\u00f4ng ch\u1eafc th\u00ec tr\u1ea3 chip l\u1ef1a ch\u1ecdn \u0111\u1ec3 h\u1ecfi l\u1ea1i.
  S\u1eeda/b\u1ed5 sung quy tr\u00ecnh = s\u1eeda file n\u00e0y + `playbooks_test.mjs`.
- Edge Function th\u00eam action `list_active_orders`; `chat` nh\u1eadn th\u00eam `order_id`, `issue_type`; `handoff` nh\u1eadn th\u00eam
  `issue_type`. \u0110\u01a1n \u0111\u01b0\u1ee3c ki\u1ec3m tra thu\u1ed9c ng\u01b0\u1eddi g\u1ecdi (`customer_id`/`driver_id` + RLS).
- Ticket \u0111\u00f3ng g\u00f3i: ti\u00eau \u0111\u1ec1 `[AI] <s\u1ef1 c\u1ed1> - <m\u00e3 \u0111\u01a1n>`, n\u1ed9i dung g\u1ed3m s\u1ef1 c\u1ed1, tr\u1ea1ng th\u00e1i, \u0111i\u1ec3m l\u1ea5y/giao, ph\u00ed/COD/
  thanh to\u00e1n, h\u01b0\u1edbng d\u1eabn \u0111\u00e3 \u0111\u01b0a v\u00e0 n\u1ed9i dung ng\u01b0\u1eddi d\u00f9ng; `priority` theo playbook (`high`/`normal`).
- **Kh\u00f4ng \u0111\u1ed5i database**: kh\u00f4ng c\u00f3 b\u1ea3ng/c\u1ed9t m\u1edbi; lo\u1ea1i s\u1ef1 c\u1ed1 n\u1eb1m trong ti\u00eau \u0111\u1ec1/n\u1ed9i dung ticket.
- Tr\u1ee3 l\u00fd v\u1eabn ch\u1ec9 h\u01b0\u1edbng d\u1eabn: kh\u00f4ng t\u1ef1 ho\u00e0n ti\u1ec1n, h\u1ee7y \u0111\u01a1n hay s\u1eeda \u0111i\u1ec3m vi ph\u1ea1m.
- Gi\u1edbi h\u1ea1n: ph\u00e2n lo\u1ea1i theo t\u1eeb kh\u00f3a n\u00ean c\u00e2u qu\u00e1 l\u1ea1 s\u1ebd hi\u1ec7n chip ch\u1ecdn l\u00fd do; ch\u01b0a \u0111\u1ecdc `order_status_logs`.
- Deploy: `supabase functions deploy assistant --project-ref erlpzwfbpjogvaulcxni` (c\u1ea7n ph\u00ea duy\u1ec7t v\u1eadn h\u00e0nh).
- Ki\u1ec3m tra: `node --test supabase/functions/assistant/playbooks_test.mjs supabase/functions/assistant/faq_kb_test.mjs`.

## 7. Trợ lý AI trong chi tiết đơn đang giao

- Từ **Chi tiết đơn hàng → Hỗ trợ → Hỏi Trợ lý AI**, app tài xế mở cuộc trò chuyện với mã đơn đang xem. Mọi câu hỏi và yêu cầu chuyển CSKH từ màn hình này đều gửi `order_id` của đơn đó. Màn hình dùng Edge Function `assistant` với hợp đồng hỗ trợ theo đơn ở mục 6 và kiểm tra quyền ở phía máy chủ.
- **Báo sự cố đơn hàng** mở biểu mẫu hiện có. Nếu có báo cáo chưa đóng, bảng hỗ trợ hiện thêm lối vào cuộc trao đổi của báo cáo sau khi tải xong.
- **Chuyển CSKH** xuất hiện ngay khi vào chat. Nếu gửi yêu cầu qua `assistant` thất bại, app mở cuộc trò chuyện CSKH theo đúng đơn và điền sẵn nội dung để tài xế kiểm tra rồi gửi. Khi đã có yêu cầu đang mở, bản nháp được điền vào cuộc trò chuyện đó.
- Các icon được đóng gói trong `packages/giaohang_mobile/assets/images/`. Phát hành qua bản cập nhật Driver app và xác nhận môi trường đã triển khai phiên bản `assistant` hỗ trợ `order_id`. Tính năng này không cần migration, secret mới hay thêm bước cấu hình mobile.
- Kiểm tra từ `packages/giaohang_mobile` bằng `flutter test test/driver_order_presentation_test.dart test/assistant_chat_test.dart test/driver_direct_support_chat_test.dart`.
