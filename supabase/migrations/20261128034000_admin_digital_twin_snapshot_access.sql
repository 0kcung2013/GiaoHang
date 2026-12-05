-- Cho phép Admin đọc cùng bản chụp Command Center chỉ-đọc mà CSKH đang dùng.
--
-- Phạm vi: chỉ đổi điều kiện vai trò của private.support_dashboard_snapshot(text)
-- từ 'support' thành ('support', 'admin'). Không đổi payload, không ghi dữ liệu,
-- không đổi RLS, không tạo bảng. Vẫn yêu cầu tài khoản đang hoạt động
-- (private.account_enabled) và vẫn từ chối mọi vai trò khác bằng SQLSTATE 42501.
-- Grant của hàm công khai/private được giữ nguyên bởi CREATE OR REPLACE.
--
-- Cách làm: đọc định nghĩa đang chạy rồi thay đúng một mệnh đề, để không nhân bản
-- hơn 700 dòng của 20261127063500_support_dashboard_snapshot.sql. Migration tự
-- kiểm tra và dừng nếu không tìm thấy mệnh đề cần thay (tránh áp dụng sai lặng lẽ).
DO $migration$
DECLARE
  v_def text;
  v_patched text;
BEGIN
  SELECT pg_get_functiondef('private.support_dashboard_snapshot(text)'::regprocedure)
    INTO v_def;

  -- Đã áp dụng trước đó: không làm gì (idempotent).
  IF position('''admin''::public.user_role' IN v_def) > 0 THEN
    RETURN;
  END IF;

  v_patched := replace(
    v_def,
    'AND u.role = ''support''::public.user_role',
    'AND u.role IN (''support''::public.user_role, ''admin''::public.user_role)'
  );
  v_patched := replace(
    v_patched,
    'Support access required',
    'Support or Admin access required'
  );

  IF v_patched = v_def THEN
    RAISE EXCEPTION
      'private.support_dashboard_snapshot role check not found; migration not applied';
  END IF;

  EXECUTE v_patched;
END
$migration$;

COMMENT ON FUNCTION public.support_dashboard_snapshot(text) IS
  'Read-only Command Center snapshot for Support and Admin (range: today|7d|30d|all). No PII exposed.';
