BEGIN;
SET LOCAL lock_timeout = '5s';

-- 鍙墿灞曟槑纭殑鏂版巿鏉冿紱review-v1銆佹棫闆惰处鍗曚笉鑷姩琛ユ墸銆?CREATE OR REPLACE FUNCTION gateway_official_estimate_receipt_proof() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.payload#>>'{customerFinancialAuthority,basis}'='NORMALIZED_ESTIMATED' THEN
    IF NOT EXISTS (
      SELECT 1 FROM gateway_estimate_settlement_inbox i JOIN gateway_billing_events b ON b.request_id=i.request_id
      WHERE b.id=NEW.gateway_billing_event_id AND i.request_id=NEW.request_id
        AND i.parent_authenticated AND i.child_authenticated AND i.final_event=b.raw_event
        AND i.child_payload->>'outcome'='estimated'
        AND ((i.parent_payload->>'customer_usage_policy'='official-text-estimate-v1'
              AND i.final_event->>'official_estimate_receipt'=i.child_payload->>'event_id')
          OR (i.parent_payload->>'customer_usage_policy'='magpie-estimate-settle-v1'
              AND i.final_event->>'magpie_estimate_receipt'=i.child_payload->>'event_id'
              AND i.child_payload#>>'{usage_estimate,source}'='gateway_heuristic'
              AND i.child_payload#>>'{usage_estimate,estimator}'='magpie-bytes-v1'))
    ) THEN RAISE EXCEPTION 'estimated customer receipt has no authenticated immutable evidence'; END IF;
  END IF;
  RETURN NEW;
END;
$$;

-- 璇锋眰绾т徊瑁佷簨瀹炰笌宸璁″垝锛涘師濮嬭储鍔″洖鎵у缁堜笉鍙樸€?CREATE TABLE gateway_customer_usage_authority (
  request_id TEXT PRIMARY KEY,
  selected_payload JSONB NOT NULL,
  selected_hash TEXT NOT NULL,
  selected_basis TEXT NOT NULL CHECK(selected_basis IN ('PROVIDER','MAGPIE')),
  initial_state TEXT NOT NULL DEFAULT 'PENDING' CHECK(initial_state IN ('PENDING','APPLIED','REVIEW')),
  provider_payload JSONB,
  provider_hash TEXT,
  provider_authenticated BOOLEAN NOT NULL DEFAULT FALSE,
  correction_state TEXT NOT NULL DEFAULT 'NONE' CHECK(correction_state IN ('NONE','PENDING','REVIEW','APPLIED')),
  correction_plan JSONB,
  last_reason TEXT,
  next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK((provider_payload IS NULL)=(provider_hash IS NULL)),
  CHECK(provider_payload IS NULL OR provider_authenticated),
  CHECK(correction_state='NONE' OR (provider_payload IS NOT NULL AND selected_basis='MAGPIE')),
  -- 闈為浂宸璧勯噾鍘熻鎺ュ叆鍓嶏紝鏁版嵁搴撳悓鏍风姝㈡妸鏈繃璐﹁鍒掓爣鎴愬凡瀹屾垚銆?  CONSTRAINT gateway_customer_usage_authority_zero_correction_check CHECK(correction_state<>'APPLIED' OR (correction_plan IS NOT NULL AND (correction_plan->>'deltaAmount')::numeric=0))
);
CREATE INDEX gateway_customer_usage_authority_retry_idx ON gateway_customer_usage_authority(next_attempt_at,request_id)
  WHERE initial_state='PENDING' OR correction_state='PENDING';
CREATE FUNCTION gateway_customer_usage_authority_immutable() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'customer usage authority is immutable'; END IF;
 IF NEW.request_id IS DISTINCT FROM OLD.request_id OR NEW.selected_payload IS DISTINCT FROM OLD.selected_payload
   OR NEW.selected_hash IS DISTINCT FROM OLD.selected_hash OR NEW.selected_basis IS DISTINCT FROM OLD.selected_basis
   OR NEW.created_at IS DISTINCT FROM OLD.created_at
   OR (OLD.provider_payload IS NOT NULL AND (NEW.provider_payload IS DISTINCT FROM OLD.provider_payload OR NEW.provider_hash IS DISTINCT FROM OLD.provider_hash))
   OR (OLD.provider_authenticated AND NOT NEW.provider_authenticated)
   OR (OLD.initial_state='APPLIED' AND NEW.initial_state<>'APPLIED')
   OR (OLD.correction_plan IS NOT NULL AND NEW.correction_plan IS DISTINCT FROM OLD.correction_plan)
   OR (OLD.correction_state='APPLIED' AND NEW.correction_state<>'APPLIED') THEN
   RAISE EXCEPTION 'customer usage authority is immutable';
 END IF;
 RETURN NEW;
END;
$$;
CREATE TRIGGER gateway_customer_usage_authority_immutable BEFORE UPDATE OR DELETE ON gateway_customer_usage_authority
FOR EACH ROW EXECUTE FUNCTION gateway_customer_usage_authority_immutable();
COMMIT;
