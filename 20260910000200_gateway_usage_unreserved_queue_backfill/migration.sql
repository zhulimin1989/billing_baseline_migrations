-- gateway_usage_unreserved_queue 鐨勫巻鍙插洖濉€?--
-- 蹇呴』涓?20260910000100(寤鸿〃 + 瑙﹀彂鍣?鍒嗗紑鎴愪袱涓?migration,涓ゆ潯鐞嗙敱:
--
-- 1) **閿佹椂闀?*銆侰REATE TRIGGER 鍙?anchors / reservations 鐨?ACCESS EXCLUSIVE 閿?PG 鐨勯攣鎸佸埌
--    浜嬪姟缁撴潫銆備笅闈㈣繖鏉?INSERT...SELECT 鍦ㄥ浗鍐?prod 瀹炴祴 3,347ms(鎵?111 涓?buffers銆?--    hash 婧㈠嚭 32 batches銆乼emp 21MB)銆傝嫢涓庤Е鍙戝櫒鍚屼簨鍔?anchors 浼氳鐙崰閿佺害 3.5-4 绉?
--    鏈熼棿璇ヨ〃璇诲啓鍏ㄩ儴鎺掗槦(瀹炴祴 1.08 绗?绉掓彃鍏?銆傛媶寮€鍚庢湰鏂囦欢鍙彇
--    AccessShare(anchors) + ROW EXCLUSIVE(queue),**涓嶉樆濉?anchors 鍐欏叆**銆?--
-- 2) **MVCC 姝ｇ‘鎬?*銆傚洖濉繀椤诲湪瑙﹀彂鍣ㄥ凡鐢熸晥鐨?*鐙珛浜嬪姟**閲岃窇銆傝嫢鍚屼簨鍔?鍥炲～鎸夊揩鐓?T
--    鍒ゅ畾銆屾湭棰勭暀銆?鑰?T 涔嬪悗銆丆OMMIT 涔嬪墠鎻愪氦鐨?reservation,鍏跺嚭闃熻Е鍙戝櫒鎵ц DELETE 鏃?--    鐪嬩笉鍒版湰浜嬪姟灏氭湭鎻愪氦鐨?queue 琛?褰卞搷 0 琛?鈬?鎻愪氦鍚庣暀涓嬨€屽凡棰勭暀鍗翠粛鍦ㄩ槦閲屻€嶇殑琛?--    鈬?false positive 鈬?璇ヨ处鎴峰悗缁?reservation 琚亣闃诲,鐩村埌鏈変汉鎵嬪伐鍒犺銆?--    瑙﹀彂鍣ㄥ厛鐙珛鎻愪氦鍚?姝ゅ悗鎵€鏈?reservation 閮借兘姝ｇ‘鍑洪槦,鏈枃浠跺彧琛ュ巻鍙层€?--
-- 骞傜瓑:INSERT 甯?NOT EXISTS + ON CONFLICT DO NOTHING,DELETE 鏄敹鏁涙搷浣?鈬?鍙噸澶嶆墽琛屻€?--
-- 2026-09-10 瀹炴祴鐩爣闆嗕负 **0 琛?*(鏈鐣欑殑 408,616 琛屽叏鏄?CREDITS / protocol NULL,
-- 鎸夎璁′笉鍏ユ闃熷垪;V1+BALANCE 鐨?744,633 琛屽叏閮ㄥ凡棰勭暀)鈬?鏈鍥炲～鏄┖鎻掑叆,
-- 鏃犲啓鏀惧ぇ銆佹棤鑶ㄨ儉銆佷笉闇€瑕佸垎鎵广€傞偅 3.3 绉掓槸 SELECT 纭銆岀‘瀹炴病鏈夋紡鐨勩€嶇殑浠ｄ环,鍙粯涓€娆°€?-- 鈽?浣嗕笉鑳藉洜姝ょ渷鎺夋湰鏂囦欢:娴峰 use1 涓庡皢鏉ョ殑鐜鏈繀鏄?0,婕忓洖濉?= 闃熷垪婕忔帀鍘嗗彶鏈鐣?-- 鐨?anchor = FIFO 闃熷ご琚秺杩?鍚庢潵鐨勬敹鎹姠鍏堝崰璧勯噾)銆?
-- 1) 琛ュ巻鍙?鎶娿€屽弬涓庨槦鍒楁潯浠躲€佷笖灏氭棤 reservation銆嶇殑 anchor 鍏ラ槦銆?INSERT INTO "gateway_usage_unreserved_queue" (
  "gateway_billing_event_id", "billing_account_id", "first_receipt_sequence")
SELECT a."gateway_billing_event_id", a."billing_account_id", a."first_receipt_sequence"
  FROM "gateway_usage_settlement_anchors" a
 WHERE a."billing_unit" = 'BALANCE'
   AND a."funding_reservation_protocol" = 'V1'
   AND a."first_receipt_sequence" IS NOT NULL
   AND NOT EXISTS (
     SELECT 1 FROM "gateway_usage_funding_reservations" r
      WHERE r."gateway_billing_event_id" = a."gateway_billing_event_id")
ON CONFLICT ("gateway_billing_event_id") DO NOTHING;

-- 2) 鏍℃:鍏滀綇涓婇潰 INSERT...SELECT 鍗曡鍙ュ唴鐨勬畫浣欑珵鎬?鈥斺€?鑻ユ煇 anchor 鍦ㄦ湰璇彞鐨勫揩鐓ч噷
--    杩樻湭棰勭暀銆佽€?INSERT 钀界洏鍓嶅叾 reservation 宸叉彁浜?鍑洪槦瑙﹀彂鍣ㄩ偅鏃惰繕娌℃湁闃熻鍙垹),
--    灏变細鐣欎笅涓€鏉″凡棰勭暀鐨勯槦琛屻€傝繖鏉?DELETE 鏄箓绛夋敹鏁?鎶婅繖绫?false positive 娓呮帀銆?--    鏂瑰悜涓婂畠鍙細銆屽皯闃诲銆?涓嶄細婕忔帀鐪?blocker:琚垹鐨勮閮界‘鏈?reservation銆?DELETE FROM "gateway_usage_unreserved_queue" q
 WHERE EXISTS (
   SELECT 1 FROM "gateway_usage_funding_reservations" r
    WHERE r."gateway_billing_event_id" = q."gateway_billing_event_id");
