-- Bounded automatic dispatch candidates, configurable through audited Admin settings.
CREATE OR REPLACE FUNCTION private.business_settings_defaults()
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT '{"base_fee":18000,"included_distance_m":2000,"long_distance_threshold_m":10000,
 "standard_per_km":5000,"long_distance_per_km":4000,"rounding_unit":1000,
 "return_fee_rate_bps":5000,"max_cod":2000000,"max_goods_value":100000000,
 "max_paid_goods_value":2000000,"topup_min":5000,"topup_max":10000000,
 "dispatch_candidate_limit":20,"offer_seconds":45,"assignment_minutes":15,"auto_radius_m":2000,"free_pick_radius_m":3000,
 "company_name":"GiaoHang","support_phone":"","support_email":"cskh@gmail.com"}'::jsonb;
$function$;

CREATE OR REPLACE FUNCTION private.validate_business_settings(p_values jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE r record; v numeric;
BEGIN
 IF jsonb_typeof(p_values) IS DISTINCT FROM 'object'
   OR (SELECT count(*) FROM jsonb_object_keys(p_values))<>36
   OR EXISTS(SELECT 1 FROM jsonb_object_keys(p_values) k WHERE NOT private.cargo_business_defaults() ? k)
 THEN RAISE EXCEPTION 'SETTINGS_FIELDS_INVALID' USING ERRCODE='22023'; END IF;
 FOR r IN SELECT * FROM (VALUES
   ('cargo_pricing_enabled',0,1),
   ('cargo_standard_weight_g',1,100000),('cargo_large_weight_g',1,100000),('cargo_extra_large_weight_g',1,100000),
   ('cargo_standard_length_cm',1,200),('cargo_standard_width_cm',1,200),('cargo_standard_height_cm',1,200),
   ('cargo_large_length_cm',1,200),('cargo_large_width_cm',1,200),('cargo_large_height_cm',1,200),
   ('cargo_extra_large_length_cm',1,200),('cargo_extra_large_width_cm',1,200),('cargo_extra_large_height_cm',1,200),
   ('cargo_large_fee',0,1000000),('cargo_extra_large_fee',0,1000000),
   ('customer_individual_fee_bps',0,10000),('customer_business_fee_bps',0,10000),
   ('driver_platform_fee_bps',0,10000),('base_fee',5000,1000000),('included_distance_m',0,100000),
   ('standard_per_km',0,100000),('rounding_unit',1,10000),
   ('return_fee_rate_bps',0,10000),('max_cod',0,10000000),
   ('max_goods_value',1,100000000),('max_paid_goods_value',1,2000000),
   ('topup_min',5000,10000000),('topup_max',5000,10000000),
   ('dispatch_candidate_limit',1,100),('offer_seconds',15,300),('assignment_minutes',1,60),
   ('auto_radius_m',100,10000),('free_pick_radius_m',101,20000)
 ) AS rules(key,minimum,maximum) LOOP
   IF jsonb_typeof(p_values->r.key) IS DISTINCT FROM 'number' THEN
     RAISE EXCEPTION 'SETTINGS_VALUE_INVALID:%',r.key USING ERRCODE='22023'; END IF;
   v:=(p_values->>r.key)::numeric;
   IF v<>trunc(v) OR v<r.minimum OR v>r.maximum THEN
     RAISE EXCEPTION 'SETTINGS_VALUE_INVALID:%',r.key USING ERRCODE='22023'; END IF;
 END LOOP;
 IF (p_values->>'auto_radius_m')::numeric >= (p_values->>'free_pick_radius_m')::numeric
   OR (p_values->>'topup_min')::numeric > (p_values->>'topup_max')::numeric
   OR (p_values->>'max_paid_goods_value')::numeric > (p_values->>'max_goods_value')::numeric
   OR (p_values->>'offer_seconds')::numeric > (p_values->>'assignment_minutes')::numeric*60
 THEN RAISE EXCEPTION 'SETTINGS_RELATION_INVALID' USING ERRCODE='22023'; END IF;
 IF jsonb_typeof(p_values->'company_name') IS DISTINCT FROM 'string'
   OR char_length(btrim(p_values->>'company_name')) NOT BETWEEN 1 AND 80
   OR jsonb_typeof(p_values->'support_email') IS DISTINCT FROM 'string'
   OR char_length(p_values->>'support_email')>254
   OR (p_values->>'support_email') !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
   OR jsonb_typeof(p_values->'support_phone') IS DISTINCT FROM 'string'
   OR (p_values->>'support_phone') !~ '^[+0-9() .-]{0,25}$'
 THEN RAISE EXCEPTION 'SETTINGS_CONTACT_INVALID' USING ERRCODE='22023'; END IF;
 FOR r IN SELECT * FROM (VALUES ('weight_g'),('length_cm'),('width_cm'),('height_cm')) AS x(suffix) LOOP
   IF (p_values->>('cargo_standard_'||r.suffix))::numeric >
      (p_values->>('cargo_large_'||r.suffix))::numeric
      OR (p_values->>('cargo_large_'||r.suffix))::numeric >
      (p_values->>('cargo_extra_large_'||r.suffix))::numeric
      OR (r.suffix='weight_g' AND (
        (p_values->>'cargo_standard_weight_g')::numeric=(p_values->>'cargo_large_weight_g')::numeric
        OR (p_values->>'cargo_large_weight_g')::numeric=(p_values->>'cargo_extra_large_weight_g')::numeric))
   THEN RAISE EXCEPTION 'SETTINGS_CARGO_RELATION_INVALID' USING ERRCODE='22023'; END IF;
 END LOOP;
 FOR r IN SELECT * FROM (VALUES ('standard'),('large'),('extra_large')) AS x(tier) LOOP
   IF (p_values->>('cargo_'||r.tier||'_length_cm'))::numeric <
      (p_values->>('cargo_'||r.tier||'_width_cm'))::numeric
      OR (p_values->>('cargo_'||r.tier||'_width_cm'))::numeric <
      (p_values->>('cargo_'||r.tier||'_height_cm'))::numeric
   THEN RAISE EXCEPTION 'SETTINGS_CARGO_RELATION_INVALID' USING ERRCODE='22023'; END IF;
 END LOOP;
 IF (p_values->>'cargo_large_fee')::numeric > (p_values->>'cargo_extra_large_fee')::numeric
 THEN RAISE EXCEPTION 'SETTINGS_CARGO_RELATION_INVALID' USING ERRCODE='22023'; END IF;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_business_settings(p_values jsonb, p_expected_revision bigint, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE old_value jsonb; new_value jsonb; next_revision bigint; actor uuid:=auth.uid();
BEGIN
 IF actor IS NULL OR NOT EXISTS(SELECT 1 FROM public.users WHERE id=actor AND role='admin') THEN
   RAISE EXCEPTION 'ADMIN_ROLE_REQUIRED' USING ERRCODE='42501'; END IF;
 IF char_length(btrim(COALESCE(p_reason,''))) NOT BETWEEN 5 AND 500 THEN
   RAISE EXCEPTION 'SETTINGS_REASON_REQUIRED' USING ERRCODE='22023'; END IF;
 -- Older Admin builds omit the new key. Preserve the current configured value.
 IF NOT p_values ? 'dispatch_candidate_limit' THEN
   p_values:=p_values||jsonb_build_object('dispatch_candidate_limit',
     private.business_number(private.current_business_settings(),'dispatch_candidate_limit'));
 END IF;
 PERFORM private.validate_business_settings(p_values);
 SELECT value INTO STRICT old_value FROM public.system_settings WHERE key='business_settings' FOR UPDATE;
 IF p_expected_revision IS NULL OR p_expected_revision<>(old_value->>'revision')::bigint THEN
   RAISE EXCEPTION 'SETTINGS_CONFLICT' USING ERRCODE='40001'; END IF;
 IF old_value->'values'=p_values THEN RETURN old_value; END IF;
 next_revision:=(old_value->>'revision')::bigint+1;
 new_value:=jsonb_build_object('revision',next_revision,'values',p_values,'platform_fee_version',1);
 INSERT INTO public.system_settings(key,value,updated_by)
 VALUES('business_settings_revision:'||next_revision::text,
   new_value||jsonb_build_object('previous_values',old_value->'values','reason',btrim(p_reason)),actor);
 UPDATE public.system_settings SET value=new_value,updated_by=actor,updated_at=clock_timestamp()
 WHERE key='business_settings';
 RETURN new_value;
END;
$function$;

CREATE OR REPLACE FUNCTION public.road_dispatch_candidates(p_order_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $fn$
  SELECT coalesce(jsonb_agg(to_jsonb(c)-'direct_distance_meters'
    ORDER BY c.direct_distance_meters,c.user_id),'[]'::jsonb)
  FROM (
    SELECT eligible.*,coalesce(d.rating,0)::double precision AS rating,
      d.dispatch_mode,d.nearby_delivery_limit_m,d.destination_lat,d.destination_lng,
      d.destination_expires_at,
      public.ST_Distance(
        public.ST_SetSRID(public.ST_MakePoint(eligible.current_lng,eligible.current_lat),4326)::public.geography,
        public.ST_SetSRID(public.ST_MakePoint(o.pickup_lng,o.pickup_lat),4326)::public.geography
      ) AS direct_distance_meters
    FROM private.road_driver_candidates(p_order_id) eligible
    JOIN public.drivers d ON d.user_id=eligible.user_id
    JOIN public.orders o ON o.id=p_order_id
    ORDER BY direct_distance_meters,eligible.user_id
    LIMIT (SELECT private.business_number(snapshot.business_policy,'dispatch_candidate_limit')::integer
           FROM public.orders snapshot WHERE snapshot.id=p_order_id)
  ) c;
$fn$;
REVOKE ALL ON FUNCTION public.road_dispatch_candidates(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.road_dispatch_candidates(uuid) TO service_role;

DO $rollout$
DECLARE previous jsonb; next_value jsonb; next_revision bigint;
BEGIN
  SELECT value INTO STRICT previous FROM public.system_settings WHERE key='business_settings' FOR UPDATE;
  next_revision:=(previous->>'revision')::bigint+1;
  next_value:=previous||jsonb_build_object('revision',next_revision,'values',
    jsonb_build_object('dispatch_candidate_limit',20)||(previous->'values'));
  PERFORM private.validate_business_settings(next_value->'values');
  INSERT INTO public.system_settings(key,value,updated_by) VALUES(
    'business_settings_revision:'||next_revision::text,
    next_value||jsonb_build_object('previous_values',previous->'values','reason',
      'Giới hạn mặc định 20 tài xế gần nhất theo đường chim bay mỗi lượt phân công, Admin có thể điều chỉnh.'),NULL);
  UPDATE public.system_settings SET value=next_value,updated_by=NULL,updated_at=clock_timestamp()
  WHERE key='business_settings';
END;
$rollout$;
