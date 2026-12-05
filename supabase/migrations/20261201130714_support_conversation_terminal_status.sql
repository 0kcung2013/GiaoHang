BEGIN;

-- Enforce closure for existing clients, RPCs and direct writes alike.
CREATE FUNCTION private.prevent_support_conversation_reopen()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF OLD.status IN ('resolved', 'closed') AND NEW.status NOT IN ('resolved', 'closed') THEN
    RAISE EXCEPTION 'Cuộc trò chuyện đã kết thúc. Hãy gửi yêu cầu mới nếu cần hỗ trợ.'
      USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.prevent_support_conversation_reopen()
  FROM PUBLIC, anon, authenticated;

CREATE TRIGGER support_ticket_closed_status_guard
BEFORE UPDATE OF status ON public.support_tickets
FOR EACH ROW EXECUTE FUNCTION private.prevent_support_conversation_reopen();

COMMIT;
