-- R6 缁堟€佽礋棰濈粨绠楋紙鑷惀 TokenPlan锛夛細鏀惧 quota 缁村害鍏佽涓鸿礋锛宐onus/version/attempts 淇濇寔闈炶礋銆?-- 涓庨噾棰濅晶 allowTerminalSettlement 鍙ｅ緞瀵归綈鈥斺€斿凡浜や粯鐨勬湯绗斿彲璺ㄩ浂瀹屾暣鍏ヨ处锛屾瑺棰濊惤 quota 姹犮€?-- INTEGER 鍒楁湰韬嵆 [-2147483648, 2147483647]锛屾棤闇€鏄惧紡涓嬬晫锛涙澶勪粎閲嶅缓 CHECK 绉婚櫎 quota>=0銆?-- 绾害鏉熼噸寤恒€佹棤鏁版嵁鍙樻洿锛岀绾с€佸彲閲嶅叆銆?
ALTER TABLE "credit_balance_states"
  DROP CONSTRAINT IF EXISTS "credit_balance_states_nonnegative";
ALTER TABLE "credit_balance_states"
  ADD CONSTRAINT "credit_balance_states_nonnegative"
  CHECK ("bonus" >= 0 AND "version" >= 0);

ALTER TABLE "credit_balance_outbox"
  DROP CONSTRAINT IF EXISTS "credit_balance_outbox_snapshot_nonnegative";
ALTER TABLE "credit_balance_outbox"
  ADD CONSTRAINT "credit_balance_outbox_snapshot_nonnegative"
  CHECK (
    "bonus" >= 0
    AND "version" >= 0
    AND "attempts" >= 0
    AND "max_attempts" > 0
  );
