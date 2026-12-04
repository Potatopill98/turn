extends Node2D

## 第二幕「白昼与提灯人」（B01 ~ B05，老周线）完整可玩俯视角主控（100% 程序化 2D + 中文标注，零旧 PNG）。
## 严格遵守策划案 8 条红线：
## 1) 白天不可跳过  2) 记录本昼夜权限隔离  3) 路灯全亮后才开放镜面与发夹  4) 警示牌须折光照亮
## 5) 夜间双路线不互斥无追丢  6) 两结局互斥选定即锁定  7) 全解谜无惩罚可重置  8) 不强制全收集

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const AnimFx = preload("res://world/anim_fx.gd")
const Styles = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act2Data = preload("res://act2/act2_data.gd")
const Act2Art = preload("res://act2/act2_art.gd")
const DreamArt = preload("res://town/hometown_art.gd")
const DreamStory = preload("res://town/hometown_dialogue.gd")
const LogbookViewer = preload("res://act2/viewer_logbook.gd")
const CircuitPuzzle = preload("res://act2/puzzle_circuit.gd")
const MirrorPuzzle = preload("res://act2/puzzle_mirrors.gd")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM

const FOOT_HALF_W := 10.0
const FOOT_H := 8.0
const CAM_LEAD := 24.0

# 0: 主角老宅卧室（夜间闻声出门 B02 开场, 960x540）
# 1: 游乐场与周边老街（1480x560，贯穿 B01 白天 / B02 暗夜 / B03 通电 / B04 折光 / B05 收束）
const AREA_SIZES := [
	Vector2(960.0, 540.0),
	Vector2(1480.0, 560.0),
]

const ZHOU_PATROL_WAYPOINTS: Array[Vector2] = [
	Vector2(342.0, 274.0),
	Vector2(630.0, 278.0),
	Vector2(618.0, 224.0),
	Vector2(920.0, 232.0),
	Vector2(1010.0, 350.0),
]

var area: int = 1
var stage: String = Act2Data.STAGE_B01_DAY
var time_mode: String = "day" # "day" / "night" / "ending_a_dawn" / "ending_b_focus"
var lit_mask: int = 0 # bit 0..3 -> 4 盏路灯

var player := Vector2(180.0, 388.0)
var velocity := Vector2.ZERO
var direction: int = 2
var walk_distance: float = 0.0
var step_distance: float = 0.0
var moving: bool = false
var camera_center := Vector2(480.0, 280.0)
var arrival_zoom: float = 1.0
var elapsed: float = 0.0
var fade: float = 0.0
var switching: bool = false

# 演出状态
var kid_bike_t: float = 0.0
var kid_cooldown: float = 4.0
var bedroom_clink_timer: float = 1.1
var near_window_ratio: float = 0.0
var bed_sway_weight: float = 0.0
var window_glint_t: float = 0.0
var dusk_transition_t: float = 0.0
var route_a_peek: bool = false
var route_a_pip_active: bool = false
var route_a_pip_t: float = 0.0
var route_b_peek: bool = false
var route_b_focus_active: bool = false
var route_b_focus: float = 0.0
var zhou_pos := Vector2(360.0, 290.0)
var zhou_action: String = "crouch_parts"
var zhou_arm_lift: float = 0.0
var zhou_turn_away: float = 0.0
var zhou_turn_away_timer: float = 0.0
var zhou_reveal_t: float = 1.0
var zhou_ritual_clock: float = 0.0
var zhou_ritual_step: int = 0
var zhou_patrol_idx: int = 0
var zhou_patrol_pause: float = 0.0
var lamp_cascade_t: float = 10.0
var _cascade_sfx_step: int = 4
var sign_placed_by_zhou: bool = false
var zhou_dream_stage := -1
var b05_empty_hold_active: bool = false
var b05_empty_hold_t: float = 0.0
var b05_empty_hold_duration: float = 0.85
var b05_pending_ending: Dictionary = {}

# 对话 / 选择 / 提示
var dialogue: Array = []
var dialogue_clock: float = 0.0
var dialogue_done := Callable()
var _dialogue_line_idx: int = 0
var _dialogue_hooks: Dictionary = {}
var _dialogue_open_t: float = 1.0
var _dialogue_zoom: float = 1.0
var _curtain_tag: String = ""
var _curtain_title: String = ""
var _curtain_sub: String = ""
var _curtain_age: float = 99.0
var _pip_mode: String = ""
var _pip_t: float = 0.0
var _last_obj_text: String = ""
var _obj_pulse_t: float = 0.0
var choice_active: bool = false
var choice_prompt: String = ""
var choice_options: Array = []
var toast: String = ""
var toast_time: float = 0.0

# 节点层级
var world := Node2D.new()
var footsteps := AudioStreamPlayer.new()
var sfx_player := AudioStreamPlayer.new()
var ambient_player := AudioStreamPlayer.new()
var fx: AnimFx = null

var _hud_layer: CanvasLayer
var _area_label: Label
var _progress_label: Label
var _logbook_btn: Button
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

	if TurnState.current_act != "A2" or str(TurnState.get_flag(Act2Data.FLAG_STAGE, "")).is_empty():
		Act2Data.reset_act2_state()
	else:
		TurnState.set_flag(Act2Data.FLAG_PROCEDURAL, true)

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

	var saved := TurnState.consume_pending_restore("res://act2/act2.tscn")
	if not saved.is_empty():
		_apply_saved_state(saved)
		return

	_enter_b01_daytime()


func _exit_tree() -> void:
	if JournalUI != null and JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.disconnect(_on_journal_inspect)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var root := Control.new()
	root.size = Vector2(960.0, 46.0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	var bar := ColorRect.new()
	bar.color = Color(0.08, 0.11, 0.12, 0.88)
	bar.size = Vector2(960.0, 44.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)

	var line := ColorRect.new()
	line.color = Color(GOLD_DIM, 0.45)
	line.position = Vector2(0.0, 43.0)
	line.size = Vector2(960.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)

	_area_label = Styles.make_label("第二幕 · 白天游乐场", 16, PAPER, 260.0)
	_area_label.position = Vector2(16.0, 11.0)
	root.add_child(_area_label)

	_progress_label = Styles.make_label("", 13, GOLD, 260.0, HORIZONTAL_ALIGNMENT_CENTER)
	_progress_label.position = Vector2(288.0, 13.0)
	root.add_child(_progress_label)

	_logbook_btn = Styles.make_button("维修记录本", 12, 132.0, 28.0)
	_logbook_btn.position = Vector2(704.0, 8.0)
	_logbook_btn.focus_mode = Control.FOCUS_NONE
	_logbook_btn.pressed.connect(func() -> void:
		if _can_open_shortcut():
			_open_logbook_smart()
	)
	root.add_child(_logbook_btn)

	_journal_btn = Styles.make_button("手记  I", 13, 96.0, 28.0)
	_journal_btn.position = Vector2(846.0, 8.0)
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
	_choice_root.size = Vector2(960.0, 600.0)
	_choice_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_layer.add_child(_choice_root)


func _can_open_shortcut() -> bool:
	return not switching and stage != Act2Data.STAGE_B05_DONE and dialogue.is_empty() and not choice_active and active_overlay == null


func lit_lamp_count() -> int:
	var c := 0
	for i in 4:
		if (lit_mask & (1 << i)) != 0:
			c += 1
	return c


func _refresh_hud() -> void:
	if _hud_layer == null:
		return
	_hud_layer.visible = (stage != Act2Data.STAGE_B05_DONE) and not b05_empty_hold_active
	if area == 0:
		_area_label.text = "第二幕 · 老宅卧室（夜）"
	else:
		match time_mode:
			"day":
				_area_label.text = "第二幕 · 白天游乐场"
			"ending_a_dawn":
				_area_label.text = "第二幕 · 晨光游乐场"
			"ending_b_focus":
				_area_label.text = "第二幕 · 路灯下的游乐场"
			_:
				_area_label.text = "第二幕 · 亮灯的老街游乐场" if lit_lamp_count() >= 4 else "第二幕 · 夜色游乐场"

	var knows_log := TurnState.knows_item("e_logbook")
	_logbook_btn.visible = knows_log and stage != Act2Data.STAGE_B05_DONE
	if _logbook_btn.visible:
		if Act2Data.can_read_logbook_full() and not TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ):
			_logbook_btn.text = "记录本 [借光重读]"
			_logbook_btn.add_theme_stylebox_override("normal", Styles.style(Color("#544324"), GOLD, 2, 4))
		elif TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ):
			_logbook_btn.text = "记录本 [已读全本]"
			_logbook_btn.add_theme_stylebox_override("normal", Styles.style(Color("#273b30"), Color("#86bd84"), 1, 4))
		else:
			_logbook_btn.text = "维修记录本"
			_logbook_btn.add_theme_stylebox_override("normal", Styles.style(Styles.INK_SOFT, GOLD_DIM, 1, 4))

	match stage:
		Act2Data.STAGE_B01_DAY:
			_progress_label.text = "B01 · 白昼游乐场"
		Act2Data.STAGE_B02_BEDROOM:
			_progress_label.text = "B02 · 夜里闻声出门"
		Act2Data.STAGE_B02_NIGHT_OBSERVE:
			_progress_label.text = "B02 · 提灯夜巡 · 路灯 %d/4" % lit_lamp_count()
		Act2Data.STAGE_B03_CIRCUIT:
			_progress_label.text = "B03 · 通电老街 · 路灯 %d/4" % lit_lamp_count()
		Act2Data.STAGE_B04_MIRRORS:
			var m_tag := "已拿镜面" if TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN) else "工具棚已亮"
			_progress_label.text = "B04 · 歪角折光（%s）" % m_tag
		Act2Data.STAGE_B05_CHOICE:
			_progress_label.text = "B05 · 说还是不说"

	TurnState.set_flag(Act2Data.FLAG_STAGE, stage)
	TurnState.set_flag(Act2Data.FLAG_OBJECTIVE, objective())


func _apply_saved_state(saved: Dictionary) -> void:
	_pip_mode = ""
	_pip_t = 0.0
	_curtain_age = 99.0
	_dialogue_zoom = 1.0
	stage = str(saved.get("stage", Act2Data.STAGE_B01_DAY))
	time_mode = str(saved.get("time_mode", "day"))
	lit_mask = int(saved.get("lit_mask", 0))
	route_a_peek = bool(saved.get("route_a_peek", false))
	route_b_peek = bool(saved.get("route_b_peek", false))
	sign_placed_by_zhou = bool(saved.get("sign_placed_by_zhou", false))
	var saved_area := clampi(int(saved.get("area", 1)), 0, AREA_SIZES.size() - 1)
	var px := float(saved.get("px", 180.0))
	var py := float(saved.get("py", 388.0))
	set_area(saved_area, Vector2(px, py))
	_sync_zhou_for_stage()
	_sync_ambient_audio()
	_refresh_hud()
	announce("已恢复上次进度：" + _area_label.text)


func _autosave() -> void:
	if stage == Act2Data.STAGE_B05_DONE:
		return
	var summary := "%s" % (_area_label.text if _area_label != null else "第二幕 · 白昼与提灯人")
	TurnState.save_progress("res://act2/act2.tscn", summary, {
		"stage": stage,
		"area": area,
		"time_mode": time_mode,
		"lit_mask": lit_mask,
		"px": player.x,
		"py": player.y,
		"route_a_peek": route_a_peek,
		"route_b_peek": route_b_peek,
		"sign_placed_by_zhou": sign_placed_by_zhou,
	})


func _play_pickup_fly(short_tag: String, world_pos: Vector2) -> void:
	if fx == null or _journal_btn == null:
		return
	var from_screen := world.position + world_pos
	fx.play_pickup(from_screen, short_tag, _journal_btn, Callable())


func _play_sfx(clip: String, db := -14.0, pitch := 1.0, channel: AudioStreamPlayer = null) -> void:
	var st := Act2Data.load_sfx(clip)
	if st == null:
		return
	var target := channel if channel != null else sfx_player
	target.stream = st
	target.volume_db = db
	target.pitch_scale = pitch
	target.play()


func _sync_ambient_audio() -> void:
	# 声音与光亮度同步曲线：白天轻孩童风声 / 暗夜极静 / 通电后虫鸣渐起 / 警示牌显影瞬间抽空！
	if stage == Act2Data.STAGE_B05_DONE:
		ambient_player.stop()
		return
	if area == 1 and time_mode == "day":
		var clip := Act2Data.load_sfx("day_kids")
		if clip != null:
			if ambient_player.stream != clip or not ambient_player.playing:
				ambient_player.stream = clip
				ambient_player.volume_db = -23.0
				ambient_player.play()
	elif area == 1 and time_mode == "night" and lit_lamp_count() >= 4 and not TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED):
		var cr := Act2Data.load_sfx("night_crickets")
		if cr != null:
			if ambient_player.stream != cr or not ambient_player.playing:
				ambient_player.stream = cr
				ambient_player.volume_db = -17.0
				ambient_player.play()
	else:
		ambient_player.stop()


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
		var line_text: String = str(row[1])
		if not line_text.is_empty():
			TurnState.push_backlog(str(row[0]), line_text)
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
	dim.size = Vector2(960.0, 600.0)
	_choice_root.add_child(dim)

	var box_h := 128.0 + float(options.size()) * 58.0
	var box_y := (600.0 - box_h) * 0.5
	var box := ColorRect.new()
	box.color = Color("#1b2326")
	box.position = Vector2(170.0, box_y)
	box.size = Vector2(620.0, box_h)
	_choice_root.add_child(box)

	var border := ColorRect.new()
	border.color = GOLD
	border.position = Vector2(170.0, box_y)
	border.size = Vector2(620.0, 2.0)
	_choice_root.add_child(border)

	var card_rect := Rect2(170.0, box_y, 620.0, box_h)
	var flourish_ctrl := Control.new()
	flourish_ctrl.size = Vector2(960.0, 600.0)
	flourish_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flourish_ctrl.draw.connect(func() -> void:
		flourish_ctrl.draw_rect(card_rect, Color(GOLD_DIM, 0.36), false, 1.0)
		UiChrome.draw_corner_flourishes(flourish_ctrl, card_rect, GOLD, 10.0, 1.8)
	)
	_choice_root.add_child(flourish_ctrl)

	var header := Styles.make_label(prompt, 16, GOLD, 560.0)
	header.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	header.position = Vector2(200.0, box_y + 22.0)
	_choice_root.add_child(header)
	header.size = Vector2(560.0, 52.0)

	for i in options.size():
		var opt: Dictionary = options[i]
		var btn := Styles.make_button("[%d]  %s" % [i + 1, str(opt["text"])], 15, 560.0, 46.0)
		btn.position = Vector2(200.0, box_y + 84.0 + float(i) * 56.0)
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


func _trigger_curtain(tag: String, title_text: String, sub: String = "") -> void:
	_curtain_tag = tag
	_curtain_title = title_text
	_curtain_sub = sub
	_curtain_age = 0.0


# ------------------------------------------------------------------ 阶段入口与流转
func _enter_b01_daytime() -> void:
	stage = Act2Data.STAGE_B01_DAY
	time_mode = "day"
	lit_mask = 0
	TurnState.set_flag(Act2Data.FLAG_DAY_VISITED, true)
	set_area(1, Vector2(168.0, 392.0))
	direction = 2
	zhou_pos = Vector2(360.0, 290.0)
	zhou_action = "crouch_parts"
	_trigger_curtain("第 二 幕", "白昼与提灯人", "午后路过生锈的旧游乐场")
	# 远景轻微推近，将秋千、路灯与蹲着的老周一同框进画面
	arrival_zoom = 0.92
	var ztw := create_tween()
	ztw.tween_property(self, "arrival_zoom", 1.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	kid_bike_t = 0.05
	_sync_ambient_audio()
	_refresh_hud()
	speak(Act2Data.DLG_B01_ARRIVE, func() -> void:
		announce("白天游乐场自由探查（不强制查全，随时可从左侧小路回家）")
		_refresh_hud()
		_autosave()
	)


func _transition_day_to_night_bedroom() -> void:
	# 策划案 3.1.7：不用生硬读条，黄昏琥珀 → 暮紫 → 深夜靛蓝柔和过渡至夜里卧房（总时长 <= 0.90s）
	if switching:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	ambient_player.stop()
	dusk_transition_t = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "dusk_transition_t", 1.0, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "fade", 1.0, 0.22).set_delay(0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	dusk_transition_t = 0.0
	stage = Act2Data.STAGE_B02_BEDROOM
	time_mode = "night"
	bed_sway_weight = 1.0
	window_glint_t = 1.0
	set_area(0, Vector2(280.0, 324.0))
	direction = 2
	bedroom_clink_timer = 0.55
	var tw2 := create_tween()
	tw2.tween_property(self, "fade", 0.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw2.finished
	switching = false
	window_glint_t = 1.0
	_play_sfx("metal_clink", -20.0, 0.96)
	speak(Act2Data.DLG_B02_BEDROOM, func() -> void:
		announce("靠近右侧窗户听清方位，或直接从门口出门去游乐场")
		_refresh_hud()
		_autosave()
	)


func _enter_b02_night_playground() -> void:
	stage = Act2Data.STAGE_B02_NIGHT_OBSERVE
	time_mode = "night"
	zhou_patrol_idx = 1
	zhou_pos = ZHOU_PATROL_WAYPOINTS[1]
	zhou_action = "touch_swing"
	_trigger_curtain("第二幕 · 暗夜", "提灯夜巡", "黑夜里准时响起的金属工具声")
	travel(1, Vector2(158.0, 392.0), "door_close")
	announce("游乐场漆黑一片，远处只有一点暖黄提灯光。可在墙后或围栏边观察老周。")


func _sync_zhou_for_stage() -> void:
	match stage:
		Act2Data.STAGE_B01_DAY:
			zhou_pos = Vector2(360.0, 290.0)
			zhou_action = "crouch_parts"
		Act2Data.STAGE_B02_NIGHT_OBSERVE, Act2Data.STAGE_B03_CIRCUIT:
			zhou_pos = ZHOU_PATROL_WAYPOINTS[zhou_patrol_idx % ZHOU_PATROL_WAYPOINTS.size()]
			zhou_action = "walk"
		Act2Data.STAGE_B04_MIRRORS:
			zhou_pos = Vector2(626.0, 326.0)
			zhou_action = "look_up"
		Act2Data.STAGE_B05_CHOICE:
			zhou_pos = Vector2(626.0, 326.0)
			zhou_action = "turn_screw"
		Act2Data.STAGE_B05_DONE:
			if time_mode == "ending_a_dawn":
				zhou_pos = Vector2(376.0, 304.0)
				zhou_action = "sit_corner"
			else:
				zhou_pos = Vector2(626.0, 326.0)
				zhou_action = "turn_screw"


func jump_to_stage_for_test(target_stage: String) -> void:
	_close_active_overlay()
	_close_choices()
	dialogue.clear()
	_pip_mode = ""
	_pip_t = 0.0
	_curtain_age = 99.0
	_dialogue_zoom = 1.0
	ambient_player.stop()
	dusk_transition_t = 0.0
	bed_sway_weight = 1.0 if target_stage == Act2Data.STAGE_B02_BEDROOM else 0.0
	window_glint_t = 0.0
	route_a_pip_active = false
	route_a_pip_t = 0.0
	route_b_focus_active = false
	route_b_focus = 0.0
	zhou_turn_away = 0.0
	zhou_turn_away_timer = 0.0
	zhou_ritual_clock = 0.0
	zhou_ritual_step = 0
	lamp_cascade_t = 10.0
	_cascade_sfx_step = 4
	b05_empty_hold_active = false
	b05_empty_hold_t = 0.0
	b05_pending_ending = {}
	if _ending_layer != null:
		_ending_layer.queue_free()
		_ending_layer = null
	match target_stage:
		Act2Data.STAGE_B01_DAY:
			stage = Act2Data.STAGE_B01_DAY
			time_mode = "day"
			lit_mask = 0
			set_area(1, Vector2(168.0, 392.0))
		Act2Data.STAGE_B02_BEDROOM:
			stage = Act2Data.STAGE_B02_BEDROOM
			time_mode = "night"
			set_area(0, Vector2(280.0, 324.0))
		Act2Data.STAGE_B02_NIGHT_OBSERVE:
			stage = Act2Data.STAGE_B02_NIGHT_OBSERVE
			time_mode = "night"
			lit_mask = 0
			set_area(1, Vector2(158.0, 392.0))
		Act2Data.STAGE_B03_CIRCUIT:
			stage = Act2Data.STAGE_B03_CIRCUIT
			time_mode = "night"
			set_area(1, Vector2(980.0, 396.0))
		Act2Data.STAGE_B04_MIRRORS:
			stage = Act2Data.STAGE_B04_MIRRORS
			time_mode = "night"
			lit_mask = 15
			TurnState.set_flag(Act2Data.FLAG_CIRCUIT_SOLVED, true)
			set_area(1, Vector2(960.0, 340.0))
		Act2Data.STAGE_B05_CHOICE:
			stage = Act2Data.STAGE_B05_CHOICE
			time_mode = "night"
			lit_mask = 15
			TurnState.set_flag(Act2Data.FLAG_CIRCUIT_SOLVED, true)
			TurnState.set_flag(Act2Data.FLAG_MIRRORS_TAKEN, true)
			TurnState.set_flag(Act2Data.FLAG_SIGN_ILLUMINATED, true)
			set_area(1, Vector2(560.0, 376.0))
	_sync_zhou_for_stage()
	_sync_ambient_audio()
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
	tw.tween_property(self, "fade", 1.0, 0.18)
	await tw.finished
	set_area(next_area, at)
	var tw2 := create_tween()
	tw2.tween_property(self, "fade", 0.0, 0.22)
	await tw2.finished
	switching = false
	_sync_ambient_audio()
	_refresh_hud()


func set_area(next_area: int, at: Vector2) -> void:
	area = next_area
	player = at
	velocity = Vector2.ZERO
	moving = false
	camera_center = _camera_target()
	_sync_ambient_audio()
	_refresh_hud()
	_autosave()


# ------------------------------------------------------------------ 交互点与行走边界
func current_points() -> Dictionary:
	if area == 0:
		return {
			"window": [Vector2(740.0, 296.0), "靠窗听外面的工具声"],
			"leave_house": [Vector2(180.0, 444.0), "出门去游乐场"],
		}

	# Area 1: 游乐场与周边老街（严格按昼夜与解谜权限分层）
	var pts: Dictionary = {}
	if stage == Act2Data.STAGE_B01_DAY:
		pts["go_home"] = [Vector2(106.0, 444.0), "回老宅（结束白天探查）"]
		pts["npc_shop"] = [Vector2(196.0, 292.0), "和小卖部老板聊两句"]
		pts["npc_granny"] = [Vector2(292.0, 442.0), "和街口婆婆聊两句"]
		pts["zhou_day"] = [Vector2(372.0, 316.0), "靠近角落的老周"]
		pts["shoes"] = [Vector2(342.0, 372.0), "看角落的旧童鞋与玩具"]
		pts["books"] = [Vector2(434.0, 356.0), "翻看废纸下的电路书"]
		pts["logbook"] = [Vector2(516.0, 348.0), "翻开磨损的维修记录本"]
		pts["swing"] = [Vector2(630.0, 314.0), "查看秋千螺丝与链条"]
		pts["lamp"] = [Vector2(618.0, 240.0), "查看碎灯罩与外露电线"]
		# 规则3：白天工具棚不可拿镜面/发夹；规则4：歪角警示牌白天仅可见不可交互！
		return pts

	if stage in [Act2Data.STAGE_B02_NIGHT_OBSERVE, Act2Data.STAGE_B03_CIRCUIT]:
		pts["npc_granny"] = [Vector2(292.0, 442.0), "听街口婆婆说两句"]
		pts["route_a"] = [Vector2(286.0, 344.0), "在墙后观察（破帆布包）"]
		pts["route_b"] = [Vector2(766.0, 448.0), "沿围栏换位观察老周"]
		pts["follow_swing"] = [Vector2(630.0, 314.0), "看老周经过秋千摸链子"]
		pts["follow_ritual"] = [Vector2(618.0, 246.0), "看老周逐一试亮着的灯"]
		pts["follow_write"] = [Vector2(918.0, 256.0), "看老周提灯写记录本"]
		pts["logbook"] = [Vector2(516.0, 348.0), "借提灯光重读维修记录本"]
		pts["circuit_box"] = [Vector2(1046.0, 396.0), "查看东侧旧电路箱"]
		return pts

	if stage == Act2Data.STAGE_B04_MIRRORS:
		pts["logbook"] = [Vector2(516.0, 348.0), "重看蓝皮维修记录本"]
		if not TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN):
			pts["shed_mirrors"] = [Vector2(966.0, 286.0), "在工具棚拿旧梳妆镜碎片"]
		if not TurnState.has_flag(Act2Data.FLAG_HAIRPIN_TAKEN):
			pts["shed_hairpin"] = [Vector2(1038.0, 290.0), "捡起棚角地上的旧发夹"]
		pts["crooked_corner"] = [
			Vector2(1296.0, 326.0),
			"在歪角布置镜面折射光线" if TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN) else "查看歪角阴影里的铁牌",
		]
		return pts

	if stage == Act2Data.STAGE_B05_CHOICE:
		pts["zhou_final"] = [Vector2(626.0, 344.0), "走向秋千边的老周"]
		if not TurnState.has_flag(Act2Data.FLAG_HAIRPIN_TAKEN):
			pts["shed_hairpin"] = [Vector2(1038.0, 290.0), "捡起棚角地上的旧发夹"]
		pts["crooked_corner"] = [Vector2(1296.0, 326.0), "查看已照亮的锈蚀警示牌"]
		return pts

	return pts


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
	if area == 0:
		bounds = Rect2(104.0, 260.0, 752.0, 224.0)
		blocks = [Rect2(130.0, 250.0, 120.0, 72.0)] # 床角
	else:
		bounds = Rect2(56.0, 214.0, 1368.0, 286.0)
		blocks = [
			Rect2(438.0, 162.0, 62.0, 76.0), # 滑梯底
			Rect2(930.0, 194.0, 96.0, 66.0), # 工具棚主体
		]
	var f := foot_rect(point)
	if not bounds.encloses(f):
		return false
	for b in blocks:
		if b is Rect2 and (b as Rect2).intersects(f):
			return false
	return true


# ------------------------------------------------------------------ 互动调度
func interact(id: String) -> void:
	if switching or stage == Act2Data.STAGE_B05_DONE or active_overlay != null or choice_active:
		return
	velocity = Vector2.ZERO
	moving = false

	match id:
		# B01 白天游乐场
		"go_home":
			if Act2Data.can_leave_daytime():
				_transition_day_to_night_bedroom()
		"npc_shop":
			TurnState.set_flag(Act2Data.FLAG_DAY_SHOP_TALKED, true)
			speak(Act2Data.DLG_B01_NPC_SHOP)
		"npc_granny":
			if stage == Act2Data.STAGE_B01_DAY:
				TurnState.set_flag(Act2Data.FLAG_DAY_GRANNY_TALKED, true)
				speak(Act2Data.DLG_B01_NPC_GRANNY)
			else:
				TurnState.set_flag(Act2Data.FLAG_NIGHT_GRANNY_TALKED, true)
				speak(Act2Data.DLG_B02_NPC_GRANNY_NIGHT)
		"zhou_day":
			var cnt := int(TurnState.get_flag(Act2Data.FLAG_DAY_ZHOU_TALKED, 0))
			TurnState.set_flag(Act2Data.FLAG_DAY_ZHOU_TALKED, cnt + 1)
			zhou_turn_away_timer = 2.8
			_play_sfx("breath_pause", -13.0, 1.0)
			if cnt == 0:
				speak(Act2Data.DLG_B01_ZHOU_FIRST)
			else:
				speak(Act2Data.DLG_B01_ZHOU_SECOND)
		"shoes":
			var first := not TurnState.has_flag(Act2Data.FLAG_DAY_SHOES_WARNED)
			TurnState.set_flag(Act2Data.FLAG_DAY_SHOES_WARNED, true)
			TurnState.unlock_item("e_child_shoes")
			TurnState.unlock_person("p_nannan")
			if first:
				_play_pickup_fly("旧童鞋", Vector2(342.0, 368.0))
				_play_sfx("metal_clink", -15.0, 0.85)
				speak(Act2Data.DLG_B01_SHOES_FIRST, func() -> void:
					# 温和退开半步
					player.y = minf(player.y + 24.0, 470.0)
				)
			else:
				_play_sfx("breath_pause", -12.0, 0.92)
				speak(Act2Data.DLG_B01_SHOES_REPEAT)
		"books":
			var first := not TurnState.has_flag(Act2Data.FLAG_DAY_BOOKS_SEEN)
			TurnState.set_flag(Act2Data.FLAG_DAY_BOOKS_SEEN, true)
			TurnState.unlock_item("e_circuit_books")
			if first:
				_play_pickup_fly("电路书", Vector2(434.0, 344.0))
			speak(Act2Data.DLG_B01_BOOKS, func() -> void:
				_open_logbook_viewer("circuit_books")
			)
		"logbook":
			_open_logbook_smart()
		"swing":
			TurnState.set_flag(Act2Data.FLAG_DAY_SWING_SEEN, true)
			_play_sfx("swing_creak", -14.0, 1.0)
			speak(Act2Data.DLG_B01_SWING)
		"lamp":
			TurnState.set_flag(Act2Data.FLAG_DAY_LAMP_SEEN, true)
			speak(Act2Data.DLG_B01_LAMP)

		# B02 卧室闻声 & 夜间双路线观察
		"window":
			window_glint_t = 1.0
			_pip_mode = "bedroom_lantern"
			_pip_t = 0.0
			_play_sfx("metal_clink", -15.0, 1.04)
			speak([
				["旁白", "贴近玻璃往老街尽头望去，游乐场漆黑的铁围栏里浮着一点提灯黄光。"],
				["旁白", "那阵细碎的金属工具声就是从那儿传出来的。"],
			])
		"leave_house":
			_enter_b02_night_playground()
		"route_a":
			route_a_peek = true
			route_a_pip_active = true
			route_a_pip_t = 0.0
			_pip_mode = ""
			_pip_t = 0.0
			zhou_reveal_t = 0.0
			TurnState.set_flag(Act2Data.FLAG_NIGHT_ROUTE_A, true)
			_play_sfx("metal_clink", -17.0, 0.95)
			speak(Act2Data.DLG_B02_ROUTE_A, _on_route_a_done)
		"route_b":
			route_b_peek = true
			route_b_focus_active = true
			zhou_reveal_t = 0.0
			TurnState.set_flag(Act2Data.FLAG_NIGHT_ROUTE_B, true)
			_play_sfx("wrench_turn", -17.0, 1.0)
			speak(Act2Data.DLG_B02_ROUTE_B, _on_route_b_done)
		"follow_swing":
			TurnState.set_flag(Act2Data.FLAG_FOLLOW_SWING, true)
			_pip_mode = "swing_chain"
			_pip_t = 0.0
			zhou_pos = Vector2(630.0, 278.0)
			zhou_action = "touch_swing"
			_play_sfx("swing_creak", -15.0, 0.96)
			speak(Act2Data.DLG_B02_FOLLOW_SWING)
		"follow_ritual":
			TurnState.set_flag(Act2Data.FLAG_FOLLOW_RITUAL, true)
			zhou_pos = Vector2(618.0, 224.0)
			zhou_action = "test_lamp"
			zhou_ritual_clock = 0.28
			zhou_ritual_step = 1
			zhou_arm_lift = 1.0
			_play_sfx("metal_clink", -18.0, 1.08)
			speak(Act2Data.DLG_B02_FOLLOW_RITUAL)
		"follow_write":
			TurnState.set_flag(Act2Data.FLAG_FOLLOW_WRITE, true)
			_pip_mode = "zhou_log_pen"
			_pip_t = 0.0
			zhou_pos = Vector2(920.0, 232.0)
			zhou_action = "write_log"
			_play_sfx("page", -15.0, 0.94)
			speak(Act2Data.DLG_B02_FOLLOW_WRITE, func() -> void:
				announce("现在可以回奶箱边借提灯光重读蓝皮记录本，或去查看东侧旧电路箱。")
			)

		# B03 电路迷宫
		"circuit_box":
			if stage == Act2Data.STAGE_B02_NIGHT_OBSERVE:
				stage = Act2Data.STAGE_B03_CIRCUIT
				_refresh_hud()
				_play_sfx("metal_clink", -14.0, 0.88)
				speak(Act2Data.DLG_B02_CIRCUIT_READY, func() -> void:
					_open_circuit_puzzle()
				)
			else:
				_open_circuit_puzzle()

		# B04 工具棚拾取（规则3：仅路灯全亮后开放）& 歪角镜面折射
		"shed_mirrors":
			if not Act2Data.can_pickup_shed_items():
				return
			TurnState.set_flag(Act2Data.FLAG_MIRRORS_TAKEN, true)
			TurnState.unlock_item("e_mirror_shards")
			_play_sfx("mirror_slide", -13.0, 1.0)
			_play_pickup_fly("镜面碎片", Vector2(966.0, 240.0))
			speak(Act2Data.DLG_B03_TOOLSHED_MIRRORS, func() -> void:
				_refresh_hud()
				_autosave()
			)
		"shed_hairpin":
			if not Act2Data.can_pickup_shed_items():
				return
			TurnState.set_flag(Act2Data.FLAG_HAIRPIN_TAKEN, true)
			TurnState.unlock_item("e_hairpin")
			TurnState.unlock_person("p_nannan")
			_play_sfx("page", -15.0, 1.15)
			_play_pickup_fly("旧发夹", Vector2(1038.0, 250.0))
			speak(Act2Data.DLG_B03_TOOLSHED_HAIRPIN, func() -> void:
				_open_logbook_viewer("hairpin")
				_refresh_hud()
				_autosave()
			)
		"crooked_corner":
			if TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED):
				_open_logbook_viewer("warning_sign")
			elif not TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN):
				speak(Act2Data.DLG_B04_SHADOW_CORNER_LOCKED)
			else:
				_open_mirror_puzzle()

		# B05 最终抉择
		"zhou_final":
			_run_b05_choice()


# ------------------------------------------------------------------ 覆层调度（记录本 / 电路 / 镜面）
func _close_active_overlay() -> void:
	if active_overlay != null and is_instance_valid(active_overlay):
		active_overlay.queue_free()
	active_overlay = null


func _attach_overlay(ctrl: Control) -> void:
	_close_active_overlay()
	active_overlay = ctrl
	_overlay_layer.add_child(ctrl)
	UiChrome.animate_modal_open(ctrl)


func _open_logbook_smart() -> void:
	var first_day := not TurnState.knows_item("e_logbook")
	TurnState.unlock_item("e_logbook")
	TurnState.unlock_person("p_nannan")
	if stage == Act2Data.STAGE_B01_DAY:
		TurnState.set_flag(Act2Data.FLAG_DAY_LOGBOOK_SEEN, true)
		if first_day:
			_play_pickup_fly("维修记录本", Vector2(516.0, 336.0))
		_open_logbook_viewer("logbook_day")
	else:
		# 规则2：仅夜晚及之后才可进入 logbook_night 读全本
		_open_logbook_viewer("logbook_night")


func _open_logbook_viewer(viewer_mode: String) -> void:
	var v: Control = LogbookViewer.new()
	_attach_overlay(v)
	v.open_mode(viewer_mode)
	v.night_logbook_completed.connect(_on_night_logbook_completed)
	v.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)


func _on_night_logbook_completed() -> void:
	if not TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ):
		TurnState.set_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ, true)
		TurnState.unlock_item("e_logbook")
		TurnState.unlock_person("p_nannan")
		TurnState.push_backlog("磨损的维修记录本 · 全本", Act2Data.LOGBOOK_DATA["night_summary"])
		_play_pickup_fly("三年记录", player)
		announce("借提灯看清了整整三年的每日一行——他每晚都来，在这里守了三年。")
		_refresh_hud()
		_autosave()


func _open_circuit_puzzle() -> void:
	var p: Control = CircuitPuzzle.new()
	p.lamp_connected.connect(func(idx: int) -> void:
		lit_mask = lit_mask | (1 << idx)
		_refresh_hud()
	)
	p.solved.connect(_on_circuit_solved)
	p.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)
	_attach_overlay(p)


func _on_route_a_done() -> void:
	route_a_pip_active = false
	route_a_pip_t = 0.0


func _on_route_b_done() -> void:
	route_b_focus_active = false


func _on_circuit_solved() -> void:
	lit_mask = 15
	lamp_cascade_t = 0.0
	_cascade_sfx_step = 1
	TurnState.set_flag(Act2Data.FLAG_CIRCUIT_SOLVED, true)
	stage = Act2Data.STAGE_B04_MIRRORS
	zhou_pos = Vector2(626.0, 326.0)
	zhou_action = "look_up"
	_close_active_overlay()
	_trigger_curtain("第二幕 · 通电", "四盏街灯依次亮起", "光亮照进工具棚与歪角边缘")
	_play_sfx("lamp_hum", -11.0, 1.0)
	_sync_ambient_audio()
	_refresh_hud()
	_autosave()
	speak(Act2Data.DLG_B03_ALL_LIT, func() -> void:
		announce("路灯全亮了！废弃工具棚现已照亮，可前去查看。")
		_refresh_hud()
	)


func _open_mirror_puzzle() -> void:
	var p: Control = MirrorPuzzle.new()
	p.sign_illuminated.connect(_on_mirror_sign_illuminated)
	p.closed.connect(func() -> void:
		_close_active_overlay()
		_refresh_hud()
	)
	_attach_overlay(p)


func _on_mirror_sign_illuminated() -> void:
	# 策划案 6.2：警示牌显影的一刻环境音突然抽空，只留克制空白
	ambient_player.stop()
	TurnState.set_flag(Act2Data.FLAG_SIGN_ILLUMINATED, true)
	TurnState.unlock_item("e_warning_sign")
	TurnState.unlock_person("p_nannan")
	TurnState.push_backlog("锈蚀警示牌碎片", Act2Data.WARNING_SIGN_DATA["detail"])
	stage = Act2Data.STAGE_B05_CHOICE
	zhou_pos = Vector2(626.0, 326.0)
	zhou_action = "turn_screw"
	_close_active_overlay()
	_play_pickup_fly("锈蚀警示牌", Vector2(1358.0, 268.0))
	_refresh_hud()
	_autosave()
	speak(Act2Data.DLG_B04_SIGN_REVEALED, func() -> void:
		announce("拿着【锈蚀警示牌碎片】回到秋千边的老周身边。")
		_refresh_hud()
	)


func _on_journal_inspect(item_id: String) -> void:
	if not _can_open_shortcut():
		return
	match item_id:
		"e_logbook":
			_open_logbook_smart()
		"e_circuit_books":
			_open_logbook_viewer("circuit_books")
		"e_hairpin":
			_open_logbook_viewer("hairpin")
		"e_warning_sign":
			if TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED):
				_open_logbook_viewer("warning_sign")


# ------------------------------------------------------------------ B05 互斥锁定双结局
func _run_b05_choice() -> void:
	if Act2Data.is_ending_locked():
		return
	if not TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED):
		return
	present_choices("老周蹲在秋千边，扳手放在脚上，那颗螺丝已经拧平了。此选择一经确定即锁定：", [
		{"text": "把牌子收起来（只和他说起亮起的路灯与秋千）", "cb": _on_b05_choose_a},
		{"text": "把锈蚀警示牌递过去（放到他脚边）", "cb": _on_b05_choose_b},
	])


func _on_b05_choose_a() -> void:
	var res := Act2Data.resolve_b05_ending(false)
	_play_b05_ending(res)


func _on_b05_choose_b() -> void:
	var res := Act2Data.resolve_b05_ending(true)
	_play_b05_ending(res)


func _play_b05_ending(res: Dictionary) -> void:
	ambient_player.stop()
	var is_b := bool(res.get("show_sign", false))
	var lines: Array = (res["lines"] as Array).duplicate(true)
	if is_b:
		time_mode = "ending_b_focus"
		sign_placed_by_zhou = true
		zhou_action = "turn_screw"
		player = Vector2(548.0, 348.0)
		direction = 2
		_play_sfx("low_drone", -13.0, 1.0)
		var hooks := {3: _on_ending_b_wrench}
		speak(lines, func() -> void:
			_start_zhou_dream(res)
		, hooks)
	else:
		_play_sfx("piano_note", -11.0, 1.0)
		var hooks := {4: _on_ending_a_dawn}
		speak(lines, func() -> void:
			_start_zhou_dream(res)
		, hooks)


func _start_zhou_dream(res: Dictionary) -> void:
	zhou_dream_stage = 0
	_hud_layer.visible = false
	var lines: Array = []
	var hooks := {}
	for block in [DreamStory.DLG_ZHOU_DREAM_INTRO, DreamStory.DLG_ZHOU_DREAM_SCREW, DreamStory.DLG_ZHOU_DREAM_SNAP, DreamStory.DLG_ZHOU_DREAM_SHOES]:
		if block == DreamStory.DLG_ZHOU_DREAM_SNAP:
			hooks[lines.size()] = _dream_cut.bind(1)
		elif block == DreamStory.DLG_ZHOU_DREAM_SHOES:
			hooks[lines.size()] = _dream_cut.bind(2)
			hooks[lines.size() + 3] = _dream_cut.bind(3)
		for line in block:
			lines.append([line.s, line.t])
	speak(lines, func() -> void:
		zhou_dream_stage = -1
		_start_b05_empty_hold(res)
	, hooks)


func _dream_cut(next_stage: int) -> void:
	zhou_dream_stage = next_stage
	if next_stage == 1:
		_play_sfx("metal_clink", -8.0, 0.9)


func _start_b05_empty_hold(res: Dictionary) -> void:
	# 策划案 5.3：终句后留出 0.85s 静默宽银幕空镜定格（无对话栏、无 HUD），随后自然落幕
	b05_empty_hold_active = true
	b05_empty_hold_t = 0.0
	b05_empty_hold_duration = 0.85
	b05_pending_ending = res
	_pip_mode = ""
	_pip_t = 0.0
	dialogue = [["", ""]]
	dialogue_clock = 0.0
	dialogue_done = Callable()
	if _hud_layer != null:
		_hud_layer.visible = false
	queue_redraw()


func _finish_b05_empty_hold() -> void:
	if not b05_empty_hold_active:
		return
	b05_empty_hold_active = false
	b05_empty_hold_t = 0.0
	dialogue.clear()
	var res: Dictionary = b05_pending_ending
	b05_pending_ending = {}
	_show_act2_ending(res)


func _on_ending_a_dawn() -> void:
	time_mode = "ending_a_dawn"
	zhou_pos = Vector2(376.0, 304.0)
	zhou_action = "sit_corner"
	fade = 0.65
	var tw := create_tween()
	tw.tween_property(self, "fade", 0.0, 0.55)
	_refresh_hud()


func _on_ending_b_wrench() -> void:
	_play_sfx("wrench_turn", -14.0, 0.90, footsteps)


func _show_act2_ending(res: Dictionary) -> void:
	stage = Act2Data.STAGE_B05_DONE
	_refresh_hud()

	_ending_layer = CanvasLayer.new()
	_ending_layer.layer = 45
	add_child(_ending_layer)

	var panel := Control.new()
	panel.size = Vector2(960.0, 600.0)
	_ending_layer.add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.045, 0.05, 1.0)
	bg.size = Vector2(960.0, 600.0)
	panel.add_child(bg)

	var h1 := Styles.make_label("第二幕 完", 34, PAPER, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	h1.position = Vector2(260.0, 88.0)
	panel.add_child(h1)

	var branch_lbl := Styles.make_label(str(res.get("title", "")), 18, GOLD, 560.0, HORIZONTAL_ALIGNMENT_CENTER)
	branch_lbl.position = Vector2(200.0, 146.0)
	panel.add_child(branch_lbl)

	# 策划案 3.5.3：不设善恶标记、不显示好感度或“正确选择”、不提供读档回看另一结局的催促提示
	var card := ColorRect.new()
	card.color = Color("#161d21")
	card.position = Vector2(140.0, 198.0)
	card.size = Vector2(680.0, 152.0)
	panel.add_child(card)

	var card_top := ColorRect.new()
	card_top.color = GOLD_DIM
	card_top.position = Vector2(140.0, 198.0)
	card_top.size = Vector2(680.0, 2.0)
	panel.add_child(card_top)

	var ending_flourish := Control.new()
	ending_flourish.size = Vector2(960.0, 600.0)
	ending_flourish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_flourish.draw.connect(func() -> void:
		var outer_r := Rect2(106.0, 62.0, 748.0, 434.0)
		var inner_card := Rect2(140.0, 198.0, 680.0, 152.0)
		ending_flourish.draw_rect(outer_r, Color(GOLD_DIM, 0.28), false, 1.0)
		UiChrome.draw_corner_flourishes(ending_flourish, outer_r, Color(GOLD_DIM, 0.72), 12.0, 1.6)
		ending_flourish.draw_rect(inner_card, Color(GOLD_DIM, 0.35), false, 1.0)
		UiChrome.draw_corner_flourishes(ending_flourish, inner_card, GOLD, 9.0, 1.8)
	)
	panel.add_child(ending_flourish)

	var body_txt := str(res.get("epilogue_text", ""))
	var body_lbl := Styles.make_label(body_txt, 16, PAPER, 620.0, HORIZONTAL_ALIGNMENT_CENTER)
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body_lbl.position = Vector2(170.0, 224.0)
	panel.add_child(body_lbl)
	body_lbl.size = Vector2(620.0, 108.0)

	var next_lbl := Styles.make_label("天亮后回老宅收拾旧物 · 第三幕：C01 街尾修理店（吴长庚与唐棠）", 14, Color(PAPER, 0.80), 640.0, HORIZONTAL_ALIGNMENT_CENTER)
	next_lbl.position = Vector2(160.0, 368.0)
	panel.add_child(next_lbl)

	var next_btn := Styles.make_button("进入第三幕", 16, 200.0, 44.0)
	next_btn.position = Vector2(266.0, 424.0)
	next_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://act3/act3.tscn")
	)
	panel.add_child(next_btn)

	var back := Styles.make_button("回到标题", 16, 200.0, 44.0)
	back.position = Vector2(494.0, 424.0)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://title/title.tscn")
	)
	panel.add_child(back)
	next_btn.grab_focus()
	UiChrome.animate_modal_open(panel, 0.22)


# ------------------------------------------------------------------ 物理移动、巡逻与按键
func _physics_process(delta: float) -> void:
	if switching or stage == Act2Data.STAGE_B05_DONE or active_overlay != null or choice_active or not dialogue.is_empty() or JournalUI.is_open():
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
		if step_distance >= 66.0:
			step_distance = 0.0
			_play_sfx("wood" if area == 0 else "stone", -23.0, randf_range(0.93, 1.05), footsteps)


func _process(delta: float) -> void:
	elapsed += delta
	dialogue_clock += delta * 36.0
	if not dialogue.is_empty() and not str(dialogue[0][1]).is_empty():
		_dialogue_open_t = minf(1.0, _dialogue_open_t + delta * 6.5)
	else:
		_dialogue_open_t = 0.0
	_obj_pulse_t = maxf(0.0, _obj_pulse_t - delta * 1.6)
	var cur_obj: String = objective()
	if cur_obj != _last_obj_text:
		_last_obj_text = cur_obj
		_obj_pulse_t = 1.0
	toast_time = maxf(0.0, toast_time - delta)
	window_glint_t = maxf(0.0, window_glint_t - delta * 2.4)
	if _curtain_age < 10.0:
		_curtain_age += delta

	if dialogue.is_empty() or b05_empty_hold_active:
		_pip_mode = ""
		_pip_t = 0.0
	elif not _pip_mode.is_empty():
		_pip_t += delta

	var has_active_dlg: bool = not dialogue.is_empty() and not b05_empty_hold_active
	var zoom_target: float = 1.028 if has_active_dlg else 1.0
	_dialogue_zoom = lerpf(_dialogue_zoom, zoom_target, 1.0 - exp(-7.5 * delta))
	if not has_active_dlg and absf(_dialogue_zoom - 1.0) < 0.0015:
		_dialogue_zoom = 1.0

	# B05 终句后 0.85s 静默空镜定格计时
	if b05_empty_hold_active:
		b05_empty_hold_t += delta
		if b05_empty_hold_t >= b05_empty_hold_duration:
			_finish_b05_empty_hold()
			return

	# 白天骑车快速经过围栏外的孩子（后半程加速蹬车）
	if area == 1 and time_mode == "day":
		if kid_bike_t > 0.0 and kid_bike_t < 1.0:
			var bike_speed: float = 0.17 if kid_bike_t < 0.48 else (0.17 + (kid_bike_t - 0.48) * 0.48)
			kid_bike_t += delta * bike_speed
			if kid_bike_t >= 1.0:
				kid_bike_t = 0.0
				kid_cooldown = 9.0
		else:
			kid_cooldown -= delta
			if kid_cooldown <= 0.0:
				kid_bike_t = 0.01

		# 白天老周被靠近时侧过脸、停下扳手半拍
		zhou_turn_away_timer = maxf(0.0, zhou_turn_away_timer - delta)
		var near_zhou_day: bool = player.distance_to(zhou_pos) < 86.0
		var turn_target: float = 1.0 if (zhou_turn_away_timer > 0.0 or near_zhou_day) else 0.0
		zhou_turn_away = move_toward(zhou_turn_away, turn_target, delta * 3.8)
	else:
		zhou_turn_away = move_toward(zhou_turn_away, 0.0, delta * 4.0)

	# 阶段二卧室：初醒翻身微晃随起身行走渐稳 + 窗外金属工具声与同步金属闪光
	if area == 0 and stage == Act2Data.STAGE_B02_BEDROOM:
		var d_win := player.distance_to(Vector2(740.0, 296.0))
		near_window_ratio = clampf(1.0 - (d_win - 40.0) / 460.0, 0.15, 1.0)
		if dialogue.is_empty() and (moving or player.distance_to(Vector2(280.0, 324.0)) > 14.0):
			bed_sway_weight = move_toward(bed_sway_weight, 0.0, delta * 1.45)
		if dialogue.is_empty():
			bedroom_clink_timer -= delta
			if bedroom_clink_timer <= 0.0:
				bedroom_clink_timer = randf_range(1.6, 2.9)
				var vol := lerpf(-26.0, -13.0, near_window_ratio)
				window_glint_t = 1.0
				_play_sfx("metal_clink", vol, randf_range(0.92, 1.06), sfx_player)
	else:
		bed_sway_weight = 0.0

	# Route A 手电画中画计时 / Route B 焦点镜平滑缓入缓出 / 夜色老周起身显现
	if route_a_pip_active:
		route_a_pip_t += delta
	if zhou_reveal_t < 1.0:
		zhou_reveal_t = minf(1.0, zhou_reveal_t + delta * 0.90)
	route_b_focus = lerpf(route_b_focus, 1.0 if route_b_focus_active else 0.0, 1.0 - exp(-5.0 * delta))
	if not route_b_focus_active and route_b_focus < 0.004:
		route_b_focus = 0.0

	# B03 自西向东多米诺路灯逐盏启辉进度（同步轻促开关声）
	if lamp_cascade_t < 10.0:
		lamp_cascade_t = minf(10.0, lamp_cascade_t + delta)
		if _cascade_sfx_step < 4 and lamp_cascade_t >= float(_cascade_sfx_step) * 0.16:
			_play_sfx("wire_click", -18.0, 0.94 + float(_cascade_sfx_step) * 0.08, footsteps)
			_cascade_sfx_step += 1

	# 阶段二暗夜：老周提灯巡逻与“抬手停半秒试三遍”的仪式动作
	if area == 1 and stage in [Act2Data.STAGE_B02_NIGHT_OBSERVE, Act2Data.STAGE_B03_CIRCUIT]:
		if dialogue.is_empty():
			var target_wp: Vector2 = ZHOU_PATROL_WAYPOINTS[zhou_patrol_idx]
			if zhou_pos.distance_to(target_wp) > 8.0:
				zhou_pos = zhou_pos.move_toward(target_wp, 38.0 * delta)
				zhou_action = "walk"
				zhou_arm_lift = maxf(0.0, zhou_arm_lift - delta * 3.0)
				zhou_ritual_step = 0
			else:
				zhou_patrol_pause += delta
				match zhou_patrol_idx:
					1:
						zhou_action = "touch_swing"
						zhou_arm_lift = 0.0
						zhou_ritual_step = 0
					2:
						if zhou_action != "test_lamp":
							zhou_ritual_clock = 0.0
						zhou_action = "test_lamp"
					3:
						zhou_action = "write_log"
						zhou_arm_lift = 0.0
						zhou_ritual_step = 0
					_:
						zhou_action = "crouch_parts"
						zhou_arm_lift = 0.0
						zhou_ritual_step = 0
				if zhou_patrol_pause >= 4.2:
					zhou_patrol_pause = 0.0
					zhou_patrol_idx = (zhou_patrol_idx + 1) % ZHOU_PATROL_WAYPOINTS.size()
		# 只要老周处于试灯仪式（含 follow_ritual 对话期间），持续演绎 3 次「抬手 → 停 0.5s → 放下」
		if zhou_action == "test_lamp":
			zhou_ritual_clock += delta
			var cycle_len: float = 1.20
			zhou_ritual_step = (int(floorf(zhou_ritual_clock / cycle_len)) % 3) + 1
			var phase_t: float = fposmod(zhou_ritual_clock, cycle_len)
			if phase_t < 0.28:
				zhou_arm_lift = phase_t / 0.28
			elif phase_t < 0.78:
				zhou_arm_lift = 1.0
			elif phase_t < 1.05:
				zhou_arm_lift = 1.0 - (phase_t - 0.78) / 0.27
			else:
				zhou_arm_lift = 0.0
		else:
			zhou_ritual_step = 0
	else:
		zhou_ritual_step = 0

	var total_zoom: float = _current_world_zoom()
	camera_center = camera_center.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	world.scale = Vector2(total_zoom, total_zoom)
	var bed_sway_off := Vector2.ZERO
	if area == 0 and bed_sway_weight > 0.005:
		bed_sway_off = Vector2(sin(elapsed * 1.45) * 4.2, cos(elapsed * 0.95) * 2.4) * bed_sway_weight
	world.position = Vector2(480.0, 270.0) - camera_center * total_zoom + bed_sway_off
	world.queue_redraw()
	queue_redraw()


func _current_world_zoom() -> float:
	var z: float = arrival_zoom * lerpf(1.0, 1.15, route_b_focus) * _dialogue_zoom
	if b05_empty_hold_active:
		var hp: float = clampf(b05_empty_hold_t / b05_empty_hold_duration, 0.0, 1.0)
		if time_mode == "ending_b_focus":
			z *= lerpf(1.0, 1.09, hp)
		elif time_mode == "ending_a_dawn":
			z *= lerpf(1.0, 0.97, hp)
	return z


func _camera_target() -> Vector2:
	var sz: Vector2 = AREA_SIZES[area]
	var total_zoom: float = maxf(0.5, _current_world_zoom())
	var half := Vector2(480.0, 270.0) / total_zoom
	var min_c := Vector2(minf(half.x, sz.x * 0.5), minf(half.y, sz.y * 0.5))
	var max_c := Vector2(maxf(sz.x - half.x, sz.x * 0.5), maxf(sz.y - half.y, sz.y * 0.5))
	var lead := ProceduralArt.facing_vector(direction) * CAM_LEAD
	var base_target := (player - Vector2(0.0, 36.0) + lead)
	if area == 1 and route_b_focus > 0.005:
		var hands_pt := zhou_pos + Vector2(6.0, -34.0)
		base_target = base_target.lerp(hands_pt, route_b_focus * 0.78)
	elif area == 1 and b05_empty_hold_active:
		var hp: float = clampf(b05_empty_hold_t / b05_empty_hold_duration, 0.0, 1.0)
		if time_mode == "ending_b_focus":
			base_target = base_target.lerp(zhou_pos + Vector2(-12.0, -10.0), 0.75 + 0.25 * hp)
		elif time_mode == "ending_a_dawn":
			base_target = base_target.lerp(Vector2(620.0, 274.0), 0.55 + 0.45 * hp)
	return base_target.clamp(min_c, max_c)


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
		return

	if switching or stage == Act2Data.STAGE_B05_DONE:
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
		return

	if b05_empty_hold_active:
		if code in [KEY_I, KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if code != KEY_I and b05_empty_hold_t >= 0.68:
				_finish_b05_empty_hold()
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
					if dialogue_done.is_valid():
						var cb := dialogue_done
						dialogue_done = Callable()
						_dialogue_hooks.clear()
						cb.call()
			get_viewport().set_input_as_handled()
		return

	if code == KEY_E:
		var id := nearby()
		if not id.is_empty():
			interact(id)
			get_viewport().set_input_as_handled()


func objective() -> String:
	match stage:
		Act2Data.STAGE_B01_DAY:
			return "路过旧游乐场，四处看看（随时可从左侧小路回家）"
		Act2Data.STAGE_B02_BEDROOM:
			return "出去看看窗外的金属声是从哪儿来的"
		Act2Data.STAGE_B02_NIGHT_OBSERVE:
			if TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ):
				return Act2Data.OBJECTIVE_CIRCUIT_SOFT
			return "夜里观察游乐场的提灯人，或借提灯光重读蓝皮记录本"
		Act2Data.STAGE_B03_CIRCUIT:
			return Act2Data.OBJECTIVE_CIRCUIT_SOFT
		Act2Data.STAGE_B04_MIRRORS:
			if not TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN):
				return "路灯亮了，去废弃工具棚看看有什么能借光的物件"
			return "把光送到游乐场最深处那个照不到的歪角"
		Act2Data.STAGE_B05_CHOICE:
			return "拿着锈蚀警示牌碎片，回到秋千边的老周身边"
	return "第二幕已完结"


func _draw_world() -> void:
	if area == 0:
		Act2Art.draw_area_0_bedroom(world, font, elapsed, {
			"near_window": near_window_ratio,
			"window_glint": window_glint_t,
		})
	else:
		var hold_p: float = clampf(b05_empty_hold_t / b05_empty_hold_duration, 0.0, 1.0) if b05_empty_hold_active else 0.0
		Act2Art.draw_area_1_playground(world, font, elapsed, {
			"time_mode": time_mode,
			"lit_mask": lit_mask,
			"lit_lamps": lit_lamp_count(),
			"zhou_pos": zhou_pos,
			"zhou_action": zhou_action,
			"zhou_arm_lift": zhou_arm_lift,
			"zhou_turn_away": zhou_turn_away,
			"zhou_reveal_t": zhou_reveal_t,
			"mouth_flashlight": time_mode == "night" and (route_a_pip_active or zhou_action == "crouch_parts"),
			"zhou_ritual_step": zhou_ritual_step,
			"zhou_visible": true,
			"shed_mirrors_taken": TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN),
			"shed_hairpin_taken": TurnState.has_flag(Act2Data.FLAG_HAIRPIN_TAKEN),
			"sign_illuminated": TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED),
			"sign_placed_by_zhou": sign_placed_by_zhou,
			"kid_bike_t": kid_bike_t,
			"route_a_peek": route_a_peek,
			"route_b_peek": route_b_peek,
			"route_b_focus": route_b_focus,
			"dusk_t": dusk_transition_t,
			"lamp_cascade_t": lamp_cascade_t,
			"b05_empty_hold": b05_empty_hold_active,
			"b05_empty_hold_t": hold_p,
			"show_npcs": stage in [Act2Data.STAGE_B01_DAY, Act2Data.STAGE_B02_NIGHT_OBSERVE, Act2Data.STAGE_B03_CIRCUIT],
		})

	_draw_active_speaker_halo()

	ProceduralArt.draw_player(world, font, player, direction, 96.0, walk_distance, moving, false, false, false)


func _draw_active_speaker_halo() -> void:
	if dialogue.is_empty() or b05_empty_hold_active:
		return
	var row: Array = dialogue[0] as Array
	if row.is_empty():
		return
	var spk: String = str(row[0]).strip_edges()
	if spk.is_empty() or spk == "旁白":
		return
	if spk == "我" or spk.begins_with("我") or spk == "主角":
		UiChrome.draw_speaker_halo(world, player, elapsed, UiChrome.SAGE)
	elif spk == "老周" and area == 1:
		UiChrome.draw_speaker_halo(world, zhou_pos, elapsed, UiChrome.GOLD)


func _draw() -> void:
	if font == null or stage == Act2Data.STAGE_B05_DONE:
		return

	if zhou_dream_stage >= 0 and not dialogue.is_empty():
		draw_rect(Rect2(0, 0, 960, 600), INK)
		DreamArt.draw_area_9_zhou_dream(self, font, elapsed, {"dream_stage": zhou_dream_stage})
		UiChrome.draw_dialogue_box(self, font, str(dialogue[0][0]), str(dialogue[0][1]), int(dialogue_clock), dialogue.size(), elapsed, _dialogue_open_t)
		return

	# B05 终句后 0.85s 静默宽银幕空镜定格（无底栏、无对话栏、无提示，纯画面留白后柔化落幕）
	if b05_empty_hold_active:
		var hp: float = clampf(b05_empty_hold_t / b05_empty_hold_duration, 0.0, 1.0)
		var lb_h: float = lerpf(22.0, 56.0, clampf(hp / 0.28, 0.0, 1.0))
		draw_rect(Rect2(0.0, 0.0, 960.0, lb_h), Color(0.03, 0.035, 0.04, 0.96))
		draw_rect(Rect2(0.0, 600.0 - lb_h, 960.0, lb_h), Color(0.03, 0.035, 0.04, 0.96))
		draw_line(Vector2(0.0, lb_h), Vector2(960.0, lb_h), Color(GOLD_DIM, 0.28), 1.0)
		draw_line(Vector2(0.0, 600.0 - lb_h), Vector2(960.0, 600.0 - lb_h), Color(GOLD_DIM, 0.28), 1.0)
		var end_fade: float = clampf((hp - 0.78) / 0.22, 0.0, 1.0)
		if end_fade > 0.0:
			draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.035, 0.045, 0.05, end_fade))
		return

	if not dialogue.is_empty() and not b05_empty_hold_active:
		UiChrome.draw_dialogue_cinematic_bars(self, _dialogue_open_t)

	var pts: Dictionary = current_points()
	var id: String = ""
	var nearby_tip: String = ""
	var has_dlg: bool = not dialogue.is_empty() and not str(dialogue[0][1]).is_empty()
	if not has_dlg and not switching and active_overlay == null and not choice_active:
		id = nearby()
		if not id.is_empty() and pts.has(id):
			nearby_tip = str(pts[id][1])
	var controls_arr: Array = [["WASD", "移动"], ["Shift", "快走"], ["E", "互动"], ["I", "手记"]]
	UiChrome.draw_bottom_hud(self, font, objective(), controls_arr, nearby_tip, elapsed, _obj_pulse_t)

	# Route A（墙后偷看）期间渲染手电光束画中画特写卡（y=68..226，绝不遮挡对话与 HUD）
	if route_a_pip_active:
		Act2Art.draw_route_a_flashlight_pip(self, font, elapsed, route_a_pip_t)
	elif not dialogue.is_empty() and not b05_empty_hold_active and not _pip_mode.is_empty():
		Act2Art.draw_act2_pip(self, font, _pip_mode, _pip_t, elapsed)

	var curtain_vis: bool = _curtain_age < 2.8 and not _curtain_title.is_empty() and not b05_empty_hold_active and not route_a_pip_active and _pip_mode.is_empty() and stage != Act2Data.STAGE_B05_DONE
	if curtain_vis:
		UiChrome.draw_chapter_curtain(self, font, _curtain_tag, _curtain_title, _curtain_sub, _curtain_age)

	if has_dlg:
		UiChrome.draw_dialogue_box(self, font, str(dialogue[0][0]), str(dialogue[0][1]), int(dialogue_clock), dialogue.size(), elapsed, _dialogue_open_t)
	elif not switching and active_overlay == null and not choice_active:
		var total_zoom: float = _current_world_zoom()
		var guide: String = _current_guide_id()
		if not guide.is_empty() and guide != id and pts.has(guide):
			var guide_screen_pt: Vector2 = world.position + (pts[guide][0] as Vector2) * total_zoom
			UiChrome.draw_guide_marker(self, guide_screen_pt, elapsed)
		if not id.is_empty() and pts.has(id):
			var interact_screen_pt: Vector2 = world.position + (pts[id][0] as Vector2) * total_zoom
			UiChrome.draw_interact_prompt(self, font, interact_screen_pt, str(pts[id][1]), elapsed)
		if toast_time > 0.0 and not curtain_vis:
			UiChrome.draw_toast(self, font, toast, toast_time, 4.2, elapsed)

	if fade > 0.0:
		draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.035, 0.045, 0.05, fade))


func _current_guide_id() -> String:
	# 克制引导：白天和夜间观察不硬催任务箭头，仅在关键节点给温和指向
	match stage:
		Act2Data.STAGE_B02_BEDROOM:
			return "leave_house"
		Act2Data.STAGE_B03_CIRCUIT:
			return "circuit_box"
		Act2Data.STAGE_B04_MIRRORS:
			return "crooked_corner" if TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN) else "shed_mirrors"
		Act2Data.STAGE_B05_CHOICE:
			return "zhou_final"
	return ""
