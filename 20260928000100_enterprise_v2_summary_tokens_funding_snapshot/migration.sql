-- 褰撴湀姹囨€昏ˉ鐢ㄩ噺鍒楋紱鍒楄〃鏈粨娓呮敼璇昏处鎴蜂竴琛屽揩鐓с€?-- ALTER 鍙?ACCESS EXCLUSIVE锛屽繀椤婚檺鍒剁瓑閿佹椂闂淬€?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

ALTER TABLE "enterprise_bill_month_summaries"
  ADD COLUMN IF NOT EXISTS "token_total" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS "request_count" INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS "enterprise_funding_snapshots" (
  "billing_account_id" TEXT NOT NULL,
  "approved_receivable_usd" DECIMAL(20,12) NOT NULL,
  "unapproved_debt_usd" DECIMAL(20,12) NOT NULL,
  "classification_complete" BOOLEAN NOT NULL,
  "updated_at" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "enterprise_funding_snapshots_pkey" PRIMARY KEY ("billing_account_id")
);

ALTER TABLE "enterprise_funding_snapshots"
  DROP CONSTRAINT IF EXISTS "enterprise_funding_snapshots_billing_account_id_fkey";
ALTER TABLE "enterprise_funding_snapshots"
  ADD CONSTRAINT "enterprise_funding_snapshots_billing_account_id_fkey"
  FOREIGN KEY ("billing_account_id") REFERENCES "billing_accounts"("id")
  ON DELETE CASCADE ON UPDATE CASCADE;

COMMIT;
