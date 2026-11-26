-- 鏃犳潯浠朵繚璇佸瓨鍦ㄤ竴鏉″彨銆屽叏鍛樻帹骞裤€嶇殑娲诲姩,骞惰瀹冩垚涓虹敤鎴峰疄闄呮嬁鍒扮爜鐨勯偅涓€涓€?--
-- 涓轰粈涔堣鍐嶆潵涓€鏉?migration(鑰屼笉鏄敼涓婁竴鏉?:
-- 20260911000100 宸插湪棣欐腐/涓婃捣 UAT 涓?test 鐜 applied,Prisma 鐨?migration
-- checksum 涓嶅彲鍙?鈥斺€?鏀瑰姩宸插簲鐢ㄧ殑鏂囦欢浼氳杩欎簺鐜鐨?migrate deploy 鐩存帴鏍￠獙澶辫触銆?--
-- 涓婁竴鏉＄殑骞傜瓑鏉′欢鏄€屽簱閲屾病鏈変换浣?active 娲诲姩鎵嶆彃鍏ャ€嶃€傚疄娴嬩袱涓?UAT 搴撻噷杩愯惀
-- 2026-07 灏卞缓杩?3~4 涓?active 娲诲姩,浜庢槸涓婁竴鏉℃垚浜?no-op,銆屽叏鍛樻帹骞裤€嶆病杩涘幓銆?-- 鏈潯鏀逛负鏃犳潯浠朵繚璇佸叾瀛樺湪銆?--
-- 鈽?鍏抽敭:鍏夋彃鍏ヤ笉澶熴€傛湇鍔＄(referrals.service.ts getMyReferralCode)鍦ㄨ皟鐢ㄦ柟
--   涓嶄紶 programId 鏃跺彇 **created_at 鏈€鏃?* 鐨?active 娲诲姩銆傝嫢銆屽叏鍛樻帹骞裤€嶆槸
--   浠婂ぉ鏂版彃鐨?瀹冩案杩滄帓鍦?2026-07 閭ｆ壒鍚庨潰,鐢ㄦ埛浠嶇劧鎷夸笉鍒板畠銆?--   鍥犳杩欓噷鎶婂畠鐨?created_at 鍥哄畾涓轰竴涓棭浜庢墍鏈夊巻鍙叉椿鍔ㄧ殑鏃堕棿鎴?浣垮畠纭畾鎬у湴
--   鎴愪负琚€変腑鐨勯偅涓€涓€俢reated_at 瀵规椿鍔ㄨ€岃█鍙槸鎺掑簭鍏冩暟鎹?涓嶅弬涓庝换浣曡祫閲戣绠椼€?--
-- 褰卞搷闈?涓婄嚎鍓嶅繀璇?:
-- - 鐢ㄦ埛鎵撳紑銆屾帹浠嬭鍒掋€嶆椂鎷垮埌鐨勭爜,浼氫粠鎸傚湪鏃ф椿鍔ㄤ笅鏀逛负鎸傚湪銆屽叏鍛樻帹骞裤€嶄笅銆?--   鐮佹槸鎸?(program, inviter) 鍞竴鐨?鈬?宸茬粡鎷胯繃鏃х爜鐨勭敤鎴蜂細鐪嬪埌涓€涓?*鏂扮爜**,
--   鏃х爜浠嶇劧鏈夋晥(鏃ц杩樺湪銆佷粛鎸囧悜鏃ф椿鍔?,姝ゅ墠鍒嗕韩鍑哄幓鐨勯摼鎺ヤ笉浼氬け鏁堛€?-- - 椤甸潰鍒氫笂绾裤€佹寮忔帹骞垮皻鏈紑濮?鐜板湪鍒囨崲浠ｄ环鏈€灏?绛夌敤鎴峰紑濮嬪垎浜悗鍐嶅垏浼氶€犳垚
--   銆屽悓涓€涓汉鏈変袱涓爜銆嶇殑鍥版儜銆?-- - 褰掑洜璁板綍(referral_redemptions)鎸?program 褰掑睘 鈬?鍒囨崲鍚庢柊澧炲綊鍥犱細璁板埌
--   銆屽叏鍛樻帹骞裤€嶅悕涓?鏃ф椿鍔ㄧ殑鍘嗗彶鏁版嵁涓嶅彈褰卞搷銆佷篃涓嶄細琚悎骞躲€?--
-- 褰撳墠瀹炵幇涓嶅彂浠讳綍濂栧姳(service 寮哄埗 tracking_only=true 骞惰烦杩?GrantRule 鍒涘缓),
-- 濂栧姳鎸変笟鍔″喅瀹氳蛋绾夸笅鍙戞斁,鏁?reward 濉?0/0銆?-- 鈽?灏嗘潵鑻ユ斁寮€绾夸笂鍙戝,鏈椿鍔ㄤ細绔嬪埢鍙樻垚鍙戦挶閰嶇疆,灞婃椂蹇呴』鍥炴潵澶嶆牳 0/0 涓?--   reward_condition,浠ュ強銆屽畠鏄榛樿閫変腑鐨勬椿鍔ㄣ€嶈繖涓€浜嬪疄銆?
-- 1) 涓嶅瓨鍦ㄥ悓鍚嶆椿鍔ㄦ椂鎻掑叆(鎸?name 鍒ら噸,閬垮厤涓庤繍钀ユ墜寤虹殑鍚屽悕娲诲姩閲嶅)
INSERT INTO "referral_programs" (
  "id", "name", "inviter_reward", "invitee_reward", "reward_condition",
  "tracking_only", "is_active", "created_at", "updated_at"
)
SELECT
  'a1f5c7e2-0000-4000-8000-000000000001',
  '鍏ㄥ憳鎺ㄥ箍',
  0, 0,
  'REGISTER'::"ReferralRewardCondition",
  TRUE, TRUE,
  TIMESTAMP '2020-01-01 00:00:00',  -- 鍒绘剰鏃╀簬鎵€鏈夊巻鍙叉椿鍔?瑙佷笂鏂硅鏄?  NOW()
WHERE NOT EXISTS (
  SELECT 1 FROM "referral_programs"
  WHERE "name" = '鍏ㄥ憳鎺ㄥ箍' AND "deleted_at" IS NULL
);

-- 2) 褰掓銆屽叏鍛樻帹骞裤€嶇殑 created_at,璁╁畠鍦ㄦ墍鏈夌幆澧冮兘纭畾鎬у湴鎴愪负鏈€鏃╃殑 active 娲诲姩銆?--    鎸?**name** 鑰屼笉鏄浐瀹?id 鍖归厤,瑕嗙洊涓夌鏉ユ簮:
--      a) 涓婁竴鏉?migration 鍦ㄧ┖搴撶幆澧冩彃鐨?created_at=NOW());
--      b) 鏈枃浠朵笂鏂瑰垰鎻掔殑(宸茬粡鏄?2020,琚?WHERE 杩囨护鎺?涓嶅仛鏃犺皳鍐欏叆);
--      c) 杩愯惀鍦?admin 鎵嬪缓鐨勫悓鍚嶆椿鍔?鈥斺€?杩欑鎯呭喌涓婃柟鐨?INSERT 浼氭寜 name 鍒ら噸璺宠繃,
--         鑻ヨ繖閲屼篃鍙寜鍥哄畾 id 鏇存柊,瀹冨氨浼氬仠鍦ㄨ嚜宸辩殑鍒涘缓鏃堕棿銆?*浠嶇劧涓嶈閫変腑**,
--         閭ｆ湰鏉?migration 瀵硅鐜灏辩瓑浜庢病鐢熸晥(瀹炴祴鍦烘櫙鈶?鍙戠幇鐨勭己鍙?銆?--    鍙姩 created_at / is_active,涓嶇濂栧姳銆侀鎺т笂闄愮瓑浠讳綍杩愯惀鍙傛暟銆?UPDATE "referral_programs"
SET "created_at" = TIMESTAMP '2020-01-01 00:00:00',
    "is_active"  = TRUE,
    "updated_at" = NOW()
WHERE "name" = '鍏ㄥ憳鎺ㄥ箍'
  AND "deleted_at" IS NULL
  AND ("created_at" <> TIMESTAMP '2020-01-01 00:00:00' OR "is_active" = FALSE);
