-- 璐﹀崟 tab live-usage锛氭寜宸ヤ綔鍖?+ 鏃堕棿绐楁湀姹囨€?token_usage銆?-- 鍗曞垪 tenant_id 鍙兘鎽稿埌璇ュ伐浣滃尯鍏ㄩ儴琛屽啀婊ゆ椂闂达紱澶嶅悎绱㈠紩璁?-- WHERE tenant_id = $id AND created_at >= $start AND created_at < $end
-- 鍙壂璇ュ伐浣滃尯鏃堕棿鑼冨洿鍐呯殑鍙躲€?-- 澶ц〃寤虹储寮曞彇 SHARE 閿侊紱鎷夸笉鍒伴攣 5s 澶辫触銆俿tatement_timeout 鏀惧浠ュ厤寤哄埌涓€鍗婅鎺愩€?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30min';

CREATE INDEX IF NOT EXISTS "token_usage_tenant_id_created_at_idx"
  ON "token_usage" ("tenant_id", "created_at");

COMMIT;
