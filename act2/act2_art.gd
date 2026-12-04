extends RefCounted

## 第二幕「白昼与提灯人」（B01 ~ B05，老周线）100% 程序化 2D 俯视角美术与真实光区渲染器。
## 规则：
## - 仅依赖 prologue_procedural_art.gd 与 theme.gd，全程序化 draw_* 绘制，零外部贴图资产依赖。
## - 严格双调色板 + 真实局部光区（白昼微过曝灰绿 / 暗夜纯黑仅提灯照亮 / 逐盏点亮四路灯与歪角硬影 / 结局A晨光余灯围挡 / 结局B拧平螺丝静默特写）。
## - 所有中文标签严格位于顶栏 (y=44) 之下、底栏 (y=540) 之上（完整包围盒锁定在 y=56..524），任意状态零重叠。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const ArtKit = preload("res://ui/art_kit.gd")
const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const INK := ProceduralArt.INK
const INK_DARK := ProceduralArt.INK_DARK
const PAPER := ProceduralArt.PAPER
const PAPER_WARM := ProceduralArt.PAPER_WARM
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM
const RED := ProceduralArt.RED
const GREEN := ProceduralArt.GREEN
const SKIN := ProceduralArt.SKIN

# 区域基准尺寸
const AREA_0_SIZE := Vector2(960.0, 540.0)
const AREA_1_SIZE := Vector2(1480.0, 560.0)

# 标签安全垂直区间（避开顶栏 y=0..44 与底栏 y=540..600）
const LABEL_SAFE_TOP := 56.0
const LABEL_SAFE_BOTTOM := 524.0
const LABEL_SAFE_MARGIN_X := 10.0

# 四盏环绕游乐场的路灯坐标（灯柱底脚）与色号
const LAMP_BASES: Array[Vector2] = [
	Vector2(330.0, 174.0),  # 0 西侧 · 琥珀黄
	Vector2(618.0, 138.0),  # 1 秋千旁 · 暖橙
	Vector2(920.0, 152.0),  # 2 中东侧 · 薄荷青
	Vector2(1140.0, 174.0), # 3 东街口 · 天青蓝
]

const LAMP_HEADS: Array[Vector2] = [
	Vector2(330.0, 108.0),
	Vector2(618.0, 78.0),
	Vector2(920.0, 90.0),
	Vector2(1140.0, 108.0),
]

const LAMP_POOL_CENTERS: Array[Vector2] = [
	Vector2(356.0, 266.0),
	Vector2(618.0, 226.0),
	Vector2(926.0, 236.0),
	Vector2(1120.0, 264.0),
]

const LAMP_COLORS: Array[Color] = [
	Color("#e8b84b"), # 西侧 琥珀
	Color("#e07b42"), # 秋千 暖橙
	Color("#58b88a"), # 中东 薄荷
	Color("#5ba3d9"), # 东街 天蓝
]

# 仅用于自动化包围盒自检的可选采集器（默认关闭，零运行时开销）
static var debug_capture_labels: bool = false
static var debug_captured_labels: Array[Dictionary] = []


static func get_lamp_positions() -> Array[Vector2]:
	return LAMP_BASES


static func get_lamp_colors() -> Array[Color]:
	return LAMP_COLORS


static func _measure_text(font: Font, text: String, font_size: int) -> float:
	if font == null or text.is_empty():
		return 0.0
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func _pill_rect(font: Font, center: Vector2, text: String, font_size: int) -> Rect2:
	var tw: float = _measure_text(font, text, font_size)
	var pw: float = tw + 12.0
	var ph: float = float(font_size) + 6.0
	return Rect2(center.x - pw * 0.5, center.y - ph * 0.5, pw, ph)


static func _clamp_pill_rect(r: Rect2, area_w: float) -> Rect2:
	var x: float = clampf(r.position.x, LABEL_SAFE_MARGIN_X, area_w - LABEL_SAFE_MARGIN_X - r.size.x)
	var y: float = clampf(r.position.y, LABEL_SAFE_TOP, LABEL_SAFE_BOTTOM - r.size.y)
	return Rect2(x, y, r.size.x, r.size.y)


static func _overlaps_any(cand: Rect2, placed: Array[Rect2], pad: float = 3.0) -> bool:
	var grown: Rect2 = cand.grow(pad)
	for i in placed.size():
		var other: Rect2 = placed[i]
		if grown.intersects(other):
			return true
	return false


static func _draw_pill_direct(
	canvas: CanvasItem,
	font: Font,
	rect: Rect2,
	text: String,
	color: Color,
	font_size: int,
	bg_alpha: float,
	border_color: Color
) -> void:
	if font == null or text.is_empty():
		return
	canvas.draw_rect(rect, Color(0.07, 0.10, 0.12, bg_alpha))
	canvas.draw_rect(rect, border_color, false, 1.0)
	canvas.draw_string(
		font,
		Vector2(rect.position.x + 6.0, rect.position.y + float(font_size) + 1.5),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)
	if debug_capture_labels:
		debug_captured_labels.append({
			"text": text,
			"rect": rect,
			"font_size": font_size,
		})


static func _place_pill(
	canvas: CanvasItem,
	font: Font,
	placed: Array[Rect2],
	area_w: float,
	center: Vector2,
	text: String,
	color: Color = PAPER,
	font_size: int = 11,
	bg_alpha: float = 0.84,
	border_color: Color = Color(0.93, 0.77, 0.53, 0.40)
) -> Rect2:
	if font == null or text.is_empty():
		return Rect2()
	var base: Rect2 = _clamp_pill_rect(_pill_rect(font, center, text, font_size), area_w)
	var chosen: Rect2 = base
	if _overlaps_any(chosen, placed, 3.0):
		var offsets: Array[Vector2] = [
			Vector2(0.0, -22.0),
			Vector2(0.0, 22.0),
			Vector2(0.0, -42.0),
			Vector2(0.0, 42.0),
			Vector2(-74.0, -18.0),
			Vector2(74.0, -18.0),
			Vector2(-74.0, 18.0),
			Vector2(74.0, 18.0),
			Vector2(0.0, -64.0),
			Vector2(0.0, 64.0),
			Vector2(-110.0, 0.0),
			Vector2(110.0, 0.0),
			Vector2(-110.0, -34.0),
			Vector2(110.0, -34.0),
			Vector2(-110.0, 34.0),
			Vector2(110.0, 34.0),
		]
		for oi in offsets.size():
			var off: Vector2 = offsets[oi]
			var cand: Rect2 = _clamp_pill_rect(
				Rect2(base.position + off, base.size),
				area_w
			)
			if not _overlaps_any(cand, placed, 3.0):
				chosen = cand
				break
	placed.append(chosen)
	_draw_pill_direct(canvas, font, chosen, text, color, font_size, bg_alpha, border_color)
	return chosen


static func label_pill(
	canvas: CanvasItem,
	font: Font,
	center: Vector2,
	text: String,
	color: Color = PAPER,
	font_size: int = 11,
	bg_alpha: float = 0.84,
	border_color: Color = Color(0.93, 0.77, 0.53, 0.40)
) -> void:
	if font == null or text.is_empty():
		return
	var r: Rect2 = _clamp_pill_rect(_pill_rect(font, center, text, font_size), AREA_1_SIZE.x)
	_draw_pill_direct(canvas, font, r, text, color, font_size, bg_alpha, border_color)


static func _resolve_lit_mask(state: Dictionary, time_mode: String) -> int:
	if time_mode == "ending_a_dawn" or time_mode == "ending_b_focus":
		return 0x0F
	if time_mode == "day":
		return 0
	if state.has("lit_mask"):
		return int(state.get("lit_mask", 0)) & 0x0F
	var count: int = clampi(int(state.get("lit_lamps", 0)), 0, 4)
	var mask: int = 0
	for i in count:
		mask |= (1 << i)
	return mask


static func _count_bits(mask: int) -> int:
	var c: int = 0
	for i in 4:
		if (mask & (1 << i)) != 0:
			c += 1
	return c


static func _lamp_cascade_intensity(li: int, lit_mask: int, cascade_t: float) -> float:
	if (lit_mask & (1 << li)) == 0:
		return 0.0
	if cascade_t >= 3.0:
		return 1.0
	var start_t: float = float(li) * 0.16
	var lt: float = cascade_t - start_t
	if lt < 0.0:
		return 0.0
	if lt < 0.045:
		return 0.78
	if lt < 0.085:
		return 0.14
	if lt < 0.135:
		return 0.96
	if lt < 0.175:
		return 0.36
	return lerpf(0.72, 1.0, clampf((lt - 0.175) / 0.12, 0.0, 1.0))


static func _in_lantern(pt: Vector2, lantern_pos: Vector2, show_lantern: bool, radius: float = 140.0) -> bool:
	return show_lantern and pt.distance_to(lantern_pos) <= radius


static func _draw_soft_radial_glow(
	canvas: CanvasItem,
	center: Vector2,
	max_radius: float,
	col: Color,
	peak_alpha: float,
	steps: int = 12
) -> void:
	if steps <= 0 or max_radius <= 0.0 or peak_alpha <= 0.0:
		return
	for i in steps:
		var t: float = float(i) / float(steps)
		var r: float = max_radius * (1.0 - t * 0.84)
		# 每层微薄叠加以获得无色带的顺滑径向衰减
		var step_a: float = (peak_alpha / float(steps)) * (0.55 + t * 0.90)
		canvas.draw_circle(center, r, Color(col.r, col.g, col.b, step_a))


static func compute_lantern_pos(zhou_pos: Vector2, action: String, elapsed: float) -> Vector2:
	var sway: float = sin(elapsed * 2.6) * 2.2
	match action:
		"crouch_parts":
			return zhou_pos + Vector2(24.0, -8.0)
		"turn_screw":
			return zhou_pos + Vector2(26.0, -7.0)
		"write_log":
			return zhou_pos + Vector2(-22.0, -24.0)
		"touch_swing":
			return zhou_pos + Vector2(-20.0, -22.0 + sway * 0.4)
		"test_lamp":
			return zhou_pos + Vector2(-20.0, -24.0 + sway * 0.5)
		"look_up":
			return zhou_pos + Vector2(-18.0, -24.0 + sway * 0.4)
		"sit_corner":
			return zhou_pos + Vector2(24.0, -8.0)
		_:
			return zhou_pos + Vector2(18.0 + sway, -24.0)


# ==============================================================================
# 1. AREA 0: 深夜卧室（B02 开场，960 × 540）
# ==============================================================================
static func draw_area_0_bedroom(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []
	var near_window: float = clampf(float(state.get("near_window", 0.0)), 0.0, 1.0)
	var window_glint: float = clampf(float(state.get("window_glint", 0.0)), 0.0, 1.0)

	# 1) 深夜室内外框与暗调墙壁/木地板
	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#0b0f16"))
	var wall_rect := Rect2(86.0, 56.0, 788.0, 198.0)
	var floor_rect := Rect2(86.0, 254.0, 788.0, 240.0)
	canvas.draw_rect(wall_rect, Color("#1a222d"))
	canvas.draw_rect(Rect2(86.0, 244.0, 788.0, 10.0), Color("#11171f")) # 踢脚线
	canvas.draw_rect(floor_rect, Color("#241f1c"))

	# 木地板条纹与暗角
	for py in range(282, 492, 30):
		canvas.draw_line(Vector2(86.0, float(py)), Vector2(874.0, float(py)), Color(0.07, 0.06, 0.06, 0.52), 1.4)
		var shift: int = ((py / 30) % 2) * 58
		for px in range(134 + shift, 850, 116):
			canvas.draw_line(Vector2(float(px), float(py)), Vector2(float(px), minf(494.0, float(py + 30))), Color(0.07, 0.06, 0.06, 0.34), 1.1)

	# 东窗倾泻到地板上的微弱冷月光斑
	var moon_patch := PackedVector2Array([
		Vector2(692.0, 254.0),
		Vector2(812.0, 254.0),
		Vector2(738.0, 386.0),
		Vector2(592.0, 386.0),
	])
	canvas.draw_colored_polygon(moon_patch, Color(0.45, 0.58, 0.72, 0.09 + near_window * 0.04))
	# 窗格十字月光投影
	canvas.draw_line(Vector2(752.0, 254.0), Vector2(665.0, 386.0), Color(0.07, 0.09, 0.13, 0.25), 3.0)
	canvas.draw_line(Vector2(648.0, 318.0), Vector2(776.0, 318.0), Color(0.07, 0.09, 0.13, 0.22), 2.5)

	canvas.draw_rect(Rect2(86.0, 56.0, 788.0, 438.0), Color("#080b10"), false, 2.2)

	# 2) 左侧旧木床与揉皱的被子
	var bed := Rect2(138.0, 224.0, 188.0, 106.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(bed.get_center().x, bed.end.y + 4.0), 94.0, 0.36)
	# 床头板与床架
	canvas.draw_rect(Rect2(132.0, 210.0, 16.0, 120.0), Color("#382b23"))
	canvas.draw_rect(bed, Color("#403128"))
	canvas.draw_rect(Rect2(148.0, 232.0, 170.0, 90.0), Color("#2c383d")) # 床单底色
	# 枕头（微微压陷）
	canvas.draw_rect(Rect2(154.0, 240.0, 40.0, 54.0), Color("#6d7273"))
	canvas.draw_arc(Vector2(174.0, 267.0), 12.0, 0.2, PI - 0.2, 10, Color("#494f52"), 1.6, true)
	# 揉皱掀开的被子（多边形褶皱层次，表现翻来覆去睡不着）
	var quilt_main := PackedVector2Array([
		Vector2(204.0, 234.0),
		Vector2(314.0, 236.0),
		Vector2(318.0, 320.0),
		Vector2(218.0, 322.0),
		Vector2(194.0, 286.0),
		Vector2(226.0, 262.0),
	])
	canvas.draw_colored_polygon(quilt_main, Color("#4a5d5a"))
	canvas.draw_polyline(quilt_main, Color("#12191c"), 1.4, true)
	# 掀折被角与褶痕
	var quilt_fold := PackedVector2Array([
		Vector2(194.0, 286.0),
		Vector2(236.0, 266.0),
		Vector2(252.0, 294.0),
		Vector2(212.0, 306.0),
	])
	canvas.draw_colored_polygon(quilt_fold, Color("#6e7a74"))
	canvas.draw_line(Vector2(234.0, 248.0), Vector2(298.0, 262.0), Color("#2c3a39"), 2.0, true)
	canvas.draw_line(Vector2(246.0, 284.0), Vector2(308.0, 302.0), Color("#2c3a39"), 2.0, true)
	canvas.draw_rect(bed, INK_DARK, false, 1.8)

	# 床头小凳 + 放下的手电/杯子
	canvas.draw_rect(Rect2(336.0, 230.0, 42.0, 36.0), Color("#3b2f27"))
	canvas.draw_rect(Rect2(336.0, 230.0, 42.0, 36.0), INK_DARK, false, 1.3)
	canvas.draw_circle(Vector2(357.0, 246.0), 6.0, Color("#606e73"))

	# 3) 后墙挂钟（滴答作响，每秒清晰脉冲）
	var clk := Vector2(468.0, 144.0)
	var tick_frac: float = fposmod(elapsed, 1.0)
	var tick_pulse: float = maxf(0.0, 1.0 - tick_frac * 3.8)
	var sec_step: float = floorf(elapsed)
	# 滴答声波纹
	if tick_pulse > 0.02:
		var r_wave: float = 28.0 + (1.0 - tick_pulse) * 20.0
		canvas.draw_arc(clk, r_wave, -PI * 0.35, PI * 0.35, 10, Color(PAPER, tick_pulse * 0.28), 1.3, true)
		canvas.draw_arc(clk, r_wave, PI * 0.65, PI * 1.35, 10, Color(PAPER, tick_pulse * 0.28), 1.3, true)
	canvas.draw_circle(clk, 27.0, Color("#3a2a20"))
	canvas.draw_circle(clk, 22.0, Color("#b8b2a2"))
	canvas.draw_circle(clk, 22.0, INK_DARK, false, 1.5)
	for ci in 12:
		var m := Vector2.from_angle(TAU * float(ci) / 12.0 - PI * 0.5)
		canvas.draw_line(clk + m * 16.0, clk + m * 20.0, INK, 1.6 if ci % 3 == 0 else 1.0, true)
	# 深夜 1:18 时分针 + 跳动秒针
	canvas.draw_line(clk, clk + Vector2.from_angle(1.30 * TAU / 12.0 - PI * 0.5) * 10.5, INK, 2.3, true)
	canvas.draw_line(clk, clk + Vector2.from_angle(18.0 * TAU / 60.0 - PI * 0.5) * 16.0, INK, 1.7, true)
	canvas.draw_line(clk, clk + Vector2.from_angle(sec_step * TAU / 60.0 - PI * 0.5) * 18.0, Color("#b8564a"), 1.3, true)
	canvas.draw_circle(clk, 2.2, INK)

	# 4) 暗处书桌
	var desk := Rect2(492.0, 226.0, 154.0, 54.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(desk.get_center().x, desk.end.y + 3.0), 76.0, 0.32)
	canvas.draw_rect(desk, Color("#382b23"))
	canvas.draw_rect(Rect2(497.0, 221.0, 144.0, 44.0), Color("#4c3b30"))
	canvas.draw_rect(desk, INK_DARK, false, 1.6)
	# 关着的台灯与笔记本
	canvas.draw_rect(Rect2(520.0, 232.0, 30.0, 20.0), Color("#58646a"))
	canvas.draw_rect(Rect2(520.0, 232.0, 30.0, 20.0), INK_DARK, false, 1.0)
	canvas.draw_circle(Vector2(604.0, 242.0), 8.0, Color("#343d42"))
	canvas.draw_line(Vector2(604.0, 242.0), Vector2(596.0, 226.0), Color("#596063"), 2.4, true)
	canvas.draw_circle(Vector2(594.0, 224.0), 6.0, Color("#6c5b3e"))
	# 椅子
	canvas.draw_rect(Rect2(548.0, 294.0, 40.0, 24.0), Color("#3d2e25"))
	canvas.draw_rect(Rect2(548.0, 294.0, 40.0, 24.0), INK_DARK, false, 1.3)

	# 5) 东窗 (中心 752, 160) — 窗外漆黑，唯有远处游乐场方向的微弱提灯摇晃闪烁
	var win := Rect2(686.0, 102.0, 132.0, 116.0)
	# 外框与窗台
	canvas.draw_rect(Rect2(win.position - Vector2(6.0, 6.0), win.size + Vector2(12.0, 14.0)), Color("#3b2f26"))
	canvas.draw_rect(Rect2(win.position - Vector2(10.0, -win.size.y - 2.0), Vector2(win.size.x + 20.0, 10.0)), Color("#4d3e32"))
	# 窗外漆黑夜空与远处游乐场微剪影
	canvas.draw_rect(win, Color("#04060a"))
	canvas.draw_rect(Rect2(win.position.x, win.position.y + 76.0, win.size.x, 40.0), Color("#080c12"))
	# 远处暗淡的游乐场铁围栏与秋千架微轮廓
	for fx in range(692, 816, 12):
		canvas.draw_line(Vector2(float(fx), 184.0), Vector2(float(fx), 204.0), Color("#151e28"), 1.2)
	canvas.draw_line(Vector2(688.0, 186.0), Vector2(816.0, 186.0), Color("#1b2633"), 1.3)
	canvas.draw_line(Vector2(722.0, 168.0), Vector2(746.0, 168.0), Color("#1b2633"), 1.6)
	canvas.draw_line(Vector2(724.0, 168.0), Vector2(720.0, 186.0), Color("#17202b"), 1.2)
	canvas.draw_line(Vector2(744.0, 168.0), Vector2(748.0, 186.0), Color("#17202b"), 1.2)

	# 远处游乐场方向摇曳的提灯微光
	var lantern_flicker: float = 0.78 + 0.14 * sin(elapsed * 7.3) + 0.08 * sin(elapsed * 13.1)
	var lantern_dot := Vector2(764.0 + sin(elapsed * 0.9) * 3.5, 174.0 + cos(elapsed * 1.3) * 1.0)
	canvas.draw_circle(lantern_dot, 22.0 + near_window * 8.0, Color(0.95, 0.65, 0.24, (0.08 + near_window * 0.06) * lantern_flicker))
	canvas.draw_circle(lantern_dot, 11.0 + near_window * 3.0, Color(0.98, 0.76, 0.36, (0.20 + near_window * 0.12) * lantern_flicker))
	canvas.draw_circle(lantern_dot, 4.2, Color(1.0, 0.88, 0.56, 0.72 * lantern_flicker))
	canvas.draw_circle(lantern_dot, 2.0, Color("#fff3d1"))

	# 每次金属工具声（metal_clink.wav）触发时，窗外远端同步闪起细小冷银金属反光火花
	if window_glint > 0.01:
		var spark_c := lantern_dot + Vector2(-7.0, 5.0)
		var spark_len: float = 4.0 + window_glint * 7.5
		var spark_a: float = window_glint * (0.58 + near_window * 0.38)
		var spark_col := Color(0.88, 0.94, 1.0, spark_a)
		canvas.draw_circle(spark_c, 2.4 + window_glint * 2.4, Color(1.0, 0.94, 0.78, spark_a * 0.55))
		canvas.draw_line(spark_c + Vector2(-spark_len, 0.0), spark_c + Vector2(spark_len, 0.0), spark_col, 1.4, true)
		canvas.draw_line(spark_c + Vector2(0.0, -spark_len), spark_c + Vector2(0.0, spark_len), spark_col, 1.4, true)
		var diag: float = spark_len * 0.55
		canvas.draw_line(spark_c + Vector2(-diag, -diag), spark_c + Vector2(diag, diag), Color(1.0, 0.92, 0.72, spark_a * 0.75), 1.0, true)
		canvas.draw_line(spark_c + Vector2(-diag, diag), spark_c + Vector2(diag, -diag), Color(1.0, 0.92, 0.72, spark_a * 0.75), 1.0, true)
		var ring_r: float = 4.0 + (1.0 - window_glint) * 14.0
		canvas.draw_arc(spark_c, ring_r, 0.0, TAU, 16, Color(0.92, 0.96, 1.0, spark_a * 0.42), 1.0, true)

	# 靠近窗户时：窗外扩散的细微金属敲击/旋拧声波纹（叮… 嗒…，收敛在窗框内）
	var ripple_strength: float = clampf(0.14 + near_window * 0.86, 0.0, 1.0)
	for ri in 3:
		var rt: float = fposmod(elapsed * 0.72 + float(ri) * 0.333, 1.0)
		var rr: float = 5.0 + rt * (16.0 + near_window * 22.0)
		var ra: float = (1.0 - rt) * (0.14 + near_window * 0.56) * ripple_strength
		if ra > 0.02:
			canvas.draw_arc(lantern_dot, rr, PI * 0.62, PI * 1.48, 16, Color(0.92, 0.84, 0.66, ra), 1.1 + near_window * 0.5, true)
			canvas.draw_arc(lantern_dot, rr, -PI * 0.42, PI * 0.38, 14, Color(0.78, 0.86, 0.92, ra * 0.78), 1.0 + near_window * 0.35, true)
	# 叮… 嗒… 微弱文字浮现于窗格内（靠近窗户后更清楚）
	if near_window > 0.20:
		var clink_a: float = clampf((near_window - 0.20) / 0.65, 0.0, 1.0) * (0.55 + 0.35 * sin(elapsed * 3.4))
		canvas.draw_string(font, Vector2(700.0, 134.0), "叮…", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(GOLD, clink_a))
		var tap_a: float = clampf((near_window - 0.20) / 0.65, 0.0, 1.0) * (0.55 + 0.35 * sin(elapsed * 3.4 - 1.7))
		canvas.draw_string(font, Vector2(780.0, 146.0), "嗒…", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color("#bed4e0"), tap_a))

	# 窗棂木十字框与玻璃反光
	canvas.draw_rect(win, Color("#4b3c30"), false, 4.0)
	canvas.draw_line(Vector2(752.0, 102.0), Vector2(752.0, 218.0), Color("#4b3c30"), 3.6)
	canvas.draw_line(Vector2(686.0, 160.0), Vector2(818.0, 160.0), Color("#4b3c30"), 3.0)
	canvas.draw_line(Vector2(694.0, 114.0), Vector2(720.0, 140.0), Color(0.75, 0.85, 0.94, 0.14), 2.0)

	# 6) 左下房门出口 (180, 444)
	var door_mat := Rect2(142.0, 434.0, 76.0, 34.0)
	canvas.draw_rect(door_mat, Color("#3a2f27"))
	canvas.draw_rect(door_mat, Color(GOLD_DIM, 0.65), false, 1.5)
	canvas.draw_line(Vector2(148.0, 468.0), Vector2(212.0, 468.0), Color(GOLD, 0.45), 2.0)
	# 向下出门小箭头
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(180.0, 459.0),
		Vector2(171.0, 446.0),
		Vector2(189.0, 446.0),
	]), Color(GOLD, 0.74))

	# 7) 清晰中文标注（全部严格位于 y=56..524，零重叠）
	_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(468.0, 188.0), "墙上挂钟（滴答作响）", Color("#c7d0d6"), 11)
	_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(752.0, 78.0), "窗外：游乐场方向的提灯微光", GOLD, 11)
	_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(232.0, 194.0), "旧木床（揉皱的被子）", PAPER, 11)
	_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(569.0, 200.0), "书桌", Color("#b8c2c7"), 10)
	if near_window > 0.12:
		_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(752.0, 246.0), "叮… 嗒… 金属工具声", Color("#f2d594"), 11)
	_place_pill(canvas, font, placed, AREA_0_SIZE.x, Vector2(180.0, 412.0), "出门去游乐场", GOLD, 12)


# ==============================================================================
# 2. AREA 1: 老游乐场全景（B01 ~ B05，1480 × 560 宽景可卷动）
# ==============================================================================
static func draw_area_1_playground(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []

	var time_mode: String = str(state.get("time_mode", "day"))
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_end_b: bool = time_mode == "ending_b_focus"
	var is_night: bool = (time_mode == "night") or is_end_b

	var lit_mask: int = _resolve_lit_mask(state, time_mode)
	var lit_count: int = _count_bits(lit_mask)

	var zhou_visible: bool = bool(state.get("zhou_visible", true))
	var default_zhou_pos := Vector2(360.0, 290.0)
	if is_dawn:
		default_zhou_pos = Vector2(376.0, 304.0)
	elif is_end_b:
		default_zhou_pos = Vector2(626.0, 326.0)
	elif is_night:
		default_zhou_pos = Vector2(616.0, 282.0)
	var zhou_pos_v: Variant = state.get("zhou_pos", default_zhou_pos)
	var zhou_pos: Vector2 = zhou_pos_v if zhou_pos_v is Vector2 else default_zhou_pos

	var default_action: String = "crouch_parts"
	if is_dawn:
		default_action = "sit_corner"
	elif is_end_b:
		default_action = "turn_screw"
	elif is_night:
		default_action = "walk"
	var zhou_action: String = str(state.get("zhou_action", default_action))
	if is_end_b and not state.has("zhou_action"):
		zhou_action = "turn_screw"
	var zhou_arm_lift: float = clampf(float(state.get("zhou_arm_lift", 0.0)), 0.0, 1.0)
	var zhou_turn_away: float = clampf(float(state.get("zhou_turn_away", 0.0)), 0.0, 1.0)
	var zhou_reveal_t: float = clampf(float(state.get("zhou_reveal_t", 1.0)), 0.0, 1.0)
	var mouth_flashlight: bool = bool(state.get("mouth_flashlight", false))
	var zhou_ritual_step: int = clampi(int(state.get("zhou_ritual_step", 0)), 0, 3)

	var shed_mirrors_taken: bool = bool(state.get("shed_mirrors_taken", false))
	var shed_hairpin_taken: bool = bool(state.get("shed_hairpin_taken", false))
	var sign_illuminated: bool = bool(state.get("sign_illuminated", false))
	var sign_placed_by_zhou: bool = bool(state.get("sign_placed_by_zhou", is_end_b))
	var kid_bike_t: float = float(state.get("kid_bike_t", 0.0))
	var route_a_peek: bool = bool(state.get("route_a_peek", false))
	var route_b_peek: bool = bool(state.get("route_b_peek", false))
	var route_b_focus: float = clampf(float(state.get("route_b_focus", 0.0)), 0.0, 1.0)
	var show_npcs: bool = bool(state.get("show_npcs", true))
	var dusk_t: float = clampf(float(state.get("dusk_t", 0.0)), 0.0, 1.0)
	var lamp_cascade_t: float = float(state.get("lamp_cascade_t", 10.0))
	var b05_empty_hold: bool = bool(state.get("b05_empty_hold", false))
	var b05_empty_hold_t: float = clampf(float(state.get("b05_empty_hold_t", 0.0)), 0.0, 1.0)

	var lantern_override_v: Variant = state.get("lantern_pos", null)
	var lantern_pos: Vector2 = lantern_override_v if lantern_override_v is Vector2 else compute_lantern_pos(zhou_pos, zhou_action, elapsed)
	var show_lantern: bool = is_night and zhou_visible and zhou_action != "sit_corner"

	# ------------------------------------------------------------------ Layer 1: 天空、远景与地面（真双调色板，绝非全局滤镜）
	_draw_playground_base(canvas, elapsed, time_mode, lit_mask, dusk_t, b05_empty_hold_t)

	# ------------------------------------------------------------------ Layer 2: 真实局部光区（地面光池、水洼反光、提灯光晕、工具棚泄光）
	if is_night:
		_draw_night_ground_light_zones(canvas, elapsed, lit_mask, lit_count, lantern_pos, show_lantern, sign_illuminated, lamp_cascade_t)
	elif is_dawn:
		_draw_dawn_lamp_ground_glows(canvas, elapsed, b05_empty_hold_t)

	# ------------------------------------------------------------------ Layer 3: 街角建筑、围栏、滑梯、秋千、旧木马檐顶、角落杂物、电路箱、工具棚、歪角牌
	_draw_left_street_context(canvas, elapsed, time_mode, lit_mask, route_a_peek, lantern_pos, show_lantern)
	_draw_playground_fence(canvas, elapsed, time_mode, lit_mask, lamp_cascade_t)
	_draw_slide(canvas, time_mode, lit_mask, lantern_pos, show_lantern)
	_draw_swing_set(canvas, elapsed, time_mode, lit_mask, lantern_pos, show_lantern)
	_draw_rusted_carousel_eaves(canvas, elapsed, time_mode, lit_mask, lamp_cascade_t, lantern_pos, show_lantern)
	_draw_zhou_corner_props(canvas, elapsed, time_mode, lit_mask, lantern_pos, show_lantern)
	_draw_route_b_spot(canvas, elapsed, time_mode, lit_count, route_b_peek, zhou_pos)
	_draw_circuit_box(canvas, elapsed, time_mode, lit_mask)
	_draw_tool_shed(canvas, elapsed, time_mode, lit_count, shed_mirrors_taken, shed_hairpin_taken)
	_draw_crooked_corner_and_sign(canvas, font, elapsed, time_mode, lit_count, sign_illuminated, sign_placed_by_zhou)

	# 结局 A 晨光施工围挡与新立警示牌（含四颗刚拧紧的银色螺丝与漆面剥落细节）
	if is_dawn:
		_draw_ending_a_barricades(canvas, font, elapsed)

	# ------------------------------------------------------------------ Layer 4: 四盏路灯灯柱、灯头、光锥与飞蛾（支持 B03 自西向东多米诺闪烁点亮）
	_draw_streetlamps_structure_and_cones(canvas, elapsed, time_mode, lit_mask, lamp_cascade_t)

	# 结局 B 静默外圈压暗与脚下聚光（放在老周与脚边警示牌之前，让主体锐利明亮）
	if is_end_b:
		_draw_ending_b_vignette_and_spotlight(canvas, elapsed, zhou_pos, b05_empty_hold, b05_empty_hold_t)

	# ------------------------------------------------------------------ Layer 5: 角色（老周、小卖部老板、街口婆婆、骑车小孩）
	if is_day and show_npcs:
		_draw_shopkeeper(canvas, Vector2(196.0, 232.0), elapsed)
	if (is_day or (is_night and not is_end_b)) and show_npcs:
		_draw_street_granny(canvas, Vector2(292.0, 462.0), elapsed, is_night)

	# 结局 B 脚边横放的锈蚀警示牌（在老周之前绘制，贴合地面）
	if sign_placed_by_zhou:
		_draw_sign_by_zhou_feet(canvas, font, zhou_pos + Vector2(-46.0, 12.0), is_night)

	if zhou_visible:
		draw_lao_zhou(canvas, font, zhou_pos, elapsed, {
			"action": zhou_action,
			"arm_lift": zhou_arm_lift,
			"turn_away": zhou_turn_away,
			"reveal_t": zhou_reveal_t,
			"mouth_flashlight": mouth_flashlight,
			"ritual_step": zhou_ritual_step,
			"is_night": is_night,
			"is_dawn": is_dawn,
			"has_lantern": show_lantern,
			"lantern_pos": lantern_pos,
			"route_b_highlight": route_b_peek or route_b_focus > 0.08,
			"route_b_focus": route_b_focus,
			"lit_ratio": float(lit_count) / 4.0,
		})

	# 白天飞快骑车经过围栏外的小孩（含回头张望、气泡与后半程加速蹬车）
	if is_day and kid_bike_t > 0.0 and kid_bike_t < 1.0:
		var kid_x: float = lerpf(150.0, 1340.0, kid_bike_t)
		_draw_cycling_kid(canvas, font, Vector2(kid_x, 494.0), elapsed, kid_bike_t)

	# ------------------------------------------------------------------ Layer 5.5: 空气微尘 / 夜晚萤火薄雾 / 晨光粒子 & 黄昏入夜天光过渡
	_draw_ambient_particles(canvas, elapsed, time_mode, lit_mask, lamp_cascade_t, dusk_t, b05_empty_hold_t)
	if dusk_t > 0.001:
		_draw_dusk_transition_overlay(canvas, elapsed, dusk_t)

	# ------------------------------------------------------------------ Layer 6: 结局 B 拧平螺丝近景特写框（空镜定格期隐藏特写框以突出纯画面聚焦）
	var end_b_inset_rect := Rect2()
	if is_end_b and not b05_empty_hold:
		end_b_inset_rect = _draw_ending_b_focus_inset(canvas, font, elapsed, zhou_pos)

	# ------------------------------------------------------------------ Layer 7: 清晰中文标注（严格 y=56..524，零重叠；B05 空镜定格与入夜过渡期保持静默纯净）
	if not b05_empty_hold and dusk_t < 0.25:
		_draw_playground_labels(
			canvas,
			font,
			placed,
			time_mode,
			lit_mask,
			lit_count,
			zhou_visible,
			zhou_pos,
			zhou_action,
			zhou_ritual_step,
			shed_mirrors_taken,
			shed_hairpin_taken,
			sign_illuminated,
			sign_placed_by_zhou,
			kid_bike_t,
			route_a_peek,
			route_b_peek,
			show_npcs,
			end_b_inset_rect
		)


# ------------------------------------------------------------------ 基底：天空、远景小镇屋顶天际线、道路与游乐场地面
static func _draw_playground_base(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	dusk_t: float = 0.0,
	b05_empty_hold_t: float = 0.0
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	if is_day:
		# 白昼：低饱和灰绿 + 轻微过曝刺眼平光
		canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 74.0), Color("#ccd6d2"))
		canvas.draw_rect(Rect2(0.0, 74.0, 1480.0, 56.0), Color("#e3e7de"))
		# 过曝微白日光炫晕
		canvas.draw_circle(Vector2(540.0, 48.0), 160.0, Color(0.99, 0.99, 0.95, 0.24))
		# 远景老镇坡屋顶、烟囱与行道树天际线
		_draw_distant_town_skyline(canvas, elapsed, "day", dusk_t)
		# 游乐场内外地面（泛白龟裂水泥砂地 + 街面灰白柏油）
		canvas.draw_rect(Rect2(0.0, 130.0, 1480.0, 326.0), Color("#c2c7ba")) # 游乐场主地面
		canvas.draw_rect(Rect2(0.0, 130.0, 240.0, 326.0), Color("#c9ccc3")) # 左侧街口
		canvas.draw_rect(Rect2(0.0, 448.0, 1480.0, 112.0), Color("#b9beb6")) # 南侧街道
		canvas.draw_line(Vector2(0.0, 448.0), Vector2(1480.0, 448.0), Color("#989e95"), 2.5)
		canvas.draw_line(Vector2(0.0, 514.0), Vector2(1480.0, 514.0), Color("#9ea49b"), 2.0)
		# 刺眼白昼光斑条与干枯水泥裂缝
		canvas.draw_rect(Rect2(260.0, 250.0, 860.0, 120.0), Color(0.96, 0.97, 0.93, 0.16))
		_draw_ground_cracks_and_weeds(canvas, elapsed, Color("#8b9286"), Color("#8e9e86"), 0.58)
		# 褪色跳房子粉笔格（残存的旧孩子气息）
		_draw_hopscotch(canvas, Vector2(536.0, 396.0), Color(0.92, 0.93, 0.88, 0.55))
	elif is_dawn:
		# 结局 A 晨光：清冷柔和清晨日光，并在 B05 空镜定格期由东向西渐渐亮起
		var sky_top_c: Color = Color("#96b2c2").lerp(Color("#adc9d9"), b05_empty_hold_t * 0.65)
		var sky_hor_c: Color = Color("#d7d4c5").lerp(Color("#f2debc"), b05_empty_hold_t * 0.78)
		canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 74.0), sky_top_c)
		canvas.draw_rect(Rect2(0.0, 74.0, 1480.0, 56.0), sky_hor_c)
		_draw_soft_radial_glow(
			canvas,
			Vector2(1220.0, 78.0),
			150.0 + b05_empty_hold_t * 140.0,
			Color("#fce2a6"),
			0.26 + b05_empty_hold_t * 0.28,
			10
		)
		_draw_distant_town_skyline(canvas, elapsed, "dawn", 0.0)
		canvas.draw_rect(Rect2(0.0, 130.0, 1480.0, 326.0), Color("#aeb6ae").lerp(Color("#bec4b8"), b05_empty_hold_t * 0.45))
		canvas.draw_rect(Rect2(0.0, 130.0, 240.0, 326.0), Color("#b4bab6"))
		canvas.draw_rect(Rect2(0.0, 448.0, 1480.0, 112.0), Color("#9fa8a6"))
		canvas.draw_line(Vector2(0.0, 448.0), Vector2(1480.0, 448.0), Color("#778280"), 2.5)
		_draw_ground_cracks_and_weeds(canvas, elapsed, Color("#76807b"), Color("#6b826d"), 0.48)
		_draw_hopscotch(canvas, Vector2(536.0, 396.0), Color(0.84, 0.88, 0.86, 0.34))
	elif is_night:
		# 暗夜：近乎纯黑底色，亮灯区域完全交由局部真实光区照亮
		canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 130.0), Color("#05070c"))
		# 极微弱星点与左上弯月
		var stars: Array[Vector2] = [
			Vector2(140.0, 28.0), Vector2(280.0, 42.0), Vector2(455.0, 24.0),
			Vector2(730.0, 32.0), Vector2(880.0, 48.0), Vector2(1070.0, 26.0),
			Vector2(1290.0, 38.0), Vector2(1410.0, 52.0),
		]
		for si in stars.size():
			var sp: Vector2 = stars[si]
			var tw: float = 0.30 + 0.25 * sin(elapsed * 1.6 + float(si) * 1.9)
			canvas.draw_circle(sp, 1.3, Color(0.76, 0.84, 0.94, tw))
		# 弯月微光
		canvas.draw_circle(Vector2(124.0, 62.0), 11.0, Color("#8ea5bd", 0.36))
		canvas.draw_circle(Vector2(129.0, 59.0), 10.0, Color("#05070c"))
		# 远景老镇暗影屋顶与零星远处窗灯
		_draw_distant_town_skyline(canvas, elapsed, "night", 1.0)
		# 近纯黑地面
		canvas.draw_rect(Rect2(0.0, 130.0, 1480.0, 326.0), Color("#0a0d12"))
		canvas.draw_rect(Rect2(0.0, 448.0, 1480.0, 112.0), Color("#090c11"))
		# 路缘极弱月光轮廓线
		canvas.draw_line(Vector2(0.0, 448.0), Vector2(1480.0, 448.0), Color("#263442", 0.42), 1.6)
		canvas.draw_line(Vector2(0.0, 514.0), Vector2(1480.0, 514.0), Color("#1d2834", 0.32), 1.2)
		if lit_mask != 0:
			_draw_ground_cracks_and_weeds(canvas, elapsed, Color("#1c242b"), Color("#18251e"), 0.34)


static func _draw_distant_town_skyline(canvas: CanvasItem, elapsed: float, mode: String, dusk_t: float) -> void:
	var is_day: bool = mode == "day"
	var is_dawn: bool = mode == "dawn"
	var body_col: Color = Color("#a8b2aa") if is_day else (Color("#7f9196") if is_dawn else Color("#090d14"))
	var roof_col: Color = Color("#8c9690") if is_day else (Color("#667980") if is_dawn else Color("#0c121b"))
	var tree_col: Color = Color("#98a797") if is_day else (Color("#738a7c") if is_dawn else Color("#0b1118"))

	for i in 15:
		var bx: float = 28.0 + float(i) * 98.0
		var bw: float = 58.0 + float((i * 11) % 16)
		var bh: float = 26.0 + float((i * 17) % 22)
		var by: float = 130.0 - bh
		canvas.draw_rect(Rect2(bx, by, bw, bh), body_col)
		# 老镇人字坡顶或平檐瓦顶 + 细小烟囱
		if i % 3 != 2:
			var peak_h: float = 10.0 + float((i * 5) % 8)
			var roof_poly := PackedVector2Array([
				Vector2(bx - 4.0, by + 1.0),
				Vector2(bx + bw * 0.5, by - peak_h),
				Vector2(bx + bw + 4.0, by + 1.0),
			])
			canvas.draw_colored_polygon(roof_poly, roof_col)
			if i % 2 == 0:
				canvas.draw_rect(Rect2(bx + bw * 0.70, by - peak_h - 3.0, 5.0, 10.0), roof_col)
		else:
			canvas.draw_rect(Rect2(bx - 2.0, by - 4.0, bw + 4.0, 5.0), roof_col)
			# 老屋顶电视天线细影
			canvas.draw_line(Vector2(bx + bw * 0.35, by - 4.0), Vector2(bx + bw * 0.35, by - 16.0), roof_col, 1.1)
			canvas.draw_line(Vector2(bx + bw * 0.35 - 6.0, by - 13.0), Vector2(bx + bw * 0.35 + 6.0, by - 13.0), roof_col, 1.0)
		canvas.draw_circle(Vector2(bx + bw + 14.0, 115.0), 18.0, tree_col)

		# 夜晚或黄昏过渡中逐扇亮起的远处小镇窗灯
		if mode == "night" or dusk_t > 0.22:
			var win_thresh: float = 0.24 + float((i * 7) % 11) * 0.048
			if mode == "night" or dusk_t >= win_thresh:
				var win_fade: float = 0.58 if mode == "night" else clampf((dusk_t - win_thresh) / 0.14, 0.0, 1.0) * 0.85
				var flick: float = 0.86 + 0.14 * sin(elapsed * 2.4 + float(i) * 2.1)
				if i % 2 == 0 or i % 5 == 1:
					canvas.draw_rect(Rect2(bx + 12.0, by + 8.0, 6.0, 5.0), Color(0.98, 0.82, 0.46, win_fade * flick))
				if i % 3 == 0:
					canvas.draw_rect(Rect2(bx + bw - 20.0, by + 11.0, 6.0, 5.0), Color(0.95, 0.76, 0.40, win_fade * 0.85 * flick))


static func _draw_ground_cracks_and_weeds(canvas: CanvasItem, elapsed: float, crack_col: Color, weed_col: Color, alpha: float) -> void:
	var c := Color(crack_col, alpha)
	var cracks: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(308.0, 232.0), Vector2(342.0, 246.0), Vector2(372.0, 242.0)]),
		PackedVector2Array([Vector2(552.0, 294.0), Vector2(588.0, 310.0), Vector2(612.0, 304.0), Vector2(638.0, 322.0)]),
		PackedVector2Array([Vector2(764.0, 212.0), Vector2(804.0, 224.0), Vector2(822.0, 250.0)]),
		PackedVector2Array([Vector2(870.0, 366.0), Vector2(918.0, 372.0), Vector2(948.0, 392.0)]),
		PackedVector2Array([Vector2(1078.0, 286.0), Vector2(1118.0, 298.0), Vector2(1148.0, 292.0)]),
	]
	for ci in cracks.size():
		var pts: PackedVector2Array = cracks[ci]
		canvas.draw_polyline(pts, c, 1.3, true)

	# 沿南北围栏脚下轻晃的干草丛（微风摇曳）
	var tufts: Array[Vector2] = [
		Vector2(256.0, 152.0), Vector2(378.0, 150.0), Vector2(522.0, 149.0),
		Vector2(738.0, 148.0), Vector2(874.0, 150.0), Vector2(1076.0, 150.0), Vector2(1192.0, 151.0),
		Vector2(268.0, 444.0), Vector2(344.0, 445.0), Vector2(422.0, 444.0),
		Vector2(548.0, 445.0), Vector2(686.0, 444.0), Vector2(842.0, 444.0),
		Vector2(986.0, 445.0), Vector2(1118.0, 444.0), Vector2(1182.0, 442.0),
	]
	for ti in tufts.size():
		var tp: Vector2 = tufts[ti]
		var sway: float = sin(elapsed * 2.1 + float(ti) * 1.15) * 2.6
		var wc := Color(weed_col, alpha)
		canvas.draw_line(tp, tp + Vector2(-5.0 + sway * 0.7, -8.0), wc, 1.4, true)
		canvas.draw_line(tp, tp + Vector2(1.0 + sway, -11.0), wc, 1.4, true)
		canvas.draw_line(tp, tp + Vector2(6.0 + sway * 0.8, -7.0), wc, 1.3, true)


static func _draw_hopscotch(canvas: CanvasItem, origin: Vector2, col: Color) -> void:
	for row in 3:
		var r := Rect2(origin.x + float(row) * 20.0, origin.y, 18.0, 18.0)
		canvas.draw_rect(r, col, false, 1.3)
	canvas.draw_rect(Rect2(origin.x + 60.0, origin.y - 9.0, 18.0, 18.0), col, false, 1.3)
	canvas.draw_rect(Rect2(origin.x + 60.0, origin.y + 9.0, 18.0, 18.0), col, false, 1.3)


# ------------------------------------------------------------------ 真实夜晚局部光区（提灯 + 逐盏路灯光池 + 水洼反光 + 多米诺亮灯强度）
static func _draw_night_ground_light_zones(
	canvas: CanvasItem,
	elapsed: float,
	lit_mask: int,
	lit_count: int,
	lantern_pos: Vector2,
	show_lantern: bool,
	sign_illuminated: bool,
	lamp_cascade_t: float = 10.0
) -> void:
	# 1) 四盏路灯各自投射的真实暖金径向光池（带各灯玻璃色温微调 + 湿润水洼，14层柔和渐层零色带）
	for li in 4:
		var intensity: float = _lamp_cascade_intensity(li, lit_mask, lamp_cascade_t)
		if intensity <= 0.01:
			continue
		var pool: Vector2 = LAMP_POOL_CENTERS[li]
		var lamp_tint: Color = LAMP_COLORS[li]
		var warm_mix: Color = Color("#f3c86c").lerp(lamp_tint, 0.34)
		var pulse: float = 0.97 + 0.03 * sin(elapsed * 2.2 + float(li) * 1.4)

		# 限制第 3 盏东街路灯光池不超过歪角实墙 x=1220（真实遮挡感）
		var r_outer: float = 186.0 if li < 3 else 142.0
		_draw_soft_radial_glow(canvas, pool, r_outer * pulse * (0.85 + 0.15 * intensity), warm_mix, 0.36 * intensity, 14)
		_draw_soft_radial_glow(canvas, pool, 68.0 * pulse, Color("#ffe8a6"), 0.22 * intensity, 8)

		# 亮灯地面映出的细碎水洼反光
		if intensity > 0.30:
			var puddle_pt: Vector2 = pool + Vector2(-24.0 if li % 2 == 0 else 22.0, 44.0)
			_draw_wet_puddle(canvas, puddle_pt, Color(warm_mix.r, warm_mix.g, warm_mix.b, intensity), elapsed + float(li) * 0.9)

		# 多米诺通电瞬间在地面扩散的暖金光圈涟漪
		if lamp_cascade_t < 2.4:
			var lt_g: float = lamp_cascade_t - float(li) * 0.16
			if lt_g >= 0.0 and lt_g < 1.50:
				var max_ring_r: float = 96.0 if li == 3 else r_outer * 0.94
				for ri in 2:
					var ring_delay: float = float(ri) * 0.18
					var rt: float = clampf((lt_g - ring_delay) / 0.95, 0.0, 1.0)
					if rt > 0.0 and rt < 1.0:
						var ring_r: float = lerpf(16.0, max_ring_r, 1.0 - (1.0 - rt) * (1.0 - rt))
						var ring_a: float = (1.0 - rt) * (1.0 - rt) * (0.58 if ri == 0 else 0.36) * intensity
						var ring_col: Color = Color("#ffe596").lerp(warm_mix, float(ri) * 0.45)
						canvas.draw_set_transform(pool, 0.0, Vector2(1.0, 0.36))
						canvas.draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, ring_a), 2.4 - rt * 1.1, true)
						canvas.draw_set_transform(Vector2.ZERO)

	# 2) 四灯全亮时：工具棚门缝透出柔和暖金地面光带（随第 2/3 盏灯亮起自然出现）
	if lit_count >= 4:
		var shed_i: float = _lamp_cascade_intensity(2, lit_mask, lamp_cascade_t)
		if shed_i > 0.05:
			var shed_spill := PackedVector2Array([
				Vector2(944.0, 264.0),
				Vector2(996.0, 264.0),
				Vector2(1018.0, 314.0),
				Vector2(924.0, 314.0),
			])
			canvas.draw_colored_polygon(shed_spill, Color(0.98, 0.80, 0.44, 0.22 * shed_i))
			_draw_soft_radial_glow(canvas, Vector2(970.0, 262.0), 74.0, Color("#f5c66c"), 0.22 * shed_i, 10)

	# 3) 老周手提暖琥珀灯的 135px 局部光区（暗夜里唯一的移动光源，顺滑径向渐层）
	if show_lantern:
		var flicker: float = 0.94 + 0.04 * sin(elapsed * 7.8) + 0.02 * sin(elapsed * 14.3)
		var g_center := lantern_pos + Vector2(0.0, 12.0)
		_draw_soft_radial_glow(canvas, g_center, 138.0 * flicker, Color("#f2a640"), 0.46, 14)
		_draw_soft_radial_glow(canvas, g_center, 52.0 * flicker, Color("#ffe194"), 0.28, 8)

	# 4) 镜面折光成功照亮歪角警示牌时的地面光斑
	if sign_illuminated:
		var beam_ground := PackedVector2Array([
			Vector2(1216.0, 336.0),
			Vector2(1340.0, 232.0),
			Vector2(1408.0, 294.0),
			Vector2(1234.0, 354.0),
		])
		canvas.draw_colored_polygon(beam_ground, Color(0.98, 0.83, 0.46, 0.14))
		_draw_soft_radial_glow(canvas, Vector2(1358.0, 272.0), 96.0, Color("#fad273"), 0.40, 12)


static func _draw_dawn_lamp_ground_glows(canvas: CanvasItem, elapsed: float, b05_empty_hold_t: float = 0.0) -> void:
	for li in 4:
		var pool: Vector2 = LAMP_POOL_CENTERS[li]
		var pulse: float = 0.96 + 0.04 * sin(elapsed * 2.0 + float(li))
		_draw_soft_radial_glow(canvas, pool, (114.0 + b05_empty_hold_t * 10.0) * pulse, Color("#f7d074"), 0.22 + b05_empty_hold_t * 0.06, 10)


static func _draw_wet_puddle(canvas: CanvasItem, center: Vector2, tint: Color, phase: float) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.36))
	canvas.draw_circle(Vector2.ZERO, 24.0, Color(0.06, 0.10, 0.14, 0.72))
	canvas.draw_circle(Vector2.ZERO, 17.0, Color(tint.r, tint.g, tint.b, 0.24))
	var shimmer: float = sin(phase * 2.6) * 4.0
	canvas.draw_line(Vector2(-10.0 + shimmer, -2.0), Vector2(10.0 + shimmer, -2.0), Color(1.0, 0.94, 0.78, 0.46), 2.2)
	canvas.draw_line(Vector2(-6.0 - shimmer * 0.6, 5.0), Vector2(8.0 - shimmer * 0.6, 5.0), Color(tint.r, tint.g, tint.b, 0.42), 1.6)
	canvas.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ 左侧街口（回老宅小路 + 墙角破帆布包半把扳手）
static func _draw_left_street_context(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	route_a_peek: bool,
	lantern_pos: Vector2,
	show_lantern: bool
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	# 左上小卖部外墙角与遮檐（x=28..218）
	var wall_col: Color = Color("#b9b7aa") if is_day else (Color("#989e9a") if is_dawn else Color("#151c24"))
	var roof_col: Color = Color("#737d79") if is_day else (Color("#5a686b") if is_dawn else Color("#0f151d"))
	canvas.draw_rect(Rect2(28.0, 86.0, 186.0, 128.0), wall_col)
	canvas.draw_rect(Rect2(22.0, 74.0, 198.0, 18.0), roof_col)
	# 旧遮阳棚红白褪色条纹
	for st_i in 8:
		var sx: float = 34.0 + float(st_i) * 21.5
		var awning_c: Color = (Color("#a86d60") if st_i % 2 == 0 else Color("#d2cec2")) if is_day else (
			(Color("#845c54") if st_i % 2 == 0 else Color("#aeb5b0")) if is_dawn else
			(Color("#1f242c") if st_i % 2 == 0 else Color("#161d26"))
		)
		canvas.draw_rect(Rect2(sx, 96.0, 21.5, 16.0), awning_c)
	canvas.draw_rect(Rect2(34.0, 96.0, 172.0, 16.0), INK if not is_night else Color("#2b3a47", 0.55), false, 1.2)
	canvas.draw_rect(Rect2(28.0, 86.0, 186.0, 128.0), INK if not is_night else Color("#2b3a47", 0.55), false, 1.5)
	# 小卖部橱窗与拉门（白天可见微陈列，夜晚闭店暗蓝）
	canvas.draw_rect(Rect2(44.0, 126.0, 86.0, 56.0), Color("#7d8b88") if is_day else (Color("#5e7075") if is_dawn else Color("#111b24")))
	canvas.draw_rect(Rect2(44.0, 126.0, 86.0, 56.0), INK, false, 1.3)
	canvas.draw_line(Vector2(48.0, 154.0), Vector2(126.0, 154.0), Color(0.18, 0.22, 0.24, 0.45), 1.4)
	canvas.draw_rect(Rect2(142.0, 134.0, 56.0, 80.0), Color("#6a7370") if is_day else (Color("#505c5e") if is_dawn else Color("#0e151d")))
	canvas.draw_rect(Rect2(142.0, 134.0, 56.0, 80.0), INK, false, 1.3)
	for sl_y in range(144, 212, 10):
		canvas.draw_line(Vector2(144.0, float(sl_y)), Vector2(196.0, float(sl_y)), Color(0.08, 0.10, 0.12, 0.35), 1.0)

	# 左侧回老宅路口石板与指示箭头 (106, 444)
	var path_col: Color = Color("#abaeb0") if is_day else (Color("#8f9a9c") if is_dawn else Color("#19212a"))
	canvas.draw_rect(Rect2(44.0, 434.0, 124.0, 34.0), path_col)
	canvas.draw_rect(Rect2(44.0, 434.0, 124.0, 34.0), Color(GOLD_DIM, 0.55) if not is_night else Color("#4a6073", 0.55), false, 1.4)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(82.0, 451.0), Vector2(98.0, 442.0), Vector2(98.0, 447.0),
		Vector2(124.0, 447.0), Vector2(124.0, 455.0), Vector2(98.0, 455.0), Vector2(98.0, 460.0),
	]), Color(GOLD, 0.80))

	# 矮砖墙拐角 + Route A 墙后破帆布包与露出的半把扳手 (286, 314)
	var wall_corner := Rect2(246.0, 294.0, 26.0, 58.0)
	var brick_col: Color = Color("#8f786a") if is_day else (Color("#76685f") if is_dawn else Color("#1e2329"))
	canvas.draw_rect(wall_corner, brick_col)
	canvas.draw_rect(wall_corner, INK if not is_night else Color("#43586b", 0.55), false, 1.4)

	var bag_c := Vector2(286.0, 314.0)
	var bag_lit: bool = is_day or is_dawn or ((lit_mask & 1) != 0) or route_a_peek or _in_lantern(bag_c, lantern_pos, show_lantern)
	if route_a_peek:
		var halo: float = 0.24 + 0.10 * sin(elapsed * 4.2)
		canvas.draw_circle(bag_c, 28.0, Color(0.95, 0.76, 0.40, halo))
		canvas.draw_arc(bag_c, 22.0 + sin(elapsed * 3.8) * 2.0, 0.0, TAU, 24, Color(GOLD, 0.82), 1.6, true)

	# 破帆布包本体
	var bag_col: Color = Color("#877e69") if bag_lit else Color("#282c2d")
	var bag_poly := PackedVector2Array([
		bag_c + Vector2(-13.0, -7.0),
		bag_c + Vector2(10.0, -9.0),
		bag_c + Vector2(14.0, 8.0),
		bag_c + Vector2(-11.0, 10.0),
	])
	canvas.draw_colored_polygon(bag_poly, bag_col)
	canvas.draw_polyline(bag_poly, INK_DARK if bag_lit else Color("#4d6275", 0.65), 1.3, true)
	# 帆布撕裂口缝隙
	canvas.draw_line(bag_c + Vector2(-4.0, -2.0), bag_c + Vector2(7.0, 3.0), Color("#181c1e"), 1.6)
	# 从破口露出半把金属扳手（高亮冷银）
	var wrench_col: Color = Color("#b8c4c9") if (bag_lit or route_a_peek) else Color("#526473")
	canvas.draw_line(bag_c + Vector2(4.0, -1.0), bag_c + Vector2(18.0, -11.0), wrench_col, 3.4, true)
	canvas.draw_arc(bag_c + Vector2(19.0, -12.0), 4.5, -PI * 0.6, PI * 0.75, 10, wrench_col, 2.2, true)


# ------------------------------------------------------------------ 游乐场铁围栏（含 480,448 缺失两根栏杆的自然入口缺口）
static func _draw_playground_fence(canvas: CanvasItem, elapsed: float, time_mode: String, lit_mask: int, lamp_cascade_t: float = 10.0) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	var rail_col: Color = Color("#6a706b") if is_day else (Color("#556163") if is_dawn else Color("#2a3744"))
	var rim_col: Color = Color("#8c948d") if is_day else (Color("#738285") if is_dawn else Color("#4f687d", 0.58))
	var rust_col: Color = Color("#966144") if is_day else (Color("#7a5440") if is_dawn else Color("#3b2820"))

	# 北侧铁围栏 (x=240..1224, y=130)
	canvas.draw_line(Vector2(240.0, 130.0), Vector2(1224.0, 130.0), rim_col, 2.4)
	canvas.draw_line(Vector2(240.0, 146.0), Vector2(1224.0, 146.0), rail_col, 1.8)
	for fx in range(240, 1228, 22):
		var col_p: Color = rust_col if (fx % 66 == 0) else rail_col
		canvas.draw_line(Vector2(float(fx), 124.0), Vector2(float(fx), 152.0), col_p, 2.0)

	# 西侧铁围栏 (x=240, y=130..448)
	canvas.draw_line(Vector2(240.0, 130.0), Vector2(240.0, 448.0), rim_col, 2.6)
	for fy in range(148, 448, 24):
		canvas.draw_circle(Vector2(240.0, float(fy)), 2.2, rust_col if fy % 72 == 0 else rail_col)

	# 南侧铁围栏 (x=240..444 及 x=516..1232, y=448)，在 (480, 448) 缺失两根栏杆形成自然缺口
	canvas.draw_line(Vector2(240.0, 448.0), Vector2(444.0, 448.0), rim_col, 2.6)
	canvas.draw_line(Vector2(240.0, 434.0), Vector2(444.0, 434.0), rail_col, 1.8)
	for fx in range(244, 446, 20):
		canvas.draw_line(Vector2(float(fx), 426.0), Vector2(float(fx), 452.0), rust_col if fx % 60 == 0 else rail_col, 2.0)

	# 缺口处的磨损泥径与折断铁桩残端 (444..516)
	var gap_dirt_col: Color = Color("#adb2a4") if is_day else (Color("#929b94") if is_dawn else Color("#121820"))
	canvas.draw_rect(Rect2(448.0, 432.0, 64.0, 32.0), gap_dirt_col)
	canvas.draw_line(Vector2(444.0, 426.0), Vector2(452.0, 442.0), rust_col, 2.6) # 弯折残端
	canvas.draw_line(Vector2(516.0, 426.0), Vector2(510.0, 440.0), rust_col, 2.6)

	canvas.draw_line(Vector2(516.0, 448.0), Vector2(1232.0, 448.0), rim_col, 2.6)
	canvas.draw_line(Vector2(516.0, 434.0), Vector2(1232.0, 434.0), rail_col, 1.8)
	for fx in range(520, 1234, 20):
		canvas.draw_line(Vector2(float(fx), 426.0), Vector2(float(fx), 452.0), rust_col if fx % 80 == 0 else rail_col, 2.0)

	# 沿围栏底座的微风晃动枯草簇（强化废弃游乐场年代感）
	var dry_col: Color = Color("#9aa38a", 0.72) if is_day else (Color("#788679", 0.58) if is_dawn else Color("#1a2521", 0.42 if lit_mask != 0 else 0.18))
	var fence_grass_xs: Array[float] = [282.0, 396.0, 568.0, 712.0, 892.0, 1024.0, 1146.0]
	for gi in fence_grass_xs.size():
		var gx: float = fence_grass_xs[gi]
		var bend: float = sin(elapsed * 1.9 + float(gi) * 1.4) * 2.2
		canvas.draw_line(Vector2(gx, 450.0), Vector2(gx - 3.0 + bend * 0.7, 441.0), dry_col, 1.3, true)
		canvas.draw_line(Vector2(gx + 3.0, 450.0), Vector2(gx + 5.0 + bend, 440.0), dry_col, 1.2, true)

	# 亮灯时在对应区段围栏顶边加暖金高光（与多米诺亮灯同步）
	if is_night and lit_mask != 0:
		for li in 4:
			var intensity: float = _lamp_cascade_intensity(li, lit_mask, lamp_cascade_t)
			if intensity > 0.05:
				var lx: float = LAMP_BASES[li].x
				canvas.draw_line(Vector2(maxf(240.0, lx - 90.0), 130.0), Vector2(minf(1220.0, lx + 90.0), 130.0), Color(GOLD, 0.34 * intensity), 2.0)


# ------------------------------------------------------------------ 褪色黄红旧滑梯 (x=460, y=170)
static func _draw_slide(canvas: CanvasItem, time_mode: String, lit_mask: int, lantern_pos: Vector2, show_lantern: bool) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")
	var base := Vector2(460.0, 170.0)
	var lit_near: bool = ((lit_mask & 1) != 0) or ((lit_mask & 2) != 0) or _in_lantern(base + Vector2(12.0, 18.0), lantern_pos, show_lantern)
	var yellow_c: Color = Color("#d4b96e") if is_day else (Color("#b89e5a") if is_dawn else (Color("#826937") if lit_near else Color("#1c2024")))
	var red_c: Color = Color("#bf7767") if is_day else (Color("#9e6054") if is_dawn else (Color("#693b34") if lit_near else Color("#1c1a1e")))
	var metal_c: Color = Color("#737d7a") if is_day else (Color("#5e6a6a") if is_dawn else (Color("#495459") if lit_near else Color("#283542")))

	ProceduralArt.draw_ground_shadow(canvas, base + Vector2(18.0, 44.0), 46.0, 0.22 if not is_night else 0.36)

	# 爬梯
	canvas.draw_line(base + Vector2(-34.0, 44.0), base + Vector2(-14.0, -4.0), metal_c, 3.0)
	canvas.draw_line(base + Vector2(-22.0, 44.0), base + Vector2(-2.0, -4.0), metal_c, 3.0)
	for step_i in 4:
		var t: float = float(step_i + 1) * 0.20
		var p1: Vector2 = (base + Vector2(-34.0, 44.0)).lerp(base + Vector2(-14.0, -4.0), t)
		var p2: Vector2 = (base + Vector2(-22.0, 44.0)).lerp(base + Vector2(-2.0, -4.0), t)
		canvas.draw_line(p1, p2, red_c, 2.2)

	# 顶台
	canvas.draw_rect(Rect2(base.x - 16.0, base.y - 8.0, 26.0, 12.0), red_c)
	# 黄色斜滑道与红色护栏
	var chute := PackedVector2Array([
		base + Vector2(6.0, -4.0),
		base + Vector2(22.0, -4.0),
		base + Vector2(64.0, 42.0),
		base + Vector2(44.0, 44.0),
	])
	canvas.draw_colored_polygon(chute, yellow_c)
	canvas.draw_line(base + Vector2(6.0, -4.0), base + Vector2(44.0, 44.0), red_c, 3.2)
	canvas.draw_line(base + Vector2(22.0, -4.0), base + Vector2(64.0, 42.0), red_c, 3.2)
	if is_night and not lit_near:
		# 暗夜月光顶边微轮廓
		canvas.draw_line(base + Vector2(-16.0, -8.0), base + Vector2(22.0, -4.0), Color("#58748c", 0.42), 1.3)


# ------------------------------------------------------------------ 中央秋千架（锈蚀铁链 + 明显松动螺丝）(x=630, y=224)
static func _draw_swing_set(canvas: CanvasItem, elapsed: float, time_mode: String, lit_mask: int, lantern_pos: Vector2, show_lantern: bool) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")
	var c := Vector2(630.0, 224.0)
	var lit_swing: bool = ((lit_mask & 2) != 0) or _in_lantern(c, lantern_pos, show_lantern)
	var frame_c: Color = Color("#768582") if is_day else (Color("#5e6d6c") if is_dawn else (Color("#556166") if lit_swing else Color("#24313d")))
	var rust_c: Color = Color("#965539") if is_day else (Color("#7d4932") if is_dawn else (Color("#78442a") if lit_swing else Color("#2b221e")))
	var plank_c: Color = Color("#9a856b") if is_day else (Color("#7d6c58") if is_dawn else (Color("#735b43") if lit_swing else Color("#211f1e")))

	ProceduralArt.draw_ground_shadow(canvas, c + Vector2(0.0, 32.0), 56.0, 0.24 if not is_night else 0.40)

	# A 型支架与横梁
	var top_l := Vector2(c.x - 48.0, c.y - 52.0)
	var top_r := Vector2(c.x + 48.0, c.y - 52.0)
	canvas.draw_line(top_l, Vector2(c.x - 62.0, c.y + 30.0), frame_c, 4.0)
	canvas.draw_line(top_l, Vector2(c.x - 34.0, c.y + 30.0), frame_c, 3.6)
	canvas.draw_line(top_r, Vector2(c.x + 34.0, c.y + 30.0), frame_c, 3.6)
	canvas.draw_line(top_r, Vector2(c.x + 62.0, c.y + 30.0), frame_c, 4.0)
	canvas.draw_line(top_l - Vector2(6.0, 0.0), top_r + Vector2(6.0, 0.0), frame_c, 4.6)

	# 暗夜未开灯时的月光横梁微边
	if is_night and not lit_swing:
		canvas.draw_line(top_l, top_r, Color("#607e96", 0.45), 1.4)

	# 锈蚀链条与微晃木板
	var sway: float = sin(elapsed * 1.45) * 2.4
	var chain_l_top := Vector2(c.x - 20.0, c.y - 52.0)
	var chain_r_top := Vector2(c.x + 20.0, c.y - 52.0)
	var seat_l := Vector2(c.x - 20.0 + sway, c.y + 8.0)
	var seat_r := Vector2(c.x + 20.0 + sway, c.y + 8.0)

	# 链环锈点
	canvas.draw_line(chain_l_top, seat_l, rust_c, 2.4)
	canvas.draw_line(chain_r_top, seat_r, rust_c, 2.4)
	for ri in 4:
		var rt: float = 0.2 + float(ri) * 0.22
		canvas.draw_circle(chain_l_top.lerp(seat_l, rt), 2.3, rust_c)
		canvas.draw_circle(chain_r_top.lerp(seat_r, rt), 2.3, rust_c)

	# 木座板
	var seat := Rect2(seat_l.x - 8.0, seat_l.y, 56.0, 9.0)
	canvas.draw_rect(seat, plank_c)
	canvas.draw_rect(seat, INK_DARK if not is_night else Color("#11161a"), false, 1.3)

	# 明显半松动的银色螺丝（位于右端支架节点，白天与亮灯夜晚清晰反光）
	var screw_pt := Vector2(seat.end.x - 5.0, seat.position.y + 4.0)
	var screw_vis: bool = is_day or is_dawn or lit_swing
	if screw_vis:
		# 拧出一半的螺杆与螺帽
		canvas.draw_line(screw_pt, screw_pt + Vector2(7.0, -3.5), Color("#cfd9dc"), 2.4, true)
		canvas.draw_circle(screw_pt + Vector2(8.0, -4.0), 3.0, Color("#eef5f7"))
		canvas.draw_circle(screw_pt + Vector2(8.0, -4.0), 3.0, INK, false, 0.9)
		# 白天/亮灯细微反光十字
		var glint_a: float = 0.45 + 0.35 * sin(elapsed * 4.0)
		canvas.draw_line(screw_pt + Vector2(5.0, -7.0), screw_pt + Vector2(11.0, -1.0), Color(1.0, 0.98, 0.90, glint_a), 1.1)


# ------------------------------------------------------------------ 废弃旧旋转木马残亭（锈蚀铁皮伞檐细节，位于北侧空地 x=734..846, y=144..210）
static func _draw_rusted_carousel_eaves(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	lamp_cascade_t: float,
	lantern_pos: Vector2,
	show_lantern: bool
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")
	var c := Vector2(790.0, 198.0)
	var lit_f: float = maxf(_lamp_cascade_intensity(1, lit_mask, lamp_cascade_t), _lamp_cascade_intensity(2, lit_mask, lamp_cascade_t))
	var lit_near: bool = (lit_f > 0.20) or _in_lantern(c, lantern_pos, show_lantern)

	var base_col: Color = Color("#8f948c") if is_day else (Color("#717c7a") if is_dawn else (Color("#3b4145") if lit_near else Color("#121820")))
	var pole_col: Color = Color("#747d7a") if is_day else (Color("#5e6a6a") if is_dawn else (Color("#4c5559") if lit_near else Color("#1c2630")))
	var rust_col: Color = Color("#965d42") if is_day else (Color("#784d39") if is_dawn else (Color("#5c3a2a") if lit_near else Color("#241d1b")))
	var canopy_a: Color = Color("#9eb2ac") if is_day else (Color("#7f938f") if is_dawn else (Color("#495957") if lit_near else Color("#172028")))
	var canopy_b: Color = Color("#c8b68c") if is_day else (Color("#a39470") if is_dawn else (Color("#695b3f") if lit_near else Color("#1d2329")))

	ProceduralArt.draw_ground_shadow(canvas, c + Vector2(0.0, 12.0), 48.0, 0.20 if not is_night else 0.34)

	# 底座圆盘（椭圆透视）
	canvas.draw_set_transform(c + Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.32))
	canvas.draw_circle(Vector2.ZERO, 44.0, base_col)
	canvas.draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 24, INK if not is_night else Color("#3b4d5e", 0.50), 1.4, true)
	canvas.draw_set_transform(Vector2.ZERO)

	# 中央主柱与三根生锈细杆
	var roof_y: float = c.y - 36.0
	canvas.draw_line(Vector2(c.x, c.y + 6.0), Vector2(c.x, roof_y), pole_col, 4.4)
	for pi in [-28.0, -10.0, 26.0]:
		var px: float = c.x + float(pi)
		canvas.draw_line(Vector2(px, c.y + 4.0), Vector2(px, roof_y + 4.0), rust_col if pi < 0.0 else pole_col, 1.8)
		# 褪色残旧小木马微剪影
		var my: float = c.y - 10.0 + (3.0 if pi == -10.0 else 0.0)
		canvas.draw_rect(Rect2(px - 6.0, my - 4.0, 12.0, 7.0), canopy_b.darkened(0.18))

	# 锈蚀锥形八瓣木马棚顶与波浪形锈檐（eaves）
	var apex := Vector2(c.x, roof_y - 24.0)
	var panels: int = 6
	for si in panels:
		var t0: float = -1.0 + 2.0 * (float(si) / float(panels))
		var t1: float = -1.0 + 2.0 * (float(si + 1) / float(panels))
		var p_left := Vector2(c.x + t0 * 50.0, roof_y + 3.0)
		var p_right := Vector2(c.x + t1 * 50.0, roof_y + 3.0)
		var p_col: Color = canopy_a if (si % 2 == 0) else canopy_b
		canvas.draw_colored_polygon(PackedVector2Array([apex, p_left, p_right]), p_col)
		canvas.draw_line(apex, p_left, INK if not is_night else Color("#2f3e4c", 0.55), 1.0, true)
		# 锈蚀扇形波浪吊檐（带微锈迹剥落）
		var eave_mid := Vector2((p_left.x + p_right.x) * 0.5, roof_y + 9.5)
		var eave_col: Color = rust_col if (si == 1 or si == 4) else p_col.darkened(0.16)
		canvas.draw_colored_polygon(PackedVector2Array([
			p_left, p_right, Vector2(p_right.x - 1.5, roof_y + 7.5), eave_mid, Vector2(p_left.x + 1.5, roof_y + 7.5)
		]), eave_col)
		canvas.draw_line(p_left, eave_mid, INK if not is_night else Color("#364859", 0.55), 1.0, true)
		canvas.draw_line(eave_mid, p_right, INK if not is_night else Color("#364859", 0.55), 1.0, true)

	# 顶针锈尖与微微晃动的松脱铁皮边角
	canvas.draw_line(apex, apex + Vector2(0.0, -9.0), rust_col, 2.2)
	canvas.draw_circle(apex + Vector2(0.0, -9.0), 2.5, rust_col)
	var loose_sway: float = sin(elapsed * 2.3) * 1.4
	canvas.draw_line(Vector2(c.x + 44.0, roof_y + 6.0), Vector2(c.x + 48.0 + loose_sway, roof_y + 13.0), rust_col, 1.8, true)
	if is_night and not lit_near:
		canvas.draw_line(apex, Vector2(c.x - 50.0, roof_y + 3.0), Color("#58748c", 0.36), 1.1, true)
		canvas.draw_line(apex, Vector2(c.x + 50.0, roof_y + 3.0), Color("#58748c", 0.36), 1.1, true)


# ------------------------------------------------------------------ 老周白昼角落物件：旧电路书/废灯罩(434,344)、牛奶箱维修记录本(516,336)、旧童鞋铁皮玩具(342,368)
static func _draw_zhou_corner_props(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	lantern_pos: Vector2,
	show_lantern: bool
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")
	var west_lit: bool = (lit_mask & 1) != 0
	var logbook_lamp_lit: bool = ((lit_mask & 1) != 0) or ((lit_mask & 2) != 0)

	# 1) 旧电路书 + 废旧灯罩堆 (434, 344)
	var stack_c := Vector2(434.0, 344.0)
	var vis_stack: bool = is_day or is_dawn or west_lit or _in_lantern(stack_c, lantern_pos, show_lantern)
	if vis_stack:
		ProceduralArt.draw_ground_shadow(canvas, stack_c + Vector2(0.0, 12.0), 28.0, 0.22)
		# 压在废报纸下的两本旧电路手册
		canvas.draw_rect(Rect2(stack_c.x - 24.0, stack_c.y - 6.0, 26.0, 18.0), Color("#b9a882") if is_day else Color("#807358"))
		canvas.draw_rect(Rect2(stack_c.x - 24.0, stack_c.y - 6.0, 26.0, 18.0), INK, false, 1.1)
		canvas.draw_rect(Rect2(stack_c.x - 18.0, stack_c.y - 12.0, 24.0, 16.0), Color("#cbb992") if is_day else Color("#8f8164"))
		canvas.draw_rect(Rect2(stack_c.x - 18.0, stack_c.y - 12.0, 24.0, 16.0), INK, false, 1.1)
		canvas.draw_line(stack_c + Vector2(-14.0, -5.0), stack_c + Vector2(2.0, -5.0), Color("#595142"), 1.2)
		# 废旧玻璃灯罩
		canvas.draw_circle(stack_c + Vector2(14.0, 2.0), 10.0, Color("#cfd6d2", 0.72) if is_day else Color("#8c9994", 0.52))
		canvas.draw_arc(stack_c + Vector2(14.0, 2.0), 10.0, 0.0, TAU, 14, Color("#565e5c"), 1.3, true)
		canvas.draw_line(stack_c + Vector2(9.0, -4.0), stack_c + Vector2(19.0, 7.0), INK, 1.2) # 裂纹
	else:
		# 暗夜微弱轮廓
		canvas.draw_rect(Rect2(stack_c.x - 22.0, stack_c.y - 10.0, 24.0, 16.0), Color("#171e26"))
		canvas.draw_arc(stack_c + Vector2(14.0, 2.0), 9.0, 0.0, TAU, 12, Color("#334454", 0.42), 1.1)

	# 2) 牛奶箱上的磨损蓝皮维修记录本 (516, 336)
	var crate_c := Vector2(516.0, 336.0)
	var crate := Rect2(crate_c.x - 22.0, crate_c.y - 14.0, 44.0, 32.0)
	var vis_crate: bool = is_day or is_dawn or logbook_lamp_lit or _in_lantern(crate_c, lantern_pos, show_lantern)
	if vis_crate:
		ProceduralArt.draw_ground_shadow(canvas, crate_c + Vector2(0.0, 18.0), 26.0, 0.24)
		canvas.draw_rect(crate, Color("#7d8784") if is_day else Color("#4b595c"))
		canvas.draw_rect(crate, INK, false, 1.4)
		for slat_y in [crate.position.y + 10.0, crate.position.y + 20.0]:
			canvas.draw_line(Vector2(crate.position.x + 2.0, slat_y), Vector2(crate.end.x - 2.0, slat_y), Color("#3c4648"), 1.2)
		# 蓝皮维修记录本
		var book := Rect2(crate_c.x - 14.0, crate_c.y - 10.0, 28.0, 20.0)
		canvas.draw_rect(book, Color("#3a5978") if is_day else Color("#2f5073"))
		canvas.draw_rect(Rect2(book.position.x + 2.0, book.position.y + 2.0, 11.0, 16.0), Color("#ece5d2"))
		canvas.draw_rect(Rect2(book.position.x + 15.0, book.position.y + 2.0, 11.0, 16.0), Color("#e3dac4"))
		canvas.draw_rect(book, INK, false, 1.2)
		if is_day:
			# 白昼刺眼日光反光（视觉说明为何白天反光看不清字迹）
			var glare_shift: float = sin(elapsed * 1.9) * 2.5
			var glare_poly := PackedVector2Array([
				book.position + Vector2(2.0 + glare_shift, 0.0),
				book.position + Vector2(16.0 + glare_shift, 0.0),
				book.position + Vector2(26.0 + glare_shift, 20.0),
				book.position + Vector2(10.0 + glare_shift, 20.0),
			])
			canvas.draw_colored_polygon(glare_poly, Color(1.0, 1.0, 0.96, 0.78))
			var sp_pt: Vector2 = crate_c + Vector2(4.0, -5.0)
			canvas.draw_line(sp_pt + Vector2(-6.0, 0.0), sp_pt + Vector2(6.0, 0.0), Color(1.0, 1.0, 0.98, 0.92), 1.6)
			canvas.draw_line(sp_pt + Vector2(0.0, -6.0), sp_pt + Vector2(0.0, 6.0), Color(1.0, 1.0, 0.98, 0.92), 1.6)
		elif is_night and logbook_lamp_lit:
			# 夜晚借暖灯光清楚可读
			canvas.draw_circle(crate_c, 26.0, Color(0.98, 0.82, 0.45, 0.24))
			canvas.draw_line(book.position + Vector2(4.0, 6.0), book.position + Vector2(11.0, 6.0), Color("#263442"), 1.1)
			canvas.draw_line(book.position + Vector2(4.0, 10.0), book.position + Vector2(11.0, 10.0), Color("#263442"), 1.1)
			canvas.draw_line(book.position + Vector2(17.0, 6.0), book.position + Vector2(24.0, 6.0), Color("#263442"), 1.1)
			canvas.draw_line(book.position + Vector2(17.0, 10.0), book.position + Vector2(23.0, 10.0), Color("#263442"), 1.1)
			canvas.draw_rect(book, GOLD, false, 1.3)
	else:
		canvas.draw_rect(crate, Color("#151c24"))
		canvas.draw_rect(crate, Color("#344759", 0.45), false, 1.1)

	# 3) 码放整齐并捆好的一摞硬纸壳、刷得发白的小红鞋与掉漆铁皮玩具 (342, 368)
	var toy_c := Vector2(342.0, 368.0)
	var vis_toy: bool = is_day or is_dawn or west_lit or _in_lantern(toy_c, lantern_pos, show_lantern)
	if vis_toy:
		# 压平并用细麻绳捆扎好的硬纸壳垛
		canvas.draw_rect(Rect2(toy_c.x - 48.0, toy_c.y - 6.0, 22.0, 17.0), Color("#8a6f4e") if not is_night else Color("#524332"))
		canvas.draw_rect(Rect2(toy_c.x - 48.0, toy_c.y - 6.0, 22.0, 17.0), INK, false, 1.0)
		canvas.draw_line(Vector2(toy_c.x - 48.0, toy_c.y), Vector2(toy_c.x - 26.0, toy_c.y), Color("#362a1d"), 1.0)
		canvas.draw_line(Vector2(toy_c.x - 48.0, toy_c.y + 6.0), Vector2(toy_c.x - 26.0, toy_c.y + 6.0), Color("#362a1d"), 1.0)
		canvas.draw_line(Vector2(toy_c.x - 37.0, toy_c.y - 6.0), Vector2(toy_c.x - 37.0, toy_c.y + 11.0), Color("#d6cbb4"), 1.4)
		# 垫底旧报纸布角
		canvas.draw_rect(Rect2(toy_c.x - 22.0, toy_c.y - 10.0, 44.0, 22.0), Color("#b5afa0") if is_day else Color("#6e6759"))
		canvas.draw_rect(Rect2(toy_c.x - 22.0, toy_c.y - 10.0, 44.0, 22.0), INK, false, 1.0)
		# 一双刷洗干净、鞋底发白的旧小红鞋（左鞋掉了一半蝴蝶结）
		var red_shoe: Color = Color("#bf423b") if not is_night else Color("#9e3832")
		canvas.draw_rect(Rect2(toy_c.x - 16.0, toy_c.y - 6.0, 8.0, 11.0), red_shoe)
		canvas.draw_rect(Rect2(toy_c.x - 6.0, toy_c.y - 6.0, 8.0, 11.0), red_shoe)
		canvas.draw_rect(Rect2(toy_c.x - 16.0, toy_c.y + 5.0, 8.0, 3.0), Color("#f5f2ea"))
		canvas.draw_rect(Rect2(toy_c.x - 6.0, toy_c.y + 5.0, 8.0, 3.0), Color("#f5f2ea"))
		canvas.draw_circle(Vector2(toy_c.x - 12.0, toy_c.y - 4.0), 1.8, Color("#f2a7b4"))
		canvas.draw_line(Vector2(toy_c.x - 2.0, toy_c.y - 4.0), Vector2(toy_c.x, toy_c.y - 5.0), Color("#f2a7b4"), 1.3)
		# 掉漆蓝绿铁皮发条小玩具
		canvas.draw_circle(toy_c + Vector2(12.0, 1.0), 6.5, Color("#5b8c85") if is_day else Color("#3c615c"))
		canvas.draw_circle(toy_c + Vector2(12.0, 1.0), 6.5, INK, false, 1.0)
		canvas.draw_circle(toy_c + Vector2(14.0, -1.0), 2.0, Color("#c96d59")) # 掉漆红点
	else:
		canvas.draw_rect(Rect2(toy_c.x - 20.0, toy_c.y - 8.0, 40.0, 18.0), Color("#151c22"))


# ------------------------------------------------------------------ 暗夜 Route B 南围栏换位观察点 (766, 466)
static func _draw_route_b_spot(canvas: CanvasItem, elapsed: float, time_mode: String, lit_count: int, route_b_peek: bool, zhou_pos: Vector2) -> void:
	if time_mode != "night":
		return
	var pt := Vector2(766.0, 466.0)
	if lit_count == 0 or route_b_peek:
		# 路缘矮石凳/观察落脚点
		canvas.draw_rect(Rect2(pt.x - 22.0, pt.y - 8.0, 44.0, 16.0), Color("#1b2530"))
		canvas.draw_rect(Rect2(pt.x - 22.0, pt.y - 8.0, 44.0, 16.0), Color("#597894", 0.65) if not route_b_peek else GOLD, false, 1.4)
	if route_b_peek:
		var pulse_r: float = 20.0 + sin(elapsed * 4.0) * 3.0
		canvas.draw_arc(pt, pulse_r, 0.0, TAU, 24, Color(GOLD, 0.72), 1.5, true)
		# 从南围栏望向老周双手的轻柔视线虚线
		var target: Vector2 = zhou_pos + Vector2(4.0, -30.0)
		var steps: int = 8
		for si in steps:
			var t0: float = float(si) / float(steps)
			var t1: float = (float(si) + 0.45) / float(steps)
			canvas.draw_line(pt.lerp(target, t0), pt.lerp(target, t1), Color(GOLD, 0.42), 1.4, true)


# ------------------------------------------------------------------ 东侧围栏外旧电路箱 (1046, 382)
static func _draw_circuit_box(canvas: CanvasItem, elapsed: float, time_mode: String, lit_mask: int) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	var c := Vector2(1046.0, 382.0)
	# 水泥立柱
	canvas.draw_rect(Rect2(c.x - 7.0, c.y + 8.0, 14.0, 30.0), Color("#8c918b") if is_day else (Color("#6e7878") if is_dawn else Color("#1e2730")))
	# 金属箱体与半开铁门
	var box := Rect2(c.x - 20.0, c.y - 26.0, 40.0, 38.0)
	var box_col: Color = Color("#74807c") if is_day else (Color("#5a6969") if is_dawn else Color("#202c36"))
	canvas.draw_rect(box, box_col)
	canvas.draw_rect(Rect2(box.position + Vector2(4.0, 4.0), Vector2(32.0, 30.0)), Color("#2b3336") if not is_night else Color("#0e151c"))
	# 暗夜下微弱月光勾边，确保玩家即使暗夜也能一眼找到电路箱
	var rim: Color = INK if not is_night else Color("#6a8ca8", 0.72)
	canvas.draw_rect(box, rim, false, 1.6)
	# 半开的铁箱门（斜向右侧）
	var door_poly := PackedVector2Array([
		Vector2(box.end.x, box.position.y),
		Vector2(box.end.x + 14.0, box.position.y + 5.0),
		Vector2(box.end.x + 14.0, box.end.y + 5.0),
		Vector2(box.end.x, box.end.y),
	])
	canvas.draw_colored_polygon(door_poly, box_col.darkened(0.14))
	canvas.draw_polyline(door_poly, rim, 1.3, true)

	# 箱内四根带彩色绝缘胶带的断线（对应四盏路灯颜色）
	for wi in 4:
		var wx: float = box.position.x + 8.0 + float(wi) * 8.0
		var w_col: Color = LAMP_COLORS[wi]
		var on: bool = (lit_mask & (1 << wi)) != 0
		canvas.draw_line(Vector2(wx, box.position.y + 7.0), Vector2(wx, box.position.y + 18.0), w_col if (on or is_day or is_dawn) else w_col.darkened(0.45), 2.2)
		if on:
			canvas.draw_line(Vector2(wx, box.position.y + 18.0), Vector2(wx, box.position.y + 30.0), w_col, 2.2)
			canvas.draw_circle(Vector2(wx, box.position.y + 18.0), 3.0, Color(w_col.r, w_col.g, w_col.b, 0.85 + 0.15 * sin(elapsed * 5.0 + float(wi))))
		else:
			# 断开下垂的胶带线头
			canvas.draw_line(Vector2(wx, box.position.y + 22.0), Vector2(wx + 2.5, box.position.y + 30.0), w_col.darkened(0.25), 1.8)
	# 暗夜未通电时的微弱金属微光引导
	if is_night and lit_mask == 0:
		var glint: float = 0.20 + 0.14 * sin(elapsed * 2.6)
		canvas.draw_circle(c + Vector2(0.0, -6.0), 26.0, Color(0.50, 0.68, 0.84, glint * 0.35))


# ------------------------------------------------------------------ 废弃工具棚 (x=966, y=222)
static func _draw_tool_shed(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_count: int,
	shed_mirrors_taken: bool,
	shed_hairpin_taken: bool
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")
	var shed_lit: bool = is_night and lit_count >= 4

	var shed := Rect2(910.0, 174.0, 112.0, 92.0)
	var wall_col: Color = Color("#8f948c") if is_day else (Color("#737d79") if is_dawn else (Color("#4a483e") if shed_lit else Color("#121820")))
	var roof_col: Color = Color("#9ea6a1") if is_day else (Color("#7c8786") if is_dawn else (Color("#3b3e3d") if shed_lit else Color("#17202b")))

	ProceduralArt.draw_ground_shadow(canvas, Vector2(shed.get_center().x, shed.end.y + 4.0), 60.0, 0.25 if not is_night else 0.42)
	canvas.draw_rect(shed, wall_col)
	# 竖向旧木板缝
	for sx in range(922, 1018, 14):
		canvas.draw_line(Vector2(float(sx), 192.0), Vector2(float(sx), 266.0), Color(0.10, 0.12, 0.12, 0.36), 1.1)
	# 波纹铁皮屋顶
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(902.0, 192.0), Vector2(912.0, 168.0), Vector2(1020.0, 168.0), Vector2(1030.0, 192.0)
	]), roof_col)
	canvas.draw_rect(shed, INK if not is_night else (Color("#857452") if shed_lit else Color("#3c5063", 0.55)), false, 1.6)

	var door := Rect2(944.0, 206.0, 48.0, 60.0)
	if not shed_lit:
		# 白昼与暗夜未全亮时：棚门紧闭上锁
		canvas.draw_rect(door, wall_col.darkened(0.18))
		canvas.draw_rect(door, INK if not is_night else Color("#3d5266", 0.55), false, 1.4)
		canvas.draw_line(Vector2(968.0, 206.0), Vector2(968.0, 266.0), INK_DARK, 1.5)
		# 挂锁
		canvas.draw_rect(Rect2(963.0, 234.0, 10.0, 10.0), Color("#7a684a") if not is_night else Color("#384148"))
	else:
		# 四盏路灯亮起后：工具棚温暖照亮、门扇虚掩，露出镜面碎片与角落粉红旧发夹
		canvas.draw_rect(door, Color("#2b2319"))
		canvas.draw_rect(Rect2(door.position + Vector2(2.0, 2.0), door.size - Vector2(4.0, 4.0)), Color(0.95, 0.78, 0.44, 0.22))
		canvas.draw_rect(door, Color("#c7a265"), false, 1.4)
		# 门边斜靠着半截旧穿衣镜，镜面裂了两道
		var frame_m := Rect2(936.0, 211.0, 15.0, 50.0)
		canvas.draw_rect(frame_m, Color("#6b523d"))
		canvas.draw_rect(Rect2(938.0, 213.0, 11.0, 46.0), Color("#bdd4de"))
		canvas.draw_line(Vector2(938.0, 224.0), Vector2(949.0, 236.0), Color("#3c4d57"), 1.2)
		canvas.draw_line(Vector2(939.0, 246.0), Vector2(948.0, 233.0), Color("#3c4d57"), 1.1)
		canvas.draw_rect(frame_m, INK, false, 1.1)

		# 梳妆台镜面碎片（未取走时闪着清亮银白斜光）
		if not shed_mirrors_taken:
			var m1 := PackedVector2Array([
				Vector2(949.0, 224.0), Vector2(966.0, 218.0), Vector2(970.0, 252.0), Vector2(951.0, 256.0)
			])
			var m2 := PackedVector2Array([
				Vector2(966.0, 228.0), Vector2(982.0, 224.0), Vector2(980.0, 256.0), Vector2(964.0, 256.0)
			])
			canvas.draw_colored_polygon(m1, Color("#b9d4de"))
			canvas.draw_colored_polygon(m2, Color("#d4e7ee"))
			canvas.draw_polyline(m1, Color("#566d78"), 1.1, true)
			canvas.draw_polyline(m2, Color("#566d78"), 1.1, true)
			var mg: float = 0.55 + 0.35 * sin(elapsed * 3.2)
			canvas.draw_line(Vector2(953.0, 242.0), Vector2(965.0, 224.0), Color(1.0, 1.0, 1.0, mg), 2.0)
			canvas.draw_line(Vector2(969.0, 246.0), Vector2(979.0, 232.0), Color(1.0, 1.0, 1.0, mg * 0.85), 1.6)
		else:
			# 已取镜后的空木架灰尘印
			canvas.draw_rect(Rect2(950.0, 234.0, 28.0, 22.0), Color("#3c3328"), false, 1.1)

		# 棚角（右下角）孙女的粉红小发夹
		if not shed_hairpin_taken:
			var pin := Vector2(1002.0, 254.0)
			var pin_g: float = 0.22 + 0.12 * sin(elapsed * 3.8)
			canvas.draw_circle(pin, 12.0, Color(0.96, 0.62, 0.72, pin_g))
			canvas.draw_line(pin + Vector2(-6.0, 1.0), pin + Vector2(6.0, -1.0), Color("#e68aa6"), 2.8, true)
			canvas.draw_circle(pin + Vector2(-4.0, 1.0), 3.2, Color("#f2a7be"))
			canvas.draw_circle(pin + Vector2(0.0, 0.0), 2.0, Color("#fff0f5"))


# ------------------------------------------------------------------ 极东歪角 (x=1220..1452) + 锈蚀金属警示牌 (1358, 268)
static func _draw_crooked_corner_and_sign(
	canvas: CanvasItem,
	font: Font,
	elapsed: float,
	time_mode: String,
	lit_count: int,
	sign_illuminated: bool,
	sign_placed_by_zhou: bool
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	# 歪角外围斜墙与弯折隔断墙（x=1220 处形成阻挡路灯直射的死角）
	var recess_poly := PackedVector2Array([
		Vector2(1224.0, 130.0),
		Vector2(1446.0, 148.0),
		Vector2(1442.0, 434.0),
		Vector2(1232.0, 448.0),
		Vector2(1206.0, 258.0),
	])
	if is_day:
		# 白昼：墙影自然落进歪角，锈牌隐于暗灰阴影中
		canvas.draw_colored_polygon(recess_poly, Color("#989f95"))
	elif is_dawn:
		canvas.draw_colored_polygon(recess_poly, Color("#889490"))
	else:
		canvas.draw_colored_polygon(recess_poly, Color("#05070b"))

	# 歪折隔断墙体 (x=1224 -> 1206 -> 1232，中部留有低矮转角折光缝隙)
	var wall_col: Color = Color("#7e827b") if is_day else (Color("#65706e") if is_dawn else Color("#18202a"))
	var wall_edge: Color = INK if not is_night else Color("#3c5064", 0.55)
	var upper_wall := PackedVector2Array([
		Vector2(1218.0, 130.0), Vector2(1232.0, 130.0),
		Vector2(1216.0, 276.0), Vector2(1202.0, 276.0),
	])
	var lower_wall := PackedVector2Array([
		Vector2(1210.0, 358.0), Vector2(1224.0, 358.0),
		Vector2(1238.0, 448.0), Vector2(1224.0, 448.0),
	])
	canvas.draw_colored_polygon(upper_wall, wall_col)
	canvas.draw_polyline(upper_wall, wall_edge, 1.5, true)
	canvas.draw_colored_polygon(lower_wall, wall_col)
	canvas.draw_polyline(lower_wall, wall_edge, 1.5, true)
	# 东外侧围墙
	canvas.draw_polyline(PackedVector2Array([
		Vector2(1224.0, 130.0), Vector2(1446.0, 148.0), Vector2(1442.0, 434.0), Vector2(1232.0, 448.0),
	]), wall_edge, 2.2)

	# 锈蚀金属警示牌 (1358, 268) — 白昼已肉眼可见，隐没在灰暗墙影中；夜晚被镜片折光照亮后清晰显现
	var sign_c := Vector2(1358.0, 268.0)
	if not sign_placed_by_zhou:
		var plate := Rect2(sign_c.x - 32.0, sign_c.y - 24.0, 64.0, 46.0)
		# 立柱
		canvas.draw_rect(Rect2(sign_c.x - 3.0, sign_c.y + 20.0, 6.0, 28.0), Color("#594f47") if not is_night else (Color("#695240") if sign_illuminated else Color("#161b20")))
		if is_day or is_dawn:
			# 褪色暗灰锈蚀铁牌（无亮金光晕，自然融入墙影）
			canvas.draw_rect(plate, Color("#6e675e"))
			canvas.draw_rect(Rect2(plate.position + Vector2(2.0, 2.0), Vector2(22.0, 14.0)), Color("#5c4438", 0.55))
			canvas.draw_rect(Rect2(plate.end - Vector2(24.0, 16.0), Vector2(22.0, 14.0)), Color("#5a4134", 0.62))
			canvas.draw_rect(plate, Color("#46423d"), false, 1.5)
			canvas.draw_line(plate.position + Vector2(8.0, 14.0), plate.position + Vector2(54.0, 14.0), Color("#4f4840"), 1.6)
			canvas.draw_line(plate.position + Vector2(12.0, 25.0), plate.position + Vector2(50.0, 25.0), Color("#4f4840"), 1.4)
			canvas.draw_line(plate.position + Vector2(16.0, 35.0), plate.position + Vector2(46.0, 35.0), Color("#4f4840"), 1.2)
		elif sign_illuminated:
			# 被东街路灯经镜面折光照亮：清晰浮现的锈蚀警示铭牌
			canvas.draw_rect(plate, Color("#967b62"))
			canvas.draw_rect(Rect2(plate.position + Vector2(2.0, 2.0), Vector2(18.0, 12.0)), Color("#6e432e", 0.68))
			canvas.draw_rect(Rect2(plate.end - Vector2(20.0, 14.0), Vector2(18.0, 12.0)), Color("#6e432e", 0.72))
			canvas.draw_rect(plate, GOLD, false, 1.8)
			canvas.draw_string(font, plate.position + Vector2(9.0, 18.0), "危险停用", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#241b15"))
			canvas.draw_line(plate.position + Vector2(8.0, 26.0), plate.position + Vector2(54.0, 26.0), Color("#3b2c22"), 1.5)
			canvas.draw_line(plate.position + Vector2(12.0, 34.0), plate.position + Vector2(50.0, 34.0), Color("#3b2c22"), 1.3)
			# 四角锈孔
			for corner in [
				plate.position + Vector2(5.0, 5.0),
				Vector2(plate.end.x - 5.0, plate.position.y + 5.0),
				Vector2(plate.position.x + 5.0, plate.end.y - 5.0),
				plate.end - Vector2(5.0, 5.0),
			]:
				canvas.draw_circle(corner, 1.8, Color("#2c2019"))
		else:
			# 夜晚未被折光照亮：深藏暗影，仅四灯全亮后显出极淡轮廓
			var dim_a: float = 0.55 if lit_count >= 4 else 0.24
			canvas.draw_rect(plate, Color(0.11, 0.12, 0.14, dim_a))
			canvas.draw_rect(plate, Color(0.28, 0.34, 0.40, dim_a * 0.8), false, 1.2)
	else:
		# 结局 B 已被老周搬到脚边，歪角只剩空铁架残影
		canvas.draw_rect(Rect2(sign_c.x - 3.0, sign_c.y + 20.0, 6.0, 28.0), Color("#1d232a"))
		canvas.draw_rect(Rect2(sign_c.x - 30.0, sign_c.y - 22.0, 60.0, 42.0), Color("#2a3540", 0.30), false, 1.1)

	# 夜晚极东歪角的硬墙暗影罩（即使四盏路灯全亮，歪角仍保持深暗阴影，直到 sign_illuminated）
	if is_night and not sign_illuminated:
		var hard_shadow := PackedVector2Array([
			Vector2(1224.0, 130.0),
			Vector2(1450.0, 146.0),
			Vector2(1446.0, 440.0),
			Vector2(1232.0, 448.0),
			Vector2(1206.0, 258.0),
		])
		canvas.draw_colored_polygon(hard_shadow, Color(0.02, 0.03, 0.05, 0.72))

	# 镜片折光光束（东街路灯 1140,108 -> 转角镜片 1216,336 -> 锈蚀警示牌 1358,268）
	if is_night and sign_illuminated:
		var mirror_pt := Vector2(1216.0, 336.0)
		var lamp3_head: Vector2 = LAMP_HEADS[3]
		var shimmer: float = 0.82 + 0.14 * sin(elapsed * 3.6)
		# 第一段入射光束
		canvas.draw_line(lamp3_head, mirror_pt, Color(0.98, 0.86, 0.54, 0.24 * shimmer), 12.0, true)
		canvas.draw_line(lamp3_head, mirror_pt, Color(1.0, 0.94, 0.72, 0.54 * shimmer), 3.0, true)
		# 支在转角缝隙的反光镜片
		canvas.draw_line(mirror_pt + Vector2(-8.0, 10.0), mirror_pt + Vector2(10.0, -8.0), Color("#d8eff7"), 4.2, true)
		canvas.draw_circle(mirror_pt, 9.0, Color(1.0, 0.94, 0.70, 0.45 * shimmer))
		# 第二段折射光束射入歪角
		var reflect_cone := PackedVector2Array([
			mirror_pt + Vector2(-4.0, -5.0),
			mirror_pt + Vector2(6.0, 6.0),
			sign_c + Vector2(36.0, 30.0),
			sign_c + Vector2(-28.0, -34.0),
		])
		canvas.draw_colored_polygon(reflect_cone, Color(0.98, 0.85, 0.48, 0.20 * shimmer))
		canvas.draw_line(mirror_pt, sign_c, Color(1.0, 0.95, 0.76, 0.56 * shimmer), 3.2, true)


# ------------------------------------------------------------------ 结局 A 清晨施工围挡与新立警示牌（含四颗新拧紧的银色螺丝）
static func _draw_ending_a_barricades(canvas: CanvasItem, font: Font, elapsed: float) -> void:
	# 三段黄黑施工护栏围住游乐场南口
	var segs: Array[Rect2] = [
		Rect2(278.0, 440.0, 96.0, 18.0),
		Rect2(414.0, 438.0, 140.0, 20.0),
		Rect2(620.0, 440.0, 118.0, 18.0),
	]
	for si in segs.size():
		var r: Rect2 = segs[si]
		# 金属支架脚
		canvas.draw_line(Vector2(r.position.x + 10.0, r.position.y), Vector2(r.position.x + 6.0, r.end.y + 12.0), Color("#4d5659"), 3.2)
		canvas.draw_line(Vector2(r.end.x - 10.0, r.position.y), Vector2(r.end.x - 6.0, r.end.y + 12.0), Color("#4d5659"), 3.2)
		canvas.draw_rect(r, Color("#d9b44a"))
		var stripe_w: float = 16.0
		var sx: float = r.position.x
		var idx: int = 0
		while sx < r.end.x - 2.0:
			if idx % 2 == 1:
				var sw: float = minf(stripe_w, r.end.x - sx)
				canvas.draw_rect(Rect2(sx, r.position.y, sw, r.size.y), Color("#262a2c"))
			sx += stripe_w
			idx += 1
		# 围挡边角细微剥落漆片与旧擦痕
		var flake_col: Color = Color("#706458", 0.65)
		canvas.draw_rect(Rect2(r.position.x + 12.0, r.position.y + 2.0, 5.0, 3.0), flake_col)
		canvas.draw_rect(Rect2(r.position.x + r.size.x * 0.56, r.end.y - 5.0, 7.0, 3.5), flake_col)
		canvas.draw_rect(Rect2(r.end.x - 22.0, r.position.y + 4.0, 4.0, 4.0), Color("#8c5e42", 0.55))
		canvas.draw_line(
			Vector2(r.position.x + 28.0, r.position.y + 5.0),
			Vector2(r.position.x + 42.0, r.end.y - 4.0),
			Color("#dfd6c0", 0.32), 1.0, true
		)
		canvas.draw_rect(r, INK, false, 1.5)

	# 中央新立的整洁提示牌：「设施老化，请勿靠近」+ 四颗刚拧紧的银亮螺丝
	var board := Rect2(416.0, 396.0, 136.0, 40.0)
	canvas.draw_rect(Rect2(board.position + Vector2(3.0, 4.0), board.size), Color(0.08, 0.12, 0.14, 0.25))
	canvas.draw_rect(board, Color("#eef2ef"))
	canvas.draw_rect(Rect2(board.position + Vector2(3.0, 3.0), board.size - Vector2(6.0, 6.0)), Color("#3c6478"), false, 1.6)
	canvas.draw_rect(board, Color("#3e484a"), false, 1.6)
	canvas.draw_string(font, Vector2(board.position.x + 14.0, board.position.y + 25.0), "设施老化，请勿靠近", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#1f2d33"))

	# 四颗新鲜拧紧的银色十字螺丝（带轻柔晨光闪烁）
	var sparkle: float = 0.55 + 0.40 * sin(elapsed * 3.8)
	var screws: Array[Vector2] = [
		board.position + Vector2(8.0, 8.0),
		Vector2(board.end.x - 8.0, board.position.y + 8.0),
		Vector2(board.position.x + 8.0, board.end.y - 8.0),
		board.end - Vector2(8.0, 8.0),
	]
	for sci in screws.size():
		var sp: Vector2 = screws[sci]
		canvas.draw_circle(sp, 3.3, Color("#e4eef0"))
		canvas.draw_circle(sp, 3.3, Color("#566366"), false, 0.9)
		canvas.draw_line(sp + Vector2(-2.0, 0.0), sp + Vector2(2.0, 0.0), Color("#637073"), 0.9)
		canvas.draw_line(sp + Vector2(0.0, -2.0), sp + Vector2(0.0, 2.0), Color("#637073"), 0.9)
		if sci == 1 or sci == 3:
			canvas.draw_line(sp + Vector2(-4.0, -4.0), sp + Vector2(4.0, 4.0), Color(1.0, 1.0, 1.0, sparkle * 0.75), 1.0)


# ------------------------------------------------------------------ 四盏路灯本体（白昼碎罩外露电线 / 暗夜自西向东多米诺闪烁点亮+光锥+飞蛾）
static func _draw_streetlamps_structure_and_cones(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	lamp_cascade_t: float = 10.0
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	for li in 4:
		var base: Vector2 = LAMP_BASES[li]
		var head: Vector2 = LAMP_HEADS[li]
		var tint: Color = LAMP_COLORS[li]
		var cascade_i: float = 1.0 if is_dawn else _lamp_cascade_intensity(li, lit_mask, lamp_cascade_t)
		var is_lit: bool = cascade_i > 0.04

		var pole_col: Color = Color("#5d6664") if is_day else (Color("#505c5f") if is_dawn else (Color("#495359") if is_lit else Color("#1c2630")))
		# 灯柱与底座
		canvas.draw_rect(Rect2(base.x - 6.0, base.y - 6.0, 12.0, 8.0), pole_col.darkened(0.18))
		canvas.draw_line(base, head + Vector2(0.0, 6.0), pole_col, 4.6)
		# 弯曲灯臂
		canvas.draw_line(head + Vector2(0.0, 6.0), head + Vector2(10.0, 0.0), pole_col, 3.2)

		var bulb := head + Vector2(12.0, 4.0)
		if is_day:
			# 白昼：碎裂灯罩 + 垂落外露的彩色电线
			canvas.draw_colored_polygon(PackedVector2Array([
				bulb + Vector2(-9.0, -5.0),
				bulb + Vector2(9.0, -5.0),
				bulb + Vector2(12.0, 3.0),
				bulb + Vector2(4.0, 6.0),
				bulb + Vector2(-3.0, 1.0),
				bulb + Vector2(-11.0, 5.0),
			]), Color("#8a9492"))
			canvas.draw_circle(bulb + Vector2(0.0, 3.0), 4.2, Color("#dce2de"))
			# 外露垂落电线
			canvas.draw_polyline(PackedVector2Array([
				bulb + Vector2(-2.0, 8.0),
				bulb + Vector2(-8.0, 22.0),
				bulb + Vector2(-3.0, 36.0),
			]), tint.darkened(0.12), 1.6, true)
			canvas.draw_polyline(PackedVector2Array([
				bulb + Vector2(3.0, 7.0),
				bulb + Vector2(7.0, 18.0),
				bulb + Vector2(2.0, 28.0),
			]), Color("#363c3e"), 1.3, true)
		else:
			# 灯帽
			canvas.draw_colored_polygon(PackedVector2Array([
				bulb + Vector2(-10.0, -5.0),
				bulb + Vector2(10.0, -5.0),
				bulb + Vector2(13.0, 2.0),
				bulb + Vector2(-13.0, 2.0),
			]), Color("#475154") if is_lit else Color("#23303d"))
			if is_night and not is_lit:
				# 暗夜未点亮：月光勾边
				canvas.draw_line(bulb + Vector2(-10.0, -5.0), bulb + Vector2(10.0, -5.0), Color("#5c7a94", 0.55), 1.3)
				canvas.draw_circle(bulb + Vector2(0.0, 4.0), 4.0, Color("#1b232b"))
			else:
				# 点亮：柔化多层暖金光锥 + 灯芯 + 环绕飞蛾（按 cascade_i 呈现双闪稳亮过程）
				var warm_glow: Color = Color("#f6cf78").lerp(tint, 0.32)
				var pool: Vector2 = LAMP_POOL_CENTERS[li]
				var r_x_edge: float = minf(1214.0, pool.x + 86.0) if li == 3 else pool.x + 92.0
				var outer_cone := PackedVector2Array([
					bulb + Vector2(-8.0, 4.0),
					bulb + Vector2(8.0, 4.0),
					Vector2(r_x_edge, pool.y + 30.0),
					Vector2(pool.x - 92.0, pool.y + 30.0),
				])
				var inner_cone := PackedVector2Array([
					bulb + Vector2(-5.0, 4.0),
					bulb + Vector2(5.0, 4.0),
					Vector2(minf(1212.0, pool.x + 54.0) if li == 3 else pool.x + 56.0, pool.y + 18.0),
					Vector2(pool.x - 56.0, pool.y + 18.0),
				])
				canvas.draw_colored_polygon(outer_cone, Color(warm_glow.r, warm_glow.g, warm_glow.b, (0.06 if is_night else 0.04) * cascade_i))
				canvas.draw_colored_polygon(inner_cone, Color(1.0, 0.90, 0.60, (0.07 if is_night else 0.04) * cascade_i))
				_draw_soft_radial_glow(canvas, bulb + Vector2(0.0, 4.0), 34.0 * (0.75 + 0.25 * cascade_i), warm_glow, (0.42 if is_night else 0.28) * cascade_i, 8)
				canvas.draw_circle(bulb + Vector2(0.0, 4.0), 5.0, Color(1.0, 0.96, 0.85, clampf(cascade_i * 1.15, 0.0, 1.0)))
				# 荧光灯初次启辉多米诺闪亮：暖金星芒 + 爆发火花粒子 + 瞬时脉冲环
				if is_night and lamp_cascade_t < 2.4:
					var lt: float = lamp_cascade_t - float(li) * 0.16
					var bulb_c: Vector2 = bulb + Vector2(0.0, 4.0)
					if lt >= 0.0 and lt < 0.32 and cascade_i > 0.45:
						var star_r: float = (14.0 + (1.0 - lt / 0.32) * 8.0) * cascade_i
						canvas.draw_line(bulb_c + Vector2(-star_r, 0.0), bulb_c + Vector2(star_r, 0.0), Color("#fff7de", 0.84), 1.6, true)
						canvas.draw_line(bulb_c + Vector2(0.0, -star_r * 0.72), bulb_c + Vector2(0.0, star_r * 0.72), Color("#fff7de", 0.84), 1.6, true)
					if lt >= 0.0 and lt < 0.78:
						var bt: float = clampf(lt / 0.78, 0.0, 1.0)
						var fade_b: float = (1.0 - bt) * (1.0 - bt)
						canvas.draw_arc(bulb_c, 8.0 + bt * 30.0, 0.0, TAU, 20, Color("#ffe38c", 0.56 * fade_b), 1.6, true)
						for si in 8:
							var s_ang: float = float(si) * (TAU / 8.0) + float(li) * 0.35
							var s_speed: float = 20.0 + float((si * 7) % 13)
							var s_dist: float = 4.0 + bt * s_speed
							var sp_pos: Vector2 = bulb_c + Vector2(cos(s_ang) * s_dist, sin(s_ang) * s_dist * 0.78 + bt * bt * 12.0)
							var sp_tail: Vector2 = sp_pos - Vector2(cos(s_ang), sin(s_ang) * 0.78) * (5.0 * (1.0 - bt * 0.6))
							canvas.draw_line(sp_tail, sp_pos, Color(1.0, 0.88, 0.48, 0.90 * fade_b), 1.5, true)
							canvas.draw_circle(sp_pos, 1.6, Color(1.0, 0.97, 0.84, fade_b))
				# 夜晚灯光周围轻轻盘旋的暖色细小飞蛾
				if is_night and cascade_i > 0.55:
					for mi in 5:
						var orbit_spd: float = (2.3 + float(mi) * 0.48) * (-1.0 if mi % 2 == 1 else 1.0)
						var ang: float = elapsed * orbit_spd + float(li) * 1.7 + float(mi) * 1.26
						var mr_x: float = 13.0 + float(mi % 3) * 8.0
						var mr_y: float = 7.0 + float(mi) * 3.0
						var mp: Vector2 = bulb + Vector2(cos(ang) * mr_x, 9.0 + sin(ang * 1.35) * mr_y)
						var flap: float = sin(elapsed * 26.0 + float(mi) * 2.1) * 1.8
						canvas.draw_circle(mp, 3.8, Color(1.0, 0.86, 0.50, 0.24 * cascade_i))
						canvas.draw_line(mp + Vector2(-2.4, flap), mp + Vector2(2.4, -flap), Color(1.0, 0.95, 0.80, 0.82 * cascade_i), 1.35, true)
						canvas.draw_circle(mp, 1.1, Color(0.95, 0.78, 0.46, 0.92 * cascade_i))


# ------------------------------------------------------------------ 角色绘制：老周（支持全套 B01~B05 动作、白昼侧脸停手与手提暖灯）
static func draw_lao_zhou(canvas: CanvasItem, _font: Font, pos: Vector2, elapsed: float, opts: Dictionary = {}) -> void:
	var action: String = str(opts.get("action", "crouch_parts"))
	var arm_lift: float = clampf(float(opts.get("arm_lift", 0.0)), 0.0, 1.0)
	var turn_away: float = clampf(float(opts.get("turn_away", 0.0)), 0.0, 1.0)
	var is_night: bool = bool(opts.get("is_night", false))
	var has_lantern: bool = bool(opts.get("has_lantern", false))
	var route_b_hl: bool = bool(opts.get("route_b_highlight", false))
	var route_b_focus: float = clampf(float(opts.get("route_b_focus", 0.0)), 0.0, 1.0)
	var reveal_t: float = clampf(float(opts.get("reveal_t", 1.0)), 0.0, 1.0)
	var mouth_flashlight: bool = bool(opts.get("mouth_flashlight", false))

	var is_crouch: bool = (action == "crouch_parts") or (action == "turn_screw")
	var is_sit: bool = action == "sit_corner"
	var is_walk: bool = action == "walk"
	var shoulder_slump: float = 3.2 if action == "look_up" else 0.0

	var jacket: Color = Color("#5d6458") if not is_night else Color("#535a4f")
	var jacket_shade: Color = jacket.darkened(0.22)
	var jacket_hi: Color = jacket.lightened(0.14)
	var pants: Color = Color("#2a3033")
	var silver_hair: Color = Color("#cfd5d1") if not is_night else Color("#b6bec0")
	var silver_shade: Color = silver_hair.darkened(0.22)
	var skin_c: Color = Color("#dfb895") if not is_night else Color("#cca482")
	var skin_shade: Color = skin_c.darkened(0.14)
	var blink_v: float = fposmod(elapsed + pos.x * 0.017, 4.4)
	var is_blink: bool = blink_v > 4.24

	var stride: float = sin(elapsed * 4.8) * 5.0 if is_walk else 0.0
	var bob: float = absf(sin(elapsed * 4.8)) * 2.0 if is_walk else sin(elapsed * 1.8) * 0.5

	ArtKit.draw_shadow_ellipse(canvas, pos + Vector2(0.0, 2.0), 19.0 if is_crouch else 16.0, 6.0, 0.34 if not is_night else 0.48)

	if is_sit:
		# 结局 A 清晨：安静坐在白昼角落的木凳/箱上，双手平放膝头（统一绘本插画人物结构）
		canvas.draw_rect(Rect2(pos.x - 16.0, pos.y - 22.0, 32.0, 22.0), Color("#6d5948"))
		canvas.draw_rect(Rect2(pos.x - 16.0, pos.y - 22.0, 32.0, 4.0), Color("#8a735e"))
		canvas.draw_rect(Rect2(pos.x - 16.0, pos.y - 22.0, 32.0, 22.0), INK, false, 1.3)
		canvas.draw_rect(Rect2(pos.x - 11.0, pos.y - 18.0, 8.0, 18.0), pants)
		canvas.draw_rect(Rect2(pos.x + 3.0, pos.y - 18.0, 8.0, 18.0), pants)
		canvas.draw_rect(Rect2(pos.x - 14.0, pos.y - 50.0, 28.0, 32.0), jacket)
		canvas.draw_rect(Rect2(pos.x - 14.0, pos.y - 50.0, 9.0, 32.0), Color(jacket_hi, 0.38))
		canvas.draw_rect(Rect2(pos.x + 5.0, pos.y - 50.0, 9.0, 32.0), Color(jacket_shade, 0.38))
		# 领口与浅灰内衫
		canvas.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-5.5, -50.0), pos + Vector2(5.5, -50.0), pos + Vector2(0.0, -40.5),
		]), Color("#d9d4c7"))
		canvas.draw_line(pos + Vector2(-5.5, -50.0), pos + Vector2(0.0, -40.5), jacket_shade, 1.3, true)
		canvas.draw_line(pos + Vector2(5.5, -50.0), pos + Vector2(0.0, -40.5), jacket_shade, 1.3, true)
		canvas.draw_rect(Rect2(pos.x - 14.0, pos.y - 50.0, 28.0, 32.0), INK, false, 1.4)
		# 双手安放膝头
		canvas.draw_line(pos + Vector2(-13.0, -44.0), pos + Vector2(-7.0, -21.0), jacket_shade, 4.8, true)
		canvas.draw_line(pos + Vector2(13.0, -44.0), pos + Vector2(7.0, -21.0), jacket_shade, 4.8, true)
		canvas.draw_circle(pos + Vector2(-7.0, -20.0), 2.9, skin_c)
		canvas.draw_circle(pos + Vector2(7.0, -20.0), 2.9, skin_c)
		# 颈部与银发头脸
		canvas.draw_rect(Rect2(pos.x - 3.6, pos.y - 54.0, 7.2, 6.0), skin_shade)
		var head_s := pos + Vector2(0.0, -62.5)
		canvas.draw_circle(head_s + Vector2(-10.2, 1.0), 2.2, skin_shade)
		canvas.draw_circle(head_s + Vector2(10.2, 1.0), 2.2, skin_shade)
		canvas.draw_circle(head_s, 11.2, INK)
		canvas.draw_circle(head_s, 10.2, skin_c)
		canvas.draw_arc(head_s + Vector2(0.0, -1.5), 10.6, PI * 0.94, PI * 2.06, 16, silver_hair, 5.2, true)
		canvas.draw_arc(head_s + Vector2(0.0, -2.5), 9.6, PI * 1.15, PI * 1.85, 10, Color(1.0, 1.0, 1.0, 0.28), 1.4, true)
		canvas.draw_line(head_s + Vector2(-5.4, -1.6), head_s + Vector2(-1.4, -1.9), silver_shade, 1.2, true)
		canvas.draw_line(head_s + Vector2(1.4, -1.9), head_s + Vector2(5.4, -1.6), silver_shade, 1.2, true)
		if is_blink:
			canvas.draw_line(head_s + Vector2(-4.8, 1.4), head_s + Vector2(-1.8, 1.4), INK, 1.3, true)
			canvas.draw_line(head_s + Vector2(1.8, 1.4), head_s + Vector2(4.8, 1.4), INK, 1.3, true)
		else:
			canvas.draw_circle(head_s + Vector2(-3.4, 1.4), 1.5, INK)
			canvas.draw_circle(head_s + Vector2(3.4, 1.4), 1.5, INK)
			canvas.draw_circle(head_s + Vector2(-3.9, 0.8), 0.55, Color(1.0, 0.98, 0.94, 0.88))
			canvas.draw_circle(head_s + Vector2(2.9, 0.8), 0.55, Color(1.0, 0.98, 0.94, 0.88))
		canvas.draw_arc(head_s + Vector2(0.0, 4.8), 2.5, 0.25, PI - 0.25, 8, Color("#8a5d48", 0.80), 1.1, true)
		return

	var crouch_drop: float = (lerpf(21.0, 9.0, reveal_t) if (action == "crouch_parts" and is_night) else 20.0) if is_crouch else 0.0
	var lean_x: float = (5.0 - turn_away * 2.5) if is_crouch else (4.0 if action == "touch_swing" else 0.0)

	# 双腿与布鞋
	var leg_h: float = 12.0 if is_crouch else 22.0
	canvas.draw_line(pos + Vector2(-5.5, -leg_h), pos + Vector2(-6.0 + stride, -2.0), pants, 5.4, true)
	canvas.draw_line(pos + Vector2(5.5, -leg_h), pos + Vector2(6.0 - stride, -2.0), pants, 5.4, true)
	canvas.draw_rect(Rect2(pos.x - 9.8 + stride, pos.y - 4.8, 8.2, 4.8), Color("#1c2022"))
	canvas.draw_rect(Rect2(pos.x + 1.8 - stride, pos.y - 4.8, 8.2, 4.8), Color("#1c2022"))
	canvas.draw_line(pos + Vector2(-9.5 + stride, -0.8), pos + Vector2(-2.0 + stride, -0.8), Color("#706b62", 0.65), 1.1)
	canvas.draw_line(pos + Vector2(2.0 - stride, -0.8), pos + Vector2(9.5 - stride, -0.8), Color("#706b62", 0.65), 1.1)

	# 略微驼背的橄榄灰旧夹克躯干（抬头看灯时肩膀一点点塌下去，含受光面、折领与纽扣）
	var torso_top: float = pos.y - 56.0 + crouch_drop - bob + shoulder_slump
	var torso_bot: float = pos.y - (14.0 if is_crouch else 21.0) - bob
	var torso := PackedVector2Array([
		Vector2(pos.x - 13.5 + lean_x, torso_top),
		Vector2(pos.x + 13.5 + lean_x, torso_top),
		Vector2(pos.x + 15.5 + lean_x * 0.3, torso_bot),
		Vector2(pos.x - 15.5 + lean_x * 0.3, torso_bot),
	])
	canvas.draw_colored_polygon(torso, jacket)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - 13.0 + lean_x, torso_top),
		Vector2(pos.x - 4.5 + lean_x, torso_top),
		Vector2(pos.x - 5.5 + lean_x * 0.3, torso_bot),
		Vector2(pos.x - 15.0 + lean_x * 0.3, torso_bot),
	]), Color(jacket_hi, 0.34))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x + 5.0 + lean_x, torso_top),
		Vector2(pos.x + 13.5 + lean_x, torso_top),
		Vector2(pos.x + 15.5 + lean_x * 0.3, torso_bot),
		Vector2(pos.x + 6.0 + lean_x * 0.3, torso_bot),
	]), Color(jacket_shade, 0.38))
	# 翻领与内衫 V 领
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - 5.5 + lean_x, torso_top),
		Vector2(pos.x + 5.5 + lean_x, torso_top),
		Vector2(pos.x + lean_x * 0.85, torso_top + 9.5),
	]), Color("#dad5c8"))
	canvas.draw_line(Vector2(pos.x - 5.5 + lean_x, torso_top), Vector2(pos.x + lean_x * 0.85, torso_top + 9.5), jacket_shade, 1.3, true)
	canvas.draw_line(Vector2(pos.x + 5.5 + lean_x, torso_top), Vector2(pos.x + lean_x * 0.85, torso_top + 9.5), jacket_shade, 1.3, true)
	canvas.draw_polyline(torso, INK, 1.5, true)
	# 夹克前襟纽扣线与口袋
	canvas.draw_line(Vector2(pos.x + lean_x * 0.75, torso_top + 9.5), Vector2(pos.x + lean_x * 0.4, torso_bot - 2.5), jacket_shade, 1.4)
	canvas.draw_circle(Vector2(pos.x + lean_x * 0.6 + 1.5, torso_top + 15.5), 1.1, Color("#3a4037"))
	canvas.draw_circle(Vector2(pos.x + lean_x * 0.5 + 1.5, torso_top + 22.5), 1.1, Color("#3a4037"))

	# 头部（微低头做事 / 抬头看灯 / 白天靠近时侧过脸回避，统一插画细节）
	var head_y_off: float = -66.0 + crouch_drop * 1.15 - bob + (-1.5 if action == "look_up" else 0.0)
	var head_shift_x: float = lean_x * 1.35 - (turn_away * 3.0 if action == "crouch_parts" else 0.0)
	var head_c := Vector2(pos.x + head_shift_x, pos.y + head_y_off)
	var z_neck_top: float = head_c.y + 6.0
	var z_neck_bot: float = torso_top + 4.5
	canvas.draw_rect(Rect2(head_c.x - 4.0, z_neck_top, 8.0, maxf(6.0, z_neck_bot - z_neck_top)), skin_shade)
	canvas.draw_circle(head_c + Vector2(-10.2, 1.2), 2.3, skin_shade)
	canvas.draw_circle(head_c + Vector2(10.2, 1.2), 2.3, skin_shade)
	canvas.draw_circle(head_c, 11.2, INK)
	canvas.draw_circle(head_c + Vector2(0.0, 0.5), 10.1, skin_c)
	var hair_arc_shift: float = -turn_away * 0.25 if action == "crouch_parts" else 0.0
	canvas.draw_arc(head_c + Vector2(0.0, -1.8), 10.4, PI * 0.92 + hair_arc_shift, PI * 2.08 + hair_arc_shift, 16, silver_hair, 5.4, true)
	canvas.draw_arc(head_c + Vector2(0.0, -3.0), 9.4, PI * 1.16 + hair_arc_shift, PI * 1.84 + hair_arc_shift, 10, Color(1.0, 1.0, 1.0, 0.28), 1.3, true)
	var eye_dy: float = -1.2 if action == "look_up" else (2.4 if is_crouch else 1.1)
	if action == "crouch_parts" and turn_away > 0.35:
		# 白昼克制侧脸：偏过头去只留侧影单眼与耳际银发
		var side_shift: float = -turn_away * 3.8
		canvas.draw_line(head_c + Vector2(-4.4 + side_shift, eye_dy - 2.4), head_c + Vector2(-0.6 + side_shift, eye_dy - 2.7), silver_shade, 1.2, true)
		canvas.draw_circle(head_c + Vector2(-2.2 + side_shift, eye_dy + 0.3), 1.4, INK)
		canvas.draw_circle(head_c + Vector2(-2.6 + side_shift, eye_dy - 0.2), 0.5, Color(1.0, 0.98, 0.94, 0.85))
		canvas.draw_circle(head_c + Vector2(5.4, 0.2), 2.8, silver_hair)
	else:
		canvas.draw_line(head_c + Vector2(-5.4, eye_dy - 2.6), head_c + Vector2(-1.4, eye_dy - 2.9), silver_shade, 1.2, true)
		canvas.draw_line(head_c + Vector2(1.4, eye_dy - 2.9), head_c + Vector2(5.4, eye_dy - 2.6), silver_shade, 1.2, true)
		if is_blink:
			canvas.draw_line(head_c + Vector2(-4.8, eye_dy), head_c + Vector2(-1.6, eye_dy), INK, 1.3, true)
			canvas.draw_line(head_c + Vector2(1.6, eye_dy), head_c + Vector2(4.8, eye_dy), INK, 1.3, true)
		else:
			canvas.draw_circle(head_c + Vector2(-3.2, eye_dy), 1.5, INK)
			canvas.draw_circle(head_c + Vector2(3.4, eye_dy), 1.5, INK)
			canvas.draw_circle(head_c + Vector2(-3.7, eye_dy - 0.5), 0.55, Color(1.0, 0.98, 0.94, 0.88))
			canvas.draw_circle(head_c + Vector2(2.9, eye_dy - 0.5), 0.55, Color(1.0, 0.98, 0.94, 0.88))
		if not mouth_flashlight:
			canvas.draw_line(head_c + Vector2(-2.0, eye_dy + 4.4), head_c + Vector2(2.0, eye_dy + 4.4), Color("#8a5d48", 0.78), 1.1, true)
	if mouth_flashlight and is_crouch:
		# 嘴里咬着小手电筒向下打出窄光束，腾出双手干活
		var fl_base: Vector2 = head_c + Vector2(3.5, 4.5)
		canvas.draw_line(fl_base, fl_base + Vector2(7.0, 2.0), Color("#4c575e"), 3.2, true)
		canvas.draw_colored_polygon(PackedVector2Array([
			fl_base + Vector2(7.0, 1.0),
			fl_base + Vector2(34.0, 24.0),
			fl_base + Vector2(18.0, 28.0),
			fl_base + Vector2(7.0, 3.0),
		]), Color(1.0, 0.90, 0.56, 0.24))

	# 动作专属手臂、工具与稳定手部高光
	var sh_l := Vector2(pos.x - 11.0 + lean_x, torso_top + 7.0)
	var sh_r := Vector2(pos.x + 11.0 + lean_x, torso_top + 7.0)
	var hand_r := pos + Vector2(14.0, -26.0)
	var hand_l := pos + Vector2(-14.0, -26.0)

	match action:
		"crouch_parts":
			# 白天靠近时，握着扳手的手明显停顿半拍（damping motion）
			var wrench_motion: float = sin(elapsed * 3.4) * 1.4 * (1.0 - turn_away * 0.92)
			var pause_lift: float = -turn_away * 3.2
			hand_l = pos + Vector2(-8.0, -8.0)
			hand_r = pos + Vector2(12.0 - turn_away * 1.5, -6.0 + wrench_motion + pause_lift)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)
			# 手中钢扳手与地上的零散零件
			canvas.draw_line(hand_r, hand_r + Vector2(11.0, 4.0 - turn_away * 2.2), Color("#b9c4c9"), 2.8, true)
			canvas.draw_circle(pos + Vector2(8.0, 2.0), 2.5, Color("#8b9496"))
			canvas.draw_circle(pos + Vector2(-2.0, 4.0), 2.2, Color("#a97d4d"))
		"turn_screw":
			var twist: float = sin(elapsed * 2.2) * 2.4
			hand_l = pos + Vector2(4.0, -10.0)
			hand_r = pos + Vector2(14.0 + twist * 0.4, -7.0 + twist * 0.3)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)
			# 缓慢旋拧已拧平的螺丝
			canvas.draw_line(hand_r, hand_r + Vector2(8.0, 5.0), Color("#d4dfe3"), 2.6, true)
			canvas.draw_circle(hand_r + Vector2(9.0, 6.0), 2.8, Color("#f2f7f9"))
		"touch_swing":
			hand_l = pos + Vector2(-13.0, -25.0)
			hand_r = pos + Vector2(22.0, -34.0 + sin(elapsed * 2.0) * 1.5)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)
		"test_lamp":
			# 标志性“抬手试灯 -> 停半秒 -> 放下”动作（由 zhou_arm_lift 0..1 驱动，含柔和暖光涟漪环）
			hand_l = pos + Vector2(-14.0, -25.0)
			hand_r = Vector2(
				lerpf(pos.x + 14.0, pos.x + 12.0, arm_lift),
				lerpf(pos.y - 26.0, pos.y - 74.0, arm_lift)
			)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.6, true)
			if arm_lift > 0.35:
				var ring_pulse: float = fposmod(elapsed * 1.6, 1.0)
				var h_alpha: float = clampf((arm_lift - 0.35) / 0.65, 0.0, 1.0)
				canvas.draw_circle(hand_r, 10.0, Color(0.98, 0.85, 0.50, 0.24 * h_alpha))
				canvas.draw_arc(hand_r, 10.0 + ring_pulse * 14.0, 0.0, TAU, 24, Color(0.98, 0.86, 0.54, (1.0 - ring_pulse) * 0.52 * h_alpha), 1.4, true)
				canvas.draw_arc(hand_r, 6.0 + fposmod(ring_pulse + 0.5, 1.0) * 14.0, 0.0, TAU, 24, Color(0.98, 0.86, 0.54, (1.0 - fposmod(ring_pulse + 0.5, 1.0)) * 0.38 * h_alpha), 1.1, true)
		"write_log":
			hand_l = pos + Vector2(-4.0, -28.0)
			hand_r = pos + Vector2(9.0 + sin(elapsed * 5.2) * 1.5, -27.0)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)
			# 手中蓝皮小记录本与笔
			canvas.draw_rect(Rect2(hand_l.x - 6.0, hand_l.y - 5.0, 14.0, 10.0), Color("#305378"))
			canvas.draw_rect(Rect2(hand_l.x - 4.0, hand_l.y - 4.0, 10.0, 8.0), PAPER)
			canvas.draw_line(hand_r, hand_l + Vector2(4.0, 0.0), Color("#d6c79a"), 1.5, true)
		"look_up":
			hand_l = pos + Vector2(-13.0, -25.0)
			hand_r = pos + Vector2(13.0, -25.0)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)
		_:
			# walk
			hand_l = pos + Vector2(-14.0, -25.0 - stride * 0.7)
			hand_r = pos + Vector2(16.0, -25.0 + stride * 0.4)
			canvas.draw_line(sh_l, hand_l, jacket_shade, 4.4, true)
			canvas.draw_line(sh_r, hand_r, jacket_shade, 4.4, true)

	canvas.draw_circle(hand_l, 2.7, skin_c)
	canvas.draw_circle(hand_r, 2.7, skin_c)

	# Route B 换位观察时高亮老周沉稳不抖的双手
	if route_b_hl:
		var steady_c: Vector2 = hand_r
		var ring_r: float = 12.0 + sin(elapsed * 3.2) * 1.5 + route_b_focus * 4.0
		canvas.draw_circle(steady_c, 16.0 + route_b_focus * 10.0, Color(0.98, 0.84, 0.50, 0.20 + route_b_focus * 0.14))
		canvas.draw_arc(steady_c, ring_r, 0.0, TAU, 24, Color(GOLD, 0.86), 1.6 + route_b_focus * 0.5, true)

	# 夜晚手持/脚边放着的暖琥珀提灯
	if has_lantern:
		var lp_v: Variant = opts.get("lantern_pos", compute_lantern_pos(pos, action, elapsed))
		var lp: Vector2 = lp_v if lp_v is Vector2 else compute_lantern_pos(pos, action, elapsed)
		_draw_handheld_lantern(canvas, lp, elapsed)


static func _draw_handheld_lantern(canvas: CanvasItem, center: Vector2, elapsed: float) -> void:
	var flick: float = 0.88 + 0.08 * sin(elapsed * 9.0) + 0.04 * sin(elapsed * 17.0)
	# 提手与黄铜顶底盖
	canvas.draw_arc(center + Vector2(0.0, -7.0), 4.5, PI, TAU, 8, Color("#8a734a"), 1.3, true)
	canvas.draw_rect(Rect2(center.x - 5.5, center.y - 7.0, 11.0, 2.5), Color("#6e5938"))
	canvas.draw_rect(Rect2(center.x - 5.5, center.y + 5.0, 11.0, 2.5), Color("#6e5938"))
	# 发光琥珀玻璃罩与灯焰
	canvas.draw_rect(Rect2(center.x - 4.5, center.y - 4.5, 9.0, 9.5), Color(1.0, 0.78, 0.34, 0.90))
	canvas.draw_circle(center, 16.0 * flick, Color(1.0, 0.74, 0.30, 0.30))
	canvas.draw_circle(center, 7.5 * flick, Color(1.0, 0.86, 0.50, 0.58))
	canvas.draw_circle(center, 2.6, Color("#fff7dc"))


# ------------------------------------------------------------------ 围栏外 NPC：小卖部老板（白天）、街口婆婆（日夜）、骑车小孩（白天）
static func _draw_shopkeeper(canvas: CanvasItem, pos: Vector2, elapsed: float) -> void:
	var bob: float = sin(elapsed * 2.1) * 0.7
	ProceduralArt.draw_ground_shadow(canvas, pos + Vector2(0.0, 2.0), 15.0, 0.24)
	canvas.draw_rect(Rect2(pos.x - 8.0, pos.y - 21.0, 6.5, 20.0), Color("#2d363a"))
	canvas.draw_rect(Rect2(pos.x + 1.5, pos.y - 21.0, 6.5, 20.0), Color("#2d363a"))
	# 灰蓝衬衫与深色围裙
	canvas.draw_rect(Rect2(pos.x - 13.0, pos.y - 53.0 + bob, 26.0, 34.0), Color("#61757a"))
	canvas.draw_rect(Rect2(pos.x - 9.0, pos.y - 45.0 + bob, 18.0, 26.0), Color("#3b4a4d"))
	canvas.draw_rect(Rect2(pos.x - 13.0, pos.y - 53.0 + bob, 26.0, 34.0), INK, false, 1.4)
	var head := pos + Vector2(0.0, -64.0 + bob)
	canvas.draw_circle(head, 10.0, SKIN)
	canvas.draw_arc(head + Vector2(0.0, -1.5), 10.2, PI * 0.98, PI * 2.02, 12, Color("#2c2927"), 5.0, true)
	canvas.draw_circle(head + Vector2(-3.0, 1.0), 1.1, INK)
	canvas.draw_circle(head + Vector2(3.0, 1.0), 1.1, INK)


static func _draw_street_granny(canvas: CanvasItem, pos: Vector2, elapsed: float, is_night: bool) -> void:
	var bob: float = sin(elapsed * 1.7 + 0.8) * 0.6
	ProceduralArt.draw_ground_shadow(canvas, pos + Vector2(0.0, 2.0), 14.0, 0.25 if not is_night else 0.42)
	var coat_c: Color = Color("#705d66") if not is_night else Color("#3b333c")
	var hair_c: Color = Color("#d1d4d0") if not is_night else Color("#8a959c")
	var skin_c: Color = Color("#d4ac87") if not is_night else Color("#85705f")

	canvas.draw_rect(Rect2(pos.x - 7.0, pos.y - 19.0, 5.5, 18.0), Color("#262b2e"))
	canvas.draw_rect(Rect2(pos.x + 1.5, pos.y - 19.0, 5.5, 18.0), Color("#262b2e"))
	# 略矮身形开衫
	canvas.draw_rect(Rect2(pos.x - 12.0, pos.y - 47.0 + bob, 24.0, 30.0), coat_c)
	canvas.draw_rect(Rect2(pos.x - 12.0, pos.y - 47.0 + bob, 24.0, 30.0), INK if not is_night else Color("#4a5e70", 0.55), false, 1.3)
	# 拎着的针织布袋
	canvas.draw_rect(Rect2(pos.x - 18.0, pos.y - 26.0 + bob, 9.0, 13.0), Color("#9c8462") if not is_night else Color("#463f36"))
	var head := pos + Vector2(0.0, -57.0 + bob)
	canvas.draw_circle(head + Vector2(7.0, -4.0), 4.6, hair_c) # 后发髻
	canvas.draw_circle(head, 9.5, skin_c)
	canvas.draw_arc(head + Vector2(0.0, -1.5), 9.6, PI * 0.96, PI * 2.04, 12, hair_c, 4.6, true)
	canvas.draw_circle(head + Vector2(-2.8, 1.0), 1.0, INK)
	canvas.draw_circle(head + Vector2(2.8, 1.0), 1.0, INK)


static func _draw_cycling_kid(canvas: CanvasItem, font: Font, pos: Vector2, elapsed: float, kid_bike_t: float = 0.3) -> void:
	ProceduralArt.draw_ground_shadow(canvas, pos + Vector2(0.0, 5.0), 22.0, 0.24)
	# 后半程明显加速蹬车：更快辐条、更多风痕、更前倾身姿
	var sprint: float = clampf((kid_bike_t - 0.46) / 0.38, 0.0, 1.0)
	var glance: float = 0.0
	if kid_bike_t >= 0.18 and kid_bike_t <= 0.56:
		var g_in: float = clampf((kid_bike_t - 0.18) / 0.07, 0.0, 1.0)
		var g_out: float = clampf((0.56 - kid_bike_t) / 0.08, 0.0, 1.0)
		glance = minf(g_in, g_out)

	# 疾驰风痕（后半程加速更明显）
	var streak_count: int = 5 if sprint > 0.35 else 3
	for wi in streak_count:
		var wy: float = pos.y - 26.0 + float(wi) * 7.2
		var slen: float = 24.0 + float(wi) * 6.0 + sprint * 22.0
		canvas.draw_line(
			Vector2(pos.x - 18.0 - slen, wy),
			Vector2(pos.x - 18.0, wy),
			Color(1.0, 1.0, 0.96, 0.42 + sprint * 0.24), 1.4
		)

	# 自行车前后轮与加速转动辐条
	var r_wheel := pos + Vector2(-14.0, -2.0)
	var f_wheel := pos + Vector2(14.0, -2.0)
	var wheel_ang: float = elapsed * (14.0 + sprint * 18.0)
	for wp in [r_wheel, f_wheel]:
		canvas.draw_circle(wp, 9.0, Color("#242a2c"), false, 2.4)
		canvas.draw_line(wp + Vector2.from_angle(wheel_ang) * 7.5, wp - Vector2.from_angle(wheel_ang) * 7.5, Color("#8a9496"), 1.2)
		canvas.draw_line(wp + Vector2.from_angle(wheel_ang + PI * 0.5) * 7.5, wp - Vector2.from_angle(wheel_ang + PI * 0.5) * 7.5, Color("#8a9496"), 1.2)
	# 脚踏与加速上下蹬踩的腿部动作
	var pedal_ang: float = elapsed * (9.5 + sprint * 13.0)
	var pedal_pt := pos + Vector2(-1.0 + cos(pedal_ang) * 5.0, -4.0 + sin(pedal_ang) * 4.5)
	var knee_pt := pos + Vector2(-1.0 + cos(pedal_ang) * 3.0, -13.0 + sin(pedal_ang) * 3.0)
	canvas.draw_line(pos + Vector2(-5.0, -17.0), knee_pt, Color("#2b3842"), 3.2, true)
	canvas.draw_line(knee_pt, pedal_pt, Color("#2b3842"), 2.8, true)

	# 红色车架与车把
	canvas.draw_line(r_wheel, pos + Vector2(-2.0, -15.0), Color("#c25b4b"), 2.4)
	canvas.draw_line(pos + Vector2(-2.0, -15.0), f_wheel, Color("#c25b4b"), 2.4)
	canvas.draw_line(pos + Vector2(11.0, -18.0), f_wheel, Color("#566063"), 2.2)
	canvas.draw_line(pos + Vector2(7.0, -19.0), pos + Vector2(15.0, -19.0), Color("#363d40"), 2.4)

	# 前倾骑车的小孩（浅蓝外套 + 飘起衣角，后半程更伏身冲刺）
	var lean_fwd: float = sprint * 3.2
	canvas.draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-7.0 + lean_fwd, -34.0 + sprint * 1.5),
		pos + Vector2(6.0 + lean_fwd, -32.0 + sprint * 1.5),
		pos + Vector2(3.0, -14.0),
		pos + Vector2(-12.0, -16.0),
	]), Color("#5a8fb0"))
	canvas.draw_line(pos + Vector2(4.0 + lean_fwd, -28.0), pos + Vector2(12.0, -19.0), Color("#46728f"), 3.2, true)

	# 头部：前半程明显回头望向游乐场围栏内（glance），随后迅速转正加速蹬走
	var head := pos + Vector2(4.0 + lean_fwd - glance * 2.2, -40.0 + sprint * 1.5)
	canvas.draw_circle(head, 7.6, SKIN)
	var hair_shift: float = glance * 0.45
	canvas.draw_arc(head + Vector2(0.0, -1.0), 7.8, PI * 0.95 + hair_shift, PI * 2.05 + hair_shift, 10, Color("#262220"), 4.2, true)
	if glance > 0.25:
		# 回头斜望游乐场的眼睛
		canvas.draw_circle(head + Vector2(-3.4, -0.6), 1.1, INK)
		canvas.draw_circle(head + Vector2(-0.6, -0.8), 1.0, INK)
	else:
		# 向前专心蹬车的侧眼
		canvas.draw_circle(head + Vector2(3.2, 0.2), 1.1, INK)

	# 清晰克制的小浮空对话气泡："别过去，怪吓人的…"
	if font != null and kid_bike_t >= 0.18 and kid_bike_t <= 0.62:
		var b_in: float = clampf((kid_bike_t - 0.18) / 0.06, 0.0, 1.0)
		var b_out: float = clampf((0.62 - kid_bike_t) / 0.08, 0.0, 1.0)
		var ba: float = minf(b_in, b_out)
		var b_text: String = "别过去，怪吓人的…"
		var bw: float = _measure_text(font, b_text, 10) + 14.0
		var bh: float = 20.0
		var bx: float = clampf(head.x - bw * 0.5, 16.0, AREA_1_SIZE.x - 16.0 - bw)
		var by: float = clampf(head.y - 34.0, LABEL_SAFE_TOP, 434.0)
		var brect := Rect2(bx, by, bw, bh)
		canvas.draw_rect(brect, Color(0.95, 0.93, 0.87, 0.94 * ba))
		canvas.draw_rect(brect, Color(INK, 0.78 * ba), false, 1.2)
		var tip_x: float = clampf(head.x, bx + 8.0, bx + bw - 8.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(tip_x - 4.0, by + bh),
			Vector2(tip_x + 4.0, by + bh),
			Vector2(tip_x, by + bh + 5.0),
		]), Color(0.95, 0.93, 0.87, 0.94 * ba))
		canvas.draw_string(font, Vector2(bx + 7.0, by + 13.5), b_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(INK, ba))


# ------------------------------------------------------------------ 结局 B 脚边横放的锈蚀警示牌 + 静默聚光拧螺丝特写框
static func _draw_sign_by_zhou_feet(canvas: CanvasItem, font: Font, pos: Vector2, is_night: bool) -> void:
	# 微微斜躺在地上的旧锈蚀警示牌（含模糊可见的"施工暂停"字迹）
	var poly := PackedVector2Array([
		pos + Vector2(-28.0, -10.0),
		pos + Vector2(24.0, -15.0),
		pos + Vector2(30.0, 10.0),
		pos + Vector2(-22.0, 15.0),
	])
	canvas.draw_colored_polygon(poly, Color("#735a47") if is_night else Color("#7a6b5e"))
	canvas.draw_polyline(poly, Color("#b89567") if is_night else INK, 1.4, true)
	# 锈斑与刻字痕迹
	canvas.draw_circle(pos + Vector2(-16.0, 4.0), 5.0, Color("#563222", 0.55))
	canvas.draw_circle(pos + Vector2(18.0, -5.0), 4.5, Color("#563222", 0.55))
	if font != null:
		canvas.draw_string(font, pos + Vector2(-17.0, 2.0), "施工暂停", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#2b1e16", 0.90))
	canvas.draw_line(pos + Vector2(-12.0, 7.0), pos + Vector2(14.0, 4.0), Color("#3b2c22"), 1.3)


static func _draw_ending_b_vignette_and_spotlight(
	canvas: CanvasItem,
	elapsed: float,
	zhou_pos: Vector2,
	b05_empty_hold: bool = false,
	b05_empty_hold_t: float = 0.0
) -> void:
	# 柔和周边压暗，突出老周脚边警示牌与旋拧已平螺丝的静默聚光；空镜定格期融入清冷夜蓝光晕
	var base_dim: Color = Color(0.02, 0.03, 0.05, 0.46).lerp(Color(0.03, 0.06, 0.12, 0.62), b05_empty_hold_t if b05_empty_hold else 0.0)
	canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 560.0), base_dim)
	var spot_c := zhou_pos + Vector2(-10.0, -8.0)
	var pulse: float = 0.97 + 0.03 * sin(elapsed * 1.8)
	if b05_empty_hold:
		# 冷夜蓝环境聚光 + 暖琥珀核心聚焦在老周拧扳手的手与脚边锈牌之间
		_draw_soft_radial_glow(canvas, spot_c, 185.0 * pulse, Color("#4c75a8"), 0.28 + 0.10 * b05_empty_hold_t, 12)
		_draw_soft_radial_glow(canvas, zhou_pos + Vector2(-16.0, 2.0), 108.0 * pulse, Color("#e8c37c"), 0.34, 12)
	else:
		_draw_soft_radial_glow(canvas, spot_c, 152.0 * pulse, Color("#f5c260"), 0.36, 14)


static func _draw_ending_b_focus_inset(canvas: CanvasItem, font: Font, elapsed: float, zhou_pos: Vector2) -> Rect2:
	# 静默近景特写框：老周布满老茧的手，正把一颗已经拧平的螺丝再慢慢旋紧
	var px: float = clampf(zhou_pos.x + 86.0, 690.0, 1210.0)
	var py: float = 114.0
	var inset := Rect2(px, py, 244.0, 152.0)

	# 细金连线从老周手部引向近景特写框
	canvas.draw_line(zhou_pos + Vector2(18.0, -10.0), Vector2(inset.position.x, inset.position.y + inset.size.y * 0.65), Color(GOLD, 0.55), 1.3, true)

	canvas.draw_rect(Rect2(inset.position + Vector2(4.0, 5.0), inset.size), Color(0.01, 0.02, 0.03, 0.65))
	canvas.draw_rect(inset, Color("#141920", 0.96))
	canvas.draw_rect(inset, Color(GOLD, 0.78), false, 1.6)

	# 框内暖灯侧光（顺滑无色带）
	_draw_soft_radial_glow(canvas, inset.position + Vector2(122.0, 86.0), 78.0, Color("#f5c668"), 0.24, 10)

	# 木板与铁支架平面（螺丝已完全拧平嵌齐）
	var bracket := Rect2(inset.position.x + 22.0, inset.position.y + 92.0, 200.0, 38.0)
	canvas.draw_rect(bracket, Color("#59493b"))
	canvas.draw_rect(Rect2(bracket.position.x + 48.0, bracket.position.y, 104.0, 18.0), Color("#586366"))
	canvas.draw_rect(bracket, INK_DARK, false, 1.4)

	# 已经完全拧平的银色螺丝帽（含凹槽）
	var screw_c := Vector2(inset.position.x + 122.0, inset.position.y + 92.0)
	canvas.draw_rect(Rect2(screw_c.x - 10.0, screw_c.y - 3.0, 20.0, 5.0), Color("#dbe4e6"))
	canvas.draw_rect(Rect2(screw_c.x - 10.0, screw_c.y - 3.0, 20.0, 5.0), INK, false, 1.0)
	canvas.draw_line(screw_c + Vector2(-4.0, -0.5), screw_c + Vector2(4.0, -0.5), Color("#465054"), 1.3)
	# 螺丝刀/扳手尖端极其缓慢地微旋
	var turn_ang: float = sin(elapsed * 1.4) * 0.16
	var tool_top := screw_c + Vector2(sin(turn_ang) * 44.0, -48.0)
	canvas.draw_line(screw_c + Vector2(0.0, -3.0), tool_top, Color("#c7d2d6"), 5.0, true)
	canvas.draw_line(tool_top, tool_top + Vector2(sin(turn_ang) * 20.0, -20.0), Color("#8c563a"), 11.0, true)

	# 老周粗糙稳定的手掌与手指握住工具柄
	var grip := tool_top + Vector2(sin(turn_ang) * 4.0, -6.0)
	canvas.draw_circle(grip + Vector2(16.0, 4.0), 15.0, Color("#b88a68"))
	canvas.draw_arc(grip + Vector2(16.0, 4.0), 15.0, -PI * 0.6, PI * 0.3, 10, Color(GOLD, 0.35), 1.6, true)
	for fi in 3:
		var fy: float = grip.y - 6.0 + float(fi) * 7.0
		canvas.draw_line(Vector2(grip.x + 12.0, fy), Vector2(grip.x - 5.0, fy + 1.0), Color("#c99b77"), 6.2, true)
		canvas.draw_line(Vector2(grip.x + 12.0, fy), Vector2(grip.x - 5.0, fy + 1.0), Color("#6e4c36"), 1.0, true)

	# 极轻的旋转弧指示
	canvas.draw_arc(screw_c + Vector2(0.0, -18.0), 18.0, PI * 1.12, PI * 1.88, 12, Color(GOLD, 0.55), 1.3, true)
	canvas.draw_string(font, inset.position + Vector2(12.0, 142.0), "螺丝早已齐平，他仍在一下下拧紧", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(PAPER, 0.88))
	return inset


# ------------------------------------------------------------------ 空气微尘 / 夜晚萤火薄雾 / 晨光漂浮粒子
static func _draw_ambient_particles(
	canvas: CanvasItem,
	elapsed: float,
	time_mode: String,
	lit_mask: int,
	lamp_cascade_t: float,
	dusk_t: float,
	b05_empty_hold_t: float
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_night: bool = (time_mode == "night") or (time_mode == "ending_b_focus")

	if is_day and dusk_t < 0.70:
		# 白昼午后漂浮的暖白尘埃/花粉光点
		var day_fade: float = 1.0 - clampf((dusk_t - 0.25) / 0.45, 0.0, 1.0)
		for i in 24:
			var seed_f: float = float(i) * 23.7 + 1.3
			var px: float = fposmod(80.0 + float(i) * 59.0 + elapsed * (8.5 + float(i % 4) * 2.8) + sin(elapsed * 0.9 + seed_f) * 14.0, 1420.0) + 30.0
			var py: float = 110.0 + fposmod(float(i) * 37.0 + sin(elapsed * 1.1 + seed_f) * 18.0 + elapsed * 2.4, 340.0)
			var pr: float = 1.2 + float(i % 3) * 0.55
			var pa: float = (0.16 + 0.18 * (0.5 + 0.5 * sin(elapsed * 2.2 + seed_f))) * day_fade
			canvas.draw_circle(Vector2(px, py), pr, Color(0.99, 0.97, 0.88, pa))
	elif is_dawn:
		# 结局 A 晨光中缓缓升起的柔金晨露微粒
		var dawn_boost: float = 1.0 + b05_empty_hold_t * 0.65
		for i in 22:
			var seed_f: float = float(i) * 17.9 + 2.1
			var px: float = fposmod(160.0 + float(i) * 58.0 + sin(elapsed * 0.8 + seed_f) * 18.0, 1340.0) + 60.0
			var py: float = 420.0 - fposmod(float(i) * 29.0 + elapsed * (9.0 + float(i % 3) * 3.5), 320.0)
			var pa: float = (0.18 + 0.20 * (0.5 + 0.5 * sin(elapsed * 2.4 + seed_f))) * dawn_boost
			canvas.draw_circle(Vector2(px, py), 1.5 + float(i % 2) * 0.7, Color(1.0, 0.92, 0.72, minf(0.65, pa)))
	elif is_night:
		# 夜晚微弱低雾浮尘与暖金微光萤火虫
		var any_lit: float = 0.0
		for li in 4:
			any_lit = maxf(any_lit, _lamp_cascade_intensity(li, lit_mask, lamp_cascade_t))
		# 贴地薄雾微粒
		for mi in 14:
			var mf: float = float(mi) * 31.1
			var mx: float = fposmod(220.0 + float(mi) * 86.0 + elapsed * 5.2, 1260.0) + 80.0
			var my: float = 340.0 + float((mi * 29) % 108) + sin(elapsed * 0.7 + mf) * 6.0
			canvas.draw_circle(Vector2(mx, my), 18.0 + float(mi % 3) * 8.0, Color(0.46, 0.58, 0.72, 0.026 + any_lit * 0.015))
		# 游乐场草丛与灯晕间轻舞的萤火微光
		var firefly_base: float = 0.32 + any_lit * 0.45
		for fi in 14:
			var ff: float = float(fi) * 13.7 + 0.8
			var fx: float = 268.0 + float(fi) * 72.0 + sin(elapsed * (0.9 + float(fi % 3) * 0.25) + ff) * 26.0
			var fy: float = 178.0 + float((fi * 53) % 246) + cos(elapsed * 1.15 + ff) * 14.0
			var blink: float = pow(0.5 + 0.5 * sin(elapsed * (2.2 + float(fi % 4) * 0.6) + ff), 2.0)
			var fa: float = blink * firefly_base
			if fa > 0.06:
				var fcol: Color = Color("#ffe58a") if (fi % 2 == 0) else Color("#b8e6a8")
				canvas.draw_circle(Vector2(fx, fy), 4.6, Color(fcol.r, fcol.g, fcol.b, fa * 0.22))
				canvas.draw_circle(Vector2(fx, fy), 1.6, Color(fcol.r, fcol.g, fcol.b, fa * 0.88))


# ------------------------------------------------------------------ 白昼 → 黄昏琥珀 → 暮紫 → 深夜靛蓝自然天光过渡
static func _draw_dusk_transition_overlay(canvas: CanvasItem, elapsed: float, dusk_t: float) -> void:
	# 分三段自然色温推移：twilight-amber (0..0.42) -> dusk-violet (0.42..0.78) -> deep-night-indigo (0.78..1.0)
	var sky_wash: Color
	var ground_wash: Color
	if dusk_t < 0.42:
		var k: float = dusk_t / 0.42
		sky_wash = Color(0.95, 0.56, 0.24, k * 0.46)
		ground_wash = Color(0.56, 0.34, 0.16, k * 0.34)
	elif dusk_t < 0.78:
		var k: float = (dusk_t - 0.42) / 0.36
		sky_wash = Color(0.95, 0.56, 0.24, 0.46).lerp(Color(0.24, 0.16, 0.38, 0.68), k)
		ground_wash = Color(0.56, 0.34, 0.16, 0.34).lerp(Color(0.14, 0.11, 0.25, 0.62), k)
	else:
		var k: float = (dusk_t - 0.78) / 0.22
		sky_wash = Color(0.24, 0.16, 0.38, 0.68).lerp(Color(0.04, 0.06, 0.14, 0.90), k)
		ground_wash = Color(0.14, 0.11, 0.25, 0.62).lerp(Color(0.03, 0.04, 0.10, 0.88), k)

	canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 130.0), sky_wash)
	canvas.draw_rect(Rect2(0.0, 130.0, 1480.0, 430.0), ground_wash)

	# 西沉的暮色余晖光晕（随 dusk_t 沉入地平线）
	var sunset_a: float = sin(clampf(dusk_t / 0.75, 0.0, 1.0) * PI) * 0.38
	if sunset_a > 0.02:
		var sun_y: float = lerpf(62.0, 128.0, clampf(dusk_t / 0.75, 0.0, 1.0))
		_draw_soft_radial_glow(canvas, Vector2(460.0, sun_y), 190.0, Color("#f28f44"), sunset_a, 10)

	# 暮色渐深时天际亮起的初星
	if dusk_t > 0.50:
		var sa: float = clampf((dusk_t - 0.50) / 0.40, 0.0, 1.0)
		var early_stars: Array[Vector2] = [
			Vector2(140.0, 28.0), Vector2(280.0, 42.0), Vector2(455.0, 24.0),
			Vector2(730.0, 32.0), Vector2(880.0, 48.0), Vector2(1070.0, 26.0),
		]
		for si in early_stars.size():
			var sp: Vector2 = early_stars[si]
			var tw: float = 0.6 + 0.4 * sin(elapsed * 2.2 + float(si) * 1.7)
			canvas.draw_circle(sp, 1.4, Color(0.86, 0.92, 1.0, sa * tw * 0.78))


# ------------------------------------------------------------------ Route A（墙后偷看）手电余光扫过破帆布包与半截钢扳手画中画卡片（屏幕坐标 y=68..226）
static func draw_route_a_flashlight_pip(canvas: CanvasItem, font: Font, elapsed: float, pip_t: float) -> void:
	var alpha: float = clampf(pip_t / 0.20, 0.0, 1.0)
	var card := Rect2(560.0, 68.0, 352.0, 158.0) # 严格 y=68..226，绝不遮挡顶栏、对话栏与角色

	# 卡片外投影与暗调底板
	canvas.draw_rect(Rect2(card.position + Vector2(5.0, 6.0), card.size), Color(0.0, 0.0, 0.0, 0.58 * alpha))
	canvas.draw_rect(card, Color("#0c1118", 0.96 * alpha))
	canvas.draw_rect(Rect2(card.position + Vector2(4.0, 4.0), card.size - Vector2(8.0, 32.0)), Color("#10161e", 0.96 * alpha))

	# 暗墙地面砖缝微纹
	var floor_y: float = card.position.y + 92.0
	canvas.draw_line(Vector2(card.position.x + 6.0, floor_y), Vector2(card.end.x - 6.0, floor_y), Color("#1e2934", 0.72 * alpha), 1.4)
	for bx in range(int(card.position.x + 26.0), int(card.end.x - 16.0), 46):
		canvas.draw_line(Vector2(float(bx), card.position.y + 8.0), Vector2(float(bx), floor_y), Color("#19232d", 0.55 * alpha), 1.0)

	# 扫动的手电光束锥（从左向右柔和扫过破帆布包与露出的半截钢扳手）
	var sweep: float = sin(pip_t * 1.65 - 0.55)
	var beam_src := Vector2(card.position.x + 14.0, card.position.y + 24.0)
	var beam_target := Vector2(card.position.x + 196.0 + sweep * 52.0, card.position.y + 84.0)
	var beam_outer := PackedVector2Array([
		beam_src,
		Vector2(minf(card.end.x - 8.0, beam_target.x + 96.0), card.position.y + 42.0),
		Vector2(minf(card.end.x - 8.0, beam_target.x + 84.0), card.position.y + 124.0),
		Vector2(maxf(card.position.x + 10.0, beam_target.x - 64.0), card.position.y + 124.0),
	])
	var beam_inner := PackedVector2Array([
		beam_src,
		Vector2(minf(card.end.x - 10.0, beam_target.x + 56.0), card.position.y + 56.0),
		Vector2(minf(card.end.x - 10.0, beam_target.x + 48.0), card.position.y + 114.0),
		Vector2(maxf(card.position.x + 14.0, beam_target.x - 36.0), card.position.y + 114.0),
	])
	var flick: float = 0.94 + 0.06 * sin(elapsed * 8.5)
	canvas.draw_colored_polygon(beam_outer, Color(0.98, 0.88, 0.58, 0.13 * flick * alpha))
	canvas.draw_colored_polygon(beam_inner, Color(1.0, 0.93, 0.70, 0.18 * flick * alpha))
	_draw_soft_radial_glow(canvas, beam_target, 64.0, Color("#f8d986"), 0.22 * flick * alpha, 8)

	# 破帆布工具包本体（墙角特写）
	var bag_c := Vector2(card.position.x + 164.0, card.position.y + 92.0)
	var bag_shadow := PackedVector2Array([
		bag_c + Vector2(-58.0, 18.0), bag_c + Vector2(64.0, 18.0),
		bag_c + Vector2(72.0, 26.0), bag_c + Vector2(-50.0, 26.0),
	])
	canvas.draw_colored_polygon(bag_shadow, Color(0.0, 0.0, 0.0, 0.52 * alpha))

	var bag_body := PackedVector2Array([
		bag_c + Vector2(-56.0, -18.0),
		bag_c + Vector2(36.0, -24.0),
		bag_c + Vector2(46.0, 18.0),
		bag_c + Vector2(-48.0, 22.0),
	])
	canvas.draw_colored_polygon(bag_body, Color("#7d735e", alpha))
	canvas.draw_polyline(bag_body, Color("#24201a", alpha), 1.6, true)
	# 帆布翻盖缝线与磨损折痕
	canvas.draw_line(bag_c + Vector2(-46.0, -4.0), bag_c + Vector2(28.0, -9.0), Color("#4f4739", alpha), 1.5, true)
	canvas.draw_line(bag_c + Vector2(-38.0, 8.0), bag_c + Vector2(18.0, 5.0), Color("#595142", alpha), 1.2, true)
	# 帆布包撕裂黑口（露出工具）
	var tear := PackedVector2Array([
		bag_c + Vector2(8.0, -8.0),
		bag_c + Vector2(40.0, -14.0),
		bag_c + Vector2(44.0, 6.0),
		bag_c + Vector2(14.0, 8.0),
	])
	canvas.draw_colored_polygon(tear, Color("#15181c", alpha))
	canvas.draw_line(bag_c + Vector2(6.0, -8.0), bag_c + Vector2(16.0, -13.0), Color("#a89d85", alpha), 1.2)
	canvas.draw_line(bag_c + Vector2(12.0, 9.0), bag_c + Vector2(22.0, 13.0), Color("#a89d85", alpha), 1.2)

	# 从破口探出的半截厚重钢扳手（随手电扫过亮起冷银高光）
	var beam_hit: float = clampf(1.0 - absf(beam_target.x - (bag_c.x + 56.0)) / 96.0, 0.25, 1.0)
	var steel_col: Color = Color("#8f9ea6").lerp(Color("#e8f2f7"), beam_hit * 0.72)
	steel_col.a = alpha
	var w_start := bag_c + Vector2(22.0, 1.0)
	var w_end := bag_c + Vector2(78.0, -22.0)
	canvas.draw_line(w_start, w_end, Color("#2a3238", alpha), 10.5, true)
	canvas.draw_line(w_start, w_end, steel_col, 7.2, true)
	# 扳手开口钳头
	var jaw_c := w_end + Vector2(6.0, -3.0)
	canvas.draw_arc(jaw_c, 11.0, -PI * 0.72, PI * 0.62, 14, steel_col, 5.0, true)
	# 金属反光星点
	if beam_hit > 0.55:
		var glint_c := w_start.lerp(w_end, 0.72)
		var g_len: float = 7.0 * beam_hit
		canvas.draw_line(glint_c + Vector2(-g_len, 0.0), glint_c + Vector2(g_len, 0.0), Color(1.0, 0.98, 0.90, beam_hit * 0.85 * alpha), 1.5, true)
		canvas.draw_line(glint_c + Vector2(0.0, -g_len), glint_c + Vector2(0.0, g_len), Color(1.0, 0.98, 0.90, beam_hit * 0.85 * alpha), 1.5, true)

	# 底部独立说明条（严格不重叠画面主体）
	var cap_rect := Rect2(card.position.x + 2.0, card.end.y - 28.0, card.size.x - 4.0, 26.0)
	canvas.draw_rect(cap_rect, Color("#0a0e14", 0.92 * alpha))
	canvas.draw_line(Vector2(card.position.x + 2.0, cap_rect.position.y), Vector2(card.end.x - 2.0, cap_rect.position.y), Color(GOLD_DIM, 0.45 * alpha), 1.0)
	if font != null:
		canvas.draw_string(
			font,
			Vector2(card.position.x + 14.0, card.end.y - 9.0),
			"手电光扫过破帆布包 · 半截钢扳手",
			HORIZONTAL_ALIGNMENT_LEFT,
			card.size.x - 28.0,
			12,
			Color(GOLD, alpha)
		)
	canvas.draw_rect(card, Color(GOLD, 0.75 * alpha), false, 1.6)


# ------------------------------------------------------------------ 第二幕三枚专属叙事画中画特写卡（右上角 328x152）
static func draw_act2_pip(
	canvas: CanvasItem,
	font: Font,
	mode: String,
	open_t: float,
	elapsed: float
) -> void:
	if mode.is_empty():
		return
	var caption: String = ""
	var accent: Color = GOLD
	match mode:
		"bedroom_lantern":
			caption = "窗外 · 雨夜铁栏后的提灯微光"
			accent = Color("#e8b668")
		"swing_chain":
			caption = "秋千铁链 · 布满老茧的手"
			accent = Color("#e09f56")
		"zhou_log_pen":
			caption = "蓝皮维修记录本 · 每日一行"
			accent = Color("#7ab0d4")
		_:
			return

	var open_norm: float = clampf(open_t * 4.5, 0.0, 1.0)
	var k: float = UiChrome.ease_out_cubic(open_norm)
	var alpha: float = clampf(0.25 + 0.75 * k, 0.0, 1.0)
	var inner: Rect2 = UiChrome.draw_pip_frame(
		canvas,
		font,
		Rect2(584.0, 60.0, 328.0, 152.0),
		caption,
		accent,
		open_norm,
		elapsed
	)

	match mode:
		"bedroom_lantern":
			_draw_pip_bedroom_lantern(canvas, inner, alpha, elapsed)
		"swing_chain":
			_draw_pip_swing_chain(canvas, inner, alpha, elapsed)
		"zhou_log_pen":
			_draw_pip_zhou_log_pen(canvas, font, inner, alpha, open_t, elapsed)


static func _draw_pip_bedroom_lantern(
	canvas: CanvasItem,
	inner: Rect2,
	alpha: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var w: float = inner.size.x
	var h: float = inner.size.y

	# 漆黑雨夜窗外天色与远端地面影
	canvas.draw_rect(inner, Color(0.025, 0.038, 0.06, alpha))
	canvas.draw_rect(Rect2(x0, y0 + 78.0, w, h - 78.0), Color(0.045, 0.065, 0.09, alpha))

	# 远处暗影树冠与游乐场轮廓
	canvas.draw_circle(Vector2(x0 + 54.0, y0 + 70.0), 22.0, Color(0.06, 0.09, 0.12, alpha))
	canvas.draw_circle(Vector2(x0 + 96.0, y0 + 74.0), 18.0, Color(0.055, 0.08, 0.11, alpha))
	canvas.draw_line(Vector2(x0 + 186.0, y0 + 48.0), Vector2(x0 + 244.0, y0 + 48.0), Color(0.11, 0.15, 0.20, alpha), 2.2)
	canvas.draw_line(Vector2(x0 + 190.0, y0 + 48.0), Vector2(x0 + 182.0, y0 + 82.0), Color(0.10, 0.14, 0.19, alpha), 1.8)
	canvas.draw_line(Vector2(x0 + 240.0, y0 + 48.0), Vector2(x0 + 248.0, y0 + 82.0), Color(0.10, 0.14, 0.19, alpha), 1.8)

	# 铁栏深处摇曳的微弱琥珀提灯光（位于铁围栏后面）
	var flicker: float = 0.76 + 0.14 * sin(elapsed * 7.6) + 0.10 * sin(elapsed * 13.7)
	var lantern_c := Vector2(x0 + 216.0 + sin(elapsed * 1.1) * 2.8, y0 + 68.0 + cos(elapsed * 1.5) * 1.0)
	_draw_soft_radial_glow(canvas, lantern_c, 28.0, Color("#f29d38"), 0.42 * flicker * alpha, 7)
	canvas.draw_circle(lantern_c, 8.5, Color(1.0, 0.80, 0.40, 0.44 * flicker * alpha))
	canvas.draw_circle(lantern_c, 3.0, Color(1.0, 0.93, 0.72, 0.90 * flicker * alpha))
	canvas.draw_circle(lantern_c, 1.5, Color(1.0, 0.98, 0.88, alpha))

	# 铁栏杆前景剪影（挡在微光之前）
	canvas.draw_line(Vector2(x0 + 8.0, y0 + 74.0), Vector2(x0 + w - 8.0, y0 + 74.0), Color(0.14, 0.19, 0.25, alpha), 2.2)
	canvas.draw_line(Vector2(x0 + 8.0, y0 + 98.0), Vector2(x0 + w - 8.0, y0 + 98.0), Color(0.14, 0.19, 0.25, alpha), 2.0)
	for rx in range(int(x0 + 20.0), int(x0 + w - 10.0), 22):
		canvas.draw_line(Vector2(float(rx), y0 + 62.0), Vector2(float(rx), y0 + 108.0), Color(0.12, 0.17, 0.22, alpha), 2.6)
		canvas.draw_line(Vector2(float(rx) + 1.0, y0 + 62.0), Vector2(float(rx) + 1.0, y0 + 108.0), Color(0.32, 0.42, 0.52, 0.30 * alpha), 1.0)

	# 窗玻璃冷斜反光与老木十字窗棂
	canvas.draw_line(Vector2(x0 + 24.0, y0 + 16.0), Vector2(x0 + 74.0, y0 + 66.0), Color(0.68, 0.82, 0.94, 0.12 * alpha), 3.0, true)
	canvas.draw_line(Vector2(x0 + 44.0, y0 + 14.0), Vector2(x0 + 82.0, y0 + 52.0), Color(0.68, 0.82, 0.94, 0.08 * alpha), 1.8, true)

	# 沾满细碎雨滴与滑落水痕的玻璃表面
	var drops: Array[Vector2] = [
		Vector2(28.0, 22.0), Vector2(62.0, 38.0), Vector2(94.0, 18.0),
		Vector2(124.0, 44.0), Vector2(40.0, 74.0), Vector2(88.0, 88.0),
		Vector2(118.0, 72.0), Vector2(168.0, 24.0), Vector2(196.0, 40.0),
		Vector2(236.0, 20.0), Vector2(276.0, 36.0), Vector2(292.0, 62.0),
		Vector2(174.0, 84.0), Vector2(258.0, 86.0), Vector2(286.0, 96.0),
		Vector2(138.0, 96.0), Vector2(54.0, 102.0), Vector2(210.0, 102.0),
	]
	for di in drops.size():
		var dp: Vector2 = inner.position + drops[di]
		var r_drop: float = 1.6 if di % 3 != 0 else 2.2
		canvas.draw_circle(dp, r_drop, Color(0.58, 0.72, 0.86, 0.42 * alpha))
		canvas.draw_circle(dp + Vector2(-0.5, -0.5), 0.7, Color(0.92, 0.96, 1.0, 0.70 * alpha))
	for ti in 4:
		var tx: float = x0 + 48.0 + float(ti) * 72.0
		var ty_off: float = fposmod(elapsed * 8.0 + float(ti) * 19.0, 32.0)
		var ty0: float = y0 + 16.0 + ty_off
		canvas.draw_line(Vector2(tx, ty0), Vector2(tx, minf(y0 + h - 8.0, ty0 + 14.0)), Color(0.62, 0.78, 0.90, 0.30 * alpha), 1.1, true)

	# 窗框与十字木棂
	canvas.draw_rect(inner, Color(0.20, 0.15, 0.11, alpha), false, 4.0)
	canvas.draw_line(Vector2(x0 + 150.0, y0), Vector2(x0 + 150.0, y0 + h), Color(0.22, 0.17, 0.13, alpha), 3.6)
	canvas.draw_line(Vector2(x0, y0 + 56.0), Vector2(x0 + w, y0 + 56.0), Color(0.22, 0.17, 0.13, alpha), 3.2)


static func _draw_pip_swing_chain(
	canvas: CanvasItem,
	inner: Rect2,
	alpha: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var w: float = inner.size.x
	var h: float = inner.size.y

	# 暗夜背景与左侧提灯暖光侧照
	canvas.draw_rect(inner, Color(0.045, 0.06, 0.085, alpha))
	var glow_c := Vector2(x0 + 108.0, y0 + 58.0)
	var pulse: float = 0.92 + 0.08 * sin(elapsed * 5.2)
	_draw_soft_radial_glow(canvas, glow_c, 52.0, Color("#eb9d3d"), 0.34 * pulse * alpha, 8)

	# 下方隐约可见的旧木秋千板边沿
	canvas.draw_rect(Rect2(x0 + 78.0, y0 + 104.0, 108.0, 10.0), Color(0.24, 0.18, 0.13, alpha))
	canvas.draw_line(Vector2(x0 + 78.0, y0 + 104.0), Vector2(x0 + 186.0, y0 + 104.0), Color(0.55, 0.43, 0.28, 0.55 * alpha), 1.2)

	# 竖直悬挂的 5 节锈蚀粗铁链环
	var sway: float = sin(elapsed * 1.55) * 1.2
	var chain_x: float = x0 + 132.0
	for li in 5:
		var cy: float = y0 + 14.0 + float(li) * 21.0
		var cx: float = chain_x + sway * (float(li) * 0.25)
		var is_flat: bool = (li % 2 == 1)
		var rx: float = 6.5 if is_flat else 9.0
		var ry: float = 12.5
		var link_r := Rect2(cx - rx, cy - ry, rx * 2.0, ry * 2.0)
		canvas.draw_rect(link_r, Color(0.19, 0.22, 0.25, alpha), false, 3.6)
		canvas.draw_line(Vector2(cx - rx + 1.0, cy - 6.0), Vector2(cx - rx + 1.0, cy + 6.0), Color(0.55, 0.29, 0.17, alpha), 2.4, true)
		canvas.draw_line(Vector2(cx - rx, cy - 4.0), Vector2(cx - rx, cy + 4.0), Color(0.95, 0.78, 0.48, 0.52 * pulse * alpha), 1.1, true)

	# 老周穿着旧夹克袖口伸出的粗粝手掌，拇指轻轻停在锈铁链环上
	var sleeve := PackedVector2Array([
		Vector2(x0 + 246.0, y0 + 36.0),
		Vector2(x0 + w, y0 + 28.0),
		Vector2(x0 + w, y0 + 96.0),
		Vector2(x0 + 236.0, y0 + 88.0),
	])
	canvas.draw_colored_polygon(sleeve, Color(0.28, 0.31, 0.27, alpha))
	canvas.draw_line(Vector2(x0 + 246.0, y0 + 36.0), Vector2(x0 + 236.0, y0 + 88.0), Color(0.14, 0.16, 0.14, alpha), 2.2, true)

	var palm := PackedVector2Array([
		Vector2(x0 + 168.0, y0 + 46.0),
		Vector2(x0 + 244.0, y0 + 42.0),
		Vector2(x0 + 238.0, y0 + 84.0),
		Vector2(x0 + 176.0, y0 + 86.0),
		Vector2(x0 + 150.0, y0 + 70.0),
	])
	canvas.draw_colored_polygon(palm, Color(0.73, 0.56, 0.43, alpha))
	# 握在链环旁侧的其余四指轮廓
	for fi in 3:
		var fy: float = y0 + 66.0 + float(fi) * 7.5
		canvas.draw_line(Vector2(x0 + 178.0, fy), Vector2(x0 + 144.0, fy + 1.5), Color(0.67, 0.50, 0.38, alpha), 5.8, true)
		canvas.draw_line(Vector2(x0 + 178.0, fy), Vector2(x0 + 144.0, fy + 1.5), Color(0.36, 0.25, 0.18, 0.55 * alpha), 1.0, true)

	# 轻搭在中间铁链节上的老周大拇指（指腹厚茧高光与关节纹路）
	var thumb_base := Vector2(x0 + 186.0, y0 + 54.0)
	var thumb_tip := Vector2(x0 + 135.0 + sway * 0.5, y0 + 57.0)
	canvas.draw_line(thumb_base, thumb_tip, Color(0.79, 0.62, 0.48, alpha), 10.5, true)
	canvas.draw_circle(thumb_tip, 5.2, Color(0.82, 0.65, 0.51, alpha))
	# 指腹老茧与暖灯边缘高光
	canvas.draw_circle(thumb_tip + Vector2(3.0, 2.2), 3.4, Color(0.90, 0.77, 0.63, 0.75 * alpha))
	canvas.draw_line(thumb_base + Vector2(-22.0, -2.0), thumb_base + Vector2(-20.0, 3.0), Color(0.42, 0.30, 0.22, 0.70 * alpha), 1.2, true)
	canvas.draw_line(thumb_base + Vector2(-8.0, -3.0), thumb_tip + Vector2(6.0, -4.0), Color(0.98, 0.84, 0.56, 0.55 * pulse * alpha), 1.3, true)


static func _draw_pip_zhou_log_pen(
	canvas: CanvasItem,
	font: Font,
	inner: Rect2,
	alpha: float,
	open_t: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y

	# 深夜背景与落在记录本纸面上的提灯暖光圈
	canvas.draw_rect(inner, Color(0.05, 0.07, 0.095, alpha))
	_draw_soft_radial_glow(canvas, Vector2(x0 + 128.0, y0 + 60.0), 54.0, Color("#f2be66"), 0.28 * alpha, 8)

	# 磨损蓝皮维修记录本（摊开两页）
	var cover := Rect2(x0 + 18.0, y0 + 14.0, 214.0, 92.0)
	canvas.draw_rect(Rect2(cover.position + Vector2(3.0, 4.0), cover.size), Color(0.02, 0.03, 0.04, 0.52 * alpha))
	canvas.draw_rect(cover, Color(0.17, 0.30, 0.44, alpha))
	canvas.draw_rect(cover, Color(0.32, 0.48, 0.64, 0.65 * alpha), false, 1.2)

	var page_l := Rect2(cover.position.x + 5.0, cover.position.y + 5.0, 99.0, 82.0)
	var page_r := Rect2(cover.position.x + 110.0, cover.position.y + 5.0, 99.0, 82.0)
	canvas.draw_rect(page_l, Color(0.91, 0.87, 0.77, alpha))
	canvas.draw_rect(page_r, Color(0.93, 0.89, 0.80, alpha))
	canvas.draw_line(Vector2(cover.position.x + 107.0, cover.position.y + 4.0), Vector2(cover.position.x + 107.0, cover.end.y - 4.0), Color(0.26, 0.31, 0.36, alpha), 2.0)

	# 页内横线格与前几行微淡历史记录墨迹
	for li in 5:
		var ly: float = page_r.position.y + 16.0 + float(li) * 14.0
		canvas.draw_line(Vector2(page_l.position.x + 5.0, ly), Vector2(page_l.end.x - 5.0, ly), Color(0.56, 0.68, 0.78, 0.52 * alpha), 1.0)
		canvas.draw_line(Vector2(page_r.position.x + 5.0, ly), Vector2(page_r.end.x - 5.0, ly), Color(0.56, 0.68, 0.78, 0.52 * alpha), 1.0)
		if li < 3:
			canvas.draw_line(Vector2(page_l.position.x + 9.0, ly - 5.0), Vector2(page_l.end.x - 14.0, ly - 5.0), Color(0.24, 0.28, 0.34, 0.58 * alpha), 1.2)
		if li < 2:
			canvas.draw_line(Vector2(page_r.position.x + 8.0, ly - 5.0), Vector2(page_r.end.x - 16.0, ly - 5.0), Color(0.24, 0.28, 0.34, 0.58 * alpha), 1.2)

	# 正在落笔写下的当夜一行："灯全试过，无异常。"
	var target_line: String = "灯全试过，无异常。"
	var write_p: float = clampf(open_t / 0.72, 0.0, 1.0)
	var chars_shown: int = clampi(int(round(write_p * float(target_line.length()))), 1, target_line.length())
	var written: String = target_line.left(chars_shown)
	var text_pos := Vector2(page_r.position.x + 5.0, page_r.position.y + 53.0)
	if font != null:
		canvas.draw_string(font, text_pos, written, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.13, 0.17, 0.24, alpha))

	# 跟随落笔末尾位置的圆珠笔/钢笔与老周握笔的手指
	var written_w: float = _measure_text(font, written, 9)
	var nib_wobble: float = sin(elapsed * 14.0) * (1.2 if write_p < 0.98 else 0.25)
	var nib_pt := Vector2(minf(page_r.end.x - 6.0, text_pos.x + written_w + 2.0 + nib_wobble), text_pos.y - 2.0)
	var pen_top := nib_pt + Vector2(54.0, -44.0)
	var pen_mid := nib_pt.lerp(pen_top, 0.24)

	canvas.draw_line(nib_pt, pen_mid, Color(0.76, 0.78, 0.80, alpha), 2.2, true)
	canvas.draw_line(pen_mid, pen_top, Color(0.16, 0.24, 0.34, alpha), 5.6, true)
	canvas.draw_line(pen_mid, pen_mid + Vector2(6.0, -5.0), Color(0.84, 0.72, 0.44, alpha), 5.8, true)
	canvas.draw_circle(nib_pt, 1.3, Color(0.14, 0.18, 0.28, alpha))

	# 握笔的粗糙手指（食指、拇指从右侧稳稳夹住笔杆）
	var grip_c := nib_pt.lerp(pen_top, 0.46)
	canvas.draw_circle(grip_c + Vector2(22.0, 12.0), 13.0, Color(0.72, 0.55, 0.42, alpha))
	canvas.draw_line(grip_c + Vector2(20.0, 2.0), grip_c + Vector2(-2.0, 3.0), Color(0.79, 0.62, 0.48, alpha), 6.2, true)
	canvas.draw_line(grip_c + Vector2(22.0, 14.0), grip_c + Vector2(2.0, 9.0), Color(0.75, 0.58, 0.45, alpha), 6.8, true)
	canvas.draw_line(grip_c + Vector2(20.0, 2.0), grip_c + Vector2(-2.0, 3.0), Color(0.42, 0.30, 0.22, 0.55 * alpha), 1.0, true)


# ------------------------------------------------------------------ 全状态零重叠中文标签布局层
static func _draw_playground_labels(
	canvas: CanvasItem,
	font: Font,
	placed: Array[Rect2],
	time_mode: String,
	lit_mask: int,
	lit_count: int,
	zhou_visible: bool,
	zhou_pos: Vector2,
	zhou_action: String,
	zhou_ritual_step: int,
	shed_mirrors_taken: bool,
	shed_hairpin_taken: bool,
	sign_illuminated: bool,
	sign_placed_by_zhou: bool,
	kid_bike_t: float,
	route_a_peek: bool,
	route_b_peek: bool,
	show_npcs: bool,
	end_b_inset_rect: Rect2
) -> void:
	var is_day: bool = time_mode == "day"
	var is_dawn: bool = time_mode == "ending_a_dawn"
	var is_end_b: bool = time_mode == "ending_b_focus"
	var is_night: bool = (time_mode == "night") or is_end_b
	var west_lit: bool = (lit_mask & 1) != 0

	# 结局 B 静默聚焦模式：只保留极精炼诗意标注，零杂讯零重叠
	if is_end_b:
		var sky_x: float = clampf(zhou_pos.x - 170.0, 140.0, 620.0)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(sky_x, 76.0), "夜色 · 四盏路灯静静亮着", GOLD, 11)
		if end_b_inset_rect.size.x > 0.0:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(end_b_inset_rect.get_center().x, end_b_inset_rect.position.y - 16.0), "特写 · 已经拧平的螺丝", GOLD, 11)
		if zhou_visible:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, zhou_pos + Vector2(0.0, -76.0), "老周（旋紧已平螺丝）", GOLD, 11)
		if sign_placed_by_zhou:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, zhou_pos + Vector2(-46.0, 38.0), "脚边 · 锈蚀警示牌", PAPER, 10)
		return

	# 结局 A 晨光余灯模式
	if is_dawn:
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(106.0, 420.0), "← 回老宅", GOLD, 12)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(480.0, 72.0), "晨光 · 四盏路灯依然亮着", GOLD, 12)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(630.0, 268.0), "旧秋千", PAPER, 11)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(484.0, 482.0), "施工围挡 · 设施老化，请勿靠近", GOLD, 11)
		if zhou_visible:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, zhou_pos + Vector2(0.0, -84.0), "老周（静坐角落）", PAPER, 11)
		return

	# 常规白昼 / 夜晚探索标注（静态优先占位，动态角色随后顺滑避让）
	_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(106.0, 420.0), "← 回老宅", GOLD, 12)

	if is_day:
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(392.0, 108.0), "碎灯罩路灯（线路外露）", GOLD, 11)
		if show_npcs:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(196.0, 136.0), "小卖部老板", PAPER, 11)
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(292.0, 480.0), "街口婆婆", PAPER, 11)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(630.0, 268.0), "秋千（松动螺丝 · 锈链）", GOLD, 11)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(436.0, 314.0), "旧电路书 · 废灯罩", PAPER, 10)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(538.0, 368.0), "磨损维修记录本（反光）", GOLD, 10)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(342.0, 398.0), "旧童鞋与铁皮玩具", PAPER, 10)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(966.0, 150.0), "废弃工具棚（上锁）", Color("#cfd6d2"), 10)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(1054.0, 426.0), "东侧旧电路箱", GOLD, 11)
		# 白昼极东歪角警示牌：不加亮金标签（自然隐没在墙影里）
	elif is_night:
		if show_npcs:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(292.0, 480.0), "街口婆婆", PAPER, 11)

		if lit_count == 0 or route_a_peek:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(286.0, 286.0), "墙后观察点（破帆布包）", GOLD if route_a_peek else PAPER, 10)
		if lit_count == 0 or route_b_peek:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(766.0, 488.0), "围栏换位观察点", GOLD if route_b_peek else PAPER, 10)

		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(630.0, 268.0), "旧秋千", PAPER if (lit_mask & 2) != 0 else Color("#95a6b5"), 11)

		if west_lit:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(436.0, 314.0), "旧电路书 · 废灯罩", PAPER, 10)
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(342.0, 398.0), "旧童鞋与铁皮玩具", PAPER, 10)
		if west_lit or (lit_mask & 2) != 0:
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(544.0, 368.0), "蓝皮维修记录本（可借光重读）", GOLD, 10)

		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(1054.0, 426.0), "东侧旧电路箱（已通电）" if lit_count >= 4 else "东侧旧电路箱", GOLD, 11)

		if lit_count >= 4:
			var shed_tag: String = "废弃工具棚（镜片已取）" if shed_mirrors_taken else "废弃工具棚 · 镜面碎片"
			_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(966.0, 150.0), shed_tag, PAPER if shed_mirrors_taken else GOLD, 10)
			if not shed_hairpin_taken:
				_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(988.0, 286.0), "棚角 · 孙女旧发夹", Color("#f2adc2"), 10)
			if sign_illuminated:
				_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(1216.0, 366.0), "反光镜片", GOLD, 10)
				_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(1354.0, 214.0), "已照亮 · 锈蚀警示牌", GOLD, 11)
			else:
				_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(1354.0, 214.0), "歪角阴影 · 锈蚀金属牌", Color("#c2ccd4"), 10, 0.78, Color(0.62, 0.72, 0.80, 0.45))

	# 动态角色标签：老周（根据动作显示简明提示并自动防重叠）
	if zhou_visible:
		var z_tag: String = "老周"
		match zhou_action:
			"crouch_parts": z_tag = "老周（捡拾零件）"
			"touch_swing": z_tag = "老周（抚摸秋千）"
			"test_lamp": z_tag = "老周（抬手试灯）"
			"write_log": z_tag = "老周（记维修本）"
			"look_up": z_tag = "老周（抬头看灯）"
			"turn_screw": z_tag = "老周（旋拧螺丝）"
			_: z_tag = "老周（提灯巡检）" if is_night else "老周"
		var z_tag_y: float = -66.0 if (zhou_action == "crouch_parts" or zhou_action == "turn_screw") else -90.0
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, zhou_pos + Vector2(0.0, z_tag_y), z_tag, GOLD if is_night else PAPER, 11)
		if zhou_action == "test_lamp" and zhou_ritual_step >= 1:
			_place_pill(
				canvas,
				font,
				placed,
				AREA_1_SIZE.x,
				zhou_pos + Vector2(68.0, -72.0),
				"试灯 %d/3" % zhou_ritual_step,
				Color("#ffe59a"),
				10,
				0.84,
				Color(0.95, 0.80, 0.45, 0.65)
			)

	# 白天飞驰骑车小孩标签（贴在路下沿 y=514，与街口婆婆 y=480 完全错层零重叠）
	if is_day and kid_bike_t > 0.0 and kid_bike_t < 1.0:
		var kid_x: float = lerpf(150.0, 1340.0, kid_bike_t)
		_place_pill(canvas, font, placed, AREA_1_SIZE.x, Vector2(kid_x, 514.0), "骑车路过的小孩", PAPER, 10)
