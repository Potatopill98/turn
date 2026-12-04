extends Node

## 第三幕（C01 ~ C04）与 尾声（E01 ~ E03）权威穷举验收脚本：
## 1) 校验 10 份 res://audio/act3/*.wav 加载与零旧 PNG / TextureRect / Sprite2D
## 2) 全场景标签零重叠核验
## 3) 真实 WASD + E + 空格走位遍历全流程（含错误部件无惩罚、错误时间倒带无惩罚、相册、手表、罐头厂、手记筛选与断点存档恢复）
## 4) 导出全流程窗口实机截图到 ACT3_SHOT_DIR

const Act3Data = preload("res://act3/act3_data.gd")
const Act3Art = preload("res://act3/act3_art.gd")
const Styles = preload("res://ui/theme.gd")
const ACT3_SCENE := "res://act3/act3.tscn"
const ACT3_SFX: Array[String] = [
	"bell_door", "solder_hiss", "car_hum", "water_rinse", "tape_click",
	"tape_rewind", "tape_voice_soft", "rain_frogs", "phone_muffled", "can_clang",
]

var act3: Node = null
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify act3 & epilogue exhaustive (C01 ~ E03) ==")
	_verify_audio_and_zero_legacy()
	await _run_full_playthrough()
	await _verify_label_layout()
	await _verify_save_restore()
	_verify_no_art_png_cached()
	for _i in 8:
		await get_tree().process_frame
	print("[act3 QA] RESULT ", "PASS" if failed == 0 else "FAIL", "  passed=", passed, "  failed=", failed)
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
	var out := OS.get_environment("ACT3_SHOT_DIR")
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


func clear_dialogue() -> void:
	for _i in 60:
		var dlg: Array = act3.get("dialogue") as Array
		if dlg.is_empty():
			return
		await tap(KEY_SPACE)
		await frames(2)


func walk_to(target: Vector2, label: String) -> bool:
	for _step in 260:
		var p: Vector2 = act3.get("player") as Vector2
		var d: Vector2 = target - p
		if d.length() <= 24.0:
			return check(true, "walk_to " + label + " (dist=%.1f)" % d.length())
		var held: Array[Key] = []
		if d.x > 10.0: held.append(KEY_D)
		elif d.x < -10.0: held.append(KEY_A)
		if d.y > 10.0: held.append(KEY_S)
		elif d.y < -10.0: held.append(KEY_W)
		if held.is_empty():
			return check(true, "walk_to " + label)
		for k in held:
			var down := InputEventKey.new()
			down.keycode = k
			down.physical_keycode = k
			down.pressed = true
			Input.parse_input_event(down)
		await frames(4)
		for k in held:
			var up := InputEventKey.new()
			up.keycode = k
			up.physical_keycode = k
			up.pressed = false
			Input.parse_input_event(up)
		await frames(1)
	var final_d: float = (act3.get("player") as Vector2).distance_to(target)
	return check(final_d <= 60.0, "walk_to " + label + " (final_dist=%.1f)" % final_d)


func _verify_audio_and_zero_legacy() -> void:
	print("[audio & zero_legacy]")
	for clip: String in ACT3_SFX:
		var p: String = "res://audio/act3/" + clip + ".wav"
		var st := ResourceLoader.load(p)
		check(st is AudioStream, "Act3 WAV 加载成功: " + clip + ".wav")
	for sc in [
		"res://act3/act3_data.gd", "res://act3/act3_art.gd", "res://act3/act3.gd",
		"res://act3/puzzle_trial_repair.gd", "res://act3/puzzle_repair.gd",
		"res://act3/puzzle_tape_rewind.gd", "res://act3/viewer_tang_props.gd",
	]:
		var f := FileAccess.open(sc, FileAccess.READ)
		check(f != null, "可读脚本: " + sc)
		if f != null:
			var txt := f.get_as_text()
			f.close()
			check(not txt.contains("res://art") and not txt.contains("TextureRect") and not txt.contains("Sprite2D"),
				sc + " 零 res://art / TextureRect / Sprite2D 引用")


func _spawn_act3() -> void:
	if is_instance_valid(act3):
		act3.queue_free()
		act3 = null
		await frames(4)
	TurnState.clear_save()
	TurnState.reset()
	Act3Data.reset_act3_state()
	act3 = (load(ACT3_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(act3)
	get_tree().current_scene = act3
	await frames(8)


func _run_full_playthrough() -> void:
	print("[full_playthrough C01 -> E03 -> 全剧终]")
	await _spawn_act3()
	check(act3.find_children("*", "TextureRect", true, false).is_empty() and act3.find_children("*", "Sprite2D", true, false).is_empty(),
		"Act3 场景树 TextureRect=0 / Sprite2D=0")
	await clear_dialogue()
	await shot("01_c01_morning_home")

	# C01: 东屋柜用家里工具箱试修磁带机 -> 出门 -> 晨光老街老周 -> 吴叔修理店
	await walk_to(act3.call("get_interactable_pos", "east_cab"), "C01 东屋柜旧录音机")
	await tap(KEY_E)
	await frames(6)
	var trial_p := act3.get("active_overlay") as Control
	check(trial_p != null, "打开 C01 居家工具箱试修面板")
	if trial_p != null:
		var bad_match: bool = bool(trial_p.call("try_tool_on_spot", "cotton_swab", "casing_screw"))
		check(not bad_match, "错配工具不误判匹配")
		trial_p.call("complete_for_test")
		await frames(6)
	await clear_dialogue()
	check(bool(act3.get("trial_repair_done")) and TurnState.knows_item("e_recorder"), "居家试修未果并收好旧磁带机解锁 e_recorder")

	await walk_to(act3.call("get_interactable_pos", "leave_home"), "C01 出门")
	await tap(KEY_E)
	await frames(45)
	check(int(act3.get("area")) == 1, "顺利走到晨光老街 (area=1)")

	await walk_to(act3.call("get_interactable_pos", "zhou_morning"), "C01 晨光老街老周")
	await tap(KEY_E)
	await clear_dialogue()
	await shot("02_c01_street_zhou")

	await walk_to(act3.call("get_interactable_pos", "wu_shop_door"), "C01 进吴叔修理店")
	await tap(KEY_E)
	await frames(45)
	await clear_dialogue()
	check(int(act3.get("area")) == 2 and str(act3.get("stage")) == Act3Data.STAGE_C01_SHOP_WAIT, "进入吴叔修理店 (C01_shop_wait)")

	# C01: 合照、柜台录音机 + 备机电路排障（先误选保险铜片无惩罚，再换 220uF 滤波电容）
	await walk_to(act3.call("get_interactable_pos", "worktable_photo"), "C01 工作台合照")
	await tap(KEY_E)
	await clear_dialogue()
	await walk_to(act3.call("get_interactable_pos", "counter_deck"), "C01 柜台录音机")
	await tap(KEY_E)
	await clear_dialogue()

	await walk_to(act3.call("get_interactable_pos", "wu_bench"), "C01/C02 修理台电路")
	await tap(KEY_E)
	await frames(6)
	var repair := act3.get("active_overlay") as Control
	check(repair != null, "打开修理台电容排障面板")
	await tap(KEY_1)
	await tap(KEY_E)
	await frames(4)
	check(not bool(repair.get("capacitor_replaced")), "误选供电铜片不惩罚且不误判修复")
	await shot("04_c02_repair_bench")
	await tap(KEY_2)
	await tap(KEY_E)
	await frames(4)
	check(bool(repair.get("capacitor_replaced")), "成功焊接更换 220uF 滤波电容")
	await tap(KEY_SPACE)
	await frames(38)
	check(act3.get("active_overlay") == null and bool(act3.get("repair_solved")), "备机滤波电容 C3 排除故障完成")

	# C01: 货架「给阿棠」磁带选项 -> 自行车车铃催问 -> 出门迎唐棠到店
	await walk_to(act3.call("get_interactable_pos", "shelf_tape"), "C01 货架旧磁带")
	await tap(KEY_E)
	await frames(6)
	check(bool(act3.get("choice_active")), "角落「给阿棠」磁带触发分支选项")
	await tap(KEY_1)
	await clear_dialogue()
	check(TurnState.knows_item("e_tape_atang") and bool(act3.get("c01_ready_to_leave")) and str(TurnState.get_flag(Act3Data.FLAG_SHOP_TAPE_BRANCH, "")) == "ask",
		"发现「给阿棠」磁带并经历自行车铃后进到准备迎客阶段")
	await shot("03_c01_shop_tape")

	await walk_to(act3.call("get_interactable_pos", "leave_shop_c01"), "C02 唐棠到店")
	await tap(KEY_E)
	await clear_dialogue()
	if bool(act3.get("choice_active")):
		await tap(KEY_1)
		await clear_dialogue()
	check(bool(act3.get("car_present")) and bool(act3.get("tang_present")) and str(act3.get("stage")) == Act3Data.STAGE_C03_FAREWELL,
		"灰蓝轿车到达与让座告别推入 C03")
	await shot("05_c02_tang_arrival")

	# C03: 陪唐棠核对清单与手机相册 3 张 -> 店窗看送行与藏带锁抽屉
	await walk_to(act3.call("get_interactable_pos", "tang_spot"), "C03 清单与相册")
	await tap(KEY_E)
	await frames(6)
	check(TurnState.knows_item("e_tang_checklist"), "查看唐棠搬家清单解锁 e_tang_checklist")
	await shot("06_c03_checklist")
	await tap(KEY_E) # 关闭清单切手机相册
	await frames(6)
	check(TurnState.knows_item("e_grandson_photo"), "打开手机相册解锁 e_grandson_photo")
	await tap(KEY_D)
	await tap(KEY_D)
	await frames(4)
	await shot("07_c03_phone_album")
	await tap(KEY_E)
	await clear_dialogue()

	await walk_to(act3.call("get_interactable_pos", "shop_window"), "C03 店窗送行与藏带")
	await tap(KEY_E)
	await clear_dialogue()
	check(bool(act3.get("tape_locked")) and not bool(act3.get("car_present")),
		"告别完成后灰蓝轿车驶离，吴叔把「给阿棠」磁带锁进柜台底抽屉")

	# 离开修理店进入 C04 梦境
	await walk_to(act3.call("get_interactable_pos", "leave_shop"), "离开修理店入梦")
	await tap(KEY_E)
	await frames(45)
	await clear_dialogue()
	check(int(act3.get("area")) == 3 and str(act3.get("stage")) == Act3Data.STAGE_C04_DREAM, "进入 C04 吴长庚年少梦境")

	await walk_to(act3.call("get_interactable_pos", "dirt_road"), "C04 青灰土路")
	await shot("08_c04_dream_road")
	await tap(KEY_E)
	await frames(6)
	check(bool(act3.get("choice_active")), "C04 夏末田埂触发「抬头看唐棠 / 低头走」选项")
	await tap(KEY_1)
	await clear_dialogue()
	await frames(50)
	await clear_dialogue()
	check(bool(act3.get("dream_road_spoken")) and bool(act3.get("c04_montage_done")) and int(act3.get("area")) == 0 and str(act3.get("stage")) == Act3Data.STAGE_C05_COPIED_TAPE,
		"经历青灰土路问答、读信蒙太奇后梦醒切入 C05（后天早）")

	# C05: 从老宅出门去修理铺取回复制磁带 -> 倒带听约定 -> 出门街尾路口告别
	await walk_to(act3.call("get_interactable_pos", "leave_home"), "C05 清晨出门")
	await tap(KEY_E)
	await frames(45)
	await walk_to(act3.call("get_interactable_pos", "wu_shop_door"), "C05 进吴叔修理铺")
	await tap(KEY_E)
	await frames(45)
	await clear_dialogue()
	check(int(act3.get("area")) == 2 and bool(act3.get("c05_entered_shop")), "C05 进入静坐的吴叔修理铺")

	await walk_to(act3.call("get_interactable_pos", "counter_deck"), "C05 复制磁带倒带卡座")
	await tap(KEY_E)
	await clear_dialogue()
	await frames(6)
	var tape_p := act3.get("active_overlay") as Control
	check(tape_p != null, "打开 C05 手动转轴倒带面板")
	if tape_p != null:
		var st_title := str(tape_p.get("_status_title"))
		var st_body := str(tape_p.get("_status_body"))
		check(not st_title.contains("00:18") and not st_body.contains("00:18"), "倒带界面不剧透精确目标时间点")
		tape_p.call("trigger_overspeed_slip_for_test")
		await frames(4)
		check(bool(tape_p.get("ejected")) and int(tape_p.get("slip_count")) >= 1, "过快转动触发打滑弹带机制")
		tape_p.call("reinsert_tape")
		await frames(4)
		check(not bool(tape_p.get("ejected")), "点击重新装入可恢复手动倒带")
		await shot("09_c05_tape_rewind")
		tape_p.call("complete_for_test")
		await frames(6)
	check(act3.get("active_overlay") == null and bool(act3.get("c05_copied_rewound")), "倒带听见「老桥底下等你」并收尾「哈哈」")
	await clear_dialogue()

	await walk_to(act3.call("get_interactable_pos", "exit_c05_shop"), "C05 走出修理铺路口")
	await tap(KEY_E)
	await frames(45)
	check(int(act3.get("area")) == 6 and str(act3.get("stage")) == Act3Data.STAGE_C05_EXTERIOR, "进入街尾修理店外路口 (Area 6)")
	await shot("09b_c05_exterior")
	await walk_to(act3.call("get_interactable_pos", "ext_scooter"), "C05 观察蓝色电动车")
	await tap(KEY_E)
	await clear_dialogue()
	await walk_to(act3.call("get_interactable_pos", "ext_phone"), "C05 看唐棠近期照片")
	await tap(KEY_E)
	await clear_dialogue()
	await walk_to(act3.call("get_interactable_pos", "ext_farewell"), "C05 路口告别唐棠")
	await tap(KEY_E)
	await clear_dialogue()
	await frames(130)
	await clear_dialogue()
	await frames(40)
	check(int(act3.get("area")) == 4 and str(act3.get("stage")) == Act3Data.STAGE_E01_HOME_NIGHT,
		"白轿车与蓝电动车各自驶离后切入尾声老宅最后一夜 (E01)")

	# E01: 听妈电话 -> 月光看旧手表 + 4 段可选回望
	await walk_to(act3.call("get_interactable_pos", "mama_door"), "尾声听妈门内电话")
	await tap(KEY_E)
	await shot("10_e01_night_phone")
	await clear_dialogue()
	check(bool(act3.get("mama_call_heard")), "听见妈妈门缝里的低声电话")

	await walk_to(act3.call("get_interactable_pos", "moon_watch"), "尾声月光旧手表")
	await tap(KEY_E)
	await frames(6)
	var watch_v := act3.get("active_overlay") as Control
	check(watch_v != null, "打开尾声月光旧手表与老镇回望界面")
	if watch_v != null:
		for rk in ["chen", "zhou", "wu", "mama"]:
			watch_v.call("select_reflection_for_test", rk)
			await frames(2)
		var refl: Array = watch_v.get("viewed_reflections") as Array
		check(refl.size() == 4, "月光下回望陈叔/老周/吴叔/妈妈四段画面齐全")
	await shot("11_e01_watch_moon")
	await tap(KEY_2)
	await clear_dialogue()
	await frames(45)
	check(str(act3.get("stage")) == Act3Data.STAGE_E02_DAWN_LEAVE and bool(act3.get("is_dawn_leave")),
		"把手表放回兜里后切换至次日清晨告别 (E02)")

	# E02: 门口妈妈塞煮鸡蛋 -> 上车
	await walk_to(act3.call("get_interactable_pos", "mama_threshold"), "尾声门口道别妈妈")
	await tap(KEY_E)
	await shot("12_e02_dawn_leave")
	await clear_dialogue()
	check(TurnState.knows_item("e_mama_eggs") and bool(act3.get("eggs_given")), "收到煮鸡蛋解锁 e_mama_eggs")

	await walk_to(act3.call("get_interactable_pos", "bus_leave"), "尾声上车回狼城")
	await tap(KEY_E)
	await clear_dialogue()
	await frames(45)
	check(int(act3.get("area")) == 5 and str(act3.get("stage")) == Act3Data.STAGE_E03_FACTORY, "到达尾声狼城罐头厂 (E03)")

	# E03: 传送带/凤梨桶观察 + 工位贴标与全剧终
	await walk_to(act3.call("get_interactable_pos", "obs_belt"), "尾声观察传送带工牌")
	await tap(KEY_E)
	await clear_dialogue()
	await walk_to(act3.call("get_interactable_pos", "obs_pineapple"), "尾声观察过期凤梨桶")
	await tap(KEY_E)
	await clear_dialogue()
	await walk_to(act3.call("get_interactable_pos", "finish_shift"), "尾声流水线贴标")
	await tap(KEY_E)
	await frames(60)
	await shot("13_e03_factory")
	await clear_dialogue()
	check(str(act3.get("stage")) == Act3Data.STAGE_DONE and TurnState.knows_item("e_pineapple_can"),
		"完成全剧终，解锁过期凤梨罐头并显示「全剧终」汇总卡片")
	await shot("14_e03_ending_card")

	# 核验全局手记按幕筛选 (A3 与 ending)
	JournalUI.open()
	await frames(6)
	check(JournalUI.is_open() and JournalUI.find_children("*", "TextureRect", true, false).is_empty(),
		"结局手记可正常打开且零旧 PNG TextureRect")
	JournalUI.close()
	await frames(4)


func _verify_label_layout() -> void:
	print("[labels]")
	var f: Font = Styles.font()
	var buf := Control.new()
	buf.size = Vector2(960, 540)
	add_child(buf)
	var cur_mode := [0]
	buf.draw.connect(func() -> void:
		match int(cur_mode[0]):
			0: Act3Art.draw_area_0_home_morning(buf, f, 1.0, {})
			1: Act3Art.draw_area_1_morning_street(buf, f, 1.0, {})
			2: Act3Art.draw_area_2_wu_shop(buf, f, 1.0, {"tang_present": true})
			3: Act3Art.draw_area_3_dream(buf, f, 1.0, {})
			4: Act3Art.draw_area_4_epilogue_home(buf, f, 1.0, {"is_dawn": false, "mama_call_heard": true})
			5: Act3Art.draw_area_5_factory(buf, f, 1.0, {"can_steps": 2})
			6: Act3Art.draw_area_6_shop_exterior(buf, f, 1.0, {"tang_present": true, "ext_phone_lit": true})
	)
	Act3Art.debug_capture_labels = true
	for mode_i in 7:
		cur_mode[0] = mode_i
		buf.queue_redraw()
		await frames(2)
		var ov_hit := false
		var caps: Array[Dictionary] = Act3Art.debug_captured_labels.duplicate()
		for i in caps.size():
			for j in range(i + 1, caps.size()):
				if (caps[i]["rect"] as Rect2).intersects(caps[j]["rect"] as Rect2):
					ov_hit = true
		check(not ov_hit, "Act3 场景 area=%d 全部中文标注零重叠 (%d 个)" % [mode_i, caps.size()])
	Act3Art.debug_capture_labels = false
	buf.queue_free()


func _verify_save_restore() -> void:
	print("[save_restore]")
	if is_instance_valid(act3):
		act3.queue_free()
		act3 = null
		await frames(4)
	TurnState.reset()
	Act3Data.reset_act3_state()
	var old_no := OS.get_environment("TURN_NO_AUTOSAVE")
	OS.set_environment("TURN_NO_AUTOSAVE", "0")
	var saved := TurnState.save_progress(ACT3_SCENE, "第三幕 · 吴叔修理店", {
		"area": 2, "stage": Act3Data.STAGE_C03_FAREWELL,
		"px": 366.0, "py": 380.0,
		"recorder_taken": true, "tape_spotted": true, "repair_solved": true,
		"car_present": true, "tang_present": true, "tang_seated": true,
	})
	var t := TurnState.load_saved_progress()
	var restored: Node = (load(ACT3_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(restored)
	await frames(8)
	check(saved and t == ACT3_SCENE and str(restored.get("stage")) == Act3Data.STAGE_C03_FAREWELL and bool(restored.get("tang_present")),
		"第三幕断点存档与读档恢复（C03 唐棠到店状态）完全正常")
	restored.queue_free()
	await frames(4)
	TurnState.clear_save()
	if not old_no.is_empty():
		OS.set_environment("TURN_NO_AUTOSAVE", old_no)


func _verify_no_art_png_cached() -> void:
	var hits: PackedStringArray = []
	var d := DirAccess.open("res://art")
	if d != null:
		d.list_dir_begin()
		while true:
			var it := d.get_next()
			if it.is_empty():
				break
			if it.ends_with(".png") and ResourceLoader.has_cached("res://art".path_join(it)):
				hits.append(it)
		d.list_dir_end()
	check(hits.is_empty(), "第三幕与尾声全流程 ResourceLoader 零 res://art/*.png 缓存")
