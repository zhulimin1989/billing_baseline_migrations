-- F1b fix3 搂2.1锛氬崟涓€娲昏穬鑷惀绾︽潫锛堝悓璐﹀彿鍚屼骇鍝?platform_model_package 鑷冲涓€鏉?ACTIVE锛夈€?-- advisory lock 璐熻矗骞跺彂鍒囨崲璇箟锛宲artial unique index 浣滀负鏈€缁堟暟鎹厹搴曪紙鍙屼繚闄╋級銆?-- 鍒ゅ畾鑷惀浠?fulfillment_mode = 'platform_model_package' 涓哄噯锛堚墵 provider_resale锛屽悗鑰呭彲骞跺瓨澶氭。锛夈€?
-- 0) 鏀舵暃宸茶繃鏈熶絾 status 浠嶄负 ACTIVE 鐨勮嚜钀ヨ 鈫?EXPIRED锛堣繃鏈?cron 鍙兘婊炲悗锛夛紝
--    浣?partial unique 浠呰鐩栫湡姝ｅ湪鐢ㄧ殑 ACTIVE锛屼笌銆屾湭杩囨湡鎵嶇畻 current銆嶄笟鍔″彛寰勪竴鑷淬€?UPDATE coding_plan_entitlements
SET status = 'EXPIRED'
WHERE status = 'ACTIVE'
  AND fulfillment_mode = 'platform_model_package'
  AND expires_at IS NOT NULL
  AND expires_at <= NOW();

-- 1) 鍐嶆秷瑙ｆ綔鍦ㄥ巻鍙查噸澶嶏細鍚?(tenant_id, product_id) 澶氭潯 ACTIVE 鑷惀鏃讹紝
--    淇濈暀 started_at锛堟搴?created_at锛夋渶鏂颁竴鏉★紝鍏朵綑缃?CANCELLED锛屽惁鍒欏敮涓€绱㈠紩鍒涘缓浼氬け璐ャ€?WITH ranked AS (
  SELECT id,
         ROW_NUMBER() OVER (
           PARTITION BY tenant_id, product_id
           ORDER BY started_at DESC, created_at DESC
         ) AS rn
  FROM coding_plan_entitlements
  WHERE status = 'ACTIVE' AND fulfillment_mode = 'platform_model_package'
)
UPDATE coding_plan_entitlements e
SET status = 'CANCELLED', last_error = 'dedup:single-active-migration'
FROM ranked
WHERE e.id = ranked.id AND ranked.rn > 1;

-- 2) partial unique锛氳嚜钀ヨ嚦澶氫竴鏉?ACTIVE锛圥risma schema 鏃犳硶琛ㄨ揪 PG partial unique锛屾晠鐢?raw SQL锛夈€?CREATE UNIQUE INDEX "uniq_active_self_coding_plan"
  ON "coding_plan_entitlements" ("tenant_id", "product_id")
  WHERE "status" = 'ACTIVE' AND "fulfillment_mode" = 'platform_model_package';
