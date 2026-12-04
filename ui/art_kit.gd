extends RefCounted

## 全剧统一高精手绘感程序化 2.5D 美术引擎（零外部图片依赖，Godot 4.4+ 兼容）。
## 统一画风：「温润水彩胶片 × 怀旧东方小镇插画」
## - 告别抽象火柴人/色块矩形：真实头肩颈手脚比例、立体布料褶皱与高光暗部、眼神高光与自然眨眼、
##   多层次发丝/刘海/马尾物理摆动、屋瓦/灰泥墙/木地板纹理、云层/树冠光影层次与星露谷式头顶情绪气泡。

const INK := Color("#1f1c1e")
const INK_SOFT := Color("#332d30")
const SKIN := Color("#e8c39e")
const SKIN_SHADE := Color("#cfa078")
const SKIN_BLUSH := Color("#de8a78")
const PAPER := Color("#f3e8d4")
const GOLD := Color("#ebc386")
const GOLD_DIM := Color("#a98d63")


# ==============================================================================
# 1. 通用质感与光影原语（渐变、柔光、云朵、瓦顶、灰泥墙、木地板、青石板、层次树冠）
# ==============================================================================
static func draw_v_gradient(canvas: CanvasItem, rect: Rect2, top_col: Color, bot_col: Color, steps: int = 12) -> void:
	var n: int = maxi(2, steps)
	var bh: float = rect.size.y / float(n)
	for i in n:
		var t: float = float(i) / float(n - 1)
		canvas.draw_rect(Rect2(rect.position.x, rect.position.y + float(i) * bh, rect.size.x, bh + 0.9), top_col.lerp(bot_col, t))


static func draw_soft_glow(canvas: CanvasItem, center: Vector2, radius: float, col: Color, max_alpha: float = 0.25, rings: int = 6) -> void:
	var n: int = maxi(2, rings)
	for i in range(n, 0, -1):
		var frac: float = float(i) / float(n)
		var a: float = max_alpha * (1.0 - frac * 0.78) * (1.0 / float(n)) * 2.4
		canvas.draw_circle(center, radius * frac, Color(col.r, col.g, col.b, clampf(a, 0.0, 0.85)))


static func draw_shadow_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.28) -> void:
	if rx <= 0.1 or ry <= 0.1:
		return
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, ry / rx))
	canvas.draw_circle(Vector2.ZERO, rx * 1.18, Color(0.08, 0.07, 0.10, alpha * 0.45))
	canvas.draw_circle(Vector2.ZERO, rx, Color(0.08, 0.07, 0.10, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_cloud_cluster(canvas: CanvasItem, center: Vector2, sc: float, lit_col: Color, shade_col: Color, alpha: float = 0.72) -> void:
	# 柔和一体化手绘云团轮廓（单多边形平底云 + 底部淡影 + 顶缘暖光，彻底告别重叠半透明圆圈印）
	var pts := PackedVector2Array([
		center + Vector2(-46.0, 10.0) * sc,
		center + Vector2(-44.0, 2.0) * sc,
		center + Vector2(-34.0, -5.0) * sc,
		center + Vector2(-24.0, -4.0) * sc,
		center + Vector2(-15.0, -15.0) * sc,
		center + Vector2(0.0, -18.0) * sc,
		center + Vector2(14.0, -12.0) * sc,
		center + Vector2(24.0, -13.0) * sc,
		center + Vector2(36.0, -4.0) * sc,
		center + Vector2(46.0, 4.0) * sc,
		center + Vector2(45.0, 10.0) * sc,
	])
	var sh_pts := PackedVector2Array([
		center + Vector2(-45.0, 10.5) * sc,
		center + Vector2(-42.0, 4.5) * sc,
		center + Vector2(-18.0, 4.0) * sc,
		center + Vector2(18.0, 4.5) * sc,
		center + Vector2(44.0, 5.5) * sc,
		center + Vector2(45.0, 10.5) * sc,
	])
	canvas.draw_colored_polygon(pts, Color(lit_col.r, lit_col.g, lit_col.b, alpha))
	canvas.draw_colored_polygon(sh_pts, Color(shade_col.r, shade_col.g, shade_col.b, alpha * 0.42))
	canvas.draw_polyline(PackedVector2Array([
		center + Vector2(-24.0, -5.0) * sc,
		center + Vector2(-14.0, -14.0) * sc,
		center + Vector2(0.0, -16.5) * sc,
		center + Vector2(13.0, -11.0) * sc,
	]), Color(1.0, 0.99, 0.96, alpha * 0.48), 2.0 * sc, true)


static func draw_plaster_wall(canvas: CanvasItem, rect: Rect2, base_col: Color, dark_f: float = 0.0) -> void:
	var top_c: Color = base_col.lightened(0.05).darkened(dark_f)
	var bot_c: Color = base_col.darkened(0.08 + dark_f * 0.92)
	draw_v_gradient(canvas, rect, top_c, bot_c, 8)
	# 屋檐投影（墙顶阴影带）
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, minf(12.0, rect.size.y * 0.14)), Color(0.10, 0.09, 0.12, 0.18 + dark_f * 0.16))
	# 墙裙护墙踢脚带（老镇水泥/石基）
	var dado_h: float = minf(26.0, rect.size.y * 0.18)
	var dado := Rect2(rect.position.x, rect.end.y - dado_h, rect.size.x, dado_h)
	canvas.draw_rect(dado, base_col.darkened(0.22 + dark_f * 0.75))
	canvas.draw_line(Vector2(dado.position.x, dado.position.y), Vector2(dado.end.x, dado.position.y), base_col.darkened(0.36 + dark_f * 0.5), 1.4)
	# 细腻斑驳墙面肌理（暖纸水彩点缀，不杂乱）
	var seed_i: int = int(absf(rect.position.x * 13.0 + rect.position.y * 7.0))
	for pi in 5:
		var px: float = rect.position.x + 14.0 + fposmod(float((seed_i + pi * 53) % 97) / 97.0 * maxf(10.0, rect.size.x - 28.0), maxf(10.0, rect.size.x - 28.0))
		var py: float = rect.position.y + 16.0 + float((seed_i + pi * 29) % maxi(12, int(rect.size.y - dado_h - 20.0)))
		var pw: float = 16.0 + float((pi * 11) % 24)
		var ph: float = 5.0 + float((pi * 7) % 8)
		canvas.draw_rect(Rect2(px, py, minf(pw, rect.end.x - px - 4.0), ph), Color(base_col.darkened(0.15 + dark_f * 0.6), 0.22))
	canvas.draw_rect(rect, INK, false, 1.6)


static func draw_tiled_roof(canvas: CanvasItem, left_x: float, right_x: float, eave_y: float, ridge_y: float, base_col: Color, dark_f: float = 0.0, overhang: float = 12.0) -> void:
	var c_main: Color = base_col.darkened(dark_f * 0.75)
	var c_lit: Color = base_col.lightened(0.12).darkened(dark_f * 0.72)
	var c_sh: Color = base_col.darkened(0.22 + dark_f * 0.55)
	var inset: float = (right_x - left_x) * 0.08
	var poly := PackedVector2Array([
		Vector2(left_x - overhang, eave_y),
		Vector2(left_x + inset, ridge_y),
		Vector2(right_x - inset, ridge_y),
		Vector2(right_x + overhang, eave_y),
	])
	canvas.draw_colored_polygon(poly, c_main)
	# 上半受光面层次
	var mid_y: float = lerpf(ridge_y, eave_y, 0.45)
	var mid_l: float = lerpf(left_x + inset, left_x - overhang, 0.45)
	var mid_r: float = lerpf(right_x - inset, right_x + overhang, 0.45)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(mid_l, mid_y), Vector2(left_x + inset, ridge_y),
		Vector2(right_x - inset, ridge_y), Vector2(mid_r, mid_y),
	]), Color(c_lit, 0.42))
	# 屋脊瓦梁与脊头饰件
	canvas.draw_line(Vector2(left_x + inset - 3.0, ridge_y), Vector2(right_x - inset + 3.0, ridge_y), c_lit.lightened(0.10), 3.6)
	canvas.draw_line(Vector2(left_x + inset - 3.0, ridge_y + 2.0), Vector2(right_x - inset + 3.0, ridge_y + 2.0), c_sh, 1.6)
	# 纵横青瓦楞线
	var tile_step: float = 16.0
	var tx: float = left_x + inset + 6.0
	while tx < right_x - inset - 4.0:
		var u: float = (tx - (left_x + inset)) / maxf(1.0, (right_x - inset) - (left_x + inset))
		var bx: float = lerpf(left_x - overhang + 6.0, right_x + overhang - 6.0, u)
		canvas.draw_line(Vector2(tx, ridge_y + 2.0), Vector2(bx, eave_y), Color(c_sh, 0.62), 1.4, true)
		canvas.draw_line(Vector2(tx + 2.0, ridge_y + 3.0), Vector2(bx + 2.0, eave_y), Color(c_lit, 0.28), 0.9, true)
		tx += tile_step
	for row_i in 3:
		var rv: float = (float(row_i) + 1.0) / 4.0
		var ry: float = lerpf(ridge_y, eave_y, rv)
		var rl: float = lerpf(left_x + inset, left_x - overhang, rv)
		var rr: float = lerpf(right_x - inset, right_x + overhang, rv)
		canvas.draw_line(Vector2(rl + 2.0, ry), Vector2(rr - 2.0, ry), Color(c_sh, 0.34), 1.0)
	# 滴水瓦檐波浪底边
	var ex: float = left_x - overhang + 6.0
	while ex < right_x + overhang - 4.0:
		canvas.draw_circle(Vector2(ex, eave_y), 3.2, c_sh)
		ex += 11.0
	canvas.draw_polyline(poly, INK, 1.5, true)
	canvas.draw_line(poly[3], poly[0], INK, 1.8, true)


static func draw_wood_planks(canvas: CanvasItem, rect: Rect2, base_col: Color, plank_h: float = 28.0, dark_f: float = 0.0) -> void:
	var c0: Color = base_col.lightened(0.04).darkened(dark_f)
	var c1: Color = base_col.darkened(0.08 + dark_f * 0.9)
	draw_v_gradient(canvas, rect, c0, c1, 8)
	var seam_c := Color(0.16, 0.11, 0.08, 0.36)
	var hi_c := Color(1.0, 0.93, 0.80, 0.09 * (1.0 - dark_f * 0.7))
	var row: int = 0
	var y: float = rect.position.y + plank_h
	while y < rect.end.y:
		if row % 2 == 0:
			canvas.draw_rect(Rect2(rect.position.x, y - plank_h, rect.size.x, plank_h), Color(0.0, 0.0, 0.0, 0.04))
		canvas.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), seam_c, 1.3)
		canvas.draw_line(Vector2(rect.position.x, y + 1.2), Vector2(rect.end.x, y + 1.2), hi_c, 1.0)
		var shift: float = float((row * 53) % 110)
		var x: float = rect.position.x + 48.0 + shift
		while x < rect.end.x - 16.0:
			canvas.draw_line(Vector2(x, y - plank_h), Vector2(x, y), Color(seam_c.r, seam_c.g, seam_c.b, 0.24), 1.1)
			x += 126.0
		row += 1
		y += plank_h


static func draw_cobblestone_road(canvas: CanvasItem, rect: Rect2, base_col: Color, dark_f: float = 0.0) -> void:
	draw_v_gradient(canvas, rect, base_col.lightened(0.05), base_col.darkened(0.10), 7)
	# 路缘石条
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 7.0), base_col.lightened(0.12))
	canvas.draw_line(Vector2(rect.position.x, rect.position.y + 7.0), Vector2(rect.end.x, rect.position.y + 7.0), base_col.darkened(0.32), 1.8)
	var row_h: float = 26.0
	var r_idx: int = 0
	var ry: float = rect.position.y + 14.0
	while ry < rect.end.y - 4.0:
		canvas.draw_line(Vector2(rect.position.x, ry), Vector2(rect.end.x, ry), Color(0.14, 0.13, 0.15, 0.22), 1.3)
		canvas.draw_line(Vector2(rect.position.x, ry + 1.2), Vector2(rect.end.x, ry + 1.2), Color(1.0, 0.96, 0.88, 0.08 * (1.0 - dark_f)), 1.0)
		var off: float = 30.0 if (r_idx % 2 == 1) else 0.0
		var cx: float = rect.position.x + 28.0 + off
		while cx < rect.end.x - 12.0:
			var next_y: float = minf(rect.end.y, ry + row_h)
			if ((r_idx * 7 + int(cx / 60.0)) % 5) == 0:
				canvas.draw_rect(Rect2(cx + 2.0, ry + 2.0, minf(56.0, rect.end.x - cx - 4.0), next_y - ry - 4.0), Color(base_col.lightened(0.06), 0.22))
			elif ((r_idx * 3 + int(cx / 60.0)) % 7) == 0:
				canvas.draw_rect(Rect2(cx + 2.0, ry + 2.0, minf(56.0, rect.end.x - cx - 4.0), next_y - ry - 4.0), Color(base_col.darkened(0.12), 0.22))
			canvas.draw_line(Vector2(cx, ry), Vector2(cx, next_y), Color(0.14, 0.13, 0.15, 0.18), 1.1)
			cx += 62.0
		r_idx += 1
		ry += row_h


static func draw_layered_tree(
	canvas: CanvasItem,
	base: Vector2,
	sc: float,
	foliage_mid: Color,
	foliage_lit: Color,
	trunk_col: Color,
	elapsed: float,
	phase: float = 0.0
) -> void:
	var sway: float = sin(elapsed * 1.45 + phase) * 2.8 * sc
	var foliage_sh: Color = foliage_mid.darkened(0.32)
	draw_shadow_ellipse(canvas, base + Vector2(2.0 * sc, 4.0 * sc), 34.0 * sc, 10.5 * sc, 0.26)
	# 粗细有致的树干与主枝（非一根死板木棍）
	var trunk := PackedVector2Array([
		base + Vector2(-7.5 * sc, 2.0 * sc),
		base + Vector2(-4.2 * sc, -40.0 * sc),
		base + Vector2(4.2 * sc, -40.0 * sc),
		base + Vector2(7.8 * sc, 2.0 * sc),
	])
	canvas.draw_colored_polygon(trunk, trunk_col)
	canvas.draw_line(base + Vector2(-2.2 * sc, -36.0 * sc), base + Vector2(-3.8 * sc, -2.0 * sc), trunk_col.lightened(0.16), 2.0 * sc, true)
	canvas.draw_line(base + Vector2(-2.0 * sc, -34.0 * sc), base + Vector2(-18.0 * sc + sway * 0.4, -52.0 * sc), trunk_col.darkened(0.08), 3.4 * sc, true)
	canvas.draw_line(base + Vector2(2.0 * sc, -36.0 * sc), base + Vector2(18.0 * sc + sway * 0.4, -54.0 * sc), trunk_col.darkened(0.08), 3.2 * sc, true)
	canvas.draw_polyline(trunk, INK, 1.3, true)

	# 三层立体树冠（底层暗绿阴影 -> 中层饱满团簇 -> 顶层受光叶片高光）
	var c_base := base + Vector2(sway, -62.0 * sc)
	var sh_clusters: Array = [
		[Vector2(-24.0, 12.0), 19.0], [Vector2(0.0, 15.0), 22.0], [Vector2(25.0, 11.0), 18.0],
		[Vector2(-15.0, -3.0), 21.0], [Vector2(15.0, -2.0), 20.0],
	]
	for sc_it in sh_clusters:
		canvas.draw_circle(c_base + (sc_it[0] as Vector2) * sc, float(sc_it[1]) * sc, foliage_sh)
	var mid_clusters: Array = [
		[Vector2(-22.0, 5.0), 17.5], [Vector2(22.0, 4.0), 17.0],
		[Vector2(-10.0, -10.0), 21.0], [Vector2(12.0, -9.0), 19.5], [Vector2(0.0, -20.0), 18.0],
	]
	for mc_it in mid_clusters:
		canvas.draw_circle(c_base + (mc_it[0] as Vector2) * sc, float(mc_it[1]) * sc, foliage_mid)
	var lit_clusters: Array = [
		[Vector2(-12.0, -16.0), 12.5], [Vector2(6.0, -24.0), 12.0], [Vector2(18.0, -9.0), 10.5],
		[Vector2(-22.0, -2.0), 9.5], [Vector2(2.0, -8.0), 11.0],
	]
	for lc_it in lit_clusters:
		canvas.draw_circle(c_base + (lc_it[0] as Vector2) * sc, float(lc_it[1]) * sc, Color(foliage_lit, 0.84))
	# 细碎阳光叶尖高光点
	for di in 7:
		var dx: float = sin(float(di) * 2.3 + phase) * 24.0 * sc
		var dy: float = -18.0 * sc + cos(float(di) * 1.9) * 14.0 * sc
		canvas.draw_circle(c_base + Vector2(dx, dy), 2.4 * sc, Color(foliage_lit.lightened(0.22), 0.72))


static func draw_window_pane(canvas: CanvasItem, rect: Rect2, fill_col: Color, frame_col: Color, is_lit: bool = false, has_curtains: bool = false, elapsed: float = 0.0) -> void:
	# 窗台底影
	canvas.draw_rect(Rect2(rect.position.x - 3.0, rect.end.y, rect.size.x + 6.0, 5.0), frame_col.darkened(0.22))
	canvas.draw_rect(rect, frame_col.darkened(0.30))
	var glass := rect.grow(-3.0)
	draw_v_gradient(canvas, glass, fill_col.lightened(0.10) if is_lit else fill_col, fill_col.darkened(0.12), 5)
	if is_lit:
		draw_soft_glow(canvas, glass.get_center(), maxf(rect.size.x, rect.size.y) * 0.85, fill_col, 0.22, 5)
	# 玻璃斜反光条
	canvas.draw_colored_polygon(PackedVector2Array([
		glass.position + Vector2(glass.size.x * 0.14, 0.0),
		glass.position + Vector2(glass.size.x * 0.30, 0.0),
		glass.position + Vector2(glass.size.x * 0.08, glass.size.y),
		glass.position + Vector2(0.0, glass.size.y),
	]), Color(1.0, 0.99, 0.95, 0.18))
	if has_curtains:
		var sw: float = sin(elapsed * 1.4 + rect.position.x * 0.01) * 2.2
		var cw: float = glass.size.x * 0.22
		canvas.draw_colored_polygon(PackedVector2Array([
			glass.position, glass.position + Vector2(cw, 0.0),
			glass.position + Vector2(cw * 0.75 + sw, glass.size.y), glass.position + Vector2(0.0, glass.size.y),
		]), Color(0.95, 0.91, 0.83, 0.62))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(glass.end.x - cw, glass.position.y), Vector2(glass.end.x, glass.position.y),
			Vector2(glass.end.x, glass.end.y), Vector2(glass.end.x - cw * 0.75 + sw, glass.end.y),
		]), Color(0.95, 0.91, 0.83, 0.62))
	# 十字木窗棂与外框
	canvas.draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), frame_col, 2.4)
	canvas.draw_line(Vector2(rect.position.x, rect.get_center().y), Vector2(rect.end.x, rect.get_center().y), frame_col, 2.2)
	canvas.draw_rect(rect, frame_col, false, 3.0)
	canvas.draw_rect(rect, INK, false, 1.2)


# ==============================================================================
# 2. 星露谷物语式头顶动态情绪气泡（! / … / ♡ / ♪ / 💢 / 💧）
# ==============================================================================
static func draw_emote_bubble(canvas: CanvasItem, font: Font, head_top: Vector2, emote_kind: String, elapsed: float, pop_t: float = 1.0) -> void:
	if emote_kind.is_empty():
		return
	var k: float = clampf(pop_t, 0.0, 1.0)
	var sc: float = 0.4 + 0.6 * (1.0 - pow(1.0 - k, 3.0))
	var bob: float = sin(elapsed * 5.2) * 2.0
	var c := head_top + Vector2(0.0, -18.0 + bob)
	var bw: float = 28.0 * sc
	var bh: float = 22.0 * sc
	var r := Rect2(c.x - bw * 0.5, c.y - bh * 0.5, bw, bh)

	# 气泡投影、暖白底与底部小尖尾
	canvas.draw_rect(Rect2(r.position + Vector2(1.5, 2.0), r.size), Color(0.05, 0.06, 0.08, 0.35))
	canvas.draw_rect(r, Color("#faf3e3"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 4.0 * sc, r.end.y - 1.0),
		Vector2(c.x + 4.0 * sc, r.end.y - 1.0),
		Vector2(c.x, r.end.y + 5.5 * sc),
	]), Color("#faf3e3"))
	canvas.draw_rect(r, INK_SOFT, false, 1.4)
	canvas.draw_line(Vector2(c.x - 4.0 * sc, r.end.y), Vector2(c.x, r.end.y + 5.5 * sc), INK_SOFT, 1.3, true)
	canvas.draw_line(Vector2(c.x + 4.0 * sc, r.end.y), Vector2(c.x, r.end.y + 5.5 * sc), INK_SOFT, 1.3, true)

	match emote_kind:
		"exclaim":
			canvas.draw_rect(Rect2(c.x - 1.8 * sc, c.y - 6.5 * sc, 3.6 * sc, 8.2 * sc), Color("#c94a3d"))
			canvas.draw_circle(Vector2(c.x, c.y + 5.0 * sc), 2.1 * sc, Color("#c94a3d"))
		"ellipsis":
			for di in 3:
				var da: float = 0.35 + 0.65 * clampf(sin(elapsed * 4.5 - float(di) * 0.9) * 0.5 + 0.5, 0.0, 1.0)
				canvas.draw_circle(Vector2(c.x + (float(di) - 1.0) * 6.0 * sc, c.y + 0.5), 2.0 * sc, Color(INK_SOFT, da))
		"heart":
			var hc := Color("#d95757")
			canvas.draw_circle(c + Vector2(-3.0 * sc, -1.5 * sc), 3.4 * sc, hc)
			canvas.draw_circle(c + Vector2(3.0 * sc, -1.5 * sc), 3.4 * sc, hc)
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6.2 * sc, -0.5 * sc),
				c + Vector2(6.2 * sc, -0.5 * sc),
				c + Vector2(0.0, 6.2 * sc),
			]), hc)
		"music":
			var mc := Color("#3b6d8c")
			canvas.draw_circle(c + Vector2(-3.0 * sc, 3.5 * sc), 2.5 * sc, mc)
			canvas.draw_circle(c + Vector2(4.0 * sc, 2.0 * sc), 2.5 * sc, mc)
			canvas.draw_line(c + Vector2(-0.8 * sc, 3.0 * sc), c + Vector2(-0.8 * sc, -5.5 * sc), mc, 1.6 * sc)
			canvas.draw_line(c + Vector2(6.2 * sc, 1.5 * sc), c + Vector2(6.2 * sc, -6.5 * sc), mc, 1.6 * sc)
			canvas.draw_line(c + Vector2(-0.8 * sc, -5.5 * sc), c + Vector2(6.2 * sc, -6.5 * sc), mc, 2.2 * sc)
		"anger":
			var ac := Color("#c73c32")
			canvas.draw_arc(c + Vector2(-3.5 * sc, -3.5 * sc), 3.5 * sc, 0.0, PI * 0.5, 6, ac, 1.7 * sc)
			canvas.draw_arc(c + Vector2(3.5 * sc, -3.5 * sc), 3.5 * sc, PI * 0.5, PI, 6, ac, 1.7 * sc)
			canvas.draw_arc(c + Vector2(-3.5 * sc, 3.5 * sc), 3.5 * sc, -PI * 0.5, 0.0, 6, ac, 1.7 * sc)
			canvas.draw_arc(c + Vector2(3.5 * sc, 3.5 * sc), 3.5 * sc, PI, PI * 1.5, 6, ac, 1.7 * sc)
		"sweat":
			var wc := Color("#5aa5cc")
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -6.5 * sc),
				c + Vector2(4.2 * sc, 1.5 * sc),
				c + Vector2(-4.2 * sc, 1.5 * sc),
			]), wc)
			canvas.draw_circle(c + Vector2(0.0, 2.2 * sc), 4.1 * sc, wc)
			canvas.draw_circle(c + Vector2(-1.4 * sc, 1.5 * sc), 1.2 * sc, Color(1.0, 1.0, 1.0, 0.7))
		_:
			if font != null:
				canvas.draw_string(font, c + Vector2(-5.0, 4.0), emote_kind.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK_SOFT)


# ==============================================================================
# 3. 统一全角色非抽象手绘 2.5D 人物渲染器（主角 / 全镇 NPC / 梦境少年 / 序章通用）
# ==============================================================================
static func draw_character(canvas: CanvasItem, pos: Vector2, coat: Color, hair: Color, opts: Dictionary = {}) -> void:
	var h: float = float(opts.get("height", 92.0))
	var s: float = h / 100.0
	var facing: int = int(opts.get("facing", 0)) # -1 左 / 0 正 / 1 右
	var facing_back: bool = bool(opts.get("facing_back", false))
	var walk_dist: float = float(opts.get("walk_dist", 0.0))
	var moving: bool = bool(opts.get("moving", false))
	var bob: float = float(opts.get("bob", 0.0))
	var squat: float = clampf(float(opts.get("squat", 0.0)), 0.0, 1.0)
	var bend: float = clampf(float(opts.get("bend", 0.0)), 0.0, 1.0)
	var bend_dir: float = float(opts.get("bend_dir", 1.0))
	var lean_x: float = float(opts.get("lean_x", 0.0))
	var speaking: bool = bool(opts.get("speaking", false))
	var emotion: String = str(opts.get("emotion", "neutral"))
	var skin_col: Color = opts.get("skin", SKIN) as Color
	var pants_col: Color = opts.get("pants", Color("#2a3338")) as Color
	var shoe_col: Color = opts.get("shoe", Color("#1e2024")) as Color
	var shirt_col: Color = opts.get("shirt", Color("#efe6d5")) as Color

	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var breath_wave: float = sin(t_sec * 2.25 + pos.x * 0.031)
	var breath_y: float = -breath_wave * (0.45 if moving else 0.95) * s
	var speak_nod: float = sin(t_sec * 11.0) * 0.9 * s if speaking else 0.0
	var walk_phase: float = walk_dist * 0.14
	var swing: float = sin(walk_phase) if moving else 0.0
	var walk_bob: float = absf(sin(walk_phase)) * 2.8 * s if moving else 0.0
	var blinking: bool = fmod(t_sec + absf(pos.x) * 0.019, 3.85) < 0.12

	var squat_drop: float = squat * 24.0 * s
	var torso_drop: float = bend * 20.0 * s + squat_drop
	var head_drop: float = bend * 32.0 * s + squat_drop
	var torso_shift_x: float = bend * bend_dir * 6.0 * s + lean_x * 4.5 * s
	var head_shift_x: float = bend * bend_dir * 12.0 * s + lean_x * 7.0 * s
	var side_bias: float = float(facing) * 2.2 * s

	# 1) 双层柔和落地接触影 + 步行脚跟扬尘
	var shadow_anchor: Vector2 = pos + Vector2(bend * bend_dir * 4.0 * s + swing * 2.0 * s, 1.8 * s)
	draw_shadow_ellipse(canvas, shadow_anchor, (16.5 + squat * 3.5 + breath_wave * 0.3) * s, 5.2 * s, 0.30)

	if moving and squat < 0.1:
		for di in 2:
			var dp: float = fposmod(walk_dist * 0.036 + float(di) * 0.5, 1.0)
			var back_x: float = -float(facing if facing != 0 else 1) * (4.0 + dp * 11.0) * s
			var dust_p := pos + Vector2(back_x + (float(di) - 0.5) * 4.0 * s, -dp * 3.2 * s)
			canvas.draw_circle(dust_p, (1.4 + dp * 2.0) * s, Color(0.88, 0.82, 0.70, sin(dp * PI) * 0.22))

	# 关键骨骼高度锚点（自然贴合头肩颈比例，彻底消除悬空缝隙）
	var y_base: float = pos.y - walk_bob + bob
	var hip_y: float = y_base - (28.0 - squat * 10.0) * s + bend * 3.0 * s
	var torso_top: float = y_base - 60.0 * s + breath_y + torso_drop
	var sh_y: float = torso_top + 6.0 * s
	var head_c := Vector2(pos.x + head_shift_x, y_base - 67.5 * s + breath_y * 0.9 + head_drop + speak_nod)

	# 2) 背后物件（背包、长发后片、吉他背箱）
	var has_bag: bool = bool(opts.get("carrying_bag", false))
	var has_guitar: bool = bool(opts.get("guitar", false))
	var has_ponytail: bool = bool(opts.get("ponytail", false))
	var has_bun: bool = bool(opts.get("bun", false))
	var long_hair: bool = bool(opts.get("long_hair", false))
	var twin_buns: bool = bool(opts.get("twin_buns", false))
	var is_dress: bool = bool(opts.get("dress", false))

	if has_bag and not facing_back:
		var bx_s: float = (-15.0 if facing >= 0 else 6.0) * s
		var bag_r := Rect2(pos.x + bx_s + torso_shift_x * 0.5, sh_y + 1.0 * s, 9.5 * s, 23.0 * s)
		canvas.draw_rect(bag_r, Color("#3a4c49"))
		canvas.draw_rect(Rect2(bag_r.position.x + 1.5 * s, bag_r.position.y + 3.0 * s, bag_r.size.x - 3.0 * s, 6.0 * s), Color("#516864"))
		canvas.draw_rect(bag_r, INK, false, 1.2)

	# 长发/马尾/发髻后层
	if long_hair:
		var lh_sway: float = sin(t_sec * 2.1 + pos.x * 0.02) * 1.8 * s
		var lh_poly := PackedVector2Array([
			head_c + Vector2(-13.5 * s, -4.0 * s),
			head_c + Vector2(13.5 * s, -4.0 * s),
			head_c + Vector2(15.0 * s + lh_sway, 16.5 * s),
			head_c + Vector2(-15.0 * s + lh_sway, 16.5 * s),
		])
		canvas.draw_colored_polygon(lh_poly, hair.darkened(0.14))
		canvas.draw_polyline(lh_poly, INK, 1.2, true)
	if has_ponytail:
		var pt_side: float = -1.0 if facing > 0 else 1.0
		var pt_sway: float = sin(t_sec * 3.1 + pos.x * 0.04) * 2.4 * s + (swing * 3.5 * s if moving else 0.0)
		var pt_root := head_c + Vector2(pt_side * 10.5 * s, -2.0 * s)
		var pt_poly := PackedVector2Array([
			pt_root + Vector2(0.0, -3.5 * s),
			pt_root + Vector2(pt_side * 8.5 * s + pt_sway * 0.5, 2.0 * s),
			pt_root + Vector2(pt_side * 6.5 * s + pt_sway, 15.5 * s),
			pt_root + Vector2(pt_side * 0.5 * s + pt_sway * 0.6, 12.0 * s),
		])
		canvas.draw_colored_polygon(pt_poly, hair.darkened(0.08))
		canvas.draw_polyline(pt_poly, INK, 1.2, true)
		canvas.draw_circle(pt_root, 2.5 * s, Color("#b84b3e")) # 红发圈
	if has_bun:
		var bun_p := head_c + Vector2(-side_bias * 1.4, -4.5 * s if facing_back else 2.5 * s)
		if not facing_back:
			canvas.draw_circle(head_c + Vector2(10.5 * s * (-1.0 if facing > 0 else 1.0), 3.0 * s), 5.2 * s, hair.darkened(0.08))
			canvas.draw_arc(head_c + Vector2(10.5 * s * (-1.0 if facing > 0 else 1.0), 3.0 * s), 5.2 * s, 0.0, TAU, 12, INK, 1.1)
		else:
			canvas.draw_circle(bun_p, 5.8 * s, hair.darkened(0.08))
	if twin_buns:
		for sgn in [-1.0, 1.0]:
			var tb := head_c + Vector2(sgn * 12.0 * s, 2.5 * s)
			canvas.draw_circle(tb, 4.6 * s, hair)
			canvas.draw_arc(tb, 4.6 * s, 0.0, TAU, 10, INK, 1.1)

	# 3) 双腿与立体圆头鞋（自然步态与鞋底区分）
	var leg_l_x: float = pos.x - 5.2 * s + swing * 5.2 * s
	var leg_r_x: float = pos.x + 5.2 * s - swing * 5.2 * s
	var leg_l_lift: float = maxf(0.0, swing) * 3.2 * s
	var leg_r_lift: float = maxf(0.0, -swing) * 3.2 * s
	if facing != 0:
		leg_l_x = pos.x + swing * 6.5 * s
		leg_r_x = pos.x - swing * 6.5 * s

	var legs_data: Array = [
		[pos.x - 4.6 * s, leg_l_x, leg_l_lift, pants_col.darkened(0.10)],
		[pos.x + 4.6 * s, leg_r_x, leg_r_lift, pants_col],
	]
	for ld in legs_data:
		var hx: float = float(ld[0])
		var fx: float = float(ld[1])
		var lift: float = float(ld[2])
		var pc: Color = ld[3] as Color
		var foot_y: float = pos.y - 3.5 * s - lift
		var leg_poly := PackedVector2Array([
			Vector2(hx - 3.6 * s, hip_y - 2.0 * s),
			Vector2(hx + 3.6 * s, hip_y - 2.0 * s),
			Vector2(fx + 3.0 * s, foot_y),
			Vector2(fx - 3.0 * s, foot_y),
		])
		canvas.draw_colored_polygon(leg_poly, pc)
		canvas.draw_polyline(leg_poly, INK, 1.2, true)
		# 圆润鞋面与浅色鞋底
		var toe_dir: float = float(facing) * 1.8 * s
		var shoe_r := Rect2(fx - 3.8 * s + toe_dir * 0.5, foot_y - 1.0 * s, 8.2 * s, 4.6 * s)
		canvas.draw_rect(shoe_r, shoe_col)
		canvas.draw_rect(Rect2(shoe_r.position.x, shoe_r.end.y - 1.3 * s, shoe_r.size.x, 1.3 * s), Color("#c9c0b0", 0.65))
		canvas.draw_rect(shoe_r, INK, false, 1.1)

	# 4) 背后吉他（若人物背着或斜抱）
	if has_guitar and facing_back:
		_draw_guitar_prop(canvas, Vector2(pos.x + torso_shift_x * 0.5, torso_top + 24.0 * s), s)

	# 5) 柔和立体的躯干外套 / 连衣裙 + 领口衬衫 + 褶皱明暗 + 衣扣
	var sh_half: float = (13.8 if facing == 0 else 11.2) * s + breath_wave * 0.3 * s
	var hem_half: float = (17.5 if is_dress else (15.8 if facing == 0 else 12.6)) * s
	var coat_bot: float = hip_y + (9.0 if is_dress else 4.5) * s
	var torso_poly := PackedVector2Array([
		Vector2(pos.x - sh_half + torso_shift_x, sh_y),
		Vector2(pos.x + sh_half + torso_shift_x, sh_y),
		Vector2(pos.x + hem_half + torso_shift_x * 0.35, coat_bot),
		Vector2(pos.x - hem_half + torso_shift_x * 0.35, coat_bot),
	])
	canvas.draw_colored_polygon(torso_poly, coat)
	# 左侧柔和受光面 + 右侧阴影面（制造立体圆柱体积感）
	var mid_top_x: float = pos.x + torso_shift_x + side_bias * 0.4
	var mid_bot_x: float = pos.x + torso_shift_x * 0.35 + side_bias * 0.4
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(mid_top_x + 2.0 * s, sh_y + 1.0 * s),
		Vector2(pos.x + sh_half + torso_shift_x, sh_y + 1.0 * s),
		Vector2(pos.x + hem_half + torso_shift_x * 0.35, coat_bot),
		Vector2(mid_bot_x + 2.0 * s, coat_bot),
	]), Color(coat.darkened(0.20), 0.55))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - sh_half + torso_shift_x, sh_y + 1.0 * s),
		Vector2(pos.x - sh_half * 0.45 + torso_shift_x, sh_y + 1.0 * s),
		Vector2(pos.x - hem_half * 0.45 + torso_shift_x * 0.35, coat_bot - 2.0 * s),
		Vector2(pos.x - hem_half + torso_shift_x * 0.35, coat_bot - 2.0 * s),
	]), Color(coat.lightened(0.16), 0.38))
	# 下摆收边暗色条
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - hem_half + 0.8 * s + torso_shift_x * 0.4, coat_bot - 4.2 * s),
		Vector2(pos.x + hem_half - 0.8 * s + torso_shift_x * 0.4, coat_bot - 4.2 * s),
		Vector2(pos.x + hem_half + torso_shift_x * 0.35, coat_bot),
		Vector2(pos.x - hem_half + torso_shift_x * 0.35, coat_bot),
	]), coat.darkened(0.24))

	# 领口、翻领与衣襟纽扣
	if not facing_back:
		var collar_c := Vector2(pos.x + torso_shift_x + side_bias * 0.35, sh_y)
		canvas.draw_colored_polygon(PackedVector2Array([
			collar_c + Vector2(-5.4 * s, 0.0),
			collar_c + Vector2(5.4 * s, 0.0),
			collar_c + Vector2(0.0, 9.0 * s),
		]), shirt_col)
		# 左右翻领
		canvas.draw_colored_polygon(PackedVector2Array([
			collar_c + Vector2(-6.4 * s, 0.0),
			collar_c + Vector2(-4.2 * s, 0.0),
			collar_c + Vector2(-0.8 * s, 9.2 * s),
			collar_c + Vector2(-4.8 * s, 7.2 * s),
		]), coat.lightened(0.15))
		canvas.draw_colored_polygon(PackedVector2Array([
			collar_c + Vector2(6.4 * s, 0.0),
			collar_c + Vector2(4.2 * s, 0.0),
			collar_c + Vector2(0.8 * s, 9.2 * s),
			collar_c + Vector2(4.8 * s, 7.2 * s),
		]), coat.lightened(0.12))
		canvas.draw_line(collar_c + Vector2(0.0, 9.0 * s), Vector2(mid_bot_x, coat_bot - 1.5 * s), Color(INK, 0.32), 1.1)
		for bi in 2:
			canvas.draw_circle(Vector2(mid_top_x + 2.2 * s, sh_y + (14.0 + float(bi) * 8.0) * s), 1.1 * s, coat.darkened(0.35))

	# 围裙（妈妈）
	if bool(opts.get("apron", false)) and not facing_back:
		var ap_top: float = sh_y + 7.0 * s
		var ap_w: float = 20.0 * s
		var ap_h: float = maxf(14.0 * s, coat_bot - ap_top + 2.0 * s)
		var ap_r := Rect2(pos.x - ap_w * 0.5 + torso_shift_x * 0.55, ap_top, ap_w, ap_h)
		# 围裙吊带
		canvas.draw_line(Vector2(ap_r.position.x + 3.0 * s, ap_top), Vector2(pos.x - 5.5 * s + torso_shift_x, sh_y), Color("#ddd3c2"), 2.0 * s)
		canvas.draw_line(Vector2(ap_r.end.x - 3.0 * s, ap_top), Vector2(pos.x + 5.5 * s + torso_shift_x, sh_y), Color("#ddd3c2"), 2.0 * s)
		draw_v_gradient(canvas, ap_r, Color("#e4dccb"), Color("#cfc5b2"), 4)
		# 围裙前兜
		canvas.draw_rect(Rect2(ap_r.position.x + 4.5 * s, ap_r.position.y + ap_h * 0.45, ap_w - 9.0 * s, ap_h * 0.34), Color("#c4b9a6"))
		canvas.draw_rect(ap_r, INK_SOFT, false, 1.1)

	canvas.draw_polyline(torso_poly, INK, 1.5, true)
	canvas.draw_line(torso_poly[3], torso_poly[0], INK, 1.5, true)

	# 6) 立体双臂与手掌（含自然摆臂与道具握持）
	var l_sh := Vector2(pos.x - sh_half + 1.0 * s + torso_shift_x, sh_y + 4.5 * s)
	var r_sh := Vector2(pos.x + sh_half - 1.0 * s + torso_shift_x, sh_y + 4.5 * s)
	var arm_len: float = 21.0 * s
	var l_hand := l_sh + Vector2(-3.2 * s - swing * 3.5 * s, arm_len - absf(swing) * 2.0 * s)
	var r_hand := r_sh + Vector2(3.2 * s + swing * 3.5 * s, arm_len - absf(swing) * 2.0 * s)

	if bend > 0.08:
		if bend_dir >= 0.0:
			r_hand = Vector2(pos.x + (10.0 + bend * 10.0) * s, lerpf(pos.y - 26.0 * s, pos.y - 5.0 * s, bend))
		else:
			l_hand = Vector2(pos.x - (10.0 + bend * 10.0) * s, lerpf(pos.y - 26.0 * s, pos.y - 5.0 * s, bend))
	elif squat > 0.25:
		l_hand = Vector2(pos.x - 16.0 * s, pos.y - 6.0 * s)
		r_hand = Vector2(pos.x + 12.0 * s, pos.y - 10.0 * s)
	if bool(opts.get("clap_arm", false)):
		l_hand = l_sh + Vector2(-18.0 * s, -4.0 * s)
	if bool(opts.get("grocery_bag", false)):
		l_hand = Vector2(pos.x - 21.0 * s + torso_shift_x * 0.4, pos.y - 28.0 * s + bend * 8.0 * s)
	if bool(opts.get("holding_score", false)):
		r_hand = Vector2(pos.x + 10.0 * s, sh_y + 19.0 * s)
	if bool(opts.get("holding_envelope", false)):
		l_hand = Vector2(pos.x - 14.0 * s, sh_y + 19.0 * s)
	if has_guitar and not facing_back:
		l_hand = Vector2(pos.x - 6.0 * s, sh_y + 20.0 * s)
		r_hand = Vector2(pos.x + 9.0 * s, sh_y + 15.0 * s)

	# 立体袖管与手掌
	_draw_arm(canvas, l_sh, l_hand, coat.darkened(0.06), skin_col, s)
	_draw_arm(canvas, r_sh, r_hand, coat.darkened(0.14), skin_col, s)

	# 7) 前景手持道具（吉他、青菜袋、曲谱、信封、手电/扳手）
	if has_guitar and not facing_back:
		_draw_guitar_prop(canvas, Vector2(pos.x + torso_shift_x * 0.4, sh_y + 18.0 * s), s)
		canvas.draw_circle(r_hand, 2.8 * s, skin_col)
		canvas.draw_arc(r_hand, 2.8 * s, 0.0, TAU, 10, INK, 0.9)
	if has_bag and facing_back:
		var back_bag := Rect2(pos.x - 11.0 * s + torso_shift_x * 0.5, sh_y + 2.0 * s, 22.0 * s, 24.0 * s)
		canvas.draw_rect(back_bag, Color("#3a4c49"))
		canvas.draw_rect(Rect2(back_bag.position.x + 2.5 * s, back_bag.position.y + 3.0 * s, back_bag.size.x - 5.0 * s, 8.0 * s), Color("#516864"))
		canvas.draw_rect(back_bag, INK, false, 1.3)

	# 8) 颈部与柔和下颌阴影（从脸部下方无缝直连领口，绝不断层）
	var neck_top: float = head_c.y + 7.0 * s
	var neck_bot: float = sh_y + 4.0 * s
	var neck_r := Rect2(head_c.x - 4.2 * s, neck_top, 8.4 * s, maxf(6.0 * s, neck_bot - neck_top))
	canvas.draw_rect(neck_r, skin_col.darkened(0.05))
	canvas.draw_rect(Rect2(neck_r.position.x, neck_r.position.y, neck_r.size.x, 4.2 * s), Color(SKIN_SHADE, 0.52))
	canvas.draw_line(Vector2(neck_r.position.x, neck_top + 1.0 * s), Vector2(neck_r.position.x, neck_bot - 1.5 * s), Color(INK, 0.72), 1.0)
	canvas.draw_line(Vector2(neck_r.end.x, neck_top + 1.0 * s), Vector2(neck_r.end.x, neck_bot - 1.5 * s), Color(INK, 0.72), 1.0)

	# 8B) 围巾（画在颈部之后、头部之前，自然环绕脖颈不被切开）
	if bool(opts.get("scarf", false)):
		var scarf_col: Color = opts.get("scarf_color", Color("#e8d8ba")) as Color
		var sc_y: float = sh_y - 3.0 * s
		var sc_w: float = (18.5 if facing == 0 else 15.5) * s
		var sc_r := Rect2(pos.x - sc_w * 0.5 + torso_shift_x * 0.85, sc_y, sc_w, 6.2 * s)
		canvas.draw_rect(sc_r, scarf_col)
		canvas.draw_line(Vector2(sc_r.position.x + 1.0, sc_r.end.y - 1.5 * s), Vector2(sc_r.end.x - 1.0, sc_r.end.y - 1.5 * s), scarf_col.darkened(0.18), 1.4)
		canvas.draw_rect(sc_r, INK, false, 1.1)
		# 围巾垂尾（微风轻晃）
		var tail_sway: float = sin(t_sec * 2.8 + walk_dist * 0.08) * 1.8 * s
		var tail_x: float = pos.x + (4.5 if facing >= 0 else -7.5) * s + torso_shift_x * 0.7
		var tail_poly := PackedVector2Array([
			Vector2(tail_x, sc_y + 5.0 * s),
			Vector2(tail_x + 5.0 * s, sc_y + 5.0 * s),
			Vector2(tail_x + 6.0 * s + tail_sway, sc_y + 18.0 * s),
			Vector2(tail_x + 0.5 * s + tail_sway, sc_y + 17.5 * s),
		])
		canvas.draw_colored_polygon(tail_poly, scarf_col.darkened(0.06))
		canvas.draw_polyline(tail_poly, INK, 1.0, true)

	# 9) 精致手绘比例头部（椭圆脸型 + 小巧双耳 + 腮红 + 有神高光眼 + 眉毛 + 情绪唇线 + 层次头发）
	var head_rx: float = 11.6 * s
	var head_ry: float = 12.6 * s
	# 双耳
	canvas.draw_circle(head_c + Vector2(-head_rx + 0.5 * s, 1.2 * s), 2.6 * s, skin_col.darkened(0.06))
	canvas.draw_circle(head_c + Vector2(head_rx - 0.5 * s, 1.2 * s), 2.6 * s, skin_col.darkened(0.06))
	# 椭圆脸部（轻柔下巴弧线）
	canvas.draw_set_transform(head_c, 0.0, Vector2(1.0, head_ry / head_rx))
	canvas.draw_circle(Vector2.ZERO, head_rx, skin_col)
	# 右下轻微暖色阴影轮廓
	canvas.draw_arc(Vector2(0.8 * s, 0.8 * s), head_rx * 0.88, -0.2, PI * 0.72, 14, Color(SKIN_SHADE, 0.36), 2.0 * s, true)
	canvas.draw_arc(Vector2.ZERO, head_rx, 0.0, TAU, 22, INK, 1.35, true)
	canvas.draw_set_transform(Vector2.ZERO)

	# 背面仅绘满发；正面/侧脸绘五官与立体刘海
	if facing_back:
		canvas.draw_set_transform(head_c + Vector2(0.0, -1.0 * s), 0.0, Vector2(1.06, 1.08))
		canvas.draw_circle(Vector2.ZERO, head_rx, hair)
		canvas.draw_arc(Vector2.ZERO, head_rx * 0.72, PI * 1.15, PI * 1.85, 10, Color(hair.lightened(0.24), 0.36), 1.8 * s, true)
		canvas.draw_arc(Vector2.ZERO, head_rx, 0.0, TAU, 20, INK, 1.35, true)
		canvas.draw_set_transform(Vector2.ZERO)
		if bool(opts.get("gray_temples", false)):
			canvas.draw_arc(head_c, head_rx * 0.96, PI * 0.12, PI * 0.88, 12, Color("#d6d8d2", 0.72), 2.4 * s, true)
	else:
		var fx_off: float = side_bias * 0.95
		var eye_y: float = head_c.y + (0.6 + bend * 1.8) * s
		# 暖粉腮红
		canvas.draw_circle(Vector2(head_c.x + fx_off - 6.2 * s, eye_y + 3.4 * s), 2.4 * s, Color(SKIN_BLUSH, 0.28))
		canvas.draw_circle(Vector2(head_c.x + fx_off + 6.2 * s, eye_y + 3.4 * s), 2.4 * s, Color(SKIN_BLUSH, 0.28))

		# 眼睛（上睫毛弧 + 虹膜 + 白色眼神高光，绝非死板小黑点）
		var ex_l: float = head_c.x + fx_off - 4.2 * s
		var ex_r: float = head_c.x + fx_off + 4.2 * s
		if blinking:
			canvas.draw_arc(Vector2(ex_l, eye_y + 0.6 * s), 2.3 * s, PI * 1.15, PI * 1.85, 6, INK, 1.3 * s, true)
			canvas.draw_arc(Vector2(ex_r, eye_y + 0.6 * s), 2.3 * s, PI * 1.15, PI * 1.85, 6, INK, 1.3 * s, true)
		else:
			for ex in [ex_l, ex_r]:
				canvas.draw_circle(Vector2(ex, eye_y), 2.0 * s, Color("#241d1c"))
				canvas.draw_circle(Vector2(ex - 0.6 * s, eye_y - 0.7 * s), 0.75 * s, Color(1.0, 0.99, 0.96, 0.92))
				canvas.draw_line(Vector2(ex - 2.4 * s, eye_y - 1.8 * s), Vector2(ex + 2.2 * s, eye_y - 1.8 * s), INK, 1.2 * s, true)

		# 眉毛（随情绪变化）
		var brow_tilt: float = 0.0
		if emotion == "angry" or emotion == "stern":
			brow_tilt = 1.3 * s
		elif emotion == "sad":
			brow_tilt = -1.2 * s
		canvas.draw_line(Vector2(ex_l - 2.3 * s, eye_y - 4.2 * s - brow_tilt * 0.5), Vector2(ex_l + 2.2 * s, eye_y - 4.2 * s + brow_tilt), hair.darkened(0.15), 1.15 * s, true)
		canvas.draw_line(Vector2(ex_r - 2.2 * s, eye_y - 4.2 * s + brow_tilt), Vector2(ex_r + 2.3 * s, eye_y - 4.2 * s - brow_tilt * 0.5), hair.darkened(0.15), 1.15 * s, true)

		# 小巧鼻尖影与唇线（说话时自然微张）
		canvas.draw_line(Vector2(head_c.x + fx_off, eye_y + 2.0 * s), Vector2(head_c.x + fx_off + 0.7 * s, eye_y + 3.4 * s), Color(SKIN_SHADE, 0.75), 1.0 * s, true)
		var mouth_p := Vector2(head_c.x + fx_off, eye_y + 6.0 * s)
		if speaking and fmod(t_sec * 8.5, 1.0) > 0.45:
			canvas.draw_circle(mouth_p, 1.5 * s, Color("#9e524a"))
		elif emotion == "happy" or emotion == "warm":
			canvas.draw_arc(mouth_p - Vector2(0.0, 1.2 * s), 2.8 * s, 0.25, PI - 0.25, 8, Color("#8f4d45"), 1.2 * s, true)
		elif emotion == "sad" or emotion == "angry":
			canvas.draw_arc(mouth_p + Vector2(0.0, 2.0 * s), 2.5 * s, PI + 0.35, TAU - 0.35, 8, Color("#8f4d45"), 1.15 * s, true)
		else:
			canvas.draw_line(mouth_p + Vector2(-2.0 * s, 0.0), mouth_p + Vector2(2.0 * s, -0.2 * s), Color("#8f4d45"), 1.15 * s, true)

		# 可选厚框眼镜（吴叔/售票员）
		if bool(opts.get("glasses", false)):
			var gr_l := Rect2(ex_l - 3.3 * s, eye_y - 2.7 * s, 6.6 * s, 5.2 * s)
			var gr_r := Rect2(ex_r - 3.3 * s, eye_y - 2.7 * s, 6.6 * s, 5.2 * s)
			canvas.draw_rect(gr_l, Color("#c8e2ee", 0.32))
			canvas.draw_rect(gr_r, Color("#c8e2ee", 0.32))
			canvas.draw_line(gr_l.position + Vector2(1.2 * s, 3.8 * s), gr_l.position + Vector2(3.8 * s, 1.0 * s), Color(1.0, 1.0, 1.0, 0.65), 1.0 * s)
			canvas.draw_line(gr_r.position + Vector2(1.2 * s, 3.8 * s), gr_r.position + Vector2(3.8 * s, 1.0 * s), Color(1.0, 1.0, 1.0, 0.65), 1.0 * s)
			canvas.draw_rect(gr_l, Color("#4a3f34"), false, 1.25 * s)
			canvas.draw_rect(gr_r, Color("#4a3f34"), false, 1.25 * s)
			canvas.draw_line(Vector2(gr_l.end.x, eye_y - 0.4 * s), Vector2(gr_r.position.x, eye_y - 0.4 * s), Color("#4a3f34"), 1.2 * s)

		# 立体多层次头发冠 + 鬓角 + 自然刘海分缝 + 顶光高光弧
		var crown := PackedVector2Array([
			head_c + Vector2(-head_rx - 1.2 * s, -1.0 * s),
			head_c + Vector2(-head_rx * 0.92, -head_ry * 0.92),
			head_c + Vector2(-head_rx * 0.25, -head_ry * 1.16),
			head_c + Vector2(head_rx * 0.35, -head_ry * 1.14),
			head_c + Vector2(head_rx * 0.94, -head_ry * 0.88),
			head_c + Vector2(head_rx + 1.2 * s, -0.5 * s),
			head_c + Vector2(head_rx * 0.82, -3.6 * s),
			head_c + Vector2(head_rx * 0.28 + fx_off * 0.4, -7.2 * s),
			head_c + Vector2(0.0 + fx_off * 0.5, -3.2 * s),
			head_c + Vector2(-head_rx * 0.32 + fx_off * 0.4, -7.0 * s),
			head_c + Vector2(-head_rx * 0.84, -3.4 * s),
		])
		canvas.draw_colored_polygon(crown, hair)
		# 发顶高光丝带（手绘插画质感核心）
		canvas.draw_arc(head_c + Vector2(0.0, -3.5 * s), head_rx * 0.84, PI * 1.18, PI * 1.82, 10, Color(hair.lightened(0.28), 0.42), 2.0 * s, true)
		canvas.draw_polyline(crown, INK, 1.25, true)

		# 鬓角白发（妈妈）
		if bool(opts.get("gray_temples", false)):
			canvas.draw_line(head_c + Vector2(-head_rx * 0.96, -3.5 * s), head_c + Vector2(-head_rx * 0.82, 2.2 * s), Color("#e2e4de"), 2.4 * s, true)
			canvas.draw_line(head_c + Vector2(head_rx * 0.96, -3.5 * s), head_c + Vector2(head_rx * 0.82, 2.2 * s), Color("#e2e4de"), 2.4 * s, true)
		# 小红发夹（囡囡/少女）
		if bool(opts.get("hairclip", false)):
			canvas.draw_rect(Rect2(head_c.x + 5.2 * s, head_c.y - 8.2 * s, 4.6 * s, 2.4 * s), Color("#d64e42"))


static func _draw_arm(canvas: CanvasItem, shoulder: Vector2, hand: Vector2, sleeve_col: Color, skin_col: Color, s: float) -> void:
	var dir: Vector2 = hand - shoulder
	var perp: Vector2 = Vector2(-dir.y, dir.x).normalized() if dir.length() > 0.1 else Vector2(1.0, 0.0)
	var w0: float = 3.2 * s
	var w1: float = 2.4 * s
	var poly := PackedVector2Array([
		shoulder + perp * w0,
		shoulder - perp * w0,
		hand - perp * w1,
		hand + perp * w1,
	])
	canvas.draw_colored_polygon(poly, sleeve_col)
	canvas.draw_polyline(poly, INK, 1.15, true)
	# 袖口
	canvas.draw_line(hand - perp * w1, hand + perp * w1, sleeve_col.lightened(0.18), 1.4 * s, true)
	# 圆润手掌
	canvas.draw_circle(hand, 2.8 * s, skin_col)
	canvas.draw_arc(hand, 2.8 * s, 0.0, TAU, 10, INK, 0.95, true)


static func _draw_guitar_prop(canvas: CanvasItem, body_c: Vector2, s: float) -> void:
	# 琴颈斜跨向右上方 + 经典葫芦双圆木吉他琴身 + 音孔与琴弦
	var neck_end := body_c + Vector2(22.0 * s, -28.0 * s)
	canvas.draw_line(body_c + Vector2(-2.0 * s, 2.0 * s), neck_end, Color("#4a2d1b"), 4.6 * s, true)
	canvas.draw_line(body_c + Vector2(-2.0 * s, 2.0 * s), neck_end, Color("#b89566"), 1.2 * s, true)
	canvas.draw_circle(neck_end, 3.2 * s, Color("#3a2214"))
	# 吉他共鸣箱（下圆+上圆+边线）
	var lower_c := body_c + Vector2(-7.0 * s, 6.0 * s)
	var upper_c := body_c + Vector2(-1.0 * s, -2.5 * s)
	canvas.draw_circle(lower_c, 10.2 * s, Color("#a66739"))
	canvas.draw_circle(upper_c, 7.6 * s, Color("#b2703f"))
	canvas.draw_arc(lower_c, 10.2 * s, 0.0, TAU, 16, INK, 1.3, true)
	canvas.draw_arc(upper_c, 7.6 * s, 0.0, TAU, 14, INK, 1.2, true)
	canvas.draw_circle(body_c + Vector2(-4.0 * s, 2.0 * s), 3.6 * s, Color("#241710"))
	canvas.draw_arc(body_c + Vector2(-4.0 * s, 2.0 * s), 4.6 * s, 0.0, TAU, 12, Color("#ebd3a2"), 1.0, true)
	canvas.draw_line(lower_c + Vector2(-3.0 * s, 3.0 * s), lower_c + Vector2(2.0 * s, 5.5 * s), Color("#2c1b12"), 2.0 * s)
