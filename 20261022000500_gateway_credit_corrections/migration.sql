BEGIN;
SET LOCAL lock_timeout='5s';
CREATE TABLE gateway_customer_credit_sources (
  request_id TEXT NOT NULL REFERENCES gateway_billing_events(request_id) ON DELETE RESTRICT,
  source_key TEXT NOT NULL, bucket TEXT NOT NULL CHECK(bucket IN ('GRANT','QUOTA','BONUS')),
  source_order INT NOT NULL, credits INT NOT NULL CHECK(credits>0),expires_at TIMESTAMPTZ,
  subscription_id TEXT NOT NULL REFERENCES credit_balance_states(subscription_id) ON DELETE RESTRICT,
  credit_transaction_id TEXT NOT NULL REFERENCES credit_transactions(id) ON DELETE RESTRICT,
  PRIMARY KEY(request_id,bucket,source_key)
);
CREATE TABLE gateway_customer_credit_corrections (
  request_id TEXT PRIMARY KEY REFERENCES gateway_customer_usage_authority(request_id) ON DELETE RESTRICT,
  plan_hash TEXT NOT NULL,original_receipt_id TEXT NOT NULL REFERENCES gateway_usage_settlement_receipts(id) ON DELETE RESTRICT,
  subscription_id TEXT NOT NULL REFERENCES credit_balance_states(subscription_id) ON DELETE RESTRICT,
  delta_credits INT NOT NULL,expired_credits INT NOT NULL CHECK(expired_credits>=0),
  credit_transaction_id TEXT UNIQUE REFERENCES credit_transactions(id) ON DELETE RESTRICT,
  quota_before INT NOT NULL,bonus_before INT NOT NULL,quota_after INT NOT NULL,bonus_after INT NOT NULL,
  from_grant INT NOT NULL CHECK(from_grant>=0),slices JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK ((delta_credits=0)=(credit_transaction_id IS NULL)),
  CHECK(expired_credits<=GREATEST(-delta_credits,0))
);
CREATE TRIGGER gateway_customer_credit_sources_immutable BEFORE UPDATE OR DELETE ON gateway_customer_credit_sources
  FOR EACH ROW EXECUTE FUNCTION gateway_customer_correction_immutable();
CREATE TRIGGER gateway_customer_credit_corrections_immutable BEFORE UPDATE OR DELETE ON gateway_customer_credit_corrections
  FOR EACH ROW EXECUTE FUNCTION gateway_customer_correction_immutable();
-- 鍒濇鎵ｅ噺鏉ユ簮鍙兘涓庡師璧勯噾浜ゆ槗鍚屼竴浜嬪姟寤虹珛锛屼笉鑳藉湪缁撶畻鍚庤拷鍔犲彲閫€鏉ユ簮銆?CREATE FUNCTION guard_gateway_credit_source_insert() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM gateway_customer_usage_authority WHERE request_id=NEW.request_id AND initial_state='APPLIED')
 THEN RAISE EXCEPTION 'credit source already frozen: %',NEW.request_id; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER gateway_credit_source_insert_guard BEFORE INSERT ON gateway_customer_credit_sources
 FOR EACH ROW EXECUTE FUNCTION guard_gateway_credit_source_insert();
CREATE FUNCTION assert_gateway_credit_source_initial() RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE a gateway_usage_settlement_anchors;r gateway_usage_settlement_receipts;t credit_transactions;
BEGIN
 SELECT * INTO a FROM gateway_usage_settlement_anchors WHERE request_id=NEW.request_id;
 SELECT * INTO r FROM gateway_usage_settlement_receipts WHERE request_id=NEW.request_id AND token_usage_id IS NOT NULL
  AND billing_unit='CREDITS' AND policy_version IN ('gateway-settlement-v2','gateway-settlement-v3-customer-authority') ORDER BY created_at LIMIT 1;
 SELECT * INTO t FROM credit_transactions WHERE id=NEW.credit_transaction_id;
 IF r.id IS NULL OR a.billing_unit IS DISTINCT FROM 'CREDITS' OR t.type::text IS DISTINCT FROM 'CONSUME'
  OR t.request_id IS DISTINCT FROM NEW.request_id OR t.subscription_id IS DISTINCT FROM NEW.subscription_id
  OR t.user_id IS DISTINCT FROM a.user_id OR t.tenant_id IS DISTINCT FROM a.tenant_id OR t.product_id IS DISTINCT FROM a.product_id
  OR NEW.subscription_id IS DISTINCT FROM COALESCE(a.subscription_id,a.coding_plan_entitlement_id)
  OR -t.credits_amount IS DISTINCT FROM r.credit_amount
  OR (SELECT SUM(credits) FROM gateway_customer_credit_sources WHERE request_id=NEW.request_id) IS DISTINCT FROM r.credit_amount::bigint
  OR EXISTS(SELECT 1 FROM gateway_customer_credit_sources WHERE request_id=NEW.request_id AND credit_transaction_id<>t.id)
 THEN RAISE EXCEPTION 'credit initial source proof mismatch: %',NEW.request_id; END IF;
 RETURN NULL;
END; $$;
CREATE CONSTRAINT TRIGGER gateway_credit_source_initial_proof AFTER INSERT ON gateway_customer_credit_sources
 DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION assert_gateway_credit_source_initial();
CREATE FUNCTION assert_gateway_customer_credit_correction(rid TEXT) RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE a gateway_customer_usage_authority; r gateway_customer_credit_corrections;
  original gateway_usage_settlement_receipts; anchor gateway_usage_settlement_anchors;t credit_transactions;
BEGIN
  SELECT * INTO a FROM gateway_customer_usage_authority WHERE request_id=rid;
  SELECT * INTO r FROM gateway_customer_credit_corrections WHERE request_id=rid;
  IF a.correction_state<>'APPLIED' AND r.request_id IS NULL THEN RETURN; END IF;
  SELECT * INTO original FROM gateway_usage_settlement_receipts WHERE id=r.original_receipt_id;
  SELECT * INTO anchor FROM gateway_usage_settlement_anchors WHERE request_id=rid;
  IF r.request_id IS NULL OR a.correction_state<>'APPLIED' OR a.initial_state<>'APPLIED'
    OR a.selected_basis<>'MAGPIE' OR NOT a.provider_authenticated
    OR anchor.billing_unit<>'CREDITS' OR a.correction_plan->>'billingUnit'<>'CREDITS'
    OR original.request_id IS DISTINCT FROM rid OR original.billing_unit<>'CREDITS'
    OR original.credit_amount IS DISTINCT FROM (a.correction_plan->>'originalAmount')::int
    OR original.id IS DISTINCT FROM a.correction_plan->>'originalReceiptId'
    OR anchor.anchor_hash IS DISTINCT FROM a.correction_plan->>'anchorHash'
    OR anchor.pricing_hash IS DISTINCT FROM a.correction_plan->>'pricingHash'
    OR a.provider_hash IS DISTINCT FROM a.correction_plan->>'evidenceHash'
    OR r.subscription_id IS DISTINCT FROM COALESCE(anchor.subscription_id,anchor.coding_plan_entitlement_id)
    OR r.delta_credits IS DISTINCT FROM (a.correction_plan->>'deltaAmount')::int
    OR original.credit_amount+r.delta_credits IS DISTINCT FROM (a.correction_plan->>'targetAmount')::int
    OR (SELECT COALESCE(SUM(credits),0) FROM gateway_customer_credit_sources WHERE request_id=rid)<>original.credit_amount
    THEN RAISE EXCEPTION 'credit customer correction lacks immutable authority: %',rid; END IF;
  IF r.delta_credits<>0 THEN
    SELECT * INTO t FROM credit_transactions WHERE id=r.credit_transaction_id;
    IF t.id IS NULL OR t.idempotency_key IS DISTINCT FROM 'gateway:customer-credits-correction:'||rid
      OR t.request_id IS DISTINCT FROM rid OR t.subscription_id IS DISTINCT FROM r.subscription_id
      OR t.user_id IS DISTINCT FROM anchor.user_id OR t.tenant_id IS DISTINCT FROM anchor.tenant_id
      OR t.product_id IS DISTINCT FROM anchor.product_id OR t.credits_amount IS DISTINCT FROM -r.delta_credits
      OR t.quota_after<>r.quota_after OR t.bonus_after<>r.bonus_after
      OR t.type::text IS DISTINCT FROM (CASE WHEN r.delta_credits>0 THEN 'CONSUME' ELSE 'REFUND' END)
      THEN RAISE EXCEPTION 'credit correction transaction mismatch: %',rid; END IF;
  END IF;
  IF (SELECT COALESCE(SUM((s->>'credits')::int),0) FROM jsonb_array_elements(r.slices) s)<>abs(r.delta_credits)
    OR (SELECT COALESCE(SUM((s->>'credits')::int),0) FROM jsonb_array_elements(r.slices) s WHERE (s->>'expired')::boolean)<>r.expired_credits
    OR EXISTS(SELECT 1 FROM jsonb_array_elements(r.slices)s WHERE (s->>'credits')::int<=0 OR s->>'bucket' NOT IN ('GRANT','QUOTA','BONUS'))
    OR r.quota_after-r.quota_before+r.bonus_after-r.bonus_before+r.expired_credits+
      (CASE WHEN r.delta_credits>0 THEN -r.from_grant ELSE COALESCE((SELECT SUM((s->>'credits')::int)
        FROM jsonb_array_elements(r.slices)s WHERE s->>'bucket'='GRANT' AND NOT (s->>'expired')::boolean),0) END) <> -r.delta_credits
    OR (r.delta_credits<0 AND EXISTS(
      SELECT 1 FROM (SELECT s->>'bucket' AS bucket,s->>'source' AS source,SUM((s->>'credits')::int) AS credits
        FROM jsonb_array_elements(r.slices)s GROUP BY s->>'bucket',s->>'source') used
      LEFT JOIN gateway_customer_credit_sources src ON src.request_id=rid AND src.bucket=used.bucket AND src.source_key=used.source
      WHERE src.request_id IS NULL OR used.credits>src.credits
    )) THEN RAISE EXCEPTION 'credit correction source conservation failed: %',rid; END IF;
END; $$;
CREATE OR REPLACE FUNCTION assert_gateway_customer_correction() RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
  rid TEXT; a gateway_customer_usage_authority; r gateway_customer_correction_receipts;
  original gateway_usage_settlement_receipts; t balance_transactions; reversal_total NUMERIC;
BEGIN
  IF TG_TABLE_NAME='balance_transactions' THEN
    rid:=substring(NEW.operation_key FROM length('gateway:customer-correction:')+1);
  ELSE rid:=NEW.request_id; END IF;
  SELECT * INTO a FROM gateway_customer_usage_authority WHERE request_id=rid;
  IF a.correction_plan->>'billingUnit'='CREDITS' THEN
    PERFORM assert_gateway_customer_credit_correction(rid); RETURN NULL;
  END IF;
  SELECT * INTO r FROM gateway_customer_correction_receipts WHERE request_id=rid;
  IF TG_TABLE_NAME='balance_transactions' OR a.correction_state='APPLIED' OR r.request_id IS NOT NULL THEN
    SELECT * INTO original FROM gateway_usage_settlement_receipts WHERE id=r.original_receipt_id;
    IF r.request_id IS NULL OR a.correction_state<>'APPLIED' OR a.selected_basis<>'MAGPIE'
      OR a.initial_state<>'APPLIED' OR NOT a.provider_authenticated OR a.correction_plan IS NULL
      OR a.provider_hash IS DISTINCT FROM r.provider_hash
      OR a.correction_plan->>'evidenceHash' IS DISTINCT FROM r.provider_hash
      OR a.correction_plan->>'originalReceiptId' IS DISTINCT FROM r.original_receipt_id
      OR a.correction_plan->>'requestId' IS DISTINCT FROM rid
      OR (a.correction_plan->>'deltaAmount')::numeric IS DISTINCT FROM r.delta_amount
      OR (a.correction_plan->>'originalAmount')::numeric IS DISTINCT FROM original.amount_usd
      OR (a.correction_plan->>'targetAmount')::numeric IS DISTINCT FROM original.amount_usd+r.delta_amount
      OR original.request_id IS DISTINCT FROM rid
      OR original.anchor_hash IS DISTINCT FROM a.correction_plan->>'anchorHash'
      OR original.pricing_hash IS DISTINCT FROM a.correction_plan->>'pricingHash'
      OR original.billing_unit IS DISTINCT FROM r.billing_unit
      OR r.billing_account_id IS DISTINCT FROM (
        SELECT billing_account_id FROM gateway_usage_settlement_anchors WHERE request_id=rid
      ) THEN RAISE EXCEPTION 'customer correction lacks financial proof: %',rid; END IF;
    IF r.delta_amount<>0 THEN
      SELECT * INTO t FROM balance_transactions WHERE id=r.balance_transaction_id;
      IF t.id IS NULL OR t.operation_key IS DISTINCT FROM 'gateway:customer-correction:'||rid
        OR t.billing_account_id IS DISTINCT FROM r.billing_account_id
        OR t.amount_usd IS DISTINCT FROM -r.delta_amount OR t.balance_after_usd IS DISTINCT FROM r.balance_after_usd
        OR t.type::text IS DISTINCT FROM (CASE WHEN r.delta_amount>0 THEN 'CONSUME' ELSE 'ADJUST' END)
        OR t.user_id IS DISTINCT FROM (SELECT user_id FROM gateway_usage_settlement_anchors WHERE request_id=rid)
        OR t.tenant_id IS DISTINCT FROM (SELECT tenant_id FROM gateway_usage_settlement_anchors WHERE request_id=rid)
        OR t.product_id IS DISTINCT FROM (SELECT product_id FROM gateway_usage_settlement_anchors WHERE request_id=rid)
        OR t.token_usage_id IS NOT NULL THEN RAISE EXCEPTION 'customer correction transaction mismatch: %',rid; END IF;
    END IF;
    SELECT COALESCE(SUM(paid_usd+bonus_usd),0) INTO reversal_total FROM gateway_customer_balance_reversals WHERE request_id=rid;
    IF reversal_total<>GREATEST(-r.delta_amount,0) OR EXISTS (
      SELECT 1 FROM gateway_customer_balance_reversals v JOIN balance_consumption_allocations x ON x.id=v.allocation_id
      WHERE v.request_id=rid AND (x.source<>'BALANCE_GRANT' OR x.token_usage_id IS DISTINCT FROM original.token_usage_id
        OR x.billing_account_id IS DISTINCT FROM r.billing_account_id OR v.billing_account_id IS DISTINCT FROM r.billing_account_id
        OR x.balance_grant_id IS DISTINCT FROM v.balance_grant_id
        OR v.paid_usd>x.recognized_revenue_usd OR v.bonus_usd>x.bonus_consumed_usd)
    ) THEN RAISE EXCEPTION 'customer correction refund allocation mismatch: %',rid; END IF;
  END IF;
  RETURN NULL;
END;
$$;
CREATE CONSTRAINT TRIGGER gateway_customer_credit_correction_proof AFTER INSERT ON gateway_customer_credit_corrections
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION assert_gateway_customer_correction();
-- 鍘熼绗斿洖鎵т粛瑕佹眰鍞竴鍒濇 mutation锛涘彧鎺掗櫎鍙︽湁姘镐箙宸鍥炴墽鐨勮拷鍔犱氦鏄撱€?DO $$ DECLARE d TEXT; needle TEXT:='WHERE tx."request_id" = receipt."request_id";'; BEGIN
 SELECT pg_get_functiondef('assert_gateway_financial_receipt_terminal_pair(text)'::regprocedure) INTO d;
 IF length(d)-length(replace(d,needle,''))<>length(needle) THEN RAISE EXCEPTION 'credit original receipt count contract mismatch'; END IF;
 EXECUTE replace(d,needle,'WHERE tx."request_id" = receipt."request_id" AND NOT EXISTS
   (SELECT 1 FROM gateway_customer_credit_corrections c WHERE c.credit_transaction_id=tx.id);');
END; $$;
COMMIT;
