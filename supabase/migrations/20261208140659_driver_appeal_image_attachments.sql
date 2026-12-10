CREATE FUNCTION public.submit_driver_appeal_with_images(
  p_case uuid,
  p_recovery_version integer,
  p_reason text,
  p_proofs uuid[],
  p_images text[]
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  order_id uuid;
  ticket uuid;
  previous_state text;
  previous_reason text;
  previous_proofs uuid[];
  note text := nullif(btrim(p_reason), '');
  proofs uuid[] := coalesce(p_proofs, '{}');
  image_prefix text;
  bodies text[];
  message_body text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = actor AND u.role = 'driver') THEN
    RAISE EXCEPTION 'DRIVER_APPEAL_NOT_ALLOWED' USING ERRCODE = '42501';
  END IF;
  IF note IS NULL OR length(note) > 2000 OR cardinality(proofs) > 3
    OR coalesce(cardinality(p_images), 0) < 1
    OR cardinality(p_images) + cardinality(proofs) > 5 THEN
    RAISE EXCEPTION 'DRIVER_APPEAL_IMAGES_INVALID' USING ERRCODE = '22023';
  END IF;

  IF p_recovery_version IS NOT NULL THEN
    SELECT c.order_id INTO order_id
    FROM public.driver_goods_recoveries c
    WHERE c.id = p_case AND c.driver_id = actor AND c.approved_at IS NOT NULL;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'DRIVER_APPEAL_NOT_ALLOWED' USING ERRCODE = '42501';
    END IF;
    -- Match change_goods_recovery's order lock before locking its case.
    PERFORM 1 FROM public.orders o WHERE o.id = order_id FOR UPDATE;
    SELECT c.driver_ticket_id, c.appeal_state, c.appeal_reason, c.appeal_proofs
    INTO STRICT ticket, previous_state, previous_reason, previous_proofs
    FROM public.driver_goods_recoveries c WHERE c.id = p_case FOR UPDATE;
  ELSE
    SELECT r.order_id, c.driver_ticket_id, c.appeal_state, c.appeal_reason, c.appeal_proofs
    INTO order_id, ticket, previous_state, previous_reason, previous_proofs
    FROM public.reviews r JOIN private.review_cases c ON c.review_id = r.id
    WHERE r.id = p_case AND r.reviewee_id = actor AND r.direction = 'customer_to_driver'
    FOR UPDATE OF c;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'DRIVER_APPEAL_NOT_ALLOWED' USING ERRCODE = '42501';
    END IF;
  END IF;

  image_prefix := 'r2://media/users/' || actor || '/order-cargo/' || order_id || '/support-chat/';
  IF EXISTS (
    SELECT 1 FROM unnest(p_images) AS image(uri)
    WHERE uri IS NULL OR NOT starts_with(uri, image_prefix)
      OR substring(uri FROM length(image_prefix) + 1)
        !~ '^[A-Za-z0-9_.-]{1,200}\.(jpg|png|webp)$'
  ) OR cardinality(p_images) <> (SELECT count(DISTINCT uri) FROM unnest(p_images) AS image(uri)) THEN
    RAISE EXCEPTION 'DRIVER_APPEAL_IMAGES_INVALID' USING ERRCODE = '22023';
  END IF;

  -- Keep the existing CaseMessageContent format and three-image reader limit.
  SELECT array_agg(body ORDER BY batch) INTO bodies FROM (
    SELECT (sequence_no - 1) / 3 AS batch,
      'Ảnh minh chứng kháng cáo' || E'\n\n'
        || string_agg('[Ảnh đính kèm](' || uri || ')', E'\n' ORDER BY sequence_no) AS body
    FROM unnest(p_images) WITH ORDINALITY AS images(uri, sequence_no)
    GROUP BY (sequence_no - 1) / 3
  ) AS messages;

  IF previous_state = 'pending' THEN
    IF previous_reason = note AND previous_proofs = proofs AND NOT EXISTS (
      SELECT 1 FROM unnest(bodies) expected(body) WHERE NOT EXISTS (
        SELECT 1 FROM public.case_messages m
        WHERE m.ticket_id = ticket AND m.sender_id = actor AND m.body = expected.body
      )
    ) THEN
      RETURN;
    END IF;
    RAISE EXCEPTION 'DRIVER_APPEAL_ALREADY_SENT' USING ERRCODE = '42501';
  END IF;

  IF p_recovery_version IS NOT NULL THEN
    PERFORM public.change_goods_recovery(order_id, p_recovery_version, 'appeal', note, proofs);
    SELECT c.driver_ticket_id INTO STRICT ticket FROM public.driver_goods_recoveries c WHERE c.id = p_case;
  ELSE
    PERFORM public.submit_review_appeal(p_case, note, proofs);
    SELECT c.driver_ticket_id INTO STRICT ticket FROM private.review_cases c WHERE c.review_id = p_case;
  END IF;
  FOREACH message_body IN ARRAY bodies LOOP
    PERFORM public.post_support_ticket_message(ticket, message_body);
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.submit_driver_appeal_with_images(uuid,integer,text,uuid[],text[])
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_driver_appeal_with_images(uuid,integer,text,uuid[],text[])
  TO authenticated;
