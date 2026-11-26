BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '30s';

-- 鏃犵埗澶栭敭锛欿afka 涔卞簭鏃朵及绠楀厑璁稿厛鏀讹紱鍙寜鍘熷 event_id 璇诲彇鍏宠仈銆?CREATE TABLE gateway_usage_estimates (
  event_id TEXT PRIMARY KEY,
  request_id TEXT NOT NULL,
  usage_event_id TEXT NOT NULL,
  payload_hash TEXT NOT NULL,
  payload JSONB NOT NULL,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX gateway_usage_estimates_parent_idx ON gateway_usage_estimates(request_id,usage_event_id);

CREATE TABLE gateway_billing_sessions (
  request_id TEXT PRIMARY KEY,
  gateway_billing_event_id TEXT NOT NULL UNIQUE REFERENCES gateway_billing_events(id) ON DELETE RESTRICT,
  evidence_hash TEXT,
  customer_state TEXT NOT NULL,
  usage_state TEXT NOT NULL CHECK (usage_state IN ('PROVIDER_EXACT','TOKENIZER_ESTIMATED','PARTIAL','INVALID','UNKNOWN')),
  provider_cost_state TEXT NOT NULL DEFAULT 'PENDING' CHECK (provider_cost_state IN ('PENDING','NOT_REQUIRED','RECONCILED','UNPRICED','MANUAL_REVIEW')),
  provider_account_ref TEXT,
  upstream_request_id TEXT,
  upstream_model TEXT,
  protocol TEXT,
  usage_fact JSONB,
  usage_estimate JSONB,
  stream_outcome JSONB,
  attempts INTEGER NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  next_attempt_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_reason TEXT,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX gateway_billing_sessions_pending_idx ON gateway_billing_sessions(provider_cost_state,next_attempt_at,request_id);
CREATE INDEX gateway_billing_sessions_upstream_idx ON gateway_billing_sessions(provider_account_ref,upstream_request_id);

CREATE TABLE gateway_provider_usage_statements (
  id TEXT PRIMARY KEY,
  idempotency_key TEXT NOT NULL UNIQUE,
  payload_hash TEXT NOT NULL,
  provider_account_ref TEXT NOT NULL,
  upstream_request_id TEXT NOT NULL,
  upstream_model TEXT NOT NULL,
  protocol TEXT NOT NULL,
  usage_fact JSONB NOT NULL,
  actor_id TEXT NOT NULL,
  source_reference TEXT NOT NULL,
  occurred_at TIMESTAMP(3) NOT NULL,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(provider_account_ref,upstream_request_id,payload_hash)
);
CREATE INDEX gateway_provider_usage_statements_match_idx ON gateway_provider_usage_statements(provider_account_ref,upstream_request_id);

CREATE TABLE gateway_provider_cost_reconciliations (
  id TEXT PRIMARY KEY,
  request_id TEXT NOT NULL REFERENCES gateway_billing_sessions(request_id) ON DELETE RESTRICT,
  statement_id TEXT NOT NULL REFERENCES gateway_provider_usage_statements(id) ON DELETE RESTRICT,
  evidence_hash TEXT,
  statement_hash TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('RECONCILED','UNPRICED')),
  currency TEXT,
  cost_amount NUMERIC(20,12),
  previous_cost_amount NUMERIC(20,12),
  delta_amount NUMERIC(20,12),
  pricing_hash TEXT,
  customer_adjustment_amount NUMERIC(20,12) NOT NULL DEFAULT 0 CHECK (customer_adjustment_amount = 0),
  reason TEXT NOT NULL,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(request_id,statement_id),
  CHECK ((status = 'RECONCILED' AND cost_amount IS NOT NULL AND currency IS NOT NULL)
    OR (status = 'UNPRICED' AND cost_amount IS NULL AND delta_amount IS NULL))
);

CREATE FUNCTION gateway_usage_append_only() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'gateway usage evidence and reconciliation receipts are append-only';
END;
$$;
CREATE TRIGGER gateway_usage_estimates_immutable BEFORE UPDATE OR DELETE ON gateway_usage_estimates
  FOR EACH ROW EXECUTE FUNCTION gateway_usage_append_only();
CREATE TRIGGER gateway_provider_statements_immutable BEFORE UPDATE OR DELETE ON gateway_provider_usage_statements
  FOR EACH ROW EXECUTE FUNCTION gateway_usage_append_only();
CREATE TRIGGER gateway_provider_reconciliations_immutable BEFORE UPDATE OR DELETE ON gateway_provider_cost_reconciliations
  FOR EACH ROW EXECUTE FUNCTION gateway_usage_append_only();

-- 涓庡師濮嬫敹浠?缁撶畻澶勪簬鍚屼竴浜嬪姟锛屼笉寮曞叆绗簩娆℃墸璐规垨寮傛鎶曞奖涓㈠け绐楀彛銆?-- 涓嶅洖琛ュ巻鍙蹭簨浠躲€傚彧鏈夎縼绉诲悗鏂版敹浠朵細鍒涘缓 session銆?CREATE FUNCTION gateway_billing_session_project() RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE fact JSONB; estimate JSONB; usage_state_value TEXT; provider_cost_state_value TEXT;
BEGIN
  IF TG_OP = 'INSERT' THEN
    fact := NEW.raw_event->'usage_fact';
    estimate := NEW.raw_event->'usage_estimate';
    usage_state_value := CASE
      WHEN fact->>'source'='provider' AND fact->>'status'='complete' AND fact->>'confidence'='exact' THEN 'PROVIDER_EXACT'
      WHEN fact->>'status'='invalid' THEN 'INVALID'
      WHEN estimate->>'source'='gateway_tokenizer' AND estimate->>'confidence'='estimated' THEN 'TOKENIZER_ESTIMATED'
      WHEN fact->>'status'='partial' THEN 'PARTIAL'
      ELSE 'UNKNOWN' END;
    -- 鍙嚜鍔ㄩ鍙栭渶瑕佽ˉ璇佺殑璇锋眰锛涘畬鏁?provider usage 涓嶆尋鍗犵己澶辩敤閲忕殑閲嶈瘯瀹归噺銆?    -- 鏅氬埌鍙俊璐﹀崟浠嶅彲鎶?NOT_REQUIRED 鍞ら啋涓?PENDING锛屾墽琛屾樉寮忔牳瀵广€?    provider_cost_state_value := CASE
      WHEN usage_state_value='PROVIDER_EXACT' AND NEW.raw_event->'provider_reconciliation_required'='false'::jsonb
      THEN 'NOT_REQUIRED' ELSE 'PENDING' END;
    INSERT INTO gateway_billing_sessions(request_id,gateway_billing_event_id,evidence_hash,customer_state,usage_state,provider_cost_state,
      provider_account_ref,upstream_request_id,upstream_model,protocol,usage_fact,usage_estimate,stream_outcome)
    VALUES(NEW.request_id,NEW.id,NEW.evidence_hash,NEW.status,usage_state_value,provider_cost_state_value,
      NULLIF(NEW.raw_event->>'provider_account_ref',''),NULLIF(NEW.raw_event->>'upstream_request_id',''),
      NEW.raw_event->>'upstream_model',COALESCE(fact->>'protocol',NEW.raw_event->>'resolved_api_type'),
      fact,estimate,NEW.raw_event->'stream_outcome');
  ELSE
    UPDATE gateway_billing_sessions SET customer_state=NEW.status,updated_at=CURRENT_TIMESTAMP
      WHERE gateway_billing_event_id=NEW.id AND customer_state IS DISTINCT FROM NEW.status;
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER gateway_billing_session_projection AFTER INSERT OR UPDATE OF status ON gateway_billing_events
  FOR EACH ROW EXECUTE FUNCTION gateway_billing_session_project();
COMMIT;
