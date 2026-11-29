extends Control

## 100% 程序化归乡标题界面：
## 支持「继续上次」（真实读取序章/第一幕断点并显示进度摘要）、「新游戏」（序章起直通第一幕）、
## 「直接进入第一幕」（章节快捷入口）与「退出」。存档损坏时明确给出中文提示。

const SKIN = preload("res://ui/theme.gd")

var _continue_btn: Button = null
var _status_label: Label = null
var _elapsed: float = 0.0
var _font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(960, 600)
	_font = SKIN.font()
	_build()
	_refresh()


func _build() -> void:
	var title_lbl := SKIN.make_label("归  乡", 46, SKIN.PAPER, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	title_lbl.position = Vector2(250, 96)
	add_child(title_lbl)

	var en_lbl := SKIN.make_label("T U R N   ·   老 镇 记 事", 13, SKIN.GOLD_DIM, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	en_lbl.position = Vector2(250, 158)
	add_child(en_lbl)

	var sub_lbl := SKIN.make_label("有些路，走回来才算走完。", 16, SKIN.GOLD, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	sub_lbl.position = Vector2(250, 186)
	add_child(sub_lbl)

	_continue_btn = SKIN.make_button("继续上次", 15, 240.0, 38.0)
	_continue_btn.position = Vector2(360, 246)
	_continue_btn.pressed.connect(_on_continue)
	add_child(_continue_btn)

	var new_btn := SKIN.make_button("新游戏", 15, 240.0, 38.0)
	new_btn.position = Vector2(360, 294)
	new_btn.pressed.connect(_on_new_game)
	add_child(new_btn)

	var act1_btn := SKIN.make_button("直接进入第一幕", 14, 240.0, 36.0)
	act1_btn.position = Vector2(360, 342)
	act1_btn.pressed.connect(_on_start_act1)
	add_child(act1_btn)

	var act2_btn := SKIN.make_button("直接进入第二幕", 14, 240.0, 36.0)
	act2_btn.position = Vector2(360, 388)
	act2_btn.pressed.connect(_on_start_act2)
	add_child(act2_btn)

	var quit_btn := SKIN.make_button("退出", 14, 240.0, 36.0)
	quit_btn.position = Vector2(360, 434)
	quit_btn.pressed.connect(_on_quit)
	add_child(quit_btn)

	_status_label = SKIN.make_label("", 13, SKIN.PAPER_DIM, 560.0, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.position = Vector2(200, 496)
	add_child(_status_label)

	var ver_lbl := SKIN.make_label("当前可玩内容：序章（归乡） → 第一幕（陈家父女与《出城记》） → 第二幕（白昼与提灯人）", 12, Color(SKIN.PAPER_DIM, 0.72), 720.0, HORIZONTAL_ALIGNMENT_CENTER)
	ver_lbl.position = Vector2(120, 558)
	add_child(ver_lbl)


func _refresh() -> void:
	var info: Dictionary = TurnState.peek_save()
	var exists := bool(info.get("exists", false))
	var valid := bool(info.get("valid", false))
	_continue_btn.disabled = not valid
	if valid:
		var summary := str(info.get("summary", ""))
		_status_label.text = "上次进度：" + (summary if not summary.is_empty() else "已保存")
		_status_label.add_theme_color_override("font_color", SKIN.GOLD)
		_continue_btn.grab_focus()
	elif exists:
		_status_label.text = "存档损坏：可以点击「新游戏」重新开始。"
		_status_label.add_theme_color_override("font_color", SKIN.RED)
	else:
		_status_label.text = "尚无本地进度 · 点击「新游戏」从序章开始"
		_status_label.add_theme_color_override("font_color", SKIN.PAPER_DIM)


func _on_continue() -> void:
	var target := TurnState.load_saved_progress()
	if target.is_empty():
		_refresh()
		return
	get_tree().change_scene_to_file(target)


func _on_new_game() -> void:
	TurnState.reset()
	get_tree().change_scene_to_file("res://prologue.tscn")


func _on_start_act1() -> void:
	TurnState.reset()
	TurnState.set_flag("procedural_mode", true)
	get_tree().change_scene_to_file("res://act1/act1.tscn")


func _on_start_act2() -> void:
	TurnState.reset()
	TurnState.set_flag("procedural_mode", true)
	get_tree().change_scene_to_file("res://act2/act2.tscn")


func _on_quit() -> void:
	get_tree().quit()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	# 傍晚镇口氛围底色（纯程序化绘制，零外部 PNG）
	draw_rect(Rect2(0, 0, 960, 600), Color("#11171c"))
	draw_rect(Rect2(0, 0, 960, 260), Color("#18232b"))
	draw_rect(Rect2(0, 260, 960, 170), Color("#212b30"))
	draw_rect(Rect2(0, 430, 960, 170), Color("#171c1f"))

	# 远山与老镇灰瓦剪影
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 340), Vector2(180, 276), Vector2(410, 312),
		Vector2(690, 262), Vector2(960, 320), Vector2(960, 430), Vector2(0, 430),
	]), Color("#1d282e"))
	for i in 11:
		var rx := 24.0 + float(i) * 88.0
		var rh := 26.0 + float((i * 23) % 34)
		draw_rect(Rect2(rx, 430.0 - rh, 62.0, rh), Color("#12191d"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(rx - 5.0, 430.0 - rh), Vector2(rx + 31.0, 412.0 - rh), Vector2(rx + 67.0, 430.0 - rh)
		]), Color("#0d1316"))
		if i % 3 == 1:
			draw_rect(Rect2(rx + 22.0, 430.0 - rh + 12.0, 12.0, 14.0), Color("#ebc389", 0.35))

	# 左侧老镇路灯与暖光晕
	var lamp_pos := Vector2(142.0, 294.0)
	draw_rect(Rect2(138.0, 294.0, 8.0, 176.0), Color("#2d363b"))
	var glow := 0.85 + 0.15 * sin(_elapsed * 1.9)
	draw_circle(lamp_pos, 96.0, Color(0.95, 0.78, 0.45, 0.09 * glow))
	draw_circle(lamp_pos, 42.0, Color(0.96, 0.82, 0.52, 0.16 * glow))
	draw_circle(lamp_pos, 8.0, Color("#f5d793"))

	# 右上角缓缓走动的旧表轮廓
	var watch := Vector2(822.0, 126.0)
	draw_circle(watch, 44.0, Color("#263034", 0.8))
	draw_circle(watch, 44.0, Color(SKIN.GOLD_DIM, 0.55), false, 2.0)
	draw_circle(watch, 36.0, Color(SKIN.GOLD_DIM, 0.30), false, 1.0)
	for m in 12:
		var d := Vector2.from_angle(TAU * float(m) / 12.0 - PI * 0.5)
		draw_line(watch + d * 29.0, watch + d * 34.0, Color(SKIN.GOLD, 0.55), 1.4, true)
	draw_line(watch, watch + Vector2.from_angle(5.5 * TAU / 12.0 - PI * 0.5) * 18.0, SKIN.GOLD, 2.2, true)
	draw_line(watch, watch + Vector2.from_angle(30.0 * TAU / 60.0 - PI * 0.5) * 26.0, SKIN.PAPER, 1.6, true)
	var sec_ang := fmod(_elapsed * 0.75, 60.0) * TAU / 60.0 - PI * 0.5
	draw_line(watch, watch + Vector2.from_angle(sec_ang) * 30.0, Color(SKIN.RED, 0.85), 1.2, true)
	draw_circle(watch, 2.6, SKIN.GOLD)

	# 漂浮微尘
	for p in 14:
		var px := fposmod(float(p) * 73.0 + _elapsed * (8.0 + float(p % 4) * 3.0), 960.0)
		var py := 120.0 + float((p * 59) % 360) + sin(_elapsed * 1.1 + float(p)) * 10.0
		draw_circle(Vector2(px, py), 1.8, Color(SKIN.GOLD, 0.22 + 0.14 * sin(_elapsed + float(p))))

	# 中央主菜单暗框
	draw_rect(Rect2(328, 232, 304, 254), Color(0.06, 0.08, 0.10, 0.72))
	draw_rect(Rect2(328, 232, 304, 254), Color(SKIN.GOLD_DIM, 0.42), false, 1.2)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.physical_keycode == KEY_ESCAPE:
			get_tree().quit()
