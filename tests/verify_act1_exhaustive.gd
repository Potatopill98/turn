extends Node

## 第一幕（A01 ~ A06）权威穷举验证脚本：
## 1) 音频与数据一致性（12 份程序化 WAV + 同日锁定字段）
## 2) 真实按键遍历 A01 买盐摔门选A/B -> A02 游乐园观察与旧桥 -> A03/A03A/A03B 全解谜 -> A04 陈守业的梦 -> A05 收束
## 3) A06 全部边界组合：先开铁盒后拼表、密码/调弦失败重试、跳过车站普通信、只看车站未重读仍普通信、
##    先合成后重读自动更新同一信封、材料不全过夜无递信选项、四种二维结局组合全部走通
## 4) 零 res://art/*.png 缓存 + 零 TextureRect/Sprite2D + 窗口实机截图输出

const Act1Data = preload("res://act1/act1_data.gd")
const ACT1_SCENE := "res://act1/act1.tscn"
const ACT1_SFX := [
	"door_slam", "bottle_roll", "paper_rustle", "river_wind",
	"lock_dial", "lock_fail", "lock_open",
	"guitar_ref", "guitar_detuned", "guitar_chord",
	"match_chime", "desk_bang",
]

var act1: Node = null
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify act1 exhaustive (A01 ~ A06) ==")
	_verify_audio_and_data()
	_verify_zero_legacy_refs()
	await _run_full_playthrough_a01_to_a05()
	await _run_a06_matrix_and_edge_cases()
	_verify_no_art_png_cached()
	for _i in 10:
		await get_tree().process_frame
	print("[act1 QA] RESULT ", "PASS" if failed == 0 else "FAIL", "  passed=", passed, "  failed=", failed)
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
	var out := OS.get_environment("ACT1_SHOT_DIR")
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
		var dlg: Array = act1.get("dialogue") as Array
		if dlg.is_empty():
			return
		await tap(KEY_SPACE)
		await frames(2)


func walk_to(target: Vector2, label: String, stop_on_dialogue: bool = false) -> bool:
	# Grid BFS over real can_walk() + real WASD hold inputs (navigates cleanly around tables!)
	var start: Vector2 = act1.get("player") as Vector2
	var path := _bfs_path(start, target)
	if path.is_empty():
		path = [target]
	for wp in path:
		var stuck := 0
		for _step in 65:
			var pos: Vector2 = act1.get("player") as Vector2
			var diff: Vector2 = (wp as Vector2) - pos
			if diff.length() <= 24.0:
				break
			var horiz := absf(diff.x) >= absf(diff.y)
			var key: Key = (KEY_D if diff.x > 0.0 else KEY_A) if horiz else (KEY_S if diff.y > 0.0 else KEY_W)
			var prev := pos
			await hold(key, 6)
			if (act1.get("player") as Vector2).distance_to(prev) < 1.0:
				stuck += 1
				var alt: Key = (KEY_S if diff.y >= 0.0 else KEY_W) if horiz else (KEY_D if diff.x >= 0.0 else KEY_A)
				await hold(alt, 8)
				if stuck > 5:
					break
			if not (act1.get("dialogue") as Array).is_empty():
				if stop_on_dialogue:
					return check(true, "walk_to " + label + " (stopped on dialogue)")
				await clear_dialogue()
	var final_d := (act1.get("player") as Vector2).distance_to(target)
	return check(final_d <= 56.0, "walk_to " + label + " (dist=%.1f)" % final_d)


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
	while head < q.size() and head < 2400:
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
			if bool(act1.call("can_walk", np)):
				prev[nxt] = cur
				q.append(nxt)
	var rev: Array = []
	var c := best_cell
	while c != s_cell:
		rev.append(Vector2(float(c.x) * step, float(c.y) * step))
		c = prev[c]
	rev.reverse()
	var out: Array = []
	for i in rev.size():
		if i % 3 == 0 or i == rev.size() - 1:
			out.append(rev[i])
	out.append(to_pt)
	return out


func _verify_audio_and_data() -> void:
	print("[audio & date constraints]")
	for clip in ACT1_SFX:
		var st := Act1Data.load_sfx(clip)
		check(st != null, "Act1 WAV 加载成功: " + clip + ".wav")
	# 同日一致性校验（A06）
	var dep := Act1Data.DEPARTURE_DATE
	var savings_dep := ""
	for row in Act1Data.SAVINGS_ROWS:
		if bool(row.get("is_departure", false)):
			savings_dep = str(row["date"])
	check(Act1Data.TICKET_STUB["date"] == dep and Act1Data.STATION_RECORD["buy_date"] == dep
		and Act1Data.STATION_RECORD["refund_date"] == dep and savings_dep == dep,
		"A06 同日字段唯一一致: " + dep)
	check(Act1Data.LOCKBOX_CODE == Act1Data.XIAOMAN_BIRTH_MMDD + Act1Data.FATHER_CERT_DD,
		"密码由小满月日4位+证书日2位拼接而成: " + Act1Data.LOCKBOX_CODE)


func _verify_zero_legacy_refs() -> void:
	print("[zero_legacy_art]")
	var scripts := [
		"res://act1/act1_data.gd",
		"res://act1/act1_art.gd",
		"res://act1/act1.gd",
		"res://act1/puzzle_signup_form.gd",
		"res://act1/puzzle_lockbox.gd",
		"res://act1/puzzle_guitar_tuner.gd",
		"res://act1/viewer_docs.gd",
	]
	for p in scripts:
		var f := FileAccess.open(p, FileAccess.READ)
		check(f != null, "可读脚本: " + p)
		if f != null:
			var txt := f.get_as_text()
			f.close()
			check(not txt.contains("res://art"), p + " 无 res://art 旧图引用")


func _spawn_fresh_act1() -> void:
	if act1 != null and is_instance_valid(act1):
		act1.queue_free()
		await frames(4)
	TurnState.reset()
	Act1Data.reset_act1_state()
	var packed := load(ACT1_SCENE) as PackedScene
	act1 = packed.instantiate()
	get_tree().root.add_child(act1)
	await frames(6)


func _run_full_playthrough_a01_to_a05() -> void:
	print("[full_playthrough A01 -> A05]")
	await _spawn_fresh_act1()
	check(act1.find_children("*", "TextureRect", true, false).is_empty()
		and act1.find_children("*", "Sprite2D", true, false).is_empty(),
		"Act1 场景节点树 TextureRect=0 / Sprite2D=0")
	check(int(act1.get("kitchen_beat")) == 0, "A01 开场先演玄关拎菜弯腰系鞋带 (kitchen_beat=0)")
	await frames(16)
	await shot("01a_a01_entry_stoop")
	# 推进 3 句玄关对白切到厨房葱花与鬓角花白镜头
	for _k in 6:
		await tap(KEY_SPACE)
		await frames(2)
		if int(act1.get("kitchen_beat")) == 1:
			break
	await frames(22)
	check(int(act1.get("kitchen_beat")) == 1 and bool(act1.get("kitchen_hair_focus")),
		"A01 自动切至厨房葱花下锅并聚焦母亲鬓角花白头发")
	await shot("01b_a01_kitchen_hair")
	await clear_dialogue()

	# A01: 下楼买盐 -> 夜色老街 -> 声控灯亮 -> 触发摔门与小满掠过
	await walk_to(act1.call("get_interactable_pos", "home_exit"), "A01 下楼出门")
	await tap(KEY_E)
	await frames(30)
	check(int(act1.get("area")) == 1 and bool(act1.get("voice_lamp_lit")), "下楼进入夜色老街并触发声控灯")

	# 沿街走到小卖部前触发摔门事件（触发对白即停步以便核验门铃晃动与老陈蹲地拾谱）
	await walk_to(Vector2(560, 340), "A01 走近老陈小卖部触发摔门", true)
	await frames(6)
	check(bool(act1.get("slam_triggered")) and float(act1.get("bell_swing")) > 0.0,
		"拐弯靠近小卖部自动触发摔门、门铃晃动与《出城记》散落")
	# 推进到第 3 句验证老陈蹲地拾谱
	for _s in 8:
		await tap(KEY_SPACE)
		await frames(2)
		if bool(act1.get("chen_picking")):
			break
	await frames(6)
	check(bool(act1.get("chen_picking")), "A01 门外演出触发老陈蹲地按页码拾谱")
	await shot("02_a01_street_slam")
	await clear_dialogue()

	# 进小卖部前店
	await walk_to(act1.call("get_interactable_pos", "shop_enter"), "A01 小卖部门口")
	await tap(KEY_E)
	await frames(30)
	check(int(act1.get("area")) == 3, "进入小卖部前店")
	await walk_to(act1.call("get_interactable_pos", "chen_counter"), "A01 柜台找老陈")
	await tap(KEY_E)
	await frames(6)
	# 推进过第一句进入蹲下看清琴谱动作演出
	for _c in 4:
		await tap(KEY_SPACE)
		await frames(2)
		if bool(act1.get("player_crouching")):
			break
	await frames(6)
	check(bool(act1.get("player_crouching")) and bool(act1.get("show_score_closeup")),
		"A01 进店分段对白触发主角蹲下看清《出城记》琴谱特写")
	await shot("03a_a01_shop_crouch")
	await clear_dialogue()
	await frames(6)
	check(bool(act1.get("choice_active")) and bool(act1.get("score_picked")), "A01 柜台递谱手抖与内心独白后弹出二选一回应")
	await shot("03b_a01_shop_choice")
	# 选选项 A（扶起汽水瓶）
	await tap(KEY_1)
	await frames(6)
	check(bool(act1.get("bottle_upright")), "A01 选选项 A 后地上滚落的汽水瓶真实竖起")
	await clear_dialogue()
	await frames(30)
	check(bool(act1.get("shop_done")) and int(act1.get("area")) == 1 and TurnState.knows_item("e_scorebook"),
		"A01 收谱汇合，返回老街进入 A02")

	# A02: 旧游乐园停步观察 A -> 镇东旧桥找小满 -> 选 B
	await walk_to(act1.call("get_interactable_pos", "fence_shadow"), "A02 旧游乐园灯下黑影")
	await tap(KEY_E)
	await frames(6)
	check(TurnState.has_flag(Act1Data.FLAG_AMUSEMENT_OBS), "A02 停步观察记录旧游乐园黑影")
	await clear_dialogue()

	await walk_to(act1.call("get_interactable_pos", "to_bridge"), "A02 往镇东旧桥")
	await tap(KEY_E)
	await frames(30)
	check(int(act1.get("area")) == 2, "到达镇东旧桥")
	await walk_to(act1.call("get_interactable_pos", "xiaoman_bridge"), "A02 靠近桥栏小满")
	await tap(KEY_E)
	await frames(6)
	await clear_dialogue()
	await frames(6)
	check(bool(act1.get("choice_active")), "A02 桥上交谱铺垫与对话后弹出回应选项")
	await tap(KEY_2) # 选项 B：刚转正，国庆就回来了
	await frames(6)
	# 推进到桥下河水镜头聚焦
	for _b in 8:
		await tap(KEY_SPACE)
		await frames(3)
		if float(act1.get("river_focus")) > 0.1:
			break
	await frames(24)
	check(float(act1.get("river_focus")) > 0.4, "A02 选 B 追问后触发桥下暗河与双人长影聚焦")
	await shot("04a_a02_bridge_river")
	await clear_dialogue()
	await frames(8)
	var sc_overlay: Control = act1.get("active_overlay") as Control
	check(sc_overlay != null and not bool(sc_overlay.get("score_flattened")), "A02 夜里自动打开《出城记》，初始右上角呈卷起折角态")
	await shot("04b_a02_score_fold")
	await tap(KEY_E) # 亲手压平折角
	await frames(24)
	check(bool(sc_overlay.get("score_flattened")) and TurnState.has_flag(Act1Data.FLAG_SCORE_FLATTENED),
		"按 [E] 亲手压平《出城记》折角并露出手写页码")
	await shot("04c_a02_score_flat")
	await tap(KEY_E) # 收好进入次日 A03
	await frames(10)
	check(str(act1.get("stage")) == "A03_investigate" and int(act1.get("area")) == 4, "次日还谱进入 A03 小卖部内宅客厅")
	await clear_dialogue()
	await shot("05_a03_living_xiaoman")
	# 验证 A03 客厅小满在场且可交互对话
	await walk_to(act1.call("get_interactable_pos", "xiaoman_living"), "A03 客厅小满")
	await tap(KEY_E)
	await frames(4)
	check(not (act1.get("dialogue") as Array).is_empty(), "A03 小满在客厅手持曲谱并可交互交谈")
	await clear_dialogue()

	# A03 测试“先开铁盒 -> 后拼表”顺序（A06 明确要求）
	# 1) 查看合影背面 (0618) 与 证书背面 (14)
	await walk_to(act1.call("get_interactable_pos", "table_photos"), "A03 八仙桌合影")
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_E) # 翻面
	await frames(4)
	check(TurnState.has_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN), "翻看最小合影背面抄录 0618")
	await tap(KEY_ESCAPE)
	await frames(4)

	await walk_to(act1.call("get_interactable_pos", "table_cert"), "A03 桌布证书")
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_E) # 掀布
	await frames(4)
	await tap(KEY_E) # 翻背面
	await frames(4)
	check(TurnState.has_flag(Act1Data.FLAG_CERT_SEEN), "掀桌布并翻看证书背面抄录 14")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 2) 进入陈守业房间：验证旧吉他受训练照硬门控 -> 铁盒输错重试 -> 输对开盒
	await walk_to(act1.call("get_interactable_pos", "to_father_room"), "A03 去陈守业房间")
	await tap(KEY_E)
	await frames(30)
	check(int(act1.get("area")) == 5, "进入陈守业房间")

	# 先点吉他（未看训练照，不能打开调弦）
	await walk_to(act1.call("get_interactable_pos", "guitar"), "A03A 未看训练照先试旧琴")
	await tap(KEY_E)
	await frames(6)
	check(act1.get("active_overlay") == null and not (act1.get("dialogue") as Array).is_empty(),
		"未看训练照前旧琴被正确锁定")
	await clear_dialogue()

	# 打开铁盒 -> 先输错密码验证保留输入与提示 -> 再输 061814 开盒
	await walk_to(act1.call("get_interactable_pos", "lockbox"), "A03A 床头柜铁盒")
	await tap(KEY_E)
	await frames(6)
	var lb: Control = act1.get("active_overlay") as Control
	check(lb != null, "打开铁盒密码面板")
	lb.call("set_code_string", "123456")
	await frames(3)
	var bad_ok: bool = bool(lb.call("submit_code"))
	check(not bad_ok and str(lb.call("current_code")) == "123456" and bool(lb.get("wrong_hint_active")),
		"A06 输错密码后保留当前输入且弹出回看提示")
	await shot("07_puzzle_lockbox")
	lb.call("set_code_string", Act1Data.LOCKBOX_CODE)
	var good_ok: bool = bool(lb.call("submit_code"))
	await frames(22)
	check(good_ok and TurnState.has_flag(Act1Data.FLAG_BOX_OPENED) and TurnState.has_flag(Act1Data.FLAG_MAT_SAVINGS),
		"输对 061814 开盒并一次登记存折（材料②）与车票")
	await shot("07b_puzzle_lockbox_open")
	# 在已开盒里点训练照
	lb.emit_signal("inspect_item_requested", "training")
	await frames(6)
	check(TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN), "查看训练照解锁旧琴交互")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 3) 调第三弦（先验证偏低锁定失败可重试 -> 再调准触发年轻记忆材料④）
	await walk_to(act1.call("get_interactable_pos", "guitar"), "A03A 墙角旧吉他")
	await tap(KEY_E)
	await frames(6)
	var gt: Control = act1.get("active_overlay") as Control
	check(gt != null, "查看训练照后成功打开旧琴调弦台")
	await tap(KEY_E) # 掀防尘布
	await frames(4)
	check(TurnState.has_flag(Act1Data.FLAG_GUITAR_CLOTH_LIFTED) and TurnState.knows_item("e_note"),
		"掀开防尘布看到「弦换了，这副好」纸条")
	await tap(KEY_ENTER) # 偏低 -26 时锁定应失败且不死锁
	await frames(4)
	check(not TurnState.has_flag(Act1Data.FLAG_GUITAR_TUNED), "A06 调偏时无法糊弄过关，可继续重试")
	gt.call("set_cent_for_test", 0.0)
	await frames(10)
	await shot("08_puzzle_guitar")
	await tap(KEY_ENTER)
	await frames(6)
	check(TurnState.has_flag(Act1Data.FLAG_GUITAR_TUNED) and TurnState.has_flag(Act1Data.FLAG_YOUTH_MEMORY),
		"第三弦归零稳住后触发年轻记忆（材料④）")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 4) 回客厅 -> 复试通知材料③ -> 垃圾桶 3 片 + 手记定位书桌 + 书桌夹缝第 4 片 + 拼报名表材料①
	await walk_to(act1.call("get_interactable_pos", "back_living"), "A03 回客厅")
	await tap(KEY_E)
	await frames(30)

	await walk_to(act1.call("get_interactable_pos", "desk_notice"), "A03 桌角复试通知")
	await tap(KEY_E)
	await frames(4)
	await tap(KEY_E) # 抽出
	await tap(KEY_E) # 展平
	await tap(KEY_E) # 翻背面
	await frames(4)
	check(TurnState.has_flag(Act1Data.FLAG_NOTICE_READ) and TurnState.knows_item("e_notice"),
		"抽出展平并翻看背面地址登记材料③（省歌舞团复试通知）")
	await tap(KEY_ESCAPE)
	await frames(4)

	await walk_to(act1.call("get_interactable_pos", "trash_can"), "A03 客厅垃圾桶 3 片")
	await tap(KEY_E)
	await tap(KEY_E)
	await tap(KEY_E)
	await frames(4)
	check(Act1Data.signup_piece_count() == 3, "垃圾桶捡齐 3/4 片报名表")
	# 打开手记验证 0 PNG + 定位书桌按钮
	await tap(KEY_I)
	await frames(6)
	var j_tex := JournalUI.find_children("*", "TextureRect", true, false)
	check(JournalUI.is_open() and j_tex.is_empty(), "第一幕手记打开成功且零旧 PNG TextureRect")
	await tap(KEY_ESCAPE)
	await frames(4)

	await walk_to(act1.call("get_interactable_pos", "desk_crack"), "A03 书桌夹缝第 4 片")
	await tap(KEY_E)
	await frames(6)
	var sp: Control = act1.get("active_overlay") as Control
	check(sp != null and Act1Data.signup_piece_count() == 4, "凑齐 4/4 自动打开报名表拼图")
	await shot("06_puzzle_signup")
	sp.call("force_snap_for_test")
	await frames(56)
	await shot("06b_puzzle_signup_done")
	check(TurnState.has_flag(Act1Data.FLAG_SIGNUP_DONE) and TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS),
		"A06 先开铁盒后拼表：4 份材料齐备后自动合成普通版真相信封")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 5) A06 核验：先合成后去车站查证，只看车站未完成重读仍是普通信 -> 再重读完自动更新同一封信
	var base_letter_text := str(TurnState.get_flag(Act1Data.FLAG_LETTER_TEXT, ""))
	check(not base_letter_text.contains(Act1Data.DEPARTURE_DATE), "未重读时信封不含同日车站对照")

	await walk_to(act1.call("get_interactable_pos", "to_station"), "A03B 去车站售票处")
	await tap(KEY_E)
	await frames(30)
	check(int(act1.get("area")) == 6, "进入老镇车站售票处")
	await walk_to(act1.call("get_interactable_pos", "station_window"), "A03B 售票窗口查离镇记录")
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_E) # 查记录
	await frames(4)
	await shot("09a_station_quote")
	check(TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN) and Act1Data.can_reread()
		and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE),
		"A06 只查车站记录未重读时：可重读开启，但 reread_done 仍为 false")
	await tap(KEY_ESCAPE)
	await frames(4)
	# 验证打开存折中途关闭不误判已重读
	act1.call("_open_doc", "passbook", true)
	await frames(4)
	await tap(KEY_E) # 只点 1/3 高亮
	await tap(KEY_ESCAPE) # 中途关闭
	await frames(4)
	check(not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE)
		and not str(TurnState.get_flag(Act1Data.FLAG_LETTER_TEXT, "")).contains(Act1Data.DEPARTURE_DATE),
		"A06 重读中途关闭不会错误登记，信封仍保持普通版")

	# 重新打开并演完 3/3 对照 -> 自动更新同一封信
	act1.call("_open_doc", "passbook", true)
	await frames(4)
	await tap(KEY_E)
	await tap(KEY_E)
	await tap(KEY_E)
	await frames(6)
	await shot("09b_reread_compare")
	var upgraded_letter := str(TurnState.get_flag(Act1Data.FLAG_LETTER_TEXT, ""))
	check(TurnState.has_flag(Act1Data.FLAG_REREAD_DONE)
		and upgraded_letter.contains(Act1Data.DEPARTURE_DATE)
		and not upgraded_letter.contains("当天晚上"),
		"A06 先合成信封再完成重读：自动更新同一封信且严守同日口径不臆造日内先后")
	await tap(KEY_ESCAPE)
	await frames(4)

	# 6) 回客厅 -> 过夜进入 A04 陈守业的梦 -> 梦醒 A05 递出升级版信封
	await walk_to(act1.call("get_interactable_pos", "station_back"), "A03B 回小卖部内宅")
	await tap(KEY_E)
	await frames(30)
	await walk_to(act1.call("get_interactable_pos", "go_home_rest"), "A03 回老宅休息过夜")
	await tap(KEY_E)
	await frames(6)
	await tap(KEY_2) # 确认回房过夜
	await frames(10)
	check(str(act1.get("stage")) == "A04_dream" and int(act1.get("area")) == 7, "进入 A04 陈守业的梦（第一人称）")
	await clear_dialogue()
	await shot("10a_dream_classroom")

	# 走过 3 幕梦境（含墙根菜叶母亲手指闪回画中画 + 白日签字/入夜撕表分屏）
	await walk_to(act1.call("get_interactable_pos", "jacket"), "A04 梦境1 同学")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await walk_to(act1.call("get_interactable_pos", "dream_next"), "A04 梦境1 -> 2")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await walk_to(act1.call("get_interactable_pos", "cabbage"), "A04 梦境2 墙根黑菜叶")
	await tap(KEY_E)
	await frames(6)
	check(str(act1.get("dream_flashback")) == "cabbage", "A04 梦境2 查看墙根菜叶触发母亲择菜闪回画中画")
	await shot("10b_dream_cabbage_pip")
	await clear_dialogue()
	await walk_to(act1.call("get_interactable_pos", "mailbox"), "A04 梦境2 邮筒")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await walk_to(act1.call("get_interactable_pos", "dream_next"), "A04 梦境2 -> 3")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await shot("10c_dream_day_night_split")
	await walk_to(act1.call("get_interactable_pos", "tear_table"), "A04 梦境3 签字撕表")
	await tap(KEY_E)
	await frames(4)
	await clear_dialogue()
	await walk_to(act1.call("get_interactable_pos", "dream_wake"), "A04 梦醒次日清早")
	await tap(KEY_E)
	await frames(8)
	check(str(act1.get("stage")) == "A05_ending" and int(act1.get("area")) == 3, "梦醒进入 A05 清早小卖部外")
	await clear_dialogue()

	# 递出已重读信封 (reread_give)
	await walk_to(act1.call("get_interactable_pos", "xiaoman_morning"), "A05 走向陈小满")
	await tap(KEY_E)
	await frames(6)
	var btns: Array = act1.get("choice_buttons") as Array
	check(btns.size() == 2, "有信封时 A05 提供 2 个选项（递出 / 收起）")
	await tap(KEY_1) # 把信递给小满 -> 先展示一次信封再进收束
	await frames(6)
	check(act1.get("active_overlay") != null, "递出信封先展示背包当前信封内容一次")
	await tap(KEY_ESCAPE)
	await frames(40)
	check(float(act1.get("curtain_open")) > 0.7 and bool(act1.get("xiaoman_holding_letter")),
		"A05 递信演出触发门帘撩开动画与小满持信状态")
	await shot("11_a05_morning_curtain")
	await clear_dialogue()
	await frames(8)
	check(str(act1.get("stage")) == "A05_done" and str(TurnState.get_flag(Act1Data.FLAG_ENDING_ID, "")) == "reread_give",
		"组合4（已重读×递出）完整抵达第一幕完与 B01 衔接")
	await shot("12_a05_ending")


func _run_a06_matrix_and_edge_cases() -> void:
	print("[A06 全部剩余边界组合矩阵验证]")
	# Case A: 跳过车站（材料全齐，未查车站未重读）-> 走 unreread_keep 与 unreread_give
	for give_flag in [false, true]:
		await _spawn_fresh_act1()
		TurnState.set_flag(Act1Data.FLAG_SIGNUP_DONE, true)
		TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
		TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
		TurnState.set_flag(Act1Data.FLAG_NOTICE_READ, true)
		TurnState.set_flag(Act1Data.FLAG_GUITAR_TUNED, true)
		TurnState.set_flag(Act1Data.FLAG_YOUTH_MEMORY, true)
		Act1Data.sync_letter_state()
		Act1Data.save_overnight_snapshot()
		check(TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS) and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE),
			"A06 跳过车站可合成普通信 (give=%s)" % str(give_flag))
		act1.call("jump_to_stage_for_test", "A05_ending")
		await walk_to(act1.call("get_interactable_pos", "xiaoman_morning"), "A05 组合 unreread")
		await tap(KEY_E)
		await frames(4)
		await tap(KEY_1 if give_flag else KEY_2)
		await frames(6)
		if give_flag and act1.get("active_overlay") != null:
			await tap(KEY_ESCAPE)
			await frames(6)
		await clear_dialogue()
		await frames(6)
		var expect_id := "unreread_give" if give_flag else "unreread_keep"
		check(str(act1.get("stage")) == "A05_done" and str(TurnState.get_flag(Act1Data.FLAG_ENDING_ID, "")) == expect_id,
			"A06 结局分支通过并达 B01: " + expect_id)

	# Case B: 已重读 × 收起 (reread_keep)
	await _spawn_fresh_act1()
	TurnState.set_flag(Act1Data.FLAG_SIGNUP_DONE, true)
	TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
	TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
	TurnState.set_flag(Act1Data.FLAG_NOTICE_READ, true)
	TurnState.set_flag(Act1Data.FLAG_GUITAR_TUNED, true)
	TurnState.set_flag(Act1Data.FLAG_YOUTH_MEMORY, true)
	TurnState.set_flag(Act1Data.FLAG_DEPARTURE_SEEN, true)
	TurnState.set_flag(Act1Data.FLAG_REREAD_DONE, true)
	Act1Data.sync_letter_state()
	Act1Data.save_overnight_snapshot()
	act1.call("jump_to_stage_for_test", "A05_ending")
	await walk_to(act1.call("get_interactable_pos", "xiaoman_morning"), "A05 reread_keep")
	await tap(KEY_E)
	await frames(4)
	await tap(KEY_2) # 把信收起来
	await frames(6)
	await clear_dialogue()
	await frames(6)
	check(str(act1.get("stage")) == "A05_done" and str(TurnState.get_flag(Act1Data.FLAG_ENDING_ID, "")) == "reread_keep",
		"A06 结局分支通过并达 B01: reread_keep")

	# Case C: 重读后提前离场且材料不全（只有存折+车站重读，缺报名表/通知/调弦）-> 终幕无递信选项
	await _spawn_fresh_act1()
	TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
	TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
	TurnState.set_flag(Act1Data.FLAG_DEPARTURE_SEEN, true)
	TurnState.set_flag(Act1Data.FLAG_REREAD_DONE, true)
	Act1Data.sync_letter_state()
	check(not TurnState.has_flag(Act1Data.FLAG_LETTER_EXISTS), "A06 材料不全（1/4）即使重读也不合成信封")
	Act1Data.save_overnight_snapshot()
	act1.call("jump_to_stage_for_test", "A05_ending")
	await walk_to(act1.call("get_interactable_pos", "xiaoman_morning"), "A05 no_letter_reread")
	await tap(KEY_E)
	await frames(6)
	var no_letter_btns: Array = act1.get("choice_buttons") as Array
	check(no_letter_btns.size() == 1 and str((no_letter_btns[0] as Button).text).contains("和小满说句话"),
		"A06 重读后提前离场材料不全时：终幕仅显示「和小满说句话」，无递信选项")
	await tap(KEY_1)
	await frames(6)
	await clear_dialogue()
	await frames(6)
	check(str(act1.get("stage")) == "A05_done" and str(TurnState.get_flag(Act1Data.FLAG_ENDING_ID, "")) == "no_letter_reread",
		"A06 无信封已重读兜底分支正常收敛达 B01: no_letter_reread")

	# Case D: A02 不停步细看游乐园黑影，直接走过路灯 -> 实时余光触发 shadow_glimpsed 与 FLAG_GLIMPSED_SHADOW
	await _spawn_fresh_act1()
	act1.set("stage", "A02_street")
	act1.set("shop_done", true)
	act1.set("amusement_checked", false)
	act1.set("shadow_glimpsed", false)
	act1.set("dialogue", [])
	act1.call("set_area", 1, Vector2(1060.0, 388.0))
	await frames(4)
	await walk_to(Vector2(1320.0, 388.0), "A02 直接经过旧游乐园路灯")
	await frames(4)
	check(bool(act1.get("shadow_glimpsed")) and TurnState.has_flag(Act1Data.FLAG_GLIMPSED_SHADOW)
		and not TurnState.has_flag(Act1Data.FLAG_AMUSEMENT_OBS),
		"A02 不驻足直接走过路灯时：实时余光瞥见黑影并打上二幕伏笔标记")

	if is_instance_valid(act1):
		act1.queue_free()
		act1 = null
		await frames(6)


func _verify_no_art_png_cached() -> void:
	var cached: PackedStringArray = []
	_scan_art_dir("res://art", cached)
	check(cached.is_empty(), "第一幕全流程 ResourceLoader 缓存零旧 res://art/*.png (cached=" + ", ".join(cached) + ")")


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
