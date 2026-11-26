-- balance_consumption_allocations 鐨勮法鍒楃粺璁?淇 planner 瀵?(billing_account_id, source)
-- 鐩稿叧鎬х殑璇及,璁?ledSnapshot 鐨勪笁涓瓙鏌ヨ鐢ㄤ笂宸叉湁鐨勮处鎴峰鍚堢储寮曘€?--
-- ## 闂
--
-- readReconciledBalanceLedgerSnapshotInner(billing.service.ts:5146,鍩嬬偣鍚?ledSnapshot)
-- 鍦ㄩ槦鍒楄〃涓婄嚎鍚庢垚涓哄崟绗旂敤閲忎簨浠剁殑鏈€澶у崟椤?鍥藉唴 prod 瀹炴祴 p50 505ms銆佸崰鍗曠瑪 973ms 鐨?52%
-- (2,036 绗旀牱鏈?涓婄嚎鍓嶅畠鎺掔涓?琚?resvBlockingScan 鐨?2,119ms 鐩栦綇)銆?--
-- 瀹冧竴鏉?SELECT 閲屾嫾浜?8 涓瓙鏌ヨ,鍏朵腑涓変釜鎵?balance_consumption_allocations銆?-- EXPLAIN 瀹炴祴(鐑偣璐︽埛 3c395adf):涓夋潯**鍏ㄩ儴璧板崟鍒楃储寮曘€佹妸 billing_account_id 涓㈣繘 Filter
-- 鍚庤繃婊?*,鍚堣 242.8ms / 69,648 buffers:
--   open_debt      83.8ms / 32,722 buffers / Rows Removed by Filter 86,522 x3
--   invalid_debt  114.1ms / 32,635 buffers / Rows Removed by Filter 130,414 x2
--   鍝ㄥ叺瀛愭煡璇?    44.7ms(瑙佹枃鏈?鏈?migration 涓嶈В鍐冲畠)
--
-- ## 鏍瑰洜:涓嶆槸缂虹储寮?涔熶笉鏄粺璁¤繃鏃?鏄己璺ㄥ垪鐩稿叧鎬?--
-- 澶嶅悎绱㈠紩鏃╁氨鏈?balance_consumption_allocations_account_source_created_idx
--   (billing_account_id, source, created_at);缁熻涔熸槸鏂伴矞鐨?last_autoanalyze 09-09 19:23銆?-- 姝诲厓缁?0.1%)銆俻lanner 涓嶉€夊畠,鏄洜涓烘妸涓や釜鍒楀綋**鐙珛浜嬩欢**鐩镐箻:
--   pg_stats: source 鐨?ENTERPRISE_CREDIT 鍗?19.98%;billing_account_id 鐨勭儹鐐硅处鎴峰崰 73.18%
--   鈬?浼?1,277,430 x 0.1998 x 0.7318 鈮?186,000 琛?骞惰鍚庢姤 75,844)
-- 鑰岀湡瀹炲垎甯冩槸**寮鸿礋鐩稿叧**:鐑偣璐︽埛鐨?92.6 涓囪鍑犱箮鍏ㄦ槸 BALANCE_GRANT,
-- 瀹冪殑 ENTERPRISE_CREDIT 鍙湁 1,225 琛?鈬?**planner 楂樹及绾?150 鍊?*,
-- 浜庢槸璁や负"鎸夎处鎴疯繃婊ゆ病浠€涔堢敤",杞€岄€夊崟鍒?source_idx 鍏ㄦ壂銆?--
-- ## 鏁堟灉(2026-09-10 鍦ㄥ浗鍐?prod 鐢?BEGIN...ROLLBACK 瀹炴祴,闆舵畫鐣?
--
--   鎵ц鏃堕棿 242.8ms 鈫?42.7ms(-82%);buffers 69,648 鈫?4,498(-94%)
--   open_debt     83.8ms / 32,722 buffers 鈫?0.45ms / 98 buffers
--   invalid_debt 114.1ms / 32,635 buffers 鈫?0.24ms / 101 buffers
--   planner 琛屾暟浼拌 75,844 鈫?6,219(瀹為檯 1,225);鍓嶄袱鏉″瓙鏌ヨ浠庡苟琛屽叏鎵彉鍗曡繘绋嬬储寮曟壂
--
-- ## 浠ｄ环涓庡洖婊?--
-- 绾紭鍖栧櫒鎻愮ず:涓嶅缓绱㈠紩銆佷笉鏀硅〃缁撴瀯銆佷笉鍔ㄤ换浣曟暟鎹€?-- CREATE STATISTICS 鍙啓 catalog;ANALYZE 鍙?ShareUpdateExclusive 鈥斺€?**涓嶉樆濉炰笟鍔¤鍐?*,
-- 鍙笌骞跺彂 VACUUM/ANALYZE/DDL 浜掓枼銆傚洖婊氫竴鍙?DROP STATISTICS銆?--
-- 鈿狅笍 鏈?migration **涓嶈В鍐崇涓変釜瀛愭煡璇?*(鏁版嵁瀹屾暣鎬у摠鍏?
-- source NOT IN (NEGATIVE_BALANCE, ENTERPRISE_CREDIT, BALANCE_GRANT, UNRECONCILED_GRANT),
-- 姝ｅ父鎭掍负 0)銆傚畠鐨?NOT IN 鐢ㄤ笉涓婄储寮曘€佽法鍒楃粺璁″府涓嶄簡,瀹炴祴浠?42ms / 鎵?30.9 涓囪,
-- 鍗犱紭鍖栧悗 42.7ms 鐨?98%銆傛敼娉曡鍔ㄤ唬鐮?缁欏畠琛?billing_account_id 绱㈠紩鏉′欢,
-- 鍗曠嫭瀹炴祴 170ms 鈫?59ms),鐣欎綔涓嬩竴姝ャ€?
SET LOCAL lock_timeout = '15s';

CREATE STATISTICS "balance_consumption_allocations_account_source_stat"
  (dependencies, ndistinct, mcv)
  ON "billing_account_id", "source"
  FROM "balance_consumption_allocations";

-- 鎵╁睍缁熻瑕?ANALYZE 鎵嶄細琚～鍏?涓?ANALYZE 鍒欒瀵硅薄瀛樺湪浣嗗 planner 鏃犳晥銆?ANALYZE "balance_consumption_allocations";
