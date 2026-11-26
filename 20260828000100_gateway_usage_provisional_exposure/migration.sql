-- 骞冲彴鏆備及鏁炲彛锛坧rovisional exposure锛夛細闈炴祦寮忚姹備笂娓稿凡浜?token 浣嗘湭瀹屾暣鎶曢€掓椂锛?-- 骞冲彴鍚冩帀鐨勬垚鏈殑**鍘嗗彶姣涜娴?*銆?--
-- 璁捐渚濇嵁瑙?codesphere-admin/me/payg-multiplier-verify-timeout-v2.md 搂3.8-F8-f銆?-- 涓夋潯涓嶅彲鍔ㄦ憞鐨勬€ц川锛?--   1. 鏈〃**涓嶆槸**姝ｅ紡骞冲彴鎹熷け锛堜笉杩?gateway_usage_platform_losses锛夛紝
--      涔?*姘镐笉浠ｈ〃褰撳墠浣欓/鏈喅閲戦** 鈥斺€?姣忚鏄?鏌愪竴鏃跺埢瑙傛祴鍒扮殑涓€绗旀暈鍙?銆?--   2. **姘镐箙 append-only**锛氭棤鐘舵€佹祦杞€佹棤鍐叉鍒椼€傝绾?UPDATE/DELETE 涓?TRUNCATE 閮借鎷掔粷銆?--   3. 鍙櫥璁?*闈炴祦寮?*銆佷笖**棣栨敹璇佹嵁**鍙俊鐨勮姹傘€?
-- ---------------------------------------------------------------------------
-- 1) lineage 澧撶锛歭egacy_original_evidence_missing_at
-- ---------------------------------------------------------------------------
-- 涓轰粈涔堥渶瑕佸畠锛歝utover 蹇呴』鐢?棣栨敹 evidence 鐨?observed_at"鍋氬垽鎹紝浣嗗巻鍙茬埗浜嬩欢閲?-- 鏈夊ぇ閲忔病鏈?original evidence 鐨勮銆傝嫢涓嶅喕缁擄紝瀹冧滑琚噸鏂版敹浠舵椂浼氱敤**鏈疆**鐨?-- observed_at 鍐掑厖棣栨瑙傚療鏃堕棿锛屼粠鑰岃璇垽涓?T 涔嬪悗棣栨敹"鑰岄敊璇鍏ユ暈鍙ｃ€?--
-- 鈿狅笍 杩欐槸 lineage 鍏冩暟鎹喕缁擄紝**涓嶆槸** exposure 鍘嗗彶鍥炶ˉ 鈥斺€?涓嶈繚鍙?鍘嗗彶涓嶅洖琛?绾︽潫銆?-- 鈿狅笍 閿佺瓑寰呬笂闄愶紙璇勫 P1锛夛細ALTER TABLE 闇€瑕?ACCESS EXCLUSIVE锛屽姩浣滄湰韬槸鍏冩暟鎹骇锛?-- 浣?*绛夐攣**鏃堕棿鏃犱笂闄愶紱涓嬮潰鐨勫洖濉篃浼氫笌姝ｅ湪鏀朵欢鐨勫悓涓€鐖惰鎺掗槦銆傚畞鍙縼绉诲け璐ラ噸璇曪紝
-- 涔熶笉瑕佸湪鏀朵欢楂樺嘲鏈熸妸鐖惰〃鍗′綇銆?BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

ALTER TABLE "gateway_billing_events"
  ADD COLUMN "legacy_original_evidence_missing_at" TIMESTAMP(3);

-- 涓€娆℃€у喕缁撳瓨閲忋€傝縼绉诲綋鏃跺疄娴嬶細24,009 涓埗浜嬩欢涓?21,593 涓病鏈?original evidence
-- 锛堝叾涓?1,509 浠嶄负 RETRYABLE_FAILED锛夛紝涓旇繖浜涜鍏ㄩ儴 evidence_hash IS NULL銆?--
-- 鈿狅笍 璋撹瘝蹇呴』鍚屾椂瑕佹眰 evidence_revision = 1锛堣瘎瀹?P1锛夛細搴撻噷鍏佽銆屽尮閰?hash 鐨?evidence
-- 鏄?rev2銆乺ev1 缂哄け銆嶈繖绉嶅紓甯哥姸鎬併€傚彧鎸?hash 鍒や細婕忓喕缁撹繖绫昏锛岃€?exposure 鍙堣涓夊垪
-- 澶嶅悎 FK 瑕佹眰鍙兘寮曠敤 rev1 鈬?writer 蹇呯劧鎾?FK銆?-- 鎶娿€岀埗 hash 涓虹┖銆嶅啓鎴愭樉寮忓垎鏀€屼笉鏄杩?NOT EXISTS锛屾槸涓轰簡璁╄繖鏉℃剰鍥剧洿鎺ュ彲璇伙紝
-- 涓嶄緷璧栬鑰呮帹瀵?NULL 璇箟銆?UPDATE "gateway_billing_events" b
SET "legacy_original_evidence_missing_at" = (clock_timestamp() AT TIME ZONE 'UTC')::timestamp(3)
WHERE b."legacy_original_evidence_missing_at" IS NULL
  AND (
    b."evidence_hash" IS NULL
    OR NOT EXISTS (
      SELECT 1
      FROM "gateway_usage_evidences" e
      WHERE e."gateway_billing_event_id" = b."id"
        AND e."evidence_revision" = 1
        AND e."evidence_hash" = b."evidence_hash"
    )
  );

-- 澧撶鍗曡皟鎬э細**涓嶆浛鎹?*鏃㈡湁 enforce_gateway_billing_event_immutable_receipt()锛?-- 鑰屾槸鏂板缓鐙珛鍑芥暟 + 绗簩鏉?BEFORE UPDATE 瑙﹀彂鍣ㄣ€?--
-- 鈿狅笍 涓轰粈涔堝繀椤昏繖鏍峰仛锛堣繖鏄湰娆℃敼鍔ㄩ噷浠ｄ环鏈€楂樼殑涓€璇撅級锛?-- 鎴戞渶鍒濈敤 CREATE OR REPLACE 閲嶅啓浜嗛偅涓棦鏈夊嚱鏁帮紝鍑芥暟浣撴槸鍑?*鏃╁墠琚埅鏂殑 grep 鐗囨**鎷肩殑銆?-- 鏌?pg_get_functiondef 鎵嶅彂鐜扮嚎涓婄湡瀹炲嚱鏁版鏌?**18 鍒?*锛堟垜鍏堝啓 5 鍒椼€佸悗鍙堣绉?20 鍒楋紝涓ゆ閮介敊锛夛紝
-- 閭ｆ replace 浼?*闈欓粯鍒犳帀鍗佷綑鍒?*锛堝惈 input_tokens / output_tokens / total_tokens /
-- token_source / api_key_id / tenant_id / user_id 绛夎祫閲戠浉鍏冲垪锛夌殑涓嶅彲鍙樹繚鎶ゃ€?-- 鐙珛鍑芥暟 + 鐙珛瑙﹀彂鍣ㄨ杩欑被椋庨櫓鍦?*鏈哄埗涓?*涓嶅彲鑳藉彂鐢燂細鏃㈡湁鍑芥暟涓€涓瓧閮戒笉鍔ㄣ€?CREATE OR REPLACE FUNCTION enforce_gateway_billing_event_legacy_tombstone_write_once()
RETURNS trigger AS $$
BEGIN
  -- 鍙厑璁?NULL -> 闈?NULL锛涗竴鏃﹂潪绌哄嵆绂佹淇敼鎴栨竻绌恒€?  IF OLD."legacy_original_evidence_missing_at" IS NOT NULL
     AND NEW."legacy_original_evidence_missing_at"
         IS DISTINCT FROM OLD."legacy_original_evidence_missing_at"
  THEN
    RAISE EXCEPTION 'legacy_original_evidence_missing_at is write-once'
      USING ERRCODE = '55000';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER "trg_gateway_billing_event_legacy_tombstone_write_once"
  BEFORE UPDATE ON "gateway_billing_events"
  FOR EACH ROW
  EXECUTE FUNCTION enforce_gateway_billing_event_legacy_tombstone_write_once();

-- ---------------------------------------------------------------------------
-- 2) evidence 渚т笁鍒楀敮涓€閿?uq_evidence_id_event_revision
-- ---------------------------------------------------------------------------
-- 鐢?*鍓嶇疆**杩佺Щ 20260828000050 浠?CREATE UNIQUE INDEX CONCURRENTLY 寤虹珛锛?-- 鏅€?CREATE UNIQUE INDEX 浼氶樆濉?gateway_usage_evidences 鐨勫啓鍏ワ紝鑰岃琛ㄥ湪鏀朵欢鐑矾寰勪笂
-- 锛堣瘎瀹?P1锛夈€傝繖閲屽彧渚濊禆瀹冨凡缁忓瓨鍦?鈥斺€?涓嬮潰 exposure 鐨勪笁鍒楀鍚?FK 浼氬紩鐢ㄥ畠銆?
-- ---------------------------------------------------------------------------
-- 3) exposure 琛?-- ---------------------------------------------------------------------------
CREATE TABLE "gateway_usage_provisional_exposures" (
  "id"                       TEXT           NOT NULL,
  "gateway_billing_event_id" TEXT           NOT NULL,
  "source_evidence_id"       TEXT           NOT NULL,
  "source_evidence_revision" INTEGER        NOT NULL,
  "exposure_kind"            TEXT           NOT NULL,
  "source_reason"            TEXT           NOT NULL,
  "http_status"              INTEGER        NOT NULL,
  "output_tokens"            BIGINT         NOT NULL,
  "input_tokens"             BIGINT,
  "token_source"             TEXT,
  "amount_usd"               DECIMAL(20,12),
  "amount_status"            TEXT           NOT NULL,
  "created_at"               TIMESTAMP(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT "gateway_usage_provisional_exposures_pkey" PRIMARY KEY ("id"),

  -- 鏈湡鎭掑畾璇箟鐩存帴鍐欒繘鏁版嵁搴擄細姝ｆ枃绂佹鐨勭姸鎬佹暟鎹簱涔熻鎷掔粷锛?  -- 鍚﹀垯"瀛楁璇箟鍐荤粨"鍙槸 writer 绾﹀畾銆傚皢鏉ユ満鍒跺畾绋垮啀杩佽〃鏀惧銆?  CONSTRAINT "ck_exposure_reason" CHECK ("source_reason" =
    'customer_protective_zero:unproven_no_charge:quota_settlement_skipped'),
  CONSTRAINT "ck_exposure_revision" CHECK ("source_evidence_revision" = 1),
  CONSTRAINT "ck_exposure_input" CHECK ("input_tokens" IS NULL),
  CONSTRAINT "ck_exposure_amount" CHECK (
    "amount_status" = 'unpriced' AND "amount_usd" IS NULL),
  CONSTRAINT "ck_exposure_tokens" CHECK ("output_tokens" > 0),
  -- 鐘舵€佺爜**鍞竴鍐冲畾** kind锛氭暟鎹簱灞傞潰涓嶅厑璁?499+platform_timeout 杩欑被缁勫悎銆?  CONSTRAINT "ck_exposure_kind_status" CHECK (
    ("http_status" = 504 AND "exposure_kind" = 'platform_timeout') OR
    ("http_status" = 499 AND "exposure_kind" = 'client_cancellation')),

  -- 涓ゆ潯鍏峰悕 FK锛屾樉寮?RESTRICT锛氬尶鍚?REFERENCES 浼氬緱鍒?PostgreSQL 鑷姩鍛藉悕涓?  -- NO ACTION锛屼笌 Prisma relation 鐨?map/action 涓嶄竴鑷达紝杩涜€屼骇鐢?drift銆?  CONSTRAINT "fk_exposure_billing_event"
    FOREIGN KEY ("gateway_billing_event_id")
    REFERENCES "gateway_billing_events" ("id")
    ON DELETE RESTRICT ON UPDATE RESTRICT,
  -- 涓夊垪澶嶅悎 FK锛氫繚璇?source evidence 涓庣埗浜嬩欢鍚屽睘涓€绗斻€佷笖蹇呴』鏄?rev1銆?  CONSTRAINT "fk_exposure_evidence_same_event_rev1"
    FOREIGN KEY ("source_evidence_id", "gateway_billing_event_id", "source_evidence_revision")
    REFERENCES "gateway_usage_evidences" ("id", "gateway_billing_event_id", "evidence_revision")
    ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 骞傜瓑閿細鐖惰〃宸叉湁 UNIQUE(request_id)锛屾晠 event 涓?request 涓€涓€瀵瑰簲锛?-- 鐢?event id 浣滃箓绛夐敭鍗冲彲锛屼笉鍐嶅啑浣欏瓨 request_id銆?-- 鍚屾牱鐢?UNIQUE INDEX 褰㈠紡涓?Prisma 鐢熸垚缁撴灉瀵归綈銆?CREATE UNIQUE INDEX "uq_exposure_billing_event"
  ON "gateway_usage_provisional_exposures" ("gateway_billing_event_id");

-- 鍒嗛〉/鎶ヨ〃娓告爣鏄?(created_at, id)锛岀储寮曞繀椤诲尮閰嶅叾鎺掑簭鏂瑰悜銆?CREATE INDEX "ix_exposure_created_id"
  ON "gateway_usage_provisional_exposures" ("created_at" DESC, "id" DESC);

-- append-only锛氬鐢ㄦ棦鏈夎Е鍙戝櫒鍑芥暟锛堝嚱鏁颁綋鍙?RAISE EXCEPTION锛屼笉寮曠敤 OLD/NEW锛?-- 鍥犳鍚屼竴鍑芥暟鏃㈠彲鐢ㄤ簬琛岀骇 UPDATE/DELETE锛屼篃鍙敤浜庤鍙ョ骇 TRUNCATE锛夈€?CREATE TRIGGER "trg_exposure_append_only_row"
  BEFORE UPDATE OR DELETE ON "gateway_usage_provisional_exposures"
  FOR EACH ROW EXECUTE FUNCTION reject_gateway_settlement_append_only_mutation();

-- 鈿狅笍 鏃㈡湁瑙﹀彂鍣ㄥ彧鎷﹁绾?UPDATE/DELETE锛屼笉鎷?TRUNCATE锛涜储鍔＄被琛ㄨ TRUNCATE 鐨勫悗鏋?-- 涓嶅彲鎺ュ彈锛屾晠棰濆鍔犱竴鏉¤鍙ョ骇瑙﹀彂鍣ㄣ€?CREATE TRIGGER "trg_exposure_append_only_truncate"
  BEFORE TRUNCATE ON "gateway_usage_provisional_exposures"
  FOR EACH STATEMENT EXECUTE FUNCTION reject_gateway_settlement_append_only_mutation();

COMMIT;
