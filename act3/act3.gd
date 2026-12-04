extends Node2D

## 第三幕「街尾修理店（吴长庚与唐棠 · 梦境 · 磁带里的约定）」及 尾声「老宅夜离 · 狼城罐头厂」完整可玩主控。
## 100% 程序化 2D 矢量绘制与中文标注，零外部图片依赖，完整对齐 C01–C05 & E01–E02 演出脚本。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const AnimFx = preload("res://world/anim_fx.gd")
const Styles = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")
const Act3Art = preload("res://act3/act3_art.gd")
const Act1Art = preload("res://act1/act1_art.gd")
const TrialRepairPuzzle = preload("res://act3/puzzle_trial_repair.gd")
const RepairPuzzle = preload("res://act3/puzzle_repair.gd")
const TapeRewindPuzzle = preload("res://act3/puzzle_tape_rewind.gd")
const TangPropsViewer = preload("res://act3/viewer_tang_props.gd")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM

const FOOT_HALF_W := 10.0
const FOOT_H := 8.0
const CAM_LEAD := 24.0

const AREA_SIZES: Array[Vector2] = [
	Vector2(960.0, 540.0),   # 0: 老宅东屋与堂屋
	Vector2(1680.0, 560.0),  # 1: 老街清晨
	Vector2(960.0, 540.0),   # 2: 街尾吴叔修理铺
	Vector2(1480.0, 540.0),  # 3: 梦境：教室与田埂
	Vector2(960.0, 540.0),   # 4: 老宅夜 / 清晨巷口
	Vector2(960.0, 540.0),   # 5: 狼城罐头厂工位
	Vector2(960.0, 540.0),   # 6: 街尾修理店外路口
]

const AREA_NAMES: Array[String] = [
	"老宅东屋与堂屋",
	"老街清晨",
	"街尾吴叔修理铺",
	"梦境：教室与田埂",
	"老宅夜 / 清晨巷口",
	"狼城罐头厂工位",
	"街尾修理店外路口",
]

const REFLECTION_LABELS := {
	"chen": "A · 老陈的复试",
	"zhou": "B · 老周的螺丝",
	"wu": "C · 吴叔的那句话",
	"mama": "D · 母亲的难处",
}

var area: int = 0
var stage: String = Act3Data.STAGE_C01_MORNING

var player := Vector2(310.0, 392.0)
var velocity := Vector2.ZERO
var direction: int = 2
var walk_distance: float = 0.0
var step_distance: float = 0.0
var moving: bool = false
var camera_center := Vector2(480.0, 270.0)
var elapsed: float = 0.0
var fade: float = 0.0
var switching: bool = false

# C01–C05 & 尾声演出状态
var mama_present: bool = true
var trial_repair_done: bool = false
var recorder_taken: bool = false
var zhou_morning_seen: bool = false
var worktable_photo_seen: bool = false
var counter_deck_seen: bool = false
var tape_spotted: bool = false
var c01_ready_to_leave: bool = false
var repair_solved: bool = false
var car_present: bool = false
var tang_present: bool = false
var tang_seated: bool = false
var tang_holding_deck: bool = false
var stool_wiped: bool = false
var water_placed: bool = false
var c03_album_done: bool = false
var tape_locked: bool = false
var drawer_locked: bool = false
var drawer_ajar: bool = false
var bike_bell_cue: bool = false

var dream_road_spoken: bool = false
var c04_montage_done: bool = false
var montage_active: bool = false
var tape_rewound: bool = false

var c05_entered_shop: bool = false
var c05_copied_rewound: bool = false
var c05_ext_scooter_pos := Vector2(288.0, 366.0)
var c05_ext_scooter_seen: bool = false
var c05_ext_phone_lit: bool = false
var c05_ext_tape_handed: bool = false
var c05_ext_tang_present: bool = true
var c05_ext_closing_ride: bool = false
var c05_ext_ride_t: float = 0.0
var c05_ext_car_exit_t: float = 0.0
var c05_ext_farewell_done: bool = false

var mama_call_heard: bool = false
var watch_decided: bool = false
var watched_reflections: Array[String] = []
var is_dawn_leave: bool = false
var eggs_given: bool = false
var obs_belt_seen: bool = false
var obs_pineapple_seen: bool = false
var factory_cans: int = 0

# 动画与过场演出状态
var car_slide_t: float = 1.0
var car_depart_t: float = 0.0
var _car_departing: bool = false
var bell_swing_t: float = 0.0
var tang_walk_t: float = 1.0
var wu_wipe_rinse_t: float = 0.0
var wu_at_door: bool = false
var tang_road_state: int = 0
var tang_walk_away_t: float = 0.0
var mama_door_dark: bool = false
var mama_waving: bool = false
var bus_departing: bool = false
var bus_drive_t: float = 0.0
var stamper_hit_t: float = 0.0
var e03_cinema_hold_t: float = 0.0
var _e03_cinema_active: bool = false
var _factory_blackout: float = 0.0
var _c05_exit_tween: Tween = null
var _factory_end_tween: Tween = null
var _bike_bell_timer: SceneTreeTimer = null

# 对话 / 选择 / 提示 / 浮层 / 镜头缩放与画中画
var dialogue: Array = []
var dialogue_clock: float = 0.0
var dialogue_done := Callable()
var _dialogue_line_idx: int = 0
var _dialogue_hooks: Dictionary = {}
var _dialogue_open_t: float = 1.0
var _dialogue_zoom: float = 1.0
var _dlg_bar_t: float = 0.0
var _pip_mode: String = ""
var _pip_t: float = 0.0
var _curtain_tag: String = ""
var _curtain_title: String = ""
var _curtain_sub: String = ""
var _curtain_age: float = -1.0
var _trans_fx_mode: String = ""
var _trans_fx_t: float = 0.0
var _last_obj_text: String = ""
var _obj_pulse_t: float = 0.0
var choice_active: bool = false
var choice_prompt: String = ""
var choice_options: Array = []
var toast: String = ""
var toast_time: float = 0.0

var world := Node2D.new()
var footsteps := AudioStreamPlayer.new()
var sfx_player := AudioStreamPlayer.new()
var fx: AnimFx = null

var _hud_layer: CanvasLayer
var _area_label: Label
var _progress_label: Label
var _journal_btn: Button
var _choice_layer: CanvasLayer
var _choice_root: Control
var choice_buttons: Array[Button] = []
var _overlay_layer: CanvasLayer
var active_overlay: Control = null
var _ending_layer: CanvasLayer = null

var font: Font


func _ready() -> void:
	font = Styles.font()
	TurnState.set_flag("procedural_mode", true)

	add_child(world)
	world.show_behind_parent = true
	world.z_index = -5
	world.draw.connect(_draw_world)
	add_child(footsteps)
	add_child(sfx_player)

	fx = AnimFx.new()
	add_child(fx)

	_build_hud()
	_build_choice_layer()
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 30
	add_child(_overlay_layer)

	if not JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.connect(_on_journal_inspect)

	var snap: Dictionary = TurnState.consume_pending_restore("res://act3/act3.tscn")
	if not snap.is_empty():
		_restore_from_snapshot(snap)
		return

	Act3Data.reset_act3_state()
	TurnState.start_act("A3")
	TurnState.unlock_person("p_wu", false)
	TurnState.unlock_person("p_tang", false)
	TurnState.unlock_person("p_mama", false)
	TurnState.unlock_person("p_zhou", false)
	_enter_c01_morning()


func _exit_tree() -> void:
	if JournalUI != null and JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.disconnect(_on_journal_inspect)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var bar := ColorRect.new()
	bar.color = Color(INK, 0.94)
	bar.size = Vector2(960.0, 44.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(bar)

	var line := ColorRect.new()
	line.color = Color(GOLD_DIM, 0.45)
	line.position = Vector2(0.0, 44.0)
	line.size = Vector2(960.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(line)

	_area_label = Styles.make_label("老宅东屋与堂屋", 16, PAPER, 320.0)
	_area_label.position = Vector2(20.0, 11.0)
	_hud_layer.add_child(_area_label)

	_progress_label = Styles.make_label("", 13, GOLD, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	_progress_label.position = Vector2(260.0, 13.0)
	_hud_layer.add_child(_progress_label)

	_journal_btn = Styles.make_button("手记 I", 14, 94.0, 30.0)
	_journal_btn.position = Vector2(846.0, 7.0)
	_journal_btn.focus_mode = Control.FOCUS_NONE
	_journal_btn.pressed.connect(func() -> void:
		if _can_open_shortcut():
			JournalUI.open()
	)
	_hud_layer.add_child(_journal_btn)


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
	return not switching and stage != Act3Data.STAGE_DONE and dialogue.is_empty() and not choice_active and active_overlay == null and _factory_blackout < 0.05


func _refresh_hud() -> void:
	if _hud_layer != null:
		_hud_layer.visible = stage != Act3Data.STAGE_DONE and _factory_blackout < 0.5
	TurnState.set_flag(Act3Data.FLAG_STAGE, stage)
	TurnState.set_flag(Act3Data.FLAG_OBJECTIVE, objective())
	_area_label.text = AREA_NAMES[area]
	_progress_label.text = _stage_title()


func _stage_title() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING:
			return "C01 · 老钟报时与居家试修"
		Act3Data.STAGE_C01_STREET:
			return "C01 · 清晨走往街尾修理铺"
		Act3Data.STAGE_C01_SHOP_WAIT:
			return "C01 · 修理铺等修磁带机"
		Act3Data.STAGE_C02_REPAIR:
			return "C02 · 工作台排查滤波电容"
		Act3Data.STAGE_C02_TANG:
			return "C02 · 唐棠到访与两遍洗杯"
		Act3Data.STAGE_C03_FAREWELL:
			return "C03 · 没说再见的告别"
		Act3Data.STAGE_C04_DREAM:
			return "C04 · 吴长庚的梦"
		Act3Data.STAGE_C05_COPIED_TAPE:
			return "C05 · 磁带里的约定"
		Act3Data.STAGE_C05_EXTERIOR:
			return "C05 · 街尾修理店外路口"
		Act3Data.STAGE_E01_HOME_NIGHT:
			return "E01 · 最后一夜的电话与旧表"
		Act3Data.STAGE_E02_DAWN_LEAVE:
			return "E02 · 清晨门槛别母"
		Act3Data.STAGE_E03_FACTORY:
			return "E02 · 狼城罐头厂工位"
	return "全剧终"


func _save_checkpoint(summary: String) -> void:
	var refl_copy: Array = []
	for k: String in watched_reflections:
		refl_copy.append(k)
	TurnState.save_progress("res://act3/act3.tscn", summary, {
		"area": area,
		"stage": stage,
		"px": player.x,
		"py": player.y,
		"mama_present": mama_present,
		"trial_repair_done": trial_repair_done,
		"recorder_taken": recorder_taken,
		"zhou_morning_seen": zhou_morning_seen,
		"worktable_photo_seen": worktable_photo_seen,
		"counter_deck_seen": counter_deck_seen,
		"tape_spotted": tape_spotted,
		"c01_ready_to_leave": c01_ready_to_leave,
		"repair_solved": repair_solved,
		"car_present": car_present,
		"tang_present": tang_present,
		"tang_seated": tang_seated,
		"tang_holding_deck": tang_holding_deck,
		"stool_wiped": stool_wiped,
		"water_placed": water_placed,
		"c03_album_done": c03_album_done,
		"tape_locked": tape_locked,
		"drawer_locked": drawer_locked,
		"drawer_ajar": drawer_ajar,
		"bike_bell_cue": bike_bell_cue,
		"dream_road_spoken": dream_road_spoken,
		"c04_montage_done": c04_montage_done,
		"montage_active": montage_active,
		"tape_rewound": tape_rewound,
		"c05_entered_shop": c05_entered_shop,
		"c05_copied_rewound": c05_copied_rewound,
		"c05_ext_scooter_seen": c05_ext_scooter_seen,
		"c05_ext_phone_lit": c05_ext_phone_lit,
		"c05_ext_tape_handed": c05_ext_tape_handed,
		"c05_ext_tang_present": c05_ext_tang_present,
		"c05_ext_farewell_done": c05_ext_farewell_done,
		"mama_call_heard": mama_call_heard,
		"watch_decided": watch_decided,
		"watched_reflections": refl_copy,
		"is_dawn_leave": is_dawn_leave,
		"eggs_given": eggs_given,
		"obs_belt_seen": obs_belt_seen,
		"obs_pineapple_seen": obs_pineapple_seen,
		"factory_cans": factory_cans,
	})


func _kill_active_tweens() -> void:
	if _c05_exit_tween != null and is_instance_valid(_c05_exit_tween):
		_c05_exit_tween.kill()
	_c05_exit_tween = null
	if _factory_end_tween != null and is_instance_valid(_factory_end_tween):
		_factory_end_tween.kill()
	_factory_end_tween = null
	_bike_bell_timer = null


func _reset_anim_vars() -> void:
	_kill_active_tweens()
	car_slide_t = 1.0 if car_present else 0.0
	car_depart_t = 0.0
	_car_departing = false
	bell_swing_t = 0.0
	tang_walk_t = 1.0 if tang_present else 0.0
	wu_wipe_rinse_t = 0.0
	wu_at_door = false
	tang_road_state = 2 if dream_road_spoken else 0
	tang_walk_away_t = 1.0 if dream_road_spoken else 0.0
	mama_door_dark = mama_call_heard
	mama_waving = eggs_given
	bus_departing = false
	bus_drive_t = 0.0
	stamper_hit_t = 0.0
	e03_cinema_hold_t = 0.0
	_e03_cinema_active = false
	_factory_blackout = 0.0
	_pip_mode = ""
	_pip_t = 0.0
	_dialogue_zoom = 1.0
	_dlg_bar_t = 0.0
	_trans_fx_mode = ""
	_trans_fx_t = 0.0
	_curtain_age = -1.0


func _show_curtain(tag: String, title: String, sub: String) -> void:
	_curtain_tag = tag
	_curtain_title = title
	_curtain_sub = sub
	_curtain_age = 0.0


func _restore_from_snapshot(snap: Dictionary) -> void:
	area = clampi(int(snap.get("area", 0)), 0, AREA_SIZES.size() - 1)
	stage = str(snap.get("stage", Act3Data.STAGE_C01_MORNING))
	player = Vector2(float(snap.get("px", 310.0)), float(snap.get("py", 392.0)))
	mama_present = bool(snap.get("mama_present", stage == Act3Data.STAGE_C01_MORNING))
	trial_repair_done = bool(snap.get("trial_repair_done", false))
	recorder_taken = bool(snap.get("recorder_taken", false))
	zhou_morning_seen = bool(snap.get("zhou_morning_seen", false))
	worktable_photo_seen = bool(snap.get("worktable_photo_seen", false))
	counter_deck_seen = bool(snap.get("counter_deck_seen", false))
	tape_spotted = bool(snap.get("tape_spotted", false))
	c01_ready_to_leave = bool(snap.get("c01_ready_to_leave", false))
	repair_solved = bool(snap.get("repair_solved", false))
	car_present = bool(snap.get("car_present", false))
	tang_present = bool(snap.get("tang_present", false))
	tang_seated = bool(snap.get("tang_seated", false))
	tang_holding_deck = bool(snap.get("tang_holding_deck", false))
	stool_wiped = bool(snap.get("stool_wiped", false))
	water_placed = bool(snap.get("water_placed", false))
	c03_album_done = bool(snap.get("c03_album_done", false))
	tape_locked = bool(snap.get("tape_locked", false))
	drawer_locked = bool(snap.get("drawer_locked", tape_locked))
	drawer_ajar = bool(snap.get("drawer_ajar", not tape_locked and not car_present))
	bike_bell_cue = bool(snap.get("bike_bell_cue", false))
	dream_road_spoken = bool(snap.get("dream_road_spoken", false))
	c04_montage_done = bool(snap.get("c04_montage_done", false))
	montage_active = bool(snap.get("montage_active", false))
	tape_rewound = bool(snap.get("tape_rewound", false))
	c05_entered_shop = bool(snap.get("c05_entered_shop", stage == Act3Data.STAGE_C05_COPIED_TAPE and area == 2))
	c05_copied_rewound = bool(snap.get("c05_copied_rewound", false))
	c05_ext_scooter_pos = Vector2(288.0, 366.0)
	c05_ext_scooter_seen = bool(snap.get("c05_ext_scooter_seen", false))
	c05_ext_phone_lit = bool(snap.get("c05_ext_phone_lit", false))
	c05_ext_tape_handed = bool(snap.get("c05_ext_tape_handed", false))
	c05_ext_tang_present = bool(snap.get("c05_ext_tang_present", true))
	c05_ext_closing_ride = false
	c05_ext_ride_t = 0.0
	c05_ext_car_exit_t = 0.0
	c05_ext_farewell_done = bool(snap.get("c05_ext_farewell_done", false))
	mama_call_heard = bool(snap.get("mama_call_heard", false))
	watch_decided = bool(snap.get("watch_decided", false))
	watched_reflections.clear()
	var raw_refl: Variant = snap.get("watched_reflections", [])
	if raw_refl is Array:
		var refl_arr: Array = raw_refl as Array
		for rk in refl_arr:
			watched_reflections.append(str(rk))
	is_dawn_leave = bool(snap.get("is_dawn_leave", false))
	eggs_given = bool(snap.get("eggs_given", false))
	obs_belt_seen = bool(snap.get("obs_belt_seen", false))
	obs_pineapple_seen = bool(snap.get("obs_pineapple_seen", false))
	factory_cans = int(snap.get("factory_cans", 0))
	if area in [4, 5]:
		TurnState.current_act = "ending"
	else:
		TurnState.current_act = "A3"
	_reset_anim_vars()
	camera_center = _camera_target()
	world.scale = Vector2.ONE
	world.position = Vector2(480.0, 270.0) - camera_center
	_refresh_hud()


func _enter_c01_morning() -> void:
	area = 0
	stage = Act3Data.STAGE_C01_MORNING
	TurnState.current_act = "A3"
	mama_present = true
	trial_repair_done = false
	recorder_taken = false
	player = Vector2(310.0, 392.0)
	_reset_anim_vars()
	camera_center = Vector2(480.0, 270.0)
	world.scale = Vector2.ONE
	world.position = Vector2(480.0, 270.0) - camera_center
	_refresh_hud()
	_play_sfx("bell_door", -18.0, 0.72)
	_show_curtain("第 三 幕", "街尾修理店", "清晨老钟报时 · 妈妈想修的旧磁带机")
	var opening_lines: Array = Act3Data.DLG_C01_CLOCK_WAKE.duplicate(true)
	opening_lines.append_array(Act3Data.DLG_C01_MAMA_ASK)
	speak(opening_lines, func() -> void:
		announce("先用家里工具箱或东屋柜子试修一下这台旧磁带机。")
		_refresh_hud()
		_save_checkpoint("第三幕 · 清晨老宅")
	)


func _transition_to(target_area: int, spawn: Vector2, after: Callable = Callable(), fx_mode: String = "") -> void:
	if switching:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	if not fx_mode.is_empty():
		_trans_fx_mode = fx_mode
		_trans_fx_t = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(self, "fade", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		area = clampi(target_area, 0, AREA_SIZES.size() - 1)
		player = spawn
		_dialogue_zoom = 1.0
		world.scale = Vector2.ONE
		camera_center = _camera_target()
		world.position = Vector2(480.0, 270.0) - camera_center
		_refresh_hud()
		if after.is_valid():
			after.call()
	)
	tw.tween_property(self, "fade", 0.0, 0.24)
	tw.tween_callback(func() -> void:
		switching = false
	)


func current_points() -> Dictionary:
	var pts: Dictionary = {}
	match area:
		0:
			if stage == Act3Data.STAGE_C01_MORNING:
				if mama_present:
					pts["mama_morning"] = [Vector2(414.0, 300.0), "听妈妈说说这台旧磁带机"]
				pts["toolbox"] = [Vector2(616.0, 286.0), "用家里工具箱试修磁带机" if not trial_repair_done else "工具箱（缺备件修不好）"]
				pts["east_cab"] = [Vector2(726.0, 294.0), "拆试东屋桌上的旧磁带机" if not trial_repair_done else "东屋柜子（已收好磁带机）"]
				pts["leave_home"] = [Vector2(186.0, 434.0), "带磁带机出门去街尾吴叔修理铺"]
			else:
				pts["east_cab"] = [Vector2(726.0, 294.0), "再看一眼天花板裂纹与空柜"]
				pts["leave_home"] = [Vector2(186.0, 434.0), "天亮了 · 去街尾吴叔修理铺取录音机"]
		1:
			pts["zhou_morning"] = [Vector2(268.0, 298.0), "看路边捋纸壳的老周"]
			pts["playground_morning"] = [Vector2(930.0, 294.0), "望向旧游乐园围栏内"]
			pts["wu_shop_door"] = [Vector2(1422.0, 296.0), "进街尾吴叔修理铺"]
			pts["back_home"] = [Vector2(84.0, 356.0), "← 回老宅"]
		2:
			if stage == Act3Data.STAGE_C01_SHOP_WAIT:
				pts["worktable_photo"] = [Vector2(345.0, 302.0), "看工作台压着的泛黄夏日合照"]
				pts["wu_bench"] = [Vector2(490.0, 314.0), "看看吴叔台面上的备机电路" if not repair_solved else "修好的备机电路"]
				pts["counter_deck"] = [Vector2(614.0, 304.0), "看柜台擦得很新的磁带录音机"]
				pts["shelf_tape"] = [Vector2(200.0, 304.0), "查看积灰货架角落的干净磁带" if not tape_spotted else "再看「给阿棠」磁带"]
				pts["leave_shop_c01"] = [Vector2(180.0, 444.0), "起身离开修理铺（后天来取）" if c01_ready_to_leave else "出修理铺门"]
			elif stage == Act3Data.STAGE_C02_REPAIR:
				pts["shelf_tape"] = [Vector2(200.0, 304.0), "翻看「给阿棠」磁带"]
				pts["wu_bench"] = [Vector2(490.0, 314.0), "坐到小马扎前帮吴叔排查电路" if not repair_solved else "修好的工作台"]
			elif stage == Act3Data.STAGE_C02_TANG:
				pts["tang_spot"] = [Vector2(366.0, 360.0), "让开小马扎给刚进门的唐棠"]
			elif stage == Act3Data.STAGE_C03_FAREWELL:
				if not c03_album_done:
					pts["tang_spot"] = [Vector2(366.0, 360.0), "陪唐棠看搬家清单与手机相册"]
				elif not tape_locked:
					pts["shop_window"] = [Vector2(490.0, 294.0), "隔着店窗看唐棠儿子把录音机放进后备箱"]
				pts["shelf_tape"] = [Vector2(200.0, 304.0), "柜台底锁定抽屉" if tape_locked else "看货架上的「给阿棠」磁带"]
				pts["leave_shop"] = [Vector2(180.0, 444.0), "离开修理铺回老宅休息" if tape_locked else "出修理铺门"]
			elif stage == Act3Data.STAGE_C05_COPIED_TAPE:
				pts["worktable_photo"] = [Vector2(345.0, 302.0), "看工作台压着的泛黄夏日合照"]
				if not c05_copied_rewound:
					pts["shelf_tape"] = [Vector2(200.0, 304.0), "取出「给阿棠」复制磁带放入录音机"]
					pts["counter_deck"] = [Vector2(614.0, 304.0), "把复制好的磁带放入修好录音机倒带"]
				else:
					pts["exit_c05_shop"] = [Vector2(180.0, 444.0), "走出修理铺外路口"]
		3:
			pts["classroom_tang"] = [Vector2(318.0, 362.0), "傍晚教室前（发嗡日光灯与附加题两解）"]
			pts["dirt_road"] = [Vector2(704.0, 366.0), "夏末田埂土路（抬头看她 / 低头沿田边走）" if not dream_road_spoken else "青灰土路尽头"]
			if montage_active:
				pts["montage_desk"] = [Vector2(1229.0, 344.0), "厚信 · 收音机与拆装的旧录音机"]
		4:
			if not is_dawn_leave:
				pts["mama_door"] = [Vector2(734.0, 286.0), "听妈房门里的低声电话" if not mama_call_heard else "虚掩的房门"]
				if mama_call_heard:
					pts["moon_watch"] = [Vector2(270.0, 360.0), "回到床上 · 在月光下掏出旧手表"]
			else:
				pts["mama_threshold"] = [Vector2(240.0, 326.0), "和追出门的妈妈说声「妈，我走了」"]
				if eggs_given:
					pts["bus_leave"] = [Vector2(802.0, 336.0), "走到巷口上中巴车回狼城"]
		5:
			pts["obs_belt"] = [Vector2(220.0, 354.0), "看传送带黄标签与隔壁新工牌"]
			pts["finish_shift"] = [Vector2(380.0, 354.0), "完成手头这一罐贴标封口"]
			pts["obs_pineapple"] = [Vector2(780.0, 396.0), "看退货区铁桶里堆成山的过期凤梨罐头"]
		6:
			if not c05_ext_farewell_done and not c05_ext_closing_ride:
				pts["ext_scooter"] = [Vector2(310.0, 392.0), "看停在路口的蓝电动车（吴长庚原地止步）"]
				pts["ext_farewell"] = [Vector2(468.0, 404.0), "告别唐棠（把复制的磁带递给她）"]
				pts["ext_phone"] = [Vector2(612.0, 408.0), "看唐棠举起手机展示近期生活照"]
	return pts


func get_interactable_pos(id: String) -> Vector2:
	var pts: Dictionary = current_points()
	if pts.has(id):
		var entry: Array = pts[id] as Array
		return entry[0] as Vector2
	return Vector2.ZERO


func nearby() -> String:
	var pts: Dictionary = current_points()
	var best_id: String = ""
	var best_d: float = 82.0
	for k in pts.keys():
		var entry: Array = pts[k] as Array
		var d: float = player.distance_to(entry[0] as Vector2)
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
			bounds = Rect2(108.0, 268.0, 744.0, 214.0)
		1:
			bounds = Rect2(44.0, 276.0, 1592.0, 230.0)
		2:
			bounds = Rect2(108.0, 286.0, 744.0, 198.0)
		3:
			bounds = Rect2(80.0, 260.0, 1320.0, 204.0)
		4:
			if is_dawn_leave:
				bounds = Rect2(108.0, 294.0, 744.0, 188.0)
			else:
				bounds = Rect2(108.0, 268.0, 744.0, 214.0)
		5:
			bounds = Rect2(90.0, 338.0, 780.0, 152.0)
		6:
			bounds = Rect2(72.0, 296.0, 816.0, 196.0)
			blocks = [Rect2(648.0, 344.0, 200.0, 48.0)]
		_:
			bounds = Rect2(108.0, 268.0, 744.0, 214.0)
	var f: Rect2 = foot_rect(point)
	if not bounds.encloses(f):
		return false
	for b_var in blocks:
		if b_var is Rect2 and (b_var as Rect2).intersects(f):
			return false
	return true


func interact(id: String) -> void:
	if dialogue.size() > 0 or active_overlay != null or choice_active or switching or _factory_blackout > 0.05 or (c05_ext_closing_ride and area == 6):
		return
	velocity = Vector2.ZERO
	moving = false
	match id:
		"mama_morning":
			if not trial_repair_done:
				speak([["妈妈", "这台旧磁带机放桌上呢。你先拿家里工具箱拆开试试，修不好再去街尾吴叔店里。"]])
			else:
				speak([["妈妈", "家里没备件也正常，快带上机器去街尾吴叔修理铺看看吧。"]])
		"toolbox", "east_cab":
			if stage == Act3Data.STAGE_C01_MORNING:
				if not trial_repair_done:
					_open_trial_repair_puzzle()
				else:
					announce("家里简易套件缺备用元件修不好，带上旧磁带机从左侧门口去街尾吴叔修理铺。")
			else:
				announce("天花板那道干河似的裂纹还在，再没睡着。去街尾吴叔修理铺吧。")
		"leave_home":
			if stage == Act3Data.STAGE_C01_MORNING:
				if not trial_repair_done or not recorder_taken:
					announce("先用家里工具箱试修一下这台旧磁带机再出门吧。")
					return
				_transition_to(1, Vector2(100.0, 366.0), func() -> void:
					stage = Act3Data.STAGE_C01_STREET
					_refresh_hud()
					announce("沿着晨光老街往东走，街尾就是吴叔修理铺。")
					_save_checkpoint("第三幕 · 老街清晨")
				)
			else:
				_transition_to(1, Vector2(100.0, 366.0), func() -> void:
					_refresh_hud()
					announce("天亮了，沿老街去街尾吴叔修理铺取回录音机。")
				)
		"zhou_morning":
			zhou_morning_seen = true
			speak(Act3Data.DLG_C01_ZHOU_MORNING)
		"playground_morning":
			announce("旧游乐园路灯还在泛白的天色里昏黄微亮，空秋千在晨风里轻轻一晃。")
		"back_home":
			_transition_to(0, Vector2(204.0, 412.0))
		"wu_shop_door", "enter_shop":
			_play_sfx("bell_door", -15.0)
			if stage == Act3Data.STAGE_C05_COPIED_TAPE and not c05_entered_shop:
				_enter_c05_shop_with_transition()
			else:
				_transition_to(2, Vector2(210.0, 410.0), func() -> void:
					stage = Act3Data.STAGE_C01_SHOP_WAIT
					bell_swing_t = 1.0
					bike_bell_cue = false
					drawer_ajar = true
					c01_ready_to_leave = false
					TurnState.unlock_person("p_wu", true)
					_refresh_hud()
					speak(Act3Data.DLG_C01_WU_OPEN, func() -> void:
						announce("等待吴叔拆机时，可查看工作台合照、柜台录音机与货架角落的磁带。")
						_save_checkpoint("第三幕 · 修理铺等修机")
					)
				)
		"worktable_photo":
			worktable_photo_seen = true
			speak(Act3Data.DLG_C01_WORKTABLE_PHOTO)
		"counter_deck":
			if stage == Act3Data.STAGE_C05_COPIED_TAPE and not c05_copied_rewound:
				_start_c05_copied_tape_rewind()
			else:
				counter_deck_seen = true
				speak(Act3Data.DLG_C01_COUNTER_DECK)
		"shelf_tape", "tape_rack":
			if stage == Act3Data.STAGE_C01_SHOP_WAIT:
				if not tape_spotted:
					_present_c01_tape_choice()
				else:
					_open_viewer("tape")
			elif stage == Act3Data.STAGE_C05_COPIED_TAPE and not c05_copied_rewound:
				_start_c05_copied_tape_rewind()
			elif tape_locked:
				announce("写着「%s」的磁带，已经锁在柜台最底下抽屉里。" % Act3Data.TAPE_LABEL)
			else:
				_open_viewer("tape")
		"wu_bench":
			if not repair_solved:
				_open_repair_puzzle()
			else:
				announce("换过滤波电容 C3 的电路板放在旧报纸上，指示灯平稳亮着。")
		"leave_shop_c01":
			if not c01_ready_to_leave:
				announce("吴叔还在拆磁带机，等待期间先看看工作台合照、柜台录音机和角落那盘干净磁带。")
				return
			bike_bell_cue = false
			car_present = true
			car_slide_t = 0.0
			_play_sfx("car_hum", -11.0, 0.95)
			var car_line: Array = [Act3Data.DLG_C01_BIKE_WAIT[3]]
			speak(car_line, _start_c02_tang)
		"tang_spot":
			if stage == Act3Data.STAGE_C02_TANG:
				_start_c02_tang()
			elif stage == Act3Data.STAGE_C03_FAREWELL and not c03_album_done:
				_open_tang_checklist_then_album()
		"shop_window":
			if stage == Act3Data.STAGE_C03_FAREWELL and c03_album_done and not tape_locked:
				_play_c03_son_trunk_and_hide()
		"leave_shop":
			if not tape_locked:
				announce("先陪唐棠核对完清单与照片、看着门外轿车离开后再回老宅吧。")
				return
			var on_enter_dream: Callable = func() -> void:
				stage = Act3Data.STAGE_C04_DREAM
				tang_road_state = 0
				tang_walk_away_t = 0.0
				montage_active = false
				dream_road_spoken = false
				c04_montage_done = false
				_refresh_hud()
				_show_curtain("第 三 幕 · 梦", "吴长庚的梦", "傍晚教室日光灯 · 附加题两解 · 青灰土路")
				speak(Act3Data.DLG_C04_CLASSROOM, func() -> void:
					announce("沿夏末暮色里的田埂土路往前走，面对当年那个路口。")
					_refresh_hud()
				)
				_save_checkpoint("第三幕 · 吴长庚的梦")
			_transition_to(3, Vector2(220.0, 360.0), on_enter_dream, "dream_in")
		"classroom_tang":
			speak(Act3Data.DLG_C04_CLASSROOM)
		"dirt_road":
			if not dream_road_spoken:
				_present_c04_dirt_road_choice()
			elif not c04_montage_done:
				_start_c04_montage()
			else:
				announce("蛙声里，她早已转身走上了前头。")
		"montage_desk", "tape_deck":
			if not dream_road_spoken:
				announce("先走上中间的青灰土路，听清当年卡在喉咙口的那句话。")
			elif not c04_montage_done:
				_start_c04_montage()
			else:
				_wake_from_c04_to_area0()
		"exit_c05_shop":
			if not c05_copied_rewound:
				announce("先把「给阿棠」这盘复制磁带放进修好的录音机倒带听一听。")
				return
			_enter_c05_exterior()
		"ext_scooter":
			c05_ext_scooter_seen = true
			speak(Act3Data.DLG_C05_EXT_SCOOTER)
		"ext_phone":
			c05_ext_phone_lit = true
			speak(Act3Data.DLG_C05_EXT_PHONE)
		"ext_farewell":
			if not c05_ext_farewell_done:
				_play_c05_ext_farewell()
		"mama_door":
			if not mama_call_heard:
				mama_call_heard = true
				TurnState.set_flag(Act3Data.FLAG_MAMA_CALL_HEARD, true)
				_play_sfx("phone_muffled", -12.0)
				var phone_done: Callable = func() -> void:
					mama_door_dark = true
					_refresh_hud()
					announce("回到黑黢黢的房间床上，月光下掏出兜里的旧手表看一看。")
					_save_checkpoint("尾声 · 听见门后电话")
				var phone_hooks: Dictionary = {}
				phone_hooks[0] = func() -> void:
					mama_door_dark = false
					_pip_mode = "mama_phone"
					_pip_t = 0.0
				phone_hooks[1] = func() -> void:
					_pip_mode = "mama_phone"
				phone_hooks[2] = func() -> void:
					_pip_mode = "mama_phone"
				phone_hooks[3] = func() -> void:
					_pip_mode = ""
					mama_door_dark = true
				speak(Act3Data.DLG_E01_PACK_AND_PHONE, phone_done, phone_hooks)
			else:
				announce("屋里没声了，妈妈侧身睡下。")
		"moon_watch":
			if not watch_decided:
				_open_watch_moon_viewer()
			else:
				announce("明天一早要离开老镇。")
		"mama_threshold":
			if not eggs_given:
				eggs_given = true
				TurnState.set_flag(Act3Data.FLAG_LEFT_HOME, true)
				TurnState.unlock_item("e_mama_eggs")
				_fly_item("e_mama_eggs", Vector2(236.0, 270.0))
				var dawn_done: Callable = func() -> void:
					mama_waving = true
					bus_departing = false
					bus_drive_t = 0.0
					_refresh_hud()
					announce("沿巷口走上开往狼城的中巴车。")
					_save_checkpoint("尾声 · 门槛别母")
				var dawn_hooks: Dictionary = {}
				dawn_hooks[0] = func() -> void:
					mama_waving = false
					_pip_mode = "mama_eggs"
					_pip_t = 0.0
				dawn_hooks[1] = func() -> void:
					_pip_mode = ""
				dawn_hooks[2] = func() -> void:
					_pip_mode = ""
				dawn_hooks[3] = func() -> void:
					mama_waving = true
					bus_departing = true
					bus_drive_t = 0.0
					_play_sfx("car_hum", -14.0, 0.85)
				speak(Act3Data.DLG_E02_DAWN_LEAVE, dawn_done, dawn_hooks)
			else:
				announce("妈妈还站在门槛边朝巷口挥着手。")
		"bus_leave":
			if not eggs_given:
				announce("回头和追出来的妈妈说一声「妈，我走了」再上车吧。")
				return
			bus_departing = true
			bus_drive_t = 0.0
			_play_sfx("car_hum", -14.0, 0.88)
			var win_hooks: Dictionary = {}
			win_hooks[0] = func() -> void:
				_pip_mode = "e02_window_blend"
				_pip_t = 0.0
			speak(Act3Data.DLG_E02_WINDOW_TRANSITION, func() -> void:
				var on_enter_factory: Callable = func() -> void:
					bus_departing = false
					bus_drive_t = 0.0
					stage = Act3Data.STAGE_E03_FACTORY
					TurnState.current_act = "ending"
					_refresh_hud()
					_show_curtain("尾 声 · 狼城", "罐头厂工位", "隔壁换了工牌 · 过期凤梨罐头")
					announce("回到城里的罐头厂工位：可看看传送带、过期凤梨桶，或完成当前这罐贴标。")
					_save_checkpoint("尾声 · 狼城罐头厂")
				_transition_to(5, Vector2(210.0, 412.0), on_enter_factory, "factory_wipe")
			, win_hooks)
		"obs_belt":
			obs_belt_seen = true
			var belt_hooks: Dictionary = {}
			belt_hooks[1] = func() -> void:
				_pip_mode = "badge_109"
				_pip_t = 0.0
			speak(Act3Data.DLG_E02_OBS_LINE, Callable(), belt_hooks)
		"obs_pineapple", "can_pile":
			obs_pineapple_seen = true
			TurnState.unlock_item("e_pineapple_can")
			_fly_item("e_pineapple_can", Vector2(780.0, 340.0))
			_play_sfx("can_clang", -13.0, 0.96)
			var pine_hooks: Dictionary = {}
			pine_hooks[0] = func() -> void:
				_pip_mode = "pineapple_cans"
				_pip_t = 0.0
			speak(Act3Data.DLG_E02_OBS_PINEAPPLE, Callable(), pine_hooks)
		"finish_shift", "workstation":
			_complete_factory_shift()


# ------------------------------------------------------------------ C01 居家试修与店里分支
func _open_trial_repair_puzzle() -> void:
	var p: TrialRepairPuzzle = TrialRepairPuzzle.new()
	_set_overlay(p)
	p.finished.connect(func() -> void:
		_close_overlay()
		trial_repair_done = true
		recorder_taken = true
		TurnState.set_flag(Act3Data.FLAG_TRIAL_REPAIR_DONE, true)
		TurnState.set_flag(Act3Data.FLAG_RECORDER_TAKEN, true)
		TurnState.unlock_item("e_recorder")
		_play_sfx("tape_click", -14.0)
		_fly_item("e_recorder", Vector2(680.0, 230.0))
		speak(Act3Data.DLG_C01_TRIAL_FAIL_NOTE, func() -> void:
			_refresh_hud()
			announce("家里工具不够，带上旧磁带机出门去街尾吴叔修理铺。")
			_save_checkpoint("第三幕 · 居家试修未果")
		)
	)
	p.closed.connect(_close_overlay)


func _present_c01_tape_choice() -> void:
	var c0: Dictionary = Act3Data.C01_TAPE_CHOICES[0] as Dictionary
	var c1: Dictionary = Act3Data.C01_TAPE_CHOICES[1] as Dictionary
	var prompt: String = "积灰的角落货架上，唯独这一盘擦得较干净，白胶布脊上写着：「%s」。" % Act3Data.TAPE_LABEL
	present_choices(prompt, [
		{"text": str(c0.get("label", "")), "cb": _on_c01_tape_choice_a},
		{"text": str(c1.get("label", "")), "cb": _on_c01_tape_choice_b},
	])


func _on_c01_tape_choice_a() -> void:
	tape_spotted = true
	TurnState.set_flag(Act3Data.FLAG_TAPE_SPOTTED, true)
	TurnState.set_flag(Act3Data.FLAG_SHOP_TAPE_BRANCH, "ask")
	TurnState.unlock_item("e_tape_atang")
	_fly_item("e_tape_atang", Vector2(200.0, 146.0))
	_play_sfx("tape_click", -15.0)
	speak(Act3Data.DLG_C01_TAPE_A, _play_c01_bike_wait)


func _on_c01_tape_choice_b() -> void:
	tape_spotted = true
	TurnState.set_flag(Act3Data.FLAG_TAPE_SPOTTED, true)
	TurnState.set_flag(Act3Data.FLAG_SHOP_TAPE_BRANCH, "quiet")
	TurnState.unlock_item("e_tape_atang")
	_fly_item("e_tape_atang", Vector2(200.0, 146.0))
	_play_sfx("tape_click", -15.0)
	speak(Act3Data.DLG_C01_TAPE_B, _play_c01_bike_wait)


func _play_bike_bell_twice() -> void:
	_play_sfx("bell_door", -15.0, 1.65)
	_bike_bell_timer = get_tree().create_timer(0.24)
	_bike_bell_timer.timeout.connect(func() -> void:
		if is_inside_tree():
			_play_sfx("bell_door", -15.0, 1.78)
	)


func _play_c01_bike_wait() -> void:
	var wait_lines: Array = Act3Data.DLG_C01_BIKE_WAIT.slice(0, 3)
	var wait_hooks: Dictionary = {}
	wait_hooks[0] = func() -> void:
		bike_bell_cue = true
		_pip_mode = "bell_tape"
		_pip_t = 0.0
	wait_hooks[1] = func() -> void:
		bike_bell_cue = true
		_pip_mode = "bell_tape"
		_play_bike_bell_twice()
	wait_hooks[2] = func() -> void:
		_pip_mode = ""
	speak(wait_lines, func() -> void:
		c01_ready_to_leave = true
		_refresh_hud()
		announce("适配零件没有现货，后天再来取录音机。走近店门离开吧。")
		_save_checkpoint("第三幕 · 后天再取录音机")
	, wait_hooks)


# ------------------------------------------------------------------ C02 & C03 修理台、唐棠到访与告别
func _open_repair_puzzle() -> void:
	var p: Control = RepairPuzzle.new()
	_set_overlay(p)
	p.solved.connect(func() -> void:
		_close_overlay()
		repair_solved = true
		TurnState.set_flag(Act3Data.FLAG_REPAIR_SOLVED, true)
		if stage == Act3Data.STAGE_C02_REPAIR:
			_play_c02_repair_to_tang_arrival()
		else:
			announce("滤波电容 C3 换稳了——备机主板的故障先顺手排除了。")
			_refresh_hud()
	)
	p.closed.connect(_close_overlay)


func _play_c02_repair_to_tang_arrival() -> void:
	_play_sfx("car_hum", -11.0)
	car_present = true
	tang_present = true
	tang_seated = false
	stool_wiped = false
	water_placed = false
	car_slide_t = 0.0
	tang_walk_t = 0.0
	bell_swing_t = 1.0
	stage = Act3Data.STAGE_C02_TANG
	TurnState.set_flag(Act3Data.FLAG_TANG_VISITED, true)
	TurnState.unlock_person("p_tang", true)
	_refresh_hud()
	var arr_done: Callable = func() -> void:
		_enter_c03_after_wu_brings_deck()
	var arr_hooks: Dictionary = {}
	arr_hooks[0] = func() -> void:
		_pip_mode = ""
	arr_hooks[1] = func() -> void:
		bell_swing_t = maxf(bell_swing_t, 0.85)
		_play_sfx("bell_door", -16.0, 1.08)
		_pip_mode = ""
	arr_hooks[2] = func() -> void:
		_pip_mode = "wu_freeze"
		_pip_t = 0.0
	arr_hooks[3] = func() -> void:
		_pip_mode = ""
	arr_hooks[4] = func() -> void:
		stool_wiped = true
		water_placed = true
		tang_seated = true
		wu_wipe_rinse_t = 1.0
		_play_sfx("water_rinse", -16.0)
	arr_hooks[5] = func() -> void:
		_pip_mode = ""
	arr_hooks[6] = func() -> void:
		_pip_mode = "wu_hands"
		_pip_t = 0.0
	speak(Act3Data.DLG_C02_TANG_ARRIVAL, arr_done, arr_hooks)


func _start_c02_tang() -> void:
	stage = Act3Data.STAGE_C02_TANG
	TurnState.set_flag(Act3Data.FLAG_TANG_VISITED, true)
	TurnState.unlock_person("p_tang", true)
	car_present = true
	tang_present = true
	tang_seated = false
	tang_holding_deck = false
	stool_wiped = false
	water_placed = false
	bike_bell_cue = false
	car_slide_t = 0.0
	tang_walk_t = 0.0
	bell_swing_t = 1.0
	_play_sfx("bell_door", -15.0, 1.08)
	_refresh_hud()

	var part1: Array = Act3Data.DLG_C02_TANG_VISIT.slice(0, 3)
	var hooks1: Dictionary = {}
	hooks1[1] = func() -> void:
		_pip_mode = "wu_freeze"
		_pip_t = 0.0
	hooks1[2] = func() -> void:
		_pip_mode = ""
	speak(part1, _present_c02_stool_choice, hooks1)


func _present_c02_stool_choice() -> void:
	present_choices("吴叔连声招呼唐棠坐下，你正坐在墙角那个磨发白的小马扎上：", [
		{"text": "让开小马扎", "cb": _on_c02_stool_yield},
		{"text": "起身把小马扎往唐棠那边挪近些", "cb": _on_c02_stool_yield},
	])


func _on_c02_stool_yield() -> void:
	if player.distance_to(Vector2(366.0, 332.0)) < 96.0:
		player = Vector2(266.0, 372.0)
		direction = 2
	var part2: Array = Act3Data.DLG_C02_TANG_VISIT.slice(3, 7)
	var hooks2: Dictionary = {}
	hooks2[0] = func() -> void:
		stool_wiped = true
		water_placed = true
		tang_seated = true
		wu_wipe_rinse_t = 1.0
		_play_sfx("water_rinse", -16.0)
	hooks2[2] = func() -> void:
		_pip_mode = "wu_hands"
		_pip_t = 0.0
	hooks2[3] = func() -> void:
		_pip_mode = ""
	speak(part2, func() -> void:
		speak([
			["唐棠", "长庚，我那台旧磁带机……修好了吗？"],
			["旁白", "吴叔从柜台搬出那台擦得很新、提手早已断了一边的老录音机摆到桌上。"],
			["吴叔", "带走好。留、留着也好。你定。"],
		], _enter_c03_after_wu_brings_deck)
	, hooks2)


func _enter_c03_after_wu_brings_deck() -> void:
	stage = Act3Data.STAGE_C03_FAREWELL
	tang_holding_deck = true
	tang_seated = true
	stool_wiped = true
	water_placed = true
	wu_wipe_rinse_t = 0.0
	car_slide_t = 1.0
	tang_walk_t = 1.0
	c03_album_done = false
	drawer_ajar = true
	tape_locked = false
	drawer_locked = false
	_refresh_hud()
	announce("上前陪唐棠核对随车搬家清单、看看她手机里孙子的照片。")
	_save_checkpoint("第三幕 · 唐棠前来告别")


func _open_tang_checklist_then_album() -> void:
	var v: TangPropsViewer = TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode("checklist")
	TurnState.set_flag(Act3Data.FLAG_CHECKLIST_SEEN, true)
	TurnState.unlock_item("e_tang_checklist")
	var viewer_phase: String = "checklist"
	v.closed.connect(func() -> void:
		if viewer_phase == "checklist":
			viewer_phase = "phone_album"
			v.open_mode("phone_album")
			UiChrome.animate_modal_open(v, 0.14)
			TurnState.set_flag(Act3Data.FLAG_PHOTO_SEEN, true)
			TurnState.unlock_item("e_grandson_photo")
		else:
			_close_overlay()
			announce("翻完唐棠手机里的 3 张近照后再收起手机继续。")
	)
	v.album_finished.connect(func() -> void:
		_close_overlay()
		c03_album_done = true
		speak(Act3Data.DLG_C03_TAKE_RECORDER, func() -> void:
			_refresh_hud()
			announce("门外响起短促的车笛声——走近店窗前看看外面的灰蓝色轿车。")
			_save_checkpoint("第三幕 · 准备送别唐棠")
		)
	)


func _play_c03_son_trunk_and_hide() -> void:
	_play_sfx("car_hum", -10.0)
	var lines: Array = Act3Data.DLG_C03_SON_TRUNK.duplicate(true)
	lines.append_array(Act3Data.DLG_C03_DRAWER_HIDE)
	var hooks: Dictionary = {}
	hooks[0] = func() -> void:
		tang_holding_deck = false
		tang_seated = false
		_pip_mode = "son_trunk"
		_pip_t = 0.0
		_play_sfx("car_hum", -12.0, 1.12)
	hooks[1] = func() -> void:
		wu_at_door = true
		_pip_mode = "son_trunk"
	hooks[2] = func() -> void:
		_pip_mode = ""
	hooks[3] = func() -> void:
		tang_present = false
		tang_seated = false
		tang_holding_deck = false
		wu_at_door = true
		_car_departing = true
		car_depart_t = 0.0
		_play_sfx("car_hum", -11.0, 0.92)
	hooks[4] = func() -> void:
		wu_at_door = false
		tape_locked = true
		drawer_locked = true
		drawer_ajar = false
		_pip_mode = "lock_tape"
		_pip_t = 0.0
		_play_sfx("tape_click", -14.0)
	speak(lines, func() -> void:
		car_present = false
		_car_departing = false
		car_depart_t = 1.0
		tang_present = false
		tang_seated = false
		tang_holding_deck = false
		wu_at_door = false
		tape_locked = true
		drawer_locked = true
		drawer_ajar = false
		_refresh_hud()
		announce("柜台底抽屉锁上了。从店门离开回老宅睡一觉吧。")
		_save_checkpoint("第三幕 · 告别后回老宅")
	, hooks)


# ------------------------------------------------------------------ C04 吴长庚的梦
func _present_c04_dirt_road_choice() -> void:
	_play_sfx("rain_frogs", -12.0)
	present_choices("夏末暮色里的田间土路，田埂边蛙声一阵阵响着：", [
		{"text": "抬头看唐棠", "cb": _on_c04_beat_a},
		{"text": "低头沿田边走", "cb": _on_c04_beat_b},
	])


func _on_c04_beat_a() -> void:
	dream_road_spoken = true
	TurnState.set_flag(Act3Data.FLAG_DREAM_ROAD_SPOKEN, true)
	tang_road_state = 1
	var hooks_a: Dictionary = {}
	hooks_a[0] = func() -> void:
		tang_road_state = 1
	speak(Act3Data.DLG_C04_BEAT_A, _on_c04_beat_b, hooks_a)


func _on_c04_beat_b() -> void:
	dream_road_spoken = true
	TurnState.set_flag(Act3Data.FLAG_DREAM_ROAD_SPOKEN, true)
	tang_road_state = 2
	tang_walk_away_t = 0.0
	var hooks_b: Dictionary = {}
	hooks_b[2] = func() -> void:
		tang_road_state = 2
		tang_walk_away_t = 0.0
	speak(Act3Data.DLG_C04_BEAT_B, _start_c04_montage, hooks_b)


func _start_c04_montage() -> void:
	montage_active = true
	_refresh_hud()
	var montage_lines: Array = Act3Data.DLG_C04_MONTAGE.slice(0, 5)
	var montage_hooks: Dictionary = {}
	montage_hooks[0] = func() -> void:
		_pip_mode = "letter_montage"
		_pip_t = 0.0
	montage_hooks[1] = func() -> void:
		_pip_mode = "letter_montage"
	montage_hooks[2] = func() -> void:
		_pip_mode = "letter_montage"
	montage_hooks[3] = func() -> void:
		_pip_mode = ""
		tang_road_state = 2
		_play_sfx("rain_frogs", -12.0)
	montage_hooks[4] = func() -> void:
		_pip_mode = ""
	speak(montage_lines, _wake_from_c04_to_area0, montage_hooks)


func _wake_from_c04_to_area0() -> void:
	c04_montage_done = true
	var on_wake_area0: Callable = func() -> void:
		stage = Act3Data.STAGE_C05_COPIED_TAPE
		TurnState.current_act = "A3"
		c05_entered_shop = false
		mama_present = false
		trial_repair_done = true
		recorder_taken = true
		_play_sfx("bell_door", -16.0, 0.72)
		_refresh_hud()
		var wake_line: Array = [
			Act3Data.DLG_C04_MONTAGE[5],
			["旁白", "再没睡着。天快亮透，背上出门去街尾吴叔修理铺取回录音机吧。"],
		]
		speak(wake_line, func() -> void:
			_refresh_hud()
			announce("从左侧门口出门，去街尾吴叔修理铺。")
			_save_checkpoint("第三幕 · 梦醒再没睡着")
		)
	_transition_to(0, Vector2(310.0, 392.0), on_wake_area0, "wake_out")


# ------------------------------------------------------------------ C05 磁带里的约定 & 街尾修理店外路口
func _enter_c05_shop_with_transition() -> void:
	_transition_to(2, Vector2(280.0, 390.0), func() -> void:
		stage = Act3Data.STAGE_C05_COPIED_TAPE
		TurnState.current_act = "A3"
		c05_entered_shop = true
		c05_copied_rewound = false
		car_present = false
		tang_present = false
		tang_seated = false
		tang_holding_deck = false
		repair_solved = true
		tape_spotted = true
		tape_locked = false
		drawer_locked = false
		drawer_ajar = false
		bike_bell_cue = false
		wu_at_door = false
		wu_wipe_rinse_t = 0.0
		bell_swing_t = 0.85
		_refresh_hud()
		_show_curtain("第三幕 · 后天", "街尾吴叔修理铺", "静静坐着的吴长庚 · 悄悄复制的磁带")
		speak(Act3Data.DLG_C05_ENTER, func() -> void:
			_refresh_hud()
			announce("去货架或柜台取过「给阿棠」这盘复制好的磁带，放进修好的录音机听一听。")
			_save_checkpoint("第三幕 · 悄悄复制的磁带")
		)
	)


func _start_c05_copied_tape_rewind() -> void:
	speak(Act3Data.DLG_C05_TAPE_UNLOCK, _open_tape_rewind_puzzle)


func _open_tape_rewind_puzzle() -> void:
	var tp: TapeRewindPuzzle = TapeRewindPuzzle.new()
	_set_overlay(tp)
	tp.solved.connect(func() -> void:
		_close_overlay()
		c05_copied_rewound = true
		tape_rewound = true
		TurnState.set_flag(Act3Data.FLAG_TAPE_REWOUND, true)
		TurnState.set_flag(Act3Data.FLAG_C05_COPIED_REWOUND, true)
		_play_sfx("tape_click", -18.0, 0.85)
		_refresh_hud()
		var after_hooks: Dictionary = {}
		after_hooks[1] = func() -> void:
			_play_sfx("tape_click", -20.0, 0.78)
		speak(Act3Data.DLG_C05_PLAYBACK_AFTER, func() -> void:
			_refresh_hud()
			announce("从修理铺门口走出去（街尾修理店外路口）。")
			_save_checkpoint("第三幕 · 听完磁带里的约定")
		, after_hooks)
	)
	tp.closed.connect(_close_overlay)


func _enter_c05_exterior() -> void:
	var on_enter_ext: Callable = func() -> void:
		stage = Act3Data.STAGE_C05_EXTERIOR
		TurnState.current_act = "A3"
		c05_ext_scooter_pos = Vector2(288.0, 366.0)
		c05_ext_scooter_seen = false
		c05_ext_phone_lit = false
		c05_ext_tape_handed = false
		c05_ext_tang_present = true
		c05_ext_closing_ride = false
		c05_ext_ride_t = 0.0
		c05_ext_car_exit_t = 0.0
		c05_ext_farewell_done = false
		_refresh_hud()
		_show_curtain("第三幕 · 街尾路口", "街尾修理店外路口", "蓝色电动车原地止步 · 灰蓝色轿车")
		announce("可先看看路口的蓝色电动车与唐棠的手机照片，再到中间路口告别唐棠。")
		_save_checkpoint("第三幕 · 街尾修理店外路口")
	_transition_to(6, Vector2(220.0, 392.0), on_enter_ext)


func _play_c05_ext_farewell() -> void:
	var hooks: Dictionary = {}
	hooks[1] = func() -> void:
		c05_ext_tape_handed = true
		_play_sfx("tape_click", -15.0)
	hooks[6] = func() -> void:
		c05_ext_tang_present = false
		c05_ext_phone_lit = false
		_play_sfx("car_hum", -11.0, 0.90)
		_start_c05_closing_tweens()
	speak(Act3Data.DLG_C05_EXT_FAREWELL, _on_c05_ext_dialogue_done, hooks)


func _start_c05_closing_tweens() -> void:
	if _c05_exit_tween != null and is_instance_valid(_c05_exit_tween):
		_c05_exit_tween.kill()
	_c05_exit_tween = create_tween()
	_c05_exit_tween.tween_property(self, "c05_ext_car_exit_t", 1.0, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_c05_exit_tween.tween_callback(func() -> void:
		c05_ext_closing_ride = true
		c05_ext_ride_t = 0.0
	)
	_c05_exit_tween.tween_property(self, "c05_ext_ride_t", 1.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_c05_exit_tween.tween_callback(_on_c05_closing_tweens_finished)


func _on_c05_closing_tweens_finished() -> void:
	if c05_ext_farewell_done and stage == Act3Data.STAGE_C05_EXTERIOR:
		_wake_to_epilogue_night()


func _on_c05_ext_dialogue_done() -> void:
	c05_ext_farewell_done = true
	TurnState.set_flag(Act3Data.FLAG_C05_EXTERIOR_DONE, true)
	if c05_ext_ride_t >= 0.99:
		_wake_to_epilogue_night()
	elif _c05_exit_tween == null or not is_instance_valid(_c05_exit_tween):
		_start_c05_closing_tweens()


# ------------------------------------------------------------------ 尾声 E01 & E02
func _wake_to_epilogue_night() -> void:
	c05_ext_closing_ride = false
	var on_wake: Callable = func() -> void:
		stage = Act3Data.STAGE_E01_HOME_NIGHT
		TurnState.current_act = "ending"
		c05_ext_closing_ride = false
		is_dawn_leave = false
		mama_call_heard = false
		mama_door_dark = false
		watch_decided = false
		eggs_given = false
		_refresh_hud()
		_show_curtain("尾 声", "老宅最后一夜", "虚掩的房门 · 月光下的旧手表")
		announce("十一假期的最后一天夜晚。去看看妈妈虚掩的房门。")
		_save_checkpoint("尾声 · 假期最后一夜")
	_transition_to(4, Vector2(310.0, 392.0), on_wake, "wake_out")


func _open_watch_moon_viewer() -> void:
	var v: TangPropsViewer = TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode("watch_moon")
	v.watch_decided.connect(func(choice_id: String) -> void:
		watched_reflections.clear()
		for rk: String in v.viewed_reflections:
			watched_reflections.append(rk)
		var refl_store: Array = []
		for rk2: String in watched_reflections:
			refl_store.append(rk2)
		TurnState.set_flag("a3_watch_reflections", refl_store)
		_close_overlay()
		watch_decided = true
		TurnState.set_flag(Act3Data.FLAG_WATCH_DECIDED, true)
		TurnState.set_flag(Act3Data.FLAG_WATCH_CHOICE, choice_id)
		_play_sfx("tape_click", -18.0, 0.85)
		var line_txt: String = "你看着掌心这只走得很慢的旧手表很久。最终什么也没拨，只把它稳稳放回兜里。"
		if choice_id == "nudge":
			line_txt = "你试着轻拨了一下表冠，停在掌心看了一会儿，最后还是把它稳稳放回兜里。"
		speak([["旁白", line_txt]], func() -> void:
			var on_dawn: Callable = func() -> void:
				stage = Act3Data.STAGE_E02_DAWN_LEAVE
				TurnState.current_act = "ending"
				is_dawn_leave = true
				mama_waving = false
				bus_departing = false
				bus_drive_t = 0.0
				_refresh_hud()
				_show_curtain("尾 声 · 清晨", "老宅门槛别母", "热煮鸡蛋 · 开往狼城的中巴")
				announce("第二天一早。到门口和妈妈说声再见再上车。")
				_save_checkpoint("尾声 · 清晨门槛别母")
			_transition_to(4, Vector2(440.0, 344.0), on_dawn, "wake_out")
		)
	)
	v.closed.connect(_close_overlay)


func _complete_factory_shift() -> void:
	if _factory_blackout > 0.01 or stage == Act3Data.STAGE_DONE:
		return
	factory_cans += 1
	stamper_hit_t = 1.0
	_e03_cinema_active = true
	TurnState.set_flag(Act3Data.FLAG_FACTORY_DONE, true)
	TurnState.unlock_item("e_pineapple_can")
	_play_sfx("can_clang", -14.0, 1.0)
	_refresh_hud()

	if _factory_end_tween != null and is_instance_valid(_factory_end_tween):
		_factory_end_tween.kill()
	_factory_end_tween = create_tween()
	_factory_end_tween.tween_interval(0.32)
	_factory_end_tween.tween_property(self, "_factory_blackout", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_factory_end_tween.tween_callback(func() -> void:
		_refresh_hud()
		speak(Act3Data.DLG_E02_OUTRO, func() -> void:
			_e03_cinema_active = false
			e03_cinema_hold_t = 0.0
			_show_final_ending()
		)
	)


func _open_viewer(item_mode: String) -> void:
	var v: TangPropsViewer = TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode(item_mode)
	v.closed.connect(_close_overlay)


func _on_journal_inspect(item_id: String) -> void:
	if not _can_open_shortcut():
		return
	match item_id:
		"e_recorder":
			_open_viewer("recorder")
		"e_tape_atang":
			_open_viewer("tape")
		"e_tang_checklist":
			_open_viewer("checklist")
		"e_grandson_photo":
			_open_viewer("phone_album")


func _show_ending_card() -> void:
	_show_final_ending()


func _format_branch_summary() -> String:
	var br: String = str(TurnState.get_flag(Act3Data.FLAG_SHOP_TAPE_BRANCH, ""))
	if br == "ask":
		return "分支 A（问出口：「这磁带谁的？」——吴叔手停半拍：一个朋友，要搬走了）"
	if br == "quiet":
		return "分支 B（依提示把磁带放回原位继续等候——吴叔瞥向货架后静静放下工具）"
	return "已完成街尾修理铺「给阿棠」磁带调查"


func _format_reflections_summary() -> String:
	var labels: Array[String] = []
	for key: String in watched_reflections:
		if REFLECTION_LABELS.has(key):
			labels.append(str(REFLECTION_LABELS[key]))
	var watch_choice: String = str(TurnState.get_flag(Act3Data.FLAG_WATCH_CHOICE, "keep"))
	var watch_txt: String = "轻拨表冠后放回口袋" if watch_choice == "nudge" else "未拨指针，稳稳放回口袋"
	if labels.is_empty():
		return "0 / 4 段（静夜未停留回望 · %s）" % watch_txt
	return "%d / 4 段（%s · %s）" % [labels.size(), "、".join(labels), watch_txt]


func _show_final_ending() -> void:
	stage = Act3Data.STAGE_DONE
	TurnState.set_flag("a3_completed", true)
	_refresh_hud()
	_save_checkpoint("全剧终 · 离开的下一步")

	_ending_layer = CanvasLayer.new()
	_ending_layer.layer = 45
	add_child(_ending_layer)

	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.045, 0.055, 1.0)
	bg.size = Vector2(960.0, 600.0)
	_ending_layer.add_child(bg)

	var panel := Control.new()
	panel.size = Vector2(960.0, 600.0)
	_ending_layer.add_child(panel)

	var h1: Label = Styles.make_label("全 剧 终", 36, GOLD, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	h1.position = Vector2(260.0, 52.0)
	panel.add_child(h1)

	var ep: Label = Styles.make_label("「明天，又有新罐头了。离开的下一步，是哪里呢？」", 16, PAPER, 760.0, HORIZONTAL_ALIGNMENT_CENTER)
	ep.position = Vector2(100.0, 110.0)
	panel.add_child(ep)

	var card := ColorRect.new()
	card.color = Color("#161d22")
	card.position = Vector2(90.0, 154.0)
	card.size = Vector2(780.0, 290.0)
	panel.add_child(card)

	var top_rule := ColorRect.new()
	top_rule.color = GOLD_DIM
	top_rule.position = Vector2(90.0, 154.0)
	top_rule.size = Vector2(780.0, 2.0)
	panel.add_child(top_rule)

	var card_deco := Control.new()
	card_deco.size = Vector2(960.0, 600.0)
	card_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_deco.draw.connect(func() -> void:
		var frame_r := Rect2(90.0, 154.0, 780.0, 290.0)
		card_deco.draw_rect(frame_r, Color(GOLD_DIM, 0.52), false, 1.3)
		card_deco.draw_rect(frame_r.grow(-5.0), Color(GOLD_DIM, 0.22), false, 1.0)
		UiChrome.draw_corner_flourishes(card_deco, frame_r, GOLD, 12.0, 1.8)
		card_deco.draw_line(Vector2(370.0, 100.0), Vector2(466.0, 100.0), Color(GOLD_DIM, 0.55), 1.0)
		UiChrome.draw_diamond(card_deco, Vector2(480.0, 100.0), 4.0, GOLD)
		card_deco.draw_line(Vector2(494.0, 100.0), Vector2(590.0, 100.0), Color(GOLD_DIM, 0.55), 1.0)
	)
	panel.add_child(card_deco)

	var ext_done_txt: String = "已于街尾路口递出复制磁带并独自骑车回店" if TurnState.has_flag(Act3Data.FLAG_C05_EXTERIOR_DONE) else "已见证唐棠与吴长庚的无声告别"
	var summary_lines := PackedStringArray([
		"· C01 磁带选择：" + _format_branch_summary(),
		"· 第三幕「街尾修理店」：居家试修未果（缺备件）→ 唐棠到访与锁抽屉 → 梦境土路、厚信收音机蒙太奇 → 倒带听见 00:40 当年留言 → " + ext_done_txt,
		"· E01 月光下看表与回想：" + _format_reflections_summary(),
		"· E02 狼城罐头厂：邻位工牌已换、退货区过期凤梨罐头堆成桶；完成本班贴标，第三幕与尾声全线完结。",
		"· 前情汇总：" + ("已携旧日记与慢手表归乡" if TurnState.knows_item("e_diary") else "从第三幕独立章节完整通关"),
	])
	var sum_lbl: Label = Styles.make_label("\n\n".join(summary_lines), 13, Color("#ded6c2"), 724.0, HORIZONTAL_ALIGNMENT_LEFT)
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	sum_lbl.position = Vector2(118.0, 172.0)
	panel.add_child(sum_lbl)
	sum_lbl.size = Vector2(724.0, 256.0)

	var j_btn: Button = Styles.make_button("翻阅全作手记 [I]", 15, 190.0, 42.0)
	j_btn.position = Vector2(170.0, 470.0)
	j_btn.pressed.connect(func() -> void:
		JournalUI.open()
	)
	panel.add_child(j_btn)

	var replay_btn: Button = Styles.make_button("重开一局（新游戏）", 15, 200.0, 42.0)
	replay_btn.position = Vector2(380.0, 470.0)
	replay_btn.pressed.connect(func() -> void:
		TurnState.reset()
		get_tree().change_scene_to_file("res://prologue.tscn")
	)
	panel.add_child(replay_btn)

	var back_btn: Button = Styles.make_button("回到标题", 15, 190.0, 42.0)
	back_btn.position = Vector2(600.0, 470.0)
	back_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://title/title.tscn")
	)
	panel.add_child(back_btn)
	UiChrome.animate_modal_open(panel, 0.22)
	back_btn.grab_focus()


# ------------------------------------------------------------------ 测试辅助跳转（全阶段覆盖）
func jump_to_stage_for_test(target_stage: String) -> void:
	_close_overlay()
	_close_choices()
	for ch in _overlay_layer.get_children():
		ch.queue_free()
	dialogue.clear()
	_dialogue_hooks.clear()
	_dialogue_line_idx = 0
	if _ending_layer != null:
		_ending_layer.queue_free()
		_ending_layer = null

	mama_present = false
	trial_repair_done = false
	recorder_taken = false
	zhou_morning_seen = false
	worktable_photo_seen = false
	counter_deck_seen = false
	tape_spotted = false
	c01_ready_to_leave = false
	repair_solved = false
	car_present = false
	tang_present = false
	tang_seated = false
	tang_holding_deck = false
	stool_wiped = false
	water_placed = false
	c03_album_done = false
	tape_locked = false
	drawer_locked = false
	drawer_ajar = false
	bike_bell_cue = false
	dream_road_spoken = false
	c04_montage_done = false
	montage_active = false
	tape_rewound = false
	c05_entered_shop = false
	c05_copied_rewound = false
	c05_ext_scooter_pos = Vector2(288.0, 366.0)
	c05_ext_scooter_seen = false
	c05_ext_phone_lit = false
	c05_ext_tape_handed = false
	c05_ext_tang_present = true
	c05_ext_closing_ride = false
	c05_ext_ride_t = 0.0
	c05_ext_car_exit_t = 0.0
	c05_ext_farewell_done = false
	mama_call_heard = false
	watch_decided = false
	watched_reflections.clear()
	is_dawn_leave = false
	eggs_given = false
	obs_belt_seen = false
	obs_pineapple_seen = false
	factory_cans = 0

	match target_stage:
		Act3Data.STAGE_C01_MORNING:
			area = 0
			stage = Act3Data.STAGE_C01_MORNING
			TurnState.current_act = "A3"
			mama_present = true
			player = Vector2(310.0, 392.0)
		Act3Data.STAGE_C01_STREET:
			area = 1
			stage = Act3Data.STAGE_C01_STREET
			TurnState.current_act = "A3"
			mama_present = true
			trial_repair_done = true
			recorder_taken = true
			player = Vector2(120.0, 366.0)
		Act3Data.STAGE_C01_SHOP_WAIT:
			area = 2
			stage = Act3Data.STAGE_C01_SHOP_WAIT
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			drawer_ajar = true
			player = Vector2(210.0, 410.0)
		Act3Data.STAGE_C02_REPAIR:
			area = 2
			stage = Act3Data.STAGE_C02_REPAIR
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			drawer_ajar = true
			player = Vector2(490.0, 330.0)
		Act3Data.STAGE_C02_TANG:
			area = 2
			stage = Act3Data.STAGE_C02_TANG
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			car_present = true
			tang_present = true
			player = Vector2(366.0, 370.0)
		Act3Data.STAGE_C03_FAREWELL:
			area = 2
			stage = Act3Data.STAGE_C03_FAREWELL
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			car_present = true
			tang_present = true
			tang_seated = true
			tang_holding_deck = true
			stool_wiped = true
			water_placed = true
			drawer_ajar = true
			player = Vector2(366.0, 380.0)
		Act3Data.STAGE_C04_DREAM:
			area = 3
			stage = Act3Data.STAGE_C04_DREAM
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			tape_locked = true
			drawer_locked = true
			player = Vector2(220.0, 360.0)
		Act3Data.STAGE_C05_COPIED_TAPE:
			area = 2
			stage = Act3Data.STAGE_C05_COPIED_TAPE
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			dream_road_spoken = true
			c04_montage_done = true
			c05_entered_shop = true
			player = Vector2(280.0, 390.0)
		Act3Data.STAGE_C05_EXTERIOR:
			area = 6
			stage = Act3Data.STAGE_C05_EXTERIOR
			TurnState.current_act = "A3"
			trial_repair_done = true
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			dream_road_spoken = true
			c04_montage_done = true
			c05_entered_shop = true
			c05_copied_rewound = true
			tape_rewound = true
			player = Vector2(220.0, 392.0)
		Act3Data.STAGE_E01_HOME_NIGHT:
			area = 4
			stage = Act3Data.STAGE_E01_HOME_NIGHT
			TurnState.current_act = "ending"
			trial_repair_done = true
			recorder_taken = true
			c05_copied_rewound = true
			tape_rewound = true
			c05_ext_farewell_done = true
			is_dawn_leave = false
			player = Vector2(640.0, 340.0)
		Act3Data.STAGE_E02_DAWN_LEAVE, "E02_morning_leave", "STAGE_E02_MORNING_LEAVE":
			area = 4
			stage = Act3Data.STAGE_E02_DAWN_LEAVE
			TurnState.current_act = "ending"
			trial_repair_done = true
			recorder_taken = true
			c05_copied_rewound = true
			tape_rewound = true
			c05_ext_farewell_done = true
			mama_call_heard = true
			watch_decided = true
			is_dawn_leave = true
			player = Vector2(440.0, 344.0)
		Act3Data.STAGE_E03_FACTORY:
			area = 5
			stage = Act3Data.STAGE_E03_FACTORY
			TurnState.current_act = "ending"
			trial_repair_done = true
			recorder_taken = true
			c05_copied_rewound = true
			tape_rewound = true
			c05_ext_farewell_done = true
			mama_call_heard = true
			watch_decided = true
			is_dawn_leave = true
			eggs_given = true
			player = Vector2(360.0, 390.0)
	_reset_anim_vars()
	camera_center = _camera_target()
	world.scale = Vector2.ONE
	world.position = Vector2(480.0, 270.0) - camera_center
	_refresh_hud()


# ------------------------------------------------------------------ 浮层 / 选择 / 对话 / 音效
func _set_overlay(node: Control) -> void:
	_close_overlay()
	active_overlay = node
	_overlay_layer.add_child(node)
	UiChrome.animate_modal_open(node)


func _close_overlay() -> void:
	if active_overlay != null and is_instance_valid(active_overlay):
		active_overlay.queue_free()
	active_overlay = null


func _fly_item(_item_id: String, world_pos: Vector2) -> void:
	if fx == null:
		return
	var screen_pt: Vector2 = world.position + world_pos * _dialogue_zoom
	fx.play_pickup(screen_pt, "旧物", _journal_btn, Callable())


func present_choices(prompt: String, options: Array) -> void:
	choice_active = true
	choice_prompt = prompt
	choice_options = options.duplicate()
	choice_buttons.clear()
	for child in _choice_root.get_children():
		child.queue_free()

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.05, 0.72)
	dim.size = Vector2(960.0, 600.0)
	_choice_root.add_child(dim)

	var box_h: float = 124.0 + float(options.size()) * 56.0
	var box_y: float = (600.0 - box_h) * 0.5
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

	var header: Label = Styles.make_label(prompt, 16, GOLD, 540.0)
	header.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	header.position = Vector2(210.0, box_y + 20.0)
	_choice_root.add_child(header)
	header.size = Vector2(540.0, 56.0)

	for i in options.size():
		var opt: Dictionary = options[i] as Dictionary
		var btn: Button = Styles.make_button("[%d]  %s" % [i + 1, str(opt.get("text", ""))], 15, 540.0, 44.0)
		btn.position = Vector2(210.0, box_y + 84.0 + float(i) * 54.0)
		var cb: Callable = opt.get("cb", Callable()) as Callable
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
	if _choice_layer != null:
		_choice_layer.visible = false
	choice_options.clear()
	choice_buttons.clear()


func speak(lines: Array, on_done: Callable = Callable(), line_hooks: Dictionary = {}) -> void:
	dialogue = lines.duplicate(true)
	dialogue_clock = 0.0
	_dialogue_open_t = 0.0
	dialogue_done = on_done
	_dialogue_line_idx = 0
	_dialogue_hooks = line_hooks.duplicate()
	_pip_mode = ""
	_pip_t = 0.0
	for row_var in dialogue:
		var row: Array = row_var as Array
		var line_text: String = str(row[1])
		if not line_text.is_empty():
			TurnState.push_backlog(str(row[0]), line_text)
	if not dialogue.is_empty() and _dialogue_hooks.has(0):
		var h0: Variant = _dialogue_hooks[0]
		if h0 is Callable and (h0 as Callable).is_valid():
			(h0 as Callable).call()
	queue_redraw()


func announce(msg: String) -> void:
	toast = msg
	toast_time = 4.2


func _play_sfx(clip_name: String, db: float = -15.0, pitch: float = 1.0, channel: AudioStreamPlayer = null) -> void:
	var target: AudioStreamPlayer = channel if channel != null else sfx_player
	var candidates: Array[String] = [
		"res://audio/act3/" + clip_name + ".wav",
		"res://audio/act2/" + clip_name + ".wav",
		"res://audio/prologue/" + clip_name + ".wav",
	]
	for p: String in candidates:
		if ResourceLoader.exists(p):
			var res: Resource = ResourceLoader.load(p)
			if res is AudioStream:
				target.stream = res as AudioStream
				target.volume_db = db
				target.pitch_scale = pitch
				target.play()
				return


# ------------------------------------------------------------------ 移动、更新与输入
func _physics_process(delta: float) -> void:
	if switching or stage == Act3Data.STAGE_DONE or active_overlay != null or choice_active or not dialogue.is_empty() or JournalUI.is_open() or _factory_blackout > 0.05 or (c05_ext_closing_ride and area == 6):
		velocity = Vector2.ZERO
		moving = false
		return

	var axis := Vector2(
		Input.get_axis("ui_left", "ui_right") + (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0),
		Input.get_axis("ui_up", "ui_down") + (1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0)
	)
	if axis.length() > 1.0:
		axis = axis.normalized()

	var speed: float = 250.0 if Input.is_key_pressed(KEY_SHIFT) else 156.0
	velocity = velocity.move_toward(axis * speed, (1180.0 if axis.length() > 0.01 else 1350.0) * delta)
	moving = velocity.length() > 8.0
	if moving:
		direction = ProceduralArt.facing(velocity, direction)
		var step: Vector2 = velocity * delta
		var moved := Vector2.ZERO
		var nx: Vector2 = player + Vector2(step.x, 0.0)
		if can_walk(nx):
			player = nx
			moved.x = step.x
		var ny: Vector2 = player + Vector2(0.0, step.y)
		if can_walk(ny):
			player = ny
			moved.y = step.y
		var dist: float = moved.length()
		walk_distance += dist
		step_distance += dist
		if step_distance >= 66.0:
			step_distance = 0.0
			_play_sfx("stone" if area in [1, 2, 5, 6] else "wood", -23.0, randf_range(0.93, 1.05), footsteps)


func _process(delta: float) -> void:
	elapsed += delta
	dialogue_clock += delta * 36.0
	_dialogue_open_t = minf(1.0, _dialogue_open_t + delta * 3.8)
	var in_dlg: bool = not dialogue.is_empty()
	_dlg_bar_t = lerpf(_dlg_bar_t, 1.0 if in_dlg else 0.0, 1.0 - exp(-8.0 * delta))
	if not _pip_mode.is_empty() and in_dlg:
		_pip_t = minf(1.0, _pip_t + delta * 4.5)
	else:
		_pip_t = 0.0
	if _curtain_age >= 0.0:
		_curtain_age += delta
		if _curtain_age >= 2.8:
			_curtain_age = -1.0
	if _trans_fx_t > 0.0:
		_trans_fx_t = maxf(0.0, _trans_fx_t - delta * 1.45)

	if car_present and car_slide_t < 1.0:
		car_slide_t = minf(1.0, car_slide_t + delta * 1.35)
	if _car_departing and car_depart_t < 1.0:
		car_depart_t = minf(1.0, car_depart_t + delta * 0.72)
	if bell_swing_t > 0.0:
		bell_swing_t = maxf(0.0, bell_swing_t - delta * 0.65)
	if tang_present and not tang_seated and tang_walk_t < 1.0:
		tang_walk_t = minf(1.0, tang_walk_t + delta * 1.05)
	if wu_wipe_rinse_t > 0.0:
		wu_wipe_rinse_t = maxf(0.0, wu_wipe_rinse_t - delta * 0.40)
	if tang_road_state == 2 and tang_walk_away_t < 1.0:
		tang_walk_away_t = minf(1.0, tang_walk_away_t + delta * 0.42)
	if bus_departing and bus_drive_t < 1.0:
		bus_drive_t = minf(1.0, bus_drive_t + delta * 0.45)
	if stamper_hit_t > 0.0:
		stamper_hit_t = maxf(0.0, stamper_hit_t - delta * 2.2)
	var cinema_target: float = 1.0 if (_e03_cinema_active and area == 5) else 0.0
	e03_cinema_hold_t = lerpf(e03_cinema_hold_t, cinema_target, 1.0 - exp(-2.8 * delta))

	var target_zoom: float = 1.03 if in_dlg else 1.0
	_dialogue_zoom = lerpf(_dialogue_zoom, target_zoom, 1.0 - exp(-6.5 * delta))
	if not in_dlg and absf(_dialogue_zoom - 1.0) < 0.001:
		_dialogue_zoom = 1.0

	var cur_obj: String = objective()
	if cur_obj != _last_obj_text:
		_last_obj_text = cur_obj
		_obj_pulse_t = 1.0
	else:
		_obj_pulse_t = maxf(0.0, _obj_pulse_t - delta * 1.35)
	toast_time = maxf(0.0, toast_time - delta)
	camera_center = camera_center.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	world.scale = Vector2(_dialogue_zoom, _dialogue_zoom)
	world.position = Vector2(480.0, 270.0) - camera_center * _dialogue_zoom
	world.queue_redraw()
	queue_redraw()


func _camera_target() -> Vector2:
	var sz: Vector2 = AREA_SIZES[area]
	var half := Vector2(480.0, 270.0)
	var min_c := Vector2(minf(half.x, sz.x * 0.5), minf(half.y, sz.y * 0.5))
	var max_c := Vector2(maxf(sz.x - half.x, sz.x * 0.5), maxf(sz.y - half.y, sz.y * 0.5))
	var lead: Vector2 = ProceduralArt.facing_vector(direction) * CAM_LEAD
	return (player - Vector2(0.0, 36.0) + lead).clamp(min_c, max_c)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode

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
		return

	if switching or stage == Act3Data.STAGE_DONE:
		return

	if not dialogue.is_empty():
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
			return
		if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			var first_row: Array = dialogue[0] as Array
			var line: String = str(first_row[1])
			if int(dialogue_clock) < line.length():
				dialogue_clock = float(line.length())
			else:
				dialogue.pop_front()
				dialogue_clock = 0.0
				_dialogue_open_t = 0.55
				_dialogue_line_idx += 1
				if not dialogue.is_empty():
					if _dialogue_hooks.has(_dialogue_line_idx):
						var hk: Variant = _dialogue_hooks[_dialogue_line_idx]
						if hk is Callable and (hk as Callable).is_valid():
							(hk as Callable).call()
				else:
					_pip_mode = ""
					_pip_t = 0.0
					_dialogue_hooks.clear()
					if dialogue_done.is_valid():
						var cb: Callable = dialogue_done
						dialogue_done = Callable()
						cb.call()
			get_viewport().set_input_as_handled()
		return

	if _factory_blackout > 0.05 or c05_ext_closing_ride:
		return

	if code == KEY_E:
		var id: String = nearby()
		if not id.is_empty():
			interact(id)
			get_viewport().set_input_as_handled()


func _current_guide_id() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING:
			if area == 0:
				return "toolbox" if not trial_repair_done else "leave_home"
			if area == 1:
				return "wu_shop_door"
		Act3Data.STAGE_C01_STREET:
			if area == 0:
				return "leave_home"
			if area == 1:
				return "wu_shop_door"
		Act3Data.STAGE_C01_SHOP_WAIT:
			if area == 1:
				return "wu_shop_door"
			if area == 2:
				return "shelf_tape" if not c01_ready_to_leave else "leave_shop_c01"
		Act3Data.STAGE_C02_REPAIR:
			if area == 2:
				return "wu_bench" if not repair_solved else "leave_shop"
		Act3Data.STAGE_C02_TANG:
			if area == 2:
				return "tang_spot"
		Act3Data.STAGE_C03_FAREWELL:
			if area == 2:
				if not c03_album_done:
					return "tang_spot"
				if not tape_locked:
					return "shop_window"
				return "leave_shop"
		Act3Data.STAGE_C04_DREAM:
			if area == 3:
				if not dream_road_spoken:
					return "dirt_road"
				if not c04_montage_done:
					return "montage_desk"
		Act3Data.STAGE_C05_COPIED_TAPE:
			if area == 0:
				return "leave_home"
			if area == 1:
				return "wu_shop_door"
			if area == 2:
				return "shelf_tape" if not c05_copied_rewound else "exit_c05_shop"
		Act3Data.STAGE_C05_EXTERIOR:
			if area == 6 and not c05_ext_farewell_done:
				return "ext_farewell"
		Act3Data.STAGE_E01_HOME_NIGHT:
			if area == 4:
				return "mama_door" if not mama_call_heard else "moon_watch"
		Act3Data.STAGE_E02_DAWN_LEAVE:
			if area == 4:
				return "mama_threshold" if not eggs_given else "bus_leave"
		Act3Data.STAGE_E03_FACTORY:
			if area == 5:
				return "finish_shift"
	return ""


func objective() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING:
			if not trial_repair_done:
				return "先用家里工具箱试修妈妈找出的旧磁带机"
			return "家里缺备件修不好，带磁带机出门去街尾吴叔修理铺"
		Act3Data.STAGE_C01_STREET:
			return "沿着晨光老街往东走，去街尾吴叔修理铺"
		Act3Data.STAGE_C01_SHOP_WAIT:
			if not tape_spotted:
				return "等吴叔拆机时，看看工作台合照、柜台录音机与货架角落那盘磁带"
			return "适配零件没有现货，起身从店门离开（后天再来取）"
		Act3Data.STAGE_C02_REPAIR:
			return "走到吴叔修理台排查烧坏的滤波电容"
		Act3Data.STAGE_C02_TANG:
			return "起身让开小马扎给刚进门的唐棠"
		Act3Data.STAGE_C03_FAREWELL:
			if not c03_album_done:
				return "陪唐棠核对搬家清单与手机里孙子的照片"
			if not tape_locked:
				return "隔着店窗看门外的灰蓝色轿车与送别场面"
			return "离开修理铺回老宅入睡"
		Act3Data.STAGE_C04_DREAM:
			if not dream_road_spoken:
				return "走上夏末暮色里的田埂土路，面对唐棠当年的问题"
			return "穿过书信与收音机的记忆，从梦中醒来"
		Act3Data.STAGE_C05_COPIED_TAPE:
			if area == 0:
				return "盯着天花板干河裂纹再没睡着——出门去街尾吴叔修理铺"
			if area == 1:
				return "沿老街走去街尾吴叔修理铺取回录音机"
			if not c05_copied_rewound:
				return "把「给阿棠」复制磁带放进修好的录音机倒带听一听"
			return "走出修理铺外路口"
		Act3Data.STAGE_C05_EXTERIOR:
			return "在街尾修理店外路口看看蓝色电动车与手机照片，随后告别唐棠"
		Act3Data.STAGE_E01_HOME_NIGHT:
			if not mama_call_heard:
				return "夜里起夜先听听妈妈虚掩房门里的低声电话"
			return "回到房间床上，月光下掏出兜里的旧手表看一看"
		Act3Data.STAGE_E02_DAWN_LEAVE:
			if not eggs_given:
				return "和追到门槛边的妈妈道别"
			return "走到巷口坐中巴车回狼城"
		Act3Data.STAGE_E03_FACTORY:
			return "在罐头厂工位看看传送带黄标签、过期凤梨桶，或完成这罐贴标"
	return "全剧终"


func _draw_active_speaker_halo() -> void:
	if dialogue.is_empty():
		return
	var row: Array = dialogue[0] as Array
	var spk: String = str(row[0]).strip_edges()
	if spk.is_empty() or spk == "旁白":
		return
	var foot := Vector2.ZERO
	var accent: Color = GOLD
	var valid: bool = false
	if spk.begins_with("我") or spk == "独白" or spk == "吴长庚（梦）" or spk == "吴长庚（内心）" or spk == "吴长庚（独白）":
		foot = player
		accent = UiChrome.SAGE
		valid = true
	elif spk == "吴叔" or spk == "吴长庚":
		accent = GOLD
		if area == 2:
			if wu_at_door:
				foot = Vector2(490.0, 200.0)
			elif wu_wipe_rinse_t > 0.55:
				foot = Vector2(394.0, 320.0)
			elif wu_wipe_rinse_t > 0.05:
				foot = Vector2(704.0, 254.0)
			else:
				foot = Vector2(490.0, 222.0)
			valid = true
		elif area == 1:
			foot = Vector2(1422.0, 266.0)
			valid = true
		elif area == 6 and not c05_ext_closing_ride:
			foot = c05_ext_scooter_pos + Vector2(36.0, 4.0)
			valid = true
	elif spk.begins_with("唐棠"):
		accent = GOLD
		if area == 2 and tang_present:
			if tang_seated:
				var sit_k: float = 1.0 if wu_wipe_rinse_t <= 0.35 else clampf((0.65 - wu_wipe_rinse_t) / 0.30, 0.0, 1.0)
				foot = Vector2(416.0, 290.0).lerp(Vector2(366.0, 326.0), sit_k)
			else:
				foot = Vector2(478.0, 224.0).lerp(Vector2(416.0, 286.0), UiChrome.ease_out_cubic(tang_walk_t))
			valid = true
		elif area == 3:
			if player.x < 520.0:
				foot = Vector2(360.0, 326.0)
			elif tang_road_state == 2:
				foot = Vector2(746.0, 320.0).lerp(Vector2(734.0, 260.0), UiChrome.ease_out_cubic(tang_walk_away_t))
			else:
				foot = Vector2(746.0, 320.0)
			valid = true
		elif area == 6 and c05_ext_tang_present:
			foot = Vector2(616.0, 396.0)
			valid = true
	elif spk.begins_with("妈妈"):
		accent = GOLD
		if area == 0 and mama_present:
			foot = Vector2(414.0, 294.0)
			valid = true
		elif area == 4:
			foot = Vector2(236.0, 294.0) if is_dawn_leave else Vector2(716.0, 256.0)
			valid = true
	elif spk == "工友" and area == 5:
		foot = Vector2(600.0, 272.0)
		accent = GOLD
		valid = true
	if valid:
		UiChrome.draw_speaker_halo(world, foot, elapsed, accent)


func _draw_world() -> void:
	match area:
		0:
			Act3Art.draw_area_0_home_morning(world, font, elapsed, {
				"recorder_taken": recorder_taken,
				"show_toolbox": true,
				"trial_repair_done": trial_repair_done,
				"show_toolbox_pill": stage == Act3Data.STAGE_C01_MORNING,
				"mama_present": mama_present,
			})
		1:
			Act3Art.draw_area_1_morning_street(world, font, elapsed, {})
		2:
			Act3Art.draw_area_2_wu_shop(world, font, elapsed, {
				"car_present": car_present,
				"car_slide_t": car_slide_t,
				"car_depart_t": car_depart_t,
				"bell_swing_t": bell_swing_t,
				"tang_present": tang_present,
				"tang_walk_t": tang_walk_t,
				"tang_seated": tang_seated,
				"tang_holding_deck": tang_holding_deck,
				"repair_solved": repair_solved,
				"tape_locked": tape_locked,
				"tape_spotted": tape_spotted,
				"stool_wiped": stool_wiped,
				"water_placed": water_placed,
				"wu_wipe_rinse_t": wu_wipe_rinse_t,
				"wu_at_door": wu_at_door,
				"bike_bell_cue": bike_bell_cue,
				"drawer_ajar": drawer_ajar,
				"photo_seen": worktable_photo_seen,
				"counter_deck_seen": counter_deck_seen,
			})
		3:
			Act3Art.draw_area_3_dream(world, font, elapsed, {
				"road_spoken": dream_road_spoken,
				"tape_rewound": tape_rewound,
				"tang_road_state": tang_road_state,
				"tang_walk_away_t": tang_walk_away_t,
				"montage_active": montage_active,
			})
		4:
			Act3Art.draw_area_4_epilogue_home(world, font, elapsed, {
				"is_dawn": is_dawn_leave,
				"mama_call_heard": mama_call_heard,
				"watch_decided": watch_decided,
				"mama_door_dark": mama_door_dark,
				"mama_waving": mama_waving,
				"bus_departing": bus_departing,
				"bus_drive_t": bus_drive_t,
			})
		5:
			Act3Art.draw_area_5_factory(world, font, elapsed, {
				"can_steps": factory_cans,
				"neighbor_swapped": true,
				"stamper_hit_t": stamper_hit_t,
				"e03_cinema_hold_t": e03_cinema_hold_t,
			})
		6:
			Act3Art.draw_area_6_shop_exterior(world, font, elapsed, {
				"scooter_pos": c05_ext_scooter_pos,
				"closing_ride": c05_ext_closing_ride,
				"ride_t": c05_ext_ride_t,
				"car_exit_t": c05_ext_car_exit_t,
				"phone_lit": c05_ext_phone_lit,
				"tape_handed": c05_ext_tape_handed,
				"tang_present": c05_ext_tang_present,
			})

	_draw_active_speaker_halo()

	if area == 3:
		Act1Art.draw_npc(world, font, player, "吴长庚（年少）", Color("#4e616e"), Color("#242225"), {"height": 94.0, "highlight": true})
	else:
		ProceduralArt.draw_player(world, font, player, direction, 96.0, walk_distance, moving, false, area in [0, 1, 4], false)


func _draw() -> void:
	if font == null or stage == Act3Data.STAGE_DONE:
		return
	if area == 3:
		Act3Art.draw_dream_framing(self, font, elapsed, dream_road_spoken, tape_rewound)

	if _dlg_bar_t > 0.01 and _factory_blackout < 0.5:
		UiChrome.draw_dialogue_cinematic_bars(self, _dlg_bar_t)

	if area == 5 and e03_cinema_hold_t > 0.01 and _factory_blackout < 0.85:
		var bar_h: float = 28.0 * e03_cinema_hold_t
		draw_rect(Rect2(0.0, 44.0, 960.0, bar_h), Color(0.03, 0.04, 0.05, 0.92 * e03_cinema_hold_t))
		draw_line(Vector2(0.0, 44.0 + bar_h), Vector2(960.0, 44.0 + bar_h), Color(GOLD_DIM, 0.36 * e03_cinema_hold_t), 1.0)
		draw_rect(Rect2(0.0, 540.0 - bar_h, 960.0, bar_h), Color(0.03, 0.04, 0.05, 0.92 * e03_cinema_hold_t))
		draw_line(Vector2(0.0, 540.0 - bar_h), Vector2(960.0, 540.0 - bar_h), Color(GOLD_DIM, 0.36 * e03_cinema_hold_t), 1.0)

	var pts: Dictionary = current_points()
	var near_id: String = ""
	var nearby_tip: String = ""
	var has_dlg: bool = false
	if not dialogue.is_empty():
		var top_row: Array = dialogue[0] as Array
		has_dlg = not str(top_row[1]).is_empty()
	if not has_dlg and not switching and active_overlay == null and not choice_active and _factory_blackout < 0.05 and not c05_ext_closing_ride:
		near_id = nearby()
		if not near_id.is_empty() and pts.has(near_id):
			var tip_entry: Array = pts[near_id] as Array
			nearby_tip = str(tip_entry[1])

	if _factory_blackout > 0.01:
		draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.04, _factory_blackout))

	if _factory_blackout < 0.5:
		UiChrome.draw_bottom_hud(
			self,
			font,
			objective(),
			[["WASD", "移动"], ["Shift", "快走"], ["E", "互动"], ["I", "手记"]],
			nearby_tip,
			elapsed,
			_obj_pulse_t
		)

	if has_dlg:
		var cur_row: Array = dialogue[0] as Array
		UiChrome.draw_dialogue_box(
			self,
			font,
			str(cur_row[0]),
			str(cur_row[1]),
			int(dialogue_clock),
			dialogue.size(),
			elapsed,
			_dialogue_open_t
		)
		if not _pip_mode.is_empty():
			Act3Art.draw_act3_pip(self, font, _pip_mode, _pip_t, elapsed)
	elif not switching and active_overlay == null and not choice_active and _factory_blackout < 0.05 and not c05_ext_closing_ride:
		var gid: String = _current_guide_id()
		if not gid.is_empty() and gid != near_id and pts.has(gid):
			var g_entry: Array = pts[gid] as Array
			var g_pt: Vector2 = world.position + (g_entry[0] as Vector2) * _dialogue_zoom
			UiChrome.draw_guide_marker(self, g_pt, elapsed)
		if not near_id.is_empty() and pts.has(near_id):
			var n_entry: Array = pts[near_id] as Array
			var n_pt: Vector2 = world.position + (n_entry[0] as Vector2) * _dialogue_zoom
			UiChrome.draw_interact_prompt(self, font, n_pt, nearby_tip, elapsed)

	var curtain_vis: bool = _curtain_age >= 0.0 and _curtain_age < 2.8 and not _curtain_title.is_empty() and _pip_mode.is_empty() and _factory_blackout < 0.05
	if dialogue.is_empty() and not curtain_vis and not choice_active and _factory_blackout < 0.05:
		UiChrome.draw_toast(self, font, toast, toast_time, 4.2, elapsed)

	if curtain_vis:
		UiChrome.draw_chapter_curtain(self, font, _curtain_tag, _curtain_title, _curtain_sub, _curtain_age, 2.8)

	if _trans_fx_t > 0.01:
		match _trans_fx_mode:
			"dream_in":
				draw_rect(Rect2(0.0, 44.0, 960.0, 496.0), Color(0.07, 0.11, 0.20, 0.28 * _trans_fx_t))
				draw_rect(Rect2(14.0, 48.0, 932.0, 452.0), Color(GOLD, 0.35 * _trans_fx_t), false, 1.5)
			"wake_out":
				draw_rect(Rect2(0.0, 44.0, 960.0, 496.0), Color(0.84, 0.87, 0.90, 0.24 * _trans_fx_t))
			"factory_wipe":
				var wipe_x: float = (1.0 - _trans_fx_t) * 960.0
				draw_rect(Rect2(wipe_x, 44.0, 960.0 - wipe_x, 496.0), Color(0.08, 0.11, 0.14, 0.30 * _trans_fx_t))

	if fade > 0.005:
		draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.05, fade))
