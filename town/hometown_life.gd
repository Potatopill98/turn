extends Node2D

## 《Turn（转变）》国庆七日无缝自由探索老镇主场景（10月2日 ~ 10月7日）。
## 告别线性翻页：8 处无缝步行连通的老镇区域 + 3 处梦境 + 狼城罐头厂尾声，
## 融合柔和四时段制、NPC 动态作息、五款老镇日常小游戏、假期日记、「转变」心境刻度与完整三幕剧情。

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const AnimFx = preload("res://world/anim_fx.gd")
const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const PrologueOpening = preload("res://ui/prologue_opening.gd")

const HometownState = preload("res://town/hometown_state.gd")
const HometownArt = preload("res://town/hometown_art.gd")
const HometownDialogue = preload("res://town/hometown_dialogue.gd")
const HometownPlannerUI = preload("res://town/hometown_planner_ui.gd")

const MiniStoneSkip = preload("res://town/minigame_stone_skip.gd")
const MiniCookMama = preload("res://town/minigame_cook_mama.gd")
const MiniChores = preload("res://town/minigame_chores.gd")
const MiniRadioTune = preload("res://town/minigame_radio_tune.gd")
const MiniPinwheel = preload("res://town/minigame_pinwheel.gd")

const Act1Data = preload("res://act1/act1_data.gd")
const Act2Data = preload("res://act2/act2_data.gd")
const Act3Data = preload("res://act3/act3_data.gd")
const Act1Art = preload("res://act1/act1_art.gd")
const Act2Art = preload("res://act2/act2_art.gd")
const Act3Art = preload("res://act3/act3_art.gd")

const PuzzleSignupForm = preload("res://act1/puzzle_signup_form.gd")
const PuzzleLockbox = preload("res://act1/puzzle_lockbox.gd")
const PuzzleGuitarTuner = preload("res://act1/puzzle_guitar_tuner.gd")
const ViewerDocs = preload("res://act1/viewer_docs.gd")
const PuzzleCircuit = preload("res://act2/puzzle_circuit.gd")
const PuzzleMirrors = preload("res://act2/puzzle_mirrors.gd")
const ViewerLogbook = preload("res://act2/viewer_logbook.gd")
const PuzzleRepair = preload("res://act3/puzzle_repair.gd")
const PuzzleTapeRewind = preload("res://act3/puzzle_tape_rewind.gd")
const ViewerTangProps = preload("res://act3/viewer_tang_props.gd")

const SCENE_PATH := "res://town/hometown_life.tscn"
const MOVE_SPEED := 228.0
const INTERACT_RADIUS := 74.0

var state: HometownState = HometownState.new()
var area: int = 0
var player_pos: Vector2 = Vector2(210.0, 424.0)
var player_dir: int = 1
var walk_dist: float = 0.0
var is_moving: bool = false
var camera_x: float = 0.0
var elapsed: float = 0.0
var opening_done: bool = false

# 梦境与演出局部状态
var dream_stage: int = 0
var chen_dream_visited: Dictionary = {}
var wu_road_spoken: bool = false
var wu_tape_rewound: bool = false

# 关键节点电影感演出系统（画中画特写、全屏怀旧物件特写、镜头聚焦推近、震动、灯阵级联与人物微动作）
var _pip_group: String = "" # "prologue" / "act1" / "act2" / "act3" / "zhou_dream"
var _pip_mode: String = ""
var _pip_t: float = 0.0
var _clock_hold: float = 0.0
var _closeup_mode: String = "" # "diary" / "photo_1998" / "grandma_note"
var _closeup_done_cb: Callable = Callable()
var _dlg_hooks: Dictionary = {}
var _speaker_focus_world: Vector2 = Vector2.ZERO
var _cam_zoom: float = 1.0
var _cam_zoom_target: float = 1.0
var _shake_t: float = 0.0
var _shake_dur: float = 0.35
var _shake_amp: float = 5.0

# 舞台微演出计时器（直通 Act1/Act2/Act3Art 动画键）
var _lamp_cascade_t: float = 10.0
var _cascade_sfx_step: int = 4
var _chen_bang_ripple_t: float = 1.0
var _chen_mailbox_fold_t: float = 0.0
var _chen_corridor_t: float = 0.0
var _wu_car_present: bool = false
var _wu_car_slide_t: float = 1.0
var _wu_car_depart_t: float = 0.0
var _wu_bell_swing_t: float = 0.0
var _wu_tang_walk_t: float = 1.0
var _wu_stool_wiped: bool = false
var _wu_water_placed: bool = false
var _wu_wipe_rinse_t: float = 0.0
var _factory_stamper_t: float = 0.0
var _factory_hold_t: float = 0.0
var _hand_font: Font = null
var cinematics_triggered_count: int = 0

# 对话、幕布、提示与镜头
var _dlg_queue: Array[Dictionary] = []
var _dlg_idx: int = 0
var _dlg_chars: float = 0.0
var _dlg_open_t: float = 0.0
var _dlg_done_cb: Callable = Callable()
var _cinema_bar_t: float = 0.0
var _toast_text: String = ""
var _toast_time: float = 0.0
var _toast_max: float = 3.2
var _curtain_tag: String = ""
var _curtain_title: String = ""
var _curtain_sub: String = ""
var _curtain_age: float = -1.0
var _curtain_dur: float = 2.8
var _objective_pulse: float = 0.0
var _last_objective: String = ""
var _transition_busy: bool = false
var _step_timer: float = 0.0

# UI 节点
var _font: Font = null
var _world_canvas: Node2D = null
var _hud_layer: CanvasLayer = null
var _hud_canvas: Control = null
var _planner_btn: Button = null
var _journal_btn: Button = null
var _planner: Control = null
var _opening: Control = null
var _overlay_host: Control = null
var active_overlay: Control = null
var _choice_panel: Control = null
var _choice_buttons: Array[Button] = []
var _choice_callbacks: Array[Callable] = []
var _choice_cancel_cb: Callable = Callable()
var _ending_panel: Control = null
var _fx: CanvasLayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var planner_open: bool = false
var choice_open: bool = false
var ending_open: bool = false


func _ready() -> void:
	_font = ThemeKit.font()
	_hand_font = ThemeKit.hand()
	TurnState.set_flag("procedural_mode", true)

	_world_canvas = _WorldDrawNode.new()
	(_world_canvas as _WorldDrawNode).owner_scene = self
	add_child(_world_canvas)

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	_hud_canvas = _HudDrawNode.new()
	(_hud_canvas as _HudDrawNode).owner_scene = self
	_hud_canvas.size = Vector2(960.0, 600.0)
	_hud_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_canvas)

	_planner_btn = ThemeKit.make_button("日程地图 M", 12, 106.0, 30.0)
	_planner_btn.position = Vector2(738.0, 7.0)
	_planner_btn.pressed.connect(toggle_planner)
	_hud_layer.add_child(_planner_btn)

	_journal_btn = ThemeKit.make_button("手记 I", 12, 92.0, 30.0)
	_journal_btn.position = Vector2(852.0, 7.0)
	_journal_btn.pressed.connect(func() -> void:
		if _can_toggle_menus():
			JournalUI.toggle()
	)
	_hud_layer.add_child(_journal_btn)

	_planner = HometownPlannerUI.new()
	_planner.visible = false
	_planner.closed.connect(close_planner)
	_planner.rest_slot_requested.connect(_on_planner_rest_slot)
	_hud_layer.add_child(_planner)

	_overlay_host = Control.new()
	_overlay_host.size = Vector2(960.0, 600.0)
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_overlay_host)

	_fx = AnimFx.new()
	_fx.layer = 20
	add_child(_fx)

	for _i in 4:
		var asp := AudioStreamPlayer.new()
		asp.volume_db = -7.0
		add_child(asp)
		_sfx_pool.append(asp)

	_restore_or_init()
	_update_camera(1.0)
	_world_canvas.queue_redraw()
	_hud_canvas.queue_redraw()


func _restore_or_init() -> void:
	var restore: Dictionary = TurnState.consume_pending_restore(SCENE_PATH)
	if not restore.is_empty() and restore.has("hometown"):
		var ht: Variant = restore.get("hometown", {})
		if ht is Dictionary:
			state.from_dict(ht as Dictionary)
		area = clampi(int(restore.get("area", 0)), 0, 11)
		player_pos = Vector2(float(restore.get("px", 210.0)), float(restore.get("py", 424.0)))
		opening_done = bool(restore.get("opening_done", true))
		TurnState.start_act(_act_id_for_state())
		_show_curtain("续读进度 · " + state.date_label(), HometownState.AREA_NAMES[area], state.day_theme())
		return

	state.reset()
	area = 0
	player_pos = Vector2(210.0, 424.0)
	TurnState.start_act("prologue")
	TurnState.unlock_person("p_mama", false)
	if TurnState.has_flag("skip_hometown_opening"):
		opening_done = true
		_on_opening_finished()
	else:
		opening_done = false
		_opening = PrologueOpening.new()
		_opening.finished.connect(_on_opening_finished)
		_hud_layer.add_child(_opening)


func _on_opening_finished() -> void:
	if _opening != null and is_instance_valid(_opening):
		_opening.queue_free()
		_opening = null
	opening_done = true
	TurnState.set_flag("hometown_opening_done", true)
	_show_curtain("10月2日 · 第1天 · 归乡", "镇口 · 中巴站", "国庆七天假开始了，慢下来走回老街看看")
	_start_dialogue([
		{"s": "", "t": "中巴车尾气慢慢散在镇口风里。你习惯性摸出手机按了两下电源键——屏幕只闪了一下红格，彻底没电了。"},
		{"s": "", "t": "算了。国庆七天假，谁也没催你赶时间。沿着老街慢慢走回老宅，随时按 M 打开日程地图，看看今天老镇上谁在忙。"},
	], Callable(), {0: _set_pip.bind("prologue", "phone_closeup"), 1: _clear_pip}, Vector2(210.0, 400.0), 1.04)
	_save_checkpoint()


func skip_opening_for_test() -> void:
	if not opening_done:
		_on_opening_finished()


func _act_id_for_state() -> String:
	if state.wu_dream_done or state.recorder_found:
		return "act3"
	if state.playground_day_visited or state.chen_morning_resolved:
		return "act2"
	if state.salt_errand_started:
		return "act1"
	return "prologue"


func _play_sfx(path: String, vol_db: float = -7.0) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: Resource = load(path)
	if not (stream is AudioStream):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx % _sfx_pool.size()]
	_sfx_idx += 1
	p.stream = stream as AudioStream
	p.volume_db = vol_db
	p.play()


func _show_toast(msg: String, dur: float = 3.2) -> void:
	_toast_text = msg
	_toast_time = dur
	_toast_max = dur


func _show_curtain(tag: String, title: String, sub: String, dur: float = 2.8) -> void:
	_curtain_tag = tag
	_curtain_title = title
	_curtain_sub = sub
	_curtain_age = 0.0
	_curtain_dur = dur


func _save_checkpoint() -> void:
	if not opening_done:
		return
	var summary: String = "七日老镇 · %s 第%d天 · %s · %s" % [
		state.date_label(),
		state.day,
		state.slot_label(),
		HometownState.AREA_NAMES[clampi(area, 0, 11)],
	]
	TurnState.save_progress(SCENE_PATH, summary, {
		"hometown": state.to_dict(),
		"area": area,
		"px": player_pos.x,
		"py": player_pos.y,
		"opening_done": true,
	})


func is_in_dialogue() -> bool:
	return _dlg_idx < _dlg_queue.size()


func is_in_closeup() -> bool:
	return not _closeup_mode.is_empty()


func _can_toggle_menus() -> bool:
	return opening_done and not _transition_busy and not is_in_dialogue() and not is_in_closeup() and active_overlay == null and not choice_open and not ending_open


func _is_free_roaming() -> bool:
	return _can_toggle_menus() and not planner_open and not JournalUI.is_open()


func _set_pip(group: String, mode: String) -> void:
	if _pip_group != group or _pip_mode != mode:
		_pip_group = group
		_pip_mode = mode
		_pip_t = 0.0
		if not mode.is_empty():
			cinematics_triggered_count += 1
			if group == "prologue" and mode == "clock_reverse":
				_clock_hold = 1.45


func _clear_pip() -> void:
	_pip_group = ""
	_pip_mode = ""
	_pip_t = 0.0
	_clock_hold = 0.0


func _trigger_shake(dur: float = 0.34, amp: float = 5.4) -> void:
	_shake_t = dur
	_shake_dur = maxf(0.05, dur)
	_shake_amp = amp


func _open_closeup(mode: String, on_done: Callable = Callable()) -> void:
	_closeup_mode = mode
	_closeup_done_cb = on_done
	cinematics_triggered_count += 1
	_play_sfx("res://audio/prologue/page.wav", -9.0)


func _close_closeup() -> void:
	if _closeup_mode.is_empty():
		return
	_closeup_mode = ""
	var cb: Callable = _closeup_done_cb
	_closeup_done_cb = Callable()
	if cb.is_valid():
		cb.call()


func _play_sfx_pitch(path: String, vol_db: float = -7.0, pitch: float = 1.0) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: Resource = load(path)
	if not (stream is AudioStream):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx % _sfx_pool.size()]
	_sfx_idx += 1
	p.stream = stream as AudioStream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func open_planner() -> void:
	if not _can_toggle_menus():
		return
	if JournalUI.is_open():
		JournalUI.close()
	planner_open = true
	_planner.visible = true
	_planner.call("bind_state", state, area)
	UiChrome.animate_modal_open(_planner, 0.14)
	_play_sfx("res://audio/prologue/page.wav", -9.0)


func close_planner() -> void:
	planner_open = false
	if _planner != null:
		_planner.visible = false


func toggle_planner() -> void:
	if planner_open:
		close_planner()
	else:
		open_planner()


func _on_planner_rest_slot() -> void:
	var urgent: String = state.active_story_in_current_slot()
	if not urgent.is_empty():
		close_planner()
		_show_toast("此刻有正在进行的剧情（%s），先去看看再推进时段吧" % urgent)
		return
	close_planner()
	_advance_time_with_curtain("吹了会儿老镇的风，天色悄悄挪了一格")


func _advance_time_with_curtain(note: String) -> void:
	var urgent: String = state.active_story_in_current_slot()
	if not urgent.is_empty():
		_show_toast("此刻有待推进剧情：%s" % urgent)
		return
	if state.advance_slot(true):
		state.relax_tension(3)
		_show_curtain(state.date_label() + " · " + state.slot_label(), HometownState.AREA_NAMES[area], note)
		_play_sfx("res://audio/prologue/watch_chime.wav", -10.0)
		_save_checkpoint()
	else:
		_show_toast("夜已经深了，走回老宅卧室上床休息就能迎来明天。")


func _start_dialogue(
	lines: Array,
	on_done: Callable = Callable(),
	hooks: Dictionary = {},
	speaker_focus: Vector2 = Vector2.ZERO,
	zoom_target: float = 1.0
) -> void:
	_dlg_queue.clear()
	_dlg_hooks = hooks
	_speaker_focus_world = speaker_focus
	_cam_zoom_target = clampf(zoom_target, 1.0, 1.10)
	for entry in lines:
		if entry is Dictionary:
			var d: Dictionary = entry as Dictionary
			var spk: String = str(d.get("s", d.get("speaker", "")))
			var txt: String = str(d.get("t", d.get("text", "")))
			if not txt.is_empty():
				_dlg_queue.append({"s": spk, "t": txt})
		elif entry is Array:
			var arr: Array = entry as Array
			if arr.size() >= 2:
				var spk_a: String = str(arr[0])
				var txt_a: String = str(arr[1])
				if not txt_a.is_empty():
					_dlg_queue.append({"s": spk_a, "t": txt_a})
			elif arr.size() == 1:
				var txt_only: String = str(arr[0])
				if not txt_only.is_empty():
					_dlg_queue.append({"s": "", "t": txt_only})
	if _dlg_queue.is_empty():
		_dlg_hooks = {}
		_cam_zoom_target = 1.0
		_speaker_focus_world = Vector2.ZERO
		if on_done.is_valid():
			on_done.call()
		return
	_dlg_idx = 0
	_dlg_chars = 0.0
	_dlg_open_t = 0.0
	_dlg_done_cb = on_done
	var first: Dictionary = _dlg_queue[0]
	TurnState.push_backlog(str(first.get("s", "")), str(first.get("t", "")))
	_fire_dialogue_hook(0)


func _fire_dialogue_hook(idx: int) -> void:
	if _dlg_hooks.has(idx):
		var h: Variant = _dlg_hooks[idx]
		if h is Callable and (h as Callable).is_valid():
			(h as Callable).call()


func _advance_dialogue() -> void:
	if not is_in_dialogue():
		return
	var cur: Dictionary = _dlg_queue[_dlg_idx]
	var full_txt: String = str(cur.get("t", ""))
	if int(_dlg_chars) < full_txt.length():
		_dlg_chars = float(full_txt.length())
		return
	_dlg_idx += 1
	_dlg_chars = 0.0
	if _dlg_idx < _dlg_queue.size():
		var nxt: Dictionary = _dlg_queue[_dlg_idx]
		TurnState.push_backlog(str(nxt.get("s", "")), str(nxt.get("t", "")))
		_play_sfx("res://audio/prologue/tick.wav", -14.0)
		_fire_dialogue_hook(_dlg_idx)
	else:
		var cb: Callable = _dlg_done_cb
		_dlg_done_cb = Callable()
		_dlg_queue.clear()
		_dlg_hooks = {}
		_dlg_idx = 0
		_clear_pip()
		_cam_zoom_target = 1.0
		_speaker_focus_world = Vector2.ZERO
		if cb.is_valid():
			cb.call()


func _process(delta: float) -> void:
	elapsed += delta
	if _toast_time > 0.0:
		_toast_time = maxf(0.0, _toast_time - delta)
	if _curtain_age >= 0.0:
		_curtain_age += delta
		if _curtain_age >= _curtain_dur:
			_curtain_age = -1.0

	if not _pip_mode.is_empty():
		_pip_t += delta
	if _clock_hold > 0.0:
		_clock_hold = maxf(0.0, _clock_hold - delta)
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)

	# 游乐场四盏路灯逐盏点亮级联音效与动画推进
	if _lamp_cascade_t < 10.0:
		_lamp_cascade_t = minf(10.0, _lamp_cascade_t + delta)
		if _cascade_sfx_step < 4 and _lamp_cascade_t >= float(_cascade_sfx_step) * 0.16:
			_play_sfx_pitch("res://audio/act2/wire_click.wav", -14.0, 0.94 + float(_cascade_sfx_step) * 0.08)
			_cascade_sfx_step += 1

	# 陈守业梦境 & 吴叔修理店 & 罐头厂舞台微演出推进
	if _chen_bang_ripple_t < 1.0:
		_chen_bang_ripple_t = minf(1.0, _chen_bang_ripple_t + delta * 1.1)
	if area == 8 and dream_stage == 1 and _chen_mailbox_fold_t < 1.0:
		_chen_mailbox_fold_t = minf(1.0, _chen_mailbox_fold_t + delta * 0.75)
	if area == 8 and dream_stage >= 2 and _chen_corridor_t < 1.0:
		_chen_corridor_t = minf(1.0, _chen_corridor_t + delta * 0.48)
	if _wu_car_present and _wu_car_slide_t < 1.0:
		_wu_car_slide_t = minf(1.0, _wu_car_slide_t + delta * 0.85)
	if _wu_car_depart_t > 0.0 and _wu_car_depart_t < 1.0:
		_wu_car_depart_t = minf(1.0, _wu_car_depart_t + delta * 0.65)
	if _wu_bell_swing_t > 0.0:
		_wu_bell_swing_t = maxf(0.0, _wu_bell_swing_t - delta * 0.6)
	if _wu_tang_walk_t < 1.0:
		_wu_tang_walk_t = minf(1.0, _wu_tang_walk_t + delta * 0.8)
	if _wu_wipe_rinse_t > 0.0:
		_wu_wipe_rinse_t = maxf(0.0, _wu_wipe_rinse_t - delta * 0.5)
	if _factory_stamper_t > 0.0:
		_factory_stamper_t = maxf(0.0, _factory_stamper_t - delta * 2.2)
	if area == 11 and state.factory_steps >= 3:
		_factory_hold_t = minf(1.0, _factory_hold_t + delta * 0.5)

	var cur_obj: String = state.current_gentle_objective()
	if cur_obj != _last_objective:
		_last_objective = cur_obj
		_objective_pulse = 1.0
	elif _objective_pulse > 0.0:
		_objective_pulse = maxf(0.0, _objective_pulse - delta * 1.4)

	if is_in_dialogue():
		_dlg_open_t = minf(1.0, _dlg_open_t + delta * 5.2)
		_cinema_bar_t = minf(1.0, _cinema_bar_t + delta * 4.5)
		var cur: Dictionary = _dlg_queue[_dlg_idx]
		var full_len: int = str(cur.get("t", "")).length()
		_dlg_chars = minf(float(full_len), _dlg_chars + delta * 36.0)
	else:
		_cinema_bar_t = maxf(0.0, _cinema_bar_t - delta * 4.5)

	_process_movement(delta)
	_update_camera(delta * 8.0)

	var show_top_btns: bool = opening_done and active_overlay == null and not ending_open and not is_in_closeup()
	if _planner_btn != null:
		_planner_btn.visible = show_top_btns
	if _journal_btn != null:
		_journal_btn.visible = show_top_btns

	_world_canvas.queue_redraw()
	_hud_canvas.queue_redraw()


func _process_movement(delta: float) -> void:
	is_moving = false
	if not _is_free_roaming():
		return
	var vx: float = 0.0
	var vy: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		vx -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		vx += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		vy -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		vy += 1.0

	var v := Vector2(vx, vy)
	if v.length_squared() <= 0.001:
		return
	v = v.normalized()
	if absf(v.x) > 0.05:
		player_dir = 1 if v.x > 0.0 else -1
	var step: Vector2 = v * MOVE_SPEED * delta
	var bounds: Rect2 = _walk_bounds(area)
	var nxt := Vector2(
		clampf(player_pos.x + step.x, bounds.position.x, bounds.end.x),
		clampf(player_pos.y + step.y, bounds.position.y, bounds.end.y)
	)
	var moved: float = nxt.distance_to(player_pos)
	player_pos = nxt
	if moved > 0.1:
		is_moving = true
		walk_dist += moved
		_step_timer += delta
		if _step_timer >= 0.34:
			_step_timer = 0.0
			var foot_sfx: String = "res://audio/prologue/wood.wav" if area in [2, 3, 4, 7] else "res://audio/prologue/stone.wav"
			_play_sfx(foot_sfx, -16.0)


func _walk_bounds(a: int) -> Rect2:
	match a:
		0: return Rect2(46.0, 344.0, 868.0, 152.0)
		1: return Rect2(38.0, 358.0, 1784.0, 150.0)
		2: return Rect2(54.0, 336.0, 852.0, 154.0)
		3: return Rect2(60.0, 326.0, 840.0, 160.0)
		4:
			var max_x: float = 1432.0 if state.bridge_xiaoman_talked else 512.0
			return Rect2(46.0, 342.0, max_x - 46.0, 152.0)
		5: return Rect2(46.0, 338.0, 1388.0, 158.0)
		6: return Rect2(46.0, 342.0, 1388.0, 158.0)
		7: return Rect2(54.0, 334.0, 852.0, 156.0)
		8: return Rect2(70.0, 338.0, 820.0, 154.0)
		9: return Rect2(70.0, 340.0, 820.0, 154.0)
		10: return Rect2(54.0, 342.0, 1372.0, 154.0)
		11: return Rect2(70.0, 344.0, 820.0, 150.0)
	return Rect2(46.0, 342.0, 868.0, 152.0)


func _update_camera(weight: float) -> void:
	var sz: Vector2 = HometownArt.get_area_size(area)
	var max_cam: float = maxf(0.0, sz.x - 960.0)
	var focus_x: float = player_pos.x
	if is_in_dialogue() and _speaker_focus_world != Vector2.ZERO:
		focus_x = lerpf(player_pos.x, _speaker_focus_world.x, 0.45)
	var target: float = clampf(focus_x - 480.0, 0.0, max_cam)
	var w: float = clampf(weight, 0.0, 1.0)
	camera_x = lerpf(camera_x, target, w)
	_cam_zoom = lerpf(_cam_zoom, _cam_zoom_target, clampf(w * 0.55, 0.0, 1.0))

	var shake_off := Vector2.ZERO
	if _shake_t > 0.001:
		var mag: float = (_shake_t / _shake_dur) * _shake_amp
		shake_off = Vector2(sin(elapsed * 64.0) * mag, cos(elapsed * 52.0) * mag * 0.72)

	if _world_canvas != null:
		_world_canvas.scale = Vector2(_cam_zoom, _cam_zoom)
		# 保持视窗中心围绕 (480, 290) 轻柔推近，不偏移上下栏边界
		var z_shift_x: float = 480.0 * (1.0 - _cam_zoom)
		var z_shift_y: float = 290.0 * (1.0 - _cam_zoom)
		_world_canvas.position = Vector2(-camera_x * _cam_zoom + z_shift_x, z_shift_y) + shake_off


func _unhandled_input(event: InputEvent) -> void:
	if not opening_done or _transition_busy:
		return
	if active_overlay != null or ending_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if is_in_closeup():
				_close_closeup()
				get_viewport().set_input_as_handled()
				return
			if is_in_dialogue():
				_advance_dialogue()
				get_viewport().set_input_as_handled()
				return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode

	if is_in_closeup():
		if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_close_closeup()
			get_viewport().set_input_as_handled()
		return

	if is_in_dialogue():
		if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
		return

	if choice_open:
		if code == KEY_ESCAPE:
			_close_choice_panel(true)
			get_viewport().set_input_as_handled()
		elif code >= KEY_1 and code <= KEY_9:
			var idx: int = code - KEY_1
			if idx < _choice_callbacks.size():
				_pick_choice(idx)
				get_viewport().set_input_as_handled()
		return

	if code == KEY_M:
		if planner_open:
			close_planner()
		elif _can_toggle_menus():
			open_planner()
		get_viewport().set_input_as_handled()
		return

	if code == KEY_I:
		if planner_open:
			close_planner()
		if _can_toggle_menus() or JournalUI.is_open():
			JournalUI.toggle()
		get_viewport().set_input_as_handled()
		return

	if code == KEY_ESCAPE:
		if planner_open:
			close_planner()
		elif JournalUI.is_open():
			JournalUI.close()
		elif _is_free_roaming():
			_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if code == KEY_E and _is_free_roaming():
		interact_current_or_id("")
		get_viewport().set_input_as_handled()


# ==============================================================================
# 区域热点与无缝探索逻辑（零强制瞬移）
# ==============================================================================
func get_hotspots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var sched: Dictionary = state.get_npc_schedule()

	match area:
		0: # 镇口 · 中巴站
			if state.can_leave_for_wolf_city():
				list.append({"id": "bus_leave", "pos": Vector2(180.0, 386.0), "label": "登上返狼城的中巴车", "priority": true})
			else:
				list.append({"id": "bus_board", "pos": Vector2(180.0, 386.0), "label": "查看返程中巴时刻表"})
			list.append({"id": "town_sign", "pos": Vector2(460.0, 376.0), "label": "看看镇口红牌子"})
			list.append({"id": "to_street", "pos": Vector2(875.0, 420.0), "label": "沿老街往镇里走 →"})

		1: # 小镇老街
			list.append({"id": "to_gate", "pos": Vector2(68.0, 434.0), "label": "← 走回镇口中巴站"})
			list.append({"id": "to_home", "pos": Vector2(290.0, 368.0), "label": "推门进老宅院子"})
			list.append({"id": "to_chen_shop", "pos": Vector2(610.0, 368.0), "label": "走进老陈小卖部"})
			var chen_info: Dictionary = sched.get("chen", {}) as Dictionary
			if str(chen_info.get("pose", "")) == "street_front":
				list.append({"id": "npc_chen_street", "pos": Vector2(660.0, 398.0), "label": "跟门口摇蒲扇的陈叔打招呼"})
			var kids_info: Dictionary = sched.get("kids", {}) as Dictionary
			if str(kids_info.get("pose", "")) == "square_play":
				list.append({"id": "kids_pinwheel", "pos": Vector2(890.0, 412.0), "label": "★ 陪街心孩子们迎风转风车"})
			var zhou_info: Dictionary = sched.get("zhou", {}) as Dictionary
			if str(zhou_info.get("pose", "")) == "scrap_yard":
				var zh_lbl: String = "和废品站的老周说话" if state.npc_has_pending_story("zhou") else "★ 帮废品站老周捆纸壳 / 聊天"
				list.append({"id": "zhou_scrap", "pos": Vector2(1165.0, 398.0), "label": zh_lbl})
			else:
				list.append({"id": "scrap_stack", "pos": Vector2(1150.0, 374.0), "label": "查看废品站的纸壳堆"})
			list.append({"id": "to_playground", "pos": Vector2(1390.0, 368.0), "label": "拐进旧游乐场"})
			list.append({"id": "to_wu_shop", "pos": Vector2(1610.0, 368.0), "label": "推门进吴叔修理店"})
			var wu_info: Dictionary = sched.get("wu", {}) as Dictionary
			if str(wu_info.get("pose", "")) == "street_bench":
				list.append({"id": "npc_wu_street", "pos": Vector2(1640.0, 398.0), "label": "跟门口修收音机的吴叔打招呼"})
			list.append({"id": "to_bridge", "pos": Vector2(1795.0, 434.0), "label": "往镇东旧桥与车站走 →"})

		2: # 老宅 · 院子与客厅厨房
			list.append({"id": "to_street_from_home", "pos": Vector2(92.0, 422.0), "label": "← 走出院门回老街"})
			list.append({"id": "mud_patch", "pos": Vector2(215.0, 448.0), "label": "看看院子里的泥脚印"})
			list.append({"id": "wall_clock", "pos": Vector2(430.0, 352.0), "label": "抬头看客厅老挂钟"})
			list.append({"id": "family_photo", "pos": Vector2(535.0, 352.0), "label": "端详 1998 年全家福"})
			if state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done:
				list.append({"id": "forgot_salt_dinner", "pos": Vector2(475.0, 412.0), "label": "坐下吃晚饭（忘了买盐）", "priority": true})
			var mama_info: Dictionary = sched.get("mama", {}) as Dictionary
			var mama_pose: String = str(mama_info.get("pose", ""))
			if mama_pose == "threshold":
				list.append({"id": "mama_threshold", "pos": Vector2(190.0, 405.0), "label": "接过妈妈手里热乎的鸡蛋", "priority": true})
			elif mama_pose == "kitchen":
				if state.can_trigger_salt_errand():
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "听妈妈嘱咐去小卖部买盐", "priority": true})
				elif state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done:
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "坐下吃晚饭（忘了买盐）", "priority": true})
				else:
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "★ 在厨房帮妈妈炒菜 / 聊天"})
			elif mama_pose == "door_slit":
				var s_lbl: String = "靠近虚掩的房门听妈妈讲电话" if state.can_trigger_epilogue_phone() else "轻声看看妈妈房门"
				list.append({"id": "mama_door_slit", "pos": Vector2(660.0, 348.0), "label": s_lbl})
			list.append({"id": "to_bedroom", "pos": Vector2(868.0, 410.0), "label": "走进我的卧室 →"})

		3: # 老宅 · 我的卧室
			list.append({"id": "to_living", "pos": Vector2(96.0, 406.0), "label": "← 走回老宅客厅"})
			var desk_lbl: String = "★ 书桌 · 写今日假期日记"
			if not state.watch_taken:
				desk_lbl = "翻看旧日记本与抽屉里的旧手表"
			elif state.mama_phone_heard and not state.moon_watch_decided:
				desk_lbl = "月光下端详慢走的旧手表"
			list.append({"id": "bedroom_desk", "pos": Vector2(460.0, 348.0), "label": desk_lbl})
			var bed_lbl: String = "★ 上床睡觉（迎来下一天）" if state.slot == HometownState.SLOT_NIGHT else "★ 歇一会儿 / 上床睡到明天"
			list.append({"id": "bedroom_bed", "pos": Vector2(675.0, 372.0), "label": bed_lbl})
			var cab_lbl: String = "从东柜翻出磕角旧录音机" if state.can_find_old_recorder() else "看看东屋旧木柜"
			list.append({"id": "east_cabinet", "pos": Vector2(835.0, 352.0), "label": cab_lbl})

		4: # 老陈小卖部（前店与内宅）
			list.append({"id": "to_street_from_shop", "pos": Vector2(86.0, 424.0), "label": "← 走出小卖部回老街"})
			var xm_info: Dictionary = sched.get("xiaoman", {}) as Dictionary
			if str(xm_info.get("pose", "")) == "morning_front":
				list.append({"id": "xiaoman_morning", "pos": Vector2(180.0, 424.0), "label": "和门前背着吉他的陈小满说话", "priority": true})
			list.append({"id": "shop_freezer", "pos": Vector2(230.0, 358.0), "label": "打开冰柜拿瓶冰橘子汽水"})
			var chen_shop: Dictionary = sched.get("chen", {}) as Dictionary
			if str(chen_shop.get("pose", "")) == "counter":
				if state.salt_errand_started and not state.shop_slam_seen:
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "向陈叔买一袋盐", "priority": true})
				elif state.can_trigger_chen_morning_farewell():
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "听陈叔说门前的小满", "priority": true})
				else:
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "★ 帮陈叔理货 / 聊天"})
			if state.bridge_xiaoman_talked:
				list.append({"id": "chen_trash", "pos": Vector2(640.0, 368.0), "label": "翻看垃圾桶里撕碎的报名表"})
				if str(xm_info.get("pose", "")) == "living":
					list.append({"id": "xiaoman_living", "pos": Vector2(785.0, 396.0), "label": "看桌上的《出城记》与陈小满聊聊"})
				else:
					list.append({"id": "chen_score_table", "pos": Vector2(785.0, 396.0), "label": "查看桌上的手写谱子"})
				list.append({"id": "chen_drawer", "pos": Vector2(935.0, 356.0), "label": "查看客厅书桌抽屉里的排练通知"})
				list.append({"id": "chen_lockbox", "pos": Vector2(1140.0, 366.0), "label": "检查床头柜的四位黄铜密码盒"})
				list.append({"id": "chen_mat", "pos": Vector2(1245.0, 438.0), "label": "掀开凉席边角查看折起的存折"})
				list.append({"id": "chen_guitar", "pos": Vector2(1355.0, 362.0), "label": "试着拨响窗边落灰的老木吉他"})

		5: # 镇东旧桥 · 河岸与老镇车站
			list.append({"id": "to_street_from_bridge", "pos": Vector2(84.0, 422.0), "label": "← 走回小镇老街"})
			if not state.npc_has_pending_story("xiaoman"):
				list.append({"id": "river_skip", "pos": Vector2(330.0, 456.0), "label": "★ 蹲在河岸打水漂" if state.slot != HometownState.SLOT_NIGHT else "听深夜老河水声"})
			var xm_br: Dictionary = sched.get("xiaoman", {}) as Dictionary
			if str(xm_br.get("pose", "")) == "bridge_guitar":
				list.append({"id": "xiaoman_bridge", "pos": Vector2(730.0, 386.0), "label": "走近桥栏上抱吉他的陈小满", "priority": true})
			list.append({"id": "station_board", "pos": Vector2(1120.0, 352.0), "label": "查看老镇车站时刻牌"})
			var st_lbl: String = "向窗口查询 2023-08-17 乘车记录" if TurnState.has_flag("a1_station_unlocked") else "和老镇车站售票员打听近况"
			list.append({"id": "station_window", "pos": Vector2(1285.0, 358.0), "label": st_lbl})

		6: # 旧游乐场
			list.append({"id": "to_street_from_pg", "pos": Vector2(84.0, 428.0), "label": "← 走回小镇老街"})
			if state.slot != HometownState.SLOT_NIGHT:
				list.append({"id": "pg_swing_day", "pos": Vector2(615.0, 386.0), "label": "看看锈迹斑斑的老秋千"})
				list.append({"id": "pg_shed_day", "pos": Vector2(1140.0, 378.0), "label": "张望工具棚里的旧镜片与发卡"})
				var zh_d: Dictionary = sched.get("zhou", {}) as Dictionary
				if str(zh_d.get("pose", "")) == "day_parts":
					list.append({"id": "pg_zhou_day", "pos": Vector2(920.0, 412.0), "label": "跟蹲在角落捡零件的老周说话"})
			else:
				if not state.zhou_circuit_done:
					list.append({"id": "pg_circuit", "pos": Vector2(330.0, 368.0), "label": "检查游乐场老路灯电路箱", "priority": true})
				elif not state.zhou_mirrors_done:
					list.append({"id": "pg_mirrors", "pos": Vector2(920.0, 392.0), "label": "借手电与小镜片折光照亮暗角", "priority": true})
				elif not state.zhou_choice_done:
					list.append({"id": "pg_zhou_night", "pos": Vector2(618.0, 392.0), "label": "走向暗灯下拧螺丝的老周", "priority": true})
				else:
					list.append({"id": "pg_swing_after", "pos": Vector2(618.0, 392.0), "label": "在亮着彩灯的秋千前驻足"})

		7: # 吴叔修理店
			list.append({"id": "to_street_from_wu", "pos": Vector2(92.0, 422.0), "label": "← 走回小镇老街"})
			if not state.npc_has_pending_story("wu"):
				list.append({"id": "wu_radio", "pos": Vector2(690.0, 358.0), "label": "★ 调一调柜台上的老收音机频道"})
			var wu_lbl: String = "和修理台后的吴叔聊聊"
			var wu_prio: bool = false
			if state.recorder_found and not state.wu_repair_done:
				wu_lbl = "把旧录音机递给吴叔检修"
				wu_prio = true
			elif state.wu_repair_done and not state.tang_farewell_done:
				wu_lbl = "听吴叔与唐棠重放那盘旧磁带"
				wu_prio = true
			list.append({"id": "wu_bench", "pos": Vector2(455.0, 366.0), "label": wu_lbl, "priority": wu_prio})

		8: # 梦境 · 陈守业
			var c_lbl: String = "触碰二十岁琴架上的光"
			if dream_stage == 1:
				c_lbl = "翻开邮筒旁一沓退稿信"
			elif dream_stage >= 2:
				c_lbl = "看他把吉他收起，走回老镇小卖部"
			list.append({"id": "dream_chen_step", "pos": Vector2(480.0, 392.0), "label": c_lbl, "priority": true})

		9: # 梦境 · 周德海与阳光下的秋千
			if dream_stage == 0:
				list.append({"id": "dream_zhou_screw", "pos": Vector2(480.0, 396.0), "label": "盯住秋千铁链上微微晃动的旧螺丝", "priority": true})
			elif dream_stage == 1:
				list.append({"id": "dream_zhou_shoe", "pos": Vector2(535.0, 418.0), "label": "走近沙地里那只沾灰的小红鞋", "priority": true})
			else:
				list.append({"id": "dream_zhou_basin", "pos": Vector2(640.0, 415.0), "label": "看老周蹲在水盆边默默擦净红鞋", "priority": true})

		10: # 梦境 · 吴长庚的青灰土路
			if not wu_road_spoken:
				list.append({"id": "dream_wu_meet", "pos": Vector2(560.0, 404.0), "label": "走近青灰土路上等人的身影", "priority": true})
			else:
				list.append({"id": "dream_wu_end", "pos": Vector2(1080.0, 404.0), "label": "沿着土路向前，目送她走远", "priority": true})

		11: # 尾声 · 狼城罐头厂
			var f_lbl: String = "把眼前的菠萝罐头放正（%d / 3）" % (state.factory_steps + 1)
			list.append({"id": "factory_can", "pos": Vector2(480.0, 404.0), "label": f_lbl, "priority": true})

	return list


func _nearest_hotspot() -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INTERACT_RADIUS
	for hs in get_hotspots():
		var hp: Vector2 = hs.get("pos", Vector2.ZERO) as Vector2
		var d: float = player_pos.distance_to(hp)
		if d < best_d:
			best_d = d
			best = hs
	return best


func interact_current_or_id(target_id: String = "") -> bool:
	var hs: Dictionary = {}
	if target_id.is_empty():
		hs = _nearest_hotspot()
	else:
		for cand in get_hotspots():
			if str(cand.get("id", "")) == target_id:
				hs = cand
				break
	if hs.is_empty():
		return false
	_dispatch_hotspot(str(hs.get("id", "")))
	return true


func _travel_to(target_area: int, spawn: Vector2, use_door: bool = false, after_cb: Callable = Callable()) -> void:
	if _transition_busy:
		return
	_transition_busy = true
	if use_door:
		_play_sfx("res://audio/prologue/latch.wav", -8.0)
	var mid_fn: Callable = func() -> void:
		area = target_area
		player_pos = spawn
		_update_camera(1.0)
		_on_enter_area(target_area)
	var done_fn: Callable = func() -> void:
		_transition_busy = false
		_save_checkpoint()
		if after_cb.is_valid():
			after_cb.call()
	if use_door:
		_fx.call("play_door_open", func() -> void:
			mid_fn.call()
			_fx.call("door_reveal", done_fn)
		)
	else:
		_fx.call("play_location_wipe", mid_fn, done_fn)


func _on_enter_area(a: int) -> void:
	if a == 2 and not state.arrived_home:
		state.arrived_home = true
		_show_curtain("回到老宅", HometownState.AREA_NAMES[2], "客厅墙上的老挂钟慢慢走着")
		_start_dialogue([
			{"s": "", "t": "推开院门，熟悉的米饭香和一点油烟味扑面而来。"},
			{"s": "", "t": "放下包，先在屋里转转——看看客厅的老挂钟，再去自己卧室翻翻旧书桌。"},
		])
	elif a == 6 and state.slot != HometownState.SLOT_NIGHT and not state.playground_day_visited:
		state.playground_day_visited = true
		TurnState.start_act("act2")
		_show_curtain("旧游乐场 · 白昼", HometownState.AREA_NAMES[6], "午后阳光有点刺眼，滑梯和秋千都锈了")
		_start_dialogue(Act2Data.DLG_B01_ARRIVE)
	elif a == 6 and state.slot == HometownState.SLOT_NIGHT and state.playground_day_visited and not state.zhou_night_discovered:
		state.night_clink_heard = true
		state.zhou_night_discovered = true
		_play_sfx("res://audio/act2/metal_clink.wav", -6.0)
		_show_curtain("旧游乐场 · 深夜", HometownState.AREA_NAMES[6], "黑灯瞎火里传来一阵拧紧螺丝的轻响")
		var night_lines: Array = []
		night_lines.append_array(Act2Data.DLG_B02_FOLLOW_SWING)
		night_lines.append_array(Act2Data.DLG_B02_FOLLOW_RITUAL)
		night_lines.append_array(Act2Data.DLG_B02_FOLLOW_WRITE)
		_start_dialogue(
			night_lines,
			Callable(),
			{0: _set_pip.bind("act2", "bedroom_lantern"), 1: _set_pip.bind("act2", "swing_chain"), 3: _set_pip.bind("act2", "zhou_log_pen")},
			Vector2(618.0, 386.0),
			1.06
		)
	else:
		_show_curtain(state.date_label() + " · " + state.slot_label(), HometownState.AREA_NAMES[a], state.day_theme(), 2.0)


func _dispatch_hotspot(id: String) -> void:
	match id:
		# --- 连通步行切换 ---
		"to_street":
			_travel_to(1, Vector2(116.0, 434.0), false)
		"to_gate":
			_travel_to(0, Vector2(815.0, 420.0), false)
		"to_home":
			_travel_to(2, Vector2(138.0, 422.0), true)
		"to_street_from_home":
			_travel_to(1, Vector2(290.0, 404.0), true)
		"to_bedroom":
			_travel_to(3, Vector2(138.0, 406.0), true)
		"to_living":
			_travel_to(2, Vector2(822.0, 410.0), true)
		"to_chen_shop":
			var sched_c: Dictionary = state.get_npc_schedule()
			var c_pose: String = str((sched_c.get("chen", {}) as Dictionary).get("pose", ""))
			if c_pose == "closed":
				_start_dialogue([{"s": "", "t": "小卖部的卷帘门拉下来了，明天白天再过来吧。"}])
			else:
				_travel_to(4, Vector2(130.0, 424.0), true)
		"to_street_from_shop":
			_travel_to(1, Vector2(610.0, 404.0), true)
		"to_bridge":
			_travel_to(5, Vector2(130.0, 422.0), false)
		"to_street_from_bridge":
			_travel_to(1, Vector2(1748.0, 434.0), false)
		"to_playground":
			_travel_to(6, Vector2(130.0, 428.0), false)
		"to_street_from_pg":
			_travel_to(1, Vector2(1390.0, 404.0), false)
		"to_wu_shop":
			if state.slot == HometownState.SLOT_NIGHT:
				_start_dialogue([{"s": "", "t": "街尾修理店拉上了铁门，里头早熄了灯。"}])
			else:
				_travel_to(7, Vector2(136.0, 422.0), true)
		"to_street_from_wu":
			_travel_to(1, Vector2(1610.0, 404.0), true)

		# --- Area 0: 镇口 ---
		"town_sign":
			state.sign_seen = true
			_start_dialogue([
				{"s": "", "t": "铁皮牌子上的红漆晒得发白，边角卷起一点锈。"},
				{"s": "", "t": "「离家那年嫌它土，今年回来，倒觉得这行褪色的字让人松了口气。」"},
			])
		"bus_board":
			var rem: int = state.days_until_return()
			_start_dialogue([
				{"s": "", "t": "褪色的站牌写着：每日 07:30 发往狼城客运东站。"},
				{"s": "", "t": "今天是 %s，距离 10月7日 返程还有 %d 天。不用急，还有时间慢慢走。" % [state.date_label(), rem]},
			])
		"bus_leave":
			_open_choice_panel("10月7日 · 返程中巴", "清晨的中巴车正怠速等着。要拎着妈妈装的鸡蛋上车回狼城吗？", [
				{"label": "上车回狼城（进入尾声与七日回忆）", "cb": _board_return_bus},
				{"label": "再在老镇里多走两步", "cb": Callable()},
			])

		# --- Area 1: 老街日常与 NPC ---
		"npc_chen_street":
			state.met_chen = true
			TurnState.unlock_person("p_chen", false)
			_chat_npc("chen")
		"npc_wu_street":
			state.met_wu = true
			TurnState.unlock_person("p_wu", false)
			_chat_npc("wu")
		"kids_pinwheel":
			state.met_kids = true
			_open_choice_panel("街心空地 · 孩子们", "三个小孩举着彩色纸风车追风跑过，笑着把一只塞进你手里。", [
				{"label": "★ 陪孩子们迎风转风车（日常小游戏）", "cb": _open_minigame_pinwheel},
				{"label": "站着听孩子们聊两句", "cb": _chat_npc.bind("kids")},
			])
		"zhou_scrap":
			state.met_zhou = true
			TurnState.unlock_person("p_zhou", false)
			if state.npc_has_pending_story("zhou"):
				_start_dialogue([{"s": "老周", "t": "「……纸壳不急。等空了去旧游乐场那头转转吧。」"}])
			else:
				_open_choice_panel("废品站 · 老周", "老周蹲在纸壳堆旁，粗糙的手指正把瓦楞纸板一张张压平。", [
					{"label": "★ 蹲下来帮老周捆纸壳（日常小游戏）", "cb": _open_minigame_chores.bind("zhou_cardboard")},
					{"label": "和老周说两句话", "cb": _chat_npc.bind("zhou")},
				])
		"scrap_stack":
			_start_dialogue([{"s": "", "t": "瓦楞纸板叠得方方正正，白尼龙绳系着利落的活结。老周这会儿大概去旧游乐场那头了。"}])

		# --- Area 2: 老宅客厅厨房 ---
		"mud_patch":
			state.footprints_seen = true
			_play_sfx("res://audio/prologue/mud.wav", -10.0)
			_start_dialogue([{"s": "", "t": "墙根下的泥地还潮着，踩上去留下一枚浅浅鞋印——小时候下雨天总把这里踩得满院子泥点。"}])
		"wall_clock":
			if not state.clock_glitched:
				state.clock_glitched = true
				_play_sfx("res://audio/prologue/watch_chime.wav", -8.0)
				_start_dialogue([
					{"s": "", "t": "客厅的老木框挂钟嘀嗒走着——刚才一晃神，秒针竟然清清楚楚倒退了一格。"},
					{"s": "", "t": "再定睛一看，又规规矩矩往前走了。老镇的时间，总比手机上慢半拍。"},
				], Callable(), {0: _set_pip.bind("prologue", "clock_reverse")}, Vector2(430.0, 260.0), 1.06)
			else:
				_start_dialogue([{"s": "", "t": "现在是 %s %s。挂钟慢悠悠地响着，不催人。" % [state.date_label(), state.slot_label()]}])
		"family_photo":
			_open_closeup("photo_1998", _on_photo_1998_closed)
		"mama_kitchen":
			if state.can_trigger_salt_errand():
				state.salt_errand_started = true
				TurnState.start_act("act1")
				if state.slot < HometownState.SLOT_DUSK:
					state.slot = HometownState.SLOT_DUSK
				_start_dialogue(
					Act1Data.DLG_A01_KITCHEN,
					_on_salt_errand_done,
					{0: _set_pip.bind("act1", "mama_hair")},
					Vector2(710.0, 366.0),
					1.06
				)
			elif state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done:
				_dispatch_hotspot("forgot_salt_dinner")
			else:
				_open_choice_panel("老宅厨房 · 妈妈", "油锅正热，妈妈系着洗得发白的围裙在灶台边忙活。", [
					{"label": "★ 接过锅铲帮妈妈炒个菜（日常小游戏）", "cb": _open_minigame_cook},
					{"label": "靠在门框边和妈妈聊两句", "cb": _chat_npc.bind("mama")},
				])
		"forgot_salt_dinner":
			state.forgot_salt_dinner_done = true
			state.slot = HometownState.SLOT_NIGHT
			state.relax_tension(6)
			_start_dialogue(HometownDialogue.DLG_FORGOT_SALT_DINNER, _on_forgot_salt_done, {}, Vector2(475.0, 408.0), 1.05)
		"mama_door_slit":
			if state.can_trigger_epilogue_phone():
				state.mama_phone_heard = true
				_play_sfx("res://audio/act3/phone_muffled.wav", -8.0)
				_start_dialogue(
					Act3Data.DLG_E01_PACK_AND_PHONE,
					_on_mama_phone_done,
					{1: _set_pip.bind("act3", "mama_phone")},
					Vector2(660.0, 300.0),
					1.06
				)
			else:
				_start_dialogue(HometownDialogue.get_npc_daily_banter("mama", state))
		"mama_threshold":
			state.dawn_eggs_received = true
			state.relax_tension(8)
			_start_dialogue(
				Act3Data.DLG_E02_DAWN_LEAVE.slice(0, 3),
				_on_dawn_eggs_done,
				{0: _set_pip.bind("act3", "mama_eggs")},
				Vector2(190.0, 398.0),
				1.06
			)

		# --- Area 3: 卧室 ---
		"bedroom_desk":
			if not state.watch_taken:
				state.diary_read = true
				state.watch_taken = true
				TurnState.unlock_item("e_watch")
				_open_closeup("diary", _on_first_diary_closed)
			elif state.mama_phone_heard and not state.moon_watch_decided:
				_open_tang_props("watch_moon")
			else:
				_open_diary_menu()
		"bedroom_bed":
			_open_bed_menu()
		"east_cabinet":
			if state.can_find_old_recorder():
				state.recorder_found = true
				TurnState.start_act("act3")
				TurnState.unlock_item("c3_recorder")
				_play_sfx("res://audio/act3/tape_click.wav", -7.0)
				_start_dialogue(Act3Data.DLG_C01_RECORDER_PICK, _on_recorder_picked, {}, Vector2(835.0, 352.0), 1.05)
			else:
				_start_dialogue([{"s": "", "t": "东屋木柜里摞着旧课本和铁皮盒，散发着淡淡的樟脑味。"}])

		# --- Area 4: 老陈小卖部 ---
		"shop_freezer":
			_play_sfx("res://audio/prologue/freezer.wav", -10.0)
			state.relax_tension(2)
			_start_dialogue(
				[{"s": "", "t": "冰柜发出熟悉的嗡嗡低响。你拧开一瓶橘子汽水，绿玻璃瓶身凝满冷气水珠，甜丝丝的汽泡直冲鼻尖。"}],
				Callable(),
				{0: _set_pip.bind("prologue", "soda_closeup")},
				Vector2(230.0, 358.0),
				1.05
			)
		"chen_counter":
			if state.salt_errand_started and not state.shop_slam_seen:
				state.shop_slam_seen = true
				state.shop_chen_talked = true
				state.slot = HometownState.SLOT_NIGHT
				_play_sfx("res://audio/act1/door_slam.wav", -5.0)
				_trigger_shake(0.36, 6.2)
				_start_dialogue(
					Act1Data.DLG_A01_SHOP_PART1 + Act1Data.DLG_A01_SHOP_PART2,
					_on_shop_slam_done,
					{2: _on_slam_beat_bottle},
					Vector2(390.0, 358.0),
					1.06
				)
			elif state.can_trigger_chen_morning_farewell():
				_start_dialogue(
					[{"s": "陈守业", "t": "「别忙活货架了，小满背着琴就在门口站着呢，你先过去跟她说两句吧。」"}],
					_open_xiaoman_farewell_choice,
					{},
					Vector2(390.0, 358.0),
					1.05
				)
			else:
				_open_choice_panel("老陈小卖部 · 柜台", "陈守业在柜台后慢慢算着零钱，新到的一箱汽水和调料还没归位。", [
					{"label": "★ 帮陈叔把新货理上货架（日常小游戏）", "cb": _open_minigame_chores.bind("chen_stock")},
					{"label": "和陈叔拉两句家常", "cb": _chat_npc.bind("chen")},
				])
		"chen_trash":
			_open_signup_puzzle()
		"xiaoman_living":
			_start_dialogue(HometownDialogue.get_npc_daily_banter("xiaoman", state), func() -> void:
				_open_act1_doc("score")
			)
		"chen_score_table":
			_open_act1_doc("score")
		"chen_drawer":
			TurnState.set_flag("rehearsal_notice_read", true)
			TurnState.set_flag("a1_station_unlocked", true)
			_open_act1_doc("rehearsal")
		"chen_lockbox":
			_open_lockbox_puzzle()
		"chen_mat":
			TurnState.set_flag("a1_mat_savings", true)
			_start_dialogue([
				{"s": "", "t": "凉席底下压着一本折起角的旧存折，每一笔几十几百的零碎存款都写着同一行备注：给小满留着。"},
			], func() -> void: _save_checkpoint())
		"chen_guitar":
			_open_guitar_puzzle()
		"xiaoman_morning":
			_open_xiaoman_farewell_choice()

		# --- Area 5: 镇东旧桥与车站 ---
		"river_skip":
			if state.shop_slam_seen and not state.bridge_xiaoman_talked:
				_dispatch_hotspot("xiaoman_bridge")
			elif state.slot == HometownState.SLOT_NIGHT:
				_start_dialogue([{"s": "", "t": "夜色把河面映得像一条银带，白天再来河边挑几块扁石片打水漂吧。"}])
			else:
				_open_minigame_stone_skip()
		"xiaoman_bridge":
			state.bridge_xiaoman_talked = true
			_play_sfx("res://audio/act1/river_wind.wav", -9.0)
			var bridge_lines: Array = []
			bridge_lines.append_array(Act1Data.DLG_A02_BRIDGE_OPEN)
			bridge_lines.append_array(Act1Data.DLG_A02_BRIDGE_END.slice(0, 4))
			_start_dialogue(
				bridge_lines,
				_on_bridge_talk_done,
				{1: _set_pip.bind("act1", "bridge_strings")},
				Vector2(730.0, 386.0),
				1.06
			)
		"station_board":
			_start_dialogue([{"s": "", "t": "发黄的班车时刻表贴在砖墙上，一天只有寥寥几班发往外头的车。"}])
		"station_window":
			if TurnState.has_flag("a1_station_unlocked"):
				_start_dialogue(
					[{"s": "售票员", "t": "「2023 年 8 月 17 号？我翻翻泛黄的登记簿……哎，确实有一张陈守业的名字，买的是往返票。」"}],
					_open_act1_doc.bind("station"),
					{0: _set_pip.bind("act1", "station_ledger")},
					Vector2(1285.0, 358.0),
					1.05
				)
			else:
				_start_dialogue(HometownDialogue.get_npc_daily_banter("station_clerk", state))

		# --- Area 6: 旧游乐场 ---
		"pg_swing_day":
			_play_sfx("res://audio/act2/swing_creak.wav", -8.0)
			_start_dialogue(Act2Data.DLG_B01_SWING)
		"pg_shed_day":
			state.zhou_shed_noticed = true
			_start_dialogue(Act2Data.DLG_B03_TOOLSHED_MIRRORS)
		"pg_zhou_day":
			state.met_zhou = true
			_start_dialogue(Act2Data.DLG_B01_ZHOU_FIRST, func() -> void:
				_show_toast("老周收起旧螺丝离开了……深夜时分再回游乐场看看吧")
				_save_checkpoint()
			)
		"pg_circuit":
			_open_circuit_puzzle()
		"pg_mirrors":
			_open_mirrors_puzzle()
		"pg_zhou_night":
			_open_zhou_night_choice()
		"pg_swing_after":
			_start_dialogue([{"s": "", "t": "四盏彩灯把老秋千的影子拉得很长，螺丝拧得严丝合缝，不再晃了。"}])

		# --- Area 7: 吴叔修理店 ---
		"wu_radio":
			if (state.recorder_found and not state.wu_repair_done) or (state.wu_repair_done and not state.tang_farewell_done):
				_dispatch_hotspot("wu_bench")
			else:
				_open_minigame_radio()
		"wu_bench":
			if state.recorder_found and not state.wu_repair_done:
				state.wu_tape_spotted = true
				_play_sfx("res://audio/act3/tape_click.wav", -8.0)
				_start_dialogue(
					Act3Data.DLG_C01_TAPE_FOUND,
					_open_repair_puzzle,
					{2: _set_pip.bind("act3", "wu_freeze")},
					Vector2(455.0, 366.0),
					1.06
				)
			elif state.wu_repair_done and not state.tang_farewell_done:
				_wu_car_present = true
				_wu_car_slide_t = 0.0
				_wu_bell_swing_t = 1.0
				_wu_tang_walk_t = 0.0
				_play_sfx("res://audio/act3/car_hum.wav", -8.0)
				_play_sfx("res://audio/act3/bell_door.wav", -6.0)
				_start_dialogue(
					Act3Data.DLG_C02_TANG_ARRIVAL,
					_open_tang_props.bind("album"),
					{2: _set_pip.bind("act3", "wu_freeze"), 4: _on_tang_wu_hands_beat},
					Vector2(480.0, 366.0),
					1.06
				)
			else:
				_open_choice_panel("街尾修理店 · 吴叔", "电烙铁飘着淡淡松香，吴叔透过厚镜片冲你点了点头。", [
					{"label": "★ 调一调柜台上的老收音机（日常小游戏）", "cb": _open_minigame_radio},
					{"label": "坐矮凳上和吴叔聊两句", "cb": _chat_npc.bind("wu")},
				])

		# --- Area 8: 梦境 · 陈守业 ---
		"dream_chen_step":
			chen_dream_visited[dream_stage] = true
			if dream_stage == 0:
				_chen_bang_ripple_t = 0.0
				_trigger_shake(0.28, 4.8)
				_play_sfx("res://audio/act1/desk_bang.wav", -6.0)
				_start_dialogue([
					{"s": "", "t": "二十岁的陈守业抱着木吉他坐在排练房里，琴弦亮得像那年夏天的晚风。"},
					{"s": "年轻的陈守业", "t": "「等攒够路费，我们就去省城录一盘真正的磁带。」"},
				], _advance_chen_dream.bind(1), {}, Vector2(480.0, 360.0), 1.06)
			elif dream_stage == 1:
				_chen_mailbox_fold_t = 0.0
				_play_sfx("res://audio/act1/paper_rustle.wav", -7.0)
				_start_dialogue([
					{"s": "", "t": "邮筒边落了一摞没拆封的退稿信。母亲生病的消息和房租单在同一周寄到。"},
					{"s": "年轻的陈守业", "t": "「……先回去把小卖部顶起来吧。就顶一年。」"},
				], _advance_chen_dream.bind(2), {}, Vector2(480.0, 360.0), 1.06)
			else:
				_chen_corridor_t = 0.0
				_play_sfx("res://audio/act1/guitar_chord.wav", -7.0)
				_start_dialogue([
					{"s": "", "t": "那一顶，就是二十多年。吉他收进床底，他把最怕女儿摔疼的那条路，藏进了脾气里。"},
				], _finish_chen_dream, {}, Vector2(480.0, 360.0), 1.06)

		# --- Area 9: 梦境 · 周德海与阳光下的秋千 ---
		"dream_zhou_screw":
			_start_dialogue(
				HometownDialogue.DLG_ZHOU_DREAM_SCREW,
				_on_zhou_dream_snap_beat,
				{0: _set_pip.bind("zhou_dream", "screw_wobble")},
				Vector2(480.0, 310.0),
				1.06
			)
		"dream_zhou_shoe":
			dream_stage = 2
			_play_sfx("res://audio/act3/water_rinse.wav", -8.0)
			_start_dialogue(
				HometownDialogue.DLG_ZHOU_DREAM_SHOES,
				_finish_zhou_dream,
				{0: _set_pip.bind("zhou_dream", "red_shoes_basin")},
				Vector2(640.0, 410.0),
				1.06
			)
		"dream_zhou_basin":
			_finish_zhou_dream()

		# --- Area 10: 梦境 · 吴长庚 ---
		"dream_wu_meet":
			wu_road_spoken = true
			_start_dialogue(Act3Data.DLG_C04_CLASSROOM, Callable(), {}, Vector2(560.0, 390.0), 1.05)
		"dream_wu_end":
			wu_tape_rewound = true
			_start_dialogue(Act3Data.DLG_C04_DIRT_ROAD, _finish_wu_dream, {}, Vector2(1080.0, 390.0), 1.06)

		# --- Area 11: 尾声 · 狼城罐头厂 ---
		"factory_can":
			state.factory_steps += 1
			_factory_stamper_t = 1.0
			_trigger_shake(0.18, 3.2)
			_play_sfx("res://audio/act3/can_clang.wav", -8.0)
			if state.factory_steps == 1:
				_start_dialogue(
					[{"s": "", "t": "传送带匀速往前挪动。过期凤梨罐头哗啦倒进铁皮桶，这一次你没有觉得喘不过气。"}],
					Callable(),
					{0: _set_pip.bind("act3", "pineapple_cans")},
					Vector2(480.0, 360.0),
					1.05
				)
			elif state.factory_steps == 2:
				_start_dialogue(
					[{"s": "", "t": "身旁工位换了新人的工牌。手腕上的老表比车间电子钟慢几分钟，你笑了笑，没有去调快它。"}],
					Callable(),
					{0: _set_pip.bind("act3", "badge_109")},
					Vector2(480.0, 360.0),
					1.05
				)
			else:
				state.finale_done = true
				_factory_hold_t = 0.01
				_start_dialogue(
					Act3Data.DLG_E03_FACTORY_END,
					_open_epilogue_card,
					{1: _set_pip.bind("act3", "pineapple_cans"), 2: _set_pip.bind("act3", "badge_109")},
					Vector2(480.0, 360.0),
					1.06
				)


func _on_photo_1998_closed() -> void:
	_start_dialogue([{"s": "", "t": "照片背面写着「1998年夏，老街秋千」。压在玻璃板下二十多年，边角都微微发卷了。"}])


func _on_first_diary_closed() -> void:
	_play_sfx("res://audio/prologue/watch_chime.wav", -7.0)
	_start_dialogue([
		{"s": "", "t": "拉开抽屉，那块表盘泛黄的旧手表还在，走得比手机慢几分钟，却一直没停。你把它戴回腕上。"},
		{"s": "", "t": "（之后每天都可以回书桌前，写下一句属于今天的假期日记。）"},
	], _save_checkpoint, {0: _set_pip.bind("prologue", "watch_closeup")}, Vector2(460.0, 348.0), 1.05)


func _on_salt_errand_done() -> void:
	_show_toast("妈妈托你去老陈小卖部买袋盐——走出院门往老街走就行")
	_save_checkpoint()


func _on_forgot_salt_done() -> void:
	_show_toast("吃过晚饭夜深了，回卧室写写日记、上床休息吧")
	_save_checkpoint()


func _on_mama_phone_done() -> void:
	_show_toast("妈妈在电话里替你报着平安……回卧室书桌前看看那块旧手表吧")
	_save_checkpoint()


func _on_dawn_eggs_done() -> void:
	_show_toast("带着还温热的白煮蛋，走去镇口中巴站乘车回狼城吧")
	_save_checkpoint()


func _on_recorder_picked() -> void:
	_show_toast("翻出了磕角旧录音机，有空带去街尾吴叔修理店看看")
	_save_checkpoint()


func _on_slam_beat_bottle() -> void:
	_play_sfx("res://audio/act1/bottle_roll.wav", -7.0)


func _on_shop_slam_done() -> void:
	_show_toast("陈小满抱着吉他冲出了店门——往镇东旧桥方向找找她吧")
	_save_checkpoint()


func _on_bridge_talk_done() -> void:
	_show_toast("和小满聊完已近饭点——自己慢慢走回老宅吃晚饭吧")
	_save_checkpoint()


func _on_tang_wu_hands_beat() -> void:
	_wu_stool_wiped = true
	_wu_water_placed = true
	_wu_wipe_rinse_t = 1.0
	_play_sfx("res://audio/act3/water_rinse.wav", -9.0)
	_set_pip("act3", "wu_hands")


func _advance_chen_dream(next_stage: int) -> void:
	dream_stage = next_stage


func _finish_chen_dream() -> void:
	state.chen_dream_done = true
	_wake_from_dream("晨光透进老宅卧室，你记起了陈守业二十岁的模样。")


func _on_zhou_dream_snap_beat() -> void:
	_play_sfx("res://audio/act2/metal_clink.wav", -4.0)
	_trigger_shake(0.34, 6.2)
	dream_stage = 1
	_start_dialogue(HometownDialogue.DLG_ZHOU_DREAM_SNAP, Callable(), {}, Vector2(480.0, 340.0), 1.06)


func _finish_zhou_dream() -> void:
	state.zhou_dream_done = true
	_wake_from_dream("晨风吹动窗帘，你终于懂得老周为何总在夜里默默拧紧每颗螺丝。")


func _finish_wu_dream() -> void:
	state.wu_dream_done = true
	_wake_from_dream("醒来时天边泛着清亮白光，旧收音机里的老歌好像还在耳畔回响。")


func _chat_npc(npc_id: String) -> void:
	_start_dialogue(HometownDialogue.get_npc_daily_banter(npc_id, state))


func _board_return_bus() -> void:
	_play_sfx("res://audio/act3/car_hum.wav", -7.0)
	_travel_to(11, Vector2(210.0, 412.0), false, _on_arrive_factory)


func _on_arrive_factory() -> void:
	_show_curtain("尾声 · 回到狼城", "罐头厂四号流水线", "国庆七天假结束了，但心里有些东西不一样了")


func _write_diary_entry(entry: String, relax_v: int) -> void:
	state.diary_days_written.append(state.day)
	var date_tag: String = state.date_label()
	var saved_entry: String = entry if entry.begins_with(date_tag) else ("%s：%s" % [date_tag, entry])
	state.diary_entries.append(saved_entry)
	state.relax_tension(relax_v)
	state.warmth_town += 1
	_play_sfx("res://audio/prologue/pen_sign.wav", -8.0)
	_start_dialogue([
		{"s": "", "t": "你在旧本子上写下今天的一句话："},
		{"s": "", "t": "「%s」" % saved_entry},
		{"s": "", "t": "笔尖落定，肩膀也跟着松了一点。（当前心境：%s）" % state.mood_label()},
	], _save_checkpoint)


func _rest_next_slot(next_s: String) -> void:
	_advance_time_with_curtain("在老床沿靠了一会儿，窗外天色转成了" + next_s)


# ==============================================================================
# 卧室：假期日记 & 柔和睡眠/入梦推进
# ==============================================================================
func _open_diary_menu() -> void:
	if state.diary_days_written.has(state.day):
		_start_dialogue([
			{"s": "", "t": "今天（%s）的假期日记已经写好了：" % state.date_label()},
			{"s": "", "t": "「%s」" % (state.diary_entries[state.diary_entries.size() - 1] if not state.diary_entries.is_empty() else "")},
		])
		return
	var prompts: Array[Dictionary] = HometownDialogue.get_diary_choices(state.day)
	var opts: Array[Dictionary] = []
	for p in prompts:
		var lbl: String = str(p.get("label", ""))
		var entry: String = str(p.get("entry", ""))
		var relax_v: int = int(p.get("relax", 6))
		opts.append({"label": lbl, "cb": _write_diary_entry.bind(entry, relax_v)})
	opts.append({"label": "合上本子，待会儿再写", "cb": Callable()})
	_open_choice_panel("假期日记 · " + state.date_label(), "书桌台灯暖黄。今天留在心里的，是哪一个瞬间？", opts)


func _open_bed_menu() -> void:
	var urgent: String = state.active_story_in_current_slot()
	if not urgent.is_empty():
		_start_dialogue([
			{"s": "", "t": "心里还惦记着一件事：%s。" % urgent},
			{"s": "", "t": "先把这件事看完，再回来安心歇息吧。"},
		])
		return
	var opts: Array[Dictionary] = []
	if state.slot < HometownState.SLOT_NIGHT:
		var next_s: String = HometownState.SLOT_NAMES[state.slot + 1]
		opts.append({"label": "小憩片刻（推进到 %s）" % next_s, "cb": _rest_next_slot.bind(next_s)})
	var next_day_str: String = "10月7日 清晨" if state.day >= 5 else ("%s 清晨" % HometownState.DAY_DATES[mini(6, state.day + 1)])
	opts.append({
		"label": "盖上被子睡觉（进入 %s）" % next_day_str,
		"cb": _do_sleep_to_next_day,
	})
	opts.append({"label": "先不睡，再在镇上转转", "cb": Callable()})
	_open_choice_panel("老宅卧室 · 我的床", "被子晒过太阳，带着熟悉的肥皂香。想歇一会儿，还是直接睡到明天？", opts)


func _do_sleep_to_next_day() -> void:
	if _transition_busy:
		return
	var dream_id: String = state.sleep_to_next_day()
	state.relax_tension(4)
	if dream_id == "chen":
		_enter_dream(8, Vector2(210.0, 400.0), "梦境 · 陈守业的二十岁", [])
	elif dream_id == "zhou":
		_enter_dream(9, Vector2(210.0, 412.0), "梦境 · 周德海与阳光下的秋千", HometownDialogue.DLG_ZHOU_DREAM_INTRO)
	elif dream_id == "wu":
		_enter_dream(10, Vector2(180.0, 404.0), "梦境 · 吴长庚的青灰土路", [])
	else:
		_transition_busy = true
		_fx.call("play_wake_out", func() -> void:
			area = 3
			player_pos = Vector2(610.0, 396.0)
			_update_camera(1.0)
		, func() -> void:
			_transition_busy = false
			_play_sfx("res://audio/prologue/watch_chime.wav", -9.0)
			_show_curtain("%s · 第%d天 · 清晨" % [state.date_label(), state.day], state.day_theme(), "心境：" + state.mood_label())
			_start_dialogue(HometownDialogue.get_morning_wakeup_lines(state.day, state.tension, state.mood_label()))
			_save_checkpoint()
		)


func _enter_dream(dream_area: int, spawn: Vector2, title_str: String, intro_dlg: Array) -> void:
	_transition_busy = true
	dream_stage = 0
	chen_dream_visited.clear()
	wu_road_spoken = false
	wu_tape_rewound = false
	_fx.call("play_dream_in", func() -> void:
		area = dream_area
		player_pos = spawn
		_update_camera(1.0)
	, func() -> void:
		_transition_busy = false
		_show_curtain("入梦", title_str, "走近微光，触碰别人藏在岁月里的一页")
		if not intro_dlg.is_empty():
			_start_dialogue(intro_dlg)
	)


func _wake_from_dream(wake_note: String) -> void:
	_transition_busy = true
	_fx.call("play_wake_out", func() -> void:
		area = 3
		player_pos = Vector2(610.0, 396.0)
		_update_camera(1.0)
	, func() -> void:
		_transition_busy = false
		_play_sfx("res://audio/prologue/watch_chime.wav", -9.0)
		_show_curtain("%s · 第%d天 · 清晨" % [state.date_label(), state.day], state.day_theme(), wake_note)
		var lines: Array[Dictionary] = [{"s": "", "t": wake_note}]
		lines.append_array(HometownDialogue.get_morning_wakeup_lines(state.day, state.tension, state.mood_label()))
		_start_dialogue(lines)
		_save_checkpoint()
	)


# ==============================================================================
# 五款日常小游戏挂载
# ==============================================================================
func _mount_overlay(ctrl: Control) -> void:
	_clear_overlay()
	active_overlay = ctrl
	_overlay_host.add_child(ctrl)
	UiChrome.animate_modal_open(ctrl, 0.14)


func _clear_overlay() -> void:
	if active_overlay != null and is_instance_valid(active_overlay):
		active_overlay.queue_free()
	active_overlay = null


func _on_minigame_time_step() -> void:
	## 小游戏在自由时段可以自然推进一格天色，但严格受 can_minigame_advance_slot() 护栏保护，绝不干涉正常剧情。
	if state.can_minigame_advance_slot():
		if state.advance_slot(false):
			_show_toast("伴着老镇日常忙活一阵，天色悄悄挪到了「%s」" % state.slot_label())
	_save_checkpoint()


func _open_minigame_stone_skip() -> void:
	var mg: Control = MiniStoneSkip.new()
	mg.call("setup", state.stone_skip_best)
	mg.connect("closed", _clear_overlay)
	mg.connect("finished", func(bounces: int) -> void:
		_clear_overlay()
		state.stone_skip_plays += 1
		state.stone_skip_best = maxi(state.stone_skip_best, bounces)
		state.today_activities += 1
		state.warmth_town += 1
		state.relax_tension(6 + mini(4, bounces))
		_start_dialogue(HometownDialogue.get_minigame_reaction("stone_skip", bounces), _on_minigame_time_step)
	)
	_mount_overlay(mg)


func _open_minigame_cook() -> void:
	var mg: Control = MiniCookMama.new()
	mg.call("setup", state.cook_mama_count)
	mg.connect("closed", _clear_overlay)
	mg.connect("finished", func(score: int, dish_name: String) -> void:
		_clear_overlay()
		state.cook_mama_count += 1
		state.warmth_mama += 2
		state.today_activities += 1
		state.relax_tension(8 + score)
		_start_dialogue(HometownDialogue.get_minigame_reaction("cook_mama", score, dish_name), _on_minigame_time_step)
	)
	_mount_overlay(mg)


func _open_minigame_chores(mode: String) -> void:
	var mg: Control = MiniChores.new()
	mg.call("setup_mode", mode)
	mg.connect("closed", _clear_overlay)
	mg.connect("finished", func(done_mode: String, score: int) -> void:
		_clear_overlay()
		state.today_activities += 1
		if done_mode == "zhou_cardboard":
			state.zhou_cardboard_count += 1
			state.warmth_zhou += 2
			state.relax_tension(7)
		else:
			state.chen_stock_count += 1
			state.warmth_chen += 2
			state.relax_tension(7)
		_start_dialogue(HometownDialogue.get_minigame_reaction(done_mode, score), _on_minigame_time_step)
	)
	_mount_overlay(mg)


func _open_minigame_radio() -> void:
	var mg: Control = MiniRadioTune.new()
	mg.call("setup", state.radio_tuned_ids)
	mg.connect("closed", _clear_overlay)
	mg.connect("finished", func(station_id: String, station_title: String) -> void:
		_clear_overlay()
		if not state.radio_tuned_ids.has(station_id):
			state.radio_tuned_ids.append(station_id)
		state.warmth_wu += 1
		state.today_activities += 1
		state.relax_tension(6)
		_start_dialogue(HometownDialogue.get_minigame_reaction("radio_tune", state.radio_tuned_ids.size(), station_title), _on_minigame_time_step)
	)
	_mount_overlay(mg)


func _open_minigame_pinwheel() -> void:
	var mg: Control = MiniPinwheel.new()
	mg.call("setup", state.pinwheel_best)
	mg.connect("closed", _clear_overlay)
	mg.connect("finished", func(score: int) -> void:
		_clear_overlay()
		state.pinwheel_plays += 1
		state.pinwheel_best = maxi(state.pinwheel_best, score)
		state.warmth_town += 2
		state.today_activities += 1
		state.relax_tension(7 + score)
		_start_dialogue(HometownDialogue.get_minigame_reaction("pinwheel", score), _on_minigame_time_step)
	)
	_mount_overlay(mg)


# ==============================================================================
# 复用三幕解谜与关键剧情抉择
# ==============================================================================
func _open_signup_puzzle() -> void:
	var pz: Control = PuzzleSignupForm.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		TurnState.set_flag("puzzle_signup_done", true)
		_show_toast("拼好了被撕碎的乐队报名表")
		_save_checkpoint()
	)
	_mount_overlay(pz)


func _open_lockbox_puzzle() -> void:
	var pz: Control = PuzzleLockbox.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("unlocked", func() -> void:
		TurnState.set_flag("a1_father_letter", true)
		TurnState.set_flag("a1_lockbox_opened", true)
		_show_toast("黄铜密码盒打开了，里面折着陈守业没寄出的信与旧存折")
		_save_checkpoint()
	)
	pz.connect("inspect_item_requested", func(kind: String) -> void:
		_clear_overlay()
		_open_act1_doc(kind)
	)
	_mount_overlay(pz)


func _open_guitar_puzzle() -> void:
	var pz: Control = PuzzleGuitarTuner.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("tuned", func() -> void:
		_clear_overlay()
		TurnState.set_flag("youth_memory_unlocked", true)
		if not state.chen_dream_done:
			state.pending_dream = "chen"
		_start_dialogue([
			{"s": "", "t": "四根老弦在灰尘里重新震出干净的共鸣——像把二十多年前的声音接回了今天。"},
			{"s": "", "t": "（今晚走回老宅卧室入睡时，也许会梦见陈守业的二十岁。）"},
		], func() -> void: _save_checkpoint())
	)
	_mount_overlay(pz)


func _open_act1_doc(mode: String) -> void:
	var v: Control = ViewerDocs.new()
	v.connect("closed", _clear_overlay)
	v.connect("reread_completed", func() -> void:
		TurnState.set_flag("a1_letter_reread", true)
	)
	_mount_overlay(v)
	v.call("open_mode", mode)


func _resolve_xiaoman_choice(tell_truth: bool, has_letter: bool) -> void:
	state.chen_morning_resolved = true
	if tell_truth:
		state.chen_ending_id = "reread_give" if TurnState.has_flag("a1_letter_reread") else "unreread_give"
		state.warmth_chen += 3
		state.relax_tension(8)
		_start_dialogue([
			{"s": "陈小满", "t": "「……原来我爸年轻时，也攒过一整个夏天的琴弦钱。」"},
			{"s": "陈小满", "t": "「谢谢你告诉我。车票我还是不退了，但我会先回屋把早饭陪他吃完。」"},
		], _save_checkpoint)
	else:
		state.chen_ending_id = "reread_keep" if has_letter else "no_letter"
		state.warmth_chen += 2
		state.relax_tension(6)
		_start_dialogue([
			{"s": "陈小满", "t": "「嗯，我记住了。等我在外头站稳脚，第一封信就寄回小卖部。」"},
		], _save_checkpoint)


func _open_xiaoman_farewell_choice() -> void:
	var has_letter: bool = TurnState.has_flag("a1_father_letter") or state.chen_dream_done
	var opts: Array[Dictionary] = []
	if has_letter:
		opts.append({"label": "把老陈藏在盒子里的心事告诉小满", "cb": _resolve_xiaoman_choice.bind(true, has_letter)})
	opts.append({"label": "不替父亲拆穿体面，只轻声祝她一路顺风", "cb": _resolve_xiaoman_choice.bind(false, has_letter)})
	_open_choice_panel("小卖部门前 · 清晨道别", "陈小满背着吉他包站在晨雾里，回头望了眼半掩的店门。", opts)


func _open_circuit_puzzle() -> void:
	var pz: Control = PuzzleCircuit.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		state.zhou_circuit_done = true
		_lamp_cascade_t = 0.0
		_cascade_sfx_step = 0
		_play_sfx("res://audio/act2/lamp_hum.wav", -7.0)
		_start_dialogue(Act2Data.DLG_B03_ALL_LIT, _save_checkpoint, {}, Vector2(618.0, 310.0), 1.05)
	)
	_mount_overlay(pz)


func _open_mirrors_puzzle() -> void:
	var pz: Control = PuzzleMirrors.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("sign_illuminated", func() -> void:
		_clear_overlay()
		state.zhou_mirrors_done = true
		var lb: Control = ViewerLogbook.new()
		lb.connect("closed", func() -> void:
			_clear_overlay()
			_start_dialogue(
				Act2Data.DLG_B04_SIGN_REVEALED,
				_save_checkpoint,
				{0: _set_pip.bind("act2", "zhou_log_pen")},
				Vector2(920.0, 370.0),
				1.05
			)
		)
		_mount_overlay(lb)
		lb.call("open_mode", "night")
	)
	_mount_overlay(pz)


func _resolve_zhou_choice(ending_id: String) -> void:
	state.zhou_choice_done = true
	state.zhou_ending_id = ending_id
	state.pending_dream = "zhou"
	state.warmth_zhou += 3
	state.relax_tension(9)
	if ending_id == "A_silent":
		_start_dialogue([
			{"s": "", "t": "你没有叫破他的名字，只是稳稳举着手电，照亮最后一颗螺母。"},
			{"s": "老周", "t": "「……天冷，早点回去睡吧。明早孩子们来荡秋千，稳当了。」"},
			{"s": "", "t": "（今晚走回卧室入睡时，你会走进老周的梦。）"},
		], _save_checkpoint, {0: _set_pip.bind("act2", "route_a_flashlight")}, Vector2(618.0, 392.0), 1.06)
	else:
		_start_dialogue([
			{"s": "老周", "t": "手里的扳手停了半秒，缓缓呼出一口白气。"},
			{"s": "老周", "t": "「没啥辛苦的……拧平一颗，心里就少晃一下。走吧，回去睡吧。」"},
			{"s": "", "t": "（今晚走回卧室入睡时，你会走进老周的梦。）"},
		], _save_checkpoint, {0: _set_pip.bind("act2", "swing_chain")}, Vector2(618.0, 392.0), 1.06)


func _open_zhou_night_choice() -> void:
	_open_choice_panel("深夜游乐场 · 提灯人", "彩灯亮着，老周仍蹲在秋千柱脚拧紧最后一颗螺丝，背影单薄而稳。", [
		{"label": "不声张，默默把光打稳陪他拧完（静默陪伴）", "cb": _resolve_zhou_choice.bind("A_silent")},
		{"label": "轻声开口：「周叔，这些年每晚都来修灯，辛苦你了」", "cb": _resolve_zhou_choice.bind("B_reveal")},
	])


func _open_repair_puzzle() -> void:
	var pz: Control = PuzzleRepair.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		state.wu_repair_done = true
		_play_sfx("res://audio/act3/solder_hiss.wav", -8.0)
		_start_dialogue([
			{"s": "吴叔", "t": "「接通了。正好，门外好像有车停下来了——是唐棠回来了。」"},
		], func() -> void: _save_checkpoint())
	)
	_mount_overlay(pz)


func _open_tang_props(mode: String) -> void:
	var v: Control = ViewerTangProps.new()
	v.connect("closed", _clear_overlay)
	v.connect("album_finished", func() -> void:
		_clear_overlay()
		_open_tape_rewind()
	)
	v.connect("watch_decided", func(choice_id: String) -> void:
		_clear_overlay()
		state.moon_watch_decided = true
		TurnState.set_flag("e01_watch_choice", choice_id)
		state.relax_tension(8)
		_start_dialogue([
			{"s": "", "t": "月光落在床沿。明天就是 10月7日 清晨，该上床睡最后一个老镇的觉了。"},
		], func() -> void: _save_checkpoint())
	)
	_mount_overlay(v)
	v.call("open_mode", mode)


func _open_tape_rewind() -> void:
	var pz: Control = PuzzleTapeRewind.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		state.tang_farewell_done = true
		state.pending_dream = "wu"
		state.warmth_wu += 3
		state.relax_tension(9)
		_wu_car_depart_t = 0.01
		_play_sfx("res://audio/act3/car_hum.wav", -9.0)
		_start_dialogue(
			Act3Data.DLG_C03_TAPE_MACHINE,
			_on_tape_farewell_done,
			{5: _set_pip.bind("act3", "lock_tape")},
			Vector2(455.0, 366.0),
			1.06
		)
	)
	_mount_overlay(pz)


func _on_tape_farewell_done() -> void:
	_show_toast("旧磁带倒带重放完毕——今晚回卧室休息，会走进吴长庚的梦")
	_save_checkpoint()


# ==============================================================================
# 通用选择弹窗、暂停菜单与七日回忆终章卡片
# ==============================================================================
func _open_choice_panel(title: String, prompt: String, options: Array[Dictionary]) -> void:
	_close_choice_panel(false)
	choice_open = true
	_choice_buttons.clear()
	_choice_callbacks.clear()

	var root := Control.new()
	root.size = Vector2(960.0, 600.0)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_layer.add_child(root)
	_choice_panel = root

	var dim := ColorRect.new()
	dim.size = Vector2(960.0, 600.0)
	dim.color = Color(0.03, 0.04, 0.05, 0.62)
	root.add_child(dim)

	var card_h: float = 136.0 + float(options.size()) * 46.0
	var card := Panel.new()
	card.size = Vector2(560.0, card_h)
	card.position = Vector2(200.0, (600.0 - card_h) * 0.5)
	card.add_theme_stylebox_override("panel", ThemeKit.style(Color("#151d21"), ThemeKit.GOLD, 2, 6))
	root.add_child(card)

	var title_lbl: Label = ThemeKit.make_label(title, 19, ThemeKit.GOLD, 516.0, HORIZONTAL_ALIGNMENT_CENTER)
	title_lbl.position = Vector2(22.0, 18.0)
	card.add_child(title_lbl)

	var prompt_lbl: Label = ThemeKit.make_label(prompt, 14, ThemeKit.PAPER_DIM, 516.0, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_lbl.position = Vector2(22.0, 52.0)
	card.add_child(prompt_lbl)

	var by: float = 104.0
	for i in options.size():
		var opt: Dictionary = options[i]
		var lbl: String = "[%d] %s" % [i + 1, str(opt.get("label", ""))]
		var cb: Callable = opt.get("cb", Callable()) as Callable
		var btn: Button = ThemeKit.make_button(lbl, 14, 496.0, 38.0)
		btn.position = Vector2(32.0, by)
		var idx_copy: int = i
		btn.pressed.connect(func() -> void: _pick_choice(idx_copy))
		card.add_child(btn)
		_choice_buttons.append(btn)
		_choice_callbacks.append(cb)
		by += 44.0

	UiChrome.animate_modal_open(card, 0.14)


func _pick_choice(idx: int) -> void:
	if idx < 0 or idx >= _choice_callbacks.size():
		return
	var cb: Callable = _choice_callbacks[idx]
	_close_choice_panel(false)
	if cb.is_valid():
		cb.call()


func choose_option_for_test(idx: int) -> bool:
	if not choice_open or idx < 0 or idx >= _choice_callbacks.size():
		return false
	_pick_choice(idx)
	return true


func _close_choice_panel(run_cancel: bool) -> void:
	choice_open = false
	_choice_buttons.clear()
	_choice_callbacks.clear()
	if _choice_panel != null and is_instance_valid(_choice_panel):
		_choice_panel.queue_free()
	_choice_panel = null
	if run_cancel and _choice_cancel_cb.is_valid():
		var c: Callable = _choice_cancel_cb
		_choice_cancel_cb = Callable()
		c.call()


func _save_and_return_title() -> void:
	_save_checkpoint()
	get_tree().change_scene_to_file("res://title/title.tscn")


func _open_pause_menu() -> void:
	_open_choice_panel("暂停 · 国庆七日老镇", "当前进度：%s · %s" % [state.hud_time_summary(), HometownState.AREA_NAMES[area]], [
		{"label": "继续在老镇漫步", "cb": Callable()},
		{"label": "打开七日日程与全镇地图 (M)", "cb": open_planner},
		{"label": "保存并返回标题界面", "cb": _save_and_return_title},
	])


func _open_epilogue_card() -> void:
	ending_open = true
	var summary: Dictionary = HometownDialogue.build_epilogue_summary(state)
	var root := Control.new()
	root.size = Vector2(960.0, 600.0)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_layer.add_child(root)
	_ending_panel = root

	var bg := ColorRect.new()
	bg.size = Vector2(960.0, 600.0)
	bg.color = Color(0.04, 0.06, 0.07, 0.90)
	root.add_child(bg)

	var card := Panel.new()
	card.size = Vector2(740.0, 486.0)
	card.position = Vector2(110.0, 57.0)
	card.add_theme_stylebox_override("panel", ThemeKit.style(Color("#141c20"), ThemeKit.GOLD, 2, 6))
	root.add_child(card)

	var badge: Label = ThemeKit.make_label(str(summary.get("mood_badge", "")), 13, ThemeKit.GOLD, 680.0, HORIZONTAL_ALIGNMENT_CENTER)
	badge.position = Vector2(30.0, 22.0)
	card.add_child(badge)

	var t_lbl: Label = ThemeKit.make_label(str(summary.get("title", "Turn · 转变")), 24, ThemeKit.PAPER, 680.0, HORIZONTAL_ALIGNMENT_CENTER)
	t_lbl.position = Vector2(30.0, 48.0)
	card.add_child(t_lbl)

	var sub_lbl: Label = ThemeKit.make_label(str(summary.get("subtitle", "")), 14, ThemeKit.GOLD_DIM, 680.0, HORIZONTAL_ALIGNMENT_CENTER)
	sub_lbl.position = Vector2(30.0, 84.0)
	card.add_child(sub_lbl)

	var sc := ScrollContainer.new()
	sc.position = Vector2(32.0, 112.0)
	sc.size = Vector2(676.0, 296.0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(658.0, 0.0)
	vbox.add_theme_constant_override("separation", 9)
	sc.add_child(vbox)

	var lines_raw: Variant = summary.get("lines", [])
	if lines_raw is Array:
		for item in (lines_raw as Array):
			var l: Label = ThemeKit.make_label("· " + str(item), 13, ThemeKit.PAPER, 656.0, HORIZONTAL_ALIGNMENT_LEFT)
			l.custom_minimum_size = Vector2(656.0, 0.0)
			l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			vbox.add_child(l)

	var btn_free: Button = ThemeKit.make_button("留影漫步（回老镇继续逛）", 14, 240.0, 38.0)
	btn_free.position = Vector2(116.0, 424.0)
	btn_free.pressed.connect(func() -> void:
		ending_open = false
		if _ending_panel != null and is_instance_valid(_ending_panel):
			_ending_panel.queue_free()
			_ending_panel = null
		area = 1
		player_pos = Vector2(610.0, 424.0)
		_update_camera(1.0)
	)
	card.add_child(btn_free)

	var btn_title: Button = ThemeKit.make_button("回到标题界面", 14, 210.0, 38.0)
	btn_title.position = Vector2(414.0, 424.0)
	btn_title.pressed.connect(func() -> void:
		_save_checkpoint()
		get_tree().change_scene_to_file("res://title/title.tscn")
	)
	card.add_child(btn_title)

	UiChrome.animate_modal_open(card, 0.20)
	_save_checkpoint()


func teleport_for_area_audit(area_idx: int) -> void:
	area = clampi(area_idx, 0, 11)
	var b: Rect2 = _walk_bounds(area)
	player_pos = Vector2(b.position.x + 140.0, b.position.y + b.size.y * 0.5)
	_update_camera(1.0)
	_world_canvas.queue_redraw()
	_hud_canvas.queue_redraw()


# ==============================================================================
# 渲染数据组装与世界/HUD绘制
# ==============================================================================
func _build_art_state() -> Dictionary:
	var sched: Dictionary = state.get_npc_schedule()
	var is_night: bool = (state.slot == HometownState.SLOT_NIGHT)
	return {
		"day": state.day,
		"slot": state.slot,
		"hometown_state": state,
		"schedule": sched,
		"can_leave": state.can_leave_for_wolf_city(),
		"clock_glitched": state.clock_glitched,
		"footprints_seen": state.footprints_seen,
		"dinner_ready": state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done,
		"watch_taken": state.watch_taken,
		"recorder_visible": state.can_find_old_recorder() or state.recorder_found,
		"recorder_taken": state.recorder_found,
		"lockbox_opened": TurnState.has_flag("a1_lockbox_opened"),
		# Area 6 Playground passthroughs
		"is_night": is_night,
		"lamps_lit": 4 if state.zhou_circuit_done else 0,
		"lamp_cascade_t": _lamp_cascade_t,
		"zhou_circuit_done": state.zhou_circuit_done,
		"zhou_mirrors_done": state.zhou_mirrors_done,
		"sign_illuminated": state.zhou_mirrors_done,
		"zhou_present": (str((sched.get("zhou", {}) as Dictionary).get("area", -1)) == "6"),
		"zhou_pose": "night" if is_night else "day",
		"mouth_flashlight": is_night and not state.zhou_circuit_done,
		"route_a_morning": state.zhou_choice_done and state.zhou_ending_id == "A_silent" and not is_night,
		# Area 7 Wu shop passthroughs
		"car_present": _wu_car_present or (state.wu_repair_done and not state.tang_farewell_done),
		"car_slide_t": _wu_car_slide_t,
		"car_depart_t": _wu_car_depart_t,
		"bell_swing_t": _wu_bell_swing_t,
		"tang_present": state.wu_repair_done and not state.tang_farewell_done,
		"tang_walk_t": _wu_tang_walk_t,
		"tang_seated": state.wu_repair_done and not state.tang_farewell_done,
		"stool_wiped": _wu_stool_wiped,
		"water_placed": _wu_water_placed,
		"wu_wipe_rinse_t": _wu_wipe_rinse_t,
		"repair_solved": state.wu_repair_done,
		"tape_spotted": state.wu_tape_spotted,
		"tape_locked": state.tang_farewell_done,
		# Dreams & Factory
		"dream_stage": dream_stage,
		"visited": chen_dream_visited,
		"bang_ripple_t": _chen_bang_ripple_t,
		"mailbox_fold_t": _chen_mailbox_fold_t,
		"corridor_t": _chen_corridor_t,
		"suppress_ribbon": (_curtain_age >= 0.0 and _curtain_age < _curtain_dur) or not _pip_mode.is_empty(),
		"road_spoken": wu_road_spoken,
		"tape_rewound": wu_tape_rewound,
		"camera_x": camera_x,
		"can_steps": state.factory_steps,
		"factory_steps": state.factory_steps,
		"neighbor_swapped": state.factory_steps >= 2,
		"stamper_hit_t": _factory_stamper_t,
		"e03_cinema_hold_t": _factory_hold_t,
	}


func _draw_world_pass(canvas: CanvasItem) -> void:
	var art_state: Dictionary = _build_art_state()
	HometownArt.draw_area(canvas, _font, area, elapsed, art_state)

	# 对话时的说话人地面光环（优先落在被聚焦的 NPC / 物件脚下）
	if is_in_dialogue():
		var halo_pt: Vector2 = _speaker_focus_world if _speaker_focus_world != Vector2.ZERO else player_pos
		UiChrome.draw_speaker_halo(canvas, halo_pt, elapsed, UiChrome.GOLD)

	# 绘制主角（步行动画、背包/返程蛋袋）
	var carrying: bool = (area == 0 and state.day == 1 and not state.arrived_home) or state.dawn_eggs_received
	ProceduralArt.draw_player(canvas, _font, player_pos, player_dir, 96.0, walk_dist, is_moving, false, carrying, true)


func _draw_active_pip(canvas: CanvasItem) -> void:
	if _pip_mode.is_empty() or _font == null:
		return
	match _pip_group:
		"prologue":
			if _pip_mode == "phone_closeup":
				ProceduralArt.draw_phone_closeup_inset(canvas, _font, _pip_t)
			elif _pip_mode == "soda_closeup":
				ProceduralArt.draw_soda_closeup_inset(canvas, _font, _pip_t)
			elif _pip_mode == "clock_reverse":
				ProceduralArt.draw_clock_reverse_inset(canvas, _font, elapsed, maxf(0.05, _clock_hold))
			elif _pip_mode == "watch_closeup":
				var sec_ang: float = float(int(elapsed * 1.5) % 60) * TAU / 60.0 - PI * 0.5
				ProceduralArt.draw_watch_closeup_overlay(canvas, _font, state.slot_label(), 4.25 * TAU / 12.0 - PI * 0.5, 15.0 * TAU / 60.0 - PI * 0.5, sec_ang)
		"act1":
			Act1Art.draw_act1_pip(canvas, _font, _pip_mode, _pip_t, elapsed)
		"act2":
			if _pip_mode == "route_a_flashlight":
				Act2Art.draw_route_a_flashlight_pip(canvas, _font, elapsed, _pip_t)
			else:
				Act2Art.draw_act2_pip(canvas, _font, _pip_mode, _pip_t, elapsed)
		"act3":
			Act3Art.draw_act3_pip(canvas, _font, _pip_mode, clampf(_pip_t * 3.8, 0.0, 1.0), elapsed)
		"zhou_dream":
			HometownArt.draw_zhou_dream_pip(canvas, _font, _pip_mode, clampf(_pip_t * 3.8, 0.0, 1.0), elapsed)


func _draw_active_closeup(canvas: CanvasItem) -> void:
	if _closeup_mode.is_empty() or _font == null:
		return
	var hf: Font = _hand_font if _hand_font != null else _font
	if _closeup_mode == "diary":
		ProceduralArt.draw_diary_overlay(canvas, _font, hf)
	elif _closeup_mode == "photo_1998":
		ProceduralArt.draw_photo_1998_overlay(canvas, _font, hf)
	elif _closeup_mode == "grandma_note":
		ProceduralArt.draw_grandma_note_overlay(canvas, _font, hf)


func _draw_hud_pass(canvas: CanvasItem) -> void:
	if not opening_done:
		return

	# 优先主线/关键热点的柔和金色引导光标（转换到屏幕坐标，兼容宽幅老街与游乐场）
	if _is_free_roaming():
		for hs in get_hotspots():
			if bool(hs.get("priority", false)):
				var pt: Vector2 = hs.get("pos", Vector2.ZERO) as Vector2
				UiChrome.draw_guide_marker(canvas, Vector2(pt.x - camera_x, pt.y - 34.0), elapsed)
				break

	# 顶部信息栏 (y = 0..44)
	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 44.0), UiChrome.INK_DEEP)
	canvas.draw_line(Vector2(0.0, 44.0), Vector2(960.0, 44.0), Color(UiChrome.GOLD, 0.55), 1.2)
	if _font != null:
		UiChrome.draw_diamond(canvas, Vector2(18.0, 22.0), 3.6, UiChrome.GOLD)
		var time_str: String = state.hud_time_summary()
		canvas.draw_string(_font, Vector2(28.0, 27.0), time_str, HORIZONTAL_ALIGNMENT_LEFT, 310.0, 14, UiChrome.GOLD_BRIGHT)

		var area_str: String = HometownState.AREA_NAMES[clampi(area, 0, 11)]
		canvas.draw_string(_font, Vector2(342.0, 27.0), "· " + area_str, HORIZONTAL_ALIGNMENT_LEFT, 225.0, 13, UiChrome.PAPER)

		# 「转变」心境迷你胶囊 (x = 574..728)
		var mood_rect := Rect2(574.0, 9.0, 152.0, 26.0)
		canvas.draw_rect(mood_rect, Color("#1f2b30"))
		var calm_ratio: float = clampf(1.0 - float(state.tension) / 100.0, 0.06, 1.0)
		canvas.draw_rect(Rect2(575.0, 10.0, 150.0 * calm_ratio, 24.0), Color("#4e7c6a", 0.42))
		canvas.draw_rect(mood_rect, Color(UiChrome.GOLD_DIM, 0.65), false, 1.0)
		canvas.draw_string(_font, Vector2(582.0, 26.0), state.mood_label(), HORIZONTAL_ALIGNMENT_LEFT, 138.0, 11, UiChrome.PAPER)

	# 交互气泡与底栏
	var near: Dictionary = _nearest_hotspot() if _is_free_roaming() else {}
	var near_lbl: String = str(near.get("label", ""))
	if _is_free_roaming() and not near.is_empty():
		var world_pt: Vector2 = near.get("pos", Vector2.ZERO) as Vector2
		var screen_pt := Vector2(world_pt.x - camera_x, world_pt.y)
		UiChrome.draw_interact_prompt(canvas, _font, screen_pt, near_lbl, elapsed)

	if _cinema_bar_t > 0.01:
		UiChrome.draw_dialogue_cinematic_bars(canvas, _cinema_bar_t)

	# 叙事画中画特写卡（与顶部幕布/滑入通知严格互斥，绝不重叠）
	var pip_vis: bool = is_in_dialogue() and not _pip_mode.is_empty() and active_overlay == null and not planner_open and not ending_open and not is_in_closeup()
	if pip_vis:
		_draw_active_pip(canvas)

	if is_in_dialogue() and not is_in_closeup():
		var cur: Dictionary = _dlg_queue[_dlg_idx]
		UiChrome.draw_dialogue_box(
			canvas,
			_font,
			str(cur.get("s", "")),
			str(cur.get("t", "")),
			int(_dlg_chars),
			_dlg_queue.size() - _dlg_idx,
			elapsed,
			_dlg_open_t
		)

	# 顶部幕布与滑入通知互斥，且有 PIP 画中画时让路避免双横幅重叠
	var curtain_vis: bool = _curtain_age >= 0.0 and _curtain_age < _curtain_dur and active_overlay == null and not planner_open and not ending_open and not pip_vis and not is_in_closeup()
	if curtain_vis:
		UiChrome.draw_chapter_curtain(canvas, _font, _curtain_tag, _curtain_title, _curtain_sub, _curtain_age, _curtain_dur)
	elif _toast_time > 0.0 and active_overlay == null and not planner_open and not ending_open and not pip_vis and not is_in_closeup():
		UiChrome.draw_toast(canvas, _font, _toast_text, _toast_time, _toast_max, elapsed)

	# 底部键位与轻引导栏 (y = 540..600)
	var controls: Array = [
		["WASD", "漫步"],
		["E", "交互"],
		["M", "日程地图"],
		["I", "手记"],
		["Esc", "暂停"],
	]
	UiChrome.draw_bottom_hud(canvas, _font, state.current_gentle_objective(), controls, near_lbl, elapsed, _objective_pulse)

	# 全屏怀旧物件特写覆层（1998合影 / 旧日记「我要离开这里·也走不远」/ 奶奶便签）
	if is_in_closeup():
		_draw_active_closeup(canvas)


class _WorldDrawNode extends Node2D:
	var owner_scene: Node2D = null
	func _draw() -> void:
		if owner_scene != null:
			owner_scene.call("_draw_world_pass", self)


class _HudDrawNode extends Control:
	var owner_scene: Node2D = null
	func _draw() -> void:
		if owner_scene != null:
			owner_scene.call("_draw_hud_pass", self)
