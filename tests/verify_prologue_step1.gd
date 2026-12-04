extends Node

const Data = preload("res://scripts/turn_data.gd")

const NEW_WAVS := [
	"pen_sign.wav",
	"applause.wav",
	"phone_ping.wav",
	"zipper.wav",
	"door_close.wav",
	"children_laugh.wav",
	"radio_static.wav",
	"freezer.wav",
	"watch_chime.wav",
]

const EXISTING_WAVS := [
	"hinge.wav",
	"latch.wav",
	"mud.wav",
	"page.wav",
	"stone.wav",
	"tick.wav",
	"wood.wav",
]

const PROLOGUE_ITEMS := [
	"e_sign",
	"e_footprints",
	"e_clock",
	"e_diary",
	"e_watch",
	"e_soda",
	"e_old_photo_1998",
	"e_grandma_note",
]

var _checks: int = 0
var _failures: PackedStringArray = []

func _ready() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  ok  " + msg)
	else:
		_failures.append(msg)
		print("  FAIL " + msg)

func _run() -> void:
	print("== verify prologue step 1 ==")
	_test_audio_assets()
	_test_journal_data()
	await _test_prologue_journal_rendering()
	await _test_non_prologue_compat()
	for _i in 30:
		OS.delay_msec(16)
		await get_tree().process_frame
	print("== %d checks, %d failures ==" % [_checks, _failures.size()])
	for f in _failures:
		print("FAILED: " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)

func _test_audio_assets() -> void:
	print("[audio]")
	var page_ref: AudioStreamWAV = ResourceLoader.load("res://audio/prologue/page.wav") as AudioStreamWAV
	var expected_format: int = page_ref.format if page_ref != null else AudioStreamWAV.FORMAT_QOA
	for wav_name in NEW_WAVS:
		var path: String = "res://audio/prologue/" + wav_name
		var res: Resource = ResourceLoader.load(path)
		var stream: AudioStreamWAV = res as AudioStreamWAV
		_check(stream != null, "新音频加载成功: " + wav_name)
		if stream != null:
			_check(stream.format == expected_format and not stream.stereo and stream.mix_rate == 22050,
				"%s Godot导入格式匹配(%d) mono 22050Hz (rate=%d)" % [wav_name, stream.format, stream.mix_rate])
			_check(stream.data.size() > 0 and stream.get_length() >= 0.30,
				"%s 时长 %.2fs 有效" % [wav_name, stream.get_length()])
	for wav_name in EXISTING_WAVS:
		var path: String = "res://audio/prologue/" + wav_name
		var stream: AudioStreamWAV = ResourceLoader.load(path) as AudioStreamWAV
		_check(stream != null and stream.data.size() > 0, "保留旧音频可加载: " + wav_name)

func _test_journal_data() -> void:
	print("[journal_data]")
	_check(Data.person_entries().size() == 8, "人物条目保持 8 张")
	_check(Data.item_entries().size() == 30, "物证条目为序章8+第一幕10+第二幕6+第三幕及尾声6 == 30 (当前 %d)" % Data.item_entries().size())
	var legacy_png_refs := 0
	for p in Data.person_entries():
		if str((p as Dictionary).get("portrait", "")).contains("res://art"):
			legacy_png_refs += 1
	for it in Data.item_entries():
		if str((it as Dictionary).get("thumb", "")).contains("res://art"):
			legacy_png_refs += 1
	_check(legacy_png_refs == 0, "journal.json 零 res://art 旧图路径")
	for item_id in PROLOGUE_ITEMS:
		_check(Data.item_exists(item_id), "序章物证存在: " + item_id)
		var entry: Dictionary = Data.item(item_id)
		_check(str(entry.get("act", "")) == "prologue", item_id + " act == prologue")
		_check(str(entry.get("thumb", "")) == "", item_id + " thumb 为空串（不使用旧PNG）")
		_check(str(entry.get("text", "")).strip_edges() != "", item_id + " 有中文描述")
	var diary_text: String = str(Data.item("e_diary").get("text", ""))
	_check(diary_text.contains("我要离开这里") and diary_text.contains("也走不远"), "旧日记本文案匹配序章.docx")
	var photo_text: String = str(Data.item("e_old_photo_1998").get("text", ""))
	_check(photo_text.contains("1998年夏") and photo_text.contains("秋千"), "泛黄合影文案匹配背景文献集")
	var grandma_text: String = str(Data.item("e_grandma_note").get("text", ""))
	_check(grandma_text.contains("老周") and grandma_text.contains("吴叔"), "针线篮便签文案匹配背景文献集")

func _test_prologue_journal_rendering() -> void:
	print("[journal_ui_prologue]")
	TurnState.reset()
	_check(TurnState.current_act == "prologue", "reset 后 current_act == prologue")
	TurnState.unlock_person("p_shouye")
	TurnState.unlock_person("p_zhou")
	TurnState.unlock_person("p_wu")
	for item_id in PROLOGUE_ITEMS:
		TurnState.unlock_item(item_id)
		_check(TurnState.knows_item(item_id), "解锁序章物证: " + item_id)

	var journal: CanvasLayer = get_tree().root.get_node("JournalUI") as CanvasLayer
	_check(journal != null, "JournalUI autoload 存在")
	journal.open()
	await get_tree().process_frame
	await get_tree().process_frame

	var tex_rects: Array = journal.find_children("*", "TextureRect", true, false)
	_check(tex_rects.is_empty(), "序章手记中 TextureRect 数量 == 0 (实际 %d)" % tex_rects.size())

	# 确认 journal.json 中引用的任何 res://art/ PNG 在序章模式都没有被缓存加载
	var art_cached: int = 0
	for p in Data.person_entries():
		var path: String = str((p as Dictionary).get("portrait", ""))
		if path.begins_with("res://art/") and ResourceLoader.has_cached(path):
			art_cached += 1
	for it in Data.item_entries():
		var path: String = str((it as Dictionary).get("thumb", ""))
		if path.begins_with("res://art/") and ResourceLoader.has_cached(path):
			art_cached += 1
	_check(art_cached == 0, "序章渲染期间缓存的 res://art/ PNG 数量 == 0 (实际 %d)" % art_cached)

	# 校验左页人物程序化卡片与 [人物] 标签
	var people_box: Control = journal.get("_people_box") as Control
	var person_arts: Array = []
	for card in people_box.get_children():
		for ch in card.get_children():
			if ch.has_method("setup") and str(ch.get("kind")) == "person":
				person_arts.append(ch)
	_check(person_arts.size() == 8, "左页生成 8 张程序化人物肖像卡片 (实际 %d)" % person_arts.size())
	var person_badges_ok: bool = true
	for pa in person_arts:
		if str(pa.get("badge_text")) != "[人物]" or str(pa.get("short_title")).is_empty():
			person_badges_ok = false
	_check(person_badges_ok, "全部人物卡片含 [人物] 角标与中文短标题")

	# 校验右页第 1 页 8 个序章物证程序化卡片与 [物证] 标签
	var items_box: Control = journal.get("_items_box") as Control
	var found_item_arts: Dictionary = {}
	for card in items_box.get_children():
		for ch in card.get_children():
			if ch.has_method("setup") and str(ch.get("kind")) == "item":
				var eid: String = str(ch.get("entry_id"))
				found_item_arts[eid] = ch
	for item_id in PROLOGUE_ITEMS:
		var art: Variant = found_item_arts.get(item_id, null)
		_check(art != null, "第1页渲染序章物证程序化卡片: " + item_id)
		if art != null:
			_check(bool(art.get("known")) and str(art.get("badge_text")) == "[物证]" and str(art.get("short_title")) != "",
				"%s 卡片带 [物证] 角标与中文标题 (%s)" % [item_id, str(art.get("short_title"))])

	# 校验点选每件序章物证后详情栏刷新
	for item_id in PROLOGUE_ITEMS:
		journal._select_item(item_id)
		var detail_box: Control = journal.get("_detail_box") as Control
		var title_lbl: Label = detail_box.get_child(0) as Label
		var body_lbl: Label = detail_box.get_child(1) as Label
		_check(title_lbl != null and title_lbl.text.contains(str(Data.item(item_id).get("name", ""))),
			"选中 %s 后详情标题正确" % item_id)
		_check(body_lbl != null and body_lbl.text == str(Data.item(item_id).get("text", "")),
			"选中 %s 后详情正文正确" % item_id)

	journal.close()
	await get_tree().process_frame

func _test_non_prologue_compat() -> void:
	print("[act1_procedural_journal]")
	TurnState.reset()
	TurnState.start_act("A1")
	TurnState.unlock_item("e_savings")
	var journal: CanvasLayer = get_tree().root.get_node("JournalUI") as CanvasLayer
	journal.open()
	await get_tree().process_frame
	var tex_rects: Array = journal.find_children("*", "TextureRect", true, false)
	_check(tex_rects.is_empty(), "第一幕手记同样 100%% 程序化绘制 (TextureRect=%d)" % tex_rects.size())
	journal.close()
	await get_tree().process_frame
