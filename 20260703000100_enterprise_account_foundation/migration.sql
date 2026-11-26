ALTER TABLE "billing_accounts" ADD COLUMN IF NOT EXISTS "enterprise_name" TEXT;
ALTER TABLE "billing_accounts" ADD COLUMN IF NOT EXISTS "uscc" TEXT;
ALTER TABLE "billing_accounts" ADD COLUMN IF NOT EXISTS "verification_id" TEXT;
ALTER TABLE "billing_accounts" ADD COLUMN IF NOT EXISTS "verified_at" TIMESTAMP(3);
CREATE INDEX IF NOT EXISTS "billing_accounts_verification_id_idx" ON "billing_accounts"("verification_id");
CREATE INDEX IF NOT EXISTS "billing_accounts_uscc_idx" ON "billing_accounts"("uscc");
-- M0 宸插畾(搂10.8-鈶?:鍔?partial unique,涓€瀹跺叕鍙镐竴涓?active enterprise account銆?-- 瀛橀噺瀹夊叏:uscc 涓烘柊澧炲垪銆佺幇鏈夎鍏?NULL,partial 鏉′欢涓嶈鐩?NULL,寤虹储寮曠灛鏃朵笉閿佽〃銆?CREATE UNIQUE INDEX IF NOT EXISTS "billing_accounts_uscc_active_uk"
  ON "billing_accounts"("uscc")
  WHERE "deleted_at" IS NULL AND "uscc" IS NOT NULL;
