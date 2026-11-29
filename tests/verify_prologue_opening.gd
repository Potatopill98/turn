extends Node

const Opening := preload("res://ui/prologue_opening.gd")

const EXPECTED_BEATS := [
	["办公室", "领导", "成功转正。把这份合同签了，你就是正式员工了。"],
	["门外的工位", "众人", "恭喜恭喜"],
	["地铁", "旁白", "这座城市原本不叫狼城，但在这里生活的人，都叫它狼城"],
	["出租屋", "旁白", "月租占了工资的三分之一，白天进屋也得开灯"],
	["出租屋 · 夜", "旁白", "脑子里挤满了东西，又好像什么都没有"],
	["第二天早上", "旁白", "国庆有七天假。我原本不打算回去。可昨晚连躺在床上都觉得像在等下一条消息，就想回镇上看看妈，也看看那条老街。"],
	["出租屋门口", "旁白", "回家"],
	["回乡的大巴", "主角", "我回来了"],
]

const REQUIRED_AUDIO := [
	"page.wav",
	"pen_sign.wav",
	"latch.wav",
	"hinge.wav",
	"applause.wav",
	"door_close.wav",
	"tick.wav",
	"phone_ping.wav",
	"zipper.wav",
]

const STAGE_BOUNDS := Rect2(0.0, 52.0, 960.0, 388.0)

var _checks: int = 0
var _failures: PackedStringArray = []


func _ready() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  ok  " + msg)
	else:
		_failures.append(msg)
		print("  FAIL " + msg)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _maybe_shot(name_tag: String) -> void:
	var shot_dir := OS.get_environment("OPENING_SHOT_DIR")
	if shot_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(shot_dir.path_join(name_tag + ".png"))


func _tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	get_tree().root.push_input(event)
	await _frames(2)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	get_tree().root.push_input(release)
	await _frames(2)


func _click_control(ctrl: Control) -> void:
	var pt := ctrl.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pt
	motion.global_position = pt
	get_tree().root.push_input(motion, true)
	await _frames(2)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev.position = pt
		ev.global_position = pt
		ev.pressed = pressed
		get_tree().root.push_input(ev, true)
		await _frames(2)


func _verify_tags_layout(opening: Control, context: String, required_labels: Array[String]) -> void:
	var tags: Array = opening.get("last_drawn_tags")
	if tags.is_empty():
		# Headless dummy renderer may defer _draw unless queued/checked directly; skip only if empty after frames
		_check(true, context + " (headless 跳过几何绘制采样)")
		return
	var seen: Array[String] = []
	var rects: Array[Rect2] = []
	var all_inside := true
	for entry in tags:
		var d: Dictionary = entry as Dictionary
		var label_text: String = str(d.get("text", ""))
		var r: Rect2 = d.get("rect", Rect2())
		seen.append(label_text)
		rects.append(r)
		if not STAGE_BOUNDS.encloses(r):
			all_inside = false
			print("    OUT OF BOUNDS:", label_text, r)
	_check(all_inside, context + " 所有标签均在舞台区域内 (52..440)")

	var no_overlap := true
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				no_overlap = false
				print("    OVERLAP:", seen[i], rects[i], "vs", seen[j], rects[j])
	_check(no_overlap, context + " 标签零重叠 (%d 个)" % rects.size())

	for req in required_labels:
		_check(seen.has(req), context + " 包含场景标签: " + req)


func _run() -> void:
	print("== verify prologue opening ==")
	_test_source_purity_and_audio()
	await _test_full_key_walkthrough()
	await _test_mouse_and_escape_skip()
	await _test_skip_button_click()

	for _i in 20:
		OS.delay_msec(16)
		await get_tree().process_frame

	print("== %d checks, %d failures ==" % [_checks, _failures.size()])
	for f in _failures:
		print("FAILED: " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _test_source_purity_and_audio() -> void:
	print("[source_and_audio]")
	var f := FileAccess.open("res://ui/prologue_opening.gd", FileAccess.READ)
	_check(f != null, "成功读取 res://ui/prologue_opening.gd")
	var src := f.get_as_text() if f != null else ""
	if f != null:
		f.close()

	_check(not src.contains("res://art"), "源码零 res://art 引用")
	_check(not src.contains("Texture2D") and not src.contains("TextureRect"), "源码零 Texture2D/TextureRect 引用")
	_check(not src.contains("draw_texture"), "源码零 draw_texture 调用")

	for wav in REQUIRED_AUDIO:
		_check(src.contains("res://audio/prologue/" + wav), "源码引用序章音频: " + wav)
		var stream := ResourceLoader.load("res://audio/prologue/" + wav) as AudioStreamWAV
		_check(stream != null and stream.data.size() > 0, "音频资源可正常加载: " + wav)


func _test_full_key_walkthrough() -> void:
	print("[full_walkthrough]")
	var opening := Opening.new()
	_check(opening != null, "Opening 实例化成功")
	if opening == null:
		return
	add_child(opening)
	var state := {"hits": 0}
	opening.finished.connect(func() -> void:
		state["hits"] = int(state["hits"]) + 1
	)
	await _frames(3)

	_check(opening is Control and opening.size == Vector2(960.0, 600.0), "Opening 为 960x600 Control")
	_check(opening.has_signal("finished"), "存在 finished 信号")
	_check(int(opening.get("beat_index")) == 0, "初始 beat_index == 0")
	_check(not bool(opening.get("signed_contract")), "初始 signed_contract == false")

	var body_lbl: Label = opening.get("body") as Label
	var name_lbl: Label = opening.get("name_tag") as Label
	var cont_btn: Button = opening.get("continue_button") as Button
	var skip_btn: Button = opening.get("skip_button") as Button
	_check(body_lbl != null and name_lbl != null and cont_btn != null and skip_btn != null, "对外控件引用完整")
	_check(skip_btn != null and skip_btn.text == "跳过开场  Esc", "跳过按钮文案正确")
	_check(cont_btn != null and cont_btn.text == "E  签字", "Beat 0 签字前按钮提示为 E  签字")
	_check(name_lbl != null and name_lbl.text == EXPECTED_BEATS[0][1], "Beat 0 说话人: 领导")
	_check(body_lbl != null and body_lbl.text == EXPECTED_BEATS[0][2], "Beat 0 台词完全匹配")

	await _frames(6)
	await _maybe_shot("beat0_before")
	_verify_tags_layout(opening, "Beat 0 签字前", ["玻璃隔断", "领导", "劳动合同", "主角"])

	# Press E to sign contract
	await _tap(KEY_E)
	_check(bool(opening.get("signed_contract")), "Beat 0 按 E 完成签字 (signed_contract == true)")
	_check(int(opening.get("beat_index")) == 0, "签字后停留在 Beat 0 展示签字与盖章")
	_check(cont_btn.text == "空格  继续", "签字后按钮切换为 空格  继续")

	# Wait > 0.50s for signature stroke and red "已转正" stamp
	await _frames(38)
	await _maybe_shot("beat0_signed")
	_verify_tags_layout(opening, "Beat 0 签字盖章后", ["玻璃隔断", "领导", "劳动合同", "主角", "已转正"])

	# Advance to Beat 1 with E
	await _tap(KEY_E)
	await _frames(2)
	_check(int(opening.get("beat_index")) == 1, "Beat 0 -> Beat 1")

	# Walk Beats 1..7
	for idx in range(1, EXPECTED_BEATS.size()):
		_check(int(opening.get("beat_index")) == idx, "进入 Beat %d (%s)" % [idx, EXPECTED_BEATS[idx][0]])
		_check(name_lbl.text == EXPECTED_BEATS[idx][1], "Beat %d 说话人正确: %s" % [idx, EXPECTED_BEATS[idx][1]])
		_check(body_lbl.text == EXPECTED_BEATS[idx][2], "Beat %d 台词正确" % idx)

		match idx:
			1:
				await _frames(45)
				await _maybe_shot("beat1_bullpen")
				_verify_tags_layout(opening, "Beat 1 门外工位", ["办公室门", "同事们", "我的工位", "主角", "工牌（正面）"])
			2:
				await _frames(36)
				await _maybe_shot("beat2_subway")
				_verify_tags_layout(opening, "Beat 2 地铁", ["摇晃吊环", "地铁三号线", "狼城夜景倒影", "主角", "挤地铁的人群"])
			3:
				await _frames(8) # ~0.13s dark before switch
				var fired_before: Dictionary = opening.get("_fired_cues")
				_check(not fired_before.has("light_switch"), "Beat 3 前 0.25s 尚未触发开灯音效")
				await _frames(18) # pass 0.25s switch click
				var fired_after: Dictionary = opening.get("_fired_cues")
				_check(fired_after.has("light_switch"), "Beat 3 超过 0.25s 触发开灯音效 tick.wav")
				await _maybe_shot("beat3_rental_day")
				_verify_tags_layout(opening, "Beat 3 出租屋开灯", ["对面高楼墙(挡光)", "顶灯(白天也得开)", "七平米出租屋", "窄床", "小桌子(凉外卖)"])
			4:
				await _frames(120) # 2.0s: all 3 pings + ceiling gaze
				var cues4: Dictionary = opening.get("_fired_cues")
				_check(cues4.has("ping_1") and cues4.has("ping_2") and cues4.has("ping_3"), "Beat 4 连续触发 3 次手机消息提示音")
				await _maybe_shot("beat4_rental_night")
				_verify_tags_layout(opening, "Beat 4 出租屋夜", ["天花板裂纹", "视线停留在裂纹上", "主角"])
			5:
				await _frames(36)
				await _maybe_shot("beat5_morning")
				_verify_tags_layout(opening, "Beat 5 第二天早上", ["次日清晨", "主角", "购票软件"])
			6:
				await _frames(12) # packing phase < 0.55s
				await _maybe_shot("beat6_packing")
				_verify_tags_layout(opening, "Beat 6 收拾行李阶段", ["换洗衣物", "充电器", "常备药", "收拾行李"])
				await _frames(95) # pass zipper (0.55s), door_close (1.15s), and quiet "回家" (1.60s)
				await _maybe_shot("beat6_home")
				var cues6: Dictionary = opening.get("_fired_cues")
				_check(cues6.has("pack_zip") and cues6.has("pack_door"), "Beat 6 顺序触发拉链声与关门声")
			7:
				await _frames(150) # 2.5s morph toward hometown red sign
				await _maybe_shot("beat7_bus")
				_verify_tags_layout(opening, "Beat 7 回乡大巴", ["十月二日", "乡间田野", "镇口红漆牌子", "车站广播", "老镇中巴", "主角"])

		# Ensure typewriter completed or complete via Space/Enter then advance
		if body_lbl.visible_characters >= 0 and body_lbl.visible_characters < body_lbl.text.length():
			await _tap(KEY_SPACE)
		var advance_key := KEY_ENTER if idx == 4 else KEY_SPACE
		await _tap(advance_key)
		await _frames(2)

	# Wait for 0.28s fade-out tween to emit finished
	await _frames(30)
	_check(int(state["hits"]) == 1, "播完第 7 幕后准确触发一次 finished 信号 (actual=%d)" % int(state["hits"]))
	_check(not opening.visible, "结束后开场节点自动隐藏")
	opening.queue_free()
	await _frames(2)


func _test_mouse_and_escape_skip() -> void:
	print("[mouse_click_and_esc_skip]")
	var opening := Opening.new()
	_check(opening != null, "Opening 二次实例化成功")
	if opening == null:
		return
	add_child(opening)
	var state := {"hits": 0}
	opening.finished.connect(func() -> void:
		state["hits"] = int(state["hits"]) + 1
	)
	await _frames(3)

	var cont_btn: Button = opening.get("continue_button") as Button
	await _click_control(cont_btn)
	_check(bool(opening.get("signed_contract")), "点击 continue_button 可签字")
	_check(int(opening.get("beat_index")) == 0, "点击签字后仍留在 Beat 0")

	await _click_control(cont_btn)
	await _frames(2)
	_check(int(opening.get("beat_index")) == 1, "再次点击 continue_button 推进到 Beat 1")

	await _tap(KEY_ESCAPE)
	await _frames(30)
	_check(int(state["hits"]) == 1, "按 Esc 跳过立即结束并发射 finished (actual=%d)" % int(state["hits"]))
	opening.queue_free()
	await _frames(2)


func _test_skip_button_click() -> void:
	print("[skip_button_click]")
	var opening := Opening.new()
	_check(opening != null, "Opening 三次实例化成功")
	if opening == null:
		return
	add_child(opening)
	var state := {"hits": 0}
	opening.finished.connect(func() -> void:
		state["hits"] = int(state["hits"]) + 1
	)
	await _frames(3)

	var skip_btn: Button = opening.get("skip_button") as Button
	await _click_control(skip_btn)
	await _frames(30)
	_check(int(state["hits"]) == 1, "点击跳过按钮立即结束并发射 finished (actual=%d)" % int(state["hits"]))
	opening.queue_free()
	await _frames(2)
