extends Node

## 验证标题界面程序化绘制、真实断点存档/继续上次（序章与第一幕）、存档损坏提示、
## 手记按幕筛选与第一幕从手记直接打开物证/重读，以及全程零旧 PNG 引用。

const TITLE_SCENE := "res://title/title.tscn"
const PROLOGUE_SCENE := "res://prologue.tscn"
const ACT1_SCENE := "res://act1/act1.tscn"
const Act1Data = preload("res://act1/act1_data.gd")

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== verify title, save/continue, and cleaned journal ==")
	await _test_title_empty_and_corrupt()
	await _test_prologue_save_and_continue()
	await _test_act1_save_continue_and_journal_inspect()
	print("[title & save QA] RESULT ", "PASS" if failed == 0 else "FAIL", "  passed=", passed, "  failed=", failed)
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
	var out := OS.get_environment("POLISH_SHOT_DIR")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out.path_join(tag + ".png"))


func find_btn(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node as Button
	for ch in node.get_children():
		var b := find_btn(ch, text)
		if b != null:
			return b
	return null


func _load_title() -> Control:
	var prev := get_tree().current_scene
	if prev != null and prev != self:
		prev.queue_free()
		await frames(3)
	var t := (load(TITLE_SCENE) as PackedScene).instantiate() as Control
	get_tree().root.add_child(t)
	get_tree().current_scene = t
	await frames(6)
	return t


func _test_title_empty_and_corrupt() -> void:
	print("[title empty & corrupt save]")
	TurnState.clear_save()
	var title := await _load_title()
	check(title.find_children("*", "TextureRect", true, false).is_empty(), "标题场景零旧 PNG TextureRect")
	var btn_cont := find_btn(title, "继续上次")
	var btn_new := find_btn(title, "新游戏")
	var btn_act1 := find_btn(title, "直接进入第一幕")
	var btn_quit := find_btn(title, "退出")
	check(btn_cont != null and btn_new != null and btn_act1 == null and btn_quit != null and title.find_children("*", "Button", true, false).size() == 3,
		"标题只显示继续上次、新游戏与退出")
	check(btn_cont.disabled, "无存档时「继续上次」为禁用状态")
	await shot("00_title_clean")

	# 写入损坏存档验证中文提示与按钮禁用
	var f := FileAccess.open(TurnState.SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("{not valid ini or json")
		f.close()
	title = await _load_title()
	btn_cont = find_btn(title, "继续上次")
	var status_lbl: Label = title.get("_status_label") as Label
	check(btn_cont != null and btn_cont.disabled and status_lbl != null and status_lbl.text.contains("损坏"),
		"存档损坏时禁用继续并明确给出中文提示")
	TurnState.clear_save()


func _test_prologue_save_and_continue() -> void:
	print("[prologue save & continue]")
	TurnState.reset()
	TurnState.start_act("prologue")
	TurnState.set_flag("procedural_mode", true)
	TurnState.unlock_item("e_watch")
	TurnState.unlock_person("p_mama")
	var saved_ok := TurnState.save_progress(PROLOGUE_SCENE, "序章 · 老宅 · 客厅（午后老街）", {
		"area": 3,
		"phase": 1,
		"px": 410.0,
		"py": 420.0,
		"watch_taken": true,
		"reached_home": true,
		"entered_bedroom": true,
	})
	check(saved_ok, "序章进度写入 user://turn_save.cfg 成功")

	var title := await _load_title()
	var btn_cont := find_btn(title, "继续上次")
	var status_lbl: Label = title.get("_status_label") as Label
	check(btn_cont != null and btn_cont.disabled and status_lbl.text.contains("独立章节"),
		"旧章节存档有专门提示，不能从标题续玩")
	await shot("00_title_with_save")

	title.call("_on_continue")
	check(get_tree().current_scene == title and TurnState.pending_restore.is_empty(), "旧章节即使直接调用继续也不能跳图")
	var target := TurnState.load_saved_progress()
	check(target == PROLOGUE_SCENE, "load_saved_progress 返回 res://prologue.tscn")
	title.queue_free()
	await frames(3)
	var pro := (load(PROLOGUE_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(pro)
	get_tree().current_scene = pro
	await frames(8)
	check(bool(pro.get("story_done")) and int(pro.get("area")) == 3 and int(pro.get("phase")) == 1
		and TurnState.knows_item("e_watch"),
		"序章读档直接跳过开场并准确落回客厅 Area 3 / Phase 1 / 持有旧表")
	pro.queue_free()
	await frames(4)


func _test_act1_save_continue_and_journal_inspect() -> void:
	print("[act1 save, continue, map switch & journal direct inspect]")
	TurnState.reset()
	Act1Data.reset_act1_state()
	TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
	TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
	TurnState.set_flag(Act1Data.FLAG_TICKET_SEEN, true)
	TurnState.set_flag(Act1Data.FLAG_STATION_UNLOCKED, true)
	TurnState.set_flag(Act1Data.FLAG_DEPARTURE_SEEN, true)
	TurnState.unlock_item("e_savings")
	TurnState.unlock_item("e_ticket")
	var saved_ok := TurnState.save_progress(ACT1_SCENE, "第一幕 · 小卖部内宅客厅（材料 1/4）", {
		"stage": "A03_investigate",
		"area": 4,
		"px": 250.0,
		"py": 390.0,
		"shop_done": true,
		"slam_triggered": true,
		"voice_lamp_lit": true,
	})
	check(saved_ok, "第一幕 A03 调查进度保存成功")

	var target := TurnState.load_saved_progress()
	check(target == ACT1_SCENE, "load_saved_progress 返回 res://act1/act1.tscn")
	var a1 := (load(ACT1_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(a1)
	get_tree().current_scene = a1
	await frames(8)
	check(str(a1.get("stage")) == "A03_investigate" and int(a1.get("area")) == 4
		and TurnState.has_flag(Act1Data.FLAG_BOX_OPENED),
		"第一幕读档直接恢复至 A03 内宅客厅且保留开盒/存折状态")
	var prog_lbl: Label = a1.get("_progress_label") as Label
	check(prog_lbl != null and prog_lbl.text.contains("①表") and prog_lbl.text.contains("②折✓"),
		"第一幕顶栏显示四材料实时状态条: " + (prog_lbl.text if prog_lbl else ""))
	await shot("05b_a03_polished")

	# 测试快速地点切换 M
	a1.call("_open_quick_map")
	await frames(6)
	check(bool(a1.get("choice_active")), "A03 地点切换弹窗打开成功")
	var map_btns: Array = a1.get("choice_buttons") as Array
	check(map_btns.size() >= 3, "地点切换包含客厅、父亲房间与已解锁的车站售票处")
	a1.call("_close_choices")
	await frames(4)

	# 测试手记打开、零 PNG、按幕筛选以及点击「重读对照」直达存折重读
	JournalUI.open()
	await frames(6)
	check(JournalUI.is_open() and JournalUI.find_children("*", "TextureRect", true, false).is_empty(),
		"新精简手记打开成功且零旧 PNG TextureRect")
	JournalUI._select_item("e_savings")
	await frames(4)
	await shot("00_journal_act1")
	var reread_btn := find_btn(JournalUI, "重读对照")
	check(reread_btn != null, "手记选中可重读存折时出现「重读对照」直达按钮")
	if reread_btn != null:
		reread_btn.emit_signal("pressed")
		await frames(6)
		check(not JournalUI.is_open() and a1.get("active_overlay") != null,
			"点击手记「重读对照」自动关闭手记并直达存折三栏对照界面")
	a1.queue_free()
	await frames(4)
	TurnState.clear_save()
