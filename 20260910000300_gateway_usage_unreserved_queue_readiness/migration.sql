-- 闃熷垪鐨?readiness 闂搁棬 + 鎻愪氦鍚庢牎姝?+ 鍐欏叆渚т竴鑷存€т繚鎶ゃ€?--
-- 鏈枃浠跺洖搴?codex 瀵?20260910000100/000200 鐨勪笁鏉″鏍告剰瑙併€?00/200 宸插湪 nprod 涓庝袱涓?UAT
-- apply 杩?Prisma 鏍￠獙 migration.sql 鐨?checksum 鈬?涓嶈兘鍥炴敼,鎵€鏈夎ˉ寮哄彧鑳芥斁鍦ㄦ湰鏂囦欢銆?--
-- ## 1) 涓轰粈涔堥渶瑕?readiness 闂搁棬(codex銆屽弽瀵广€嶉」)
--
-- 100 鍙锋彁浜ゅ悗瑙﹀彂鍣ㄥ嵆鐢熸晥,浣嗗巻鍙蹭笂绗﹀悎銆孊ALANCE + V1 + sequence 闈炵┖ + 灏氭棤 reservation銆?-- 鐨?anchor 瑕佺瓑 200 鍙峰洖濉墠杩涢槦銆傝嫢鏂颁唬鐮佸湪杩欎釜绐楀彛閲屽凡缁忓彧浠?queue 鏌?blocker,
-- 鍚庡埌鐨?receipt 浼氭煡鍒扮┖銆佹垚鍔熼鐣?**鐩存帴瓒婅繃鏇存棭鐨?receipt(FIFO false negative)**銆?-- 銆屼笁鍦板疄娴嬭闆嗗悎涓?0 琛屻€嶅彧鏄綋鍓嶆暟鎹阀鍚?涓嶆槸缁撴瀯瀹夊叏鎬?鑰屼笖鏈粨鍘嗗彶涓婂嚭鐜拌繃
-- 銆屾柊浠ｇ爜鍏堜簬 schema銆嶇殑閮ㄧ讲缂哄彛銆?-- 鈽?`compare` 妯″紡**涓嶈兘**鍏呭綋淇濇姢:瀹冨厛杩斿洖 queue 缁撴灉銆佸啀鎶?guard 缁撴灉浠呬綔璇婃柇,
--   涓よ€?diverge 鏃?*浠嶈繑鍥?queue 缁撴灉**銆?-- 鈬?搴旂敤渚ф敼涓?readiness 鏈氨缁氨璧颁繚鐣欑殑鏃?NOT EXISTS 鏌ヨ(璇箟绛変环銆佸彧鏄參),
--   鍙湁鏈枃浠剁殑鏂█鍏ㄩ儴閫氳繃骞跺啓鍏ユ爣璁板悗鎵嶅惎鐢?queue 鐗堛€傛爣璁扮敱 migration 鍐?涓嶉潬搴旂敤閰嶇疆銆?--
-- ## 2) 涓轰粈涔堟牎姝?DELETE 蹇呴』鏀惧湪鏈枃浠惰€屼笉鏄?200 鍙?codex銆岄渶淇敼銆嶉」)
--
-- 200 鍙锋湯灏鹃偅鏉℃牎姝?DELETE 娑堜笉鎺夎繖涓珵鎬?
--   鈶?鍥炲～浜嬪姟鎻掑叆 queue 琛屼絾鏈彁浜?鈶?骞跺彂 reservation 鎻愪氦,鍏跺嚭闃熻Е鍙戝櫒鐪嬩笉鍒版湭鎻愪氦鐨?--   queue 琛?鈬?鍒?0 琛?鈶?鍥炲～鑷繁鐨勬牎姝?DELETE 鍦?reservation 鎻愪氦鍓嶅彇蹇収 鈬?涔熺湅涓嶅埌瀹?
--   鈶?鍙屾柟鎻愪氦鍚?鈬?reservation 宸插瓨鍦ㄨ€?queue 琛屼粛鍦?鈬?璇ヨ处鎴峰悗缁?receipt 琚暱鏈熷亣闃诲銆?-- 鏀惧埌鐙珛浜嬪姟(鏈枃浠?鍚庢敹鏁涘彲闈?姝ゆ椂鍥炲～鎻掑叆鐨?queue 琛屽凡鎻愪氦鍙,
-- 骞跺彂 reservation 瑕佷箞鐪嬪緱鍒板苟鍒犻櫎瀹?瑕佷箞鍦ㄦ湰鏍℃涔嬪悗鎵ц銆佸彧浼氬垹 0 琛屻€?--
-- ## 3) 涓轰粈涔堝姞鍐欏叆渚т竴鑷存€цЕ鍙戝櫒(codex銆岄渶淇敼銆嶉」)
--
-- queue 涓?anchor 鐨?event/account/sequence 鎭掔瓑姝ゅ墠鍙槸銆岀害瀹氥€?queue 鏃?FK銆佹棤涓嶅彲鍙?-- 瑙﹀彂鍣ㄣ€佹棤鍐欐潈闄愰殧绂?Prisma model 杩樻妸瀹冩毚闇茬粰搴旂敤銆傝鏀?sequence 灏辫兘閫犳垚鐪熷疄閿欏簭
-- (queue.sequence 鍋忓ぇ 鈬?鐪熸鏇存棭鐨?blocker 琚繃婊ゆ帀銆丗IFO 琚秺杩?銆?-- 鏈枃浠舵妸瀹冨彉鎴?DB 淇濊瘉:INSERT 蹇呴』涓?anchor 涓夊垪涓€鑷?UPDATE 涓€寰嬫嫆缁濄€?
SET LOCAL lock_timeout = '15s';

-- ---------------------------------------------------------------------------
-- A) 鍐欏叆渚т竴鑷存€?queue 鍙厑璁?INSERT / DELETE,涓?INSERT 蹇呴』涓?anchor 涓夊垪涓€鑷?-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enforce_unreserved_queue_matches_anchor() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  a_account TEXT;
  a_seq     BIGINT;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    -- queue 鏄叆闃?鍑洪槦涓ゆ€?娌℃湁銆屾敼涓€琛屻€嶇殑璇箟銆傜姝?UPDATE 鍙悓鏃舵尅浣?    -- 浜哄伐 SQL 璇敼 sequence/account 閫犳垚鐨?FIFO 閿欏簭銆?    RAISE EXCEPTION 'gateway_usage_unreserved_queue is insert/delete only'
      USING ERRCODE = '55000';
  END IF;

  SELECT a."billing_account_id", a."first_receipt_sequence"
    INTO a_account, a_seq
    FROM "gateway_usage_settlement_anchors" a
   WHERE a."gateway_billing_event_id" = NEW."gateway_billing_event_id";

  IF a_account IS NULL THEN
    RAISE EXCEPTION 'unreserved queue row references unknown anchor event %',
      NEW."gateway_billing_event_id" USING ERRCODE = '23514';
  END IF;

  IF NEW."billing_account_id" IS DISTINCT FROM a_account
     OR NEW."first_receipt_sequence" IS DISTINCT FROM a_seq THEN
    RAISE EXCEPTION 'unreserved queue row disagrees with anchor % (account %/% , sequence %/%)',
      NEW."gateway_billing_event_id", NEW."billing_account_id", a_account,
      NEW."first_receipt_sequence", a_seq USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER gateway_usage_unreserved_queue_matches_anchor
BEFORE INSERT OR UPDATE ON "gateway_usage_unreserved_queue"
FOR EACH ROW EXECUTE FUNCTION enforce_unreserved_queue_matches_anchor();

-- ---------------------------------------------------------------------------
-- B) 鎻愪氦鍚庢牎姝?娓呮帀銆屽凡棰勭暀鍗翠粛鍦ㄩ槦閲屻€嶇殑琛?200 鍙峰洖濉殑绔炴€佹畫鐣?
--    骞傜瓑鏀舵暃;鏂瑰悜涓婂彧浼氬皯闃诲 鈥斺€?琚垹鐨勮閮界‘鏈?reservation,鎸夊師
--    NOT EXISTS(reservation) 璇箟鏈氨涓嶈闃诲銆?-- ---------------------------------------------------------------------------
DELETE FROM "gateway_usage_unreserved_queue" q
 WHERE EXISTS (
   SELECT 1 FROM "gateway_usage_funding_reservations" r
    WHERE r."gateway_billing_event_id" = q."gateway_billing_event_id");

-- ---------------------------------------------------------------------------
-- C) 鏂█:涓夐」閮藉繀椤讳负 0,鍚﹀垯鏈?migration 澶辫触銆乺eadiness 涓嶅啓鍏ャ€?--    搴旂敤缁х画璧版棫鏌ヨ(瀹夊叏渚?銆?-- ---------------------------------------------------------------------------
DO $$
DECLARE
  missing   BIGINT;
  stale     BIGINT;
  mismatched BIGINT;
BEGIN
  SELECT count(*) INTO missing
    FROM "gateway_usage_settlement_anchors" a
   WHERE a."billing_unit" = 'BALANCE'
     AND a."funding_reservation_protocol" = 'V1'
     AND a."first_receipt_sequence" IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM "gateway_usage_funding_reservations" r
                      WHERE r."gateway_billing_event_id" = a."gateway_billing_event_id")
     AND NOT EXISTS (SELECT 1 FROM "gateway_usage_unreserved_queue" q
                      WHERE q."gateway_billing_event_id" = a."gateway_billing_event_id");

  SELECT count(*) INTO stale
    FROM "gateway_usage_unreserved_queue" q
   WHERE EXISTS (SELECT 1 FROM "gateway_usage_funding_reservations" r
                  WHERE r."gateway_billing_event_id" = q."gateway_billing_event_id");

  SELECT count(*) INTO mismatched
    FROM "gateway_usage_unreserved_queue" q
    LEFT JOIN "gateway_usage_settlement_anchors" a
      ON a."gateway_billing_event_id" = q."gateway_billing_event_id"
   WHERE a."gateway_billing_event_id" IS NULL
      OR a."billing_account_id" IS DISTINCT FROM q."billing_account_id"
      OR a."first_receipt_sequence" IS DISTINCT FROM q."first_receipt_sequence";

  IF missing <> 0 OR stale <> 0 OR mismatched <> 0 THEN
    RAISE EXCEPTION
      'unreserved queue invariant violated: missing=% stale=% mismatched=% 鈥?readiness not granted',
      missing, stale, mismatched USING ERRCODE = '23514';
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- D) readiness 鏍囪銆傚崟琛岃〃,瀛樺湪鍗宠〃绀恒€屽洖濉凡瀹屾垚涓旀柇瑷€宸查€氳繃銆嶃€?--    搴旂敤鍙瀹?涓€鏃︾疆浣嶅氨涓嶄細鎾ら攢(闃熷垪姝ゅ悗鐢辫Е鍙戝櫒缁存寔)銆?-- ---------------------------------------------------------------------------
CREATE TABLE "gateway_usage_unreserved_queue_readiness" (
  "id" BOOLEAN NOT NULL DEFAULT true,
  "granted_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "granted_by_migration" TEXT NOT NULL,
  CONSTRAINT "gateway_usage_unreserved_queue_readiness_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "gateway_usage_unreserved_queue_readiness_singleton" CHECK ("id")
);

COMMENT ON TABLE "gateway_usage_unreserved_queue_readiness" IS
  '瀛樺湪涓€琛屽嵆琛ㄧず gateway_usage_unreserved_queue 宸插畬鎴愬洖濉笖涓嶅彉閲忔柇瑷€閫氳繃,搴旂敤鏂瑰彲鏀圭敤闃熷垪鐗?FIFO 闃熷ご鏌ヨ銆傜敱 migration 鍐欏叆,涓嶅彈搴旂敤閰嶇疆褰卞搷;鏈氨缁椂搴旂敤蹇呴』璧版棫鐨?NOT EXISTS(reservation) 鏌ヨ銆?;

INSERT INTO "gateway_usage_unreserved_queue_readiness" ("granted_by_migration")
VALUES ('20260910000300_gateway_usage_unreserved_queue_readiness');
