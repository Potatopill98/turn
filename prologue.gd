extends Node2D

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const Styles = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Opening = preload("res://ui/prologue_opening.gd")
const TownActors = preload("res://world/prologue_town_actors.gd")
const AnimFx = preload("res://world/anim_fx.gd")

const STONE = preload("res://audio/prologue/stone.wav")
const MUD_SFX = preload("res://audio/prologue/mud.wav")
const WOOD = preload("res://audio/prologue/wood.wav")
const HINGE = preload("res://audio/prologue/hinge.wav")
const LATCH = preload("res://audio/prologue/latch.wav")
const DOOR_CLOSE = preload("res://audio/prologue/door_close.wav")
const PAGE = preload("res://audio/prologue/page.wav")
const TICK = preload("res://audio/prologue/tick.wav")
const WATCH_CHIME = preload("res://audio/prologue/watch_chime.wav")
const FREEZER_SFX = preload("res://audio/prologue/freezer.wav")
const CHILDREN_LAUGH = preload("res://audio/prologue/children_laugh.wav")
const RADIO_STATIC = preload("res://audio/prologue/radio_static.wav")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM

const FOOT_HALF_W := 10.0
const FOOT_H := 8.0
const CAM_LEAD := 24.0
const DIALOG_DOLLY := 30.0
const DIARY_TEXT := "我要离开这里\n也走不远"

const AREA_SIZES := [
	Vector2(960, 540),
	Vector2(1860, 580),
	Vector2(960, 540),
	Vector2(960, 540),
	Vector2(960, 540),
]
const AREA_ZOOMS := [1.0, 1.08, 1.0, 1.0, 1.0]
const STARTS := [
	Vector2(450, 430),
	Vector2(130, 415),
	Vector2(480, 455),
	Vector2(215, 445),
	Vector2(215, 425),
]
const NAMES := ["镇口", "小镇老街", "老宅门前", "老宅 · 客厅", "老宅 · 我的房间"]
const MUD_RECT := Rect2(590, 325, 210, 140)

const POINTS := {
	# Area 0: 镇口
	"sign": [Vector2(324, 342), "看看镇口红漆牌子"],
	"to_street": [Vector2(855, 385), "往小镇老街"],
	# Area 1: 小镇老街 (1860x580)
	"to_gate": [Vector2(75, 415), "回镇口"],
	"to_yard": [Vector2(310, 215), "往老宅"],
	"chen": [Vector2(590, 314), "和老陈打招呼"],
	"zhou": [Vector2(960, 332), "看看老周在做什么"],
	"play": [Vector2(1310, 442), "看看街心空地"],
	"wu": [Vector2(1660, 324), "和吴叔打招呼"],
	# Area 2: 老宅门前
	"yard_out": [Vector2(480, 478), "回老街"],
	"yard_in": [Vector2(480, 268), "进入老宅"],
	"shoes_door": [Vector2(568, 276), "看看门口的两双鞋"],
	# Area 3: 老宅 · 客厅
	"hall_out": [Vector2(165, 462), "推门回院子"],
	"bedroom": [Vector2(820, 295), "去我的房间"],
	"sofa": [Vector2(250, 326), "看看布沙发"],
	"cup": [Vector2(413, 402), "看看半杯水"],
	"photo_1998": [Vector2(645, 408), "看看玻璃下的泛黄合影"],
	"clock": [Vector2(535, 276), "看看墙上的老钟"],
	# Area 4: 老宅 · 我的房间
	"room_out": [Vector2(158, 425), "回客厅"],
	"grandma_note": [Vector2(448, 310), "看看奶奶的针线篮"],
	"diary": [Vector2(575, 326), "翻开旧日记"],
	"watch": [Vector2(678, 326), "拿起旧表"],
	"chair": [Vector2(625, 405), "坐在书桌前"],
}

const PICKUP_SHORT := {
	"e_sign": "红牌",
	"e_footprints": "脚印",
	"e_clock": "墙钟",
	"e_old_photo_1998": "合影",
	"e_grandma_note": "便签",
	"e_diary": "日记",
	"e_watch": "旧表",
	"e_soda": "汽水",
}

var area := 0
var phase := 0 # 0: 回宅途中 1: 午后逛街 2: 傍晚17:30返家 3: 序章完
var player := STARTS[0]
var velocity := Vector2.ZERO
var direction := 0
var walk_distance := 0.0
var step_distance := 0.0
var left_foot := false
var moving := false
var camera_center := Vector2(480, 270)
var zoom := 1.12
var arrival_zoom := 1.0
var world := Node2D.new()
var actors := TownActors.new()
var footsteps := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var ambient_player := AudioStreamPlayer.new()
var radio_player := AudioStreamPlayer.new()
var clock_player := AudioStreamPlayer.new()
var fx: AnimFx = null

var story_done := false
var switching := false
var fade := 0.0
var dusk_blend := 0.0
var dusk_progress := 0.0
var ending_hallway_glow := 0.0
var elapsed := 0.0

var dialogue: Array = []
var dialogue_clock := 0.0
var dialogue_done := Callable()
var _dialogue_open_t: float = 1.0
var _last_obj_text: String = ""
var _obj_pulse_t: float = 0.0
var _curtain_tag: String = ""
var _curtain_title: String = ""
var _curtain_sub: String = ""
var _curtain_age: float = 99.0

var diary_open := false
var photo_open := false
var note_open := false
var checking_watch := false
var watch_closeup_evening := false
var phone_closeup := false
var phone_closeup_time := 0.0
var soda_closeup := false
var soda_closeup_time := 0.0

var sign_seen := false
var watch_taken := false
var visited_chen := false
var visited_zhou := false
var visited_wu := false
var reached_home := false
var entered_bedroom := false
var dusk_home_noticed := false
var sitting := false

var footprints_triggered := false
var footprints: Array = []
var footprint_time := 0.0
var footprint_sfx_stage := 0

var seen_clock := false
var wall_clock_armed := false
var clock_reversed := false
var clock_tick := 10
var clock_accum := 0.0
var clock_hold := 0.0

var laugh_cooldown := 0.0
var static_cooldown := 0.0

var toast := ""
var toast_time := 0.0
var _pickup_flown: Dictionary = {}
var _pickup_queue: Array = []

var _hud_layer: CanvasLayer = null
var _area_label: Label = null
var _minimap_label: Label = null
var _phase_label: Label = null
var _count_label: Label = null
var _journal_btn: Button = null
var _opening_layer: CanvasLayer = null
var _completion_layer: CanvasLayer = null
var font: Font
var hand_font: Font


func _ready() -> void:
	font = Styles.font()
	hand_font = Styles.hand()

	world.z_index = -1
	world.draw.connect(draw_world)
	add_child(world)

	actors.visible = false
	actors.active = false
	world.add_child(actors)

	for ch in [footsteps, effects, ambient_player, radio_player, clock_player]:
		add_child(ch)

	fx = AnimFx.new()
	fx.layer = 18
	add_child(fx)

	_build_hud()
	_refresh_hud()

	var saved := TurnState.consume_pending_restore("res://prologue.tscn")
	if not saved.is_empty():
		_apply_saved_state(saved)
		return

	_opening_layer = CanvasLayer.new()
	_opening_layer.layer = 25
	add_child(_opening_layer)
	var opening := Opening.new()
	opening.size = Vector2(960, 600)
	opening.finished.connect(func() -> void:
		_on_story_done()
		if is_instance_valid(_opening_layer):
			_opening_layer.queue_free()
			_opening_layer = null
	)
	_opening_layer.add_child(opening)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	_hud_layer.visible = false
	add_child(_hud_layer)

	var root := Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.08, 0.11, 0.12, 0.84)
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(960, 44)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_bar)

	var top_line := ColorRect.new()
	top_line.color = Color(GOLD_DIM, 0.45)
	top_line.position = Vector2(0, 43)
	top_line.size = Vector2(960, 1)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_line)

	_area_label = Styles.make_label("镇口", 17, PAPER, 260.0)
	_area_label.position = Vector2(20, 10)
	root.add_child(_area_label)

	var map_box := ColorRect.new()
	map_box.color = Color(0.12, 0.16, 0.17, 0.92)
	map_box.position = Vector2(316, 8)
	map_box.size = Vector2(268, 28)
	map_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(map_box)
	var map_border := ColorRect.new()
	map_border.color = Color(GOLD_DIM, 0.55)
	map_border.position = Vector2(316, 8)
	map_border.size = Vector2(268, 1)
	map_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(map_border)
	_minimap_label = Styles.make_label("镇口 — 老街 — ★老宅", 12, GOLD, 260.0, HORIZONTAL_ALIGNMENT_CENTER)
	_minimap_label.position = Vector2(320, 13)
	root.add_child(_minimap_label)

	_phase_label = Styles.make_label("● 午后", 13, GOLD, 150.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_phase_label.position = Vector2(598, 13)
	root.add_child(_phase_label)

	_journal_btn = Styles.make_button("手记  I", 13, 92.0, 28.0)
	_journal_btn.position = Vector2(760, 8)
	_journal_btn.focus_mode = Control.FOCUS_NONE
	_journal_btn.pressed.connect(_on_journal_button_pressed)
	root.add_child(_journal_btn)

	_count_label = Styles.make_label("旧物 0/8", 12, Color(PAPER, 0.86), 88.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_count_label.position = Vector2(858, 14)
	root.add_child(_count_label)


func _on_journal_button_pressed() -> void:
	if not story_done or switching or phase == 3 or diary_open or photo_open or note_open or not dialogue.is_empty():
		return
	JournalUI.open()


func _refresh_hud() -> void:
	if _hud_layer == null:
		return
	_hud_layer.visible = story_done and phase != 3
	if _area_label != null:
		_area_label.text = NAMES[area]
	if _minimap_label != null:
		match area:
			0: _minimap_label.text = "●镇口 — 老街 — ★老宅"
			1: _minimap_label.text = "镇口 — ●老街 — ★老宅"
			2: _minimap_label.text = "镇口 — 老街 — ★老宅门前"
			3: _minimap_label.text = "老宅 · ●客厅 — 卧室"
			4: _minimap_label.text = "老宅 · 客厅 — ●卧室"
	if _phase_label != null:
		if phase >= 2:
			_phase_label.text = "● 傍晚 17:30"
			_phase_label.add_theme_color_override("font_color", Color("#f5b57a"))
		else:
			_phase_label.text = "● 午后"
			_phase_label.add_theme_color_override("font_color", GOLD)
	if _count_label != null:
		var count := 0
		for id in PICKUP_SHORT.keys():
			if TurnState.knows_item(str(id)):
				count += 1
		_count_label.text = "旧物 %d/8" % count


func _trigger_curtain(tag: String, title: String, sub: String) -> void:
	_curtain_tag = tag
	_curtain_title = title
	_curtain_sub = sub
	_curtain_age = 0.0


func _on_story_done() -> void:
	story_done = true
	TurnState.start_act("prologue")
	TurnState.set_flag("procedural_mode", true)
	set_area(0, STARTS[0])
	direction = 2
	_refresh_hud()
	_autosave()
	_trigger_curtain("序  章", "归  乡", "大巴停稳在午后的老镇口")
	announce("WASD 移动  ·  沿石板路穿过小镇老街，先回老宅。")


func _apply_saved_state(saved: Dictionary) -> void:
	story_done = true
	TurnState.set_flag("procedural_mode", true)
	phase = int(saved.get("phase", 0))
	sign_seen = bool(saved.get("sign_seen", false))
	watch_taken = bool(saved.get("watch_taken", false))
	visited_chen = bool(saved.get("visited_chen", false))
	visited_zhou = bool(saved.get("visited_zhou", false))
	visited_wu = bool(saved.get("visited_wu", false))
	reached_home = bool(saved.get("reached_home", false))
	entered_bedroom = bool(saved.get("entered_bedroom", false))
	dusk_home_noticed = bool(saved.get("dusk_home_noticed", false))
	seen_clock = bool(saved.get("seen_clock", false))
	clock_reversed = bool(saved.get("clock_reversed", false))
	footprints_triggered = bool(saved.get("footprints_triggered", false))
	dusk_blend = 1.0 if phase >= 2 else 0.0
	dusk_progress = 0.55 if phase >= 2 else 0.0
	var saved_area := clampi(int(saved.get("area", 0)), 0, AREA_SIZES.size() - 1)
	var px := float(saved.get("px", STARTS[saved_area].x))
	var py := float(saved.get("py", STARTS[saved_area].y))
	set_area(saved_area, Vector2(px, py))
	actors._zhou_look_t = 1.0 if visited_zhou else 0.0
	_refresh_hud()
	announce("已恢复上次进度：" + NAMES[area])


func _autosave() -> void:
	if not story_done or phase >= 3 or OS.get_environment("TURN_PROLOGUE_QA") == "1":
		return
	var phase_names: PackedStringArray = ["回宅途中", "午后老街", "傍晚返家"]
	var phase_name: String = phase_names[clampi(phase, 0, 2)]
	TurnState.save_progress("res://prologue.tscn", "序章 · %s（%s）" % [NAMES[area], phase_name], {
		"area": area,
		"phase": phase,
		"px": player.x,
		"py": player.y,
		"sign_seen": sign_seen,
		"watch_taken": watch_taken,
		"visited_chen": visited_chen,
		"visited_zhou": visited_zhou,
		"visited_wu": visited_wu,
		"reached_home": reached_home,
		"entered_bedroom": entered_bedroom,
		"dusk_home_noticed": dusk_home_noticed,
		"seen_clock": seen_clock,
		"clock_reversed": clock_reversed,
		"footprints_triggered": footprints_triggered,
	})


func finish_opening_for_qa() -> void:
	if story_done:
		return
	if is_instance_valid(_opening_layer):
		_opening_layer.queue_free()
		_opening_layer = null
	_on_story_done()


func get_interactable_pos(id: String) -> Vector2:
	if POINTS.has(id):
		return POINTS[id][0]
	return Vector2.ZERO


func foot_rect(at: Vector2) -> Rect2:
	return Rect2(at.x - FOOT_HALF_W, at.y - FOOT_H, FOOT_HALF_W * 2.0, FOOT_H)


func _walk_rects_for(target_area: int) -> Array:
	match target_area:
		0:
			return [Rect2(80, 290, 820, 200)]
		1:
			return [Rect2(55, 268, 1745, 240), Rect2(255, 195, 110, 90)]
		2:
			return [Rect2(140, 252, 680, 242)]
		3:
			return [Rect2(115, 260, 730, 232)]
		4:
			return [Rect2(120, 260, 730, 232)]
	return []


func _blocks_for(target_area: int) -> Array:
	match target_area:
		0:
			return [Rect2(95, 275, 190, 58), Rect2(310, 285, 28, 22)]
		1:
			return [Rect2(996, 252, 42, 20), Rect2(1210, 258, 26, 20), Rect2(1375, 258, 62, 22)]
		2:
			return [Rect2(210, 252, 46, 22), Rect2(704, 252, 46, 22)]
		3:
			return [Rect2(185, 262, 130, 42), Rect2(368, 344, 90, 38), Rect2(593, 330, 104, 56)]
		4:
			return [Rect2(198, 260, 188, 82), Rect2(422, 260, 52, 28), Rect2(530, 260, 196, 44)]
	return []


func _inside_any(pt: Vector2, rects: Array) -> bool:
	for r in rects:
		if r is Rect2 and (r as Rect2).has_point(pt):
			return true
	return false


func can_walk(point: Vector2) -> bool:
	var walks := _walk_rects_for(area)
	if walks.is_empty():
		return false
	var f := foot_rect(point)
	var corners := [
		Vector2(f.position.x, f.position.y),
		Vector2(f.end.x, f.position.y),
		Vector2(f.position.x, f.end.y),
		Vector2(f.end.x, f.end.y),
	]
	for c in corners:
		if not _inside_any(c, walks):
			return false
	for b in _blocks_for(area):
		if b is Rect2 and (b as Rect2).intersects(f):
			return false
	return true


func _physics_process(delta: float) -> void:
	if not story_done or switching or phase == 3 or diary_open or photo_open or note_open or not dialogue.is_empty() or JournalUI.is_open():
		velocity = Vector2.ZERO
		moving = false
		return
	var motion := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	motion += Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	)
	var shift_held := Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := 285.0 if shift_held else 185.0
	velocity = velocity.move_toward(motion.limit_length() * speed, 2600.0 * delta)
	direction = ProceduralArt.facing(motion, direction)
	move_on_ground(velocity * delta)


func move_on_ground(step: Vector2) -> void:
	var old := player
	for axis_step in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if absf(axis_step.x) > 0.0001 or absf(axis_step.y) > 0.0001:
			if can_walk(player + axis_step):
				player += axis_step
	var distance := player.distance_to(old)
	moving = distance > 0.05
	if not moving:
		return
	walk_distance += distance
	step_distance += distance
	if step_distance >= 38.0:
		step_distance = fmod(step_distance, 38.0)
		left_foot = not left_foot
		var clip: AudioStream = STONE
		if area >= 3:
			clip = WOOD
		elif area == 2 and MUD_RECT.has_point(player):
			clip = MUD_SFX
		sound(footsteps, clip, -19.0, 0.92 if left_foot else 1.04)

	# 伏笔1：老宅门前泥地多出三步脚印（仅触发一次，不困住玩家）
	if area == 2 and not footprints_triggered and MUD_RECT.has_point(player):
		_trigger_mud_footprints()

	# 小镇老街：靠近老周 115px 时，老周停下手头纸壳并抬头看过来
	if area == 1 and phase == 1 and not visited_zhou and player.distance_to(TownActors.ZHOU) < 115.0:
		meet_zhou()

	# 伏笔2：老宅客厅墙钟靠近后离开 > 125px，秒针倒退一格 (-6°)
	if area == 3 and not clock_reversed:
		var clock_dist := player.distance_to(POINTS.clock[0])
		if clock_dist < 75.0:
			wall_clock_armed = true
		elif wall_clock_armed and clock_dist > 125.0:
			_trigger_clock_reverse()


func _trigger_mud_footprints() -> void:
	footprints_triggered = true
	footprint_time = 0.0
	footprint_sfx_stage = 1
	var door_target := Vector2(480, 250)
	var to_door := (door_target - player).normalized()
	var side_vec := Vector2(-to_door.y, to_door.x)
	var angle := to_door.angle() + PI * 0.5
	footprints.clear()
	for i in 3:
		var lateral := side_vec * (5.5 if i % 2 == 0 else -5.5)
		var pos := player + to_door * (14.0 + float(i) * 20.0) + lateral
		footprints.append({"pos": pos, "angle": angle, "delay": float(i) * 0.25})
	sound(effects, MUD_SFX, -15.0, 0.94)
	TurnState.set_flag("footprints_started", true)
	TurnState.unlock_item("e_footprints")
	TurnState.push_backlog("泥地", "泥地上似乎多出了三步朝向屋里的脚印……")
	play_pickup_fly("e_footprints", player)
	announce("泥地上似乎多出了三步朝向屋里的脚印……")
	_refresh_hud()


func _trigger_clock_reverse() -> void:
	clock_reversed = true
	clock_tick -= 1
	clock_hold = 1.15
	clock_accum = 0.0
	sound(clock_player, TICK, -21.0, 0.72)
	TurnState.set_flag("clock_reversed", true)
	TurnState.unlock_item("e_clock")
	TurnState.push_backlog("墙钟", "你退开时，墙钟的秒针往回跳了一格。")
	play_pickup_fly("e_clock", Vector2(535, 138))
	announce("经过墙钟转身时，秒针好像往回跳了一格……")
	_refresh_hud()


func keys() -> Array:
	match area:
		0: return ["sign", "to_street"]
		1: return ["to_gate", "to_yard", "chen", "zhou", "play", "wu"]
		2: return ["yard_out", "yard_in", "shoes_door"]
		3: return ["hall_out", "bedroom", "sofa", "cup", "photo_1998", "clock"]
		4: return ["room_out", "grandma_note", "diary", "watch", "chair"]
	return []


func nearby() -> String:
	var result := ""
	var best_dist := 72.0
	for item in keys():
		var pos: Vector2 = POINTS[item][0]
		var d := player.distance_to(pos)
		if d < best_dist:
			best_dist = d
			result = item
	return result


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode
	if not story_done or switching or phase == 3:
		if code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
		return
	if diary_open:
		if code in [KEY_E, KEY_ESCAPE, KEY_SPACE, KEY_I]:
			_close_diary()
		else:
			return
	elif photo_open:
		if code in [KEY_E, KEY_ESCAPE, KEY_SPACE, KEY_I]:
			_close_photo()
		else:
			return
	elif note_open:
		if code in [KEY_E, KEY_ESCAPE, KEY_SPACE, KEY_I]:
			_close_note()
		else:
			return
	elif not dialogue.is_empty():
		if code in [KEY_E, KEY_SPACE, KEY_ENTER]:
			advance_line()
		elif code == KEY_I and not JournalUI.is_open():
			get_viewport().set_input_as_handled()
		else:
			return
	elif JournalUI.is_open():
		return
	elif code == KEY_I:
		JournalUI.open()
	elif code == KEY_E:
		var id := nearby()
		if id.is_empty():
			return
		interact(id)
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not story_done or switching or phase == 3:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if diary_open:
			_close_diary()
			get_viewport().set_input_as_handled()
		elif photo_open:
			_close_photo()
			get_viewport().set_input_as_handled()
		elif note_open:
			_close_note()
			get_viewport().set_input_as_handled()
		elif not dialogue.is_empty() and event.position.y >= 416:
			advance_line()
			get_viewport().set_input_as_handled()


func _close_diary() -> void:
	diary_open = false
	sound(effects, PAGE, -15)
	play_pickup_fly("e_diary", POINTS.diary[0])
	announce("按 I 打开手记可随时重读")
	_refresh_hud()


func _close_photo() -> void:
	photo_open = false
	sound(effects, PAGE, -15)
	play_pickup_fly("e_old_photo_1998", POINTS.photo_1998[0])
	_refresh_hud()


func _close_note() -> void:
	note_open = false
	sound(effects, PAGE, -15)
	play_pickup_fly("e_grandma_note", POINTS.grandma_note[0])
	_refresh_hud()


func interact(id: String) -> void:
	if switching or phase == 3:
		return
	velocity = Vector2.ZERO
	moving = false
	match id:
		"sign":
			sign_seen = true
			TurnState.unlock_item("e_sign")
			_refresh_hud()
			speak([
				["主角", "镇口那块牌子还在，红漆是新描过的。"],
				["旁白", "刚才坐的中巴车已经拐过弯，只留下一股淡淡的尾气。"],
			], func() -> void:
				play_pickup_fly("e_sign", POINTS.sign[0])
				announce("红漆牌子已记入手记 · 沿石板路进老街")
			)
		"to_street":
			travel(1, STARTS[1])
		"to_gate":
			travel(0, Vector2(815, 385))
		"to_yard":
			travel(2, STARTS[2])
		"yard_out":
			travel(1, Vector2(310, 255))
		"yard_in":
			play_door_transition(3, STARTS[3], true)
		"hall_out":
			play_door_transition(2, Vector2(480, 282), true)
		"bedroom":
			play_door_transition(4, STARTS[4], false)
		"room_out":
			play_door_transition(3, Vector2(768, 304), false)
		"shoes_door":
			speak([["主角", "门口摆着两双鞋，都摆得很齐。像是刚出门不久。"]])
		"sofa":
			speak([["主角", "上面的衣服都没叠，看起来是工作太忙了没时间叠。"]])
		"cup":
			if phase >= 2:
				speak([["主角", "水已经彻底凉了，旁边的两包感冒冲剂也原封不动摆在桌上。"]])
			else:
				phone_closeup = true
				phone_closeup_time = 0.0
				speak([["主角", "水还有点温度，旁边放着两包没拆的感冒冲剂。应该是才出门。"]], func() -> void:
					phone_closeup = false
				)
		"photo_1998":
			TurnState.unlock_item("e_old_photo_1998")
			if not TurnState.has_flag("prologue_photo_1998_seen"):
				TurnState.set_flag("prologue_photo_1998_seen", true)
				TurnState.push_backlog("泛黄合影", "1998年夏，老街秋千。扎羊角辫的小女孩站在秋千前，身后站着三位大人。")
			photo_open = true
			sound(effects, PAGE, -15)
			_refresh_hud()
		"clock":
			seen_clock = true
			TurnState.unlock_item("e_clock")
			_refresh_hud()
			speak([["主角", "看起来有些年代了，我怎么感觉它有点坏掉了，好像时间慢了一点。"]], func() -> void:
				play_pickup_fly("e_clock", Vector2(535, 138))
			)
		"grandma_note":
			TurnState.unlock_item("e_grandma_note")
			if not TurnState.has_flag("prologue_grandma_note_read"):
				TurnState.set_flag("prologue_grandma_note_read", true)
				TurnState.push_backlog("奶奶的针线便签", "东头老周可怜，别当着他面提孩子；陈家父女犟到一块去了，都是嘴硬心软；巷口修理店的吴叔，这些年越来越不爱说话。")
			note_open = true
			sound(effects, PAGE, -15)
			_refresh_hud()
		"diary":
			TurnState.unlock_item("e_diary")
			if not TurnState.has_flag("prologue_diary_read"):
				TurnState.set_flag("prologue_diary_read", true)
				TurnState.push_backlog("旧日记", DIARY_TEXT)
			diary_open = true
			sound(effects, PAGE, -15)
			_refresh_hud()
		"watch":
			if watch_taken:
				announce("旧表还在手里，指针一格一格地走。")
				return
			watch_taken = true
			phase = 1
			TurnState.unlock_item("e_watch")
			sound(effects, WATCH_CHIME, -14)
			sound(clock_player, TICK, -18)
			checking_watch = true
			watch_closeup_evening = false
			_refresh_hud()
			speak([["旁白", "这次回来手机都没电了，只能先拿你应付一下了。"]], func() -> void:
				checking_watch = false
				play_pickup_fly("e_watch", POINTS.watch[0])
				TurnState.push_backlog("游戏记录", "旧表已获得")
				announce("游戏记录：旧表已获得 · 出门走走")
				_refresh_hud()
			)
		"chen":
			talk_chen()
		"zhou":
			talk_zhou()
		"play":
			talk_play()
		"wu":
			talk_wu()
		"chair":
			if phase == 2:
				finish_prologue()
			else:
				speak([["主角", "把背包放下了。等会儿再回来坐。"]])


func talk_chen() -> void:
	if phase == 0:
		speak([["老陈", "刚回来还背着包呢，先回老宅放好东西吧。"]])
		return
	if phase >= 2:
		speak([["老陈", "已经五点半了吧？早点回去，别让家里等急了。"]])
		return
	if visited_chen:
		speak([["老陈", "汽水拿好。可别在太阳底下站太久。"]])
		return
	TurnState.unlock_person("p_shouye")
	speak([
		["老陈", "哎哟，这不是那谁家的小子吗？放假回来啦？"],
		["主角", "陈叔，好久不见。"],
		["老陈", "长高了不少，就是瘦。在外头没吃好吧？"],
		["主角", "还好啦。"],
		["老陈", "请你的，别客气。"],
	], func() -> void:
		actors.soda_pending = false
		actors.soda_given = true
		soda_closeup = false
		visited_chen = true
		TurnState.set_flag("prologue_soda_received", true)
		TurnState.unlock_item("e_soda")
		play_pickup_fly("e_soda", POINTS.chen[0])
		announce("老陈从冰柜递给你一瓶汽水。沿着老街再走走。")
		_refresh_hud()
	)


func talk_zhou() -> void:
	if phase == 0:
		speak([["旁白", "老周正低头把硬纸壳一张张捋平。刚回来还背着包呢，先回老宅放好东西吧。"]])
		return
	if phase >= 2:
		speak([["旁白", "尼龙绳已经系得严严实实，老周把车板往屋檐下推了推。"]])
		return
	if not visited_zhou:
		meet_zhou()
		return
	speak([["旁白", "地上码着一摞摞捋平的硬纸壳，尼龙绳勒在手里。他只是抬眼看着你，没有说话。"]])


func meet_zhou() -> void:
	if visited_zhou:
		return
	visited_zhou = true
	TurnState.unlock_person("p_zhou")
	TurnState.push_backlog("街边", "老周抬头看了你一眼，手里的尼龙绳还攥着。")
	announce("老周抬头看了你一眼，手里的尼龙绳还攥着。")


func talk_play() -> void:
	if phase == 0:
		speak([["旁白", "几个孩子举着彩色风车在空地上跑着。先回老宅放好包再过来转转吧。"]])
		return
	if phase >= 2:
		speak([["旁白", "傍晚的风吹过空地，风车转得慢了些，孩子们陆陆续续被叫回家吃饭。"]])
		return
	if laugh_cooldown <= 0.0:
		sound(ambient_player, CHILDREN_LAUGH, -17.0)
		laugh_cooldown = 8.5
	speak([["旁白", "三个孩子举着风车在空地上追着跑，笑声顺着巷风传过来。小时候，这条街也是这么吵。"]])


func talk_wu() -> void:
	if phase == 0:
		speak([["吴叔", "刚回来还背着包呢，先回老宅放好东西吧。"]])
		return
	if visited_wu or phase >= 2:
		speak([["吴叔", "收音机里只剩一段细细的杂音。天晚了，回屋歇着吧。"]])
		return
	TurnState.unlock_person("p_wu")
	speak([
		["主角", "吴叔。"],
		["吴叔", "哦，回来了。"],
		["主角", "店还开着呢。"],
		["吴叔", "开着，总得吃饭。"],
	], func() -> void:
		visited_wu = true
		phase = 2
		_trigger_curtain("序章 · 傍晚", "17 : 30", "夕阳把整条老街染成暖橘色")
		_refresh_hud()
		var dusk_tw := create_tween()
		dusk_tw.tween_property(self, "dusk_blend", 1.0, 1.35)
		sound(effects, WATCH_CHIME, -13.0)
		sound(clock_player, TICK, -17.0)
		checking_watch = true
		watch_closeup_evening = true
		speak([["主角", "已经到5点半了吗，得回去了。"]], func() -> void:
			checking_watch = false
			watch_closeup_evening = false
			announce("傍晚 17:30 · 回家（老宅卧室书桌前）")
			_refresh_hud()
		)
	)


func speak(lines: Array, after := Callable()) -> void:
	dialogue = lines.duplicate()
	dialogue_done = after
	dialogue_clock = 0.0
	_dialogue_open_t = 0.0
	velocity = Vector2.ZERO
	moving = false
	if not dialogue.is_empty():
		TurnState.push_backlog(dialogue[0][0], dialogue[0][1])


func advance_line() -> void:
	if dialogue.is_empty():
		return
	var line: String = str(dialogue[0][1])
	if dialogue_clock < float(line.length()):
		dialogue_clock = float(line.length())
		return
	dialogue.pop_front()
	dialogue_clock = 0.0
	if not dialogue.is_empty():
		_dialogue_open_t = 0.55
		TurnState.push_backlog(dialogue[0][0], dialogue[0][1])
		if dialogue[0][1] == "请你的，别客气。":
			actors.soda_pending = true
			soda_closeup = true
			soda_closeup_time = 0.0
			sound(effects, FREEZER_SFX, -15.0)
		return
	phone_closeup = false
	soda_closeup = false
	var callback := dialogue_done
	dialogue_done = Callable()
	if callback.is_valid():
		callback.call()


func play_pickup_fly(item_id: String, world_pos: Vector2) -> void:
	if _pickup_flown.has(item_id):
		return
	_pickup_flown[item_id] = true
	if fx == null or _journal_btn == null:
		return
	var short_text: String = str(PICKUP_SHORT.get(item_id, "旧物"))
	var screen_pos := (world.position + world_pos * zoom).clamp(Vector2(60, 70), Vector2(900, 490))
	if fx._pickup_icon != null and is_instance_valid(fx._pickup_icon):
		_pickup_queue.append({"pos": screen_pos, "text": short_text})
		return
	_launch_pickup_flight(screen_pos, short_text)


func _launch_pickup_flight(screen_pos: Vector2, short_text: String) -> void:
	if fx == null:
		return
	fx.play_pickup(screen_pos, short_text, _journal_btn, func() -> void:
		if not _pickup_queue.is_empty():
			var next_item: Dictionary = _pickup_queue.pop_front() as Dictionary
			_launch_pickup_flight(next_item.get("pos", screen_pos) as Vector2, str(next_item.get("text", "旧物")))
	)


func play_door_transition(next_area: int, next_pos: Vector2, is_green_door: bool) -> void:
	if switching:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	sound(effects, HINGE, -14.0)

	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	var root := Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.07, 0.0)
	bg.size = Vector2(960, 600)
	root.add_child(bg)

	var light := ColorRect.new()
	light.color = Color(1.0, 0.85, 0.52, 0.0)
	light.position = Vector2(280, 0)
	light.size = Vector2(680, 600)
	root.add_child(light)

	var leaf := Panel.new()
	leaf.position = Vector2(0, 0)
	leaf.size = Vector2(390, 600)
	leaf.pivot_offset = Vector2(0, 300)
	var leaf_color := Color("#3d5c4c") if is_green_door else Color("#5e4332")
	leaf.add_theme_stylebox_override("panel", Styles.style(leaf_color, Color("#241b14"), 2, 2))
	root.add_child(leaf)

	var black := ColorRect.new()
	black.color = Color(0.035, 0.045, 0.05, 0.0)
	black.size = Vector2(960, 600)
	root.add_child(black)

	var tw_open := create_tween()
	tw_open.set_parallel(true)
	tw_open.tween_property(bg, "color:a", 0.55, 0.16)
	tw_open.tween_property(leaf, "rotation", -1.45, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_open.tween_property(light, "color:a", 0.48, 0.18).set_delay(0.06)
	tw_open.tween_property(black, "color:a", 1.0, 0.18).set_delay(0.16)
	await tw_open.finished

	set_area(next_area, next_pos)
	sound(effects, DOOR_CLOSE, -15.0)
	leaf.visible = false
	light.visible = false
	bg.visible = false

	var tw_reveal := create_tween()
	tw_reveal.tween_property(black, "color:a", 0.0, 0.22)
	await tw_reveal.finished

	if is_instance_valid(layer):
		layer.queue_free()
	switching = false
	_on_area_entered()


func travel(next: int, at: Vector2, clip: AudioStream = null) -> void:
	if switching:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	if clip != null:
		sound(effects, clip, -15)
	var tween := create_tween()
	tween.tween_property(self, "fade", 1.0, 0.18)
	await tween.finished
	set_area(next, at)
	var arrival := create_tween()
	arrival.tween_property(self, "fade", 0.0, 0.22)
	await arrival.finished
	switching = false
	_on_area_entered()


func _on_area_entered() -> void:
	_refresh_hud()
	if area == 3 and not reached_home:
		reached_home = true
		TurnState.unlock_person("p_mama")
		switching = true
		sound(clock_player, TICK, -16.0)
		await get_tree().create_timer(0.35).timeout
		switching = false
		phone_closeup = true
		phone_closeup_time = 0.0
		speak([["主角", "妈，我回来了。"]], func() -> void:
			phone_closeup = false
		)
	elif area == 4 and not entered_bedroom:
		entered_bedroom = true
		sound(effects, WOOD, -13, 0.74)
		announce("背包放在了床脚。")
	elif area == 3 and phase == 2 and not dusk_home_noticed:
		dusk_home_noticed = true
		TurnState.set_flag("prologue_returned", true)
		speak([["主角", "屋里还是静悄悄的，妈妈还没回来。茶几上的水已经凉了。"]])


func set_area(next: int, at: Vector2) -> void:
	area = next
	player = at
	velocity = Vector2.ZERO
	moving = false
	step_distance = 0.0
	direction = 0
	zoom = AREA_ZOOMS[area]
	arrival_zoom = 0.96
	var z_tw := create_tween()
	z_tw.tween_property(self, "arrival_zoom", 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	camera_center = camera_target()
	actors.visible = area == 1
	actors.active = actors.visible
	actors.phase = phase
	_refresh_hud()
	_autosave()


func finish_prologue() -> void:
	if switching or phase != 2:
		return
	switching = true
	velocity = Vector2.ZERO
	moving = false
	direction = 0
	player = POINTS.chair[0]
	sitting = true
	ending_hallway_glow = 0.0
	sound(effects, WATCH_CHIME, -14.0)
	sound(clock_player, TICK, -15.0)
	var sky_tw := create_tween()
	sky_tw.tween_property(self, "dusk_progress", 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.42).timeout
	sound(clock_player, TICK, -16.0, 0.96)
	sound(ambient_player, LATCH, -11.5)
	await get_tree().create_timer(0.26).timeout
	sound(effects, HINGE, -14.5, 0.92)
	var glow_tw := create_tween()
	glow_tw.tween_property(self, "ending_hallway_glow", 1.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.30).timeout
	var ending := create_tween()
	ending.tween_property(self, "fade", 1.0, 0.55)
	await ending.finished
	phase = 3
	TurnState.set_flag("prologue_completed", true)
	_refresh_hud()
	show_completion()


func show_completion() -> void:
	_completion_layer = CanvasLayer.new()
	_completion_layer.layer = 20
	add_child(_completion_layer)
	var completion := Control.new()
	completion.size = Vector2(960, 600)
	completion.mouse_filter = Control.MOUSE_FILTER_STOP
	_completion_layer.add_child(completion)

	var backdrop := Control.new()
	backdrop.size = Vector2(960, 600)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.draw.connect(func() -> void:
		# 傍晚入夜渐变幕布 + 温暖楼道门缝光带
		backdrop.draw_rect(Rect2(0, 0, 960, 600), Color("#10141c"))
		backdrop.draw_rect(Rect2(0, 0, 960, 240), Color(0.11, 0.14, 0.22, 0.72))
		backdrop.draw_rect(Rect2(0, 420, 960, 180), Color(0.24, 0.16, 0.12, 0.34))
		# 左侧温暖走廊光条（呼应母亲拎菜推门进屋）
		backdrop.draw_rect(Rect2(0, 0, 14, 600), Color(1.0, 0.78, 0.42, 0.42))
		backdrop.draw_colored_polygon(PackedVector2Array([
			Vector2(14, 0), Vector2(210, 600), Vector2(14, 600),
		]), Color(1.0, 0.78, 0.42, 0.08))
		# 中心章节帷幕框
		var card := Rect2(148, 72, 664, 456)
		backdrop.draw_rect(Rect2(card.position + Vector2(6, 8), card.size), Color(0.02, 0.03, 0.05, 0.52))
		backdrop.draw_rect(card, Color(0.09, 0.12, 0.15, 0.94))
		backdrop.draw_rect(card, Color(GOLD_DIM, 0.65), false, 1.5)
		backdrop.draw_rect(card.grow(-8.0), Color(GOLD_DIM, 0.24), false, 1.0)
		UiChrome.draw_corner_flourishes(backdrop, card, GOLD, 12.0, 1.8)
		# 顶部暖灯与旧表小徽标
		backdrop.draw_circle(Vector2(480, 118), 32.0, Color(0.95, 0.76, 0.42, 0.12))
		ProceduralArt.draw_watch(backdrop, Vector2(480, 118), 20.0, 5.58 * TAU / 12.0 - PI * 0.5, 35.0 * TAU / 60.0 - PI * 0.5, -PI * 0.18)
		backdrop.draw_line(Vector2(228, 198), Vector2(732, 198), Color(GOLD_DIM, 0.36), 1.0)
		backdrop.draw_line(Vector2(268, 326), Vector2(692, 326), Color(GOLD_DIM, 0.24), 1.0)
	)
	completion.add_child(backdrop)

	var title := Styles.make_label("序章 完 · 天擦黑了", 32, PAPER, 560, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(200, 148)
	completion.add_child(title)

	var reflection := Styles.make_label("门锁轻响了一声，楼下传来母亲拎菜进门的脚步声。\n傍晚的风刚落，老镇的第一晚就要开始了。", 16, Color(PAPER, 0.90), 580, HORIZONTAL_ALIGNMENT_CENTER)
	reflection.position = Vector2(190, 214)
	completion.add_child(reflection)

	var item_count := 0
	for id in PICKUP_SHORT.keys():
		if TurnState.knows_item(str(id)):
			item_count += 1
	var stats := Styles.make_label("手记记录：人物 %d 位  ·  序章旧物 %d / 8" % [TurnState.people.size(), item_count], 14, GOLD, 540, HORIZONTAL_ALIGNMENT_CENTER)
	stats.position = Vector2(210, 290)
	completion.add_child(stats)

	var primary_btn: Button = null
	if ResourceLoader.exists("res://act1/act1.tscn"):
		var next_act := Styles.make_button("继续第一幕：陈家父女与《出城记》", 18, 412, 48)
		next_act.position = Vector2(274, 348)
		next_act.add_theme_color_override("font_color", Color("#fff6e0"))
		next_act.add_theme_color_override("font_hover_color", Color("#ffffff"))
		next_act.add_theme_color_override("font_focus_color", Color("#ffffff"))
		next_act.add_theme_stylebox_override("normal", Styles.style(Color("#5c4427"), GOLD, 2, 5))
		next_act.add_theme_stylebox_override("hover", Styles.style(Color("#735531"), Color("#f8d79b"), 2, 5))
		next_act.add_theme_stylebox_override("focus", Styles.style(Color("#6b4f2d"), Color("#f8d79b"), 2, 5))
		next_act.add_theme_stylebox_override("pressed", Styles.style(GOLD, GOLD, 2, 5))
		next_act.pressed.connect(func() -> void:
			TurnState.start_act("A1")
			get_tree().change_scene_to_file("res://act1/act1.tscn")
		)
		completion.add_child(next_act)
		primary_btn = next_act

	var replay := Styles.make_button("重玩序章", 16, 196, 42)
	replay.position = Vector2(274, 414)
	replay.pressed.connect(func() -> void:
		TurnState.reset()
		get_tree().change_scene_to_file("res://prologue.tscn")
	)
	completion.add_child(replay)

	var back := Styles.make_button("回到标题", 16, 196, 42)
	back.position = Vector2(490, 414)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://title/title.tscn")
	)
	completion.add_child(back)

	if primary_btn != null:
		primary_btn.grab_focus()
	else:
		back.grab_focus()
	UiChrome.animate_modal_open(completion, 0.22)


func sound(channel: AudioStreamPlayer, clip: AudioStream, db: float, pitch := 1.0) -> void:
	if clip == null:
		return
	channel.stream = clip
	channel.volume_db = db
	channel.pitch_scale = pitch
	channel.play()


func announce(message: String) -> void:
	toast = message
	toast_time = 4.2


func camera_target() -> Vector2:
	var area_size: Vector2 = AREA_SIZES[area]
	var cur_zoom := maxf(1.0, zoom * arrival_zoom)
	var half := Vector2(480, 270) / cur_zoom
	var min_cam := Vector2(minf(half.x, area_size.x * 0.5), minf(half.y, area_size.y * 0.5))
	var max_cam := Vector2(maxf(area_size.x - half.x, area_size.x * 0.5), maxf(area_size.y - half.y, area_size.y * 0.5))
	if area == 1:
		# 保持街道顶部店铺牌匾与老槐树标签始终落在顶栏(y=44)下方
		max_cam.y = minf(max_cam.y, 285.0)
	var lead := ProceduralArt.facing_vector(direction) * CAM_LEAD
	var dolly := Vector2(0, DIALOG_DOLLY) if not dialogue.is_empty() else Vector2.ZERO
	var focus := player - Vector2(0, 48.0) + lead + dolly
	return focus.clamp(min_cam, max_cam)


func _process(delta: float) -> void:
	elapsed += delta
	dialogue_clock += delta * 34.0
	if dialogue.is_empty() and not diary_open and not photo_open and not note_open:
		_curtain_age += delta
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
	laugh_cooldown = maxf(0.0, laugh_cooldown - delta)
	static_cooldown = maxf(0.0, static_cooldown - delta)
	if phase == 2:
		dusk_blend = minf(1.0, dusk_blend + delta * 0.85)
		if not sitting:
			dusk_progress = move_toward(dusk_progress, 0.55, delta * 0.45)
	if phone_closeup:
		phone_closeup_time += delta
	if soda_closeup:
		soda_closeup_time += delta

	if footprints_triggered:
		footprint_time += delta
		if footprint_sfx_stage == 1 and footprint_time >= 0.25:
			footprint_sfx_stage = 2
			sound(effects, MUD_SFX, -17.0, 1.02)
		elif footprint_sfx_stage == 2 and footprint_time >= 0.50:
			footprint_sfx_stage = 3
			sound(effects, MUD_SFX, -17.0, 0.96)

	if area == 3 and not diary_open and not photo_open and not note_open:
		if clock_hold > 0.0:
			clock_hold = maxf(0.0, clock_hold - delta)
		else:
			clock_accum += delta
			if clock_accum >= 1.0:
				clock_accum -= 1.0
				clock_tick += 1
				if story_done and not switching:
					var dist_db := minf(player.distance_to(POINTS.clock[0]) / 20.0, 14.0)
					sound(clock_player, TICK, -24.0 - dist_db)

	# 小镇老街环境声：风车孩童笑声（Phase >= 1）& 吴叔旧收音机电流底噪（冷却防刷屏）
	if story_done and area == 1 and not switching and dialogue.is_empty() and not diary_open and not photo_open and not note_open and not JournalUI.is_open():
		if phase >= 1 and player.distance_to(TownActors.PLAY) < 165.0 and laugh_cooldown <= 0.0:
			sound(ambient_player, CHILDREN_LAUGH, -19.0)
			laugh_cooldown = 8.5
		if player.distance_to(TownActors.WU) < 145.0 and static_cooldown <= 0.0:
			sound(radio_player, RADIO_STATIC, -25.0)
			static_cooldown = 7.0

	var cur_zoom := zoom * arrival_zoom
	camera_center = camera_center.lerp(camera_target(), 1.0 - exp(-8.0 * delta))
	world.position = Vector2(480, 270) - camera_center * cur_zoom
	world.scale = Vector2.ONE * cur_zoom

	actors.player_position = player
	actors.phase = phase
	var zhou_target: float = 1.0 if (visited_zhou or (phase >= 1 and area == 1 and player.distance_to(TownActors.ZHOU) < 115.0)) else 0.0
	actors._zhou_look_t = move_toward(actors._zhou_look_t, zhou_target, delta * 3.8)
	world.queue_redraw()
	queue_redraw()


func objective() -> String:
	if phase == 0:
		return [
			"回老宅（沿石板路穿过镇口进老街）",
			"回老宅（沿北西巷口进去）",
			"回老宅（进入老宅门前）",
			"在客厅走走，然后去我的房间",
			"放下背包，看看书桌上的旧日记与旧表",
		][area]
	if phase == 2:
		return "傍晚了，回家（老宅卧室书桌前）" if area < 4 else "在书桌前坐下"
	if area != 1:
		return "出门去小镇老街走走"
	if not visited_chen:
		return "沿老街去老陈小卖部"
	if not visited_zhou:
		return "继续往东走，看看路边的老周"
	if not visited_wu:
		return "穿过街心空地，去街尾吴叔修理店"
	return "傍晚了，回老宅去"


func draw_world() -> void:
	match area:
		0:
			ProceduralArt.draw_area_0(world, font, elapsed, phase, sign_seen)
		1:
			ProceduralArt.draw_area_1_bg(world, font, elapsed, phase, dusk_blend)
		2:
			ProceduralArt.draw_area_2(world, font, elapsed, phase, footprints, footprint_time)
		3:
			var rev_fx := clampf(clock_hold / 1.15, 0.0, 1.0) if clock_reversed else 0.0
			ProceduralArt.draw_area_3(world, font, elapsed, phase, clock_tick, clock_reversed, rev_fx)
		4:
			ProceduralArt.draw_area_4(world, font, elapsed, phase, entered_bedroom, watch_taken, sitting, dusk_progress, ending_hallway_glow)

	if phase >= 2 and area <= 2:
		var sz: Vector2 = AREA_SIZES[area]
		world.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.72, 0.36, 0.14, 0.18 * dusk_blend))
		for m in 12:
			var mx := fposmod(float(m) * 147.0 + elapsed * (10.0 + float(m % 3) * 4.0), sz.x)
			var my := 130.0 + float((m * 61) % 310) + sin(elapsed * 1.4 + float(m)) * 8.0
			world.draw_circle(Vector2(mx, my), 2.0, Color(GOLD, 0.35 * dusk_blend))
	elif phase >= 2 and area >= 3:
		world.draw_rect(Rect2(0, 0, 960, 540), Color(0.10, 0.12, 0.18, 0.18 * dusk_blend))

	var height := 104.0
	if area == 0:
		height = lerpf(82.0, 108.0, clampf((player.y - 290.0) / 200.0, 0.0, 1.0))
	elif area == 1:
		height = lerpf(86.0, 106.0, clampf((player.y - 200.0) / 310.0, 0.0, 1.0))

	if not dialogue.is_empty():
		var speaker_name: String = str(dialogue[0][0])
		if speaker_name == "主角":
			UiChrome.draw_speaker_halo(world, player, elapsed, UiChrome.SAGE)
		elif area == 1 and speaker_name == "老陈":
			UiChrome.draw_speaker_halo(world, TownActors.CHEN, elapsed, GOLD)
		elif area == 1 and speaker_name == "吴叔":
			UiChrome.draw_speaker_halo(world, TownActors.WU, elapsed, GOLD)

	var carrying_bag := not entered_bedroom
	ProceduralArt.draw_player(world, font, player, direction, height, walk_distance, moving, sitting, carrying_bag, false)


func write(at: Vector2, value: String, px: int, color := PAPER) -> void:
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	if font == null or not story_done:
		return
	if phase == 3:
		draw_rect(Rect2(0, 0, 960, 600), Color(0.035, 0.045, 0.05, fade))
		return

	var id: String = ""
	var nearby_tip: String = ""
	if not diary_open and not photo_open and not note_open and dialogue.is_empty() and not (sitting and phase == 2) and not switching:
		id = nearby()
		if not id.is_empty():
			nearby_tip = str(POINTS[id][1])
	var controls_arr: Array = [["WASD", "移动"], ["Shift", "快走"], ["E", "互动"], ["I", "手记"]]
	UiChrome.draw_bottom_hud(self, font, objective(), controls_arr, nearby_tip, elapsed, _obj_pulse_t)

	if diary_open:
		ProceduralArt.draw_diary_overlay(self, font, hand_font)
	elif photo_open:
		ProceduralArt.draw_photo_1998_overlay(self, font, hand_font)
	elif note_open:
		ProceduralArt.draw_grandma_note_overlay(self, font, hand_font)
	elif not dialogue.is_empty():
		UiChrome.draw_dialogue_cinematic_bars(self, _dialogue_open_t)
		if checking_watch:
			if watch_closeup_evening:
				ProceduralArt.draw_watch_closeup_overlay(self, font, "17:30", 5.5 * TAU / 12.0 - PI * 0.5, 30.0 * TAU / 60.0 - PI * 0.5, float(int(elapsed * 2.0) % 60) * TAU / 60.0 - PI * 0.5)
			else:
				ProceduralArt.draw_watch_closeup_overlay(self, font, "午后", 4.25 * TAU / 12.0 - PI * 0.5, 15.0 * TAU / 60.0 - PI * 0.5, float(int(elapsed * 2.0) % 60) * TAU / 60.0 - PI * 0.5)
		elif phone_closeup:
			ProceduralArt.draw_phone_closeup_inset(self, font, phone_closeup_time)
		elif soda_closeup:
			ProceduralArt.draw_soda_closeup_inset(self, font, soda_closeup_time)
		UiChrome.draw_dialogue_box(self, font, str(dialogue[0][0]), str(dialogue[0][1]), int(dialogue_clock), dialogue.size(), elapsed, _dialogue_open_t)
	elif sitting and phase == 2:
		ProceduralArt.draw_sitting_watch_vignette(self, font, elapsed, dusk_progress, ending_hallway_glow)
	elif not switching:
		var guide: String = _current_guide_id()
		var cur_zoom: float = zoom * arrival_zoom
		if not guide.is_empty() and id != guide:
			var guide_screen_pt: Vector2 = world.position + (POINTS[guide][0] as Vector2) * cur_zoom
			UiChrome.draw_guide_marker(self, guide_screen_pt, elapsed)
		if not id.is_empty():
			var interact_screen_pt: Vector2 = world.position + (POINTS[id][0] as Vector2) * cur_zoom
			UiChrome.draw_interact_prompt(self, font, interact_screen_pt, str(POINTS[id][1]), elapsed)
		var curtain_showing: bool = not _curtain_title.is_empty() and _curtain_age >= 0.0 and _curtain_age < 2.8
		var clock_pip_showing: bool = area == 3 and clock_reversed and clock_hold > 0.0
		if toast_time > 0.0 and not curtain_showing and not clock_pip_showing:
			UiChrome.draw_toast(self, font, toast, toast_time, 4.2, elapsed)

	if area == 3 and clock_reversed and clock_hold > 0.0 and dialogue.is_empty() and not diary_open and not photo_open and not note_open:
		ProceduralArt.draw_clock_reverse_inset(self, font, elapsed, clock_hold)

	if dialogue.is_empty() and not diary_open and not photo_open and not note_open and not (area == 3 and clock_reversed and clock_hold > 0.0):
		UiChrome.draw_chapter_curtain(self, font, _curtain_tag, _curtain_title, _curtain_sub, _curtain_age)

	if fade > 0.0:
		draw_rect(Rect2(0, 0, 960, 600), Color(0.035, 0.045, 0.05, fade))


func _current_guide_id() -> String:
	if phase == 0:
		return ["to_street", "to_yard", "yard_in", "bedroom", "watch"][area]
	if phase == 2:
		return ["to_street", "to_yard", "yard_in", "bedroom", "chair"][area]
	# phase == 1
	match area:
		0: return "to_street"
		1:
			if not visited_chen: return "chen"
			if not visited_zhou: return "zhou"
			if not visited_wu: return "wu"
			return "to_yard"
		2: return "yard_out"
		3: return "hall_out"
		4: return "room_out"
	return ""
