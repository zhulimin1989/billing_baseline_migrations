-- 寰呮牳閿€娆犳闃熷垪銆傝璁¤鏄庤 schema.prisma 鐨?BalanceDebtSettlementPending銆?--
-- 涓嶅彉閲?危(鏈粨娆犳) - 危(pending.remaining) = max(0, -wallet)
-- 鐢卞簲鐢ㄥ湪鍚屼竴浜嬪姟鍐呯淮鎶?鍏呭€煎啓鍏?/ worker 閫掑噺),骞剁敱
-- assertReconciledBalanceLedgerSnapshot 鐨勪笁椤瑰紡鍦ㄦ瘡娆¤祫閲戞搷浣滃墠鍚庢牎楠屻€?--
-- 闆跺洖濉?瀛橀噺璐︽埛褰撳墠宸叉弧瓒?pending = 0 鐨勪袱椤瑰紡(wallet 涓?openDebt 浜掍负鐩稿弽鏁?,
-- 鎻掑叆浠讳綍鍘嗗彶琛岄兘浼氱珛鍗崇牬鍧忎笉鍙橀噺銆傝繖寮犺〃鍙粠鏂扮殑澶ч鍏呭€煎紑濮嬬Н绱€?-- 鏁存鏀捐繘浜嬪姟骞跺甫 lock_timeout:浠撳簱闂ㄧ check-migration-lock-timeout.mjs 瑕佹眰
-- 浠讳綍鍙?ACCESS EXCLUSIVE / SHARE 绾ц〃閿佺殑 DDL 鑷甫 lock_timeout銆?-- 杩欓噷鐨勪袱涓?CREATE INDEX 寤哄湪鍚屼簨鍔″垰鍒涘缓鐨勭┖琛ㄤ笂銆佸疄闄呴浂绔炰簤,浣嗛棬绂佷笉鍖哄垎鍦烘櫙 鈥斺€?-- 瀹冪殑瀛樺湪鐞嗙敱鏄?2026-09-01 涓ゅ湴 prod 鍙戠増:瑁?DDL 鎷夸笉鍒伴攣鏃舵棤闄愮瓑寰?
-- 骞舵妸 ACCESS EXCLUSIVE 椤跺湪閿侀槦鍒楅槦棣?users 琛ㄥ悗缁墍鏈夋柊鏌ヨ鎺掑湪鍏跺悗鍫典簡 12 鍒嗛挓銆?BEGIN;
SET LOCAL lock_timeout = '5s';

CREATE TABLE "balance_debt_settlement_pending" (
    "id" TEXT NOT NULL,
    "billing_account_id" TEXT NOT NULL,
    "allocation_source" TEXT NOT NULL,
    -- 鏃犲閿?涓?gateway_usage_unreserved_queue 鍚屼竴鏉冭　 鈥斺€?杩欏嚑鍒椾笉鍔犵害鏉?
    -- 鐢?worker 渚ч噸鏂版牎楠岃处鎴?浜ゆ槗褰掑睘,閬垮厤鍙俊闃熷垪渚у湪鑴忔暟鎹笅閿欒鏍搁攢銆?    "repayment_transaction_id" TEXT NOT NULL,
    "balance_grant_id" TEXT,
    "remaining_paid_usd" DECIMAL(20,12) NOT NULL,
    "remaining_bonus_usd" DECIMAL(20,12) NOT NULL,
    -- 瀹堟亽瑙﹀彂鍣ㄨ姹?settlement.occurred_at 涓ユ牸绛変簬 repayment transaction 鐨?created_at,
    -- 鏁呭湪鍏ラ槦鏃跺浐鍖?worker 涓嶅緱鏀圭敤鑷繁鐨勬椂閽熴€?    "occurred_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "balance_debt_settlement_pending_pkey" PRIMARY KEY ("id"),

    -- 褰掗浂鍗冲垹:涓嶅厑璁哥暀涓?remaining=0 鐨勫兊灏歌銆傝嫢鍏佽,worker 鐨?    -- 銆岃繕鏈?pending 鍚椼€嶅垽瀹氬氨瑕侀澶栧尯鍒嗛浂琛?鑰屼笉鍙橀噺閲岀殑 危 鍙堟伆濂戒笉鍙楀奖鍝?    -- 鈬?涓€鏉¤婕忓垹鐨勯浂琛屼細闈欓粯鍙樻垚姘镐笉鏀舵暃鐨勫惊鐜€?    CONSTRAINT "balance_debt_settlement_pending_amounts_valid" CHECK (
        "remaining_paid_usd" >= 0
        AND "remaining_bonus_usd" >= 0
        AND "remaining_paid_usd" + "remaining_bonus_usd" > 0
    ),
    CONSTRAINT "balance_debt_settlement_pending_source_valid" CHECK (
        "allocation_source" IN ('ENTERPRISE_CREDIT', 'NEGATIVE_BALANCE')
    )
);

-- snapshot 涓夐」寮忔寜 (璐︽埛, source) 鑱氬悎 pending
CREATE INDEX "balance_debt_settlement_pending_account_source_idx"
    ON "balance_debt_settlement_pending" ("billing_account_id", "allocation_source");

-- worker 鎸?FIFO 鍙栧緟澶勭悊琛?閰嶅悎 FOR UPDATE SKIP LOCKED 鏀寔澶氬壇鏈苟鍙?
CREATE INDEX "balance_debt_settlement_pending_fifo_idx"
    ON "balance_debt_settlement_pending" ("created_at", "id");

COMMIT;
