-- 浼佷笟淇＄敤杩樻鏍搁攢锛堣 docs/enterprise-credit.zh-CN.md锛夛細
-- 1) balance_consumption_allocations 澧炲姞鏍搁攢绱/瀹屾垚鏃堕棿锛?-- 2) enterprise_credit_settlements 璁板綍姣忕瑪杩樻鈫旀秷璐瑰垎鎽婄殑鏍搁攢鏄庣粏锛堝惈瀹炰粯/璧犻噾鎷嗗垎锛夈€?
ALTER TABLE "balance_consumption_allocations"
  ADD COLUMN IF NOT EXISTS "settled_usd" DECIMAL(20, 12) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS "settled_at" TIMESTAMP(3);

-- FIFO 鎵弿锛氭寜璐︽埛+鏉ユ簮+鏃堕棿鍙栨湭鏍搁攢鐨勪紒涓氫俊鐢ㄦ秷璐广€?CREATE INDEX IF NOT EXISTS "balance_consumption_allocations_account_source_created_idx"
  ON "balance_consumption_allocations"("billing_account_id", "source", "created_at");

CREATE TABLE IF NOT EXISTS "enterprise_credit_settlements" (
  "id" TEXT PRIMARY KEY,
  "billing_account_id" TEXT NOT NULL,
  "allocation_id" TEXT NOT NULL,
  -- 杩樻瀵瑰簲鐨勮祫閲戞祦姘达紙鍏呭€?璋冩暣/閫€娆撅級锛汼WEEP 鍏滃簳鏍搁攢鏃朵负 NULL銆?  "repayment_transaction_id" TEXT,
  -- FUNDING = 娉ㄨ祫瑙﹀彂锛汼WEEP = 姣忔棩鍏滃簳鏍搁攢锛堥挶鍖呭凡鍥炴浣嗗垎鎽婃畫鐣欐湭鏍搁攢锛夈€?  "trigger" TEXT NOT NULL DEFAULT 'FUNDING',
  "amount_usd" DECIMAL(20, 12) NOT NULL,
  "paid_usd" DECIMAL(20, 12) NOT NULL DEFAULT 0,
  "bonus_usd" DECIMAL(20, 12) NOT NULL DEFAULT 0,
  "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "enterprise_credit_settlements_billing_account_id_fkey"
    FOREIGN KEY ("billing_account_id") REFERENCES "billing_accounts"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "enterprise_credit_settlements_allocation_id_fkey"
    FOREIGN KEY ("allocation_id") REFERENCES "balance_consumption_allocations"("id")
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "enterprise_credit_settlements_repayment_transaction_id_fkey"
    FOREIGN KEY ("repayment_transaction_id") REFERENCES "balance_transactions"("id")
    ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "enterprise_credit_settlements_account_created_idx"
  ON "enterprise_credit_settlements"("billing_account_id", "created_at");
CREATE INDEX IF NOT EXISTS "enterprise_credit_settlements_allocation_idx"
  ON "enterprise_credit_settlements"("allocation_id");
CREATE INDEX IF NOT EXISTS "enterprise_credit_settlements_repayment_tx_idx"
  ON "enterprise_credit_settlements"("repayment_transaction_id");
