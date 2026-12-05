-- Synthetic requests and all resulting notifications roll back together.
BEGIN;

DO $test$
DECLARE
  requester uuid := gen_random_uuid();
  outsider uuid := gen_random_uuid();
  staff uuid := gen_random_uuid();
  first_ticket uuid;
  second_ticket uuid;
  system_ticket uuid;
  first_position bigint;
  second_position bigint;
BEGIN
  INSERT INTO public.users(id, email, full_name, role) VALUES
    (requester, requester::text || '@queue-test.invalid', 'Intake requester', 'customer'),
    (outsider, outsider::text || '@queue-test.invalid', 'Intake outsider', 'driver'),
    (staff, staff::text || '@queue-test.invalid', 'Intake staff', 'support');

  PERFORM set_config('request.jwt.claim.sub', requester::text, true);
  SET LOCAL ROLE authenticated;
  INSERT INTO public.support_tickets(requester_id, created_by, subject, message, priority)
  VALUES(requester, requester, 'First intake fixture', 'Synthetic queue test', 'high')
  RETURNING id INTO first_ticket;
  INSERT INTO public.support_tickets(requester_id, created_by, subject, message, priority)
  VALUES(requester, requester, 'Second intake fixture', 'Synthetic queue test', 'high')
  RETURNING id INTO second_ticket;
  INSERT INTO public.support_tickets(requester_id, created_by, subject, message, priority)
  VALUES(requester, requester, 'Giám sát: thu hồi phân công',
    'Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế.', 'high')
  RETURNING id INTO system_ticket;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', '', true);
  UPDATE public.case_messages
  SET sender_role_snapshot = 'system'
  WHERE ticket_id = system_ticket;
  UPDATE public.support_tickets
  SET created_at = CASE WHEN id = second_ticket THEN '2000-01-02'::timestamptz ELSE '2000-01-01'::timestamptz END,
      response_due_at = '2000-01-03'::timestamptz
  WHERE id IN (first_ticket, second_ticket, system_ticket);

  PERFORM set_config('request.jwt.claim.sub', requester::text, true);
  SET LOCAL ROLE authenticated;
  first_position := public.support_ticket_queue_position(first_ticket);
  second_position := public.support_ticket_queue_position(second_ticket);
  IF first_position IS DISTINCT FROM 1 OR second_position IS DISTINCT FROM 2 THEN
    RAISE EXCEPTION 'Expected a stable intake order, got % and %', first_position, second_position;
  END IF;
  IF public.support_ticket_queue_position(system_ticket) IS NOT NULL THEN
    RAISE EXCEPTION 'Automatic monitoring notice entered the support intake queue';
  END IF;
  BEGIN
    PERFORM public.accept_next_support_ticket();
    RAISE EXCEPTION 'A requester must not claim tickets';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', outsider::text, true);
  SET LOCAL ROLE authenticated;
  IF public.support_ticket_queue_position(first_ticket) IS NOT NULL THEN
    RAISE EXCEPTION 'A requester can see another request position';
  END IF;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', staff::text, true);
  SET LOCAL ROLE authenticated;
  IF public.accept_next_support_ticket() IS DISTINCT FROM first_ticket THEN
    RAISE EXCEPTION 'Staff claim and requester position disagree';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.support_tickets
                 WHERE id = first_ticket AND status = 'in_progress' AND assigned_to = staff) THEN
    RAISE EXCEPTION 'Claim did not use the existing support workflow';
  END IF;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', requester::text, true);
  SET LOCAL ROLE authenticated;
  IF public.support_ticket_queue_position(first_ticket) IS NOT NULL OR
     public.support_ticket_queue_position(second_ticket) IS DISTINCT FROM 1 THEN
    RAISE EXCEPTION 'Positions did not move after a claim';
  END IF;
  RESET ROLE;
END;
$test$;

ROLLBACK;
