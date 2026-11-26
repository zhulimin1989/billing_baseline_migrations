BEGIN;
SET LOCAL lock_timeout = '15s';

-- QUARANTINED/SKIPPED are terminal non-financial outcomes. They do not own a
-- funding reservation, so their sparse FIFO anchor must not hold later
-- reservations for the same account. Keep FAILED in the queue: it may still
-- represent a retryable financial path and must remain conservative.
CREATE OR REPLACE FUNCTION dequeue_terminal_unreserved_settlement_anchor() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW."status" IN ('QUARANTINED', 'SKIPPED')
     AND (TG_OP = 'INSERT' OR OLD."status" IS DISTINCT FROM NEW."status")
  THEN
    DELETE FROM "gateway_usage_unreserved_queue"
     WHERE "gateway_billing_event_id" = NEW."id";
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS gateway_billing_events_dequeue_terminal_unreserved
  ON "gateway_billing_events";
CREATE TRIGGER gateway_billing_events_dequeue_terminal_unreserved
AFTER INSERT OR UPDATE OF "status" ON "gateway_billing_events"
FOR EACH ROW EXECUTE FUNCTION dequeue_terminal_unreserved_settlement_anchor();

-- Repair only stale technical queue rows whose event is already terminal and
-- has no reservation. Events, receipts, balances, and historical evidence are
-- untouched; this only restores the queue invariant for future reservations.
DELETE FROM "gateway_usage_unreserved_queue" q
 USING "gateway_billing_events" e
 WHERE e."id" = q."gateway_billing_event_id"
   AND e."status" IN ('QUARANTINED', 'SKIPPED')
   AND NOT EXISTS (
     SELECT 1
       FROM "gateway_usage_funding_reservations" r
      WHERE r."gateway_billing_event_id" = q."gateway_billing_event_id"
   );

COMMIT;
