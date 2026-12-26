class_name SaveCodec
extends RefCounted

# Canonical sorted-key JSON serialization, SHA-256 checksums, v3 envelope encoding,
# and bounded deflate+base64 LR1 save codes.

const SAVE_CODE_PREFIX: String = "LR1"
const MAX_DECOMPRESS_BYTES: int = 262144 # 256 KB safety cap
const SCHEMA_VERSION: int = 3


static func canonical_json(value: Variant) -> String:
	return _stringify_canonical(value)


static func _stringify_canonical(value: Variant) -> String:
	match typeof(value):
		TYPE_DICTIONARY:
			var dict: Dictionary = value as Dictionary
			var keys: Array = dict.keys()
			keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
			var parts: PackedStringArray = PackedStringArray()
			for k: Variant in keys:
				var ks: String = JSON.stringify(String(k))
				var vs: String = _stringify_canonical(dict[k])
				parts.append("%s:%s" % [ks, vs])
			return "{%s}" % ",".join(parts)
		TYPE_ARRAY:
			var arr: Array = value as Array
			var parts_a: PackedStringArray = PackedStringArray()
			for item: Variant in arr:
				parts_a.append(_stringify_canonical(item))
			return "[%s]" % ",".join(parts_a)
		TYPE_PACKED_STRING_ARRAY:
			var psa: PackedStringArray = value as PackedStringArray
			var parts_p: PackedStringArray = PackedStringArray()
			for s: String in psa:
				parts_p.append(JSON.stringify(s))
			return "[%s]" % ",".join(parts_p)
		TYPE_FLOAT:
			var fv: float = float(value)
			if is_finite(fv) and fv == floor(fv) and absf(fv) < 1e15:
				return str(int(fv))
			return JSON.stringify(fv)
		_:
			return JSON.stringify(value)


static func sha256_hex(text: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode().to_lower()


static func compute_payload_checksum(payload: Dictionary) -> String:
	return sha256_hex(canonical_json(payload))


static func encode_envelope(payload: Dictionary, schema_version: int = SCHEMA_VERSION) -> Dictionary:
	var checksum: String = compute_payload_checksum(payload)
	return {
		"schema_version": schema_version,
		"checksum": checksum,
		"payload": payload,
	}


static func encode_envelope_json(payload: Dictionary, schema_version: int = SCHEMA_VERSION) -> String:
	return canonical_json(encode_envelope(payload, schema_version))


static func verify_envelope(raw: Dictionary) -> Dictionary:
	if raw.has("schema_version") and raw.has("payload"):
		var sv: int = int(raw.get("schema_version", 0))
		if sv > SCHEMA_VERSION:
			return {"ok": false, "status": "future_schema", "schema_version": sv, "error": "Unknown future schema version %d" % sv}
		var payload_var: Variant = raw.get("payload", null)
		if typeof(payload_var) != TYPE_DICTIONARY:
			return {"ok": false, "status": "corrupt", "schema_version": sv, "error": "Envelope payload is not a Dictionary"}
		var payload: Dictionary = payload_var as Dictionary
		var expected_sum: String = compute_payload_checksum(payload)
		var actual_sum: String = String(raw.get("checksum", "")).to_lower()
		if actual_sum != expected_sum:
			return {"ok": false, "status": "bad_checksum", "schema_version": sv, "error": "Checksum mismatch"}
		return {"ok": true, "status": "ok", "schema_version": sv, "payload": payload}
	# Legacy v1/v2 flat object without envelope
	return {"ok": true, "status": "legacy", "schema_version": int(raw.get("version", raw.get("schema_version", 1))), "payload": raw}


static func encode_save_code(payload: Dictionary, schema_version: int = SCHEMA_VERSION) -> String:
	var canon: String = encode_envelope_json(payload, schema_version)
	var raw_bytes: PackedByteArray = canon.to_utf8_buffer()
	var compressed: PackedByteArray = raw_bytes.compress(FileAccess.COMPRESSION_DEFLATE)
	var b64: String = Marshalls.raw_to_base64(compressed)
	var short_hash: String = sha256_hex(canon).substr(0, 8)
	return "%s.%s.%s" % [SAVE_CODE_PREFIX, b64, short_hash]


static func decode_save_code(code: String) -> Dictionary:
	var trimmed: String = code.strip_edges()
	var parts: PackedStringArray = trimmed.split(".", false)
	if parts.size() != 3 or parts[0] != SAVE_CODE_PREFIX:
		return {"ok": false, "error": "Invalid save code prefix or format"}
	var b64: String = parts[1]
	var tag: String = parts[2].to_lower()
	if tag.length() != 8:
		return {"ok": false, "error": "Invalid save code checksum tag"}
	var compressed: PackedByteArray = Marshalls.base64_to_raw(b64)
	if compressed.is_empty():
		return {"ok": false, "error": "Invalid base64 payload"}
	var decompressed: PackedByteArray = compressed.decompress_dynamic(MAX_DECOMPRESS_BYTES, FileAccess.COMPRESSION_DEFLATE)
	if decompressed.is_empty() or decompressed.size() > MAX_DECOMPRESS_BYTES:
		return {"ok": false, "error": "Oversized or corrupt compressed payload (max 256 KB)"}
	var json_str: String = decompressed.get_string_from_utf8()
	if json_str.is_empty():
		return {"ok": false, "error": "Invalid UTF-8 in save code"}
	if sha256_hex(json_str).substr(0, 8) != tag:
		return {"ok": false, "error": "Save code checksum verification failed"}
	var json := JSON.new()
	if json.parse(json_str) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Invalid JSON in save code"}
	var mig: Dictionary = SaveMigrations.migrate(json.data as Dictionary)
	if not bool(mig.get("ok", false)):
		return {"ok": false, "error": String(mig.get("error", "Migration failed"))}
	return {"ok": true, "envelope": mig["envelope"], "legacy_data": mig["legacy_data"]}
