extends Control

## 100% 程序化归乡标题界面：
## 支持「继续上次」（真实读取序章/第一幕断点并显示进度摘要）、「新游戏」（序章起直通第一幕）、
## 「直接进入第一幕」（章节快捷入口）与「退出」。存档损坏时明确给出中文提示。

const SKIN = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

var _continue_btn: Button = null
var _status_label: Label = null
var _menu_buttons: Array[Button] = []
var _elapsed: float = 0.0
var _font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(960, 600)
	_font = SKIN.font()
	_build()
	_refresh()


func _build() -> void:
	_menu_buttons.clear()

	var title_lbl: Label = SKIN.make_label("归  乡", 46, SKIN.PAPER, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	title_lbl.position = Vector2(250, 96)
	add_child(title_lbl)

	var en_lbl: Label = SKIN.make_label("T U R N   ·   老 镇 记 事", 13, SKIN.GOLD_DIM, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	en_lbl.position = Vector2(250, 158)
	add_child(en_lbl)

	var sub_lbl: Label = SKIN.make_label("有些路，走回来才算走完。", 16, SKIN.GOLD, 460.0, HORIZONTAL_ALIGNMENT_CENTER)
	sub_lbl.position = Vector2(250, 186)
	add_child(sub_lbl)

	_continue_btn = SKIN.make_button("继续上次", 15, 240.0, 36.0)
	_continue_btn.position = Vector2(360, 224)
	_continue_btn.pressed.connect(_on_continue)
	add_child(_continue_btn)
	_menu_buttons.append(_continue_btn)

	var new_btn: Button = SKIN.make_button("新游戏", 15, 240.0, 38.0)
	new_btn.position = Vector2(360, 266)
	new_btn.pressed.connect(_on_new_game)
	add_child(new_btn)
	_menu_buttons.append(new_btn)

	var sub_cap: Label = SKIN.make_label("—— 单幕快捷回放 ——", 11, Color(SKIN.GOLD_DIM, 0.82), 240.0, HORIZONTAL_ALIGNMENT_CENTER)
	sub_cap.position = Vector2(360, 308)
	add_child(sub_cap)

	var pro_btn: Button = SKIN.make_button("序章回放", 12, 120.0, 32.0)
	pro_btn.position = Vector2(356, 328)
	pro_btn.pressed.connect(_on_start_prologue)
	add_child(pro_btn)
	_menu_buttons.append(pro_btn)

	var act1_btn: Button = SKIN.make_button("直接进入第一幕", 12, 120.0, 32.0)
	act1_btn.position = Vector2(484, 328)
	act1_btn.pressed.connect(_on_start_act1)
	add_child(act1_btn)
	_menu_buttons.append(act1_btn)

	var act2_btn: Button = SKIN.make_button("直接进入第二幕", 12, 120.0, 32.0)
	act2_btn.position = Vector2(356, 366)
	act2_btn.pressed.connect(_on_start_act2)
	add_child(act2_btn)
	_menu_buttons.append(act2_btn)

	var act3_btn: Button = SKIN.make_button("直接进入第三幕", 12, 120.0, 32.0)
	act3_btn.position = Vector2(484, 366)
	act3_btn.pressed.connect(_on_start_act3)
	add_child(act3_btn)
	_menu_buttons.append(act3_btn)

	var quit_btn: Button = SKIN.make_button("退出", 14, 240.0, 34.0)
	quit_btn.position = Vector2(360, 412)
	quit_btn.pressed.connect(_on_quit)
	add_child(quit_btn)
	_menu_buttons.append(quit_btn)

	_status_label = SKIN.make_label("", 13, SKIN.PAPER_DIM, 560.0, HORIZONTAL_ALIGNMENT_CENTER)
	_status_label.position = Vector2(200, 488)
	add_child(_status_label)

	var ver_lbl: Label = SKIN.make_label("主模式：国庆七日自由探索老镇（含五款日常小游戏、三幕主线与三场人物梦境）", 12, Color(SKIN.PAPER_DIM, 0.72), 760.0, HORIZONTAL_ALIGNMENT_CENTER)
	ver_lbl.position = Vector2(100, 558)
	add_child(ver_lbl)


func _refresh() -> void:
	var info: Dictionary = TurnState.peek_save()
	var exists: bool = bool(info.get("exists", false))
	var valid: bool = bool(info.get("valid", false))
	_continue_btn.disabled = not valid
	if valid:
		var summary: String = str(info.get("summary", ""))
		_status_label.text = "上次进度：" + (summary if not summary.is_empty() else "已保存")
		_status_label.add_theme_color_override("font_color", SKIN.GOLD)
		_continue_btn.grab_focus()
	elif exists:
		_status_label.text = "存档损坏：可以点击「新游戏」重新开始。"
		_status_label.add_theme_color_override("font_color", SKIN.RED)
	else:
		_status_label.text = "尚无本地进度 · 点击「新游戏」开启国庆七日老镇自由探索"
		_status_label.add_theme_color_override("font_color", SKIN.PAPER_DIM)


func _on_continue() -> void:
	var target: String = TurnState.load_saved_progress()
	if target.is_empty():
		_refresh()
		return
	get_tree().change_scene_to_file(target)


func _on_new_game() -> void:
	TurnState.reset()
	TurnState.set_flag("procedural_mode", true)
	get_tree().change_scene_to_file("res://town/hometown_life.tscn")


func _on_start_prologue() -> void:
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


func _on_start_act3() -> void:
	TurnState.reset()
	TurnState.set_flag("procedural_mode", true)
	get_tree().change_scene_to_file("res://act3/act3.tscn")


func _on_quit() -> void:
	get_tree().quit()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	_draw_sky_and_title_aura()
	_draw_townscape_and_mist()
	_draw_powerlines_and_sparrows()
	_draw_streetlamp_and_dust()
	_draw_pocket_watch()
	_draw_menu_plaque()


func _draw_sky_and_title_aura() -> void:
	# 分层暮色天光渐变带（纯程序化几何绘制）
	var top_col: Color = Color("#0e151b")
	var mid_col: Color = Color("#1b2933")
	var dusk_col: Color = Color("#2d3438")
	var band_count: int = 18
	var sky_h: float = 430.0
	var band_h: float = sky_h / float(band_count)
	for b in band_count:
		var t: float = float(b) / float(band_count - 1)
		var c: Color = top_col.lerp(mid_col, clampf(t * 1.45, 0.0, 1.0))
		if t > 0.55:
			c = c.lerp(dusk_col, (t - 0.55) / 0.45)
		draw_rect(Rect2(0.0, float(b) * band_h, 960.0, band_h + 1.0), c)

	# 地平线余晖暖带与前景老镇路面
	draw_rect(Rect2(0.0, 318.0, 960.0, 56.0), Color(0.92, 0.72, 0.44, 0.045))
	draw_rect(Rect2(0.0, 430.0, 960.0, 170.0), Color("#14191c"))
	draw_rect(Rect2(0.0, 430.0, 960.0, 5.0), Color("#1e262a"))
	draw_line(Vector2(0.0, 431.0), Vector2(960.0, 431.0), Color(SKIN.GOLD_DIM, 0.16), 1.0)

	# 暮空稀疏微星
	for s in 12:
		var sx: float = 48.0 + float((s * 83) % 720)
		var sy: float = 22.0 + float((s * 37) % 118)
		var twk: float = 0.16 + 0.14 * sin(_elapsed * (1.3 + float(s % 3) * 0.4) + float(s) * 1.7)
		draw_circle(Vector2(sx, sy), 1.1, Color(SKIN.PAPER, twk))

	# 「归  乡」背后的柔和琥珀/月白径向光晕
	var aura_center := Vector2(480.0, 128.0)
	var breath: float = 0.90 + 0.10 * sin(_elapsed * 1.35)
	draw_set_transform(aura_center, 0.0, Vector2(1.55, 0.78))
	draw_circle(Vector2.ZERO, 146.0, Color(0.86, 0.74, 0.54, 0.032 * breath))
	draw_circle(Vector2.ZERO, 108.0, Color(0.92, 0.78, 0.52, 0.048 * breath))
	draw_circle(Vector2.ZERO, 72.0, Color(0.95, 0.86, 0.68, 0.065 * breath))
	draw_circle(Vector2.ZERO, 40.0, Color(0.96, 0.92, 0.84, 0.055 * breath))
	draw_set_transform(Vector2.ZERO)

	# 标题与副题之间的纤细金线书签点缀
	draw_line(Vector2(376.0, 180.0), Vector2(468.0, 180.0), Color(SKIN.GOLD_DIM, 0.32), 1.0)
	draw_line(Vector2(492.0, 180.0), Vector2(584.0, 180.0), Color(SKIN.GOLD_DIM, 0.32), 1.0)
	UiChrome.draw_diamond(self, Vector2(480.0, 180.0), 2.8, Color(SKIN.GOLD, 0.62))


func _draw_mist_ribbon(base_y: float, thickness: float, drift_speed: float, phase: float, col: Color) -> void:
	var segs: int = 28
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var drift: float = sin(_elapsed * drift_speed + phase) * 34.0 + _elapsed * (6.0 * drift_speed)
	for i in range(segs + 1):
		var u: float = float(i) / float(segs)
		var x: float = u * 960.0
		var wave_a: float = sin(u * TAU * 1.6 + drift * 0.025 + phase) * 7.5
		var wave_b: float = cos(u * TAU * 2.7 - _elapsed * 0.55 + phase) * 4.0
		var swell: float = thickness * (0.68 + 0.32 * sin(u * PI * 2.2 + _elapsed * 0.4 + phase))
		top_pts.append(Vector2(x, base_y + wave_a + wave_b - swell * 0.5))
		bot_pts.append(Vector2(x, base_y + wave_a * 0.7 - wave_b * 0.5 + swell * 0.5))
	var poly := PackedVector2Array()
	for p in top_pts:
		poly.append(p)
	for j in range(bot_pts.size() - 1, -1, -1):
		poly.append(bot_pts[j])
	draw_colored_polygon(poly, col)


func _draw_townscape_and_mist() -> void:
	# 远层黛色山脊
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 336.0), Vector2(130.0, 286.0), Vector2(300.0, 308.0),
		Vector2(510.0, 268.0), Vector2(760.0, 294.0), Vector2(960.0, 274.0),
		Vector2(960.0, 430.0), Vector2(0.0, 430.0),
	]), Color("#182329"))

	# 第一道暮霭薄雾带（掠过远山腰际）
	_draw_mist_ribbon(324.0, 22.0, 0.42, 0.4, Color(0.76, 0.81, 0.84, 0.055))

	# 近层山丘剪影
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 344.0), Vector2(180.0, 282.0), Vector2(410.0, 316.0),
		Vector2(690.0, 268.0), Vector2(960.0, 322.0), Vector2(960.0, 430.0), Vector2(0.0, 430.0),
	]), Color("#1d282e"))

	# 老镇灰瓦屋舍、呼吸感暖窗与两处袅袅炊烟
	for i in 11:
		var rx: float = 22.0 + float(i) * 86.0
		var rh: float = 28.0 + float((i * 23) % 34)
		var rw: float = 64.0
		var roof_top_y: float = 430.0 - rh

		# 烟囱与轻柔盘旋炊烟（置于左右两侧屋顶，避开中央牌匾）
		if i == 2 or i == 8:
			var ch_x: float = rx + 44.0
			var ch_y: float = roof_top_y - 16.0
			draw_rect(Rect2(ch_x, ch_y, 7.0, 14.0), Color("#141b1f"))
			draw_rect(Rect2(ch_x - 1.0, ch_y - 2.0, 9.0, 2.5), Color("#1d262b"))
			_draw_chimney_smoke(Vector2(ch_x + 3.5, ch_y - 3.0), float(i) * 1.9)

		# 墙体与坡屋顶灰瓦
		draw_rect(Rect2(rx, roof_top_y, rw, rh), Color("#12191d"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(rx - 6.0, roof_top_y + 1.0),
			Vector2(rx + rw * 0.5, roof_top_y - 18.0),
			Vector2(rx + rw + 6.0, roof_top_y + 1.0),
		]), Color("#0d1316"))
		draw_line(
			Vector2(rx - 5.0, roof_top_y + 1.0),
			Vector2(rx + rw * 0.5, roof_top_y - 18.0),
			Color(SKIN.PAPER_DIM, 0.08),
			1.1
		)

		# 呼吸暖光窗格
		if i % 2 == 1 or i == 2 or i == 8:
			var win_pulse: float = 0.68 + 0.32 * sin(_elapsed * (1.25 + float(i % 3) * 0.35) + float(i) * 1.3)
			var wx: float = rx + 16.0 + float((i * 7) % 14)
			var wy: float = roof_top_y + 10.0
			var win_center := Vector2(wx + 6.5, wy + 7.0)
			draw_circle(win_center, 15.0, Color(0.95, 0.76, 0.44, 0.07 * win_pulse))
			draw_rect(Rect2(wx, wy, 13.0, 14.0), Color(0.95, 0.78, 0.49, 0.42 * win_pulse))
			draw_line(Vector2(wx + 6.5, wy), Vector2(wx + 6.5, wy + 14.0), Color("#12191d"), 1.1)
			draw_line(Vector2(wx, wy + 7.0), Vector2(wx + 13.0, wy + 7.0), Color("#12191d"), 1.1)

	# 第二道暮霭薄雾带（轻拂屋檐与街巷底端）
	_draw_mist_ribbon(408.0, 18.0, 0.31, 2.3, Color(0.84, 0.80, 0.73, 0.048))


func _draw_chimney_smoke(origin: Vector2, seed_phase: float) -> void:
	var spine := PackedVector2Array()
	for s in 9:
		var frac: float = float(s) / 8.0
		var curl: float = sin(_elapsed * 1.15 + seed_phase + frac * 4.2) * (3.0 + frac * 9.0)
		var drift_x: float = frac * 11.0 + curl
		var py: float = origin.y - frac * 46.0
		var pt := Vector2(origin.x + drift_x, py)
		spine.append(pt)
		if s > 0:
			var puff_r: float = 2.2 + frac * 5.2
			var puff_a: float = (1.0 - frac) * 0.065
			draw_circle(pt, puff_r, Color(0.82, 0.84, 0.85, puff_a))
	draw_polyline(spine, Color(0.85, 0.86, 0.86, 0.09), 1.4, true)


func _catenary_point(a: Vector2, b: Vector2, sag: float, t: float) -> Vector2:
	var base: Vector2 = a.lerp(b, t)
	var dip: float = 4.0 * sag * t * (1.0 - t)
	return Vector2(base.x, base.y + dip)


func _draw_powerlines_and_sparrows() -> void:
	var poles: Array[Vector2] = [
		Vector2(68.0, 248.0),
		Vector2(258.0, 266.0),
		Vector2(704.0, 262.0),
		Vector2(898.0, 244.0),
	]

	# 电线杆与横担瓷瓶
	for p in poles:
		draw_rect(Rect2(p.x - 2.5, p.y, 5.0, 430.0 - p.y), Color("#1a2227"))
		draw_rect(Rect2(p.x - 13.0, p.y + 6.0, 26.0, 2.6), Color("#232d33"))
		draw_circle(Vector2(p.x - 10.0, p.y + 4.5), 1.8, Color("#495861"))
		draw_circle(Vector2(p.x + 10.0, p.y + 4.5), 1.8, Color("#495861"))

	# 随晚风轻晃的悬链电线
	var sway_a: float = sin(_elapsed * 1.25) * 2.2
	var sway_b: float = sin(_elapsed * 1.15 + 1.4) * 2.0
	for span_idx in 3:
		var pa: Vector2 = poles[span_idx]
		var pb: Vector2 = poles[span_idx + 1]
		var sag_base: float = 16.0 if span_idx != 1 else 24.0
		var sway: float = sway_a if span_idx % 2 == 0 else sway_b
		var upper_wire := PackedVector2Array()
		var lower_wire := PackedVector2Array()
		for seg in 21:
			var t: float = float(seg) / 20.0
			upper_wire.append(_catenary_point(pa + Vector2(-9.0, 5.0), pb + Vector2(-9.0, 5.0), sag_base + sway, t))
			lower_wire.append(_catenary_point(pa + Vector2(9.0, 12.0), pb + Vector2(9.0, 12.0), sag_base * 1.12 - sway * 0.8, t))
		var alpha_wire: float = 0.42 if span_idx != 1 else 0.24
		draw_polyline(upper_wire, Color("#0b1013", alpha_wire), 1.2, true)
		draw_polyline(lower_wire, Color("#0b1013", alpha_wire * 0.85), 1.0, true)

	# 左侧电线上停驻的两只小麻雀剪影（偶尔轻点脑袋/翘尾）
	var p0: Vector2 = poles[0] + Vector2(-9.0, 5.0)
	var p1: Vector2 = poles[1] + Vector2(-9.0, 5.0)
	var sparrow_ts: Array[float] = [0.41, 0.50]
	for si in sparrow_ts.size():
		var st: float = sparrow_ts[si]
		var perch: Vector2 = _catenary_point(p0, p1, 16.0 + sway_a, st)
		var facing: float = 1.0 if si == 0 else -1.0
		var cycle: float = fmod(_elapsed * 0.85 + float(si) * 1.7, 3.6)
		var tilt: float = sin(cycle * PI * 3.0) * 0.22 if cycle < 0.45 else 0.0
		var hop: float = -absf(sin(cycle * PI * 2.0)) * 1.4 if cycle < 0.35 else 0.0
		_draw_sparrow(perch + Vector2(0.0, hop), facing, tilt)


func _draw_sparrow(perch: Vector2, facing: float, tilt: float) -> void:
	var bird_col := Color("#0c1114")
	draw_set_transform(perch, tilt * facing, Vector2.ONE)
	# 细爪
	draw_line(Vector2(-1.0, 0.0), Vector2(-1.0, -2.5), bird_col, 1.0)
	draw_line(Vector2(1.2, 0.0), Vector2(1.2, -2.5), bird_col, 1.0)
	# 圆润身躯与尾羽
	draw_circle(Vector2(0.0, -4.5), 3.2, bird_col)
	draw_line(Vector2(-facing * 2.4, -4.2), Vector2(-facing * 6.8, -6.5), bird_col, 1.6)
	# 小脑袋与短喙
	var head := Vector2(facing * 2.4, -7.0)
	draw_circle(head, 2.2, bird_col)
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(facing * 1.6, -0.7),
		head + Vector2(facing * 4.0, 0.1),
		head + Vector2(facing * 1.6, 0.9),
	]), bird_col)
	draw_set_transform(Vector2.ZERO)


func _draw_streetlamp_and_dust() -> void:
	# 左侧老镇路灯与暖光晕
	var lamp_pos := Vector2(142.0, 294.0)
	draw_rect(Rect2(138.0, 294.0, 6.0, 176.0), Color("#263036"))
	draw_rect(Rect2(134.0, 462.0, 14.0, 10.0), Color("#1d252a"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(131.0, 294.0), Vector2(142.0, 286.0), Vector2(153.0, 294.0),
	]), Color("#323d43"))
	var glow: float = 0.85 + 0.15 * sin(_elapsed * 1.9)
	draw_circle(lamp_pos, 98.0, Color(0.95, 0.78, 0.45, 0.09 * glow))
	draw_circle(lamp_pos, 44.0, Color(0.96, 0.82, 0.52, 0.17 * glow))
	draw_circle(lamp_pos, 7.5, Color("#f6dc9c"))

	# 路面暖光倒影椭圆
	draw_set_transform(Vector2(142.0, 468.0), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 62.0, Color(0.95, 0.78, 0.45, 0.10 * glow))
	draw_set_transform(Vector2.ZERO)

	# 漂浮微尘
	for p in 16:
		var px: float = fposmod(float(p) * 73.0 + _elapsed * (7.5 + float(p % 4) * 2.8), 960.0)
		var py: float = 116.0 + float((p * 59) % 360) + sin(_elapsed * 1.1 + float(p)) * 10.0
		var r: float = 1.4 + float(p % 3) * 0.45
		draw_circle(Vector2(px, py), r, Color(SKIN.GOLD, 0.18 + 0.13 * sin(_elapsed * 1.3 + float(p))))


func _draw_pocket_watch() -> void:
	# 右上角缓缓走动的旧怀表（带表冠吊环、精细内圈刻度与扫光弧）
	var watch := Vector2(822.0, 126.0)

	# 顶部怀表吊环与表冠把头
	draw_arc(watch + Vector2(0.0, -53.0), 7.5, 0.0, TAU, 20, Color(SKIN.GOLD_DIM, 0.62), 1.6, true)
	draw_rect(Rect2(watch.x - 3.0, watch.y - 49.0, 6.0, 5.0), Color(SKIN.GOLD_DIM, 0.72))
	draw_rect(Rect2(watch.x - 5.5, watch.y - 52.0, 11.0, 3.5), Color(SKIN.GOLD, 0.75))

	# 表壳投影与双层金属圈
	draw_circle(watch + Vector2(2.0, 3.0), 46.0, Color(0.02, 0.03, 0.04, 0.42))
	draw_circle(watch, 45.0, Color("#1f292d", 0.88))
	draw_arc(watch, 45.0, 0.0, TAU, 48, Color(SKIN.GOLD_DIM, 0.62), 2.2, true)
	draw_arc(watch, 41.5, 0.0, TAU, 48, Color(SKIN.GOLD, 0.24), 1.0, true)
	draw_arc(watch, 35.5, 0.0, TAU, 48, Color(SKIN.GOLD_DIM, 0.32), 1.0, true)

	# 60 格精细分刻与 12 格主时标
	for t in 60:
		var ang: float = TAU * float(t) / 60.0 - PI * 0.5
		var dir: Vector2 = Vector2.from_angle(ang)
		if t % 5 == 0:
			draw_line(watch + dir * 28.5, watch + dir * 34.5, Color(SKIN.GOLD, 0.68), 1.5, true)
			if t % 15 == 0:
				UiChrome.draw_diamond(self, watch + dir * 25.5, 2.0, Color(SKIN.GOLD, 0.72))
		else:
			draw_line(watch + dir * 31.8, watch + dir * 34.5, Color(SKIN.GOLD_DIM, 0.30), 1.0, true)

	# 时针、分针与缓行秒针
	var hr_dir: Vector2 = Vector2.from_angle(5.5 * TAU / 12.0 - PI * 0.5)
	var min_dir: Vector2 = Vector2.from_angle(30.0 * TAU / 60.0 - PI * 0.5)
	var sec_ang: float = fmod(_elapsed * 0.75, 60.0) * TAU / 60.0 - PI * 0.5
	var sec_dir: Vector2 = Vector2.from_angle(sec_ang)
	draw_line(watch - hr_dir * 4.0, watch + hr_dir * 18.5, SKIN.GOLD, 2.3, true)
	draw_line(watch - min_dir * 5.0, watch + min_dir * 26.5, SKIN.PAPER, 1.6, true)
	draw_line(watch - sec_dir * 6.5, watch + sec_dir * 30.5, Color(SKIN.RED, 0.88), 1.2, true)
	draw_circle(watch, 3.0, SKIN.GOLD)
	draw_circle(watch, 1.2, Color("#1f292d"))

	# 表蒙玻璃柔滑扫光弧
	var glint_start: float = -PI * 0.78 + sin(_elapsed * 0.65) * 0.28
	var glint_alpha: float = 0.13 + 0.05 * sin(_elapsed * 1.4)
	draw_arc(watch, 38.5, glint_start, glint_start + 0.82, 20, Color(SKIN.PAPER, glint_alpha), 2.4, true)
	draw_arc(watch, 33.0, glint_start + 0.12, glint_start + 0.55, 14, Color(SKIN.PAPER, glint_alpha * 0.65), 1.2, true)


func _draw_menu_plaque() -> void:
	# 中央主菜单暗框牌匾（完整包住 6 个主按钮 y=224..462）
	var plaque := Rect2(328.0, 214.0, 304.0, 260.0)
	draw_rect(Rect2(plaque.position.x + 5.0, plaque.position.y + 6.0, plaque.size.x, plaque.size.y), Color(0.02, 0.03, 0.04, 0.52))
	draw_rect(plaque, Color(0.06, 0.09, 0.11, 0.84))
	draw_rect(Rect2(plaque.position.x + 2.0, plaque.position.y + 2.0, plaque.size.x - 4.0, 28.0), Color(0.14, 0.20, 0.23, 0.28))
	draw_rect(plaque, Color(SKIN.GOLD_DIM, 0.52), false, 1.3)
	draw_rect(Rect2(332.0, 218.0, 296.0, 252.0), Color(SKIN.GOLD_DIM, 0.24), false, 1.0)
	UiChrome.draw_corner_flourishes(self, plaque, Color(SKIN.GOLD, 0.78), 10.0, 1.6)

	# 当前悬停或聚焦按钮的左右金菱光标与微光短刻度
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 4.8)
	var drift: float = sin(_elapsed * 5.2) * 1.6
	for btn in _menu_buttons:
		if btn == null or not is_instance_valid(btn) or btn.disabled:
			continue
		if btn.is_hovered() or btn.has_focus():
			var cy: float = btn.position.y + btn.size.y * 0.5
			if btn.size.x >= 200.0:
				draw_rect(
					Rect2(333.0, btn.position.y + 2.0, 294.0, btn.size.y - 4.0),
					Color(SKIN.GOLD, 0.05 + 0.03 * pulse)
				)
				var gem_r: float = 3.6 + 0.6 * pulse
				var gem_col: Color = SKIN.GOLD.lerp(UiChrome.GOLD_BRIGHT, pulse)
				var left_gem := Vector2(347.0 + drift, cy)
				var right_gem := Vector2(613.0 - drift, cy)
				draw_line(Vector2(335.0, cy), Vector2(left_gem.x - 5.5, cy), Color(SKIN.GOLD, 0.52 + 0.22 * pulse), 1.3)
				draw_line(Vector2(right_gem.x + 5.5, cy), Vector2(625.0, cy), Color(SKIN.GOLD, 0.52 + 0.22 * pulse), 1.3)
				UiChrome.draw_diamond(self, left_gem, gem_r, gem_col)
				UiChrome.draw_diamond(self, right_gem, gem_r, gem_col)
			else:
				draw_rect(
					Rect2(btn.position.x - 3.0, btn.position.y - 2.0, btn.size.x + 6.0, btn.size.y + 4.0),
					Color(SKIN.GOLD, 0.08 + 0.04 * pulse)
				)
				UiChrome.draw_diamond(self, Vector2(btn.position.x - 6.0, cy), 2.8, SKIN.GOLD)
				UiChrome.draw_diamond(self, Vector2(btn.position.x + btn.size.x + 6.0, cy), 2.8, SKIN.GOLD)
			break


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.physical_keycode == KEY_ESCAPE:
			get_tree().quit()
