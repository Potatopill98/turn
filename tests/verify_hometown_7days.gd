extends Node

## 国庆七日自由探索老镇（res://town/hometown_life.tscn）端到端自动化验收套件：
## 1. 全量扫描 town/*.gd 零外部位图资产引用与零 TextureRect/Sprite2D；
## 2. 从真实标题界面点击「新游戏」进入七日老镇，实机 WASD 步行连通漫游；
## 3. 游玩全部五款老镇日常小游戏、写假期日记、打开日程地图(M)、验证「转变」心境松弛；
## 4. 验证中途自动存档并经由标题「继续上次」精确恢复；
## 5. 走回卧室上床睡觉自然跨天并触发全部三幕主线与三场梦境（含全新老周灯下秋千梦境）；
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


func walk_to_and_inspect(id: String) -> void:
	var points: Array = scene.call("get_hotspots")
	for point in points:
		if str(point.id) != id:
			continue
		var target: Vector2 = point.pos
		var offset: Vector2 = target - Vector2(scene.get("player_pos"))
		await hold_key(KEY_D if offset.x > 0 else KEY_A, roundi(absf(offset.x) * 60 / 228))
		offset = target - Vector2(scene.get("player_pos"))
		await hold_key(KEY_S if offset.y > 0 else KEY_W, roundi(absf(offset.y) * 60 / 228))
		check(str(scene.call("_nearest_hotspot").get("id", "")) == id, "步行可达 " + id)
		await tap_key(KEY_E)
		return
	check(false, "缺少探索节点 " + id)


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
	check(new_btn != null and pro_btn == null, "标题只提供七日老镇游戏入口")
	await shot("00_title_unified")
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
	check(not st.is_playground_unlocked() and not bool(scene.call("interact_current_or_id", "to_playground")),
		"第一幕未完成前，旧游乐场铁门关闭且不可交互")
	await shot("02_day1_main_street")

	# 按 M 打开日程手账地图并截图
	await tap_key(KEY_M)
	await frames(4)
	check(bool(scene.get("planner_open")), "按 M 键打开七日日程与老镇地图")
	await shot("03_planner_map")
	await tap_key(KEY_M)
	await frames(4)
	check(not bool(scene.get("planner_open")), "再按 M 键收起日程地图")

	# 验证 #3：第1天午后先回家时妈妈在加工厂上白班，进门与餐桌字条清晰交代去向
	check(bool(scene.call("interact_current_or_id", "to_home")), "第1天午后先推门回老宅看看")
	await wait_transition()
	check(bool(scene.call("is_in_dialogue")), "午后到家妈妈不在时，自动弹出字条说明她在加工厂上白班")
	await drain_dialogue()
	await shot("25_day1_home_afternoon_note")
	check(bool(scene.call("interact_current_or_id", "mama_note")), "午后老宅餐桌可查看妈妈压在碗底的上班字条")
	await drain_dialogue()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()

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

	# 小游戏 2：废品站帮老周捆纸壳（同时回归校验：即使游乐园标签存在，午后废品站门口必须画出老周）
	var art_st_zhou: Dictionary = scene.call("_build_art_state") as Dictionary
	check(HometownArt._npc_pose(art_st_zhou, "zhou", 1) == "scrap_yard", "午后老周准确站在废品站门口 (pose=scrap_yard)")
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

	# 校验：黄昏尚未入夜时写假期日记会提示先去逛逛/入夜后再写
	scene.call("interact_current_or_id", "bedroom_desk")
	await frames(4)
	check(not bool(scene.get("choice_open")) and st.diary_days_written.is_empty(), "白天与傍晚暂不能提前写假期日记")
	await drain_dialogue()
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
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 1)), "厨房买盐选择暖心回应妈妈")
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
	check(bool(scene.get("_a01_arguing")), "进小卖部即听见珠帘后父女争吵并触发珠帘晃动")
	await drain_dialogue()
	var chen_has_stock_opt: bool = false
	for hs_c in (scene.call("get_hotspots") as Array):
		if str((hs_c as Dictionary).get("id", "")) == "chen_counter" and str((hs_c as Dictionary).get("label", "")).contains("理货"):
			chen_has_stock_opt = true
	check(not chen_has_stock_opt and st.npc_has_pending_story("chen"), "老陈有争执剧情时，小游戏「理货」选项不出现")
	scene.call("interact_current_or_id", "chen_counter")
	await frames(6)
	var mid_arg_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(bool(mid_arg_st.get("a01_arguing", false)) and HometownArt._npc_pose(mid_arg_st, "chen", 4) == "counter",
		"争吵对话中陈守业与陈小满均锁位在场，绝不凭空消失")
	await shot("29_a01_arguing_curtain")
	# 逐步听完珠帘后父女争执 -> 拍桌 -> 冲门摔门并触发拾谱画中画
	for _k in 12:
		if str(scene.get("_pip_mode")) == "score_fallen":
			break
		await tap_key(KEY_E)
	await frames(10)
	check(bool(scene.get("_a01_sheets_dropped")) and str(scene.get("_pip_mode")) == "score_fallen",
		"完整听完珠帘后父女争吵后，小满撞帘摔门冲出并触发《出城记》跌落画中画")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "摔门后触发拾起散落《出城记》/扶稳汽水瓶互动选择")
	await drain_dialogue()
	check(st.shop_slam_seen and st.shop_chen_talked, "小卖部完整见证父女争执、摔门与老陈理齐页码")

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
	await frames(8)
	var mid_bridge_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(HometownArt._npc_pose(mid_bridge_st, "xiaoman", 5) == "bridge_guitar" and not st.bridge_xiaoman_talked and not str(scene.get("_pin_objective")).contains("忘了买盐"),
		"镇东旧桥对话期间陈小满全程在桥上抱吉他陪伴，且底栏指引不提前跳戏")
	await shot("27_bridge_xiaoman_portrait")
	await tap_key(KEY_E)
	await tap_key(KEY_E)
	await frames(10)
	check(str(scene.get("_pip_mode")) == "bridge_strings", "有桥上剧情时直接推进与陈小满长谈并触发「吉他弦」画中画")
	await shot("16_cinematic_bridge_strings")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 1)), "旧桥对话触发并选择追问陈小满最怕丢掉什么")
	await drain_dialogue()
	check(st.bridge_xiaoman_talked and st.a02_bridge_choice == "keep", "镇东旧桥与抱吉他的陈小满长谈并记入选择")

	# 自己走回家吃「盐呢？」「忘了。」晚饭（告别旧版瞬移！）并在入夜台灯下写第一天日记
	scene.call("interact_current_or_id", "to_street_from_bridge")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "forgot_salt_dinner")), "自己走回家坐上饭桌触发「盐呢？」「忘了。」晚饭")
	await frames(8)
	var mid_dinner_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(HometownArt._npc_pose(mid_dinner_st, "mama", 2) == "dinner_table" and not st.forgot_salt_dinner_done,
		"「盐呢？」「忘了。」晚饭对话期间妈妈稳坐餐桌旁热菜可见，不提前离场")
	for _di in 6:
		if int(scene.get("_dlg_idx")) >= 3:
			break
		await tap_key(KEY_E)
	await frames(8)
	await shot("28_dinner_mama_portrait")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 1)), "忘盐晚饭触发「盐呢？」餐桌选择")
	await drain_dialogue()
	check(st.forgot_salt_dinner_done and st.dinner_choice == "explain", "第一天忘盐晚饭完成")

	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_desk")
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "晚饭入夜后可在书桌选择并写下第一天假期日记")
	await drain_dialogue()
	check(st.diary_days_written.has(1) and st.diary_entries.size() == 1, "第一天假期日记在深夜灯下写入成功")
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()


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
	var day2_shop_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(float(day2_shop_st.get("a01_dash_t", -1.0)) < 0.0 and not bool(day2_shop_st.get("a01_sheets_dropped", false)), "次日走进小卖部不再残留门口陈小满重影或旧日跌落纸页")
	await shot("20_day2_chen_shop_clean")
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

	# 验证 #5：第一幕内宅探索清单 HUD + 只调吉他绝不直接触发梦境 + 未解谜完成时禁止回去睡觉并给缺失提示
	scene.set("player_pos", Vector2(720.0, 404.0))
	scene.call("_update_camera", 1.0)
	await frames(6)
	await shot("23_act1_checklist_hud")

	# 先只调老木吉他 -> 校验绝不直接触发陈守业梦境
	check(bool(scene.call("interact_current_or_id", "chen_guitar")), "调准窗边老木吉他（此时其余线索未齐）")
	await frames(6)
	var ov_gt: Control = scene.get("active_overlay") as Control
	check(ov_gt != null, "老木吉他调弦台挂载成功")
	if ov_gt != null:
		ov_gt.call("_on_lift_cloth")
		ov_gt.call("set_cent_for_test", 0.0)
		ov_gt.call("_try_lock_tuned")
	await frames(4)
	await drain_dialogue()
	check(st.pending_dream == "" and not st.is_act1_investigation_complete(),
		"只调完老木吉他时（1/4），绝不提前触发陈守业梦境")

	# 此时尝试回老宅卧室睡觉 -> 必须拦截并弹出缺失线索提示，不能弹出睡觉选项
	scene.call("interact_current_or_id", "to_street_from_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_bedroom")
	await wait_transition()
	scene.call("interact_current_or_id", "bedroom_bed")
	await frames(4)
	check(not bool(scene.get("choice_open")) and bool(scene.call("is_in_dialogue")),
		"第一幕四件核心线索未查齐时，卧室床拦截睡觉并给出精确缺失线索提示")
	await drain_dialogue()
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_chen_shop")
	await wait_transition()

	# 拼合垃圾桶里撕碎的报名表（线索 ①）
	check(bool(scene.call("interact_current_or_id", "chen_trash")), "打开垃圾桶撕碎报名表拼图")
	await frames(6)
	var ov_sg: Control = scene.get("active_overlay") as Control
	check(ov_sg != null, "报名表拼图面板挂载成功")
	if ov_sg != null:
		ov_sg.call("force_snap_for_test")
	await frames(4)
	await drain_dialogue()

	# 验证七日模式小卖部内宅全套第一幕物证与密码盒绝不空白、支持顺畅重读与往返查看
	for doc_case in [
		{"id": "chen_photos", "mode": "photos", "label": "四阶段合影", "need_dlg": false},
		{"id": "chen_cert", "mode": "cert", "label": "1994 获奖证书", "need_dlg": false},
		{"id": "xiaoman_living", "mode": "scorebook", "label": "《出城记》手写谱", "need_dlg": true},
		{"id": "chen_drawer", "mode": "notice", "label": "省歌舞团复试通知", "need_dlg": false},
	]:
		var hid: String = str(doc_case["id"])
		var want_mode: String = str(doc_case["mode"])
		var hlabel: String = str(doc_case["label"])
		check(bool(scene.call("interact_current_or_id", hid)), "第一幕内宅物证热点「%s」可触发" % hid)
		if bool(doc_case["need_dlg"]):
			await drain_dialogue()
		await frames(6)
		var dv: Control = scene.get("active_overlay") as Control
		var st_lbl: Label = (dv.get("_status_label") as Label) if dv != null else null
		var btn_a: Button = (dv.get("_btn_a") as Button) if dv != null else null
		check(dv != null and str(dv.get("mode")) == want_mode and ((btn_a != null and btn_a.visible and not btn_a.text.is_empty()) or (st_lbl != null and not st_lbl.text.is_empty())),
			"第一幕物证「%s」正确挂载为 mode=%s 且交互内容非空" % [hlabel, want_mode])
		if hid == "xiaoman_living":
			await shot("21_act1_scorebook_fixed")
		if dv != null:
			dv.emit_signal("closed")
			await frames(4)
			await drain_dialogue()

	check(bool(scene.call("interact_current_or_id", "chen_lockbox")), "打开床头柜六位黄铜密码盒")
	await frames(6)
	var lb_ov: Control = scene.get("active_overlay") as Control
	check(lb_ov != null and lb_ov.has_method("submit_code"), "密码盒面板正常挂载")
	if lb_ov != null and lb_ov.has_method("submit_code"):
		lb_ov.call("set_code_string", "061814")
		check(bool(lb_ov.call("submit_code")), "输入 061814 成功解开七日模式黄铜密码盒")
		await frames(6)
		lb_ov.emit_signal("inspect_item_requested", "savings")
		await frames(6)
		var pb_ov: Control = scene.get("active_overlay") as Control
		var pb_lbl: Label = (pb_ov.get("_status_label") as Label) if pb_ov != null else null
		check(pb_ov != null and str(pb_ov.get("mode")) == "passbook" and pb_lbl != null and not pb_lbl.text.is_empty(),
			"盒内点击存折（savings）正确映射至 mode=passbook 且非空")
		await shot("22_act1_passbook_fixed")
		if pb_ov != null:
			pb_ov.emit_signal("closed")
			await frames(6)
		var lb_reopen: Control = scene.get("active_overlay") as Control
		check(lb_reopen != null and lb_reopen.has_method("submit_code") and bool(lb_reopen.get("box_open")),
			"查看盒内物品后关闭物证页可顺畅退回已开启的密码盒托盘")
		if lb_reopen != null:
			lb_reopen.emit_signal("closed")
			await frames(4)
			await drain_dialogue()

	# 查凉席下存折 -> 弹出对话后自动打开存折面板 -> 关闭后校验四件核心线索齐备并自然酝酿陈守业梦境
	scene.call("interact_current_or_id", "chen_mat")
	await drain_dialogue()
	await frames(6)
	var mat_ov: Control = scene.get("active_overlay") as Control
	check(mat_ov != null and str(mat_ov.get("mode")) == "passbook", "凉席下存折可续开存折细览")
	if mat_ov != null:
		mat_ov.emit_signal("closed")
		await frames(4)
		await drain_dialogue()
	check(st.is_act1_investigation_complete() and st.pending_dream == "chen",
		"查齐全部四件核心旧物（4/4）后自然解锁陈守业梦境队列")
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
	check(int(scene.get("area")) == 8 and st.current_gentle_objective(8).contains("陈守业"), "入睡自然进入区域8：梦境 · 陈守业的二十岁且底栏同步切换梦境指引")
	for _s in 3:
		var detail: String = ["chen_shoes", "chen_leaves", "chen_signature"][_s]
		await walk_to_and_inspect(detail)
		check(bool(scene.call("is_in_dialogue")), "查看梦中物件 " + detail)
		await drain_dialogue()
		if _s == 1:
			scene.call("_save_checkpoint")
			var saved_pos: Vector2 = scene.get("player_pos")
			var title := await _load_title()
			find_btn(title, "继续上次").pressed.emit()
			await frames(12)
			scene = get_tree().current_scene as Node2D
			st = scene.get("state")
			check(scene.get("area") == 8 and scene.get("dream_stage") == 1 and saved_pos.is_equal_approx(scene.get("player_pos")), "邮筒旁存档，从标题续玩回到原地")
			check(scene.get("chen_dream_visited").has("cabbage"), "续玩保留已查看的墙根线索")
		await walk_to_and_inspect("dream_chen_step")
		await frames(18)
		await shot("dream_chen_%d" % _s)
		await drain_dialogue()
		if bool(scene.get("choice_open")):
			check(bool(scene.call("choose_option_for_test", 1)), "陈守业梦境节点触发并完成互动选择")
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
	var mid_xm_morn: Dictionary = scene.call("_build_art_state") as Dictionary
	check(HometownArt._npc_pose(mid_xm_morn, "xiaoman", 4) == "morning_front" and not st.chen_morning_resolved,
		"清晨门前道别期间陈小满全程在场，选完收尾后才离开")
	scene.call("choose_option_for_test", 0)
	await drain_dialogue()
	check(st.chen_morning_resolved, "第一幕陈家父女线圆满收束")

	# Day 3 午后旧游乐场（验证 #6：第一幕收束后游乐场解锁，老周离开老街外侧、出现在游乐场内部进入主线！）
	st.slot = HometownState.SLOT_AFTERNOON
	scene.call("interact_current_or_id", "to_street_from_shop")
	await wait_transition()
	var act2_street_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(st.is_playground_unlocked() and HometownArt._npc_pose(act2_street_st, "zhou", 1) == "",
		"第一幕完成后游乐场解锁，老周不再滞留老街废品站外")
	check(bool(scene.call("interact_current_or_id", "to_playground")), "第一幕完成后可顺利推门进入旧游乐场")
	await wait_transition()
	await drain_dialogue()
	var act2_pg_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(st.playground_day_visited and HometownArt._npc_pose(act2_pg_st, "zhou", 6) == "day_parts",
		"白天步入旧游乐场解锁第二幕线索，且老周正蹲在游乐场里面")
	check(bool(scene.call("interact_current_or_id", "pg_zhou_day")), "在游乐场内走向老周开启第二幕白昼主线")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 1)), "游乐场内与老周触发递旧垫片互动选择")
	await drain_dialogue()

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

	# 走回卧室睡觉 -> 触发区域9：梦境 · 周德海与灯下的秋千！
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
	check(int(scene.get("area")) == 9 and st.current_gentle_objective(9).contains("周德海"), "入睡自然进入区域9：全新梦境 · 周德海与灯下的秋千且底栏显示梦境当前指引")
	await drain_dialogue()
	await shot("09_dream_zhou_swing")
	scene.call("interact_current_or_id", "dream_zhou_screw")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "老周白昼梦境触发断链前关键抉择")
	await drain_dialogue()
	await shot("10_dream_zhou_snap")
	scene.call("interact_current_or_id", "dream_zhou_shoe")
	await frames(10)
	check(str(scene.get("_pip_mode")) == "red_shoes_basin", "老周梦境擦红鞋阶段触发「白搪瓷盆擦净红鞋」专属画中画")
	await shot("17_cinematic_zhou_basin_pip")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "老周白昼梦境屋檐水盆触发递毛巾/静默陪伴抉择")
	await drain_dialogue()
	await wait_transition()
	await drain_dialogue()
	check(st.zhou_dream_done and st.day == 4, "老周灯下秋千梦境完整演出并迎来 10月5日 第4天")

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
	await frames(6)
	var ov_trial: Control = scene.get("active_overlay") as Control
	check(ov_trial != null, "卧室东柜打开 C01 居家试修磁带机面板")
	if ov_trial != null:
		ov_trial.call("complete_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.recorder_found and st.trial_repair_done, "卧室东柜完成居家试修未果并收好磕角旧录音机")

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

	# C01: 吴叔拆机 + 合照/柜台机 + 货架「给阿棠」分支 + C02 修机与唐棠告别
	scene.call("interact_current_or_id", "wu_bench")
	await drain_dialogue()
	scene.call("interact_current_or_id", "wu_photo")
	await drain_dialogue()
	scene.call("interact_current_or_id", "wu_counter_deck")
	await drain_dialogue()
	scene.call("interact_current_or_id", "wu_shelf_tape")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "货架发现「给阿棠」磁带后选择提问分支")
	await drain_dialogue()
	check(st.c01_cassette_branch == "ask" and not bool(scene.get("_wu_car_present")),
		"C01 修理铺提问磁带分岐记入状态，且未修完前轿车不提前突兀出现")

	scene.call("interact_current_or_id", "wu_bench")
	await frames(6)
	var ov_rep: Control = scene.get("active_overlay") as Control
	check(ov_rep != null, "吴叔修理台焊接解谜挂载成功")
	if ov_rep != null:
		ov_rep.call("complete_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.wu_repair_done and bool(scene.get("_wu_car_present")), "旧录音机修复完成后窗外才缓缓驶停灰蓝色轿车")

	scene.call("interact_current_or_id", "wu_bench")
	await frames(4)
	# 推进触发「旧报纸上的螺丝刀·吴叔僵住」与「机油指甲与半杯凉水」画中画
	for _k in 8:
		if str(scene.get("_pip_mode")) == "wu_freeze":
			break
		await tap_key(KEY_E)
	await frames(8)
	check(str(scene.get("_pip_mode")) == "wu_freeze", "吴叔见到唐棠时触发「旧报纸上的螺丝刀·吴叔僵住」画中画")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "唐棠进门后选择让开墙角小马扎")
	for _k in 8:
		if str(scene.get("_pip_mode")) == "wu_hands":
			break
		await tap_key(KEY_E)
	await frames(8)
	check(str(scene.get("_pip_mode")) == "wu_hands", "唐棠到访修理店触发「机油指甲与半杯凉水」画中画演出")
	await shot("18_cinematic_wu_hands_car")
	await drain_dialogue()
	await frames(6)
	var ov_alb: Control = scene.get("active_overlay") as Control
	check(ov_alb != null and str(ov_alb.get("mode")) == "phone_album",
		"唐棠手机相册以正确 mode=phone_album 挂载（彻底告别旧录音机回退错页与卡死）")
	await shot("24_act3_phone_album_fixed")
	if ov_alb != null:
		ov_alb.call("step_slide", 1)
		await frames(4)
		ov_alb.call("step_slide", 1)
		await frames(4)
		await shot("26_act3_phone_album_beach")
		ov_alb.call("_on_close_pressed")
	await frames(4)
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "看完照片儿子搬机上车后，触发目送唐棠离去互动选择")
	await drain_dialogue()
	check(st.tang_farewell_done and st.pending_dream == "wu", "唐棠告别、儿子搬进后备箱与吴叔抽屉锁带完成，酝酿吴长庚梦境")

	# 回家睡觉 -> 吴长庚梦境 (含 Beat A 抉择) -> Day 5 清晨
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
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "梦境青灰土路触发并选择「抬头看她」")
	await drain_dialogue()
	await walk_to_and_inspect("dream_wu_echo")
	await drain_dialogue()
	scene.call("interact_current_or_id", "dream_wu_end")
	await drain_dialogue()
	await wait_transition()
	await drain_dialogue()
	check(st.wu_dream_done and st.day == 5, "吴长庚梦境醒来迎来 10月6日 第5天")

	# C05: Day 5 清晨回修理铺取回复制磁带 -> 过快打滑重装 + 匀速倒带「哈哈」 -> 店外路口告别
	scene.call("interact_current_or_id", "to_living")
	await wait_transition()
	scene.call("interact_current_or_id", "to_street_from_home")
	await wait_transition()
	scene.call("interact_current_or_id", "to_wu_shop")
	await wait_transition()
	scene.call("interact_current_or_id", "wu_bench")
	await drain_dialogue()
	await frames(6)
	var ov_tape: Control = scene.get("active_overlay") as Control
	check(ov_tape != null, "C05 修理铺挂起手动转轴倒带面板")
	if ov_tape != null:
		ov_tape.call("trigger_overspeed_slip_for_test")
		await frames(4)
		check(bool(ov_tape.get("ejected")), "C05 磁带倒带过快触发打滑弹出")
		ov_tape.call("reinsert_tape")
		await frames(4)
		ov_tape.call("complete_for_test")
	await frames(4)
	await drain_dialogue()
	check(st.c05_tape_rewound, "C05 倒带听见老桥约定并用「哈哈」笑着收尾")

	scene.call("interact_current_or_id", "to_street_from_wu")
	await wait_transition()
	check(bool(scene.call("interact_current_or_id", "c05_ext_scooter")), "C05 店外路口观察蓝色电动车")
	await drain_dialogue()
	check(bool(scene.call("interact_current_or_id", "c05_ext_phone")), "C05 店外路口看唐棠展示生活照")
	await drain_dialogue()
	check(bool(scene.call("interact_current_or_id", "c05_ext_farewell")), "C05 店外路口递出复制磁带告别唐棠")
	await drain_dialogue()
	check(st.c05_exterior_done and st.c05_ext_scooter_obs and st.c05_ext_phone_obs, "C05 店外路口电动车、照片与道别演出全部完成")
	scene.call("interact_current_or_id", "to_home")
	await wait_transition()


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
		for rk in ["chen", "zhou", "wu", "mama"]:
			ov_w.call("select_reflection_for_test", rk)
			await frames(2)
		ov_w.emit_signal("watch_decided", "keep_slow")
	await frames(4)
	await drain_dialogue()
	check(st.moon_watch_decided and st.e01_reflections_viewed.size() == 4, "完成月光下旧手表与 4 段老镇月光回望抉择")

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
	var mid_dawn_st: Dictionary = scene.call("_build_art_state") as Dictionary
	check(HometownArt._npc_pose(mid_dawn_st, "mama", 2) == "threshold" and not st.dawn_eggs_received,
		"10月7日门槛道别期间妈妈全程提着热鸡蛋站在门槛旁，选完告别才回屋")
	check(str(scene.get("_pip_mode")) == "mama_eggs", "10月7日老宅晨离触发「布包温热煮鸡蛋」画中画演出")
	await shot("19_cinematic_mama_eggs")
	await drain_dialogue()
	await frames(4)
	check(bool(scene.call("choose_option_for_test", 0)), "10月7日门槛别母选择返乡承诺回应")
	await drain_dialogue()
	check(st.dawn_eggs_received and st.e02_farewell_choice == "new_year" and st.can_leave_for_wolf_city(), "老宅门槛接过妈妈热鸡蛋，解锁镇口返程中巴")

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

	check(bool(scene.call("interact_current_or_id", "cannery_line")), "罐头厂工位观察传送带与隔壁新工牌")
	await drain_dialogue()
	check(bool(scene.call("interact_current_or_id", "cannery_pineapple")), "罐头厂观察退货区过期凤梨罐头")
	await drain_dialogue()
	for _k in 3:
		scene.call("interact_current_or_id", "factory_can")
		await drain_dialogue()
	await frames(6)
	var cin_cnt: int = int(scene.get("cinematics_triggered_count"))
	check(cin_cnt >= 10, "全流程关键剧情节点累计触发电影感特写演出 %d 次（>=10）" % cin_cnt)
	check(st.e02_obs_line and st.e02_obs_pineapple and st.finale_done and bool(scene.get("ending_open")), "完成罐头厂尾声并弹出个性化国庆七日记忆终章卡片")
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
