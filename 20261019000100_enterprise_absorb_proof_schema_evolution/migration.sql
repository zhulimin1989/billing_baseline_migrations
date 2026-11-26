-- 2026-10-19锛氫紒涓氬惛鏀朵慨澶嶇殑 Allocation 璇佹槑鍒涘缓浜庝紒涓氫俊鐢ㄥ垎绫诲瓧娈典箣鍓嶃€?-- 鍚庣画浠呰拷鍔犲垪涓嶅簲璁╁凡缁忓喕缁撶殑鍘嗗彶蹇収澶辨晥锛涙湰杩佺Щ鍙浛鎹㈣瘉鏄庡嚱鏁帮紝涓嶆洿鏂颁换浣曚笟鍔℃暟鎹€?
-- 鍙帓闄ゆ湰娆″凡缁忕‘璁ょ殑涓冧釜鍚庡姞瀛楁锛沴edger_sequence 缁х画鐢卞師鏈?sequence repair 鍗曠嫭璇佹槑銆?-- 鍏朵綑 JSON key 浠嶅叏閮ㄥ弬涓庣浉绛夋瘮杈冿紝鏈潵鍑虹幇鏈煡瀛楁鏃朵細缁х画澶辫触鍏抽棴锛屼笉鑳借鏈吋瀹瑰眰闈欓粯蹇界暐銆?CREATE OR REPLACE FUNCTION "balance_enterprise_absorb_allocation_snapshot_v1"(
  target_snapshot JSONB
)
RETURNS JSONB
LANGUAGE sql
IMMUTABLE
STRICT
PARALLEL SAFE
AS $$
  SELECT target_snapshot - ARRAY[
    'ledger_sequence',
    'approved_credit_usd',
    'unapproved_debt_usd',
    'funding_classification_complete',
    'credit_policy_at',
    'credit_terms_days',
    'credit_due_at',
    'credit_policy_snapshot_complete'
  ]::TEXT[]
$$;

-- 鍘嗗彶 enterprise-absorb 鍙彲鑳借鐩栭浠樿垂 Allocation銆?026-08 鍚庤拷鍔犵殑浼佷笟淇＄敤鍒嗙被鍒?-- 蹇呴』淇濇寔鈥滄湭鍒嗙被鐨勫巻鍙查浠樿垂鈥濋粯璁ゅ€硷紝涓嶈兘鍊?schema 鍏煎鏀惧涓烘柊鐨勪俊鐢ㄦ垨娆犺垂浜嬪疄銆?CREATE OR REPLACE FUNCTION "balance_allocation_has_enterprise_absorb_proof"(
  target_allocation_id TEXT,
  target_grant_id TEXT,
  allocation_account_id TEXT
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(EXISTS (
    SELECT 1
    FROM "balance_consumption_allocations" allocation
    JOIN "balance_grants" grant_row
      ON grant_row."id" = allocation."balance_grant_id"
    JOIN "balance_ledger_account_transfer_grants" grant_proof
      ON grant_proof."grant_id" = grant_row."id"
    JOIN "balance_ledger_account_transfer_repairs" transfer_proof
      ON transfer_proof."id" = grant_proof."transfer_repair_id"
    JOIN "balance_ledger_repair_accounts" source_repair
      ON source_repair."id" = transfer_proof."source_repair_account_id"
    JOIN "balance_ledger_repair_accounts" target_repair
      ON target_repair."id" = transfer_proof."target_repair_account_id"
    JOIN "balance_ledger_repair_runs" repair_run
      ON repair_run."id" = transfer_proof."run_id"
    JOIN "billing_accounts" source_account
      ON source_account."id" = transfer_proof."source_billing_account_id"
    JOIN "billing_accounts" target_account
      ON target_account."id" = transfer_proof."target_billing_account_id"
    JOIN "balance_transactions" consume_transaction
      ON consume_transaction."id" = allocation."balance_transaction_id"
    CROSS JOIN LATERAL jsonb_array_elements(
      grant_proof."source_allocations_snapshot"
    ) source_snapshot
    WHERE target_allocation_id IS NOT NULL
      AND target_grant_id IS NOT NULL
      AND allocation_account_id IS NOT NULL
      AND allocation."id" = target_allocation_id
      AND allocation."balance_grant_id" = target_grant_id
      AND allocation."billing_account_id" = allocation_account_id
      AND allocation."billing_account_id"
        = transfer_proof."source_billing_account_id"
      AND grant_row."billing_account_id"
        = transfer_proof."target_billing_account_id"
      AND transfer_proof."source_billing_account_id"
        <> transfer_proof."target_billing_account_id"
      AND allocation."source" = 'BALANCE_GRANT'
      AND source_snapshot->>'id' = allocation."id"
      AND source_snapshot->>'balance_grant_id' = grant_row."id"
      AND source_snapshot->>'billing_account_id'
        = transfer_proof."source_billing_account_id"
      AND "balance_enterprise_absorb_allocation_snapshot_v1"(to_jsonb(allocation))
        = "balance_enterprise_absorb_allocation_snapshot_v1"(source_snapshot)
      AND allocation."approved_credit_usd" = 0
      AND allocation."unapproved_debt_usd" = 0
      AND allocation."funding_classification_complete" = FALSE
      AND allocation."credit_policy_at" IS NULL
      AND allocation."credit_terms_days" IS NULL
      AND allocation."credit_due_at" IS NULL
      AND allocation."credit_policy_snapshot_complete" = FALSE
      AND (
        to_jsonb(allocation)->'ledger_sequence'
          IS NOT DISTINCT FROM source_snapshot->'ledger_sequence'
        OR EXISTS (
          SELECT 1
          FROM "balance_ledger_allocation_repairs" allocation_repair
          WHERE allocation_repair."run_id" = transfer_proof."run_id"
            AND allocation_repair."repair_account_id" = source_repair."id"
            AND allocation_repair."billing_account_id"
              = transfer_proof."source_billing_account_id"
            AND allocation_repair."allocation_id" = allocation."id"
            AND allocation_repair."operation_key" =
              'repair:allocation:' || transfer_proof."run_id" || ':' || allocation."id"
            AND allocation_repair."before_snapshot" = source_snapshot
            AND "balance_enterprise_absorb_allocation_snapshot_v1"(
              allocation_repair."after_snapshot"
            ) = "balance_enterprise_absorb_allocation_snapshot_v1"(to_jsonb(allocation))
            AND allocation_repair."after_snapshot"->'ledger_sequence'
              IS NOT DISTINCT FROM to_jsonb(allocation)->'ledger_sequence'
        )
      )
      AND consume_transaction."billing_account_id"
        = transfer_proof."source_billing_account_id"
      AND consume_transaction."type"::TEXT = 'CONSUME'
      AND consume_transaction."created_at"
        < (transfer_proof."out_transaction_snapshot"->>'created_at')::TIMESTAMP(3)
      AND source_repair."run_id" = transfer_proof."run_id"
      AND target_repair."run_id" = transfer_proof."run_id"
      AND source_repair."billing_account_id"
        = transfer_proof."source_billing_account_id"
      AND target_repair."billing_account_id"
        = transfer_proof."target_billing_account_id"
      AND source_repair."status" = 'APPLIED'
      AND target_repair."status" = 'APPLIED'
      AND source_repair."replay_hash" IS NOT NULL
      AND target_repair."replay_hash" IS NOT NULL
      AND source_repair."after_snapshot"->>'repairKind'
        = 'ENTERPRISE_ABSORB_V1'
      AND target_repair."after_snapshot"->>'repairKind'
        = 'ENTERPRISE_ABSORB_V1'
      AND source_repair."after_snapshot"->'transfer'->>'outTransactionId'
        = transfer_proof."out_transaction_id"
      AND target_repair."after_snapshot"->'transfer'->>'inTransactionId'
        = transfer_proof."in_transaction_id"
      AND repair_run."status" IN ('RUNNING', 'COMPLETED')
      AND source_account."balance_grant_ledger_status" = 'RECONCILED_V2'
      AND target_account."balance_grant_ledger_status" = 'RECONCILED_V2'
      AND source_account."balance_grant_ledger_version" = 2
      AND target_account."balance_grant_ledger_version" = 2
      AND source_account."balance_grant_ledger_hash" = source_repair."replay_hash"
      AND target_account."balance_grant_ledger_hash" = target_repair."replay_hash"
      AND source_account."balance_grant_ledger_reconciled_at" IS NOT NULL
      AND target_account."balance_grant_ledger_reconciled_at" IS NOT NULL
      AND source_account."balance_grant_ledger_dirty_reason" IS NULL
      AND target_account."balance_grant_ledger_dirty_reason" IS NULL
  ), FALSE)
$$;

-- Repair/validator 鍐呴儴鐨勫揩鐓ф鏌ヤ娇鐢ㄤ笌鎶ヨ〃鐩稿悓鐨?v1 鎶曞奖锛泂equence 浠嶈姹傚綋鍓嶅€间笌
-- allocation repair 鐨?after_snapshot 绮剧‘涓€鑷淬€?CREATE OR REPLACE FUNCTION "balance_enterprise_absorb_allocation_snapshot_is_current"(
  target_allocation_id TEXT,
  original_snapshot JSONB,
  target_run_id TEXT,
  target_repair_account_id TEXT,
  target_billing_account_id TEXT
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(EXISTS (
    SELECT 1
    FROM "balance_consumption_allocations" allocation
    WHERE allocation."id" = target_allocation_id
      AND allocation."billing_account_id" = target_billing_account_id
      AND "balance_enterprise_absorb_allocation_snapshot_v1"(to_jsonb(allocation))
        = "balance_enterprise_absorb_allocation_snapshot_v1"(original_snapshot)
      AND allocation."approved_credit_usd" = 0
      AND allocation."unapproved_debt_usd" = 0
      AND allocation."funding_classification_complete" = FALSE
      AND allocation."credit_policy_at" IS NULL
      AND allocation."credit_terms_days" IS NULL
      AND allocation."credit_due_at" IS NULL
      AND allocation."credit_policy_snapshot_complete" = FALSE
      AND (
        to_jsonb(allocation)->'ledger_sequence'
          IS NOT DISTINCT FROM original_snapshot->'ledger_sequence'
        OR EXISTS (
          SELECT 1
          FROM "balance_ledger_allocation_repairs" allocation_repair
          WHERE allocation_repair."run_id" = target_run_id
            AND allocation_repair."repair_account_id" = target_repair_account_id
            AND allocation_repair."billing_account_id" = target_billing_account_id
            AND allocation_repair."allocation_id" = allocation."id"
            AND allocation_repair."operation_key" =
              'repair:allocation:' || target_run_id || ':' || allocation."id"
            AND allocation_repair."before_snapshot" = original_snapshot
            AND "balance_enterprise_absorb_allocation_snapshot_v1"(
              allocation_repair."after_snapshot"
            ) = "balance_enterprise_absorb_allocation_snapshot_v1"(to_jsonb(allocation))
            AND allocation_repair."after_snapshot"->'ledger_sequence'
              IS NOT DISTINCT FROM to_jsonb(allocation)->'ledger_sequence'
        )
      )
  ), FALSE)
$$;
