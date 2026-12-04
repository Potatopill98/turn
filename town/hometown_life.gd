extends Node2D

## 《Turn（转变）》国庆七日无缝自由探索老镇主场景（10月2日 ~ 10月7日）。
## 告别线性翻页：8 处无缝步行连通的老镇区域 + 3 处梦境 + 狼城罐头厂尾声，
## 融合柔和四时段制、NPC 动态作息、五款老镇日常小游戏、假期日记、「转变」心境刻度与完整三幕剧情。

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")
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
const PuzzleTrialRepair = preload("res://act3/puzzle_trial_repair.gd")
const PuzzleTapeRewind = preload("res://act3/puzzle_tape_rewind.gd")
const ViewerTangProps = preload("res://act3/viewer_tang_props.gd")

signal act3_stage_changed(stage_id: String)
signal epilogue_completed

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
# Approaching these places reveals a short observation without taking movement control.
const WALK_OBSERVATIONS := {
	0: [[460, "红牌上的镇名掉了一点漆。还是认得。"]],
	2: [[390, "门一合，街上的车声就远了。"]],
	4: [[355, "柜台那头响了一声。有人把话咽了回去。"], [748, "稿纸角上，铅笔磨出了一小片银光。"]],
	5: [[670, "河水声里夹着半句吉他。后半句一直没响。"]],
	6: [[584, "风过去，两条铁链碰了一下。"]],
	7: [[392, "靠近工作台，才听清齿轮空转的声音。"]],
	9: [[365, "鞋尖荡进光里，又荡了出去。"]],
	10: [[810, "两人的脚步，一前一后，渐渐错开了。"]],
	11: [[655, "罐头挤到护栏上，又被后面一排推着往前走。"]],
}
var _observations_seen: Dictionary = {}
var _walk_caption := ""
var _walk_caption_time := 0.0
var _walk_caption_area := -1
var _interaction_focus := Vector2.ZERO
var _chen_detail := ""
var _dream_dissolve := 0.0

var dream_stage: int = 0
var chen_dream_visited: Dictionary = {}
var wu_road_spoken: bool = false
var wu_tape_rewound: bool = false

# 第三幕 C01~C05 与尾声 E01~E02 局部演出状态
var _wu_c01_disassembled: bool = false
var _wu_photo_seen: bool = false
var _wu_counter_deck_seen: bool = false
var _wu_bike_bell_cue: bool = false
var _wu_tang_present: bool = false
var _wu_tang_seated: bool = false
var _wu_tang_holding_deck: bool = false
var _wu_at_door: bool = false
var _wu_c05_entered: bool = false
var _wu_dream_classroom_done: bool = false
var _wu_dream_beat_a_done: bool = false
var _wu_dream_montage_active: bool = false
var _wu_tang_road_state: int = 0
var _wu_tang_walk_away_t: float = 0.0
var _c05_ext_cinematic: bool = false
var _c05_car_exit_t: float = 0.0
var _c05_ride_t: float = 0.0
var _c05_closing_ride: bool = false
var _c05_tape_handed: bool = false
var _c05_tang_present: bool = true
var _c05_ext_tween: Tween = null
var _e02_street_lookback_done: bool = false
var _e02_show_window_overlay: bool = false
var _e02_black_beat: bool = false
var _a01_arguing: bool = false
var _a01_dash_t: float = -1.0
var _a01_sheets_dropped: bool = false
var _a02_leave_t: float = -1.0

# 剧情在场人物锁定与星露谷/鸣潮式情绪演绎（绝不允许任何对话/选择期间 NPC 突然消失或提前剧透目标）
var _pin_schedule: Dictionary = {}
var _pin_slot: int = -1
var _pin_dinner_ready: bool = false
var _pin_objective: String = ""
var _emote_world_pos: Vector2 = Vector2.ZERO
var _emote_kind: String = ""
var _emote_t: float = 0.0
var _emote_dur: float = 2.6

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
		dream_stage = clampi(int(restore.get("dream_stage", 0)), 0, 3)
		wu_road_spoken = bool(restore.get("wu_road_spoken", false))
		_wu_tang_road_state = 1 if wu_road_spoken else 0
		_observations_seen = restore.get("observations_seen", {})
		chen_dream_visited = restore.get("chen_visited", {})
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
		"dream_stage": dream_stage,
		"chen_visited": chen_dream_visited,
		"wu_road_spoken": wu_road_spoken,
		"observations_seen": _observations_seen,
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
	_speaker_focus_world = speaker_focus if speaker_focus != Vector2.ZERO else _interaction_focus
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
	_walk_caption_time = maxf(_walk_caption_time - delta, 0.0)
	_dream_dissolve = maxf(_dream_dissolve - delta, 0.0)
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
	if _emote_t > 0.0:
		_emote_t = maxf(0.0, _emote_t - delta)
		if _emote_t <= 0.0:
			_emote_kind = ""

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
	if _a01_dash_t >= 0.0:
		_a01_dash_t += delta * 1.45
		if _a01_dash_t >= 1.0:
			_a01_dash_t = -1.0
	if _a02_leave_t >= 0.0:
		_a02_leave_t += delta * 0.72
		if _a02_leave_t >= 1.0:
			_a02_leave_t = -1.0
	if _c05_ext_cinematic:
		_c05_car_exit_t = minf(1.0, _c05_car_exit_t + delta * 0.55)
		if _c05_car_exit_t > 0.65:
			_c05_closing_ride = true
			_c05_ride_t = minf(1.0, _c05_ride_t + delta * 0.55)
	if _factory_stamper_t > 0.0:
		_factory_stamper_t = maxf(0.0, _factory_stamper_t - delta * 2.2)
	if area == 11 and state.factory_steps >= 3:
		_factory_hold_t = minf(1.0, _factory_hold_t + delta * 0.5)

	var cur_obj: String = state.current_gentle_objective(area)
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
		_observe_on_foot()
		_step_timer += delta
		if _step_timer >= 0.42:
			_step_timer = 0.0
			var foot_sfx: String = "res://audio/prologue/wood.wav" if area in [2, 3, 4, 7] else "res://audio/prologue/stone.wav"
			_play_sfx_pitch(foot_sfx, -22.5, randf_range(0.92, 1.08))


func _observe_on_foot() -> void:
	if area == 1 and state.shop_slam_seen and not state.is_playground_unlocked() and absf(player_pos.x - 1390.0) <= 78.0:
		if not _observations_seen.has("1/shadow_pass"):
			_observations_seen["1/shadow_pass"] = true
			TurnState.set_flag("a2_foreshadow_shadow", true)
			_walk_caption = "余光瞥见最后一盏路灯下蹲着一团黑影——转头再看，原处只有灯柱。"
			_walk_caption_area = 1
			_walk_caption_time = 3.6
	for point in WALK_OBSERVATIONS.get(area, []):
		if absf(player_pos.x - float(point[0])) > 72.0:
			continue
		if (area == 4 and point[0] == 355 and state.shop_slam_seen
			or area == 5 and (not state.shop_slam_seen or state.bridge_xiaoman_talked)
			or area == 9 and dream_stage != 0 or area == 10 and not wu_road_spoken):
			continue
		var key := "%d/%d" % [area, point[0]]
		if _observations_seen.has(key):
			continue
		_observations_seen[key] = true
		_walk_caption = str(point[1])
		_walk_caption_area = area
		_walk_caption_time = 3.2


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
	var zoom_goal := _cam_zoom_target
	if is_in_dialogue() and _speaker_focus_world != Vector2.ZERO:
		zoom_goal += 0.14 if area in [8, 9, 10] else 0.07
	_cam_zoom = lerpf(_cam_zoom, zoom_goal, clampf(weight * 0.55, 0.0, 1.0))
	var half_view := 480.0 / _cam_zoom
	var max_cam := maxf(0.0, sz.x - half_view * 2.0)
	var focus_x: float = player_pos.x
	if is_in_dialogue() and _speaker_focus_world != Vector2.ZERO:
		focus_x = lerpf(player_pos.x, _speaker_focus_world.x, 0.45)
	var target: float = clampf(focus_x - half_view, 0.0, max_cam)
	var w: float = clampf(weight, 0.0, 1.0)
	camera_x = lerpf(camera_x, target, w)

	var shake_off := Vector2.ZERO
	if _shake_t > 0.001:
		var mag: float = (_shake_t / _shake_dur) * _shake_amp
		shake_off = Vector2(sin(elapsed * 64.0) * mag, cos(elapsed * 52.0) * mag * 0.72)

	if _world_canvas != null:
		_world_canvas.scale = Vector2(_cam_zoom, _cam_zoom)
		# 保持视窗中心围绕 (480, 290) 轻柔推近，不偏移上下栏边界
		var z_shift_x: float = 0.0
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
			if state.is_playground_unlocked():
				var pg_prio: bool = (not state.playground_day_visited) or (state.slot == HometownState.SLOT_NIGHT and state.playground_day_visited and not state.zhou_choice_done)
				var pg_lbl: String = "拐进旧游乐场（老周在里面）" if (not state.playground_day_visited and state.slot != HometownState.SLOT_NIGHT) else ("深夜走进旧游乐场" if (state.slot == HometownState.SLOT_NIGHT and state.playground_day_visited and not state.zhou_choice_done) else "拐进旧游乐场")
				list.append({"id": "to_playground", "pos": Vector2(1390.0, 368.0), "label": pg_lbl, "priority": pg_prio})
			elif state.shop_slam_seen and not state.bridge_xiaoman_talked:
				list.append({"id": "pg_fence_shadow", "pos": Vector2(1390.0, 368.0), "label": "在旧游乐园围栏外细看路灯下的黑影"})
			list.append({"id": "to_wu_shop", "pos": Vector2(1610.0, 368.0), "label": "推门进吴叔修理店"})
			var wu_info: Dictionary = sched.get("wu", {}) as Dictionary
			if str(wu_info.get("pose", "")) == "street_bench":
				list.append({"id": "npc_wu_street", "pos": Vector2(1640.0, 398.0), "label": "跟门口修收音机的吴叔打招呼"})
			if state.wu_dream_done and state.c05_tape_rewound and not state.c05_exterior_done and state.slot != HometownState.SLOT_NIGHT:
				list.append({"id": "c05_ext_scooter", "pos": Vector2(1524.0, 386.0), "label": "看吴叔停在路口的电动车（原地止步）"})
				list.append({"id": "c05_ext_phone", "pos": Vector2(1656.0, 398.0), "label": "看唐棠翻手机展示近况照片"})
				list.append({"id": "c05_ext_farewell", "pos": Vector2(1610.0, 418.0), "label": "听吴叔递出复制磁带道别", "priority": true})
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
			if mama_pose == "work" and not (state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done):
				list.append({"id": "mama_note", "pos": Vector2(475.0, 412.0), "label": "看看餐桌碗底压着的妈妈字条"})
				list.append({"id": "sofa_clothes", "pos": Vector2(336.0, 412.0), "label": "看看沙发上没叠的衣服"})
				list.append({"id": "tea_meds", "pos": Vector2(582.0, 412.0), "label": "看看茶几上的凉水与感冒冲剂"})
			if mama_pose == "threshold":
				list.append({"id": "mama_threshold", "pos": Vector2(190.0, 405.0), "label": "接过妈妈手里热乎的鸡蛋", "priority": true})
			elif mama_pose == "kitchen":
				if state.can_trigger_salt_errand():
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "听妈妈嘱咐去小卖部买盐", "priority": true})
				elif state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done:
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "坐下吃晚饭（忘了买盐）", "priority": true})
				elif state.is_act3_unlocked() and not state.trial_repair_done:
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "听妈妈说起翻出来的老式磁带机", "priority": true})
				else:
					list.append({"id": "mama_kitchen", "pos": Vector2(705.0, 368.0), "label": "★ 在厨房帮妈妈炒菜 / 聊天"})
			elif mama_pose == "door_slit":
				var s_lbl: String = "靠近虚掩的房门听妈妈讲电话" if state.can_trigger_epilogue_phone() else "轻声看看妈妈房门"
				list.append({"id": "mama_door_slit", "pos": Vector2(660.0, 348.0), "label": s_lbl})
			list.append({"id": "to_bedroom", "pos": Vector2(868.0, 410.0), "label": "走进我的卧室 →"})

		3: # 老宅 · 我的卧室
			list.append({"id": "to_living", "pos": Vector2(96.0, 406.0), "label": "← 走回老宅客厅"})
			var desk_lbl: String = "书桌上的旧日记（晚上入夜后再写）"
			var desk_prio: bool = false
			if not state.watch_taken:
				desk_lbl = "翻看旧日记本与抽屉里的旧手表"
			elif state.mama_phone_heard and not state.moon_watch_decided:
				desk_lbl = "月光下端详慢走的旧手表"
				desk_prio = true
			elif state.slot == HometownState.SLOT_NIGHT:
				desk_lbl = "★ 书桌 · 写今日假期日记"
			list.append({"id": "bedroom_desk", "pos": Vector2(460.0, 348.0), "label": desk_lbl, "priority": desk_prio})
			var bed_lbl: String = "★ 上床睡觉（迎来下一天）" if state.slot == HometownState.SLOT_NIGHT else "★ 歇一会儿 / 上床睡到明天"
			list.append({"id": "bedroom_bed", "pos": Vector2(675.0, 372.0), "label": bed_lbl})
			var cab_prio: bool = state.is_act3_unlocked() and not state.trial_repair_done
			var cab_lbl: String = "试试用家里工具修一修旧磁带机" if cab_prio else "看看东屋旧木柜"
			list.append({"id": "east_cabinet", "pos": Vector2(835.0, 352.0), "label": cab_lbl, "priority": cab_prio})

		4: # 老陈小卖部（前店与内宅）
			list.append({"id": "to_street_from_shop", "pos": Vector2(86.0, 424.0), "label": "← 走出小卖部回老街"})
			var xm_info: Dictionary = sched.get("xiaoman", {}) as Dictionary
			if str(xm_info.get("pose", "")) == "morning_front":
				list.append({"id": "xiaoman_morning", "pos": Vector2(180.0, 424.0), "label": "和门前背着吉他的陈小满说话", "priority": true})
			list.append({"id": "shop_freezer", "pos": Vector2(230.0, 358.0), "label": "打开冰柜拿瓶冰橘子汽水"})
			var chen_shop: Dictionary = sched.get("chen", {}) as Dictionary
			if str(chen_shop.get("pose", "")) == "counter":
				if state.salt_errand_started and not state.shop_slam_seen:
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "走近柜台买盐（里屋正传来争执声）", "priority": true})
				elif state.can_trigger_chen_morning_farewell():
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "听陈叔说门前的小满", "priority": true})
				else:
					list.append({"id": "chen_counter", "pos": Vector2(390.0, 358.0), "label": "★ 帮陈叔理货 / 聊天"})
			if state.bridge_xiaoman_talked:
				var inv_on: bool = state.is_act1_investigation_active()
				var p1: Dictionary = state.act1_core_progress()
				var ok_signup: bool = bool(p1.get("signup", false))
				var ok_box: bool = bool(p1.get("box", false))
				var ok_sav: bool = bool(p1.get("savings", false))
				var ok_notice: bool = bool(p1.get("notice", false))
				var ok_guitar: bool = bool(p1.get("guitar", false))
				var next_clue: String = ""
				if inv_on:
					if not ok_signup:
						next_clue = "chen_trash"
					elif not ok_notice:
						next_clue = "chen_drawer"
					elif not ok_box:
						next_clue = "chen_lockbox"
					elif not ok_sav:
						next_clue = "chen_mat"
					elif not ok_guitar:
						next_clue = "chen_guitar"
				var t_signup: String = "① 拼合垃圾桶里撕碎的报名表" + ((" [已查]" if ok_signup else " [待查]") if inv_on else "")
				var t_notice: String = "③ 查看客厅书桌抽屉里的排练通知" + ((" [已查]" if ok_notice else " [待查]") if inv_on else "")
				var t_box: String = "② 检查床头柜的六位黄铜密码盒" + ((" [已开]" if ok_box else " [待查]") if inv_on else "")
				var t_mat: String = "② 掀开凉席边角查看折起的存折" + ((" [已查]" if ok_sav else " [待查]") if inv_on else "")
				var t_guitar: String = "④ 试着拨响窗边落灰的老木吉他" + ((" [已调]" if ok_guitar else " [待查]") if inv_on else "")
				list.append({"id": "chen_trash", "pos": Vector2(640.0, 368.0), "label": t_signup, "priority": next_clue == "chen_trash"})
				list.append({"id": "chen_photos", "pos": Vector2(716.0, 414.0), "label": "看桌玻璃下压着的四阶段合影（密码线索）"})
				if str(xm_info.get("pose", "")) == "living":
					list.append({"id": "xiaoman_living", "pos": Vector2(785.0, 396.0), "label": "看桌上的《出城记》与陈小满聊聊"})
				else:
					list.append({"id": "chen_score_table", "pos": Vector2(785.0, 396.0), "label": "查看桌上的《出城记》手写谱"})
				list.append({"id": "chen_cert", "pos": Vector2(854.0, 412.0), "label": "看桌布角压着的 1994 年旧证书（密码线索）"})
				list.append({"id": "chen_drawer", "pos": Vector2(935.0, 356.0), "label": t_notice, "priority": next_clue == "chen_drawer"})
				if TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS):
					list.append({"id": "chen_letter", "pos": Vector2(1038.0, 366.0), "label": "读收齐四份材料的真相信封（给小满）"})
				list.append({"id": "chen_lockbox", "pos": Vector2(1140.0, 366.0), "label": t_box, "priority": next_clue == "chen_lockbox"})
				list.append({"id": "chen_mat", "pos": Vector2(1245.0, 438.0), "label": t_mat, "priority": next_clue == "chen_mat"})
				list.append({"id": "chen_guitar", "pos": Vector2(1355.0, 362.0), "label": t_guitar, "priority": next_clue == "chen_guitar"})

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
					list.append({"id": "pg_zhou_day", "pos": Vector2(920.0, 412.0), "label": "走近角落里捡螺丝的老周", "priority": not state.zhou_night_discovered})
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
			var c05_wait_outside: bool = state.wu_dream_done and state.c05_tape_rewound and not state.c05_exterior_done
			list.append({"id": "to_street_from_wu", "pos": Vector2(92.0, 422.0), "label": "← 走出修理铺外路口" if c05_wait_outside else "← 走回小镇老街", "priority": c05_wait_outside})
			if not state.npc_has_pending_story("wu"):
				list.append({"id": "wu_radio", "pos": Vector2(690.0, 358.0), "label": "★ 调一调柜台上的老收音机频道"})
			if state.trial_repair_done and not state.wu_repair_done and _wu_c01_disassembled and state.c01_cassette_branch.is_empty():
				list.append({"id": "wu_photo", "pos": Vector2(560.0, 336.0), "label": "看看工作台玻璃下的泛黄夏日合照"})
				list.append({"id": "wu_counter_deck", "pos": Vector2(583.0, 358.0), "label": "看看柜台上擦得很新的旧磁带录音机"})
				list.append({"id": "wu_shelf_tape", "pos": Vector2(665.0, 344.0), "label": "拿起货架上「给阿棠，明天九点，老地方」磁带", "priority": true})
			var wu_lbl: String = "和修理台后的吴叔聊聊"
			var wu_prio: bool = false
			if state.trial_repair_done and not state.wu_repair_done:
				if not _wu_c01_disassembled:
					wu_lbl = "把试修不动的旧磁带机交给吴叔拆检"
					wu_prio = true
				elif state.c01_cassette_branch.is_empty():
					wu_lbl = "等吴叔拆开外壳（也可四处看看工作台与货架）"
				else:
					wu_lbl = "在工作台旁帮吴叔焊稳老磁带机电容"
					wu_prio = true
			elif state.wu_repair_done and not state.tang_farewell_done:
				wu_lbl = "窗外停了一辆灰蓝色轿车 · 看看进门的人" if not _wu_tang_present else "陪吴叔与唐棠在修理铺里说说话"
				wu_prio = true
			elif state.wu_dream_done and not state.c05_tape_rewound:
				wu_lbl = "吴长庚正静静坐在工作台前等你（次日取机）"
				wu_prio = true
				list.append({"id": "wu_shelf_tape", "pos": Vector2(665.0, 344.0), "label": "取出「给阿棠」复制磁带放入录音机", "priority": true})
			list.append({"id": "wu_bench", "pos": Vector2(455.0, 366.0), "label": wu_lbl, "priority": wu_prio})

		8: # 梦境 · 陈守业
			var c_pos := Vector2(468, 386)
			var c_lbl := "走到课桌前，听陈守业弹完这一段"
			if dream_stage == 0:
				list.append({"id": "chen_shoes", "pos": Vector2(331, 390), "label": "蹲下看看磨破的胶鞋"})
			if dream_stage == 1:
				c_pos = Vector2(571, 365)
				c_lbl = "到绿邮筒旁展开复试通知"
				list.append({"id": "chen_leaves", "pos": Vector2(218, 382), "label": "看看墙根的菜叶"})
			elif dream_stage >= 2:
				c_pos = Vector2(706, 397)
				c_lbl = "走到夜里的柜台前，拾起半张报名表"
				list.append({"id": "chen_signature", "pos": Vector2(236, 391), "label": "走进白昼，看清表上的签名"})
			list.append({"id": "dream_chen_step", "pos": c_pos, "label": c_lbl, "priority": true})

		9: # 梦境 · 周德海与灯下的秋千
			if dream_stage == 0:
				list.append({"id": "dream_zhou_screw", "pos": Vector2(480.0, 396.0), "label": "走到秋千下，循声抬头", "priority": true})
			elif dream_stage == 1:
				list.append({"id": "dream_zhou_shoe", "pos": Vector2(535.0, 418.0), "label": "走近沙地里那只沾灰的小红鞋", "priority": true})
			else:
				list.append({"id": "dream_zhou_basin", "pos": Vector2(640.0, 415.0), "label": "看老周蹲在水盆边默默擦净红鞋", "priority": true})

		10: # 梦境 · 吴长庚的青灰土路
			if not wu_road_spoken:
				list.append({"id": "dream_wu_meet", "pos": Vector2(560.0, 404.0), "label": "走近青灰土路上等人的身影", "priority": true})
			else:
				list.append({"id": "dream_wu_echo", "pos": Vector2(805, 411), "label": "站在路中间，听远处的脚步"})
				list.append({"id": "dream_wu_end", "pos": Vector2(1080.0, 404.0), "label": "沿着土路向前，目送她走远", "priority": true})

		11: # 尾声 · 狼城罐头厂
			list.append({"id": "cannery_line", "pos": Vector2(300.0, 396.0), "label": "看传送带上一排排贴黄标签的罐头"})
			list.append({"id": "cannery_pineapple", "pos": Vector2(760.0, 404.0), "label": "看看退货区堆成山的过期凤梨罐头"})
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
	_interaction_focus = hs.pos
	_dispatch_hotspot(str(hs.get("id", "")))
	_interaction_focus = Vector2.ZERO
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


func _pin_story_actors(actors: Dictionary, slot_override: int = -1, obj_text: String = "", dinner_on: bool = false) -> void:
	_pin_schedule = actors.duplicate(true)
	_pin_slot = slot_override
	_pin_objective = obj_text
	_pin_dinner_ready = dinner_on


func _clear_story_pins() -> void:
	_pin_schedule.clear()
	_pin_slot = -1
	_pin_objective = ""
	_pin_dinner_ready = false


func _trigger_emote(world_pos: Vector2, kind: String, dur: float = 2.6) -> void:
	_emote_world_pos = world_pos
	_emote_kind = kind
	_emote_dur = maxf(0.4, dur)
	_emote_t = _emote_dur


func _face_player_toward(world_pos: Vector2) -> void:
	var dx: float = world_pos.x - player_pos.x
	if absf(dx) > 6.0:
		player_dir = 1 if dx > 0.0 else -1


func _on_enter_area(a: int) -> void:
	_clear_story_pins()
	if a != 4:
		_a01_arguing = false
	if a != 7:
		_wu_at_door = false
	if a == 2 and not state.arrived_home:
		state.arrived_home = true
		if state.slot == HometownState.SLOT_AFTERNOON:
			_play_sfx("res://audio/prologue/watch_chime.wav", -14.0)
			_show_curtain("回到老宅", HometownState.AREA_NAMES[2], "门没锁，屋里静得只剩墙上那口老挂钟")
			_start_dialogue([
				{"s": "", "t": "门没锁。推开门，先听见客厅墙上老挂钟的摆声，一下一下，屋里静得很。"},
				{"s": "主角", "t": "「妈，我回来了。」"},
				{"s": "主角", "t": "「……没人在家啊。」"},
				{"s": "", "t": "茶几上搁着半杯凉水和两包没拆的感冒冲剂，桌上的白搪瓷碗底压着妈妈留下的字条。先在客厅与卧室转转吧。"},
			], Callable(), {}, Vector2(475.0, 412.0), 1.04)
		else:
			_show_curtain("回到老宅", HometownState.AREA_NAMES[2], "客厅墙上的老挂钟慢慢走着")
			_start_dialogue([
				{"s": "", "t": "推开院门，熟悉的米饭香和一点油烟味扑面而来——妈妈刚下班回来，正系着围裙在厨房忙活。"},
				{"s": "", "t": "放下包，先在屋里转转——看看客厅的老挂钟，再去自己卧室翻翻旧书桌。"},
			])
	elif a == 4 and state.salt_errand_started and not state.shop_slam_seen:
		_a01_arguing = true
		_play_sfx("res://audio/act1/desk_bang.wav", -15.0)
		_show_curtain("老陈小卖部", HometownState.AREA_NAMES[4], "珠帘后头传来压低却急促的争执声")
		_start_dialogue([
			{"s": "", "t": "刚推开小卖部玻璃门，里屋珠帘晃动不停，隔着帘子传出陈叔和女儿急促的争执声。"},
			{"s": "", "t": "（走近柜台听听发生了什么吧。）"},
		], Callable(), {}, Vector2(536.0, 260.0), 1.04)
	elif a == 6 and state.slot != HometownState.SLOT_NIGHT and not state.playground_day_visited:
		state.playground_day_visited = true
		TurnState.start_act("act2")
		_show_curtain("旧游乐场 · 白昼", HometownState.AREA_NAMES[6], "铁门敞开了——老周正蹲在场内角落里拧着零件")
		_start_dialogue(Act2Data.DLG_B01_ARRIVE, Callable(), {}, Vector2(920.0, 412.0), 1.04)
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
			if not state.is_playground_unlocked():
				_start_dialogue([{"s": "", "t": "旧游乐场的锈铁门暂时挂着锁，等忙完老陈小卖部那边的事再过来看看吧。"}])
			else:
				_travel_to(6, Vector2(130.0, 428.0), false)
		"pg_fence_shadow":
			TurnState.set_flag("a2_foreshadow_shadow", true)
			TurnState.push_backlog("旧游乐园的黑影", "买盐夜经过最后一盏路灯，铁围栏里面空空的，只听见暗处那架旧秋千轻响了一声。")
			_start_dialogue([
				{"s": "", "t": "你停在旧游乐园锈蚀的铁围栏外细看——最后一盏路灯底下空空的，只剩孤零零一根灯柱。"},
				{"s": "", "t": "暗处那架旧秋千忽然轻轻吱呀响了一声。"},
				{"s": "主角", "t": "「这破烂的旧游乐园，哪来什么人。」"},
			], _save_checkpoint, {}, Vector2(1390.0, 368.0), 1.05)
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
			if state.is_playground_unlocked() and not state.zhou_dream_done:
				_start_dialogue([{"s": "", "t": "瓦楞纸板叠得方方正正，白尼龙绳系着利落的活结。老周这会儿已经进旁边的旧游乐场里去了，从铁门拐进去就能找到他。"}])
			else:
				_start_dialogue([{"s": "", "t": "瓦楞纸板叠得方方正正，白尼龙绳系着利落的活结。"}])

		"c05_ext_scooter":
			state.c05_ext_scooter_obs = true
			_start_dialogue(HometownDialogue.DLG_C05_EXT_SCOOTER, func() -> void: _save_checkpoint(), {}, Vector2(1524.0, 386.0), 1.05)
		"c05_ext_phone":
			state.c05_ext_phone_obs = true
			_start_dialogue(HometownDialogue.DLG_C05_EXT_PHONE_PHOTOS, func() -> void: _save_checkpoint(), {}, Vector2(1656.0, 398.0), 1.05)
		"c05_ext_farewell":
			_c05_tape_handed = true
			_c05_ext_cinematic = true
			_c05_car_exit_t = 0.0
			_c05_ride_t = 0.0
			_c05_closing_ride = false
			_face_player_toward(Vector2(1610.0, 398.0))
			_pin_story_actors({
				"wu": {"area": 1, "pose": "c05_farewell", "desc": "站在电动车旁送别唐棠"},
			}, HometownState.SLOT_AFTERNOON, "在修理铺外路口见证吴叔与唐棠道别")
			_trigger_emote(Vector2(1610.0, 314.0), "heart", 3.0)
			_play_sfx("res://audio/act3/car_hum.wav", -9.0)
			_start_dialogue(HometownDialogue.DLG_C05_FAREWELL, _finish_c05_exterior_farewell, {}, Vector2(1610.0, 398.0), 1.07)

		# --- Area 2: 老宅客厅厨房 ---
		"mama_note":
			_play_sfx("res://audio/act1/paper_rustle.wav", -10.0)
			_start_dialogue([
				{"s": "", "t": "餐桌的白搪瓷碗底下压着半张撕下来的日历纸，圆珠笔字迹斜斜的，边角沾了一点灶台油印："},
				{"s": "妈妈的字条", "t": "「我去镇上加工厂上白班了，五点半下班顺路买菜回来做晚饭。灶上温着排骨汤和白馒头，饿了先垫一口——放假别老盯着手机，也别抢着干活。」"},
			], Callable(), {}, Vector2(475.0, 412.0), 1.04)
		"sofa_clothes":
			_start_dialogue([{"s": "", "t": "沙发角搭着两件刚收下来还没顾上叠的衣服——她出门前忙得连顺手叠整齐的工夫都没有。"}])
		"tea_meds":
			_start_dialogue([{"s": "", "t": "茶几上搁着半杯早就凉透的白开水，旁边压着两包从诊所拿回来的感冒冲剂——拆都没拆。"}])
		"mud_patch":
			state.footprints_seen = true
			_play_sfx("res://audio/prologue/mud.wav", -10.0)
			_start_dialogue([{"s": "", "t": "墙根下的泥地还潮着，踩上去留下一枚浅浅鞋印——小时候下雨天总把这里踩得满院子泥点。"}])
		"wall_clock":
			if not state.clock_glitched:
				state.clock_glitched = true
				_play_sfx("res://audio/prologue/watch_chime.wav", -8.0)
				_start_dialogue([
					{"s": "", "t": "客厅的老木框挂钟停在四点十分附近——刚才一晃神，秒针竟然清清楚楚往回缩了一小格。"},
					{"s": "主角", "t": "「四点十分。刚才……不是也四点十分吗。坐了六个小时车，眼睛发花。」"},
				], Callable(), {0: _set_pip.bind("prologue", "clock_reverse")}, Vector2(430.0, 260.0), 1.06)
			else:
				_start_dialogue([{"s": "", "t": "现在是 %s %s。挂钟慢悠悠地响着，不催人。" % [state.date_label(), state.slot_label()]}])
		"family_photo":
			_open_closeup("photo_1998", _on_photo_1998_closed)
		"mama_kitchen":
			if state.can_trigger_salt_errand():
				TurnState.start_act("act1")
				if state.slot < HometownState.SLOT_DUSK:
					state.slot = HometownState.SLOT_DUSK
				_face_player_toward(Vector2(710.0, 366.0))
				_pin_story_actors({"mama": {"area": 2, "pose": "kitchen", "desc": "在厨房灶台边忙活"}}, HometownState.SLOT_DUSK, "听妈妈在厨房里嘱咐去小卖部买盐")
				_trigger_emote(Vector2(710.0, 276.0), "exclaim", 2.2)
				_start_dialogue([
					{"s": "", "t": "灶台切到厨房，葱花刚下锅滋啦作响。油烟灯光底下，你看见她鬓角花白了一大片。"},
					{"s": "主角", "t": "「妈，你慢点。刚才玄关拎菜别硬弯着腰，别闪着。」"},
					{"s": "妈妈", "t": "「你才岁数大。我年轻着呢，还能上房揭瓦。家里没盐了——下楼去老陈小卖部买包盐，快点，菜要糊了。」"},
				], _open_salt_errand_choice, {0: _set_pip.bind("act1", "mama_hair")}, Vector2(710.0, 366.0), 1.07)
			elif state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done:
				_dispatch_hotspot("forgot_salt_dinner")
			elif state.is_act3_unlocked() and not state.trial_repair_done:
				state.mama_asked_recorder = true
				state.recorder_found = true
				TurnState.start_act("act3")
				TurnState.unlock_item("c3_recorder")
				_face_player_toward(Vector2(705.0, 366.0))
				_pin_story_actors({"mama": {"area": 2, "pose": "kitchen", "desc": "在厨房里说着东屋柜里的老录音机"}}, -1, "听妈妈说起翻出来的老式磁带机")
				_play_sfx("res://audio/act3/tape_click.wav", -8.0)
				_start_dialogue(HometownDialogue.DLG_C01_MAMA_ASK, func() -> void:
					_clear_story_pins()
					_open_trial_repair_puzzle()
				, {}, Vector2(705.0, 366.0), 1.06)
			else:
				_open_choice_panel("老宅厨房 · 妈妈", "油锅正热，妈妈系着洗得发白的围裙在灶台边忙活。", [
					{"label": "★ 接过锅铲帮妈妈炒个菜（日常小游戏）", "cb": _open_minigame_cook},
					{"label": "靠在门框边和妈妈聊两句", "cb": _chat_npc.bind("mama")},
				])
		"forgot_salt_dinner":
			state.relax_tension(6)
			player_pos = Vector2(404.0, 412.0)
			player_dir = 1
			_pin_story_actors({"mama": {"area": 2, "pose": "dinner_table", "desc": "坐在餐桌边等你吃晚饭"}}, HometownState.SLOT_DUSK, "陪妈妈坐在餐桌前吃晚饭（忘了买盐）", true)
			_trigger_emote(Vector2(540.0, 314.0), "ellipsis", 2.8)
			_play_sfx_pitch("res://audio/prologue/wood.wav", -18.0, 1.05)
			_start_dialogue(HometownDialogue.DLG_FORGOT_SALT_DINNER.slice(0, 4), _open_forgot_salt_dinner_choice, {}, Vector2(475.0, 404.0), 1.08)
		"mama_door_slit":
			if state.can_trigger_epilogue_phone():
				_face_player_toward(Vector2(660.0, 300.0))
				_pin_story_actors({"mama": {"area": 2, "pose": "door_slit", "desc": "在房里压低声音讲电话"}}, HometownState.SLOT_NIGHT, "深夜门缝边听妈妈低声报平安")
				_trigger_emote(Vector2(660.0, 210.0), "ellipsis", 2.6)
				_play_sfx("res://audio/act3/phone_muffled.wav", -8.0)
				_start_dialogue(
					Act3Data.DLG_E01_PACK_AND_PHONE,
					_on_mama_phone_done,
					{1: _set_pip.bind("act3", "mama_phone")},
					Vector2(660.0, 300.0),
					1.07
				)
			else:
				_start_dialogue(HometownDialogue.get_npc_daily_banter("mama", state))
		"mama_threshold":
			state.relax_tension(8)
			if player_pos.distance_to(Vector2(190.0, 398.0)) > 110.0:
				player_pos = Vector2(246.0, 404.0)
				_update_camera(1.0)
			_face_player_toward(Vector2(190.0, 398.0))
			_pin_story_actors({"mama": {"area": 2, "pose": "threshold", "desc": "系着围裙站在门槛边送行"}}, HometownState.SLOT_MORNING, "10月7日清晨 · 在老宅门槛与妈妈道别")
			_trigger_emote(Vector2(190.0, 306.0), "heart", 2.6)
			_start_dialogue(
				Act3Data.DLG_E02_DAWN_LEAVE.slice(0, 1),
				_open_dawn_farewell_choice,
				{0: _set_pip.bind("act3", "mama_eggs")},
				Vector2(190.0, 398.0),
				1.08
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
			if state.is_act3_unlocked() and not state.trial_repair_done:
				state.mama_asked_recorder = true
				state.recorder_found = true
				TurnState.start_act("act3")
				TurnState.unlock_item("c3_recorder")
				_play_sfx("res://audio/act3/tape_click.wav", -7.0)
				_start_dialogue(Act3Data.DLG_C01_RECORDER_PICK, _open_trial_repair_puzzle, {}, Vector2(835.0, 352.0), 1.05)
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
				_a01_arguing = true
				if player_pos.distance_to(Vector2(470.0, 396.0)) > 130.0:
					player_pos = Vector2(394.0, 416.0)
					_update_camera(1.0)
				_face_player_toward(Vector2(615.0, 412.0))
				_pin_story_actors({"chen": {"area": 4, "pose": "counter", "desc": "在柜台与珠帘间和小满争执"}}, HometownState.SLOT_DUSK, "在小卖部见证老陈与陈小满的争执")
				_trigger_emote(Vector2(614.0, 322.0), "anger", 2.8)
				var argue_lines: Array = [
					{"s": "陈守业（珠帘后）", "t": "「我不让你去县里，你就这么跟我说话？那把破吉他弹了这么多年，能当饭吃还是能稳当过日子？」"},
					{"s": "陈小满（珠帘后）", "t": "「那你昨天为什么在报名表上签了字，今早又把它撕成碎片扔进垃圾桶里？！」"},
					{"s": "陈守业（拍桌声）", "t": "「我签了后悔行不行！你一个姑娘家背着琴往外跑，真以为外头谁都等着听你唱歌？！」"},
					{"s": "陈小满（声音发颤）", "t": "「你从来不肯听我唱完一遍，就只会说外面不行、不行！我不是要靠你——这回我今天就走！」"},
					{"s": "", "t": "哗啦一声！珠帘被狠狠撞开，陈小满红着眼眶背起吉他包夺门冲出——怀里一叠手写曲谱哗地撒了一地，门口的空绿玻璃汽水瓶被绊倒，咕噜噜滚到你脚边！"},
					{"s": "", "t": "木门哐当摔得门匾直抖。柜台后的陈守业胸口剧烈起伏着，一只手死死扶住木柜沿，半晌没追出去。"},
				]
				_start_dialogue(
					argue_lines,
					_open_a01_shop_pickup_choice,
					{2: _on_a01_argue_bang, 4: _on_a01_burst_out},
					Vector2(470.0, 340.0),
					1.07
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
		"chen_photos":
			_open_act1_doc("photos")
		"xiaoman_living":
			_start_dialogue(HometownDialogue.get_npc_daily_banter("xiaoman", state), func() -> void:
				_open_act1_doc("scorebook")
			)
		"chen_score_table":
			_open_act1_doc("scorebook")
		"chen_cert":
			_open_act1_doc("cert")
		"chen_drawer":
			TurnState.set_flag(Act1Data.FLAG_NOTICE_READ, true)
			TurnState.set_flag(Act1Data.FLAG_STATION_UNLOCKED, true)
			Act1Data.sync_letter_state()
			_open_act1_doc("notice", _on_act1_clue_progress.bind("客厅书桌抽屉 · 省歌舞团复试通知"))
		"chen_letter":
			_open_act1_doc("letter")
		"chen_lockbox":
			_open_lockbox_puzzle()
		"chen_mat":
			TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
			Act1Data.sync_letter_state()
			_start_dialogue([
				{"s": "", "t": "凉席底下压着一本折起角的旧存折，每一笔几十几百的零碎存款都写着同一行备注：给小满留着。"},
			], func() -> void:
				_save_checkpoint()
				_open_act1_doc("passbook", _on_act1_clue_progress.bind("凉席下折起的旧存折"), true)
			)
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
			if player_pos.distance_to(Vector2(730.0, 386.0)) > 110.0:
				player_pos = Vector2(674.0, 388.0)
				_update_camera(1.0)
			_face_player_toward(Vector2(730.0, 386.0))
			_pin_story_actors({"xiaoman": {"area": 5, "pose": "bridge_guitar", "desc": "抱着木吉他坐在镇东旧桥栏杆上"}}, -1, "在镇东旧桥陪陈小满说话")
			_trigger_emote(Vector2(730.0, 286.0), "ellipsis", 2.8)
			_play_sfx("res://audio/act1/river_wind.wav", -9.0)
			var bridge_open: Array = Act1Data.DLG_A02_BRIDGE_OPEN.duplicate()
			bridge_open.append({"s": "", "t": "我走了。然后去了狼城，挤地铁、加班、吃外卖……然后我请了假，坐六个小时车，回到这个我当初拼了命要离开的地方。这些话，我一句也说不出来。"})
			_start_dialogue(
				bridge_open,
				_open_bridge_talk_choice,
				{1: _set_pip.bind("act1", "bridge_strings")},
				Vector2(730.0, 386.0),
				1.08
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
			TurnState.unlock_person("p_zhou", false)
			_face_player_toward(Vector2(920.0, 412.0))
			_pin_story_actors({"zhou": {"area": 6, "pose": "day_parts", "desc": "蹲在游乐场角落拧旧零件"}}, -1, "在旧游乐场和捡零件的老周说话")
			_trigger_emote(Vector2(920.0, 326.0), "ellipsis", 2.4)
			_start_dialogue(Act2Data.DLG_B01_ZHOU_FIRST.slice(0, 2), _open_pg_zhou_day_choice, {}, Vector2(920.0, 412.0), 1.07)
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
			if state.npc_has_pending_story("wu"):
				_dispatch_hotspot("wu_bench")
			else:
				_open_minigame_radio()
		"wu_photo":
			_wu_photo_seen = true
			_start_dialogue(HometownDialogue.DLG_C01_POI_PHOTO_FRAME, func() -> void: _save_checkpoint(), {}, Vector2(560.0, 336.0), 1.05)
		"wu_counter_deck":
			_wu_counter_deck_seen = true
			_start_dialogue(HometownDialogue.DLG_C01_POI_COUNTER_RECORDER, func() -> void: _save_checkpoint(), {}, Vector2(583.0, 358.0), 1.05)
		"wu_shelf_tape":
			if state.wu_dream_done and not state.c05_tape_rewound:
				_wu_c05_entered = true
				_open_c05_tape_rewind()
			else:
				state.wu_tape_spotted = true
				_play_sfx("res://audio/act3/tape_click.wav", -8.0)
				_start_dialogue(HometownDialogue.DLG_C01_POI_SHELF_TAPE, _open_c01_cassette_choice, {}, Vector2(665.0, 344.0), 1.06)
		"wu_bench":
			if state.trial_repair_done and not state.wu_repair_done:
				if not _wu_c01_disassembled:
					_wu_c01_disassembled = true
					_start_dialogue(HometownDialogue.DLG_C01_WU_DISASSEMBLE, func() -> void:
						_show_toast("工作台合影、柜台机器与货架旧磁带均可查看——拿起「给阿棠」那盘磁带吧")
						_save_checkpoint()
					, {}, Vector2(455.0, 366.0), 1.06)
				elif state.c01_cassette_branch.is_empty():
					_start_dialogue([{"s": "吴叔", "t": "「先在店里转转，工作台照片、柜台机器和货架角落那排旧磁带都可以看看，我先量线路。」"}])
				else:
					_open_repair_puzzle()
			elif state.wu_repair_done and not state.tang_farewell_done:
				_wu_car_present = true
				_wu_bell_swing_t = 1.0
				_wu_tang_walk_t = 0.0
				_wu_tang_present = true
				_wu_tang_seated = false
				_face_player_toward(Vector2(480.0, 366.0))
				_play_sfx("res://audio/act3/bell_door.wav", -6.0)
				var c02_freeze_cb: Callable = func() -> void:
					_set_pip("act3", "wu_freeze")
					_trigger_emote(Vector2(480.0, 178.0), "exclaim", 2.4)
				_start_dialogue(
					HometownDialogue.DLG_C02_TANG_ARRIVAL.slice(0, 3),
					_open_c02_stool_choice,
					{2: c02_freeze_cb},
					Vector2(480.0, 366.0),
					1.07
				)
			elif state.wu_dream_done and not state.c05_tape_rewound:
				_wu_c05_entered = true
				_play_sfx("res://audio/act3/tape_click.wav", -8.0)
				_start_dialogue(HometownDialogue.DLG_C05_SHOP_RETURN, _open_c05_tape_rewind, {}, Vector2(455.0, 366.0), 1.06)
			else:
				_open_choice_panel("街尾修理店 · 吴叔", "电烙铁飘着淡淡松香，吴叔透过厚镜片冲你点了点头。", [
					{"label": "★ 调一调柜台上的老收音机（日常小游戏）", "cb": _open_minigame_radio},
					{"label": "坐矮凳上和吴叔聊两句", "cb": _chat_npc.bind("wu")},
				])

		# --- Area 8: 梦境 · 陈守业 ---
		"chen_shoes", "chen_leaves", "chen_signature":
			var details := {
				"chen_shoes": ["shoes", Vector2(331, 386), "鞋尖破了个口。他拿黑墨水涂过，站上台就看不出来了。"],
				"chen_leaves": ["cabbage", Vector2(218, 340), "母亲掰去烂叶，把剩下半棵包进报纸。抽屉里的路费又厚了一张。"],
				"chen_signature": ["signature", Vector2(236, 310), "家长签字那一栏，是陈守业自己的笔迹。最后那一捺拖得很长。"],
			}
			var detail: Array = details[id]
			_chen_detail = detail[0]
			chen_dream_visited[_chen_detail] = true
			_start_dialogue([{"s": "", "t": detail[2]}], _clear_chen_detail, {}, detail[1], 1.10)
		"dream_chen_step":
			_chen_detail = ["desk", "mailbox", "tear_table"][dream_stage]
			chen_dream_visited[_chen_detail] = true
			if dream_stage == 0:
				_chen_bang_ripple_t = 0.0
				_trigger_shake(0.28, 4.8)
				_play_sfx("res://audio/act1/desk_bang.wav", -6.0)
				_start_dialogue([
					{"s": "", "t": "二十岁的陈守业抱着木吉他坐在排练房里，琴弦亮得像那年夏天的晚风。"},
					{"s": "年轻的陈守业", "t": "「等攒够路费，我们就去省城录一盘真正的磁带。」"},
				], _open_chen_dream_step0_choice, {}, Vector2(480.0, 360.0), 1.07)
			elif dream_stage == 1:
				_chen_mailbox_fold_t = 0.0
				_play_sfx("res://audio/act1/paper_rustle.wav", -7.0)
				_start_dialogue([
					{"s": "", "t": "邮戳底下露出「复试」两个字。陈守业把通知摊在膝头。旁边那张，是从医院寄来的单子。"},
					{"s": "年轻的陈守业", "t": "「……先回去把小卖部顶起来吧。就顶一年。」"},
				], _open_chen_dream_step1_choice, {}, Vector2(571, 265), 1.07)
			else:
				_chen_corridor_t = 0.0
				_play_sfx("res://audio/act1/guitar_chord.wav", -7.0)
				_start_dialogue([
					{"s": "", "t": "你把半张纸翻过来。正面是小满的报名表，背面透过来那个「陈」字。白天签字和夜里撕表的，是同一双手。"},
				], _finish_chen_dream, {}, Vector2(706, 310), 1.07)

		# --- Area 9: 梦境 · 周德海与灯下的秋千 ---
		"dream_zhou_screw":
			_start_dialogue(
				HometownDialogue.DLG_ZHOU_DREAM_SCREW,
				_open_zhou_dream_screw_choice,
				{0: _set_pip.bind("zhou_dream", "screw_wobble")},
				Vector2(480.0, 310.0),
				1.07
			)
		"dream_zhou_shoe":
			dream_stage = 2
			_play_sfx("res://audio/act3/water_rinse.wav", -8.0)
			_start_dialogue(
				HometownDialogue.DLG_ZHOU_DREAM_SHOES.slice(0, 2),
				_open_zhou_dream_shoe_choice,
				{0: _set_pip.bind("zhou_dream", "red_shoes_basin")},
				Vector2(640.0, 410.0),
				1.07
			)
		"dream_zhou_basin":
			_open_zhou_dream_shoe_choice()

		# --- Area 10: 梦境 · 吴长庚 ---
		"dream_wu_meet":
			_wu_dream_classroom_done = true
			var cls_lines: Array = []
			cls_lines.append_array(HometownDialogue.DLG_C04_CLASSROOM)
			cls_lines.append_array(HometownDialogue.DLG_C04_DIRT_ROAD_OPEN)
			_start_dialogue(cls_lines, _open_wu_dream_beat_a_choice, {}, Vector2(560.0, 390.0), 1.05)
		"dream_wu_echo":
			_play_sfx_pitch("res://audio/prologue/stone.wav", -17.0, 0.86)
			_start_dialogue([{"s": "", "t": "你收住脚。前面又响了一步，再一步。原来她还在等你跟上。"}], Callable(), {}, Vector2(892, 370), 1.08)
		"dream_wu_end":
			wu_tape_rewound = true
			_wu_dream_montage_active = true
			_wu_tang_road_state = 2
			_wu_tang_walk_away_t = 1.0
			_play_sfx("res://audio/act3/rain_frogs.wav", -9.0)
			_start_dialogue(
				HometownDialogue.DLG_C04_MONTAGE_AND_WAKE,
				_finish_wu_dream,
				{1: _set_pip.bind("act3", "letter_montage")},
				Vector2(1080.0, 390.0),
				1.06
			)

		# --- Area 11: 尾声 · 狼城罐头厂 ---
		"cannery_line":
			state.e02_obs_line = true
			_start_dialogue(HometownDialogue.DLG_E02_CANNERY_LINE, func() -> void: _save_checkpoint(), {}, Vector2(300.0, 386.0), 1.05)
		"cannery_pineapple":
			state.e02_obs_pineapple = true
			_play_sfx("res://audio/act3/can_clang.wav", -9.0)
			_start_dialogue(HometownDialogue.DLG_E02_CANNERY_PINEAPPLE, func() -> void: _save_checkpoint(), {0: _set_pip.bind("act3", "pineapple_cans")}, Vector2(760.0, 396.0), 1.05)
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
		{"s": "", "t": "床头柜最底下压着一块表盘泛黄的旧手表，指针一下一下走得很慢，却一直没停。"},
		{"s": "主角", "t": "「手机没电了，先拿你对付一下。」"},
		{"s": "", "t": "（已获得旧手表。之后每天入夜，都可以回书桌写一句假期日记。）"},
	], _save_checkpoint, {0: _set_pip.bind("prologue", "watch_closeup")}, Vector2(460.0, 348.0), 1.05)


func _open_salt_errand_choice() -> void:
	_open_choice_panel("老宅厨房 · 买盐委托", "妈妈在围裙上擦了擦手递来几枚硬币，灶上的铁锅正滋啦冒气。", [
		{"label": "接过零钱苦笑：「我屁股还没坐热呢，你怎么还拿我当小孩使唤」", "cb": _on_salt_errand_choice.bind("quick")},
		{"label": "看了眼她鬓角的白发：「妈，我这就去——等下回来也帮你看会儿灶」", "cb": _on_salt_errand_choice.bind("warm")},
	])


func _on_salt_errand_choice(choice_id: String) -> void:
	_play_sfx_pitch("res://audio/prologue/tick.wav", -12.0, 1.35)
	if choice_id == "warm":
		state.warmth_mama += 2
		state.relax_tension(3)
		_start_dialogue([
			{"s": "妈妈", "t": "「灶上我有数，快去快回——楼道声控灯要跺一脚才亮，小卖部就在老街东头，拿了盐早点回来吃饭。」"},
		], _on_salt_errand_done, {}, Vector2(710.0, 366.0), 1.06)
	else:
		state.warmth_mama += 1
		state.relax_tension(1)
		_start_dialogue([
			{"s": "妈妈", "t": "「你不是小孩谁是小孩？下楼声控灯得跺一脚才亮，快去老陈小卖部！」"},
		], _on_salt_errand_done, {}, Vector2(710.0, 366.0), 1.06)


func _on_salt_errand_done() -> void:
	state.salt_errand_started = true
	_clear_story_pins()
	_show_toast("妈妈托你去老陈小卖部买袋盐——走出院门往老街走就行")
	_save_checkpoint()


func _open_forgot_salt_dinner_choice() -> void:
	_trigger_emote(player_pos + Vector2(0.0, -90.0), "sweat", 2.4)
	_open_choice_panel("老宅餐桌 ·「盐呢？」", "抽油烟机刚停，墙钟嘀嗒走了一格。妈妈端着刚出锅的炒青菜看着你空空的手。", [
		{"label": "摸了摸衣兜低声回：「……忘了。」", "cb": _on_forgot_salt_dinner_choice.bind("forgot")},
		{"label": "把背在身后的《出城记》放上桌：「路上遇到小满，耽搁了，忘了。」", "cb": _on_forgot_salt_dinner_choice.bind("explain")},
	])


func _on_forgot_salt_dinner_choice(choice_id: String) -> void:
	state.dinner_choice = choice_id
	_play_sfx_pitch("res://audio/prologue/wood.wav", -16.0, 0.95)
	var follow: Array[Dictionary] = []
	if choice_id == "explain":
		state.warmth_mama += 2
		state.relax_tension(3)
		_trigger_emote(Vector2(540.0, 314.0), "heart", 2.4)
		follow.append({"s": "妈妈", "t": "「那孩子脾气像她爸，你替她收好曲谱也是对的。」"})
	else:
		_trigger_emote(Vector2(540.0, 314.0), "ellipsis", 2.4)
	follow.append_array(HometownDialogue.DLG_FORGOT_SALT_DINNER.slice(6, 10))
	_start_dialogue(follow, _on_forgot_salt_done, {}, Vector2(475.0, 404.0), 1.07)


func _on_forgot_salt_done() -> void:
	state.forgot_salt_dinner_done = true
	state.slot = HometownState.SLOT_NIGHT
	_clear_story_pins()
	_show_toast("吃过晚饭夜深了，回卧室写写日记、上床休息吧")
	_save_checkpoint()


func _on_mama_phone_done() -> void:
	state.mama_phone_heard = true
	_clear_story_pins()
	_show_toast("妈妈在电话里替你报着平安……回卧室书桌前看看那块旧手表吧")
	_save_checkpoint()


func _open_dawn_farewell_choice() -> void:
	_open_choice_panel("10月7日 · 老宅门槛别母", "布包里多出几个还烫手的白煮蛋，妈妈站门槛边盯着你的背包带。", [
		{"label": "握紧袋子说：「妈，等过年我一定提前几天回来。」", "cb": _on_dawn_farewell_choice.bind("new_year")},
		{"label": "回身扶了下她的肩：「你也少熬夜，晚上别总舍不得开大灯。」", "cb": _on_dawn_farewell_choice.bind("care")},
	])


func _on_dawn_farewell_choice(choice_id: String) -> void:
	state.e02_farewell_choice = choice_id
	state.warmth_mama += 2
	_trigger_emote(Vector2(190.0, 306.0), "heart", 2.4)
	var lines: Array = Act3Data.DLG_E02_DAWN_LEAVE.slice(1, 3)
	if choice_id == "care":
		lines = [
			["我", "妈，我走了。你在家也别总省着那盏灯。"],
			["妈妈", "知道了——车快来了，走慢点别跑丢鸡蛋，到了狼城发个信儿！"],
		]
	_start_dialogue(lines, _on_dawn_eggs_done, {}, Vector2(190.0, 398.0), 1.06)


func _on_dawn_eggs_done() -> void:
	state.dawn_eggs_received = true
	_clear_story_pins()
	_show_toast("带着还温热的白煮蛋，走去镇口中巴站乘车回狼城吧")
	_save_checkpoint()


func _open_bridge_talk_choice() -> void:
	_open_choice_panel("镇东旧桥 · 陈小满", "河风吹得《出城记》谱页哗哗翻动，小满偏过头看着你，等着一句回答。", [
		{"label": "「我不知道。」（想起狼城地铁和冷掉的外卖，没再往下说）", "cb": _on_bridge_talk_choice.bind("wait")},
		{"label": "「刚转正，国庆就回来了。」", "cb": _on_bridge_talk_choice.bind("keep")},
	])


func _on_bridge_talk_choice(choice_id: String) -> void:
	state.a02_bridge_choice = choice_id
	var lines: Array = []
	if choice_id == "keep":
		state.relax_tension(3)
		_trigger_emote(Vector2(730.0, 278.0), "music", 2.6)
		_play_sfx_pitch("res://audio/act1/guitar_chord.wav", -10.0, 0.92)
		lines.append(["陈小满", "「那你还想回去吗？……我怕我出去了也成不了。可我要是不去，我恨我自己一辈子。」"])
		lines.append(["", "她跟老陈像得很。一个怕得不敢走，一个怕得不敢留。"])
	else:
		state.warmth_chen += 1
		_trigger_emote(Vector2(730.0, 278.0), "ellipsis", 2.6)
		_play_sfx_pitch("res://audio/act1/guitar_chord.wav", -9.0, 1.04)
		lines.append(["陈小满", "「我怕我出去了也成不了。可我要是不去，我恨我自己一辈子。」"])
		lines.append(["", "河风顶着沉默吹过护栏，水声压过两个人的呼吸。"])
	lines.append_array(Act1Data.DLG_A02_BRIDGE_END.slice(1, 4))
	_start_dialogue(lines, func() -> void:
		state.bridge_xiaoman_talked = true
		_clear_story_pins()
		_a02_leave_t = 0.0
		_play_sfx_pitch("res://audio/prologue/stone.wav", -20.0, 1.0)
		_on_bridge_talk_done()
	, {}, Vector2(730.0, 386.0), 1.08)


func _open_c02_stool_choice() -> void:
	_open_choice_panel("吴叔修理店 · 墙角小马扎", "灰蓝色轿车停在门口，穿着浅色风衣的唐棠推门走了进来。你正坐在墙角那个磨发白的小马扎上。", [
		{"label": "立刻站起身让开小马扎", "cb": _on_c02_stool_choice.bind("yield")},
		{"label": "起身把小马扎往柜台前挪近两寸再让座", "cb": _on_c02_stool_choice.bind("near")},
	])


func _on_c02_stool_choice(choice_id: String) -> void:
	state.c02_stool_choice = choice_id
	state.warmth_wu += 1
	_wu_tang_seated = true
	_wu_stool_wiped = true
	_wu_water_placed = true
	_wu_wipe_rinse_t = 1.0
	_trigger_emote(Vector2(480.0, 178.0), "sweat", 2.4)
	_play_sfx("res://audio/act3/water_rinse.wav", -8.0)
	var rest: Array = HometownDialogue.DLG_C02_TANG_ARRIVAL.slice(3)
	_start_dialogue(rest, _open_tang_props.bind("phone_album"), {1: _set_pip.bind("act3", "wu_hands")}, Vector2(480.0, 366.0), 1.07)


func _open_c03_farewell_choice() -> void:
	_open_choice_panel("街尾修理店 · 目送老友", "灰蓝色轿车的后备箱轻轻合上，引擎低声响了起来。吴叔站在柜台后，手还停在半空。", [
		{"label": "替吴叔撩开门口挡风塑料帘，陪他一起目送到巷口", "cb": _on_c03_farewell_choice.bind("curtain")},
		{"label": "安静留在柜台边，把门口的空间留给他们道别", "cb": _on_c03_farewell_choice.bind("quiet")},
	])


func _on_c03_farewell_choice(choice_id: String) -> void:
	state.tang_farewell_done = true
	state.pending_dream = "wu"
	state.warmth_wu += 3 if choice_id == "curtain" else 2
	state.relax_tension(9)
	_wu_car_depart_t = 0.01
	_wu_at_door = true
	_wu_tang_present = false
	_wu_tang_seated = false
	_play_sfx("res://audio/act3/car_hum.wav", -9.0)
	var lines: Array = []
	if choice_id == "curtain":
		lines.append({"s": "", "t": "你替他撩开门口微微发黄的塑料门帘，秋风顺着门缝吹进来，吴叔慢慢走到台阶边站住。"})
	else:
		lines.append({"s": "", "t": "你停在工作台边没有跟过去，看着吴叔自己推开门帘，站在窄窄的门槛前。"})
	lines.append_array(HometownDialogue.DLG_C03_TANG_VISIT_AND_HIDE.slice(3))
	_start_dialogue(
		lines,
		_on_c03_tang_farewell_done,
		{3: _set_pip.bind("act3", "lock_tape")},
		Vector2(455.0, 366.0),
		1.06
	)


func _on_c03_tang_farewell_done() -> void:
	_wu_at_door = false
	_show_toast("唐棠一家乘车离开了，吴叔把旧磁带锁进抽屉最底——今晚回卧室休息，会走进吴长庚的梦")
	_save_checkpoint()


func _open_pg_zhou_day_choice() -> void:
	_open_choice_panel("旧游乐场 · 捡零件的老周", "阳光晒得铁滑梯发白，老周蹲在杂草边，拇指摩挲着一颗生锈的螺母。", [
		{"label": "轻声问他：「周叔，这些路灯和秋千坏了很久吗？」", "cb": _on_pg_zhou_day_choice.bind("ask")},
		{"label": "蹲下来把脚边滚落的旧铁垫片默默递到他手边", "cb": _on_pg_zhou_day_choice.bind("washer")},
	])


func _on_pg_zhou_day_choice(choice_id: String) -> void:
	var lines: Array = []
	if choice_id == "washer":
		state.warmth_zhou += 2
		state.relax_tension(2)
		_trigger_emote(Vector2(920.0, 326.0), "heart", 2.4)
		_play_sfx("res://audio/act2/metal_clink.wav", -14.0)
		lines.append({"s": "", "t": "老周低头看了看你掌心那枚沾灰的铁垫片，沉默两秒接过装进帆布工具袋。"})
		lines.append({"s": "老周", "t": "「……天暗下来以后，这边灯坏了看不清脚下，早点回屋吧。」"})
	else:
		state.warmth_zhou += 1
		_trigger_emote(Vector2(920.0, 326.0), "ellipsis", 2.4)
		lines.append({"s": "老周", "t": "「老物件，风吹雨淋的……天黑以后这里黑咕隆咚的，别往这边凑。」"})
	lines.append_array(Act2Data.DLG_B01_ZHOU_FIRST.slice(2))
	_start_dialogue(lines, func() -> void:
		_clear_story_pins()
		_show_toast("老周收起旧螺丝离开了……等入夜天黑后，再回旧游乐场看看吧")
		_save_checkpoint()
	, {}, Vector2(920.0, 412.0), 1.06)


func _on_recorder_picked() -> void:
	_show_toast("翻出了磕角旧录音机，有空带去街尾吴叔修理店看看")
	_save_checkpoint()


func _on_a01_argue_bang() -> void:
	_play_sfx("res://audio/act1/desk_bang.wav", -6.0)
	_trigger_shake(0.24, 3.8)
	_trigger_emote(Vector2(536.0, 224.0), "anger", 2.4)


func _on_a01_burst_out() -> void:
	_a01_arguing = false
	_a01_dash_t = 0.0
	_a01_sheets_dropped = true
	_play_sfx("res://audio/act1/door_slam.wav", -4.5)
	_play_sfx("res://audio/act1/bottle_roll.wav", -7.0)
	_trigger_shake(0.38, 6.4)
	_trigger_emote(Vector2(390.0, 226.0), "exclaim", 2.4)
	_set_pip("act1", "score_fallen")
	_speaker_focus_world = Vector2(240.0, 410.0)


func _open_a01_shop_pickup_choice() -> void:
	_open_choice_panel("老陈小卖部 · 散落的曲谱", "木门还在轻颤。地上散着几页写满和弦的《出城记》，一只绿玻璃汽水瓶正贴着冰柜脚晃停。", [
		{"label": "先蹲下替她一页页收拢散落的《出城记》谱页", "cb": _on_a01_shop_pickup_choice.bind("sheets")},
		{"label": "先扶稳脚边滚动的汽水瓶，再把谱页理齐递上柜台", "cb": _on_a01_shop_pickup_choice.bind("bottle")},
	])


func _on_a01_shop_pickup_choice(choice_id: String) -> void:
	_a01_sheets_dropped = false
	_play_sfx("res://audio/act1/paper_rustle.wav", -8.0)
	var lines: Array = []
	if choice_id == "bottle":
		state.warmth_chen += 1
		lines.append({"s": "", "t": "你先扶起滚在冰柜脚的绿玻璃汽水瓶摆回柜台，再弯腰把散在地上的手写谱一张张拾起拍净浮灰。"})
	else:
		state.relax_tension(2)
		lines.append({"s": "", "t": "你蹲下身把散在门槛边的几页手写谱一张张拾起——字不算好看，却写得极狠、力透纸背。"})
	lines.append_array(Act1Data.DLG_A01_SHOP_PART1)
	lines.append_array(Act1Data.DLG_A01_SHOP_PART2)
	lines.append({"s": "主角", "t": "「陈叔，你们这是吵什么了？」"})
	lines.append({"s": "陈守业", "t": "「她要走——去县里参加什么比赛，还要一路唱上去。我把她的报名表撕了，她就摔我的门！」"})
	lines.append({"s": "陈守业", "t": "「你说，我是为了谁？我这些年，起早贪黑守着这个店，是为了谁？我都是为了她好！」"})
	lines.append({"s": "", "t": "他这话说得很大声。可那声音底下，像是空的。"})
	lines.append_array(Act1Data.DLG_A01_CONVERGE)
	_start_dialogue(lines, _on_shop_slam_done, {}, Vector2(390.0, 358.0), 1.06)


func _on_slam_beat_bottle() -> void:
	_play_sfx("res://audio/act1/bottle_roll.wav", -7.0)
	_set_pip("act1", "score_fallen")


func _on_a01_gather_sheets() -> void:
	_a01_sheets_dropped = false
	_speaker_focus_world = Vector2(390.0, 358.0)


func _on_shop_slam_done() -> void:
	state.shop_slam_seen = true
	state.shop_chen_talked = true
	state.slot = HometownState.SLOT_NIGHT
	_clear_story_pins()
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


func _open_chen_dream_step0_choice() -> void:
	_open_choice_panel("梦境 · 1998 排练房", "夏夜电风扇嗡嗡吹着乐谱，二十岁的陈守业正低头把木吉他调到标准音。", [
		{"label": "站在门口，静静听他拨完这一段副歌", "cb": _on_chen_dream_step0_picked.bind(false)},
		{"label": "上前轻轻拂去旧吉他箱角上的浮灰", "cb": _on_chen_dream_step0_picked.bind(true)},
	])


func _on_chen_dream_step0_picked(dusted: bool) -> void:
	_play_sfx_pitch("res://audio/act1/guitar_chord.wav", -7.0, 1.08)
	_advance_chen_dream(1)
	if dusted:
		_start_dialogue([{"s": "", "t": "灰尘散进电风扇的光柱里——他笑了一声，转身指向邮筒那头的信封。"}], Callable(), {}, Vector2(680.0, 360.0), 1.05)


func _open_chen_dream_step1_choice() -> void:
	_open_choice_panel("梦境 · 邮筒边", "复试通知与医院挂号单、房租单叠在同一沓，纸角被晚风吹得翻起来。", [
		{"label": "沿着折痕，摊开省城寄来的复试通知", "cb": _on_chen_dream_step1_picked.bind("letter")},
		{"label": "翻看底下那张给母亲凑医药费的汇款单", "cb": _on_chen_dream_step1_picked.bind("remit")},
	])


func _on_chen_dream_step1_picked(pick_id: String) -> void:
	_play_sfx("res://audio/act1/paper_rustle.wav", -7.0)
	_chen_corridor_t = 0.0
	_advance_chen_dream(2)
	var line_t: String = "通知上的报到日被圈了起来。旁边算了三遍车钱，每一遍都是同一个数。" if pick_id == "letter" else "汇款单上的汇款人那一栏，墨迹被雨点晕开了一小块。"
	_start_dialogue([{"s": "", "t": line_t}], Callable(), {}, Vector2(706, 350), 1.05)


func _clear_chen_detail() -> void:
	_chen_detail = ""


func _advance_chen_dream(next_stage: int) -> void:
	_clear_chen_detail()
	_dream_dissolve = 0.42
	dream_stage = next_stage


func _finish_chen_dream() -> void:
	state.chen_dream_done = true
	_wake_from_dream("晨光透进老宅卧室，你记起了陈守业二十岁的模样。")


func _open_zhou_dream_screw_choice() -> void:
	_open_choice_panel("灯下的秋千", "又响了一声。囡囡正从暗处荡回来。", [
		{"label": "立刻朝秋千大喊：「囡囡快停下！」", "cb": _on_zhou_dream_screw_picked.bind("shout")},
		{"label": "伸出手去接她", "cb": _on_zhou_dream_screw_picked.bind("grab")},
	])


func _on_zhou_dream_screw_picked(pick_id: String) -> void:
	if pick_id == "shout":
		_start_dialogue([{"s": "老周", "t": "囡囡，抓紧！"}], _on_zhou_dream_snap_beat, {}, Vector2(438, 260), 1.10)
	else:
		_start_dialogue([{"s": "", "t": "红鞋尖擦过袖口。你张开手，向前跨了一步。"}], _on_zhou_dream_snap_beat, {}, Vector2(491, 315), 1.10)


func _on_zhou_dream_snap_beat() -> void:
	_play_sfx("res://audio/act2/metal_clink.wav", -4.0)
	_trigger_shake(0.36, 6.4)
	dream_stage = 1
	_start_dialogue(HometownDialogue.DLG_ZHOU_DREAM_SNAP, Callable(), {}, Vector2(480.0, 340.0), 1.07)


func _open_zhou_dream_shoe_choice() -> void:
	_open_choice_panel("屋檐下 · 白搪瓷盆", "水波微微晃着，老周低着头把两只沾灰小红鞋洗了一遍又一遍。", [
		{"label": "把拧干的干白毛巾轻轻递到他手边", "cb": _on_zhou_dream_shoe_picked.bind("towel")},
		{"label": "一言不发蹲在檐下静静陪他擦完", "cb": _on_zhou_dream_shoe_picked.bind("silent")},
	])


func _on_zhou_dream_shoe_picked(pick_id: String) -> void:
	_play_sfx_pitch("res://audio/act3/water_rinse.wav", -9.0, 1.05)
	if pick_id == "towel":
		state.warmth_zhou += 2
	else:
		state.warmth_zhou += 1
		state.relax_tension(2)
	_start_dialogue(HometownDialogue.DLG_ZHOU_DREAM_SHOES.slice(2), _finish_zhou_dream, {0: _set_pip.bind("zhou_dream", "red_shoes_basin"), 1: _show_repaired_swing}, Vector2(640.0, 410.0), 1.06)


func _show_repaired_swing() -> void:
	dream_stage = 3
	_clear_pip()
	_speaker_focus_world = Vector2(480, 300)


func _finish_zhou_dream() -> void:
	state.zhou_dream_done = true
	_wake_from_dream("晨风吹动窗帘，你终于懂得老周为何总在夜里默默拧紧每颗螺丝。")


func _finish_wu_dream() -> void:
	state.wu_dream_done = true
	_wu_dream_montage_active = false
	_wake_from_dream("天花板上有一道像干河般的细裂纹。醒来天已放晴，想起和吴叔约定好「烤一夜再来取录音机」——再回街尾修理店一趟吧。")


func _open_trial_repair_puzzle() -> void:
	var pz: Control = PuzzleTrialRepair.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("finished", func() -> void:
		_clear_overlay()
		state.trial_repair_done = true
		state.recorder_found = true
		_start_dialogue(HometownDialogue.DLG_C01_HOME_TRIAL_FAIL, func() -> void:
			_show_toast("家用工具修不动老化机芯——带着录音机去街尾吴叔修理店吧")
			_save_checkpoint()
		)
	)
	_mount_overlay(pz)


func _open_c01_cassette_choice() -> void:
	_open_choice_panel("积灰货架 ·「给阿棠，明天九点，老地方」", "白胶布上写着熟悉又陌生的名字，吴叔手里的电烙铁停了下来。", [
		{"label": "问一句：「这磁带谁的？」", "cb": _on_c01_cassette_branch_chosen.bind("ask")},
		{"label": "依提示默默放回原位，静静等候", "cb": _on_c01_cassette_branch_chosen.bind("quiet")},
	])


func _on_c01_cassette_branch_chosen(branch: String) -> void:
	state.c01_cassette_branch = branch
	var lines: Array = []
	lines.append_array(HometownDialogue.get_c01_cassette_branch_lines(branch))
	lines.append_array(HometownDialogue.DLG_C01_BIKE_BELL_WAIT)
	_wu_bike_bell_cue = true
	_play_sfx("res://audio/act3/bell_door.wav", -8.0)
	_start_dialogue(
		lines,
		func() -> void:
			_wu_bike_bell_cue = false
			_show_toast("吴叔从底箱翻出了适配电容——走回工作台帮他焊稳旧磁带机吧")
			_save_checkpoint(),
		{lines.size() - 3: _set_pip.bind("act3", "bell_tape")},
		Vector2(455.0, 366.0),
		1.06
	)


func _open_wu_dream_beat_a_choice() -> void:
	_open_choice_panel("土路上的问题 · 梦中抉择", "唐棠倒着走了两步，眼睛亮亮的，问你以后想去省城还是留在这儿。", [
		{"label": "赶上她，试着开口", "cb": _on_wu_dream_beat_a_chosen.bind("go")},
		{"label": "慢下半步，替她打气", "cb": _on_wu_dream_beat_a_chosen.bind("can")},
	])


func _on_wu_dream_beat_a_chosen(choice_key: String) -> void:
	wu_road_spoken = true
	_wu_dream_beat_a_done = true
	_wu_tang_road_state = 1
	_start_dialogue(HometownDialogue.get_c04_beat_a_lines(choice_key), func() -> void:
		_show_toast("沿着青灰土路再往前走几步，走进之后的书信与岁月")
	, {}, Vector2(680.0, 390.0), 1.05)


func _open_c05_tape_rewind() -> void:
	var pz: Control = PuzzleTapeRewind.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		state.c05_tape_rewound = true
		state.warmth_wu += 3
		state.relax_tension(9)
		_play_sfx("res://audio/act3/tape_voice_soft.wav", -7.0)
		_start_dialogue(
			HometownDialogue.DLG_C05_TAPE_PLAYBACK,
			func() -> void:
				_wu_car_present = true
				_c05_tang_present = true
				_show_toast("走出修理铺门外路口——灰蓝色轿车与电动车正停在街尾等着最后道别")
				_save_checkpoint(),
			{},
			Vector2(455.0, 366.0),
			1.06
		)
	)
	_mount_overlay(pz)


func _finish_c05_exterior_farewell() -> void:
	state.c05_exterior_done = true
	_clear_story_pins()
	_c05_ext_cinematic = true
	_c05_tang_present = false
	state.pending_dream = ""
	state.warmth_wu += 2
	state.relax_tension(6)
	if state.slot < HometownState.SLOT_NIGHT:
		state.slot = HometownState.SLOT_NIGHT
	_show_toast("假期最后一夜降临——回老宅走过妈妈房门前休息吧")
	_save_checkpoint()


func _chat_npc(npc_id: String) -> void:
	var lines: Array[Dictionary] = HometownDialogue.get_npc_daily_banter(npc_id, state)
	if npc_id == "chen" and state.day == 1 and not state.shop_slam_seen:
		_start_dialogue(lines, Callable(), {2: _set_pip.bind("prologue", "soda_closeup")}, Vector2(660.0, 398.0), 1.05)
		return
	_start_dialogue(lines)


func _board_return_bus() -> void:
	_play_sfx("res://audio/act3/car_hum.wav", -7.0)
	_travel_to(11, Vector2(210.0, 412.0), false, _on_arrive_factory)


func _on_arrive_factory() -> void:
	_show_curtain("尾声 · 回到狼城", "罐头厂四号流水线", "窗玻璃叠上老宅窗与地铁反光，变成了传送带声")
	_e02_show_window_overlay = true
	_start_dialogue(
		HometownDialogue.DLG_E02_WINDOW_AND_CLOSING.slice(0, 1),
		func() -> void:
			_e02_show_window_overlay = false,
		{0: _set_pip.bind("act3", "e02_window_blend")},
		Vector2(480.0, 360.0),
		1.04
	)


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
	if state.slot < HometownState.SLOT_NIGHT:
		var msg: String = "大白天刚出门没发生什么，先去老街上走走逛逛吧——夜里回来灯下再写今天的日记。"
		if state.slot == HometownState.SLOT_DUSK:
			msg = "天色还没完全暗下来，等吃过晚饭入夜了再坐在台灯下写今日日记吧。"
		_start_dialogue([{"s": "", "t": msg}])
		return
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
	if state.is_act1_investigation_active() and not state.is_act1_investigation_complete():
		var missing: Array[String] = state.missing_act1_clues()
		var done_cnt: int = int(state.act1_core_progress().get("done_count", 0))
		_start_dialogue([
			{"s": "", "t": "老陈家内宅的四件核心旧物还没查完（已完成 %d / 4 件），心里悬着半截，现在躺下也睡不踏实。" % done_cnt},
			{"s": "", "t": "还差：%s。先回老陈小卖部内宅把线索查清吧。" % "；".join(PackedStringArray(missing))},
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
	_clear_story_pins()
	_a01_arguing = false
	_a01_dash_t = -1.0
	_a01_sheets_dropped = false
	_a02_leave_t = -1.0
	_wu_at_door = false
	_wu_tang_present = false
	_wu_tang_seated = false
	var dream_id: String = state.sleep_to_next_day()
	state.relax_tension(4)
	if dream_id == "chen":
		_enter_dream(8, Vector2(210.0, 400.0), "梦境 · 陈守业的二十岁", [])
	elif dream_id == "zhou":
		_enter_dream(9, Vector2(210.0, 412.0), "梦境 · 周德海与灯下的秋千", HometownDialogue.DLG_ZHOU_DREAM_INTRO)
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
func _on_act1_clue_progress(source_name: String) -> void:
	Act1Data.sync_letter_state()
	var p: Dictionary = state.act1_core_progress()
	var done_cnt: int = int(p.get("done_count", 0))
	if state.is_act1_investigation_active() and done_cnt >= 4:
		var first_ready: bool = state.pending_dream != "chen"
		state.pending_dream = "chen"
		_save_checkpoint()
		if first_ready:
			_start_dialogue([
				{"s": "", "t": "【老陈家内宅四件核心旧物全部查明（4 / 4）】"},
				{"s": "", "t": "撕碎又签着名字的报名表、存折里的每一笔路费、锁在抽屉里的三十年前复试通知，还有调准的第三根琴弦——每一件都指向同一个沉默的背影。"},
				{"s": "", "t": "（今晚走回老宅卧室入睡时，你会走进陈守业的二十岁。）"},
			], _save_checkpoint)
		else:
			_show_toast("老陈家内宅四件核心旧物已全部查明（4 / 4）——今晚回卧室入睡会走进陈守业的梦")
	elif state.is_act1_investigation_active():
		_show_toast("已查明「%s」（内宅核心线索 %d / 4）" % [source_name, done_cnt])
		_save_checkpoint()
	else:
		_save_checkpoint()


func _open_signup_puzzle() -> void:
	var pz: Control = PuzzleSignupForm.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("solved", func() -> void:
		_clear_overlay()
		TurnState.set_flag("puzzle_signup_done", true)
		Act1Data.sync_letter_state()
		_on_act1_clue_progress("撕碎的乐队报名表")
	)
	_mount_overlay(pz)


func _open_lockbox_puzzle() -> void:
	var pz: Control = PuzzleLockbox.new()
	pz.connect("closed", func() -> void:
		_clear_overlay()
		if state.is_act1_investigation_active():
			var p: Dictionary = state.act1_core_progress()
			if bool(p.get("box", false)) and bool(p.get("savings", false)) and state.pending_dream != "chen":
				_on_act1_clue_progress("黄铜密码盒与双人存折")
	)
	pz.connect("unlocked", func() -> void:
		TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
		TurnState.set_flag("a1_father_letter", true)
		TurnState.set_flag("a1_lockbox_opened", true)
		Act1Data.sync_letter_state()
		if TurnState.has_flag(Act1Data.FLAG_MAT_SAVINGS):
			_show_toast("黄铜密码盒打开了！点盒内物件细看，合上后记录核心进度")
		else:
			_show_toast("黄铜密码盒打开了——记得查看盒内双人存折，或掀开凉席边角查看存折")
		_save_checkpoint()
	)
	pz.connect("inspect_item_requested", func(kind: String) -> void:
		if kind == "savings" or kind == "passbook":
			TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
			Act1Data.sync_letter_state()
		_clear_overlay()
		_open_act1_doc(kind, _open_lockbox_puzzle, true)
	)
	_mount_overlay(pz)


func _open_guitar_puzzle() -> void:
	var pz: Control = PuzzleGuitarTuner.new()
	pz.connect("closed", _clear_overlay)
	pz.connect("tuned", func() -> void:
		_clear_overlay()
		TurnState.set_flag(Act1Data.FLAG_GUITAR_TUNED, true)
		TurnState.set_flag(Act1Data.FLAG_YOUTH_MEMORY, true)
		Act1Data.sync_letter_state()
		var p: Dictionary = state.act1_core_progress()
		var done_cnt: int = int(p.get("done_count", 0))
		if state.is_act1_investigation_active() and done_cnt >= 4:
			state.pending_dream = "chen"
			_start_dialogue([
				{"s": "", "t": "四根老弦在灰尘里重新震出干净的共鸣——像把二十多年前的声音接回了今天。"},
				{"s": "", "t": "【老陈家内宅四件核心旧物全部查明（4 / 4）】现在回老宅卧室入睡，你会走进陈守业的二十岁。"},
			], func() -> void: _save_checkpoint())
		elif state.is_act1_investigation_active():
			var missing: Array[String] = state.missing_act1_clues()
			_start_dialogue([
				{"s": "", "t": "四根老弦在灰尘里重新震出干净的共鸣——像把二十多年前的声音接回了今天。（核心线索 %d / 4）" % done_cnt},
				{"s": "", "t": "老陈家内宅还有旧物没查完，先别急着回去睡——还差：%s。" % "；".join(PackedStringArray(missing))},
			], func() -> void: _save_checkpoint())
		else:
			_start_dialogue([
				{"s": "", "t": "四根老弦在灰尘里重新震出干净的共鸣，琴箱里飘出一阵淡淡的旧松木味。"},
			], func() -> void: _save_checkpoint())
	)
	_mount_overlay(pz)


func _open_act1_doc(mode: String, on_closed_cb := Callable(), auto_reread := false) -> void:
	var v: Control = ViewerDocs.new()
	v.connect("closed", func() -> void:
		_clear_overlay()
		Act1Data.sync_letter_state()
		_save_checkpoint()
		if on_closed_cb.is_valid():
			on_closed_cb.call()
	)
	v.connect("reread_completed", func() -> void:
		TurnState.set_flag(Act1Data.FLAG_REREAD_DONE, true)
		TurnState.set_flag("a1_letter_reread", true)
		Act1Data.sync_letter_state()
	)
	v.connect("state_changed", func() -> void:
		Act1Data.sync_letter_state()
	)
	_mount_overlay(v)
	var use_reread: bool = auto_reread and Act1Data.can_reread() and (mode == "passbook" or mode == "savings")
	v.call("open_mode", mode, use_reread)


func _resolve_xiaoman_choice(tell_truth: bool, has_letter: bool) -> void:
	var finish_cb := func() -> void:
		state.chen_morning_resolved = true
		_clear_story_pins()
		_save_checkpoint()
	var has_env: bool = TurnState.has_flag("a1_father_letter")
	var reread: bool = TurnState.has_flag("a1_letter_reread")
	if tell_truth and (has_env or has_letter):
		state.chen_ending_id = "reread_give" if reread else "unreread_give"
		state.warmth_chen += 3
		state.relax_tension(8)
		_trigger_emote(Vector2(180.0, 326.0), "heart", 2.8)
		if reread:
			_start_dialogue([
				{"s": "", "t": "小满摊开信纸，看完旧票根、车站销票与「路费」入账的同日对照，隔着门帘抬眼问屋里："},
				{"s": "陈小满", "t": "「我那天的票，是你退的？同一天，你还给我存了路费？」"},
				{"s": "陈守业", "t": "「我都是为你……」"},
				{"s": "", "t": "话停在这里。老陈搭在蓝花门帘上的手悬着，没放下来。"},
				{"s": "陈小满", "t": "「我的票，以后我自己管。」"},
				{"s": "", "t": "她把信叠好收进琴袋，提步跨进门槛。门帘落下来，轻轻晃了两下。"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)
		else:
			_start_dialogue([
				{"s": "", "t": "小满接过信封，读到报名表签名、零碎存款和省歌舞团复试通知，指尖在「路费」两个字上停住。"},
				{"s": "陈小满", "t": "「我还以为他从来没想过让我去。」"},
				{"s": "", "t": "她把信纸仔细叠好拎着琴袋带进屋。你见过昨晚他亲手撕表的梦境，知道这份宽慰暂时替她挡住了一半的风。"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)
	else:
		state.chen_ending_id = "reread_keep" if (reread and has_env) else ("unreread_keep" if has_env else "no_letter")
		state.warmth_chen += 2
		state.relax_tension(6)
		_trigger_emote(Vector2(180.0, 326.0), "music", 2.6)
		if reread and has_env:
			_start_dialogue([
				{"s": "", "t": "老陈把门帘撩开，小满拎起行李慢慢走了回去。你攥着口袋里那封真相信封，没有拿出来。"},
				{"s": "陈小满", "t": "「哥，等我下次找着机会，一定带着这首歌真正走出去一次。」"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)
		elif has_env:
			_start_dialogue([
				{"s": "", "t": "老陈把门帘撩开，小满拎起行李走回去。你站在门外，看了一眼那扇当初被摔上的门——信还在你兜里，她要的不是一张纸。"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)
		elif reread:
			_start_dialogue([
				{"s": "", "t": "你记得车站那本对得上的日期，还是没开口，只看着她隔着门帘走回去。"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)
		else:
			_start_dialogue([
				{"s": "陈小满", "t": "「嗯，我记住了。等我在外头站稳脚，第一封信就寄回小卖部。」"},
			], finish_cb, {}, Vector2(180.0, 404.0), 1.07)


func _open_xiaoman_farewell_choice() -> void:
	_face_player_toward(Vector2(180.0, 424.0))
	_pin_story_actors({
		"xiaoman": {"area": 4, "pose": "morning_front", "desc": "背着吉他包站在小卖部门前道别"},
		"chen": {"area": 4, "pose": "counter", "desc": "隔着门帘默默望着门口"},
	}, -1, "在小卖部门前与背着吉他的陈小满清晨道别")
	var has_env: bool = TurnState.has_flag("a1_father_letter")
	var has_letter: bool = has_env or state.chen_dream_done
	var opts: Array[Dictionary] = []
	if has_env:
		opts.append({"label": "把合成的「真相信封」递给小满", "cb": _resolve_xiaoman_choice.bind(true, has_letter)})
		opts.append({"label": "把信收起来，只轻声祝她一路顺风", "cb": _resolve_xiaoman_choice.bind(false, has_letter)})
	else:
		if has_letter:
			opts.append({"label": "把昨夜梦里与旧物看见的心事告诉小满", "cb": _resolve_xiaoman_choice.bind(true, has_letter)})
		opts.append({"label": "不替父女俩拆穿体面，只和小满说句话", "cb": _resolve_xiaoman_choice.bind(false, has_letter)})
	_open_choice_panel("小卖部门前 · 清晨道别", "老陈隔着门帘站着低声问：「要不……进屋坐会儿。」小满摇摇头：「不了。车快来了。」随后把目光转向你。", opts)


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
	var finish_cb := func() -> void:
		state.zhou_choice_done = true
		state.zhou_ending_id = ending_id
		state.pending_dream = "zhou"
		_clear_story_pins()
		_save_checkpoint()
	state.warmth_zhou += 3
	state.relax_tension(9)
	_trigger_emote(Vector2(618.0, 298.0), "heart" if ending_id == "B_reveal" else "ellipsis", 2.8)
	if ending_id == "A_silent":
		_start_dialogue([
			{"s": "", "t": "你把那块锈牌悄悄收进背包，没有点破，只是稳稳举着手电照亮最后一颗螺母。"},
			{"s": "主角", "t": "「周叔。这秋千，还修得好吗。」"},
			{"s": "老周", "t": "「灯亮了。孩子就敢来了。」"},
			{"s": "老周", "t": "「……谢谢。」"},
			{"s": "", "t": "（今晚走回卧室入睡时，你会走进老周的梦。）"},
		], finish_cb, {0: _set_pip.bind("act2", "route_a_flashlight")}, Vector2(618.0, 392.0), 1.07)
	else:
		_start_dialogue([
			{"s": "", "t": "你把那块锈蚀的安全警示牌轻放到他脚边。老周俯身拾起，凑到路灯下看清上面的日期，没有哭，也没有辩解。"},
			{"s": "老周", "t": "「我知道是我。」"},
			{"s": "", "t": "他把牌子放回地上，转身继续拧那颗早已拧平的螺丝——「转变不是原谅。只是这件东西，不再只有他一个人知道。」"},
			{"s": "", "t": "（今晚走回卧室入睡时，你会走进老周的梦。）"},
		], finish_cb, {0: _set_pip.bind("act2", "swing_chain")}, Vector2(618.0, 392.0), 1.07)


func _open_zhou_night_choice() -> void:
	_face_player_toward(Vector2(618.0, 392.0))
	_pin_story_actors({"zhou": {"area": 6, "pose": "night_lantern", "desc": "在彩灯秋千下拧紧最后一颗螺丝"}}, HometownState.SLOT_NIGHT, "在深夜彩灯下陪伴拧螺丝的老周")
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
		_play_sfx("res://audio/act3/tape_click.wav", -10.0)
		_start_dialogue([
			{"s": "", "t": "松香白烟慢慢散开，焊点圆润发亮。旧磁带机通电后绿灯稳稳亮起，压带轮发出均匀轻柔的转动声。"},
			{"s": "吴叔", "t": "「接通了。老机芯比现在的塑料件耐造得多……哎，门外好像有辆车慢下来停在街口了。」"},
		], func() -> void:
			_wu_car_present = true
			_wu_car_slide_t = 0.0
			_play_sfx("res://audio/act3/car_hum.wav", -8.5)
			_show_toast("窗外缓缓停下一辆灰蓝色轿车——走回工作台看看推门进来的人吧")
			_save_checkpoint()
		, {}, Vector2(455.0, 366.0), 1.05)
	)
	_mount_overlay(pz)


func _open_tang_props(mode: String) -> void:
	var v: Control = ViewerTangProps.new()
	v.connect("closed", _clear_overlay)
	v.connect("album_finished", func() -> void:
		_clear_overlay()
		_start_dialogue(
			HometownDialogue.DLG_C03_TANG_VISIT_AND_HIDE.slice(0, 3),
			_open_c03_farewell_choice,
			{2: _set_pip.bind("act3", "son_trunk")},
			Vector2(455.0, 366.0),
			1.06
		)
	)
	v.connect("watch_decided", func(choice_id: String) -> void:
		var raw_refs: Variant = v.get("viewed_reflections")
		if raw_refs is Array:
			for rk: Variant in (raw_refs as Array):
				var rs: String = str(rk)
				match rs:
					"chen": state.mark_e01_reflection("A")
					"zhou": state.mark_e01_reflection("B")
					"wu": state.mark_e01_reflection("C")
					"mama": state.mark_e01_reflection("D")
					_: state.mark_e01_reflection(rs)
		_clear_overlay()
		state.moon_watch_decided = true
		TurnState.set_flag("e01_watch_choice", choice_id)
		state.relax_tension(8)
		_start_dialogue(
			HometownDialogue.DLG_E01_WATCH_DECIDED,
			func() -> void: _save_checkpoint(),
			{},
			Vector2(460.0, 348.0),
			1.04
		)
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
	for k in _pin_schedule.keys():
		sched[k] = (_pin_schedule[k] as Dictionary).duplicate()
	var eff_slot: int = _pin_slot if _pin_slot >= 0 else state.slot
	var is_night: bool = (eff_slot == HometownState.SLOT_NIGHT)
	return {
		"day": state.day,
		"slot": eff_slot,
		"hometown_state": state,
		"schedule": sched,
		"can_leave": state.can_leave_for_wolf_city(),
		"clock_glitched": state.clock_glitched,
		"footprints_seen": state.footprints_seen,
		"dinner_ready": _pin_dinner_ready or (state.bridge_xiaoman_talked and not state.forgot_salt_dinner_done),
		"watch_taken": state.watch_taken,
		"recorder_visible": state.can_find_old_recorder() or state.recorder_found,
		"recorder_taken": state.recorder_found,
		"lockbox_opened": TurnState.has_flag(Act1Data.FLAG_BOX_OPENED) or TurnState.has_flag("a1_lockbox_opened"),
		# Area 6 Playground passthroughs
		"is_night": is_night,
		"lamps_lit": 4 if state.zhou_circuit_done else 0,
		"lamp_cascade_t": _lamp_cascade_t,
		"zhou_circuit_done": state.zhou_circuit_done,
		"zhou_mirrors_done": state.zhou_mirrors_done,
		"sign_illuminated": state.zhou_mirrors_done,
		"zhou_present": (str((sched.get("zhou", {}) as Dictionary).get("area", -1)) == "6"),
		"pg_zhou_pose": "night" if is_night else "day",
		"mouth_flashlight": is_night and not state.zhou_circuit_done,
		"route_a_morning": state.zhou_choice_done and state.zhou_ending_id == "A_silent" and not is_night,
		"a01_arguing": _a01_arguing,
		"a01_dash_t": _a01_dash_t if (state.day == 1 and not state.bridge_xiaoman_talked) else -1.0,
		"a01_sheets_dropped": _a01_sheets_dropped and state.day == 1 and not state.bridge_xiaoman_talked,
		"a02_leave_t": _a02_leave_t,
		"c01_home_pending": state.is_act3_unlocked() and not state.trial_repair_done,
		# Area 7 Wu shop passthroughs
		"car_present": _wu_car_present or (state.wu_repair_done and not state.tang_farewell_done),
		"car_slide_t": _wu_car_slide_t,
		"car_depart_t": _wu_car_depart_t,
		"bell_swing_t": _wu_bell_swing_t,
		"tang_present": _wu_tang_present and not state.tang_farewell_done,
		"tang_walk_t": _wu_tang_walk_t,
		"tang_seated": _wu_tang_seated and not state.tang_farewell_done,
		"wu_at_door": _wu_at_door,
		"stool_wiped": _wu_stool_wiped,
		"water_placed": _wu_water_placed,
		"wu_wipe_rinse_t": _wu_wipe_rinse_t,
		"repair_solved": state.wu_repair_done,
		"tape_spotted": state.wu_tape_spotted,
		"tape_locked": state.tang_farewell_done,
		"bike_bell_cue": _wu_bike_bell_cue,
		"photo_seen": _wu_photo_seen,
		"counter_deck_seen": _wu_counter_deck_seen,
		"c05_active": state.wu_dream_done and not state.c05_tape_rewound,
		"c05_exterior_active": state.wu_dream_done and state.c05_tape_rewound and not state.c05_exterior_done,
		"c05_ext_scooter_obs": state.c05_ext_scooter_obs,
		"c05_ext_phone_obs": state.c05_ext_phone_obs,
		"c05_car_exit_t": _c05_car_exit_t,
		"c05_ride_t": _c05_ride_t,
		"c05_closing_ride": _c05_closing_ride,
		"c05_tape_handed": _c05_tape_handed,
		# Dreams & Factory
		"dream_stage": dream_stage,
		"visited": chen_dream_visited,
		"flashback": _chen_detail if area == 8 and is_in_dialogue() else "",
		"bang_ripple_t": _chen_bang_ripple_t,
		"mailbox_fold_t": _chen_mailbox_fold_t,
		"corridor_t": _chen_corridor_t,
		"suppress_ribbon": (_curtain_age >= 0.0 and _curtain_age < _curtain_dur) or not _pip_mode.is_empty(),
		"road_spoken": wu_road_spoken,
		"tape_rewound": wu_tape_rewound,
		"montage_active": _wu_dream_montage_active,
		"tang_road_state": _wu_tang_road_state,
		"tang_walk_away_t": _wu_tang_walk_away_t,
		"wu_dream_done": state.wu_dream_done,
		"moon_watch_pending": state.mama_phone_heard and not state.moon_watch_decided,
		"e02_obs_line": state.e02_obs_line,
		"e02_obs_pineapple": state.e02_obs_pineapple,
		"show_window_overlay": _e02_show_window_overlay,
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

	# 绘制主角（步行动画、正确左右朝向映射、背包/返程蛋袋）
	var carrying: bool = (area == 0 and state.day == 1 and not state.arrived_home) or state.dawn_eggs_received
	var draw_dir: int = 2 if player_dir > 0 else (3 if player_dir < 0 else 1)
	ProceduralArt.draw_player(canvas, _font, player_pos, draw_dir, 96.0, walk_dist, is_moving, false, carrying, true)

	# 星露谷物语式头顶动态情绪气泡（偏右上排布，绝不遮挡居中人物名牌）
	if not _emote_kind.is_empty() and _emote_t > 0.0:
		var pop_t: float = clampf((_emote_dur - _emote_t) / 0.22, 0.0, 1.0)
		ArtKit.draw_emote_bubble(canvas, _font, _emote_world_pos + Vector2(28.0, -14.0), _emote_kind, elapsed, pop_t)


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

	var pip_vis_pre: bool = is_in_dialogue() and not _pip_mode.is_empty() and active_overlay == null and not planner_open and not ending_open and not is_in_closeup()
	var show_act1_card: bool = area == 4 and state.is_act1_investigation_active() and _is_free_roaming() and not pip_vis_pre

	# 优先主线/跨区域指引光标与边缘方向牌（彻底明确下一步往哪走）
	if _is_free_roaming():
		var hs_list: Array[Dictionary] = get_hotspots()
		var guide_pt: Vector2 = Vector2.ZERO
		var guide_lbl: String = ""
		for hs in hs_list:
			if bool(hs.get("priority", false)):
				guide_pt = hs.get("pos", Vector2.ZERO) as Vector2
				guide_lbl = str(hs.get("label", ""))
				break
		if guide_pt == Vector2.ZERO:
			var target_a: int = state.story_target_area()
			var exit_id: String = state.next_exit_toward(area, target_a)
			if not exit_id.is_empty():
				for hs in hs_list:
					if str(hs.get("id", "")) == exit_id:
						guide_pt = hs.get("pos", Vector2.ZERO) as Vector2
						guide_lbl = "去向：" + HometownState.AREA_NAMES[target_a]
						break
		if guide_pt != Vector2.ZERO:
			var g_scr: Vector2 = _world_canvas.transform * (guide_pt - Vector2(0, 34))
			if g_scr.x >= 28.0 and g_scr.x <= 932.0:
				UiChrome.draw_guide_marker(canvas, g_scr, elapsed)
			elif _font != null:
				var is_right: bool = g_scr.x > 932.0
				var edge_txt: String = ("主线去向：" + guide_lbl.left(14) + " →") if is_right else ("← 主线去向：" + guide_lbl.left(14))
				var ew: float = minf(260.0, _font.get_string_size(edge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 22.0)
				var ex: float = (946.0 - ew) if is_right else 14.0
				var ey: float = 190.0 if (not is_right and show_act1_card) else 54.0
				var ep: float = 0.65 + 0.35 * sin(elapsed * 4.5)
				canvas.draw_rect(Rect2(ex, ey, ew, 24.0), Color(UiChrome.INK_DEEP, 0.92))
				canvas.draw_rect(Rect2(ex, ey, ew, 24.0), Color(UiChrome.GOLD, ep), false, 1.3)
				canvas.draw_string(_font, Vector2(ex + 10.0, ey + 16.0), edge_txt, HORIZONTAL_ALIGNMENT_LEFT, ew - 18.0, 12, UiChrome.GOLD_BRIGHT)

	# 第一幕老陈家内宅探索清单与实时进度卡（左上角紧凑浮窗，绝不触碰居中幕布）
	if show_act1_card and _font != null:
		var p1: Dictionary = state.act1_core_progress()
		var done_cnt: int = int(p1.get("done_count", 0))
		var card_r := Rect2(14.0, 52.0, 244.0, 130.0)
		canvas.draw_rect(card_r, Color(UiChrome.INK_DEEP, 0.90))
		canvas.draw_rect(card_r, Color(UiChrome.GOLD if done_cnt >= 4 else UiChrome.GOLD_DIM, 0.85), false, 1.3)
		var hdr: String = "内宅旧物探索 · %d / 4" % done_cnt
		if done_cnt >= 4:
			hdr = "内宅旧物已查齐 · 4 / 4（可回房入梦）"
		canvas.draw_string(_font, Vector2(22.0, 71.0), hdr, HORIZONTAL_ALIGNMENT_LEFT, 228.0, 12, UiChrome.GOLD_BRIGHT)
		canvas.draw_line(Vector2(20.0, 78.0), Vector2(250.0, 78.0), Color(UiChrome.GOLD_DIM, 0.45), 1.0)
		var passbook_lbl: String = "② 密码盒与存折（合影+证书找码）"
		if bool(p1.get("box", false)) and not bool(p1.get("savings", false)):
			passbook_lbl = "② 密码盒已开 · 再查凉席下存折"
		elif bool(p1.get("passbook", false)):
			passbook_lbl = "② 黄铜密码盒与双人存折"
		var rows: Array = [
			[bool(p1.get("signup", false)), "① 垃圾桶 · 拼合撕碎报名表"],
			[bool(p1.get("passbook", false)), passbook_lbl],
			[bool(p1.get("notice", false)), "③ 客厅书桌抽屉 · 复试通知"],
			[bool(p1.get("guitar", false)), "④ 窗边老木吉他 · 调准第三弦"],
		]
		for ri in rows.size():
			var ok_i: bool = bool(rows[ri][0])
			var txt_i: String = str(rows[ri][1])
			var mark_i: String = "✓ " if ok_i else "○ "
			var col_i: Color = Color("#7fd19a") if ok_i else UiChrome.PAPER
			canvas.draw_string(_font, Vector2(22.0, 96.0 + float(ri) * 20.0), mark_i + txt_i, HORIZONTAL_ALIGNMENT_LEFT, 228.0, 11, col_i)

	if _walk_caption_time > 0 and _walk_caption_area == area and _is_free_roaming():
		var alpha := minf(1.0, minf(_walk_caption_time, 3.2 - _walk_caption_time) * 5.0)
		var width := _font.get_string_size(_walk_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 32
		canvas.draw_rect(Rect2((960-width)/2, 477, width, 32), Color(0.06, 0.08, 0.10, 0.84 * alpha))
		canvas.draw_string(_font, Vector2(0, 499), _walk_caption, HORIZONTAL_ALIGNMENT_CENTER, 960, 16, Color(UiChrome.PAPER, alpha))
	if _dream_dissolve > 0 and area == 8:
		canvas.draw_rect(Rect2(0, 44, 960, 496), Color(0.10, 0.08, 0.13, 0.72 * _dream_dissolve / 0.42))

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
		var screen_pt := _world_canvas.transform * world_pt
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

	# 顶部幕布与滑入通知互斥，且有 PIP 画中画或对白框时让路避免遮挡人物与场景抬头
	var curtain_vis: bool = _curtain_age >= 0.0 and _curtain_age < _curtain_dur and active_overlay == null and not planner_open and not ending_open and not pip_vis and not is_in_closeup() and not is_in_dialogue()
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
	var bottom_obj: String = _pin_objective if not _pin_objective.is_empty() else state.current_gentle_objective(area)
	UiChrome.draw_bottom_hud(canvas, _font, bottom_obj, controls, near_lbl, elapsed, _objective_pulse)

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
