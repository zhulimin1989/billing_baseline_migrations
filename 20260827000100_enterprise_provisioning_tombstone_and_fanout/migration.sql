-- 璁浜?鎵逛竴锛氫紒涓氬紑閫氬洖鏀剁殑鎸佷箙灞忛殰涓?fanout 浣滀笟琛?-- 璁捐渚濇嵁锛歮e/payg-multiplier-verify-timeout-v2.md v68 搂2.2b锛堝敮涓€鐪熸簮锛?--
-- M1 澧撶锛堟潈濞佸睆闅滐紝verification 绾э級锛氬繀椤昏兘鍦ㄣ€岃处鎴峰皻鏈瓨鍦ㄣ€嶆椂涔熸尅浣忚繜鍒扮殑 create銆?-- M2 璐︽埛琛岀骇娲剧敓缂撳瓨锛氫緵宸叉寔鏈夎处鎴疯鐨勭儹鍐欑偣鍋?O(1) 妫€鏌ャ€?-- M3 鎻愪氦鍚?fanout 浣滀笟琛細缂撳瓨鍚屾/key 鎶曞奖閲嶇畻鐨勮嚦灏戜竴娆℃姇閫掋€?
-- 鈹€鈹€ M1 鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
CREATE TABLE "enterprise_provisioning_tombstones" (
  "verification_id" TEXT NOT NULL,
  "reason"          TEXT NOT NULL,
  "created_at"      TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "enterprise_provisioning_tombstones_pkey" PRIMARY KEY ("verification_id")
);

-- 鈹€鈹€ M2 鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
-- 鍗曡皟鍒楋細鍙敱 void-provisioning 浠?COALESCE(..., now()) 缃竴娆★紱鎵逛竴鏃犱换浣曟竻闄よ矾寰勩€?ALTER TABLE "billing_accounts"
  ADD COLUMN "provisioning_quarantined_at" TIMESTAMPTZ(3);

CREATE INDEX "billing_accounts_provisioning_quarantined_at_idx"
  ON "billing_accounts" ("provisioning_quarantined_at")
  WHERE "provisioning_quarantined_at" IS NOT NULL;

-- 鈹€鈹€ M3 鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€鈹€
CREATE TABLE "enterprise_recovery_fanout_jobs" (
  "id"              TEXT NOT NULL,
  "verification_id" TEXT NOT NULL,
  "kind"            TEXT NOT NULL,
  "account_id"      TEXT,
  "tenant_id"       TEXT,
  "api_key_id"      TEXT,
  "status"          TEXT NOT NULL DEFAULT 'PENDING',
  "attempts"        INTEGER NOT NULL DEFAULT 0,
  "max_attempts"    INTEGER NOT NULL DEFAULT 8,
  "next_run_at"     TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "locked_at"       TIMESTAMPTZ(3),
  "lease_token"     TEXT,
  "last_error"      TEXT,
  "idempotency_key" TEXT NOT NULL,
  "created_at"      TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at"      TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "enterprise_recovery_fanout_jobs_pkey" PRIMARY KEY ("id"),
  -- 涓夋€侊細PENDING 鍙鍙?/ DONE 鎴愬姛淇濈暀 / ALERTED 杈句笂闄愪笉鍙鍙栵紙浜哄伐澶嶄綅锛?  CONSTRAINT "erfj_status_chk" CHECK ("status" IN ('PENDING', 'DONE', 'ALERTED')),
  -- 姣忕 kind 鎭版湁涓€涓祫婧愬垪闈炵┖锛氶伩鍏?coalesce 閫夐敊鍒楅€犳垚闅愬紡閿鎾?  CONSTRAINT "erfj_kind_resource_chk" CHECK (
    ("kind" = 'KEY_BY_ID'    AND "api_key_id" IS NOT NULL AND "tenant_id" IS NULL     AND "account_id" IS NULL)
    OR ("kind" = 'TENANT_CACHE' AND "tenant_id" IS NOT NULL AND "api_key_id" IS NULL  AND "account_id" IS NULL)
    OR ("kind" = 'ACCOUNT'      AND "account_id" IS NOT NULL AND "api_key_id" IS NULL AND "tenant_id" IS NULL)
  )
);

-- 绋冲畾浜嬩欢閿繀椤诲惈 verification_id 涓?kind锛氬惁鍒?DONE 琛屼細姘镐箙鍗犻敭锛?-- 鍚屼竴 tenant/api key 鍦ㄣ€屽彟涓€娆″洖鏀躲€嶄腑鏃犳硶閲嶆柊鍏ラ槦锛堜慨澶嶈闈欓粯璺宠繃锛夈€?CREATE UNIQUE INDEX "enterprise_recovery_fanout_jobs_idempotency_key_key"
  ON "enterprise_recovery_fanout_jobs" ("idempotency_key");
CREATE INDEX "enterprise_recovery_fanout_jobs_status_next_run_at_idx"
  ON "enterprise_recovery_fanout_jobs" ("status", "next_run_at");
CREATE INDEX "enterprise_recovery_fanout_jobs_verification_id_idx"
  ON "enterprise_recovery_fanout_jobs" ("verification_id");
