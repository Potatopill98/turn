extends Node

## 全局状态与自动存档系统（序章 + 第一幕及以上）：
## 管理手记人物/物证/回看、全部剧情 Flag、三层提示，以及 user://turn_save.cfg 断点续玩。

signal journal_changed
signal hint_changed(level: int)

const Data = preload("res://scripts/turn_data.gd")
const SAVE_PATH := "user://turn_save.cfg"

var flags: Dictionary = {}
var people: Array[String] = []
var items: Array[String] = []
var backlog: Array[Dictionary] = []
var current_act: String = "prologue"
var hint_index: int = 0
var idle_since: int = 0
var play_started: int = 0
var pending_restore: Dictionary = {}


func _ready() -> void:
	play_started = Time.get_ticks_msec()
	idle_since = play_started
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	flags.clear()
	people.clear()
	items.clear()
	backlog.clear()
	current_act = "prologue"
	hint_index = 0
	pending_restore.clear()
	idle_since = Time.get_ticks_msec()
	journal_changed.emit()
	hint_changed.emit(hint_index)


func set_flag(key: String, value: Variant = true) -> void:
	if key.is_empty():
		return
	flags[key] = value
	idle_since = Time.get_ticks_msec()


func get_flag(key: String, fallback: Variant = false) -> Variant:
	if flags.has(key):
		return flags[key]
	return fallback


func has_flag(key: String) -> bool:
	if not flags.has(key):
		return false
	var val: Variant = flags[key]
	if val is bool:
		return val
	if val is int:
		return val != 0
	if val is String:
		return not (val as String).is_empty()
	return val != null


func erase_flag(key: String) -> void:
	if flags.has(key):
		flags.erase(key)


func start_act(act: String) -> void:
	current_act = act
	hint_index = 0
	idle_since = Time.get_ticks_msec()
	unlock_act_people(act)
	hint_changed.emit(hint_index)
	journal_changed.emit()


func unlock_act_people(act: String) -> void:
	for entry in Data.person_entries():
		if not (entry is Dictionary):
			continue
		if str(entry.get("act", "")) == act:
			var person_id: String = str(entry.get("id", ""))
			if not person_id.is_empty():
				unlock_person(person_id, false)
	journal_changed.emit()


func unlock_person(id: String, announce: bool = true) -> void:
	if id.is_empty() or people.has(id) or not Data.person_exists(id):
		return
	people.append(id)
	if announce:
		journal_changed.emit()


func unlock_item(id: String) -> void:
	if id.is_empty() or items.has(id):
		return
	if not Data.item_exists(id):
		return
	items.append(id)
	journal_changed.emit()


func knows_item(id: String) -> bool:
	return items.has(id)


func push_backlog(speaker: String, line: String) -> void:
	if line.is_empty():
		return
	backlog.append({"speaker": speaker, "line": line})
	while backlog.size() > 140:
		backlog.remove_at(0)
	journal_changed.emit()


func request_hint() -> String:
	hint_index = mini(hint_index + 1, 3)
	idle_since = Time.get_ticks_msec()
	hint_changed.emit(hint_index)
	return current_hint()


func current_hint() -> String:
	if hint_index <= 0:
		return ""
	return Data.hint_text(current_act, hint_index)


func note_progress() -> void:
	idle_since = Time.get_ticks_msec()
	hint_index = 0
	hint_changed.emit(hint_index)


func to_dict() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"people": people.duplicate(),
		"items": items.duplicate(),
		"backlog": backlog.duplicate(true),
		"current_act": current_act,
	}


func snapshot() -> String:
	return JSON.stringify(to_dict())


func from_dict(data: Dictionary) -> void:
	flags = {}
	if data.has("flags") and data["flags"] is Dictionary:
		flags = (data["flags"] as Dictionary).duplicate(true)
	people = []
	if data.has("people") and data["people"] is Array:
		for value in data["people"]:
			people.append(str(value))
	items = []
	if data.has("items") and data["items"] is Array:
		for value in data["items"]:
			items.append(str(value))
	backlog = []
	if data.has("backlog") and data["backlog"] is Array:
		for value in data["backlog"]:
			if value is Dictionary:
				backlog.append((value as Dictionary).duplicate())
	current_act = str(data.get("current_act", "prologue"))
	hint_index = 0
	idle_since = Time.get_ticks_msec()
	journal_changed.emit()


func restore_snapshot(raw: String) -> bool:
	if raw.is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	from_dict(parsed as Dictionary)
	return true


func journal_counts() -> Dictionary:
	return {
		"people": people.size(),
		"items": items.size(),
		"backlog": backlog.size(),
	}


# ------------------------------------------------------------------ 断点自动存档 / 读档
func save_progress(scene_path: String, summary: String, scene_state: Dictionary) -> bool:
	if OS.get_environment("TURN_NO_AUTOSAVE") == "1":
		return false
	if scene_path.is_empty():
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "version", 2)
	cfg.set_value("progress", "scene_path", scene_path)
	cfg.set_value("progress", "summary", summary)
	cfg.set_value("progress", "scene_state", JSON.stringify(scene_state))
	cfg.set_value("progress", "turn_state", snapshot())
	return cfg.save(SAVE_PATH) == OK


func peek_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"exists": false, "valid": false}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return {"exists": true, "valid": false}
	var scene_path := str(cfg.get_value("progress", "scene_path", ""))
	var summary := str(cfg.get_value("progress", "summary", ""))
	var raw_turn := str(cfg.get_value("progress", "turn_state", ""))
	var raw_scene := str(cfg.get_value("progress", "scene_state", "{}"))
	if scene_path.is_empty() or raw_turn.is_empty() or not ResourceLoader.exists(scene_path):
		return {"exists": true, "valid": false}
	var jt := JSON.new()
	var js := JSON.new()
	if jt.parse(raw_turn) != OK or js.parse(raw_scene) != OK:
		return {"exists": true, "valid": false}
	if not (jt.data is Dictionary) or not (js.data is Dictionary):
		return {"exists": true, "valid": false}
	return {
		"exists": true,
		"valid": true,
		"scene_path": scene_path,
		"summary": summary,
		"turn_state": jt.data,
		"scene_state": js.data,
	}


func load_saved_progress(expected_scene: String = "") -> String:
	var info := peek_save()
	if not bool(info.get("valid", false)):
		return ""
	if not expected_scene.is_empty() and info["scene_path"] != expected_scene:
		return ""
	from_dict(info["turn_state"] as Dictionary)
	pending_restore = {
		"scene_path": str(info["scene_path"]),
		"scene_state": (info["scene_state"] as Dictionary).duplicate(true),
	}
	return str(info["scene_path"])


func consume_pending_restore(expected_scene: String) -> Dictionary:
	if pending_restore.is_empty():
		return {}
	if str(pending_restore.get("scene_path", "")) != expected_scene:
		return {}
	var data: Dictionary = (pending_restore.get("scene_state", {}) as Dictionary).duplicate(true)
	pending_restore.clear()
	return data


func clear_save() -> void:
	pending_restore.clear()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
