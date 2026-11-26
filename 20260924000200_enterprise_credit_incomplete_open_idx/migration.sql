-- List 鏈粨娓咃細鍙壂銆屾湭瀹屾垚鍒嗙被涓旀湭缁撴竻銆嶇殑 ENTERPRISE_CREDIT 琛岋紝
-- 涓嶅啀瀵硅处鎴蜂笅鍏ㄩ儴淇＄敤鍒嗘憡鍋?SUM銆傞噾棰濊蛋宸叉湁
-- balance_allocations_account_funding_open_idx锛坅pproved/unapproved > 0锛夈€?-- CREATE INDEX 鍙?SHARE 閿侊紱鎷夸笉鍒伴攣 5s 澶辫触銆傚缓绱㈠紩鏈韩鍙兘瓒呰繃 30s銆?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30min';

CREATE INDEX IF NOT EXISTS "balance_allocations_enterprise_credit_incomplete_idx"
  ON "balance_consumption_allocations" ("billing_account_id")
  WHERE "source" = 'ENTERPRISE_CREDIT'
    AND "funding_classification_complete" IS NOT TRUE
    AND "settled_at" IS NULL;

COMMIT;
