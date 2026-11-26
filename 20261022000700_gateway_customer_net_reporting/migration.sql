BEGIN;
SET LOCAL lock_timeout='5s';
-- 涓嶉噸鍐欏巻鍙叉秷璐广€傝姹傚彂鐢熸湡鍙噸杩板噣棰濓紱posted_at 鍙敤浜庡疄闄呰繃璐︽湡鎶ヨ〃銆?-- BALANCE/CREDITS 蹇呴』鍒嗙粍锛岀姝㈡妸绉垎鏁伴噺鍜岀幇閲戦噾棰濇贩鍔犮€?CREATE VIEW gateway_customer_charge_journal AS
SELECT r.request_id, a.billing_account_id, a.tenant_id, a.product_id,a.billing_unit,a.billing_currency,
  a.occurred_at, r.created_at AS posted_at,r.id AS receipt_id,'INITIAL'::text AS entry_kind,
  CASE WHEN a.billing_unit='CREDITS' THEN COALESCE(r.credit_amount,0)::numeric ELSE r.amount_usd END AS charge_amount,
  0::numeric AS expired_return_amount
FROM gateway_usage_settlement_receipts r JOIN gateway_usage_settlement_anchors a ON a.request_id=r.request_id
WHERE r.token_usage_id IS NOT NULL AND r.policy_version IN ('gateway-settlement-v2','gateway-settlement-v3-customer-authority')
UNION ALL
SELECT r.request_id,a.billing_account_id,a.tenant_id,a.product_id,a.billing_unit,a.billing_currency,
 a.occurred_at,r.created_at,'balance-correction:'||r.request_id,'CORRECTION',r.delta_amount,r.expired_amount
FROM gateway_customer_correction_receipts r JOIN gateway_usage_settlement_anchors a ON a.request_id=r.request_id
UNION ALL
SELECT r.request_id,a.billing_account_id,a.tenant_id,a.product_id,a.billing_unit,a.billing_currency,
 a.occurred_at,r.created_at,'credit-correction:'||r.request_id,'CORRECTION',r.delta_credits::numeric,r.expired_credits::numeric
FROM gateway_customer_credit_corrections r JOIN gateway_usage_settlement_anchors a ON a.request_id=r.request_id;
CREATE VIEW gateway_customer_net_charges AS
SELECT request_id,billing_account_id,tenant_id,product_id,billing_unit,billing_currency,MIN(occurred_at) AS occurred_at,
 SUM(charge_amount) AS net_charge_amount,SUM(expired_return_amount) AS expired_return_amount,
 COUNT(*) FILTER(WHERE entry_kind='CORRECTION') AS correction_count
FROM gateway_customer_charge_journal GROUP BY request_id,billing_account_id,tenant_id,product_id,billing_unit,billing_currency;
CREATE VIEW gateway_credit_replay_proofs AS
SELECT credit_transaction_id, jsonb_build_object('fromGrant',SUM(credits) FILTER(WHERE bucket='GRANT')) AS funding,NULL::jsonb AS correction
FROM gateway_customer_credit_sources GROUP BY credit_transaction_id
UNION ALL
SELECT c.credit_transaction_id,NULL,jsonb_build_object('quotaBefore',c.quota_before,'bonusBefore',c.bonus_before,
 'grantChange',CASE WHEN c.delta_credits>0 THEN -c.from_grant ELSE COALESCE((SELECT SUM((s->>'credits')::int)
 FROM jsonb_array_elements(c.slices)s WHERE s->>'bucket'='GRANT' AND NOT (s->>'expired')::boolean),0) END,
 'expiredCredits',c.expired_credits)
FROM gateway_customer_credit_corrections c WHERE c.credit_transaction_id IS NOT NULL;

-- 鎵€鏈夋櫘閫氭秷璐逛繚鎸佹棫鍙ｅ緞锛涙湁姘镐箙宸鍥炴墽鐨勮姹傚洖杩板埌鍘熷彂鐢熸湡锛屽樊棰濅笉绠楁柊璇锋眰銆?CREATE VIEW billing_balance_consumption AS
SELECT bt.*,COALESCE(n.occurred_at,bt.created_at) AS usage_occurred_at,
 COALESCE(n.net_charge_amount,ABS(bt.amount_usd)) AS net_consumed_usd
FROM balance_transactions bt
LEFT JOIN token_usage tu ON tu.id=bt.token_usage_id
LEFT JOIN gateway_customer_net_charges n ON n.request_id=tu.request_id
 AND n.billing_account_id=bt.billing_account_id AND n.billing_unit='BALANCE'
WHERE bt.type='CONSUME' AND NOT EXISTS(
 SELECT 1 FROM gateway_customer_correction_receipts c WHERE c.balance_transaction_id=bt.id);
CREATE VIEW billing_credit_consumption AS
SELECT ct.*,COALESCE(n.occurred_at,ct.created_at) AS usage_occurred_at,
 COALESCE(n.net_charge_amount,ABS(ct.credits_amount)) AS net_consumed_credits
FROM credit_transactions ct
LEFT JOIN gateway_usage_settlement_anchors a ON a.request_id=ct.request_id
 AND COALESCE(a.subscription_id,a.coding_plan_entitlement_id)=ct.subscription_id
LEFT JOIN gateway_customer_net_charges n ON n.request_id=a.request_id AND n.billing_unit='CREDITS'
WHERE ct.type='CONSUME' AND NOT EXISTS(
 SELECT 1 FROM gateway_customer_credit_corrections c WHERE c.credit_transaction_id=ct.id);
CREATE VIEW gateway_token_usage_net_balance AS
SELECT tu.id AS token_usage_id,n.net_charge_amount,
 COALESCE((SELECT SUM(x.recognized_revenue_usd) FROM balance_consumption_allocations x
   WHERE x.token_usage_id=tu.id OR x.balance_transaction_id=c.balance_transaction_id),0)
 -COALESCE((SELECT SUM(v.paid_usd) FROM gateway_customer_balance_reversals v WHERE v.request_id=n.request_id),0)
 -COALESCE((SELECT SUM(v.paid_usd) FROM gateway_customer_debt_refunds v WHERE v.request_id=n.request_id AND v.kind='REPAID'),0)
 AS payment_deduction_usd,
 COALESCE((SELECT SUM(x.bonus_consumed_usd) FROM balance_consumption_allocations x
   WHERE x.token_usage_id=tu.id OR x.balance_transaction_id=c.balance_transaction_id),0)
 -COALESCE((SELECT SUM(v.bonus_usd) FROM gateway_customer_balance_reversals v WHERE v.request_id=n.request_id),0)
 -COALESCE((SELECT SUM(v.bonus_usd) FROM gateway_customer_debt_refunds v WHERE v.request_id=n.request_id AND v.kind='REPAID'),0)
 AS voucher_deduction_usd
FROM gateway_customer_net_charges n JOIN token_usage tu ON tu.request_id=n.request_id
LEFT JOIN gateway_customer_correction_receipts c ON c.request_id=n.request_id
WHERE n.billing_unit='BALANCE';
COMMIT;
