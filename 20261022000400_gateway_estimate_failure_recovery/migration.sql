BEGIN;
SET LOCAL lock_timeout = '5s';

-- Inbox 鏄緟澶勭悊鎸囬拡锛涘け璐ュ皾璇曚粛淇濈暀鍦?append-only gateway_usage_estimates锛?-- 浠呭厑璁告湭鍐荤粨璐㈠姟杈撳叆鏃讹紝浠庡け璐ュ崟鍚戞檵鍗囦负鍚岃皟鐢ㄧ殑宸查獙绛炬垚鍔熶及绠椼€?CREATE FUNCTION gateway_estimate_child_may_recover(old_child JSONB,new_child JSONB,final_event JSONB,authenticated BOOLEAN)
RETURNS BOOLEAN LANGUAGE SQL IMMUTABLE AS $$
  SELECT COALESCE(authenticated AND final_event IS NULL
    AND old_child->>'outcome' IN ('timeout','unavailable','input_unavailable')
    AND new_child->>'outcome'='estimated'
    AND new_child->>'event_id'<>old_child->>'event_id'
    AND new_child->>'request_id'=old_child->>'request_id'
    AND new_child->>'usage_event_id'=old_child->>'usage_event_id'
    AND new_child->>'model'=old_child->>'model'
    AND new_child->>'producer_build_sha'=old_child->>'producer_build_sha',FALSE)
$$;
CREATE OR REPLACE FUNCTION gateway_estimate_settlement_immutable() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'estimated settlement evidence is immutable'; END IF;
  IF NEW.request_id IS DISTINCT FROM OLD.request_id OR NEW.usage_event_id IS DISTINCT FROM OLD.usage_event_id
    OR NEW.created_at IS DISTINCT FROM OLD.created_at
    OR (OLD.parent_payload IS NOT NULL AND (NEW.parent_payload IS DISTINCT FROM OLD.parent_payload OR NEW.parent_hash IS DISTINCT FROM OLD.parent_hash))
    OR (OLD.child_payload IS NOT NULL AND (NEW.child_payload IS DISTINCT FROM OLD.child_payload OR NEW.child_hash IS DISTINCT FROM OLD.child_hash)
      AND NOT (gateway_estimate_child_may_recover(OLD.child_payload,NEW.child_payload,OLD.final_event,NEW.child_authenticated)
        AND EXISTS (SELECT 1 FROM gateway_usage_estimates e WHERE e.event_id=OLD.child_payload->>'event_id' AND e.payload=OLD.child_payload)
        AND EXISTS (SELECT 1 FROM gateway_usage_estimates e WHERE e.event_id=NEW.child_payload->>'event_id' AND e.payload=NEW.child_payload)))
    OR (OLD.final_event IS NOT NULL AND (NEW.final_event IS DISTINCT FROM OLD.final_event OR NEW.final_event_hash IS DISTINCT FROM OLD.final_event_hash))
    OR (OLD.parent_authenticated AND NOT NEW.parent_authenticated)
    OR (OLD.child_authenticated AND NOT NEW.child_authenticated)
    OR (OLD.state='SETTLED' AND NEW.state<>'SETTLED') THEN
    RAISE EXCEPTION 'estimated settlement evidence is immutable';
  END IF;
  RETURN NEW;
END;
$$;
CREATE INDEX gateway_customer_correction_projection_retry_idx
  ON gateway_customer_usage_authority(next_attempt_at,request_id)
  WHERE correction_state='APPLIED' AND projection_state='PENDING';
COMMIT;
