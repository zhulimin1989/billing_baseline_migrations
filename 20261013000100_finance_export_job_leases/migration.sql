BEGIN;
SET LOCAL lock_timeout = '5s';

ALTER TABLE "finance_export_jobs"
  ADD COLUMN "attempt_count" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN "lease_owner" TEXT,
  ADD COLUMN "lease_expires_at" TIMESTAMP(3),
  ADD COLUMN "next_attempt_at" TIMESTAMP(3);

CREATE INDEX "finance_export_jobs_status_next_attempt_at_lease_expires_at_idx"
  ON "finance_export_jobs"("status", "next_attempt_at", "lease_expires_at");

COMMIT;
