extends RefCounted

## 100% 程序化 2D 美术绘制与中文清晰标注（零外部 PNG 美术依赖）。
## 覆盖：主角四/八向步行、镇口、1860px 可卷动小镇老街、老宅门前与三步泥脚印、客厅、卧室及特写界面。

const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")

const INK := Color("#1e292a")
const INK_DARK := Color("#141b1d")
const PAPER := Color("#f1e5cd")
const PAPER_WARM := Color("#e5d4b3")
const GOLD := Color("#edc486")
const GOLD_DIM := Color("#a98d63")
const RED := Color("#b8564a")
const GREEN := Color("#5c7770")
const SKIN := Color("#dfb387")
const COAT := Color("#45615e")
const COAT_SHADE := Color("#314644")
const HAIR := Color("#2c2523")
const SCARF := Color("#e2d1b1")

static var _width_cache: Dictionary = {}

# 0 上 / 1 下 / 2 右 / 3 左 / 4 右上 / 5 左上 / 6 右下 / 7 左下
static func facing(motion: Vector2, previous: int) -> int:
	if motion.is_zero_approx():
		return previous
	var ax: float = absf(motion.x)
	var ay: float = absf(motion.y)
	if ax < 0.25 and ay < 0.25:
		return previous
	var h: int = -1
	if motion.x > 0.25:
		h = 2
	elif motion.x < -0.25:
		h = 3
	var v: int = -1
	if motion.y < -0.25:
		v = 0
	elif motion.y > 0.25:
		v = 1
	if h == -1:
		return v
	if v == -1:
		return h
	if v == 0:
		return 4 if h == 2 else 5
	if v == 1:
		return 6 if h == 2 else 7
	return previous

static func facing_vector(direction: int) -> Vector2:
	match direction:
		0: return Vector2(0, -1)
		1: return Vector2(0, 1)
		2: return Vector2(1, 0)
		3: return Vector2(-1, 0)
		4: return Vector2(0.7, -0.7)
		5: return Vector2(-0.7, -0.7)
		6: return Vector2(0.7, 0.7)
		7: return Vector2(-0.7, 0.7)
	return Vector2.ZERO

static func _measure(font: Font, text: String, size: int) -> float:
	if font == null or text.is_empty():
		return 0.0
	var key := "%s|%d" % [text, size]
	if _width_cache.has(key):
		return float(_width_cache[key])
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if _width_cache.size() > 256:
		_width_cache.clear()
	_width_cache[key] = w
	return w

static func _label_pill(canvas: CanvasItem, font: Font, pos: Vector2, text: String, color: Color = PAPER, font_size: int = 11, bg_alpha: float = 0.80, border_color: Color = Color(0.93, 0.77, 0.53, 0.36)) -> void:
	label_pill(canvas, font, pos, text, color, font_size, bg_alpha, border_color)

static func label_pill(canvas: CanvasItem, font: Font, pos: Vector2, text: String, color: Color = PAPER, font_size: int = 11, bg_alpha: float = 0.80, border_color: Color = Color(0.93, 0.77, 0.53, 0.36)) -> void:
	if font == null or text.is_empty():
		return
	var tw := _measure(font, text, font_size)
	var pw := tw + 12.0
	var ph := float(font_size) + 6.0
	var rect := Rect2(pos.x - pw * 0.5, pos.y - ph * 0.5, pw, ph)
	canvas.draw_rect(rect, Color(0.08, 0.11, 0.12, bg_alpha))
	canvas.draw_rect(rect, border_color, false, 1.0)
	canvas.draw_string(font, Vector2(rect.position.x + 6.0, rect.position.y + float(font_size) + 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

static func draw_ground_shadow(canvas: CanvasItem, at: Vector2, rx: float, alpha: float = 0.28) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.32))
	canvas.draw_circle(Vector2.ZERO, rx, Color(0.08, 0.10, 0.11, alpha))
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_player(canvas: CanvasItem, font: Font, foot: Vector2, direction: int, height: float, walk_dist: float, moving: bool, sitting: bool, carrying_bag: bool, show_tag: bool = true) -> void:
	var s: float = height / 104.0
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var breath: float = sin(t_sec * 2.2) if not moving else 0.0
	var blinking: bool = fmod(t_sec, 3.9) < 0.11
	var phase: float = walk_dist * 0.14
	var swing: float = sin(phase) if moving else 0.0
	var bob: float = absf(sin(phase)) * 2.6 * s if moving else breath * 0.65 * s
	var lean: float = 0.0
	if moving:
		if direction in [1, 6, 7]:
			lean = 0.04
		elif direction in [0, 4, 5]:
			lean = -0.03
		elif direction == 2:
			lean = 0.03
		elif direction == 3:
			lean = -0.03

	var h_face: int = 0
	if direction in [2, 4, 6]:
		h_face = 1
	elif direction in [3, 5, 7]:
		h_face = -1
	var facing_back: bool = direction in [0, 4, 5]

	draw_ground_shadow(canvas, foot + Vector2(swing * 2.5 * s, 1.0), (14.0 + breath * 0.35) * s, 0.32)

	# 步行时脚跟后方扬起两粒柔和微尘
	if moving and not sitting:
		var move_dir: Vector2 = facing_vector(direction)
		if move_dir.is_zero_approx():
			move_dir = Vector2(0.0, 1.0)
		var back_dir: Vector2 = -move_dir
		for di: int in range(2):
			var dp: float = fposmod(walk_dist * 0.034 + float(di) * 0.5, 1.0)
			var heel_side: float = (-3.6 if di == 0 else 3.6) * s
			var dust_pos: Vector2 = foot + Vector2(
				back_dir.x * (5.5 + dp * 11.0) * s + heel_side * (1.0 - absf(back_dir.x) * 0.45),
				back_dir.y * (2.2 + dp * 4.2) * s - dp * 3.0 * s
			)
			var dust_r: float = (1.5 + dp * 2.1) * s
			var dust_a: float = sin(dp * PI) * 0.20
			canvas.draw_circle(dust_pos, dust_r, Color(0.86, 0.80, 0.68, dust_a))

	if sitting:
		var seat_breath: float = sin(t_sec * 2.2) * 0.65 * s
		var seat: Vector2 = foot + Vector2(0.0, -14.0 * s)
		ArtKit.draw_character(canvas, seat + Vector2(0.0, 20.0 * s), COAT, HAIR, {
			"height": height * 0.88,
			"facing": 0,
			"scarf": true,
			"scarf_color": SCARF,
			"squat": 0.42,
			"emotion": "warm",
		})
		# 抬手看表
		canvas.draw_line(seat + Vector2(9.0 * s, -28.0 * s - seat_breath), seat + Vector2(18.0 * s, -38.0 * s - seat_breath * 0.6), COAT, 5.0 * s, true)
		canvas.draw_circle(seat + Vector2(18.0 * s, -38.0 * s - seat_breath * 0.6), 2.8 * s, SKIN)
		var sec_ang: float = float(int(Time.get_ticks_msec() / 500) % 60) * TAU / 60.0 - PI * 0.5
		draw_watch(canvas, seat + Vector2(21.0 * s, -41.0 * s - seat_breath * 0.6), 7.0 * s, 5.5 * TAU / 12.0 - PI * 0.5, 30.0 * TAU / 60.0 - PI * 0.5, sec_ang)
		return

	ArtKit.draw_character(canvas, foot, COAT, HAIR, {
		"height": height,
		"facing": h_face,
		"facing_back": facing_back,
		"walk_dist": walk_dist,
		"moving": moving,
		"carrying_bag": carrying_bag,
		"scarf": true,
		"scarf_color": SCARF,
		"shirt": Color("#ede4d2"),
		"pants": Color("#2a3438"),
		"shoe": Color("#1d2024"),
	})

	if show_tag:
		label_pill(canvas, font, foot + Vector2(0, -height - 14.0), "旅人（我）", Color(PAPER, 0.86), 10, 0.56, Color(GOLD_DIM, 0.28))

static func draw_watch(canvas: CanvasItem, center: Vector2, radius: float, hour_angle: float = PI * 0.42, minute_angle: float = PI * 0.5, second_angle: float = -PI * 0.5) -> void:
	canvas.draw_circle(center, radius, Color("#836649"), true, -1, true)
	canvas.draw_circle(center, radius * 0.92, Color("#c7a265"), false, maxf(1.2, radius * 0.08))
	canvas.draw_circle(center, radius * 0.85, PAPER, true, -1, true)
	for i in 12:
		var mark := Vector2.from_angle(TAU * float(i) / 12.0 - PI * 0.5)
		var inner := 0.65 if i % 3 == 0 else 0.73
		canvas.draw_line(center + mark * radius * inner, center + mark * radius * 0.81, INK, 1.7 if i % 3 == 0 else 1.0, true)
	canvas.draw_line(center, center + Vector2.from_angle(hour_angle) * radius * 0.48, INK, maxf(1.8, radius * 0.08), true)
	canvas.draw_line(center, center + Vector2.from_angle(minute_angle) * radius * 0.67, INK, maxf(1.4, radius * 0.055), true)
	canvas.draw_line(center, center + Vector2.from_angle(second_angle) * radius * 0.72, RED, maxf(1.0, radius * 0.03), true)
	canvas.draw_circle(center, maxf(2.0, radius * 0.07), INK)

# ------------------------------------------------------------------ Area 0: 镇口 (960x540)
static func draw_area_0(canvas: CanvasItem, font: Font, elapsed: float, phase: int, _sign_seen: bool) -> void:
	var dusk := 1.0 if phase == 2 else 0.0
	# 柔和午后/傍晚天空渐变条带
	var sky_top := Color("#6f93a1").lerp(Color("#4f3842"), dusk * 0.78)
	var sky_mid := Color("#a8bcc0").lerp(Color("#a85d46"), dusk * 0.78)
	var sky_low := Color("#e4d8bd").lerp(Color("#eb9a5c"), dusk * 0.78)
	for band in 8:
		var t0 := float(band) / 8.0
		var col := sky_top.lerp(sky_mid, clampf(t0 * 1.8, 0.0, 1.0)) if t0 < 0.55 else sky_mid.lerp(sky_low, (t0 - 0.55) / 0.45)
		canvas.draw_rect(Rect2(0.0, t0 * 240.0, 960.0, 32.0), col)
	# 低垂暖阳光晕
	var sun_pos := Vector2(745.0, 118.0 + dusk * 44.0)
	canvas.draw_circle(sun_pos, 64.0, Color(1.0, 0.88, 0.62, 0.16 + dusk * 0.10))
	canvas.draw_circle(sun_pos, 34.0, Color(1.0, 0.92, 0.72, 0.28 + dusk * 0.12))
	canvas.draw_circle(sun_pos, 14.0, Color(1.0, 0.96, 0.84, 0.58))

	# 远山双层剪影
	var far_hills := PackedVector2Array([
		Vector2(0, 240), Vector2(0, 178), Vector2(115, 146), Vector2(245, 168),
		Vector2(410, 130), Vector2(585, 162), Vector2(760, 134), Vector2(900, 156), Vector2(960, 148), Vector2(960, 240),
	])
	canvas.draw_colored_polygon(far_hills, Color("#789091").lerp(Color("#5c4443"), dusk * 0.72))
	var hills := PackedVector2Array([
		Vector2(0, 240), Vector2(0, 194), Vector2(150, 162), Vector2(290, 184),
		Vector2(460, 152), Vector2(650, 178), Vector2(830, 156), Vector2(960, 176), Vector2(960, 240),
	])
	canvas.draw_colored_polygon(hills, Color("#607675").lerp(Color("#473735"), dusk * 0.68))

	# 远处老镇青瓦屋脊天际线剪影（穿插路边刚刷白墙的新盖楼房）
	for i in 14:
		var rx := 18.0 + float(i) * 68.0
		var rw := 48.0 + float((i * 11) % 18)
		var rh := 22.0 + float((i * 17) % 26)
		if i in [2, 9, 13]:
			# 路边新盖的小楼，白墙在阴天里显得格外刺眼
			var nh := rh + 24.0
			var new_wall := Color("#e6eae8").lerp(Color("#b8b3ad"), dusk * 0.48)
			canvas.draw_rect(Rect2(rx + 2.0, 240.0 - nh, rw - 2.0, nh), new_wall)
			canvas.draw_rect(Rect2(rx, 240.0 - nh - 4.0, rw + 2.0, 5.0), Color("#b4bec2").lerp(Color("#807c7d"), dusk * 0.45))
			canvas.draw_rect(Rect2(rx + 2.0, 240.0 - nh, rw - 2.0, nh), Color(0.28, 0.32, 0.34, 0.55), false, 1.0)
			for wy in [10.0, 24.0]:
				canvas.draw_rect(Rect2(rx + 10.0, 240.0 - nh + wy, 10.0, 8.0), Color("#6d8c9c").lerp(Color("#f0b563"), dusk * 0.45))
				canvas.draw_rect(Rect2(rx + rw - 20.0, 240.0 - nh + wy, 10.0, 8.0), Color("#6d8c9c"))
			continue
		var wall_c := Color("#4c5b5d").lerp(Color("#352c2d"), dusk * 0.62)
		var roof_c := Color("#333d40").lerp(Color("#251f22"), dusk * 0.62)
		canvas.draw_rect(Rect2(rx, 240.0 - rh, rw, rh), wall_c)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(rx - 5.0, 240.0 - rh + 1.0), Vector2(rx + rw * 0.5, 224.0 - rh), Vector2(rx + rw + 5.0, 240.0 - rh + 1.0),
		]), roof_c)
		# 翘角瓦脊线与暮色暖窗
		canvas.draw_line(Vector2(rx - 5.0, 240.0 - rh + 1.0), Vector2(rx + rw + 5.0, 240.0 - rh + 1.0), Color(0.16, 0.20, 0.21, 0.6), 1.4)
		if dusk > 0.2 and i % 3 == 1:
			canvas.draw_rect(Rect2(rx + rw * 0.36, 240.0 - rh + 8.0, 7.0, 7.0), Color(1.0, 0.80, 0.44, 0.68 * dusk))

	# 地面草坡与石板广场
	canvas.draw_rect(Rect2(0, 240, 960, 300), Color("#6a7a60").lerp(Color("#524a36"), dusk * 0.55))
	# 远端路基土坡过渡
	canvas.draw_rect(Rect2(0, 240, 960, 24), Color("#5c6d54").lerp(Color("#474131"), dusk * 0.55))
	canvas.draw_rect(Rect2(60, 286, 840, 206), Color("#9d9788").lerp(Color("#8c735c"), dusk * 0.45))
	canvas.draw_rect(Rect2(60, 286, 840, 6), Color("#7a7467"))
	canvas.draw_rect(Rect2(60, 488, 840, 5), Color("#706a5d"))
	# 石板路接缝与路缘石
	for row in range(298, 488, 28):
		canvas.draw_line(Vector2(66, row), Vector2(894, row), Color(0.28, 0.27, 0.24, 0.25), 1.5)
		var shift := (row / 28) % 2 * 26
		for col in range(84 + shift, 880, 56):
			canvas.draw_line(Vector2(col, row), Vector2(col, minf(490, row + 28)), Color(0.28, 0.27, 0.24, 0.22), 1.4)

	# 离开中巴留下的淡淡双轮印（向左逐渐变浅）
	for tr_idx in 2:
		var ty := 315.0 + float(tr_idx) * 20.0
		for seg in 8:
			var sx := 258.0 - float(seg) * 28.0
			var alpha := (1.0 - float(seg) / 8.5) * 0.22
			canvas.draw_line(Vector2(sx, ty), Vector2(sx - 18.0, ty + float(seg) * 0.6), Color(0.32, 0.28, 0.24, alpha), 3.6)

	# 斜射午后暖光带
	var sunbeam := PackedVector2Array([
		Vector2(620, 240), Vector2(835, 240), Vector2(675, 492), Vector2(460, 492),
	])
	canvas.draw_colored_polygon(sunbeam, Color(1.0, 0.90, 0.65, 0.08 + dusk * 0.04))

	# 路边摇曳野草与苇叶（上坡 + 下缘）
	for gi in 18:
		var gx := 30.0 + float(gi) * 52.0 + float((gi * 13) % 17)
		var gy := 274.0 if gi % 2 == 0 else 514.0
		if gx > 80.0 and gx < 350.0 and gy < 300.0:
			continue
		var sway := sin(elapsed * 2.3 + float(gi) * 0.9) * 3.2
		var grass_c := Color("#4f6647").lerp(Color("#5d5137"), dusk * 0.5)
		canvas.draw_line(Vector2(gx, gy), Vector2(gx - 4.0 + sway, gy - 13.0), grass_c, 1.8, true)
		canvas.draw_line(Vector2(gx + 3.0, gy), Vector2(gx + 4.0 + sway * 1.15, gy - 16.0), grass_c.lightened(0.10), 1.6, true)
		canvas.draw_line(Vector2(gx + 6.0, gy), Vector2(gx + 10.0 + sway * 0.85, gy - 11.0), grass_c.darkened(0.08), 1.5, true)

	# 镇口牌坊/石柱（右侧通往老街）
	draw_ground_shadow(canvas, Vector2(878, 356), 34.0, 0.24)
	canvas.draw_rect(Rect2(848, 220, 18, 128), Color("#6b665d"))
	canvas.draw_rect(Rect2(892, 226, 18, 134), Color("#6b665d"))
	canvas.draw_rect(Rect2(848, 220, 18, 128), INK, false, 1.2)
	canvas.draw_rect(Rect2(892, 226, 18, 134), INK, false, 1.2)
	canvas.draw_rect(Rect2(836, 210, 84, 18), Color("#4c5654"))
	canvas.draw_rect(Rect2(836, 210, 84, 18), INK, false, 1.5)
	# 地面指引箭头
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(822, 380), Vector2(852, 380), Vector2(852, 372), Vector2(870, 386),
		Vector2(852, 400), Vector2(852, 392), Vector2(822, 392),
	]), Color(GOLD, 0.72))

	# 刚离开的中巴车轮廓（左上方路边）
	var bus := Rect2(95, 220, 186, 98)
	draw_ground_shadow(canvas, Vector2(bus.get_center().x, bus.end.y + 4), 95.0, 0.30)
	canvas.draw_rect(bus, Color("#496266"))
	canvas.draw_rect(Rect2(bus.position.x, bus.position.y + 42, bus.size.x, 12), Color("#c2644f"))
	canvas.draw_rect(Rect2(bus.position.x + 2, bus.position.y + 56, bus.size.x - 4, 4), Color("#d7ccb4"))
	canvas.draw_rect(bus, INK, false, 2.0)
	for wi in 4:
		var win_r := Rect2(bus.position.x + 14 + wi * 41, bus.position.y + 12, 31, 24)
		canvas.draw_rect(win_r, Color("#98b4b5").lerp(Color("#c49674"), dusk * 0.45))
		canvas.draw_line(win_r.position + Vector2(4, 20), win_r.position + Vector2(16, 4), Color(1.0, 0.98, 0.92, 0.25), 2.5)
	for wx in [bus.position.x + 42, bus.end.x - 42]:
		canvas.draw_circle(Vector2(wx, bus.end.y), 14.0, Color("#202426"))
		canvas.draw_circle(Vector2(wx, bus.end.y), 6.0, Color("#8b9496"))
	# 淡淡尾气与路尘动画
	for p in 5:
		var t := fposmod(elapsed * 0.62 + float(p) * 0.20, 1.0)
		var puff_x := bus.position.x - 8.0 - t * 56.0
		var puff_y := bus.end.y - 10.0 - t * 22.0 + sin(elapsed * 3.0 + float(p)) * 2.5
		canvas.draw_circle(Vector2(puff_x, puff_y), 4.5 + t * 11.0, Color(0.84, 0.84, 0.80, (1.0 - t) * 0.24))

	# 斑驳水泥里程碑 + 县镇班车时刻铁牌
	var mile := Rect2(394, 266, 22, 26)
	draw_ground_shadow(canvas, Vector2(405, 293), 12.0, 0.20)
	canvas.draw_rect(mile, Color("#c7c0b0"))
	canvas.draw_rect(Rect2(mile.position.x, mile.position.y, mile.size.x, 7), Color("#a85245"))
	canvas.draw_rect(mile, INK, false, 1.2)
	canvas.draw_string(font, Vector2(398, 286), "0K", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)

	var board_post := Vector2(454, 290)
	draw_ground_shadow(canvas, board_post + Vector2(0, 3), 11.0, 0.20)
	canvas.draw_rect(Rect2(board_post.x - 2, board_post.y - 54, 4, 54), Color("#4c5454"))
	var sched := Rect2(board_post.x - 22, board_post.y - 68, 44, 30)
	canvas.draw_rect(sched, Color("#e4dac4"))
	canvas.draw_rect(Rect2(sched.position.x, sched.position.y, sched.size.x, 8), Color("#3e5d64"))
	canvas.draw_rect(sched, INK, false, 1.2)
	for sy in [sched.position.y + 14.0, sched.position.y + 20.0, sched.position.y + 25.0]:
		canvas.draw_line(Vector2(sched.position.x + 5.0, sy), Vector2(sched.end.x - 6.0, sy), Color(0.28, 0.26, 0.24, 0.55), 1.2)

	# 镇口红漆牌子
	var sign_base := Vector2(324, 298)
	draw_ground_shadow(canvas, sign_base + Vector2(0, 4), 16.0, 0.24)
	canvas.draw_rect(Rect2(sign_base.x - 4, sign_base.y - 68, 8, 68), Color("#634b3b"))
	var board := Rect2(sign_base.x - 36, sign_base.y - 98, 72, 34)
	canvas.draw_rect(board, RED)
	canvas.draw_rect(board, PAPER, false, 2.0)
	canvas.draw_string(font, board.position + Vector2(14, 23), "梧桐镇", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)

	# 路边树木点缀（带轻风微摆与树荫）
	for tx in [64, 536, 720]:
		var tree_base := Vector2(tx, 255)
		var leaf_sway := sin(elapsed * 1.6 + float(tx) * 0.02) * 1.8
		draw_ground_shadow(canvas, tree_base + Vector2(6, 4), 24.0, 0.20)
		canvas.draw_rect(Rect2(tree_base.x - 6, tree_base.y - 36, 12, 38), Color("#584539"))
		canvas.draw_circle(tree_base + Vector2(leaf_sway, -54), 28.0, Color("#4d6952").lerp(Color("#695a3d"), dusk * 0.5))
		canvas.draw_circle(tree_base + Vector2(-14 + leaf_sway * 0.7, -44), 19.0, Color("#5a785d").lerp(Color("#736243"), dusk * 0.5))
		canvas.draw_circle(tree_base + Vector2(15 + leaf_sway * 0.8, -46), 20.0, Color("#425c47").lerp(Color("#5c4e36"), dusk * 0.5))

	# 入口方向指示
	label_pill(canvas, font, Vector2(860, 194), "→ 往小镇老街", GOLD, 12)

# ------------------------------------------------------------------ Area 1: 小镇老街 (1860x580)
static func draw_area_1_bg(canvas: CanvasItem, font: Font, elapsed: float, phase: int, dusk_blend: float) -> void:
	var dusk := dusk_blend if phase >= 2 else 0.0
	var sky_top := Color("#7899a6").lerp(Color("#5f3f43"), dusk * 0.78)
	var sky_low := Color("#c6c4b2").lerp(Color("#c97449"), dusk * 0.78)
	canvas.draw_rect(Rect2(0, 0, 1860, 96), sky_top)
	canvas.draw_rect(Rect2(0, 96, 1860, 82), sky_low)
	canvas.draw_rect(Rect2(0, 175, 1860, 95), Color("#cbbba1").lerp(Color("#8c5c45"), dusk * 0.55))

	# 主街石板路面 (y = 266..514) 与南侧低矮围栏/绿化带
	canvas.draw_rect(Rect2(0, 266, 1860, 250), Color("#9d9586").lerp(Color("#80634e"), dusk * 0.45))
	canvas.draw_rect(Rect2(0, 514, 1860, 66), Color("#5c6b53").lerp(Color("#474435"), dusk * 0.55))
	# 屋檐下建筑投影带
	canvas.draw_rect(Rect2(0, 266, 1860, 18), Color(0.16, 0.14, 0.13, 0.18 + dusk * 0.10))
	canvas.draw_line(Vector2(0, 266), Vector2(1860, 266), Color("#6b6358"), 3.0)
	canvas.draw_line(Vector2(0, 514), Vector2(1860, 514), Color("#6b6358"), 3.0)
	for row in range(282, 510, 32):
		canvas.draw_line(Vector2(30, row), Vector2(1830, row), Color(0.24, 0.22, 0.20, 0.19), 1.3)
		var off := ((row / 32) % 2) * 32
		for col in range(48 + off, 1820, 64):
			canvas.draw_line(Vector2(col, row), Vector2(col, minf(514, row + 32)), Color(0.24, 0.22, 0.20, 0.16), 1.2)

	# 斜射金色午后/傍晚阳光束穿过老街路面
	var beam_col := Color(1.0, 0.90, 0.62, 0.10).lerp(Color(1.0, 0.68, 0.34, 0.14), dusk)
	for bx in [140.0, 520.0, 920.0, 1340.0, 1690.0]:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(bx, 175.0), Vector2(bx + 115.0, 175.0), Vector2(bx - 15.0, 514.0), Vector2(bx - 130.0, 514.0),
		]), beam_col)

	# 西侧回镇口路牌
	canvas.draw_rect(Rect2(44, 344, 8, 72), Color("#5b4638"))
	canvas.draw_rect(Rect2(16, 336, 74, 24), Color("#364546"))
	canvas.draw_rect(Rect2(16, 336, 74, 24), GOLD_DIM, false, 1.2)
	label_pill(canvas, font, Vector2(76, 320), "← 回镇口", GOLD, 12)

	# 北西巷口：往老宅 (x = 250..370)
	canvas.draw_rect(Rect2(250, 145, 120, 126), Color("#8f8778").lerp(Color("#735a48"), dusk * 0.45))
	canvas.draw_rect(Rect2(246, 145, 6, 124), Color("#6b4f41"))
	canvas.draw_rect(Rect2(368, 145, 6, 124), Color("#6b4f41"))
	# 老宅巷口导引牌
	canvas.draw_rect(Rect2(226, 174, 18, 86), Color("#5c4738"))
	canvas.draw_rect(Rect2(204, 152, 62, 24), Color("#46594f"))
	canvas.draw_rect(Rect2(204, 152, 62, 24), PAPER, false, 1.2)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(310, 182), Vector2(298, 200), Vector2(306, 200), Vector2(306, 224),
		Vector2(314, 224), Vector2(314, 200), Vector2(322, 200),
	]), Color(GOLD, 0.65))
	label_pill(canvas, font, Vector2(310, 134), "老宅巷口 · ↑ 往老宅", GOLD, 12)

	# 1) 老陈小卖部 (x = 460..720)
	var shop_rect := Rect2(465, 108, 250, 156)
	canvas.draw_rect(shop_rect, Color("#d4c7ac"))
	canvas.draw_rect(shop_rect, INK, false, 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(455, 112), Vector2(475, 76), Vector2(705, 76), Vector2(725, 112)
	]), Color("#5a6462"))
	# 屋瓦脊线
	for rx in range(482, 704, 22):
		canvas.draw_line(Vector2(rx, 78), Vector2(rx - 5, 112), Color(0.18, 0.22, 0.23, 0.38), 1.3)
	# 木质门匾牌坊底板
	canvas.draw_rect(Rect2(534, 118, 112, 26), Color("#4b3527"))
	canvas.draw_rect(Rect2(534, 118, 112, 26), GOLD_DIM, false, 1.4)
	# 遮阳棚（条纹 + 垂边投影）
	canvas.draw_rect(Rect2(472, 178, 236, 7), Color(0.16, 0.13, 0.11, 0.24))
	for stripe in 10:
		var sx := 472.0 + float(stripe) * 23.6
		var scol := Color("#b65445") if stripe % 2 == 0 else PAPER
		canvas.draw_rect(Rect2(sx, 156, 23.6, 22), scol)
		canvas.draw_circle(Vector2(sx + 11.8, 178.0), 5.0, scol)
	canvas.draw_rect(Rect2(472, 156, 236, 22), INK, false, 1.4)
	# 货架与暖灯窗户
	canvas.draw_rect(Rect2(486, 186, 86, 56), Color("#2c3739"))
	canvas.draw_rect(Rect2(488, 188, 82, 52), Color(1.0, 0.84, 0.52, 0.14 + dusk * 0.22))
	for sy in [198, 214, 230]:
		canvas.draw_line(Vector2(490, sy), Vector2(568, sy), Color("#9d7e5b"), 2.0)
		for bx in range(495, 565, 14):
			canvas.draw_rect(Rect2(bx, sy - 8, 7, 8), Color("#63a37e") if bx % 28 == 0 else Color("#d99c52"))
	# 门口半拉下的铁皮卷帘门框边 + 门外矿泉水箱与汽水木箱
	canvas.draw_rect(Rect2(476, 178, 228, 7), Color("#7d878c"))
	for sl in range(180, 185, 2):
		canvas.draw_line(Vector2(478, sl), Vector2(702, sl), Color("#596266"), 1.0)
	canvas.draw_rect(Rect2(442, 246, 26, 18), Color("#c9dce3"))
	canvas.draw_rect(Rect2(442, 246, 26, 18), INK, false, 1.1)
	for wi in 3:
		canvas.draw_rect(Rect2(446 + wi * 7, 241, 5, 6), Color("#8ebcd1"))
		canvas.draw_rect(Rect2(447 + wi * 7, 239, 3, 2), Color("#eff6f9"))
	canvas.draw_rect(Rect2(476, 244, 42, 20), Color("#7d5c3f"))
	canvas.draw_rect(Rect2(476, 244, 42, 20), INK, false, 1.2)
	for bi in 4:
		canvas.draw_rect(Rect2(481 + bi * 8, 237, 5, 8), Color("#599974"))
	# 柜台与桌边一筐橘子、糖果玻璃罐
	canvas.draw_rect(Rect2(534, 238, 92, 26), Color("#8c6848"))
	canvas.draw_rect(Rect2(534, 238, 92, 26), INK, false, 1.5)
	canvas.draw_rect(Rect2(539, 225, 22, 13), Color("#9d7548"))
	canvas.draw_rect(Rect2(539, 225, 22, 13), INK, false, 1.1)
	for oi in 5:
		var ox := 543.0 + float(oi % 3) * 6.2 + (2.5 if oi >= 3 else 0.0)
		var oy := 224.0 - (4.0 if oi >= 3 else 0.0)
		canvas.draw_circle(Vector2(ox, oy), 3.2, Color("#de7b2a") if oi % 2 == 0 else Color("#eb9238"))
	canvas.draw_rect(Rect2(604, 226, 14, 12), Color("#dfcfac"))
	canvas.draw_rect(Rect2(604, 226, 14, 12), INK, false, 1.0)
	label_pill(canvas, font, Vector2(590, 92), "老陈小卖部", GOLD, 13)

	# 2) 路边 · 老周废品摊 (x = 855..1075)
	canvas.draw_rect(Rect2(855, 128, 215, 136), Color("#8d8374"))
	canvas.draw_rect(Rect2(855, 128, 215, 136), INK, false, 1.6)
	# 铁皮斜棚
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(848, 134), Vector2(862, 114), Vector2(1078, 118), Vector2(1072, 138),
	]), Color("#5a6263"))
	canvas.draw_rect(Rect2(870, 146, 54, 118), Color("#59493d"))
	canvas.draw_rect(Rect2(936, 154, 120, 68), Color("#6e6559"))
	# 砖墙纹理
	for by in range(144, 256, 24):
		canvas.draw_line(Vector2(856, by), Vector2(1068, by), Color(0.25, 0.22, 0.20, 0.22), 1.0)
	# 靠墙旧板车轮与折叠废纸壳捆
	canvas.draw_circle(Vector2(1038, 246), 14.0, Color("#3a3734"), false, 2.5)
	canvas.draw_line(Vector2(1026, 246), Vector2(1050, 246), Color("#4a4540"), 1.3)
	canvas.draw_line(Vector2(1038, 234), Vector2(1038, 258), Color("#4a4540"), 1.3)
	canvas.draw_rect(Rect2(928, 232, 34, 30), Color("#a8865e"))
	canvas.draw_rect(Rect2(928, 232, 34, 30), INK, false, 1.1)
	canvas.draw_line(Vector2(928, 247), Vector2(962, 247), Color("#dfd0ac"), 1.5)
	label_pill(canvas, font, Vector2(962, 118), "路边 · 老周废品摊", GOLD, 12)

	# 3) 街心空地 (x = 1175..1445)
	canvas.draw_rect(Rect2(1175, 290, 270, 198), Color("#b4aa96").lerp(Color("#8c6e56"), dusk * 0.45))
	canvas.draw_rect(Rect2(1175, 290, 270, 198), Color(0.32, 0.28, 0.24, 0.35), false, 2.0)
	canvas.draw_arc(Vector2(1310, 389), 62.0, 0.0, TAU, 24, Color(0.42, 0.38, 0.32, 0.34), 2.0)
	# 地上淡淡粉笔跳房子格
	for hx in range(1204, 1252, 16):
		canvas.draw_rect(Rect2(hx, 412, 14, 14), Color(0.92, 0.88, 0.78, 0.24), false, 1.1)
	# 老槐树树荫斑驳
	draw_ground_shadow(canvas, Vector2(1234, 286), 54.0, 0.18)
	# 老槐树（北缘）
	canvas.draw_rect(Rect2(1204, 266, 40, 10), Color("#7d7669"))
	canvas.draw_rect(Rect2(1216, 200, 16, 76), Color("#564336"))
	var t_sway := sin(elapsed * 1.5) * 1.8
	canvas.draw_circle(Vector2(1224 + t_sway, 186), 44.0, Color("#49684e").lerp(Color("#6b593c"), dusk * 0.5))
	canvas.draw_circle(Vector2(1196 + t_sway * 0.7, 196), 28.0, Color("#56775a").lerp(Color("#736041"), dusk * 0.5))
	canvas.draw_circle(Vector2(1252 + t_sway * 0.8, 198), 28.0, Color("#3f5b43").lerp(Color("#5e4d34"), dusk * 0.5))
	# 长椅（带靠背与投影）
	draw_ground_shadow(canvas, Vector2(1406, 281), 32.0, 0.22)
	canvas.draw_rect(Rect2(1375, 250, 62, 8), Color("#6d5138"))
	canvas.draw_rect(Rect2(1375, 258, 62, 22), Color("#7f6043"))
	canvas.draw_rect(Rect2(1375, 258, 62, 22), INK, false, 1.3)
	label_pill(canvas, font, Vector2(1224, 134), "老槐树", PAPER, 10)
	label_pill(canvas, font, Vector2(1406, 240), "长椅", PAPER, 10)
	label_pill(canvas, font, Vector2(1218, 472), "街心空地", GOLD, 12)

	# 4) 街尾 · 吴叔修理店 (x = 1545..1785)
	var wu_shop := Rect2(1545, 114, 240, 150)
	canvas.draw_rect(wu_shop, Color("#9ba19f"))
	canvas.draw_rect(wu_shop, INK, false, 2.0)
	canvas.draw_rect(Rect2(1538, 96, 254, 22), Color("#465054"))
	# 店铺大门与卷帘半开（带条纹与内挂扳手）
	canvas.draw_rect(Rect2(1564, 158, 92, 106), Color("#2b3336"))
	canvas.draw_rect(Rect2(1564, 158, 92, 26), Color("#6d7778"))
	for sl in range(163, 183, 5):
		canvas.draw_line(Vector2(1565, sl), Vector2(1655, sl), Color(0.24, 0.28, 0.29, 0.55), 1.0)
	# 店里工具挂板剪影
	canvas.draw_rect(Rect2(1576, 194, 44, 34), Color("#3d4649"))
	for ti in 4:
		canvas.draw_line(Vector2(1583 + ti * 9, 200), Vector2(1583 + ti * 9, 220), Color("#98a29f"), 2.0)
	# 工作台与小零件/黄铜线圈
	canvas.draw_rect(Rect2(1670, 222, 98, 42), Color("#6e533e"))
	canvas.draw_rect(Rect2(1670, 222, 98, 42), INK, false, 1.5)
	canvas.draw_rect(Rect2(1684, 214, 18, 8), Color("#4a5559"))
	canvas.draw_circle(Vector2(1738, 218), 5.0, Color("#c78e4e"))
	# 屋檐下悬挂红/暖黄灯笼与架空电线 + 晒衣绳
	for wx_pair in [[180.0, 465.0], [715.0, 860.0], [1068.0, 1218.0], [1232.0, 1545.0]]:
		var x0: float = float(wx_pair[0])
		var x1: float = float(wx_pair[1])
		var prev_p := Vector2(x0, 92.0)
		for seg in 10:
			var ft := float(seg + 1) / 10.0
			var sag := sin(ft * PI) * 18.0
			var cur_p := Vector2(lerpf(x0, x1, ft), 92.0 + sag)
			canvas.draw_line(prev_p, cur_p, Color(0.14, 0.16, 0.17, 0.52), 1.2, true)
			prev_p = cur_p
	# 晒衣绳上随风轻晃的衣物 (x = 735..842)
	var cloth_colors := [Color("#d9cdb6"), Color("#6d8b8c"), Color("#c4755d"), Color("#9aa684")]
	for ci in cloth_colors.size():
		var cx := 742.0 + float(ci) * 26.0
		var ft := (cx - 715.0) / (860.0 - 715.0)
		var cy := 92.0 + sin(ft * PI) * 18.0
		var flutter := sin(elapsed * 2.8 + float(ci) * 1.1) * 3.0
		var col: Color = cloth_colors[ci] as Color
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 8.0, cy + 1.0), Vector2(cx + 8.0, cy + 1.0),
			Vector2(cx + 9.0 + flutter, cy + 20.0), Vector2(cx - 7.0 + flutter, cy + 20.0),
		]), col)
	# 屋檐暖色灯笼（午后微亮，傍晚明显暖光）
	for lx in [474.0, 706.0, 1554.0, 1774.0]:
		var l_sway := sin(elapsed * 1.9 + lx * 0.01) * 2.2
		var lp := Vector2(lx + l_sway, 140.0)
		canvas.draw_line(Vector2(lx, 114.0), lp - Vector2(0, 8), INK, 1.2)
		canvas.draw_circle(lp, 18.0 + dusk * 14.0, Color(1.0, 0.72, 0.34, 0.10 + dusk * 0.22))
		canvas.draw_circle(lp, 7.0, Color("#c9543d").lerp(Color("#f08843"), dusk * 0.5))
		canvas.draw_rect(Rect2(lp.x - 4.0, lp.y - 8.0, 8.0, 2.5), GOLD_DIM)
		canvas.draw_rect(Rect2(lp.x - 4.0, lp.y + 6.0, 8.0, 2.5), GOLD_DIM)
	# 夕阳暖灯在屋檐下亮起 + 傍晚老屋炊烟与窗内戏曲声音符
	if dusk > 0.15:
		canvas.draw_circle(Vector2(1660, 156), 38.0, Color(1.0, 0.78, 0.42, 0.30 * dusk))
		canvas.draw_circle(Vector2(590, 152), 42.0, Color(1.0, 0.78, 0.42, 0.32 * dusk))
		for raw_cx in [260.0, 1086.0, 1410.0]:
			var cx: float = float(raw_cx)
			for si in 4:
				var st := fposmod(elapsed * 0.28 + float(si) * 0.25 + cx * 0.001, 1.0)
				var sx: float = cx + sin(elapsed * 1.4 + float(si) * 1.2 + cx) * 6.5 + st * 10.0
				var sy: float = 102.0 - st * 44.0
				canvas.draw_circle(Vector2(sx, sy), 3.5 + st * 4.5, Color(0.90, 0.87, 0.83, (1.0 - st) * 0.26 * dusk))
		for raw_ox in [1140.0, 1420.0]:
			var ox: float = float(raw_ox)
			var nt := fposmod(elapsed * 0.42 + ox * 0.001, 1.0)
			var nx: float = ox + sin(elapsed * 2.1 + ox) * 5.0
			var ny: float = 172.0 - nt * 22.0
			canvas.draw_string(font, Vector2(nx, ny), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.82, 0.56, sin(nt * PI) * 0.75 * dusk))
	label_pill(canvas, font, Vector2(1665, 88), "街尾 · 吴叔修理店", GOLD, 13)

	# 街尾石墩尽头
	for by in [310, 385, 460]:
		canvas.draw_circle(Vector2(1816, by), 10.0, Color("#6e6c67"))
		canvas.draw_circle(Vector2(1816, by), 10.0, INK, false, 1.4)

# ------------------------------------------------------------------ Area 2: 老宅门前 (960x540)
static func draw_area_2(canvas: CanvasItem, font: Font, elapsed: float, phase: int, footprints: Array, footprint_time: float) -> void:
	var dusk := 1.0 if phase == 2 else 0.0
	canvas.draw_rect(Rect2(0, 0, 960, 174), Color("#7e9ba4").lerp(Color("#a86446"), dusk * 0.78))
	canvas.draw_rect(Rect2(0, 118, 960, 56), Color("#c4c3b2").lerp(Color("#d98551"), dusk * 0.72))
	canvas.draw_rect(Rect2(0, 174, 960, 80), Color("#63745b").lerp(Color("#544c38"), dusk * 0.55))
	# 老宅院墙与青瓦屋檐
	canvas.draw_rect(Rect2(90, 92, 780, 162), Color("#b4aa97").lerp(Color("#947864"), dusk * 0.4))
	# 墙面屋檐投下的软影
	canvas.draw_rect(Rect2(90, 96, 780, 14), Color(0.18, 0.16, 0.15, 0.20))
	canvas.draw_rect(Rect2(90, 92, 780, 162), INK, false, 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(65, 96), Vector2(115, 50), Vector2(845, 50), Vector2(895, 96)
	]), Color("#454e52"))
	# 细密青瓦陇与檐口滴水瓦当
	for tx in range(106, 852, 26):
		canvas.draw_line(Vector2(tx, 54), Vector2(tx - 6, 96), Color(0.18, 0.21, 0.22, 0.44), 1.5)
		canvas.draw_circle(Vector2(tx - 6, 96), 4.5, Color("#3a4246"))
	canvas.draw_line(Vector2(65, 96), Vector2(895, 96), INK, 1.6)

	# 院前青石板地面 + 错缝与裂缝
	canvas.draw_rect(Rect2(0, 254, 960, 286), Color("#8b8577").lerp(Color("#735a47"), dusk * 0.45))
	canvas.draw_rect(Rect2(138, 254, 684, 240), Color("#9d9687").lerp(Color("#826752"), dusk * 0.45))
	for row in range(268, 492, 34):
		canvas.draw_line(Vector2(142, row), Vector2(818, row), Color(0.25, 0.23, 0.20, 0.24), 1.3)
		var shift := ((row / 34) % 2) * 34
		for col in range(160 + shift, 810, 68):
			canvas.draw_line(Vector2(col, row), Vector2(col, minf(492, row + 34)), Color(0.25, 0.23, 0.20, 0.18), 1.2)
	# 石板边角细裂缝与青苔点缀
	canvas.draw_line(Vector2(292, 346), Vector2(316, 360), Color(0.22, 0.20, 0.18, 0.36), 1.2)
	canvas.draw_line(Vector2(316, 360), Vector2(328, 355), Color(0.22, 0.20, 0.18, 0.32), 1.0)
	canvas.draw_line(Vector2(442, 418), Vector2(466, 434), Color(0.22, 0.20, 0.18, 0.30), 1.1)

	# 院角老树斜影（轻风微摇）
	var tree_sh_sway := sin(elapsed * 1.4) * 3.0
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(138, 270), Vector2(335 + tree_sh_sway, 290), Vector2(285 + tree_sh_sway, 395), Vector2(138, 370),
	]), Color(0.14, 0.16, 0.14, 0.14))
	canvas.draw_circle(Vector2(252 + tree_sh_sway, 336), 34.0, Color(0.14, 0.16, 0.14, 0.11))
	# 院墙左上探出的老树枝叶
	canvas.draw_circle(Vector2(86 + tree_sh_sway * 0.5, 68), 38.0, Color("#49664d").lerp(Color("#615238"), dusk * 0.5))
	canvas.draw_circle(Vector2(128 + tree_sh_sway * 0.6, 56), 28.0, Color("#567458").lerp(Color("#6b5a3d"), dusk * 0.5))

	# 绿木门（双扇木门，带铁合页、门环与门槛）
	var door := Rect2(432, 136, 96, 118)
	canvas.draw_rect(Rect2(door.position.x - 10, door.position.y - 8, door.size.x + 20, door.size.y + 8), Color("#584539"))
	canvas.draw_rect(door, Color("#3f5e4e"))
	# 门板木纹分格
	canvas.draw_rect(Rect2(440, 146, 32, 44), Color("#365243"), false, 1.2)
	canvas.draw_rect(Rect2(488, 146, 32, 44), Color("#365243"), false, 1.2)
	canvas.draw_rect(Rect2(440, 204, 32, 40), Color("#365243"), false, 1.2)
	canvas.draw_rect(Rect2(488, 204, 32, 40), Color("#365243"), false, 1.2)
	canvas.draw_rect(door, INK, false, 2.0)
	canvas.draw_line(Vector2(480, 136), Vector2(480, 254), INK, 2.5)
	# 铁合页
	for hy in [156.0, 224.0]:
		canvas.draw_rect(Rect2(431, hy, 12, 5), Color("#2c3133"))
		canvas.draw_rect(Rect2(517, hy, 12, 5), Color("#2c3133"))
	canvas.draw_circle(Vector2(468, 198), 4.2, GOLD_DIM)
	canvas.draw_circle(Vector2(492, 198), 4.2, GOLD_DIM)
	canvas.draw_rect(Rect2(424, 250, 112, 10), Color("#6f665a"))

	# 门口的两双鞋
	var shoes_c := Vector2(568, 266)
	draw_ground_shadow(canvas, shoes_c, 22.0, 0.22)
	for sx in [-12.0, -3.0]:
		canvas.draw_rect(Rect2(shoes_c.x + sx, shoes_c.y - 10, 7, 11), Color("#38312e"))
	for sx in [7.0, 15.0]:
		canvas.draw_rect(Rect2(shoes_c.x + sx, shoes_c.y - 8, 6, 9), Color("#7a5547"))

	# 门前花盆、矮凳与搪瓷盆点缀
	for px in [232, 728]:
		draw_ground_shadow(canvas, Vector2(px, 262), 16.0, 0.22)
		canvas.draw_rect(Rect2(px - 14, 242, 28, 18), Color("#78503e"))
		canvas.draw_rect(Rect2(px - 16, 240, 32, 5), Color("#8c5e49"))
		canvas.draw_rect(Rect2(px - 14, 242, 28, 18), INK, false, 1.1)
		canvas.draw_circle(Vector2(px, 234), 14.0, Color("#4c6c4d"))
		canvas.draw_circle(Vector2(px - 8, 238), 9.0, Color("#5b7e5a"))
		canvas.draw_circle(Vector2(px + 9, 237), 8.5, Color("#3f5c41"))
	# 左侧墙根小木凳与搪瓷洗脸盆
	draw_ground_shadow(canvas, Vector2(182, 261), 15.0, 0.20)
	canvas.draw_rect(Rect2(168, 246, 28, 14), Color("#6d503a"))
	canvas.draw_rect(Rect2(170, 238, 24, 9), Color("#d7dfd8"))
	canvas.draw_rect(Rect2(170, 238, 24, 9), Color("#3d6870"), false, 1.4)

	# 泥地（右侧明显褐色湿润土块）
	var mud := Rect2(590, 325, 210, 140)
	canvas.draw_rect(mud, Color("#6b5642"))
	canvas.draw_rect(mud.grow(-6.0), Color("#5d4835"))
	canvas.draw_rect(mud, Color("#403124"), false, 2.0)
	for pebble in [Vector2(615, 345), Vector2(760, 428), Vector2(690, 444), Vector2(772, 358)]:
		canvas.draw_circle(pebble, 3.5, Color("#4e3c2c"))

	# 多出的三步脚印（程序化依次显现）
	for i in footprints.size():
		var fp: Dictionary = footprints[i] as Dictionary
		var vis := clampf((footprint_time - float(fp.get("delay", 0.0))) / 0.24, 0.0, 1.0)
		if vis <= 0.0:
			continue
		var pos: Vector2 = fp.get("pos", Vector2.ZERO) as Vector2
		var ang: float = float(fp.get("angle", 0.0))
		canvas.draw_set_transform(pos, ang)
		canvas.draw_circle(Vector2(0, 4.5), 3.2, Color(0.14, 0.10, 0.07, 0.88 * vis))
		canvas.draw_circle(Vector2(0, -3.5), 4.0, Color(0.14, 0.10, 0.07, 0.88 * vis))
		canvas.draw_arc(Vector2(0, -3.5), 4.5, 0.0, TAU, 10, Color(GOLD, 0.52 * vis), 1.0)
		canvas.draw_set_transform(Vector2.ZERO)

	# 方向门牌（静态家居不贴说明框，靠近以 E 提示）
	label_pill(canvas, font, Vector2(480, 118), "老宅门前", GOLD, 12)
	label_pill(canvas, font, Vector2(480, 496), "← 回老街", GOLD, 12)

# ------------------------------------------------------------------ Area 3: 老宅 · 客厅 (960x540)
static func draw_area_3(canvas: CanvasItem, font: Font, elapsed: float, phase: int, clock_tick: int, clock_reversed: bool, clock_reverse_fx: float = 0.0) -> void:
	var dusk := 1.0 if phase == 2 else 0.0
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#3e352e"))
	# 墙面与木地板
	canvas.draw_rect(Rect2(96, 56, 768, 200), Color("#b5a78e").lerp(Color("#736658"), dusk * 0.45))
	canvas.draw_rect(Rect2(96, 256, 768, 240), Color("#927457").lerp(Color("#635040"), dusk * 0.45))
	# 墙裙踢脚线
	canvas.draw_rect(Rect2(96, 246, 768, 10), Color("#6b5441"))
	for py in range(284, 494, 34):
		canvas.draw_line(Vector2(96, py), Vector2(864, py), Color(0.28, 0.21, 0.16, 0.30), 1.5)
	canvas.draw_rect(Rect2(96, 56, 768, 440), INK, false, 2.0)

	# 客厅左墙旧木窗 + 斜射金色光柱与浮尘微粒
	var lwin := Rect2(130, 84, 96, 84)
	canvas.draw_rect(lwin, Color("#d8e0cf").lerp(Color("#c97e4c"), dusk * 0.72))
	canvas.draw_rect(lwin, Color("#5b4537"), false, 3.5)
	canvas.draw_line(Vector2(178, 84), Vector2(178, 168), Color("#5b4537"), 3.0)
	canvas.draw_line(Vector2(130, 126), Vector2(226, 126), Color("#5b4537"), 2.5)
	var shaft_col := Color(1.0, 0.90, 0.62, 0.11).lerp(Color(0.95, 0.62, 0.34, 0.08), dusk)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(132, 168), Vector2(224, 168), Vector2(368, 448), Vector2(215, 448),
	]), shaft_col)
	for dm in 14:
		var dt := fposmod(elapsed * (0.06 + float(dm % 4) * 0.02) + float(dm) * 0.17, 1.0)
		var mx := lerpf(152.0, 296.0, dt) + sin(elapsed * 0.9 + float(dm) * 1.7) * 18.0
		var my := lerpf(180.0, 412.0, dt) + cos(elapsed * 0.7 + float(dm)) * 8.0
		var ma := sin(dt * PI) * (0.42 - dusk * 0.16)
		canvas.draw_circle(Vector2(mx, my), 1.5 + float(dm % 2) * 0.6, Color(1.0, 0.95, 0.76, ma))

	# 复古挂历（2026年10月）
	var cal := Rect2(686, 94, 62, 72)
	canvas.draw_rect(Rect2(cal.position + Vector2(3, 3), cal.size), Color(0.12, 0.10, 0.09, 0.22))
	canvas.draw_rect(cal, Color("#efe3c8"))
	canvas.draw_rect(Rect2(cal.position.x, cal.position.y, cal.size.x, 18), Color("#a8453a"))
	canvas.draw_rect(cal, INK, false, 1.3)
	canvas.draw_string(font, cal.position + Vector2(5, 13), "2026年10月", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PAPER)
	canvas.draw_string(font, cal.position + Vector2(24, 46), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#a8453a"))
	for cy in [53.0, 60.0]:
		canvas.draw_line(Vector2(cal.position.x + 8.0, cal.position.y + cy), Vector2(cal.end.x - 8.0, cal.position.y + cy), Color(0.42, 0.36, 0.30, 0.35), 1.0)

	# 回院子门口（左下前墙/门垫）与通往我的房间门框（右侧）
	canvas.draw_rect(Rect2(130, 456, 72, 34), Color("#655243"))
	canvas.draw_rect(Rect2(130, 456, 72, 34), GOLD_DIM, false, 1.4)
	canvas.draw_rect(Rect2(812, 146, 50, 150), Color("#4f3b2d"))
	canvas.draw_rect(Rect2(818, 152, 38, 140), Color("#262f31"))

	# 1) 布沙发（靠枕、木扶手与未叠衣物堆）
	var sofa := Rect2(185, 232, 130, 72)
	draw_ground_shadow(canvas, Vector2(sofa.get_center().x, sofa.end.y + 2), 62.0, 0.24)
	canvas.draw_rect(sofa, Color("#6c564c"))
	canvas.draw_rect(Rect2(185, 252, 10, 50), Color("#584136"))
	canvas.draw_rect(Rect2(305, 252, 10, 50), Color("#584136"))
	canvas.draw_rect(Rect2(195, 260, 110, 36), Color("#9c7e67"))
	canvas.draw_line(Vector2(250, 236), Vector2(250, 294), Color(0.28, 0.22, 0.19, 0.45), 1.4)
	canvas.draw_rect(sofa, INK, false, 1.6)
	# 散落未叠的衣服（层次叠放）
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(204, 266), Vector2(248, 261), Vector2(262, 286), Vector2(211, 291)
	]), Color("#c2b8af"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(216, 264), Vector2(246, 268), Vector2(240, 284), Vector2(212, 280)
	]), Color("#d6cebe"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(258, 268), Vector2(296, 265), Vector2(302, 289), Vector2(264, 288)
	]), Color("#657c7a"))
	canvas.draw_line(Vector2(268, 276), Vector2(292, 275), Color("#4c6160"), 1.5)

	# 2) 茶几（半杯水+微弱水汽 + 两包未拆感冒冲剂 + 黑屏手机）
	var table := Rect2(368, 340, 90, 42)
	draw_ground_shadow(canvas, Vector2(table.get_center().x, table.end.y + 3), 46.0, 0.26)
	canvas.draw_rect(table, Color("#73533d"))
	canvas.draw_rect(Rect2(372, 336, 82, 34), Color("#8c684d"))
	canvas.draw_rect(table, INK, false, 1.5)
	# 半杯水
	canvas.draw_rect(Rect2(380, 340, 16, 20), Color("#cbd4c4"))
	canvas.draw_rect(Rect2(382, 349, 12, 9), Color("#8fb0b3") if phase < 2 else Color("#6e8488"))
	canvas.draw_rect(Rect2(380, 340, 16, 20), INK, false, 1.1)
	# 午后半杯水微弱将散的热气（傍晚彻底变凉不再冒气）
	if phase < 2:
		for si in 2:
			var st := fposmod(elapsed * 0.45 + float(si) * 0.5, 1.0)
			var sx := 388.0 + sin(elapsed * 2.2 + float(si) * 2.0) * 3.0
			var sy := 338.0 - st * 14.0
			canvas.draw_circle(Vector2(sx, sy), 2.2 + st * 2.5, Color(0.95, 0.96, 0.92, (1.0 - st) * 0.24))
	# 两包未拆感冒冲剂
	for pkt_i in 2:
		var px := 406.0 + float(pkt_i) * 14.0
		var py := 342.0 + float(pkt_i) * 3.0
		var pkt := Rect2(px, py, 13, 18)
		canvas.draw_rect(pkt, Color("#ebe1cc") if pkt_i == 0 else Color("#dfd3ba"))
		canvas.draw_rect(Rect2(px + 1.0, py + 5.0, 11.0, 5.0), Color("#4e7c69"))
		canvas.draw_rect(pkt, INK, false, 1.0)
		canvas.draw_line(Vector2(px + 2.0, py + 2.0), Vector2(px + 11.0, py + 2.0), Color("#8f8370"), 1.0)
	# 桌面黑屏手机（微斜黑框）
	var phone_r := Rect2(438, 345, 11, 18)
	canvas.draw_rect(phone_r, Color("#1a2024"))
	canvas.draw_rect(phone_r.grow(-1.2), Color("#0b0f12"))
	canvas.draw_rect(phone_r, Color("#495359"), false, 1.0)

	# 3) 墙上的老钟 (x=535, y=138) + 摆锤木匣（可见钟摆左右摆动）
	var clk := Vector2(535, 138)
	var pend_box := Rect2(518, 162, 34, 58)
	canvas.draw_rect(pend_box, Color("#4f3526"))
	canvas.draw_rect(pend_box.grow(-4.0), Color("#261b15"))
	var swing_ang := sin(elapsed * PI) * 0.34
	var pivot := Vector2(535, 168)
	var bob := pivot + Vector2(sin(swing_ang) * 36.0, cos(swing_ang) * 36.0)
	canvas.draw_line(pivot, bob, GOLD_DIM, 1.6, true)
	canvas.draw_circle(bob, 6.2, Color("#c89f5c"))
	canvas.draw_circle(bob, 6.2, INK, false, 1.0)
	canvas.draw_rect(pend_box, INK, false, 1.4)
	canvas.draw_line(Vector2(524, 168), Vector2(532, 212), Color(1.0, 0.96, 0.88, 0.14), 2.0)

	canvas.draw_circle(clk, 29.0, Color("#60412f"))
	canvas.draw_circle(clk, 24.5, PAPER)
	canvas.draw_circle(clk, 24.5, INK, false, 1.6)
	for i in 12:
		var m := Vector2.from_angle(TAU * float(i) / 12.0 - PI * 0.5)
		canvas.draw_line(clk + m * 18.0, clk + m * 22.0, INK, 1.5, true)
	# 停在约 4:10 的时分针 + 跳动秒针（若刚触发秒针倒拨，绘出清晰逆跳残影弧）
	canvas.draw_line(clk, clk + Vector2.from_angle(4.15 * TAU / 12.0 - PI * 0.5) * 12.0, INK, 2.4, true)
	canvas.draw_line(clk, clk + Vector2.from_angle(10.0 * TAU / 60.0 - PI * 0.5) * 17.5, INK, 1.8, true)
	var cur_sec_ang := float(clock_tick) * TAU / 60.0 - PI * 0.5
	if clock_reversed and clock_reverse_fx > 0.01:
		var prev_sec_ang := float(clock_tick + 1) * TAU / 60.0 - PI * 0.5
		canvas.draw_arc(clk, 18.0, cur_sec_ang, prev_sec_ang, 12, Color(0.92, 0.42, 0.34, 0.72 * clock_reverse_fx), 2.2)
		canvas.draw_line(clk, clk + Vector2.from_angle(prev_sec_ang) * 19.0, Color(0.86, 0.36, 0.30, 0.46 * clock_reverse_fx), 1.4, true)
		canvas.draw_arc(clk, 29.0 + (1.0 - clock_reverse_fx) * 16.0, 0.0, TAU, 36, Color(0.92, 0.76, 0.42, 0.48 * clock_reverse_fx), 1.6)
	canvas.draw_line(clk, clk + Vector2.from_angle(cur_sec_ang) * 20.0, RED, 1.4, true)
	canvas.draw_circle(clk, 2.4, INK)

	# 4) 八仙桌（玻璃下的泛黄合影）
	var btable := Rect2(593, 326, 104, 60)
	draw_ground_shadow(canvas, Vector2(btable.get_center().x, btable.end.y + 3), 52.0, 0.26)
	canvas.draw_rect(btable, Color("#5b3b2c"))
	canvas.draw_rect(Rect2(598, 322, 94, 48), Color("#7a513d"))
	canvas.draw_rect(Rect2(604, 327, 82, 38), Color(0.84, 0.90, 0.88, 0.25))
	canvas.draw_rect(btable, INK, false, 1.6)
	# 压在玻璃下的泛黄合影
	canvas.draw_rect(Rect2(628, 336, 30, 22), Color("#dcc79e"))
	canvas.draw_rect(Rect2(628, 336, 30, 22), Color("#634b35"), false, 1.0)

	# 通道方位提示（不再给屋里每件家具贴注释）
	label_pill(canvas, font, Vector2(818, 134), "去我的房间 →", GOLD, 12)

# ------------------------------------------------------------------ Area 4: 老宅 · 我的房间 (960x540)
static func draw_area_4(canvas: CanvasItem, font: Font, elapsed: float, phase: int, entered_bedroom: bool, watch_taken: bool, sitting: bool, dusk_progress: float = 0.0, hallway_glow: float = 0.0) -> void:
	var dusk := maxf(dusk_progress, 0.55 if phase >= 2 else 0.0)
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#3b3029").lerp(Color("#1f1d27"), dusk * 0.55))
	canvas.draw_rect(Rect2(96, 56, 768, 200), Color("#ad9d83").lerp(Color("#544d59"), dusk * 0.56))
	canvas.draw_rect(Rect2(96, 256, 768, 240), Color("#9d7e60").lerp(Color("#4f413f"), dusk * 0.56))
	canvas.draw_rect(Rect2(96, 246, 768, 10), Color("#654f3d").lerp(Color("#3b302b"), dusk * 0.45))
	for py in range(284, 494, 34):
		canvas.draw_line(Vector2(96, py), Vector2(864, py), Color(0.24, 0.18, 0.14, 0.30), 1.5)
	canvas.draw_rect(Rect2(96, 56, 768, 440), INK, false, 2.0)

	# 窗户：随 dusk_progress 从午后暖金渐入深暮靛蓝
	var win := Rect2(246, 108, 132, 92)
	var win_top := Color("#9ec1c4").lerp(Color("#d97e4a"), clampf(dusk * 1.6, 0.0, 1.0)).lerp(Color("#1f2847"), clampf((dusk - 0.5) * 2.0, 0.0, 1.0))
	var win_low := Color("#e4dec6").lerp(Color("#eb9d5e"), clampf(dusk * 1.5, 0.0, 1.0)).lerp(Color("#4c3c54"), clampf((dusk - 0.5) * 2.0, 0.0, 1.0))
	canvas.draw_rect(Rect2(win.position.x, win.position.y, win.size.x, 48.0), win_top)
	canvas.draw_rect(Rect2(win.position.x, win.position.y + 48.0, win.size.x, 44.0), win_low)
	# 窗外远处老镇屋脊剪影与黄昏初星
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(246, 200), Vector2(246, 178), Vector2(276, 166), Vector2(308, 178), Vector2(342, 164), Vector2(378, 176), Vector2(378, 200),
	]), Color("#3e484a").lerp(Color("#141824"), dusk * 0.72))
	if dusk > 0.65:
		var star_a := clampf((dusk - 0.65) / 0.35, 0.0, 1.0) * (0.65 + 0.35 * sin(elapsed * 3.0))
		canvas.draw_circle(Vector2(276, 126), 1.6, Color(1.0, 0.96, 0.84, star_a))
		canvas.draw_circle(Vector2(350, 134), 1.3, Color(1.0, 0.96, 0.84, star_a * 0.8))
	# 窗框与轻摆薄窗帘
	canvas.draw_rect(win, Color("#604b3c"), false, 4.0)
	canvas.draw_line(Vector2(312, 108), Vector2(312, 200), Color("#604b3c"), 4.0)
	canvas.draw_line(Vector2(246, 154), Vector2(378, 154), Color("#604b3c"), 3.0)
	var cur_sway := sin(elapsed * 1.6) * 2.5
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(246, 108), Vector2(262, 108), Vector2(256 + cur_sway, 199), Vector2(246, 199),
	]), Color(0.95, 0.91, 0.83, 0.42))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(362, 108), Vector2(378, 108), Vector2(378, 199), Vector2(368 + cur_sway, 199),
	]), Color(0.95, 0.91, 0.83, 0.42))
	# 窗光投到地板的光影（午后暖金 -> 暮色靛灰）
	var floor_light := Color(1.0, 0.90, 0.64, 0.13).lerp(Color(0.96, 0.62, 0.36, 0.12), clampf(dusk * 1.4, 0.0, 1.0)).lerp(Color(0.32, 0.38, 0.62, 0.10), clampf((dusk - 0.55) * 2.2, 0.0, 1.0))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(246, 200), Vector2(378, 200), Vector2(448, 438), Vector2(280, 438),
	]), floor_light)

	# 回客厅门 + 傍晚母亲进门时的走廊暖光带
	canvas.draw_rect(Rect2(130, 404, 56, 44), Color("#5e4a3b"))
	canvas.draw_rect(Rect2(130, 404, 56, 44), GOLD_DIM, false, 1.4)
	if hallway_glow > 0.01:
		canvas.draw_rect(Rect2(130, 404, 56, 44), Color(1.0, 0.84, 0.48, 0.42 * hallway_glow))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(186, 404), Vector2(186, 448), Vector2(440, 488), Vector2(440, 368),
		]), Color(1.0, 0.82, 0.44, 0.24 * hallway_glow))

	# 1) 旧木床（带木格床头、褶皱被褥）+ 床脚背包
	var bed := Rect2(198, 246, 188, 96)
	draw_ground_shadow(canvas, Vector2(bed.get_center().x, bed.end.y + 3), 90.0, 0.26)
	canvas.draw_rect(bed, Color("#6d5141"))
	canvas.draw_rect(Rect2(198, 246, 10, 96), Color("#563e30"))
	canvas.draw_rect(Rect2(208, 252, 172, 82), Color("#859684"))
	# 褶皱被面翻边
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(266, 252), Vector2(380, 252), Vector2(380, 334), Vector2(256, 334), Vector2(272, 294),
	]), Color("#738775"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(254, 252), Vector2(276, 252), Vector2(268, 334), Vector2(246, 334),
	]), Color("#dfd4be"))
	canvas.draw_line(Vector2(296, 276), Vector2(354, 290), Color(0.24, 0.30, 0.25, 0.38), 1.6)
	canvas.draw_line(Vector2(288, 312), Vector2(348, 304), Color(0.24, 0.30, 0.25, 0.32), 1.4)
	canvas.draw_rect(Rect2(214, 260, 42, 34), Color("#e6dbc6"))
	canvas.draw_rect(Rect2(214, 260, 42, 34), Color("#b4a68d"), false, 1.2)
	canvas.draw_rect(bed, INK, false, 1.6)
	if entered_bedroom:
		var bag := Rect2(390, 314, 28, 28)
		draw_ground_shadow(canvas, Vector2(404, 344), 16.0, 0.24)
		canvas.draw_rect(bag, Color("#3c4f4c"))
		canvas.draw_rect(Rect2(393, 318, 22, 10), Color("#4b615d"))
		canvas.draw_rect(bag, INK, false, 1.4)
		canvas.draw_line(Vector2(390, 326), Vector2(418, 326), GOLD_DIM, 1.5)
		canvas.draw_rect(Rect2(401, 324, 6, 5), GOLD)

	# 2) 奶奶的针线篮
	var basket_s := Rect2(424, 254, 48, 32)
	canvas.draw_rect(basket_s, Color("#73543d"))
	canvas.draw_rect(basket_s, INK, false, 1.4)
	canvas.draw_rect(Rect2(432, 244, 32, 18), Color("#a97d4d"))
	canvas.draw_rect(Rect2(432, 244, 32, 18), Color("#6b4c2d"), false, 1.2)
	canvas.draw_rect(Rect2(440, 238, 15, 10), PAPER)
	canvas.draw_circle(Vector2(458, 247), 3.5, RED)

	# 3) 旧书桌（左：旧日记，右：旧表 + 暖光台灯）
	var desk := Rect2(530, 248, 196, 54)
	draw_ground_shadow(canvas, Vector2(desk.get_center().x, desk.end.y + 3), 96.0, 0.28)
	canvas.draw_rect(desk, Color("#5f4232"))
	canvas.draw_rect(Rect2(534, 242, 188, 44), Color("#826146"))
	canvas.draw_rect(desk, INK, false, 1.6)
	# 台灯暖琥珀光晕（黄昏加深时更暖更亮）
	var lamp_glow := 0.22 + dusk * 0.26 + (0.06 if sitting else 0.0)
	canvas.draw_circle(Vector2(666, 266), 72.0, Color(1.0, 0.76, 0.36, lamp_glow * 0.45))
	canvas.draw_circle(Vector2(686, 254), 38.0, Color(1.0, 0.84, 0.48, lamp_glow * 0.72))
	# 台灯灯座与墨绿灯罩
	canvas.draw_circle(Vector2(708, 256), 6.0, Color("#7d623b"))
	canvas.draw_line(Vector2(708, 254), Vector2(705, 238), Color("#a9884f"), 2.2, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(694, 242), Vector2(701, 230), Vector2(714, 230), Vector2(718, 242),
	]), Color("#3d6b56"))
	canvas.draw_line(Vector2(694, 242), Vector2(718, 242), Color(1.0, 0.90, 0.62, 0.85), 2.0)
	# 笔筒
	canvas.draw_rect(Rect2(624, 244, 10, 12), Color("#5b493c"))
	canvas.draw_line(Vector2(627, 244), Vector2(625, 238), Color("#d4b483"), 1.3)
	canvas.draw_line(Vector2(631, 244), Vector2(633, 237), Color("#8b4a42"), 1.3)
	# 日记本
	canvas.draw_rect(Rect2(560, 250, 34, 24), Color("#7a5139"))
	canvas.draw_rect(Rect2(562, 252, 14, 20), PAPER)
	canvas.draw_rect(Rect2(578, 252, 14, 20), PAPER_WARM)
	# 旧表（未取走前）
	if not watch_taken:
		canvas.draw_rect(Rect2(674, 250, 8, 26), Color("#5d3e2c"))
		draw_watch(canvas, Vector2(678, 263), 9.0, 4.25 * TAU / 12.0 - PI * 0.5, 15.0 * TAU / 60.0 - PI * 0.5)

	# 4) 书桌前的椅子
	var chair := Rect2(604, 386, 42, 26)
	draw_ground_shadow(canvas, Vector2(625, 412), 24.0, 0.24)
	canvas.draw_rect(chair, Color("#6a4b39"))
	canvas.draw_rect(Rect2(606, 404, 38, 10), Color("#543a2b"))
	canvas.draw_rect(chair, INK, false, 1.4)

	# 仅保留返回出口标识，屋里物件靠近自显提示
	label_pill(canvas, font, Vector2(158, 392), "← 回客厅", GOLD, 11)

# ------------------------------------------------------------------ 覆层特写界面（零PNG）
static func draw_diary_overlay(canvas: CanvasItem, font: Font, hand_font: Font) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 600), Color(0.05, 0.065, 0.075, 0.86))
	ArtKit.draw_soft_glow(canvas, Vector2(480.0, 282.0), 330.0, Color("#cfa266"), 0.09, 6)

	# 1) 传家硬壳深棕牛皮日记本外封 + 柔和投影 + 手工明线 + 弧形黄铜护角
	var cover := Rect2(196.0, 56.0, 568.0, 446.0)
	canvas.draw_rect(Rect2(cover.position + Vector2(12.0, 14.0), cover.size), Color(0.02, 0.015, 0.015, 0.36))
	canvas.draw_rect(Rect2(cover.position + Vector2(6.0, 8.0), cover.size), Color(0.02, 0.015, 0.015, 0.48))
	ArtKit.draw_v_gradient(canvas, cover, Color("#563624"), Color("#382115"), 10)
	# 细腻皮革肌理纹理与边缘受光高光
	for gi in 12:
		var gy: float = cover.position.y + 18.0 + float(gi) * 36.0
		canvas.draw_line(Vector2(cover.position.x + 12.0, gy), Vector2(cover.end.x - 12.0, gy), Color(0.16, 0.09, 0.05, 0.16), 1.0)
	canvas.draw_line(Vector2(cover.position.x + 2.0, cover.position.y + 2.0), Vector2(cover.end.x - 2.0, cover.position.y + 2.0), Color("#8f6547", 0.45), 1.8)
	canvas.draw_rect(cover, Color("#24140d"), false, 2.2)

	# 皮革外圈手工米金明线缝线（Saddle Stitching）
	var st_r: Rect2 = cover.grow(-7.0)
	var st_col := Color("#c9a570", 0.56)
	var sx: float = st_r.position.x + 20.0
	while sx < st_r.end.x - 24.0:
		canvas.draw_line(Vector2(sx, st_r.position.y), Vector2(sx + 6.0, st_r.position.y), st_col, 1.15)
		canvas.draw_line(Vector2(sx, st_r.end.y), Vector2(sx + 6.0, st_r.end.y), st_col, 1.15)
		sx += 11.0
	var sy: float = st_r.position.y + 20.0
	while sy < st_r.end.y - 24.0:
		canvas.draw_line(Vector2(st_r.position.x, sy), Vector2(st_r.position.x, sy + 6.0), st_col, 1.15)
		canvas.draw_line(Vector2(st_r.end.x, sy), Vector2(st_r.end.x, sy + 6.0), st_col, 1.15)
		sy += 11.0

	# 四角圆润复古黄铜包角（带斜棱反光与铜铆钉）
	_draw_brass_book_corner(canvas, cover.position, Vector2(1.0, 1.0))
	_draw_brass_book_corner(canvas, Vector2(cover.end.x, cover.position.y), Vector2(-1.0, 1.0))
	_draw_brass_book_corner(canvas, Vector2(cover.position.x, cover.end.y), Vector2(1.0, -1.0))
	_draw_brass_book_corner(canvas, cover.end, Vector2(-1.0, -1.0))

	# 2) 厚实书页切口叠层（左右与底部纸页层叠质感）
	var stack_l := Rect2(211.0, 78.0, 9.0, 406.0)
	var stack_r := Rect2(740.0, 78.0, 9.0, 406.0)
	var stack_b := Rect2(214.0, 482.0, 532.0, 7.0)
	canvas.draw_rect(stack_l, Color("#cbb998"))
	canvas.draw_rect(stack_r, Color("#c3b08e"))
	canvas.draw_rect(stack_b, Color("#b8a381"))
	for li in 4:
		var lx_l: float = stack_l.position.x + 2.0 + float(li) * 2.0
		var lx_r: float = stack_r.position.x + 1.5 + float(li) * 2.0
		canvas.draw_line(Vector2(lx_l, stack_l.position.y), Vector2(lx_l, stack_l.end.y), Color("#7d684d", 0.42), 0.9)
		canvas.draw_line(Vector2(lx_r, stack_r.position.y), Vector2(lx_r, stack_r.end.y), Color("#7d684d", 0.42), 0.9)
	for bi in 3:
		var by: float = stack_b.position.y + 2.0 + float(bi) * 2.0
		canvas.draw_line(Vector2(stack_b.position.x, by), Vector2(stack_b.end.x, by), Color("#6e5940", 0.38), 0.9)

	# 3) 展开双页纸面（温润泛黄纸色渐变 + 微妙纸纤维斑点 + 右上角淡茶渍圆痕）
	var left_page := Rect2(220.0, 76.0, 254.0, 406.0)
	var right_page := Rect2(486.0, 76.0, 254.0, 406.0)
	ArtKit.draw_v_gradient(canvas, left_page, Color("#f4ead4"), Color("#e8d9bb"), 8)
	ArtKit.draw_v_gradient(canvas, right_page, Color("#efe2c7"), Color("#e2d0ae"), 8)
	# 细腻陈旧纸面肌理微点
	for fi in 18:
		var fx: float = 232.0 + float((fi * 97) % 492)
		var fy: float = 90.0 + float((fi * 61) % 378)
		if fx > 466.0 and fx < 494.0:
			continue
		canvas.draw_circle(Vector2(fx, fy), 1.0 + float(fi % 2) * 0.6, Color("#967a54", 0.11))

	# 右页右上角淡淡的陈年茶杯圆渍水痕（严控在正文上方 y=88..142，绝不干扰文字）
	var ring_c := Vector2(692.0, 114.0)
	canvas.draw_circle(ring_c, 24.0, Color("#ad7d47", 0.05))
	canvas.draw_arc(ring_c, 23.5, 0.0, TAU, 32, Color("#996838", 0.14), 2.4, true)
	canvas.draw_arc(ring_c + Vector2(1.2, -0.8), 21.8, 0.4, PI * 1.65, 24, Color("#8a5a2e", 0.11), 1.3, true)
	canvas.draw_circle(ring_c + Vector2(-28.0, 14.0), 3.4, Color("#996838", 0.09))
	canvas.draw_circle(ring_c + Vector2(-19.0, 25.0), 2.0, Color("#996838", 0.10))

	# 淡淡蓝棕横格线与页侧竖直边线 + 复古页码
	canvas.draw_line(Vector2(242.0, 86.0), Vector2(242.0, 472.0), Color("#a85c4e", 0.18), 1.0)
	canvas.draw_line(Vector2(508.0, 86.0), Vector2(508.0, 472.0), Color("#a85c4e", 0.18), 1.0)
	for ly in range(132, 456, 36):
		canvas.draw_line(Vector2(236.0, float(ly)), Vector2(460.0, float(ly)), Color(0.36, 0.42, 0.46, 0.22), 1.0)
		canvas.draw_line(Vector2(500.0, float(ly)), Vector2(724.0, float(ly)), Color(0.36, 0.42, 0.46, 0.22), 1.0)
	canvas.draw_string(font, Vector2(234.0, 470.0), "18", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8c775c", 0.72))
	canvas.draw_string(font, Vector2(714.0, 470.0), "19", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8c775c", 0.72))

	# 右下页角微微翻卷的陈旧折角阴影
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(716.0, 482.0), Vector2(740.0, 458.0), Vector2(740.0, 482.0),
	]), Color("#c7b28c"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(716.0, 482.0), Vector2(740.0, 458.0), Vector2(722.0, 463.0),
	]), Color("#f7efdc"))
	canvas.draw_line(Vector2(716.0, 482.0), Vector2(740.0, 458.0), Color("#8c7456", 0.45), 1.1, true)
	canvas.draw_rect(left_page, Color("#968061", 0.55), false, 1.0)
	canvas.draw_rect(right_page, Color("#968061", 0.55), false, 1.0)

	# 4) 线装书脊中缝立体曲面阴影 + 凸起亚麻装订针脚 + 燕尾深红丝带书签
	for gi in 6:
		var gw: float = 28.0 - float(gi) * 4.2
		var ga: float = 0.045 + float(gi) * 0.032
		canvas.draw_rect(Rect2(474.0 - gw, 76.0, gw, 406.0), Color(0.18, 0.11, 0.06, ga))
		canvas.draw_rect(Rect2(486.0, 76.0, gw, 406.0), Color(0.18, 0.11, 0.06, ga))
	canvas.draw_rect(Rect2(474.0, 76.0, 12.0, 406.0), Color("#3c2518"))
	canvas.draw_line(Vector2(480.0, 76.0), Vector2(480.0, 482.0), Color("#1e110a", 0.82), 2.2)
	# 装订麻线针脚
	for st_y in [114.0, 194.0, 274.0, 354.0, 434.0]:
		canvas.draw_line(Vector2(477.5, st_y - 8.0), Vector2(482.5, st_y - 8.0), Color("#26160d"), 1.6)
		canvas.draw_line(Vector2(480.0, st_y - 8.0), Vector2(480.0, st_y + 8.0), Color("#e5d7bd", 0.85), 2.0, true)
		canvas.draw_line(Vector2(477.5, st_y + 8.0), Vector2(482.5, st_y + 8.0), Color("#26160d"), 1.6)

	# 深红丝带书签（从书脊底端自然飘出，带柔和阴影、丝绸高光与优雅燕尾 V 缺口）
	var rib_sh := PackedVector2Array([
		Vector2(478.0, 456.0), Vector2(487.0, 456.0),
		Vector2(492.0, 520.0), Vector2(484.5, 511.0), Vector2(479.0, 521.0),
	])
	canvas.draw_colored_polygon(rib_sh, Color(0.03, 0.02, 0.02, 0.42))
	var rib_poly := PackedVector2Array([
		Vector2(476.0, 452.0), Vector2(484.5, 452.0),
		Vector2(488.5, 518.0), Vector2(481.5, 509.0), Vector2(475.5, 519.0),
	])
	canvas.draw_colored_polygon(rib_poly, Color("#9e2c26"))
	canvas.draw_line(Vector2(479.8, 454.0), Vector2(482.2, 508.0), Color("#d65c52", 0.58), 1.8, true)
	_draw_closed_outline(canvas, rib_poly, Color("#4a1411", 0.72), 1.0)

	# 5) 右下留白处斜卧的复古黑漆黄铜钢笔（安全位于正文下方 y=365..458）
	_draw_vintage_fountain_pen(canvas, Vector2(634.0, 408.0), -0.34)

	# 6) 正文（完整保留原始坐标与两段对比笔迹）
	canvas.draw_string(font, Vector2(252, 162), "我要离开这里", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
	canvas.draw_set_transform(Vector2(262, 224), -0.025)
	canvas.draw_string(hand_font, Vector2.ZERO, "也走不远", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#3a2219"))
	canvas.draw_string(hand_font, Vector2(0.8, 0.4), "也走不远", HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color("#3a2219"))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_string(font, Vector2(248, 286), "（下面这半句笔迹更深、更稳）", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#735743"))
	canvas.draw_string(font, Vector2(522, 162), "翻黄的纸页边角卷着。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e6050"))
	canvas.draw_string(font, Vector2(522, 198), "墨水渗进纸纤维里，", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e6050"))
	canvas.draw_string(font, Vector2(522, 234), "不知是什么时候添上去的。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e6050"))
	label_pill(canvas, font, Vector2(480, 540), "旧日记 · E / Esc / 空格 收起（按 I 打开手记可随时重读）", GOLD, 14, 0.90)


static func _draw_closed_outline(canvas: CanvasItem, poly: PackedVector2Array, col: Color, width: float = 1.1) -> void:
	if poly.size() < 2:
		return
	canvas.draw_polyline(poly, col, width, true)
	canvas.draw_line(poly[poly.size() - 1], poly[0], col, width, true)


static func _draw_brass_book_corner(canvas: CanvasItem, corner: Vector2, dir: Vector2) -> void:
	var arm: float = 24.0
	var inner: float = 11.0
	var poly := PackedVector2Array([
		corner,
		corner + Vector2(dir.x * arm, 0.0),
		corner + Vector2(dir.x * arm, dir.y * 5.0),
		corner + Vector2(dir.x * inner, dir.y * inner),
		corner + Vector2(dir.x * 5.0, dir.y * arm),
		corner + Vector2(0.0, dir.y * arm),
	])
	canvas.draw_colored_polygon(poly, Color("#b88e4d"))
	canvas.draw_line(corner + Vector2(dir.x * 2.0, dir.y * 2.0), corner + Vector2(dir.x * (arm - 3.0), dir.y * 2.0), Color("#ecd08d", 0.85), 1.6)
	canvas.draw_line(corner + Vector2(dir.x * 2.0, dir.y * 2.0), corner + Vector2(dir.x * 2.0, dir.y * (arm - 3.0)), Color("#ecd08d", 0.72), 1.6)
	_draw_closed_outline(canvas, poly, Color("#4a3317"), 1.1)
	canvas.draw_circle(corner + Vector2(dir.x * 6.5, dir.y * 6.5), 1.8, Color("#f2dc9f"))
	canvas.draw_circle(corner + Vector2(dir.x * 6.5, dir.y * 6.5), 1.8, Color("#5c401c"), false, 0.8)


static func _draw_vintage_fountain_pen(canvas: CanvasItem, center: Vector2, angle: float) -> void:
	canvas.draw_set_transform(center, angle, Vector2.ONE)
	# 柔和落影
	var sh := PackedVector2Array([
		Vector2(-74.0, 5.5), Vector2(56.0, 5.5), Vector2(78.0, 9.5), Vector2(56.0, 12.5), Vector2(-74.0, 11.5),
	])
	canvas.draw_colored_polygon(sh, Color(0.18, 0.12, 0.07, 0.24))
	# 黑漆圆锥笔尾与主体笔杆
	var barrel := PackedVector2Array([
		Vector2(-78.0, -3.4), Vector2(-64.0, -5.8), Vector2(28.0, -6.0),
		Vector2(28.0, 6.0), Vector2(-64.0, 5.8), Vector2(-78.0, 3.4),
	])
	canvas.draw_colored_polygon(barrel, Color("#1f2023"))
	canvas.draw_line(Vector2(-68.0, -3.2), Vector2(26.0, -3.4), Color("#585d66", 0.58), 2.0, true)
	canvas.draw_line(Vector2(-64.0, 4.0), Vector2(26.0, 4.0), Color("#0d0e10", 0.75), 1.6)
	# 笔尾黄铜小环 + 笔帽双道雕花黄铜环 + 黄铜复古笔夹
	canvas.draw_rect(Rect2(-66.0, -5.7, 3.6, 11.4), Color("#cfa75e"))
	canvas.draw_rect(Rect2(14.0, -6.2, 5.0, 12.4), Color("#cfa75e"))
	canvas.draw_rect(Rect2(21.5, -6.2, 2.4, 12.4), Color("#e8c882"))
	# 优雅水滴头黄铜笔夹（沿笔杆上方延伸）
	canvas.draw_line(Vector2(-54.0, -6.8), Vector2(-10.0, -7.2), Color("#d4ad63"), 2.6, true)
	canvas.draw_line(Vector2(-54.0, -7.4), Vector2(-12.0, -7.8), Color("#f5df9f", 0.8), 1.0, true)
	canvas.draw_circle(Vector2(-56.0, -6.8), 3.0, Color("#cfa75e"))
	canvas.draw_circle(Vector2(-56.0, -7.2), 1.2, Color("#f7e7b5"))
	# 锥形黑树脂握位与镀金笔舌
	var grip := PackedVector2Array([
		Vector2(28.0, -5.2), Vector2(46.0, -3.6), Vector2(46.0, 3.6), Vector2(28.0, 5.2),
	])
	canvas.draw_colored_polygon(grip, Color("#2a2c30"))
	canvas.draw_rect(Rect2(44.0, -3.8, 2.6, 7.6), Color("#c99f54"))
	# 雕花黄金/黄铜铱金笔尖（带中缝与呼吸孔）
	var nib := PackedVector2Array([
		Vector2(46.6, -3.4), Vector2(58.0, -4.4), Vector2(76.0, 0.0), Vector2(58.0, 4.4), Vector2(46.6, 3.4),
	])
	canvas.draw_colored_polygon(nib, Color("#dfb96d"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(48.0, -2.5), Vector2(58.0, -3.2), Vector2(72.0, 0.0), Vector2(56.0, -0.4),
	]), Color("#f7e3a8", 0.72))
	_draw_closed_outline(canvas, nib, Color("#523916"), 1.0)
	canvas.draw_line(Vector2(56.0, 0.0), Vector2(75.0, 0.0), Color("#36240c"), 0.9)
	canvas.draw_circle(Vector2(55.0, 0.0), 1.4, Color("#36240c"))
	_draw_closed_outline(canvas, barrel, Color("#101114"), 1.1)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_photo_1998_overlay(canvas: CanvasItem, font: Font, hand_font: Font) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 600), Color(0.055, 0.07, 0.08, 0.86))
	ArtKit.draw_soft_glow(canvas, Vector2(480.0, 270.0), 320.0, Color("#dbb273"), 0.08, 5)

	# 1) 博物馆级复古米黄卡纸相框装裱底板 + 层次投影
	var frame := Rect2(240.0, 68.0, 480.0, 424.0)
	canvas.draw_rect(Rect2(frame.position + Vector2(11.0, 12.0), frame.size), Color(0.02, 0.02, 0.03, 0.34))
	canvas.draw_rect(Rect2(frame.position + Vector2(5.0, 6.0), frame.size), Color(0.02, 0.02, 0.03, 0.48))
	ArtKit.draw_v_gradient(canvas, frame, Color("#f2e6cc"), Color("#e4d2ae"), 10)
	var pic := Rect2(268.0, 96.0, 424.0, 284.0)

	# 2) 1998 年盛夏午后画面背景（严控在 pic 视窗 x=268..692, y=96..380 内）
	# 蔚蓝转暖金晚夏渐变晴空
	ArtKit.draw_v_gradient(canvas, Rect2(pic.position.x, pic.position.y, pic.size.x, 82.0), Color("#6998ae"), Color("#a4c4bd"), 8)
	ArtKit.draw_v_gradient(canvas, Rect2(pic.position.x, pic.position.y + 82.0, pic.size.x, 76.0), Color("#a4c4bd"), Color("#eed59b"), 8)
	# 左上方温暖盛夏阳光光晕与斜射光柱
	ArtKit.draw_soft_glow(canvas, Vector2(304.0, 132.0), 36.0, Color("#fff2be"), 0.46, 5)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(268.0, 96.0), Vector2(354.0, 96.0), Vector2(506.0, 380.0), Vector2(382.0, 380.0),
	]), Color(1.0, 0.93, 0.72, 0.11))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(368.0, 96.0), Vector2(416.0, 96.0), Vector2(576.0, 380.0), Vector2(514.0, 380.0),
	]), Color(1.0, 0.95, 0.78, 0.07))

	# 蓬松盛夏白云（ArtKit.draw_cloud_cluster）
	ArtKit.draw_cloud_cluster(canvas, Vector2(366.0, 136.0), 0.58, Color("#fdf7e8"), Color("#c7baa4"), 0.84)
	ArtKit.draw_cloud_cluster(canvas, Vector2(508.0, 124.0), 0.70, Color("#fef9ec"), Color("#c3b8a2"), 0.88)
	ArtKit.draw_cloud_cluster(canvas, Vector2(624.0, 142.0), 0.50, Color("#fcf4e2"), Color("#c4b69e"), 0.78)

	# 远山暖绿剪影
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(268.0, 254.0), Vector2(268.0, 224.0), Vector2(342.0, 206.0),
		Vector2(438.0, 220.0), Vector2(548.0, 202.0), Vector2(646.0, 218.0),
		Vector2(692.0, 212.0), Vector2(692.0, 254.0),
	]), Color("#8fa694"))

	# 远处老镇错落灰瓦白墙屋顶（ArtKit.draw_tiled_roof）
	canvas.draw_rect(Rect2(348.0, 232.0, 62.0, 24.0), Color("#ddd2bc"))
	ArtKit.draw_tiled_roof(canvas, 346.0, 412.0, 234.0, 217.0, Color("#606f74"), 0.05, 5.0)
	canvas.draw_rect(Rect2(476.0, 228.0, 74.0, 28.0), Color("#e2d7c2"))
	ArtKit.draw_tiled_roof(canvas, 474.0, 552.0, 230.0, 211.0, Color("#6b5c54"), 0.04, 5.0)
	canvas.draw_rect(Rect2(566.0, 234.0, 56.0, 22.0), Color("#d7ccb5"))
	ArtKit.draw_tiled_roof(canvas, 564.0, 624.0, 236.0, 221.0, Color("#5c6c70"), 0.06, 4.0)
	# 远景老屋小窗点缀
	for wx in [366.0, 386.0, 494.0, 518.0, 586.0]:
		canvas.draw_rect(Rect2(wx, 238.0, 8.0, 9.0), Color("#586e75", 0.75))

	# 盛夏浓荫白杨与乔木（ArtKit.draw_layered_tree，定格盛夏风貌）
	ArtKit.draw_layered_tree(canvas, Vector2(298.0, 266.0), 0.56, Color("#567c4c"), Color("#9cb868"), Color("#684e39"), 0.0, 0.4)
	ArtKit.draw_layered_tree(canvas, Vector2(442.0, 260.0), 0.44, Color("#5e8453"), Color("#a6c270"), Color("#6e543e"), 0.0, 1.3)
	ArtKit.draw_layered_tree(canvas, Vector2(654.0, 268.0), 0.62, Color("#4f7547"), Color("#94b362"), Color("#614935"), 0.0, 2.2)

	# 阳光草坪带与老镇游乐场夯土沙地
	ArtKit.draw_v_gradient(canvas, Rect2(268.0, 252.0, 424.0, 32.0), Color("#809e5e"), Color("#6c8a50"), 5)
	for gi in 18:
		var gx: float = 278.0 + float(gi) * 23.0 + float((gi * 7) % 9)
		var gy: float = 266.0 + float((gi * 11) % 14)
		canvas.draw_line(Vector2(gx, gy), Vector2(gx - 2.0, gy - 6.0), Color("#597841"), 1.2, true)
		canvas.draw_line(Vector2(gx + 2.5, gy), Vector2(gx + 4.0, gy - 7.0), Color("#9bb86c"), 1.1, true)
		if gi % 4 == 1:
			canvas.draw_circle(Vector2(gx + 1.0, gy - 6.5), 1.6, Color("#f7ecd0", 0.85))
	ArtKit.draw_v_gradient(canvas, Rect2(268.0, 282.0, 424.0, 98.0), Color("#caa776"), Color("#a58255"), 8)
	# 阳光斑驳地面光影与秋千架柔和投影
	canvas.draw_circle(Vector2(408.0, 336.0), 58.0, Color("#e8cc92", 0.20))
	ArtKit.draw_shadow_ellipse(canvas, Vector2(408.0, 352.0), 82.0, 11.0, 0.16)
	ArtKit.draw_shadow_ellipse(canvas, Vector2(408.0, 332.0), 26.0, 6.0, 0.22)

	# 3) 游乐场蓝漆 A 字铁秋千架（后支架、横梁、铁链与木坐板）
	var pipe_c := Color("#4c7891")
	var pipe_hi := Color("#83aec4")
	var pipe_sh := Color("#2e4f63")
	# 后侧两条 A 字铁腿
	canvas.draw_line(Vector2(344.0, 150.0), Vector2(360.0, 348.0), pipe_sh, 5.2, true)
	canvas.draw_line(Vector2(474.0, 150.0), Vector2(456.0, 348.0), pipe_sh, 5.2, true)
	# 横向加固撑杆
	canvas.draw_line(Vector2(335.0, 234.0), Vector2(353.0, 234.0), pipe_c, 3.2, true)
	canvas.draw_line(Vector2(465.0, 234.0), Vector2(484.0, 234.0), pipe_c, 3.2, true)
	# 顶部蓝漆圆钢横梁与紧固套环
	canvas.draw_line(Vector2(332.0, 150.0), Vector2(486.0, 150.0), pipe_sh, 7.6, true)
	canvas.draw_line(Vector2(332.0, 149.0), Vector2(486.0, 149.0), pipe_c, 5.4, true)
	canvas.draw_line(Vector2(334.0, 147.6), Vector2(484.0, 147.6), pipe_hi, 1.5, true)
	for cx_ring in [344.0, 393.0, 423.0, 474.0]:
		canvas.draw_rect(Rect2(cx_ring - 4.0, 145.5, 8.0, 9.0), Color("#385b70"))
		canvas.draw_rect(Rect2(cx_ring - 4.0, 145.5, 8.0, 9.0), INK, false, 0.9)

	# 双股铁链（逐环绘制金属反光，恰合五岁囡囡双手抓握间距）
	for ch_x in [393.0, 423.0]:
		canvas.draw_line(Vector2(ch_x, 154.0), Vector2(ch_x, 297.0), Color("#586168"), 2.1, true)
		var ly: float = 159.0
		while ly < 294.0:
			canvas.draw_circle(Vector2(ch_x, ly), 1.6, Color("#99a4ab"))
			canvas.draw_circle(Vector2(ch_x - 0.5, ly - 0.4), 0.7, Color("#eef3f5", 0.85))
			ly += 6.5

	# 4) 秋千身旁/后方三位洋溢笑意的年轻大人（统一 ArtKit.draw_character 原生自然姿态，零多余肢体）
	# 前侧左 A 字铁腿（老陈站在铁柱左侧，右手自然轻搭柱身）
	canvas.draw_line(Vector2(344.0, 150.0), Vector2(328.0, 354.0), pipe_c, 5.8, true)
	canvas.draw_line(Vector2(342.5, 151.0), Vector2(326.5, 353.0), pipe_hi, 1.4, true)
	# (A) 左侧：年轻老陈（深黑短发、青灰工装外套、自豪温暖笑意，右手轻扶秋千蓝铁柱）
	ArtKit.draw_character(canvas, Vector2(318.0, 358.0), Color("#466463"), Color("#241f1f"), {
		"height": 114.0,
		"facing": 1,
		"emotion": "happy",
		"holding_score": true,
		"skin": Color("#e4be96"),
		"shirt": Color("#eee5d2"),
		"pants": Color("#2d363b"),
		"shoe": Color("#21201e"),
	})

	# (B) 中右：年轻老周（鬓角初生微霜、橄榄绿电工服 + 斜挎工具带、爽朗笑容伸左手稳稳扶住秋千右链）
	ArtKit.draw_character(canvas, Vector2(456.0, 354.0), Color("#5c684f"), Color("#3e3c3a"), {
		"height": 116.0,
		"facing": -1,
		"emotion": "happy",
		"gray_temples": true,
		"clap_arm": true,
		"skin": Color("#dfb58e"),
		"shirt": Color("#e6dec8"),
		"pants": Color("#303634"),
		"shoe": Color("#24201c"),
	})
	# 老周胸前斜挎电工帆布带与腰间黄铜扣工具腰带
	canvas.draw_line(Vector2(466.0, 291.0), Vector2(444.0, 323.0), Color("#63462c"), 4.6, true)
	canvas.draw_line(Vector2(466.0, 291.0), Vector2(444.0, 323.0), Color("#916d49", 0.65), 1.2, true)
	canvas.draw_rect(Rect2(442.0, 318.0, 28.0, 4.5), Color("#4a3320"))
	canvas.draw_rect(Rect2(452.0, 317.5, 6.0, 5.5), Color("#cfa55c"))
	canvas.draw_rect(Rect2(461.0, 318.5, 9.0, 11.0), Color("#593f28"))
	# 前侧右 A 字铁腿
	canvas.draw_line(Vector2(474.0, 150.0), Vector2(496.0, 354.0), pipe_c, 5.8, true)
	canvas.draw_line(Vector2(472.6, 151.0), Vector2(494.6, 353.0), pipe_hi, 1.4, true)

	# (C) 最右：年轻吴长庚（黑发、标志性厚框眼镜、蓝色修理铺衬衫，微笑双手捧着一盘复古卡式磁带）
	ArtKit.draw_character(canvas, Vector2(574.0, 356.0), Color("#4b688a"), Color("#262426"), {
		"height": 115.0,
		"facing": -1,
		"emotion": "happy",
		"glasses": true,
		"holding_envelope": true,
		"holding_score": true,
		"skin": Color("#e4bf99"),
		"shirt": Color("#ece6d8"),
		"pants": Color("#2c3440"),
		"shoe": Color("#202226"),
	})
	# 吴长庚双手捧持的复古卡式磁带（清晰外壳、米黄红条标签与双卷轴孔）
	var tape_r := Rect2(560.0, 308.0, 24.0, 15.0)
	canvas.draw_rect(Rect2(tape_r.position + Vector2(1.0, 1.5), tape_r.size), Color(0.06, 0.06, 0.08, 0.35))
	canvas.draw_rect(tape_r, Color("#272a2e"))
	canvas.draw_rect(Rect2(tape_r.position.x + 2.0, tape_r.position.y + 2.0, 20.0, 8.0), Color("#f2e5c9"))
	canvas.draw_rect(Rect2(tape_r.position.x + 2.0, tape_r.position.y + 2.0, 20.0, 2.5), Color("#c44d3e"))
	canvas.draw_circle(tape_r.position + Vector2(7.5, 8.0), 2.2, Color("#3a3430"))
	canvas.draw_circle(tape_r.position + Vector2(16.5, 8.0), 2.2, Color("#3a3430"))
	canvas.draw_circle(tape_r.position + Vector2(7.5, 8.0), 0.9, Color("#f2e5c9"))
	canvas.draw_circle(tape_r.position + Vector2(16.5, 8.0), 0.9, Color("#f2e5c9"))
	canvas.draw_rect(tape_r, INK, false, 0.9)

	# 5) 前景秋千木坐板与欢笑荡秋千的五岁囡囡（ArtKit.draw_character 原生抓链姿态 + 蓬松黄裙褶边与红皮鞋高光）
	var seat_r := Rect2(384.0, 297.0, 48.0, 7.5)
	canvas.draw_rect(seat_r, Color("#8a5c39"))
	canvas.draw_line(Vector2(seat_r.position.x + 2.0, seat_r.position.y + 1.5), Vector2(seat_r.end.x - 2.0, seat_r.position.y + 1.5), Color("#b88659", 0.72), 1.5)
	canvas.draw_rect(seat_r, INK, false, 1.1)
	canvas.draw_circle(Vector2(393.0, 298.0), 2.1, Color("#606a70"))
	canvas.draw_circle(Vector2(423.0, 298.0), 2.1, Color("#606a70"))

	ArtKit.draw_character(canvas, Vector2(408.0, 326.0), Color("#f0cf62"), Color("#282120"), {
		"height": 76.0,
		"facing": 0,
		"emotion": "happy",
		"dress": true,
		"twin_buns": true,
		"hairclip": true,
		"skin": Color("#f2d2b5"),
		"shirt": Color("#faf4e6"),
		"pants": Color("#f5ecd8"),
		"shoe": Color("#c93d35"),
	})
	# 为囡囡叠加双揪红发带飘尾、明媚向日葵黄荷叶边裙摆与晶亮前踢的小红皮鞋（无缝覆盖原生脚部）
	for sgn_b in [-1.0, 1.0]:
		var sgn_f: float = float(sgn_b)
		var rib_pt := Vector2(408.0 + sgn_f * 8.6, 274.2)
		canvas.draw_circle(rib_pt, 2.2, Color("#d6483e"))
		canvas.draw_line(rib_pt, rib_pt + Vector2(sgn_f * 3.8, 4.2), Color("#d6483e"), 1.5, true)
	var skirt_flare := PackedVector2Array([
		Vector2(396.5, 295.0), Vector2(419.5, 295.0),
		Vector2(425.5, 311.5), Vector2(408.0, 314.5), Vector2(390.5, 311.5),
	])
	canvas.draw_colored_polygon(skirt_flare, Color("#f2d163"))
	canvas.draw_line(Vector2(403.0, 298.0), Vector2(400.0, 311.5), Color("#cfa43c", 0.65), 1.2, true)
	canvas.draw_line(Vector2(413.0, 298.0), Vector2(416.0, 311.5), Color("#cfa43c", 0.65), 1.2, true)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(390.5, 311.5), Vector2(399.0, 314.0), Vector2(408.0, 312.0), Vector2(417.0, 314.0), Vector2(425.5, 311.5),
	]), Color("#faf3e0"), 1.6, true)
	_draw_closed_outline(canvas, skirt_flare, INK, 1.15)
	# 双手贴合铁链高光强化（紧贴 ArtKit 原生手掌位置）
	canvas.draw_circle(Vector2(394.5, 304.2), 2.5, Color("#f2d2b5"))
	canvas.draw_arc(Vector2(394.5, 304.2), 2.5, 0.0, TAU, 10, INK, 0.9, true)
	canvas.draw_circle(Vector2(421.5, 304.2), 2.5, Color("#f2d2b5"))
	canvas.draw_arc(Vector2(421.5, 304.2), 2.5, 0.0, TAU, 10, INK, 0.9, true)
	# 圆润前踢的小红玛丽珍皮鞋点睛（与原生双脚完全重合无重影）
	for shoe_pt in [Vector2(403.8, 324.2), Vector2(412.2, 323.0)]:
		var sp_v: Vector2 = shoe_pt as Vector2
		canvas.draw_set_transform(sp_v, -0.18 if sp_v.x > 408.0 else 0.12, Vector2(1.32, 0.86))
		canvas.draw_circle(Vector2.ZERO, 3.9, Color("#cc3b33"))
		canvas.draw_circle(Vector2(-0.8, -1.0), 1.2, Color("#f5ada3", 0.88))
		canvas.draw_arc(Vector2.ZERO, 3.9, 0.0, TAU, 12, INK, 0.95, true)
		canvas.draw_set_transform(Vector2.ZERO)

	# 6) 1998 复古暖棕胶片釉色、胶片边角微暗与柔和漏光
	canvas.draw_rect(pic, Color(0.95, 0.84, 0.62, 0.14))
	canvas.draw_rect(Rect2(pic.position.x, pic.position.y, pic.size.x, 14.0), Color(0.24, 0.16, 0.08, 0.10))
	canvas.draw_rect(Rect2(pic.position.x, pic.end.y - 16.0, pic.size.x, 16.0), Color(0.24, 0.16, 0.08, 0.14))
	canvas.draw_rect(Rect2(pic.position.x, pic.position.y, 14.0, pic.size.y), Color(0.24, 0.16, 0.08, 0.10))
	canvas.draw_rect(Rect2(pic.end.x - 14.0, pic.position.y, 14.0, pic.size.y), Color(0.24, 0.16, 0.08, 0.10))
	canvas.draw_rect(Rect2(pic.position.x, pic.position.y, 18.0, pic.size.y), Color(1.0, 0.78, 0.42, 0.07))

	# 干净的相纸米白外遮罩边条（彻底杜绝任何景物溢出相窗）
	var border_top := Rect2(frame.position.x, frame.position.y, frame.size.x, pic.position.y - frame.position.y)
	var border_bot := Rect2(frame.position.x, pic.end.y, frame.size.x, frame.end.y - pic.end.y)
	var border_left := Rect2(frame.position.x, pic.position.y, pic.position.x - frame.position.x, pic.size.y)
	var border_right := Rect2(pic.end.x, pic.position.y, frame.end.x - pic.end.x, pic.size.y)
	canvas.draw_rect(border_top, Color("#efe2c6"))
	canvas.draw_rect(border_bot, Color("#e7d7b6"))
	canvas.draw_rect(border_left, Color("#ece0c3"))
	canvas.draw_rect(border_right, Color("#eadbc0"))

	# 外卡纸微暗复古压印边与相片内嵌描边
	canvas.draw_rect(frame, GOLD_DIM, false, 2.0)
	canvas.draw_rect(frame.grow(-5.0), Color(GOLD_DIM, 0.28), false, 1.0)
	canvas.draw_rect(pic, Color("#8a7355"), false, 1.5)

	# 7) 四枚深色复古三角相角贴（相角贴纸压住相片四角）
	_draw_photo_corner_tab(canvas, pic.position, Vector2(1.0, 1.0))
	_draw_photo_corner_tab(canvas, Vector2(pic.end.x, pic.position.y), Vector2(-1.0, 1.0))
	_draw_photo_corner_tab(canvas, Vector2(pic.position.x, pic.end.y), Vector2(1.0, -1.0))
	_draw_photo_corner_tab(canvas, pic.end, Vector2(-1.0, -1.0))

	# 8) 八仙桌玻璃下清透斜向玻璃反光带
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(292.0, 96.0), Vector2(334.0, 96.0), Vector2(468.0, 380.0), Vector2(428.0, 380.0),
	]), Color(1.0, 0.98, 0.92, 0.16))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(346.0, 96.0), Vector2(358.0, 96.0), Vector2(492.0, 380.0), Vector2(480.0, 380.0),
	]), Color(1.0, 0.99, 0.95, 0.11))

	# 9) 下方相纸米白留白手写日期与铅笔说明字
	canvas.draw_string(hand_font, Vector2(534.0, 400.0), "1998.08 · 老镇游乐场", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e543a"))
	canvas.draw_string(hand_font, Vector2(282.0, 428.0), "背面铅笔字：1998年夏，老街秋千。", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	canvas.draw_string(font, Vector2(282.0, 458.0), "压在八仙桌玻璃下的泛黄合影，边角已经微微发卷。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#64513d"))
	label_pill(canvas, font, Vector2(480, 540), "泛黄合影 · E / Esc / 空格 收起", GOLD, 14, 0.90)


static func _draw_photo_corner_tab(canvas: CanvasItem, corner: Vector2, dir: Vector2) -> void:
	var leg: float = 20.0
	var out_off := Vector2(-dir.x * 2.5, -dir.y * 2.5)
	var base: Vector2 = corner + out_off
	var sh_tri := PackedVector2Array([
		base + Vector2(1.5, 2.0),
		base + Vector2(dir.x * leg + 1.5, 2.0),
		base + Vector2(1.5, dir.y * leg + 2.0),
	])
	canvas.draw_colored_polygon(sh_tri, Color(0.06, 0.04, 0.03, 0.28))
	var tri := PackedVector2Array([
		base,
		base + Vector2(dir.x * leg, 0.0),
		base + Vector2(0.0, dir.y * leg),
	])
	canvas.draw_colored_polygon(tri, Color("#352c28"))
	canvas.draw_line(base + Vector2(dir.x * (leg - 3.0), dir.y * 1.5), base + Vector2(dir.x * 1.5, dir.y * (leg - 3.0)), Color("#b8955c", 0.72), 1.2, true)
	_draw_closed_outline(canvas, tri, Color("#1c1614"), 1.0)


static func draw_grandma_note_overlay(canvas: CanvasItem, font: Font, hand_font: Font) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 600), Color(0.055, 0.065, 0.075, 0.86))
	ArtKit.draw_soft_glow(canvas, Vector2(480.0, 280.0), 340.0, Color("#cfa266"), 0.08, 5)

	# 1) 奶奶的老胡桃木针线盒（带木纹边框、榫卯角线、雕木隔板与绒布底衬）
	var box := Rect2(142.0, 62.0, 676.0, 436.0)
	canvas.draw_rect(Rect2(box.position + Vector2(11.0, 12.0), box.size), Color(0.02, 0.015, 0.015, 0.36))
	canvas.draw_rect(Rect2(box.position + Vector2(5.0, 6.0), box.size), Color(0.02, 0.015, 0.015, 0.50))
	ArtKit.draw_wood_planks(canvas, box, Color("#5c3a25"), 32.0, 0.14)
	canvas.draw_rect(box, Color("#29170d"), false, 2.5)
	canvas.draw_rect(box.grow(-4.0), Color("#8c6244", 0.45), false, 1.4)

	# 针线盒内膛深红褐暖布底衬 + 雕木隔板框
	var inner_box := box.grow(-14.0)
	ArtKit.draw_v_gradient(canvas, inner_box, Color("#4b2e24"), Color("#372018"), 8)
	canvas.draw_rect(inner_box, Color("#24140e"), false, 2.0)
	# 左右分隔木格条（形成左侧线轴格、中间信纸区、右侧顶针纽扣格）
	var div_l := Rect2(222.0, inner_box.position.y, 10.0, inner_box.size.y)
	var div_r := Rect2(728.0, inner_box.position.y, 10.0, inner_box.size.y)
	ArtKit.draw_v_gradient(canvas, div_l, Color("#6b462d"), Color("#472c1b"), 6)
	ArtKit.draw_v_gradient(canvas, div_r, Color("#6b462d"), Color("#472c1b"), 6)
	canvas.draw_line(Vector2(div_l.position.x + 2.0, div_l.position.y), Vector2(div_l.position.x + 2.0, div_l.end.y), Color("#996d49", 0.55), 1.4)
	canvas.draw_line(Vector2(div_r.position.x + 2.0, div_r.position.y), Vector2(div_r.position.x + 2.0, div_r.end.y), Color("#996d49", 0.55), 1.4)
	canvas.draw_rect(div_l, Color("#29170d"), false, 1.1)
	canvas.draw_rect(div_r, Color("#29170d"), false, 1.1)

	# 2) 左侧木格：朱红棉线木线轴 + 穿红线的银钢缝衣针
	# 车床旋木线轴（上下桦木轮盘 + 密实缠绕的朱红棉线 + 光泽高光）
	var sp_c := Vector2(189.0, 316.0)
	canvas.draw_rect(Rect2(sp_c.x - 18.0, sp_c.y - 42.0, 42.0, 92.0), Color(0.05, 0.02, 0.02, 0.34))
	# 紧密缠绕的红棉线圆柱体
	var thread_r := Rect2(sp_c.x - 16.0, sp_c.y - 34.0, 32.0, 68.0)
	canvas.draw_rect(thread_r, Color("#b33329"))
	for ti in 16:
		var ty: float = thread_r.position.y + 2.5 + float(ti) * 4.1
		canvas.draw_line(Vector2(thread_r.position.x + 1.0, ty), Vector2(thread_r.end.x - 1.0, ty + 1.2), Color("#d95345", 0.72), 1.6, true)
		canvas.draw_line(Vector2(thread_r.position.x + 1.0, ty + 1.8), Vector2(thread_r.end.x - 1.0, ty + 2.8), Color("#751c16", 0.55), 1.0)
	# 左侧亮部光泽条
	canvas.draw_rect(Rect2(thread_r.position.x + 4.0, thread_r.position.y, 7.0, thread_r.size.y), Color("#f58d7f", 0.24))
	canvas.draw_rect(thread_r, Color("#4a1410"), false, 1.0)
	# 上下旋木端盘与中心轴孔
	for fy in [sp_c.y - 43.0, sp_c.y + 34.0]:
		var fl := Rect2(sp_c.x - 21.0, fy, 42.0, 9.0)
		ArtKit.draw_v_gradient(canvas, fl, Color("#c79b66"), Color("#875d34"), 4)
		canvas.draw_line(Vector2(fl.position.x + 2.0, fl.position.y + 2.0), Vector2(fl.end.x - 2.0, fl.position.y + 2.0), Color("#ebd09d", 0.65), 1.3)
		canvas.draw_rect(fl, Color("#3b2313"), false, 1.1)
	canvas.draw_circle(Vector2(sp_c.x, sp_c.y - 38.5), 2.2, Color("#362012"))

	# 银亮钢缝衣针 + 柔美弯曲的朱红棉线环
	var nd_a := Vector2(172.0, 134.0)
	var nd_b := Vector2(209.0, 212.0)
	canvas.draw_line(nd_a + Vector2(2.5, 3.0), nd_b + Vector2(2.5, 3.0), Color(0.06, 0.03, 0.02, 0.36), 2.8, true)
	canvas.draw_line(nd_a, nd_b, Color("#c5cfd4"), 2.5, true)
	canvas.draw_line(nd_a, nd_b, Color("#f7fbff", 0.85), 1.0, true)
	canvas.draw_circle(nd_a.lerp(nd_b, 0.14), 1.5, Color("#2e2018")) # 针眼
	# 穿过针眼垂落并绕向线轴的弯曲红线
	var thread_loop := PackedVector2Array([
		nd_a.lerp(nd_b, 0.14),
		Vector2(166.0, 168.0),
		Vector2(174.0, 206.0),
		Vector2(198.0, 236.0),
		Vector2(180.0, 260.0),
		Vector2(196.0, 278.0),
		Vector2(189.0, 286.0),
	])
	canvas.draw_polyline(thread_loop, Color("#d14236", 0.90), 1.7, true)

	# 3) 右侧木格：压坑黄铜顶针 + 复古四眼贝母纽扣
	# 细密蜂窝压坑黄铜顶针
	var th_c := Vector2(770.0, 204.0)
	canvas.draw_set_transform(th_c, 0.24, Vector2.ONE)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-13.0, 22.0), Vector2(-10.0, -14.0), Vector2(10.0, -14.0), Vector2(13.0, 22.0),
	]), Color(0.04, 0.02, 0.02, 0.34))
	var th_poly := PackedVector2Array([
		Vector2(-15.0, 18.0), Vector2(-11.0, -16.0), Vector2(-6.0, -23.0),
		Vector2(6.0, -23.0), Vector2(11.0, -16.0), Vector2(15.0, 18.0),
	])
	canvas.draw_colored_polygon(th_poly, Color("#c4974b"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, 17.0), Vector2(-6.0, -21.0), Vector2(-1.0, -21.0), Vector2(-2.0, 17.0),
	]), Color("#f5dc99", 0.65))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(5.0, 17.0), Vector2(4.0, -20.0), Vector2(10.0, -16.0), Vector2(14.0, 17.0),
	]), Color("#7d5824", 0.55))
	# 细密顶针防滑压点
	for row_i in 5:
		var dy: float = -15.0 + float(row_i) * 6.0
		for col_i in 4:
			var dx: float = -7.5 + float(col_i) * 5.0
			canvas.draw_circle(Vector2(dx, dy), 1.05, Color("#634419", 0.72))
	canvas.draw_rect(Rect2(-16.0, 15.0, 32.0, 4.5), Color("#dfc074"))
	_draw_closed_outline(canvas, th_poly, Color("#422b0e"), 1.1)
	canvas.draw_set_transform(Vector2.ZERO)

	# 温润四眼珍珠贝母复古纽扣（带微微珠光晕与十字红线脚）
	var btn_c := Vector2(770.0, 328.0)
	canvas.draw_circle(btn_c + Vector2(3.0, 4.0), 21.0, Color(0.04, 0.02, 0.02, 0.36))
	canvas.draw_circle(btn_c, 20.5, Color("#e8dfd0"))
	canvas.draw_arc(btn_c, 16.5, PI * 1.1, PI * 1.85, 14, Color("#f7e8ef", 0.78), 3.0, true)
	canvas.draw_arc(btn_c, 16.0, 0.2, PI * 0.9, 14, Color("#cde2e0", 0.45), 2.5, true)
	canvas.draw_circle(btn_c, 13.5, Color("#d8cebc", 0.65))
	canvas.draw_arc(btn_c, 13.5, 0.0, TAU, 24, Color("#9c8f7a", 0.65), 1.1, true)
	canvas.draw_arc(btn_c, 20.5, 0.0, TAU, 28, Color("#5c4e3d"), 1.3, true)
	var h_pts: Array = [
		btn_c + Vector2(-4.2, -4.2), btn_c + Vector2(4.2, -4.2),
		btn_c + Vector2(-4.2, 4.2), btn_c + Vector2(4.2, 4.2),
	]
	for hp in h_pts:
		canvas.draw_circle(hp as Vector2, 1.9, Color("#403126"))
	canvas.draw_line(h_pts[0] as Vector2, h_pts[3] as Vector2, Color("#c94136"), 1.7, true)
	canvas.draw_line(h_pts[1] as Vector2, h_pts[2] as Vector2, Color("#c94136"), 1.7, true)

	# 4) 中央泛黄便签纸（完全保留原文字位置，新增温和折痕、微卷折角与红棉线絮）
	var card := Rect2(236.0, 94.0, 488.0, 372.0)
	canvas.draw_rect(Rect2(card.position + Vector2(6.0, 8.0), card.size), Color(0.02, 0.015, 0.015, 0.44))
	ArtKit.draw_v_gradient(canvas, card, Color("#f5ebd6"), Color("#e8d9bc"), 10)
	canvas.draw_rect(Rect2(236.0, 94.0, 488.0, 42.0), Color("#dfd0b2"))
	canvas.draw_line(Vector2(236.0, 136.0), Vector2(724.0, 136.0), Color("#b59f7e", 0.72), 1.2)
	# 纸面横向折叠压痕（纸张曾对折收在针线盒里）
	var crease_y: float = 258.0
	canvas.draw_line(Vector2(237.0, crease_y), Vector2(723.0, crease_y), Color(0.28, 0.20, 0.12, 0.14), 2.4)
	canvas.draw_line(Vector2(237.0, crease_y - 1.5), Vector2(723.0, crease_y - 1.5), Color(1.0, 0.98, 0.92, 0.34), 1.2)
	# 右下角轻微卷起的狗耳折角
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(692.0, 466.0), Vector2(724.0, 434.0), Vector2(724.0, 466.0),
	]), Color("#3e241b"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(688.0, 466.0), Vector2(724.0, 430.0), Vector2(704.0, 444.0),
	]), Color(0.18, 0.12, 0.07, 0.24))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(692.0, 466.0), Vector2(724.0, 434.0), Vector2(698.0, 439.0),
	]), Color("#f7efdd"))
	canvas.draw_line(Vector2(692.0, 466.0), Vector2(724.0, 434.0), Color("#9e8767", 0.62), 1.1, true)
	canvas.draw_rect(card, GOLD_DIM, false, 1.8)

	# 便签左下纸角沾着的一小缕红棉线絮（呼应底部描述文案）
	var wisp := PackedVector2Array([
		Vector2(246.0, 444.0), Vector2(252.0, 436.0), Vector2(261.0, 440.0), Vector2(266.0, 433.0),
	])
	canvas.draw_polyline(wisp, Color("#cc3f34", 0.85), 1.5, true)
	canvas.draw_line(Vector2(254.0, 437.0), Vector2(257.0, 430.0), Color("#d9564a", 0.65), 1.0, true)

	# 正文（原封不动保留清晰排版）
	canvas.draw_string(font, Vector2(264, 122), "奶奶的针线篮 · 夹页便签", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	for ly in [210, 276, 342]:
		canvas.draw_line(Vector2(266, ly), Vector2(692, ly), Color(0.45, 0.37, 0.28, 0.25), 1.0)
	var lines := [
		"东头老周可怜，别当着他面提孩子；",
		"陈家父女犟到一块去了，都是嘴硬心软；",
		"巷口修理店的吴叔，这些年越来越不爱说话。",
	]
	for i in lines.size():
		canvas.draw_string(hand_font, Vector2(268, 198 + i * 66), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#34241b"))
	canvas.draw_string(font, Vector2(268, 418), "纸角沾着一点红棉线絮，字迹温柔工整。", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#6c5a47"))
	label_pill(canvas, font, Vector2(480, 540), "针线篮便签 · E / Esc / 空格 收起", GOLD, 14, 0.90)


static func draw_watch_closeup_overlay(canvas: CanvasItem, font: Font, time_text: String, hour_angle: float, minute_angle: float, second_angle: float) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 423), Color(INK, 0.72))
	var c := Vector2(480.0, 203.0)
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	ArtKit.draw_soft_glow(canvas, c, 122.0 + pulse * 8.0, Color("#e8b861"), 0.24 + pulse * 0.08, 6)

	# 1) 上下复古深棕小牛皮表带（带柔和收窄、手工米白明线、表带套环与冲孔针眼）
	var top_strap := PackedVector2Array([
		Vector2(456.0, 26.0), Vector2(504.0, 26.0), Vector2(508.0, 132.0), Vector2(452.0, 132.0),
	])
	var bot_strap := PackedVector2Array([
		Vector2(452.0, 274.0), Vector2(508.0, 274.0), Vector2(503.0, 386.0), Vector2(480.0, 398.0), Vector2(457.0, 386.0),
	])
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(461.0, 31.0), Vector2(509.0, 31.0), Vector2(513.0, 390.0), Vector2(484.0, 402.0), Vector2(461.0, 390.0),
	]), Color(0.02, 0.02, 0.03, 0.42))
	canvas.draw_colored_polygon(top_strap, Color("#4d3020"))
	canvas.draw_colored_polygon(bot_strap, Color("#492d1e"))
	# 皮革中部柔和饱满反光带与深色油边
	canvas.draw_rect(Rect2(466.0, 28.0, 28.0, 102.0), Color("#69442e", 0.34))
	canvas.draw_rect(Rect2(466.0, 276.0, 28.0, 108.0), Color("#69442e", 0.30))
	_draw_closed_outline(canvas, top_strap, Color("#24140c"), 1.6)
	_draw_closed_outline(canvas, bot_strap, Color("#24140c"), 1.6)

	# 顶部黄铜针扣横梁提示 + 皮革表带套环（Keeper Loop）
	canvas.draw_rect(Rect2(454.0, 20.0, 52.0, 9.0), Color("#b58d4e"))
	canvas.draw_line(Vector2(456.0, 22.0), Vector2(504.0, 22.0), Color("#f0d797", 0.8), 1.4)
	canvas.draw_rect(Rect2(454.0, 20.0, 52.0, 9.0), Color("#3b2712"), false, 1.2)
	var keeper := Rect2(449.0, 72.0, 62.0, 15.0)
	canvas.draw_rect(Rect2(keeper.position + Vector2(0.0, 4.0), keeper.size), Color(0.04, 0.02, 0.01, 0.36))
	ArtKit.draw_v_gradient(canvas, keeper, Color("#613d29"), Color("#3e2417"), 4)
	canvas.draw_line(Vector2(keeper.position.x + 2.0, keeper.position.y + 2.0), Vector2(keeper.end.x - 2.0, keeper.position.y + 2.0), Color("#8c5e42", 0.55), 1.2)
	canvas.draw_rect(keeper, Color("#21120a"), false, 1.4)

	# 米白手工鞍缝明线（Saddle Stitching）
	var stitch_col := Color("#e4d2ad", 0.78)
	for sy_t in range(34, 118, 9):
		if sy_t >= 68 and sy_t <= 88:
			continue
		var frac_t: float = float(sy_t - 26) / 106.0
		var xl: float = lerpf(461.0, 458.0, frac_t)
		var xr: float = lerpf(499.0, 502.0, frac_t)
		canvas.draw_line(Vector2(xl, float(sy_t)), Vector2(xl, float(sy_t) + 4.5), stitch_col, 1.25)
		canvas.draw_line(Vector2(xr, float(sy_t)), Vector2(xr, float(sy_t) + 4.5), stitch_col, 1.25)
	for sy_b in range(286, 382, 9):
		var frac_b: float = float(sy_b - 274) / 112.0
		var xl_b: float = lerpf(458.0, 463.0, frac_b)
		var xr_b: float = lerpf(502.0, 497.0, frac_b)
		canvas.draw_line(Vector2(xl_b, float(sy_b)), Vector2(xl_b, float(sy_b) + 4.5), stitch_col, 1.25)
		canvas.draw_line(Vector2(xr_b, float(sy_b)), Vector2(xr_b, float(sy_b) + 4.5), stitch_col, 1.25)

	# 下表带冲孔调节针眼（含常扣孔的岁月微磨损光圈）
	for hi in 4:
		var hy: float = 300.0 + float(hi) * 20.0
		if hi == 1:
			canvas.draw_arc(Vector2(480.0, hy), 5.0, 0.0, TAU, 12, Color("#7d563c", 0.45), 1.2)
		canvas.draw_circle(Vector2(480.0, hy), 2.8, Color("#1a0f09"))
		canvas.draw_arc(Vector2(480.0, hy), 3.0, 0.2, PI * 0.9, 8, Color("#7d563c", 0.52), 1.0)

	# 2) 四只雕塑感拉丝黄铜表耳（Lugs）
	var lug_signs: Array = [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]
	for ls in lug_signs:
		var s_v: Vector2 = ls as Vector2
		var lug := PackedVector2Array([
			c + Vector2(s_v.x * 26.0, s_v.y * 74.0),
			c + Vector2(s_v.x * 42.0, s_v.y * 65.0),
			c + Vector2(s_v.x * 36.0, s_v.y * 92.0),
			c + Vector2(s_v.x * 26.0, s_v.y * 94.0),
		])
		canvas.draw_colored_polygon(lug, Color("#b0894c"))
		canvas.draw_line(c + Vector2(s_v.x * 28.0, s_v.y * 75.0), c + Vector2(s_v.x * 34.0, s_v.y * 91.0), Color("#f2d896", 0.78), 2.0, true)
		_draw_closed_outline(canvas, lug, Color("#3b2814"), 1.2)

	# 3) 3 点钟方向旋钮沟槽黄铜表冠（Fluted Winding Crown）
	canvas.draw_rect(Rect2(c.x + 81.0, c.y - 6.0, 5.0, 12.0), Color("#7d5d33"))
	var crown_r := Rect2(c.x + 85.0, c.y - 12.0, 11.0, 24.0)
	ArtKit.draw_v_gradient(canvas, crown_r, Color("#ebd08e"), Color("#8c6533"), 6)
	for fi in 5:
		var fy: float = crown_r.position.y + 3.0 + float(fi) * 4.5
		canvas.draw_line(Vector2(crown_r.position.x + 1.0, fy), Vector2(crown_r.end.x - 1.0, fy), Color("#4a3316", 0.72), 1.2)
	canvas.draw_rect(crown_r, Color("#33220e"), false, 1.3)

	# 4) 多层拉丝黄铜表壳与阶梯表圈
	var radius: float = 82.0
	canvas.draw_circle(c + Vector2(4.0, 6.0), radius + 4.0, Color(0.02, 0.02, 0.03, 0.45))
	canvas.draw_circle(c, radius + 3.5, Color("#5e4327"), true, -1, true)
	canvas.draw_circle(c, radius + 1.0, Color("#b58d4d"), true, -1, true)
	canvas.draw_arc(c, radius - 1.5, PI * 0.92, PI * 1.65, 28, Color("#f7e0a3", 0.78), 3.6, true)
	canvas.draw_arc(c, radius - 1.5, -0.1, PI * 0.65, 28, Color("#6b4c26", 0.70), 3.6, true)
	canvas.draw_circle(c, radius - 5.5, Color("#d6b26f"), false, 2.2, true)
	canvas.draw_circle(c, radius - 8.5, Color("#543d25"), true, -1, true)

	# 5) 温润象牙珐琅表盘 + 边缘岁月微氧化晕 + 60 分钟刻度圈 + 立体时标
	var dial_r: float = radius - 10.0
	canvas.draw_circle(c, dial_r, Color("#f5ebd4"), true, -1, true)
	# 边缘微泛岁月黄晕
	canvas.draw_arc(c, dial_r - 3.5, 0.0, TAU, 48, Color("#cfb68a", 0.34), 6.5, true)
	canvas.draw_arc(c, dial_r - 5.5, 0.0, TAU, 48, Color("#4a3b2c", 0.42), 0.9, true)
	canvas.draw_arc(c, dial_r * 0.66, 0.0, TAU, 40, Color("#a38c68", 0.24), 0.9, true)

	# 60 格精细分钟刻度
	for mi in 60:
		var ang_m: float = TAU * float(mi) / 60.0 - PI * 0.5
		var dir_m: Vector2 = Vector2.from_angle(ang_m)
		var is_hr: bool = (mi % 5 == 0)
		var r_in: float = dial_r - (12.5 if is_hr else 8.8)
		var r_out: float = dial_r - 5.5
		canvas.draw_line(c + dir_m * r_in, c + dir_m * r_out, Color("#24201c") if is_hr else Color("#5c4e3e", 0.68), 1.6 if is_hr else 0.9, true)

	# 12 枚立体鎏金嵌墨时标（12 点双条、3/6/9 粗条）
	for hi in 12:
		var ang_h: float = TAU * float(hi) / 12.0 - PI * 0.5
		var dir_h: Vector2 = Vector2.from_angle(ang_h)
		var perp_h := Vector2(-dir_h.y, dir_h.x)
		var r_out_h: float = dial_r - 10.5
		var r_in_h: float = dial_r - (21.0 if hi % 3 == 0 else 17.5)
		if hi == 0:
			for off_s in [-2.6, 2.6]:
				var p0: Vector2 = c + dir_h * r_in_h + perp_h * float(off_s)
				var p1: Vector2 = c + dir_h * r_out_h + perp_h * float(off_s)
				canvas.draw_line(p0, p1, Color("#24211e"), 2.8, true)
				canvas.draw_line(p0, p1, Color("#d4ad63"), 1.2, true)
		else:
			var w_h: float = 3.2 if hi % 3 == 0 else 2.0
			canvas.draw_line(c + dir_h * r_in_h, c + dir_h * r_out_h, Color("#24211e"), w_h, true)
			canvas.draw_line(c + dir_h * (r_in_h + 1.0), c + dir_h * (r_out_h - 1.0), Color("#cfa75e"), w_h * 0.45, true)

	# 6) 烤蓝钢柳叶/黑桃时针与分针 + 纤细朱红尾锤秒针（含表盘柔影）
	_draw_watch_leaf_hand(canvas, c, hour_angle, dial_r * 0.53, 5.4, Color("#1b3552"), Color("#6b97c2"))
	_draw_watch_leaf_hand(canvas, c, minute_angle, dial_r * 0.76, 3.8, Color("#1b3552"), Color("#6b97c2"))
	# 纤细朱红秒针（带反向配重尾针）
	var sec_dir: Vector2 = Vector2.from_angle(second_angle)
	canvas.draw_line(c - sec_dir * (dial_r * 0.22) + Vector2(1.5, 2.0), c + sec_dir * (dial_r * 0.80) + Vector2(1.5, 2.0), Color(0.10, 0.08, 0.06, 0.22), 1.6, true)
	canvas.draw_line(c - sec_dir * (dial_r * 0.22), c + sec_dir * (dial_r * 0.80), Color("#c2372b"), 1.6, true)
	canvas.draw_circle(c - sec_dir * (dial_r * 0.19), 2.4, Color("#c2372b"))
	# 中心黄铜与烤蓝中轴盖帽
	canvas.draw_circle(c, 5.2, Color("#cfa75e"))
	canvas.draw_circle(c, 5.2, Color("#3a2813"), false, 1.0)
	canvas.draw_circle(c, 2.3, Color("#1b3552"))
	canvas.draw_circle(c + Vector2(-0.8, -0.8), 0.9, Color("#f7f2e4", 0.92))

	# 7) 拱形表蒙蓝宝石玻璃高光弧（左上角清透月牙反光 + 右下微光）
	canvas.draw_arc(c, dial_r * 0.78, PI * 0.98, PI * 1.56, 24, Color(1.0, 0.99, 0.96, 0.28), 8.5, true)
	canvas.draw_arc(c, dial_r * 0.85, PI * 1.04, PI * 1.48, 18, Color(1.0, 1.0, 1.0, 0.42), 2.2, true)
	canvas.draw_arc(c, dial_r * 0.84, 0.24, 0.68, 10, Color(1.0, 0.98, 0.92, 0.20), 2.0, true)

	label_pill(canvas, font, Vector2(480, 326), "旧表 · " + time_text, GOLD, 20, 0.92)


static func _draw_watch_leaf_hand(canvas: CanvasItem, center: Vector2, angle: float, length: float, half_w: float, col: Color, hi_col: Color) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var perp := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([
		center - dir * (length * 0.16),
		center + dir * (length * 0.28) + perp * half_w,
		center + dir * length,
		center + dir * (length * 0.28) - perp * half_w,
	])
	var sh_pts := PackedVector2Array()
	for pt in pts:
		sh_pts.append(pt + Vector2(1.8, 2.4))
	canvas.draw_colored_polygon(sh_pts, Color(0.08, 0.06, 0.05, 0.22))
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_line(center + dir * (length * 0.08), center + dir * (length * 0.86), hi_col, 1.15, true)
	_draw_closed_outline(canvas, pts, Color("#0e1c2b"), 0.85)


static func draw_phone_closeup_inset(canvas: CanvasItem, font: Font, anim_t: float) -> void:
	# 严格位于上方中区 y=66..226，绝不遮挡顶栏(0..44)与对话栏(424..530)
	var card := Rect2(332, 66, 296, 160)
	canvas.draw_rect(Rect2(card.position + Vector2(4, 5), card.size), Color(0.02, 0.03, 0.04, 0.56))
	canvas.draw_rect(card, Color(0.08, 0.10, 0.12, 0.985))
	canvas.draw_rect(card, Color(GOLD_DIM, 0.62), false, 1.5)

	# 手机黑框与熄屏玻璃
	var bezel := Rect2(448, 78, 64, 108)
	canvas.draw_rect(bezel, Color("#242a2f"))
	canvas.draw_rect(bezel, Color("#576168"), false, 1.4)
	var screen := Rect2(453, 86, 54, 90)
	canvas.draw_rect(screen, Color("#0a0d10"))
	# 听筒与斜向玻璃微反光
	canvas.draw_line(Vector2(472, 82), Vector2(488, 82), Color("#3c444a"), 1.6)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(455, 118), Vector2(476, 88), Vector2(486, 88), Vector2(455, 132),
	]), Color(0.75, 0.84, 0.88, 0.07))

	# 电源键双击动画周期 (2.2s 内在 0.25s 与 0.68s 按两次)
	var cyc := fposmod(anim_t, 2.2)
	var press1 := clampf(1.0 - absf(cyc - 0.25) / 0.14, 0.0, 1.0)
	var press2 := clampf(1.0 - absf(cyc - 0.68) / 0.14, 0.0, 1.0)
	var pressing := maxf(press1, press2)
	var btn_x := 512.0 - pressing * 1.6
	canvas.draw_rect(Rect2(btn_x, 106, 4.0, 16.0), Color("#7d878d").lerp(GOLD, pressing))
	# 电源键按压波纹与两次点击指示点
	if pressing > 0.05:
		var r := 6.0 + (1.0 - pressing) * 14.0
		canvas.draw_arc(Vector2(514.0, 114.0), r, -PI * 0.55, PI * 0.55, 12, Color(GOLD, pressing * 0.85), 1.6)
	canvas.draw_circle(Vector2(534, 108), 3.6, GOLD if cyc >= 0.18 and cyc < 1.35 else Color(GOLD_DIM, 0.30))
	canvas.draw_circle(Vector2(546, 108), 3.6, GOLD if cyc >= 0.62 and cyc < 1.35 else Color(GOLD_DIM, 0.30))
	canvas.draw_string(font, Vector2(524, 127), "按×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(GOLD, 0.88))

	# 屏幕中央闪烁的空红框电池图标
	var blink := 0.25 + 0.75 * clampf(sin(anim_t * 6.5) * 0.5 + 0.5, 0.0, 1.0)
	var batt_alpha := (0.45 + 0.55 * blink) if cyc > 0.18 else 0.25
	var batt := Rect2(468, 124, 24, 13)
	var red_col := Color(0.88, 0.28, 0.24, batt_alpha)
	canvas.draw_rect(batt, red_col, false, 1.6)
	canvas.draw_rect(Rect2(batt.end.x, batt.position.y + 3.5, 3.0, 6.0), red_col)
	canvas.draw_rect(Rect2(batt.position.x + 2.5, batt.position.y + 2.5, 3.0, 8.0), Color(0.92, 0.30, 0.26, batt_alpha * 0.85))
	canvas.draw_line(Vector2(batt.position.x + 7.0, batt.end.y + 5.0), Vector2(batt.end.x - 5.0, batt.position.y - 4.0), Color(0.90, 0.34, 0.28, batt_alpha * 0.7), 1.3)

	# 底部说明条（保持在 y=214 内，不超过 y=226）
	label_pill(canvas, font, Vector2(480, 206), "按两次电源键 · 电量耗尽", Color("#f2c89b"), 12, 0.86, Color(0.85, 0.36, 0.30, 0.52))


static func draw_soda_closeup_inset(canvas: CanvasItem, font: Font, anim_t: float) -> void:
	# 严格位于上方中区 y=66..228，零重叠 HUD / 老陈 / 对话框
	var card := Rect2(328, 66, 304, 162)
	canvas.draw_rect(Rect2(card.position + Vector2(4, 5), card.size), Color(0.02, 0.04, 0.05, 0.56))
	canvas.draw_rect(card, Color(0.08, 0.12, 0.14, 0.985))
	canvas.draw_rect(card, Color(0.62, 0.84, 0.82, 0.58), false, 1.5)
	# 冷雾底晕
	canvas.draw_circle(Vector2(480, 132), 54.0, Color(0.64, 0.90, 0.88, 0.11))

	# 漂浮冷雾丝
	for mi in 5:
		var mt := fposmod(anim_t * 0.42 + float(mi) * 0.21, 1.0)
		var mx := 450.0 + float(mi) * 15.0 + sin(anim_t * 2.1 + float(mi) * 1.4) * 6.0
		var my := 172.0 - mt * 66.0
		canvas.draw_circle(Vector2(mx, my), 5.0 + mt * 7.5, Color(0.86, 0.97, 0.97, (1.0 - mt) * 0.18))

	# 冰镇绿玻璃汽水瓶轮廓
	var bx := 480.0
	# 瓶颈与金属锯齿瓶盖
	canvas.draw_rect(Rect2(bx - 7.0, 82.0, 14.0, 22.0), Color("#3f7e60"))
	canvas.draw_rect(Rect2(bx - 8.5, 76.0, 17.0, 6.5), Color("#dfc68d"))
	canvas.draw_rect(Rect2(bx - 8.5, 76.0, 17.0, 6.5), INK, false, 1.1)
	# 瓶肩与瓶身
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(bx - 7.0, 102.0), Vector2(bx + 7.0, 102.0),
		Vector2(bx + 19.0, 118.0), Vector2(bx + 19.0, 184.0),
		Vector2(bx - 19.0, 184.0), Vector2(bx - 19.0, 118.0),
	]), Color("#468d68"))
	# 瓶内汽水液面与细密上升气泡
	canvas.draw_rect(Rect2(bx - 15.0, 122.0, 30.0, 58.0), Color("#59ad7d"))
	for bi in 4:
		var bt := fposmod(anim_t * 0.85 + float(bi) * 0.27, 1.0)
		var bub_x := bx - 8.0 + float(bi) * 5.2 + sin(anim_t * 4.0 + float(bi)) * 1.5
		var bub_y := 176.0 - bt * 50.0
		canvas.draw_circle(Vector2(bub_x, bub_y), 1.6, Color(0.92, 1.0, 0.96, (1.0 - bt) * 0.65))
	# 复古纸质瓶标
	var lbl := Rect2(bx - 17.5, 134.0, 35.0, 26.0)
	canvas.draw_rect(lbl, Color("#efe2c3"))
	canvas.draw_rect(Rect2(lbl.position.x, lbl.position.y + 4.0, lbl.size.x, 4.0), Color("#b84f40"))
	canvas.draw_rect(lbl, INK, false, 1.0)
	canvas.draw_string(font, lbl.position + Vector2(7.0, 21.0), "汽水", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
	# 瓶身轮廓与冷白高光条
	canvas.draw_rect(Rect2(bx - 19.0, 118.0, 38.0, 66.0), INK, false, 1.3)
	canvas.draw_line(Vector2(bx - 12.0, 118.0), Vector2(bx - 12.0, 178.0), Color(0.90, 1.0, 0.96, 0.34), 3.0)

	# 瓶身缓缓滑落的晶莹冷凝水珠
	var drop_xs := [-13.0, -5.0, 6.0, 13.0, -9.0, 10.0]
	for di in drop_xs.size():
		var dt := fposmod(anim_t * (0.28 + float(di % 3) * 0.08) + float(di) * 0.19, 1.0)
		var dx: float = bx + float(drop_xs[di])
		var dy := 114.0 + dt * 66.0
		var dr := 2.4 if di % 2 == 0 else 1.8
		canvas.draw_circle(Vector2(dx, dy), dr, Color(0.84, 0.98, 0.98, 0.76))
		canvas.draw_circle(Vector2(dx - 0.6, dy - 0.7), dr * 0.42, Color(1.0, 1.0, 1.0, 0.92))

	label_pill(canvas, font, Vector2(480, 208), "冰镇汽水 · 瓶身凝着细密水珠", Color("#cfece8"), 12, 0.88, Color(0.58, 0.84, 0.82, 0.56))


static func draw_sitting_watch_vignette(canvas: CanvasItem, font: Font, elapsed: float, dusk_progress: float, hallway_glow: float) -> void:
	# 傍晚坐椅持表时的暖铜光晕脉冲特写（y=66..246）
	var pulse := 0.5 + 0.5 * sin(elapsed * TAU)
	var center := Vector2(480, 148)
	canvas.draw_circle(center, 74.0 + pulse * 8.0, Color(0.95, 0.74, 0.38, 0.10 + pulse * 0.08))
	canvas.draw_circle(center, 54.0, Color(0.10, 0.12, 0.14, 0.72))
	var sec_ang := float(int(elapsed * 1.6) % 60) * TAU / 60.0 - PI * 0.5
	draw_watch(canvas, center, 44.0, 5.58 * TAU / 12.0 - PI * 0.5, 34.0 * TAU / 60.0 - PI * 0.5, sec_ang)
	canvas.draw_arc(center, 49.0 + pulse * 4.0, 0.0, TAU, 28, Color(GOLD, 0.25 + pulse * 0.28), 1.4)
	var sub := "门锁轻响，楼下亮起了回家的灯" if hallway_glow > 0.2 else "旧表在掌心一格一格地走"
	label_pill(canvas, font, Vector2(480, 224), sub, GOLD, 12, 0.88)
	if dusk_progress > 0.2:
		canvas.draw_rect(Rect2(0, 0, 960, 44), Color(0.06, 0.07, 0.12, 0.22 * dusk_progress))


static func draw_clock_reverse_inset(canvas: CanvasItem, font: Font, elapsed: float, hold_left: float) -> void:
	var open_t: float = clampf((1.15 - hold_left) * 5.0, 0.2, 1.0)
	var content: Rect2 = UiChrome.draw_pip_frame(
		canvas,
		font,
		Rect2(586.0, 62.0, 326.0, 152.0),
		"老宅墙钟 · 秒针倒退了一格",
		GOLD,
		open_t,
		elapsed
	)
	var k: float = UiChrome.ease_out_cubic(open_t)
	var alpha: float = clampf(0.25 + 0.75 * k, 0.0, 1.0)
	var fx_t: float = clampf(hold_left / 1.15, 0.0, 1.0)
	var anim_t: float = 1.0 - fx_t

	# 深色木墙底衬
	canvas.draw_rect(content, Color(0.14, 0.11, 0.09, 0.96 * alpha))
	canvas.draw_line(
		Vector2(content.position.x + 8.0, content.position.y + 82.0),
		Vector2(content.end.x - 8.0, content.position.y + 82.0),
		Color(GOLD_DIM, 0.22 * alpha),
		1.0
	)

	var clk_c: Vector2 = Vector2(content.position.x + 84.0, content.position.y + 42.0)
	var clk_r: float = 34.0

	# 木钟外匣与下方摆锤窗
	var case_r := Rect2(clk_c.x - 41.0, content.position.y + 3.0, 82.0, 74.0)
	canvas.draw_rect(case_r, Color("#4a3224", alpha))
	canvas.draw_rect(case_r, Color("#6e4d37", 0.85 * alpha), false, 1.4)
	var pend_win := Rect2(clk_c.x - 22.0, content.position.y + 73.0, 44.0, 40.0)
	canvas.draw_rect(pend_win, Color("#19120e", alpha))
	canvas.draw_rect(pend_win, Color("#60412f", 0.85 * alpha), false, 1.3)

	# 摇摆的黄铜钟摆锤头
	var swing_ang: float = sin(elapsed * PI) * 0.34
	var pivot: Vector2 = clk_c + Vector2(0.0, 29.0)
	var bob: Vector2 = pivot + Vector2(sin(swing_ang) * 34.0, cos(swing_ang) * 34.0)
	canvas.draw_line(pivot, bob, Color(GOLD_DIM, alpha), 1.6, true)
	canvas.draw_circle(bob, 6.8, Color("#c89f5c", alpha))
	canvas.draw_circle(bob + Vector2(-1.8, -1.8), 2.1, Color("#f7dca8", 0.72 * alpha))
	canvas.draw_circle(bob, 6.8, Color(INK, 0.85 * alpha), false, 1.0)

	# 金色时间涟漪脉冲
	canvas.draw_circle(clk_c, clk_r + 14.0, Color(GOLD, (0.14 * fx_t + 0.05) * alpha))
	var ripple1_r: float = clk_r + 4.0 + UiChrome.ease_out_cubic(anim_t) * 18.0
	var ripple2_r: float = clk_r + 2.0 + UiChrome.ease_out_cubic(clampf(anim_t * 1.45, 0.0, 1.0)) * 12.0
	canvas.draw_arc(clk_c, ripple1_r, 0.0, TAU, 36, Color(GOLD, (1.0 - anim_t * 0.65) * 0.68 * alpha), 1.8)
	canvas.draw_arc(clk_c, ripple2_r, 0.0, TAU, 32, Color("#f7dca8", (1.0 - anim_t * 0.55) * 0.44 * alpha), 1.2)

	# 放大后的老钟表盘
	canvas.draw_circle(clk_c, clk_r, Color("#60412f", alpha))
	canvas.draw_circle(clk_c, clk_r * 0.90, Color(GOLD_DIM, 0.82 * alpha), false, 1.4)
	canvas.draw_circle(clk_c, clk_r * 0.84, Color(PAPER, alpha))
	canvas.draw_circle(clk_c, clk_r * 0.84, Color(INK, alpha), false, 1.5)
	for i in 12:
		var m: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0 - PI * 0.5)
		var inner_f: float = 0.62 if i % 3 == 0 else 0.70
		canvas.draw_line(clk_c + m * (clk_r * inner_f), clk_c + m * (clk_r * 0.79), Color(INK, alpha), 1.6 if i % 3 == 0 else 1.0, true)

	# 4:10 时分针 + 倒跳一格的红色秒针与残影
	canvas.draw_line(clk_c, clk_c + Vector2.from_angle(4.15 * TAU / 12.0 - PI * 0.5) * (clk_r * 0.45), Color(INK, alpha), 2.6, true)
	canvas.draw_line(clk_c, clk_c + Vector2.from_angle(10.0 * TAU / 60.0 - PI * 0.5) * (clk_r * 0.66), Color(INK, alpha), 1.9, true)

	var snap_t: float = clampf(anim_t / 0.28, 0.0, 1.0)
	var prev_sec_ang: float = 10.0 * TAU / 60.0 - PI * 0.5
	var target_sec_ang: float = 9.0 * TAU / 60.0 - PI * 0.5
	var cur_sec_ang: float = lerpf(prev_sec_ang, target_sec_ang, UiChrome.ease_out_cubic(snap_t)) - 0.035 * sin(snap_t * PI)
	canvas.draw_arc(clk_c, clk_r * 0.66, cur_sec_ang, prev_sec_ang, 12, Color(GOLD, (0.76 * fx_t + 0.18) * alpha), 2.5)
	canvas.draw_line(clk_c, clk_c + Vector2.from_angle(prev_sec_ang) * (clk_r * 0.72), Color(0.86, 0.36, 0.30, (0.46 * fx_t + 0.10) * alpha), 1.4, true)
	canvas.draw_line(clk_c, clk_c + Vector2.from_angle(cur_sec_ang) * (clk_r * 0.76), Color(RED, alpha), 2.0, true)
	canvas.draw_circle(clk_c, 2.8, Color(INK, alpha))

	# 右侧逆跳提示文字与弧形回退箭头
	var info_x: float = content.position.x + 150.0
	var info_y: float = content.position.y + 30.0
	var icon_c: Vector2 = Vector2(info_x + 12.0, info_y - 4.0)
	canvas.draw_arc(icon_c, 8.0, -PI * 0.85, PI * 0.35, 14, Color(GOLD, alpha), 1.6)
	canvas.draw_colored_polygon(PackedVector2Array([
		icon_c + Vector2(-9.0, -4.0),
		icon_c + Vector2(-4.0, -8.5),
		icon_c + Vector2(-3.5, -1.5),
	]), Color(GOLD, alpha))
	if font != null:
		canvas.draw_string(font, Vector2(info_x + 28.0, info_y + 1.0), "− 1 格", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD, alpha))
		canvas.draw_string(font, Vector2(info_x, info_y + 29.0), "秒针往回跳了一拍", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(PAPER, alpha))
		canvas.draw_string(font, Vector2(info_x, info_y + 51.0), "墙角钟摆却还在晃", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(GOLD_DIM, 0.92 * alpha))

