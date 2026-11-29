extends Node

## 全流程可玩性与程序化视觉/机制验证（WASD + Shift + E + I + Esc 真实输入驱动）。

const PROLOGUE_SCENE := "res://prologue.tscn"
const GRID := 20.0
const CARDINALS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var prologue: Node = null
var passed := 0
var failed := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify prologue world ==")
	_verify_zero_legacy_art()
	await _run_full_playthrough()
	await _run_skip_optional_playthrough()
	for _i in 20:
		OS.delay_msec(10)
		await get_tree().process_frame
	print("== %d passed, %d failed ==" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func check(cond: bool, label: String) -> bool:
	if cond:
		passed += 1
		print("  ok  " + label)
	else:
		failed += 1
		push_error("  FAIL " + label)
		print("  FAIL " + label)
	return cond


func _verify_zero_legacy_art() -> void:
	print("[zero_legacy_art]")
	var scripts := [
		"res://prologue.gd",
		"res://world/prologue_town_actors.gd",
		"res://world/prologue_procedural_art.gd",
	]
	for path in scripts:
		var f := FileAccess.open(path, FileAccess.READ)
		check(f != null, "读取脚本: " + path)
		if f != null:
			var src := f.get_as_text()
			f.close()
			check(not src.contains("res://art"), path + " 无 res://art 引用")
			check(not src.contains("traveler_art"), path + " 无 traveler_art 引用")
		var deps := ResourceLoader.get_dependencies(path)
		var bad_dep := false
		for d in deps:
			var ds := str(d)
			if ds.contains("res://art") or ds.contains("traveler_art"):
				bad_dep = true
		check(not bad_dep, path + " 依赖链零旧 PNG / traveler_art")


func _spawn_prologue() -> Node:
	if prologue != null and is_instance_valid(prologue):
		prologue.queue_free()
		await frames(3)
	TurnState.reset()
	var packed := load(PROLOGUE_SCENE) as PackedScene
	var inst := packed.instantiate()
	get_tree().root.add_child(inst)
	prologue = inst
	await frames(4)
	return inst


func _run_full_playthrough() -> void:
	print("[full_playthrough]")
	await _spawn_prologue()
	check(not bool(prologue.get("story_done")), "开场期间禁止探索移动")
	var start_pos := _player_at()
	await _hold(KEY_D, 12)
	check(_player_at().distance_to(start_pos) < 1.0, "开场期间按 D 不会位移")

	# Esc 跳过开场进入镇口
	await _tap(KEY_ESCAPE)
	for _i in 60:
		if bool(prologue.get("story_done")):
			break
		await frames(2)
	check(bool(prologue.get("story_done")) and int(prologue.get("area")) == 0, "进入 Area 0 镇口")
	await frames(5)

	# 确认运行时探索树无 TextureRect / Sprite2D
	var tex_nodes := prologue.find_children("*", "TextureRect", true, false)
	var spr_nodes := prologue.find_children("*", "Sprite2D", true, false)
	check(tex_nodes.is_empty() and spr_nodes.is_empty(), "序章探索场景节点树 TextureRect=0 / Sprite2D=0")

	# 4向真实键盘移动 + Shift 快走对比
	var p0 := _player_at()
	await _hold(KEY_D, 24)
	var walk_dx := _player_at().x - p0.x
	check(walk_dx > 35.0, "真实按 D 向右走动 (dx=%.1f)" % walk_dx)
	var p1 := _player_at()
	await _hold_with_shift(KEY_A, 24)
	var shift_dx := p1.x - _player_at().x
	check(shift_dx > walk_dx * 1.30, "Shift 快走明显快于常速 (normal=%.1f, shift=%.1f)" % [walk_dx, shift_dx])
	await _hold(KEY_W, 12)
	await _hold(KEY_S, 12)
	check(await _approach(prologue.call("get_interactable_pos", "sign"), "镇口红漆牌子"), "走到镇口红漆牌子")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()
	check(TurnState.knows_item("e_sign"), "镇口红漆牌子解锁 e_sign")

	# 去往小镇老街 (Area 1)
	if not await _interact_travel("to_street", 1, "镇口 -> 小镇老街"):
		return
	var actors: Node2D = prologue.get("actors") as Node2D
	check(actors != null and actors.visible and actors.active, "Phase 0 小镇老街镇民已在街上正常活动")

	# Phase 0 与老陈搭话应温和提示先回老宅
	if await _approach(prologue.call("get_interactable_pos", "chen"), "Phase0 老陈"):
		await _tap(KEY_E)
		await frames(4)
		var dl: Array = prologue.get("dialogue") as Array
		check(not dl.is_empty() and str(dl[0][1]).contains("先回老宅"), "Phase 0 老陈温和引导先回老宅")
		await _clear_dialogue()

	# 往老宅 -> Area 2 老宅门前
	if not await _interact_travel("to_yard", 2, "小镇老街 -> 老宅门前"):
		return

	# 走入泥地触发 3 步脚印且仅触发一次，不困住玩家
	check(await _approach(Vector2(690, 395), "踏入泥地"), "走入老宅门前泥地")
	check(bool(prologue.get("footprints_triggered")) and TurnState.knows_item("e_footprints"), "泥地触发三步脚印并解锁 e_footprints")
	var fps: Array = prologue.get("footprints") as Array
	check(fps.size() == 3, "泥地脚印数量恰好为 3")
	await _hold(KEY_D, 14)
	await _hold(KEY_A, 14)
	check((prologue.get("footprints") as Array).size() == 3, "重复踩泥地不会多生成且不卡死")

	# 门口的两双鞋
	if await _approach(prologue.call("get_interactable_pos", "shoes_door"), "门口两双鞋"):
		await _tap(KEY_E)
		await frames(4)
		check(not (prologue.get("dialogue") as Array).is_empty(), "门口的两双鞋可调查")
		await _clear_dialogue()

	# 进入老宅（连按 E 防抖测试）-> Area 3 客厅
	check(await _approach(prologue.call("get_interactable_pos", "yard_in"), "进入老宅门口"), "走到老宅绿木门前")
	check(str(prologue.call("nearby")) == "yard_in", "门口交互提示为进入老宅 (yard_in)")
	await _tap(KEY_E)
	await _tap(KEY_E)
	for _i in 60:
		if int(prologue.get("area")) == 3 and not bool(prologue.get("switching")):
			break
		await frames(2)
	check(int(prologue.get("area")) == 3, "连按 E 安全进入老宅客厅")
	check(_count_backlog_line("妈，我回来了。") == 1, "首次进客厅播放一次「妈，我回来了。」")
	await _clear_dialogue()

	# 客厅家具滑动碰撞验证：尝试斜向贴沙发移动，不能穿进沙发且能沿边滑动
	var sofa_pos: Vector2 = prologue.call("get_interactable_pos", "sofa")
	check(await _approach(sofa_pos, "布沙发"), "走到布沙发前")
	await _hold(KEY_W, 12)
	check(bool(prologue.call("can_walk", _player_at())), "顶向沙发不会穿模卡进障碍块")
	var pre_slide_x := _player_at().x
	await _hold_pair(KEY_W, KEY_D, 12)
	check(_player_at().x > pre_slide_x + 12.0 and bool(prologue.call("can_walk", _player_at())), "斜向顶着沙发仍能沿边平滑滑动")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()

	# 茶几半杯水与感冒冲剂
	check(await _approach(prologue.call("get_interactable_pos", "cup"), "茶几半杯水"), "走到茶几前")
	await _tap(KEY_E)
	await frames(4)
	check(_count_backlog_line("水还有点温度，旁边放着两包没拆的感冒冲剂。应该是才出门。") == 1, "午后茶几提示半杯水与未拆感冒冲剂")
	await _clear_dialogue()

	# 1998 泛黄合影
	check(await _approach(prologue.call("get_interactable_pos", "photo_1998"), "八仙桌合影"), "走到八仙桌前")
	await _tap(KEY_E)
	await frames(4)
	check(bool(prologue.get("photo_open")) and TurnState.knows_item("e_old_photo_1998"), "打开 1998 合影覆层并解锁 e_old_photo_1998")
	await _tap(KEY_ESCAPE)
	await frames(4)
	check(not bool(prologue.get("photo_open")), "Esc 关闭 1998 合影覆层")

	# 墙钟：靠近 <75px 武装，再离开 >125px 倒退一格，且仅倒退一次
	check(await _approach(prologue.call("get_interactable_pos", "clock"), "墙钟前"), "走近墙钟")
	check(bool(prologue.get("wall_clock_armed")), "靠近墙钟完成武装")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()
	check(await _approach(Vector2(535, 435), "离开墙钟"), "走离墙钟触发倒退")
	check(bool(prologue.get("clock_reversed")) and TurnState.knows_item("e_clock"), "墙钟秒针倒退一格并解锁 e_clock")
	var tick_after := int(prologue.get("clock_tick"))
	check(await _approach(prologue.call("get_interactable_pos", "clock"), "再次走近墙钟"), "再次靠近墙钟")
	check(await _approach(Vector2(535, 435), "再次离开墙钟"), "再次离开墙钟")
	check(int(prologue.get("clock_tick")) >= tick_after, "墙钟不会第二次倒退")

	# 进入我的房间 -> Area 4
	if not await _interact_travel("bedroom", 4, "客厅 -> 我的房间"):
		return
	check(bool(prologue.get("entered_bedroom")), "首次进入卧室自动放下背包")

	# 奶奶的针线篮便签
	check(await _approach(prologue.call("get_interactable_pos", "grandma_note"), "奶奶针线篮"), "走到奶奶针线篮")
	await _tap(KEY_E)
	await frames(4)
	check(bool(prologue.get("note_open")) and TurnState.knows_item("e_grandma_note"), "打开奶奶便签并解锁 e_grandma_note")
	await _tap(KEY_E)
	await frames(4)
	check(not bool(prologue.get("note_open")), "E 关闭奶奶便签")

	# 旧日记
	check(await _approach(prologue.call("get_interactable_pos", "diary"), "旧日记"), "走到书桌旧日记")
	await _tap(KEY_E)
	await frames(4)
	check(bool(prologue.get("diary_open")) and TurnState.knows_item("e_diary"), "打开旧日记并解锁 e_diary")
	check(_count_backlog_line("我要离开这里\n也走不远") == 1, "日记全文写入手记回看")
	await _tap(KEY_ESCAPE)
	await frames(4)
	check(not bool(prologue.get("diary_open")), "Esc 关闭旧日记")

	# 拿起旧表 -> Phase 1
	check(await _approach(prologue.call("get_interactable_pos", "watch"), "旧表"), "走到书桌旧表")
	await _tap(KEY_E)
	await frames(4)
	check(bool(prologue.get("watch_taken")) and int(prologue.get("phase")) == 1 and TurnState.knows_item("e_watch"), "拾取旧表进入 Phase 1")
	await _clear_dialogue()

	# 按 I 打开手记并按 Esc 关闭
	await _tap(KEY_I)
	await frames(6)
	check(JournalUI.is_open(), "I 键正常打开手记")
	await _tap(KEY_ESCAPE)
	await frames(6)
	check(not JournalUI.is_open(), "Esc 正常关闭手记")

	# 出屋回到小镇老街 (Area 1)
	if not await _interact_travel("room_out", 3, "房间 -> 客厅"):
		return
	if not await _interact_travel("hall_out", 2, "客厅 -> 院子"):
		return
	if not await _interact_travel("yard_out", 1, "院子 -> 小镇老街"):
		return

	# 先走到街西，验证镜头随玩家向东走大幅滚动 (>800px)
	check(await _approach(Vector2(130, 415), "街西入口"), "走到老街西端")
	await frames(24)
	var cam_west_x: float = (prologue.get("camera_center") as Vector2).x
	check(cam_west_x < 500.0, "老街西端镜头停在左侧 (cam_x=%.1f)" % cam_west_x)

	# 老陈小卖部 + 冰柜汽水
	check(await _approach(prologue.call("get_interactable_pos", "chen"), "老陈小卖部"), "走到老陈小卖部")
	await _tap(KEY_E)
	await frames(4)
	var saw_freezer := false
	for _step in 12:
		var dlg: Array = prologue.get("dialogue") as Array
		if dlg.is_empty():
			break
		if bool(actors.get("soda_pending")):
			saw_freezer = true
		await _tap(KEY_SPACE)
		await frames(4)
		await _tap(KEY_SPACE)
		await frames(4)
	check(saw_freezer and bool(prologue.get("visited_chen")) and TurnState.knows_item("e_soda") and TurnState.people.has("p_shouye"),
		"老陈开冰柜递汽水、解锁 e_soda 与 p_shouye")

	# 靠近老周 <115px 自动抬头触发
	check(await _approach(prologue.call("get_interactable_pos", "zhou"), "老周废品摊"), "走向老周")
	await frames(6)
	check(bool(prologue.get("visited_zhou")) and TurnState.people.has("p_zhou") and bool(actors.get("zhou_watching")),
		"靠近老周自动抬头看向主角并解锁 p_zhou")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()

	# 街心空地风车孩童
	check(await _approach(prologue.call("get_interactable_pos", "play"), "街心空地"), "走到街心空地")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()

	# 吴叔修理店 + 相机跟随至东端 + 17:30 傍晚转折
	check(await _approach(prologue.call("get_interactable_pos", "wu"), "吴叔修理店"), "走到街尾吴叔修理店")
	await frames(30)
	var cam_east_x: float = (prologue.get("camera_center") as Vector2).x
	check(cam_east_x - cam_west_x > 800.0, "1860px 老街相机平滑跟随滚动 (west=%.1f -> east=%.1f)" % [cam_west_x, cam_east_x])
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()
	check(bool(prologue.get("visited_wu")) and int(prologue.get("phase")) == 2 and TurnState.people.has("p_wu"),
		"吴叔对白后进入 Phase 2 傍晚 17:30")
	check(_count_backlog_line("已经到5点半了吗，得回去了。") == 1, "触发「已经到5点半了吗，得回去了。」")

	# 傍晚回家
	if not await _interact_travel("to_yard", 2, "傍晚老街 -> 院子"):
		return
	if not await _interact_travel("yard_in", 3, "傍晚院子 -> 客厅"):
		return
	check(_count_backlog_line("妈，我回来了。") == 1, "二次进客厅不重复「妈，我回来了。」")
	check(_count_backlog_line("屋里还是静悄悄的，妈妈还没回来。茶几上的水已经凉了。") == 1, "傍晚归家提示妈妈未归与水凉")
	await _clear_dialogue()
	if not await _interact_travel("bedroom", 4, "傍晚客厅 -> 卧室"):
		return

	# 坐到书桌前完成序章
	check(await _approach(prologue.call("get_interactable_pos", "chair"), "书桌椅子"), "走到书桌前的椅子")
	await _tap(KEY_E)
	for _i in 60:
		if int(prologue.get("phase")) == 3:
			break
		await frames(6)
	check(int(prologue.get("phase")) == 3 and bool(prologue.get("sitting")) and TurnState.has_flag("prologue_completed"),
		"完整路线在椅子前坐下持表进入序章完")
	var flown: Dictionary = prologue.get("_pickup_flown") as Dictionary
	check(flown.size() == 8, "完整路线全部 8 件序章旧物触发拾取飞入动效 (flown=%d)" % flown.size())
	var replay_btn := _find_button(prologue, "重玩序章")
	var title_btn := _find_button(prologue, "回到标题")
	check(replay_btn != null and title_btn != null, "结束页提供「重玩序章」与「回到标题」按钮")

	# 收尾清理
	prologue.queue_free()
	prologue = null
	await frames(4)


func _run_skip_optional_playthrough() -> void:
	print("[skip_optional_playthrough]")
	await _spawn_prologue()
	await _tap(KEY_ESCAPE)
	for _i in 60:
		if bool(prologue.get("story_done")):
			break
		await frames(2)
	check(bool(prologue.get("story_done")), "跳过路线正常跳过开场")

	# 直接进老街 -> 老宅 -> 卧室拿表（跳过红牌/泥地/沙发/茶几/合影/墙钟/奶奶便签/日记）
	if not await _interact_travel("to_street", 1, "skip: 镇口 -> 老街"):
		return
	if not await _interact_travel("to_yard", 2, "skip: 老街 -> 院子"):
		return
	if not await _interact_travel("yard_in", 3, "skip: 院子 -> 客厅"):
		return
	await _clear_dialogue()
	if not await _interact_travel("bedroom", 4, "skip: 客厅 -> 卧室"):
		return
	check(await _approach(prologue.call("get_interactable_pos", "watch"), "skip: 旧表"), "skip: 走到旧表")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()
	check(int(prologue.get("phase")) == 1, "skip: 不读日记也能拿旧表出门")

	# 回老街直接跳过老陈/老周/空地，去找吴叔触发 17:30（验证零卡死）
	if not await _interact_travel("room_out", 3, "skip: 卧室 -> 客厅"):
		return
	if not await _interact_travel("hall_out", 2, "skip: 客厅 -> 院子"):
		return
	if not await _interact_travel("yard_out", 1, "skip: 院子 -> 老街"):
		return
	check(await _approach(prologue.call("get_interactable_pos", "wu"), "skip: 直奔吴叔"), "skip: 直奔吴叔修理店")
	await _tap(KEY_E)
	await frames(4)
	await _clear_dialogue()
	check(int(prologue.get("phase")) == 2, "skip: 跳过陈/周直接找吴叔也能推进到傍晚 17:30")

	if not await _interact_travel("to_yard", 2, "skip: 老街 -> 院子"):
		return
	if not await _interact_travel("yard_in", 3, "skip: 院子 -> 客厅"):
		return
	await _clear_dialogue()
	if not await _interact_travel("bedroom", 4, "skip: 客厅 -> 卧室"):
		return
	check(await _approach(prologue.call("get_interactable_pos", "chair"), "skip: 椅子"), "skip: 走到椅子")
	await _tap(KEY_E)
	for _i in 60:
		if int(prologue.get("phase")) == 3:
			break
		await frames(6)
	check(int(prologue.get("phase")) == 3 and TurnState.has_flag("prologue_completed"), "skip: 跳过全部可选调查依然顺利完成序章")

	prologue.queue_free()
	prologue = null
	await frames(4)


# ------------------------------------------------------------------ 辅助方法
func _interact_travel(point_id: String, expected_area: int, label: String) -> bool:
	var target: Vector2 = prologue.call("get_interactable_pos", point_id)
	if not await _approach(target, label):
		return false
	await _tap(KEY_E)
	for _i in 70:
		if int(prologue.get("area")) == expected_area and not bool(prologue.get("switching")):
			break
		await frames(2)
	await _clear_dialogue()
	return check(int(prologue.get("area")) == expected_area, label)


func _clear_dialogue() -> void:
	for _i in 18:
		var dlg: Variant = prologue.get("dialogue")
		if not (dlg is Array) or (dlg as Array).is_empty():
			break
		await _tap(KEY_SPACE)
		await frames(4)
	await frames(6)


func _approach(target: Vector2, label: String) -> bool:
	var start := _player_at()
	if start.distance_to(target) <= 16.0:
		return true
	var route := _find_route(start, target)
	if route.is_empty():
		return check(false, label + " 寻路不可达 from=" + str(start) + " to=" + str(target))
	for pt in route:
		if not await _step_to(pt):
			return check(false, label + " 移动卡在 " + str(_player_at()) + " 目标 " + str(pt))
	return check(_player_at().distance_to(target) <= 30.0, label + " 真实按键走到位")


func _find_route(start: Vector2, target: Vector2) -> Array[Vector2]:
	var origin := Vector2i.ZERO
	var queue: Array[Vector2i] = [origin]
	var prev: Dictionary = {origin: origin}
	var best := origin
	var best_dist := start.distance_to(target)
	var idx := 0
	while idx < queue.size() and idx < 6000:
		var cell := queue[idx]
		idx += 1
		var pt := start + Vector2(cell) * GRID
		var dist := pt.distance_to(target)
		if dist < best_dist:
			best_dist = dist
			best = cell
		if best_dist <= 15.0:
			break
		for d in CARDINALS:
			var nxt: Vector2i = cell + d
			if prev.has(nxt):
				continue
			var nxt_pt := start + Vector2(nxt) * GRID
			if not bool(prologue.call("can_walk", nxt_pt)):
				continue
			if not bool(prologue.call("can_walk", (pt + nxt_pt) * 0.5)):
				continue
			prev[nxt] = cell
			queue.append(nxt)
	if best_dist > 30.0:
		return []
	var route: Array[Vector2] = []
	while best != origin:
		route.push_front(start + Vector2(best) * GRID)
		best = prev[best]
	return route


func _step_to(goal: Vector2) -> bool:
	for _i in 12:
		var off := goal - _player_at()
		if off.length() < 8.0:
			return true
		var horiz := absf(off.x) > absf(off.y)
		var key := (KEY_D if off.x > 0.0 else KEY_A) if horiz else (KEY_S if off.y > 0.0 else KEY_W)
		var dur := clampi(roundi(absf(off.x if horiz else off.y) / 3.0), 2, 10)
		await _hold(key, dur)
	return _player_at().distance_to(goal) < 14.0


func _hold(code: Key, duration: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(duration)
	var rel := ev.duplicate() as InputEventKey
	rel.pressed = false
	Input.parse_input_event(rel)
	await frames(4)


func _hold_pair(code_a: Key, code_b: Key, duration: int) -> void:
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


func _hold_with_shift(code: Key, duration: int) -> void:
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


func _tap(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	get_tree().root.push_input(ev)
	await frames(2)
	var rel := ev.duplicate() as InputEventKey
	rel.pressed = false
	get_tree().root.push_input(rel)
	await frames(2)


func _player_at() -> Vector2:
	return prologue.get("player") as Vector2


func _count_backlog_line(text: String) -> int:
	var c := 0
	for entry in TurnState.backlog:
		if str(entry.get("line", "")) == text:
			c += 1
	return c


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node as Button
	for ch in node.get_children():
		var found := _find_button(ch, text)
		if found != null:
			return found
	return null


func frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame
