BEGIN;
SET LOCAL lock_timeout = '5s';

-- 鍙帴鏀舵柊绛栫暐浜嬩欢锛屼笉鎵弿/琛ユ墸宸插畬鎴愮殑鍘嗗彶闆惰处鍗曪紝涓嶅瓨鎻愮ず璇嶆垨鍝嶅簲姝ｆ枃銆?CREATE TABLE gateway_estimate_settlement_inbox (
  request_id TEXT PRIMARY KEY,
  usage_event_id TEXT NOT NULL UNIQUE,
  parent_payload JSONB,
  parent_hash TEXT,
  parent_authenticated BOOLEAN NOT NULL DEFAULT FALSE,
  child_payload JSONB,
  child_hash TEXT,
  child_authenticated BOOLEAN NOT NULL DEFAULT FALSE,
  final_event JSONB,
  final_event_hash TEXT,
  state TEXT NOT NULL DEFAULT 'PENDING' CHECK (state IN ('PENDING','REVIEW','READY','SETTLED')),
  last_reason TEXT,
  next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK ((parent_payload IS NULL) = (parent_hash IS NULL)),
  CHECK ((child_payload IS NULL) = (child_hash IS NULL)),
  CHECK ((final_event IS NULL) = (final_event_hash IS NULL)),
  CHECK (final_event IS NULL OR (parent_payload IS NOT NULL AND child_payload IS NOT NULL
    AND parent_authenticated AND child_authenticated)),
  CHECK (state NOT IN ('READY','SETTLED') OR final_event IS NOT NULL)
);
CREATE INDEX gateway_estimate_settlement_pending_idx ON gateway_estimate_settlement_inbox(next_attempt_at,request_id)
  WHERE state <> 'SETTLED' AND parent_payload IS NOT NULL;

CREATE FUNCTION gateway_estimate_settlement_immutable() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'estimated settlement evidence is immutable'; END IF;
  IF NEW.request_id IS DISTINCT FROM OLD.request_id OR NEW.usage_event_id IS DISTINCT FROM OLD.usage_event_id
    OR NEW.created_at IS DISTINCT FROM OLD.created_at
    OR (OLD.parent_payload IS NOT NULL AND (NEW.parent_payload IS DISTINCT FROM OLD.parent_payload OR NEW.parent_hash IS DISTINCT FROM OLD.parent_hash))
    OR (OLD.child_payload IS NOT NULL AND (NEW.child_payload IS DISTINCT FROM OLD.child_payload OR NEW.child_hash IS DISTINCT FROM OLD.child_hash))
    OR (OLD.final_event IS NOT NULL AND (NEW.final_event IS DISTINCT FROM OLD.final_event OR NEW.final_event_hash IS DISTINCT FROM OLD.final_event_hash))
    OR (OLD.parent_authenticated AND NOT NEW.parent_authenticated)
    OR (OLD.child_authenticated AND NOT NEW.child_authenticated)
    OR (OLD.state='SETTLED' AND NEW.state<>'SETTLED') THEN
    RAISE EXCEPTION 'estimated settlement evidence is immutable';
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER gateway_estimate_settlement_immutable BEFORE UPDATE OR DELETE ON gateway_estimate_settlement_inbox
  FOR EACH ROW EXECUTE FUNCTION gateway_estimate_settlement_immutable();

-- 浠呮墿灞?basis锛涢噾棰?缁村害蹇呴』涓庝笉鍙彉 anchor 瀹屽叏鐩哥瓑锛屽師鏈夎祫閲戙€佷綑棰濄€乺eceipt 璇佹槑涓嶅彉銆?DO $$
DECLARE signature TEXT; definition TEXT; patched TEXT; predicate TEXT; expected_count INT;
  original_oid OID; original_owner OID; original_acl ACLITEM[];
BEGIN
  FOREACH signature IN ARRAY ARRAY[
    'public.assert_gateway_balance_customer_financial_authority(text)',
    'public.assert_gateway_financial_receipt_terminal_pair(text)'
  ] LOOP
    SELECT oid,proowner,proacl,pg_get_functiondef(oid) INTO original_oid,original_owner,original_acl,definition
      FROM pg_proc WHERE oid=to_regprocedure(signature);
    predicate := CASE WHEN signature LIKE '%balance_customer%'
      THEN 'basis = ''NORMALIZED_EXACT''' ELSE 'settlement_basis = ''NORMALIZED_EXACT''' END;
    expected_count := CASE WHEN signature LIKE '%balance_customer%' THEN 1 ELSE 2 END;
    IF original_oid IS NULL OR position('gateway-customer-settlement-v2' IN definition)=0
      OR length(definition)-length(replace(definition,predicate,'')) <> expected_count*length(predicate)
      OR length(definition)-length(replace(definition,'''NORMALIZED_EXACT'',','')) <> length('''NORMALIZED_EXACT'',') THEN
      RAISE EXCEPTION 'unexpected financial authority definition: %',signature;
    END IF;
    patched := replace(replace(definition,'''NORMALIZED_EXACT'',','''NORMALIZED_EXACT'', ''NORMALIZED_ESTIMATED'',')
      ,predicate,replace(predicate,'= ''NORMALIZED_EXACT''','IN (''NORMALIZED_EXACT'', ''NORMALIZED_ESTIMATED'')'));
    EXECUTE patched;
    IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE oid=original_oid AND proowner=original_owner
      AND proacl IS NOT DISTINCT FROM original_acl AND pg_get_functiondef(oid)=patched) THEN
      RAISE EXCEPTION 'financial authority identity changed: %',signature;
    END IF;
  END LOOP;
END;
$$;

-- 搴旂敤灞備箣澶栧啀绾︽潫锛氫及绠楁墸璐瑰繀椤诲搴斿弻绛惧悕銆佸敮涓€鍐荤粨鐨勭埗/瀛愯瘉鎹€?CREATE FUNCTION gateway_official_estimate_receipt_proof() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.payload#>>'{customerFinancialAuthority,basis}'='NORMALIZED_ESTIMATED' THEN
    IF NOT EXISTS (
      SELECT 1 FROM gateway_estimate_settlement_inbox i JOIN gateway_billing_events b ON b.request_id=i.request_id
      WHERE b.id=NEW.gateway_billing_event_id AND i.request_id=NEW.request_id
        AND i.parent_authenticated AND i.child_authenticated AND i.final_event=b.raw_event
        AND i.final_event->>'official_estimate_receipt'=i.child_payload->>'event_id'
        AND i.parent_payload->>'customer_usage_policy'='official-text-estimate-v1'
        AND i.child_payload->>'outcome'='estimated'
    ) THEN RAISE EXCEPTION 'official estimated customer receipt has no authenticated immutable evidence'; END IF;
  END IF;
  RETURN NEW;
END;
$$;
CREATE CONSTRAINT TRIGGER gateway_official_estimate_receipt_proof AFTER INSERT OR UPDATE ON gateway_usage_settlement_receipts
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION gateway_official_estimate_receipt_proof();
COMMIT;
