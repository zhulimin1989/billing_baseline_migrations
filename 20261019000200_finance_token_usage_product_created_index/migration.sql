-- Standalone because CREATE INDEX CONCURRENTLY cannot run in a transaction.
-- Supports finance overview billing-mode/month aggregation without scanning
-- token usage belonging to products outside the selected billing mode.
CREATE INDEX CONCURRENTLY "token_usage_product_created_id_idx"
  ON "token_usage"("product_id", "created_at", "id");
