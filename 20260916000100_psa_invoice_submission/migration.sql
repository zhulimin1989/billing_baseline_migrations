-- 璇?migration 宸蹭簬 2026-09-20 鍓嶅湪鍚勭幆澧冨簲鐢?姝ゅ浠呰ˉ lock_timeout 鍖呰杩囦粨搴撻棬绂?
-- 涓嶆敼鍙樹换浣曞凡鎵ц璇彞鐨勮涓?瀵瑰凡搴旂敤鐩綍,prisma migrate deploy 涓嶄細閲嶈窇)銆?BEGIN;
SET LOCAL lock_timeout = '5s';
ALTER TABLE "invoice_applications"
  ADD COLUMN "psa_status" TEXT NOT NULL DEFAULT 'NOT_SUBMITTED',
  ADD COLUMN "psa_form_no" TEXT,
  ADD COLUMN "psa_submitted_at" TIMESTAMP(3),
  ADD COLUMN "psa_last_attempt_at" TIMESTAMP(3),
  ADD COLUMN "psa_attempt_count" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN "psa_last_error" TEXT;

CREATE INDEX "invoice_applications_psa_status_updated_at_idx"
  ON "invoice_applications"("psa_status", "updated_at");

COMMIT;
