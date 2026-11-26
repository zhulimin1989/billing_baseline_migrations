BEGIN;
SET LOCAL lock_timeout = '5s';

-- 浠呮柊澧炴樉寮忔巿鏉冪殑鏂拌姹傦紱涓嶆洿鏂板巻鍙茶瘉鎹€佽处鍗曟垨璧勯噾銆?CREATE OR REPLACE FUNCTION gateway_official_estimate_receipt_proof() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.payload#>>'{customerFinancialAuthority,basis}'='NORMALIZED_ESTIMATED' THEN
    IF NOT EXISTS (
      SELECT 1 FROM gateway_estimate_settlement_inbox i JOIN gateway_billing_events b ON b.request_id=i.request_id
      WHERE b.id=NEW.gateway_billing_event_id AND i.request_id=NEW.request_id
        AND i.parent_authenticated AND i.child_authenticated AND i.final_event=b.raw_event
        AND i.child_payload->>'outcome'='estimated'
        AND ((i.parent_payload->>'customer_usage_policy'='official-text-estimate-v1'
              AND i.final_event->>'official_estimate_receipt'=i.child_payload->>'event_id')
          OR (i.parent_payload->>'customer_usage_policy' IN ('magpie-estimate-settle-v1','magpie-input-only-timeout-v1')
              AND i.final_event->>'magpie_estimate_receipt'=i.child_payload->>'event_id'
              AND i.child_payload#>>'{usage_estimate,source}'='gateway_heuristic'
              AND i.child_payload#>>'{usage_estimate,estimator}'='magpie-bytes-v1'
              AND (i.parent_payload->>'customer_usage_policy'='magpie-estimate-settle-v1'
                OR (i.parent_payload->>'is_stream'='false'
                  AND i.parent_payload->>'status'='failure'
                  AND i.parent_payload->>'status_code'='504'
                  AND i.parent_payload->>'quota_settlement'='skipped'
                  AND (i.child_payload#>>'{usage_estimate,dimensions,input_tokens,value}')::numeric>0
                  AND i.child_payload#>>'{usage_estimate,dimensions,output_tokens,value}'='0'))))
    ) THEN RAISE EXCEPTION 'estimated customer receipt has no authenticated immutable evidence'; END IF;
  END IF;
  RETURN NEW;
END;
$$;

COMMIT;
