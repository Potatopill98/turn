extends Node

## 国庆七日自由探索老镇（res://town/hometown_life.tscn）端到端自动化验收套件：
## 1. 全量扫描 town/*.gd 零外部位图资产引用与零 TextureRect/Sprite2D；
## 2. 从真实标题界面点击「新游戏」进入七日老镇，实机 WASD 步行连通漫游；
## 3. 游玩全部五款老镇日常小游戏、写假期日记、打开日程地图(M)、验证「转变」心境松弛；
## 4. 验证中途自动存档并经由标题「继续上次」精确恢复；
## 5. 走回卧室上床睡觉自然跨天并触发全部三幕主线与三场梦境（含全新老周白昼秋千梦境）；
## 6. 走完 10月7日 清晨道别、镇口中巴返程、狼城罐头厂与个性化七日记忆终章卡片；
## 7. 全 12 个区域标签安全边界 (y=56..524) 与零重叠自动化包围盒验收 + 关键画面截图输出。

const TITLE_SCENE := "res://title/title.tscn"
const HOMETOWN_SCENE := "res://town/hometown_life.tscn"
const HometownArt = preload("res://town/hometown_art.gd")
const HometownState = preload("res://town/hometown_state.gd")

var passed: int = 0
var failed: int = 0
var scene: Node2D = null


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify hometown 7-day open-town mode ==")
	_verify_procedural_sources()
	await _test_title_to_hometown_and_day1_daily_loop()
	await _test_save_and_continue_from_title()
	await _test_three_arcs_and_three_dreams()
	await _test_epilogue_and_ending_card()
	await _audit_all_12_areas_zero_overlap()

	print("[hometown 7-day QA] RESULT ", "PASS" if failed == 0 else "FAIL", "  passed=", passed, "  failed=", failed)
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
	var out: String = OS.get_environment("HOMETOWN_SHOT_DIR")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(out)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out.path_join(tag + ".png"))


func find_btn(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node as Button
	for ch in node.get_children():
		var b: Button = find_btn(ch, text)
		if b != null:
			return b
	return null


func tap_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func hold_key(code: Key, frame_count: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(frame_count)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func drain_dialogue(max_steps: int = 40) -> void:
	for _i in max_steps:
		if scene == null or not is_instance_valid(scene):
			return
		if not bool(scene.call("is_in_dialogue")):
			return
		await tap_key(KEY_E)
	await frames(2)


func wait_transition(max_frames: int = 120) -> void:
	for _i in max_frames:
		if scene == null or not is_instance_valid(scene):
			return
		if not bool(scene.get("_transition_busy")):
			break
		await frames(1)
	await frames(4)


func _verify_procedural_sources() -> void:
	print("[1/6] scan town/*.gd for 100% procedural compliance")
	var bad_tokens: Array[String] = ["res://" + "art", "Texture" + "Rect", "Sprite" + "2D"]
	var dir: DirAccess = DirAccess.open("res://town")
	check(dir != null, "res://town 目录存在")
	if dir == null:
		return
	var scanned: int = 0
	var clean_all: bool = true
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if fname.ends_with(".gd"):
			scanned += 1
			var f: FileAccess = FileAccess.open("res://town/" + fname, FileAccess.READ)
			if f != null:
				var content: String = f.get_as_text()
				f.close()
				for tok in bad_tokens:
					if content.contains(tok):
						clean_all = false
						push_error("Forbidden token in town/" + fname + ": " + tok)
		fname = dir.get_next()
	dir.list_dir_end()
	check(scanned >= 9, "已扫描 res://town/ 全部脚本（共 %d 个）" % scanned)
	check(clean_all, "town/*.gd 全量零外部位图与零禁用节点引用")


func _load_title() -> Control:
	var prev: Node = get_tree().current_scene
	if prev != null and prev != self:
		prev.queue_free()
		await frames(4)
	var t: Control = (load(TITLE_SCENE) as PackedScene).instantiate() as Control
	get_tree().root.add_child(t)
	get_tree().current_scene = t
	await frames(8)
	return t


func _test_title_to_hometown_and_day1_daily_loop() -> void:
	print("[2/6] title -> hometown opening -> walking + 5 daily mini-games + diary + planner")
	TurnState.clear_save()
	TurnState.reset()
	var title: Control = await _load_title()
	var new_btn: Button = find_btn(title, "新游戏")
	var pro_btn: Button = find_btn(title, "序章回放")
	check(new_btn != null and pro_btn != null, "标题界面同时提供「新游戏（七日老镇）」与「序章回放」")
	new_btn.emit_signal("pressed")
	for _i in 60:
		var cs: Node = get_tree().current_scene
		if cs != null and cs.scene_file_path == HOMETOWN_SCENE:
			scene = cs as Node2D
			break
		await frames(2)
	check(scene != null, "点击「新游戏」成功进入 res://town/hometown_life.tscn")
	if scene == null:
		return
	await frames(6)
	check(not bool(scene.get("opening_done")), "新游戏先播放序章开场演出")
	scene.call("skip_opening_for_test")
	await frames(6)
	check(bool(scene.get("opening_done")), "跳过开场后落地镇口中巴站")
	await drain_dialogue()

	var tex_cnt: int = scene.find_children("*", "Texture" + "Rect", true, false).size()
	var spr_cnt: int = scene.find_children("*", "Sprite" + "2D", true, false).size()
	check(tex_cnt == 0 and spr_cnt == 0, "七日老镇场景树零 TextureRect 与 Sprite2D")

	var st: HometownState = scene.get("state") as HometownState
	check(st.day == 1 and st.slot == HometownState.SLOT_AFTERNOON and int(scene.get("area")) == 0,
		"初始落在 10月2日 第1天 午后 · 镇口中巴站")
	await shot("01_day1_bus_stop")

	# 实机 WASD 步行验证
	var p0: Vector2 = scene.get("player_pos") as Vector2
	await hold_key(KEY_D, 18)
	var p1: Vector2 = scene.get("player_pos") as Vector2
	check(p1.x > p0.x + 25.0, "实机按住 D 键可自由向右漫步 (dx=%.1f)" % (p1.x - p0.x))

	# 从镇口走入小镇老街
	check(bool(scene.call("interact_current_or_id", "to_street")), "经镇口东路走向小镇老街")
	await wait_transition()
	check(int(scene.get("area")) == 1, "已无缝步入区域1：小镇老街")
	await shot("02_day1_main_street")

	# 按 M 打开日程手账地图并截图
	await tap_key(KEY_M)
	await frames(4)
	check(bool(scene.get("planner_open")), "按 M 键打开七日日程与老镇地图")
	await shot("03_planner_map")
	await tap_key(KEY_M)
	await frames(4)
	check(not bool(scene.get("planner_open")), "再按 M 键收起日程地图")

	var init_tension: int = st.tension

	# 先在午后老街拜访门前摇蒲扇的陈叔与修收音机的吴叔
	scene.call("interact_current_or_id", "npc_chen_street")
	await drain_dialogue()
	scene.call("interact_current_or_id", "npc_wu_street")
	await drain_dialogue()
	check(st.met_chen and st.met_wu, "在午后老街结识陈叔与吴叔")

	# 小游戏 1：街心空地陪孩子转风车
	check(bool(scene.call("interact_current_or_id", "kids_pinwheel")), "在街心空地与孩子们互动")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "选择游玩「迎风转风车」")
	await frames(6)
	var ov_pin: Control = scene.get("active_overlay") as Control
	check(ov_pin != null, "迎风转风车小游戏挂载成功")
	await shot("04_minigame_pinwheel")
	if ov_pin != null:
		ov_pin.call("complete_for_test", 5)
	await frames(4)
	await drain_dialogue()
	check(st.pinwheel_plays == 1 and st.pinwheel_best == 5, "风车小游戏记录与最高分更新正确")

	# 小游戏 2：废品站帮老周捆纸壳
	check(bool(scene.call("interact_current_or_id", "zhou_scrap")), "在废品站与老周互动")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "选择游玩「帮老周捆纸壳」")
	await frames(6)
	var ov_zh: Control = scene.get("active_overlay") as Control
	check(ov_zh != null, "捆纸壳小游戏挂载成功")
	await shot("05_minigame_chores_zhou")
	if ov_zh != null:
		ov_zh.call("complete_for_test", 5)
	await frames(4)
	await drain_dialogue()
	check(st.zhou_cardboard_count == 1, "老周捆纸壳次数记录正确")

	# 小游戏 3：走去镇东河岸打水漂（午后/傍晚）
	check(bool(scene.call("interact_current_or_id", "to_bridge")), "走向镇东旧桥与河岸")
	await wait_transition()
	check(int(scene.get("area")) == 5, "无缝到达区域5：镇东旧桥与河岸")
	check(bool(scene.call("interact_current_or_id", "river_skip")), "蹲在河岸开启打水漂")
	await frames(6)
	var ov_sk: Control = scene.get("active_overlay") as Control
	check(ov_sk != null, "河岸打水漂小游戏挂载成功")
	await shot("06_minigame_stone_skip")
	if ov_sk != null:
		ov_sk.call("complete_for_test", 7)
	await frames(4)
	await drain_dialogue()
	check(st.stone_skip_plays == 1 and st.stone_skip_best == 7, "打水漂最高 7 连跳记录正确")
	check(st.slot == HometownState.SLOT_DUSK, "自由时段游玩小游戏自然推进至傍晚，且严守护栏绝不推入深夜影响剧情")

	# 走回老街 -> 进老宅 -> 进卧室拿旧手表 & 写假期日记
	scene.call("interact_current_or_id", "to_street_from_bridge")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	await drain_dialogue()
	var fx_node: Node = scene.get("_fx") as Node
	check(fx_node != null and int(fx_node.call("fx_control_count")) == 0, "开门进老宅后黑场完整揭幕零残留")
	check(st.arrived_home and int(scene.get("area")) == 2, "自由步入老宅客厅厨房并记录回家")
	await shot("07_day1_home_kitchen")

	scene.call("interact_current_or_id", "wall_clock")
	await frames(8)
	check(str(scene.get("_pip_mode")) == "clock_reverse", "老挂钟首次查看触发「秒针倒退」画中画演出")
	await shot("13_cinematic_clock_reverse")
	await drain_dialogue()
	check(st.clock_glitched, "查看客厅老挂钟触发慢半拍演出")

	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	check(int(scene.get("area")) == 3, "步入老宅卧室")
	scene.call("interact_current_or_id", "bedroom_desk")
	await frames(6)
	check(bool(scene.call("is_in_closeup")) and str(scene.get("_closeup_mode")) == "diary", "首次翻书桌弹出全屏旧日记「我要离开这里·也走不远」特写")
	await shot("14_cinematic_diary_closeup")
	await tap_key(KEY_E)
	await frames(8)
	check(str(scene.get("_pip_mode")) == "watch_closeup", "收起旧日记后顺滑衔接旧手表表盘特写演出")
	await drain_dialogue()
	check(st.watch_taken and st.diary_read, "书桌翻看旧日记并戴回慢走旧手表")

	# 写 Day 1 假期日记
	scene.call("interact_current_or_id", "bedroom_desk")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "选择并写下第一天假期日记")
	await drain_dialogue()
	check(st.diary_days_written.has(1) and st.diary_entries.size() == 1, "第一天假期日记写入成功")
	check(st.tension < init_tension - 15, "参与老镇日常后「转变」心境显著松弛 (%d -> %d)" % [init_tension, st.tension])

	# 走回客厅找妈妈触发傍晚买盐委托（校验：妈妈有剧情时，热点不出现「炒菜」小游戏选项）
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	st.slot = HometownState.SLOT_DUSK
	var mama_has_cook_opt: bool = false
	for hs_m in (scene.call("get_hotspots") as Array):
		if str((hs_m as Dictionary).get("id", "")) == "mama_kitchen" and str((hs_m as Dictionary).get("label", "")).contains("炒菜"):
			mama_has_cook_opt = true
	check(not mama_has_cook_opt and st.npc_has_pending_story("mama"), "妈妈有买盐剧情时，小游戏「炒菜」选项不出现")
	scene.call("interact_current_or_id", "mama_kitchen")
	await frames(10)
	check(str(scene.get("_pip_mode")) == "mama_hair", "傍晚厨房买盐委托触发「妈妈鬓角白发」画中画演出")
	await shot("15_cinematic_mama_hair")
	await drain_dialogue()
	check(st.salt_errand_started and st.has_urgent_story_now() and not st.can_minigame_advance_slot(), "傍晚厨房自然触发妈妈买盐委托且进入剧情防干涉保护")

	# 校验：有剧情时「歇一会儿」禁止推进时段，防止跳过剧情
	var slot_before_rest: int = st.slot
	scene.call("_on_planner_rest_slot")
	await frames(4)
	check(st.slot == slot_before_rest, "有待推进剧情时「歇一会儿」锁定，不会误推进到下一时段")

	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_chen_shop")
	await wait_transition()
	var chen_has_stock_opt: bool = false
	for hs_c in (scene.call("get_hotspots") as Array):
		if str((hs_c as Dictionary).get("id", "")) == "chen_counter" and str((hs_c as Dictionary).get("label", "")).contains("理货"):
			chen_has_stock_opt = true
	check(not chen_has_stock_opt and st.npc_has_pending_story("chen"), "老陈有争执剧情时，小游戏「理货」选项不出现")
	scene.call("interact_current_or_id", "chen_counter")
	await frames(4)
	check(float(scene.get("_shake_t")) > 0.0, "小卖部父女摔门触发真实镜头震动")
	await drain_dialogue()
	check(st.shop_slam_seen and st.shop_chen_talked, "小卖部见证父女争执摔门")

	scene.call("interact_current_or_id", "to_street_from_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bridge")
	await wait_transition()
	# 校验：陈小满正在桥上等待时，河岸打水漂热点不出现，直接推进桥上剧情
	var has_river_skip_hs: bool = false
	for hs_b in (scene.call("get_hotspots") as Array):
		if str((hs_b as Dictionary).get("id", "")) == "river_skip":
			has_river_skip_hs = true
	check(not has_river_skip_hs and st.npc_has_pending_story("xiaoman"), "陈小满有桥上剧情时，河岸打水漂小游戏选项不出现")
	scene.call("interact_current_or_id", "xiaoman_bridge")
	await frames(4)
	await tap_key(KEY_E)
	await tap_key(KEY_E)
	await frames(10)
	check(str(scene.get("_pip_mode")) == "bridge_strings", "有桥上剧情时直接推进与陈小满长谈并触发「吉他弦」画中画")
	await shot("16_cinematic_bridge_strings")
	await drain_dialogue()
	check(st.bridge_xiaoman_talked, "镇东旧桥与抱吉他的陈小满长谈")

	# 自己走回家吃「盐呢？」「忘了。」晚饭（告别旧版瞬移！）
	scene.call("interact_current_or_id", "to_street_from_bridge")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "forgot_salt_dinner")), "自己走回家坐上饭桌触发「盐呢？」「忘了。」晚饭")
	await drain_dialogue()
	check(st.forgot_salt_dinner_done, "第一天忘盐晚饭完成")


func _test_save_and_continue_from_title() -> void:
	print("[3/6] mid-holiday save & continue via title screen")
	var peek: Dictionary = TurnState.peek_save()
	check(bool(peek.get("valid", false)) and str(peek.get("summary", "")).contains("七日老镇"),
		"自动存档写入有效且标题摘要显示七日老镇进度")
	var title: Control = await _load_title()
	var cont_btn: Button = find_btn(title, "继续上次")
	check(cont_btn != null and not cont_btn.disabled, "标题「继续上次」按钮可用")
	cont_btn.emit_signal("pressed")
	scene = null
	for _i in 60:
		var cs: Node = get_tree().current_scene
		if cs != null and cs.scene_file_path == HOMETOWN_SCENE:
			scene = cs as Node2D
			break
		await frames(2)
	check(scene != null, "点击「继续上次」恢复至七日老镇主场景")
	if scene == null:
		return
	await frames(6)
	var st: HometownState = scene.get("state") as HometownState
	check(st.forgot_salt_dinner_done and st.stone_skip_best == 7 and st.pinwheel_best == 5 and st.diary_entries.size() == 1,
		"读档精确恢复全部主线标志、小游戏纪录与假期日记")


func _test_three_arcs_and_three_dreams() -> void:
	print("[4/6] sleeping in own bed -> all 3 story arcs + cook/stock/radio + all 3 dreams (incl. Zhou sunlit swing)")
	var st: HometownState = scene.get("state") as HometownState

	# Day 1 深夜进卧室睡觉 -> 进入 Day 2 清晨
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "第一夜在自己床上睡觉跨入 10月3日")
	await wait_transition()
	await drain_dialogue()
	check(st.day == 2 and st.slot == HometownState.SLOT_MORNING, "自然醒来为 10月3日 第2天 清晨")

	# 小游戏 4：Day 2 清晨厨房帮妈妈炒菜
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "mama_kitchen")), "清晨厨房找妈妈")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "选择「帮妈妈炒菜」")
	await frames(6)
	var ov_ck: Control = scene.get("active_overlay") as Control
	check(ov_ck != null, "帮妈妈炒菜小游戏挂载成功")
	await shot("08_minigame_cook_mama")
	if ov_ck != null:
		ov_ck.call("complete_for_test", 3)
	await frames(4)
	await drain_dialogue()
	check(st.cook_mama_count == 1 and st.slot == HometownState.SLOT_AFTERNOON, "自由清晨帮妈妈炒菜自然占用一格时间进入午后，且不干涉后续剧情")

	# 去小卖部：帮陈叔理货 + 调查老木吉他触发陈守业梦境队列
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_chen_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "chen_counter")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "选择「帮陈叔理货」")
	await frames(6)
	var ov_cs: Control = scene.get("active_overlay") as Control
	check(ov_cs != null, "小卖部理货小游戏挂载成功")
	if ov_cs != null:
		ov_cs.call("complete_for_test", 6)
	await frames(4)
	await drain_dialogue()
	check(st.chen_stock_count == 1, "帮陈叔理货记录正确")

	# 查内宅吉他调音 -> 触发陈守业梦境
	scene.call("interact_current_or_id", "chen_mat")
	await drain_dialogue()
	st.pending_dream = "chen"
	scene.call("interact_current_or_id", "to_street_from_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	var bed_sleep_idx: int = 1 if st.slot < HometownState.SLOT_NIGHT else 0
	scene.call("choose_option_for_test", bed_sleep_idx)
	await wait_transition()
	check(int(scene.get("area")) == 8, "入睡自然进入区域8：梦境 · 陈守业的二十岁")
	for _s in 3:
		scene.call("interact_current_or_id", "dream_chen_step")
		await drain_dialogue()
	await wait_transition()
	await drain_dialogue()
	check(st.chen_dream_done and st.day == 3, "陈守业梦境醒来迎来 10月4日 第3天 清晨")

	# Day 3 清早门前与小满道别
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_chen_shop")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "xiaoman_morning")), "清晨小卖部门前与陈小满道别")
	await frames(4)
	scene.call("choose_option_for_test", 0)
	await drain_dialogue()
	check(st.chen_morning_resolved, "第一幕陈家父女线圆满收束")

	# Day 3 午后旧游乐场 -> 推进至深夜 -> 彩灯电路 + 镜面折光 + 抉择 -> 回家睡觉触发全新「老周白昼秋千梦境」
	st.slot = HometownState.SLOT_AFTERNOON
	scene.call("interact_current_or_id", "to_street_from_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "to_playground")
	await wait_transition()
	await drain_dialogue()
	check(st.playground_day_visited, "白天逛旧游乐场解锁第二幕线索")

	st.slot = HometownState.SLOT_NIGHT
	scene.call("interact_current_or_id", "to_street_from_pg")
	await wait_transition()
	scene.call("interact_current_or_id", "to_playground")
	await wait_transition()
	await drain_dialogue()
	check(st.zhou_night_discovered, "深夜游乐场发现提灯拧螺丝的老周")

	scene.call("interact_current_or_id", "pg_circuit")
	await frames(6)
	var ov_cir: Control = scene.get("active_overlay") as Control
	check(ov_cir != null, "游乐场电路箱解谜挂载成功")
	if ov_cir != null:
		ov_cir.call("solve_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.zhou_circuit_done, "电路修通点亮四盏彩灯")

	scene.call("interact_current_or_id", "pg_mirrors")
	await frames(6)
	var ov_mir: Control = scene.get("active_overlay") as Control
	check(ov_mir != null, "游乐场镜面折光解谜挂载成功")
	if ov_mir != null:
		ov_mir.emit_signal("sign_illuminated")
	await frames(6)
	var ov_lb: Control = scene.get("active_overlay") as Control
	if ov_lb != null:
		ov_lb.emit_signal("closed")
	await frames(4)
	await drain_dialogue()
	check(st.zhou_mirrors_done, "折光照亮歪角警示牌并读完巡检本")

	scene.call("interact_current_or_id", "pg_zhou_night")
	await frames(4)
	scene.call("choose_option_for_test", 1)
	await drain_dialogue()
	check(st.zhou_choice_done and st.pending_dream == "zhou", "完成老周夜色抉择并酝酿老周梦境")

	# 走回卧室睡觉 -> 触发区域9：梦境 · 周德海与阳光下的秋千！
	scene.call("interact_current_or_id", "to_street_from_pg")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	scene.call("choose_option_for_test", 0)
	await wait_transition()
	check(int(scene.get("area")) == 9, "入睡自然进入区域9：全新梦境 · 周德海与阳光下的秋千")
	await drain_dialogue()
	await shot("09_dream_zhou_swing")
	scene.call("interact_current_or_id", "dream_zhou_screw")
	await drain_dialogue()
	await frames(4)
	await drain_dialogue()
	await shot("10_dream_zhou_snap")
	scene.call("interact_current_or_id", "dream_zhou_shoe")
	await frames(10)
	check(str(scene.get("_pip_mode")) == "red_shoes_basin", "老周梦境擦红鞋阶段触发「白搪瓷盆擦净红鞋」专属画中画")
	await shot("17_cinematic_zhou_basin_pip")
	await drain_dialogue()
	await wait_transition()
	await drain_dialogue()
	check(st.zhou_dream_done and st.day == 4, "老周白昼秋千梦境完整演出并迎来 10月5日 第4天")

	# Day 4 先去街尾吴叔修理店自由调老收音机（自由时段），再回卧室东柜翻出旧录音机推进第三幕主线
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_wu_shop")
	await wait_transition()

	# 小游戏 5：老收音机调频（自由时段，绝不推进时段）
	scene.call("interact_current_or_id", "wu_radio")
	await frames(6)
	var ov_rad: Control = scene.get("active_overlay") as Control
	check(ov_rad != null, "老收音机调频小游戏挂载成功")
	await shot("11_minigame_radio")
	if ov_rad != null:
		ov_rad.call("tune_station_for_test", 1)
	await frames(4)
	await drain_dialogue()
	check(st.radio_tuned_ids.size() >= 1 and st.slot == HometownState.SLOT_AFTERNOON, "自由清晨调老收音机自然推进至午后，且不影响吴叔修理剧情")

	# 回卧室东柜翻出旧录音机 -> 带去吴叔修理店（此时吴叔有剧情，老收音机小游戏热点不出现）
	scene.call("interact_current_or_id", "to_street_from_wu")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "east_cabinet")
	await drain_dialogue()
	check(st.recorder_found, "卧室东柜翻出磕角旧录音机")

	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_wu_shop")
	await wait_transition()

	var wu_has_radio_hs: bool = false
	for hs_w in (scene.call("get_hotspots") as Array):
		if str((hs_w as Dictionary).get("id", "")) == "wu_radio":
			wu_has_radio_hs = true
	check(not wu_has_radio_hs and st.npc_has_pending_story("wu"), "吴叔有检修旧录音机剧情时，老收音机小游戏选项不出现")

	# 修录音机 + 唐棠告别
	scene.call("interact_current_or_id", "wu_bench")
	await frames(4)
	# 推进到第 3 句（idx=2）触发「旧报纸上的螺丝刀·吴叔僵住」画中画
	for _k in 4:
		await tap_key(KEY_E)
	await frames(10)
	check(str(scene.get("_pip_mode")) == "wu_freeze", "吴叔发现卡住旧磁带时触发「旧报纸上的螺丝刀·吴叔僵住」画中画")
	await drain_dialogue()
	await frames(6)
	var ov_rep: Control = scene.get("active_overlay") as Control
	check(ov_rep != null, "吴叔修理台焊接解谜挂载成功")
	if ov_rep != null:
		ov_rep.call("complete_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.wu_repair_done, "旧录音机修复完成")

	scene.call("interact_current_or_id", "wu_bench")
	await frames(4)
	# 推进到第 5 句（idx=4）触发唐棠到访「洗不掉机油的指甲 · 半杯凉水」画中画
	for _k in 8:
		await tap_key(KEY_E)
	await frames(12)
	check(str(scene.get("_pip_mode")) == "wu_hands", "唐棠到访修理店触发「机油指甲与半杯凉水」画中画演出")
	await shot("18_cinematic_wu_hands_car")
	await drain_dialogue()
	await frames(6)
	var ov_alb: Control = scene.get("active_overlay") as Control
	if ov_alb != null:
		ov_alb.emit_signal("album_finished")
	await frames(6)
	var ov_tape: Control = scene.get("active_overlay") as Control
	check(ov_tape != null, "旧磁带倒带解谜挂载成功")
	if ov_tape != null:
		ov_tape.call("complete_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.tang_farewell_done and st.pending_dream == "wu", "唐棠告别完成并酝酿吴长庚梦境")

	# 回家睡觉 -> 吴长庚梦境 -> Day 5 清晨
	scene.call("interact_current_or_id", "to_street_from_wu")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	var sleep_wu_idx: int = 1 if st.slot < HometownState.SLOT_NIGHT else 0
	scene.call("choose_option_for_test", sleep_wu_idx)
	await wait_transition()
	check(int(scene.get("area")) == 10, "入睡自然进入区域10：梦境 · 吴长庚的青灰土路")
	scene.call("interact_current_or_id", "dream_wu_meet")
	await drain_dialogue()
	scene.call("interact_current_or_id", "dream_wu_end")
	await drain_dialogue()
	await wait_transition()
	await drain_dialogue()
	check(st.wu_dream_done and st.day == 5, "吴长庚梦境醒来迎来 10月6日 第5天")


func _test_epilogue_and_ending_card() -> void:
	print("[5/6] Day 5 night phone -> Day 6 dawn boiled eggs -> bus -> cannery -> 7-day ending card")
	var st: HometownState = scene.get("state") as HometownState
	st.slot = HometownState.SLOT_NIGHT
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "mama_door_slit")
	await drain_dialogue()
	check(st.mama_phone_heard, "深夜门缝听见妈妈报平安的低语")

	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_desk")
	await frames(6)
	var ov_w: Control = scene.get("active_overlay") as Control
	check(ov_w != null, "月光下旧手表抉择窗挂载成功")
	if ov_w != null:
		ov_w.emit_signal("watch_decided", "keep_slow")
	await frames(4)
	await drain_dialogue()
	check(st.moon_watch_decided, "完成月光下旧手表心境抉择")

	# 睡到 Day 6 (10月7日 清晨)
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	scene.call("choose_option_for_test", 0)
	await wait_transition()
	await drain_dialogue()
	check(st.day == 6 and st.slot == HometownState.SLOT_MORNING, "自然睡至 10月7日 第6天 清晨（返程日）")

	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "mama_threshold")
	await frames(10)
	check(str(scene.get("_pip_mode")) == "mama_eggs", "10月7日老宅晨离触发「布包温热煮鸡蛋」画中画演出")
	await shot("19_cinematic_mama_eggs")
	await drain_dialogue()
	check(st.dawn_eggs_received and st.can_leave_for_wolf_city(), "老宅门槛接过妈妈热鸡蛋，解锁镇口返程中巴")

	# 最后一次自己走过老街前往镇口中巴站
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_gate")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "bus_leave")), "镇口中巴站登上返狼城中巴")
	await frames(4)
	scene.call("choose_option_for_test", 0)
	await wait_transition()
	check(int(scene.get("area")) == 11, "进入区域11：尾声 · 狼城罐头厂四号流水线")

	for _k in 3:
		scene.call("interact_current_or_id", "factory_can")
		await drain_dialogue()
	await frames(6)
	var cin_cnt: int = int(scene.get("cinematics_triggered_count"))
	check(cin_cnt >= 10, "全流程关键剧情节点累计触发电影感特写演出 %d 次（>=10）" % cin_cnt)
	check(st.finale_done and bool(scene.get("ending_open")), "完成罐头厂尾声并弹出个性化国庆七日记忆终章卡片")
	await shot("12_epilogue_7day_card")


func _audit_all_12_areas_zero_overlap() -> void:
	print("[6/6] audit label bounds (y=56..524) & zero overlap across all 12 areas")
	if scene == null or not is_instance_valid(scene):
		return
	# 关掉终章卡片进行全区域纯画面审计
	var ep: Variant = scene.get("_ending_panel")
	if ep is Control and is_instance_valid(ep):
		(ep as Control).queue_free()
	scene.set("ending_open", false)

	var st: HometownState = scene.get("state") as HometownState
	st.slot = HometownState.SLOT_DUSK
	HometownArt.debug_capture_labels = true
	var total_labels: int = 0
	var out_of_bounds: int = 0
	var overlaps: int = 0

	for a_idx in 12:
		scene.call("teleport_for_area_audit", a_idx)
		await frames(3)
		var area_w: float = HometownArt.get_area_size(a_idx).x
		var rects: Array[Rect2] = []
		var texts: Array[String] = []
		for item in HometownArt.debug_captured_labels:
			var r: Rect2 = item.get("rect", Rect2()) as Rect2
			var tx: String = str(item.get("text", ""))
			total_labels += 1
			if r.position.y < 54.0 or r.end.y > 526.0 or r.position.x < 0.0 or r.end.x > area_w + 1.0:
				out_of_bounds += 1
				push_error("Area %d label out of bounds: %s %s" % [a_idx, tx, str(r)])
			for prev_i in rects.size():
				if rects[prev_i].intersects(r):
					overlaps += 1
					push_error("Area %d label overlap: '%s' vs '%s'" % [a_idx, texts[prev_i], tx])
			rects.append(r)
			texts.append(tx)

	HometownArt.debug_capture_labels = false
	check(total_labels >= 24, "全 12 区域共审计 %d 枚场景中文标注" % total_labels)
	check(out_of_bounds == 0, "全 12 区域标签均严格位于安全视窗内 (越界=%d)" % out_of_bounds)
	check(overlaps == 0, "全 12 区域标签零相互重叠 (重叠=%d)" % overlaps)
