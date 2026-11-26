-- 鍩虹妯″瀷瀹氫环鐨?*缁撶畻鍙栦环绐楀彛**锛氳宸插彂鐢熶絾灏氭湭缁撶畻鐨勪簨浠舵寜 occurred_at 鍙栧埌"褰撴椂鐨勪环"銆?--
-- 涓轰粈涔堥渶瑕佸畠锛?026-09-07 鍥藉唴 prod 瀹為檯浜嬫晠锛夛細
--   13:31:52 鎶?model_pricing.deepseek-v4-flash 鐨?is_active 缃负 false锛堟敼浠ｅ彿鍒?-0731锛夈€?--   璇ュ鎴峰綋鏃舵湁 9,622 绗旇姹傝繕鍫靛湪 Kafka 閲屾病缁撶畻锛堝綋澶╃粨绠楁粸鍚庡凡鎭跺寲鍒?146 鍒嗛挓锛夛紝
--   occurred_at 鍏ㄥ湪 11:02鈥?3:31:24锛屾渶鍚庝竴绗旀瘮涓嬫灦鏃?28 绉掋€?--   缁撶畻閾捐矾鏈潵鏄寜浜嬩欢鍙戠敓鏃跺埢鍙栦环鐨勶紙usage-billing-strategy 浼?effectiveAt = occurred_at锛?--   payg_model_pricing_policies 鏈?starts_at/ends_at锛夛紝浣?*鍩虹浠疯繖涓€灞傛病鏈夋椂闂寸淮搴?*锛?--   getPricing 鍙?`where { model_name, is_active: true }`銆備簬鏄繖鎵瑰巻鍙蹭簨浠跺叏閮ㄦ姤涓嶅嚭浠?鈬?--   褰笉鎴?settlement anchor 鈬?QUARANTINED(settlement_anchor_missing) 鈬?姣忕瑪鎸備竴琛?--   settlement_policy_review 闄愬埗琛?鈬?瀹㈡埛 Key 琚?402 灏佷簡绾?4 灏忔椂銆?--
-- 涓?is_active 鐨勫垎宸ワ紙**涓嶈鎶婁笅鏋舵敼鎴愬彧鍐?ends_at**锛夛細
--   is_active 鏄?*鏁版嵁闈?*寮€鍏?鈥斺€?publisher 鐨?runtimeActiveModelNames / productModelAvailability
--   鎶曞奖閮芥寜瀹冨墧闄ょ綉鍏崇洰褰曘€傝嫢涓嬫灦鍙啓 ends_at 鑰岀暀鐫€ is_active=true锛岀綉鍏崇洰褰曚笉浼氬垹銆?--   瀹㈡埛杩樿兘缁х画璋冿紝鑰岀粨绠楁寜 now 鍙栦环鍙堝凡杩囨湡 鈬?浼氭寔缁埗閫犳柊鐨勯殧绂讳簨浠躲€?--   鎵€浠ヤ笅鏋跺姩浣滄槸**涓よ€呭悓鍐?*锛歩s_active=false + ends_at=now()銆?--   鏂拌姹傜珛鍒绘嬁缃戝叧鐨?400 model_not_found锛岀Н鍘嬬殑鍘嗗彶浜嬩欢浠嶈兘鎸?occurred_at 鍙栦环銆?--
-- 鍗婂紑鍖洪棿璇箟 [starts_at, ends_at)锛屽懡鍚嶄笌绫诲瀷娌跨敤 payg_model_pricing_policies
-- 锛堣 20260622000100_provider_cost_and_temporal_payg锛夛細璧风偣闈炵┖ + 榛樿 NOW()锛岀粓鐐瑰彲绌恒€?--
-- 涓嶅缓鏂扮储寮曪細model_name 宸叉湁 UNIQUE 绾︽潫锛坢odel_pricing_model_name_key锛夛紝
-- 缁撶畻璋撹瘝 `model_name = ? AND starts_at <= ? AND (ends_at IS NULL OR ends_at > ?)`
-- 姝ｅソ璧板畠锛屽啀鍔犲鍚堢储寮曞彧鏄涓€娆?ACCESS EXCLUSIVE銆?--
-- 鈿狅笍 閿佺瓑寰呬笂闄愶細ALTER TABLE 鍙?ACCESS EXCLUSIVE锛屽姩浣滄湰韬槸鍏冩暟鎹骇锛堜綆棰戝皬琛ㄥ姞鍙┖鍒楋紝
-- 鍗虫椂瀹屾垚锛屾棤闇€ NOT VALID/VALIDATE 涓ゆ锛夛紝浣?*绛夐攣**鏃堕棿鏃犱笂闄?鈥斺€?涓€鏃︽帓鍒伴攣闃熷垪闃熼锛?-- 鍚庣画鎵€鏈夊璇ヨ〃鐨勬柊鏌ヨ閮戒細鎺掑湪瀹冨悗闈€傚畞鍙縼绉诲け璐ラ噸璇曪紝涔熷埆鎶婂畾浠疯〃鍗′綇銆?
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

-- 1) expand锛氫袱鍒楅兘鍏堝彲绌猴紝瀛橀噺琛屼笉鍙楀奖鍝?ALTER TABLE "model_pricing"
  ADD COLUMN IF NOT EXISTS "starts_at" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "ends_at" TIMESTAMP(3);

-- 2) backfill 璧风偣锛氬瓨閲忚涓€寰嬭浣?鑷垱寤鸿捣鏈夋晥"
UPDATE "model_pricing"
SET "starts_at" = COALESCE("starts_at", "created_at", NOW())
WHERE "starts_at" IS NULL;

-- 3) backfill 缁堢偣锛?*宸茬粡涓嬫灦鐨勮蹇呴』鎶婄獥鍙ｅ皝闂?*銆?--    鍙栦环璋撹瘝涓嶅啀鐪?is_active锛堝惁鍒欏巻鍙蹭簨浠剁収鏍峰彇涓嶅埌浠凤級锛屾墍浠?is_active=false 涓?--    ends_at 涓虹┖鐨勫瓨閲忚浼氶€€鍖栨垚"姘歌繙鍙彇浠?銆倁pdated_at 鏄渶鎺ヨ繎鍏朵笅鏋舵椂鍒荤殑鍙緱鍊笺€?--    瀵规湰娆′簨鏁呯殑 deepseek-v4-flash 鑰岃█ updated_at = 13:31:52锛岃€岄偅 9,622 绗旂殑
--    occurred_at 鈮?13:31:24 鈬?瀹冧滑鍦ㄦ湰杩佺Щ涔嬪悗鍙互鐩存帴 reconcile-settle 鏀跺彛锛?--    涓嶅繀鍏堟妸 is_active 鏀瑰洖 true銆?UPDATE "model_pricing"
SET "ends_at" = "updated_at"
WHERE "is_active" = false
  AND "ends_at" IS NULL;

-- 4) contract锛氳捣鐐规敹鎴?NOT NULL + DEFAULT NOW()
ALTER TABLE "model_pricing"
  ALTER COLUMN "starts_at" SET NOT NULL,
  ALTER COLUMN "starts_at" SET DEFAULT NOW();

COMMIT;
