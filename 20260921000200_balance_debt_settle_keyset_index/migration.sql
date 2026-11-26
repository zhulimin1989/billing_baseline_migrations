-- 娆犳鏍搁攢鍊欓€夌殑 keyset 绱㈠紩銆?--
-- 鐜扮姸璧扮殑鏄?(billing_account_id, ledger_sequence) 杩欎釜 unique 绱㈠紩,鑰?-- settled_at / source / funding_classification_complete 鍏ㄩ潬鍥炶〃 Filter:
-- 鍥藉唴 prod 瀹炴祴(2026-09-20)鍗曟壒瑕佹壂鎺?47,671 琛屾墠鍑戝 200 琛屻€佽€楁椂 85ms,
-- 涓斿凡鏍搁攢琛岃秺鍫嗚秺澶?鈬?Rows Removed by Filter 鎸佺画澧為暱,鏄?O(N虏) 閫€鍖栥€?--
-- 瀵?pending worker 灏ゅ叾鍏抽敭:瀹冩瘡杞槸鐙珛浜嬪姟銆乲eyset 娓告爣浠庡ご寮€濮?
-- 娌℃湁杩欎釜閮ㄥ垎绱㈠紩灏辫鍦ㄦ瘡杞紑澶撮噸鏂?Filter 鎺夎璐︽埛鍏ㄩ儴宸叉牳閿€琛?-- 鈬?娆犳瓒婃帴杩戞竻鍋裤€佹瘡杞捣姝ヨ秺鎱€俉HERE settled_at IS NULL 璁╁凡鏍搁攢琛?-- 鐩存帴绂诲紑绱㈠紩,绱㈠紩瑙勬ā闅忔瑺娆炬敹鏁涜€屼笅闄嶃€?--
-- 鏃㈡湁鐨?balance_allocations_account_funding_open_idx 鐢ㄤ笉涓?瀹冪殑鎺掑簭閿槸
-- created_at 鑰屾牳閿€鎸?ledger_sequence FIFO(鎹㈠垪鍗充涪鎺夋湁搴忔€с€丩IMIT 鏃犳硶鎻愬墠缁堟),
-- 涓旂己 source 鍒椼€?CREATE INDEX CONCURRENTLY "balance_allocations_debt_settle_seq_idx"
  ON "balance_consumption_allocations" (
    "billing_account_id",
    "source",
    "funding_classification_complete",
    "ledger_sequence",
    "id"
  )
  WHERE "settled_at" IS NULL;
