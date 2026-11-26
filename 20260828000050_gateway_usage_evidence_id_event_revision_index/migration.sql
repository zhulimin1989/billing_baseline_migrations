-- 渚?gateway_usage_provisional_exposures 鐨勪笁鍒楀鍚?FK 寮曠敤锛氬畠浣?-- "exposure 鐨?source evidence 蹇呴』涓庣埗浜嬩欢鍚屽睘涓€绗斻€佷笖蹇呴』鏄?rev1" 鎴愪负**鏁版嵁搴撶害鏉?*銆?--
-- One non-transactional statement. Do not add IF NOT EXISTS: a failed
-- concurrent build must remain observable and be explicitly recovered.
--
-- 鈿狅笍 蹇呴』 CONCURRENTLY 涓斿崟鐙垚涓€娆¤縼绉伙細鏅€?CREATE UNIQUE INDEX 浼氶樆濉?-- gateway_usage_evidences 鐨勫啓鍏ワ紝鑰岃琛ㄥ湪鏀朵欢鐑矾寰勪笂銆?-- 鈿狅笍 鐢?UNIQUE INDEX 鑰屼笉鏄?ADD CONSTRAINT UNIQUE锛歅risma 鐨?-- `migrate diff --to-schema-datamodel` 鐢熸垚鐨勬鏄?UNIQUE INDEX 褰㈠紡锛?-- 涓ょ鍐欐硶鍦?pg_constraint 閲岃〃鐜颁笉鍚岋紝constraint 褰㈠紡浼氳鍒?drift銆?-- PostgreSQL 鐨勫鍚?FK 寮曠敤 unique index 鍚屾牱鎴愮珛銆?CREATE UNIQUE INDEX CONCURRENTLY "uq_evidence_id_event_revision"
  ON "gateway_usage_evidences" ("id", "gateway_billing_event_id", "evidence_revision");
