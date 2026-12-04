extends CanvasLayer

## 全局手记（I / Tab 随时打开，世界暂停并压暗）。
## 100% 程序化人物与物证卡片矢量绘制，支持按幕筛选、三层提示、回看，
## 以及在第一幕至第三幕直接从手记打开对应物证查看器 / 重读 / 缺失碎片定位。

signal inspect_requested(item_id: String)

const SKIN = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Data = preload("res://scripts/turn_data.gd")

const PANEL_LAYER := 120
const ITEMS_PER_PAGE := 12

const INSPECTABLE_A1_ITEMS := [
	"e_scorebook", "e_form", "e_savings", "e_notice", "e_photo", "e_ticket", "e_shell", "e_letter1",
]
const INSPECTABLE_A2_ITEMS := [
	"e_logbook", "e_circuit_books", "e_hairpin", "e_warning_sign",
]
const INSPECTABLE_A3_ITEMS := [
	"e_recorder", "e_tape_atang", "e_tang_checklist", "e_grandson_photo",
]

var _root: Control
var _sheet: Control
var _decor: Control
var _people_box: Control
var _items_box: Control
var _detail_box: Control
var _tab_box: Control
var _title_left: Label
var _title_right: Label
var _act_label: Label
var _page_label: Label
var _prev_button: Button = null
var _next_button: Button = null
var _selection: Dictionary = {"kind": "goal", "id": ""}
var _item_page: int = 0
var _item_filter: String = "all" # "all" / "prologue" / "A1" / "A2" / "A3" / "ending"
var _tab: String = "goal"
var _was_paused: bool = false
var _sound: AudioStreamPlayer
var _focus_index: int = 0


func _ready() -> void:
	layer = PANEL_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sound = AudioStreamPlayer.new()
	_sound.stream = preload("res://audio/prologue/page.wav")
	_sound.volume_db = -16.0
	add_child(_sound)
	_build()
	visible = false
	if TurnState.journal_changed.is_connected(_refresh):
		TurnState.journal_changed.disconnect(_refresh)
	TurnState.journal_changed.connect(_refresh)
	TurnState.hint_changed.connect(_on_hint_changed)


func _build() -> void:
	_root = Control.new()
	_root.size = Vector2(960, 600)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.06, 0.82)
	dim.size = Vector2(960, 600)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	_sheet = Control.new()
	_sheet.size = Vector2(960, 600)
	_sheet.pivot_offset = Vector2(480, 300)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sheet)

	var shadow := ColorRect.new()
	shadow.color = Color(0.02, 0.02, 0.02, 0.44)
	shadow.position = Vector2(26, 18)
	shadow.size = Vector2(914, 570)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(shadow)

	SKIN.paper_board(_sheet, Rect2(20, 12, 920, 576))

	var spine := ColorRect.new()
	spine.color = Color(0.30, 0.24, 0.17, 0.28)
	spine.position = Vector2(470, 56)
	spine.size = Vector2(2, 396)
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(spine)

	var detail_bg := ColorRect.new()
	detail_bg.color = SKIN.INK
	detail_bg.position = Vector2(40, 464)
	detail_bg.size = Vector2(648, 108)
	detail_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(detail_bg)

	_decor = JournalSpreadDecor.new()
	_decor.size = Vector2(960, 600)
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_decor)

	_title_left = SKIN.make_label("人物", 20, SKIN.INK)
	_title_left.position = Vector2(44, 32)
	_sheet.add_child(_title_left)

	_title_right = SKIN.make_label("旧物", 20, SKIN.INK)
	_title_right.position = Vector2(492, 32)
	_sheet.add_child(_title_right)

	_act_label = SKIN.make_label("", 13, Color(0.36, 0.30, 0.22, 0.9))
	_act_label.position = Vector2(618, 36)
	_act_label.size.x = 236
	_act_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sheet.add_child(_act_label)

	SKIN.divider(_sheet, Vector2(44, 58), 388, false)
	SKIN.divider(_sheet, Vector2(492, 58), 424, false)

	_people_box = Control.new()
	_people_box.size = Vector2(960, 600)
	_people_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_people_box)

	_items_box = Control.new()
	_items_box.size = Vector2(960, 600)
	_items_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_items_box)

	_page_label = SKIN.make_label("1 / 2", 12, SKIN.INK_SOFT)
	_page_label.position = Vector2(896, 66)
	_page_label.size.x = 40
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sheet.add_child(_page_label)

	_prev_button = SKIN.make_button("上一页", 12, 66.0, 24.0)
	_prev_button.position = Vector2(758, 64)
	_prev_button.pressed.connect(_change_page.bind(-1))
	_sheet.add_child(_prev_button)

	_next_button = SKIN.make_button("下一页", 12, 66.0, 24.0)
	_next_button.position = Vector2(828, 64)
	_next_button.pressed.connect(_change_page.bind(1))
	_sheet.add_child(_next_button)

	_detail_box = Control.new()
	_detail_box.size = Vector2(960, 600)
	_detail_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_detail_box)

	_tab_box = Control.new()
	_tab_box.size = Vector2(960, 600)
	_tab_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_tab_box)

	var hint: Label = SKIN.make_label("I / Esc 收起    ·    方向键 / Tab 选择    ·    Enter 确认    ·    点击卡片翻看详情", 11, Color(0.33, 0.28, 0.21, 0.85))
	hint.position = Vector2(44, 574)
	_sheet.add_child(hint)

	var close_btn: Button = SKIN.make_button("收起 Esc", 11, 68.0, 22.0)
	close_btn.position = Vector2(864, 14)
	close_btn.pressed.connect(close)
	_sheet.add_child(close_btn)


func _focusables() -> Array:
	var out: Array = []
	for child in _root.find_children("*", "Button", true, false):
		if (child as Control).visible:
			out.append(child)
	return out


func _focus_cycle(step: int) -> void:
	var buttons: Array = _focusables()
	if buttons.is_empty():
		return
	_focus_index = wrapi(_focus_index + step, 0, buttons.size())
	(buttons[_focus_index] as Button).grab_focus()


func _activate_focused() -> void:
	var buttons: Array = _focusables()
	if buttons.is_empty():
		return
	(buttons[_focus_index] as Button).emit_signal("pressed")


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key_event: InputEventKey = event as InputEventKey
	var code: int = key_event.physical_keycode if key_event.physical_keycode else key_event.keycode
	if not visible:
		if code == KEY_I:
			open()
			get_viewport().set_input_as_handled()
		return
	match code:
		KEY_I, KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
		KEY_TAB, KEY_RIGHT, KEY_DOWN:
			_focus_cycle(1)
			get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_UP:
			_focus_cycle(-1)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			_activate_focused()
			get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	_was_paused = get_tree().paused
	get_tree().paused = true
	visible = true
	_selection = {"kind": "goal", "id": ""}
	_tab = "goal"
	_item_filter = TurnState.current_act if TurnState.current_act in ["A1", "A2", "A3", "ending"] else "all"
	_item_page = 0
	_refresh()
	UiChrome.animate_modal_open(_sheet, 0.16)
	if _sound.stream != null:
		_sound.play()


func close() -> void:
	if not visible:
		return
	visible = false
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.scale = Vector2.ONE
		_sheet.modulate = Color.WHITE
	get_tree().paused = _was_paused
	if _sound.stream != null:
		_sound.play()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _on_hint_changed(_level: int) -> void:
	if visible and _tab == "hint":
		_refresh()


func _filtered_items() -> Array:
	var all_items: Array = Data.item_entries()
	if _item_filter == "all":
		return all_items
	var out: Array = []
	for entry in all_items:
		if entry is Dictionary and str((entry as Dictionary).get("act", "")) == _item_filter:
			out.append(entry)
	return out


func _change_page(delta: int) -> void:
	var max_page: int = maxi(1, int(ceil(float(_filtered_items().size()) / float(ITEMS_PER_PAGE))))
	_item_page = clampi(_item_page + delta, 0, max_page - 1)
	_refresh()


func _clear_box(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _refresh() -> void:
	if _root == null:
		return
	_clear_box(_people_box)
	_clear_box(_items_box)
	_clear_box(_detail_box)
	_clear_box(_tab_box)
	_title_left.text = "人物  %d / %d" % [TurnState.people.size(), Data.person_entries().size()]
	_title_right.text = "旧物  %d / %d" % [TurnState.items.size(), Data.item_entries().size()]
	var title_info: Dictionary = Data.act_title(TurnState.current_act)
	_act_label.text = str(title_info.get("no", "")) + "  ·  " + str(title_info.get("name", ""))
	var max_page: int = maxi(1, int(ceil(float(_filtered_items().size()) / float(ITEMS_PER_PAGE))))
	_item_page = clampi(_item_page, 0, max_page - 1)
	_build_people()
	_build_filter_toggles()
	_build_items()
	_build_tabs()
	_build_detail()
	_page_label.text = "%d / %d" % [_item_page + 1, max_page]
	var multi_page: bool = max_page > 1
	_prev_button.disabled = not multi_page or _item_page <= 0
	_next_button.disabled = not multi_page or _item_page >= max_page - 1


func _person_short_title(id: String, fallback: String) -> String:
	match id:
		"p_shouye":
			return "陈叔·老陈" if TurnState.current_act == "prologue" else "陈守业"
		"p_xiaoman":
			return "陈小满"
		"p_zhou":
			return "老周" if TurnState.current_act == "prologue" else "周德海"
		"p_wu":
			return "吴叔" if TurnState.current_act == "prologue" else "吴长庚"
		"p_tang":
			return "唐棠"
		"p_zhang":
			return "张成"
		"p_mama":
			return "妈妈"
		"p_nannan":
			return "囡囡"
	return fallback.left(4)


func _item_short_title(id: String, fallback: String) -> String:
	match id:
		"e_sign": return "镇口红牌"
		"e_footprints": return "三步脚印"
		"e_clock": return "四点墙钟"
		"e_diary": return "旧日记本"
		"e_watch": return "慢走旧表"
		"e_soda": return "冰柜汽水"
		"e_old_photo_1998": return "泛黄合影"
		"e_grandma_note": return "针线便签"
		"e_score": return "三页琴谱"
		"e_scorebook": return "出城记谱"
		"e_form": return "参赛报名"
		"e_photo": return "训练旧照"
		"e_notice": return "复试通知"
		"e_savings": return "活期存折"
		"e_note": return "换弦纸条"
		"e_shell": return "旧琴第三"
		"e_letter1": return "给小满信"
		"e_ticket": return "旧票存根"
		"e_logbook": return "维修记录"
		"e_circuit_books": return "旧电路书"
		"e_child_shoes": return "旧童鞋"
		"e_mirror_shards": return "镜面碎片"
		"e_hairpin": return "旧发夹"
		"e_warning_sign": return "锈蚀警牌"
		"e_recorder": return "旧录音机"
		"e_tape_atang": return "阿棠磁带"
		"e_tang_checklist": return "搬家清单"
		"e_grandson_photo": return "手机相册"
		"e_mama_eggs": return "煮鸡蛋"
		"e_pineapple_can": return "凤梨罐头"
	return fallback.left(4)


func _build_people() -> void:
	var index: int = 0
	for entry in Data.person_entries():
		if not (entry is Dictionary):
			continue
		var person: Dictionary = entry as Dictionary
		var id: String = str(person.get("id", ""))
		var known: bool = TurnState.people.has(id)
		var column: int = index % 2
		var row: int = index / 2
		var card := Button.new()
		card.position = Vector2(44 + column * 206, 70 + row * 94)
		card.size = Vector2(200, 88)
		card.custom_minimum_size = Vector2(200, 88)
		card.pivot_offset = card.size * 0.5
		card.add_theme_stylebox_override("normal", SKIN.style(Color(0.92, 0.87, 0.77, 0.55), Color(0.55, 0.45, 0.30, 0.35), 1, 4))
		card.add_theme_stylebox_override("hover", SKIN.style(Color(0.96, 0.91, 0.81, 0.85), SKIN.GOLD_DIM, 1, 4))
		card.add_theme_stylebox_override("pressed", SKIN.style(SKIN.GOLD, SKIN.GOLD, 1, 4))
		card.add_theme_stylebox_override("focus", SKIN.style(Color(0.96, 0.91, 0.81, 0.85), SKIN.GOLD, 2, 4))
		if str(_selection.get("kind", "")) == "person" and str(_selection.get("id", "")) == id:
			card.add_theme_stylebox_override("normal", SKIN.style(SKIN.GOLD, SKIN.INK, 2, 4))
		SKIN.attach_button_motion(card)
		_people_box.add_child(card)

		var art := ProceduralCardArt.new()
		art.setup("person", id, "[人物]", _person_short_title(id, str(person.get("name", "？"))), known)
		art.position = Vector2(8, 8)
		art.size = Vector2(72, 72)
		card.add_child(art)

		var name_label: Label = SKIN.make_label(str(person.get("name", "？")), 15, SKIN.INK)
		name_label.position = Vector2(88, 8)
		name_label.size.x = 104
		card.add_child(name_label)
		var tag_label: Label = SKIN.make_label(str(person.get("tag", "")), 10, Color(0.35, 0.30, 0.24, 0.9), 104.0)
		tag_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		tag_label.position = Vector2(88, 30)
		card.add_child(tag_label)
		tag_label.size = Vector2(104.0, 30.0)
		if not known:
			var lock: Label = SKIN.make_label("未结识", 11, Color(0.45, 0.40, 0.33, 0.85))
			lock.position = Vector2(88, 62)
			card.add_child(lock)
			card.modulate = Color(1, 1, 1, 0.55)
		card.pressed.connect(_select_person.bind(id))
		index += 1


func _build_filter_toggles() -> void:
	var filters: Array = [
		["all", "全部", 38.0],
		["prologue", "序章", 38.0],
		["A1", "一幕", 42.0],
		["A2", "二幕", 42.0],
		["A3", "三幕", 42.0],
		["ending", "尾声", 38.0],
	]
	var x_cursor: float = 492.0
	for fi in filters.size():
		var f: Array = filters[fi] as Array
		var filter_id: String = str(f[0])
		var filter_label: String = str(f[1])
		var btn_w: float = float(f[2])
		var btn: Button = SKIN.make_button(filter_label, 11, btn_w, 24.0)
		btn.position = Vector2(x_cursor, 64.0)
		x_cursor += btn_w + 3.0
		if _item_filter == filter_id:
			btn.add_theme_stylebox_override("normal", SKIN.style(SKIN.GOLD, SKIN.INK, 2, 4))
			btn.add_theme_color_override("font_color", SKIN.INK)
		btn.pressed.connect(func() -> void:
			_item_filter = filter_id
			_item_page = 0
			_refresh()
		)
		_items_box.add_child(btn)


func _build_items() -> void:
	var list: Array = _filtered_items()
	var start: int = _item_page * ITEMS_PER_PAGE
	var end: int = mini(start + ITEMS_PER_PAGE, list.size())
	for slot in range(start, end):
		var entry: Dictionary = list[slot] as Dictionary
		var id: String = str(entry.get("id", ""))
		var known: bool = TurnState.items.has(id)
		var local: int = slot - start
		var column: int = local % 4
		var row: int = local / 4
		var card := Button.new()
		card.position = Vector2(492 + column * 104, 96 + row * 120)
		card.size = Vector2(96, 110)
		card.custom_minimum_size = Vector2(96, 110)
		card.pivot_offset = card.size * 0.5
		card.add_theme_stylebox_override("normal", SKIN.style(Color(0.92, 0.87, 0.77, 0.52), Color(0.55, 0.45, 0.30, 0.32), 1, 3))
		card.add_theme_stylebox_override("hover", SKIN.style(Color(0.96, 0.91, 0.81, 0.85), SKIN.GOLD_DIM, 1, 3))
		card.add_theme_stylebox_override("pressed", SKIN.style(SKIN.GOLD, SKIN.GOLD, 1, 3))
		card.add_theme_stylebox_override("focus", SKIN.style(Color(0.96, 0.91, 0.81, 0.85), SKIN.GOLD, 2, 3))
		if str(_selection.get("kind", "")) == "item" and str(_selection.get("id", "")) == id:
			card.add_theme_stylebox_override("normal", SKIN.style(SKIN.GOLD, SKIN.INK, 2, 3))
		if known:
			SKIN.attach_button_motion(card)
		_items_box.add_child(card)

		var art := ProceduralCardArt.new()
		var badge: String = "[物证]" if known else "[未记]"
		if known and id == "e_savings":
			if TurnState.has_flag("reread_done"):
				badge = "[已重读]"
			elif TurnState.has_flag("departure_record_seen"):
				badge = "[可重读]"
		elif known and id == "e_letter1":
			badge = "[已更新]" if TurnState.has_flag("reread_done") else "[已合成]"
		elif known and id == "e_logbook":
			if TurnState.has_flag("a2_logbook_night_read"):
				badge = "[已读全本]"
			elif TurnState.current_act == "A2" and str(TurnState.get_flag("a2_stage", "B01_day")) != "B01_day":
				badge = "[夜里可重读]"
		var short_name: String = _item_short_title(id, str(entry.get("name", ""))) if known else "待记录"
		art.setup("item", id, badge, short_name, known)
		art.position = Vector2(10, 6)
		art.size = Vector2(76, 74)
		card.add_child(art)

		var name_label: Label = SKIN.make_label(str(entry.get("name", "")) if known else "未记录", 8, SKIN.INK, 88.0, HORIZONTAL_ALIGNMENT_CENTER)
		name_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		name_label.add_theme_constant_override("line_spacing", -2)
		name_label.clip_text = true
		name_label.position = Vector2(4, 81)
		card.add_child(name_label)
		name_label.size = Vector2(88.0, 28.0)
		if known:
			card.pressed.connect(_select_item.bind(id))
		else:
			card.modulate = Color(1, 1, 1, 0.55)


func _build_tabs() -> void:
	var tabs: Array = [
		{"id": "goal", "text": "目标"},
		{"id": "hint", "text": "提示"},
		{"id": "backlog", "text": "回看"},
	]
	for i in tabs.size():
		var tab: Dictionary = tabs[i] as Dictionary
		var id: String = str(tab.get("id", ""))
		var button: Button = SKIN.make_button(str(tab.get("text", "")), 14, 88.0, 28.0)
		button.position = Vector2(704, 464 + i * 32)
		if _tab == id:
			button.add_theme_stylebox_override("normal", SKIN.style(SKIN.GOLD, SKIN.INK, 2, 4))
			button.add_theme_color_override("font_color", SKIN.INK)
		button.pressed.connect(_select_tab.bind(id))
		_tab_box.add_child(button)


func _select_tab(id: String) -> void:
	_tab = id
	_selection = {"kind": id, "id": ""}
	_refresh()


func _select_person(id: String) -> void:
	_selection = {"kind": "person", "id": id}
	_tab = "goal"
	_refresh()


func _select_item(id: String) -> void:
	if not TurnState.items.has(id):
		return
	_selection = {"kind": "item", "id": id}
	_tab = "goal"
	_refresh()


func _build_detail() -> void:
	var title_text: String = ""
	var body_text: String = ""
	var foot_text: String = ""
	var kind: String = str(_selection.get("kind", "goal"))
	var id: String = str(_selection.get("id", ""))
	var extra_detail_buttons: Array[Button] = []

	if kind == "person" and Data.person_exists(id):
		var person: Dictionary = Data.person(id)
		title_text = str(person.get("name", "")) + "  ·  " + str(person.get("tag", ""))
		var joined := PackedStringArray()
		var p_lines: Array = person.get("lines", []) as Array
		for line in p_lines:
			joined.append("· " + str(line))
		body_text = "\n".join(joined)
		foot_text = "已结识" if TurnState.people.has(id) else "还没见过这个人"
	elif kind == "item" and Data.item_exists(id):
		var item: Dictionary = Data.item(id)
		var item_act_info: Dictionary = Data.act_title(str(item.get("act", "")))
		title_text = str(item.get("name", "")) + "  ·  " + str(item_act_info.get("name", ""))
		body_text = str(item.get("text", ""))
		foot_text = "记于手记"
		if id == "e_letter1":
			title_text = "真相信封（封面：给小满）"
			body_text = str(TurnState.get_flag("a1_letter_text", body_text)).replace("\n", " ")
			foot_text = "版本：已含同日对照" if TurnState.has_flag("reread_done") else "版本：基础摘要（查车站并重读存折后自动更新）"
		elif id == "e_savings":
			if TurnState.has_flag("reread_done"):
				foot_text = "已完成同日对照 · 「可重读」已核验"
			elif TurnState.has_flag("departure_record_seen"):
				foot_text = "可重读 · 点击右侧「重读对照」立即并排核对同日记录"
		elif id == "e_logbook":
			if TurnState.has_flag("a2_logbook_night_read"):
				foot_text = "已读全本 · 连续三年每日一行，首页日期 2023年09月12日"
			elif TurnState.current_act == "A2" and str(TurnState.get_flag("a2_stage", "B01_day")) != "B01_day":
				foot_text = "夜里可重读 · 借提灯微光看清被白天强光糊住的完整正文"
			elif TurnState.current_act == "A2":
				foot_text = "白天强光反光糊住正文 · 仅见前言「修灯记录。每天一行。」"
		elif id == "e_warning_sign":
			foot_text = "立牌日期 2023年09月12日 · 与蓝皮记录本第一页完全同一天"
		if TurnState.current_act == "A1" and INSPECTABLE_A1_ITEMS.has(id):
			var btn_lbl: String = "重读对照" if (id == "e_savings" and TurnState.has_flag("departure_record_seen") and not TurnState.has_flag("reread_done")) else "打开细看"
			var open_btn: Button = SKIN.make_button(btn_lbl, 12, 112.0, 26.0)
			open_btn.position = Vector2(564, 470)
			open_btn.pressed.connect(func() -> void:
				close()
				inspect_requested.emit(id)
			)
			extra_detail_buttons.append(open_btn)
		elif TurnState.current_act == "A2" and INSPECTABLE_A2_ITEMS.has(id):
			var can_night_reread: bool = (
				id == "e_logbook"
				and str(TurnState.get_flag("a2_stage", "B01_day")) != "B01_day"
				and not TurnState.has_flag("a2_logbook_night_read")
			)
			var a2_btn_lbl: String = "夜里重读" if can_night_reread else "打开细看"
			var a2_open_btn: Button = SKIN.make_button(a2_btn_lbl, 12, 112.0, 26.0)
			a2_open_btn.position = Vector2(564, 470)
			a2_open_btn.pressed.connect(func() -> void:
				close()
				inspect_requested.emit(id)
			)
			extra_detail_buttons.append(a2_open_btn)
		elif (TurnState.current_act == "A3" or TurnState.current_act == "ending") and INSPECTABLE_A3_ITEMS.has(id):
			var a3_open_btn: Button = SKIN.make_button("打开细看", 12, 112.0, 26.0)
			a3_open_btn.position = Vector2(564, 470)
			a3_open_btn.pressed.connect(func() -> void:
				close()
				inspect_requested.emit(id)
			)
			extra_detail_buttons.append(a3_open_btn)
	elif kind == "hint":
		title_text = "提示  " + str(TurnState.hint_index) + " / 3"
		body_text = TurnState.current_hint() if TurnState.hint_index > 0 else "先自己找找看。卡住了，再按右下角按钮逐层展开提示。"
		foot_text = "提示只给线索方向，不改判定，也不影响结局。" if TurnState.hint_index < 3 else "当前幕三层提示已全部展开。"
		var more: Button = SKIN.make_button("再看一层提示", 12, 140.0, 28.0)
		more.position = Vector2(800, 496)
		more.disabled = TurnState.hint_index >= 3
		more.pressed.connect(func() -> void:
			TurnState.request_hint()
			_refresh()
		)
		_tab_box.add_child(more)
	elif kind == "backlog":
		title_text = "回看  ·  " + str(TurnState.backlog.size()) + " 条"
		var lines := PackedStringArray()
		var start: int = maxi(0, TurnState.backlog.size() - 4)
		for i in range(start, TurnState.backlog.size()):
			var row: Dictionary = TurnState.backlog[i] as Dictionary
			lines.append(str(row.get("speaker", "")) + "：" + str(row.get("line", "")))
		body_text = "\n".join(lines) if not lines.is_empty() else "还没有可以回看的对话。"
		foot_text = "回到这里，可以确认刚才听过什么、漏了什么。"
	else:
		var act_info: Dictionary = Data.act_title(TurnState.current_act)
		var act_name: String = str(act_info.get("name", ""))
		title_text = "当前目标  ·  " + act_name
		var hints: Array = Data.hints_for(TurnState.current_act)
		body_text = str(hints[0]) if not hints.is_empty() else "继续往前走。"
		var counts: Dictionary = TurnState.journal_counts()
		var n_people: int = int(counts.get("people", 0))
		var n_items: int = int(counts.get("items", 0))
		var n_backlog: int = int(counts.get("backlog", 0))
		foot_text = "人物 %d   旧物 %d   回看 %d" % [n_people, n_items, n_backlog]
		if TurnState.current_act == "A1":
			var live_obj: String = str(TurnState.get_flag("a1_objective", ""))
			if not live_obj.is_empty():
				body_text = live_obj
			var mat_n: int = (
				(1 if TurnState.has_flag("puzzle_signup_done") else 0)
				+ (1 if TurnState.has_flag("a1_mat_savings") else 0)
				+ (1 if TurnState.has_flag("rehearsal_notice_read") else 0)
				+ (1 if TurnState.has_flag("youth_memory_unlocked") else 0)
			)
			var locs := PackedStringArray(["小卖部内宅客厅", "父亲房间"])
			if TurnState.has_flag("a1_station_unlocked"):
				locs.append("车站售票处")
			foot_text = "材料进度 %d/4  ·  可追踪地点：%s" % [mat_n, " / ".join(locs)]
			var piece_mask: int = int(TurnState.get_flag("a1_signup_mask", 0))
			if (piece_mask & 7) == 7 and (piece_mask & 8) == 0 and not TurnState.has_flag("puzzle_signup_done"):
				var trace_btn: Button = SKIN.make_button("定位最后一片：书桌夹缝", 11, 168.0, 24.0)
				trace_btn.position = Vector2(508, 470)
				trace_btn.pressed.connect(func() -> void:
					TurnState.set_flag("a1_trace_target", "desk")
					_refresh()
				)
				extra_detail_buttons.append(trace_btn)
		elif TurnState.current_act == "A2":
			var a2_obj: String = str(TurnState.get_flag("a2_objective", ""))
			if not a2_obj.is_empty():
				body_text = a2_obj
			var stage_key: String = str(TurnState.get_flag("a2_stage", "B01_day"))
			var stage_name: String = "白天游乐场"
			match stage_key:
				"B02_bedroom": stage_name = "夜里闻声"
				"B02_night_observe": stage_name = "夜间观察"
				"B03_circuit": stage_name = "电路迷宫"
				"B04_mirrors": stage_name = "镜面折射"
				"B05_choice": stage_name = "终幕抉择"
				"B05_done": stage_name = "本幕已收束"
			foot_text = "当前阶段：%s  ·  人物 %d  旧物 %d  回看 %d" % [stage_name, n_people, n_items, n_backlog]
		elif TurnState.current_act == "A3" or TurnState.current_act == "ending":
			var a3_obj: String = str(TurnState.get_flag("a3_objective", ""))
			if not a3_obj.is_empty():
				body_text = a3_obj
			foot_text = "人物 %d  旧物 %d  回看 %d" % [n_people, n_items, n_backlog]

	# QA 刚性约定：title_label、body_label、foot_label 必须始终占据 _detail_box 的子节点索引 0、1、2！
	var title_label: Label = SKIN.make_label(title_text, 16, SKIN.GOLD)
	title_label.position = Vector2(54, 472)
	title_label.size.x = 500
	_detail_box.add_child(title_label)

	var body_label: Label = SKIN.make_label(body_text, 12, SKIN.PAPER, 620.0)
	body_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body_label.clip_text = true
	body_label.position = Vector2(54, 498)
	_detail_box.add_child(body_label)
	body_label.size = Vector2(620.0, 48.0)

	var foot_label: Label = SKIN.make_label(foot_text, 11, SKIN.PAPER_DIM, 620.0)
	foot_label.position = Vector2(54, 550)
	_detail_box.add_child(foot_label)

	for extra_btn in extra_detail_buttons:
		_detail_box.add_child(extra_btn)


class JournalSpreadDecor extends Control:
	## 书页装帧层：左右信笺暗格横线、中缝线装针脚、外页角花与底栏镶边。
	func _draw() -> void:
		var outer_frame := Rect2(28.0, 20.0, 904.0, 560.0)
		draw_rect(outer_frame, Color(0.45, 0.36, 0.24, 0.22), false, 1.0)
		UiChrome.draw_corner_flourishes(self, outer_frame, Color(0.55, 0.41, 0.22, 0.74), 10.0, 1.6)

		# 中缝微阴影与线装书脊针脚 (x = 470)
		draw_rect(Rect2(461.0, 24.0, 9.0, 430.0), Color(0.28, 0.21, 0.14, 0.055))
		draw_rect(Rect2(472.0, 24.0, 9.0, 430.0), Color(0.28, 0.21, 0.14, 0.055))
		var stitch_col := Color(0.38, 0.29, 0.19, 0.56)
		var hole_col := Color(0.22, 0.17, 0.12, 0.65)
		for si in 6:
			var sy: float = 84.0 + float(si) * 68.0
			draw_line(Vector2(465.0, sy - 3.0), Vector2(477.0, sy - 3.0), stitch_col, 1.2)
			draw_line(Vector2(465.0, sy + 3.0), Vector2(477.0, sy + 3.0), stitch_col, 1.2)
			draw_line(Vector2(471.0, sy - 11.0), Vector2(471.0, sy + 11.0), Color(0.52, 0.40, 0.25, 0.45), 1.2)
			draw_circle(Vector2(465.0, sy - 3.0), 1.1, hole_col)
			draw_circle(Vector2(477.0, sy - 3.0), 1.1, hole_col)
			draw_circle(Vector2(465.0, sy + 3.0), 1.1, hole_col)
			draw_circle(Vector2(477.0, sy + 3.0), 1.1, hole_col)
		UiChrome.draw_diamond(self, Vector2(471.0, 52.0), 3.0, Color(0.55, 0.41, 0.22, 0.62))
		UiChrome.draw_diamond(self, Vector2(471.0, 454.0), 3.0, Color(0.55, 0.41, 0.22, 0.62))

		# 左右书页淡暖横格底纹
		var rule_col := Color(0.46, 0.37, 0.25, 0.11)
		var ly: float = 82.0
		while ly <= 444.0:
			draw_line(Vector2(44.0, ly), Vector2(446.0, ly), rule_col, 1.0)
			ly += 24.0
		var ry: float = 102.0
		while ry <= 444.0:
			draw_line(Vector2(492.0, ry), Vector2(914.0, ry), rule_col, 1.0)
			ry += 24.0

		# 底部详情墨色镶框与四角书签折角
		var detail_rect := Rect2(40.0, 464.0, 648.0, 108.0)
		draw_rect(Rect2(42.0, 466.0, 644.0, 26.0), Color(UiChrome.INK_HEADER, 0.46))
		draw_rect(detail_rect, Color(SKIN.GOLD_DIM, 0.52), false, 1.2)
		draw_rect(Rect2(44.0, 468.0, 640.0, 100.0), Color(SKIN.GOLD_DIM, 0.22), false, 1.0)
		UiChrome.draw_corner_flourishes(self, detail_rect, Color(SKIN.GOLD, 0.82), 9.0, 1.6)


class ProceduralCardArt extends Control:
	## 100% 程序化手记卡片插画与中文角标组件（纯几何矢量绘制）。
	var kind: String = "item"
	var entry_id: String = ""
	var badge_text: String = ""
	var short_title: String = ""
	var known: bool = false
	var _shimmer_t: float = 0.0

	func setup(p_kind: String, p_id: String, p_badge: String, p_title: String, p_known: bool) -> void:
		kind = p_kind
		entry_id = p_id
		badge_text = p_badge
		short_title = p_title
		known = p_known
		_shimmer_t = float(p_id.hash() & 255) * 0.03
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(p_known)
		queue_redraw()

	func _process(delta: float) -> void:
		if not known or not is_visible_in_tree():
			return
		_shimmer_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 1.0 or h <= 1.0:
			return
		_draw_frame(w, h)
		if kind == "person":
			_draw_person(w, h)
		elif known:
			_draw_item(w, h)
		else:
			_draw_locked_item(w, h)
		_draw_chrome_labels(w, h)

	func _draw_frame(w: float, h: float) -> void:
		var bg: Color = Color("#1e282e") if known else Color("#2e2b27")
		var border: Color = Color(SKIN.GOLD_DIM, 0.88) if known else Color("#6e6558", 0.6)
		draw_rect(Rect2(0.0, 0.0, w, h), bg)
		if known:
			draw_rect(Rect2(1.0, 1.0, w - 2.0, 18.0), Color("#2a3840", 0.45))
			draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), border, false, 1.0)
			draw_rect(Rect2(3.5, 3.5, w - 7.0, h - 7.0), Color(SKIN.GOLD_DIM, 0.24), false, 1.0)
			var breath: float = 0.08 + 0.03 * sin(_shimmer_t * 2.4)
			draw_circle(Vector2(w * 0.5, h * 0.47), minf(w, h) * 0.31, Color("#f2dfc0", breath))
			UiChrome.draw_corner_flourishes(self, Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color(SKIN.GOLD, 0.80), 5.5, 1.2)
		else:
			draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), border, false, 1.0)
			draw_circle(Vector2(w * 0.5, h * 0.48), minf(w, h) * 0.28, Color("#a89d8a", 0.05))
			var corner := Color("#7d7364", 0.5)
			for pt in [Vector2(3.0, 3.0), Vector2(w - 3.0, 3.0), Vector2(3.0, h - 3.0), Vector2(w - 3.0, h - 3.0)]:
				var p: Vector2 = pt as Vector2
				var dx: float = 4.0 if p.x < w * 0.5 else -4.0
				var dy: float = 4.0 if p.y < h * 0.5 else -4.0
				draw_line(p, p + Vector2(dx, 0.0), corner, 1.0)
				draw_line(p, p + Vector2(0.0, dy), corner, 1.0)

	func _draw_chrome_labels(w: float, h: float) -> void:
		var f: Font = SKIN.font()
		var badge_size: Vector2 = f.get_string_size(badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		var pill_w: float = minf(w - 6.0, badge_size.x + 6.0)
		draw_rect(Rect2(3.0, 2.5, pill_w, 12.0), Color(0.06, 0.08, 0.10, 0.90))
		draw_rect(Rect2(3.0, 2.5, pill_w, 12.0), Color(SKIN.GOLD_DIM, 0.65), false, 1.0)
		var badge_color: Color = Color("#9ad694") if badge_text in ["[已重读]", "[已更新]", "[已读全本]"] else (SKIN.GOLD if known else SKIN.PAPER_DIM)
		draw_string(f, Vector2(6.0, 11.5), badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, badge_color)

		draw_rect(Rect2(2.0, h - 15.0, w - 4.0, 13.0), Color(0.06, 0.08, 0.10, 0.88))
		draw_line(Vector2(2.0, h - 15.0), Vector2(w - 2.0, h - 15.0), Color(SKIN.GOLD_DIM, 0.35 if known else 0.15), 1.0)
		var title_sz: Vector2 = f.get_string_size(short_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
		var tx: float = maxf(3.0, (w - title_sz.x) * 0.5)
		var title_color: Color = SKIN.PAPER if known else SKIN.PAPER_DIM
		draw_string(f, Vector2(tx, h - 5.0), short_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, title_color)

	func _draw_person(w: float, h: float) -> void:
		var cx: float = w * 0.5
		var bot_y: float = h - 15.0
		var ink_c: Color = Color("#1e1a1c") if known else Color("#2f2b26")
		var skin: Color = Color("#e8c39d")
		var coat: Color = Color("#46585c")
		var hair: Color = Color("#2a2423")
		var shirt: Color = Color("#efe5d3")
		var aura: Color = Color("#d8b67c")
		var has_gray_temples: bool = false
		var has_thick_brows: bool = false
		var has_glasses: bool = false
		var has_ponytail: bool = false
		var has_guitar_strap: bool = false
		var has_wavy_hair: bool = false
		var has_scarf: bool = false
		var scarf_col: Color = Color("#9e4e52")
		var has_bun: bool = false
		var has_apron: bool = false
		var has_twin_buns: bool = false
		var has_hairclip: bool = false
		var is_child: bool = false
		var smile_mode: String = "gentle" # "gentle" / "warm" / "bright" / "calm"

		match entry_id:
			"p_shouye":
				skin = Color("#dfb38a")
				coat = Color("#4b6362")
				hair = Color("#342e2c")
				shirt = Color("#dfd7c6")
				aura = Color("#8fb0a9")
				has_gray_temples = true
				has_thick_brows = true
				smile_mode = "calm"
			"p_xiaoman":
				skin = Color("#f0cfb0")
				coat = Color("#964e44")
				hair = Color("#242026")
				shirt = Color("#f4ecdd")
				aura = Color("#e39b86")
				has_ponytail = true
				has_guitar_strap = true
				smile_mode = "bright"
			"p_zhou":
				skin = Color("#d9af89")
				coat = Color("#596051")
				hair = Color("#d4d3cc")
				shirt = Color("#cfc8b8")
				aura = Color("#9ea894")
				smile_mode = "gentle"
			"p_wu":
				skin = Color("#dfba95")
				coat = Color("#4a5b7a")
				hair = Color("#74787a")
				shirt = Color("#e2ddd1")
				aura = Color("#8ea5bf")
				has_gray_temples = true
				has_glasses = true
				smile_mode = "calm"
			"p_tang":
				skin = Color("#edd0b4")
				coat = Color("#d4c3a5")
				hair = Color("#2e2424")
				shirt = Color("#f4ede2")
				aura = Color("#deb99e")
				has_wavy_hair = true
				has_scarf = true
				scarf_col = Color("#8c3c44")
				smile_mode = "warm"
			"p_zhang":
				skin = Color("#e2bc98")
				coat = Color("#3a5066")
				hair = Color("#262b30")
				shirt = Color("#dce5ec")
				aura = Color("#7b99b5")
				smile_mode = "calm"
			"p_mama":
				skin = Color("#e6be99")
				coat = Color("#945a4a")
				hair = Color("#36302d")
				shirt = Color("#efe6d4")
				aura = Color("#e6b68a")
				has_gray_temples = true
				has_bun = true
				has_apron = true
				smile_mode = "warm"
			"p_nannan":
				skin = Color("#f2d2b5")
				coat = Color("#c95346")
				hair = Color("#282121")
				shirt = Color("#f7df8d")
				aura = Color("#f2cf7e")
				has_twin_buns = true
				has_hairclip = true
				is_child = true
				smile_mode = "bright"

		if not known:
			var mute := Color("#595248")
			skin = skin.lerp(Color("#8c8274"), 0.72)
			coat = coat.lerp(mute, 0.72)
			hair = hair.lerp(Color("#47423c"), 0.65)
			shirt = shirt.lerp(Color("#7d7568"), 0.72)
			scarf_col = scarf_col.lerp(mute, 0.75)
			aura = Color("#8f8575")

		# 1) 肖像柔和圆形氛围背光勋章
		var med_c := Vector2(cx, 35.5)
		draw_circle(med_c, 22.0, Color(aura, 0.16 if known else 0.06))
		draw_circle(med_c, 16.5, Color(aura, 0.14 if known else 0.04))
		draw_arc(med_c, 22.0, 0.0, TAU, 24, Color(SKIN.GOLD_DIM, 0.28 if known else 0.14), 0.9, true)

		var head_c := Vector2(cx, 31.5 if not is_child else 32.5)
		var hr_x: float = 9.4 if is_child else 10.1
		var hr_y: float = 10.2 if is_child else 11.3
		var sh_y: float = head_c.y + 13.8

		# 2) 后层发型（波浪长发 / 侧马尾 / 暖发髻 / 俏皮双丸子头）
		if has_wavy_hair:
			var wh := PackedVector2Array([
				head_c + Vector2(-12.5, -2.0), head_c + Vector2(12.5, -2.0),
				head_c + Vector2(14.5, 11.0), head_c + Vector2(12.5, 18.0),
				head_c + Vector2(-12.5, 18.0), head_c + Vector2(-14.5, 11.0),
			])
			draw_colored_polygon(wh, hair.darkened(0.14))
			draw_polyline(wh, ink_c, 1.0, true)
		if has_ponytail:
			var pt := PackedVector2Array([
				head_c + Vector2(9.0, -2.5), head_c + Vector2(16.8, 2.0),
				head_c + Vector2(15.2, 14.5), head_c + Vector2(9.2, 11.0),
			])
			draw_colored_polygon(pt, hair.darkened(0.08))
			draw_polyline(pt, ink_c, 1.0, true)
			var tie_c: Color = Color("#c94a3d") if known else Color("#6e5e54")
			draw_circle(head_c + Vector2(9.6, -1.2), 2.3, tie_c)
		if has_bun:
			var bun_p := head_c + Vector2(10.8, 2.2)
			draw_circle(bun_p, 4.6, hair.darkened(0.08))
			draw_arc(bun_p, 4.6, 0.0, TAU, 12, ink_c, 0.95, true)
		if has_twin_buns:
			var rib_c: Color = Color("#d94c42") if known else Color("#705f56")
			for sgn in [-1.0, 1.0]:
				var bp := head_c + Vector2(sgn * 11.4, -2.0)
				draw_circle(bp, 4.2, hair)
				draw_arc(bp, 4.2, 0.0, TAU, 12, ink_c, 0.95, true)
				draw_circle(bp + Vector2(-sgn * 2.2, -2.0), 1.5, rib_c)

		# 3) 立体肩部服饰（光影明暗 + 领口翻领 + 吉他背带 / 围巾 / 围裙 / 金红连衣裙）
		var sh_w: float = 16.5 if is_child else 20.5
		var sh_poly := PackedVector2Array([
			Vector2(cx - sh_w, bot_y),
			Vector2(cx - sh_w + 3.2, sh_y + 2.5),
			Vector2(cx - 6.2, sh_y - 1.0),
			Vector2(cx + 6.2, sh_y - 1.0),
			Vector2(cx + sh_w - 3.2, sh_y + 2.5),
			Vector2(cx + sh_w, bot_y),
		])
		draw_colored_polygon(sh_poly, coat)
		# 左右受光与阴影分层
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx + 2.0, sh_y - 0.5), Vector2(cx + 6.2, sh_y - 1.0),
			Vector2(cx + sh_w - 3.2, sh_y + 2.5), Vector2(cx + sh_w, bot_y), Vector2(cx + 3.0, bot_y),
		]), Color(coat.darkened(0.24), 0.58))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - sh_w, bot_y), Vector2(cx - sh_w + 3.2, sh_y + 2.5),
			Vector2(cx - 6.2, sh_y - 1.0), Vector2(cx - 7.5, bot_y),
		]), Color(coat.lightened(0.18), 0.36))

		# 领口内衬与翻领
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 5.6, sh_y - 1.0), Vector2(cx + 5.6, sh_y - 1.0), Vector2(cx, sh_y + 8.5),
		]), shirt)
		draw_line(Vector2(cx - 6.6, sh_y - 0.4), Vector2(cx, sh_y + 8.6), coat.lightened(0.22), 1.4, true)
		draw_line(Vector2(cx + 6.6, sh_y - 0.4), Vector2(cx, sh_y + 8.6), coat.lightened(0.16), 1.4, true)

		# 角色专属服饰标志
		if entry_id == "p_zhou":
			# 老周军绿棉马甲绗缝暗线
			draw_line(Vector2(cx - 11.0, sh_y + 5.0), Vector2(cx + 11.0, sh_y + 5.0), Color(coat.darkened(0.26), 0.65), 1.0)
			draw_line(Vector2(cx, sh_y + 8.5), Vector2(cx, bot_y), Color(ink_c, 0.55), 1.0)
		if is_child:
			# 囡囡金红连衣裙圆领边与暖黄背带饰边
			draw_arc(Vector2(cx - 3.0, sh_y + 1.0), 3.4, 0.1, PI - 0.1, 8, shirt, 1.8, true)
			draw_arc(Vector2(cx + 3.0, sh_y + 1.0), 3.4, 0.1, PI - 0.1, 8, shirt, 1.8, true)
			draw_line(Vector2(cx - 8.0, sh_y + 2.0), Vector2(cx - 7.0, bot_y), shirt, 2.0)
			draw_line(Vector2(cx + 8.0, sh_y + 2.0), Vector2(cx + 7.0, bot_y), shirt, 2.0)
		if has_guitar_strap:
			var st_c: Color = Color("#5e3b24") if known else Color("#524a42")
			draw_line(Vector2(cx - 12.5, sh_y + 1.0), Vector2(cx + 7.0, bot_y), st_c, 3.2, true)
			draw_line(Vector2(cx - 12.5, sh_y + 1.0), Vector2(cx + 7.0, bot_y), st_c.lightened(0.25), 0.9, true)
		if has_apron:
			var ap_c: Color = Color("#e2d9c6") if known else Color("#787063")
			draw_rect(Rect2(cx - 8.5, sh_y + 6.0, 17.0, bot_y - (sh_y + 6.0)), ap_c)
			draw_line(Vector2(cx - 7.0, sh_y + 6.0), Vector2(cx - 6.5, sh_y - 0.5), ap_c, 2.1)
			draw_line(Vector2(cx + 7.0, sh_y + 6.0), Vector2(cx + 6.5, sh_y - 0.5), ap_c, 2.1)
		if has_scarf:
			var sc_r := Rect2(cx - 9.5, sh_y - 3.2, 19.0, 5.8)
			draw_rect(sc_r, scarf_col)
			draw_rect(Rect2(cx + 2.5, sh_y + 1.8, 5.2, bot_y - (sh_y + 1.8)), scarf_col.darkened(0.10))
			draw_rect(sc_r, ink_c, false, 0.9)
		draw_polyline(sh_poly, ink_c, 1.1, true)

		# 4) 颈部与下颌阴影
		draw_rect(Rect2(cx - 3.4, head_c.y + 8.0, 6.8, 7.6), skin.darkened(0.06))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 3.4, head_c.y + 9.8), Vector2(cx + 3.4, head_c.y + 9.8), Vector2(cx, head_c.y + 13.4),
		]), Color(skin.darkened(0.22), 0.58))

		# 5) 雕塑感椭圆脸庞 + 双耳 + 柔和暖腮红
		draw_circle(head_c + Vector2(-hr_x + 0.4, 1.2), 2.3, skin.darkened(0.06))
		draw_circle(head_c + Vector2(hr_x - 0.4, 1.2), 2.3, skin.darkened(0.06))
		draw_set_transform(head_c, 0.0, Vector2(1.0, hr_y / hr_x))
		draw_circle(Vector2.ZERO, hr_x, skin)
		draw_arc(Vector2(0.8, 0.7), hr_x * 0.86, -0.1, PI * 0.74, 14, Color(skin.darkened(0.18), 0.40), 1.6, true)
		draw_arc(Vector2.ZERO, hr_x, 0.0, TAU, 22, ink_c, 1.15, true)
		draw_set_transform(Vector2.ZERO)

		var eye_y: float = head_c.y + 0.8
		var ex_l: float = head_c.x - 4.1
		var ex_r: float = head_c.x + 4.1
		if known:
			var blush_a: float = 0.38 if smile_mode == "bright" else 0.25
			draw_circle(head_c + Vector2(-5.6, 3.2), 2.3, Color(0.88, 0.50, 0.44, blush_a))
			draw_circle(head_c + Vector2(5.6, 3.2), 2.3, Color(0.88, 0.50, 0.44, blush_a))

		# 6) 有神五官（高光眼眸 / 眉毛 / 鼻尖影 / 角色专属神态微笑）
		if known:
			if entry_id == "p_nannan":
				# 囡囡弯弯笑眼或亮晶晶大眼
				for ex in [ex_l, ex_r]:
					draw_circle(Vector2(ex, eye_y), 2.1, Color("#241b1a"))
					draw_circle(Vector2(ex - 0.65, eye_y - 0.75), 0.8, Color(1.0, 0.99, 0.96, 0.95))
					draw_circle(Vector2(ex + 0.6, eye_y + 0.6), 0.4, Color(1.0, 0.94, 0.80, 0.65))
					draw_arc(Vector2(ex, eye_y + 0.5), 2.5, PI * 1.14, PI * 1.86, 8, ink_c, 1.2, true)
			else:
				for ex in [ex_l, ex_r]:
					draw_circle(Vector2(ex, eye_y), 2.0, Color(0.98, 0.95, 0.90, 0.86))
					draw_circle(Vector2(ex, eye_y + 0.1), 1.65, Color("#211a19"))
					draw_circle(Vector2(ex - 0.55, eye_y - 0.55), 0.65, Color(1.0, 0.99, 0.96, 0.94))
					draw_arc(Vector2(ex, eye_y + 0.5), 2.4, PI * 1.15, PI * 1.85, 8, ink_c, 1.15, true)
			# 眉毛（老陈浓眉 / 老周慈眉 / 其余自然眉形）
			var brow_w: float = 1.75 if has_thick_brows else 1.15
			var brow_col: Color = hair.darkened(0.14) if entry_id != "p_zhou" else Color("#9e9d96")
			var brow_tilt: float = -0.7 if entry_id == "p_zhou" else 0.0
			draw_line(Vector2(ex_l - 2.3, eye_y - 3.8 - brow_tilt * 0.4), Vector2(ex_l + 2.1, eye_y - 3.8 + brow_tilt), brow_col, brow_w, true)
			draw_line(Vector2(ex_r - 2.1, eye_y - 3.8 + brow_tilt), Vector2(ex_r + 2.3, eye_y - 3.8 - brow_tilt * 0.4), brow_col, brow_w, true)
			# 柔和鼻尖影与神态嘴角
			draw_line(Vector2(cx, eye_y + 1.8), Vector2(cx + 0.6, eye_y + 3.4), Color(skin.darkened(0.22), 0.82), 0.95, true)
			var mp := Vector2(cx, head_c.y + 6.5)
			if smile_mode == "bright":
				draw_arc(mp - Vector2(0.0, 1.4), 3.0, 0.22, PI - 0.22, 8, Color("#9c4740"), 1.25, true)
			elif smile_mode == "warm" or smile_mode == "gentle":
				draw_arc(mp - Vector2(0.0, 1.4), 2.5, 0.28, PI - 0.28, 8, Color("#8f4c44"), 1.15, true)
			else:
				draw_line(mp + Vector2(-2.2, 0.1), mp + Vector2(2.2, -0.2), Color("#854c44"), 1.15, true)
		else:
			# 未结识时保持温润怀旧剪影感：保留淡化五官与标志性轮廓
			var dim_f := Color("#4d473f", 0.52)
			draw_circle(Vector2(ex_l, eye_y), 1.2, dim_f)
			draw_circle(Vector2(ex_r, eye_y), 1.2, dim_f)
			draw_line(Vector2(cx - 1.8, head_c.y + 6.4), Vector2(cx + 1.8, head_c.y + 6.4), dim_f, 1.0)

		# 7) 吴叔标志性厚框眼镜与镜片白光
		if has_glasses:
			var gl := Rect2(ex_l - 3.5, eye_y - 2.6, 7.0, 5.2)
			var gr := Rect2(ex_r - 3.5, eye_y - 2.6, 7.0, 5.2)
			var lens_c: Color = Color(0.76, 0.89, 0.96, 0.34) if known else Color(0.70, 0.72, 0.70, 0.22)
			var frm_c: Color = Color("#3b3025") if known else Color("#4a453e")
			draw_rect(gl, lens_c)
			draw_rect(gr, lens_c)
			if known:
				draw_line(gl.position + Vector2(1.2, 4.0), gl.position + Vector2(3.8, 1.0), Color(1.0, 1.0, 1.0, 0.75), 1.1)
				draw_line(gr.position + Vector2(1.2, 4.0), gr.position + Vector2(3.8, 1.0), Color(1.0, 1.0, 1.0, 0.75), 1.1)
			draw_rect(gl, frm_c, false, 1.25)
			draw_rect(gr, frm_c, false, 1.25)
			draw_line(Vector2(gl.end.x, eye_y - 0.3), Vector2(gr.position.x, eye_y - 0.3), frm_c, 1.2)

		# 8) 多层次立体刘海与发冠 + 发顶高光 + 鬓角银丝 / 红发夹
		var crown := PackedVector2Array([
			head_c + Vector2(-hr_x - 1.3, 1.0),
			head_c + Vector2(-hr_x - 0.8, -6.8),
			head_c + Vector2(-5.2, -hr_y - 2.3),
			head_c + Vector2(4.6, -hr_y - 2.3),
			head_c + Vector2(hr_x + 0.8, -6.5),
			head_c + Vector2(hr_x + 1.3, 1.0),
			head_c + Vector2(hr_x - 1.0, -2.5),
			head_c + Vector2(5.0, -6.5),
			head_c + Vector2(1.6, -3.2),
			head_c + Vector2(-1.2, -6.8),
			head_c + Vector2(-4.4, -3.0),
			head_c + Vector2(-hr_x + 1.2, -2.5),
		])
		draw_colored_polygon(crown, hair)
		if known:
			draw_arc(head_c + Vector2(0.0, -2.8), hr_x * 0.86, PI * 1.16, PI * 1.84, 12, Color(hair.lightened(0.30), 0.44), 1.6, true)
		draw_polyline(crown, ink_c, 1.05, true)

		if has_gray_temples:
			var gt_c: Color = Color("#e2e4de") if known else Color("#9e9a91")
			draw_line(head_c + Vector2(-hr_x - 0.2, -3.5), head_c + Vector2(-hr_x + 1.0, 1.8), gt_c, 1.9, true)
			draw_line(head_c + Vector2(hr_x + 0.2, -3.5), head_c + Vector2(hr_x - 1.0, 1.8), gt_c, 1.9, true)
		if has_hairclip:
			var hc_c: Color = Color("#df4e42") if known else Color("#7d6259")
			draw_rect(Rect2(head_c.x + 4.0, head_c.y - 7.5, 4.2, 2.0), hc_c)

	func _draw_locked_item(w: float, h: float) -> void:
		var cx: float = w * 0.5
		var cy: float = h * 0.48
		draw_rect(Rect2(cx - 13.0, cy - 8.5, 28.0, 20.0), Color(0.04, 0.05, 0.06, 0.35))
		draw_rect(Rect2(cx - 14.0, cy - 10.0, 28.0, 20.0), Color("#252320"))
		draw_rect(Rect2(cx - 14.0, cy - 10.0, 28.0, 20.0), Color("#7d7364", 0.75), false, 1.2)
		draw_polyline(PackedVector2Array([Vector2(cx - 14.0, cy - 10.0), Vector2(cx, cy + 1.0), Vector2(cx + 14.0, cy - 10.0)]), Color("#7d7364", 0.75), 1.1)

	func _draw_item(w: float, h: float) -> void:
		var cx: float = w * 0.5
		var cy: float = h * 0.49
		# 物证底部柔和衬影，增强立体层次
		draw_set_transform(Vector2(cx + 1.5, cy + 11.5), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 15.5, Color(0.03, 0.04, 0.05, 0.36))
		draw_set_transform(Vector2.ZERO)
		match entry_id:
			"e_sign":
				draw_rect(Rect2(24.0, 20.0, 4.0, 32.0), Color("#7e654d"))
				draw_rect(Rect2(20.0, 20.0, 38.0, 20.0), Color("#b8483c"))
				draw_rect(Rect2(20.0, 20.0, 38.0, 20.0), Color("#efe3ca"), false, 1.3)
				draw_line(Vector2(24.0, 25.0), Vector2(54.0, 25.0), Color("#f6ebd6", 0.65), 1.2)
			"e_footprints":
				draw_circle(Vector2(cx, cy), 17.0, Color("#56473a", 0.65))
				for step in [Vector2(23.0, 46.0), Vector2(38.0, 36.0), Vector2(52.0, 25.0)]:
					var st: Vector2 = step as Vector2
					draw_circle(st, 3.6, Color("#181310"))
					draw_circle(st + Vector2(-0.8, -0.8), 1.2, Color("#786552", 0.45))
			"e_clock":
				draw_circle(Vector2(cx, cy), 15.0, Color("#6e4933"))
				draw_circle(Vector2(cx, cy), 12.0, Color("#f2e9d8"))
				draw_arc(Vector2(cx, cy), 12.0, 0.0, TAU, 24, Color("#b89564", 0.55), 1.0, true)
				draw_line(Vector2(cx, cy), Vector2(cx + 6.0, cy + 4.0), SKIN.INK, 1.8)
				draw_line(Vector2(cx, cy), Vector2(cx, cy - 9.0), SKIN.RED, 1.1)
			"e_diary":
				draw_rect(Rect2(17.0, 22.0, 42.0, 28.0), Color("#78523a"))
				draw_rect(Rect2(19.0, 23.5, 18.0, 25.0), Color("#f2e9d8"))
				draw_rect(Rect2(39.0, 23.5, 18.0, 25.0), Color("#ebe0cb"))
				draw_line(Vector2(22.0, 29.0), Vector2(34.0, 29.0), Color("#8c7a65", 0.6), 1.0)
				draw_line(Vector2(42.0, 31.0), Vector2(54.0, 31.0), Color("#8c7a65", 0.6), 1.0)
			"e_watch":
				draw_rect(Rect2(cx - 5.5, 17.0, 11.0, 38.0), Color("#6e4b34"))
				draw_circle(Vector2(cx, cy), 11.5, Color("#c89f5d"))
				draw_circle(Vector2(cx, cy), 9.0, Color("#eadbb8"))
				draw_line(Vector2(cx, cy), Vector2(cx + 4.5, cy - 3.0), SKIN.INK, 1.3)
			"e_soda":
				draw_rect(Rect2(31.0, 26.0, 14.0, 26.0), Color("#569671"))
				draw_rect(Rect2(34.5, 18.0, 7.0, 9.0), Color("#62a67d"))
				draw_rect(Rect2(31.5, 36.0, 13.0, 6.5), Color("#ebc389"))
				draw_line(Vector2(33.5, 27.5), Vector2(33.5, 49.5), Color(1.0, 1.0, 1.0, 0.35), 1.2)
			"e_old_photo_1998":
				# 泛黄锯齿白边合影：夕阳晚霞 + 蓝色 A 字秋千架 + 黄裙小女孩与三位同行人
				var pf := Rect2(cx - 21.0, cy - 16.0, 42.0, 32.0)
				draw_rect(Rect2(pf.position + Vector2(1.5, 2.0), pf.size), Color(0.04, 0.03, 0.02, 0.42))
				draw_rect(pf, Color("#efe5cf"))
				# 老照片锯齿花边微点
				for sx_i in 9:
					var sx_p: float = pf.position.x + 2.0 + float(sx_i) * 4.7
					draw_circle(Vector2(sx_p, pf.position.y), 1.15, Color("#efe5cf"))
					draw_circle(Vector2(sx_p, pf.end.y), 1.15, Color("#efe5cf"))
				for sy_i in 7:
					var sy_p: float = pf.position.y + 2.0 + float(sy_i) * 4.6
					draw_circle(Vector2(pf.position.x, sy_p), 1.15, Color("#efe5cf"))
					draw_circle(Vector2(pf.end.x, sy_p), 1.15, Color("#efe5cf"))
				# 画芯：黄昏暖橘天空 + 地面
				var pic := pf.grow(-3.0)
				draw_rect(Rect2(pic.position.x, pic.position.y, pic.size.x, 9.0), Color("#a8654e"))
				draw_rect(Rect2(pic.position.x, pic.position.y + 9.0, pic.size.x, 9.0), Color("#e6a465"))
				draw_rect(Rect2(pic.position.x, pic.position.y + 18.0, pic.size.x, pic.size.y - 18.0), Color("#735a44"))
				draw_circle(Vector2(pic.position.x + 8.0, pic.position.y + 11.0), 3.6, Color("#fae0a2", 0.85))
				# 蓝色 A 字型秋千铁架与吊链
				var sw_l: float = pic.position.x + 5.0
				var sw_r: float = pic.position.x + 19.0
				var sw_top: float = pic.position.y + 5.0
				var sw_bot: float = pic.end.y - 2.0
				draw_line(Vector2(sw_l, sw_top), Vector2(sw_r, sw_top), Color("#466f91"), 1.6)
				draw_line(Vector2(sw_l + 1.0, sw_top), Vector2(sw_l - 2.0, sw_bot), Color("#466f91"), 1.3)
				draw_line(Vector2(sw_r - 1.0, sw_top), Vector2(sw_r + 2.0, sw_bot), Color("#466f91"), 1.3)
				draw_line(Vector2(sw_l + 5.0, sw_top), Vector2(sw_l + 5.0, sw_bot - 5.0), Color("#b5c2cc"), 0.8)
				draw_line(Vector2(sw_r - 5.0, sw_top), Vector2(sw_r - 5.0, sw_bot - 5.0), Color("#b5c2cc"), 0.8)
				# 秋千上穿鹅黄小裙子的囡囡
				var ng := Vector2((sw_l + sw_r) * 0.5, sw_bot - 6.0)
				draw_colored_polygon(PackedVector2Array([ng + Vector2(-2.2, -3.0), ng + Vector2(2.2, -3.0), ng + Vector2(3.4, 2.0), ng + Vector2(-3.4, 2.0)]), Color("#f2d56e"))
				draw_circle(ng + Vector2(0.0, -5.0), 2.0, Color("#f0cfa8"))
				draw_arc(ng + Vector2(0.0, -5.4), 2.1, PI, TAU, 8, Color("#26201f"), 1.4)
				# 右侧并肩微笑的三位大人微缩身影
				var trio_specs: Array = [
					[Vector2(pic.position.x + 22.5, sw_bot - 1.0), Color("#4c6463"), 9.0],
					[Vector2(pic.position.x + 27.5, sw_bot - 1.0), Color("#8c5548"), 8.5],
					[Vector2(pic.position.x + 32.2, sw_bot - 1.0), Color("#596051"), 8.8],
				]
				for ts_var in trio_specs:
					var ts: Array = ts_var as Array
					var tp: Vector2 = ts[0] as Vector2
					var tc: Color = ts[1] as Color
					var th: float = float(ts[2])
					draw_rect(Rect2(tp.x - 2.0, tp.y - th, 4.0, th), tc)
					draw_circle(tp + Vector2(0.0, -th - 2.0), 1.9, Color("#e8c39b"))
					draw_arc(tp + Vector2(0.0, -th - 2.4), 2.0, PI, TAU, 6, Color("#2e2724"), 1.2)
				draw_line(pic.position + Vector2(4.0, 1.0), pic.position + Vector2(1.0, 9.0), Color(1.0, 0.98, 0.92, 0.32), 1.4)
				draw_rect(pf, Color("#a39175"), false, 0.9)
			"e_grandma_note":
				draw_rect(Rect2(25.0, 20.0, 25.0, 21.0), Color("#f2e9d8"))
				draw_rect(Rect2(19.0, 38.0, 38.0, 14.0), Color("#9d7648"))
				draw_line(Vector2(28.0, 26.0), Vector2(46.0, 26.0), Color("#6e5d4b", 0.7), 1.1)
			"e_score", "e_scorebook":
				# 五线谱曲页：五条清朗谱线 + 弯卷高音谱号 + 连尾八分音符 + 右上朱红折角
				var sc_r := Rect2(cx - 16.0, cy - 15.0, 32.0, 30.0)
				draw_rect(Rect2(sc_r.position + Vector2(1.5, 2.0), sc_r.size), Color(0.04, 0.03, 0.02, 0.36))
				# 折角主体页
				var fold: float = 8.0
				var page_p := PackedVector2Array([
					sc_r.position,
					Vector2(sc_r.end.x - fold, sc_r.position.y),
					Vector2(sc_r.end.x, sc_r.position.y + fold),
					sc_r.end,
					Vector2(sc_r.position.x, sc_r.end.y),
				])
				draw_colored_polygon(page_p, Color("#f4ebd6"))
				# 右上角卷起的红底折角（朱红背衬 + 奶白翻页小三角）
				draw_colored_polygon(PackedVector2Array([
					Vector2(sc_r.end.x - fold, sc_r.position.y),
					Vector2(sc_r.end.x, sc_r.position.y),
					Vector2(sc_r.end.x, sc_r.position.y + fold),
				]), Color("#b84339"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(sc_r.end.x - fold, sc_r.position.y),
					Vector2(sc_r.end.x - fold, sc_r.position.y + fold),
					Vector2(sc_r.end.x, sc_r.position.y + fold),
				]), Color("#dfd0b2"))
				# 五线谱 5 条细线
				for si in 5:
					var sy: float = cy - 6.0 + float(si) * 3.4
					draw_line(Vector2(sc_r.position.x + 3.5, sy), Vector2(sc_r.end.x - 3.5, sy), Color("#6b6154", 0.78), 0.9)
				# 左侧精致微缩高音谱号卷曲线
				var cl_x: float = sc_r.position.x + 8.0
				draw_line(Vector2(cl_x, cy - 9.5), Vector2(cl_x - 0.8, cy + 9.0), SKIN.INK, 1.3, true)
				draw_arc(Vector2(cl_x + 1.0, cy - 6.5), 2.3, -PI * 0.5, PI * 0.6, 8, SKIN.INK, 1.2, true)
				draw_arc(Vector2(cl_x - 0.5, cy + 2.5), 3.0, -PI * 0.4, PI * 1.35, 10, SKIN.INK, 1.25, true)
				# 一对连梁八分音符
				var n1 := Vector2(cx + 0.5, cy + 4.5)
				var n2 := Vector2(cx + 8.5, cy + 1.5)
				draw_circle(n1, 2.3, SKIN.INK)
				draw_circle(n2, 2.3, SKIN.INK)
				draw_line(n1 + Vector2(1.9, 0.0), n1 + Vector2(1.9, -10.5), SKIN.INK, 1.3)
				draw_line(n2 + Vector2(1.9, 0.0), n2 + Vector2(1.9, -10.0), SKIN.INK, 1.3)
				draw_line(n1 + Vector2(1.6, -10.5), n2 + Vector2(2.2, -10.0), SKIN.INK, 2.1)
				draw_polyline(page_p, Color("#8a7a60"), 1.0, true)
				draw_line(page_p[4], page_p[0], Color("#8a7a60"), 1.0, true)
			"e_form":
				# 四片锯齿撕裂后重新拼合的参赛报名表（红抬头 + 证件照框 + 朱红签字）
				var q_col := Color("#f0e4cc")
				var q_edge := Color("#8c7a60")
				# 左上片（锯齿右缘与底缘 + 红抬头左半）
				var q1 := PackedVector2Array([
					Vector2(cx - 17.0, cy - 15.0), Vector2(cx - 1.5, cy - 15.0),
					Vector2(cx - 0.5, cy - 9.0), Vector2(cx - 2.2, cy - 1.5),
					Vector2(cx - 9.0, cy - 0.5), Vector2(cx - 17.0, cy - 2.0),
				])
				draw_colored_polygon(q1, q_col)
				draw_rect(Rect2(cx - 15.0, cy - 13.0, 12.0, 3.2), Color("#bd4238"))
				draw_line(Vector2(cx - 14.5, cy - 7.0), Vector2(cx - 4.0, cy - 7.0), Color("#6e6354", 0.72), 1.0)
				draw_line(Vector2(cx - 14.5, cy - 4.0), Vector2(cx - 5.0, cy - 4.0), Color("#6e6354", 0.72), 1.0)
				draw_polyline(q1, q_edge, 0.9, true)
				# 右上片（红抬头右半 + 迷你蓝底证件照小框）
				var q2 := PackedVector2Array([
					Vector2(cx + 1.5, cy - 15.5), Vector2(cx + 17.0, cy - 15.5),
					Vector2(cx + 17.0, cy - 1.8), Vector2(cx + 8.0, cy - 0.8),
					Vector2(cx + 0.8, cy - 2.0), Vector2(cx + 2.2, cy - 8.5),
				])
				draw_colored_polygon(q2, q_col.lightened(0.02))
				draw_rect(Rect2(cx + 3.0, cy - 13.5, 5.5, 3.0), Color("#bd4238"))
				var id_b := Rect2(cx + 9.2, cy - 13.5, 6.2, 8.2)
				draw_rect(id_b, Color("#7392a8"))
				draw_circle(Vector2(id_b.get_center().x, id_b.position.y + 3.0), 1.6, Color("#ebd0b0"))
				draw_rect(Rect2(id_b.position.x + 1.2, id_b.position.y + 5.0, 3.8, 2.8), Color("#364854"))
				draw_rect(id_b, Color("#4c463d"), false, 0.8)
				draw_polyline(q2, q_edge, 0.9, true)
				# 左下片（表格细线）
				var q3 := PackedVector2Array([
					Vector2(cx - 16.5, cy + 1.2), Vector2(cx - 8.5, cy + 2.2),
					Vector2(cx - 1.5, cy + 1.2), Vector2(cx - 0.8, cy + 8.5),
					Vector2(cx - 2.0, cy + 15.0), Vector2(cx - 16.5, cy + 15.0),
				])
				draw_colored_polygon(q3, q_col.darkened(0.03))
				for fl_i in 3:
					var fly: float = cy + 4.8 + float(fl_i) * 3.4
					draw_line(Vector2(cx - 14.0, fly), Vector2(cx - 4.0, fly), Color("#6e6354", 0.72), 1.0)
				draw_polyline(q3, q_edge, 0.9, true)
				# 右下片（醒目朱红手写签字笔锋）
				var q4 := PackedVector2Array([
					Vector2(cx + 1.2, cy + 1.4), Vector2(cx + 8.5, cy + 2.4),
					Vector2(cx + 16.8, cy + 1.0), Vector2(cx + 16.8, cy + 15.2),
					Vector2(cx + 1.2, cy + 15.2), Vector2(cx + 2.2, cy + 8.0),
				])
				draw_colored_polygon(q4, q_col)
				draw_polyline(PackedVector2Array([
					Vector2(cx + 3.5, cy + 9.5), Vector2(cx + 6.5, cy + 6.5),
					Vector2(cx + 9.0, cy + 10.5), Vector2(cx + 14.5, cy + 7.2),
				]), SKIN.RED, 1.6, true)
				draw_polyline(q4, q_edge, 0.9, true)
			"e_photo":
				# 1994 暖棕旧训练照：洒满午后阳光的木窗光束 + 怀抱木吉他的年轻陈守业
				var ph_r := Rect2(cx - 19.0, cy - 15.0, 38.0, 30.0)
				draw_rect(Rect2(ph_r.position + Vector2(1.5, 2.0), ph_r.size), Color(0.04, 0.03, 0.02, 0.38))
				draw_rect(ph_r, Color("#e3d6bc"))
				var p_in := ph_r.grow(-3.0)
				draw_rect(p_in, Color("#453528"))
				# 左侧洒满怀旧棕金阳光的格子木窗
				var pw := Rect2(p_in.position.x + 2.0, p_in.position.y + 2.0, 11.0, 14.0)
				draw_rect(pw, Color("#ebd29d"))
				draw_line(Vector2(pw.get_center().x, pw.position.y), Vector2(pw.get_center().x, pw.end.y), Color("#594330"), 1.0)
				draw_line(Vector2(pw.position.x, pw.get_center().y), Vector2(pw.end.x, pw.get_center().y), Color("#594330"), 1.0)
				draw_colored_polygon(PackedVector2Array([
					pw.position, Vector2(pw.end.x, pw.position.y),
					Vector2(p_in.end.x - 4.0, p_in.end.y), Vector2(p_in.position.x + 4.0, p_in.end.y),
				]), Color("#f5d89e", 0.22))
				# 窗前怀抱木吉他的年轻陈守业
				var yc := Vector2(cx + 4.0, p_in.end.y - 2.0)
				draw_colored_polygon(PackedVector2Array([
					yc + Vector2(-5.5, 0.0), yc + Vector2(-4.5, -10.5),
					yc + Vector2(4.5, -10.5), yc + Vector2(5.5, 0.0),
				]), Color("#dfd4be"))
				draw_circle(yc + Vector2(0.0, -14.2), 3.6, Color("#e3be96"))
				draw_arc(yc + Vector2(0.0, -15.0), 3.7, PI * 0.95, TAU * 1.02, 10, Color("#241e1c"), 2.2)
				# 斜抱在胸前的木吉他琴身与琴颈
				draw_line(yc + Vector2(-3.0, -5.0), yc + Vector2(9.5, -12.0), Color("#4a2d1b"), 1.8, true)
				draw_circle(yc + Vector2(-2.2, -4.0), 4.0, Color("#a36234"))
				draw_circle(yc + Vector2(1.4, -6.2), 2.8, Color("#b36f3e"))
				draw_circle(yc + Vector2(-0.5, -5.0), 1.4, Color("#24160e"))
				draw_rect(ph_r, Color("#8f7e64"), false, 1.0)
			"e_notice":
				# 1994 红头正式复试通知单：双红栏抬头 + 十字折痕 + 圆形红星公章
				var nt := Rect2(cx - 15.0, cy - 16.0, 30.0, 32.0)
				draw_rect(Rect2(nt.position + Vector2(1.5, 2.0), nt.size), Color(0.04, 0.03, 0.02, 0.36))
				draw_rect(nt, Color("#f2e8cf"))
				# 红头标题块与经典双红横栏（上粗下细）
				draw_rect(Rect2(nt.position.x + 5.0, nt.position.y + 3.5, 20.0, 3.0), Color("#c23b32"))
				draw_line(Vector2(nt.position.x + 3.0, nt.position.y + 8.5), Vector2(nt.end.x - 3.0, nt.position.y + 8.5), Color("#c23b32"), 1.6)
				draw_line(Vector2(nt.position.x + 3.0, nt.position.y + 10.6), Vector2(nt.end.x - 3.0, nt.position.y + 10.6), Color("#c23b32"), 0.8)
				# 正文排字行
				for ni in 4:
					var ny: float = nt.position.y + 14.5 + float(ni) * 3.5
					var nw: float = 20.0 if ni < 3 else 12.0
					draw_line(Vector2(nt.position.x + 4.0, ny), Vector2(nt.position.x + 4.0 + nw, ny), Color("#4a4238", 0.72), 1.1)
				# 摊开又折起的柔和十字折痕
				draw_line(Vector2(nt.position.x, cy + 1.0), Vector2(nt.end.x, cy + 1.0), Color("#b5a384", 0.65), 1.1)
				draw_line(Vector2(nt.position.x, cy + 2.0), Vector2(nt.end.x, cy + 2.0), Color(1.0, 0.99, 0.95, 0.55), 0.8)
				draw_line(Vector2(cx, nt.position.y), Vector2(cx, nt.end.y), Color("#b5a384", 0.45), 0.9)
				# 右下圆形朱红五角星机关公章
				var seal_c := Vector2(nt.end.x - 7.8, nt.end.y - 7.5)
				draw_arc(seal_c, 5.2, 0.0, TAU, 16, Color("#c73c32", 0.88), 1.25, true)
				draw_arc(seal_c, 3.8, PI * 1.1, PI * 1.9, 8, Color("#c73c32", 0.65), 0.7, true)
				draw_circle(seal_c, 1.5, Color("#c73c32", 0.92))
				draw_rect(nt, Color("#9c8a6e"), false, 1.0)
			"e_savings":
				# 敞开的枣红皮面活期存折：烫金徽记 + 双页展开 + 绿色明细横格与朱印
				var bk := Rect2(cx - 19.0, cy - 13.0, 38.0, 26.0)
				draw_rect(Rect2(bk.position + Vector2(1.5, 2.0), bk.size), Color(0.04, 0.03, 0.02, 0.40))
				# 枣红人造革封皮与中脊
				draw_rect(bk, Color("#7a2a2a"))
				draw_rect(Rect2(bk.position.x, bk.position.y, 11.0, bk.size.y), Color("#632020"))
				# 封皮左侧烫金银行小徽章
				var emb_c := Vector2(bk.position.x + 5.5, cy - 2.0)
				draw_arc(emb_c, 3.2, 0.0, TAU, 12, Color("#ebd08c"), 1.0, true)
				draw_circle(emb_c, 1.2, Color("#ebd08c"))
				# 展开的米白内页（右半敞开明细页 + 绿格行线）
				var pg := Rect2(bk.position.x + 11.5, bk.position.y + 2.0, 24.5, bk.size.y - 4.0)
				draw_rect(pg, Color("#f5edd8"))
				draw_rect(Rect2(pg.position.x, pg.position.y, 2.5, pg.size.y), Color("#d4c6a8"))
				draw_rect(Rect2(pg.position.x + 3.0, pg.position.y + 2.0, 19.5, 2.8), Color("#3b6e4e"))
				for ri in 4:
					var ry: float = pg.position.y + 7.5 + float(ri) * 3.6
					draw_line(Vector2(pg.position.x + 3.0, ry), Vector2(pg.end.x - 2.0, ry), Color("#5c8f6e", 0.72), 0.9)
					draw_line(Vector2(pg.position.x + 4.0, ry - 1.3), Vector2(pg.position.x + 15.0 + float(ri % 2) * 3.0, ry - 1.3), Color("#36312a", 0.65), 0.9)
				draw_circle(Vector2(pg.end.x - 4.5, pg.end.y - 4.5), 2.0, Color("#c44238", 0.78))
				draw_rect(bk, Color("#3b1515"), false, 1.0)
			"e_ticket":
				# 复古赭黄客运车票：左侧半圆检票豁口 + 右侧锯齿撕票虚线 + 圆形红章
				var tk := Rect2(cx - 20.0, cy - 10.5, 40.0, 21.0)
				draw_rect(Rect2(tk.position + Vector2(1.5, 2.0), tk.size), Color(0.04, 0.03, 0.02, 0.36))
				draw_rect(tk, Color("#dec18a"))
				draw_rect(tk.grow(-2.0), Color("#b59258"), false, 0.9)
				# 红色车次抬头条与路线横线
				draw_rect(Rect2(tk.position.x + 5.0, tk.position.y + 3.2, 18.0, 2.8), Color("#bd4238"))
				draw_line(Vector2(tk.position.x + 5.0, cy + 1.0), Vector2(tk.position.x + 21.0, cy + 1.0), Color("#4f412e"), 1.2)
				draw_line(Vector2(tk.position.x + 5.0, cy + 5.0), Vector2(tk.position.x + 17.0, cy + 5.0), Color("#6e5b42"), 1.0)
				# 左侧标志性检票钳半圆豁口（用卡片底色压出真实缺口）
				draw_circle(Vector2(tk.position.x, cy), 3.6, Color("#1e282e"))
				draw_arc(Vector2(tk.position.x, cy), 3.6, -PI * 0.5, PI * 0.5, 10, Color("#8a6e42"), 0.9)
				# 右侧锯齿撕票虚线与锯齿右缘
				var perf_x: float = tk.end.x - 10.5
				for pi in 6:
					var py: float = tk.position.y + 1.5 + float(pi) * 3.4
					draw_line(Vector2(perf_x, py), Vector2(perf_x, py + 1.8), Color("#7a5f3b"), 1.1)
					draw_circle(Vector2(tk.end.x, py + 0.8), 1.3, Color("#1e282e"))
				# 跨副券盖落的圆形车站朱红验票章
				var st_c := Vector2(perf_x - 1.0, cy + 1.5)
				draw_arc(st_c, 5.2, 0.0, TAU, 16, Color("#c23b32", 0.82), 1.25, true)
				draw_line(st_c + Vector2(-3.2, 0.0), st_c + Vector2(3.2, 0.0), Color("#c23b32", 0.72), 1.0)
			"e_note":
				draw_rect(Rect2(cx - 12.0, cy - 9.0, 24.0, 18.0), Color("#f2e4c2"))
				draw_line(Vector2(cx - 8.0, cy - 2.0), Vector2(cx + 8.0, cy - 2.0), SKIN.INK, 1.3)
				draw_line(Vector2(cx - 8.0, cy + 3.0), Vector2(cx + 5.0, cy + 3.0), SKIN.RED, 1.3)
			"e_shell":
				# 经典葫芦八字形民谣木吉他（落日渐变琴身 + 音孔花纹环 + 品丝指板 + 琴头弦钮）
				draw_set_transform(Vector2(cx, cy + 1.0), -0.62, Vector2.ONE)
				# 琴颈、指板与琴头弦钮
				draw_rect(Rect2(6.0, -2.4, 15.5, 4.8), Color("#4a2d1b"))
				for fri in 5:
					var fx: float = 8.0 + float(fri) * 2.6
					draw_line(Vector2(fx, -2.2), Vector2(fx, 2.2), Color("#d6c29e", 0.72), 0.7)
				var head_p := PackedVector2Array([
					Vector2(21.0, -2.6), Vector2(26.5, -3.5),
					Vector2(26.5, 3.5), Vector2(21.0, 2.6),
				])
				draw_colored_polygon(head_p, Color("#361f12"))
				for pgi in 3:
					var px: float = 22.4 + float(pgi) * 1.6
					draw_circle(Vector2(px, -3.8), 0.9, Color("#ebd08c"))
					draw_circle(Vector2(px, 3.8), 0.9, Color("#ebd08c"))
				# 真实 8 字形葫芦琴身（深焦糖外沿 -> 暖红棕中层 -> 琥珀云杉高光中心）
				draw_circle(Vector2(-8.5, 0.0), 10.6, Color("#522b15"))
				draw_circle(Vector2(1.2, 0.0), 7.8, Color("#522b15"))
				draw_circle(Vector2(-8.5, 0.0), 9.2, Color("#9e5628"))
				draw_circle(Vector2(1.2, 0.0), 6.6, Color("#a65d2d"))
				draw_circle(Vector2(-7.8, -0.5), 6.4, Color("#d48b44", 0.85))
				draw_circle(Vector2(1.0, -0.4), 4.4, Color("#d48b44", 0.80))
				# 音孔、米金镶圈与玫瑰木琴码
				draw_circle(Vector2(-1.8, 0.0), 3.3, Color("#1f130c"))
				draw_arc(Vector2(-1.8, 0.0), 4.3, 0.0, TAU, 16, Color("#f0d8a8"), 0.95, true)
				draw_rect(Rect2(-11.8, -3.8, 2.6, 7.6), Color("#2b180e"))
				draw_line(Vector2(-10.5, -1.0), Vector2(21.0, -1.0), Color("#f5e8cc", 0.62), 0.6)
				draw_line(Vector2(-10.5, 1.0), Vector2(21.0, 1.0), Color("#f5e8cc", 0.62), 0.6)
				draw_set_transform(Vector2.ZERO)
			"e_letter1":
				draw_rect(Rect2(cx - 15.0, cy - 10.0, 30.0, 20.0), Color("#efe3cb"))
				draw_polyline(PackedVector2Array([Vector2(cx - 15.0, cy - 10.0), Vector2(cx, cy + 1.0), Vector2(cx + 15.0, cy - 10.0)]), SKIN.GOLD_DIM, 1.4)
				draw_circle(Vector2(cx, cy + 3.0), 3.2, SKIN.RED)
			"e_logbook":
				draw_rect(Rect2(cx - 13.0, cy - 13.0, 26.0, 26.0), Color("#2c4a6b"))
				draw_rect(Rect2(cx - 13.0, cy - 13.0, 4.0, 26.0), Color("#1e344d"))
				draw_rect(Rect2(cx + 10.0, cy - 11.0, 3.0, 22.0), Color("#e6dcc6"))
				draw_circle(Vector2(cx + 1.0, cy - 1.0), 6.5, Color("#d9ceb6", 0.92))
				draw_circle(Vector2(cx + 1.0, cy - 1.0), 5.0, Color("#2c4a6b"))
				draw_line(Vector2(cx + 1.0, cy - 1.0), Vector2(cx + 1.0, cy - 5.0), SKIN.GOLD, 1.2)
				draw_line(Vector2(cx + 1.0, cy - 1.0), Vector2(cx + 4.0, cy + 2.0), SKIN.GOLD, 1.2)
				draw_rect(Rect2(cx + 5.0, cy - 12.0, 6.0, 6.0), Color("#efe3ca"))
				draw_circle(Vector2(cx + 8.0, cy - 9.0), 1.6, Color("#b8564a"))
			"e_circuit_books":
				draw_rect(Rect2(cx - 15.0, cy - 7.0, 26.0, 18.0), Color("#586355"))
				draw_rect(Rect2(cx - 11.0, cy - 12.0, 26.0, 18.0), Color("#806d4d"))
				draw_rect(Rect2(cx - 9.0, cy - 10.0, 22.0, 14.0), Color("#e8dcc2"))
				draw_polyline(PackedVector2Array([
					Vector2(cx - 6.0, cy - 6.0), Vector2(cx, cy - 6.0),
					Vector2(cx, cy), Vector2(cx + 8.0, cy),
				]), Color("#c99438"), 1.5)
				draw_circle(Vector2(cx - 6.0, cy - 6.0), 2.0, Color("#b8564a"))
				draw_circle(Vector2(cx + 8.0, cy), 2.0, Color("#4c85a6"))
			"e_child_shoes":
				draw_rect(Rect2(cx - 14.0, cy + 4.0, 12.0, 4.0), Color("#e8dfd0"))
				draw_rect(Rect2(cx - 13.0, cy - 2.0, 10.0, 6.0), Color("#b54840"))
				draw_rect(Rect2(cx - 12.0, cy - 6.0, 5.0, 4.0), Color("#9c3d36"))
				draw_rect(Rect2(cx + 1.0, cy + 4.0, 12.0, 4.0), Color("#e8dfd0"))
				draw_rect(Rect2(cx + 2.0, cy - 2.0, 10.0, 6.0), Color("#b54840"))
				draw_rect(Rect2(cx + 3.0, cy - 6.0, 5.0, 4.0), Color("#9c3d36"))
				draw_circle(Vector2(cx + 11.0, cy - 9.0), 4.0, Color("#688794"))
				draw_line(Vector2(cx + 7.0, cy - 9.0), Vector2(cx + 15.0, cy - 9.0), Color("#d9cdb8"), 1.0)
			"e_mirror_shards":
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx - 14.0, cy + 6.0), Vector2(cx - 4.0, cy - 12.0),
					Vector2(cx + 5.0, cy - 5.0), Vector2(cx - 2.0, cy + 10.0),
				]), Color("#a9ccd9"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx + 3.0, cy + 9.0), Vector2(cx + 8.0, cy - 8.0),
					Vector2(cx + 15.0, cy + 4.0),
				]), Color("#cfe4ec"))
				draw_line(Vector2(cx - 9.0, cy + 2.0), Vector2(cx - 1.0, cy - 8.0), Color("#ffffff", 0.85), 1.4)
				draw_line(Vector2(cx + 7.0, cy + 2.0), Vector2(cx + 11.0, cy - 3.0), Color("#ffffff", 0.8), 1.2)
				draw_line(Vector2(cx - 15.0, cy - 9.0), Vector2(cx + 14.0, cy + 10.0), Color("#f0c869", 0.55), 1.6)
			"e_hairpin":
				draw_line(Vector2(cx - 14.0, cy + 3.0), Vector2(cx + 12.0, cy - 5.0), Color("#b4bfc4"), 2.2)
				draw_line(Vector2(cx - 12.0, cy + 6.0), Vector2(cx + 11.0, cy - 2.0), Color("#8c969b"), 1.4)
				draw_circle(Vector2(cx - 7.0, cy + 1.0), 4.8, Color("#c97e79"))
				draw_circle(Vector2(cx - 2.0, cy - 1.0), 4.2, Color("#d4928c"))
				draw_circle(Vector2(cx - 4.5, cy), 2.2, Color("#efe0c4"))
			"e_warning_sign":
				draw_rect(Rect2(cx - 2.0, cy + 5.0, 4.0, 9.0), Color("#63493a"))
				draw_rect(Rect2(cx - 15.0, cy - 12.0, 30.0, 19.0), Color("#8c4d32"))
				draw_rect(Rect2(cx - 13.0, cy - 10.0, 26.0, 15.0), Color("#b88e44"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx, cy - 8.0), Vector2(cx - 6.0, cy + 2.0), Vector2(cx + 6.0, cy + 2.0),
				]), Color("#2b2622"))
				draw_line(Vector2(cx, cy - 5.0), Vector2(cx, cy - 1.0), Color("#f0c869"), 1.6)
				draw_circle(Vector2(cx, cy + 0.7), 0.9, Color("#f0c869"))
				draw_circle(Vector2(cx - 10.0, cy - 7.0), 3.2, Color("#733b24", 0.75))
				draw_circle(Vector2(cx + 10.0, cy + 2.0), 3.5, Color("#733b24", 0.72))
				draw_line(Vector2(cx - 14.0, cy + 5.0), Vector2(cx + 14.0, cy - 11.0), Color("#f6d984", 0.42), 2.5)
			"e_recorder":
				# 泛黄磕角便携旧录音机（断半提手 + 金属琴键 + 格栅 + 视窗 + 绿灯）
				var rec_r := Rect2(cx - 17.0, cy - 10.0, 34.0, 22.0)
				draw_line(Vector2(rec_r.position.x + 4.0, rec_r.position.y), Vector2(rec_r.position.x + 5.0, rec_r.position.y - 4.0), Color("#909ca3"), 1.6)
				draw_line(Vector2(rec_r.position.x + 5.0, rec_r.position.y - 4.0), Vector2(cx + 3.0, rec_r.position.y - 4.0), Color("#bac5cc"), 1.7)
				draw_colored_polygon(PackedVector2Array([
					rec_r.position, Vector2(rec_r.end.x, rec_r.position.y),
					Vector2(rec_r.end.x, rec_r.end.y - 5.0), Vector2(rec_r.end.x - 5.5, rec_r.end.y),
					Vector2(rec_r.position.x, rec_r.end.y),
				]), Color("#dfd1b2"))
				draw_rect(Rect2(rec_r.position.x + 3.0, rec_r.position.y + 4.0, 12.0, 13.0), Color("#374047"))
				for rgi in 3:
					var rgy: float = rec_r.position.y + 6.5 + float(rgi) * 3.8
					draw_line(Vector2(rec_r.position.x + 4.5, rgy), Vector2(rec_r.position.x + 13.5, rgy), Color("#859199"), 0.9)
				draw_rect(Rect2(rec_r.position.x + 17.5, rec_r.position.y + 4.5, 13.5, 10.0), Color("#232a30"))
				draw_circle(Vector2(rec_r.position.x + 21.5, rec_r.position.y + 9.5), 2.2, Color("#ebe2ce"))
				draw_circle(Vector2(rec_r.position.x + 27.0, rec_r.position.y + 9.5), 2.2, Color("#ebe2ce"))
				draw_circle(Vector2(rec_r.end.x - 4.5, rec_r.position.y + 2.5), 1.3, Color("#5ce085"))
				draw_rect(rec_r, Color("#574c3d"), false, 0.9)
			"e_tape_atang":
				# 90年代复古磁带（红橙色带手写贴纸 + 双轮毂观测窗 + 梯形底槽）
				var tp_r := Rect2(cx - 17.0, cy - 11.0, 34.0, 22.0)
				draw_rect(tp_r, Color("#24292e"))
				draw_rect(Rect2(tp_r.position.x + 3.0, tp_r.position.y + 2.5, 28.0, 12.0), Color("#f2e8d2"))
				draw_rect(Rect2(tp_r.position.x + 3.0, tp_r.position.y + 2.5, 28.0, 2.5), Color("#bd4a38"))
				draw_rect(Rect2(tp_r.position.x + 7.0, tp_r.position.y + 8.0, 20.0, 6.5), Color("#171c21"))
				draw_circle(Vector2(cx - 5.0, tp_r.position.y + 11.2), 2.3, Color("#ede4d1"))
				draw_circle(Vector2(cx + 5.0, tp_r.position.y + 11.2), 2.3, Color("#ede4d1"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx - 9.0, tp_r.end.y), Vector2(cx - 7.0, tp_r.end.y - 4.5),
					Vector2(cx + 7.0, tp_r.end.y - 4.5), Vector2(cx + 9.0, tp_r.end.y),
				]), Color("#161a1e"))
				draw_rect(tp_r, Color("#545e68"), false, 0.9)
			"e_tang_checklist":
				draw_rect(Rect2(cx - 12.0, cy - 14.0, 24.0, 28.0), Color("#eee2cb"))
				for li in 3:
					var ly: float = cy - 8.0 + float(li) * 6.0
					draw_line(Vector2(cx - 8.0, ly), Vector2(cx + 8.0, ly), Color("#594f43"), 1.3)
				draw_line(Vector2(cx - 8.0, cy + 4.0), Vector2(cx + 8.0, cy + 4.0), SKIN.RED, 1.5)
			"e_grandson_photo":
				# 智能手机屏幕相册：黑框金属边 + 蓝天阳光草地 + 微笑可爱小婴儿头像 + 底部小白条
				var ph := Rect2(cx - 11.0, cy - 16.5, 22.0, 33.0)
				draw_rect(Rect2(ph.position + Vector2(1.5, 2.0), ph.size), Color(0.03, 0.04, 0.05, 0.44))
				draw_rect(ph, Color("#192026"))
				draw_rect(ph, Color("#60707c"), false, 1.2)
				draw_line(Vector2(cx - 3.0, ph.position.y + 2.0), Vector2(cx + 3.0, ph.position.y + 2.0), Color("#46535e"), 1.0)
				var sc := Rect2(ph.position.x + 2.0, ph.position.y + 4.0, ph.size.x - 4.0, ph.size.y - 8.5)
				# 蓝天 + 暖太阳 + 嫩绿阳光草地
				draw_rect(Rect2(sc.position.x, sc.position.y, sc.size.x, sc.size.y * 0.62), Color("#8cc7e6"))
				draw_circle(Vector2(sc.end.x - 3.5, sc.position.y + 3.5), 2.2, Color("#fae296"))
				draw_rect(Rect2(sc.position.x, sc.position.y + sc.size.y * 0.60, sc.size.x, sc.size.y * 0.40), Color("#6ea86d"))
				# 襁褓与圆润笑眯眯小婴儿头像
				var bc := Vector2(cx, sc.position.y + 12.2)
				draw_circle(bc + Vector2(0.0, 7.0), 6.2, Color("#f2d58a"))
				draw_circle(bc, 5.2, Color("#f4d2b4"))
				draw_arc(bc + Vector2(0.0, -3.8), 2.2, PI * 1.1, PI * 1.9, 6, Color("#3b2e26"), 1.2, true)
				draw_arc(bc + Vector2(-2.0, -0.2), 1.2, PI * 1.1, PI * 1.9, 6, SKIN.INK, 1.0, true)
				draw_arc(bc + Vector2(2.0, -0.2), 1.2, PI * 1.1, PI * 1.9, 6, SKIN.INK, 1.0, true)
				draw_circle(bc + Vector2(-3.0, 1.2), 1.2, Color(0.94, 0.54, 0.48, 0.45))
				draw_circle(bc + Vector2(3.0, 1.2), 1.2, Color(0.94, 0.54, 0.48, 0.45))
				draw_arc(bc + Vector2(0.0, 1.0), 1.5, 0.2, PI - 0.2, 6, Color("#a35146"), 1.0, true)
				# 底部小白条 Home Bar
				draw_line(Vector2(cx - 4.2, ph.end.y - 2.2), Vector2(cx + 4.2, ph.end.y - 2.2), Color("#dce5eb", 0.85), 1.4, true)
			"e_mama_eggs":
				# 蓝印花棉布结包 + 两颗温润阴影鹅蛋 + 三缕细袅白蒸汽
				# 后层蓝布兔耳结角
				var b_ears := PackedVector2Array([
					Vector2(cx - 12.0, cy - 3.0), Vector2(cx - 17.0, cy - 11.0),
					Vector2(cx - 7.0, cy - 9.0), Vector2(cx + 8.0, cy - 9.0),
					Vector2(cx + 17.0, cy - 10.5), Vector2(cx + 12.5, cy - 2.0),
				])
				draw_colored_polygon(b_ears, Color("#243d63"))
				# 两颗微倾温润煮鸡蛋（带柔和暗影与蛋壳高光点）
				var eggs: Array = [
					[Vector2(cx - 5.2, cy - 3.0), -0.22],
					[Vector2(cx + 5.2, cy - 2.2), 0.24],
				]
				for eg_var in eggs:
					var eg: Array = eg_var as Array
					var ep: Vector2 = eg[0] as Vector2
					var ea: float = float(eg[1])
					draw_set_transform(ep, ea, Vector2(1.0, 1.28))
					draw_circle(Vector2.ZERO, 5.8, Color("#e8d6b8"))
					draw_circle(Vector2(-0.8, -1.0), 4.4, Color("#f7efe0"))
					draw_circle(Vector2(-1.8, -2.0), 1.6, Color(1.0, 0.99, 0.96, 0.90))
					draw_arc(Vector2.ZERO, 5.8, 0.0, TAU, 14, Color("#856d52", 0.72), 0.9, true)
					draw_set_transform(Vector2.ZERO)
				# 前层蓝印花布包主体与白色印花小圆点
				var knot := PackedVector2Array([
					Vector2(cx - 16.0, cy + 0.5), Vector2(cx - 6.0, cy - 1.5),
					Vector2(cx + 6.0, cy - 1.5), Vector2(cx + 16.0, cy + 0.5),
					Vector2(cx + 13.5, cy + 12.0), Vector2(cx - 13.5, cy + 12.0),
				])
				draw_colored_polygon(knot, Color("#30507d"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx - 15.0, cy + 5.5), Vector2(cx + 15.0, cy + 5.5),
					Vector2(cx + 13.5, cy + 12.0), Vector2(cx - 13.5, cy + 12.0),
				]), Color("#1f3657", 0.65))
				for dp in [Vector2(-8.0, 3.0), Vector2(0.0, 5.5), Vector2(8.0, 3.0), Vector2(-4.0, 9.0), Vector2(5.0, 9.0)]:
					var dpt: Vector2 = Vector2(cx, cy) + (dp as Vector2)
					draw_circle(dpt, 1.15, Color("#f2ecde", 0.90))
				draw_polyline(knot, Color("#1a293d"), 0.95, true)
				# 三缕细袅上升热气
				for st_i in 3:
					var st_x: float = cx - 6.5 + float(st_i) * 6.5
					var st_ph: float = _shimmer_t * 2.2 + float(st_i) * 1.7
					var st_pts := PackedVector2Array([
						Vector2(st_x, cy - 10.5),
						Vector2(st_x + sin(st_ph) * 1.8, cy - 13.5),
						Vector2(st_x - sin(st_ph + 1.0) * 1.8, cy - 16.5),
					])
					draw_polyline(st_pts, Color(1.0, 0.98, 0.92, 0.58), 1.1, true)
			"e_pineapple_can":
				draw_rect(Rect2(cx - 10.0, cy - 12.0, 20.0, 24.0), Color("#b5bfc4"))
				draw_rect(Rect2(cx - 10.0, cy - 5.0, 20.0, 11.0), Color("#d9a336"))
				draw_line(Vector2(cx - 6.0, cy), Vector2(cx + 6.0, cy), Color("#3d6e4c"), 2.0)
				draw_rect(Rect2(cx - 10.0, cy - 12.0, 20.0, 24.0), SKIN.INK, false, 1.1)
			_:
				draw_rect(Rect2(cx - 12.0, cy - 12.0, 24.0, 24.0), Color("#e6d8be"))
