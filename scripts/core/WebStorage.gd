class_name WebStorage
extends RefCounted

# Zero-server Web persistence & portability helpers.
# Uses OS.is_userfs_persistent() + JavaScriptBridge.get_interface("localStorage") (no eval)
# and JavaScriptBridge.download_buffer for .json export on HTML5.

const LOCAL_STORAGE_KEY: String = "little_rumour_save_v3"
const PRIVATE_MODE_WARNING: String = "Private mode or blocked storage: export a save code."


static func is_web() -> bool:
	return OS.has_feature("web")


static func is_persistent() -> bool:
	return OS.is_userfs_persistent()


static func get_persistence_warning() -> String:
	if is_web() and not is_persistent():
		return PRIVATE_MODE_WARNING
	return ""


static func write_local_storage(json_text: String) -> bool:
	if not is_web():
		return false
	var js: String = "(function(){try{if(!window.localStorage)return false;window.localStorage.setItem(%s,%s);return true;}catch(e){return false;}})()" % [
		JSON.stringify(LOCAL_STORAGE_KEY),
		JSON.stringify(json_text),
	]
	return bool(JavaScriptBridge.eval(js))


static func read_local_storage() -> String:
	if not is_web():
		return ""
	var js: String = "(function(){try{if(!window.localStorage)return '';var v=window.localStorage.getItem(%s);return v==null?'':String(v);}catch(e){return '';}})()" % [
		JSON.stringify(LOCAL_STORAGE_KEY),
	]
	var val: Variant = JavaScriptBridge.eval(js)
	if val == null:
		return ""
	return String(val)


static func download_json_web(json_text: String, filename: String = "little_rumour_save.json") -> bool:
	if not is_web():
		return false
	var buf: PackedByteArray = json_text.to_utf8_buffer()
	JavaScriptBridge.download_buffer(buf, filename, "application/json")
	return true
