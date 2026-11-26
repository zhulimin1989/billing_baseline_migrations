-- 鍗曟湀閲戦鍙秴杩?INT4锛?^31-1 鍒?= 2147 涓囧厓锛夈€備笌 token_total 鍗?BIGINT 鍚屽洜銆?-- ALTER TYPE 鍙?ACCESS EXCLUSIVE锛屽繀椤婚檺鍒剁瓑閿佹椂闂淬€?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

ALTER TABLE "enterprise_bill_events"
  ALTER COLUMN "amount_cents" SET DATA TYPE BIGINT;

ALTER TABLE "enterprise_bill_deadlines"
  ALTER COLUMN "frozen_consume_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "frozen_voucher_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "frozen_charge_cents" SET DATA TYPE BIGINT;

ALTER TABLE "enterprise_bill_month_summaries"
  ALTER COLUMN "paid_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "pending_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "adjusted_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "issued_voucher_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "consume_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "voucher_cents" SET DATA TYPE BIGINT,
  ALTER COLUMN "charge_cents" SET DATA TYPE BIGINT;

COMMIT;
