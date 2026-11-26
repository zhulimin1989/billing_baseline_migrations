-- 淇細鎶曞奖 intent 鐨勬椂闂存埑琚啓鎴愭湰鍦版椂闂达紝瀵艰嚧姣忔潯闄愬埗鎶曞奖寤惰繜涓€涓椂鍖哄亸绉婚噺
--
-- billing_restriction_projection_intents 鐨?next_run_at / created_at / updated_at 閮芥槸
-- `timestamp without time zone`锛屽叏搴撳叾浣欏啓鍏ユ柟锛堝簲鐢ㄤ晶锛夊瓨鐨勬槸 UTC銆?-- 浣嗘湰瑙﹀彂鍣ㄧ敤鐨勬槸 `clock_timestamp()`锛坱imestamptz锛夛紝闅愬紡杞崲鎸?*浼氳瘽鏃跺尯**鍙栧涓婃椂闂达細
-- 鐢熶骇浼氳瘽鏄?Asia/Shanghai 鈬?瀛樿繘鍘绘瘮 UTC 蹇?8 灏忔椂銆?--
-- 鍚庢灉锛歸orker 鐨勫彲棰嗘潯浠舵槸 next_run_at <= now()锛圲TC锛夛紝浜庢槸瑙﹀彂鍣ㄥ叆闃熺殑 intent
-- 鍦?8 灏忔椂鍐呮牴鏈涓嶅埌銆?026-09-20 鍥藉唴 prod 瀹炴祴 17,672 鏉?PENDING 閲屽彧鏈?1 鏉℃槸
-- 褰撲笅鍙鐨勶紝鍏朵綑 17,671 鏉￠兘鏄湭鏉ユ椂闂?鈥斺€?鐪嬩笂鍘诲儚"娑堣垂鑰呮病璺?锛屽叾瀹?worker 涓€鐩村湪璺?-- 锛圫UCCEEDED 1,412,998 鏉°€佹渶鏂颁竴鏉″氨鍦ㄥ綋绉掞級锛屽彧鏄瘡鏉℃姇褰遍兘琚嚜宸辩殑鏃堕棿鎴虫帹杩熶簡 8 灏忔椂銆?--
-- 灏佺涔嬫墍浠ヤ粛鑳界珛鍒荤敓鏁堬紝鏄洜涓哄缓琛屾椂搴旂敤鍙︽湁涓€鏉″悓姝ヨ矾寰勶紙syncEventRestriction锛夌洿鎺?-- publisher/Redis锛?*瑙ｅ皝娌℃湁杩欐潯鍚屾璺緞**锛屽彧鑳介潬鏈?outbox 鈬?瑙ｅ皝琚暣鏁存帹杩熶竴涓椂鍖恒€?--
-- 鍙敼鍑芥暟浣撶殑鏃堕棿鍙栧€硷紝鍏ラ槦鏉′欢銆佸垪銆丱N CONFLICT 鍏ㄩ儴淇濇寔鍘熸牱銆?-- 瀛橀噺鐨勫亸绉昏涓嶅湪鏈縼绉婚噷鍥炲～锛氫竴娆℃€ф斁琛岀害 1.7 涓囨潯浼氶€犳垚 publisher 鎵囧嚭绐佸彂锛?-- 闇€瑕佸垎鎵?+ 鍗曠嫭瀹℃壒锛堣 ops 鑴氭湰锛夛紝鏈縼绉诲彧淇濊瘉**鏂板叆闃?*鐨勬槸 UTC銆?
CREATE OR REPLACE FUNCTION enqueue_billing_restriction_projection_intent()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW."status" IS NOT DISTINCT FROM OLD."status" THEN
    RETURN NEW;
  END IF;

  INSERT INTO "billing_restriction_projection_intents" (
    "id",
    "billing_access_restriction_id",
    "gateway_billing_event_id",
    "api_key_id",
    "billing_account_id",
    "restriction_status",
    "status",
    "attempts",
    "next_run_at",
    "created_at",
    "updated_at"
  ) VALUES (
    gen_random_uuid()::TEXT,
    NEW."id",
    NEW."gateway_billing_event_id",
    NEW."api_key_id",
    NEW."billing_account_id",
    NEW."status",
    'PENDING',
    0,
    (clock_timestamp() AT TIME ZONE 'UTC'),
    (clock_timestamp() AT TIME ZONE 'UTC'),
    (clock_timestamp() AT TIME ZONE 'UTC')
  )
  ON CONFLICT ("billing_access_restriction_id", "restriction_status") DO NOTHING;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
