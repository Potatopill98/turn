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

	func _draw_person(w: float, _h: float) -> void:
		var cx: float = w * 0.5
		var skin: Color = Color("#d8bc9d") if known else Color("#8f877b")
		var coat: Color = Color("#46585c")
		var hair: Color = Color("#2c2725")
		var collar: Color = Color("#dfd3be")
		match entry_id:
			"p_shouye":
				coat = Color("#4c6463"); hair = Color("#312c29"); collar = Color("#c8c2b4")
			"p_xiaoman":
				coat = Color("#8c4e43"); hair = Color("#242226"); collar = Color("#ebdfc9")
			"p_zhou":
				coat = Color("#454e45"); hair = Color("#cfd0c9"); collar = Color("#b8bdb2")
			"p_wu":
				coat = Color("#3b4147"); hair = Color("#8f8d86"); collar = Color("#c4c0b5")
			"p_tang":
				coat = Color("#a87f46"); hair = Color("#2c2625"); collar = Color("#f0e4cd")
			"p_zhang":
				coat = Color("#384857"); hair = Color("#2e353d"); collar = Color("#c8d2da")
			"p_mama":
				coat = Color("#7f584d"); hair = Color("#38302c"); collar = Color("#eadbc8")
			"p_nannan":
				coat = Color("#a84d45"); hair = Color("#2a2423"); collar = Color("#f4e8d4")
		if not known:
			coat = coat.lerp(Color("#47433e"), 0.6)
			hair = hair.lerp(Color("#5c564f"), 0.55)
			collar = collar.lerp(Color("#69635a"), 0.65)
		draw_circle(Vector2(cx, 35.0), 19.5, Color(coat, 0.34))
		draw_circle(Vector2(cx, 35.0), 15.0, Color(SKIN.GOLD, 0.08 if known else 0.02))
		# 肩衣剪影与高光折线
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 18.5, 56.0), Vector2(cx - 14.5, 41.0), Vector2(cx - 5.0, 38.0),
			Vector2(cx + 5.0, 38.0), Vector2(cx + 14.5, 41.0), Vector2(cx + 18.5, 56.0),
		]), coat)
		draw_polyline(PackedVector2Array([
			Vector2(cx - 14.0, 41.5), Vector2(cx - 5.0, 38.5), Vector2(cx, 45.0), Vector2(cx + 5.0, 38.5), Vector2(cx + 14.0, 41.5),
		]), Color(collar, 0.58 if known else 0.25), 1.2)
		# 颈部与面庞柔和阴影
		draw_rect(Rect2(cx - 3.0, 34.0, 6.0, 6.0), skin.darkened(0.10))
		draw_circle(Vector2(cx + 0.8, 28.8), 9.0, Color(0.05, 0.06, 0.07, 0.25))
		draw_circle(Vector2(cx, 28.0), 9.0, skin)
		if known:
			draw_arc(Vector2(cx - 2.0, 27.0), 5.5, PI * 0.85, PI * 1.35, 8, Color(1.0, 0.96, 0.90, 0.22), 1.4, true)
		draw_arc(Vector2(cx, 25.5), 9.3, PI * 1.04, PI * 1.96, 14, hair, 5.2, true)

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
				draw_rect(Rect2(19.0, 20.0, 38.0, 31.0), Color("#e6d8bd"))
				draw_rect(Rect2(22.0, 23.0, 32.0, 24.0), Color("#8c7255"))
				draw_circle(Vector2(33.0, 33.0), 3.4, Color("#d8c6a8"))
				draw_circle(Vector2(43.0, 34.5), 3.1, Color("#cbb798"))
			"e_grandma_note":
				draw_rect(Rect2(25.0, 20.0, 25.0, 21.0), Color("#f2e9d8"))
				draw_rect(Rect2(19.0, 38.0, 38.0, 14.0), Color("#9d7648"))
				draw_line(Vector2(28.0, 26.0), Vector2(46.0, 26.0), Color("#6e5d4b", 0.7), 1.1)
			"e_score", "e_scorebook":
				draw_rect(Rect2(cx - 13.0, cy - 12.0, 26.0, 24.0), Color("#f2e9d8"))
				for dy in [-6.0, -2.0, 2.0, 6.0]:
					var off_y: float = float(dy)
					draw_line(Vector2(cx - 9.0, cy + off_y), Vector2(cx + 9.0, cy + off_y), Color("#5c564c"), 1.0)
				draw_circle(Vector2(cx - 2.0, cy + 4.0), 3.0, SKIN.INK)
			"e_form":
				draw_rect(Rect2(cx - 14.0, cy - 13.0, 28.0, 26.0), Color("#eee2cb"))
				draw_line(Vector2(cx - 14.0, cy), Vector2(cx + 14.0, cy), Color("#916d52", 0.75), 1.0)
				draw_line(Vector2(cx, cy - 13.0), Vector2(cx, cy + 13.0), Color("#916d52", 0.75), 1.0)
				draw_line(Vector2(cx + 2.0, cy + 7.0), Vector2(cx + 11.0, cy + 7.0), SKIN.RED, 1.6)
			"e_photo":
				draw_rect(Rect2(cx - 14.0, cy - 12.0, 28.0, 24.0), Color("#d9ceb7"))
				draw_rect(Rect2(cx - 11.0, cy - 9.0, 22.0, 17.0), Color("#595651"))
				draw_circle(Vector2(cx - 2.0, cy - 2.0), 3.0, Color("#cfc6b4"))
				draw_circle(Vector2(cx + 4.0, cy + 3.0), 4.5, Color("#8b6343"))
			"e_notice":
				draw_rect(Rect2(cx - 13.0, cy - 14.0, 26.0, 28.0), Color("#ebe0c5"))
				draw_rect(Rect2(cx - 9.0, cy - 10.0, 18.0, 4.0), SKIN.RED)
				draw_circle(Vector2(cx + 6.0, cy + 7.0), 4.0, Color(SKIN.RED, 0.75))
			"e_savings":
				draw_rect(Rect2(cx - 14.0, cy - 10.0, 28.0, 20.0), Color("#7d3832"))
				draw_rect(Rect2(cx - 11.0, cy - 6.0, 22.0, 12.0), Color("#f2e9d8"))
				draw_line(Vector2(cx - 8.0, cy + 2.0), Vector2(cx + 6.0, cy + 2.0), Color("#467554"), 1.5)
			"e_ticket":
				draw_rect(Rect2(cx - 16.0, cy - 8.0, 32.0, 16.0), Color("#d7c5a3"))
				draw_line(Vector2(cx + 4.0, cy - 8.0), Vector2(cx + 4.0, cy + 8.0), Color("#6e553e"), 1.2)
				draw_line(Vector2(cx - 11.0, cy - 2.0), Vector2(cx, cy - 2.0), SKIN.RED, 1.5)
			"e_note":
				draw_rect(Rect2(cx - 12.0, cy - 9.0, 24.0, 18.0), Color("#f2e4c2"))
				draw_line(Vector2(cx - 8.0, cy - 2.0), Vector2(cx + 8.0, cy - 2.0), SKIN.INK, 1.3)
				draw_line(Vector2(cx - 8.0, cy + 3.0), Vector2(cx + 5.0, cy + 3.0), SKIN.RED, 1.3)
			"e_shell":
				draw_circle(Vector2(cx - 3.0, cy + 3.0), 9.0, Color("#8f5d38"))
				draw_circle(Vector2(cx - 3.0, cy + 3.0), 3.0, Color("#241b16"))
				draw_line(Vector2(cx + 3.0, cy - 3.0), Vector2(cx + 12.0, cy - 12.0), Color("#5c3a23"), 3.2)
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
				draw_rect(Rect2(cx - 14.0, cy - 10.0, 28.0, 22.0), Color("#c4b79b"))
				draw_rect(Rect2(cx - 10.0, cy - 6.0, 20.0, 10.0), Color("#30383e"))
				draw_circle(Vector2(cx - 5.0, cy - 1.0), 3.0, Color("#d8cfb8"))
				draw_circle(Vector2(cx + 5.0, cy - 1.0), 3.0, Color("#d8cfb8"))
				draw_line(Vector2(cx - 11.0, cy + 7.0), Vector2(cx + 11.0, cy + 7.0), Color("#63594b"), 2.0)
			"e_tape_atang":
				draw_rect(Rect2(cx - 15.0, cy - 10.0, 30.0, 20.0), Color("#262b30"))
				draw_rect(Rect2(cx - 12.0, cy - 7.0, 24.0, 6.0), Color("#efe6d3"))
				draw_rect(Rect2(cx - 9.0, cy + 1.0, 18.0, 6.0), Color("#38434a"))
				draw_circle(Vector2(cx - 4.0, cy + 4.0), 2.2, Color("#d8cbb0"))
				draw_circle(Vector2(cx + 4.0, cy + 4.0), 2.2, Color("#d8cbb0"))
			"e_tang_checklist":
				draw_rect(Rect2(cx - 12.0, cy - 14.0, 24.0, 28.0), Color("#eee2cb"))
				for li in 3:
					var ly: float = cy - 8.0 + float(li) * 6.0
					draw_line(Vector2(cx - 8.0, ly), Vector2(cx + 8.0, ly), Color("#594f43"), 1.3)
				draw_line(Vector2(cx - 8.0, cy + 4.0), Vector2(cx + 8.0, cy + 4.0), SKIN.RED, 1.5)
			"e_grandson_photo":
				draw_rect(Rect2(cx - 9.0, cy - 14.0, 18.0, 28.0), Color("#222a30"))
				draw_rect(Rect2(cx - 7.0, cy - 11.0, 14.0, 21.0), Color("#8ec4db"))
				draw_circle(Vector2(cx, cy - 2.0), 4.0, Color("#f2d0a2"))
				draw_circle(Vector2(cx, cy + 6.0), 5.0, Color("#568f68"))
			"e_mama_eggs":
				draw_rect(Rect2(cx - 14.0, cy + 2.0, 28.0, 10.0), Color("#856648"))
				draw_circle(Vector2(cx - 5.0, cy - 2.0), 5.5, Color("#f5ebd4"))
				draw_circle(Vector2(cx + 5.0, cy - 1.0), 5.2, Color("#ede0c2"))
			"e_pineapple_can":
				draw_rect(Rect2(cx - 10.0, cy - 12.0, 20.0, 24.0), Color("#b5bfc4"))
				draw_rect(Rect2(cx - 10.0, cy - 5.0, 20.0, 11.0), Color("#d9a336"))
				draw_line(Vector2(cx - 6.0, cy), Vector2(cx + 6.0, cy), Color("#3d6e4c"), 2.0)
				draw_rect(Rect2(cx - 10.0, cy - 12.0, 20.0, 24.0), SKIN.INK, false, 1.1)
			_:
				draw_rect(Rect2(cx - 12.0, cy - 12.0, 24.0, 24.0), Color("#e6d8be"))
