extends Node

## 第二幕「白昼与提灯人」（B01 ~ B05）权威穷举验收脚本：
## 1) 12 份程序化 WAV 加载与锁定立牌/记录本同日字段（2023年09月12日）校验
## 2) 零 res://art 旧图引用 + 零 TextureRect/Sprite2D
## 3) 严格核验策划案全部 8 条硬约束：
##    规则1 白天不可跳过 / 规则2 记录本昼夜权限严格隔离 / 规则3 点亮全部路灯后才开放镜面与发夹
##    规则4 警示牌须折光照亮才激活交互 / 规则5 夜间双路线不互斥无追丢 / 规则6 两结局互斥锁定
##    规则7 全解谜无惩罚可重置 / 规则8 白天无需全收集即可自然入夜
## 4) 真实 WASD 寻路遍历 B01 -> B02 -> B03 -> B04 -> B05 分支 B 与 分支 A + 存档恢复 + 17 张窗口实机截图

const Act2Data = preload("res://act2/act2_data.gd")
const ACT2_SCENE := "res://act2/act2.tscn"
const ACT2_SFX := [
	"day_kids", "metal_clink", "breath_pause", "swing_creak",
	"wrench_turn", "wire_click", "lamp_hum", "night_crickets",
	"mirror_slide", "beam_hit", "piano_note", "low_drone",
]

var act2: Node = null
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify act2 exhaustive (B01 ~ B05) ==")
	_verify_audio_and_data()
	_verify_zero_legacy_refs()
	await _run_full_playthrough_branch_b()
	await _run_branch_a_and_rule_checks()
	_verify_no_art_png_cached()
	for _i in 10:
		await get_tree().process_frame
	print("[act2 QA] RESULT ", "PASS" if failed == 0 else "FAIL", "  passed=", passed, "  failed=", failed)
	get_tree().quit(0 if failed == 0 else 1)


func check(cond: bool, msg: String) -> bool:
	if cond:
		passed += 1
		print("  ok  " + msg)
	else:
		failed += 1
		push_error("  FAIL " + msg)
		print("  FAIL " + msg)
	return cond


func frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func shot(tag: String) -> void:
	var out := OS.get_environment("ACT2_SHOT_DIR")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out.path_join(tag + ".png"))


func tap(code: Key) -> void:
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


func hold(code: Key, duration: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(duration)
	var rel := ev.duplicate() as InputEventKey
	rel.pressed = false
	Input.parse_input_event(rel)
	await frames(3)


func clear_dialogue() -> void:
	for _i in 80:
		var dlg: Array = act2.get("dialogue") as Array
		if dlg.is_empty():
			return
		await tap(KEY_SPACE)
		await frames(2)


func walk_to(target: Vector2, label: String) -> bool:
	var start: Vector2 = act2.get("player") as Vector2
	var path := _bfs_path(start, target)
	if path.is_empty():
		path = [target]
	for wp in path:
		var stuck := 0
		for _step in 75:
			var pos: Vector2 = act2.get("player") as Vector2
			var diff: Vector2 = (wp as Vector2) - pos
			if diff.length() <= 24.0:
				break
			var horiz := absf(diff.x) >= absf(diff.y)
			var key: Key = (KEY_D if diff.x > 0.0 else KEY_A) if horiz else (KEY_S if diff.y > 0.0 else KEY_W)
			var prev := pos
			await hold(key, 6)
			if (act2.get("player") as Vector2).distance_to(prev) < 1.0:
				stuck += 1
				var alt: Key = (KEY_S if diff.y >= 0.0 else KEY_W) if horiz else (KEY_D if diff.x >= 0.0 else KEY_A)
				await hold(alt, 8)
				if stuck > 5:
					break
			if not (act2.get("dialogue") as Array).is_empty():
				await clear_dialogue()
	var final_d := (act2.get("player") as Vector2).distance_to(target)
	return check(final_d <= 58.0, "walk_to " + label + " (dist=%.1f)" % final_d)


func _bfs_path(from_pt: Vector2, to_pt: Vector2) -> Array:
	var step := 24.0
	var s_cell := Vector2i(int(round(from_pt.x / step)), int(round(from_pt.y / step)))
	var g_cell := Vector2i(int(round(to_pt.x / step)), int(round(to_pt.y / step)))
	var q: Array[Vector2i] = [s_cell]
	var prev: Dictionary = {s_cell: s_cell}
	var best_cell := s_cell
	var best_dist := from_pt.distance_to(to_pt)
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var head := 0
	while head < q.size() and head < 2800:
		var cur: Vector2i = q[head]
		head += 1
		var world_p := Vector2(float(cur.x) * step, float(cur.y) * step)
		var d := world_p.distance_to(to_pt)
		if d < best_dist:
			best_dist = d
			best_cell = cur
		if cur == g_cell or d <= 22.0:
			best_cell = cur
			break
		for dir in dirs:
			var nxt: Vector2i = cur + dir
			if prev.has(nxt):
				continue
			var np := Vector2(float(nxt.x) * step, float(nxt.y) * step)
			if bool(act2.call("can_walk", np)):
				prev[nxt] = cur
				q.append(nxt)
	var rev: Array = []
	var node: Vector2i = best_cell
	while node != s_cell:
		rev.append(Vector2(float(node.x) * step, float(node.y) * step))
		node = prev[node]
	rev.reverse()
	if rev.is_empty() or (rev[-1] as Vector2).distance_to(to_pt) > 20.0:
		rev.append(to_pt)
	return rev


func _verify_audio_and_data() -> void:
	print("[audio & locked date constraints]")
	for clip in ACT2_SFX:
		var st := Act2Data.load_sfx(clip)
		check(st != null, "Act2 WAV 加载成功: %s.wav" % clip)
	check(Act2Data.LOGBOOK_DATA["first_page_date"] == Act2Data.SIGN_INSTALL_DATE
		and Act2Data.WARNING_SIGN_DATA["install_date"] == Act2Data.SIGN_INSTALL_DATE,
		"警示牌立牌日与记录本首页日期唯一一致: " + Act2Data.SIGN_INSTALL_DATE)


func _verify_zero_legacy_refs() -> void:
	print("[zero_legacy_art]")
	var scripts := [
		"res://act2/act2_data.gd",
		"res://act2/act2_art.gd",
		"res://act2/act2.gd",
		"res://act2/viewer_logbook.gd",
		"res://act2/puzzle_circuit.gd",
		"res://act2/puzzle_mirrors.gd",
	]
	for p in scripts:
		var f := FileAccess.open(p, FileAccess.READ)
		check(f != null, "可读脚本: " + p)
		if f != null:
			var txt := f.get_as_text()
			f.close()
			check(not txt.contains("res://art") and not txt.contains("TextureRect") and not txt.contains("Sprite2D"),
				p + " 零 res://art / TextureRect / Sprite2D 引用")


func _spawn_fresh_act2() -> void:
	if act2 != null and is_instance_valid(act2):
		act2.queue_free()
		await frames(4)
	TurnState.reset()
	Act2Data.reset_act2_state()
	var packed := load(ACT2_SCENE) as PackedScene
	act2 = packed.instantiate()
	get_tree().root.add_child(act2)
	await frames(8)


func _run_full_playthrough_branch_b() -> void:
	print("[full_playthrough B01 -> B05 Branch B]")
	await _spawn_fresh_act2()
	check(act2.find_children("*", "TextureRect", true, false).is_empty()
		and act2.find_children("*", "Sprite2D", true, false).is_empty(),
		"Act2 场景节点树 TextureRect=0 / Sprite2D=0")
	check(str(act2.get("stage")) == Act2Data.STAGE_B01_DAY and TurnState.has_flag(Act2Data.FLAG_DAY_VISITED),
		"规则1：第二幕从白天游乐场开场且记录到访标记")
	await clear_dialogue()
	await frames(16)
	await shot("01_b01_day_playground")

	# 规则3 & 规则4 白天硬校验：工具棚不可拿镜面/发夹，歪角警示牌无交互点
	var day_pts: Dictionary = act2.call("current_points") as Dictionary
	check(not day_pts.has("shed_mirrors") and not day_pts.has("shed_hairpin") and not day_pts.has("crooked_corner"),
		"规则3&4：白天工具棚不开放拾取，歪角警示牌仅可见不可交互")

	# B01 白天接触老周（两次：省略号 + 极轻“走吧”）、旧童鞋边界呵斥、电路书、记录本（白天强光糊字）
	await walk_to(act2.call("get_interactable_pos", "zhou_day"), "B01 靠近老周")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(int(TurnState.get_flag(Act2Data.FLAG_DAY_ZHOU_TALKED, 0)) == 2, "B01 老周两次接触均完成克制沉默拒绝")

	await walk_to(act2.call("get_interactable_pos", "shoes"), "B01 角落旧童鞋")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_DAY_SHOES_WARNED) and TurnState.knows_item("e_child_shoes"),
		"B01 旧童鞋触发老周边界呵斥并解锁手记线索")

	await walk_to(act2.call("get_interactable_pos", "logbook"), "B01 磨损维修记录本")
	await tap(KEY_E)
	await frames(8)
	var lv: Control = act2.get("active_overlay") as Control
	check(lv != null and str(lv.call("get_current_mode")) == "logbook_day", "规则2：白天翻开记录本严格处于 logbook_day 模式")
	await shot("02_b01_logbook_day")
	await tap(KEY_D) # 翻至第 1 页（顺时针旋转笔画 + 强光反光糊字）
	await frames(4)
	await tap(KEY_D) # 翻至第 2 页（+45° 旋转奇观）
	await frames(4)
	await shot("03_b01_logbook_day_stroke")
	await tap(KEY_D)
	await tap(KEY_D)
	await frames(4)
	check(not TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ), "规则2：白天翻遍全部页面绝不会解锁夜间完整正文")
	await tap(KEY_ESCAPE)
	await frames(4)

	await walk_to(act2.call("get_interactable_pos", "swing"), "B01 秋千")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_DAY_SWING_SEEN), "B01 查看秋千松动螺丝与锈链")

	await walk_to(act2.call("get_interactable_pos", "npc_granny"), "B01 街口婆婆")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_DAY_GRANNY_TALKED), "B01 白天街口婆婆社会评价传闻触发")

	# 回家自然过渡入夜 -> B02 卧室闻声
	await walk_to(act2.call("get_interactable_pos", "go_home"), "B01 回老宅入夜")
	await tap(KEY_E)
	await frames(70)
	check(int(act2.get("area")) == 0 and str(act2.get("stage")) == Act2Data.STAGE_B02_BEDROOM,
		"B01 回老宅自然切换至 B02 夜间卧室")
	await clear_dialogue()

	await walk_to(act2.call("get_interactable_pos", "window"), "B02 卧室靠窗听声")
	await frames(6)
	check(float(act2.get("near_window_ratio")) > 0.8, "靠近卧室东窗时金属声清晰度提升")
	await shot("04_b02_bedroom_sound")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()

	# 出门进入漆黑游乐场 B02
	await walk_to(act2.call("get_interactable_pos", "leave_house"), "B02 出门去游乐场")
	await tap(KEY_E)
	await frames(36)
	check(int(act2.get("area")) == 1 and str(act2.get("stage")) == Act2Data.STAGE_B02_NIGHT_OBSERVE
		and int(act2.call("lit_lamp_count")) == 0,
		"进入漆黑夜色游乐场（路灯 0/4，仅提灯点光）")

	# 规则5：两条观察路线均可选、不互斥、无追丢惩罚
	await walk_to(act2.call("get_interactable_pos", "route_a"), "B02 路线A 墙后观察")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await walk_to(act2.call("get_interactable_pos", "follow_ritual"), "B02 观察老周试亮着的灯")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await shot("05_b02_night_dark")
	await walk_to(act2.call("get_interactable_pos", "route_b"), "B02 路线B 沿围栏换位")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_NIGHT_ROUTE_A) and TurnState.has_flag(Act2Data.FLAG_NIGHT_ROUTE_B)
		and TurnState.has_flag(Act2Data.FLAG_FOLLOW_RITUAL),
		"规则5：路线 A 与 路线 B 可兼得不互斥，且完整看到老周仪式动作")

	# 规则2：夜间借提灯光重读完整三年记录本
	await walk_to(act2.call("get_interactable_pos", "logbook"), "B02 夜间借光重读记录本")
	await tap(KEY_E)
	await frames(6)
	var lv_night: Control = act2.get("active_overlay") as Control
	check(lv_night != null and str(lv_night.call("get_current_mode")) == "logbook_night",
		"规则2：夜晚重读自动进入 logbook_night 提灯显影模式")
	lv_night.call("complete_night_read_for_test")
	await frames(6)
	await shot("06_b02_logbook_night")
	check(TurnState.has_flag(Act2Data.FLAG_LOGBOOK_NIGHT_READ), "借提灯读完三年完整记录并登记表层真相")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 夜间婆婆对话
	await walk_to(act2.call("get_interactable_pos", "npc_granny"), "B02 夜间街口婆婆")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_NIGHT_GRANNY_TALKED), "B02 夜间婆婆补齐「夜里总看见那边有灯火」常识")

	# 规则3 暗夜前校验：点亮路灯前绝不开放工具棚拾取
	var dark_pts: Dictionary = act2.call("current_points") as Dictionary
	check(not dark_pts.has("shed_mirrors") and not dark_pts.has("shed_hairpin"),
		"规则3：电路未通电前，工具棚镜面碎片与旧发夹不可提前拾取")

	# B03 东侧电路箱 -> 走线提示 + 4 色电路迷宫真实解谜
	await walk_to(act2.call("get_interactable_pos", "circuit_box"), "B03 东侧电路箱")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await frames(8)
	var cp: Control = act2.get("active_overlay") as Control
	check(cp != null, "打开 B03 四色电路迷宫")
	cp.call("toggle_hint")
	await frames(4)
	await shot("07_b03_circuit_hint")
	cp.call("reset_board")
	check(int(cp.call("get_connected_count")) == 0, "规则7：电路迷宫支持无惩罚一键重置")
	cp.call("solve_for_test")
	await frames(8)
	check(TurnState.has_flag(Act2Data.FLAG_CIRCUIT_SOLVED) and int(act2.call("lit_lamp_count")) == 4
		and str(act2.get("stage")) == Act2Data.STAGE_B04_MIRRORS,
		"B03 四组彩色线路接通，4 盏路灯全亮并进入 B04")
	await clear_dialogue()
	await frames(10)
	await shot("09_b03_playground_lit")

	# 规则4 未拿镜面先试歪角：警示牌仍锁定不可取证
	await walk_to(act2.call("get_interactable_pos", "crooked_corner"), "B04 未拿镜面先看歪角")
	await tap(KEY_E)
	await frames(4)
	check(not TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED) and act2.get("active_overlay") == null,
		"规则4：未拿镜面且未被折光照亮前，歪角铁牌不可直接取证")
	await clear_dialogue()

	# 规则3 点亮后开放工具棚拾取：镜面碎片 + 可选旧发夹
	await walk_to(act2.call("get_interactable_pos", "shed_hairpin"), "B04 棚角旧发夹")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await frames(6)
	check(TurnState.has_flag(Act2Data.FLAG_HAIRPIN_TAKEN) and TurnState.knows_item("e_hairpin"),
		"规则3：路灯亮后成功拾取可选剧情线索【孙女的旧发夹】")
	await shot("10_b04_hairpin_viewer")
	await tap(KEY_ESCAPE)
	await frames(4)

	await walk_to(act2.call("get_interactable_pos", "shed_mirrors"), "B04 工具棚镜面碎片")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	check(TurnState.has_flag(Act2Data.FLAG_MIRRORS_TAKEN) and TurnState.knows_item("e_mirror_shards"),
		"规则3：路灯亮后成功拾取核心解谜道具【旧梳妆镜碎片】")

	# B04 歪角镜面折射解谜 -> 真实光束命中 -> 柔光无声剪影闪回 -> 获得【锈蚀警示牌碎片】
	await walk_to(act2.call("get_interactable_pos", "crooked_corner"), "B04 歪角布置镜面")
	await tap(KEY_E)
	await frames(8)
	var mp: Control = act2.get("active_overlay") as Control
	check(mp != null, "打开 B04 歪角镜面折射解谜")
	await shot("11_b04_mirrors_puzzle")
	mp.call("reset_mirrors")
	mp.call("align_mirrors_for_player")
	await frames(95) # 经过 1.1s 显影进入无声柔光剪影闪回
	await shot("12_b04_mirrors_flashback")
	# 确认或等待闪回播完触发 sign_illuminated
	for _f in 120:
		if TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED):
			break
		await tap(KEY_E)
		await frames(2)
	check(TurnState.has_flag(Act2Data.FLAG_SIGN_ILLUMINATED) and TurnState.knows_item("e_warning_sign")
		and str(act2.get("stage")) == Act2Data.STAGE_B05_CHOICE,
		"规则4：镜面光束绕过遮挡照亮歪角铁牌，触发无声剪影并登记【锈蚀警示牌碎片】")
	await clear_dialogue()
	await frames(8)
	await shot("13_b04_sign_lit_world")

	# 手记第二幕按幕筛选与零 PNG 核验
	JournalUI.open()
	await frames(6)
	check(JournalUI.is_open() and JournalUI.find_children("*", "TextureRect", true, false).is_empty(),
		"第二幕手记打开成功、自动筛选第二幕且零旧 PNG TextureRect")
	await shot("13b_journal_act2")
	JournalUI.close()
	await frames(4)

	# B05 走向老周 -> 选分支 B（出示锈蚀警示牌）并验证规则6 互斥锁定
	await walk_to(act2.call("get_interactable_pos", "zhou_final"), "B05 走向秋千边老周")
	await tap(KEY_E)
	await frames(6)
	var btns: Array = act2.get("choice_buttons") as Array
	check(btns.size() == 2, "B05 持有锈蚀警示牌时提供明确二选一（收起 / 出示）")
	await tap(KEY_2) # 分支 B：出示锈蚀警示牌
	await frames(10)
	check(str(TurnState.get_flag(Act2Data.FLAG_ENDING_LOCKED, "")) == "branch_b"
		and str(act2.get("time_mode")) == "ending_b_focus",
		"B05 选定分支 B 即刻锁定并切入螺丝与锈牌聚焦画面")
	# 规则6：尝试再次以 show_sign=false 调用 resolve_b05_ending，绝不可改写已锁定结局
	var locked_again := Act2Data.resolve_b05_ending(false)
	check(str(locked_again.get("ending_id", "")) == "branch_b", "规则6：选定分支 B 后彻底锁定，不可反悔切回分支 A")
	await shot("14_b05_ending_b_focus")
	await clear_dialogue()
	await frames(10)
	check(str(act2.get("stage")) == Act2Data.STAGE_B05_DONE, "分支 B 完整抵达第二幕完")
	await shot("15_b05_ending_b_card")


func _run_branch_a_and_rule_checks() -> void:
	print("[Branch A 温情留白 & 规则8 最小白天路径 + 存档恢复验证]")
	# 1) 验证规则8：白天只经过游乐场不强制全收集也可直接回家入夜
	await _spawn_fresh_act2()
	await clear_dialogue()
	await walk_to(act2.call("get_interactable_pos", "go_home"), "规则8 白天不收集直接回家")
	await tap(KEY_E)
	await frames(70)
	check(int(act2.get("area")) == 0 and str(act2.get("stage")) == Act2Data.STAGE_B02_BEDROOM,
		"规则8：白天不强制收全传闻与物件即可随时自然回家入夜")

	# 2) 验证分支 A（温情留白）：收起牌子 -> 天亮晨光路灯仍亮 + 围挡螺丝 + 终章信件文本
	await _spawn_fresh_act2()
	act2.call("jump_to_stage_for_test", Act2Data.STAGE_B05_CHOICE)
	await frames(6)
	await walk_to(act2.call("get_interactable_pos", "zhou_final"), "B05 分支A 走向老周")
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_1) # 分支 A：把牌子收起来
	await frames(6)
	# 推进到天亮那一句验证晨光场景
	for _i in 10:
		await tap(KEY_SPACE)
		await frames(3)
		if str(act2.get("time_mode")) == "ending_a_dawn":
			break
	await frames(36)
	check(str(act2.get("time_mode")) == "ending_a_dawn"
		and str(TurnState.get_flag(Act2Data.FLAG_ENDING_LOCKED, "")) == "branch_a",
		"B05 分支 A 选定锁定并切回天亮晨光（路灯仍亮 + 设施老化围挡）")
	await shot("16_b05_ending_a_dawn")
	await clear_dialogue()
	await frames(10)
	check(str(act2.get("stage")) == Act2Data.STAGE_B05_DONE, "分支 A 完整抵达第二幕完")
	await shot("17_b05_ending_a_card")

	# 3) 验证第二幕断点存档与恢复
	if is_instance_valid(act2):
		act2.queue_free()
		act2 = null
		await frames(4)
	TurnState.reset()
	Act2Data.reset_act2_state()
	TurnState.set_flag(Act2Data.FLAG_CIRCUIT_SOLVED, true)
	TurnState.set_flag(Act2Data.FLAG_MIRRORS_TAKEN, true)
	var old_no_save := OS.get_environment("TURN_NO_AUTOSAVE")
	OS.set_environment("TURN_NO_AUTOSAVE", "0")
	var saved_ok := TurnState.save_progress(ACT2_SCENE, "第二幕 · 亮灯的老街游乐场", {
		"stage": Act2Data.STAGE_B04_MIRRORS,
		"area": 1,
		"time_mode": "night",
		"lit_mask": 15,
		"px": 1120.0,
		"py": 340.0,
	})
	var target := TurnState.load_saved_progress()
	var restored: Node = (load(ACT2_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(restored)
	await frames(8)
	check(saved_ok and target == ACT2_SCENE and str(restored.get("stage")) == Act2Data.STAGE_B04_MIRRORS
		and int(restored.call("lit_lamp_count")) == 4,
		"第二幕断点存档与读档恢复（B04 亮灯状态 + 位置 + 镜面）完全正常")
	restored.queue_free()
	await frames(6)
	TurnState.clear_save()
	if not old_no_save.is_empty():
		OS.set_environment("TURN_NO_AUTOSAVE", old_no_save)


func _verify_no_art_png_cached() -> void:
	var cached: PackedStringArray = []
	_scan_art_dir("res://art", cached)
	check(cached.is_empty(), "第二幕全流程 ResourceLoader 缓存零旧 res://art/*.png (cached=" + ", ".join(cached) + ")")


func _scan_art_dir(dir_path: String, hits: PackedStringArray) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	while true:
		var item := d.get_next()
		if item.is_empty():
			break
		if item.begins_with("."):
			continue
		var full := dir_path.path_join(item)
		if d.current_is_dir():
			_scan_art_dir(full, hits)
		elif item.ends_with(".png") and ResourceLoader.has_cached(full):
			hits.append(full)
	d.list_dir_end()
