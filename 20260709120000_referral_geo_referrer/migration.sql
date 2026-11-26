-- 閭€璇疯鍙樿瀹㈢敾鍍?琚個璇蜂汉鍦扮悊浣嶇疆(country/city)+ 璁块棶鏉ユ簮(referrer)銆?-- 骞傜瓑鍔犲垪,鍏煎宸茬墿鍖栫殑鐜(瀵归綈 20260629000100_referral_attribution_utm 鍐欐硶)銆?ALTER TABLE "referral_redemptions"
  ADD COLUMN IF NOT EXISTS "country"  TEXT,
  ADD COLUMN IF NOT EXISTS "city"     TEXT,
  ADD COLUMN IF NOT EXISTS "referrer" TEXT;
