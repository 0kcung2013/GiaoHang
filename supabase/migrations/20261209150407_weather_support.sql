-- Weather observations expire independently of orders and driver GPS. Only
-- rounded coordinates are sent to the provider.
CREATE TABLE private.weather_samples (
  lat_cell integer NOT NULL,
  lng_cell integer NOT NULL,
  observed_at timestamptz,
  apparent_temperature numeric,
  weather_code integer,
  requested_at timestamptz NOT NULL DEFAULT now(),
  request_id bigint,
  request_position integer,
  PRIMARY KEY (lat_cell, lng_cell)
);
CREATE INDEX weather_samples_request_idx ON private.weather_samples(request_id)
  WHERE request_id IS NOT NULL;
ALTER TABLE private.weather_samples ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.weather_samples FROM PUBLIC, anon, authenticated;

-- Serialize concurrent reservations without updating or locking province
-- configuration whenever a new offer is made.
CREATE TABLE private.weather_budget_days (
  province_code text NOT NULL,
  local_date date NOT NULL,
  committed bigint NOT NULL DEFAULT 0 CHECK (committed >= 0),
  paid bigint NOT NULL DEFAULT 0 CHECK (paid BETWEEN 0 AND committed),
  PRIMARY KEY (province_code, local_date)
);
ALTER TABLE private.weather_budget_days ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.weather_budget_days FROM PUBLIC, anon, authenticated;

INSERT INTO public.system_settings(key, value)
VALUES ('weather_source', '{"mode":"off"}')
ON CONFLICT (key) DO NOTHING;

CREATE POLICY weather_audit_admin_only ON public.system_settings
AS RESTRICTIVE FOR SELECT TO authenticated
USING (NOT starts_with(key,'weather_program_audit:') OR EXISTS (
  SELECT 1 FROM public.users WHERE id=(SELECT auth.uid()) AND role='admin'
));

ALTER TABLE public.orders ADD COLUMN weather_support jsonb;

ALTER TABLE public.driver_wallet_transactions
  DROP CONSTRAINT driver_wallet_transactions_transaction_type_check,
  ADD CONSTRAINT driver_wallet_transactions_transaction_type_check
  CHECK (transaction_type IN
    ('vnpay_topup','cod_hold','cod_release','cod_advance_capture','platform_fee_capture',
     'customer_platform_fee_capture','prepaid_earning','cod_settlement','return_delivery_earning',
     'return_earning','review_goods_charge','review_goods_reversal','goods_recovery_charge',
     'goods_recovery_refund','weather_support_credit'));

-- 202/2025/QH15 mergers. Legacy dispatch area codes are retained in their
-- original table; weather uses the same 34 canonical codes as the Admin map.
CREATE FUNCTION private.weather_province_catalog()
RETURNS TABLE (legacy_code text, province_code text, province_name text)
LANGUAGE sql IMMUTABLE SET search_path='' AS $$
  SELECT code, province, label
  FROM (VALUES
    ('01','Hà Nội',ARRAY['1']), ('04','Cao Bằng',ARRAY['4']),
    ('08','Tuyên Quang',ARRAY['2','8']), ('11','Điện Biên',ARRAY['11']),
    ('12','Lai Châu',ARRAY['12']), ('14','Sơn La',ARRAY['14']),
    ('15','Lào Cai',ARRAY['10','15']), ('19','Thái Nguyên',ARRAY['6','19']),
    ('20','Lạng Sơn',ARRAY['20']), ('22','Quảng Ninh',ARRAY['22']),
    ('24','Bắc Ninh',ARRAY['24','27']), ('25','Phú Thọ',ARRAY['17','25','26']),
    ('31','Hải Phòng',ARRAY['30','31']), ('33','Hưng Yên',ARRAY['33','34']),
    ('37','Ninh Bình',ARRAY['35','36','37']), ('38','Thanh Hóa',ARRAY['38']),
    ('40','Nghệ An',ARRAY['40']), ('42','Hà Tĩnh',ARRAY['42']),
    ('44','Quảng Trị',ARRAY['44','45']), ('46','Huế',ARRAY['46']),
    ('48','Đà Nẵng',ARRAY['48','49']), ('51','Quảng Ngãi',ARRAY['51','62']),
    ('52','Gia Lai',ARRAY['52','64']), ('56','Khánh Hòa',ARRAY['56','58']),
    ('66','Đắk Lắk',ARRAY['54','66']), ('68','Lâm Đồng',ARRAY['60','67','68']),
    ('75','Đồng Nai',ARRAY['70','75']), ('79','TP. Hồ Chí Minh',ARRAY['74','77','79']),
    ('80','Tây Ninh',ARRAY['72','80']), ('82','Đồng Tháp',ARRAY['82','87']),
    ('86','Vĩnh Long',ARRAY['83','84','86']), ('91','An Giang',ARRAY['89','91']),
    ('92','Cần Thơ',ARRAY['92','93','94']), ('96','Cà Mau',ARRAY['95','96'])
  ) AS provinces(province,label,legacy_codes)
  CROSS JOIN LATERAL unnest(legacy_codes) AS codes(code)
$$;

CREATE FUNCTION private.weather_province(p_lat double precision, p_lng double precision)
RETURNS text LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT c.province_code FROM public.driver_operating_areas a
  JOIN private.weather_province_catalog() c ON c.legacy_code=ltrim(a.province_code,'0')
  WHERE a.enabled AND public.ST_Covers(a.boundary,
    public.ST_SetSRID(public.ST_MakePoint(p_lng,p_lat),4326))
  ORDER BY c.province_code LIMIT 1
$$;

CREATE FUNCTION private.weather_sample_json(p_lat double precision, p_lng double precision)
RETURNS jsonb LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT jsonb_build_object('observed_at', observed_at,
    'temperature', apparent_temperature, 'weather_code', weather_code,
    'condition', CASE WHEN observed_at < now() - interval '30 minutes' THEN 'stale'
      WHEN weather_code IN (63,65,81,82) THEN 'rain'
      WHEN weather_code IN (95,96,99) THEN 'storm'
      WHEN apparent_temperature >= 40 THEN 'heat'
      WHEN weather_code IN (61,80) THEN 'light_rain' ELSE 'clear' END)
  FROM private.weather_samples
  WHERE lat_cell = round(p_lat::numeric * 10) AND lng_cell = round(p_lng::numeric * 10)
    AND observed_at IS NOT NULL
$$;

CREATE FUNCTION private.weather_amount(p_program jsonb, p_sample jsonb)
RETURNS bigint LANGUAGE sql IMMUTABLE SET search_path='' AS $$
  SELECT CASE WHEN p_program->>'enabled' = 'true'
    AND p_sample->>'condition' IN ('rain','heat') THEN
    CASE WHEN p_sample->>'condition' = 'rain' THEN greatest(
      (p_program->>'rain')::bigint,
      CASE WHEN (p_sample->>'temperature')::numeric >= 40 THEN (p_program->>'heat')::bigint ELSE 0 END)
    ELSE (p_program->>'heat')::bigint END
    ELSE 0 END
$$;

CREATE FUNCTION private.weather_anchor_points()
RETURNS TABLE (province_code text, province_name text, lat double precision, lng double precision)
LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT a.province_code, a.province_name, public.ST_Y(p.point), public.ST_X(p.point)
  FROM (
    SELECT DISTINCT ON (c.province_code) c.province_code,c.province_name,a.boundary
    FROM public.driver_operating_areas a
    JOIN private.weather_province_catalog() c ON c.legacy_code=ltrim(a.province_code,'0')
    WHERE a.enabled
    ORDER BY c.province_code, public.ST_Area(a.boundary) DESC, a.id
  ) a
  CROSS JOIN LATERAL (SELECT public.ST_PointOnSurface(a.boundary) AS point) p
$$;

CREATE FUNCTION private.weather_request_samples()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  v_mode text;
  v_key text;
  v_url text := 'https://api.open-meteo.com/v1/forecast';
  v_cells jsonb;
  v_lat text;
  v_lng text;
  v_id bigint;
BEGIN
  SELECT value->>'mode' INTO v_mode FROM public.system_settings WHERE key='weather_source';
  IF v_mode = 'commercial' THEN
    SELECT decrypted_secret INTO v_key FROM vault.decrypted_secrets WHERE name='weather_open_meteo_key';
    IF NULLIF(v_key,'') IS NULL THEN RETURN; END IF;
    v_url := 'https://customer-api.open-meteo.com/v1/forecast';
  ELSIF v_mode IS DISTINCT FROM 'demo' THEN RETURN; END IF;

  WITH points AS (
    SELECT lat, lng, 0 AS priority FROM private.weather_anchor_points()
    UNION ALL
    SELECT pickup_lat, pickup_lng, 1 FROM public.orders
      WHERE status IN ('pending','confirmed') AND assignment_expires_at > now()
    UNION ALL
    SELECT current_lat, current_lng, 1 FROM public.drivers
      WHERE is_available AND location_updated_at > now() - interval '10 minutes'
  ), cells AS (
    SELECT round(lat::numeric * 10)::int AS lat_cell,
      round(lng::numeric * 10)::int AS lng_cell, min(priority) AS priority
    FROM points WHERE lat BETWEEN 8 AND 24 AND lng BETWEEN 102 AND 110
    GROUP BY 1,2
  ), pending AS (
    SELECT c.* FROM cells c LEFT JOIN private.weather_samples s USING(lat_cell,lng_cell)
    WHERE s.requested_at IS NULL OR s.requested_at < now() - interval '14 minutes'
    ORDER BY c.priority, s.requested_at NULLS FIRST, c.lat_cell,c.lng_cell
    LIMIT (CASE WHEN v_mode='demo' THEN 30 ELSE 60 END)
  )
  SELECT jsonb_agg(to_jsonb(p) ORDER BY priority,lat_cell,lng_cell),
    string_agg((p.lat_cell / 10.0)::text, ',' ORDER BY priority,lat_cell,lng_cell),
    string_agg((p.lng_cell / 10.0)::text, ',' ORDER BY priority,lat_cell,lng_cell)
  INTO v_cells, v_lat, v_lng FROM pending p;
  IF v_cells IS NULL THEN RETURN; END IF;
  SELECT net.http_get(url := v_url, params := jsonb_build_object('latitude',v_lat,'longitude',v_lng,
    'current','apparent_temperature,weather_code','timezone','GMT')
    || CASE WHEN v_key IS NULL THEN '{}'::jsonb ELSE jsonb_build_object('apikey',v_key) END,
    timeout_milliseconds := 10000) INTO v_id;
  INSERT INTO private.weather_samples(lat_cell,lng_cell,request_id,request_position)
  SELECT (cell->>'lat_cell')::int,(cell->>'lng_cell')::int,v_id, position::int
  FROM jsonb_array_elements(v_cells) WITH ORDINALITY req(cell,position)
  ON CONFLICT(lat_cell,lng_cell) DO UPDATE SET request_id=EXCLUDED.request_id,
    request_position=EXCLUDED.request_position,requested_at=now();
END;
$fn$;

CREATE FUNCTION private.weather_collect_samples()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  response record;
  payload jsonb;
BEGIN
  FOR response IN
    SELECT r.id,r.content,r.status_code FROM net._http_response r
    WHERE EXISTS (SELECT 1 FROM private.weather_samples s WHERE s.request_id=r.id)
  LOOP
    IF response.status_code = 200 THEN
      BEGIN
        payload := response.content::jsonb;
        IF jsonb_typeof(payload)='object' THEN payload:=jsonb_build_array(payload); END IF;
        IF jsonb_array_length(payload) = (
          SELECT count(*) FROM private.weather_samples WHERE request_id=response.id
        ) THEN
          WITH current_samples AS (
            SELECT ordinal, item->'current' AS sample
            FROM jsonb_array_elements(payload) WITH ORDINALITY p(item,ordinal)
          ), validated AS (
            SELECT ordinal, (sample->>'time')::timestamp AT TIME ZONE 'UTC' AS observed_at,
              (sample->>'apparent_temperature')::numeric AS temperature,
              (sample->>'weather_code')::int AS weather_code
            FROM current_samples
            WHERE jsonb_typeof(sample->'apparent_temperature')='number'
              AND jsonb_typeof(sample->'weather_code')='number'
          )
          UPDATE private.weather_samples s SET observed_at=v.observed_at,
            apparent_temperature=v.temperature,weather_code=v.weather_code
          FROM validated v WHERE s.request_id=response.id AND s.request_position=v.ordinal
            AND v.observed_at BETWEEN now()-interval '30 minutes' AND now()+interval '15 minutes'
            AND (s.observed_at IS NULL OR v.observed_at >= s.observed_at);
        END IF;
      EXCEPTION WHEN data_exception THEN
        -- Keep the previous sample and allow it to become stale.
        NULL;
      END;
    END IF;
    UPDATE private.weather_samples SET request_id=NULL,request_position=NULL
    WHERE request_id=response.id;
  END LOOP;
  DELETE FROM private.weather_samples WHERE requested_at < now()-interval '2 days';
END;
$fn$;

CREATE FUNCTION private.guard_order_weather_support()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $fn$
BEGIN
  IF current_user IN ('anon','authenticated') THEN
    IF (TG_OP='INSERT' AND NEW.weather_support IS NOT NULL)
      OR (TG_OP='UPDATE' AND
        (NEW.weather_support IS DISTINCT FROM OLD.weather_support OR
        ((OLD.weather_support IS NOT NULL OR NEW.offered_driver_id IS NOT NULL)
          AND ROW(NEW.offered_driver_id,NEW.offer_expires_at,NEW.driver_id,NEW.status,
            NEW.pickup_lat,NEW.pickup_lng,NEW.actual_delivered_at) IS DISTINCT FROM
            ROW(OLD.offered_driver_id,OLD.offer_expires_at,OLD.driver_id,OLD.status,
              OLD.pickup_lat,OLD.pickup_lng,OLD.actual_delivered_at)))) THEN
      RAISE EXCEPTION 'ORDER_WEATHER_COMMAND_REQUIRED' USING ERRCODE='42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$fn$;

CREATE FUNCTION private.update_order_weather_support()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  v_old jsonb := OLD.weather_support;
  v_province text;
  v_program jsonb;
  v_sample jsonb;
  v_amount bigint;
  v_day date := (now() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date;
  v_new_offer boolean := NEW.driver_id IS NULL AND NEW.offered_driver_id IS NOT NULL
    AND NEW.status IN ('pending','confirmed') AND NEW.offer_expires_at > now()
    AND ROW(NEW.offered_driver_id, NEW.offer_expires_at) IS DISTINCT FROM
        ROW(OLD.offered_driver_id, OLD.offer_expires_at);
BEGIN
  NEW.weather_support := v_old;
  IF v_old->>'state'='paid' THEN RETURN NEW; END IF;

  IF v_old IS NOT NULL THEN
    IF v_old->>'state'='offered' AND NEW.driver_id::text=v_old->>'driver_id'
      AND OLD.driver_id IS NULL AND OLD.offer_expires_at > now()
      AND NEW.status='assigned'
      AND ROW(NEW.pickup_lat,NEW.pickup_lng) IS NOT DISTINCT FROM ROW(OLD.pickup_lat,OLD.pickup_lng) THEN
      NEW.weather_support := v_old || '{"state":"accepted"}';
      RETURN NEW;
    END IF;
    IF v_old->>'state'='accepted' AND NEW.driver_id::text=v_old->>'driver_id'
      AND NEW.status NOT IN ('cancelled','returned') THEN
      IF NEW.status='delivered' AND OLD.status IS DISTINCT FROM NEW.status THEN
        NEW.weather_support := v_old || '{"state":"paid"}';
      END IF;
      RETURN NEW;
    END IF;
    IF v_old->>'state'='offered' AND NOT v_new_offer
      AND NEW.driver_id IS NULL AND NEW.offered_driver_id::text=v_old->>'driver_id'
      AND NEW.offer_expires_at > now() AND NEW.status IN ('pending','confirmed')
      AND ROW(NEW.pickup_lat,NEW.pickup_lng) IS NOT DISTINCT FROM ROW(OLD.pickup_lat,OLD.pickup_lng) THEN
      RETURN NEW;
    END IF;
    UPDATE private.weather_budget_days
    SET committed=committed-(v_old->>'amount')::bigint
    WHERE province_code=v_old->>'province_code' AND local_date=(v_old->>'budget_date')::date;
    NEW.weather_support := NULL;
  END IF;
  IF NOT coalesce(v_new_offer,false) THEN RETURN NEW; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.system_settings WHERE key='weather_source'
      AND value->>'mode' IN ('demo','commercial')) THEN RETURN NEW; END IF;

  v_sample := private.weather_sample_json(NEW.pickup_lat,NEW.pickup_lng);
  IF v_sample IS NULL OR v_sample->>'condition' NOT IN ('rain','heat') THEN RETURN NEW; END IF;
  v_province := private.weather_province(NEW.pickup_lat,NEW.pickup_lng);
  SELECT value INTO v_program FROM public.system_settings
    WHERE key='weather_program:'||v_province FOR SHARE;
  v_amount := private.weather_amount(v_program,v_sample);
  IF v_amount <= 0 OR v_amount > (v_program->>'cap')::bigint THEN RETURN NEW; END IF;

  INSERT INTO private.weather_budget_days(province_code,local_date,committed)
  VALUES(v_province,v_day,v_amount)
  ON CONFLICT(province_code,local_date) DO UPDATE
  SET committed=private.weather_budget_days.committed+EXCLUDED.committed
  WHERE private.weather_budget_days.committed+EXCLUDED.committed <= (v_program->>'cap')::bigint;
  IF NOT FOUND THEN RETURN NEW; END IF;
  NEW.weather_support := v_sample || jsonb_build_object(
    'amount',v_amount,'province_code',v_province,'budget_date',v_day,
    'driver_id',NEW.offered_driver_id,'state','offered',
    'condition',CASE WHEN v_sample->>'condition'='rain'
      AND (v_sample->>'temperature')::numeric>=40 AND v_amount>(v_program->>'rain')::bigint
      THEN 'heat' ELSE v_sample->>'condition' END);
  RETURN NEW;
END;
$fn$;

CREATE FUNCTION private.credit_order_weather_support()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  support jsonb := NEW.weather_support;
  amount bigint;
BEGIN
  IF NEW.status <> 'delivered' OR OLD.status = 'delivered'
    OR support->>'state' IS DISTINCT FROM 'paid' THEN RETURN NEW; END IF;
  amount := (support->>'amount')::bigint;
  PERFORM pg_advisory_xact_lock(hashtextextended(NEW.driver_id::text,0));
  INSERT INTO public.driver_wallet_transactions(driver_id,order_id,transaction_type,
    amount,available_delta,idempotency_key,completed_at,metadata)
  VALUES(NEW.driver_id,NEW.id,'weather_support_credit',amount,amount,
    'order:'||NEW.id::text||':weather-support',clock_timestamp(),support)
  ON CONFLICT(idempotency_key) DO NOTHING;
  IF FOUND THEN UPDATE private.weather_budget_days SET paid = paid + amount
    WHERE province_code=support->>'province_code' AND local_date=(support->>'budget_date')::date;
  END IF;
  RETURN NEW;
END;
$fn$;

CREATE TRIGGER orders_04_guard_weather_support BEFORE INSERT OR UPDATE ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.guard_order_weather_support();
CREATE TRIGGER zz_orders_weather_reservation
BEFORE UPDATE OF offered_driver_id,offer_expires_at,driver_id,status,weather_support,pickup_lat,pickup_lng ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.update_order_weather_support();
CREATE TRIGGER zz_orders_weather_credit AFTER UPDATE OF status ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.credit_order_weather_support();

CREATE INDEX weather_unaccepted_orders_idx ON public.orders(offer_expires_at)
WHERE weather_support->>'state'='offered';

CREATE FUNCTION private.weather_expire_reservations()
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
  UPDATE public.orders SET weather_support=NULL
  WHERE id IN (
    SELECT id FROM public.orders WHERE weather_support->>'state'='offered'
      AND offer_expires_at <= now() ORDER BY offer_expires_at
    LIMIT 200 FOR UPDATE SKIP LOCKED
  );
$$;

CREATE FUNCTION private.weather_admin_overview()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $fn$
BEGIN
  IF NOT EXISTS(SELECT 1 FROM public.users WHERE id=auth.uid() AND role='admin') THEN
    RAISE EXCEPTION 'ADMIN_REQUIRED' USING ERRCODE='42501';
  END IF;
  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object('province_code',a.province_code,'province_name',a.province_name,
        'lat',a.lat,'lng',a.lng,'sample',s.sample,'program',
        COALESCE(p.value,'{"enabled":false,"rain":5000,"heat":3000,"cap":100000}'::jsonb),
        'amount',CASE WHEN provider.value->>'mode' IN ('demo','commercial')
          THEN private.weather_amount(p.value,s.sample) ELSE 0 END,
        'source_enabled',COALESCE(provider.value->>'mode' IN ('demo','commercial'),false),
        'committed',COALESCE(b.committed,0),'paid',COALESCE(b.paid,0))
      ORDER BY a.province_code)
    FROM private.weather_anchor_points() a
    CROSS JOIN LATERAL (SELECT private.weather_sample_json(a.lat,a.lng) AS sample) s
    LEFT JOIN public.system_settings provider ON provider.key='weather_source'
    LEFT JOIN public.system_settings p ON p.key='weather_program:'||a.province_code
    LEFT JOIN private.weather_budget_days b ON b.province_code=a.province_code
      AND b.local_date=(now() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
  ),'[]'::jsonb);
END;
$fn$;

CREATE FUNCTION private.weather_set_program(
  p_province text,p_enabled boolean,p_rain integer,p_heat integer,p_cap integer,p_reason text
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  v_actor uuid := auth.uid();
  v_before jsonb;
  v_after jsonb;
BEGIN
  IF NOT EXISTS(SELECT 1 FROM public.users WHERE id=v_actor AND role='admin') THEN
    RAISE EXCEPTION 'ADMIN_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_enabled IS NULL OR p_rain IS NULL OR p_heat IS NULL OR p_cap IS NULL OR p_reason IS NULL
    OR p_rain NOT BETWEEN 0 AND 100000 OR p_heat NOT BETWEEN 0 AND 100000
    OR p_cap NOT BETWEEN greatest(p_rain,p_heat) AND 100000000
    OR length(btrim(p_reason)) NOT BETWEEN 3 AND 300
    OR NOT EXISTS(SELECT 1 FROM private.weather_province_catalog() c
      JOIN public.driver_operating_areas a ON c.legacy_code=ltrim(a.province_code,'0')
      WHERE c.province_code=p_province AND a.enabled) THEN
    RAISE EXCEPTION 'WEATHER_PROGRAM_INVALID' USING ERRCODE='22023';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('weather-program:'||p_province,0));
  SELECT value INTO v_before FROM public.system_settings WHERE key='weather_program:'||p_province;
  v_after := jsonb_build_object('enabled',p_enabled,'rain',p_rain,'heat',p_heat,'cap',p_cap);
  INSERT INTO public.system_settings(key,value,updated_by) VALUES
    ('weather_program:'||p_province,v_after,v_actor)
  ON CONFLICT (key) DO UPDATE SET value=EXCLUDED.value,updated_by=v_actor,updated_at=clock_timestamp();
  INSERT INTO public.system_settings(key,value,updated_by) VALUES
    ('weather_program_audit:'||gen_random_uuid(),jsonb_build_object(
      'province_code',p_province,'before',v_before,'after',v_after,'reason',btrim(p_reason)),v_actor);
END;
$fn$;

CREATE FUNCTION private.weather_driver_status()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  v_driver public.drivers%ROWTYPE;
  v_sample jsonb;
  v_province text;
  v_program jsonb;
  v_amount bigint;
BEGIN
  SELECT * INTO v_driver FROM public.drivers WHERE user_id=auth.uid() AND is_available
    AND location_updated_at > now()-interval '10 minutes'
    AND current_lat IS NOT NULL AND current_lng IS NOT NULL;
  IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM public.system_settings WHERE key='weather_source'
      AND value->>'mode' IN ('demo','commercial')) THEN RETURN NULL; END IF;
  v_province := private.weather_province(v_driver.current_lat,v_driver.current_lng);
  SELECT value INTO v_program FROM public.system_settings WHERE key='weather_program:'||v_province;
  IF v_program->>'enabled' IS DISTINCT FROM 'true' THEN RETURN NULL; END IF;
  v_sample := COALESCE(private.weather_sample_json(v_driver.current_lat,v_driver.current_lng),
    '{"condition":"stale"}'::jsonb);
  v_amount := private.weather_amount(v_program,v_sample);
  IF EXISTS (SELECT 1 FROM private.weather_budget_days WHERE province_code=v_province
      AND local_date=(now() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
      AND committed+v_amount>(v_program->>'cap')::bigint) THEN v_amount:=0; END IF;
  RETURN v_sample || jsonb_build_object('amount',v_amount,'province_code',v_province);
END;
$fn$;

CREATE FUNCTION public.weather_admin_overview() RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' RETURN private.weather_admin_overview();
CREATE FUNCTION public.weather_driver_status() RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' RETURN private.weather_driver_status();
CREATE FUNCTION public.weather_set_program(p_province text,p_enabled boolean,p_rain integer,
  p_heat integer,p_cap integer,p_reason text) RETURNS void
LANGUAGE sql SECURITY INVOKER SET search_path=''
RETURN private.weather_set_program(p_province,p_enabled,p_rain,p_heat,p_cap,p_reason);

REVOKE ALL ON FUNCTION private.weather_request_samples(),private.weather_collect_samples(),
  private.weather_expire_reservations(),private.guard_order_weather_support(),
  private.update_order_weather_support(),private.credit_order_weather_support(),
  private.weather_anchor_points(),private.weather_province_catalog(),
  private.weather_province(double precision,double precision),
  private.weather_sample_json(double precision,double precision),private.weather_amount(jsonb,jsonb)
FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.weather_admin_overview(),public.weather_driver_status(),
  public.weather_set_program(text,boolean,integer,integer,integer,text),
  private.weather_admin_overview(),private.weather_driver_status(),
  private.weather_set_program(text,boolean,integer,integer,integer,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.weather_admin_overview(),public.weather_driver_status(),
  public.weather_set_program(text,boolean,integer,integer,integer,text),
  private.weather_admin_overview(),private.weather_driver_status(),
  private.weather_set_program(text,boolean,integer,integer,integer,text) TO authenticated;

CREATE OR REPLACE FUNCTION public.get_driver_wallet_summary()
RETURNS TABLE(available_balance bigint,held_balance bigint,today_income bigint)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $fn$
DECLARE v_driver_user_id uuid := auth.uid();
BEGIN
  IF v_driver_user_id IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.drivers WHERE user_id=v_driver_user_id) THEN
    RAISE EXCEPTION 'DRIVER_PROFILE_NOT_FOUND';
  END IF;
  RETURN QUERY
  SELECT COALESCE(sum(tx.available_delta),0)::bigint,
    COALESCE(sum(tx.held_delta),0)::bigint,
    COALESCE(sum(tx.amount) FILTER (WHERE tx.transaction_type IN
      ('prepaid_earning','cod_settlement','return_delivery_earning','return_earning','weather_support_credit')
      AND (COALESCE(tx.completed_at,tx.created_at) AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
        = (now() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date),0)::bigint
  FROM public.driver_wallet_transactions tx
  WHERE tx.driver_id=v_driver_user_id AND tx.status='completed';
END;
$fn$;
REVOKE ALL ON FUNCTION public.get_driver_wallet_summary() FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.get_driver_wallet_summary() TO authenticated;

SELECT cron.schedule('weather-request-samples','*/5 * * * *','SELECT private.weather_request_samples()');
SELECT cron.schedule('weather-collect-samples','* * * * *','SELECT private.weather_collect_samples()');
SELECT cron.schedule('weather-expire-reservations','* * * * *','SELECT private.weather_expire_reservations()');
