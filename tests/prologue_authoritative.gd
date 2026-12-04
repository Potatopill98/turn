extends Node

const PROLOGUE := "res://prologue.tscn"
const TITLE := "res://title/title.tscn"
const GRID := 20.0
const CARDINALS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const OPENING_LINES := [
	"成功转正。把这份合同签了，你就是正式员工了。",
	"恭喜恭喜",
	"这座城市原本不叫狼城，但在这里生活的人，都叫它狼城",
	"月租占了工资的三分之一，白天进屋也得开灯",
	"脑子里挤满了东西，又好像什么都没有",
	"国庆有七天假。我原本不打算回去。可昨晚连躺在床上都觉得像在等下一条消息，就想回镇上看看妈，也看看那条老街。",
	"回家",
	"我回来了",
]

var prologue: Node
var failed := 0
var passed := 0


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	if OS.get_environment("TURN_PROLOGUE_QA") != "1":
		push_error("Run this test with TURN_PROLOGUE_QA=1 and a temporary APPDATA (it starts New Game).")
		get_tree().quit(2)
		return
	for full_run in [true, false]:
		if not await traverse(full_run):
			break
	verify_no_art_png_cached()
	# Fixed FPS advances game time faster than the audio driver's real mixing clock.
	for frame in 15:
		OS.delay_msec(20)
		await get_tree().process_frame
	print("[prologue QA] RESULT ", "PASS" if failed == 0 else "FAIL",
		"  passed=", passed, "  failed=", failed)
	get_tree().quit(0 if failed == 0 else 1)


func traverse(full_run: bool) -> bool:
	var prefix := "full" if full_run else "skip"
	var title := get_tree().current_scene
	if title == null or title.scene_file_path != TITLE:
		title = load(TITLE).instantiate()
		get_tree().root.add_child(title)
		get_tree().current_scene = title
	await frames(4)
	var start := find_button(title, "新游戏")
	if not check(start != null, prefix + " / actual title offers New Game"):
		return false
	TurnState.reset()
	get_tree().change_scene_to_file(PROLOGUE)
	if not await reach_scene(PROLOGUE):
		return false
	prologue = get_tree().current_scene
	if not check(not bool(prologue.get("story_done")), prefix + " / opening starts before exploration"):
		return false
	var opening_spawn := player_at()
	await hold(KEY_D, 15)
	if not check(player_at().distance_to(opening_spawn) < 1.0, prefix + " / opening locks movement"):
		return false
	await tap(KEY_I)
	if not check(not JournalUI.is_open(), prefix + " / I key cannot open journal during opening"):
		return false

	if full_run:
		if not await verify_opening():
			return false
	else:
		await tap(KEY_ESCAPE)
		for _i in 60:
			if bool(prologue.get("story_done")):
				break
			await frames(2)
	if not check(bool(prologue.get("story_done")) and int(prologue.get("area")) == 0,
		prefix + " / opening advances to Area 0 town gate"):
		return false
	await frames(10)

	# Area 0: 镇口
	var tex_nodes := prologue.find_children("*", "TextureRect", true, false)
	var spr_nodes := prologue.find_children("*", "Sprite2D", true, false)
	if not check(tex_nodes.is_empty() and spr_nodes.is_empty(),
		prefix + " / zero TextureRect and Sprite2D in prologue scene"):
		return false

	if full_run:
		if not await verify_axes_and_shift():
			return false
		if not await approach(point_pos("sign"), "full / Area 0 sign"):
			return false
		await tap(KEY_E)
		await frames(6)
		if not check(TurnState.knows_item("e_sign"), "full / Area 0 sign unlocks e_sign"):
			return false
		await clear_dialogue()
		await frames(38)
		await shot("02-town-gate")

	if not await interact_travel("to_street", 1, prefix + " / Area 0 -> Area 1 street"):
		return false

	# Area 1: 小镇老街 (Phase 0)
	var actors: Node2D = prologue.get("actors") as Node2D
	if not check(actors != null and actors.visible and actors.active,
		prefix + " / Area 1 townsfolk already present and active in Phase 0"):
		return false

	if full_run:
		if not await approach(point_pos("chen"), "full / Phase 0 Chen"):
			return false
		await tap(KEY_E)
		await frames(4)
		var dlg: Array = prologue.get("dialogue") as Array
		if not check(not dlg.is_empty() and str(dlg[0][1]).contains("先回老宅"),
			"full / Phase 0 Chen nudges home first"):
			return false
		await clear_dialogue()

	if not await interact_travel("to_yard", 2, prefix + " / Area 1 NW alley -> Area 2 yard"):
		return false

	# Area 2: 老宅门前
	if full_run:
		if not await approach(Vector2(690, 395), "full / Area 2 mud"):
			return false
		var fps: Array = prologue.get("footprints") as Array
		if not check(bool(prologue.get("footprints_triggered")) and fps.size() == 3 and TurnState.knows_item("e_footprints"),
			"full / mud triggers exact 3 footprints and e_footprints"):
			return false
		await frames(50)
		await hold(KEY_D, 14)
		await hold(KEY_A, 14)
		if not check((prologue.get("footprints") as Array).size() == 3 and bool(prologue.call("can_walk", player_at())),
			"full / re-stepping mud does not duplicate footprints or trap player"):
			return false
		await frames(10)
		await shot("03-yard-mud")

		if not await inspect_point("shoes_door", "full / Area 2 shoes_door"):
			return false

	if not await approach(point_pos("yard_in"), prefix + " / Area 2 approach door"):
		return false
	if not check(str(prologue.call("nearby")) == "yard_in" and str(prologue.get("POINTS").get("yard_in")[1]) == "进入老宅",
		prefix + " / yard door prompt shows 进入老宅 in range"):
		return false
	if full_run:
		await hold(KEY_S, 28)
		if not check(str(prologue.call("nearby")) != "yard_in",
			"full / yard door prompt hides when leaving range"):
			return false
		if not await approach(point_pos("yard_in"), "full / Area 2 re-approach door"):
			return false
		if not check(str(prologue.call("nearby")) == "yard_in",
			"full / yard door prompt reappears on re-entry"):
			return false

	if not await interact_travel("yard_in", 3, prefix + " / Area 2 green door -> Area 3 living room (rapid E)", true):
		return false

	# Area 3: 老宅 · 客厅
	if not check(count_line("妈，我回来了。") == 1, prefix + " / first home greeting plays once"):
		return false
	await clear_dialogue()

	if full_run:
		await frames(6)
		await shot("04-living-room")

		# Sofa sliding collision + inspection
		if not await approach(point_pos("sofa"), "full / Area 3 sofa"):
			return false
		await hold(KEY_W, 12)
		if not check(bool(prologue.call("can_walk", player_at())), "full / pressing into sofa stays walkable"):
			return false
		var pre_slide_x := player_at().x
		await hold_pair(KEY_W, KEY_D, 12)
		if not check(player_at().x > pre_slide_x + 12.0 and bool(prologue.call("can_walk", player_at())),
			"full / diagonal movement slides smoothly along sofa"):
			return false
		await tap(KEY_E)
		await frames(4)
		if not check(count_line("上面的衣服都没叠，看起来是工作太忙了没时间叠。") == 1,
			"full / sofa inspection line spoken"):
			return false
		await clear_dialogue()

		# Cup inspection
		if not await inspect_point("cup", "full / Area 3 cup"):
			return false
		if not check(count_line("水还有点温度，旁边放着两包没拆的感冒冲剂。应该是才出门。") == 1, "full / afternoon cup warm + medicine line"):
			return false

		# Photo 1998 overlay
		if not await approach(point_pos("photo_1998"), "full / Area 3 photo_1998"):
			return false
		await tap(KEY_E)
		await frames(6)
		if not check(bool(prologue.get("photo_open")) and TurnState.knows_item("e_old_photo_1998"),
			"full / photo_1998 opens overlay and unlocks e_old_photo_1998"):
			return false
		await shot("04b-photo-1998")
		await tap(KEY_ESCAPE)
		await frames(6)
		if not check(not bool(prologue.get("photo_open")), "full / Esc closes photo_1998"):
			return false

		# Wall clock: arm -> leave > 125px -> reverse once, no second reverse
		if not await approach(point_pos("clock"), "full / Area 3 clock arm"):
			return false
		if not check(bool(prologue.get("wall_clock_armed")), "full / approaching clock arms reverse"):
			return false
		await tap(KEY_E)
		await frames(4)
		await clear_dialogue()
		if not await approach(Vector2(535, 435), "full / Area 3 leave clock >125px"):
			return false
		if not check(bool(prologue.get("clock_reversed")) and TurnState.knows_item("e_clock"),
			"full / leaving clock >125px reverses second hand once and unlocks e_clock"):
			return false
		var tick_after := int(prologue.get("clock_tick"))
		if not await approach(point_pos("clock"), "full / Area 3 re-approach clock"):
			return false
		if not await approach(Vector2(535, 435), "full / Area 3 re-leave clock"):
			return false
		if not check(int(prologue.get("clock_tick")) >= tick_after,
			"full / wall clock does not reverse a second time"):
			return false

	if not await interact_travel("bedroom", 4, prefix + " / Area 3 -> Area 4 bedroom"):
		return false

	# Area 4: 老宅 · 我的房间
	if not check(bool(prologue.get("entered_bedroom")), prefix + " / entering bedroom places backpack"):
		return false

	if full_run:
		if not await approach(point_pos("grandma_note"), "full / Area 4 grandma_note"):
			return false
		await tap(KEY_E)
		await frames(6)
		if not check(bool(prologue.get("note_open")) and TurnState.knows_item("e_grandma_note"),
			"full / grandma_note opens overlay and unlocks e_grandma_note"):
			return false
		await shot("05a-grandma-note")
		await tap(KEY_E)
		await frames(6)
		if not check(not bool(prologue.get("note_open")), "full / E closes grandma_note"):
			return false

		if not await approach(point_pos("diary"), "full / Area 4 diary"):
			return false
		await tap(KEY_E)
		await frames(6)
		if not check(bool(prologue.get("diary_open")) and TurnState.knows_item("e_diary")
			and count_line("我要离开这里\n也走不远") == 1,
			"full / diary opens through E with exact text and e_diary"):
			return false
		await shot("05b-diary")
		await tap(KEY_ESCAPE)
		await frames(6)
		if not check(not bool(prologue.get("diary_open")), "full / Esc closes diary"):
			return false

	# Watch pickup
	if not await approach(point_pos("watch"), prefix + " / Area 4 watch"):
		return false
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_I)
	if not check(not JournalUI.is_open(), prefix + " / I key blocked while watch dialogue open"):
		return false
	await clear_dialogue()
	if not check(bool(prologue.get("watch_taken")) and int(prologue.get("phase")) == 1
		and TurnState.knows_item("e_watch") and count_line("旧表已获得") == 1,
		prefix + " / watch picked up, phase==1, e_watch & 游戏记录：旧表已获得 recorded"):
		return false

	if full_run:
		await frames(40)
		await tap(KEY_I)
		await frames(8)
		var j_tex := JournalUI.find_children("*", "TextureRect", true, false)
		if not check(JournalUI.is_open() and TurnState.knows_item("e_watch") and j_tex.is_empty(),
			"full / I opens JournalUI with e_watch and zero PNG TextureRects"):
			return false
		await shot("05c-journal")
		await tap(KEY_ESCAPE)
		await frames(8)
		if not check(not JournalUI.is_open(), "full / Esc closes JournalUI"):
			return false

	# Return to Area 1 (Phase 1)
	if not await interact_travel("room_out", 3, prefix + " / Area 4 -> Area 3"):
		return false
	if not await interact_travel("hall_out", 2, prefix + " / Area 3 -> Area 2"):
		return false
	if not await interact_travel("yard_out", 1, prefix + " / Area 2 -> Area 1"):
		return false

	var cam_west_x := 0.0
	if full_run:
		if not await approach(Vector2(130, 415), "full / Area 1 west end"):
			return false
		await frames(24)
		cam_west_x = (prologue.get("camera_center") as Vector2).x
		if not check(cam_west_x < 500.0, "full / Area 1 west camera_center.x < 500 (%.1f)" % cam_west_x):
			return false

		# Chen + freezer open screenshot + soda
		if not await approach(point_pos("chen"), "full / Area 1 Chen"):
			return false
		await tap(KEY_E)
		await frames(4)
		var saw_freezer := false
		for _step in 16:
			var dlg: Array = prologue.get("dialogue") as Array
			if dlg.is_empty():
				break
			if bool(actors.get("soda_pending")):
				saw_freezer = true
				await frames(26)
				await shot("06a-street-chen")
				await clear_dialogue()
				break
			await tap(KEY_SPACE)
			await frames(4)
			await tap(KEY_SPACE)
			await frames(4)
		if not check(saw_freezer and bool(prologue.get("visited_chen")) and TurnState.knows_item("e_soda")
			and TurnState.people.has("p_shouye") and count_line("请你的，别客气。") == 1,
			"full / Chen opens freezer and awards e_soda and p_shouye once"):
			return false
		await frames(40)

		# Zhou < 115px auto look up + p_zhou
		if not await approach(point_pos("zhou"), "full / Area 1 Zhou"):
			return false
		await frames(10)
		if not check(bool(prologue.get("visited_zhou")) and TurnState.people.has("p_zhou")
			and bool(actors.get("zhou_watching")),
			"full / approaching Zhou <115px triggers auto look up and p_zhou"):
			return false
		await shot("06b-street-zhou")
		await tap(KEY_E)
		await frames(4)
		await clear_dialogue()

		# Street play area
		if not await approach(point_pos("play"), "full / Area 1 play"):
			return false
		await frames(12)
		await shot("06c-street-play")
		await tap(KEY_E)
		await frames(4)
		await clear_dialogue()

	# Wu repair shop
	if not await approach(point_pos("wu"), prefix + " / Area 1 Wu"):
		return false
	if full_run:
		await frames(32)
		var cam_east_x: float = (prologue.get("camera_center") as Vector2).x
		if not check(cam_east_x - cam_west_x > 800.0,
			"full / Area 1 camera_center.x scrolled >800px (%.1f -> %.1f)" % [cam_west_x, cam_east_x]):
			return false
		await shot("06d-street-wu")

	await tap(KEY_E)
	await frames(4)
	if full_run:
		var saw_1730 := false
		for _step in 16:
			var dlg: Array = prologue.get("dialogue") as Array
			if dlg.is_empty():
				break
			if bool(prologue.get("checking_watch")) and bool(prologue.get("watch_closeup_evening")):
				saw_1730 = true
				await frames(30)
				await shot("06e-watch-1730")
				await clear_dialogue()
				break
			await tap(KEY_SPACE)
			await frames(4)
			await tap(KEY_SPACE)
			await frames(4)
		if not check(saw_1730, "full / Wu triggers 17:30 watch closeup"):
			return false
	else:
		await clear_dialogue()

	if not check(bool(prologue.get("visited_wu")) and int(prologue.get("phase")) == 2
		and count_line("已经到5点半了吗，得回去了。") == 1,
		prefix + " / Wu advances to phase==2 with 17:30 call"):
		return false
	if full_run and not check(TurnState.people.has("p_wu"), "full / Wu unlocks p_wu"):
		return false

	# Return home at dusk
	if not await interact_travel("to_yard", 2, prefix + " / dusk Area 1 -> Area 2"):
		return false
	if not await interact_travel("yard_in", 3, prefix + " / dusk Area 2 -> Area 3"):
		return false
	if not check(count_line("妈，我回来了。") == 1, prefix + " / dusk re-entry does not repeat first greeting"):
		return false
	if not check(count_line("屋里还是静悄悄的，妈妈还没回来。茶几上的水已经凉了。") == 1,
		prefix + " / dusk living room line spoken once"):
		return false
	await clear_dialogue()

	if not await interact_travel("bedroom", 4, prefix + " / dusk Area 3 -> Area 4"):
		return false
	if not await approach(point_pos("chair"), prefix + " / Area 4 chair"):
		return false
	await tap(KEY_E)
	for _i in 60:
		if int(prologue.get("phase")) == 3:
			break
		await frames(6)
	if not check(get_tree().current_scene.scene_file_path == PROLOGUE
		and int(prologue.get("phase")) == 3 and bool(prologue.get("sitting")),
		prefix + " / chair sitting reaches phase==3 ending"):
		return false
	await frames(20)
	if full_run:
		await shot("07-ending")
		var flown: Dictionary = prologue.get("_pickup_flown") as Dictionary
		if not check(flown.size() == 8, "full / all 8 prologue items triggered pickup flight (%d)" % flown.size()):
			return false
	if not check(TurnState.has_flag("prologue_completed") and TurnState.knows_item("e_watch"),
		prefix + " / completion recorded with e_watch"):
		return false
	var seated_at := player_at()
	await hold(KEY_D, 30)
	if not check(player_at().distance_to(seated_at) < 1.0, prefix + " / ending locks movement"):
		return false
	var replay_button := find_button(prologue, "重玩序章")
	var return_button := find_button(prologue, "回到标题")
	if not check(replay_button != null and return_button != null,
		prefix + " / ending offers 重玩序章 and 回到标题 buttons"):
		return false
	await click(return_button.get_global_rect().get_center())
	return await reach_scene(TITLE)


func verify_opening() -> bool:
	var overlay := find_by_script(prologue, "res://ui/prologue_opening.gd")
	if not check(overlay != null, "full / opening presentation exists"):
		return false
	var body: Label = overlay.get("body") as Label
	if not check(body != null, "full / opening body label exists"):
		return false

	for beat in OPENING_LINES.size():
		for _wait in 20:
			if int(overlay.get("beat_index")) == beat:
				break
			await frames(1)
		if not check(int(overlay.get("beat_index")) == beat, "opening / reached beat #" + str(beat)):
			return false
		if not check(body.text == OPENING_LINES[beat], "opening / exact line beat #" + str(beat)):
			return false

		match beat:
			0:
				await frames(6)
				await tap(KEY_E)
				if not check(bool(overlay.get("signed_contract")), "opening / E signs contract at beat 0"):
					return false
				await frames(40)
				await shot("01-opening-0")
			1:
				await frames(45)
				await shot("01-opening-1")
			2:
				await frames(40)
				await shot("01-opening-2")
			3:
				await frames(38)
				await shot("01-opening-3")
			4:
				await frames(120)
				await shot("01-opening-4")
			5:
				await frames(40)
				await shot("01-opening-5")
			6:
				await frames(6)
				await tap(KEY_E)
				await frames(105)
				await shot("01-opening-6")
			7:
				await frames(150)
				await shot("01-opening-7")

		if body.visible_characters >= 0 and body.visible_characters < body.text.length():
			await tap(KEY_SPACE)
			await frames(2)
		await tap(KEY_SPACE)
		await frames(4)
		if beat < OPENING_LINES.size() - 1:
			for _w in 20:
				if int(overlay.get("beat_index")) > beat:
					break
				await frames(2)
		else:
			for _w in 40:
				if bool(prologue.get("story_done")):
					break
				await frames(2)
	return check(bool(prologue.get("story_done")), "opening / all 8 beats completed cleanly")


func verify_axes_and_shift() -> bool:
	var start := player_at()
	var keys := [KEY_D, KEY_A, KEY_W, KEY_S]
	var directions := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var walk_dx := 0.0
	for i in keys.size():
		var previous := player_at()
		await hold(keys[i], 22)
		var distance := (player_at() - previous).dot(directions[i])
		if i == 0:
			walk_dx = distance
		if not check(distance > 20.0, "full / real directional key " + OS.get_keycode_string(keys[i])):
			return false
	var before_shift := player_at()
	await hold_with_shift(KEY_A, 22)
	var shift_dx := before_shift.x - player_at().x
	if not check(shift_dx > walk_dx * 1.30, "full / Shift sprint faster than walk (%.1f vs %.1f)" % [shift_dx, walk_dx]):
		return false
	return await approach(start, "full / return to Area 0 start")


func verify_no_art_png_cached() -> void:
	var cached_pngs: Array[String] = []
	_scan_cached_pngs("res://art", cached_pngs)
	check(cached_pngs.is_empty(),
		"prologue / zero res://art PNGs cached in ResourceLoader (cached=%s)" % [", ".join(cached_pngs)])


func _scan_cached_pngs(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full := dir_path.path_join(entry)
			if dir.current_is_dir():
				_scan_cached_pngs(full, out)
			elif entry.ends_with(".png") and full != "res://art/icon.png":
				if ResourceLoader.has_cached(full):
					out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()


func point_pos(id: String) -> Vector2:
	return prologue.call("get_interactable_pos", id) as Vector2


func inspect_point(point_id: String, label: String) -> bool:
	if not await approach(point_pos(point_id), label):
		return false
	await tap(KEY_E)
	await frames(6)
	var dlg: Variant = prologue.get("dialogue")
	if dlg is Array and not (dlg as Array).is_empty():
		check(true, label + " opens inspection dialogue")
	else:
		check(false, label + " does not open inspection dialogue")
		return false
	await clear_dialogue()
	return true


func interact_travel(point_id: String, expected: int, label: String, repeat_key := false) -> bool:
	if not await approach(point_pos(point_id), label):
		return false
	await tap(KEY_E)
	if repeat_key:
		await tap(KEY_E)
	for _i in 75:
		if is_instance_valid(prologue) and int(prologue.get("area")) == expected and not bool(prologue.get("switching")):
			break
		await frames(2)
	return check(is_instance_valid(prologue) and int(prologue.get("area")) == expected, label)


func clear_dialogue() -> void:
	for _i in 18:
		var dlg: Variant = prologue.get("dialogue")
		if not (dlg is Array) or (dlg as Array).is_empty():
			break
		await tap(KEY_SPACE)
		await frames(4)
	await frames(6)


func approach(target: Vector2, label: String) -> bool:
	var current := player_at()
	if current.distance_to(target) <= 16.0:
		return true
	var route := find_route(current, target)
	if route.is_empty():
		return check(false, label + " / route unreachable from " + str(current) + " to " + str(target))
	for point in route:
		if not await step_to(point):
			return check(false, label + " / stuck at " + str(player_at()) + " toward " + str(point))
	return check(player_at().distance_to(target) <= 30.0, label + " / reachable by movement")


func find_route(start: Vector2, target: Vector2) -> Array[Vector2]:
	var origin := Vector2i.ZERO
	var queue: Array[Vector2i] = [origin]
	var previous: Dictionary = {origin: origin}
	var best := origin
	var closest := start.distance_to(target)
	var index := 0
	while index < queue.size() and index < 6000:
		var cell := queue[index]
		index += 1
		var point := start + Vector2(cell) * GRID
		var distance := point.distance_to(target)
		if distance < closest:
			closest = distance
			best = cell
		if closest <= 15.0:
			break
		for direction in CARDINALS:
			var next: Vector2i = cell + direction
			if previous.has(next):
				continue
			var next_point := start + Vector2(next) * GRID
			if not bool(prologue.call("can_walk", next_point)):
				continue
			if not bool(prologue.call("can_walk", (point + next_point) * 0.5)):
				continue
			previous[next] = cell
			queue.append(next)
	if closest > 30.0:
		return []
	var route: Array[Vector2] = []
	while best != origin:
		route.push_front(start + Vector2(best) * GRID)
		best = previous[best]
	return route


func step_to(goal: Vector2) -> bool:
	for _i in 12:
		var offset := goal - player_at()
		if offset.length() < 8.0:
			return true
		var horizontal := absf(offset.x) > absf(offset.y)
		var key := KEY_D if offset.x > 0.0 else KEY_A
		if not horizontal:
			key = KEY_S if offset.y > 0.0 else KEY_W
		await hold(key, clampi(roundi(absf(offset.x if horizontal else offset.y) / 3.0), 2, 10))
	return player_at().distance_to(goal) < 14.0


func hold(code: Key, duration: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await frames(duration)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await frames(4)


func hold_pair(code_a: Key, code_b: Key, duration: int) -> void:
	var eva := InputEventKey.new()
	eva.keycode = code_a
	eva.physical_keycode = code_a
	eva.pressed = true
	Input.parse_input_event(eva)
	var evb := InputEventKey.new()
	evb.keycode = code_b
	evb.physical_keycode = code_b
	evb.pressed = true
	Input.parse_input_event(evb)
	await frames(duration)
	for ev in [eva, evb]:
		var rel := ev.duplicate() as InputEventKey
		rel.pressed = false
		Input.parse_input_event(rel)
	await frames(4)


func hold_with_shift(code: Key, duration: int) -> void:
	var sh := InputEventKey.new()
	sh.keycode = KEY_SHIFT
	sh.physical_keycode = KEY_SHIFT
	sh.pressed = true
	Input.parse_input_event(sh)
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(duration)
	var rel := ev.duplicate() as InputEventKey
	rel.pressed = false
	Input.parse_input_event(rel)
	var sh_rel := sh.duplicate() as InputEventKey
	sh_rel.pressed = false
	Input.parse_input_event(sh_rel)
	await frames(4)


func tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	get_tree().root.push_input(event)
	await frames(2)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	get_tree().root.push_input(release)
	await frames(2)


func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_tree().root.push_input(motion, true)
	await frames(5)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = point
		event.global_position = point
		event.pressed = pressed
		get_tree().root.push_input(event, true)
		await frames(4)


func find_by_script(node: Node, path: String) -> Node:
	var script: Script = node.get_script()
	if script != null and script.resource_path == path:
		return node
	for child in node.get_children():
		var match_node := find_by_script(child, path)
		if match_node != null:
			return match_node
	return null


func find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for child in node.get_children():
		var button := find_button(child, text)
		if button != null:
			return button
	return null


func shot(name: String) -> void:
	var output := OS.get_environment("TURN_PROLOGUE_SHOTS")
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(output.path_join(name + ".png"))
	if result != OK:
		push_warning("Could not save prologue screenshot " + name + ": " + error_string(result))


func frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func reach_scene(path: String) -> bool:
	for _i in 120:
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == path:
			return true
		await get_tree().process_frame
	var active := get_tree().current_scene
	return check(false, "expected scene " + path + ", got " + (active.scene_file_path if active else "(none)"))


func player_at() -> Vector2:
	return prologue.get("player") as Vector2


func count_line(value: String) -> int:
	var count := 0
	for line in TurnState.backlog:
		if str(line.get("line", "")) == value:
			count += 1
	return count


func check(success: bool, label: String) -> bool:
	if success:
		passed += 1
		print("[prologue QA] PASS ", label)
	else:
		failed += 1
		push_error("[prologue QA] FAIL " + label)
	return success
