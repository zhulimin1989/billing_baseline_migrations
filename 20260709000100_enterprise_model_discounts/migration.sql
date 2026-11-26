-- 浼佷笟璐︽埛妯″瀷涓撳睘鎶樻墸锛氱嫭绔嬩簬涓汉鐢ㄦ埛/鍒嗙兢/鍏ㄥ眬妯″瀷鎶樻墸銆?CREATE TABLE IF NOT EXISTS "enterprise_model_discounts" (
  "id" TEXT NOT NULL,
  "billing_account_id" TEXT NOT NULL,
  "product_id" TEXT NOT NULL,
  "model_name" TEXT NOT NULL,
  "price_multiplier" DECIMAL(10,4) NOT NULL DEFAULT 1,
  "is_active" BOOLEAN NOT NULL DEFAULT true,
  "note" TEXT NOT NULL DEFAULT '',
  "updated_by" TEXT,
  "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "enterprise_model_discounts_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "enterprise_model_discounts_account_product_model_key"
  ON "enterprise_model_discounts"("billing_account_id", "product_id", "model_name");

CREATE INDEX IF NOT EXISTS "enterprise_model_discounts_account_product_idx"
  ON "enterprise_model_discounts"("billing_account_id", "product_id");

CREATE INDEX IF NOT EXISTS "enterprise_model_discounts_product_model_idx"
  ON "enterprise_model_discounts"("product_id", "model_name");

ALTER TABLE "enterprise_model_discounts"
  ADD CONSTRAINT "enterprise_model_discounts_billing_account_id_fkey"
  FOREIGN KEY ("billing_account_id") REFERENCES "billing_accounts"("id")
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "enterprise_model_discounts"
  ADD CONSTRAINT "enterprise_model_discounts_product_id_fkey"
  FOREIGN KEY ("product_id") REFERENCES "products"("id")
  ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "enterprise_model_discounts"
  ADD CONSTRAINT "enterprise_model_discounts_model_name_fkey"
  FOREIGN KEY ("model_name") REFERENCES "model_pricing"("model_name")
  ON DELETE CASCADE ON UPDATE CASCADE;

-- 浼佷笟鎶樻墸宸茬粡鎷嗗埌 enterprise_model_discounts锛涢€氱敤 usage_pricing_policies 浠呬繚鐣欎釜浜鸿处鎴风瓥鐣ャ€?DELETE FROM "usage_pricing_policies" WHERE "scope" = 'BILLING_ACCOUNT';

DROP INDEX IF EXISTS "usage_pricing_policies_scope_billing_account_id_idx";

ALTER TABLE "usage_pricing_policies"
  DROP CONSTRAINT IF EXISTS "usage_pricing_policies_billing_account_id_fkey";

ALTER TABLE "usage_pricing_policies"
  DROP COLUMN IF EXISTS "billing_account_id";

ALTER TYPE "UsagePricingPolicyScope" RENAME TO "UsagePricingPolicyScope_old";
CREATE TYPE "UsagePricingPolicyScope" AS ENUM ('GLOBAL', 'SEGMENT', 'USER');

ALTER TABLE "usage_pricing_policies"
  ALTER COLUMN "scope" TYPE "UsagePricingPolicyScope"
  USING ("scope"::text::"UsagePricingPolicyScope");

DROP TYPE "UsagePricingPolicyScope_old";
