extends RefCounted

## 统一数据层：读取 res://data/dialogue.json 与 res://data/journal.json（零旧图纹理依赖）。

const DIALOGUE_PATH := "res://data/dialogue.json"
const JOURNAL_PATH := "res://data/journal.json"

static var _dialogue_cache: Dictionary = {}
static var _journal_cache: Dictionary = {}


static func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("缺少数据文件：" + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("打不开数据文件：" + path)
		return {}
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed as Dictionary
	push_warning("数据文件不是对象：" + path)
	return {}


static func reload_caches() -> void:
	_dialogue_cache.clear()
	_journal_cache.clear()


static func dialogue() -> Dictionary:
	if _dialogue_cache.is_empty():
		_dialogue_cache = load_json(DIALOGUE_PATH)
	return _dialogue_cache


static func journal() -> Dictionary:
	if _journal_cache.is_empty():
		_journal_cache = load_json(JOURNAL_PATH)
	return _journal_cache


static func act_title(act: String) -> Dictionary:
	var titles: Dictionary = dialogue().get("titles", {}) as Dictionary
	if titles.has(act) and titles[act] is Dictionary:
		return titles[act] as Dictionary
	return {"no": "", "name": act, "epigraph": ""}


static func hints_for(act: String) -> Array:
	var hints: Dictionary = dialogue().get("hints", {}) as Dictionary
	if hints.has(act) and hints[act] is Array:
		return hints[act] as Array
	return []


static func hint_text(act: String, level: int) -> String:
	var hints: Array = hints_for(act)
	if hints.is_empty():
		return ""
	var index: int = clampi(level - 1, 0, hints.size() - 1)
	return str(hints[index])


static func person_entries() -> Array:
	var people: Variant = journal().get("people", [])
	if people is Array:
		return people as Array
	return []


static func person(id: String) -> Dictionary:
	for entry in person_entries():
		if entry is Dictionary and str(entry.get("id", "")) == id:
			return entry as Dictionary
	return {}


static func item_entries() -> Array:
	var items: Variant = journal().get("items", [])
	if items is Array:
		return items as Array
	return []


static func item(id: String) -> Dictionary:
	for entry in item_entries():
		if entry is Dictionary and str(entry.get("id", "")) == id:
			return entry as Dictionary
	return {}


static func item_exists(id: String) -> bool:
	return not item(id).is_empty()


static func person_exists(id: String) -> bool:
	return not person(id).is_empty()
