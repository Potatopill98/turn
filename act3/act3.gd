extends Node2D

## 第三幕「街尾修理店（吴长庚与唐棠）」及 尾声「老宅晨离 · 狼城罐头厂」完整可玩场景主控。
## 100% 程序化 2D + 中文标注，零旧位图依赖，完整支持断点自动存档与测试调转。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const AnimFx = preload("res://world/anim_fx.gd")
const Styles = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")
const Act3Art = preload("res://act3/act3_art.gd")
const Act1Art = preload("res://act1/act1_art.gd")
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
	Vector2(960.0, 540.0),  # 0: 清晨老宅 (C01)
	Vector2(1680.0, 560.0), # 1: 晨光老街 (C01)
	Vector2(960.0, 540.0),  # 2: 吴叔修理店 (C01~C03)
	Vector2(1480.0, 540.0), # 3: 吴长庚的梦 (C04)
	Vector2(960.0, 540.0),  # 4: 尾声老宅 (E01~E02)
	Vector2(960.0, 540.0),  # 5: 狼城罐头厂 (E03)
]

const AREA_NAMES: Array[String] = [
	"第三幕 · 清晨老宅",
	"第三幕 · 晨光老街",
	"第三幕 · 吴叔修理店",
	"第三幕 · 吴长庚的梦",
	"尾声 · 老宅晨离",
	"尾声 · 狼城罐头厂",
]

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

# 演出状态
var recorder_taken: bool = false
var zhou_morning_seen: bool = false
var tape_spotted: bool = false
var repair_solved: bool = false
var car_present: bool = false
var tang_present: bool = false
var tang_seated: bool = false
var tang_holding_deck: bool = false
var stool_wiped: bool = false
var water_placed: bool = false
var tape_locked: bool = false
var dream_road_spoken: bool = false
var tape_rewound: bool = false
var mama_call_heard: bool = false
var watch_decided: bool = false
var is_dawn_leave: bool = false
var eggs_given: bool = false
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

# 对话 / 提示 / 浮层 / 镜头缩放与画中画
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
	if JournalUI.inspect_requested.is_connected(_on_journal_inspect):
		JournalUI.inspect_requested.disconnect(_on_journal_inspect)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var bar := ColorRect.new()
	bar.color = Color(INK, 0.94)
	bar.size = Vector2(960.0, 44.0)
	_hud_layer.add_child(bar)

	var line := ColorRect.new()
	line.color = Color(GOLD_DIM, 0.45)
	line.position = Vector2(0.0, 44.0)
	line.size = Vector2(960.0, 1.0)
	_hud_layer.add_child(line)

	_area_label = Styles.make_label("第三幕 · 清晨老宅", 16, PAPER, 320.0)
	_area_label.position = Vector2(20.0, 11.0)
	_hud_layer.add_child(_area_label)

	_progress_label = Styles.make_label("", 13, GOLD, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	_progress_label.position = Vector2(260.0, 13.0)
	_hud_layer.add_child(_progress_label)

	_journal_btn = Styles.make_button("手记 I", 14, 94.0, 30.0)
	_journal_btn.position = Vector2(846.0, 7.0)
	_journal_btn.pressed.connect(func() -> void:
		if active_overlay == null and dialogue.is_empty() and stage != Act3Data.STAGE_DONE:
			JournalUI.open()
	)
	_hud_layer.add_child(_journal_btn)


func _refresh_hud() -> void:
	TurnState.set_flag(Act3Data.FLAG_STAGE, stage)
	TurnState.set_flag(Act3Data.FLAG_OBJECTIVE, objective())
	_area_label.text = AREA_NAMES[area]
	_progress_label.text = _stage_title()


func _stage_title() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING: return "C01 · 老钟报时醒来"
		Act3Data.STAGE_C01_STREET: return "C01 · 晨光走往街尾"
		Act3Data.STAGE_C01_SHOP_WAIT: return "C01 · 修理店等修机"
		Act3Data.STAGE_C02_REPAIR: return "C02 · 换电容与灰蓝轿车"
		Act3Data.STAGE_C02_TANG: return "C02 · 旧凳与两遍洗杯"
		Act3Data.STAGE_C03_FAREWELL: return "C03 · 没说再见的告别"
		Act3Data.STAGE_C04_DREAM: return "C04 · 年少土路与 00:18 磁带"
		Act3Data.STAGE_E01_HOME_NIGHT: return "尾声 · 最后一夜的电话与旧表"
		Act3Data.STAGE_E02_DAWN_LEAVE: return "尾声 · 清晨门槛别母"
		Act3Data.STAGE_E03_FACTORY: return "尾声 · 狼城罐头厂流水线"
	return "全剧终"


func _save_checkpoint(summary: String) -> void:
	TurnState.save_progress("res://act3/act3.tscn", summary, {
		"area": area,
		"stage": stage,
		"px": player.x,
		"py": player.y,
		"recorder_taken": recorder_taken,
		"zhou_morning_seen": zhou_morning_seen,
		"tape_spotted": tape_spotted,
		"repair_solved": repair_solved,
		"car_present": car_present,
		"tang_present": tang_present,
		"tang_seated": tang_seated,
		"tang_holding_deck": tang_holding_deck,
		"stool_wiped": stool_wiped,
		"water_placed": water_placed,
		"tape_locked": tape_locked,
		"dream_road_spoken": dream_road_spoken,
		"tape_rewound": tape_rewound,
		"mama_call_heard": mama_call_heard,
		"watch_decided": watch_decided,
		"is_dawn_leave": is_dawn_leave,
		"eggs_given": eggs_given,
		"factory_cans": factory_cans,
	})


func _reset_anim_vars() -> void:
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
	recorder_taken = bool(snap.get("recorder_taken", false))
	zhou_morning_seen = bool(snap.get("zhou_morning_seen", false))
	tape_spotted = bool(snap.get("tape_spotted", false))
	repair_solved = bool(snap.get("repair_solved", false))
	car_present = bool(snap.get("car_present", false))
	tang_present = bool(snap.get("tang_present", false))
	tang_seated = bool(snap.get("tang_seated", false))
	tang_holding_deck = bool(snap.get("tang_holding_deck", false))
	stool_wiped = bool(snap.get("stool_wiped", false))
	water_placed = bool(snap.get("water_placed", false))
	tape_locked = bool(snap.get("tape_locked", false))
	dream_road_spoken = bool(snap.get("dream_road_spoken", false))
	tape_rewound = bool(snap.get("tape_rewound", false))
	mama_call_heard = bool(snap.get("mama_call_heard", false))
	watch_decided = bool(snap.get("watch_decided", false))
	is_dawn_leave = bool(snap.get("is_dawn_leave", false))
	eggs_given = bool(snap.get("eggs_given", false))
	factory_cans = int(snap.get("factory_cans", 0))
	if area >= 4:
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
	player = Vector2(310.0, 392.0)
	_reset_anim_vars()
	camera_center = Vector2(480.0, 270.0)
	world.scale = Vector2.ONE
	world.position = Vector2(480.0, 270.0) - camera_center
	_refresh_hud()
	_play_sfx("bell_door", -18.0, 0.72)
	_show_curtain("第 三 幕", "街尾修理店", "清晨老钟报时 · 泛黄的旧录音机")
	speak(Act3Data.DLG_C01_CLOCK_WAKE)
	_save_checkpoint("第三幕 · 清晨老宅")


func _transition_to(target_area: int, spawn: Vector2, after: Callable = Callable(), fx_mode: String = "") -> void:
	if switching:
		return
	switching = true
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
			pts["east_cab"] = [Vector2(720.0, 294.0), "翻看东屋柜子（旧录音机）" if not recorder_taken else "空着的东屋柜"]
			pts["leave_home"] = [Vector2(186.0, 434.0), "披衣出门去老街"]
		1:
			pts["zhou_morning"] = [Vector2(268.0, 298.0), "看路边捋纸壳的老周"]
			pts["playground_morning"] = [Vector2(930.0, 294.0), "望向旧游乐园围栏内"]
			pts["enter_shop"] = [Vector2(1422.0, 296.0), "进街尾吴叔修理店"]
			pts["back_home"] = [Vector2(84.0, 356.0), "← 回老宅"]
		2:
			pts["tape_rack"] = [Vector2(200.0, 304.0), "查看货架旧磁带" if not tape_spotted else ("柜台底锁定抽屉" if tape_locked else "翻看「给阿棠」磁带")]
			pts["wu_bench"] = [Vector2(490.0, 314.0), "坐到小马扎前修录音机" if not repair_solved else "修好的工作台"]
			if stage == Act3Data.STAGE_C03_FAREWELL and not tape_locked:
				pts["tang_spot"] = [Vector2(366.0, 360.0), "陪唐棠与吴叔核对清单看照片"]
			pts["leave_shop"] = [Vector2(180.0, 444.0), "拎好零件回老宅休息" if tape_locked else "出修理店门"]
		3:
			pts["classroom_tang"] = [Vector2(318.0, 362.0), "傍晚教室前（唐棠背着书包）"]
			pts["dirt_road"] = [Vector2(704.0, 366.0), "土路尽头（回头问的那句话）"]
			pts["tape_deck"] = [Vector2(1229.0, 344.0), "老式卡座前倒带找 00:18" if not tape_rewound else "梦境渐亮（醒来）"]
		4:
			if not is_dawn_leave:
				pts["mama_door"] = [Vector2(734.0, 286.0), "听妈房门里的低声电话" if not mama_call_heard else "虚掩的房门"]
				if mama_call_heard:
					pts["moon_watch"] = [Vector2(270.0, 360.0), "在月光下掏出兜里的旧手表"]
			else:
				pts["mama_threshold"] = [Vector2(240.0, 326.0), "和追出门的妈妈说声再见"]
				if eggs_given:
					pts["bus_leave"] = [Vector2(802.0, 310.0), "走到巷口上车回狼城"]
		5:
			pts["workstation"] = [Vector2(360.0, 352.0), "流水线贴标装箱 (%d/3)" % factory_cans]
			pts["can_pile"] = [Vector2(805.0, 396.0), "看看堆成山的过期凤梨罐头"]
	return pts


func get_interactable_pos(id: String) -> Vector2:
	var pts: Dictionary = current_points()
	if pts.has(id):
		return pts[id][0] as Vector2
	return Vector2.ZERO


func nearby() -> String:
	var pts: Dictionary = current_points()
	var best_id: String = ""
	var best_d: float = 80.0
	for k in pts.keys():
		var d: float = player.distance_to(pts[k][0] as Vector2)
		if d < best_d:
			best_d = d
			best_id = str(k)
	return best_id


func foot_rect(at: Vector2) -> Rect2:
	return Rect2(at.x - FOOT_HALF_W, at.y - FOOT_H, FOOT_HALF_W * 2.0, FOOT_H)


func can_walk(point: Vector2) -> bool:
	var bounds: Rect2
	match area:
		0, 4:
			bounds = Rect2(108.0, 268.0, 744.0, 214.0)
		1:
			bounds = Rect2(44.0, 276.0, 1592.0, 230.0)
		2:
			bounds = Rect2(108.0, 286.0, 744.0, 198.0)
		3:
			bounds = Rect2(80.0, 260.0, 1320.0, 204.0)
		_:
			bounds = Rect2(90.0, 338.0, 780.0, 152.0)
	return bounds.encloses(foot_rect(point))


func interact(id: String) -> void:
	if dialogue.size() > 0 or active_overlay != null or switching:
		return
	match id:
		"east_cab":
			if not recorder_taken:
				recorder_taken = true
				TurnState.set_flag(Act3Data.FLAG_RECORDER_TAKEN, true)
				TurnState.unlock_item("e_recorder")
				_play_sfx("tape_click", -14.0)
				_fly_item("e_recorder", Vector2(720.0, 222.0))
				speak(Act3Data.DLG_C01_RECORDER_PICK, func() -> void:
					_refresh_hud()
					_save_checkpoint("第三幕 · 已取旧录音机")
				)
			else:
				announce("东屋旧柜子空着。带好录音机出门去街尾吴叔修理店。")
		"leave_home":
			if not recorder_taken:
				announce("先翻看东屋柜子里的老式录音机再出门吧。")
				return
			_transition_to(1, Vector2(100.0, 366.0), func() -> void:
				stage = Act3Data.STAGE_C01_STREET
				_refresh_hud()
				announce("沿着晨风里的老街往东走，街尾就是吴叔修理店。")
			)
		"zhou_morning":
			zhou_morning_seen = true
			speak(Act3Data.DLG_C01_ZHOU_MORNING)
		"playground_morning":
			announce("旧游乐园路灯还在泛白的天色里昏黄微亮，空秋千在晨风里轻轻一晃。")
		"back_home":
			_transition_to(0, Vector2(204.0, 412.0))
		"enter_shop":
			_play_sfx("bell_door", -15.0)
			_transition_to(2, Vector2(210.0, 410.0), func() -> void:
				stage = Act3Data.STAGE_C01_SHOP_WAIT
				bell_swing_t = 1.0
				_refresh_hud()
				speak(Act3Data.DLG_C01_SHOP_WAIT)
			)
		"tape_rack":
			if not tape_spotted:
				tape_spotted = true
				TurnState.set_flag(Act3Data.FLAG_TAPE_SPOTTED, true)
				TurnState.unlock_item("e_tape_atang")
				_fly_item("e_tape_atang", Vector2(200.0, 146.0))
				_play_sfx("tape_click", -15.0)
				speak(Act3Data.DLG_C01_TAPE_FOUND, func() -> void:
					stage = Act3Data.STAGE_C02_REPAIR
					_refresh_hud()
					announce("把录音机铺在修理台报纸上，替吴叔查查烧坏的一处。")
					_save_checkpoint("第三幕 · 修理台查电")
				)
			elif tape_locked:
				announce("写着「给阿棠，明天九点，老地方。」的磁带，已经锁在柜台最底下抽屉里。")
			else:
				_open_viewer("tape")
		"wu_bench":
			if not tape_spotted:
				announce("吴叔正低头拆录音机壳子。坐下来等待时，先去左边货架看看那排旧磁带吧。")
				return
			if not repair_solved:
				_open_repair_puzzle()
			else:
				announce("换过滤波电容 C3 的录音机放在台面上平稳转动。")
		"tang_spot":
			_open_tang_checklist_then_album()
		"leave_shop":
			if not tape_locked:
				announce("先陪唐棠和吴叔告别完再回老宅吧。")
				return
			var on_enter_dream: Callable = func() -> void:
				stage = Act3Data.STAGE_C04_DREAM
				tang_road_state = 0
				tang_walk_away_t = 0.0
				_refresh_hud()
				_show_curtain("第 三 幕 · 梦", "吴长庚的梦", "夕照空教室 · 青灰土路 · 00:18 磁带")
				speak(Act3Data.DLG_C04_CLASSROOM)
				_save_checkpoint("第三幕 · 吴长庚的梦")
			_transition_to(3, Vector2(180.0, 360.0), on_enter_dream, "dream_in")
		"classroom_tang":
			speak(Act3Data.DLG_C04_CLASSROOM)
		"dirt_road":
			if not dream_road_spoken:
				dream_road_spoken = true
				TurnState.set_flag(Act3Data.FLAG_DREAM_ROAD_SPOKEN, true)
			_play_sfx("rain_frogs", -12.0)
			var road_done: Callable = func() -> void:
				tang_road_state = 2
				_refresh_hud()
				announce("往前走近十年后的磁带卡座，试试把磁带倒回到 00:18 留言处。")
			var road_hooks: Dictionary = {}
			road_hooks[0] = func() -> void:
				tang_road_state = 1
				tang_walk_away_t = 0.0
			road_hooks[1] = func() -> void:
				tang_road_state = 1
			road_hooks[2] = func() -> void:
				tang_road_state = 1
			road_hooks[3] = func() -> void:
				tang_road_state = 2
				tang_walk_away_t = 0.0
			speak(Act3Data.DLG_C04_DIRT_ROAD, road_done, road_hooks)
		"tape_deck":
			if not dream_road_spoken:
				announce("先走上中间的青灰土路，听清年少时卡在喉咙里的那句话。")
				return
			if not tape_rewound:
				_open_tape_rewind_puzzle()
			else:
				_wake_to_epilogue_night()
		"mama_door":
			if not mama_call_heard:
				mama_call_heard = true
				TurnState.set_flag(Act3Data.FLAG_MAMA_CALL_HEARD, true)
				_play_sfx("phone_muffled", -12.0)
				var phone_done: Callable = func() -> void:
					mama_door_dark = true
					_refresh_hud()
					announce("回到客厅西窗微凉的月光下，掏出兜里的旧手表看一看。")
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
				TurnState.unlock_item("e_mama_eggs")
				_fly_item("e_mama_eggs", Vector2(236.0, 270.0))
				var dawn_done: Callable = func() -> void:
					mama_waving = true
					bus_departing = false
					bus_drive_t = 0.0
					_refresh_hud()
					announce("沿巷口走上开往狼城的中巴车。")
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
				announce("回头和追出来的妈妈说一声再走吧。")
				return
			bus_departing = true
			bus_drive_t = 0.0
			var on_enter_factory: Callable = func() -> void:
				bus_departing = false
				bus_drive_t = 0.0
				stage = Act3Data.STAGE_E03_FACTORY
				TurnState.current_act = "ending"
				_refresh_hud()
				_show_curtain("尾 声 · 狼城", "罐头厂流水线", "贴标封口 · 离开的下一步")
				announce("回到了城里的罐头厂工位（按 E 重复手头的贴标工序）。")
				_save_checkpoint("尾声 · 狼城罐头厂")
			_transition_to(5, Vector2(210.0, 412.0), on_enter_factory, "factory_wipe")
		"workstation":
			_step_factory_conveyor()
		"can_pile":
			announce("退回来的过期凤梨罐头黄澄澄堆成小山——没有它们，人照样活；可明天又有新罐头了。")


func _open_repair_puzzle() -> void:
	var p := RepairPuzzle.new()
	_set_overlay(p)
	p.solved.connect(func() -> void:
		_close_overlay()
		repair_solved = true
		TurnState.set_flag(Act3Data.FLAG_REPAIR_SOLVED, true)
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
		_refresh_hud()
		var arr_done: Callable = func() -> void:
			stage = Act3Data.STAGE_C03_FAREWELL
			tang_holding_deck = true
			tang_seated = true
			stool_wiped = true
			water_placed = true
			wu_wipe_rinse_t = 0.0
			car_slide_t = 1.0
			tang_walk_t = 1.0
			_play_sfx("water_rinse", -16.0)
			_refresh_hud()
			announce("上前陪唐棠看看搬家清单与她手机里孙子的照片。")
			_save_checkpoint("第三幕 · 唐棠前来告别")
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
	)
	p.closed.connect(_close_overlay)


func _open_tang_checklist_then_album() -> void:
	var v := TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode("checklist")
	TurnState.set_flag(Act3Data.FLAG_CHECKLIST_SEEN, true)
	TurnState.unlock_item("e_tang_checklist")
	v.closed.connect(func() -> void:
		v.open_mode("phone_album")
		UiChrome.animate_modal_open(v, 0.14)
		TurnState.set_flag(Act3Data.FLAG_PHOTO_SEEN, true)
		TurnState.unlock_item("e_grandson_photo")
	)
	v.album_finished.connect(func() -> void:
		_close_overlay()
		_play_sfx("car_hum", -10.0)
		var farewell_done: Callable = func() -> void:
			car_present = false
			_car_departing = false
			car_depart_t = 1.0
			tang_present = false
			tang_seated = false
			tang_holding_deck = false
			wu_at_door = false
			tape_locked = true
			_play_sfx("tape_click", -14.0)
			_refresh_hud()
			announce("柜台底抽屉合上了。从店门离开回老宅休息吧。")
			_save_checkpoint("第三幕 · 告别后回老宅")
		var farewell_hooks: Dictionary = {}
		farewell_hooks[0] = func() -> void:
			_pip_mode = ""
		farewell_hooks[1] = func() -> void:
			tang_holding_deck = false
			_play_sfx("car_hum", -12.0, 1.12)
		farewell_hooks[2] = func() -> void:
			tang_seated = false
		farewell_hooks[3] = func() -> void:
			wu_at_door = true
		farewell_hooks[4] = func() -> void:
			tang_present = false
			tang_seated = false
			tang_holding_deck = false
			wu_at_door = true
			_car_departing = true
			car_depart_t = 0.0
			_play_sfx("car_hum", -11.0, 0.92)
		farewell_hooks[5] = func() -> void:
			wu_at_door = false
			tape_locked = true
			_pip_mode = "lock_tape"
			_pip_t = 0.0
			_play_sfx("tape_click", -14.0)
		speak(Act3Data.DLG_C03_TAPE_MACHINE, farewell_done, farewell_hooks)
	)


func _open_tape_rewind_puzzle() -> void:
	var tp := TapeRewindPuzzle.new()
	_set_overlay(tp)
	tp.solved.connect(func() -> void:
		_close_overlay()
		tape_rewound = true
		TurnState.set_flag(Act3Data.FLAG_TAPE_REWOUND, true)
		_refresh_hud()
		speak([
			["旁白", "磁带停在 00:18。雨水与蝉鸣后面那半句轻声告白缓缓流出来，却又渐渐溶进天快亮前的挂钟声里。"],
			["旁白", "你睁开眼。老宅头顶灰蒙蒙的天花板有一道细裂纹，从墙角一直爬到吊灯那里，像一条干了的河。"],
		], _wake_to_epilogue_night)
	)
	tp.closed.connect(_close_overlay)


func _wake_to_epilogue_night() -> void:
	var on_wake: Callable = func() -> void:
		stage = Act3Data.STAGE_E01_HOME_NIGHT
		TurnState.current_act = "ending"
		is_dawn_leave = false
		mama_door_dark = false
		_refresh_hud()
		_show_curtain("尾 声", "老宅最后一夜", "虚掩的房门 · 月光下的旧手表")
		announce("十一假期的最后一天夜晚。先去听听妈妈房门里的动静。")
		_save_checkpoint("尾声 · 假期最后一夜")
	_transition_to(4, Vector2(310.0, 392.0), on_wake, "wake_out")


func _open_watch_moon_viewer() -> void:
	var v := TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode("watch_moon")
	v.watch_decided.connect(func(choice_id: String) -> void:
		_close_overlay()
		watch_decided = true
		TurnState.set_flag(Act3Data.FLAG_WATCH_DECIDED, true)
		TurnState.set_flag(Act3Data.FLAG_WATCH_CHOICE, choice_id)
		_play_sfx("tape_click", -18.0, 0.85)
		speak([
			["旁白", "你看着掌心这只走得很慢的旧手表很久。最终什么也没拨，只把它稳稳放回兜里。"],
		], func() -> void:
			var on_dawn: Callable = func() -> void:
				stage = Act3Data.STAGE_E02_DAWN_LEAVE
				is_dawn_leave = true
				mama_waving = false
				bus_departing = false
				bus_drive_t = 0.0
				_refresh_hud()
				_show_curtain("尾 声 · 清晨", "老宅门槛别母", "热煮鸡蛋 · 开往狼城的中巴")
				announce("天亮了。去门口和妈妈打声招呼再上车。")
				_save_checkpoint("尾声 · 清晨门槛别母")
			_transition_to(4, Vector2(440.0, 344.0), on_dawn, "wake_out")
		)
	)


func _open_viewer(item_mode: String) -> void:
	var v := TangPropsViewer.new()
	_set_overlay(v)
	v.open_mode(item_mode)
	v.closed.connect(_close_overlay)


func _on_journal_inspect(item_id: String) -> void:
	if stage == Act3Data.STAGE_DONE:
		return
	match item_id:
		"e_recorder": _open_viewer("recorder")
		"e_tape_atang": _open_viewer("tape")
		"e_tang_checklist": _open_viewer("checklist")
		"e_grandson_photo": _open_viewer("phone_album")


func _step_factory_conveyor() -> void:
	if factory_cans >= 3:
		return
	factory_cans += 1
	stamper_hit_t = 1.0
	_play_sfx("can_clang", -14.0, 0.94 + float(factory_cans) * 0.06)
	match factory_cans:
		1:
			announce("又一罐黄澄澄的凤梨罐头贴好标签滑过流水线。机器转，你也转。")
		2:
			announce("扭头看一眼：上个月还在身旁的小伙子，这个月已经换成陌生的中年工牌。")
		_:
			TurnState.set_flag(Act3Data.FLAG_FACTORY_DONE, true)
			TurnState.unlock_item("e_pineapple_can")
			_fly_item("e_pineapple_can", Vector2(780.0, 340.0))
			var e03_done: Callable = func() -> void:
				_e03_cinema_active = false
				e03_cinema_hold_t = 0.0
				stage = Act3Data.STAGE_DONE
				_show_ending_card()
			var e03_hooks: Dictionary = {}
			e03_hooks[0] = func() -> void:
				_e03_cinema_active = true
				_pip_mode = ""
			e03_hooks[1] = func() -> void:
				_pip_mode = "pineapple_cans"
				_pip_t = 0.0
				_play_sfx("can_clang", -13.0, 0.96)
			e03_hooks[2] = func() -> void:
				_pip_mode = "badge_109"
				_pip_t = 0.0
			e03_hooks[3] = func() -> void:
				_pip_mode = ""
			speak(Act3Data.DLG_E03_FACTORY_END, e03_done, e03_hooks)
	_refresh_hud()


func _show_ending_card() -> void:
	_show_final_ending()


func _show_final_ending() -> void:
	stage = Act3Data.STAGE_DONE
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

	var h1 := Styles.make_label("全 剧 终", 36, GOLD, 440.0, HORIZONTAL_ALIGNMENT_CENTER)
	h1.position = Vector2(260.0, 56.0)
	panel.add_child(h1)

	var ep := Styles.make_label("「也是。明天，又有新罐头了。真好啊——离开的下一步，是哪里呢。」", 16, PAPER, 760.0, HORIZONTAL_ALIGNMENT_CENTER)
	ep.position = Vector2(100.0, 114.0)
	panel.add_child(ep)

	var card := ColorRect.new()
	card.color = Color("#161d22")
	card.position = Vector2(90.0, 158.0)
	card.size = Vector2(780.0, 276.0)
	panel.add_child(card)

	var top_rule := ColorRect.new()
	top_rule.color = GOLD_DIM
	top_rule.position = Vector2(90.0, 158.0)
	top_rule.size = Vector2(780.0, 2.0)
	panel.add_child(top_rule)

	var card_deco := Control.new()
	card_deco.size = Vector2(960.0, 600.0)
	card_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_deco.draw.connect(func() -> void:
		var frame_r := Rect2(90.0, 158.0, 780.0, 276.0)
		card_deco.draw_rect(frame_r, Color(GOLD_DIM, 0.52), false, 1.3)
		card_deco.draw_rect(frame_r.grow(-5.0), Color(GOLD_DIM, 0.22), false, 1.0)
		UiChrome.draw_corner_flourishes(card_deco, frame_r, GOLD, 12.0, 1.8)
		card_deco.draw_line(Vector2(370.0, 104.0), Vector2(466.0, 104.0), Color(GOLD_DIM, 0.55), 1.0)
		UiChrome.draw_diamond(card_deco, Vector2(480.0, 104.0), 4.0, GOLD)
		card_deco.draw_line(Vector2(494.0, 104.0), Vector2(590.0, 104.0), Color(GOLD_DIM, 0.55), 1.0)
	)
	panel.add_child(card_deco)

	var summary_lines := PackedStringArray([
		"· 序章「归乡」：" + ("翻看《旧日记》与泛黄合影后带上了那只走得很慢的旧手表" if TurnState.knows_item("e_diary") else "拾起旧手表重走午后老街与 17:30 傍晚"),
		"· 第一幕「未寄出的信笺」：" + ("查清 2023.08.17 同日对照" if TurnState.has_flag("reread_done") else "收集旧物线索") + " · " + ("递出真相信" if str(TurnState.get_flag("a1_ending_id", "")).contains("give") else "默然收下信笺"),
		"· 第二幕「白昼与提灯人」：" + ("沉默收起警示牌，晨光留白" if str(TurnState.get_flag("a2_ending_locked", "")) != "branch_b" else "出示警示牌与拧平的螺丝"),
		"· 第三幕「街尾修理店」：修通 220uF 滤波电容，见证唐棠与吴叔的无声告别，倒带至 00:18 寻回未出口的话",
		"· 尾声「罐头厂」：听见妈妈门后低语，最终把旧手表安稳放回兜里，踏上回城工位",
	])
	var sum_lbl := Styles.make_label("\n\n".join(summary_lines), 14, Color("#ded6c2"), 720.0, HORIZONTAL_ALIGNMENT_LEFT)
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	sum_lbl.position = Vector2(120.0, 178.0)
	panel.add_child(sum_lbl)
	sum_lbl.size = Vector2(720.0, 240.0)

	var j_btn := Styles.make_button("翻阅全作手记 [I]", 15, 190.0, 42.0)
	j_btn.position = Vector2(170.0, 466.0)
	j_btn.pressed.connect(func() -> void:
		JournalUI.open()
	)
	panel.add_child(j_btn)

	var replay_btn := Styles.make_button("重开一局（新游戏）", 15, 200.0, 42.0)
	replay_btn.position = Vector2(380.0, 466.0)
	replay_btn.pressed.connect(func() -> void:
		TurnState.reset()
		get_tree().change_scene_to_file("res://prologue.tscn")
	)
	panel.add_child(replay_btn)

	var back_btn := Styles.make_button("回到标题", 15, 190.0, 42.0)
	back_btn.position = Vector2(600.0, 466.0)
	back_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://title/title.tscn")
	)
	panel.add_child(back_btn)
	UiChrome.animate_modal_open(panel, 0.22)
	back_btn.grab_focus()


func jump_to_stage_for_test(target_stage: String) -> void:
	active_overlay = null
	for ch in _overlay_layer.get_children():
		ch.queue_free()
	dialogue.clear()
	_dialogue_hooks.clear()
	_dialogue_line_idx = 0
	if _ending_layer != null:
		_ending_layer.queue_free()
		_ending_layer = null
	recorder_taken = false
	zhou_morning_seen = false
	tape_spotted = false
	repair_solved = false
	car_present = false
	tang_present = false
	tang_seated = false
	tang_holding_deck = false
	stool_wiped = false
	water_placed = false
	tape_locked = false
	dream_road_spoken = false
	tape_rewound = false
	mama_call_heard = false
	watch_decided = false
	is_dawn_leave = false
	eggs_given = false
	factory_cans = 0
	match target_stage:
		Act3Data.STAGE_C02_REPAIR:
			area = 2
			stage = Act3Data.STAGE_C02_REPAIR
			recorder_taken = true
			tape_spotted = true
			player = Vector2(490.0, 330.0)
		Act3Data.STAGE_C03_FAREWELL:
			area = 2
			stage = Act3Data.STAGE_C03_FAREWELL
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			car_present = true
			tang_present = true
			tang_seated = true
			tang_holding_deck = true
			stool_wiped = true
			water_placed = true
			player = Vector2(366.0, 380.0)
		Act3Data.STAGE_C04_DREAM:
			area = 3
			stage = Act3Data.STAGE_C04_DREAM
			recorder_taken = true
			tape_spotted = true
			repair_solved = true
			tape_locked = true
			player = Vector2(180.0, 360.0)
		Act3Data.STAGE_E01_HOME_NIGHT:
			area = 4
			stage = Act3Data.STAGE_E01_HOME_NIGHT
			TurnState.current_act = "ending"
			is_dawn_leave = false
			tape_rewound = true
			player = Vector2(640.0, 340.0)
		Act3Data.STAGE_E03_FACTORY:
			area = 5
			stage = Act3Data.STAGE_E03_FACTORY
			TurnState.current_act = "ending"
			is_dawn_leave = true
			eggs_given = true
			player = Vector2(360.0, 390.0)
	_reset_anim_vars()
	camera_center = _camera_target()
	world.scale = Vector2.ONE
	world.position = Vector2(480.0, 270.0) - camera_center
	_refresh_hud()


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


func _physics_process(delta: float) -> void:
	if switching or stage == Act3Data.STAGE_DONE or active_overlay != null or not dialogue.is_empty() or JournalUI.is_open():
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
		if step_distance >= 44.0:
			step_distance = 0.0
			_play_sfx("stone" if area in [1, 2, 5] else "wood", -21.0, randf_range(0.92, 1.06), footsteps)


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
	var lead := ProceduralArt.facing_vector(direction) * CAM_LEAD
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

	if code == KEY_E:
		var id: String = nearby()
		if not id.is_empty():
			interact(id)
			get_viewport().set_input_as_handled()


func _current_guide_id() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING:
			if area == 0:
				return "east_cab" if not recorder_taken else "leave_home"
			if area == 1:
				return "enter_shop"
		Act3Data.STAGE_C01_STREET:
			if area == 0:
				return "leave_home"
			if area == 1:
				return "enter_shop"
		Act3Data.STAGE_C01_SHOP_WAIT:
			if area == 1:
				return "enter_shop"
			if area == 2:
				return "tape_rack"
		Act3Data.STAGE_C02_REPAIR:
			if area == 1:
				return "enter_shop"
			if area == 2:
				return "wu_bench" if not repair_solved else "leave_shop"
		Act3Data.STAGE_C02_TANG, Act3Data.STAGE_C03_FAREWELL:
			if area == 2:
				return "leave_shop" if tape_locked else "tang_spot"
		Act3Data.STAGE_C04_DREAM:
			if area == 3:
				return "dirt_road" if not dream_road_spoken else "tape_deck"
		Act3Data.STAGE_E01_HOME_NIGHT:
			if area == 4:
				return "mama_door" if not mama_call_heard else "moon_watch"
		Act3Data.STAGE_E02_DAWN_LEAVE:
			if area == 4:
				return "mama_threshold" if not eggs_given else "bus_leave"
		Act3Data.STAGE_E03_FACTORY:
			if area == 5:
				return "workstation"
	return ""


func objective() -> String:
	match stage:
		Act3Data.STAGE_C01_MORNING:
			return "翻出东屋柜里的老式录音机后出门" if not recorder_taken else "带旧录音机沿左侧门出门，去街尾吴叔修理店"
		Act3Data.STAGE_C01_STREET:
			return "沿着晨光老街向东走到街尾吴叔修理店"
		Act3Data.STAGE_C01_SHOP_WAIT:
			return "坐在店里等吴叔拆机时，先查看左侧货架的旧磁带"
		Act3Data.STAGE_C02_REPAIR:
			return "走到吴叔修理台帮着排查烧坏的滤波电容"
		Act3Data.STAGE_C02_TANG, Act3Data.STAGE_C03_FAREWELL:
			return "离开修理店回老宅休息" if tape_locked else "走近柜台前陪唐棠与吴叔核对搬家清单和照片"
		Act3Data.STAGE_C04_DREAM:
			if not dream_road_spoken:
				return "沿青灰土路向前走，听完年少时的那个路口问答"
			return "在卡座把磁带倒回到 00:18 / 12 分处听留言" if not tape_rewound else "前去唤醒迎向天亮"
		Act3Data.STAGE_E01_HOME_NIGHT:
			return "夜里起夜先听一听妈妈虚掩房门里的电话声" if not mama_call_heard else "到月光下掏出兜里的旧手表看一眼"
		Act3Data.STAGE_E02_DAWN_LEAVE:
			return "和门槛边追出来的妈妈道别" if not eggs_given else "走到右侧巷口上车回狼城"
		Act3Data.STAGE_E03_FACTORY:
			return "回到罐头厂工位，按 [E] 完成流水线贴标 (%d/3)" % factory_cans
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
	if spk.begins_with("我") or spk == "独白" or spk == "吴长庚（梦）":
		foot = player
		accent = UiChrome.SAGE
		valid = true
	elif spk == "吴叔":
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
	elif spk.begins_with("妈妈"):
		accent = GOLD
		if area == 4:
			foot = Vector2(236.0, 294.0) if is_dawn_leave else Vector2(716.0, 256.0)
			valid = true
	if valid:
		UiChrome.draw_speaker_halo(world, foot, elapsed, accent)


func _draw_world() -> void:
	match area:
		0:
			Act3Art.draw_area_0_home_morning(world, font, elapsed, {"recorder_taken": recorder_taken})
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
			})
		3:
			Act3Art.draw_area_3_dream(world, font, elapsed, {
				"road_spoken": dream_road_spoken,
				"tape_rewound": tape_rewound,
				"tang_road_state": tang_road_state,
				"tang_walk_away_t": tang_walk_away_t,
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
				"neighbor_swapped": factory_cans >= 2,
				"stamper_hit_t": stamper_hit_t,
				"e03_cinema_hold_t": e03_cinema_hold_t,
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

	if _dlg_bar_t > 0.01:
		UiChrome.draw_dialogue_cinematic_bars(self, _dlg_bar_t)

	if area == 5 and e03_cinema_hold_t > 0.01:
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
	if not has_dlg and not switching and active_overlay == null:
		near_id = nearby()
		if not near_id.is_empty() and pts.has(near_id):
			var tip_entry: Array = pts[near_id] as Array
			nearby_tip = str(tip_entry[1])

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
	elif not switching and active_overlay == null:
		var gid: String = _current_guide_id()
		if not gid.is_empty() and gid != near_id and pts.has(gid):
			var g_entry: Array = pts[gid] as Array
			var g_pt: Vector2 = world.position + (g_entry[0] as Vector2) * _dialogue_zoom
			UiChrome.draw_guide_marker(self, g_pt, elapsed)
		if not near_id.is_empty() and pts.has(near_id):
			var n_entry: Array = pts[near_id] as Array
			var n_pt: Vector2 = world.position + (n_entry[0] as Vector2) * _dialogue_zoom
			UiChrome.draw_interact_prompt(self, font, n_pt, nearby_tip, elapsed)

	var curtain_vis: bool = _curtain_age >= 0.0 and _curtain_age < 2.8 and not _curtain_title.is_empty() and _pip_mode.is_empty()
	if dialogue.is_empty() and not curtain_vis:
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
