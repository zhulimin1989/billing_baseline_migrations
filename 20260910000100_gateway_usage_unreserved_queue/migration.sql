-- 绋€鐤忛槦鍒楄〃锛氳銆岃璐︽埛瀛樺湪鏇存棭涓旀湭棰勭暀鐨?anchor銆嶈繖涓垽瀹氬彲绱㈠紩銆?--
-- ## 涓轰粈涔堥渶瑕?--
-- findGatewayFundingBlockerFromAnchors 瑕佽瘉鏄庛€屼笉瀛樺湪鏇存棭涓旀湭棰勭暀鐨?anchor銆嶃€傝繖鏄竴涓弽杩炴帴,
-- 鑰岀儹鐐硅处鎴风殑鏇存棭 anchor 鍏ㄩ儴宸查鐣?鈬?缁撴灉鎭掔┖ 鈬?LIMIT 1 鏃犳硶鎻愬墠缁堟 鈬?鎭掑畾鍏ㄦ壂銆?-- 2026-09-10 鍥藉唴 prod 瀹炴祴:鐑偣璐︽埛 563,062 琛?anchor銆佽鏌ヨ p50 2,119ms,
-- 鍗曠瑪鐢ㄩ噺浜嬩欢澶勭悊 4,830ms(姝ｅ父鍒嗗尯 510ms),澶勭悊 635 绗?灏忔椂 < 杩涙枡 2,076 绗?灏忔椂
-- 鈬?绉帇姘镐箙鍑€澧為暱銆佺害 21 澶╁悗瑙﹀強 Kafka 淇濈暀鏈熷紑濮嬩涪鐢ㄩ噺銆?-- 鏌ヨ褰㈡€佹敼鍐欏凡琚┓灏?NOT EXISTS 鏀瑰啓鍙?+7%銆丮ATERIALIZED CTE 鏄礋鏀剁泭銆?-- 鍙銆屾湭棰勭暀銆嶈繖涓姸鎬佷笉鍙储寮?浠讳綍鏌ヨ褰㈡€侀兘瑕佹壂鍏ㄩ儴鍘嗗彶 anchor銆?--
-- ## 涓轰粈涔堟槸鐙珛琛?鑰屼笉鏄粰 anchors 鍔犱竴鍒?--
-- `gateway_usage_settlement_anchors` 鏄?**DB 灞傚己鍒剁殑 append-only 琛?*:
-- 瑙﹀彂鍣?gateway_usage_settlement_anchors_append_only(BEFORE DELETE OR UPDATE)
-- 鏃犳潯浠?RAISE EXCEPTION ... ERRCODE='55000'(瑙?20260806000106)銆?-- 鈬?銆岀粰 anchor 鍔犵墿鍖栧垪 + 瑙﹀彂鍣ㄦ洿鏂般€嶇殑鏂规涓嶅彲琛?鍥炲～涓庤Е鍙戝櫒鐨?UPDATE 閮戒細鎶?55000,
-- 鑰屼笖瑙﹀彂鍣ㄦ姏閿欎細**鍥炴粴鏁翠釜 reservation INSERT 浜嬪姟** 鈬?璐︽埛璧勯噾棰勭暀褰诲簳鍗℃銆?-- 涔?*涓嶈兘闈犲垹闄?鏀惧紑 append-only 瑙﹀彂鍣ㄧ粫杩?* 鈥斺€?閭ｄ細鍏佽浠绘剰 UPDATE銆佸埗閫犮€屽凡棰勭暀銆嶅亣闃虫€?
-- 浣垮悗鏉ョ殑鏀舵嵁瓒婅繃鏇存棭鐨勬敹鎹?姝ｆ槸杩欐潯闃熷垪瑕侀槻鐨勮祫閲戦敊搴?銆?-- 鐙珛琛ㄦ妸鍙彉鐘舵€佹斁鍦ㄨ嚜宸辫韩涓?anchors 鐨勪笉鍙彉濂戠害涓€琛屼笉鍔ㄣ€?--
-- ## 涓嶅彉閲?--
--   queue 涓瓨鍦?event 鉄?璇?anchor 鍙備笌 V1 璧勯噾棰勭暀闃熷垪 涓?灏氭棤 reservation
--
-- 鐢辨湰鏂囦欢鐨勪袱涓Е鍙戝櫒鍦?DB 灞傜淮鎶?涓嶄緷璧栧簲鐢ㄩ€昏緫:
--   * anchors AFTER INSERT  鈫?婊¤冻鍏ラ槦鏉′欢鍒欐彃鍏?甯?NOT EXISTS(reservation) 鍏滃簳,
--                             鍗充娇灏嗘潵鍑虹幇銆宺eservation 鍏堜簬 anchor銆嶄篃涓嶄細璇叆闃?
--   * reservations AFTER INSERT 鈫?鍒犻櫎璇?event 鐨?queue 琛?-- reservation 鐨?status 娴佽浆(ACTIVE鈫扖ONSUMED/RELEASED)**涓嶈Е纰?queue**,
-- 杩欎笌琚浛鎹㈢殑鍘熸煡璇㈣涔変竴鑷?鍘?NOT EXISTS 涓嶇湅 status,鍙湅琛屾槸鍚﹀瓨鍦?-- 鈬?RELEASED 涔熺畻宸查鐣欍€佷笉閲嶆柊鍏ラ槦銆俽eservation 鍦?DB 灞傜姝?DELETE,
-- 鏁呫€屽凡棰勭暀銆嶄笉浼氬洖閫€,queue 琛屽垹闄ゅ悗鏃犻渶鎭㈠銆?--
-- ## 骞跺彂涓庨攣搴?--
-- 璇讳晶(blocker 鏌ヨ)瀵?queue 鍙仛鏅€?SELECT銆佸彧鍦?anchor 涓婂彇 FOR UPDATE;
-- 鍐欎晶(reservation 浜嬪姟)鍒?queue 琛屻€佷笉绛?queue 涓婄殑璇婚攣 鈬?涓や晶閿佸璞′笉鏋勬垚鐜€?-- READ COMMITTED 涓嬭渚у彲鑳界湅鍒颁竴鏉″嵆灏嗚鍒犵殑 queue 琛?鍚庢灉鏄?*澶氶樆濉炰竴娆?*(淇濆畧),
-- 涓嶄細鏀捐鏈琚樆濉炵殑鏀舵嵁 鈥斺€?鏂瑰悜瀹夊叏銆?--
-- ## 鍥炲～鍦ㄤ笅涓€涓?migration(20260910000200),涓嶅湪鏈枃浠?鈥斺€?杩欐槸涓轰簡閿佹椂闀?--
-- CREATE TRIGGER 鍙?anchors / reservations 鐨?ACCESS EXCLUSIVE 閿?鑰?PG 鐨勯攣鎸佸埌浜嬪姟缁撴潫銆?-- 鍥炲～鐨?INSERT...SELECT 鍦ㄥ浗鍐?prod 瀹炴祴 **3,347ms**(鎵?111 涓?buffers銆乭ash 婧㈠嚭 32 batches銆?-- temp 21MB)銆備袱鑰呮斁鍚屼竴浜嬪姟 鈬?anchors 琚嫭鍗犻攣 **绾?3.5-4 绉?*,鏈熼棿璇ヨ〃璇诲啓鍏ㄩ儴鎺掗槦
-- (瀹炴祴璇ヨ〃 1.08 绗?绉掓彃鍏?鈬?绾?4 绗旇鎸′綇閲嶈瘯)銆傛媶寮€鍚庢湰鏂囦欢鍙敼 catalog銆佷笉鎵〃,
-- ACCESS EXCLUSIVE 鍙寔**姣绾?*;鍥炲～閭ｆ潯鍙寔 AccessShare(anchors)+ROW EXCLUSIVE(queue),
-- 涓嶉樆濉?anchors 鍐欏叆銆?--
-- 鈿狅笍 椤哄簭涓嶈兘鍙?涔熶笉鑳藉悎骞?鍥炲～蹇呴』鍦ㄨЕ鍙戝櫒**鐢熸晥涔嬪悗鐨勭嫭绔嬩簨鍔?*閲岃窇銆?-- 鑻ヤ袱鑰呭悓浜嬪姟(鏃犺璋佸厛),瀛樺湪杩欎釜 MVCC 绔炴€?鍥炲～鎸夊揩鐓?T 鍒ゅ畾銆屾湭棰勭暀銆?鑰屽湪 T 涔嬪悗銆?-- 鏈簨鍔?COMMIT 涔嬪墠鎻愪氦鐨?reservation,鍏跺嚭闃熻Е鍙戝櫒鎵ц DELETE 鏃?*鐪嬩笉鍒版湰浜嬪姟灏氭湭鎻愪氦鐨?-- queue 琛?*(褰卞搷 0 琛?鈬?鎻愪氦鍚庣暀涓嬨€屽凡棰勭暀鍗翠粛鍦ㄩ槦閲屻€嶇殑琛?鈬?false positive
-- 鈬?璇ヨ处鎴峰悗缁?reservation 琚?*鍋囬樆濉?*鐩村埌鏈変汉鎵嬪伐鍒犺銆?-- 瑙﹀彂鍣ㄥ厛鐙珛鎻愪氦,鍒欐鍚庢墍鏈?reservation 閮借兘姝ｇ‘鍑洪槦,鍥炲～鍙渶琛ュ巻鍙层€?
SET LOCAL lock_timeout = '15s';

-- ---------------------------------------------------------------------------
-- 1) 闃熷垪琛?-- ---------------------------------------------------------------------------
CREATE TABLE "gateway_usage_unreserved_queue" (
  "gateway_billing_event_id" TEXT NOT NULL,
  "billing_account_id" TEXT NOT NULL,
  "first_receipt_sequence" BIGINT NOT NULL,
  "enqueued_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "gateway_usage_unreserved_queue_pkey" PRIMARY KEY ("gateway_billing_event_id")
);

COMMENT ON TABLE "gateway_usage_unreserved_queue" IS
  '绋€鐤忛槦鍒?鍙備笌 V1 璧勯噾棰勭暀涓斿皻鏃?reservation 鐨?anchor銆傜敱 DB 瑙﹀彂鍣ㄧ淮鎶?anchors AFTER INSERT 鍏ラ槦 / reservations AFTER INSERT 鍑洪槦),涓嶈鐢ㄥ簲鐢ㄤ唬鐮佺洿鎺ュ啓銆傚瓨鍦ㄧ殑鍞竴鐩殑鏄 FIFO 闃熷ご鍒ゅ畾鍙储寮?鍙栦唬瀵?anchors 鐨勫叏鍘嗗彶鍙嶈繛鎺ユ壂鎻忋€?;

-- 闃熷ご鏌ヨ璧拌繖涓储寮?鎸夎处鎴峰畾浣?+ 鎸?sequence 鏈夊簭 鈬?LIMIT 1 鍙珛鍗崇粓姝€?CREATE INDEX "gateway_usage_unreserved_queue_account_sequence_idx"
  ON "gateway_usage_unreserved_queue" ("billing_account_id", "first_receipt_sequence");

-- ---------------------------------------------------------------------------
-- 2) 鍏ラ槦:anchors AFTER INSERT
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enqueue_unreserved_settlement_anchor() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- 鍙湁鍙備笌 V1 璧勯噾棰勭暀闃熷垪鐨?anchor 鎵嶅叆闃熴€侰REDITS 涓?protocol 涓虹┖鐨勫巻鍙?anchor
  -- 鎸夎璁′笉鍦ㄦ闃熷垪(schema 娉ㄩ噴:CREDITS anchors deliberately remain outside this queue)銆?  IF NEW."billing_unit" = 'BALANCE'
     AND NEW."funding_reservation_protocol" = 'V1'
     AND NEW."first_receipt_sequence" IS NOT NULL
     -- 鍏滃簳:瀹炴祴涓嶅瓨鍦ㄣ€宺eservation 鍏堜簬 anchor銆嶇殑琛?0 鏉?,浣嗙湡鍑虹幇鏃朵篃涓嶈兘璇叆闃?
     -- 鍚﹀垯涓€鏉℃案杩滀笉浼氳鍑洪槦鐨勮浼氭妸璇ヨ处鎴风殑闃熷ご姘镐箙鍗′綇銆?     AND NOT EXISTS (
       SELECT 1 FROM "gateway_usage_funding_reservations" r
        WHERE r."gateway_billing_event_id" = NEW."gateway_billing_event_id")
  THEN
    INSERT INTO "gateway_usage_unreserved_queue" (
      "gateway_billing_event_id", "billing_account_id", "first_receipt_sequence")
    VALUES (NEW."gateway_billing_event_id", NEW."billing_account_id", NEW."first_receipt_sequence")
    ON CONFLICT ("gateway_billing_event_id") DO NOTHING;
  END IF;
  RETURN NULL;  -- AFTER 瑙﹀彂鍣ㄧ殑杩斿洖鍊艰蹇界暐
END;
$$;

CREATE TRIGGER gateway_usage_settlement_anchors_enqueue_unreserved
AFTER INSERT ON "gateway_usage_settlement_anchors"
FOR EACH ROW EXECUTE FUNCTION enqueue_unreserved_settlement_anchor();

-- ---------------------------------------------------------------------------
-- 3) 鍑洪槦:reservations AFTER INSERT
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION dequeue_reserved_settlement_anchor() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM "gateway_usage_unreserved_queue"
   WHERE "gateway_billing_event_id" = NEW."gateway_billing_event_id";
  RETURN NULL;
END;
$$;

CREATE TRIGGER gateway_usage_funding_reservations_dequeue_anchor
AFTER INSERT ON "gateway_usage_funding_reservations"
FOR EACH ROW EXECUTE FUNCTION dequeue_reserved_settlement_anchor();

-- 鍘嗗彶鍥炲～瑙?20260910000200_gateway_usage_unreserved_queue_backfill(鐙珛浜嬪姟,鐞嗙敱瑙佹枃浠跺ご)銆?
