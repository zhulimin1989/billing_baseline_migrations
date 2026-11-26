-- 浼佷笟璐﹀崟锛氶棴鏈堣处鏈熷喕缁擄紙鍚噾棰濆畾鏍煎揩鐓э級+ 鏍搁攢/璋冩暣/寤舵湡浜嬩欢锛堝惈鐘舵€佹満锛夈€?-- 涓嶆敼 billing_accounts 鍒楋紝娑堣€椾粛鎸夊寳浜椂闂磋嚜鐒舵湀鐜扮畻銆?-- 杩熷埌鐢ㄩ噺涓嶅洖鍐欏凡瀹氭牸鍒楋紝鐢辨湇鍔″眰 spill 杩涙湭瀹氭牸鏈堛€?-- 浜嬩欢 status 鐘舵€佸€硷細'PENDING' | 'CONFIRMED' | 'FAILED'锛堢敱鏈嶅姟灞傜害鏉燂紝闈?DB 鏋氫妇锛夈€?-- 寤鸿〃/寤虹储寮曢渶 ACCESS EXCLUSIVE 绾ч攣锛屽繀椤婚檺鍒剁瓑閿佹椂闂达細
-- 鎷夸笉鍒伴攣蹇€熷け璐ラ噸璇曪紝閬垮厤閿侀槦鍒楀爢绉紙瑙?scripts/check-migration-lock-timeout.mjs锛夈€?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

CREATE TABLE "enterprise_bill_deadlines" (
    "id" TEXT NOT NULL,
    "billing_account_id" TEXT NOT NULL,
    "year_month" TEXT NOT NULL,
    "terms_days" INTEGER NOT NULL,
    "default_due_at" TIMESTAMP(3) NOT NULL,
    "frozen_at" TIMESTAMP(3) NOT NULL,
    "pending_at_deadline" BOOLEAN,
    "pending_observed_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "frozen_consume_cents" INTEGER,
    "frozen_voucher_cents" INTEGER,
    "frozen_charge_cents" INTEGER,
    "frozen_token_total" INTEGER,
    "frozen_request_count" INTEGER,
    "amounts_frozen_at" TIMESTAMP(3),
    
    CONSTRAINT "enterprise_bill_deadlines_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "enterprise_bill_deadlines_billing_account_id_year_month_key"
  ON "enterprise_bill_deadlines"("billing_account_id", "year_month");
CREATE INDEX "enterprise_bill_deadlines_billing_account_id_idx"
  ON "enterprise_bill_deadlines"("billing_account_id");
CREATE INDEX "enterprise_bill_deadlines_default_due_at_idx"
  ON "enterprise_bill_deadlines"("default_due_at");

CREATE TABLE "enterprise_bill_events" (
    "id" TEXT NOT NULL,
    "billing_account_id" TEXT NOT NULL,
    "year_month" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "amount_cents" INTEGER NOT NULL DEFAULT 0,
    "due_at" TIMESTAMP(3),
    "note" TEXT,
    "actor_id" TEXT,
    "status" TEXT DEFAULT 'CONFIRMED',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "enterprise_bill_events_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "enterprise_bill_events_billing_account_id_year_month_created_at_idx"
  ON "enterprise_bill_events"("billing_account_id", "year_month", "created_at");

COMMIT;
