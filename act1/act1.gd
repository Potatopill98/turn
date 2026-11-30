extends Node2D

## 第一幕（A01 ~ A05）完整可玩俯视角场景主控（100% 程序化 2D + 中文标注，零旧 PNG）。
## 流程：A01 买盐撞见争执 → A02 旧桥找小满 → A03/A03A/A03B 自由调查解谜与车站重读 → A04 陈守业的梦 → A05 四分支收束。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const AnimFx = preload("res://world/anim_fx.gd")
const Styles = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act1Data = preload("res://act1/act1_data.gd")
const Act1Art = preload("res://act1/act1_art.gd")
const SignupPuzzle = preload("res://act1/puzzle_signup_form.gd")
const LockboxPuzzle = preload("res://act1/puzzle_lockbox.gd")
const GuitarPuzzle = preload("res://act1/puzzle_guitar_tuner.gd")
const DocViewer = preload("res://act1/viewer_docs.gd")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM

const FOOT_HALF_W := 10.0
const FOOT_H := 8.0
const CAM_LEAD := 24.0

# 0: 老宅傍晚厨房(A01)  1: 夜色老街(A01/A02, 1680x560)  2: 镇东旧桥(A02)
# 3: 小卖部前店(A01夜 / A05清早)  4: 小卖部内宅客厅(A03)  5: 陈守业房间(A03A)
# 6: 老镇车站售票处(A03B)  7: 陈守业的梦(A04)
const AREA_SIZES := [
	Vector2(960, 540),
	Vector2(1680, 560),
	Vector2(960, 540),
	Vector2(960, 540),
	Vector2(960, 540),
	Vector2(960, 540),
	Vector2(960, 540),
	Vector2(960, 540),
]

const AREA_NAMES := [
	"第一幕 · 老宅厨房",
	"第一幕 · 夜色老街",
	"第一幕 · 镇东旧桥",
	"第一幕 · 老陈小卖部",
	"第一幕 · 小卖部内宅客厅",
	"第一幕 · 陈守业房间",
	"第一幕 · 老镇车站售票处",
	"第一幕 · 陈守业的梦",
]

var area: int = 0
var stage: String = "A01_kitchen" # A01_kitchen / A01_street / A01_shop / A02_street / A02_bridge / A03_investigate / A04_dream / A05_ending / A05_done
var dream_stage: int = 0
var dream_visited: Dictionary = {}

var player := Vector2(460.0, 412.0)
var velocity := Vector2.ZERO
var direction := 0
var walk_distance := 0.0
var step_distance := 0.0
var moving := false
var camera_center := Vector2(480.0, 270.0)
var elapsed := 0.0
var fade := 0.0
var switching := false

# A01/A02/A04/A05 演出状态
var kitchen_beat: int = 0
var kitchen_hair_focus := false
var voice_lamp_lit := false
var slam_triggered := false
var flee_progress := 1.0
var bell_swing := 0.0
var bottle_t := 1.0
var chen_picking := false
var player_crouching := false
var score_picked := false
var score_slip := 0.0
var show_score_closeup := false
var bottle_upright := false
var shop_done := false
var amusement_checked := false
var shadow_glimpsed := false
var river_focus := 0.0
var sitting_together := false
var dream_flashback := ""
var dream_title_timer := 0.0
var dream_title_stage: int = 0
var dream_bang_ripple_t := 1.0
var voice_lamp_stomp_t := 0.0
var dream_corridor_t := 0.0
var mailbox_fold_t := 0.0
var curtain_open := 0.0
var xiaoman_holding_letter := false
var morning_bridge_t := 0.0
var _opening_fade_warm := false
var _morning_bridge_fx: Control = null

# 对话 / 选择 / 提示
var dialogue: Array = []
var dialogue_clock := 0.0
var dialogue_done := Callable()
var _dialogue_line_idx: int = 0
var _dialogue_hooks: Dictionary = {} # {line_idx: Callable}
var _dialogue_open_t: float = 1.0
var _dialogue_zoom: float = 1.0
var _shake_t: float = 0.0
var _curtain_tag: String = ""
var _curtain_title: String = ""
var _curtain_sub: String = ""
var _curtain_age: float = 99.0
var _pip_mode: String = ""
var _pip_t: float = 0.0
var _last_obj_text: String = ""
var _obj_pulse_t: float = 0.0
var choice_active := false
var choice_prompt := ""
var choice_options: Array = [] # [{"text": String, "cb": Callable}]
var toast := ""
var toast_time := 0.0

# 节点层级
var world := Node2D.new()
var footsteps := AudioStreamPlayer.new()
var sfx_player := AudioStreamPlayer.new()
var ambient_player := AudioStreamPlayer.new()
var fx: AnimFx = null

var _hud_layer: CanvasLayer
var _area_label: Label
var _progress_label: Label
var _map_btn: Button
var _passbook_btn: Button
var _letter_btn: Button
var _journal_btn: Button

var _choice_layer: CanvasLayer
var _choice_root: Control
var choice_buttons: Array[Button] = []

var _overlay_layer: CanvasLayer
var active_overlay: Control = null

var _ending_layer: CanvasLayer = null

var font: Font
var hand_font: Font


func _ready() -> void:
	font = Styles.font()
	hand_font = Styles.hand()

	if TurnState.current_act != "A1" or str(TurnState.get_flag(Act1Data.FLAG_STAGE, "")).is_empty():
		Act1Data.reset_act1_state()
	else:
		TurnState.set_flag(Act1Data.FLAG_PROCEDURAL, true)

	world.z_index = -1
	world.draw.connect(_draw_world)
	add_child(world)

	for ch in [footsteps, sfx_player, ambient_player]:
		add_child(ch)

	fx = AnimFx.new()
	fx.layer = 18
	add_child(fx)

	_build_hud()
	_build_choice_layer()

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 35
	add_child(_overlay_layer)

	if not JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.connect(_on_journal_inspect)

	var saved := TurnState.consume_pending_restore("res://act1/act1.tscn")
	if not saved.is_empty():
		_apply_saved_state(saved)
		return

	_enter_a01_kitchen()


func _exit_tree() -> void:
	if JournalUI != null and JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.disconnect(_on_journal_inspect)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var root := Control.new()
	root.size = Vector2(960, 46)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	var bar := ColorRect.new()
	bar.color = Color(0.08, 0.11, 0.12, 0.88)
	bar.size = Vector2(960, 44)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)

	var line := ColorRect.new()
	line.color = Color(GOLD_DIM, 0.45)
	line.position = Vector2(0, 43)
	line.size = Vector2(960, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)

	_area_label = Styles.make_label("第一幕 · 老宅厨房", 16, PAPER, 236.0)
	_area_label.position = Vector2(16, 11)
	root.add_child(_area_label)

	_progress_label = Styles.make_label("", 13, GOLD, 240.0, HORIZONTAL_ALIGNMENT_CENTER)
	_progress_label.position = Vector2(256, 13)
	root.add_child(_progress_label)

	_map_btn = Styles.make_button("地点 M", 12, 74.0, 28.0)
	_map_btn.position = Vector2(504, 8)
	_map_btn.focus_mode = Control.FOCUS_NONE
	_map_btn.pressed.connect(func() -> void:
		if _can_open_shortcut() and stage == "A03_investigate":
			_open_quick_map()
	)
	root.add_child(_map_btn)

	_passbook_btn = Styles.make_button("存折", 12, 116.0, 28.0)
	_passbook_btn.position = Vector2(586, 8)
	_passbook_btn.focus_mode = Control.FOCUS_NONE
	_passbook_btn.pressed.connect(func() -> void:
		if _can_open_shortcut():
			_open_doc("passbook", Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE))
	)
	root.add_child(_passbook_btn)

	_letter_btn = Styles.make_button("真相信封", 12, 126.0, 28.0)
	_letter_btn.position = Vector2(710, 8)
	_letter_btn.focus_mode = Control.FOCUS_NONE
	_letter_btn.pressed.connect(func() -> void:
		if _can_open_shortcut():
			_open_doc("letter")
	)
	root.add_child(_letter_btn)

	_journal_btn = Styles.make_button("手记  I", 13, 96.0, 28.0)
	_journal_btn.position = Vector2(846, 8)
	_journal_btn.focus_mode = Control.FOCUS_NONE
	_journal_btn.pressed.connect(func() -> void:
		if _can_open_shortcut():
			JournalUI.open()
	)
	root.add_child(_journal_btn)


func _build_choice_layer() -> void:
	_choice_layer = CanvasLayer.new()
	_choice_layer.layer = 25
	_choice_layer.visible = false
	add_child(_choice_layer)

	_choice_root = Control.new()
	_choice_root.size = Vector2(960, 600)
	_choice_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_layer.add_child(_choice_root)


func _can_open_shortcut() -> bool:
	return not switching and stage != "A05_done" and dialogue.is_empty() and not choice_active and active_overlay == null


func _refresh_hud() -> void:
	if _hud_layer == null:
		return
	_hud_layer.visible = stage != "A05_done"
	_area_label.text = AREA_NAMES[area] if area != 3 else ("第一幕 · 清晨小卖部外" if (stage == "A05_ending" or stage == "A05_done") else "第一幕 · 老陈小卖部")

	var show_inv := stage == "A03_investigate"
	if _map_btn != null:
		_map_btn.visible = show_inv
	_passbook_btn.visible = show_inv and TurnState.has_flag(Act1Data.FLAG_MAT_SAVINGS)
	if _passbook_btn.visible:
		if Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
			_passbook_btn.text = "存折 [可重读]"
			_passbook_btn.add_theme_stylebox_override("normal", Styles.style(Color("#544324"), GOLD, 2, 4))
		elif TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
			_passbook_btn.text = "存折 [已重读]"
			_passbook_btn.add_theme_stylebox_override("normal", Styles.style(Color("#273b30"), Color("#86bd84"), 1, 4))
		else:
			_passbook_btn.text = "查看存折"
			_passbook_btn.add_theme_stylebox_override("normal", Styles.style(Styles.INK_SOFT, GOLD_DIM, 1, 4))

	_letter_btn.visible = (stage == "A03_investigate" or stage == "A05_ending") and TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS)
	if _letter_btn.visible:
		_letter_btn.text = "真相信封(已更新)" if TurnState.has_flag(Act1Data.FLAG_REREAD_DONE) else "真相信封(给小满)"

	match stage:
		"A01_kitchen", "A01_street", "A01_shop":
			_progress_label.text = "A01 · 买盐撞见争执"
		"A02_street", "A02_bridge", "A02_night_score":
			_progress_label.text = "A02 · 旧桥找小满"
		"A03_investigate":
			var m1 := "✓" if TurnState.has_flag(Act1Data.FLAG_SIGNUP_DONE) else "○"
			var m2 := "✓" if TurnState.has_flag(Act1Data.FLAG_MAT_SAVINGS) else "○"
			var m3 := "✓" if TurnState.has_flag(Act1Data.FLAG_NOTICE_READ) else "○"
			var m4 := "✓" if TurnState.has_flag(Act1Data.FLAG_YOUTH_MEMORY) else "○"
			_progress_label.text = "①表%s  ②折%s  ③书%s  ④弦%s" % [m1, m2, m3, m4]
		"A04_dream":
			_progress_label.text = "A04 · 陈守业的梦 (%d/3)" % (dream_stage + 1)
		"A05_ending":
			_progress_label.text = "A05 · 清晨门前"

	TurnState.set_flag(Act1Data.FLAG_STAGE, stage)
	TurnState.set_flag(Act1Data.FLAG_OBJECTIVE, objective())


func _apply_saved_state(saved: Dictionary) -> void:
	stage = str(saved.get("stage", "A01_kitchen"))
	dream_stage = int(saved.get("dream_stage", 0))
	kitchen_beat = int(saved.get("kitchen_beat", 1))
	kitchen_hair_focus = false
	voice_lamp_lit = bool(saved.get("voice_lamp_lit", false))
	slam_triggered = bool(saved.get("slam_triggered", false))
	shop_done = bool(saved.get("shop_done", false))
	score_picked = bool(saved.get("score_picked", shop_done))
	bottle_upright = bool(saved.get("bottle_upright", false))
	amusement_checked = bool(saved.get("amusement_checked", false))
	shadow_glimpsed = bool(saved.get("shadow_glimpsed", amusement_checked))
	flee_progress = 1.0
	bell_swing = 0.0
	bottle_t = 1.0
	chen_picking = false
	player_crouching = false
	score_slip = 0.0
	show_score_closeup = false
	river_focus = 0.0
	sitting_together = false
	dream_flashback = ""
	dream_title_timer = 0.0
	dream_title_stage = dream_stage
	dream_bang_ripple_t = 1.0
	mailbox_fold_t = 0.0
	curtain_open = 0.0
	xiaoman_holding_letter = false
	morning_bridge_t = 0.0
	_opening_fade_warm = false
	_dialogue_zoom = 1.0
	_shake_t = 0.0
	_curtain_age = 99.0
	_pip_mode = ""
	_pip_t = 0.0
	var dv: Variant = saved.get("dream_visited", {})
	if dv is Dictionary:
		dream_visited = (dv as Dictionary).duplicate()
	var saved_area := clampi(int(saved.get("area", 0)), 0, AREA_SIZES.size() - 1)
	var px := float(saved.get("px", 360.0))
	var py := float(saved.get("py", 390.0))
	set_area(saved_area, Vector2(px, py))
	_refresh_hud()
	announce("已恢复上次进度：" + _area_label.text)


func _autosave() -> void:
	if stage == "A05_done":
		return
	var summary := "%s（材料 %d/4）" % [_area_label.text if _area_label != null else "第一幕", Act1Data.material_count()] if stage == "A03_investigate" else (_area_label.text if _area_label != null else "第一幕")
	TurnState.save_progress("res://act1/act1.tscn", summary, {
		"stage": stage,
		"area": area,
		"px": player.x,
		"py": player.y,
		"dream_stage": dream_stage,
		"kitchen_beat": kitchen_beat,
		"voice_lamp_lit": voice_lamp_lit,
		"slam_triggered": slam_triggered,
		"shop_done": shop_done,
		"score_picked": score_picked,
		"bottle_upright": bottle_upright,
		"amusement_checked": amusement_checked,
		"shadow_glimpsed": shadow_glimpsed,
		"dream_visited": dream_visited.duplicate(),
	})


func _play_pickup_fly(short_tag: String, world_pos: Vector2) -> void:
	if fx == null or _journal_btn == null:
		return
	var from_screen: Vector2 = world.position + world_pos * _dialogue_zoom
	fx.play_pickup(from_screen, short_tag, _journal_btn, Callable())


func _trigger_curtain(tag: String, title: String, sub: String) -> void:
	_curtain_tag = tag
	_curtain_title = title
	_curtain_sub = sub
	_curtain_age = 0.0


func _open_quick_map() -> void:
	if stage != "A03_investigate" or not _can_open_shortcut():
		return
	var opts := [
		{"text": "小卖部内宅 · 客厅与书桌（报名表 / 合影 / 证书 / 复试通知）", "cb": _quick_go_living},
		{"text": "陈守业房间（床头柜铁盒 / 墙角旧吉他）", "cb": _quick_go_father_room},
	]
	if TurnState.has_flag(Act1Data.FLAG_STATION_UNLOCKED):
		opts.append({"text": "老镇车站售票处（查离镇与退票记录）", "cb": _quick_go_station})
	opts.append({"text": "取消", "cb": _quick_map_cancel})
	present_choices("第一幕自由调查 · 快速前往地点（按数字或点击）", opts)


func _quick_go_living() -> void:
	if area != 4:
		travel(4, Vector2(246, 392), "hinge")


func _quick_go_father_room() -> void:
	if area != 5:
		travel(5, Vector2(180, 404), "hinge")


func _quick_go_station() -> void:
	if area != 6:
		travel(6, Vector2(226, 424), "stone")


func _quick_map_cancel() -> void:
	pass


func _on_journal_inspect(item_id: String) -> void:
	if not _can_open_shortcut():
		return
	match item_id:
		"e_scorebook":
			_open_doc("scorebook")
		"e_form":
			if Act1Data.signup_piece_count() == 4 or TurnState.has_flag(Act1Data.FLAG_SIGNUP_DONE):
				_open_signup_puzzle()
		"e_savings":
			_open_doc("passbook", Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE))
		"e_notice":
			_open_doc("notice")
		"e_photo":
			_open_doc("training")
		"e_ticket":
			_open_doc("ticket")
		"e_shell":
			if TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN):
				_open_guitar_tuner()
		"e_letter1":
			if TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS):
				_open_doc("letter")


func _play_sfx(clip: String, db := -14.0, pitch := 1.0, channel: AudioStreamPlayer = null) -> void:
	var st := Act1Data.load_sfx(clip)
	if st == null:
		return
	var target := channel if channel != null else sfx_player
	target.stream = st
	target.volume_db = db
	target.pitch_scale = pitch
	target.play()


func announce(msg: String) -> void:
	toast = msg
	toast_time = 4.2


func speak(lines: Array, on_done := Callable(), line_hooks: Dictionary = {}) -> void:
	dialogue = lines.duplicate(true)
	dialogue_clock = 0.0
	_dialogue_open_t = 0.0
	dialogue_done = on_done
	_dialogue_line_idx = 0
	_dialogue_hooks = line_hooks.duplicate()
	for row in dialogue:
		TurnState.push_backlog(str(row[0]), str(row[1]))
	_fire_dialogue_hook(0)
	queue_redraw()


func _fire_dialogue_hook(idx: int) -> void:
	if _dialogue_hooks.has(idx):
		var hook: Variant = _dialogue_hooks[idx]
		if hook is Callable and (hook as Callable).is_valid():
			(hook as Callable).call()


func present_choices(prompt: String, options: Array) -> void:
	choice_active = true
	choice_prompt = prompt
	choice_options = options
	choice_buttons.clear()
	for child in _choice_root.get_children():
		child.queue_free()

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.05, 0.72)
	dim.size = Vector2(960, 600)
	_choice_root.add_child(dim)

	var box_h := 124.0 + float(options.size()) * 56.0
	var box_y := (600.0 - box_h) * 0.5
	var box := ColorRect.new()
	box.color = Color("#1b2326")
	box.position = Vector2(180.0, box_y)
	box.size = Vector2(600.0, box_h)
	_choice_root.add_child(box)

	var border := ColorRect.new()
	border.color = GOLD
	border.position = Vector2(180.0, box_y)
	border.size = Vector2(600.0, 2.0)
	_choice_root.add_child(border)

	var card_rect := Rect2(180.0, box_y, 600.0, box_h)
	var flourish_ctrl := Control.new()
	flourish_ctrl.size = Vector2(960.0, 600.0)
	flourish_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flourish_ctrl.draw.connect(func() -> void:
		flourish_ctrl.draw_rect(card_rect, Color(GOLD_DIM, 0.36), false, 1.0)
		UiChrome.draw_corner_flourishes(flourish_ctrl, card_rect, GOLD, 10.0, 1.8)
	)
	_choice_root.add_child(flourish_ctrl)

	var header := Styles.make_label(prompt, 17, GOLD, 540.0)
	header.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	header.position = Vector2(210.0, box_y + 22.0)
	_choice_root.add_child(header)
	header.size = Vector2(540.0, 52.0)

	for i in options.size():
		var opt: Dictionary = options[i]
		var btn := Styles.make_button("[%d]  %s" % [i + 1, str(opt["text"])], 15, 540.0, 44.0)
		btn.position = Vector2(210.0, box_y + 84.0 + float(i) * 54.0)
		var cb: Callable = opt["cb"]
		btn.pressed.connect(func() -> void:
			_close_choices()
			if cb.is_valid():
				cb.call()
		)
		_choice_root.add_child(btn)
		choice_buttons.append(btn)

	_choice_layer.visible = true
	UiChrome.animate_modal_open(_choice_root)
	if not choice_buttons.is_empty():
		choice_buttons[0].grab_focus()


func _close_choices() -> void:
	choice_active = false
	_choice_layer.visible = false
	choice_options.clear()
	choice_buttons.clear()


# ------------------------------------------------------------------ 流程入口与场景跳转
func _enter_a01_kitchen() -> void:
	stage = "A01_kitchen"
	kitchen_beat = 0
	kitchen_hair_focus = false
	_pip_mode = ""
	_pip_t = 0.0
	set_area(0, Vector2(316.0, 344.0))
	direction = 6
	# 柔和暮色淡入，自然衔接序章黄昏结尾
	_opening_fade_warm = true
	fade = 0.52
	var entry_tw := create_tween()
	entry_tw.tween_property(self, "fade", 0.0, 0.24)
	entry_tw.tween_callback(_clear_opening_fade_warm)
	_trigger_curtain("第 一 幕", "未寄出的信笺", "傍晚老宅 · 买盐与小卖部的争执")
	_refresh_hud()
	var opening_lines: Array = Act1Data.DLG_A01_ENTRY.duplicate(true)
	var kitchen_start := opening_lines.size()
	opening_lines.append_array(Act1Data.DLG_A01_KITCHEN)
	var hooks := {kitchen_start: _on_a01_cut_to_kitchen}
	speak(opening_lines, _on_a01_kitchen_done, hooks)


func _clear_opening_fade_warm() -> void:
	_opening_fade_warm = false


func _on_a01_cut_to_kitchen() -> void:
	kitchen_beat = 1
	kitchen_hair_focus = true
	_curtain_age = 99.0
	_pip_mode = "mama_hair"
	_pip_t = 0.0
	player = Vector2(496.0, 386.0)
	direction = 2
	fade = 0.68
	var tw := create_tween()
	tw.tween_property(self, "fade", 0.0, 0.28)
	_play_sfx("paper_rustle", -18.0, 1.38)


func _on_a01_kitchen_done() -> void:
	kitchen_beat = 1
	kitchen_hair_focus = false
	_pip_mode = ""
	_pip_t = 0.0
	announce("从左侧门口下楼去老陈小卖部买盐")
	_refresh_hud()
	_autosave()


func _enter_a03_living() -> void:
	stage = "A03_investigate"
	sitting_together = false
	river_focus = 0.0
	_pip_mode = ""
	_pip_t = 0.0
	ambient_player.stop()
	set_area(4, Vector2(246.0, 392.0))
	_trigger_curtain("第一幕 · 调查", "四份旧物与同一天", "客厅 · 书桌 · 父亲房间")
	_refresh_hud()
	speak(Act1Data.DLG_A03_INTRO, func() -> void:
		announce("客厅、书桌与陈守业房间现已自由开放（可按任意顺序调查）")
		_refresh_hud()
	)


func _enter_a04_dream() -> void:
	Act1Data.save_overnight_snapshot()
	stage = "A04_dream"
	dream_stage = 0
	dream_flashback = ""
	dream_title_stage = 0
	dream_title_timer = 2.6
	dream_bang_ripple_t = 0.0
	mailbox_fold_t = 0.0
	_pip_mode = ""
	_pip_t = 0.0
	_shake_t = 0.28
	dream_visited.clear()
	ambient_player.stop()
	set_area(7, Vector2(180.0, 390.0))
	_refresh_hud()
	if TurnState.has_flag(Act1Data.FLAG_GUITAR_TUNED):
		_play_sfx("guitar_chord", -12.0, 1.0)
		speak([
			["旁白", "夜里刚躺下，耳边先响起今天调准的那一下第三弦清音。"],
			["旁白", "挂钟滴答渐快，忽然变成三十年前教室里一声重重的拍桌响——你成了二十岁的陈守业。"],
			["陈守业（梦）", Act1Data.DREAM_SCENES[0]["monologue"]],
		], Callable(), {1: _on_dream_desk_bang_line})
	else:
		_play_sfx("desk_bang", -11.0, 1.0)
		speak([
			["旁白", "床头摊着《出城记》和白天记下的物件。老钟滴答声渐渐混成教室里的拍桌响——你成了二十岁的陈守业。"],
			["陈守业（梦）", Act1Data.DREAM_SCENES[0]["monologue"]],
		])


func _on_dream_desk_bang_line() -> void:
	_shake_t = 0.28
	dream_bang_ripple_t = 0.0
	_play_sfx("desk_bang", -12.0, 1.0)


func _enter_a05_morning() -> void:
	Act1Data.restore_overnight_snapshot()
	stage = "A05_ending"
	dream_flashback = ""
	dream_title_timer = 0.0
	dream_bang_ripple_t = 1.0
	mailbox_fold_t = 0.0
	curtain_open = 0.0
	xiaoman_holding_letter = false
	morning_bridge_t = 0.0
	_pip_mode = ""
	_pip_t = 0.0
	set_area(3, Vector2(360.0, 412.0))
	_trigger_curtain("第一幕 · 清晨", "蓝花门帘外的行囊", "说出口，还是替他们留住体面")
	_refresh_hud()
	speak([
		["旁白", "天亮了。清早老街还带着露水，陈小满背着吉他站在小卖部门外，脚边靠着收拾好的行李。"],
		["陈守业", "（隔着蓝花门帘）……先进屋吃口热饭不？"],
		["旁白", "陈小满先偏过头看了你一眼。走到她身边，决定要不要开口。"],
	])


## 供自动化穷举测试直接切入特定阶段，复用真实玩法与结算。
func jump_to_stage_for_test(target_stage: String) -> void:
	_close_active_overlay()
	_close_choices()
	dialogue.clear()
	ambient_player.stop()
	_morning_bridge_fx = null
	morning_bridge_t = 0.0
	dream_title_timer = 0.0
	dream_bang_ripple_t = 1.0
	mailbox_fold_t = 0.0
	_dialogue_zoom = 1.0
	_shake_t = 0.0
	_curtain_age = 99.0
	_pip_mode = ""
	_pip_t = 0.0
	if _ending_layer != null:
		_ending_layer.queue_free()
		_ending_layer = null
	match target_stage:
		"A03_investigate":
			stage = "A03_investigate"
			set_area(4, Vector2(246.0, 392.0))
		"A04_dream":
			_enter_a04_dream()
			dialogue.clear()
			_shake_t = 0.0
		"A05_ending":
			Act1Data.restore_overnight_snapshot()
			stage = "A05_ending"
			set_area(3, Vector2(360.0, 412.0))
	_refresh_hud()


func travel(next_area: int, at: Vector2, clip := "") -> void:
	if switching:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	if not clip.is_empty():
		_play_sfx(clip, -15.0)
	var tw := create_tween()
	tw.tween_property(self, "fade", 1.0, 0.16)
	await tw.finished
	set_area(next_area, at)
	var tw2 := create_tween()
	tw2.tween_property(self, "fade", 0.0, 0.18)
	await tw2.finished
	switching = false
	_on_area_entered()


func set_area(next_area: int, at: Vector2) -> void:
	area = next_area
	player = at
	velocity = Vector2.ZERO
	moving = false
	camera_center = _camera_target()
	if area == 2:
		var wind := Act1Data.load_sfx("river_wind")
		if wind != null and not ambient_player.playing:
			ambient_player.stream = wind
			ambient_player.volume_db = -18.0
			ambient_player.play()
	else:
		ambient_player.stop()
	_refresh_hud()
	_autosave()


func _on_area_entered() -> void:
	if area == 1 and not voice_lamp_lit:
		voice_lamp_lit = true
		voice_lamp_stomp_t = 1.0
		_play_sfx("tick", -14.0, 1.1)
		announce("楼道声控灯啪地亮了。沿街往东去老陈小卖部买盐。")
	_refresh_hud()


# ------------------------------------------------------------------ 交互点与碰撞
func current_points() -> Dictionary:
	match area:
		0:
			return {
				"mama": [Vector2(620, 344), "和妈妈说话"],
				"home_exit": [Vector2(170, 290), "下楼买盐"],
			}
		1:
			var pts := {
				"shop_enter": [Vector2(588, 292), "进老陈小卖部"],
			}
			if shop_done:
				if not amusement_checked:
					pts["fence_shadow"] = [Vector2(1196, 304), "停在围栏外细看黑影"]
				pts["to_bridge"] = [Vector2(1560, 388), "往镇东旧桥"]
			return pts
		2:
			return {
				"bridge_back": [Vector2(108, 340), "回夜色老街"],
				"xiaoman_bridge": [Vector2(560, 336), "靠近桥栏找小满"],
			}
		3:
			if stage == "A05_ending":
				return {
					"xiaoman_morning": [Vector2(520, 360), "走向门前的陈小满"],
				}
			return {
				"chen_counter": [Vector2(486, 326), "和柜台后的老陈说话"],
				"shop_exit": [Vector2(190, 446), "出小卖部找小满"],
			}
		4:
			var pts := {
				"trash_can": [Vector2(166, 330), "翻找客厅垃圾桶"],
				"xiaoman_living": [Vector2(252, 290), "和小满聊两句"],
				"table_cert": [Vector2(354, 396), "掀开桌布看获奖证书"],
				"table_photos": [Vector2(442, 396), "看玻璃下四阶段合影"],
				"desk_crack": [Vector2(616, 298), "查看书桌夹缝" if Act1Data.signup_piece_count() < 4 else "拼合四片报名表"],
				"desk_notice": [Vector2(746, 298), "查看桌角发黄旧纸"],
				"to_father_room": [Vector2(822, 296), "进入陈守业房间"],
				"go_home_rest": [Vector2(195, 448), "回老宅休息过夜"],
			}
			if TurnState.has_flag(Act1Data.FLAG_STATION_UNLOCKED):
				pts["to_station"] = [Vector2(740, 448), "前往老镇车站售票处"]
			return pts
		5:
			return {
				"back_living": [Vector2(156, 412), "回客厅"],
				"lockbox": [Vector2(448, 314), "查看床头柜铁盒"],
				"guitar": [Vector2(736, 314), "查看墙角旧吉他"],
			}
		6:
			return {
				"station_window": [Vector2(558, 304), "在售票窗口查离镇记录"],
				"station_back": [Vector2(188, 434), "回小卖部内宅"],
			}
		7:
			match dream_stage:
				0:
					return {
						"shoes": [Vector2(331, 392), "低头看磨破的胶鞋"],
						"desk": [Vector2(468, 336), "轻触被拍响的课桌"],
						"jacket": [Vector2(620, 346), "看拍肩的蓝夹克同学"],
						"dream_next": [Vector2(784, 418), "跑进窄巷"],
					}
				1:
					return {
						"cabbage": [Vector2(320, 386), "看墙根黑菜叶"],
						"mailbox": [Vector2(566, 360), "看邮筒前的复试通知"],
						"dream_next": [Vector2(784, 418), "继续往前走"],
					}
				_:
					return {
						"fare": [Vector2(290, 376), "看背琴出门的小满"],
						"strings": [Vector2(480, 306), "看夜里换弦纸条"],
						"tear_table": [Vector2(649, 306), "看白天签字与入夜撕表"],
						"dream_wake": [Vector2(784, 418), "从梦中醒来"],
					}
	return {}


func get_interactable_pos(id: String) -> Vector2:
	var pts := current_points()
	if pts.has(id):
		return pts[id][0]
	return Vector2.ZERO


func nearby() -> String:
	var pts := current_points()
	var best_id := ""
	var best_d := 76.0
	for k in pts.keys():
		var d := player.distance_to(pts[k][0] as Vector2)
		if d < best_d:
			best_d = d
			best_id = str(k)
	return best_id


func foot_rect(at: Vector2) -> Rect2:
	return Rect2(at.x - FOOT_HALF_W, at.y - FOOT_H, FOOT_HALF_W * 2.0, FOOT_H)


func can_walk(point: Vector2) -> bool:
	var bounds: Rect2
	var blocks: Array = []
	match area:
		0:
			bounds = Rect2(106, 268, 748, 214)
			blocks = [Rect2(342, 326, 144, 62)]
		1:
			bounds = Rect2(60, 278, 1560, 212)
		2:
			bounds = Rect2(64, 276, 832, 134)
		3:
			bounds = Rect2(114, 266, 732, 214) if stage != "A05_ending" else Rect2(100, 290, 760, 210)
			if stage != "A05_ending":
				blocks = [Rect2(316, 250, 344, 52)]
		4:
			bounds = Rect2(104, 266, 752, 216)
			blocks = [Rect2(318, 298, 158, 76)]
		5:
			bounds = Rect2(114, 266, 732, 214)
			blocks = [Rect2(174, 256, 198, 66)]
		6:
			bounds = Rect2(100, 276, 760, 206)
		7:
			bounds = Rect2(96, 280, 768, 200)
	var f := foot_rect(point)
	if not bounds.encloses(f):
		return false
	for b in blocks:
		if b is Rect2 and (b as Rect2).intersects(f):
			return false
	return true


# ------------------------------------------------------------------ 互动调度
func interact(id: String) -> void:
	if switching or stage == "A05_done" or active_overlay != null or choice_active:
		return
	velocity = Vector2.ZERO
	moving = false
	match id:
		# A01
		"mama":
			speak([["妈妈", "快去买包盐回来，锅里葱花都快糊啦！"]])
		"home_exit":
			stage = "A01_street"
			travel(1, Vector2(138, 378), "door_close")
		"shop_enter":
			if not slam_triggered:
				_trigger_shop_slam()
			else:
				stage = "A01_shop"
				travel(3, Vector2(280, 396), "hinge")
		"chen_counter":
			if not shop_done:
				_run_a01_shop_confrontation()
			else:
				speak([["陈守业", "……你要真碰见她，让她早点回家。"]])
		"shop_exit":
			if not shop_done:
				speak([["旁白", "先把柜台上的《出城记》和陈叔问清楚再走。"]])
			else:
				travel(1, Vector2(590, 350), "hinge")

		# A02
		"fence_shadow":
			amusement_checked = true
			shadow_glimpsed = true
			TurnState.set_flag(Act1Data.FLAG_AMUSEMENT_OBS, true)
			TurnState.set_flag(Act1Data.FLAG_GLIMPSED_SHADOW, true)
			TurnState.push_backlog("旧游乐园的黑影", "最后一盏路灯底下空无一人，围栏里只有旧秋千在暗处轻轻摇晃。")
			_play_sfx("hinge", -20.0, 1.45)
			speak(Act1Data.DLG_A02_AMUSEMENT_A)
		"to_bridge":
			if not amusement_checked and not TurnState.has_flag(Act1Data.FLAG_GLIMPSED_SHADOW):
				shadow_glimpsed = true
				TurnState.set_flag(Act1Data.FLAG_GLIMPSED_SHADOW, true)
				speak(Act1Data.DLG_A02_AMUSEMENT_B, func() -> void:
					stage = "A02_bridge"
					travel(2, Vector2(142, 344))
				)
			else:
				stage = "A02_bridge"
				travel(2, Vector2(142, 344))
		"bridge_back":
			travel(1, Vector2(1490, 388))
		"xiaoman_bridge":
			_run_a02_bridge_talk()

		# A03 / A03A / A03B 自由调查
		"xiaoman_living":
			if Act1Data.has_all_materials():
				speak([["陈小满", "看你跑前跑后忙了这么久……要是查得差不多了，先回老宅歇一晚，明早我在店门口等你。"]])
			else:
				speak([["陈小满", "《出城记》折角我又仔细抹平了。你帮我看看客厅、书桌和我爸屋里，要是找到那张报名表，告诉我他到底签没签。"]])
		"trash_can":
			_interact_trash_can()
		"desk_crack":
			_interact_desk_crack()
		"table_photos":
			_open_doc("photos")
		"table_cert":
			_open_doc("cert")
		"desk_notice":
			_open_doc("notice")
		"to_father_room":
			travel(5, Vector2(180, 404), "hinge")
		"back_living":
			travel(4, Vector2(780, 316), "hinge")
		"lockbox":
			_open_lockbox()
		"guitar":
			if not TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN):
				speak([["主角", "墙角盖着灰尘布的旧吉他。还不知道是谁的，先看看房间里别的东西吧。"]])
			else:
				_open_guitar_tuner()
		"to_station":
			travel(6, Vector2(226, 424), "stone")
		"station_back":
			travel(4, Vector2(730, 422), "stone")
		"station_window":
			_play_sfx("page", -14.0, 0.96)
			_open_doc("station")
		"go_home_rest":
			_prompt_overnight()

		# A04 陈守业的梦
		"shoes", "desk", "jacket", "cabbage", "mailbox", "fare", "strings", "tear_table":
			_inspect_dream_hotspot(id)
		"dream_next":
			dream_flashback = ""
			dream_stage += 1
			dream_title_stage = dream_stage
			dream_title_timer = 2.6
			dream_bang_ripple_t = 1.0
			dream_corridor_t = 1.0 if dream_stage == 1 else 0.0
			mailbox_fold_t = 0.0
			player = Vector2(180.0, 390.0)
			_play_sfx("tick", -15.0)
			speak([["陈守业（梦）", Act1Data.DREAM_SCENES[dream_stage]["monologue"]]])
			_refresh_hud()
		"dream_wake":
			dream_flashback = ""
			dream_title_timer = 0.0
			_enter_a05_morning()

		# A05 清早门前分支
		"xiaoman_morning":
			_run_a05_ending_choice()


func _trigger_shop_slam() -> void:
	if slam_triggered:
		return
	slam_triggered = true
	flee_progress = 0.0
	bell_swing = 1.0
	bottle_t = 0.0
	chen_picking = false
	_shake_t = 0.35
	_play_sfx("door_slam", -9.0, 1.0)
	_play_sfx("bottle_roll", -13.0, 1.0, footsteps)
	var hooks := {2: _on_slam_chen_pick, 3: _on_slam_chen_stand}
	speak([
		["旁白", "刚拐过弯靠近老陈小卖部，突然听见“哐当”一声摔门响！头顶黄铜门铃猛烈晃动起来。"],
		["旁白", "一个背着吉他的姑娘掠过门外，几张纸散落在地上，晚风把最上面一页掀过来露出《出城记》，一只汽水瓶骨碌碌滚到路边。"],
		["旁白", "老陈出来蹲下按页码一页一页把谱拾齐，手在写着标题的那一页停了半拍，才转身退回门内。"],
		Act1Data.DLG_A01_DOOR_OUTSIDE[0],
	], _on_slam_done, hooks)


func _on_slam_chen_pick() -> void:
	chen_picking = true
	_play_sfx("paper_rustle", -15.0, 0.96)


func _on_slam_chen_stand() -> void:
	chen_picking = false


func _on_slam_done() -> void:
	chen_picking = false
	announce("走近小卖部玻璃门按 [E] 进店问问")
	_refresh_hud()


func _run_a01_shop_confrontation() -> void:
	var lines: Array = Act1Data.DLG_A01_SHOP_PART1.duplicate(true)
	lines.append(["旁白", "你顺着门边低头一看，脚边还落着一页被风带进来的纸。你蹲下身拿起细看——手写简谱，页眉写着《出城记》，页码标着第 2 页。"])
	lines.append_array(Act1Data.DLG_A01_SHOP_PART2)
	var hooks := {
		1: _on_shop_crouch_inspect,
		2: _on_shop_hand_page,
		3: _on_shop_insert_page,
		4: _on_shop_hand_tremble,
		5: _on_shop_steady_page,
	}
	speak(lines, _show_a01_shop_choices, hooks)


func _on_shop_crouch_inspect() -> void:
	player_crouching = true
	show_score_closeup = true
	_play_sfx("paper_rustle", -14.0, 1.04)


func _on_shop_hand_page() -> void:
	player_crouching = false
	show_score_closeup = false
	score_picked = true


func _on_shop_insert_page() -> void:
	_play_sfx("paper_rustle", -14.0, 1.1)


func _on_shop_hand_tremble() -> void:
	score_slip = 1.0
	var tw := create_tween()
	tw.tween_property(self, "score_slip", 0.3, 0.45)


func _on_shop_steady_page() -> void:
	score_slip = 0.0


func _show_a01_shop_choices() -> void:
	player_crouching = false
	show_score_closeup = false
	score_slip = 0.0
	present_choices("面对柜台后沉默的老陈，你打算怎么做？", [
		{"text": "选项 A：先弯腰扶起地上的汽水瓶，等老陈开口", "cb": _on_a01_choice_a},
		{"text": "选项 B：直接问陈叔“你们吵什么了？”", "cb": _on_a01_choice_b},
	])


func _on_a01_choice_a() -> void:
	TurnState.set_flag(Act1Data.FLAG_SHOP_CHOICE, "A")
	bottle_upright = true
	_play_sfx("bottle_roll", -16.0, 1.25)
	_finish_a01_shop([
		["旁白", "你弯腰扶起滚在脚边的汽水瓶放正，静静等老陈开口。"],
		["陈守业", "（盯着店门外）你看见她往哪儿跑了吗？她非要去县里参加什么演艺比赛，我把报名表给她撕了。"],
	])


func _on_a01_choice_b() -> void:
	TurnState.set_flag(Act1Data.FLAG_SHOP_CHOICE, "B")
	_finish_a01_shop([
		["主角", "陈叔，你们爷俩刚才吵什么了？"],
		["陈守业", "她非要去县里参加比赛！我撕了她的报名表——我都是为了她好！"],
	])


func _finish_a01_shop(mid_lines: Array) -> void:
	shop_done = true
	score_picked = true
	TurnState.unlock_item("e_score")
	TurnState.unlock_item("e_scorebook")
	_play_pickup_fly("《出城记》", Vector2(480.0, 260.0))
	TurnState.push_backlog("《出城记》", "老陈按页码把散落的乐谱理得整整齐齐，主角替小满带出门去寻人。")
	var combined := mid_lines.duplicate(true)
	combined.append_array(Act1Data.DLG_A01_CONVERGE)
	speak(combined, func() -> void:
		stage = "A02_street"
		travel(1, Vector2(590, 352), "hinge")
		announce("沿老街往东走，去镇东旧桥找陈小满")
	)


func _run_a02_bridge_talk() -> void:
	river_focus = 0.0
	sitting_together = false
	_pip_mode = ""
	_pip_t = 0.0
	speak(Act1Data.DLG_A02_BRIDGE_OPEN, _show_a02_bridge_choices)


func _show_a02_bridge_choices() -> void:
	present_choices("河风吹过桥栏，小满正等着你的回答：", [
		{"text": "选项 A：“我不知道。”", "cb": _on_a02_choice_a},
		{"text": "选项 B：“刚转正，国庆就回来了。”", "cb": _on_a02_choice_b},
	])


func _on_a02_choice_a() -> void:
	TurnState.set_flag(Act1Data.FLAG_BRIDGE_CHOICE, "A")
	_finish_a02_bridge([
		["主角", "……我不知道。"],
		["旁白", "河风顶着沉默吹过来。你想起狼城三号线玻璃里的白光和变凉的外卖，最后没再往下说。"],
	])


func _on_a02_choice_b() -> void:
	TurnState.set_flag(Act1Data.FLAG_BRIDGE_CHOICE, "B")
	_finish_a02_bridge([
		["主角", "刚转正，国庆就回来了。"],
		["陈小满", "那你还想回去吗？"],
		["旁白", "你答不上来，镜头顺着两人的影子慢慢移到桥下漆黑流动的河水里。"],
	], {2: _on_bridge_river_focus})


func _on_bridge_river_focus() -> void:
	var tw := create_tween()
	tw.tween_property(self, "river_focus", 1.0, 0.55)


func _on_bridge_sit_together() -> void:
	sitting_together = true


func _finish_a02_bridge(mid_lines: Array, extra_hooks: Dictionary = {}) -> void:
	var combined := mid_lines.duplicate(true)
	var sit_idx := combined.size() + 1
	combined.append_array(Act1Data.DLG_A02_BRIDGE_END)
	var hooks := extra_hooks.duplicate()
	hooks[sit_idx] = _on_bridge_sit_together
	speak(combined, func() -> void:
		stage = "A02_night_score"
		_open_doc("scorebook")
	, hooks)


func _interact_trash_can() -> void:
	var next_piece := -1
	for i in [0, 1, 2]:
		if not Act1Data.signup_piece_collected(i):
			next_piece = i
			break
	if next_piece == -1:
		if Act1Data.signup_piece_count() == 4:
			_open_signup_puzzle()
		else:
			announce("垃圾桶里的三片已经捡完了（当前 3/4，差最后一片可开手记定位书桌）。")
		return
	var total := Act1Data.collect_signup_piece(next_piece)
	_play_sfx("paper_rustle", -13.0, 0.98 + float(next_piece) * 0.06)
	announce("在垃圾桶找到撕碎的纸片：报名表碎片 %d / 4" % total)
	if total == 3 and not Act1Data.signup_piece_collected(3):
		TurnState.push_backlog("报名表碎片", "已在客厅垃圾桶集齐 3/4 片报名表碎片，还缺最后一片（可打开手记定位书桌）。")
	if total == 4:
		_open_signup_puzzle()
	_refresh_hud()


func _interact_desk_crack() -> void:
	if not Act1Data.signup_piece_collected(3):
		var total := Act1Data.collect_signup_piece(3)
		_play_sfx("paper_rustle", -12.0, 1.05)
		announce("从书桌夹缝抽出最后一片：报名表碎片 %d / 4" % total)
		if total == 4:
			_open_signup_puzzle()
		_refresh_hud()
		return
	if Act1Data.signup_piece_count() == 4:
		_open_signup_puzzle()
	else:
		announce("书桌夹缝这片已经拿到了（当前 %d / 4），再去翻翻客厅垃圾桶。" % Act1Data.signup_piece_count())


func _prompt_overnight() -> void:
	var mc := Act1Data.material_count()
	var prompt_txt := "四份调查材料已经收齐（真相信封已装好）。现在回老宅休息过夜吗？" if mc == 4 else "还有线索可查（当前材料 %d / 4，未凑齐将无法合成真相信封）。要返回补查，还是现在就回房过夜？" % mc
	present_choices(prompt_txt, [
		{"text": "返回内宅继续调查补查", "cb": func() -> void: announce("继续在内宅与车站自由调查。")},
		{"text": "确认回房过夜（保存当前状态并入睡）", "cb": func() -> void: _enter_a04_dream()},
	])


func _inspect_dream_hotspot(id: String) -> void:
	dream_visited[id] = true
	if id == "desk":
		dream_flashback = ""
		dream_bang_ripple_t = 0.0
		_play_sfx("desk_bang", -12.0, 1.0)
		speak([["陈守业（梦）", "桌板被拍得咚咚直响，周围起哄的声音一浪盖过一浪，嗓子却像被堵住一样开不了口。"]], _clear_dream_flashback)
		return
	if id == "jacket":
		dream_bang_ripple_t = 0.0
	if id == "cabbage":
		dream_flashback = "cabbage"
	elif id == "mailbox":
		dream_flashback = "mailbox"
		mailbox_fold_t = 0.0
		var fold_tw := create_tween()
		fold_tw.tween_property(self, "mailbox_fold_t", 1.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_play_sfx("paper_rustle", -13.0, 0.92)
	else:
		dream_flashback = ""
	var scene_data: Dictionary = Act1Data.DREAM_SCENES[dream_stage]
	for h in scene_data["hotspots"]:
		if str(h["id"]) == id:
			if id != "mailbox":
				_play_sfx("page", -15.0)
			speak([["陈守业（梦）", str(h["text"])]], _clear_dream_flashback)
			return


func _clear_dream_flashback() -> void:
	dream_flashback = ""


func _run_a05_ending_choice() -> void:
	if TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS):
		present_choices("小满背着吉他正看着你。兜里装着那封写着“给小满”的真相信封：", [
			{"text": "把信递给小满", "cb": _on_a05_give_letter},
			{"text": "把信收起来", "cb": _on_a05_keep_letter},
		])
	else:
		present_choices("小满背着吉他正看着你（手头未合成真相信封）：", [
			{"text": "和小满说句话", "cb": _on_a05_keep_letter},
		])


func _on_a05_give_letter() -> void:
	_open_doc("letter")
	if active_overlay != null:
		active_overlay.closed.connect(_play_a05_branch.bind(true), CONNECT_ONE_SHOT)


func _on_a05_keep_letter() -> void:
	_play_a05_branch(false)


func _play_a05_branch(gave_letter: bool) -> void:
	var res := Act1Data.resolve_a05_branch(gave_letter)
	xiaoman_holding_letter = gave_letter and TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS)
	var ctw := create_tween()
	ctw.tween_property(self, "curtain_open", 1.0, 0.55)
	var lines: Array = (res["lines"] as Array).duplicate(true)
	lines.append_array([
		["旁白", "这个假期，小满最终还是留在老镇。至于以后会不会再次出发，谁也没有再追问。"],
		["旁白", "第一幕散场，日头渐渐升高。顺着老街回老宅的路上，还得绕过那座旧游乐园……"],
	])
	speak(lines, func() -> void:
		_finish_act1(res)
	)


func _finish_act1(res: Dictionary) -> void:
	stage = "A05_done"
	TurnState.set_flag("a1_completed", true)
	_refresh_hud()

	morning_bridge_t = 0.0
	_ending_layer = CanvasLayer.new()
	_ending_layer.layer = 45
	add_child(_ending_layer)

	# 0.85s 清晨日光空镜衔接层（金色晨光缓亮 + 上下电影黑边缓退）
	_morning_bridge_fx = Control.new()
	_morning_bridge_fx.size = Vector2(960, 600)
	_morning_bridge_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_morning_bridge_fx.draw.connect(_draw_morning_bridge_fx)
	_ending_layer.add_child(_morning_bridge_fx)

	var panel := Control.new()
	panel.size = Vector2(960, 600)
	panel.modulate.a = 0.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_layer.add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.055, 0.065, 0.96)
	bg.size = Vector2(960, 600)
	panel.add_child(bg)

	var ending_frame := Control.new()
	ending_frame.size = Vector2(960.0, 600.0)
	ending_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_frame.draw.connect(func() -> void:
		var card_r := Rect2(132.0, 68.0, 696.0, 434.0)
		ending_frame.draw_rect(card_r, Color(0.08, 0.11, 0.13, 0.92))
		ending_frame.draw_rect(card_r, Color(GOLD_DIM, 0.55), false, 1.4)
		ending_frame.draw_rect(card_r.grow(-6.0), Color(GOLD_DIM, 0.22), false, 1.0)
		UiChrome.draw_corner_flourishes(ending_frame, card_r, GOLD, 12.0, 1.8)
	)
	panel.add_child(ending_frame)

	var top_rule := ColorRect.new()
	top_rule.color = Color(GOLD_DIM, 0.48)
	top_rule.position = Vector2(180, 84)
	top_rule.size = Vector2(600, 1)
	panel.add_child(top_rule)

	var h1 := Styles.make_label("第一幕 完 · 清晨的街风还凉", 30, PAPER, 640, HORIZONTAL_ALIGNMENT_CENTER)
	h1.position = Vector2(160, 102)
	panel.add_child(h1)

	var branch_lbl := Styles.make_label(str(res.get("title", "")), 17, GOLD, 580, HORIZONTAL_ALIGNMENT_CENTER)
	branch_lbl.position = Vector2(190, 158)
	panel.add_child(branch_lbl)

	var stats_txt := "材料收集：%d / 4  ·  存折重读：%s  ·  递出信封：%s\n旧游乐园黑影观察：%s\n\n下一幕预告：B01 · 回家路上的游乐场（第二幕老周线已准备就绪）" % [
		Act1Data.material_count(),
		"已重读" if TurnState.has_flag(Act1Data.FLAG_REREAD_DONE) else "未重读",
		"已递出" if TurnState.has_flag(Act1Data.FLAG_LETTER_SHOWN) else "未递出",
		"停步细看（已记日志）" if TurnState.has_flag(Act1Data.FLAG_AMUSEMENT_OBS) else "余光瞥见",
	]
	var stats := Styles.make_label(stats_txt, 15, Color(PAPER, 0.88), 640, HORIZONTAL_ALIGNMENT_CENTER)
	stats.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	stats.position = Vector2(160, 212)
	panel.add_child(stats)
	stats.size = Vector2(640, 128)

	var focus_target: Button = null
	if ResourceLoader.exists("res://act2/act2.tscn"):
		var next_act2 := Styles.make_button("继续第二幕：白昼与提灯人（路过旧游乐场）", 16, 464, 48)
		next_act2.position = Vector2(248, 366)
		next_act2.add_theme_stylebox_override("normal", Styles.style(Color("#2a423a"), GOLD, 2, 5))
		next_act2.add_theme_stylebox_override("hover", Styles.style(Color("#355248"), Color("#fae09b"), 2, 5))
		next_act2.add_theme_stylebox_override("focus", Styles.style(Color("#355248"), Color("#fae09b"), 2, 5))
		next_act2.add_theme_color_override("font_color", Color("#fae7b8"))
		next_act2.pressed.connect(_go_to_act2)
		panel.add_child(next_act2)
		focus_target = next_act2

	var replay := Styles.make_button("重玩第一幕", 15, 196, 42)
	replay.position = Vector2(268, 434)
	replay.pressed.connect(_replay_act1)
	panel.add_child(replay)

	var back := Styles.make_button("回到标题", 15, 196, 42)
	back.position = Vector2(496, 434)
	back.pressed.connect(_return_to_title)
	panel.add_child(back)
	if focus_target == null:
		focus_target = back

	# 先静静保留 0.85s 清晨暖阳空镜，再淡入第一幕落幕幕布
	var bridge_tw := create_tween()
	bridge_tw.tween_property(self, "morning_bridge_t", 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bridge_tw.tween_callback(_reveal_ending_panel.bind(panel, focus_target))


func _draw_morning_bridge_fx() -> void:
	if _morning_bridge_fx == null:
		return
	var t: float = clampf(morning_bridge_t, 0.0, 1.0)
	# 清晨金色余晖在小卖部门前缓缓亮起
	var glow_a: float = sin(t * PI * 0.65) * 0.28
	_morning_bridge_fx.draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.98, 0.88, 0.64, glow_a))
	_morning_bridge_fx.draw_colored_polygon(PackedVector2Array([
		Vector2(620.0, 0.0), Vector2(960.0, 0.0), Vector2(640.0, 600.0), Vector2(280.0, 600.0),
	]), Color(1.0, 0.93, 0.72, glow_a * 0.65))
	# 柔和电影信箱边在空镜中顺滑舒展退去
	var bar_h: float = lerpf(22.0, 0.0, t)
	if bar_h > 0.5:
		_morning_bridge_fx.draw_rect(Rect2(0.0, 0.0, 960.0, bar_h), Color(0.03, 0.04, 0.06, 0.84 * (1.0 - t * 0.5)))
		_morning_bridge_fx.draw_rect(Rect2(0.0, 600.0 - bar_h, 960.0, bar_h), Color(0.03, 0.04, 0.06, 0.84 * (1.0 - t * 0.5)))


func _reveal_ending_panel(panel: Control, focus_target: Button) -> void:
	if is_instance_valid(panel):
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		UiChrome.animate_modal_open(panel, 0.24)
	if is_instance_valid(focus_target):
		focus_target.grab_focus()


func _go_to_act2() -> void:
	get_tree().change_scene_to_file("res://act2/act2.tscn")


func _replay_act1() -> void:
	Act1Data.reset_act1_state()
	get_tree().change_scene_to_file("res://act1/act1.tscn")


func _return_to_title() -> void:
	get_tree().change_scene_to_file("res://title/title.tscn")


# ------------------------------------------------------------------ 覆层管理（拼图 / 密码锁 / 调弦 / 文档查看）
func _close_active_overlay() -> void:
	if active_overlay != null and is_instance_valid(active_overlay):
		active_overlay.queue_free()
	active_overlay = null


func _attach_overlay(ctrl: Control) -> void:
	_close_active_overlay()
	active_overlay = ctrl
	_overlay_layer.add_child(ctrl)
	UiChrome.animate_modal_open(ctrl)


func _on_investigation_updated() -> void:
	var craft := Act1Data.sync_letter_state()
	if bool(craft.get("crafted_now", false)):
		_play_sfx("match_chime", -11.0, 1.0)
		_play_pickup_fly("真相信封", player)
		announce("四份材料全部集齐！背包已自动合成「真相信封（给小满）」。")
	elif bool(craft.get("updated_now", false)):
		_play_sfx("match_chime", -11.0, 1.12)
		_play_pickup_fly("信封更新", player)
		announce("同日对照完成！背包里同一封「真相信封」已自动补充对照内容。")
	_refresh_hud()
	_autosave()


func _open_signup_puzzle() -> void:
	var p: Control = SignupPuzzle.new()
	p.solved.connect(_on_investigation_updated)
	p.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)
	_attach_overlay(p)


func _open_lockbox() -> void:
	var p: Control = LockboxPuzzle.new()
	p.unlocked.connect(_on_investigation_updated)
	p.inspect_item_requested.connect(func(kind: String) -> void:
		match kind:
			"savings":
				_open_doc("passbook", Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE))
			"training":
				_open_doc("training")
			"ticket":
				_open_doc("ticket")
	)
	p.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)
	_attach_overlay(p)


func _open_guitar_tuner() -> void:
	var p: Control = GuitarPuzzle.new()
	p.tuned.connect(_on_investigation_updated)
	p.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)
	_attach_overlay(p)


func _open_doc(doc_mode: String, force_reread := false) -> void:
	var v: Control = DocViewer.new()
	_attach_overlay(v)
	v.open_mode(doc_mode, force_reread)
	v.state_changed.connect(_on_investigation_updated)
	v.reread_completed.connect(_on_investigation_updated)
	v.closed.connect(func() -> void:
		var was_scorebook := doc_mode == "scorebook" and stage == "A02_night_score"
		_close_active_overlay()
		_refresh_hud()
		if was_scorebook:
			_enter_a03_living()
	)


# ------------------------------------------------------------------ 物理移动与按键分发
func _physics_process(delta: float) -> void:
	if switching or stage == "A05_done" or active_overlay != null or choice_active or not dialogue.is_empty() or JournalUI.is_open():
		velocity = Vector2.ZERO
		moving = false
		return

	var axis := Vector2(
		Input.get_axis("ui_left", "ui_right") + (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0),
		Input.get_axis("ui_up", "ui_down") + (1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0)
	)
	if axis.length() > 1.0:
		axis = axis.normalized()

	var speed := 250.0 if Input.is_key_pressed(KEY_SHIFT) else 156.0
	var target_v := axis * speed
	velocity = velocity.move_toward(target_v, (1180.0 if axis.length() > 0.01 else 1350.0) * delta)
	moving = velocity.length() > 8.0
	if moving:
		direction = ProceduralArt.facing(velocity, direction)
		var step := velocity * delta
		var moved := Vector2.ZERO
		var nx := player + Vector2(step.x, 0.0)
		if can_walk(nx):
			player = nx
			moved.x = step.x
		var ny := player + Vector2(0.0, step.y)
		if can_walk(ny):
			player = ny
			moved.y = step.y
		var dist := moved.length()
		walk_distance += dist
		step_distance += dist
		if step_distance >= 44.0:
			step_distance = 0.0
			_play_sfx("stone" if area in [1, 2, 6] else "wood", -21.0, randf_range(0.92, 1.06), footsteps)

		# A01 拐弯触发摔门与小满掠过
		if area == 1 and stage == "A01_street" and not slam_triggered and player.x >= 355.0:
			_trigger_shop_slam()
		# A02 直接路过游乐园最后一盏路灯时：余光瞥见黑影闪退，实时轻提示不打断走位
		if area == 1 and stage == "A02_street" and not amusement_checked and not shadow_glimpsed and player.x >= 1225.0:
			shadow_glimpsed = true
			TurnState.set_flag(Act1Data.FLAG_GLIMPSED_SHADOW, true)
			TurnState.push_backlog("旧游乐园路灯余光", "直接经过最后一盏路灯时，余光似乎瞥见围栏边蹲着一团黑影——好像有什么东西……")
			announce("余光瞥见最后一盏路灯下……好像有什么东西？")


func _process(delta: float) -> void:
	elapsed += delta
	dialogue_clock += delta * 36.0
	if not dialogue.is_empty():
		_dialogue_open_t = minf(1.0, _dialogue_open_t + delta * 6.5)
	else:
		_dialogue_open_t = 0.0
	_obj_pulse_t = maxf(0.0, _obj_pulse_t - delta * 1.6)
	var cur_obj: String = objective()
	if cur_obj != _last_obj_text:
		_last_obj_text = cur_obj
		_obj_pulse_t = 1.0
	toast_time = maxf(0.0, toast_time - delta)
	if dream_title_timer > 0.0:
		dream_title_timer = maxf(0.0, dream_title_timer - delta)
	if dream_bang_ripple_t < 1.0:
		dream_bang_ripple_t = minf(1.0, dream_bang_ripple_t + delta * 0.78)
	if voice_lamp_stomp_t > 0.0:
		voice_lamp_stomp_t = maxf(0.0, voice_lamp_stomp_t - delta * 1.35)
	if dream_corridor_t > 0.0:
		dream_corridor_t = maxf(0.0, dream_corridor_t - delta * 2.15)
	if slam_triggered and flee_progress < 1.0:
		flee_progress = minf(1.0, flee_progress + delta * 0.72)
	if bell_swing > 0.0:
		bell_swing = maxf(0.0, bell_swing - delta * 0.42)
	if slam_triggered and bottle_t < 1.0:
		bottle_t = minf(1.0, bottle_t + delta * 0.85)
	if _morning_bridge_fx != null and is_instance_valid(_morning_bridge_fx):
		_morning_bridge_fx.queue_redraw()
	if _curtain_age < 10.0:
		_curtain_age += delta
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)

	if dialogue.is_empty():
		_pip_mode = ""
		_pip_t = 0.0
	else:
		if stage == "A01_kitchen" and kitchen_hair_focus and _pip_mode != "mama_hair":
			_pip_mode = "mama_hair"
			_pip_t = 0.0
		elif area == 2 and river_focus > 0.2 and _pip_mode != "bridge_strings":
			_pip_mode = "bridge_strings"
			_pip_t = 0.0
		if not _pip_mode.is_empty():
			_pip_t += delta

	var zoom_target: float = 1.032 if not dialogue.is_empty() else 1.0
	_dialogue_zoom = lerpf(_dialogue_zoom, zoom_target, 1.0 - exp(-7.5 * delta))
	if dialogue.is_empty() and absf(_dialogue_zoom - 1.0) < 0.0015:
		_dialogue_zoom = 1.0

	var shake_vec := Vector2.ZERO
	if _shake_t > 0.001:
		var shake_amp: float = (_shake_t / 0.35) * 5.2
		shake_vec = Vector2(sin(elapsed * 58.0) * shake_amp, cos(elapsed * 73.0) * shake_amp * 0.72)

	camera_center = camera_center.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	world.scale = Vector2(_dialogue_zoom, _dialogue_zoom)
	world.position = Vector2(480.0, 270.0) - camera_center * _dialogue_zoom + shake_vec
	world.queue_redraw()
	queue_redraw()


func _camera_target() -> Vector2:
	var sz: Vector2 = AREA_SIZES[area]
	var half: Vector2 = Vector2(480.0, 270.0) / maxf(1.0, _dialogue_zoom)
	var min_c := Vector2(minf(half.x, sz.x * 0.5), minf(half.y, sz.y * 0.5))
	var max_c := Vector2(maxf(sz.x - half.x, sz.x * 0.5), maxf(sz.y - half.y, sz.y * 0.5))
	var lead := ProceduralArt.facing_vector(direction) * CAM_LEAD
	return (player - Vector2(0.0, 40.0) + lead).clamp(min_c, max_c)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode

	if active_overlay != null:
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
		return

	if choice_active:
		if code == KEY_I:
			get_viewport().set_input_as_handled()
			return
		if code == KEY_1 and choice_buttons.size() >= 1:
			choice_buttons[0].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		elif code == KEY_2 and choice_buttons.size() >= 2:
			choice_buttons[1].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		elif code == KEY_3 and choice_buttons.size() >= 3:
			choice_buttons[2].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		elif code == KEY_4 and choice_buttons.size() >= 4:
			choice_buttons[3].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		elif code == KEY_ESCAPE and stage == "A03_investigate" and choice_prompt.contains("地点"):
			_close_choices()
			get_viewport().set_input_as_handled()
		return

	if switching or stage == "A05_done":
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
		return

	if not dialogue.is_empty():
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
			return
		if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			var line := str(dialogue[0][1])
			if int(dialogue_clock) < line.length():
				dialogue_clock = float(line.length())
			else:
				dialogue.pop_front()
				dialogue_clock = 0.0
				_dialogue_line_idx += 1
				if not dialogue.is_empty():
					_dialogue_open_t = 0.55
					_fire_dialogue_hook(_dialogue_line_idx)
				else:
					_pip_mode = ""
					_pip_t = 0.0
					var cb := dialogue_done
					dialogue_done = Callable()
					_dialogue_hooks.clear()
					if cb.is_valid():
						cb.call()
			get_viewport().set_input_as_handled()
		return

	if code == KEY_E:
		var id := nearby()
		if not id.is_empty():
			interact(id)
			get_viewport().set_input_as_handled()
	elif code == KEY_M and stage == "A03_investigate":
		_open_quick_map()
		get_viewport().set_input_as_handled()


func objective() -> String:
	match stage:
		"A01_kitchen":
			return "家里没盐了，从左侧门口下楼去老陈小卖部买盐"
		"A01_street":
			return "沿夜色老街向东走到老陈小卖部" if not slam_triggered else "走近老陈小卖部进店看看刚才发生了什么"
		"A01_shop":
			return "在柜台和老陈说话，看看《出城记》"
		"A02_street":
			return "沿老街往东去镇东旧桥找陈小满（路过旧游乐园可驻足观察）"
		"A02_bridge":
			return "走近桥栏边抱吉他的陈小满"
		"A02_night_score":
			return "夜里压平并查看《出城记》"
		"A03_investigate":
			if Act1Data.has_all_materials():
				if Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
					return "材料已收齐！可先点上方「存折 [可重读]」对照日期，或直接回老宅休息过夜"
				return "四份材料已收齐，回老宅休息过夜（也可去车站补查或重看物证）"
			return "查清这张报名表（材料 %d/4）：客厅、书桌与父亲房间自由开放" % Act1Data.material_count()
		"A04_dream":
			return "陈守业的梦（第一人称）：查看四周记忆片段后往前走"
		"A05_ending":
			return "清早小卖部外：走向背着吉他的陈小满"
	return "第一幕已完结"


func _draw_world() -> void:
	match area:
		0:
			Act1Art.draw_area_0_home(world, font, elapsed, {
				"kitchen_beat": kitchen_beat,
				"hair_focus": kitchen_hair_focus,
			})
		1:
			Act1Art.draw_area_1_night_street(world, font, elapsed, {
				"voice_lamp_lit": voice_lamp_lit,
				"voice_lamp_stomp_t": voice_lamp_stomp_t,
				"slam_triggered": slam_triggered,
				"flee_progress": flee_progress,
				"bell_swing": bell_swing,
				"bottle_t": bottle_t,
				"chen_picking": chen_picking,
				"shop_done": shop_done,
				"amusement_checked": amusement_checked,
				"shadow_glimpsed": shadow_glimpsed,
			})
		2:
			Act1Art.draw_area_2_bridge(world, font, elapsed, {
				"river_focus": river_focus,
				"sitting_together": sitting_together,
			})
		3:
			Act1Art.draw_area_3_shop_front(world, font, (stage == "A05_ending" or stage == "A05_done"), TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS), {
				"score_picked": score_picked,
				"score_slip": score_slip,
				"bottle_upright": bottle_upright,
				"show_score_closeup": show_score_closeup,
				"curtain_open": curtain_open,
				"xiaoman_holding_letter": xiaoman_holding_letter,
				"elapsed": elapsed,
			})
		4:
			Act1Art.draw_area_4_living(world, font, elapsed, {
				"xiaoman_present": true,
			})
		5:
			Act1Art.draw_area_5_father_room(world, font, {
				"elapsed": elapsed,
			})
		6:
			Act1Art.draw_area_6_station(world, font)
		7:
			Act1Art.draw_area_7_dream(world, font, dream_stage, elapsed, dream_visited, {
				"flashback": dream_flashback,
				"bang_ripple_t": dream_bang_ripple_t,
				"corridor_t": dream_corridor_t,
				"mailbox_fold_t": mailbox_fold_t,
			})

	_draw_active_speaker_halo()

	var actor_tag := "陈守业（我）" if stage == "A04_dream" else ""
	if not actor_tag.is_empty():
		Act1Art.draw_npc(world, font, player, actor_tag, Color("#4c6463"), Color("#2a2624"), {"height": 96.0, "highlight": true})
	elif area == 2 and sitting_together:
		pass # 桥栏并肩坐姿已由 draw_area_2_bridge 统一绘制
	elif player_crouching:
		Act1Art.draw_crouching_player(world, font, player, direction, {
			"holding_page": show_score_closeup,
			"show_tag": false,
		})
	else:
		ProceduralArt.draw_player(world, font, player, direction, 98.0, walk_distance, moving, false, false, false)


func _draw_active_speaker_halo() -> void:
	if dialogue.is_empty():
		return
	var row: Array = dialogue[0] as Array
	if row.is_empty():
		return
	var spk: String = str(row[0]).strip_edges()
	if spk.is_empty() or spk == "旁白":
		return
	if spk == "我" or spk.begins_with("我") or spk == "主角":
		var self_foot: Vector2 = Vector2(578.0, 274.0) if (area == 2 and sitting_together) else player
		UiChrome.draw_speaker_halo(world, self_foot, elapsed, UiChrome.SAGE)
	elif spk == "陈守业（梦）":
		UiChrome.draw_speaker_halo(world, player, elapsed, GOLD)
	elif spk == "妈妈" and area == 0:
		var mama_foot: Vector2 = Vector2(236.0, 304.0) if kitchen_beat == 0 else Vector2(636.0, 304.0)
		UiChrome.draw_speaker_halo(world, mama_foot, elapsed, GOLD)
	elif spk == "陈守业" and area == 3:
		var is_morning_shop: bool = (stage == "A05_ending" or stage == "A05_done")
		var chen_foot: Vector2 = Vector2(lerpf(480.0, 488.0, curtain_open), lerpf(256.0, 270.0, curtain_open)) if is_morning_shop else Vector2(486.0, 304.0)
		UiChrome.draw_speaker_halo(world, chen_foot, elapsed, GOLD)
	elif spk == "陈小满":
		if area == 2:
			var xm_bridge_foot: Vector2 = Vector2(618.0, 274.0) if sitting_together else Vector2(620.0, 294.0)
			UiChrome.draw_speaker_halo(world, xm_bridge_foot, elapsed, GOLD)
		elif area == 3:
			UiChrome.draw_speaker_halo(world, Vector2(546.0, 322.0), elapsed, GOLD)
		elif area == 4:
			UiChrome.draw_speaker_halo(world, Vector2(252.0, 242.0), elapsed, GOLD)


func _draw() -> void:
	if font == null or stage == "A05_done":
		return
	if stage == "A04_dream":
		Act1Art.draw_dream_framing(self, font, dream_stage, elapsed, dream_title_timer, dream_title_stage, dream_flashback)
	if not dialogue.is_empty():
		UiChrome.draw_dialogue_cinematic_bars(self, _dialogue_open_t)

	var pts: Dictionary = current_points()
	var id: String = ""
	var nearby_tip: String = ""
	if dialogue.is_empty() and not switching and active_overlay == null and not choice_active:
		id = nearby()
		if not id.is_empty() and pts.has(id):
			nearby_tip = str(pts[id][1])
	var controls_arr: Array = [["WASD", "移动"], ["Shift", "快走"], ["E", "互动"], ["M", "地点切换"], ["I", "手记"]] if stage == "A03_investigate" else [["WASD", "移动"], ["Shift", "快走"], ["E", "互动"], ["I", "手记"]]
	UiChrome.draw_bottom_hud(self, font, objective(), controls_arr, nearby_tip, elapsed, _obj_pulse_t)

	if not dialogue.is_empty() and not _pip_mode.is_empty():
		Act1Art.draw_act1_pip(self, font, _pip_mode, _pip_t, elapsed)
	var curtain_vis: bool = _curtain_age < 2.8 and _pip_mode.is_empty() and stage != "A04_dream" and not _curtain_title.is_empty()
	if curtain_vis:
		UiChrome.draw_chapter_curtain(self, font, _curtain_tag, _curtain_title, _curtain_sub, _curtain_age)

	if not dialogue.is_empty():
		UiChrome.draw_dialogue_box(self, font, str(dialogue[0][0]), str(dialogue[0][1]), int(dialogue_clock), dialogue.size(), elapsed, _dialogue_open_t)
	elif not switching and active_overlay == null and not choice_active:
		var guide: String = _current_guide_id()
		if not guide.is_empty() and guide != id and pts.has(guide):
			var guide_screen_pt: Vector2 = world.position + (pts[guide][0] as Vector2) * _dialogue_zoom
			UiChrome.draw_guide_marker(self, guide_screen_pt, elapsed)
		if not id.is_empty() and pts.has(id):
			var interact_screen_pt: Vector2 = world.position + (pts[id][0] as Vector2) * _dialogue_zoom
			UiChrome.draw_interact_prompt(self, font, interact_screen_pt, str(pts[id][1]), elapsed)
		if toast_time > 0.0 and not curtain_vis:
			UiChrome.draw_toast(self, font, toast, toast_time, 4.2, elapsed)

	if fade > 0.0:
		var fade_col: Color = Color(0.09, 0.06, 0.05, fade) if _opening_fade_warm else Color(0.035, 0.045, 0.05, fade)
		draw_rect(Rect2(0, 0, 960, 600), fade_col)


func _current_guide_id() -> String:
	match stage:
		"A01_kitchen": return "home_exit"
		"A01_street": return "shop_enter"
		"A01_shop": return "chen_counter" if not shop_done else "shop_exit"
		"A02_street": return "to_bridge"
		"A02_bridge": return "xiaoman_bridge"
		"A03_investigate":
			if area == 4 and str(TurnState.get_flag(Act1Data.FLAG_TRACE_TARGET, "")) == "desk":
				return "desk_crack"
			if area == 4 and Act1Data.has_all_materials():
				return "go_home_rest"
			return ""
		"A04_dream": return "dream_next" if dream_stage < 2 else "dream_wake"
		"A05_ending": return "xiaoman_morning"
	return ""
