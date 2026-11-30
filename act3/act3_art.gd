extends RefCounted

## 第三幕（街尾修理店 · 吴长庚与唐棠 · 梦境）及 尾声（老宅晨离与罐头厂）全程序化 2D 美术绘制。
## 零外部位图依赖，纯几何光影与动态微演出，带自避让中文标注（y=56..524 严格防重叠）。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const Act1Art = preload("res://act1/act1_art.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM
const SKIN := Color("#d7b594")
const LABEL_TOP := 56.0
const LABEL_BOT := 524.0

static var debug_capture_labels: bool = false
static var debug_captured_labels: Array[Dictionary] = []


static func _place_pill(
	canvas: CanvasItem,
	font: Font,
	placed: Array[Rect2],
	scene_w: float,
	anchor: Vector2,
	text: String,
	color: Color = PAPER,
	px: int = 11
) -> void:
	if font == null or text.is_empty():
		return
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var pw: float = sz.x + 14.0
	var ph: float = float(px) + 8.0
	var bx: float = clampf(anchor.x - pw * 0.5, 10.0, scene_w - 10.0 - pw)
	var by: float = clampf(anchor.y - ph * 0.5, LABEL_TOP, LABEL_BOT - ph)
	var rect := Rect2(bx, by, pw, ph)
	var step: float = ph + 4.0
	for _try_i in 10:
		var hit: bool = false
		for prev in placed:
			if prev.intersects(rect):
				hit = true
				break
		if not hit:
			break
		if rect.position.y - step >= LABEL_TOP:
			rect.position.y -= step
		elif rect.position.y + step + ph <= LABEL_BOT:
			rect.position.y += step
		else:
			break
	placed.append(rect)
	if debug_capture_labels:
		debug_captured_labels.append({"text": text, "rect": rect})
	canvas.draw_rect(rect, Color(0.08, 0.11, 0.13, 0.88))
	canvas.draw_rect(rect, Color(color, 0.52), false, 1.1)
	canvas.draw_string(font, Vector2(rect.position.x + 7.0, rect.position.y + ph - 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


# ==============================================================================
# AREA 0: 清晨老宅（C01 报时醒来 + 东屋柜翻出录音机）
# ==============================================================================
static func draw_area_0_home_morning(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []
	var recorder_taken: bool = bool(state.get("recorder_taken", false))

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#1f2428"))
	# 灰蒙蒙清晨墙面、护墙腰线与木地板
	canvas.draw_rect(Rect2(96.0, 56.0, 768.0, 160.0), Color("#7d7a72"))
	canvas.draw_rect(Rect2(96.0, 216.0, 768.0, 30.0), Color("#6c675e"))
	canvas.draw_line(Vector2(96.0, 216.0), Vector2(864.0, 216.0), Color("#544e46"), 1.5)
	canvas.draw_rect(Rect2(96.0, 246.0, 768.0, 10.0), Color("#46392f"))
	canvas.draw_rect(Rect2(96.0, 256.0, 768.0, 240.0), Color("#635243"))

	# 木地板横缝与错落竖向拼缝
	var row_idx: int = 0
	for py in range(284, 494, 30):
		var fy: float = float(py)
		canvas.draw_line(Vector2(96.0, fy), Vector2(864.0, fy), Color(0.16, 0.13, 0.10, 0.36), 1.3)
		var prev_y: float = fy - 30.0 if row_idx > 0 else 256.0
		for jx in range(154 + (row_idx % 3) * 46, 846, 132):
			canvas.draw_line(Vector2(float(jx), prev_y), Vector2(float(jx), fy), Color(0.18, 0.14, 0.11, 0.24), 1.1)
		row_idx += 1

	# 左侧出门木门框饰边
	canvas.draw_rect(Rect2(96.0, 182.0, 16.0, 304.0), Color("#45352a"))
	canvas.draw_line(Vector2(112.0, 182.0), Vector2(112.0, 486.0), Color("#2c211a"), 1.6)
	canvas.draw_rect(Rect2(96.0, 176.0, 24.0, 8.0), Color("#544134"))

	# 天花板干河似的老裂纹
	canvas.draw_polyline(PackedVector2Array([
		Vector2(280.0, 62.0), Vector2(316.0, 84.0), Vector2(358.0, 92.0), Vector2(394.0, 124.0),
	]), Color("#4a4843", 0.58), 1.4)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(358.0, 92.0), Vector2(378.0, 82.0), Vector2(402.0, 86.0),
	]), Color("#4a4843", 0.38), 1.0)

	# 西窗：鱼肚白晨色、窗棂与微拂半掩窗帘
	var lwin := Rect2(130.0, 84.0, 96.0, 84.0)
	canvas.draw_rect(lwin, Color("#8ea5b0"))
	canvas.draw_rect(Rect2(130.0, 128.0, 96.0, 40.0), Color("#aec2cb"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(132.0, 152.0), Vector2(158.0, 138.0), Vector2(182.0, 152.0),
	]), Color("#6e808a", 0.55))
	canvas.draw_rect(lwin, Color("#4a3c32"), false, 3.0)
	canvas.draw_line(Vector2(178.0, 84.0), Vector2(178.0, 168.0), Color("#4a3c32"), 2.4)
	canvas.draw_line(Vector2(130.0, 126.0), Vector2(226.0, 126.0), Color("#4a3c32"), 2.1)
	canvas.draw_rect(Rect2(124.0, 168.0, 108.0, 6.0), Color("#45372d"))
	# 窗帘杆与微晃布帘
	canvas.draw_line(Vector2(122.0, 80.0), Vector2(234.0, 80.0), Color("#3c2f26"), 2.6)
	var sway: float = sin(elapsed * 1.45) * 3.6
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(194.0, 82.0),
		Vector2(228.0, 82.0),
		Vector2(232.0 + sway, 178.0),
		Vector2(202.0 + sway * 0.7, 174.0),
	]), Color("#d4cbb8", 0.92))
	canvas.draw_line(Vector2(206.0, 84.0), Vector2(210.0 + sway * 0.8, 174.0), Color("#a89e8a", 0.65), 1.1)
	canvas.draw_line(Vector2(217.0, 84.0), Vector2(222.0 + sway * 0.9, 176.0), Color("#a89e8a", 0.65), 1.1)

	# 旁侧小方桌：红铁皮暖水瓶 + 白瓷缸与微弱热气
	var tbl := Rect2(292.0, 214.0, 78.0, 48.0)
	canvas.draw_rect(Rect2(298.0, 224.0, 6.0, 42.0), Color("#4a382c"))
	canvas.draw_rect(Rect2(358.0, 224.0, 6.0, 42.0), Color("#4a382c"))
	canvas.draw_rect(Rect2(290.0, 212.0, 82.0, 10.0), Color("#6a503d"))
	canvas.draw_rect(Rect2(290.0, 212.0, 82.0, 10.0), INK, false, 1.2)
	canvas.draw_rect(Rect2(304.0, 212.0, 54.0, 4.0), Color("#dfd6c3", 0.75))
	# 老式红皮暖水瓶
	canvas.draw_rect(Rect2(308.0, 178.0, 18.0, 34.0), Color("#a83b32"))
	canvas.draw_line(Vector2(312.0, 180.0), Vector2(312.0, 210.0), Color("#cf645a", 0.65), 2.0)
	canvas.draw_rect(Rect2(310.0, 173.0, 14.0, 5.0), Color("#bfc7ca"))
	canvas.draw_rect(Rect2(313.0, 169.0, 8.0, 4.0), Color("#9e7c56"))
	canvas.draw_arc(Vector2(326.0, 194.0), 5.5, -PI * 0.45, PI * 0.45, 8, Color("#8c2f28"), 1.8)
	# 白瓷茶缸与余温水汽
	canvas.draw_rect(Rect2(340.0, 198.0, 14.0, 14.0), Color("#e8e4da"))
	canvas.draw_line(Vector2(340.0, 200.0), Vector2(354.0, 200.0), Color("#335c7d"), 1.4)
	canvas.draw_arc(Vector2(354.0, 205.0), 3.5, -PI * 0.5, PI * 0.5, 6, Color("#d4cfc4"), 1.4)
	for si in 2:
		var st_y: float = 194.0 - fposmod(elapsed * 9.0 + float(si) * 7.0, 14.0)
		var st_x: float = 346.0 + sin(elapsed * 2.4 + float(si) * 1.9) * 2.5
		var st_a: float = clampf((st_y - 180.0) / 14.0, 0.0, 1.0) * 0.28
		canvas.draw_circle(Vector2(st_x, st_y), 2.2, Color(0.95, 0.96, 0.98, st_a))

	# 墙上老式挂钟 (6:05) + 玻璃摆窗与黄铜钟摆
	var clk := Vector2(480.0, 134.0)
	canvas.draw_rect(Rect2(458.0, 102.0, 44.0, 118.0), Color("#453124"))
	canvas.draw_rect(Rect2(458.0, 102.0, 44.0, 118.0), INK, false, 1.5)
	canvas.draw_rect(Rect2(464.0, 162.0, 32.0, 50.0), Color("#241912"))
	var pend_ang: float = sin(elapsed * 3.1) * 0.24
	var pend_pivot := Vector2(480.0, 164.0)
	var pend_bob := pend_pivot + Vector2(sin(pend_ang), cos(pend_ang)) * 36.0
	canvas.draw_line(pend_pivot, pend_bob, Color("#bfa065"), 1.6)
	canvas.draw_circle(pend_bob, 6.2, GOLD)
	canvas.draw_circle(pend_bob + Vector2(-1.5, -1.5), 2.0, Color("#fff2cc", 0.75))
	canvas.draw_rect(Rect2(464.0, 162.0, 32.0, 50.0), Color(0.68, 0.82, 0.88, 0.16))
	canvas.draw_rect(Rect2(464.0, 162.0, 32.0, 50.0), Color("#6e503b"), false, 1.2)
	canvas.draw_circle(clk, 27.0, Color("#593d2d"))
	canvas.draw_circle(clk, 22.0, Color("#e8dfd0"))
	canvas.draw_circle(clk, 22.0, INK, false, 1.2)
	for ti in 12:
		var ta: float = -PI * 0.5 + float(ti) * (TAU / 12.0)
		var r0: float = 17.5 if ti % 3 == 0 else 19.0
		canvas.draw_line(clk + Vector2(cos(ta), sin(ta)) * r0, clk + Vector2(cos(ta), sin(ta)) * 21.0, INK, 1.3 if ti % 3 == 0 else 0.9)
	canvas.draw_line(clk, clk + Vector2(-1.5, 12.0), INK, 2.3)
	canvas.draw_line(clk, clk + Vector2(8.0, -14.0), INK, 1.6)
	canvas.draw_circle(clk, 2.2, Color("#8a6838"))
	var chime_a: float = 0.22 + 0.22 * sin(elapsed * 4.5)
	canvas.draw_arc(clk, 33.0, -0.5, 0.5, 10, Color(GOLD, chime_a), 1.4)
	canvas.draw_arc(clk, 33.0, PI - 0.5, PI + 0.5, 10, Color(GOLD, chime_a), 1.4)

	# 墙上手撕日历（10月）
	var cal := Rect2(554.0, 128.0, 40.0, 48.0)
	canvas.draw_rect(Rect2(cal.position.x + 2.0, cal.position.y + 3.0, cal.size.x, cal.size.y), Color(0.08, 0.08, 0.08, 0.28))
	canvas.draw_rect(cal, Color("#ebe3d2"))
	canvas.draw_rect(Rect2(cal.position.x, cal.position.y, cal.size.x, 12.0), Color("#a33c35"))
	canvas.draw_rect(cal, INK, false, 1.1)
	if font != null:
		canvas.draw_string(font, Vector2(cal.position.x + 8.0, cal.position.y + 10.0), "10月", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PAPER)
		canvas.draw_string(font, Vector2(cal.position.x + 10.0, cal.position.y + 34.0), "06", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#2c3338"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cal.end.x - 9.0, cal.end.y),
		Vector2(cal.end.x, cal.end.y - 9.0),
		Vector2(cal.end.x - 9.0, cal.end.y - 9.0),
	]), Color("#cfc3ac"))

	# 东屋柜子与泛黄老式录音机 (Rect2(666, 174, 108, 88))
	var cab := Rect2(666.0, 174.0, 108.0, 88.0)
	canvas.draw_rect(Rect2(662.0, 170.0, 116.0, 6.0), Color("#6e523f"))
	canvas.draw_rect(cab, Color("#5c4434"))
	for gy: float in PackedFloat32Array([182.0, 240.0, 252.0]):
		canvas.draw_line(Vector2(670.0, gy), Vector2(770.0, gy), Color("#463225", 0.55), 1.0)
	# 上层敞开格与下层双开门铜拉手
	canvas.draw_rect(Rect2(674.0, 182.0, 92.0, 48.0), Color("#38281e"))
	canvas.draw_rect(Rect2(674.0, 234.0, 44.0, 24.0), Color("#4f3a2c"))
	canvas.draw_rect(Rect2(722.0, 234.0, 44.0, 24.0), Color("#4f3a2c"))
	canvas.draw_circle(Vector2(712.0, 246.0), 2.4, GOLD)
	canvas.draw_circle(Vector2(728.0, 246.0), 2.4, GOLD)
	canvas.draw_rect(cab, INK, false, 1.5)
	if not recorder_taken:
		var rec := Rect2(698.0, 198.0, 44.0, 28.0)
		canvas.draw_line(Vector2(704.0, 194.0), Vector2(736.0, 194.0), Color("#8a8275"), 2.0)
		canvas.draw_rect(rec, Color("#cfc2a5"))
		canvas.draw_rect(Rect2(702.0, 204.0, 24.0, 12.0), Color("#2b3238"))
		canvas.draw_circle(Vector2(709.0, 210.0), 3.0, Color("#ded4be"))
		canvas.draw_circle(Vector2(719.0, 210.0), 3.0, Color("#ded4be"))
		for spk_y: float in PackedFloat32Array([205.0, 209.0, 213.0, 217.0]):
			canvas.draw_line(Vector2(730.0, spk_y), Vector2(738.0, spk_y), Color("#595246"), 1.0)
		canvas.draw_rect(rec, INK, false, 1.2)

	# 出门编织地垫 (Rect2(146, 452, 80, 34))
	var rug := Rect2(146.0, 452.0, 80.0, 34.0)
	canvas.draw_rect(rug, Color("#4a3b30"))
	canvas.draw_rect(rug.grow(-4.0), Color("#634c3c"))
	for wx in range(154, 222, 10):
		canvas.draw_line(Vector2(float(wx), 456.0), Vector2(float(wx), 482.0), Color("#85684e", 0.48), 1.2)
	for wy: float in PackedFloat32Array([462.0, 474.0]):
		canvas.draw_line(Vector2(150.0, wy), Vector2(222.0, wy), Color(GOLD_DIM, 0.42), 1.1)
	for fy in range(455, 485, 5):
		canvas.draw_line(Vector2(142.0, float(fy)), Vector2(146.0, float(fy)), Color("#b8ab96", 0.65), 1.1)
		canvas.draw_line(Vector2(226.0, float(fy)), Vector2(230.0, float(fy)), Color("#b8ab96", 0.65), 1.1)
	canvas.draw_rect(rug, GOLD_DIM, false, 1.3)

	# 斜射淡蓝晨光束与 8 颗漂浮微尘
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(130.0, 86.0),
		Vector2(204.0, 86.0),
		Vector2(442.0, 434.0),
		Vector2(228.0, 454.0),
	]), Color(0.72, 0.85, 0.94, 0.11))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(146.0, 104.0),
		Vector2(192.0, 104.0),
		Vector2(394.0, 422.0),
		Vector2(268.0, 434.0),
	]), Color(0.84, 0.93, 0.98, 0.07))
	for mi in 8:
		var mf: float = float(mi)
		var u: float = (mf + 0.5) / 8.0
		var mx: float = lerpf(164.0, 356.0, u) + sin(elapsed * (0.9 + mf * 0.14) + mf * 1.7) * 12.0
		var my: float = lerpf(118.0, 408.0, u) + cos(elapsed * (0.75 + mf * 0.11) + mf * 2.3) * 9.0
		var ma: float = 0.22 + 0.18 * sin(elapsed * 2.1 + mf * 1.3)
		canvas.draw_circle(Vector2(mx, my), 1.6 + float(mi % 2) * 0.6, Color(0.88, 0.95, 1.0, ma))

	canvas.draw_rect(Rect2(96.0, 56.0, 768.0, 440.0), INK, false, 2.0)

	_place_pill(canvas, font, placed, 960.0, Vector2(480.0, 86.0), "墙上老钟（天还没亮透）", PAPER, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(720.0, 150.0), "东屋柜子 · 旧录音机" if not recorder_taken else "东屋柜子（已取出录音机）", GOLD if not recorder_taken else Color("#b8c2c7"), 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(186.0, 428.0), "出门去街尾修理店", GOLD, 12)


# ==============================================================================
# AREA 1: 晨光老街 (C01: 废品站老周 -> 旧游乐园晨灯 -> 街尾吴叔修理店 1680x560)
# ==============================================================================
static func draw_area_1_morning_street(canvas: CanvasItem, font: Font, elapsed: float, _state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []

	# 渐白微凉晨空
	canvas.draw_rect(Rect2(0.0, 0.0, 1680.0, 116.0), Color("#697f8d"))
	canvas.draw_rect(Rect2(0.0, 116.0, 1680.0, 84.0), Color("#8ba0aa"))
	canvas.draw_rect(Rect2(0.0, 200.0, 1680.0, 70.0), Color("#aebec2"))

	# 远景老镇层叠瓦顶剪影 + 漂浮晨雾带
	for bi in 18:
		var bx: float = float(bi) * 96.0 - 12.0
		var bh: float = 34.0 + float((bi * 19) % 34)
		canvas.draw_rect(Rect2(bx, 270.0 - bh, 88.0, bh), Color("#7d8e96", 0.68))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 5.0, 270.0 - bh),
			Vector2(bx + 44.0, 250.0 - bh),
			Vector2(bx + 93.0, 270.0 - bh),
		]), Color("#6d7f87", 0.72))
	for mi in 13:
		var mx: float = 38.0 + float(mi) * 128.0
		var mh: float = 26.0 + float((mi * 23) % 28)
		canvas.draw_rect(Rect2(mx, 270.0 - mh, 94.0, mh), Color("#65747b", 0.78))
	for mist_i in 4:
		var mf: float = float(mist_i)
		var mist_x: float = fposmod(mf * 430.0 + elapsed * (8.0 + mf * 2.5), 1860.0) - 180.0
		var mist_y: float = 196.0 + mf * 18.0 + sin(elapsed * 0.7 + mf) * 3.0
		canvas.draw_rect(Rect2(mist_x, mist_y, 340.0, 14.0), Color(0.88, 0.93, 0.95, 0.18))

	# 木电线杆 (x=480, 1180) + 垂曲电线与清晨栖雀
	for px_f: float in PackedFloat32Array([480.0, 1180.0]):
		canvas.draw_rect(Rect2(px_f - 4.0, 76.0, 8.0, 196.0), Color("#4a3d33"))
		canvas.draw_line(Vector2(px_f - 22.0, 92.0), Vector2(px_f + 22.0, 92.0), Color("#3d3229"), 3.0)
		canvas.draw_circle(Vector2(px_f - 18.0, 89.0), 2.5, Color("#cfd8dc"))
		canvas.draw_circle(Vector2(px_f + 18.0, 89.0), 2.5, Color("#cfd8dc"))
	var wire_spans: Array = [[0.0, 480.0, 14.0], [480.0, 1180.0, 24.0], [1180.0, 1680.0, 16.0]]
	for sp_item in wire_spans:
		var sp: Array = sp_item as Array
		var x0: float = float(sp[0])
		var x1: float = float(sp[1])
		var sag: float = float(sp[2])
		for wy_off: float in PackedFloat32Array([0.0, 7.0]):
			var pts := PackedVector2Array()
			for seg in 13:
				var t: float = float(seg) / 12.0
				var wx: float = lerpf(x0, x1, t)
				var wy: float = 90.0 + wy_off + 4.0 * t * (1.0 - t) * sag
				pts.append(Vector2(wx, wy))
			canvas.draw_polyline(pts, Color("#2d3438", 0.72), 1.3)
	# 电线上的两只早起麻雀微点脑瓜
	for bi in 2:
		var bt: float = 0.16 + float(bi) * 0.045
		var bx: float = lerpf(480.0, 1180.0, bt)
		var by: float = 90.0 + 4.0 * bt * (1.0 - bt) * 24.0
		var bob: float = sin(elapsed * 4.2 + float(bi) * 2.1) * 1.4
		canvas.draw_circle(Vector2(bx, by - 3.5 + bob), 3.6, Color("#3a332d"))
		canvas.draw_circle(Vector2(bx + 2.8, by - 6.0 + bob * 1.3), 2.4, Color("#473e37"))
		canvas.draw_line(Vector2(bx - 3.0, by - 2.0 + bob), Vector2(bx - 7.0, by + 1.0 + bob), Color("#2e2823"), 1.4)

	# 潮湿青石板路面、竖缝与晨光积水洼
	canvas.draw_rect(Rect2(0.0, 270.0, 1680.0, 240.0), Color("#78776f"))
	canvas.draw_rect(Rect2(0.0, 270.0, 1680.0, 6.0), Color("#5e5f58"))
	canvas.draw_rect(Rect2(0.0, 510.0, 1680.0, 50.0), Color("#465245"))
	var s_row: int = 0
	for row in range(304, 508, 34):
		var ry: float = float(row)
		canvas.draw_line(Vector2(0.0, ry), Vector2(1680.0, ry), Color(0.20, 0.21, 0.20, 0.28), 1.3)
		var py0: float = ry - 34.0 if s_row > 0 else 276.0
		for sx in range(44 + (s_row % 2) * 52, 1660, 108):
			canvas.draw_line(Vector2(float(sx), py0), Vector2(float(sx), ry), Color(0.22, 0.23, 0.22, 0.20), 1.0)
		s_row += 1
	# 浅浅晨间水洼倒影
	canvas.draw_set_transform(Vector2(436.0, 388.0), 0.0, Vector2(1.0, 0.34))
	canvas.draw_circle(Vector2.ZERO, 34.0, Color(0.68, 0.78, 0.84, 0.32))
	canvas.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 20, Color(0.84, 0.92, 0.96, 0.25), 1.2)
	canvas.draw_set_transform(Vector2(1014.0, 326.0), 0.0, Vector2(1.0, 0.32))
	canvas.draw_circle(Vector2.ZERO, 38.0, Color(0.95, 0.84, 0.56, 0.24))
	canvas.draw_set_transform(Vector2(1292.0, 414.0), 0.0, Vector2(1.0, 0.32))
	canvas.draw_circle(Vector2.ZERO, 28.0, Color(0.68, 0.78, 0.84, 0.28))
	canvas.draw_set_transform(Vector2.ZERO)

	# 1) 左侧：老周废品站（铁皮棚 + 蓝塑料筐 + 捆扎纸壳垛 + 平板三轮车 + 捋纸壳动作）
	var shed := Rect2(124.0, 132.0, 224.0, 138.0)
	canvas.draw_rect(shed, Color("#565956"))
	for cx in range(134, 344, 14):
		canvas.draw_line(Vector2(float(cx), 138.0), Vector2(float(cx), 270.0), Color("#464946", 0.55), 1.1)
	canvas.draw_rect(Rect2(118.0, 126.0, 236.0, 10.0), Color("#4a3e36"))
	canvas.draw_rect(shed, INK, false, 1.6)
	canvas.draw_rect(Rect2(142.0, 146.0, 82.0, 22.0), Color("#dfd8c8", 0.82))
	if font != null:
		canvas.draw_string(font, Vector2(149.0, 162.0), "废品回收", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2f3330"))
	# 蓝塑料分类筐
	canvas.draw_rect(Rect2(136.0, 236.0, 34.0, 32.0), Color("#2d5b7a"))
	canvas.draw_rect(Rect2(136.0, 236.0, 34.0, 32.0), INK, false, 1.1)
	canvas.draw_rect(Rect2(164.0, 244.0, 28.0, 24.0), Color("#396d8f"))
	canvas.draw_rect(Rect2(164.0, 244.0, 28.0, 24.0), INK, false, 1.1)
	# 捆扎好的扁纸壳垛
	for sx_f: float in PackedFloat32Array([196.0, 304.0]):
		var st_r := Rect2(sx_f, 226.0, 46.0, 38.0)
		canvas.draw_rect(st_r, Color("#8d7150"))
		for bi in 4:
			canvas.draw_line(Vector2(sx_f + 2.0, 233.0 + float(bi) * 8.0), Vector2(sx_f + 44.0, 233.0 + float(bi) * 8.0), Color("#4a3825"), 1.2)
		canvas.draw_line(Vector2(sx_f + 14.0, 226.0), Vector2(sx_f + 14.0, 264.0), Color("#cfc3a8", 0.78), 1.3)
		canvas.draw_line(Vector2(sx_f + 32.0, 226.0), Vector2(sx_f + 32.0, 264.0), Color("#cfc3a8", 0.78), 1.3)
		canvas.draw_rect(st_r, INK, false, 1.2)
	# 平板收废品三轮车 (x=362..446)
	canvas.draw_rect(Rect2(362.0, 240.0, 56.0, 16.0), Color("#5c4a3a"))
	canvas.draw_rect(Rect2(368.0, 228.0, 42.0, 12.0), Color("#9c7e5a"))
	canvas.draw_line(Vector2(418.0, 248.0), Vector2(436.0, 226.0), Color("#374045"), 2.4)
	canvas.draw_line(Vector2(430.0, 226.0), Vector2(442.0, 224.0), Color("#262b2e"), 2.4)
	for wx: float in PackedFloat32Array([378.0, 438.0]):
		canvas.draw_circle(Vector2(wx, 262.0), 11.0, Color("#202529"))
		canvas.draw_circle(Vector2(wx, 262.0), 7.0, Color("#7e878c"), false, 1.1)
	Act1Art.draw_npc(canvas, font, Vector2(268.0, 266.0), "", Color("#535a4f"), Color("#c8ceca"), {"height": 72.0})
	# 老周低头捋纸壳的手部微动
	var sort_dx: float = sin(elapsed * 3.4) * 5.0
	canvas.draw_rect(Rect2(248.0, 248.0, 28.0, 7.0), Color("#9c7e5a"))
	canvas.draw_circle(Vector2(260.0 + sort_dx, 247.0), 3.4, SKIN)

	# 2) 中段：旧游乐园（远景锈转马 + 铁艺尖栏大门 + 轻晃空秋千 + 晨灯暖晕与微尘 760..1120）
	canvas.draw_rect(Rect2(760.0, 164.0, 360.0, 106.0), Color("#545e5a", 0.42))
	# 远景锈蚀旋转木马剪影
	var car_c := Vector2(968.0, 214.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(car_c.x - 42.0, 206.0),
		Vector2(car_c.x, 182.0),
		Vector2(car_c.x + 42.0, 206.0),
	]), Color("#5a4d46", 0.72))
	canvas.draw_line(Vector2(car_c.x, 182.0), Vector2(car_c.x, 264.0), Color("#46423e", 0.75), 2.8)
	for hi: float in PackedFloat32Array([-24.0, 0.0, 24.0]):
		canvas.draw_line(Vector2(car_c.x + hi, 206.0), Vector2(car_c.x + hi, 258.0), Color("#4f4842", 0.65), 1.3)
		canvas.draw_rect(Rect2(car_c.x + hi - 7.0, 236.0, 14.0, 8.0), Color("#6b5c52", 0.68))
	canvas.draw_rect(Rect2(car_c.x - 44.0, 258.0, 88.0, 8.0), Color("#49443f", 0.75))

	# 轻晃空秋千
	canvas.draw_line(Vector2(820.0, 266.0), Vector2(834.0, 176.0), Color("#485054"), 3.2)
	canvas.draw_line(Vector2(896.0, 266.0), Vector2(882.0, 176.0), Color("#485054"), 3.2)
	canvas.draw_line(Vector2(830.0, 176.0), Vector2(886.0, 176.0), Color("#485054"), 3.8)
	var sw_dx: float = sin(elapsed * 2.1) * 5.5
	canvas.draw_line(Vector2(848.0, 176.0), Vector2(848.0 + sw_dx, 244.0), Color("#6e5340"), 1.6)
	canvas.draw_line(Vector2(868.0, 176.0), Vector2(868.0 + sw_dx, 244.0), Color("#6e5340"), 1.6)
	canvas.draw_line(Vector2(842.0 + sw_dx, 244.0), Vector2(874.0 + sw_dx, 244.0), Color("#5c4433"), 3.4)

	# 雕花铁艺围栏与微掩铁门
	canvas.draw_rect(Rect2(760.0, 262.0, 360.0, 8.0), Color("#595650"))
	for px in range(768, 1120, 20):
		var fx: float = float(px)
		canvas.draw_line(Vector2(fx, 176.0), Vector2(fx, 264.0), Color("#46403b"), 2.2)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 2.6, 176.0), Vector2(fx + 2.6, 176.0), Vector2(fx, 170.0),
		]), Color("#46403b"))
	canvas.draw_line(Vector2(760.0, 194.0), Vector2(1120.0, 194.0), Color("#46403b"), 2.0)
	canvas.draw_line(Vector2(760.0, 250.0), Vector2(1120.0, 250.0), Color("#46403b"), 2.0)
	canvas.draw_arc(Vector2(930.0, 194.0), 34.0, PI, TAU, 14, Color("#46403b"), 2.2)
	canvas.draw_rect(Rect2(886.0, 238.0, 88.0, 24.0), Color("#9e9483"))
	canvas.draw_rect(Rect2(886.0, 238.0, 88.0, 24.0), INK, false, 1.0)
	if font != null:
		canvas.draw_string(font, Vector2(898.0, 255.0), "设施老化", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#2a2622"))

	# 老周修过的最后一盏路灯（暖黄光晕 + 地面光池 + 浮尘）
	var lamp_b := Vector2(1018.0, 146.0)
	canvas.draw_line(Vector2(1006.0, 270.0), Vector2(1006.0, 148.0), Color("#424a4f"), 4.2)
	canvas.draw_arc(Vector2(1012.0, 148.0), 7.0, PI, TAU, 8, Color("#424a4f"), 3.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1010.0, 144.0), Vector2(1026.0, 144.0), Vector2(1022.0, 139.0), Vector2(1014.0, 139.0),
	]), Color("#363d42"))
	var lamp_pulse: float = 0.88 + 0.12 * sin(elapsed * 2.6)
	canvas.draw_circle(lamp_b, 54.0, Color(0.98, 0.84, 0.48, 0.14 * lamp_pulse))
	canvas.draw_circle(lamp_b, 28.0, Color(1.0, 0.88, 0.56, 0.24 * lamp_pulse))
	canvas.draw_circle(lamp_b, 6.2, Color("#fae4a0"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1012.0, 150.0), Vector2(1024.0, 150.0), Vector2(1062.0, 286.0), Vector2(974.0, 286.0),
	]), Color(0.98, 0.85, 0.50, 0.09 * lamp_pulse))
	for lm_i in 5:
		var lf: float = float(lm_i)
		var lmx: float = 1018.0 + sin(elapsed * 1.7 + lf * 1.9) * 18.0
		var lmy: float = 160.0 + lf * 16.0 + cos(elapsed * 1.4 + lf) * 5.0
		canvas.draw_circle(Vector2(lmx, lmy), 1.5, Color(1.0, 0.92, 0.68, 0.34))

	# 3) 东端：街尾吴叔修理店外立面 (1280..1580)
	# 屋顶收音机八木天线
	canvas.draw_line(Vector2(1512.0, 68.0), Vector2(1512.0, 118.0), Color("#3c4448"), 2.0)
	for ay: float in PackedFloat32Array([76.0, 86.0, 96.0]):
		var aw: float = (ay - 64.0) * 0.65
		canvas.draw_line(Vector2(1512.0 - aw, ay), Vector2(1512.0 + aw, ay), Color("#4c565c"), 1.5)

	var shop := Rect2(1280.0, 118.0, 286.0, 152.0)
	canvas.draw_rect(shop, Color("#495252"))
	canvas.draw_rect(Rect2(1276.0, 112.0, 294.0, 8.0), Color("#363d3d"))
	canvas.draw_rect(shop, INK, false, 1.8)
	# 招牌
	canvas.draw_rect(Rect2(1332.0, 126.0, 180.0, 28.0), Color("#28403e"))
	canvas.draw_rect(Rect2(1332.0, 126.0, 180.0, 28.0), GOLD_DIM, false, 1.2)
	if font != null:
		canvas.draw_string(font, Vector2(1358.0, 146.0), "街尾 · 吴叔修理店", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)

	# 铁皮条纹雨棚
	for st_i in 12:
		var sx: float = 1286.0 + float(st_i) * 22.8
		var s_col: Color = Color("#314b48") if st_i % 2 == 0 else Color("#8c8270")
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sx, 156.0),
			Vector2(sx + 22.8, 156.0),
			Vector2(sx + 20.8, 174.0),
			Vector2(sx - 2.0, 174.0),
		]), s_col)
	canvas.draw_line(Vector2(1284.0, 174.0), Vector2(1560.0, 174.0), Color("#2a2622"), 1.6)

	# 敞开店门、暖黄室内溢光与轻晃黄铜门铃
	canvas.draw_rect(Rect2(1378.0, 174.0, 88.0, 96.0), Color("#262d31"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1378.0, 270.0),
		Vector2(1466.0, 270.0),
		Vector2(1494.0, 326.0),
		Vector2(1350.0, 326.0),
	]), Color(0.98, 0.80, 0.44, 0.17))
	canvas.draw_circle(Vector2(1422.0, 206.0), 44.0, Color(0.98, 0.82, 0.46, 0.18))
	var bell_dx: float = sin(elapsed * 2.7) * 2.2
	canvas.draw_line(Vector2(1454.0, 174.0), Vector2(1454.0 + bell_dx, 184.0), Color("#4a3c2c"), 1.2)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1450.0 + bell_dx, 190.0),
		Vector2(1458.0 + bell_dx, 190.0),
		Vector2(1456.0 + bell_dx, 183.0),
		Vector2(1452.0 + bell_dx, 183.0),
	]), GOLD)

	# 右侧橱窗（旧收音机剪影）
	var s_win := Rect2(1480.0, 186.0, 68.0, 50.0)
	canvas.draw_rect(s_win, Color("#2f3c42"))
	canvas.draw_rect(Rect2(1490.0, 212.0, 22.0, 18.0), Color("#6e5c49"))
	canvas.draw_rect(Rect2(1518.0, 216.0, 20.0, 14.0), Color("#596368"))
	canvas.draw_rect(s_win, Color("#2c2925"), false, 1.6)

	# 门口折叠木马扎与盘绕电线轴
	canvas.draw_rect(Rect2(1336.0, 248.0, 28.0, 7.0), Color("#9c886e"))
	canvas.draw_line(Vector2(1340.0, 255.0), Vector2(1360.0, 269.0), Color("#574434"), 2.2)
	canvas.draw_line(Vector2(1360.0, 255.0), Vector2(1340.0, 269.0), Color("#574434"), 2.2)
	for sp_x: float in PackedFloat32Array([1308.0, 1488.0]):
		var sp_c := Vector2(sp_x, 260.0)
		canvas.draw_circle(sp_c, 8.5, Color("#8a5d3b"))
		canvas.draw_circle(sp_c, 5.5, Color("#b87a44"), false, 2.0)
		canvas.draw_circle(sp_c, 2.2, Color("#2a2f33"))

	Act1Art.draw_npc(canvas, font, Vector2(1422.0, 266.0), "", Color("#5c6386"), Color("#9aa09a"), {"height": 84.0})

	_place_pill(canvas, font, placed, 1680.0, Vector2(268.0, 174.0), "废品站 · 老周（未抬头）", PAPER, 11)
	_place_pill(canvas, font, placed, 1680.0, Vector2(930.0, 128.0), "旧游乐园 · 清晨仍微亮的路灯", Color("#dfd0ac"), 11)
	_place_pill(canvas, font, placed, 1680.0, Vector2(1422.0, 92.0), "进入吴叔修理店", GOLD, 12)
	_place_pill(canvas, font, placed, 1680.0, Vector2(72.0, 356.0), "← 回老宅", Color("#b8c2c7"), 10)


# ==============================================================================
# AREA 2: 吴叔修理店室内（C01~C03：货架磁带 / 修理台电容 / 唐棠轿车到来与擦凳洗杯）
# ==============================================================================
static func draw_area_2_wu_shop(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []

	var car_present: bool = bool(state.get("car_present", false))
	var car_slide_t: float = float(state.get("car_slide_t", 1.0))
	var car_depart_t: float = float(state.get("car_depart_t", 0.0))
	var bell_swing_t: float = float(state.get("bell_swing_t", 0.0))
	var tang_present: bool = bool(state.get("tang_present", false))
	var tang_walk_t: float = float(state.get("tang_walk_t", 1.0))
	var tang_seated: bool = bool(state.get("tang_seated", false))
	var tang_holding_deck: bool = bool(state.get("tang_holding_deck", false))
	var repair_solved: bool = bool(state.get("repair_solved", false))
	var tape_locked: bool = bool(state.get("tape_locked", false))
	var stool_wiped: bool = bool(state.get("stool_wiped", false))
	var water_placed: bool = bool(state.get("water_placed", false))
	var wu_wipe_rinse_t: float = float(state.get("wu_wipe_rinse_t", 0.0))
	var wu_at_door: bool = bool(state.get("wu_at_door", false))

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#1b2125"))
	# 店铺墙壁、护墙油渍带与水泥地面
	canvas.draw_rect(Rect2(96.0, 62.0, 768.0, 156.0), Color("#65685f"))
	canvas.draw_rect(Rect2(96.0, 218.0, 768.0, 42.0), Color("#54574f"))
	canvas.draw_rect(Rect2(96.0, 260.0, 768.0, 236.0), Color("#58554e"))
	for cy: float in PackedFloat32Array([318.0, 396.0]):
		canvas.draw_line(Vector2(96.0, cy), Vector2(864.0, cy), Color(0.18, 0.18, 0.16, 0.28), 1.2)
	for cx: float in PackedFloat32Array([286.0, 624.0]):
		canvas.draw_line(Vector2(cx, 260.0), Vector2(cx, 496.0), Color(0.18, 0.18, 0.16, 0.22), 1.1)

	# 顶部敞开门扇与店外巷口：阳光照射废铜铁堆 & 唐棠开来的灰蓝色好轿车
	var shop_door := Rect2(414.0, 78.0, 154.0, 120.0)
	canvas.draw_rect(shop_door, Color("#9bb0ba"))
	canvas.draw_rect(Rect2(414.0, 152.0, 154.0, 46.0), Color("#8d8b80"))
	# 门外废弃铜铁零件堆 + 阳光金属闪星
	canvas.draw_circle(Vector2(444.0, 180.0), 14.0, Color("#8f6742"))
	canvas.draw_circle(Vector2(458.0, 184.0), 10.0, Color("#b5884a"))
	canvas.draw_rect(Rect2(432.0, 178.0, 32.0, 12.0), Color("#768085"))
	for gi in 3:
		var gf: float = float(gi)
		var ga: float = maxf(0.0, sin(elapsed * 3.8 + gf * 2.1))
		if ga > 0.15:
			var gp := Vector2(438.0 + gf * 11.0, 174.0 + float(gi % 2) * 7.0)
			var gr: float = 3.5 * ga
			canvas.draw_line(gp + Vector2(-gr, 0.0), gp + Vector2(gr, 0.0), Color("#fff5cc", ga), 1.3)
			canvas.draw_line(gp + Vector2(0.0, -gr), gp + Vector2(0.0, gr), Color("#fff5cc", ga), 1.3)

	if car_present and car_depart_t < 0.995:
		var car_dx: float = 0.0
		if car_depart_t > 0.0:
			var dep_k: float = clampf(car_depart_t, 0.0, 1.0)
			var dep_ease: float = dep_k * dep_k * (3.0 - 2.0 * dep_k)
			car_dx = dep_ease * 108.0
			for di in 3:
				var df: float = float(di)
				var dust_a: float = (1.0 - dep_k) * (0.34 - df * 0.08)
				if dust_a > 0.02:
					var dp := Vector2(474.0 + car_dx * 0.35 - df * 11.0, 165.0 - dep_k * 8.0 - df * 2.5)
					canvas.draw_circle(dp, 4.5 + dep_k * 7.0 + df * 2.2, Color(0.86, 0.83, 0.75, dust_a))
		else:
			car_dx = (1.0 - UiChrome.ease_out_cubic(car_slide_t)) * 96.0
		# 停在门口/滑入滑出的流线灰蓝色轿车
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(466.0 + car_dx, 168.0), Vector2(564.0 + car_dx, 168.0),
			Vector2(558.0 + car_dx, 174.0), Vector2(472.0 + car_dx, 174.0),
		]), Color(0.10, 0.12, 0.14, 0.42))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(468.0 + car_dx, 142.0),
			Vector2(482.0 + car_dx, 136.0),
			Vector2(496.0 + car_dx, 118.0),
			Vector2(540.0 + car_dx, 118.0),
			Vector2(558.0 + car_dx, 136.0),
			Vector2(564.0 + car_dx, 144.0),
			Vector2(564.0 + car_dx, 162.0),
			Vector2(468.0 + car_dx, 162.0),
		]), Color("#4b667c"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(498.0 + car_dx, 121.0), Vector2(538.0 + car_dx, 121.0),
			Vector2(551.0 + car_dx, 136.0), Vector2(486.0 + car_dx, 136.0),
		]), Color("#a9c6d6"))
		canvas.draw_line(Vector2(518.0 + car_dx, 121.0), Vector2(518.0 + car_dx, 158.0), Color("#304352"), 1.4)
		canvas.draw_line(Vector2(494.0 + car_dx, 134.0), Vector2(506.0 + car_dx, 122.0), Color(1.0, 1.0, 1.0, 0.55), 1.6)
		canvas.draw_line(Vector2(472.0 + car_dx, 146.0), Vector2(560.0 + car_dx, 146.0), Color("#8aa6ba", 0.65), 1.1)
		canvas.draw_rect(Rect2(468.0 + car_dx, 144.0, 7.0, 6.0), Color("#fae8b4"))
		canvas.draw_rect(Rect2(558.0 + car_dx, 144.0, 5.0, 6.0), Color("#c94c42"))
		var w_rot: float = car_dx * 0.14
		for wx: float in PackedFloat32Array([490.0, 546.0]):
			var wc := Vector2(wx + car_dx, 162.0)
			canvas.draw_circle(wc, 8.5, Color("#191d21"))
			canvas.draw_circle(wc, 4.5, Color("#b8c4cc"))
			canvas.draw_line(wc - Vector2(cos(w_rot), sin(w_rot)) * 3.8, wc + Vector2(cos(w_rot), sin(w_rot)) * 3.8, Color("#49555e"), 1.1)
			canvas.draw_circle(wc, 1.6, Color("#374046"))
	# 门框两侧室内墙面遮罩，确保门外车辆严格裁切在敞开门洞内
	canvas.draw_rect(Rect2(96.0, 62.0, 318.0, 138.0), Color("#65685f"))
	canvas.draw_rect(Rect2(568.0, 62.0, 296.0, 138.0), Color("#65685f"))
	canvas.draw_rect(shop_door, Color("#3b352f"), false, 3.0)

	# 门楣悬挂黄铜门铃（推门入店时摆动鸣响）
	var bell_piv := Vector2(548.0, 79.0)
	var bell_sw: float = sin(elapsed * 18.0) * 0.46 * clampf(bell_swing_t, 0.0, 1.0) + sin(elapsed * 2.2) * 0.03
	var bell_tip := bell_piv + Vector2(sin(bell_sw), cos(bell_sw)) * 13.0
	canvas.draw_line(bell_piv, bell_tip, Color("#4a3c2c"), 1.3)
	canvas.draw_colored_polygon(PackedVector2Array([
		bell_tip + Vector2(-4.8, 7.0),
		bell_tip + Vector2(4.8, 7.0),
		bell_tip + Vector2(2.4, 0.0),
		bell_tip + Vector2(-2.4, 0.0),
	]), GOLD)
	canvas.draw_circle(bell_tip + Vector2(0.0, 7.4), 1.8, Color("#fff0be"))
	if bell_swing_t > 0.12:
		var ba: float = clampf(bell_swing_t, 0.0, 1.0) * 0.62
		canvas.draw_arc(bell_tip + Vector2(0.0, 4.0), 11.0, -0.7, 0.7, 8, Color(GOLD, ba), 1.3)
		canvas.draw_arc(bell_tip + Vector2(0.0, 4.0), 11.0, PI - 0.7, PI + 0.7, 8, Color(GOLD, ba), 1.3)

	# 后墙工具挂洞板 (Rect2(296, 94, 100, 92))
	var peg := Rect2(296.0, 94.0, 100.0, 92.0)
	canvas.draw_rect(peg, Color("#463c32"))
	canvas.draw_rect(peg, INK, false, 1.4)
	for py in range(104, 180, 14):
		for px in range(306, 390, 14):
			canvas.draw_circle(Vector2(float(px), float(py)), 1.0, Color("#29231d", 0.65))
	# 螺丝刀×2 + 尖嘴钳 + 开口扳手剪影
	canvas.draw_rect(Rect2(310.0, 106.0, 6.0, 16.0), Color("#b5483a"))
	canvas.draw_line(Vector2(313.0, 122.0), Vector2(313.0, 152.0), Color("#bfc9ce"), 1.8)
	canvas.draw_rect(Rect2(326.0, 108.0, 6.0, 14.0), Color("#cfa03c"))
	canvas.draw_line(Vector2(329.0, 122.0), Vector2(329.0, 148.0), Color("#bfc9ce"), 1.6)
	# 钳子
	canvas.draw_line(Vector2(348.0, 112.0), Vector2(352.0, 126.0), Color("#9aa5ab"), 2.2)
	canvas.draw_line(Vector2(356.0, 112.0), Vector2(352.0, 126.0), Color("#9aa5ab"), 2.2)
	canvas.draw_arc(Vector2(347.0, 140.0), 12.0, -0.4, 0.6, 8, Color("#3c6e8c"), 2.4)
	canvas.draw_arc(Vector2(357.0, 140.0), 12.0, PI - 0.6, PI + 0.4, 8, Color("#3c6e8c"), 2.4)
	# 扳手
	canvas.draw_line(Vector2(378.0, 114.0), Vector2(378.0, 160.0), Color("#aeb8bd"), 3.2)
	canvas.draw_arc(Vector2(378.0, 112.0), 5.5, 0.4, PI * 1.6, 8, Color("#aeb8bd"), 2.2)

	# 1) 左侧木头货架与老磁带排 + 待修电饭锅/VCD (126..274)
	var rack := Rect2(126.0, 116.0, 148.0, 136.0)
	canvas.draw_rect(rack, Color("#5e4635"))
	canvas.draw_rect(rack, INK, false, 1.5)
	for ry: float in PackedFloat32Array([148.0, 188.0, 226.0]):
		canvas.draw_line(Vector2(132.0, ry), Vector2(268.0, ry), Color("#8f6f51"), 2.4)
	for ti in 6:
		var tx: float = 138.0 + float(ti) * 20.0
		var is_clean: bool = ti == 4 and not tape_locked
		canvas.draw_rect(Rect2(tx, 126.0, 14.0, 20.0), Color("#262b30") if is_clean else Color("#4a4a48"))
		if is_clean:
			canvas.draw_rect(Rect2(tx + 2.0, 129.0, 10.0, 6.0), Color("#f5efe2"))
			canvas.draw_circle(Vector2(tx + 7.0, 136.0), 14.0, Color(GOLD, 0.20 + 0.08 * sin(elapsed * 3.0)))
	canvas.draw_rect(Rect2(142.0, 164.0, 48.0, 20.0), Color("#363d42"))
	canvas.draw_rect(Rect2(148.0, 169.0, 18.0, 5.0), Color("#5ea38a", 0.7))
	canvas.draw_rect(Rect2(204.0, 160.0, 36.0, 24.0), Color("#c2beb4"))
	canvas.draw_rect(Rect2(210.0, 156.0, 24.0, 4.0), Color("#8c877d"))
	if not tang_holding_deck:
		canvas.draw_rect(Rect2(150.0, 198.0, 56.0, 24.0), Color("#7d7870"))
		canvas.draw_rect(Rect2(158.0, 203.0, 24.0, 12.0), Color("#2b3238"))
		canvas.draw_line(Vector2(152.0, 200.0), Vector2(202.0, 200.0), Color(1.0, 1.0, 1.0, 0.28), 1.1)

	# 右侧仪器架 (x=706..828)：复古 CRT 示波器（实时绿正弦波） + 零件抽屉盒 + 洗手池
	canvas.draw_rect(Rect2(706.0, 156.0, 122.0, 108.0), Color("#474d4a"))
	canvas.draw_rect(Rect2(706.0, 156.0, 122.0, 108.0), INK, false, 1.4)
	# CRT 示波器
	var osc := Rect2(712.0, 160.0, 68.0, 42.0)
	canvas.draw_rect(osc, Color("#8d938c"))
	canvas.draw_rect(osc, INK, false, 1.2)
	var crt := Rect2(717.0, 165.0, 42.0, 32.0)
	canvas.draw_rect(crt, Color("#0c2418"))
	canvas.draw_line(Vector2(crt.position.x, crt.get_center().y), Vector2(crt.end.x, crt.get_center().y), Color("#23593d", 0.55), 0.9)
	canvas.draw_line(Vector2(crt.get_center().x, crt.position.y), Vector2(crt.get_center().x, crt.end.y), Color("#23593d", 0.55), 0.9)
	var wave_pts := PackedVector2Array()
	for wx_i in range(0, 41, 2):
		var wf: float = float(wx_i)
		var wy: float = crt.get_center().y + sin(elapsed * 6.0 + wf * 0.15) * 9.5
		wave_pts.append(Vector2(crt.position.x + 1.0 + wf, wy))
	canvas.draw_polyline(wave_pts, Color("#5ef28d"), 1.5)
	canvas.draw_circle(Vector2(768.0, 173.0), 3.2, Color("#3a403d"))
	canvas.draw_circle(Vector2(768.0, 186.0), 3.2, Color("#3a403d"))
	# 叠层元件小抽屉柜
	var drw_cab := Rect2(784.0, 160.0, 38.0, 42.0)
	canvas.draw_rect(drw_cab, Color("#35444d"))
	for dr_y in 3:
		for dr_x in 2:
			var cell := Rect2(786.0 + float(dr_x) * 18.0, 163.0 + float(dr_y) * 13.0, 16.0, 11.0)
			canvas.draw_rect(cell, Color("#566a75"))
			canvas.draw_line(cell.position + Vector2(5.0, 5.5), cell.position + Vector2(11.0, 5.5), Color("#dfe7eb"), 1.1)
	# 洗杯水池角落（含吴叔洗杯时的清亮水流与飞溅水珠）
	canvas.draw_rect(Rect2(714.0, 210.0, 68.0, 48.0), Color("#78868c"))
	canvas.draw_rect(Rect2(722.0, 218.0, 50.0, 26.0), Color("#46555c"))
	canvas.draw_arc(Vector2(748.0, 214.0), 6.0, PI, TAU, 8, Color("#b8c4c9"), 2.0)
	if wu_wipe_rinse_t > 0.05 and wu_wipe_rinse_t <= 0.55:
		canvas.draw_line(Vector2(742.0, 214.0), Vector2(742.0, 239.0), Color(0.72, 0.94, 1.0, 0.86), 2.2)
		canvas.draw_rect(Rect2(736.0, 228.0, 11.0, 13.0), Color(0.84, 0.96, 1.0, 0.58))
		for dr_i in 5:
			var df: float = float(dr_i)
			var ang: float = -PI * 0.85 + df * 0.42 + sin(elapsed * 14.0 + df) * 0.15
			var rad: float = 6.0 + fposmod(elapsed * 26.0 + df * 3.7, 9.0)
			var dp := Vector2(742.0, 236.0) + Vector2(cos(ang), sin(ang) * 0.65) * rad
			canvas.draw_circle(dp, 1.6, Color(0.86, 0.97, 1.0, 0.78))

	# 店里挂钟（带走动秒针 Vector2(760, 128)）
	var wclk := Vector2(760.0, 128.0)
	canvas.draw_circle(wclk, 20.0, Color("#e8dfd0"))
	canvas.draw_circle(wclk, 20.0, INK, false, 1.5)
	canvas.draw_line(wclk, wclk + Vector2(0.0, -12.0), INK, 1.8)
	canvas.draw_line(wclk, wclk + Vector2(10.0, 5.0), INK, 1.4)
	var sec_a: float = -PI * 0.5 + fmod(elapsed, 60.0) * (TAU / 60.0)
	canvas.draw_line(wclk, wclk + Vector2(cos(sec_a), sin(sec_a)) * 15.0, Color("#b84b3e"), 1.1)

	# 吴叔位置分流：门口目送 / 水池涮杯 / 修理台后（擦凳分支绘制在马扎旁）
	if wu_at_door:
		canvas.draw_circle(Vector2(490.0, 166.0), 34.0, Color(1.0, 0.93, 0.72, 0.18))
		Act1Art.draw_npc(canvas, font, Vector2(490.0, 200.0), "", Color("#5c6386"), Color("#a8ada8"), {"height": 84.0})
	elif wu_wipe_rinse_t > 0.05 and wu_wipe_rinse_t <= 0.55:
		Act1Art.draw_npc(canvas, font, Vector2(704.0, 254.0), "", Color("#5c6386"), Color("#a8ada8"), {"height": 84.0})
	elif wu_wipe_rinse_t <= 0.05:
		Act1Art.draw_npc(canvas, font, Vector2(490.0, 222.0), "", Color("#5c6386"), Color("#a8ada8"), {"height": 86.0})

	# 2) 中央修理工作台 (x=318..642) + 鹅颈台灯暖光束 + 焊烟与绿灯
	var bench := Rect2(318.0, 226.0, 324.0, 62.0)
	canvas.draw_rect(bench, Color("#73573f"))
	canvas.draw_rect(Rect2(322.0, 220.0, 316.0, 42.0), Color("#8c6c4f"))
	canvas.draw_rect(bench, INK, false, 1.5)

	# 报纸底与拆开的录音机
	canvas.draw_rect(Rect2(438.0, 225.0, 98.0, 32.0), Color("#d4cab4"))
	canvas.draw_rect(Rect2(454.0, 230.0, 44.0, 22.0), Color("#2d5c45") if repair_solved else Color("#424b47"))
	canvas.draw_rect(Rect2(454.0, 230.0, 44.0, 22.0), INK, false, 1.0)
	if repair_solved:
		var led_p: float = 0.72 + 0.28 * sin(elapsed * 5.0)
		canvas.draw_circle(Vector2(512.0, 242.0), 7.5, Color(0.42, 0.95, 0.52, 0.28 * led_p))
		canvas.draw_circle(Vector2(512.0, 242.0), 3.2, Color("#6ef283"))
		# 缕缕轻袅焊锡青烟
		var smk_pts := PackedVector2Array()
		for sm_i in 7:
			var sf: float = float(sm_i)
			var sy: float = 232.0 - sf * 7.5
			var sx: float = 478.0 + sin(elapsed * 2.6 + sf * 0.75) * (1.5 + sf * 0.9)
			smk_pts.append(Vector2(sx, sy))
		canvas.draw_polyline(smk_pts, Color(0.86, 0.90, 0.92, 0.30), 1.5)
	else:
		canvas.draw_circle(Vector2(512.0, 242.0), 3.4, Color("#b84b3e"))

	# 鹅颈工作台灯与琥珀灯锥
	canvas.draw_rect(Rect2(394.0, 222.0, 16.0, 5.0), Color("#2e3538"))
	canvas.draw_arc(Vector2(414.0, 204.0), 22.0, PI * 0.92, PI * 1.78, 12, Color("#3a4347"), 2.4)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(424.0, 184.0), Vector2(442.0, 190.0), Vector2(436.0, 198.0), Vector2(420.0, 193.0),
	]), Color("#364d45"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(424.0, 195.0),
		Vector2(438.0, 197.0),
		Vector2(534.0, 256.0),
		Vector2(430.0, 256.0),
	]), Color(1.0, 0.84, 0.46, 0.17))

	# 柜台最底下抽屉（锁入磁带后铜锁孔微闪）
	var drawer := Rect2(546.0, 264.0, 82.0, 20.0)
	canvas.draw_rect(drawer, Color("#4a3829"))
	canvas.draw_rect(drawer, GOLD if tape_locked else INK, false, 1.4)
	canvas.draw_circle(drawer.get_center(), 3.0, GOLD if tape_locked else Color("#8f8370"))
	if tape_locked:
		var kh_a: float = 0.45 + 0.45 * sin(elapsed * 3.4)
		canvas.draw_circle(drawer.get_center(), 7.5, Color(GOLD, 0.22 * kh_a))
		canvas.draw_line(drawer.get_center() + Vector2(-4.5, 0.0), drawer.get_center() + Vector2(4.5, 0.0), Color("#fff4cc", kh_a), 1.1)

	# 涮过两遍的清亮玻璃水杯 (if water_placed 且已从水池端回台面)
	if water_placed and wu_wipe_rinse_t <= 0.18:
		var cup := Rect2(366.0, 232.0, 14.0, 19.0)
		canvas.draw_rect(cup, Color(0.82, 0.93, 0.97, 0.48))
		canvas.draw_rect(Rect2(cup.position.x + 1.0, cup.position.y + 6.0, cup.size.x - 2.0, cup.size.y - 7.0), Color(0.58, 0.84, 0.94, 0.55))
		canvas.draw_line(Vector2(cup.position.x + 1.0, cup.position.y + 6.0), Vector2(cup.end.x - 1.0, cup.position.y + 6.0), Color(0.92, 0.98, 1.0, 0.85), 1.1)
		canvas.draw_line(Vector2(cup.position.x + 3.0, cup.position.y + 2.0), Vector2(cup.position.x + 3.0, cup.end.y - 2.0), Color(1.0, 1.0, 1.0, 0.80), 1.4)
		canvas.draw_rect(cup, Color("#3a4b54"), false, 1.0)

	# 磨白小马扎（袖子擦过后带温润木纹反光）
	var stool_pos := Vector2(366.0, 332.0) if (tang_present or tang_seated) else Vector2(280.0, 336.0)
	var seat_r := Rect2(stool_pos.x - 16.0, stool_pos.y - 12.0, 32.0, 10.0)
	canvas.draw_rect(seat_r, Color("#e5dfd2") if stool_wiped else Color("#9e9485"))
	if stool_wiped:
		canvas.draw_line(seat_r.position + Vector2(4.0, 2.5), seat_r.position + Vector2(26.0, 2.5), Color(1.0, 1.0, 1.0, 0.65), 1.5)
	canvas.draw_rect(seat_r, INK, false, 1.0)
	canvas.draw_line(stool_pos + Vector2(-12.0, -2.0), stool_pos + Vector2(-8.0, 12.0), Color("#594738"), 2.6)
	canvas.draw_line(stool_pos + Vector2(12.0, -2.0), stool_pos + Vector2(8.0, 12.0), Color("#594738"), 2.6)

	# 吴叔拎起小马扎拿袖口来回擦拭的动作瞬间
	if not wu_at_door and wu_wipe_rinse_t > 0.55:
		Act1Art.draw_npc(canvas, font, Vector2(394.0, 320.0), "", Color("#5c6386"), Color("#a8ada8"), {"height": 84.0})
		var wipe_dx: float = sin(elapsed * 18.0) * 9.0
		canvas.draw_line(Vector2(384.0, 294.0), Vector2(stool_pos.x + wipe_dx, stool_pos.y - 9.0), Color("#5c6386"), 5.0)
		canvas.draw_circle(Vector2(stool_pos.x + wipe_dx, stool_pos.y - 9.0), 3.6, SKIN)

	if tang_present:
		var tang_pos := Vector2(416.0, 286.0)
		if tang_seated:
			var sit_k: float = 1.0
			if wu_wipe_rinse_t > 0.35:
				sit_k = clampf((0.65 - wu_wipe_rinse_t) / 0.30, 0.0, 1.0)
			tang_pos = Vector2(416.0, 290.0).lerp(Vector2(366.0, 326.0), sit_k)
		else:
			tang_pos = Vector2(478.0, 224.0).lerp(Vector2(416.0, 286.0), UiChrome.ease_out_cubic(tang_walk_t))
		Act1Art.draw_npc(canvas, font, tang_pos, "", Color("#c9b99b"), Color("#2a2623"), {"height": 88.0})
		if tang_holding_deck:
			canvas.draw_rect(Rect2(tang_pos.x - 16.0, tang_pos.y - 44.0, 26.0, 16.0), Color("#7d7870"))

	# 门外斜洒进水泥地的清晨日光束
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(414.0, 198.0),
		Vector2(568.0, 198.0),
		Vector2(618.0, 412.0),
		Vector2(382.0, 412.0),
	]), Color(1.0, 0.94, 0.76, 0.08))

	canvas.draw_rect(Rect2(96.0, 62.0, 768.0, 434.0), INK, false, 2.0)

	_place_pill(canvas, font, placed, 960.0, Vector2(200.0, 96.0), "货架 · 旧磁带" + ("（已锁抽屉）" if tape_locked else ""), GOLD if not bool(state.get("tape_spotted", false)) else PAPER, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(490.0, 198.0), "吴叔修理台" + ("（已修好）" if repair_solved else "（电容烧坏）"), GOLD if not repair_solved else Color("#a9d99e"), 11)
	if tang_present:
		_place_pill(canvas, font, placed, 960.0, Vector2(366.0, 228.0), "唐棠（风衣与旧马扎）", GOLD, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(180.0, 444.0), "离开修理店", PAPER, 11)


# ==============================================================================
# AREA 3: 吴长庚的梦境（傍晚教室 x=0..480 -> 青灰土路与芦苇稻田 x=480..1040 -> 暴雨卡座桌 x=1040..1480）
# ==============================================================================
static func draw_area_3_dream(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []
	var road_spoken: bool = bool(state.get("road_spoken", false))
	var tape_rewound: bool = bool(state.get("tape_rewound", false))
	var tang_road_state: int = int(state.get("tang_road_state", 0))
	var tang_walk_away_t: float = clampf(float(state.get("tang_walk_away_t", 0.0)), 0.0, 1.0)

	canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 540.0), Color("#111822"))

	# ------------------------------------------------------------------
	# 区 1: 夕照空教室 (60..470)
	# ------------------------------------------------------------------
	canvas.draw_rect(Rect2(60.0, 74.0, 410.0, 196.0), Color("#2f353d"))
	canvas.draw_rect(Rect2(60.0, 270.0, 410.0, 200.0), Color("#262b31"))
	# 墨绿黑板与残留粉笔字迹
	var board := Rect2(236.0, 118.0, 198.0, 92.0)
	canvas.draw_rect(board, Color("#213b30"))
	canvas.draw_rect(board, Color("#5c4432"), false, 2.4)
	canvas.draw_rect(Rect2(232.0, 208.0, 206.0, 5.0), Color("#6e523d"))
	for cl_y: float in PackedFloat32Array([140.0, 158.0, 176.0]):
		canvas.draw_line(Vector2(252.0, cl_y), Vector2(368.0, cl_y), Color(0.88, 0.92, 0.88, 0.22), 1.1)
	if font != null:
		canvas.draw_string(font, Vector2(374.0, 144.0), "7月", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.92, 0.94, 0.90, 0.35))
	canvas.draw_circle(Vector2(286.0, 192.0), 12.0, Color(0.90, 0.92, 0.88, 0.10))
	canvas.draw_rect(Rect2(268.0, 205.0, 10.0, 2.5), Color("#f2efe6"))

	# 教室西窗：橘金晚霞与操场歪脖子树
	var cwin := Rect2(92.0, 116.0, 122.0, 96.0)
	canvas.draw_rect(cwin, Color("#d67a45"))
	canvas.draw_rect(Rect2(92.0, 164.0, 122.0, 48.0), Color("#f0b269"))
	canvas.draw_line(Vector2(142.0, 212.0), Vector2(158.0, 150.0), Color("#241f22"), 5.0)
	canvas.draw_circle(Vector2(162.0, 146.0), 21.0, Color("#2c292b"))
	canvas.draw_rect(cwin, Color("#40342c"), false, 2.6)
	canvas.draw_line(Vector2(153.0, 116.0), Vector2(153.0, 212.0), Color("#40342c"), 2.0)

	# 课桌排
	for di in 3:
		var dx: float = 112.0 + float(di) * 102.0
		canvas.draw_rect(Rect2(dx, 266.0, 68.0, 36.0), Color("#73563f"))
		canvas.draw_rect(Rect2(dx + 4.0, 302.0, 6.0, 24.0), Color("#4a3728"))
		canvas.draw_rect(Rect2(dx + 58.0, 302.0, 6.0, 24.0), Color("#4a3728"))

	# 斜照进课桌的暖橘夕阳光柱与粉笔浮尘
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(92.0, 118.0),
		Vector2(214.0, 118.0),
		Vector2(396.0, 368.0),
		Vector2(168.0, 384.0),
	]), Color(0.98, 0.68, 0.34, 0.16))
	for cd_i in 6:
		var cf: float = float(cd_i)
		var cdx: float = 160.0 + cf * 34.0 + sin(elapsed * 1.3 + cf) * 7.0
		var cdy: float = 168.0 + cf * 26.0 + cos(elapsed * 1.1 + cf * 1.6) * 6.0
		canvas.draw_circle(Vector2(cdx, cdy), 1.4, Color(1.0, 0.86, 0.62, 0.35))

	# 头顶日光灯管与背书包的年少唐棠
	canvas.draw_rect(Rect2(166.0, 90.0, 172.0, 6.0), Color("#eef4fa"))
	canvas.draw_circle(Vector2(252.0, 108.0), 68.0, Color(0.92, 0.96, 1.0, 0.09))
	Act1Art.draw_npc(canvas, font, Vector2(360.0, 326.0), "", Color("#98a8b5"), Color("#242120"), {"height": 90.0, "ponytail": true})

	# ------------------------------------------------------------------
	# 区 2: 暮色远山、透视木电杆、风吹野芦苇与青灰土路 (480..1030)
	# ------------------------------------------------------------------
	canvas.draw_rect(Rect2(480.0, 74.0, 550.0, 180.0), Color("#364657"))
	canvas.draw_rect(Rect2(480.0, 198.0, 550.0, 56.0), Color("#586373"))
	# 远方层叠暮色山脊
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(480.0, 254.0), Vector2(548.0, 212.0), Vector2(656.0, 232.0),
		Vector2(780.0, 204.0), Vector2(910.0, 228.0), Vector2(1030.0, 210.0), Vector2(1030.0, 254.0),
	]), Color("#273545"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(480.0, 254.0), Vector2(596.0, 228.0), Vector2(736.0, 242.0),
		Vector2(864.0, 222.0), Vector2(1030.0, 238.0), Vector2(1030.0, 254.0),
	]), Color("#1d2936"))

	# 稻田草坡与水光
	canvas.draw_rect(Rect2(480.0, 254.0, 550.0, 216.0), Color("#23372c"))
	for wy in range(286, 458, 44):
		var shift_w: float = sin(elapsed * 1.4 + float(wy) * 0.1) * 8.0
		canvas.draw_line(Vector2(506.0 + shift_w, float(wy)), Vector2(602.0 + shift_w, float(wy)), Color("#466953", 0.42), 1.5)
		canvas.draw_line(Vector2(864.0 - shift_w, float(wy) + 12.0), Vector2(986.0 - shift_w, float(wy) + 12.0), Color("#466953", 0.42), 1.5)

	# 透视青灰土路与车辙印
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(694.0, 254.0), Vector2(776.0, 254.0), Vector2(886.0, 470.0), Vector2(594.0, 470.0),
	]), Color("#6e695f"))
	canvas.draw_line(Vector2(716.0, 256.0), Vector2(654.0, 468.0), Color("#575249", 0.55), 1.8)
	canvas.draw_line(Vector2(754.0, 256.0), Vector2(822.0, 468.0), Color("#575249", 0.55), 1.8)

	# 路畔远近透视电线杆与暮空电线
	var d_poles: Array = [
		[586.0, 118.0, 396.0, 16.0, 3.8],
		[642.0, 158.0, 322.0, 11.0, 2.6],
		[678.0, 190.0, 274.0, 7.5, 1.8],
	]
	for pi in d_poles.size():
		var pd: Array = d_poles[pi] as Array
		var px_p: float = float(pd[0])
		var py_top: float = float(pd[1])
		var py_bot: float = float(pd[2])
		var bar_w: float = float(pd[3])
		var pw_t: float = float(pd[4])
		canvas.draw_line(Vector2(px_p, py_top), Vector2(px_p, py_bot), Color("#2d2622"), pw_t)
		canvas.draw_line(Vector2(px_p - bar_w, py_top + 8.0), Vector2(px_p + bar_w, py_top + 8.0), Color("#2d2622"), maxf(1.3, pw_t * 0.7))
	canvas.draw_polyline(PackedVector2Array([
		Vector2(572.0, 126.0), Vector2(612.0, 154.0), Vector2(633.0, 166.0), Vector2(658.0, 188.0), Vector2(672.0, 198.0),
	]), Color("#1b222b", 0.72), 1.2)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(600.0, 126.0), Vector2(628.0, 154.0), Vector2(651.0, 166.0), Vector2(670.0, 188.0), Vector2(684.0, 198.0),
	]), Color("#1b222b", 0.72), 1.2)

	# 两侧随风摇曳的野芦苇丛
	for ri in 18:
		var is_left: bool = ri < 9
		var idx_f: float = float(ri % 9)
		var rx_base: float = (504.0 + idx_f * 13.5) if is_left else (856.0 + idx_f * 16.5)
		var ry_base: float = 312.0 + float((ri * 29) % 132)
		var reed_h: float = 24.0 + float((ri * 11) % 14)
		var bend: float = sin(elapsed * 2.4 + float(ri) * 0.65) * 6.5 + 2.0
		var tip := Vector2(rx_base + bend, ry_base - reed_h)
		canvas.draw_line(Vector2(rx_base, ry_base), tip, Color("#6b7c5e", 0.78), 1.3)
		canvas.draw_line(tip, tip + Vector2(bend * 0.35, -6.0), Color("#d4c7a5", 0.80), 2.2)

	# 年少唐棠（0 默认 / 1 回头望来带暖金天光眼眸 / 2 眼神暗下转身走上远处土路并落下微细雨丝）
	if tang_road_state == 1:
		var halo_p: float = 0.24 + 0.08 * sin(elapsed * 2.4)
		var head_c := Vector2(746.0, 260.0)
		canvas.draw_circle(head_c, 64.0, Color(0.98, 0.80, 0.44, halo_p * 0.72))
		canvas.draw_circle(head_c, 40.0, Color(1.0, 0.88, 0.58, halo_p))
		canvas.draw_circle(head_c, 22.0, Color(1.0, 0.95, 0.78, halo_p * 1.15))
		for ray_i in 5:
			var ang: float = -PI * 0.88 + float(ray_i) * (PI * 0.19)
			var r_end: Vector2 = head_c + Vector2(cos(ang), sin(ang)) * 58.0
			canvas.draw_line(head_c + Vector2(cos(ang), sin(ang)) * 16.0, r_end, Color(1.0, 0.90, 0.62, halo_p * 0.75), 2.2)
		Act1Art.draw_npc(canvas, font, Vector2(746.0, 320.0), "", Color("#b8c8d4"), Color("#242120"), {"height": 84.0, "ponytail": true, "highlight": true})
		# 回眸眼底暖光微点
		var eye_a: float = 0.65 + 0.25 * sin(elapsed * 3.2)
		canvas.draw_circle(Vector2(743.5, 256.0), 1.4, Color(1.0, 0.96, 0.82, eye_a))
		canvas.draw_circle(Vector2(748.5, 256.0), 1.4, Color(1.0, 0.96, 0.82, eye_a))
	elif tang_road_state == 2:
		var walk_k: float = UiChrome.ease_out_cubic(tang_walk_away_t)
		var step_bob: float = sin(tang_walk_away_t * 22.0) * 1.6 * (1.0 - walk_k * 0.6)
		var tang_far: Vector2 = Vector2(746.0, 320.0).lerp(Vector2(734.0, 260.0), walk_k) + Vector2(0.0, absf(step_bob) * -0.5)
		var tang_h: float = lerpf(84.0, 48.0, walk_k)
		var fade_halo: float = maxf(0.0, 1.0 - tang_walk_away_t * 2.8)
		if fade_halo > 0.02:
			canvas.draw_circle(Vector2(746.0, 276.0), 34.0, Color(0.92, 0.78, 0.52, 0.14 * fade_halo))
		canvas.draw_set_transform(tang_far + Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.34))
		canvas.draw_circle(Vector2.ZERO, lerpf(11.0, 6.5, walk_k), Color(0.08, 0.11, 0.15, 0.38))
		canvas.draw_set_transform(Vector2.ZERO)
		Act1Art.draw_npc(canvas, font, tang_far, "", Color("#7b8994"), Color("#1f1d1d"), {"height": tang_h, "ponytail": true})
		# 隔开十年的微细斜雨丝
		var rain_a: float = 0.12 + 0.24 * tang_walk_away_t
		for dr_i in 24:
			var df: float = float(dr_i)
			var r_prog: float = fposmod(elapsed * 195.0 + df * 37.0, 380.0)
			var rx: float = 496.0 + fmod(df * 53.0, 512.0) - r_prog * 0.16
			var ry: float = 80.0 + r_prog
			if ry + 14.0 <= 466.0 and rx >= 484.0:
				canvas.draw_line(Vector2(rx, ry), Vector2(rx - 3.0, ry + 14.0), Color(0.70, 0.82, 0.94, rain_a), 1.0)
		for rp_i in 4:
			var rpf: float = float(rp_i)
			var rpx: float = 670.0 + rpf * 34.0
			var rpy: float = 340.0 + float((rp_i * 23) % 86)
			var rp_rad: float = 3.0 + fposmod(elapsed * 11.0 + rpf * 4.5, 9.0)
			canvas.draw_set_transform(Vector2(rpx, rpy), 0.0, Vector2(1.0, 0.36))
			canvas.draw_arc(Vector2.ZERO, rp_rad, 0.0, TAU, 14, Color(0.74, 0.84, 0.94, rain_a * 0.85), 1.0)
			canvas.draw_set_transform(Vector2.ZERO)
	else:
		var halo_p: float = 0.16 + 0.06 * sin(elapsed * 2.2)
		canvas.draw_circle(Vector2(746.0, 286.0), 46.0, Color(0.96, 0.80, 0.50, halo_p))
		canvas.draw_circle(Vector2(746.0, 286.0), 26.0, Color(1.0, 0.90, 0.68, halo_p * 0.85))
		Act1Art.draw_npc(canvas, font, Vector2(746.0, 320.0), "", Color("#a8b8c4"), Color("#242120"), {"height": 84.0, "ponytail": true})

	# ------------------------------------------------------------------
	# 区 3: 雨夜旧屋、斜织夜雨窗与台灯卡座 (1040..1420)
	# ------------------------------------------------------------------
	canvas.draw_rect(Rect2(1040.0, 74.0, 380.0, 396.0), Color("#141c28"))
	# 暗夜雨窗与动态斜雨丝
	var rwin := Rect2(1078.0, 104.0, 152.0, 108.0)
	canvas.draw_rect(rwin, Color("#0c131d"))
	for ri in 16:
		var rf: float = float(ri)
		var prog: float = fposmod(elapsed * 155.0 + rf * 23.0, 96.0)
		var rx0: float = 1094.0 + fmod(rf * 27.0, 128.0) - prog * 0.18
		var ry0: float = 108.0 + prog
		if ry0 + 14.0 <= rwin.end.y and rx0 - 3.0 >= rwin.position.x:
			canvas.draw_line(Vector2(rx0, ry0), Vector2(rx0 - 3.2, ry0 + 13.0), Color(0.62, 0.78, 0.95, 0.34), 1.1)
	canvas.draw_rect(rwin, Color("#2c3540"), false, 2.6)
	canvas.draw_line(Vector2(1154.0, 104.0), Vector2(1154.0, 212.0), Color("#2c3540"), 2.0)
	canvas.draw_line(Vector2(1078.0, 158.0), Vector2(1230.0, 158.0), Color("#2c3540"), 1.8)

	# 书桌、暖黄台灯锥光与双卷轴发光卡座
	canvas.draw_rect(Rect2(1148.0, 294.0, 166.0, 64.0), Color("#4f3b2c"))
	canvas.draw_rect(Rect2(1148.0, 294.0, 166.0, 64.0), INK, false, 1.4)
	# 台灯
	canvas.draw_rect(Rect2(1284.0, 288.0, 18.0, 6.0), Color("#2d363b"))
	canvas.draw_line(Vector2(1293.0, 288.0), Vector2(1280.0, 240.0), Color("#6e5b3e"), 2.2)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1264.0, 242.0), Vector2(1288.0, 236.0), Vector2(1282.0, 248.0), Vector2(1258.0, 250.0),
	]), Color("#2e4d3e"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1260.0, 248.0),
		Vector2(1282.0, 248.0),
		Vector2(1296.0, 298.0),
		Vector2(1172.0, 298.0),
	]), Color(1.0, 0.84, 0.48, 0.22))

	# 老式磁带卡座：双卷轴与发光 VU 电平灯
	var deck := Rect2(1190.0, 266.0, 78.0, 34.0)
	canvas.draw_rect(deck, Color("#242c34"))
	canvas.draw_rect(deck, Color("#56636e"), false, 1.2)
	canvas.draw_rect(Rect2(1198.0, 273.0, 44.0, 18.0), Color("#12171c"))
	var reel_col: Color = GOLD if tape_rewound else Color("#9e927e")
	canvas.draw_circle(Vector2(1210.0, 282.0), 6.2, reel_col)
	canvas.draw_circle(Vector2(1230.0, 282.0), 6.2, reel_col)
	canvas.draw_circle(Vector2(1210.0, 282.0), 2.0, Color("#12171c"))
	canvas.draw_circle(Vector2(1230.0, 282.0), 2.0, Color("#12171c"))
	# 动态 VU 指示条
	var vu_w: float = 8.0 + 7.0 * (0.5 + 0.5 * sin(elapsed * 7.2))
	var vu_col: Color = GOLD if tape_rewound else Color("#6be088")
	canvas.draw_rect(Rect2(1246.0, 275.0, 16.0, 6.0), Color("#0d1216"))
	canvas.draw_rect(Rect2(1247.0, 276.0, vu_w, 4.0), vu_col)
	canvas.draw_circle(Vector2(1254.0, 288.0), 2.2, Color("#e87a5d"))

	# 贯穿三段记忆的柔金漂浮光尘
	for gm_i in 16:
		var gf: float = float(gm_i)
		var gx: float = 94.0 + gf * 84.0 + sin(elapsed * 0.85 + gf * 1.4) * 16.0
		var gy: float = 118.0 + float((gm_i * 47) % 290) + cos(elapsed * 0.95 + gf) * 10.0
		var ga: float = 0.16 + 0.14 * sin(elapsed * 1.8 + gf * 0.9)
		canvas.draw_circle(Vector2(gx, gy), 1.8, Color(GOLD, ga))

	_place_pill(canvas, font, placed, 1480.0, Vector2(360.0, 224.0), "傍晚教室 · 年少唐棠", GOLD, 11)
	_place_pill(canvas, font, placed, 1480.0, Vector2(746.0, 226.0), "土路路口 · 卡在喉咙的话" if not road_spoken else "未说出口的土路", GOLD if not road_spoken else PAPER, 11)
	_place_pill(canvas, font, placed, 1480.0, Vector2(1229.0, 236.0), "旧磁带卡座（倒带至 00:18）" if not tape_rewound else "醒来 · 老宅天花板裂纹", GOLD, 11)


# ==============================================================================
# AREA 4: 尾声老宅 · 假期最后夜电话/看手表 -> 清晨门槛别母 (960x540)
# ==============================================================================
static func draw_area_4_epilogue_home(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []
	var is_dawn: bool = bool(state.get("is_dawn", false))
	var mama_call_heard: bool = bool(state.get("mama_call_heard", false))
	var watch_decided: bool = bool(state.get("watch_decided", false))
	var mama_door_dark: bool = bool(state.get("mama_door_dark", false))
	var mama_waving: bool = bool(state.get("mama_waving", false))
	var bus_departing: bool = bool(state.get("bus_departing", false))
	var bus_drive_t: float = clampf(float(state.get("bus_drive_t", 0.0)), 0.0, 1.0)

	if not is_dawn:
		# 夜晚：暗色护墙板、深色木地板、门缝暖光呼吸与冷银月光束
		canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#0e141c"))
		canvas.draw_rect(Rect2(96.0, 56.0, 768.0, 152.0), Color("#232c38"))
		# 护墙腰板与竖框线
		canvas.draw_rect(Rect2(96.0, 208.0, 768.0, 48.0), Color("#1c232d"))
		canvas.draw_line(Vector2(96.0, 208.0), Vector2(864.0, 208.0), Color("#364252"), 1.5)
		for wx in range(136, 840, 76):
			canvas.draw_rect(Rect2(float(wx), 215.0, 52.0, 34.0), Color("#283240"), false, 1.0)
		# 深色地板与拼缝
		canvas.draw_rect(Rect2(96.0, 256.0, 768.0, 240.0), Color("#29211c"))
		var n_row: int = 0
		for py in range(286, 492, 32):
			var fy: float = float(py)
			canvas.draw_line(Vector2(96.0, fy), Vector2(864.0, fy), Color(0.08, 0.06, 0.05, 0.45), 1.3)
			var py0: float = fy - 32.0 if n_row > 0 else 256.0
			for jx in range(160 + (n_row % 3) * 48, 844, 136):
				canvas.draw_line(Vector2(float(jx), py0), Vector2(float(jx), fy), Color(0.09, 0.07, 0.06, 0.30), 1.0)
			n_row += 1

		# 天花板细裂纹
		canvas.draw_polyline(PackedVector2Array([
			Vector2(210.0, 62.0), Vector2(310.0, 86.0), Vector2(430.0, 94.0), Vector2(540.0, 130.0),
		]), Color("#56616e", 0.55), 1.4)

		# 西侧夜窗（微细夜雨痕 + 冷银月光斜洒与银色浮尘）
		var nwin := Rect2(128.0, 86.0, 96.0, 86.0)
		canvas.draw_rect(nwin, Color("#132033"))
		canvas.draw_circle(Vector2(198.0, 106.0), 9.0, Color(0.84, 0.92, 1.0, 0.65))
		for ri in 7:
			var rf: float = float(ri)
			var rp: float = fposmod(elapsed * 48.0 + rf * 17.0, 72.0)
			var rx: float = 138.0 + rf * 12.0 - rp * 0.10
			var ry: float = 90.0 + rp
			if ry + 9.0 <= nwin.end.y:
				canvas.draw_line(Vector2(rx, ry), Vector2(rx - 1.5, ry + 8.5), Color(0.68, 0.84, 0.98, 0.28), 1.0)
		canvas.draw_rect(nwin, Color("#2c343d"), false, 2.8)
		canvas.draw_line(Vector2(176.0, 86.0), Vector2(176.0, 172.0), Color("#2c343d"), 2.2)
		canvas.draw_line(Vector2(128.0, 129.0), Vector2(224.0, 129.0), Color("#2c343d"), 2.0)

		# 沙发与收拾好的行李包
		canvas.draw_rect(Rect2(190.0, 232.0, 130.0, 66.0), Color("#382e29"))
		canvas.draw_rect(Rect2(190.0, 232.0, 130.0, 66.0), INK, false, 1.3)
		canvas.draw_rect(Rect2(236.0, 240.0, 44.0, 32.0), Color("#63594e"))
		canvas.draw_line(Vector2(246.0, 240.0), Vector2(246.0, 272.0), Color("#3d352e"), 2.0)
		canvas.draw_line(Vector2(270.0, 240.0), Vector2(270.0, 272.0), Color("#3d352e"), 2.0)
		canvas.draw_rect(Rect2(236.0, 240.0, 44.0, 32.0), GOLD_DIM, false, 1.3)

		# 窗边冷银月光光柱与银尘
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(130.0, 172.0),
			Vector2(222.0, 172.0),
			Vector2(344.0, 424.0),
			Vector2(204.0, 424.0),
		]), Color(0.62, 0.78, 0.96, 0.15))
		for sm_i in 7:
			var sf: float = float(sm_i)
			var smx: float = 186.0 + sf * 19.0 + sin(elapsed * 1.3 + sf * 1.8) * 8.0
			var smy: float = 204.0 + sf * 29.0 + cos(elapsed * 1.1 + sf) * 7.0
			canvas.draw_circle(Vector2(smx, smy), 1.6, Color(0.82, 0.92, 1.0, 0.34 + 0.16 * sin(elapsed * 2.2 + sf)))

		# 妈妈半掩房门：未挂断时门缝呼吸琥珀暖光与地板溢光楔；挂断后暗熄
		var m_door := Rect2(710.0, 114.0, 76.0, 142.0)
		canvas.draw_rect(m_door, Color("#3a2e25"))
		if mama_door_dark:
			canvas.draw_rect(Rect2(712.0, 118.0, 6.0, 138.0), Color("#10151c"))
			canvas.draw_line(Vector2(718.0, 118.0), Vector2(718.0, 256.0), Color("#25303d", 0.42), 1.0)
		else:
			var slit_p: float = 0.72 + 0.24 * sin(elapsed * 2.2)
			canvas.draw_rect(Rect2(712.0, 118.0, 8.0, 138.0), Color(0.98, 0.78, 0.42, 0.72 * slit_p))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(712.0, 256.0),
				Vector2(724.0, 256.0),
				Vector2(746.0, 348.0),
				Vector2(648.0, 336.0),
			]), Color(0.98, 0.78, 0.42, 0.22 * slit_p))
		canvas.draw_rect(m_door, INK, false, 1.5)
		if not mama_call_heard and not mama_door_dark:
			var r_p: float = 0.5 + 0.5 * sin(elapsed * 4.2)
			canvas.draw_arc(Vector2(718.0, 194.0), 16.0 + r_p * 6.0, PI * 0.65, PI * 1.35, 12, Color(GOLD, 0.55), 1.5)

		canvas.draw_rect(Rect2(96.0, 56.0, 768.0, 440.0), INK, false, 2.0)

		_place_pill(canvas, font, placed, 960.0, Vector2(748.0, 92.0), "妈房门（门缝里的低语电话）" if not mama_call_heard else "妈妈睡下了", GOLD if not mama_call_heard else PAPER, 11)
		if mama_call_heard:
			_place_pill(canvas, font, placed, 960.0, Vector2(270.0, 340.0), "月光下掏出兜里的旧手表" if not watch_decided else "已把表放回兜里（准备明早出发）", GOLD, 11)
	else:
		# 次日清晨：层叠远瓦与滚涌淡金晨雾、院门瓦檐门槛、妈妈手里热鸡蛋蒸汽与巷尾中巴
		canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 124.0), Color("#627780"))
		canvas.draw_rect(Rect2(0.0, 124.0, 960.0, 66.0), Color("#9bb0b2"))
		# 远景老街双层瓦顶剪影 + 淡金晨雾飘带
		for ri in 10:
			var rx: float = 286.0 + float(ri) * 68.0
			var rh: float = 34.0 + float((ri * 17) % 26)
			canvas.draw_rect(Rect2(rx, 190.0 - rh, 56.0, rh), Color("#58676e", 0.78))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(rx - 4.0, 190.0 - rh), Vector2(rx + 28.0, 174.0 - rh), Vector2(rx + 60.0, 190.0 - rh),
			]), Color("#424e54", 0.82))
		for ri2 in 8:
			var rx2: float = 318.0 + float(ri2) * 80.0
			var rh2: float = 24.0 + float((ri2 * 13) % 20)
			canvas.draw_rect(Rect2(rx2, 190.0 - rh2, 58.0, rh2), Color("#465359"))
		for mi in 3:
			var mf: float = float(mi)
			var mx: float = 260.0 + fposmod(mf * 240.0 + elapsed * (9.0 + mf * 3.0), 760.0) - 80.0
			var my: float = 156.0 + mf * 14.0
			canvas.draw_rect(Rect2(mx, my, 240.0, 12.0), Color(0.98, 0.92, 0.76, 0.22))

		# 清晨巷道石板地
		canvas.draw_rect(Rect2(0.0, 190.0, 960.0, 350.0), Color("#a89b82"))
		for sy in range(218, 520, 42):
			canvas.draw_line(Vector2(284.0, float(sy)), Vector2(948.0, float(sy)), Color(0.28, 0.24, 0.18, 0.16), 1.3)
		# 温暖斜照晨光束
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(960.0, 40.0), Vector2(960.0, 360.0), Vector2(180.0, 490.0), Vector2(180.0, 220.0),
		]), Color(1.0, 0.90, 0.64, 0.18))

		# 左侧老宅院墙、青瓦屋檐与青石高门槛
		canvas.draw_rect(Rect2(72.0, 110.0, 210.0, 180.0), Color("#6e5f52"))
		for by in range(134, 276, 22):
			canvas.draw_line(Vector2(76.0, float(by)), Vector2(134.0, float(by)), Color("#574a3f", 0.45), 1.0)
			canvas.draw_line(Vector2(210.0, float(by)), Vector2(278.0, float(by)), Color("#574a3f", 0.45), 1.0)
		canvas.draw_rect(Rect2(64.0, 98.0, 226.0, 14.0), Color("#333b3f"))
		for tx in range(70, 286, 14):
			canvas.draw_arc(Vector2(float(tx), 112.0), 5.0, 0.0, PI, 6, Color("#242a2d"), 2.0)
		canvas.draw_rect(Rect2(72.0, 110.0, 210.0, 180.0), INK, false, 1.6)
		canvas.draw_rect(Rect2(138.0, 172.0, 66.0, 118.0), Color("#304538"))
		canvas.draw_rect(Rect2(138.0, 172.0, 66.0, 118.0), INK, false, 1.4)
		# 青石门槛石阶
		canvas.draw_rect(Rect2(132.0, 286.0, 78.0, 10.0), Color("#858075"))
		canvas.draw_rect(Rect2(132.0, 286.0, 78.0, 10.0), INK, false, 1.2)

		# 长影子倒向屋里 + 系着围裙的妈妈（未挥手时捧热鸡蛋布包；挥手告别时拉长清晨影并轻挥右手）
		if mama_waving:
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(214.0, 294.0), Vector2(246.0, 294.0), Vector2(98.0, 368.0), Vector2(58.0, 354.0),
			]), Color(0.22, 0.19, 0.16, 0.36))
			var wave_sw: float = sin(elapsed * 5.2) * 5.5
			canvas.draw_line(Vector2(158.0, 328.0), Vector2(126.0 + wave_sw * 0.4, 314.0), Color(0.22, 0.19, 0.16, 0.28), 6.0)
		else:
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(216.0, 294.0), Vector2(246.0, 294.0), Vector2(124.0, 342.0), Vector2(92.0, 332.0),
			]), Color(0.24, 0.21, 0.17, 0.34))
		Act1Art.draw_npc(canvas, font, Vector2(236.0, 294.0), "", Color("#7f584d"), Color("#9aa09c"), {"height": 84.0})
		# 浅棉布围裙
		canvas.draw_rect(Rect2(228.0, 254.0, 16.0, 27.0), Color("#ded7c8"))
		canvas.draw_line(Vector2(228.0, 256.0), Vector2(244.0, 256.0), Color("#b5ac9b"), 1.3)
		if mama_waving:
			var wave_ang: float = sin(elapsed * 5.2) * 0.36
			var sh_pt := Vector2(245.0, 248.0)
			var el_pt := Vector2(254.0, 236.0)
			var hd_pt: Vector2 = el_pt + Vector2(sin(wave_ang) * 7.0 + 3.0, -14.0 + absf(sin(wave_ang)) * 2.0)
			canvas.draw_line(sh_pt, el_pt, Color("#7f584d"), 4.2)
			canvas.draw_line(el_pt, hd_pt, Color("#7f584d"), 3.8)
			canvas.draw_circle(hd_pt, 3.2, SKIN)
			canvas.draw_arc(hd_pt, 7.5, -PI * 0.85, -PI * 0.15, 8, Color(GOLD, 0.42), 1.2)
		else:
			# 手帕包着的热鸡蛋 + 3 缕袅袅上升白蒸汽
			var egg_bag := Vector2(250.0, 254.0)
			canvas.draw_circle(egg_bag, 7.5, Color("#efe6cf"))
			canvas.draw_circle(egg_bag + Vector2(-2.0, 1.0), 4.2, Color("#f7f1e1"))
			canvas.draw_line(egg_bag + Vector2(-4.0, -5.0), egg_bag + Vector2(3.0, -8.0), Color("#b5483a"), 1.6)
			for si in 3:
				var sf: float = float(si)
				var rise: float = fposmod(elapsed * 16.0 + sf * 8.5, 24.0)
				var sx: float = egg_bag.x - 4.0 + sf * 4.0 + sin(elapsed * 3.0 + sf * 1.7) * 2.6
				var sy: float = egg_bag.y - 9.0 - rise
				var sa: float = (1.0 - rise / 24.0) * 0.62
				canvas.draw_circle(Vector2(sx, sy), 2.3 - rise * 0.05, Color(1.0, 1.0, 1.0, sa))

		# 巷尾久等的城乡中巴 (x=730..880 + bus_dx)：雨刮、线路牌「老镇 — 狼城」、雾灯束与尾气轻烟
		var bus_dx: float = (bus_drive_t * (0.4 + 0.6 * bus_drive_t)) * 185.0 if bus_departing else 0.0
		# 车尾轻烟团
		for ex_i in 3:
			var ef: float = float(ex_i)
			var ep: float = fposmod(elapsed * (28.0 if bus_departing else 20.0) + ef * 9.0, 26.0)
			var ex_pt := Vector2(726.0 + bus_dx - ep * 1.1, 321.0 - ep * 0.28 + sin(elapsed * 2.5 + ef) * 1.8)
			canvas.draw_circle(ex_pt, (3.6 if bus_departing else 3.2) + ep * 0.18, Color(0.86, 0.88, 0.88, (1.0 - ep / 26.0) * (0.46 if bus_departing else 0.34)))
		# 车头暖黄雾灯锥（启动时前灯明亮闪烁照出）
		var flare_a: float = (0.48 + 0.12 * sin(elapsed * 14.0)) if bus_departing else 0.26
		var cone_len: float = 112.0 if bus_departing else 78.0
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(878.0 + bus_dx, 308.0),
			Vector2(878.0 + bus_dx, 320.0),
			Vector2(878.0 + bus_dx + cone_len, 344.0),
			Vector2(878.0 + bus_dx + cone_len, 296.0),
		]), Color(1.0, 0.90, 0.56, flare_a))
		if bus_departing:
			canvas.draw_circle(Vector2(878.0 + bus_dx, 314.0), 16.0, Color(1.0, 0.94, 0.68, 0.34))
		# 车身与行李顶架
		var bus := Rect2(730.0 + bus_dx, 256.0, 148.0, 72.0)
		canvas.draw_line(Vector2(742.0 + bus_dx, 252.0), Vector2(854.0 + bus_dx, 252.0), Color("#30383d"), 2.0)
		canvas.draw_rect(bus, Color("#3a4e54"))
		canvas.draw_rect(Rect2(730.0 + bus_dx, 292.0, 148.0, 14.0), Color("#dfd7c5"))
		canvas.draw_rect(Rect2(730.0 + bus_dx, 306.0, 148.0, 7.0), Color("#b5483a"))
		# 车窗与前挡风雨刮器
		for wi in 3:
			var wx: float = 740.0 + bus_dx + float(wi) * 34.0
			canvas.draw_rect(Rect2(wx, 265.0, 26.0, 20.0), Color("#9cb6bf"))
			canvas.draw_rect(Rect2(wx, 265.0, 26.0, 20.0), INK, false, 1.0)
		var wsh := Rect2(842.0 + bus_dx, 263.0, 30.0, 23.0)
		canvas.draw_rect(wsh, Color("#add0db"))
		canvas.draw_line(Vector2(848.0 + bus_dx, 285.0), Vector2(855.0 + bus_dx, 270.0), Color("#1f262a"), 1.5)
		canvas.draw_line(Vector2(860.0 + bus_dx, 285.0), Vector2(867.0 + bus_dx, 270.0), Color("#1f262a"), 1.5)
		canvas.draw_rect(wsh, INK, false, 1.0)
		# 线路牌「老镇 — 狼城」
		var sign_r := Rect2(744.0 + bus_dx, 292.0, 78.0, 14.0)
		canvas.draw_rect(sign_r, Color("#f7f2e6"))
		canvas.draw_rect(sign_r, Color("#7a332b"), false, 1.0)
		if font != null:
			canvas.draw_string(font, Vector2(749.0 + bus_dx, 303.0), "老镇 — 狼城", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8a2c24"))
		# 雾灯头、后视镜与轮毂
		canvas.draw_rect(Rect2(873.0 + bus_dx, 310.0, 6.0, 8.0), Color("#fff2b8") if bus_departing else Color("#fae49c"))
		canvas.draw_line(Vector2(878.0 + bus_dx, 266.0), Vector2(884.0 + bus_dx, 274.0), Color("#20262a"), 1.8)
		canvas.draw_rect(bus, INK, false, 1.5)
		var bus_wrot: float = bus_dx * 0.11
		for bwx: float in PackedFloat32Array([762.0, 848.0]):
			var bwc := Vector2(bwx + bus_dx, 328.0)
			canvas.draw_circle(bwc, 12.0, Color("#181c20"))
			canvas.draw_circle(bwc, 6.0, Color("#9ba6ab"))
			if bus_departing:
				canvas.draw_line(bwc - Vector2(cos(bus_wrot), sin(bus_wrot)) * 5.0, bwc + Vector2(cos(bus_wrot), sin(bus_wrot)) * 5.0, Color("#495358"), 1.3)

		_place_pill(canvas, font, placed, 960.0, Vector2(236.0, 170.0), "门槛前的妈妈（挥手）" if mama_waving else "门槛前的妈妈（煮鸡蛋）", GOLD, 11)
		_place_pill(canvas, font, placed, 960.0, Vector2(802.0, 228.0), "去巷口上车回狼城 →", GOLD, 12)


# ==============================================================================
# AREA 5: 尾声 · 狼城罐头厂流水线 (E03: 锯齿天窗、计数器、贴标机械臂与凤梨罐头)
# ==============================================================================
static func draw_area_5_factory(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var placed: Array[Rect2] = []
	var can_steps: int = int(state.get("can_steps", 0))
	var neighbor_swapped: bool = bool(state.get("neighbor_swapped", true))
	var stamper_hit_t: float = clampf(float(state.get("stamper_hit_t", 0.0)), 0.0, 1.0)
	var e03_cinema_hold_t: float = clampf(float(state.get("e03_cinema_hold_t", 0.0)), 0.0, 1.0)

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#151b20"))
	# 厂房灰冷钢构墙面与水泥地坪
	canvas.draw_rect(Rect2(56.0, 56.0, 848.0, 200.0), Color("#252e35"))
	canvas.draw_rect(Rect2(56.0, 256.0, 848.0, 240.0), Color("#1e2429"))
	for gx: float in PackedFloat32Array([240.0, 480.0, 720.0]):
		canvas.draw_line(Vector2(gx, 56.0), Vector2(gx, 256.0), Color("#1b2227"), 3.0)

	# 锯齿形厂房天窗与冷青斜射天光束
	for si in 4:
		var sx: float = 96.0 + float(si) * 192.0
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sx, 108.0),
			Vector2(sx + 132.0, 62.0),
			Vector2(sx + 132.0, 108.0),
		]), Color("#1b2329"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sx + 132.0, 62.0),
			Vector2(sx + 184.0, 108.0),
			Vector2(sx + 132.0, 108.0),
		]), Color("#566f7d"))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sx + 132.0, 108.0),
			Vector2(sx + 184.0, 108.0),
			Vector2(sx + 244.0, 268.0),
			Vector2(sx + 174.0, 268.0),
		]), Color(0.66, 0.82, 0.90, 0.07))
	canvas.draw_line(Vector2(56.0, 108.0), Vector2(904.0, 108.0), Color("#171e23"), 3.2)

	# 悬吊工业日光灯管（带细微电流呼吸晕）
	for lx: float in PackedFloat32Array([156.0, 424.0, 692.0]):
		var hum: float = 0.88 + 0.12 * sin(elapsed * 14.0 + lx * 0.05)
		canvas.draw_line(Vector2(lx + 20.0, 108.0), Vector2(lx + 20.0, 128.0), Color("#38434a"), 1.4)
		canvas.draw_line(Vector2(lx + 112.0, 108.0), Vector2(lx + 112.0, 128.0), Color("#38434a"), 1.4)
		canvas.draw_rect(Rect2(lx, 126.0, 132.0, 6.0), Color("#46535c"))
		canvas.draw_rect(Rect2(lx + 6.0, 131.0, 120.0, 4.0), Color(0.88, 0.96, 1.0, 0.92 * hum))
		canvas.draw_rect(Rect2(lx - 8.0, 124.0, 148.0, 22.0), Color(0.72, 0.88, 0.96, 0.08 * hum))

	# 墙面电子班次计数器面板 (LINE 04 · 0286)
	var cnt_p := Rect2(198.0, 156.0, 168.0, 42.0)
	canvas.draw_rect(cnt_p, Color("#12181c"))
	canvas.draw_rect(cnt_p, Color("#495863"), false, 1.6)
	canvas.draw_circle(Vector2(210.0, 168.0), 2.8, Color("#6ef084"))
	if font != null:
		canvas.draw_string(font, Vector2(220.0, 172.0), "SHIFT COUNTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#8ea2ad"))
		canvas.draw_string(font, Vector2(212.0, 191.0), "LINE 04 · %04d" % (286 + can_steps), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD)

	# 右后方木托盘与凤梨纸箱垛
	canvas.draw_rect(Rect2(716.0, 266.0, 146.0, 12.0), Color("#6e563b"))
	for px_i in range(724, 856, 26):
		canvas.draw_rect(Rect2(float(px_i), 272.0, 12.0, 6.0), Color("#3c2e1f"))
	var boxes: Array = [
		Rect2(724.0, 228.0, 62.0, 38.0),
		Rect2(790.0, 228.0, 62.0, 38.0),
		Rect2(754.0, 192.0, 64.0, 36.0),
	]
	for b_item in boxes:
		var br: Rect2 = b_item as Rect2
		canvas.draw_rect(br, Color("#997b52"))
		canvas.draw_rect(Rect2(br.position.x, br.position.y + 15.0, br.size.x, 8.0), Color("#cfa03c", 0.78))
		canvas.draw_line(Vector2(br.get_center().x, br.position.y), Vector2(br.get_center().x, br.end.y), Color("#bca47e", 0.55), 2.0)
		canvas.draw_rect(br, INK, false, 1.2)

	# 邻近工位的人（换班后换成中年陌生人，工牌易主）
	var n_coat: Color = Color("#4a535c") if neighbor_swapped else Color("#526b6e")
	var n_hair: Color = Color("#3b3835") if neighbor_swapped else Color("#1f2226")
	Act1Art.draw_npc(canvas, font, Vector2(600.0, 272.0), "", n_coat, n_hair, {"height": 86.0})
	canvas.draw_rect(Rect2(578.0, 256.0, 44.0, 14.0), Color("#dfe4e6"))
	if font != null:
		canvas.draw_string(font, Vector2(582.0, 267.0), "工号 109" if neighbor_swapped else "工号 084", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)

	# 中央滚筒流水线传送带 (110..810, y=284..332)：动态人字纹履带 + 旋转辐条滚轮
	for leg_x: float in PackedFloat32Array([142.0, 356.0, 572.0, 778.0]):
		canvas.draw_rect(Rect2(leg_x, 332.0, 10.0, 38.0), Color("#2c353b"))
	var belt := Rect2(110.0, 284.0, 700.0, 48.0)
	canvas.draw_rect(belt, Color("#343e44"))
	canvas.draw_rect(Rect2(114.0, 290.0, 692.0, 36.0), Color("#283036"))

	# 动态人字纹履带肋条
	var tread_off: float = fposmod(elapsed * 42.0, 28.0)
	for ti in 26:
		var tx: float = 116.0 + float(ti) * 28.0 + tread_off
		if tx > 798.0:
			continue
		canvas.draw_line(Vector2(tx, 292.0), Vector2(tx + 7.0, 308.0), Color("#46535c", 0.68), 1.6)
		canvas.draw_line(Vector2(tx + 7.0, 308.0), Vector2(tx, 324.0), Color("#46535c", 0.68), 1.6)
	canvas.draw_rect(belt, INK, false, 1.8)

	# 两端与底部旋转滚轮（带转动辐条）
	var rot_a: float = elapsed * 3.8
	for rx: float in PackedFloat32Array([120.0, 290.0, 460.0, 630.0, 800.0]):
		var rc := Vector2(rx, 332.0 if (rx > 130.0 and rx < 790.0) else 308.0)
		var rr: float = 8.0 if (rx > 130.0 and rx < 790.0) else 15.0
		canvas.draw_circle(rc, rr, Color("#626f78"))
		canvas.draw_circle(rc, rr, INK, false, 1.3)
		for sp in 3:
			var sa: float = rot_a + float(sp) * (TAU / 3.0)
			canvas.draw_line(rc - Vector2(cos(sa), sin(sa)) * (rr - 2.0), rc + Vector2(cos(sa), sin(sa)) * (rr - 2.0), Color("#232a2e"), 1.4)

	# 流水线上滑过的圆柱立体高光凤梨罐头
	var scroll_off: float = fposmod(elapsed * 42.0, 44.0)
	for ci in 15:
		var cx: float = 124.0 + float(ci) * 44.0 + scroll_off
		if cx > 784.0:
			continue
		_draw_pineapple_can(canvas, Vector2(cx, 292.0), 22.0, 26.0, false)

	# 工位上方往复贴标机械臂与进度 LED (0..3)
	var arm_x: float = 360.0
	var hit_k: float = sin(stamper_hit_t * PI) if stamper_hit_t > 0.01 else 0.0
	var piston_dy: float = lerpf(4.5 + 4.5 * sin(elapsed * 3.6), 22.0, hit_k)
	canvas.draw_rect(Rect2(arm_x - 28.0, 198.0, 56.0, 30.0), Color("#37434a"))
	canvas.draw_rect(Rect2(arm_x - 28.0, 198.0, 56.0, 30.0), INK, false, 1.4)
	for li in 3:
		var lit: bool = li < can_steps
		var led_c := Vector2(arm_x - 14.0 + float(li) * 14.0, 213.0)
		if lit:
			canvas.draw_circle(led_c, 5.5, Color(0.42, 0.95, 0.52, 0.28))
		canvas.draw_circle(led_c, 3.2, Color("#6ef084") if lit else Color("#222a2e"))
	canvas.draw_rect(Rect2(arm_x - 4.0, 228.0, 8.0, 38.0 + piston_dy), Color("#9ba8b0"))
	var stamp_col: Color = Color("#cfa03c").lerp(Color("#fff2ba"), hit_k * 0.65)
	canvas.draw_rect(Rect2(arm_x - 14.0, 264.0 + piston_dy, 28.0, 8.0), stamp_col)
	canvas.draw_rect(Rect2(arm_x - 14.0, 264.0 + piston_dy, 28.0, 8.0), INK, false, 1.1)
	if hit_k > 0.30:
		var flash_a: float = clampf((hit_k - 0.30) / 0.70, 0.0, 1.0)
		var spark_c := Vector2(arm_x, 276.0 + piston_dy)
		canvas.draw_circle(spark_c, 16.0 * flash_a, Color(0.95, 0.98, 1.0, 0.28 * flash_a))
		canvas.draw_arc(spark_c, 10.0 + (1.0 - stamper_hit_t) * 18.0, 0.0, TAU, 16, Color("#fff3bd", 0.72 * flash_a), 1.6)
		for sp_i in 4:
			var sp_ang: float = -PI * 0.25 + float(sp_i) * (PI * 0.5)
			canvas.draw_line(
				spark_c + Vector2(cos(sp_ang), sin(sp_ang)) * 5.0,
				spark_c + Vector2(cos(sp_ang), sin(sp_ang)) * (13.0 + 7.0 * flash_a),
				Color("#ffffff", 0.85 * flash_a),
				1.5
			)

	# 右侧退回筐里歪斜瘪角的过期凤梨罐头小山
	var bin := Rect2(746.0, 356.0, 118.0, 88.0)
	for pi in 10:
		var col_i: int = pi % 4
		var row_i: int = pi / 4
		var px: float = 758.0 + float(col_i) * 24.0 + float(row_i % 2) * 5.0
		var py: float = 348.0 - float(row_i) * 17.0
		var tilt: float = -0.18 + float((pi * 7) % 5) * 0.09
		canvas.draw_set_transform(Vector2(px + 10.0, py + 11.0), tilt, Vector2.ONE)
		_draw_pineapple_can(canvas, Vector2(-10.0, -11.0), 20.0, 22.0, true)
		canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_rect(bin, Color("#333a40"))
	for bx_l in range(758, 858, 16):
		canvas.draw_line(Vector2(float(bx_l), 362.0), Vector2(float(bx_l), 438.0), Color("#23292e"), 1.6)
	canvas.draw_rect(bin, INK, false, 1.6)

	if e03_cinema_hold_t > 0.01:
		canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color(0.05, 0.07, 0.09, 0.38 * e03_cinema_hold_t))
		canvas.draw_rect(Rect2(0.0, 56.0, 960.0, 54.0), Color(0.02, 0.03, 0.04, 0.24 * e03_cinema_hold_t))
		canvas.draw_rect(Rect2(0.0, 420.0, 960.0, 120.0), Color(0.02, 0.03, 0.04, 0.28 * e03_cinema_hold_t))
		canvas.draw_rect(Rect2(110.0, 282.0, 700.0, 52.0), Color(0.96, 0.84, 0.42, 0.06 * e03_cinema_hold_t))

	_place_pill(canvas, font, placed, 960.0, Vector2(360.0, 236.0), "流水线工位（贴标装箱 %d/3）" % can_steps, GOLD, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(600.0, 152.0), "隔壁工位（换了工牌的陌生人）" if neighbor_swapped else "隔壁工位", PAPER, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(805.0, 304.0), "退回的过期凤梨罐头", Color("#e8c374"), 11)


static func _draw_pineapple_can(canvas: CanvasItem, pos: Vector2, w: float, h: float, dented: bool) -> void:
	var r := Rect2(pos.x, pos.y, w, h)
	canvas.draw_rect(r, Color("#9aa4a9") if dented else Color("#b6c1c7"))
	canvas.draw_rect(Rect2(pos.x + w * 0.68, pos.y, w * 0.32, h), Color("#7b858a", 0.65))
	canvas.draw_rect(Rect2(pos.x + w * 0.18, pos.y, 3.0, h), Color(1.0, 1.0, 1.0, 0.48))
	var band_y: float = pos.y + h * 0.25
	var band_h: float = h * 0.46
	canvas.draw_rect(Rect2(pos.x, band_y, w, band_h), Color("#bf9032") if dented else Color("#e0ab38"))
	canvas.draw_circle(Vector2(pos.x + w * 0.5, band_y + band_h * 0.5), 3.0, Color("#b86b28"))
	if dented:
		canvas.draw_line(Vector2(pos.x + 2.0, pos.y + h * 0.55), Vector2(pos.x + w - 3.0, pos.y + h * 0.42), Color("#464d52", 0.65), 1.3)
	canvas.draw_line(Vector2(pos.x, pos.y + 1.5), Vector2(pos.x + w, pos.y + 1.5), Color("#e6eef2", 0.8), 1.4)
	canvas.draw_rect(r, INK, false, 1.0)


# ==============================================================================
# 梦境柔焦记忆边框（呼吸暗角 + 双线胶片框 + UiChrome 四角折花）
# ==============================================================================
static func draw_dream_framing(canvas: CanvasItem, font: Font, elapsed: float, road_spoken: bool, tape_rewound: bool) -> void:
	var breath: float = 0.5 + 0.5 * sin(elapsed * 1.6)
	# 柔和呼吸暗角
	var vig_a: float = 0.18 + 0.08 * breath
	canvas.draw_rect(Rect2(0.0, 44.0, 42.0, 458.0), Color(0.03, 0.05, 0.09, vig_a))
	canvas.draw_rect(Rect2(918.0, 44.0, 42.0, 458.0), Color(0.03, 0.05, 0.09, vig_a))
	canvas.draw_rect(Rect2(42.0, 44.0, 876.0, 18.0), Color(0.03, 0.05, 0.09, vig_a * 0.85))
	canvas.draw_rect(Rect2(42.0, 484.0, 876.0, 18.0), Color(0.03, 0.05, 0.09, vig_a * 0.85))

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 44.0), Color(0.04, 0.06, 0.10, 0.92))
	canvas.draw_rect(Rect2(0.0, 502.0, 960.0, 38.0), Color(0.04, 0.06, 0.10, 0.78))

	# 胶片双线细框与四角花饰
	var outer := Rect2(14.0, 48.0, 932.0, 452.0)
	var inner := Rect2(19.0, 53.0, 922.0, 442.0)
	var pulse: float = 0.28 + 0.12 * sin(elapsed * 1.9)
	canvas.draw_rect(outer, Color(0.75, 0.85, 0.95, pulse), false, 1.4)
	canvas.draw_rect(inner, Color(GOLD_DIM, 0.24 + 0.08 * breath), false, 1.0)
	for fy in range(72, 486, 36):
		canvas.draw_rect(Rect2(5.0, float(fy), 5.0, 8.0), Color(GOLD_DIM, 0.20))
		canvas.draw_rect(Rect2(950.0, float(fy), 5.0, 8.0), Color(GOLD_DIM, 0.20))
	UiChrome.draw_corner_flourishes(canvas, outer, Color(GOLD, 0.68 + 0.20 * breath), 12.0, 1.8)

	var tag: String = "第三幕 · 吴长庚的梦"
	if tape_rewound:
		tag += " · 00:18 留言已找回"
	elif road_spoken:
		tag += " · 去前方卡座倒带寻找 00:18"
	if font != null:
		canvas.draw_string(font, Vector2(28.0, 30.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 700.0, 15, GOLD)


# ==============================================================================
# 叙事特写画中画 (PIP Cut-In Cards · 7 幕关键动作定格)
# ==============================================================================
static func draw_act3_pip(canvas: CanvasItem, font: Font, mode: String, open_t: float, elapsed: float) -> void:
	if mode.is_empty() or open_t <= 0.01:
		return
	var caption: String = ""
	var accent: Color = GOLD
	match mode:
		"wu_freeze":
			caption = "旧报纸上的螺丝刀 · 吴叔僵住"
			accent = GOLD
		"wu_hands":
			caption = "洗不掉机油的指甲 · 半杯凉水"
			accent = Color("#8fb2c9")
		"lock_tape":
			caption = "「给阿棠」· 锁进柜台底抽屉"
			accent = GOLD
		"mama_phone":
			caption = "虚掩的木门 · 门缝低语"
			accent = Color("#e8b668")
		"mama_eggs":
			caption = "布包里的温热煮鸡蛋"
			accent = Color("#ebd29d")
		"pineapple_cans":
			caption = "过期凤梨罐头 · 哗啦倒进桶"
			accent = Color("#e8be5a")
		"badge_109":
			caption = "工号 109 · 换了名字的工牌"
			accent = Color("#9bb3bf")
		_:
			return

	var k: float = UiChrome.ease_out_cubic(clampf(open_t, 0.0, 1.0))
	var alpha: float = clampf(0.25 + 0.75 * k, 0.0, 1.0)
	var inner: Rect2 = UiChrome.draw_pip_frame(canvas, font, Rect2(582.0, 60.0, 330.0, 154.0), caption, accent, open_t, elapsed)
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var iw: float = inner.size.x
	var ih: float = inner.size.y

	match mode:
		"wu_freeze":
			canvas.draw_rect(inner, Color("#332922", alpha))
			# 摊开的旧报纸
			var paper := Rect2(x0 + 12.0, y0 + 22.0, 174.0, 82.0)
			canvas.draw_rect(paper, Color("#d4c9b0", alpha))
			canvas.draw_rect(Rect2(paper.position.x + 8.0, paper.position.y + 8.0, 74.0, 8.0), Color("#46423c", 0.55 * alpha))
			for li in 5:
				var ly: float = paper.position.y + 24.0 + float(li) * 10.0
				canvas.draw_line(Vector2(paper.position.x + 8.0, ly), Vector2(paper.position.x + 80.0, ly), Color("#635e54", 0.40 * alpha), 1.3)
				canvas.draw_line(Vector2(paper.position.x + 92.0, ly), Vector2(paper.end.x - 10.0, ly), Color("#635e54", 0.40 * alpha), 1.3)
			canvas.draw_rect(paper, Color(INK, alpha), false, 1.1)
			# 轻轻滚过的螺丝刀
			var roll_y: float = y0 + 70.0 + sin(elapsed * 2.8) * 1.4 + (1.0 - k) * -4.0
			canvas.draw_line(Vector2(x0 + 30.0, roll_y + 4.0), Vector2(x0 + 150.0, roll_y + 2.0), Color(0.10, 0.08, 0.06, 0.35 * alpha), 4.0)
			canvas.draw_rect(Rect2(x0 + 28.0, roll_y - 5.0, 44.0, 10.0), Color("#a84538", alpha))
			canvas.draw_rect(Rect2(x0 + 32.0, roll_y - 3.5, 36.0, 2.5), Color("#e68c7d", 0.65 * alpha))
			canvas.draw_line(Vector2(x0 + 72.0, roll_y), Vector2(x0 + 148.0, roll_y - 2.0), Color("#cfd8dc", alpha), 3.0)
			canvas.draw_rect(Rect2(x0 + 148.0, roll_y - 3.5, 8.0, 3.0), Color("#909ca3", alpha))
			canvas.draw_arc(Vector2(x0 + 48.0, roll_y), 13.0, -PI * 0.72, -PI * 0.25, 8, Color(GOLD, 0.45 * alpha), 1.2)
			# 右侧吴叔带油渍的手指轻推厚镜片
			var gl_x: float = x0 + 206.0
			var gl_y: float = y0 + 26.0 - k * 3.0
			canvas.draw_rect(Rect2(gl_x, gl_y, 38.0, 24.0), Color(0.74, 0.88, 0.94, 0.36 * alpha))
			canvas.draw_rect(Rect2(gl_x + 48.0, gl_y, 38.0, 24.0), Color(0.74, 0.88, 0.94, 0.36 * alpha))
			canvas.draw_line(Vector2(gl_x + 38.0, gl_y + 9.0), Vector2(gl_x + 48.0, gl_y + 9.0), Color("#1d2024", alpha), 2.5)
			canvas.draw_rect(Rect2(gl_x, gl_y, 38.0, 24.0), Color("#1d2024", alpha), false, 2.6)
			canvas.draw_rect(Rect2(gl_x + 48.0, gl_y, 38.0, 24.0), Color("#1d2024", alpha), false, 2.6)
			canvas.draw_line(Vector2(gl_x + 7.0, gl_y + 18.0), Vector2(gl_x + 19.0, gl_y + 5.0), Color(1.0, 1.0, 1.0, 0.55 * alpha), 1.6)
			# 带机油渍的手背与手指推镜框
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x0 + 238.0, y0 + 104.0), Vector2(x0 + 276.0, y0 + 104.0),
				Vector2(x0 + 266.0, y0 + 62.0), Vector2(x0 + 242.0, y0 + 64.0),
			]), Color(SKIN, alpha))
			canvas.draw_line(Vector2(x0 + 246.0, y0 + 64.0), Vector2(gl_x + 44.0, gl_y + 15.0), Color(SKIN, alpha), 6.0)
			canvas.draw_circle(Vector2(gl_x + 44.0, gl_y + 15.0), 3.4, Color("#3a3632", 0.78 * alpha))
			canvas.draw_circle(Vector2(x0 + 258.0, y0 + 78.0), 4.0, Color("#2f2c29", 0.52 * alpha))

		"wu_hands":
			canvas.draw_rect(inner, Color("#242b31", alpha))
			# 左半：旧蓝裤缝后藏着的带机油黑指甲手
			canvas.draw_rect(Rect2(x0 + 8.0, y0 + 6.0, 158.0, ih - 12.0), Color("#364252", alpha))
			canvas.draw_line(Vector2(x0 + 78.0, y0 + 8.0), Vector2(x0 + 70.0, y0 + ih - 8.0), Color("#232c38", alpha), 2.4)
			for st_i in 6:
				canvas.draw_line(Vector2(x0 + 74.0, y0 + 16.0 + float(st_i) * 14.0), Vector2(x0 + 73.0, y0 + 22.0 + float(st_i) * 14.0), Color("#7d8ea1", 0.45 * alpha), 1.1)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x0 + 76.0, y0 + 36.0), Vector2(x0 + 132.0, y0 + 44.0),
				Vector2(x0 + 136.0, y0 + 88.0), Vector2(x0 + 78.0, y0 + 86.0),
			]), Color(SKIN, alpha))
			for fi in 4:
				var fy: float = y0 + 48.0 + float(fi) * 9.5
				canvas.draw_line(Vector2(x0 + 102.0, fy), Vector2(x0 + 138.0, fy + 2.0), Color(SKIN, alpha), 5.6)
				canvas.draw_circle(Vector2(x0 + 137.0, fy + 2.0), 2.8, Color("#23201e", 0.88 * alpha))
				canvas.draw_line(Vector2(x0 + 114.0, fy - 1.0), Vector2(x0 + 114.0, fy + 2.5), Color("#473d36", 0.65 * alpha), 1.1)
			# 右半：洗得发亮的半杯凉水
			canvas.draw_rect(Rect2(x0 + 178.0, y0 + 82.0, 126.0, 28.0), Color("#594433", alpha))
			var gx: float = x0 + 220.0
			var gy: float = y0 + 24.0
			var glass := Rect2(gx, gy, 44.0, 62.0)
			canvas.draw_rect(glass, Color(0.84, 0.95, 0.99, 0.36 * alpha))
			canvas.draw_rect(Rect2(gx + 2.0, gy + 28.0, 40.0, 32.0), Color(0.56, 0.84, 0.96, 0.56 * alpha))
			canvas.draw_line(Vector2(gx + 2.0, gy + 28.0), Vector2(gx + 42.0, gy + 28.0), Color(0.94, 0.99, 1.0, 0.88 * alpha), 1.4)
			canvas.draw_line(Vector2(gx + 7.0, gy + 5.0), Vector2(gx + 7.0, gy + 56.0), Color(1.0, 1.0, 1.0, 0.78 * alpha), 2.0)
			canvas.draw_line(Vector2(gx + 36.0, gy + 12.0), Vector2(gx + 36.0, gy + 52.0), Color(1.0, 1.0, 1.0, 0.32 * alpha), 1.1)
			canvas.draw_rect(glass, Color("#98b9c7", alpha), false, 1.4)

		"lock_tape":
			canvas.draw_rect(inner, Color("#2b241e", alpha))
			# 蓝布袖擦净的白脊磁带
			var sleeve := PackedVector2Array([
				Vector2(x0 + 8.0, y0 + 84.0), Vector2(x0 + 68.0, y0 + 54.0),
				Vector2(x0 + 96.0, y0 + 88.0), Vector2(x0 + 26.0, y0 + 112.0),
			])
			canvas.draw_colored_polygon(sleeve, Color("#495878", alpha))
			var tape_r := Rect2(x0 + 48.0, y0 + 22.0, 96.0, 56.0)
			canvas.draw_rect(tape_r, Color("#242a30", alpha))
			canvas.draw_rect(Rect2(tape_r.position.x + 8.0, tape_r.position.y + 8.0, 80.0, 20.0), Color("#f4ede0", alpha))
			if font != null:
				canvas.draw_string(font, Vector2(tape_r.position.x + 14.0, tape_r.position.y + 22.0), "给阿棠", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#28558a", alpha))
			canvas.draw_circle(Vector2(tape_r.position.x + 34.0, tape_r.position.y + 42.0), 7.0, Color("#b8b2a6", alpha))
			canvas.draw_circle(Vector2(tape_r.position.x + 62.0, tape_r.position.y + 42.0), 7.0, Color("#b8b2a6", alpha))
			canvas.draw_rect(tape_r, Color(GOLD_DIM, alpha), false, 1.2)
			# 右侧柜台底抽屉与转动的铜钥匙
			var drw := Rect2(x0 + 174.0, y0 + 24.0, 128.0, 74.0)
			canvas.draw_rect(drw, Color("#56402f", alpha))
			canvas.draw_rect(drw.grow(-6.0), Color("#443123", alpha))
			canvas.draw_rect(drw, Color(INK, alpha), false, 1.5)
			var lock_c := drw.get_center()
			canvas.draw_circle(lock_c, 13.0, Color(GOLD, alpha))
			canvas.draw_circle(lock_c, 9.5, Color("#291e16", alpha))
			var key_ang: float = lerpf(-0.55, 0.42, k) + sin(elapsed * 2.0) * 0.04
			canvas.draw_set_transform(lock_c, key_ang, Vector2.ONE)
			canvas.draw_rect(Rect2(-2.5, -14.0, 5.0, 24.0), Color(UiChrome.GOLD_BRIGHT, alpha))
			canvas.draw_circle(Vector2(0.0, 14.0), 7.5, Color(GOLD, alpha))
			canvas.draw_circle(Vector2(0.0, 14.0), 3.0, Color("#291e16", alpha))
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_arc(lock_c, 22.0, -0.7, 0.6, 10, Color(UiChrome.GOLD_BRIGHT, 0.55 * alpha), 1.3)

		"mama_phone":
			canvas.draw_rect(inner, Color("#0b1017", alpha))
			# 门框与深暗走廊两侧墙
			canvas.draw_rect(Rect2(x0 + 12.0, y0 + 6.0, 114.0, ih - 12.0), Color("#202731", alpha))
			canvas.draw_rect(Rect2(x0 + 148.0, y0 + 6.0, 156.0, ih - 12.0), Color("#342820", alpha))
			# 门缝垂直琥珀暖光
			var sp_p: float = 0.78 + 0.22 * sin(elapsed * 3.2)
			var slit_r := Rect2(x0 + 132.0, y0 + 6.0, 14.0, ih - 12.0)
			canvas.draw_rect(slit_r, Color(1.0, 0.80, 0.42, 0.88 * sp_p * alpha))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x0 + 132.0, y0 + ih - 6.0), Vector2(x0 + 146.0, y0 + ih - 6.0),
				Vector2(x0 + 126.0, y0 + ih), Vector2(x0 + 82.0, y0 + ih),
			]), Color(1.0, 0.78, 0.40, 0.28 * alpha))
			# 门内持话筒剪影
			canvas.draw_circle(Vector2(x0 + 141.0, y0 + 46.0), 5.5, Color("#241b15", 0.65 * alpha))
			canvas.draw_arc(Vector2(x0 + 139.0, y0 + 58.0), 9.0, -PI * 0.4, PI * 0.4, 8, Color("#241b15", 0.72 * alpha), 3.0)
			# 温柔微弱的电话低语声波弧
			for wi in 3:
				var wf: float = float(wi)
				var rad: float = 20.0 + wf * 14.0 + fmod(elapsed * 14.0, 10.0)
				var wa: float = clampf((1.0 - wf * 0.28) * 0.65 * alpha, 0.0, 1.0)
				canvas.draw_arc(Vector2(x0 + 132.0, y0 + 56.0), rad, PI * 0.72, PI * 1.28, 12, Color(UiChrome.GOLD_BRIGHT, wa), 1.5)

		"mama_eggs":
			canvas.draw_rect(inner, Color("#2b251f", alpha))
			# 背包帆布角与敞开侧袋
			canvas.draw_rect(Rect2(x0 + 162.0, y0 + 22.0, 136.0, 88.0), Color("#574f43", alpha))
			canvas.draw_rect(Rect2(x0 + 170.0, y0 + 46.0, 118.0, 60.0), Color("#463f35", alpha))
			canvas.draw_line(Vector2(x0 + 170.0, y0 + 46.0), Vector2(x0 + 288.0, y0 + 46.0), Color("#b09a78", alpha), 2.0)
			# 浅色布巾包着的热煮鸡蛋
			var cloth_c := Vector2(x0 + 178.0, y0 + 62.0)
			canvas.draw_circle(cloth_c, 28.0, Color("#ebe2ce", alpha))
			canvas.draw_circle(cloth_c + Vector2(12.0, -4.0), 22.0, Color("#f4ecda", alpha))
			canvas.draw_line(cloth_c + Vector2(-18.0, -10.0), cloth_c + Vector2(22.0, -14.0), Color("#b5483a", 0.75 * alpha), 2.0)
			# 露出半截的温热鸡蛋
			canvas.draw_circle(cloth_c + Vector2(6.0, -14.0), 10.0, Color("#faf4e6", alpha))
			canvas.draw_circle(cloth_c + Vector2(20.0, -10.0), 9.5, Color("#f2ead7", alpha))
			# 妈妈粗糙温暖的双手把布包塞进口袋
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x0 + 16.0, y0 + 78.0), Vector2(x0 + 148.0, y0 + 64.0),
				Vector2(x0 + 152.0, y0 + 88.0), Vector2(x0 + 24.0, y0 + 104.0),
			]), Color("#cca684", alpha))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x0 + 36.0, y0 + 38.0), Vector2(x0 + 150.0, y0 + 46.0),
				Vector2(x0 + 148.0, y0 + 62.0), Vector2(x0 + 38.0, y0 + 56.0),
			]), Color("#cfa886", alpha))
			# 上升白蒸汽
			for si in 4:
				var sf: float = float(si)
				var rise: float = fposmod(elapsed * 18.0 + sf * 7.5, 28.0)
				var sx: float = cloth_c.x - 4.0 + sf * 10.0 + sin(elapsed * 2.8 + sf) * 3.0
				var sy: float = cloth_c.y - 24.0 - rise
				var sa: float = (1.0 - rise / 28.0) * 0.65 * alpha
				canvas.draw_circle(Vector2(sx, sy), 2.8 - rise * 0.06, Color(1.0, 1.0, 1.0, sa))

		"pineapple_cans":
			canvas.draw_rect(inner, Color("#1c2329", alpha))
			# 铁皮回收桶
			var bin_r := Rect2(x0 + 102.0, y0 + 48.0, 178.0, 64.0)
			canvas.draw_rect(bin_r, Color("#374047", alpha))
			for bi in 6:
				var bx: float = bin_r.position.x + 18.0 + float(bi) * 28.0
				canvas.draw_line(Vector2(bx, bin_r.position.y + 6.0), Vector2(bx, bin_r.end.y - 4.0), Color("#252c31", alpha), 2.0)
			canvas.draw_rect(Rect2(bin_r.position.x - 4.0, bin_r.position.y - 4.0, bin_r.size.x + 8.0, 8.0), Color("#626e78", alpha))
			canvas.draw_rect(bin_r, Color(INK, alpha), false, 1.5)
			# 倾倒坠落中的鲜黄标签凤梨罐头 + 咣当声波弧
			var can_specs: Array = [
				[Vector2(x0 + 82.0, y0 + 26.0), -0.45],
				[Vector2(x0 + 146.0, y0 + 22.0), 0.38],
				[Vector2(x0 + 194.0, y0 + 34.0), -0.24],
				[Vector2(x0 + 128.0, y0 + 54.0), 0.18],
				[Vector2(x0 + 228.0, y0 + 52.0), -0.35],
			]
			for ci in can_specs.size():
				var sp: Array = can_specs[ci] as Array
				var cp: Vector2 = sp[0] as Vector2
				var ang: float = float(sp[1]) + sin(elapsed * 4.5 + float(ci)) * 0.06
				var fall_dy: float = (1.0 - k) * -10.0
				canvas.draw_set_transform(cp + Vector2(0.0, fall_dy), ang, Vector2.ONE)
				_draw_pineapple_can(canvas, Vector2(-13.0, -16.0), 26.0, 32.0, ci >= 3)
				canvas.draw_set_transform(Vector2.ZERO)
			for ki in 2:
				var kf: float = float(ki)
				var kr: float = 16.0 + fmod(elapsed * 24.0 + kf * 11.0, 18.0)
				canvas.draw_arc(Vector2(x0 + 174.0, y0 + 44.0), kr, -PI * 0.85, -PI * 0.15, 10, Color(UiChrome.GOLD_BRIGHT, 0.72 * alpha), 1.6)

		"badge_109":
			canvas.draw_rect(inner, Color("#1e262c", alpha))
			if font != null:
				canvas.draw_string(font, Vector2(x0 + 14.0, y0 + 22.0), "LINE 04", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#566873", alpha))
			# 旧工牌虚影 (084)
			canvas.draw_rect(Rect2(x0 + 62.0, y0 + 38.0, 68.0, 62.0), Color("#2c353c", 0.55 * alpha))
			if font != null:
				canvas.draw_string(font, Vector2(x0 + 74.0, y0 + 82.0), "084", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#6a7a85", 0.55 * alpha))
			# 悬挂轻晃的塑料新工牌 (工号 109)
			var piv := Vector2(x0 + iw * 0.54, y0 + 4.0)
			var sw: float = sin(elapsed * 2.4) * 0.10
			canvas.draw_set_transform(piv, sw, Vector2.ONE)
			canvas.draw_line(Vector2(-10.0, 0.0), Vector2(0.0, 26.0), Color("#2c4c63", alpha), 3.4)
			canvas.draw_line(Vector2(10.0, 0.0), Vector2(0.0, 26.0), Color("#2c4c63", alpha), 3.4)
			canvas.draw_rect(Rect2(-5.0, 24.0, 10.0, 7.0), Color("#b9c4ca", alpha))
			var card := Rect2(-44.0, 31.0, 88.0, 72.0)
			canvas.draw_rect(card, Color("#e8ecef", alpha))
			canvas.draw_rect(Rect2(card.position.x, card.position.y, card.size.x, 16.0), Color("#325870", alpha))
			canvas.draw_rect(Rect2(-34.0, 52.0, 22.0, 26.0), Color("#909ea6", alpha))
			canvas.draw_circle(Vector2(-23.0, 61.0), 5.0, Color("#49555e", alpha))
			canvas.draw_rect(Rect2(-30.0, 67.0, 14.0, 9.0), Color("#49555e", alpha))
			if font != null:
				canvas.draw_string(font, Vector2(-6.0, 64.0), "工号", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#56636b", alpha))
				canvas.draw_string(font, Vector2(-6.0, 81.0), "109", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, alpha))
			canvas.draw_line(Vector2(-34.0, 91.0), Vector2(34.0, 91.0), Color("#8a98a1", alpha), 2.0)
			canvas.draw_rect(card, Color(INK, alpha), false, 1.4)
			canvas.draw_set_transform(Vector2.ZERO)
