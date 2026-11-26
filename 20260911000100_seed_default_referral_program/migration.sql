-- 绉嶄竴涓粯璁ゆ帹浠嬫椿鍔ㄣ€屽叏鍛樻帹骞裤€?淇濊瘉姣忎釜鐜閮借嚦灏戞湁涓€涓?active program銆?--
-- 涓轰粈涔堥渶瑕?鐢ㄦ埛绔?GET /api/user/referral-code 鎵句笉鍒?active program 鏃舵姏 404
-- (銆屽綋鍓嶆病鏈夊彲鐢ㄧ殑閭€璇锋椿鍔ㄣ€?銆傝€屾椿鍔ㄦ鍓嶅彧鑳界敱杩愯惀鍦?admin 鍚庡彴閫愮幆澧冩墜寤?
-- 婕忓缓鐨勭幆澧冧笂,鐢ㄦ埛鎺у埗鍙扮殑銆屾帹浠嬭鍒掋€嶉〉闈㈠鎵€鏈変汉閮芥槸绌虹殑銆?--
-- 涓轰粈涔堢幇鍦ㄥ彲浠ュ啓杩?migration:referrals.service.ts createProgram 绗竴琛屽己鍒?-- `input.trackingOnly = true`,骞朵笖 `if (trackingOnly) return program;` 璺宠繃鍒涘缓
-- hidden GrantRule 鈬?**褰撳墠瀹炵幇涓嶅彂浠讳綍濂栧姳**,濂栧姳鎸変笟鍔″喅瀹氳蛋绾夸笅鍙戞斁銆?-- 鎵€浠ヨ繖鏉?seed 涓嶇瓑浜庢妸鍙戦挶瑙勫垯鍐欒繘浠ｇ爜,inviter/invitee reward 濉?0 鏈€璇氬疄銆?-- 鈽?涓€鏃﹀皢鏉ユ斁寮€绾夸笂鍙戝(鍒犳帀閭ｈ寮哄埗 trackingOnly),鏈椿鍔ㄤ細绔嬪埢鍙樻垚鍙戦挶閰嶇疆 鈥斺€?--   閭ｆ椂蹇呴』鍥炴潵澶嶆牳杩欓噷鐨?0/0 涓?reward_condition 鏄惁浠嶇劧鍚堥€傘€?--
-- 骞傜瓑鎬?浠呭綋銆屼笉瀛樺湪浠讳綍 active 涓旀湭鍒犻櫎鐨?program銆嶆椂鎵嶆彃鍏ャ€?-- 鍥犳鍦ㄨ繍钀ュ凡缁忔墜寤鸿繃娲诲姩鐨勭幆澧冧笂鏄交搴曠殑 no-op,涓嶄細閫犲嚭绗簩涓椿鍔?-- (鏈嶅姟绔笉浼?programId 鏃跺彇 created_at 鏈€鏃╃殑 active program,澶氭椿鍔ㄤ細浜х敓姝т箟)銆?-- 鍙嶈繃鏉?鑻ヨ繍钀ユ棩鍚?*鏈夋剰**鍋滅敤鍏ㄩ儴娲诲姩,鏈?migration 鏃╁凡鎵ц瀹屾瘯,涓嶄細鎶婂畠澶嶆椿銆?
-- 涓嶈 lock_timeout:鏈枃浠跺彧鏈変竴鏉?INSERT,鍙?ROW EXCLUSIVE,涓嶄笌 DDL 浜夊己閿?-- (scripts/check-migration-lock-timeout.mjs 涔熸槑纭妸 DML 鎺掗櫎鍦ㄧ鎺т箣澶?銆?-- 鑰?SET LOCAL 鍦ㄩ潪浜嬪姟鍧楅噷鎵ц浼氬彂 WARNING,骞虫坊鎺掗殰鍣煶銆?
INSERT INTO "referral_programs" (
  "id",
  "name",
  "inviter_reward",
  "invitee_reward",
  "reward_condition",
  "tracking_only",
  "is_active",
  "created_at",
  "updated_at"
)
SELECT
  'a1f5c7e2-0000-4000-8000-000000000001',  -- 鍥哄畾 id:渚夸簬璺ㄧ幆澧冨鐓т笌鎺掗殰
  '鍏ㄥ憳鎺ㄥ箍',
  0,                                        -- 绾夸笂涓嶅彂濂?瑙佷笂鏂硅鏄?
  0,
  'REGISTER'::"ReferralRewardCondition",
  TRUE,                                     -- 浠呰拷韪?涓?service 鐨勫己鍒跺€间繚鎸佷竴鑷?  TRUE,
  NOW(),
  NOW()
WHERE NOT EXISTS (
  SELECT 1 FROM "referral_programs"
  WHERE "is_active" = TRUE AND "deleted_at" IS NULL
);
