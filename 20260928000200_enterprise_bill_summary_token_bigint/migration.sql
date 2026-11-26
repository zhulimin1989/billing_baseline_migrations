-- 鍗曟湀 token 鍚堣鍙秴杩?INT4锛堥€犳暟/鍗冧竾绾х敤閲忥級銆?-- ALTER TYPE 鍙?ACCESS EXCLUSIVE锛屽繀椤婚檺鍒剁瓑閿佹椂闂淬€?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

ALTER TABLE "enterprise_bill_month_summaries"
  ALTER COLUMN "token_total" SET DATA TYPE BIGINT,
  ALTER COLUMN "request_count" SET DATA TYPE BIGINT;

ALTER TABLE "enterprise_bill_deadlines"
  ALTER COLUMN "frozen_token_total" SET DATA TYPE BIGINT,
  ALTER COLUMN "frozen_request_count" SET DATA TYPE BIGINT;

COMMIT;
