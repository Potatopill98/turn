extends RefCounted

## 《Turn（转变）》国庆七日无缝开放老镇统一 100% 程序化 2D 渲染器。
## 覆盖全部 12 处连通场景（0~7 现实老镇、8~10 三段人物梦境、11 狼城罐头厂尾声），
## 具备四时段（清晨/午后/傍晚/深夜）真实光影氛围、零外部位图依赖，以及严格防重叠中文标注系统。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const ArtKit = preload("res://ui/art_kit.gd")
const Act1Art = preload("res://act1/act1_art.gd")
const Act2Art = preload("res://act2/act2_art.gd")
const Act3Art = preload("res://act3/act3_art.gd")
const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const HometownState = preload("res://town/hometown_state.gd")

const INK: Color = ProceduralArt.INK
const INK_DARK: Color = ProceduralArt.INK_DARK
const PAPER: Color = ProceduralArt.PAPER
const PAPER_WARM: Color = ProceduralArt.PAPER_WARM
const GOLD: Color = ProceduralArt.GOLD
const GOLD_DIM: Color = ProceduralArt.GOLD_DIM
const RED: Color = ProceduralArt.RED
const GREEN: Color = ProceduralArt.GREEN
const SKIN: Color = ProceduralArt.SKIN
const COAT: Color = ProceduralArt.COAT
const HAIR: Color = ProceduralArt.HAIR

const LABEL_SAFE_TOP: float = 56.0
const LABEL_SAFE_BOTTOM: float = 524.0
const LABEL_SAFE_MARGIN_X: float = 10.0

const AREA_BUS_STOP: int = 0
const AREA_STREET_END: int = 1
const AREA_OLD_HOME: int = 2
const AREA_BEDROOM: int = 3
const AREA_CHEN_SHOP: int = 4
const AREA_EAST_BRIDGE: int = 5
const AREA_PLAYGROUND: int = 6
const AREA_WU_SHOP: int = 7
const AREA_CHEN_DREAM: int = 8
const AREA_ZHOU_DREAM: int = 9
const AREA_WU_DREAM: int = 10
const AREA_CANNERY: int = 11

static var debug_capture_labels: bool = false
static var debug_captured_labels: Array[Dictionary] = []


# ==============================================================================
# 公共查询与分发接口
# ==============================================================================
static func get_area_size(area_idx: int) -> Vector2:
	match area_idx:
		0: return Vector2(960.0, 540.0)
		1: return Vector2(1860.0, 580.0)
		2: return Vector2(960.0, 540.0)
		3: return Vector2(960.0, 540.0)
		4: return Vector2(1480.0, 540.0)
		5: return Vector2(1480.0, 540.0)
		6: return Vector2(1480.0, 560.0)
		7: return Vector2(960.0, 540.0)
		8: return Vector2(960.0, 540.0)
		9: return Vector2(960.0, 540.0)
		10: return Vector2(1480.0, 540.0)
		11: return Vector2(960.0, 540.0)
	return Vector2(960.0, 540.0)


static func get_time_palette(slot: int) -> Dictionary:
	var s: int = clampi(slot, 0, 3)
	match s:
		0: # 清晨：微凉淡桃地平线与薄雾晨光
			return {
				"sky_top": Color("#698aa0"),
				"sky_mid": Color("#9db8bc"),
				"sky_bot": Color("#ebd1b2"),
				"ambient_tint": Color(0.95, 0.94, 0.92, 0.08),
				"lamp_alpha": 0.20,
				"shadow_alpha": 0.22,
				"sun_or_moon_pos": Vector2(780.0, 126.0),
				"sun_color": Color("#fce3b0"),
				"hill_far": Color("#7c959a"),
				"hill_near": Color("#5d7574"),
				"ground_road": Color("#9b9589"),
				"ground_grass": Color("#637962"),
				"window_glow": Color(1.0, 0.88, 0.62, 0.26),
				"shaft_color": Color(1.0, 0.90, 0.72, 0.13),
				"is_night": false,
			}
		1: # 午后：澄明暖米日光与清晰叶影
			return {
				"sky_top": Color("#668ea0"),
				"sky_mid": Color("#a4babc"),
				"sky_bot": Color("#e6dabd"),
				"ambient_tint": Color(1.0, 0.95, 0.84, 0.05),
				"lamp_alpha": 0.0,
				"shadow_alpha": 0.30,
				"sun_or_moon_pos": Vector2(720.0, 88.0),
				"sun_color": Color("#fff2cc"),
				"hill_far": Color("#768f8e"),
				"hill_near": Color("#5c7672"),
				"ground_road": Color("#a49c8b"),
				"ground_grass": Color("#697d5e"),
				"window_glow": Color(0.96, 0.90, 0.74, 0.12),
				"shaft_color": Color(1.0, 0.92, 0.68, 0.14),
				"is_night": false,
			}
		2: # 傍晚：橘红暮紫晚霞与暖黄窗灯
			return {
				"sky_top": Color("#45354e"),
				"sky_mid": Color("#a85b45"),
				"sky_bot": Color("#ec9a56"),
				"ambient_tint": Color(0.95, 0.56, 0.28, 0.12),
				"lamp_alpha": 0.70,
				"shadow_alpha": 0.26,
				"sun_or_moon_pos": Vector2(768.0, 158.0),
				"sun_color": Color("#ffba6b"),
				"hill_far": Color("#5c4248"),
				"hill_near": Color("#453237"),
				"ground_road": Color("#866b55"),
				"ground_grass": Color("#544936"),
				"window_glow": Color(1.0, 0.79, 0.42, 0.78),
				"shaft_color": Color(1.0, 0.68, 0.34, 0.16),
				"is_night": false,
			}
		_: # 深夜：深靛墨夜、清冷月光、街灯金池与店门微光
			return {
				"sky_top": Color("#0b1220"),
				"sky_mid": Color("#142033"),
				"sky_bot": Color("#233042"),
				"ambient_tint": Color(0.06, 0.10, 0.18, 0.24),
				"lamp_alpha": 1.0,
				"shadow_alpha": 0.42,
				"sun_or_moon_pos": Vector2(760.0, 82.0),
				"sun_color": Color("#e8eff7"),
				"hill_far": Color("#16202e"),
				"hill_near": Color("#101824"),
				"ground_road": Color("#3f454f"),
				"ground_grass": Color("#1c2623"),
				"window_glow": Color(1.0, 0.80, 0.44, 0.88),
				"shaft_color": Color(0.62, 0.78, 0.96, 0.15),
				"is_night": true,
			}


static func draw_area(canvas: CanvasItem, font: Font, area_idx: int, elapsed: float, state: Dictionary = {}) -> void:
	if debug_capture_labels:
		debug_captured_labels.clear()
	var f: Font = font if font != null else ThemeKit.font()
	match area_idx:
		0: draw_area_0_bus_stop(canvas, f, elapsed, state)
		1: draw_area_1_main_street(canvas, f, elapsed, state)
		2: draw_area_2_old_home(canvas, f, elapsed, state)
		3: draw_area_3_bedroom(canvas, f, elapsed, state)
		4: draw_area_4_chen_shop(canvas, f, elapsed, state)
		5: draw_area_5_east_bridge(canvas, f, elapsed, state)
		6: draw_area_6_playground(canvas, f, elapsed, state)
		7: draw_area_7_wu_shop(canvas, f, elapsed, state)
		8: draw_area_8_chen_dream(canvas, f, elapsed, state)
		9: draw_area_9_zhou_dream(canvas, f, elapsed, state)
		10: draw_area_10_wu_dream(canvas, f, elapsed, state)
		11: draw_area_11_factory(canvas, f, elapsed, state)
		_: draw_area_0_bus_stop(canvas, f, elapsed, state)


# ==============================================================================
# 标签安全布局系统（严格 y=56..524, x=10..scene_w-10，零重叠）
# ==============================================================================
static func _clamp_pill(r: Rect2, scene_w: float) -> Rect2:
	var max_x: float = maxf(LABEL_SAFE_MARGIN_X, scene_w - LABEL_SAFE_MARGIN_X - r.size.x)
	var max_y: float = maxf(LABEL_SAFE_TOP, LABEL_SAFE_BOTTOM - r.size.y)
	var cx: float = clampf(r.position.x, LABEL_SAFE_MARGIN_X, max_x)
	var cy: float = clampf(r.position.y, LABEL_SAFE_TOP, max_y)
	return Rect2(cx, cy, r.size.x, r.size.y)


static func _hits_any(cand: Rect2, placed: Array[Rect2], pad: float = 2.0) -> bool:
	var grown: Rect2 = cand.grow(pad)
	for i in placed.size():
		var prev: Rect2 = placed[i]
		if grown.intersects(prev):
			return true
	return false


static func _place_pill(
	canvas: CanvasItem,
	font: Font,
	placed: Array[Rect2],
	scene_w: float,
	anchor: Vector2,
	text: String,
	color: Color = PAPER,
	px: int = 11
) -> Rect2:
	if font == null or text.is_empty():
		return Rect2()
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var pw: float = sz.x + 14.0
	var ph: float = float(px) + 8.0
	var base: Rect2 = _clamp_pill(Rect2(anchor.x - pw * 0.5, anchor.y - ph * 0.5, pw, ph), scene_w)
	var chosen: Rect2 = base
	if _hits_any(chosen, placed, 2.0):
		var offsets: Array[Vector2] = [
			Vector2(0.0, -24.0), Vector2(0.0, 24.0),
			Vector2(0.0, -48.0), Vector2(0.0, 48.0),
			Vector2(-68.0, 0.0), Vector2(68.0, 0.0),
			Vector2(-68.0, -24.0), Vector2(68.0, -24.0),
			Vector2(-68.0, 24.0), Vector2(68.0, 24.0),
			Vector2(0.0, -72.0), Vector2(0.0, 72.0),
			Vector2(-124.0, 0.0), Vector2(124.0, 0.0),
			Vector2(-124.0, -28.0), Vector2(124.0, -28.0),
			Vector2(-124.0, 28.0), Vector2(124.0, 28.0),
			Vector2(0.0, -96.0), Vector2(0.0, 96.0),
			Vector2(-180.0, -32.0), Vector2(180.0, -32.0),
			Vector2(-180.0, 32.0), Vector2(180.0, 32.0),
			Vector2(0.0, -124.0), Vector2(0.0, 124.0),
		]
		var found: bool = false
		for oi in offsets.size():
			var off: Vector2 = offsets[oi]
			var cand: Rect2 = _clamp_pill(Rect2(base.position + off, base.size), scene_w)
			if not _hits_any(cand, placed, 2.0):
				chosen = cand
				found = true
				break
		if not found:
			var x_shifts: Array[float] = [0.0, -84.0, 84.0, -168.0, 168.0, -252.0, 252.0]
			var step_y: float = ph + 5.0
			for xi in x_shifts.size():
				var sx: float = base.position.x + x_shifts[xi]
				var sy: float = LABEL_SAFE_TOP
				while sy + ph <= LABEL_SAFE_BOTTOM:
					var cand_g: Rect2 = _clamp_pill(Rect2(sx, sy, pw, ph), scene_w)
					if not _hits_any(cand_g, placed, 2.0):
						chosen = cand_g
						found = true
						break
					sy += step_y
				if found:
					break
	placed.append(chosen)
	if debug_capture_labels:
		debug_captured_labels.append({"text": text, "rect": chosen})
	canvas.draw_rect(chosen, Color(0.08, 0.11, 0.13, 0.88))
	canvas.draw_rect(chosen, Color(color, 0.52), false, 1.1)
	canvas.draw_string(
		font,
		Vector2(chosen.position.x + 7.0, chosen.position.y + chosen.size.y - 5.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		color
	)
	return chosen


# ==============================================================================
# 状态解析与通用绘制辅助
# ==============================================================================
static func _slot_of(state: Dictionary) -> int:
	if state.has("slot"):
		return clampi(int(state.get("slot", 1)), 0, 3)
	var hs_v: Variant = state.get("hometown_state", null)
	if hs_v is HometownState:
		return clampi((hs_v as HometownState).slot, 0, 3)
	return 1


static func _day_of(state: Dictionary) -> int:
	if state.has("day"):
		return clampi(int(state.get("day", 1)), 1, 6)
	var hs_v: Variant = state.get("hometown_state", null)
	if hs_v is HometownState:
		return clampi((hs_v as HometownState).day, 1, 6)
	return 1


static func _npc_pose(state: Dictionary, npc_key: String, expected_area: int, fallback: String = "") -> String:
	var direct_v: Variant = state.get(npc_key, null)
	if direct_v is Dictionary:
		var dd: Dictionary = direct_v as Dictionary
		if not dd.has("area") or int(dd.get("area", expected_area)) == expected_area:
			return str(dd.get("pose", fallback))
		return ""
	# 优先以日程表所在区域判定（避免跨区域 flat_key 如游乐场 zhou_pose 误掩盖废品站老周）
	var sched_v: Variant = state.get("schedule", state.get("npc_schedule", null))
	if sched_v is Dictionary and not (sched_v as Dictionary).is_empty():
		var sched: Dictionary = sched_v as Dictionary
		if sched.has(npc_key):
			var entry_v: Variant = sched.get(npc_key, null)
			if entry_v is Dictionary:
				var ed: Dictionary = entry_v as Dictionary
				if int(ed.get("area", -1)) == expected_area:
					return str(ed.get("pose", fallback))
				return ""
		return ""
	var hs_v: Variant = state.get("hometown_state", null)
	if hs_v is HometownState:
		var hs_sched: Dictionary = (hs_v as HometownState).get_npc_schedule()
		if hs_sched.has(npc_key):
			var hed: Dictionary = hs_sched.get(npc_key, {}) as Dictionary
			if int(hed.get("area", -1)) == expected_area:
				return str(hed.get("pose", fallback))
		return ""
	var flat_key: String = npc_key + "_pose"
	if state.has(flat_key):
		return str(state.get(flat_key, ""))
	return fallback


static func _draw_sky_bands(canvas: CanvasItem, scene_w: float, sky_h: float, slot: int, pal: Dictionary, elapsed: float) -> void:
	var sky_top: Color = pal["sky_top"] as Color
	var sky_mid: Color = pal["sky_mid"] as Color
	var sky_bot: Color = pal["sky_bot"] as Color
	var mid_y: float = sky_h * 0.54
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 0.0, scene_w, mid_y + 1.0), sky_top, sky_mid, 8)
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, mid_y, scene_w, sky_h - mid_y + 1.0), sky_mid, sky_bot, 8)

	var orb_base: Vector2 = pal["sun_or_moon_pos"] as Vector2
	var orb_x: float = orb_base.x * (scene_w / 960.0)
	var orb_y: float = clampf(orb_base.y, 48.0, sky_h - 24.0)
	var orb := Vector2(orb_x, orb_y)
	var sun_col: Color = pal["sun_color"] as Color

	if slot == 3:
		# 深夜星点、微芒与弯月
		var star_count: int = int(scene_w / 42.0)
		for si in star_count:
			var sf: float = float(si)
			var sx: float = fposmod(sf * 89.3 + 28.0, scene_w - 40.0) + 20.0
			var sy: float = 18.0 + fposmod(sf * 37.1, maxf(24.0, sky_h - 48.0))
			var tw: float = 0.34 + 0.42 * (0.5 + 0.5 * sin(elapsed * 2.1 + sf * 1.7))
			var sr: float = 1.2 + float(si % 2) * 0.55
			canvas.draw_circle(Vector2(sx, sy), sr, Color(0.90, 0.94, 1.0, tw))
			if si % 5 == 0 and tw > 0.58:
				canvas.draw_line(Vector2(sx - 3.2, sy), Vector2(sx + 3.2, sy), Color(0.94, 0.96, 1.0, tw * 0.55), 0.9)
				canvas.draw_line(Vector2(sx, sy - 3.2), Vector2(sx, sy + 3.2), Color(0.94, 0.96, 1.0, tw * 0.55), 0.9)
		ArtKit.draw_soft_glow(canvas, orb, 44.0, Color(0.68, 0.80, 0.96), 0.22, 6)
		canvas.draw_circle(orb, 14.0, Color(sun_col.r, sun_col.g, sun_col.b, 0.90))
		canvas.draw_circle(orb + Vector2(6.0, -3.0), 12.2, sky_top.lerp(sky_mid, 0.25))
	else:
		# 清晨/午后/傍晚暖阳光晕与蓬松绘本卷云
		var halo_a: float = 0.24 if slot == 2 else (0.18 if slot == 0 else 0.16)
		ArtKit.draw_soft_glow(canvas, orb, 82.0, sun_col, halo_a, 7)
		canvas.draw_circle(orb, 16.0, Color(sun_col.r, sun_col.g, sun_col.b, 0.70))
		var cloud_lit: Color = Color("#fff5e6") if slot == 0 else (Color("#ffba78") if slot == 2 else Color("#fffdf6"))
		var cloud_sh: Color = Color("#c8b6ad") if slot == 0 else (Color("#b86b52") if slot == 2 else Color("#cbd6db"))
		var c_count: int = maxi(4, int(scene_w / 280.0))
		for ci in c_count:
			var cf: float = float(ci)
			var cx: float = fposmod(cf * 290.0 + elapsed * (4.8 + float(ci % 3) * 1.8), scene_w + 260.0) - 130.0
			var cy: float = 44.0 + float((ci * 29) % maxi(22, int(sky_h * 0.44)))
			var sc_c: float = 1.0 + float(ci % 3) * 0.25
			ArtKit.draw_cloud_cluster(canvas, Vector2(cx, cy), sc_c, cloud_lit, cloud_sh, 0.48 if slot == 2 else 0.40)


static func _draw_soft_glow(canvas: CanvasItem, center: Vector2, radius: float, col: Color, alpha: float, rings: int = 6) -> void:
	if alpha <= 0.005 or radius <= 0.0:
		return
	for i in rings:
		var t: float = float(i) / float(rings)
		var r: float = radius * (1.0 - t * 0.80)
		var a: float = (alpha / float(rings)) * (0.55 + t * 0.90)
		canvas.draw_circle(center, r, Color(col.r, col.g, col.b, a))


static func _draw_streetlamp(canvas: CanvasItem, base: Vector2, height: float, lamp_alpha: float, elapsed: float) -> void:
	var top := Vector2(base.x, base.y - height)
	canvas.draw_rect(Rect2(base.x - 3.0, top.y, 6.0, height), Color("#3f494f"))
	canvas.draw_line(top + Vector2(-2.0, 4.0), top + Vector2(14.0, 0.0), Color("#3f494f"), 3.0, true)
	var bulb := top + Vector2(14.0, 4.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		bulb + Vector2(-8.0, -3.0), bulb + Vector2(8.0, -3.0),
		bulb + Vector2(5.0, -8.0), bulb + Vector2(-5.0, -8.0),
	]), Color("#2e363b"))
	if lamp_alpha > 0.04:
		var pulse: float = 0.92 + 0.08 * sin(elapsed * 2.8 + base.x * 0.03)
		var la: float = lamp_alpha * pulse
		# 地面暖黄椭圆光池
		canvas.draw_set_transform(Vector2(bulb.x, base.y + 18.0), 0.0, Vector2(1.0, 0.34))
		canvas.draw_circle(Vector2.ZERO, 66.0, Color(1.0, 0.78, 0.38, 0.18 * la))
		canvas.draw_circle(Vector2.ZERO, 34.0, Color(1.0, 0.86, 0.52, 0.24 * la))
		canvas.draw_set_transform(Vector2.ZERO)
		# 光锥与灯晕
		canvas.draw_colored_polygon(PackedVector2Array([
			bulb + Vector2(-5.0, 2.0), bulb + Vector2(5.0, 2.0),
			Vector2(bulb.x + 56.0, base.y + 22.0), Vector2(bulb.x - 56.0, base.y + 22.0),
		]), Color(1.0, 0.82, 0.44, 0.11 * la))
		_draw_soft_glow(canvas, bulb, 34.0, Color("#f8cf76"), 0.44 * la, 6)
		canvas.draw_circle(bulb, 5.2, Color("#fff3cf", clampf(la * 1.1, 0.0, 1.0)))
		# 夜晚微绕灯光盘旋的飞蛾
		if lamp_alpha > 0.75:
			for mi in 3:
				var mf: float = float(mi)
				var ma: float = elapsed * (2.6 + mf * 0.6) + mf * 2.1 + base.x * 0.01
				var mp := bulb + Vector2(cos(ma) * (12.0 + mf * 5.0), 6.0 + sin(ma * 1.4) * 6.0)
				canvas.draw_circle(mp, 1.4, Color("#faecc0", 0.72))
	else:
		canvas.draw_circle(bulb, 4.2, Color("#737d82"))


static func _draw_autumn_tree(canvas: CanvasItem, base: Vector2, scale_f: float, slot: int, elapsed: float, phase: float) -> void:
	var dark_f: float = 0.52 if slot == 3 else (0.18 if slot == 2 else 0.0)
	var base_leaf: Color = Color("#547857").lerp(Color("#8c6b3f"), 0.52 if slot == 2 else 0.18).darkened(dark_f)
	var hi_leaf: Color = Color("#799c68").lerp(Color("#c48b48"), 0.58 if slot == 2 else 0.24).darkened(dark_f * 0.85)
	var trunk_c: Color = Color("#5e4738").darkened(dark_f)
	ArtKit.draw_layered_tree(canvas, base, scale_f, base_leaf, hi_leaf, trunk_c, elapsed, phase)


static func _draw_minibus(canvas: CanvasItem, font: Font, center: Vector2, elapsed: float, slot: int) -> void:
	var bus := Rect2(center.x - 88.0, center.y - 44.0, 176.0, 78.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(center.x, bus.end.y + 4.0), 92.0, 0.32)

	# 车尾晨雾尾气轻烟
	for pi in 4:
		var t: float = fposmod(elapsed * 0.55 + float(pi) * 0.25, 1.0)
		var px: float = bus.position.x - 6.0 - t * 44.0
		var py: float = bus.end.y - 10.0 - t * 18.0 + sin(elapsed * 2.8 + float(pi)) * 2.2
		canvas.draw_circle(Vector2(px, py), 4.0 + t * 9.0, Color(0.90, 0.91, 0.88, (1.0 - t) * 0.26))

	# 柔和脉冲车前灯与暖黄光锥
	var head_p: float = 0.78 + 0.22 * sin(elapsed * 3.6)
	var cone_a: float = (0.34 if slot == 3 else 0.22) * head_p
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(bus.end.x, bus.end.y - 22.0),
		Vector2(bus.end.x, bus.end.y - 10.0),
		Vector2(bus.end.x + 118.0, bus.end.y + 14.0),
		Vector2(bus.end.x + 118.0, bus.end.y - 38.0),
	]), Color(1.0, 0.90, 0.56, cone_a))
	_draw_soft_glow(canvas, Vector2(bus.end.x, bus.end.y - 16.0), 22.0 * head_p, Color("#ffe89c"), 0.42 * head_p, 5)

	# 青白中巴车身与行李架
	canvas.draw_line(Vector2(bus.position.x + 14.0, bus.position.y - 4.0), Vector2(bus.end.x - 24.0, bus.position.y - 4.0), Color("#364247"), 2.0)
	canvas.draw_rect(bus, Color("#3f6066"))
	canvas.draw_rect(Rect2(bus.position.x, bus.position.y + 38.0, bus.size.x, 16.0), Color("#ebe2ce"))
	canvas.draw_rect(Rect2(bus.position.x, bus.position.y + 54.0, bus.size.x, 7.0), Color("#b85343"))
	canvas.draw_rect(bus, INK, false, 1.8)

	# 侧车窗与前挡风玻璃
	for wi in 3:
		var wx: float = bus.position.x + 12.0 + float(wi) * 39.0
		var wr := Rect2(wx, bus.position.y + 10.0, 31.0, 22.0)
		canvas.draw_rect(wr, Color("#98b9bf"))
		canvas.draw_line(wr.position + Vector2(4.0, 18.0), wr.position + Vector2(14.0, 4.0), Color(1.0, 0.98, 0.92, 0.28), 2.2)
		canvas.draw_rect(wr, INK, false, 1.1)
	var wind := Rect2(bus.end.x - 40.0, bus.position.y + 9.0, 34.0, 24.0)
	canvas.draw_rect(wind, Color("#add1d9"))
	canvas.draw_line(Vector2(wind.position.x + 7.0, wind.end.y - 2.0), Vector2(wind.position.x + 15.0, wind.position.y + 7.0), INK, 1.4)
	canvas.draw_line(Vector2(wind.position.x + 19.0, wind.end.y - 2.0), Vector2(wind.position.x + 27.0, wind.position.y + 7.0), INK, 1.4)
	canvas.draw_rect(wind, INK, false, 1.2)

	# 线路铭牌
	var plate := Rect2(bus.position.x + 20.0, bus.position.y + 39.0, 88.0, 14.0)
	canvas.draw_rect(plate, Color("#faf4e6"))
	canvas.draw_rect(plate, Color("#85362c"), false, 1.0)
	if font != null:
		canvas.draw_string(font, plate.position + Vector2(6.0, 11.0), "老镇 → 狼城", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8a2f26"))

	# 前车灯与前后轮
	canvas.draw_rect(Rect2(bus.end.x - 5.0, bus.end.y - 21.0, 7.0, 10.0), Color("#fff5c2"))
	for wx_off: float in PackedFloat32Array([36.0, 138.0]):
		var wc := Vector2(bus.position.x + wx_off, bus.end.y)
		canvas.draw_circle(wc, 13.0, Color("#1c2024"))
		canvas.draw_circle(wc, 6.2, Color("#9aa4a8"))
		canvas.draw_circle(wc, 2.2, Color("#3a4246"))


static func _draw_vintage_radio(canvas: CanvasItem, center: Vector2, elapsed: float, glowing: bool) -> void:
	var r := Rect2(center.x - 24.0, center.y - 16.0, 48.0, 30.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(center.x, r.end.y + 2.0), 26.0, 0.28)
	if glowing:
		var p: float = 0.85 + 0.15 * sin(elapsed * 3.8)
		_draw_soft_glow(canvas, center + Vector2(6.0, -2.0), 34.0, Color("#f7c86a"), 0.34 * p, 6)
	# 拉杆天线
	canvas.draw_line(Vector2(r.end.x - 7.0, r.position.y), Vector2(r.end.x + 8.0, r.position.y - 24.0), Color("#bfc8cc"), 1.6, true)
	canvas.draw_circle(Vector2(r.end.x + 8.0, r.position.y - 24.0), 2.0, Color("#dce4e8"))
	# 柔和电波弧线
	var wp: float = fposmod(elapsed * 0.9, 1.0)
	canvas.draw_arc(Vector2(r.end.x + 8.0, r.position.y - 24.0), 6.0 + wp * 12.0, -PI * 0.72, -PI * 0.10, 10, Color(GOLD, (1.0 - wp) * 0.65), 1.2, true)
	# 木壳机身
	canvas.draw_rect(r, Color("#6b4c36"))
	canvas.draw_rect(Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, r.size.y - 4.0), Color("#7d5b42"))
	canvas.draw_rect(r, INK, false, 1.5)
	# 左侧扬声器格栅
	canvas.draw_rect(Rect2(r.position.x + 5.0, r.position.y + 5.0, 18.0, 20.0), Color("#382b22"))
	for gi in 5:
		var gy: float = r.position.y + 8.0 + float(gi) * 3.5
		canvas.draw_line(Vector2(r.position.x + 7.0, gy), Vector2(r.position.x + 21.0, gy), Color("#9c8566"), 1.1)
	# 右上暖黄调频刻度窗
	var dial := Rect2(r.position.x + 26.0, r.position.y + 5.0, 17.0, 10.0)
	var da: float = 0.72 + 0.24 * sin(elapsed * 4.2) if glowing else 0.35
	canvas.draw_rect(dial, Color(0.98, 0.80, 0.42, da))
	canvas.draw_rect(dial, INK, false, 1.0)
	var needle_x: float = dial.position.x + 5.0 + (sin(elapsed * 0.7) * 0.5 + 0.5) * 8.0
	canvas.draw_line(Vector2(needle_x, dial.position.y + 1.0), Vector2(needle_x, dial.end.y - 1.0), RED, 1.3)
	# 右下两个旋钮
	canvas.draw_circle(Vector2(r.position.x + 30.5, r.position.y + 21.0), 3.2, Color("#2c2926"))
	canvas.draw_circle(Vector2(r.position.x + 39.5, r.position.y + 21.0), 3.2, Color("#2c2926"))
	canvas.draw_circle(Vector2(r.position.x + 30.5, r.position.y + 21.0), 1.0, GOLD_DIM)
	canvas.draw_circle(Vector2(r.position.x + 39.5, r.position.y + 21.0), 1.0, GOLD_DIM)


static func _draw_electric_scooter(canvas: CanvasItem, base: Vector2, elapsed: float, highlighted: bool, show_poncho: bool = true) -> void:
	## 100% 程序化绘制吴叔的旧电动车（前筐折叠蓝雨衣、磨损胶把、双轮停驻路口）。
	ProceduralArt.draw_ground_shadow(canvas, base + Vector2(0.0, 2.0), 30.0, 0.28)
	if highlighted:
		var pulse: float = 0.22 + 0.14 * sin(elapsed * 3.6)
		_draw_soft_glow(canvas, base + Vector2(0.0, -22.0), 34.0, GOLD, pulse, 6)

	var rear_w: Vector2 = base + Vector2(-17.0, -8.0)
	var front_w: Vector2 = base + Vector2(18.0, -8.0)
	# 后支架与前后轮胎
	canvas.draw_line(base + Vector2(-6.0, -11.0), base + Vector2(-10.0, 1.0), Color("#374046"), 2.0)
	var wheel_pts: Array[Vector2] = [rear_w, front_w]
	for wc: Vector2 in wheel_pts:
		canvas.draw_circle(wc, 8.5, Color("#1a1f24"))
		canvas.draw_circle(wc, 4.3, Color("#99a4a8"))
		canvas.draw_circle(wc, 1.8, Color("#3a4246"))

	# 踏板与蓝灰车身护板
	canvas.draw_rect(Rect2(base.x - 16.0, base.y - 14.0, 32.0, 5.0), Color("#2c3438"))
	canvas.draw_colored_polygon(PackedVector2Array([
		base + Vector2(-24.0, -14.0),
		base + Vector2(-20.0, -26.0),
		base + Vector2(-4.0, -24.0),
		base + Vector2(-2.0, -13.0),
	]), Color("#3d5c6b"))
	canvas.draw_colored_polygon(PackedVector2Array([
		base + Vector2(6.0, -13.0),
		base + Vector2(11.0, -35.0),
		base + Vector2(18.0, -34.0),
		base + Vector2(16.0, -14.0),
	]), Color("#4b6e7e"))
	# 坐垫与后小货架
	canvas.draw_rect(Rect2(base.x - 21.0, base.y - 29.0, 18.0, 5.5), Color("#24292e"))
	canvas.draw_line(base + Vector2(-26.0, -24.0), base + Vector2(-20.0, -24.0), Color("#636f75"), 2.0)
	# 车把、圆灯与后视镜
	canvas.draw_line(base + Vector2(13.0, -34.0), base + Vector2(10.0, -45.0), Color("#8f9aa0"), 2.2)
	canvas.draw_line(base + Vector2(6.0, -45.0), base + Vector2(15.0, -46.0), Color("#242a2e"), 2.4)
	canvas.draw_line(base + Vector2(12.0, -45.0), base + Vector2(15.0, -52.0), Color("#5c676e"), 1.3)
	canvas.draw_circle(base + Vector2(16.0, -53.0), 2.5, Color("#b8c4ca"))
	canvas.draw_circle(base + Vector2(18.0, -32.0), 4.0, Color("#efe7ce"))
	canvas.draw_circle(base + Vector2(18.0, -32.0), 4.0, INK, false, 1.0)
	# 前金属网筐与折叠泛旧蓝雨衣
	var basket := Rect2(base.x + 17.0, base.y - 31.0, 12.0, 12.0)
	canvas.draw_rect(basket, Color("#2f383d", 0.55))
	if show_poncho:
		canvas.draw_rect(Rect2(basket.position.x + 1.5, basket.position.y + 2.0, 9.0, 8.0), Color("#4f7694"))
		canvas.draw_line(Vector2(basket.position.x + 2.0, basket.position.y + 5.0), Vector2(basket.end.x - 2.0, basket.position.y + 5.0), Color("#7ea6c4"), 1.2)
	canvas.draw_rect(basket, Color("#6b767d"), false, 1.2)


static func _draw_tang_sedan(canvas: CanvasItem, base: Vector2, elapsed: float, highlighted: bool) -> void:
	## 100% 程序化绘制唐棠的流线灰蓝色轿车（停靠路沿，与电动车微隔几步）。
	ProceduralArt.draw_ground_shadow(canvas, base + Vector2(0.0, 2.0), 68.0, 0.34)
	if highlighted:
		var pulse: float = 0.20 + 0.12 * sin(elapsed * 3.2)
		_draw_soft_glow(canvas, base + Vector2(0.0, -24.0), 58.0, GOLD, pulse, 6)

	var left_x: float = base.x - 62.0
	var top_y: float = base.y - 54.0
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(left_x, top_y + 28.0),
		Vector2(left_x + 18.0, top_y + 21.0),
		Vector2(left_x + 36.0, top_y + 2.0),
		Vector2(left_x + 92.0, top_y + 2.0),
		Vector2(left_x + 114.0, top_y + 21.0),
		Vector2(left_x + 124.0, top_y + 29.0),
		Vector2(left_x + 124.0, top_y + 47.0),
		Vector2(left_x, top_y + 47.0),
	]), Color("#4b667c"))
	# 车顶高光与车窗玻璃
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(left_x + 39.0, top_y + 6.0),
		Vector2(left_x + 89.0, top_y + 6.0),
		Vector2(left_x + 106.0, top_y + 21.0),
		Vector2(left_x + 24.0, top_y + 21.0),
	]), Color("#a9c6d6"))
	canvas.draw_line(Vector2(left_x + 63.0, top_y + 6.0), Vector2(left_x + 63.0, top_y + 44.0), Color("#304352"), 1.6)
	canvas.draw_line(Vector2(left_x + 34.0, top_y + 19.0), Vector2(left_x + 48.0, top_y + 7.0), Color(1.0, 1.0, 1.0, 0.50), 1.8)
	canvas.draw_line(Vector2(left_x + 4.0, top_y + 32.0), Vector2(left_x + 120.0, top_y + 32.0), Color("#8aa6ba", 0.68), 1.2)
	canvas.draw_rect(Rect2(left_x, top_y + 29.0, 8.0, 7.0), Color("#fae8b4"))
	canvas.draw_rect(Rect2(left_x + 118.0, top_y + 29.0, 6.0, 7.0), Color("#c94c42"))
	for wx_off: float in PackedFloat32Array([28.0, 96.0]):
		var wc := Vector2(left_x + wx_off, top_y + 48.0)
		canvas.draw_circle(wc, 10.5, Color("#191d21"))
		canvas.draw_circle(wc, 5.4, Color("#b8c4cc"))
		canvas.draw_circle(wc, 2.0, Color("#374046"))


static func _draw_labeled_pineapple_can(
	canvas: CanvasItem,
	pos: Vector2,
	w: float,
	h: float,
	has_yellow_label: bool,
	dented: bool,
	expired_mark: bool = false
) -> void:
	var r := Rect2(pos.x, pos.y, w, h)
	canvas.draw_rect(r, Color("#96a0a5") if dented else Color("#b8c4ca"))
	canvas.draw_rect(Rect2(pos.x + w * 0.68, pos.y, w * 0.32, h), Color("#788288", 0.66))
	canvas.draw_rect(Rect2(pos.x + w * 0.16, pos.y, 3.0, h), Color(1.0, 1.0, 1.0, 0.45))
	if has_yellow_label:
		var band_y: float = pos.y + h * 0.22
		var band_h: float = h * 0.54
		var lbl_c: Color = Color("#c89832") if dented else Color("#f2c641")
		canvas.draw_rect(Rect2(pos.x, band_y, w, band_h), lbl_c)
		canvas.draw_line(Vector2(pos.x, band_y), Vector2(pos.x + w, band_y), Color("#ad6f1e"), 1.0)
		canvas.draw_line(Vector2(pos.x, band_y + band_h), Vector2(pos.x + w, band_y + band_h), Color("#ad6f1e"), 1.0)
		# 凤梨果实与绿叶小徽记
		var emblem_c := Vector2(pos.x + w * 0.48, band_y + band_h * 0.54)
		canvas.draw_circle(emblem_c, 3.4, Color("#c96b24"))
		canvas.draw_line(emblem_c + Vector2(-2.2, -3.0), emblem_c + Vector2(0.0, -5.8), Color("#3c7848"), 1.3)
		canvas.draw_line(emblem_c + Vector2(2.2, -3.0), emblem_c + Vector2(0.0, -5.8), Color("#3c7848"), 1.3)
		if expired_mark:
			canvas.draw_line(Vector2(pos.x + 2.0, band_y + 2.0), Vector2(pos.x + w - 3.0, band_y + band_h - 2.0), Color("#7a2f26", 0.72), 1.3)
	if dented:
		canvas.draw_line(Vector2(pos.x + 2.0, pos.y + h * 0.52), Vector2(pos.x + w - 2.0, pos.y + h * 0.36), Color("#41484d", 0.72), 1.4)
	canvas.draw_line(Vector2(pos.x, pos.y + 1.5), Vector2(pos.x + w, pos.y + 1.5), Color("#e8f0f4", 0.85), 1.4)
	canvas.draw_rect(r, INK, false, 1.0)


# ==============================================================================
# AREA 0: 镇口 · 中巴站 (960 × 540)
# ==============================================================================
static func draw_area_0_bus_stop(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var lamp_a: float = float(pal["lamp_alpha"])
	var can_leave: bool = bool(state.get("can_leave", false))
	var hs_v: Variant = state.get("hometown_state", null)
	if not state.has("can_leave") and hs_v is HometownState:
		can_leave = (hs_v as HometownState).can_leave_for_wolf_city()

	# 1) 四时段天空与远山剪影
	_draw_sky_bands(canvas, 960.0, 240.0, slot, pal, elapsed)
	var far_hills := PackedVector2Array([
		Vector2(0.0, 240.0), Vector2(0.0, 178.0), Vector2(128.0, 146.0), Vector2(264.0, 166.0),
		Vector2(420.0, 130.0), Vector2(600.0, 160.0), Vector2(772.0, 134.0), Vector2(960.0, 152.0), Vector2(960.0, 240.0),
	])
	canvas.draw_colored_polygon(far_hills, pal["hill_far"] as Color)
	var near_hills := PackedVector2Array([
		Vector2(0.0, 240.0), Vector2(0.0, 196.0), Vector2(160.0, 164.0), Vector2(315.0, 186.0),
		Vector2(485.0, 154.0), Vector2(668.0, 178.0), Vector2(845.0, 158.0), Vector2(960.0, 176.0), Vector2(960.0, 240.0),
	])
	canvas.draw_colored_polygon(near_hills, pal["hill_near"] as Color)

	# 远处老镇青瓦屋顶轮廓
	var win_glow: Color = pal["window_glow"] as Color
	for i in 14:
		var rx: float = 16.0 + float(i) * 68.0
		var rw: float = 48.0 + float((i * 11) % 16)
		var rh: float = 22.0 + float((i * 17) % 24)
		var wall_c: Color = Color("#4c5a5c").darkened(0.55 if slot == 3 else (0.28 if slot == 2 else 0.0))
		var roof_c: Color = Color("#313c3f").darkened(0.55 if slot == 3 else (0.25 if slot == 2 else 0.0))
		canvas.draw_rect(Rect2(rx, 240.0 - rh, rw, rh), wall_c)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(rx - 5.0, 240.0 - rh + 1.0), Vector2(rx + rw * 0.5, 224.0 - rh), Vector2(rx + rw + 5.0, 240.0 - rh + 1.0),
		]), roof_c)
		if slot >= 2 and i % 3 == 1:
			canvas.draw_rect(Rect2(rx + rw * 0.36, 240.0 - rh + 8.0, 7.0, 7.0), win_glow)

	# 清晨薄雾带
	if slot == 0:
		for mi in 3:
			var mf: float = float(mi)
			var mx: float = fposmod(mf * 340.0 + elapsed * (8.0 + mf * 2.5), 1180.0) - 220.0
			canvas.draw_rect(Rect2(mx, 206.0 + mf * 12.0, 280.0, 14.0), Color(0.95, 0.94, 0.90, 0.20))

	# 2) 草坡与通往老街的青石板大道
	var grass_c: Color = pal["ground_grass"] as Color
	var road_dark: float = 0.45 if slot == 3 else (0.18 if slot == 2 else 0.0)
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 240.0, 960.0, 300.0), grass_c.lightened(0.08), grass_c.darkened(0.14), 8)
	ArtKit.draw_cobblestone_road(canvas, Rect2(0.0, 316.0, 960.0, 174.0), pal["ground_road"] as Color, road_dark)
	canvas.draw_rect(Rect2(0.0, 314.0, 960.0, 6.0), (pal["ground_road"] as Color).darkened(0.24))
	canvas.draw_rect(Rect2(0.0, 486.0, 960.0, 6.0), (pal["ground_road"] as Color).darkened(0.28))

	# 午后斜照暖光束
	if slot in [0, 1, 2]:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(580.0, 240.0), Vector2(820.0, 240.0), Vector2(650.0, 488.0), Vector2(410.0, 488.0),
		]), pal["shaft_color"] as Color)

	# 路边秋树与摇曳野草
	_draw_autumn_tree(canvas, Vector2(54.0, 284.0), 0.95, slot, elapsed, 0.2)
	_draw_autumn_tree(canvas, Vector2(604.0, 282.0), 1.05, slot, elapsed, 1.5)
	_draw_autumn_tree(canvas, Vector2(764.0, 276.0), 0.90, slot, elapsed, 2.7)
	for gi in 16:
		var gx: float = 24.0 + float(gi) * 58.0 + float((gi * 13) % 15)
		var gy: float = 304.0 if gi % 2 == 0 else 514.0
		if gy < 312.0 and gx > 90.0 and gx < 280.0:
			continue
		var sway: float = sin(elapsed * 2.2 + float(gi) * 0.9) * 3.0
		var gc: Color = (pal["ground_grass"] as Color).darkened(0.16)
		canvas.draw_line(Vector2(gx, gy), Vector2(gx - 3.0 + sway, gy - 12.0), gc, 1.7, true)
		canvas.draw_line(Vector2(gx + 3.0, gy), Vector2(gx + 4.0 + sway * 1.1, gy - 15.0), gc.lightened(0.12), 1.5, true)

	# 3) 中巴候车亭与发车时刻牌 (锚点 180, 310)
	var shelter_r := Rect2(102.0, 246.0, 156.0, 68.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(180.0, 318.0), 82.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(Rect2(106.0, 246.0, 6.0, 68.0), Color("#475156"))
	canvas.draw_rect(Rect2(248.0, 246.0, 6.0, 68.0), Color("#475156"))
	canvas.draw_rect(Rect2(110.0, 250.0, 140.0, 52.0), Color("#303a3e", 0.52))
	canvas.draw_rect(shelter_r, Color(INK, 0.35), false, 1.1)
	# 铁皮斜棚顶
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(92.0, 250.0), Vector2(106.0, 234.0), Vector2(256.0, 234.0), Vector2(268.0, 250.0),
	]), Color("#4b5a5f"))
	canvas.draw_rect(Rect2(92.0, 246.0, 176.0, 5.0), Color("#313c40"))
	# 候车木长凳
	canvas.draw_rect(Rect2(124.0, 298.0, 112.0, 10.0), Color("#7d5d40"))
	canvas.draw_rect(Rect2(124.0, 298.0, 112.0, 10.0), INK, false, 1.2)
	# 亭内时刻表看板 (居中于 180, 276)
	var sched_board := Rect2(118.0, 256.0, 124.0, 38.0)
	canvas.draw_rect(sched_board, Color("#efe5ce"))
	canvas.draw_rect(Rect2(sched_board.position.x, sched_board.position.y, sched_board.size.x, 11.0), Color("#365961"))
	canvas.draw_rect(sched_board, INK, false, 1.3)
	if font != null:
		canvas.draw_string(font, sched_board.position + Vector2(6.0, 9.5), "中巴发车时刻表", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PAPER)
		canvas.draw_string(font, sched_board.position + Vector2(6.0, 23.0), "10月7日 07:30", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
		canvas.draw_string(font, sched_board.position + Vector2(6.0, 34.5), "返狼城（镇口始发）", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, RED)
	# 候车亭檐下暖灯（傍晚/深夜亮起）
	if lamp_a > 0.05:
		_draw_soft_glow(canvas, Vector2(180.0, 254.0), 46.0, Color("#f7cc72"), 0.36 * lamp_a, 6)
		canvas.draw_circle(Vector2(180.0, 252.0), 4.0, Color("#fff2cc", lamp_a))
		canvas.draw_set_transform(Vector2(180.0, 336.0), 0.0, Vector2(1.0, 0.32))
		canvas.draw_circle(Vector2.ZERO, 88.0, Color(1.0, 0.80, 0.42, 0.16 * lamp_a))
		canvas.draw_set_transform(Vector2.ZERO)

	# 第 6 天清晨返程青白中巴车 (锚点 140, 358)
	if can_leave:
		_draw_minibus(canvas, font, Vector2(140.0, 358.0), elapsed, slot)

	# 4) 镇口红漆牌子「老镇」 (锚点 460, 326，微锈与剥漆细节)
	var sign_base := Vector2(460.0, 326.0)
	ProceduralArt.draw_ground_shadow(canvas, sign_base + Vector2(0.0, 4.0), 18.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(Rect2(sign_base.x - 4.5, sign_base.y - 68.0, 9.0, 68.0), Color("#5c4435"))
	canvas.draw_rect(Rect2(sign_base.x - 4.5, sign_base.y - 68.0, 9.0, 68.0), INK, false, 1.1)
	var red_board := Rect2(sign_base.x - 38.0, sign_base.y - 102.0, 76.0, 38.0)
	canvas.draw_rect(red_board, RED)
	canvas.draw_rect(red_board, PAPER, false, 2.0)
	# 锈斑与边角剥落白漆
	canvas.draw_circle(red_board.position + Vector2(8.0, 31.0), 5.5, Color("#6e3627", 0.72))
	canvas.draw_circle(red_board.position + Vector2(67.0, 8.0), 4.5, Color("#733b2c", 0.65))
	canvas.draw_colored_polygon(PackedVector2Array([
		red_board.position + Vector2(62.0, 32.0), red_board.position + Vector2(74.0, 28.0),
		red_board.position + Vector2(74.0, 36.0), red_board.position + Vector2(65.0, 36.0),
	]), Color("#cfc6b2", 0.78))
	if font != null:
		canvas.draw_string(font, red_board.position + Vector2(20.0, 25.0), "老镇", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)

	# 路边斑驳 0K 里程碑
	var mile := Rect2(520.0, 298.0, 22.0, 26.0)
	canvas.draw_rect(mile, Color("#c9c1b0"))
	canvas.draw_rect(Rect2(mile.position.x, mile.position.y, mile.size.x, 7.0), Color("#a85245"))
	canvas.draw_rect(mile, INK, false, 1.1)
	if font != null:
		canvas.draw_string(font, mile.position + Vector2(4.0, 20.0), "0K", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)

	# 5) 镇口东侧路灯、牌坊石柱与往老街指路牌 (锚点 875, 420)
	_draw_streetlamp(canvas, Vector2(812.0, 318.0), 108.0, lamp_a, elapsed)
	canvas.draw_rect(Rect2(856.0, 240.0, 16.0, 84.0), Color("#6d685f"))
	canvas.draw_rect(Rect2(900.0, 244.0, 16.0, 84.0), Color("#6d685f"))
	canvas.draw_rect(Rect2(846.0, 232.0, 78.0, 15.0), Color("#4a5553"))
	canvas.draw_rect(Rect2(846.0, 232.0, 78.0, 15.0), INK, false, 1.3)
	# 东行木质指路牌与地面金箭头
	canvas.draw_rect(Rect2(872.0, 366.0, 6.0, 42.0), Color("#594334"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(844.0, 356.0), Vector2(896.0, 356.0), Vector2(910.0, 368.0), Vector2(896.0, 380.0), Vector2(844.0, 380.0),
	]), Color("#364648"))
	canvas.draw_polyline(PackedVector2Array([
		Vector2(844.0, 356.0), Vector2(896.0, 356.0), Vector2(910.0, 368.0), Vector2(896.0, 380.0), Vector2(844.0, 380.0), Vector2(844.0, 356.0),
	]), GOLD_DIM, 1.3, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(846.0, 440.0), Vector2(880.0, 440.0), Vector2(880.0, 432.0), Vector2(900.0, 446.0),
		Vector2(880.0, 460.0), Vector2(880.0, 452.0), Vector2(846.0, 452.0),
	]), Color(GOLD, 0.74))

	# 6) 精简出口与返程标识（不遮挡建筑牌坊本身）
	if can_leave:
		_place_pill(canvas, font, placed, 960.0, Vector2(180.0, 214.0), "10月7日 · 返程中巴", GOLD, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(875.0, 420.0), "前往 小镇老街 →", GOLD, 12)


# ==============================================================================
# AREA 1: 小镇老街 (1860 × 580)
# ==============================================================================
static func draw_area_1_main_street(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var lamp_a: float = float(pal["lamp_alpha"])
	var win_glow: Color = pal["window_glow"] as Color
	var is_night: bool = (slot == 3)
	var dark_f: float = 0.44 if is_night else (0.16 if slot == 2 else 0.0)

	var chen_pose: String = _npc_pose(state, "chen", 1, "street_front" if slot == 1 else ("closed" if is_night else ""))
	var kids_pose: String = _npc_pose(state, "kids", 1, "square_play" if slot in [0, 1] else "")
	var zhou_pose: String = _npc_pose(state, "zhou", 1, "scrap_yard" if not is_night else "")
	var wu_pose: String = _npc_pose(state, "wu", 1, "street_bench" if slot == 1 else "")

	# 1) 四时段天空与远景屋脊
	_draw_sky_bands(canvas, 1860.0, 178.0, slot, pal, elapsed)
	for bi in 22:
		var bx: float = float(bi) * 86.0 - 10.0
		var bh: float = 28.0 + float((bi * 19) % 30)
		var bc: Color = Color("#6a797e").darkened(0.62 if is_night else (0.28 if slot == 2 else 0.0))
		canvas.draw_rect(Rect2(bx, 186.0 - bh, 78.0, bh), bc)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 4.0, 186.0 - bh), Vector2(bx + 39.0, 170.0 - bh), Vector2(bx + 82.0, 186.0 - bh),
		]), bc.darkened(0.16))

	# 街墙背景底带
	canvas.draw_rect(Rect2(0.0, 176.0, 1860.0, 162.0), Color("#b4a996").darkened(0.64 if is_night else (0.24 if slot == 2 else 0.0)))

	# 2) 主街石板路面 (y=338..532) 与南侧树影草带
	var road_c: Color = pal["ground_road"] as Color
	canvas.draw_rect(Rect2(0.0, 338.0, 1860.0, 28.0), road_c.lightened(0.06)) # 北侧石板人行道
	ArtKit.draw_cobblestone_road(canvas, Rect2(0.0, 366.0, 1860.0, 166.0), road_c, dark_f)
	var g_c: Color = pal["ground_grass"] as Color
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 532.0, 1860.0, 48.0), g_c, g_c.darkened(0.18), 5)
	canvas.draw_line(Vector2(0.0, 338.0), Vector2(1860.0, 338.0), road_c.darkened(0.32), 2.5)
	canvas.draw_line(Vector2(0.0, 366.0), Vector2(1860.0, 366.0), road_c.darkened(0.28), 2.0)
	canvas.draw_line(Vector2(0.0, 532.0), Vector2(1860.0, 532.0), road_c.darkened(0.32), 2.5)

	# 午后/傍晚斜射阳光束
	if slot in [0, 1, 2]:
		var beam_c: Color = pal["shaft_color"] as Color
		for bx_f: float in PackedFloat32Array([150.0, 520.0, 910.0, 1320.0, 1680.0]):
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(bx_f, 178.0), Vector2(bx_f + 110.0, 178.0), Vector2(bx_f - 25.0, 532.0), Vector2(bx_f - 135.0, 532.0),
			]), beam_c)

	# 3) 西端出口路牌 (68, 434)
	canvas.draw_rect(Rect2(44.0, 378.0, 7.0, 58.0), Color("#594435"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(20.0, 392.0), Vector2(34.0, 380.0), Vector2(82.0, 380.0), Vector2(82.0, 404.0), Vector2(34.0, 404.0),
	]), Color("#364546"))
	canvas.draw_rect(Rect2(34.0, 380.0, 48.0, 24.0), GOLD_DIM, false, 1.1)

	# 4) 老宅院门 (锚点 290, 332，带檐下暖灯笼)
	var home_wall := Rect2(188.0, 184.0, 204.0, 154.0)
	ArtKit.draw_plaster_wall(canvas, home_wall, Color("#c2b7a1"), dark_f)
	ArtKit.draw_tiled_roof(canvas, 188.0, 392.0, 190.0, 150.0, Color("#4c575e"), dark_f, 14.0)
	# 双扇绿木院门
	var hdoor := Rect2(246.0, 224.0, 88.0, 110.0)
	canvas.draw_rect(Rect2(hdoor.position.x - 7.0, hdoor.position.y - 6.0, hdoor.size.x + 14.0, hdoor.size.y + 6.0), Color("#594638").darkened(dark_f))
	canvas.draw_rect(hdoor, Color("#3d5c4c").darkened(dark_f))
	canvas.draw_rect(hdoor, INK, false, 1.6)
	canvas.draw_line(Vector2(290.0, 224.0), Vector2(290.0, 334.0), INK, 2.0)
	canvas.draw_circle(Vector2(278.0, 282.0), 3.6, GOLD_DIM)
	canvas.draw_circle(Vector2(302.0, 282.0), 3.6, GOLD_DIM)
	canvas.draw_rect(Rect2(240.0, 330.0, 100.0, 9.0), Color("#70685d").darkened(dark_f))
	# 檐下暖红灯笼
	var lan_sway: float = sin(elapsed * 1.8) * 2.2
	var lan_p := Vector2(348.0 + lan_sway, 224.0)
	canvas.draw_line(Vector2(348.0, 190.0), lan_p - Vector2(0.0, 9.0), INK, 1.2)
	_draw_soft_glow(canvas, lan_p, 26.0 + lamp_a * 28.0, Color("#f7aa4a"), 0.18 + lamp_a * 0.42, 6)
	canvas.draw_circle(lan_p, 8.0, Color("#c9543d").lerp(Color("#f59348"), lamp_a * 0.55))
	canvas.draw_rect(Rect2(lan_p.x - 4.5, lan_p.y - 9.5, 9.0, 3.0), GOLD_DIM)
	canvas.draw_rect(Rect2(lan_p.x - 4.5, lan_p.y + 7.0, 9.0, 3.0), GOLD_DIM)

	# 5) 老陈小卖部 (锚点 610, 330，条纹遮阳棚 / 深夜半闭卷帘门 / 老陈摇蒲扇)
	var cshop := Rect2(488.0, 178.0, 244.0, 158.0)
	ArtKit.draw_plaster_wall(canvas, cshop, Color("#dcd0b6"), dark_f)
	ArtKit.draw_tiled_roof(canvas, 488.0, 732.0, 182.0, 148.0, Color("#5a6664"), dark_f, 12.0)
	# 门匾
	canvas.draw_rect(Rect2(544.0, 188.0, 132.0, 26.0), Color("#36594c").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(544.0, 188.0, 132.0, 26.0), GOLD_DIM, false, 1.3)
	if font != null:
		canvas.draw_string(font, Vector2(568.0, 206.0), "老陈小卖部", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	# 红白条纹遮阳棚
	for sti in 10:
		var sx: float = 496.0 + float(sti) * 22.8
		var sc: Color = (Color("#b85445") if sti % 2 == 0 else PAPER).darkened(dark_f * 0.65)
		canvas.draw_rect(Rect2(sx, 222.0, 22.8, 22.0), sc)
		canvas.draw_circle(Vector2(sx + 11.4, 244.0), 4.6, sc)
	canvas.draw_rect(Rect2(496.0, 222.0, 228.0, 22.0), INK, false, 1.3)
	# 橱窗与店门
	var cwin := Rect2(506.0, 254.0, 72.0, 56.0)
	canvas.draw_rect(cwin, Color("#2c373a"))
	canvas.draw_rect(cwin.grow(-2.0), win_glow)
	canvas.draw_rect(cwin, INK, false, 1.3)
	var cdoor := Rect2(592.0, 250.0, 68.0, 86.0)
	var chen_closed_shutter: bool = is_night and (chen_pose == "closed" or chen_pose.is_empty())
	if chen_closed_shutter:
		canvas.draw_rect(cdoor, Color("#1f262a"))
		# 半拉下的铁皮卷帘门
		var shut := Rect2(cdoor.position.x, cdoor.position.y, cdoor.size.x, 62.0)
		canvas.draw_rect(shut, Color("#6b747a"))
		for sy in range(258, 312, 8):
			canvas.draw_line(Vector2(shut.position.x + 2.0, float(sy)), Vector2(shut.end.x - 2.0, float(sy)), Color("#475056"), 1.2)
		canvas.draw_rect(shut, INK, false, 1.3)
		# 门底一线暖光泄出
		canvas.draw_rect(Rect2(cdoor.position.x + 2.0, cdoor.end.y - 10.0, cdoor.size.x - 4.0, 10.0), Color(1.0, 0.80, 0.42, 0.56))
	else:
		canvas.draw_rect(cdoor, Color("#3a332a"))
		canvas.draw_rect(cdoor.grow(-3.0), Color(1.0, 0.84, 0.52, 0.22 + lamp_a * 0.48))
		canvas.draw_rect(cdoor, INK, false, 1.4)
	# 门外汽水木箱与橘子筐
	canvas.draw_rect(Rect2(674.0, 310.0, 40.0, 24.0), Color("#7d5c3f").darkened(dark_f))
	canvas.draw_rect(Rect2(674.0, 310.0, 40.0, 24.0), INK, false, 1.1)
	for bi in 4:
		canvas.draw_rect(Rect2(679.0 + float(bi) * 8.0, 303.0, 5.0, 8.0), Color("#569672").darkened(dark_f * 0.5))

	# 6) 街心空地 (锚点 890, 420，石凳、大槐树、孩童转风车)
	var sq_c := Vector2(890.0, 434.0)
	canvas.draw_set_transform(sq_c, 0.0, Vector2(1.0, 0.52))
	canvas.draw_circle(Vector2.ZERO, 96.0, road_c.lightened(0.08))
	canvas.draw_arc(Vector2.ZERO, 96.0, 0.0, TAU, 32, Color(0.32, 0.29, 0.25, 0.34), 2.0)
	canvas.draw_set_transform(Vector2.ZERO)
	# 老槐树与石凳
	_draw_autumn_tree(canvas, Vector2(890.0, 342.0), 1.35, slot, elapsed, 0.6)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(968.0, 356.0), 32.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(Rect2(936.0, 336.0, 64.0, 14.0), Color("#a8a296").darkened(dark_f))
	canvas.draw_rect(Rect2(944.0, 350.0, 10.0, 10.0), Color("#7d786d").darkened(dark_f))
	canvas.draw_rect(Rect2(982.0, 350.0, 10.0, 10.0), Color("#7d786d").darkened(dark_f))
	canvas.draw_rect(Rect2(936.0, 336.0, 64.0, 14.0), INK, false, 1.2)

	# 7) 老周废品站 (锚点 1150, 338，堆叠瓦楞纸壳捆)
	var scrap := Rect2(1050.0, 198.0, 200.0, 140.0)
	ArtKit.draw_plaster_wall(canvas, scrap, Color("#8f8678"), dark_f)
	ArtKit.draw_tiled_roof(canvas, 1050.0, 1250.0, 206.0, 182.0, Color("#596264"), dark_f, 8.0)
	canvas.draw_rect(Rect2(1068.0, 214.0, 82.0, 22.0), Color("#dfd7c5", 0.85).darkened(dark_f * 0.6))
	if font != null:
		canvas.draw_string(font, Vector2(1080.0, 230.0), "废品回收", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	# 成捆瓦楞纸壳堆
	for sx_f: float in PackedFloat32Array([1072.0, 1184.0]):
		for lay in 5:
			var lr := Rect2(sx_f + float(lay) * 1.2, 326.0 - float(lay) * 8.0, 48.0 - float(lay) * 2.0, 8.0)
			canvas.draw_rect(lr, (Color("#ad8a5f") if lay % 2 == 0 else Color("#96754e")).darkened(dark_f))
			canvas.draw_rect(lr, INK, false, 1.0)
		canvas.draw_line(Vector2(sx_f + 16.0, 286.0), Vector2(sx_f + 16.0, 334.0), Color("#dfd0ae"), 1.4)
		canvas.draw_line(Vector2(sx_f + 34.0, 286.0), Vector2(sx_f + 34.0, 334.0), Color("#dfd0ae"), 1.4)

	# 8) 旧游乐场锈铁拱门 (锚点 1390, 330；第一幕未收束前铁门落锁不可交互，第一幕完成后敞开)
	var pg_unlocked: bool = true
	var hs_pg_v: Variant = state.get("hometown_state", null)
	if hs_pg_v is HometownState:
		pg_unlocked = (hs_pg_v as HometownState).is_playground_unlocked()
	canvas.draw_rect(Rect2(1294.0, 212.0, 192.0, 124.0), Color("#253035", 0.55 if is_night else 0.25))
	# 远景空秋千剪影
	canvas.draw_line(Vector2(1352.0, 250.0), Vector2(1426.0, 250.0), Color("#47545a"), 3.0)
	var pg_sw: float = sin(elapsed * 2.0) * 5.0
	canvas.draw_line(Vector2(1378.0, 250.0), Vector2(1378.0 + pg_sw, 306.0), Color("#6a5848"), 1.5)
	canvas.draw_line(Vector2(1400.0, 250.0), Vector2(1400.0 + pg_sw, 306.0), Color("#6a5848"), 1.5)
	canvas.draw_line(Vector2(1372.0 + pg_sw, 306.0), Vector2(1406.0 + pg_sw, 306.0), Color("#594636"), 3.0)
	# 铁围栏与略微生锈的铁拱门
	for fx in range(1298, 1486, 16):
		if fx > 1344 and fx < 1436:
			continue
		canvas.draw_line(Vector2(float(fx), 248.0), Vector2(float(fx), 336.0), Color("#464e52").darkened(dark_f * 0.5), 2.0)
	if not pg_unlocked:
		# 双扇合拢的生锈铁门、铁链与铜挂锁
		for gx in range(1354, 1430, 14):
			canvas.draw_line(Vector2(float(gx), 252.0), Vector2(float(gx), 334.0), Color("#524942").darkened(dark_f * 0.4), 2.2)
		canvas.draw_line(Vector2(1346.0, 272.0), Vector2(1434.0, 272.0), Color("#4a423b"), 2.4)
		canvas.draw_line(Vector2(1346.0, 314.0), Vector2(1434.0, 314.0), Color("#4a423b"), 2.4)
		canvas.draw_line(Vector2(1382.0, 290.0), Vector2(1398.0, 290.0), Color("#33383b"), 3.0)
		canvas.draw_rect(Rect2(1386.0, 292.0, 8.0, 9.0), Color("#9e7d45"))
		canvas.draw_arc(Vector2(1390.0, 292.0), 3.0, PI, TAU, 8, Color("#857b6e"), 1.3)
	else:
		# 第一幕完成后铁门向内虚掩敞开
		canvas.draw_line(Vector2(1346.0, 252.0), Vector2(1364.0, 260.0), Color("#524942"), 2.2)
		canvas.draw_line(Vector2(1364.0, 260.0), Vector2(1364.0, 330.0), Color("#524942"), 2.2)
		canvas.draw_line(Vector2(1434.0, 252.0), Vector2(1416.0, 260.0), Color("#524942"), 2.2)
		canvas.draw_line(Vector2(1416.0, 260.0), Vector2(1416.0, 330.0), Color("#524942"), 2.2)
	canvas.draw_line(Vector2(1346.0, 232.0), Vector2(1346.0, 336.0), Color("#4f4842"), 4.2)
	canvas.draw_line(Vector2(1434.0, 232.0), Vector2(1434.0, 336.0), Color("#4f4842"), 4.2)
	canvas.draw_arc(Vector2(1390.0, 232.0), 44.0, PI, TAU, 20, Color("#5c4a3f"), 4.4, true)
	canvas.draw_arc(Vector2(1390.0, 232.0), 38.0, PI * 1.05, PI * 1.95, 16, Color("#7d4f38", 0.72), 2.2, true) # 锈痕弧
	if font != null:
		canvas.draw_string(font, Vector2(1368.0, 212.0), "游乐场", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d4c5ad").darkened(dark_f * 0.4))

	# 9) 吴叔修理店 (锚点 1610, 330，手写招牌)
	var wshop := Rect2(1504.0, 184.0, 216.0, 152.0)
	ArtKit.draw_plaster_wall(canvas, wshop, Color("#a1a7a4"), dark_f)
	canvas.draw_rect(Rect2(1498.0, 174.0, 228.0, 12.0), Color("#434d52").darkened(dark_f * 0.6))
	# 屋顶收音机天线
	canvas.draw_line(Vector2(1690.0, 136.0), Vector2(1690.0, 174.0), Color("#3c4448"), 2.0)
	canvas.draw_line(Vector2(1676.0, 146.0), Vector2(1704.0, 146.0), Color("#4e585e"), 1.5)
	canvas.draw_line(Vector2(1680.0, 156.0), Vector2(1700.0, 156.0), Color("#4e585e"), 1.4)
	# 手写木匾招牌
	canvas.draw_rect(Rect2(1538.0, 194.0, 146.0, 26.0), Color("#2c4240"))
	canvas.draw_rect(Rect2(1538.0, 194.0, 146.0, 26.0), GOLD_DIM, false, 1.2)
	if font != null:
		canvas.draw_string(font, Vector2(1552.0, 212.0), "吴叔修理 · 收音机", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
	# 店门与橱窗
	var wdoor := Rect2(1568.0, 240.0, 82.0, 96.0)
	canvas.draw_rect(wdoor, Color("#242c30"))
	if not is_night:
		canvas.draw_rect(wdoor.grow(-3.0), Color(1.0, 0.84, 0.52, 0.16 + lamp_a * 0.44))
	canvas.draw_rect(wdoor, INK, false, 1.4)
	var wwin := Rect2(1660.0, 250.0, 48.0, 48.0)
	canvas.draw_rect(wwin, Color("#2c383e"))
	if slot == 2:
		canvas.draw_rect(wwin.grow(-2.0), win_glow)
	canvas.draw_rect(wwin, INK, false, 1.2)

	# 10) 架空电线杆、电线与街灯
	var pole_xs: Array[float] = [174.0, 476.0, 756.0, 1038.0, 1286.0, 1492.0, 1742.0]
	for pi in pole_xs.size():
		var px_p: float = pole_xs[pi]
		canvas.draw_rect(Rect2(px_p - 3.5, 118.0, 7.0, 222.0), Color("#463a30").darkened(dark_f * 0.5))
		canvas.draw_line(Vector2(px_p - 15.0, 132.0), Vector2(px_p + 15.0, 132.0), Color("#3a3028"), 2.4)
		if pi < pole_xs.size() - 1:
			var nx_p: float = pole_xs[pi + 1]
			var pts := PackedVector2Array()
			for seg in 11:
				var u: float = float(seg) / 10.0
				pts.append(Vector2(lerpf(px_p, nx_p, u), 132.0 + sin(u * PI) * 20.0))
			canvas.draw_polyline(pts, Color(0.14, 0.16, 0.18, 0.62), 1.2, true)
	for lx_f: float in PackedFloat32Array([156.0, 456.0, 790.0, 1028.0, 1278.0, 1486.0, 1746.0]):
		_draw_streetlamp(canvas, Vector2(lx_f, 344.0), 104.0, lamp_a, elapsed)

	# 东端出口指引 (1795, 434)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1766.0, 454.0), Vector2(1802.0, 454.0), Vector2(1802.0, 446.0), Vector2(1822.0, 460.0),
		Vector2(1802.0, 474.0), Vector2(1802.0, 466.0), Vector2(1766.0, 466.0),
	]), Color(GOLD, 0.74))

	# 11) 动态日程人物（严格对齐热点坐标）
	if chen_pose == "street_front":
		# 老陈在门口摇蒲扇 + 小收音机 (660, 392)
		canvas.draw_rect(Rect2(648.0, 378.0, 24.0, 14.0), Color("#7d6245"))
		Act1Art.draw_npc(canvas, font, Vector2(660.0, 392.0), "", Color("#7f523e"), Color("#342e2a"), {
			"height": 84.0, "gray_temples": true, "elapsed": elapsed,
		})
		var fan_sw: float = sin(elapsed * 4.4) * 5.0
		var fan_c := Vector2(678.0 + fan_sw, 360.0)
		canvas.draw_line(Vector2(668.0, 368.0), fan_c, Color("#7a5c35"), 1.6)
		canvas.draw_circle(fan_c, 8.0, Color("#cca96d"))
		canvas.draw_arc(fan_c, 8.0, 0.0, TAU, 14, Color("#73552f"), 1.1)
		# 身旁小木箱上的老收音机
		canvas.draw_rect(Rect2(624.0, 376.0, 20.0, 16.0), Color("#6d523a"))
		canvas.draw_rect(Rect2(626.0, 366.0, 16.0, 10.0), Color("#59493b"))
		canvas.draw_rect(Rect2(634.0, 368.0, 6.0, 4.0), Color(1.0, 0.82, 0.44, 0.75))
		if font != null:
			var nt: float = fposmod(elapsed * 0.55, 1.0)
			canvas.draw_string(font, Vector2(632.0 + sin(elapsed * 3.0) * 4.0, 362.0 - nt * 18.0), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(GOLD, sin(nt * PI) * 0.85))
		_place_pill(canvas, font, placed, 1860.0, Vector2(660.0, 294.0), "老陈（摇蒲扇）", GOLD, 10)

	if kids_pose == "square_play":
		# 3 位转彩色风车的孩童：(855, 404), (905, 422), (942, 400)
		var kid_pts: Array[Vector2] = [Vector2(855.0, 404.0), Vector2(905.0, 422.0), Vector2(942.0, 400.0)]
		var kid_coats: Array[Color] = [Color("#c4844c"), Color("#568c87"), Color("#b06e7e")]
		for ki in 3:
			var kp: Vector2 = kid_pts[ki] + Vector2(sin(elapsed * 2.2 + float(ki) * 1.8) * 6.0, absf(sin(elapsed * 5.2 + float(ki))) * -3.0)
			var kc: Color = kid_coats[ki]
			Act1Art.draw_npc(canvas, font, kp, "", kc, Color("#24201f"), {
				"height": 62.0, "twin_buns": (ki == 2), "emotion": "happy", "elapsed": elapsed,
			})
			var pin := kp + Vector2(13.0, -44.0)
			canvas.draw_line(kp + Vector2(9.0, -24.0), pin, Color("#c7ae88"), 1.6, true)
			for bl in 4:
				var dir: Vector2 = Vector2.from_angle(elapsed * 5.2 + float(bl) * PI * 0.5 + float(ki))
				var bc: Color = Color("#f0d88b") if bl % 2 == 0 else kc.lightened(0.32)
				canvas.draw_colored_polygon(PackedVector2Array([pin, pin + dir * 8.5, pin + dir.rotated(0.62) * 8.5]), bc)
			canvas.draw_circle(pin, 1.8, RED)
		_place_pill(canvas, font, placed, 1860.0, Vector2(900.0, 326.0), "风车孩童", GOLD, 10)

	if zhou_pose == "scrap_yard":
		# 老周蹲在废品站门口捋纸壳 (1165, 398)
		Act2Art.draw_lao_zhou(canvas, font, Vector2(1165.0, 398.0), elapsed, {
			"action": "crouch_parts",
			"is_night": is_night,
			"turn_away": 0.0,
		})
		_place_pill(canvas, font, placed, 1860.0, Vector2(1165.0, 322.0), "老周", GOLD, 10)

	if wu_pose == "street_bench":
		# 吴叔坐在修理店门口矮凳拧旧收音机 (1640, 394)
		canvas.draw_rect(Rect2(1628.0, 382.0, 24.0, 12.0), Color("#7e6d5a"))
		Act1Art.draw_npc(canvas, font, Vector2(1640.0, 394.0), "", Color("#555e7d"), Color("#9aa09a"), {
			"height": 82.0, "squat": 0.35, "glasses": true, "gray_temples": true, "elapsed": elapsed,
		})
		canvas.draw_rect(Rect2(1604.0, 380.0, 22.0, 13.0), Color("#6b5949"))
		canvas.draw_rect(Rect2(1614.0, 383.0, 9.0, 5.0), Color(1.0, 0.82, 0.44, 0.72))
		_place_pill(canvas, font, placed, 1860.0, Vector2(1640.0, 306.0), "吴叔（修收音机）", GOLD, 10)

	# 11B) 第三幕街尾店口动态车辆与 C05 室外道别演出（电动车停在路口，灰蓝色轿车稍隔几步停靠路沿）
	var hs_st_v: Variant = state.get("hometown_state", null)
	var c02_c03_curb: bool = bool(state.get("car_present", false)) or bool(state.get("c02_active", false))
	var c05_ext_curb: bool = bool(state.get("c05_exterior_active", false))
	var scooter_obs_st: bool = bool(state.get("c05_ext_scooter_obs", false))
	var phone_obs_st: bool = bool(state.get("c05_ext_phone_obs", false))
	if hs_st_v is HometownState:
		var hs_st: HometownState = hs_st_v as HometownState
		if hs_st.wu_repair_done and not hs_st.tang_farewell_done:
			c02_c03_curb = true
		if hs_st.wu_dream_done and hs_st.c05_tape_rewound and not hs_st.c05_exterior_done:
			c05_ext_curb = true
		scooter_obs_st = scooter_obs_st or hs_st.c05_ext_scooter_obs
		phone_obs_st = phone_obs_st or hs_st.c05_ext_phone_obs

	if not is_night:
		_draw_electric_scooter(canvas, Vector2(1524.0, 368.0), elapsed, c05_ext_curb and not scooter_obs_st, true)

	if not is_night and (c02_c03_curb or c05_ext_curb):
		_draw_tang_sedan(canvas, Vector2(1736.0, 388.0), elapsed, c05_ext_curb and not phone_obs_st)

	if not is_night and c05_ext_curb:
		Act1Art.draw_npc(canvas, font, Vector2(1578.0, 396.0), "", Color("#5c6386"), Color("#9aa09a"), {
			"height": 84.0, "glasses": true, "gray_temples": true, "facing": 1, "elapsed": elapsed,
		})
		Act1Art.draw_npc(canvas, font, Vector2(1656.0, 398.0), "", Color("#c9b99b"), Color("#2a2623"), {
			"height": 86.0, "long_hair": true, "scarf": true, "scarf_color": Color("#a86e6e"), "facing": -1, "elapsed": elapsed,
		})
		if not phone_obs_st:
			canvas.draw_rect(Rect2(1646.0, 356.0, 7.0, 10.0), Color("#aee0f5"))
			_draw_soft_glow(canvas, Vector2(1650.0, 360.0), 14.0, Color("#a3daf5"), 0.25, 4)
		_place_pill(canvas, font, placed, 1860.0, Vector2(1618.0, 292.0), "吴叔与唐棠（街尾道别）", GOLD, 10)

	# 12) 飘浮氛围粒子（晨雾 / 花瓣微尘 / 萤火虫）
	for pi in 18:
		var pf: float = float(pi)
		var px: float = fposmod(pf * 107.0 + elapsed * (12.0 + float(pi % 4) * 3.0), 1820.0) + 20.0
		var py: float = 160.0 + fposmod(pf * 49.0 + sin(elapsed * 1.1 + pf) * 20.0, 340.0)
		if is_night:
			var fa: float = pow(0.5 + 0.5 * sin(elapsed * 2.4 + pf * 1.5), 2.0) * 0.75
			if fa > 0.08:
				canvas.draw_circle(Vector2(px, py), 4.0, Color(1.0, 0.88, 0.48, fa * 0.25))
				canvas.draw_circle(Vector2(px, py), 1.5, Color("#fff0a8", fa))
		elif slot == 0:
			canvas.draw_circle(Vector2(px, py), 3.0, Color(0.95, 0.96, 0.94, 0.14))
		else:
			var pet_c: Color = Color("#f5d7a3", 0.48) if slot == 1 else Color("#f2a663", 0.52)
			canvas.draw_circle(Vector2(px, py), 2.0, pet_c)

	# 13) 防重叠店门与主要人物/方向标注（静态摆件不再满屏加注释）
	_place_pill(canvas, font, placed, 1860.0, Vector2(68.0, 434.0), "← 镇口中巴站", GOLD, 12)
	_place_pill(canvas, font, placed, 1860.0, Vector2(290.0, 146.0), "老宅院门", GOLD, 12)
	_place_pill(canvas, font, placed, 1860.0, Vector2(610.0, 144.0), "老陈小卖部", GOLD, 12)
	_place_pill(canvas, font, placed, 1860.0, Vector2(1390.0, 172.0), "旧游乐场", GOLD, 11)
	_place_pill(canvas, font, placed, 1860.0, Vector2(1610.0, 162.0), "吴叔修理店", GOLD, 12)
	_place_pill(canvas, font, placed, 1860.0, Vector2(1785.0, 434.0), "镇东旧桥 →", GOLD, 12)


# ==============================================================================
# AREA 2: 老宅 · 院子与客厅厨房 (960 × 540)
# ==============================================================================
static func draw_area_2_old_home(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var day: int = _day_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var is_night: bool = (slot == 3)
	var dark_f: float = 0.48 if is_night else (0.18 if slot == 2 else 0.0)

	var default_mama: String = "threshold" if (day == 6 and slot == 0) else ("kitchen" if slot in [0, 2] else ("door_slit" if is_night else ""))
	var mama_pose: String = _npc_pose(state, "mama", 2, default_mama)
	var clock_glitched: bool = bool(state.get("clock_glitched", false))
	var footprints_seen: bool = bool(state.get("footprints_seen", false))

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#1d1a18").lerp(Color("#0c1118"), 0.8 if is_night else 0.0))

	# ------------------------------------------------------------------ 左侧：老宅院子 (x=40..300)
	_draw_sky_bands(canvas, 306.0, 152.0, slot, pal, elapsed)
	# 裁切院子外框留白，防止天空云团溢出到房间暗边
	var frame_bg: Color = Color("#1d1a18").lerp(Color("#0c1118"), 0.8 if is_night else 0.0)
	canvas.draw_rect(Rect2(0.0, 0.0, 40.0, 540.0), frame_bg)
	canvas.draw_rect(Rect2(0.0, 0.0, 312.0, 62.0), frame_bg)
	# 院墙与青瓦墙檐
	ArtKit.draw_plaster_wall(canvas, Rect2(40.0, 124.0, 260.0, 146.0), Color("#bfb39d"), dark_f)
	ArtKit.draw_tiled_roof(canvas, 40.0, 298.0, 128.0, 100.0, Color("#495358"), dark_f, 6.0)
	ArtKit.draw_cobblestone_road(canvas, Rect2(40.0, 270.0, 260.0, 226.0), Color("#928b7c").darkened(dark_f), dark_f)

	# 左侧敞开绿木院门 (回小镇老街，92, 422)
	canvas.draw_rect(Rect2(42.0, 324.0, 42.0, 128.0), Color("#385445").darkened(dark_f * 0.6))
	canvas.draw_rect(Rect2(42.0, 324.0, 42.0, 128.0), INK, false, 1.5)
	canvas.draw_rect(Rect2(46.0, 386.0, 56.0, 54.0), Color("#59493b", 0.45))
	# 院角盆栽与搪瓷脸盆架
	canvas.draw_rect(Rect2(138.0, 246.0, 28.0, 22.0), Color("#78503e").darkened(dark_f))
	canvas.draw_circle(Vector2(152.0, 236.0), 15.0, Color("#4b6c4c").darkened(dark_f))
	canvas.draw_rect(Rect2(204.0, 250.0, 28.0, 18.0), Color("#6d503a").darkened(dark_f))
	canvas.draw_rect(Rect2(206.0, 242.0, 24.0, 9.0), Color("#d7dfd8").darkened(dark_f * 0.5))

	# 湿润泥地与淡淡三步脚印 (215, 448)
	var mud := Rect2(166.0, 418.0, 98.0, 58.0)
	canvas.draw_rect(mud, Color("#614d3a").darkened(dark_f * 0.7))
	canvas.draw_rect(mud.grow(-5.0), Color("#523f2e").darkened(dark_f * 0.7))
	canvas.draw_rect(mud, Color("#3a2b1f"), false, 1.5)
	var fp_pts: Array[Vector2] = [Vector2(188.0, 456.0), Vector2(214.0, 446.0), Vector2(240.0, 438.0)]
	for fi in fp_pts.size():
		var fpt: Vector2 = fp_pts[fi]
		canvas.draw_circle(fpt + Vector2(0.0, 3.0), 3.0, Color(0.14, 0.10, 0.08, 0.80))
		canvas.draw_circle(fpt + Vector2(0.0, -3.0), 3.8, Color(0.14, 0.10, 0.08, 0.80))
		if footprints_seen:
			canvas.draw_arc(fpt, 6.2, 0.0, TAU, 10, Color(GOLD, 0.45), 1.0)

	# ------------------------------------------------------------------ 中间：老宅客厅 (x=300..620)
	ArtKit.draw_plaster_wall(canvas, Rect2(300.0, 62.0, 588.0, 208.0), Color("#bbb098"), dark_f)
	canvas.draw_rect(Rect2(300.0, 260.0, 588.0, 10.0), Color("#634d3b").darkened(dark_f))
	ArtKit.draw_wood_planks(canvas, Rect2(300.0, 270.0, 588.0, 226.0), Color("#947658"), 30.0, dark_f)

	# 院子与客厅隔墙柱（下部留出门洞）
	canvas.draw_rect(Rect2(296.0, 62.0, 10.0, 260.0), Color("#594435").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(296.0, 464.0, 10.0, 32.0), Color("#594435").darkened(dark_f * 0.5))

	# 客厅左窗
	var lwin := Rect2(320.0, 106.0, 74.0, 72.0)
	canvas.draw_rect(lwin, (pal["sky_bot"] as Color).lerp(pal["sky_top"] as Color, 0.35))
	canvas.draw_rect(lwin, Color("#594435"), false, 3.0)
	canvas.draw_line(Vector2(357.0, 106.0), Vector2(357.0, 178.0), Color("#594435"), 2.2)
	canvas.draw_line(Vector2(320.0, 142.0), Vector2(394.0, 142.0), Color("#594435"), 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(320.0, 178.0), Vector2(394.0, 178.0), Vector2(458.0, 356.0), Vector2(342.0, 356.0),
	]), pal["shaft_color"] as Color)

	# 客厅暖光吊灯（傍晚亮起）
	if slot == 2:
		_draw_soft_glow(canvas, Vector2(475.0, 236.0), 140.0, Color("#f7cc72"), 0.24, 8)
		canvas.draw_line(Vector2(475.0, 62.0), Vector2(475.0, 90.0), Color("#3a322c"), 1.8)
		canvas.draw_circle(Vector2(475.0, 94.0), 6.0, Color("#fae09b"))

	# 老挂钟 (锚点 430, 178，摆锤 + 动态指针 + 慢了一拍故障光晕)
	var clk := Vector2(430.0, 178.0)
	var pbox := Rect2(416.0, 200.0, 28.0, 48.0)
	canvas.draw_rect(pbox, Color("#4d3425"))
	canvas.draw_rect(pbox.grow(-3.0), Color("#241913"))
	var pend_a: float = sin(elapsed * PI) * 0.30
	var piv := Vector2(430.0, 205.0)
	var bob: Vector2 = piv + Vector2(sin(pend_a), cos(pend_a)) * 30.0
	canvas.draw_line(piv, bob, GOLD_DIM, 1.5, true)
	canvas.draw_circle(bob, 5.2, Color("#c89f5c"))
	canvas.draw_rect(pbox, INK, false, 1.2)
	if clock_glitched:
		var gp: float = 0.5 + 0.5 * sin(elapsed * 4.2)
		canvas.draw_arc(clk, 31.0 + gp * 5.0, 0.0, TAU, 28, Color(GOLD, 0.55), 1.6, true)
		canvas.draw_circle(clk, 32.0, Color(0.95, 0.72, 0.36, 0.14))
	canvas.draw_circle(clk, 25.0, Color("#5e3f2d"))
	canvas.draw_circle(clk, 21.0, PAPER)
	canvas.draw_circle(clk, 21.0, INK, false, 1.4)
	for ci in 12:
		var cm := Vector2.from_angle(TAU * float(ci) / 12.0 - PI * 0.5)
		canvas.draw_line(clk + cm * 15.5, clk + cm * 19.0, INK, 1.4 if ci % 3 == 0 else 0.9, true)
	var hr_a: float = (7.5 if slot == 0 else (14.2 if slot == 1 else (18.1 if slot == 2 else 23.4))) * TAU / 12.0 - PI * 0.5
	canvas.draw_line(clk, clk + Vector2.from_angle(hr_a) * 10.5, INK, 2.2, true)
	canvas.draw_line(clk, clk + Vector2.from_angle(10.0 * TAU / 60.0 - PI * 0.5) * 15.0, INK, 1.6, true)
	var sec_step: float = floorf(elapsed)
	var sec_ang: float = sec_step * TAU / 60.0 - PI * 0.5
	if clock_glitched:
		var prev_ang: float = (sec_step + 1.0) * TAU / 60.0 - PI * 0.5
		canvas.draw_arc(clk, 16.0, sec_ang, prev_ang, 8, Color(RED, 0.55), 1.8)
	canvas.draw_line(clk, clk + Vector2.from_angle(sec_ang) * 17.0, RED, 1.3, true)
	canvas.draw_circle(clk, 2.2, INK)

	# 1998 挂墙合影相框 (锚点 535, 206)
	var pframe := Rect2(507.0, 184.0, 56.0, 44.0)
	canvas.draw_rect(Rect2(pframe.position + Vector2(2.0, 3.0), pframe.size), Color(0.08, 0.06, 0.05, 0.28))
	canvas.draw_rect(pframe, Color("#593d2c"))
	canvas.draw_rect(pframe.grow(-4.0), Color("#dfd0b2").darkened(dark_f * 0.45))
	# 照片内微小秋千与合影剪影
	canvas.draw_line(Vector2(516.0, 218.0), Vector2(524.0, 194.0), Color("#5c4a38"), 1.4)
	canvas.draw_line(Vector2(532.0, 218.0), Vector2(524.0, 194.0), Color("#5c4a38"), 1.4)
	canvas.draw_circle(Vector2(544.0, 204.0), 3.6, Color("#6e5b48"))
	canvas.draw_rect(Rect2(540.0, 208.0, 8.0, 11.0), Color("#4c5957"))
	canvas.draw_line(Vector2(514.0, 190.0), Vector2(530.0, 222.0), Color(1.0, 0.98, 0.92, 0.24), 4.0)
	canvas.draw_rect(pframe, INK, false, 1.3)

	# 客厅餐桌 (锚点 475, 408，傍晚/做饭时摆满热菜碗筷)
	var dtable := Rect2(416.0, 376.0, 118.0, 64.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(475.0, 444.0), 62.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(dtable, Color("#634432").darkened(dark_f * 0.6))
	canvas.draw_rect(Rect2(422.0, 372.0, 106.0, 52.0), Color("#805b42").darkened(dark_f * 0.6))
	canvas.draw_rect(dtable, INK, false, 1.5)
	if slot == 2 or mama_pose in ["kitchen", "dinner_table"] or bool(state.get("dinner_ready", false)):
		canvas.draw_circle(Vector2(446.0, 396.0), 8.5, Color("#efe7d7"))
		canvas.draw_circle(Vector2(504.0, 396.0), 8.5, Color("#efe7d7"))
		canvas.draw_circle(Vector2(475.0, 398.0), 11.5, Color("#cfd9d2"))
		canvas.draw_circle(Vector2(475.0, 398.0), 7.5, Color("#56854d"))
		for si in 3:
			var st: float = fposmod(elapsed * 0.5 + float(si) * 0.33, 1.0)
			canvas.draw_circle(Vector2(475.0 + sin(elapsed * 2.5 + float(si)) * 4.0, 386.0 - st * 22.0), 2.5 + st * 4.0, Color(0.95, 0.94, 0.90, (1.0 - st) * 0.26))
	else:
		# 平时放着白瓷茶壶、水杯；妈妈午后去加工厂上白班时，桌上搪瓷碗底压着留字纸条
		canvas.draw_circle(Vector2(452.0, 396.0), 7.5, Color("#dfd6c3").darkened(dark_f * 0.4))
		canvas.draw_circle(Vector2(474.0, 399.0), 4.5, Color("#dfd6c3").darkened(dark_f * 0.4))
		var sched_h: Dictionary = state.get("schedule", {}) as Dictionary
		var mama_at_work: bool = str((sched_h.get("mama", {}) as Dictionary).get("pose", "")) == "work"
		if mama_at_work:
			var note_r := Rect2(484.0, 384.0, 28.0, 22.0)
			var np: float = 0.55 + 0.45 * sin(elapsed * 3.2)
			_draw_soft_glow(canvas, note_r.get_center(), 18.0, GOLD, 0.16 * np, 4)
			canvas.draw_rect(note_r, Color("#f7eed8"))
			canvas.draw_line(Vector2(488.0, 390.0), Vector2(507.0, 390.0), Color("#4f3e2f", 0.72), 1.1)
			canvas.draw_line(Vector2(488.0, 395.0), Vector2(505.0, 395.0), Color("#4f3e2f", 0.72), 1.1)
			canvas.draw_line(Vector2(488.0, 400.0), Vector2(500.0, 400.0), Color("#4f3e2f", 0.65), 1.1)
			canvas.draw_rect(note_r, Color(GOLD, 0.85), false, 1.3)

	# 第三幕 C01 开场：未完成家中试修时，餐桌边摆放老旧磁带机微光提示
	var hs_home_v: Variant = state.get("hometown_state", null)
	var show_home_deck: bool = bool(state.get("c01_home_pending", false))
	if hs_home_v is HometownState:
		var hs_home: HometownState = hs_home_v as HometownState
		if hs_home.is_act3_unlocked() and not hs_home.trial_repair_done:
			show_home_deck = true
	if show_home_deck and slot != 3:
		var hrec := Rect2(490.0, 386.0, 26.0, 16.0)
		canvas.draw_circle(hrec.get_center(), 14.0, Color(GOLD, 0.16 + 0.08 * sin(elapsed * 3.2)))
		canvas.draw_rect(hrec, Color("#494f54"))
		canvas.draw_rect(Rect2(hrec.position.x + 3.0, hrec.position.y + 4.0, 12.0, 7.0), Color("#1e2429"))
		canvas.draw_rect(hrec, GOLD_DIM, false, 1.0)

	# ------------------------------------------------------------------ 右侧：厨房与房门 (x=620..820)
	var ktiles := Rect2(624.0, 122.0, 196.0, 140.0)
	canvas.draw_rect(ktiles, Color("#cbc3b4").darkened(dark_f))
	for tx in range(644, 820, 20):
		canvas.draw_line(Vector2(float(tx), 122.0), Vector2(float(tx), 262.0), Color(0.45, 0.42, 0.38, 0.35), 1.0)
	for ty in range(142, 262, 20):
		canvas.draw_line(Vector2(624.0, float(ty)), Vector2(820.0, float(ty)), Color(0.45, 0.42, 0.38, 0.35), 1.0)
	canvas.draw_rect(ktiles, Color("#6e6559").darkened(dark_f * 0.6), false, 1.3)

	# 深夜妈妈虚掩房门门缝暖光 (锚点 660, 268，门缝内隐约可见打电话的剪影)
	if mama_pose == "door_slit":
		var mdoor := Rect2(634.0, 136.0, 56.0, 134.0)
		canvas.draw_rect(mdoor, Color("#3a2e25"))
		var slit_p: float = 0.72 + 0.24 * sin(elapsed * 2.2)
		canvas.draw_rect(Rect2(654.0, 140.0, 12.0, 128.0), Color(0.98, 0.78, 0.42, 0.78 * slit_p))
		# 门缝里侧身握电话的母亲暖剪影
		canvas.draw_circle(Vector2(660.0, 194.0), 6.2, Color("#3e2b22", 0.82))
		canvas.draw_rect(Rect2(655.0, 200.0, 10.0, 32.0), Color("#4a3329", 0.78))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(654.0, 268.0), Vector2(666.0, 268.0), Vector2(706.0, 358.0), Vector2(604.0, 354.0),
		]), Color(0.98, 0.78, 0.42, 0.24 * slit_p))
		canvas.draw_rect(mdoor, INK, false, 1.4)
		var rp: float = 0.5 + 0.5 * sin(elapsed * 3.8)
		canvas.draw_arc(Vector2(660.0, 210.0), 16.0 + rp * 6.0, PI * 0.65, PI * 1.35, 10, Color(GOLD, 0.52), 1.4)

	# 厨房瓷砖灶台与铁锅 (锚点 700, 332)
	var stove := Rect2(648.0, 298.0, 142.0, 62.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(719.0, 362.0), 72.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(stove, Color("#666057").darkened(dark_f * 0.7))
	canvas.draw_rect(Rect2(654.0, 304.0, 130.0, 46.0), Color("#8c8478").darkened(dark_f * 0.7))
	canvas.draw_rect(stove, INK, false, 1.5)
	# 铁锅 (700, 326)
	var wok_hot: bool = (mama_pose == "kitchen") or (slot == 2)
	if wok_hot:
		canvas.draw_circle(Vector2(700.0, 326.0), 23.0, Color(0.96, 0.52, 0.22, 0.26 + 0.08 * sin(elapsed * 6.5)))
	canvas.draw_circle(Vector2(700.0, 326.0), 19.0, Color("#24282b"))
	canvas.draw_circle(Vector2(700.0, 326.0), 13.5, Color("#3a4d3a") if wok_hot else Color("#2f3437"))
	# 汤锅与盐罐
	canvas.draw_circle(Vector2(752.0, 326.0), 12.0, Color("#7d4f39").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(772.0, 314.0, 12.0, 16.0), Color("#ebe2d2"))
	if wok_hot:
		for si in 4:
			var st: float = fposmod(elapsed * 0.72 + float(si) * 0.25, 1.0)
			var sx: float = 700.0 + sin(elapsed * 2.6 + float(si) * 1.5) * 6.5
			var sy: float = 314.0 - st * 44.0
			canvas.draw_circle(Vector2(sx, sy), 4.0 + st * 7.5, Color(0.95, 0.93, 0.88, (1.0 - st) * 0.28))

	# ------------------------------------------------------------------ 妈妈动态日程位置
	if mama_pose == "threshold":
		# 第 6 天清晨：妈妈系围裙站在门槛边 (190, 398)，提着装温热煮鸡蛋的小布包 (158, 408)
		Act1Art.draw_npc(canvas, font, Vector2(190.0, 398.0), "", Color("#7f584d"), Color("#38312e"), {
			"apron": true, "gray_temples": true, "bun": true, "emotion": "warm", "height": 88.0, "elapsed": elapsed,
		})
		var ebag := Vector2(158.0, 408.0)
		ProceduralArt.draw_ground_shadow(canvas, ebag + Vector2(0.0, 9.0), 11.0, 0.24)
		canvas.draw_circle(ebag, 10.0, Color("#f2e8d0"))
		canvas.draw_circle(ebag, 10.0, INK, false, 1.1)
		canvas.draw_line(ebag + Vector2(-5.0, -7.0), ebag + Vector2(5.0, -9.0), RED, 1.8)
		for si in 3:
			var st: float = fposmod(elapsed * 0.65 + float(si) * 0.33, 1.0)
			canvas.draw_circle(Vector2(ebag.x + sin(elapsed * 2.6 + float(si)) * 3.0, ebag.y - 10.0 - st * 22.0), 2.2, Color(1.0, 1.0, 1.0, (1.0 - st) * 0.60))
		_place_pill(canvas, font, placed, 960.0, Vector2(180.0, 292.0), "妈妈（热煮鸡蛋）", GOLD, 11)
	elif mama_pose == "dinner_table":
		# 忘买盐晚饭演出：妈妈端着热菜坐在餐桌右侧，正面向主角说话
		canvas.draw_rect(Rect2(528.0, 394.0, 24.0, 18.0), Color("#634634").darkened(dark_f * 0.4))
		canvas.draw_rect(Rect2(528.0, 394.0, 24.0, 18.0), INK, false, 1.2)
		Act1Art.draw_npc(canvas, font, Vector2(540.0, 404.0), "", Color("#7f584d"), Color("#38312e"), {
			"apron": true, "gray_temples": true, "bun": true, "facing": -1, "emotion": "warm", "height": 86.0, "elapsed": elapsed,
		})
		_place_pill(canvas, font, placed, 960.0, Vector2(548.0, 306.0), "妈妈（餐桌）", GOLD, 11)
	elif mama_pose == "kitchen":
		# 厨房灶台炒菜 (710, 366)
		var stir_x: float = sin(elapsed * 5.2) * 4.5
		canvas.draw_line(Vector2(716.0, 344.0), Vector2(700.0 + stir_x, 326.0), Color("#8c6540"), 2.8, true)
		Act1Art.draw_npc(canvas, font, Vector2(710.0, 366.0), "", Color("#7f584d"), Color("#38312e"), {
			"apron": true, "gray_temples": true, "bun": true, "height": 86.0, "elapsed": elapsed,
		})

	# ------------------------------------------------------------------ 远右侧：通往我的卧室门洞 (868, 410)
	canvas.draw_rect(Rect2(836.0, 316.0, 48.0, 134.0), Color("#4a372a").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(842.0, 322.0, 38.0, 124.0), Color("#232c2f"))
	canvas.draw_rect(Rect2(842.0, 322.0, 38.0, 124.0), GOLD_DIM, false, 1.2)

	canvas.draw_rect(Rect2(40.0, 62.0, 848.0, 434.0), INK, false, 2.0)

	# 仅保留门道方向与母亲动态位置（静态家具不再满屏贴注释，靠近用 E 提示）
	_place_pill(canvas, font, placed, 960.0, Vector2(92.0, 422.0), "← 回小镇老街", GOLD, 11)
	if mama_pose == "kitchen":
		_place_pill(canvas, font, placed, 960.0, Vector2(706.0, 266.0), "妈妈（厨房）", GOLD, 11)
	elif mama_pose == "door_slit":
		_place_pill(canvas, font, placed, 960.0, Vector2(660.0, 266.0), "虚掩房门", GOLD, 11)
	_place_pill(canvas, font, placed, 960.0, Vector2(868.0, 410.0), "我的卧室 →", GOLD, 11)


# ==============================================================================
# AREA 3: 老宅 · 我的卧室 (960 × 540)
# ==============================================================================
static func draw_area_3_bedroom(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var is_night: bool = (slot == 3)
	var lamp_a: float = float(pal["lamp_alpha"])
	var dark_f: float = 0.54 if is_night else (0.24 if slot == 2 else (0.08 if slot == 0 else 0.0))

	var watch_taken: bool = bool(state.get("watch_taken", false))
	var recorder_visible: bool = bool(state.get("recorder_visible", false))
	var recorder_taken: bool = bool(state.get("recorder_taken", false))
	var wu_dream_done: bool = bool(state.get("wu_dream_done", false))
	var moon_watch_pending: bool = bool(state.get("moon_watch_pending", false))
	var hs_bed_v: Variant = state.get("hometown_state", null)
	if hs_bed_v is HometownState:
		var hs_bed: HometownState = hs_bed_v as HometownState
		wu_dream_done = wu_dream_done or hs_bed.wu_dream_done
		moon_watch_pending = moon_watch_pending or (hs_bed.mama_phone_heard and not hs_bed.moon_watch_decided)

	canvas.draw_rect(Rect2(0.0, 0.0, 960.0, 540.0), Color("#241f1c").lerp(Color("#0c1018"), 0.85 if is_night else 0.0))
	# 卧室墙面、踢脚线与木地板
	ArtKit.draw_plaster_wall(canvas, Rect2(64.0, 56.0, 832.0, 212.0), Color("#b7a78e"), dark_f)
	canvas.draw_rect(Rect2(64.0, 258.0, 832.0, 10.0), Color("#634d3b").darkened(dark_f))
	ArtKit.draw_wood_planks(canvas, Rect2(64.0, 268.0, 832.0, 228.0), Color("#9d7f60"), 30.0, dark_f)

	# 天花板干河般的老细裂纹（C04 梦醒后在晨光里更显清晰）
	var crack_col: Color = Color("#6e6456", 0.68) if wu_dream_done else Color("#544e46", 0.45)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(410.0, 62.0), Vector2(452.0, 86.0), Vector2(496.0, 96.0), Vector2(534.0, 124.0),
	]), crack_col, 1.5 if wu_dream_done else 1.3)
	if wu_dream_done:
		canvas.draw_polyline(PackedVector2Array([
			Vector2(496.0, 96.0), Vector2(518.0, 84.0), Vector2(546.0, 88.0),
		]), Color("#6e6456", 0.46), 1.0)

	# 1) 左侧回客厅门洞 (锚点 96, 406)
	canvas.draw_rect(Rect2(68.0, 328.0, 36.0, 134.0), Color("#4f3c2e").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(72.0, 334.0, 28.0, 122.0), Color("#252d30"))
	canvas.draw_rect(Rect2(104.0, 392.0, 44.0, 36.0), Color("#6b523e").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(104.0, 392.0, 44.0, 36.0), GOLD_DIM, false, 1.2)

	# 2) 西窗 (锚点 275, 190) — 四时段天光与斜落地板的光柱
	var win := Rect2(204.0, 116.0, 142.0, 116.0)
	canvas.draw_rect(Rect2(win.position.x, win.position.y, win.size.x, 58.0), pal["sky_top"] as Color)
	canvas.draw_rect(Rect2(win.position.x, win.position.y + 58.0, win.size.x, 58.0), pal["sky_bot"] as Color)
	# 窗外远处屋脊与夜月星点
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(204.0, 232.0), Vector2(204.0, 206.0), Vector2(244.0, 192.0), Vector2(282.0, 204.0), Vector2(318.0, 190.0), Vector2(346.0, 204.0), Vector2(346.0, 232.0),
	]), Color("#364145").darkened(0.65 if is_night else 0.1))
	if is_night:
		canvas.draw_circle(Vector2(308.0, 144.0), 10.5, Color("#e8eff7", 0.85))
		canvas.draw_circle(Vector2(313.0, 141.0), 9.0, pal["sky_top"] as Color)
		canvas.draw_circle(Vector2(236.0, 138.0), 1.5, Color(1.0, 0.98, 0.90, 0.72))
		canvas.draw_circle(Vector2(264.0, 150.0), 1.2, Color(1.0, 0.98, 0.90, 0.62))
	# 窗框与微风轻摆薄帘
	canvas.draw_rect(win, Color("#5c4738"), false, 4.0)
	canvas.draw_line(Vector2(275.0, 116.0), Vector2(275.0, 232.0), Color("#5c4738"), 3.6)
	canvas.draw_line(Vector2(204.0, 174.0), Vector2(346.0, 174.0), Color("#5c4738"), 3.0)
	var c_sway: float = sin(elapsed * 1.5) * 3.0
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(204.0, 116.0), Vector2(224.0, 116.0), Vector2(218.0 + c_sway, 231.0), Vector2(204.0, 231.0),
	]), Color(0.95, 0.91, 0.83, 0.44))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(326.0, 116.0), Vector2(346.0, 116.0), Vector2(346.0, 231.0), Vector2(332.0 + c_sway, 231.0),
	]), Color(0.95, 0.91, 0.83, 0.44))
	# 倾斜窗光束（清晨淡桃 / 午后暖米 / 傍晚橘金 / 深夜银蓝月光）
	var shaft_c: Color = pal["shaft_color"] as Color
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(206.0, 232.0), Vector2(344.0, 232.0), Vector2(462.0, 462.0), Vector2(252.0, 462.0),
	]), shaft_c)
	# 光束中漂浮微尘
	for mi in 10:
		var mf: float = float(mi)
		var mt: float = fposmod(elapsed * (0.06 + float(mi % 3) * 0.02) + mf * 0.13, 1.0)
		var mx: float = lerpf(242.0, 386.0, mt) + sin(elapsed * 1.1 + mf * 1.7) * 14.0
		var my: float = lerpf(236.0, 434.0, mt)
		var mc: Color = Color(0.84, 0.92, 1.0, sin(mt * PI) * 0.42) if is_night else Color(1.0, 0.95, 0.78, sin(mt * PI) * 0.44)
		canvas.draw_circle(Vector2(mx, my), 1.6, mc)

	# 3) 木质书桌 (锚点 460, 326：假期日记、铜台灯、抽屉旧表微闪)
	var desk := Rect2(386.0, 286.0, 148.0, 68.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(460.0, 358.0), 76.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(desk, Color("#5c4030").darkened(dark_f * 0.55))
	canvas.draw_rect(Rect2(390.0, 282.0, 140.0, 42.0), Color("#7f5e43").darkened(dark_f * 0.55))
	canvas.draw_rect(desk, INK, false, 1.6)
	# 摊开的假期日记本
	canvas.draw_rect(Rect2(404.0, 290.0, 38.0, 26.0), Color("#734a33"))
	canvas.draw_rect(Rect2(406.0, 292.0, 16.0, 22.0), PAPER)
	canvas.draw_rect(Rect2(424.0, 292.0, 16.0, 22.0), PAPER_WARM)
	canvas.draw_line(Vector2(409.0, 298.0), Vector2(419.0, 298.0), Color(INK, 0.45), 1.0)
	canvas.draw_line(Vector2(409.0, 304.0), Vector2(418.0, 304.0), Color(INK, 0.45), 1.0)
	# 黄铜墨绿台灯
	if lamp_a > 0.08:
		_draw_soft_glow(canvas, Vector2(502.0, 302.0), 74.0, Color("#f7c868"), 0.34 * lamp_a, 8)
	canvas.draw_circle(Vector2(512.0, 300.0), 6.0, Color("#8a6d3e"))
	canvas.draw_line(Vector2(512.0, 298.0), Vector2(508.0, 280.0), Color("#b59254"), 2.2, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(496.0, 284.0), Vector2(504.0, 272.0), Vector2(516.0, 272.0), Vector2(522.0, 284.0),
	]), Color("#366651"))
	# 书桌抽屉（未取旧手表时微微拉开并闪着慢表金光）
	var drw := Rect2(458.0, 326.0, 62.0, 20.0)
	canvas.draw_rect(drw, Color("#4a3325").darkened(dark_f * 0.45))
	canvas.draw_rect(drw, GOLD if not watch_taken else INK, false, 1.3)
	canvas.draw_circle(drw.get_center(), 2.6, GOLD_DIM)
	if not watch_taken:
		var wg: float = 0.55 + 0.45 * sin(elapsed * 3.4)
		var glint_c := Vector2(478.0, 333.0)
		canvas.draw_circle(glint_c, 7.0, Color(GOLD, 0.28 * wg))
		canvas.draw_line(glint_c + Vector2(-6.0, 0.0), glint_c + Vector2(6.0, 0.0), Color("#fff4cc", wg), 1.3)
		canvas.draw_line(glint_c + Vector2(0.0, -6.0), glint_c + Vector2(0.0, 6.0), Color("#fff4cc", wg), 1.3)
	elif moon_watch_pending:
		var mw_p: float = 0.65 + 0.35 * sin(elapsed * 2.8)
		var mw_c := Vector2(474.0, 304.0)
		_draw_soft_glow(canvas, mw_c, 16.0, Color("#a8c9e8"), 0.28 * mw_p, 4)
		canvas.draw_circle(mw_c, 5.0, Color("#e4dfd0"))
		canvas.draw_circle(mw_c, 5.0, GOLD, false, 1.1)
	# 书桌木椅
	canvas.draw_rect(Rect2(438.0, 366.0, 40.0, 24.0), Color("#634634").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(438.0, 366.0, 40.0, 24.0), INK, false, 1.3)

	# 4) 温馨旧木床 (锚点 675, 355，叠好的棉被)
	var bed := Rect2(604.0, 296.0, 142.0, 118.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(675.0, 418.0), 74.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(Rect2(604.0, 282.0, 142.0, 16.0), Color("#594032").darkened(dark_f * 0.55))
	canvas.draw_rect(bed, Color("#6b4f3f").darkened(dark_f * 0.55))
	canvas.draw_rect(Rect2(612.0, 304.0, 126.0, 102.0), Color("#809481").darkened(dark_f * 0.55))
	# 枕头与叠整齐的被面翻边
	canvas.draw_rect(Rect2(624.0, 308.0, 56.0, 26.0), Color("#e6dbc6").darkened(dark_f * 0.45))
	canvas.draw_rect(Rect2(624.0, 308.0, 56.0, 26.0), Color("#aba08a"), false, 1.1)
	canvas.draw_rect(Rect2(612.0, 342.0, 126.0, 12.0), Color("#dfd4be").darkened(dark_f * 0.45))
	canvas.draw_rect(Rect2(612.0, 354.0, 126.0, 52.0), Color("#6f8573").darkened(dark_f * 0.55))
	canvas.draw_line(Vector2(626.0, 376.0), Vector2(722.0, 384.0), Color(0.20, 0.26, 0.22, 0.35), 1.4)
	canvas.draw_rect(bed, INK, false, 1.6)

	# 5) 东边旧木柜 (锚点 835, 332，可见磕角深灰旧录音机)
	var cab := Rect2(790.0, 266.0, 90.0, 128.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(835.0, 396.0), 46.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(Rect2(786.0, 262.0, 98.0, 6.0), Color("#6e523f").darkened(dark_f * 0.55))
	canvas.draw_rect(cab, Color("#5c4434").darkened(dark_f * 0.55))
	canvas.draw_rect(Rect2(798.0, 276.0, 74.0, 48.0), Color("#34261d").darkened(dark_f * 0.4))
	canvas.draw_rect(Rect2(798.0, 330.0, 35.0, 56.0), Color("#4e392b").darkened(dark_f * 0.55))
	canvas.draw_rect(Rect2(837.0, 330.0, 35.0, 56.0), Color("#4e392b").darkened(dark_f * 0.55))
	canvas.draw_circle(Vector2(828.0, 356.0), 2.3, GOLD_DIM)
	canvas.draw_circle(Vector2(842.0, 356.0), 2.3, GOLD_DIM)
	canvas.draw_rect(cab, INK, false, 1.5)
	if recorder_visible and not recorder_taken:
		# 磕掉一角的深灰磁带录音机
		var rec := Rect2(812.0, 294.0, 46.0, 26.0)
		var rp: float = 0.22 + 0.12 * sin(elapsed * 3.4)
		canvas.draw_circle(rec.get_center(), 24.0, Color(GOLD, rp))
		canvas.draw_line(Vector2(818.0, 290.0), Vector2(852.0, 290.0), Color("#8a8d91"), 2.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(812.0, 294.0), Vector2(852.0, 294.0), Vector2(858.0, 300.0),
			Vector2(858.0, 320.0), Vector2(812.0, 320.0),
		]), Color("#4c5257"))
		canvas.draw_rect(Rect2(816.0, 300.0, 22.0, 12.0), Color("#1e2429"))
		canvas.draw_circle(Vector2(822.0, 306.0), 2.8, Color("#d8d0be"))
		canvas.draw_circle(Vector2(832.0, 306.0), 2.8, Color("#d8d0be"))
		for sy: float in PackedFloat32Array([301.0, 305.0, 309.0, 313.0]):
			canvas.draw_line(Vector2(842.0, sy), Vector2(853.0, sy), Color("#7d848a"), 1.0)
		canvas.draw_rect(rec, INK, false, 1.1)

	canvas.draw_rect(Rect2(64.0, 56.0, 832.0, 440.0), INK, false, 2.0)

	# 仅保留房门出口标识
	_place_pill(canvas, font, placed, 960.0, Vector2(96.0, 406.0), "← 回客厅", GOLD, 11)


# ==============================================================================
# AREA 4: 老陈小卖部 · 前店与内宅 (1480 × 540 三室贯通剖面)
# ==============================================================================
static func draw_area_4_chen_shop(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var is_night: bool = (slot == 3)
	var lamp_a: float = float(pal["lamp_alpha"])
	var dark_f: float = 0.42 if is_night else (0.14 if slot == 2 else 0.0)

	var chen_pose: String = _npc_pose(state, "chen", 4, "closed" if is_night else "counter")
	var xiaoman_pose: String = _npc_pose(state, "xiaoman", 4, "")
	var lockbox_opened: bool = bool(state.get("lockbox_opened", false))
	var a01_arguing: bool = bool(state.get("a01_arguing", false))

	canvas.draw_rect(Rect2(0.0, 0.0, 1480.0, 540.0), Color("#1e1b18"))
	# 三室连续墙面与木/水磨石地面
	ArtKit.draw_plaster_wall(canvas, Rect2(24.0, 56.0, 516.0, 210.0), Color("#a6957b"), dark_f) # 前店
	ArtKit.draw_plaster_wall(canvas, Rect2(540.0, 56.0, 480.0, 210.0), Color("#b7a890"), dark_f) # 内宅客厅
	ArtKit.draw_plaster_wall(canvas, Rect2(1020.0, 56.0, 436.0, 210.0), Color("#a49883"), dark_f) # 陈守业房间
	canvas.draw_rect(Rect2(24.0, 256.0, 1432.0, 10.0), Color("#5c4836").darkened(dark_f))
	ArtKit.draw_v_gradient(canvas, Rect2(24.0, 266.0, 516.0, 230.0), Color("#84725f").darkened(dark_f), Color("#6d5c4c").darkened(dark_f), 7)
	ArtKit.draw_wood_planks(canvas, Rect2(540.0, 266.0, 916.0, 230.0), Color("#927457"), 30.0, dark_f)

	# ------------------------------------------------------------------ 左室：前店 (0..540)
	# 顶部红白彩旗与暖色搪瓷吊灯
	canvas.draw_line(Vector2(44.0, 74.0), Vector2(520.0, 74.0), Color("#593a2b"), 1.5)
	for fi in 8:
		var fx: float = 72.0 + float(fi) * 60.0
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 10.0, 74.0), Vector2(fx + 10.0, 74.0), Vector2(fx, 92.0),
		]), Color("#b84b3e") if fi % 2 == 0 else PAPER)
	if chen_pose == "counter" or not is_night:
		_draw_soft_glow(canvas, Vector2(390.0, 260.0), 130.0, Color("#f7cc72"), 0.18 + lamp_a * 0.16, 7)

	# 回老街店门 (86, 424)
	canvas.draw_rect(Rect2(28.0, 342.0, 42.0, 126.0), Color("#364e45").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(28.0, 342.0, 42.0, 126.0), INK, false, 1.5)
	canvas.draw_rect(Rect2(68.0, 404.0, 44.0, 36.0), Color("#6b4c39"))
	canvas.draw_rect(Rect2(68.0, 404.0, 44.0, 36.0), GOLD_DIM, false, 1.1)

	# 后墙木货架 (x=136..496)
	canvas.draw_rect(Rect2(136.0, 108.0, 356.0, 134.0), Color("#594435").darkened(dark_f * 0.6))
	canvas.draw_rect(Rect2(136.0, 108.0, 356.0, 134.0), INK, false, 1.4)
	for sy: float in PackedFloat32Array([146.0, 184.0, 222.0]):
		canvas.draw_line(Vector2(142.0, sy), Vector2(486.0, sy), Color("#7d5d42"), 3.0)
	for sj in 10:
		var sx: float = 148.0 + float(sj) * 33.0
		canvas.draw_rect(Rect2(sx, 124.0, 18.0, 21.0), Color("#e6dfd0") if sj < 3 else (Color("#c96249") if sj % 2 == 0 else Color("#d9a94e")))
		canvas.draw_rect(Rect2(sx + 2.0, 160.0, 14.0, 23.0), Color("#4d2c1f") if sj % 2 == 0 else Color("#739c73"))
		canvas.draw_rect(Rect2(sx, 198.0, 19.0, 22.0), Color("#5d8c68") if sj % 3 == 0 else Color("#cf8846"))

	# 嗡嗡作响的玻璃盖橘子汽水冰柜 (锚点 230, 342)
	var vib: float = sin(elapsed * 26.0) * 0.6
	var fz := Rect2(178.0 + vib, 312.0, 104.0, 60.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(230.0, 376.0), 54.0, float(pal["shadow_alpha"]))
	_draw_soft_glow(canvas, Vector2(230.0, 336.0), 62.0, Color("#73d4e8"), 0.16, 5)
	canvas.draw_rect(fz, Color("#ccd6d8").darkened(dark_f * 0.45))
	canvas.draw_rect(Rect2(fz.position.x + 6.0, fz.position.y + 6.0, 92.0, 32.0), Color(0.68, 0.90, 0.95, 0.84))
	for fb in 5:
		var fbx: float = fz.position.x + 15.0 + float(fb) * 18.0
		canvas.draw_circle(Vector2(fbx, fz.position.y + 18.0), 4.5, Color("#e38236"))
		canvas.draw_circle(Vector2(fbx, fz.position.y + 30.0), 4.2, Color("#4f916c"))
	canvas.draw_line(Vector2(fz.get_center().x, fz.position.y + 6.0), Vector2(fz.get_center().x, fz.position.y + 38.0), Color("#6c8e96"), 1.8)
	canvas.draw_rect(Rect2(fz.position.x + 6.0, fz.position.y + 42.0, 92.0, 14.0), Color("#3b6d78"))
	canvas.draw_rect(fz, INK, false, 1.5)

	# 老陈（站在柜台后；争吵演出期间两人在内宅珠帘后对峙，不重复绘制）
	if chen_pose == "counter" and not a01_arguing:
		Act1Art.draw_npc(canvas, font, Vector2(390.0, 318.0), "", Color("#4c6463"), Color("#312c29"), {
			"height": 86.0, "gray_temples": true, "elapsed": elapsed,
		})

	# 货架柜台 (锚点 390, 336)
	var cnt := Rect2(314.0, 308.0, 152.0, 56.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(390.0, 368.0), 78.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(cnt, Color("#6b4f3b").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(320.0, 304.0, 140.0, 42.0), Color("#8a664b").darkened(dark_f * 0.5))
	canvas.draw_rect(cnt, INK, false, 1.5)
	# 橘子筐与台面盐袋
	canvas.draw_rect(Rect2(330.0, 300.0, 24.0, 12.0), Color("#9d7548"))
	for oi in 4:
		canvas.draw_circle(Vector2(335.0 + float(oi) * 5.0, 298.0), 3.0, Color("#de7b2a"))
	canvas.draw_rect(Rect2(416.0, 306.0, 20.0, 14.0), PAPER)
	canvas.draw_rect(Rect2(416.0, 310.0, 20.0, 5.0), Color("#467794"))

	if xiaoman_pose == "morning_front":
		canvas.draw_rect(Rect2(210.0, 392.0, 24.0, 34.0), Color("#4b5a63"))
		canvas.draw_rect(Rect2(210.0, 392.0, 24.0, 34.0), INK, false, 1.3)
		Act1Art.draw_npc(canvas, font, Vector2(180.0, 424.0), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 88.0, "elapsed": elapsed,
		})
		_place_pill(canvas, font, placed, 1480.0, Vector2(180.0, 326.0), "陈小满（背吉他）", GOLD, 11)

	# A01 演出：陈小满背着吉他冲出店门 + 地上散落的《出城记》谱页与滚动绿玻璃汽水瓶
	var a01_dash_t: float = float(state.get("a01_dash_t", -1.0))
	var a01_sheets: bool = bool(state.get("a01_sheets_dropped", false))
	if a01_sheets:
		var bottle_x: float = 218.0 + sin(elapsed * 2.0) * 2.0
		canvas.draw_set_transform(Vector2(bottle_x, 444.0), 0.25, Vector2.ONE)
		canvas.draw_rect(Rect2(-12.0, -4.0, 22.0, 8.0), Color("#4f916c"))
		canvas.draw_rect(Rect2(10.0, -2.5, 7.0, 5.0), Color("#73b38c"))
		canvas.draw_set_transform(Vector2.ZERO)
		for si in 4:
			var sx_s: float = 154.0 + float(si) * 28.0
			var sy_s: float = 414.0 + float((si * 13) % 22)
			var sr := Rect2(sx_s, sy_s, 18.0, 13.0)
			canvas.draw_rect(sr, Color("#f5ebd6"))
			canvas.draw_line(Vector2(sx_s + 3.0, sy_s + 4.0), Vector2(sx_s + 14.0, sy_s + 4.0), Color("#5c4a38", 0.6), 1.0)
			canvas.draw_line(Vector2(sx_s + 3.0, sy_s + 8.0), Vector2(sx_s + 14.0, sy_s + 8.0), Color("#5c4a38", 0.6), 1.0)
			canvas.draw_rect(sr, Color(GOLD, 0.72), false, 1.0)
	if a01_dash_t >= 0.0 and a01_dash_t < 0.98:
		var dash_x: float = lerpf(366.0, 74.0, a01_dash_t)
		var dash_bob: float = absf(sin(a01_dash_t * TAU * 3.0)) * 5.0
		Act1Art.draw_npc(canvas, font, Vector2(dash_x, 424.0 - dash_bob), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 88.0, "facing": -1, "emotion": "angry", "elapsed": elapsed,
		})

	# ------------------------------------------------------------------ 珠帘隔断 (x=540)
	canvas.draw_rect(Rect2(534.0, 56.0, 12.0, 66.0), Color("#4f3a2c"))
	canvas.draw_rect(Rect2(522.0, 118.0, 36.0, 8.0), Color("#5c4331"))
	canvas.draw_rect(Rect2(534.0, 456.0, 12.0, 40.0), Color("#4f3a2c"))
	for bi in 9:
		var bx: float = 526.0 + float(bi) * 3.5
		var sway_amp: float = 9.5 if a01_arguing else 3.5
		var sway_spd: float = 9.5 if a01_arguing else 2.1
		var sway: float = sin(elapsed * sway_spd + float(bi) * 0.7) * sway_amp
		for row_b in 10:
			var by: float = 132.0 + float(row_b) * 19.0
			var ox: float = sway * (float(row_b) / 10.0)
			var bcol: Color = Color("#d99c4e") if (row_b + bi) % 2 == 0 else Color("#9c6334")
			canvas.draw_circle(Vector2(bx + ox, by), 3.0, bcol)
	if a01_arguing:
		var v_p: float = 0.5 + 0.5 * sin(elapsed * 7.5)
		for vi in 3:
			var vr: float = 12.0 + float(vi) * 10.0 + v_p * 4.0
			canvas.draw_arc(Vector2(552.0, 226.0), vr, -0.7, 0.7, 12, Color("#e39664", (0.55 - float(vi) * 0.14) * v_p), 1.6)

	# ------------------------------------------------------------------ 中室：内宅客厅 (540..1020)
	var liv_win := Rect2(710.0, 96.0, 134.0, 78.0)
	canvas.draw_rect(liv_win, (pal["sky_bot"] as Color).lerp(pal["sky_top"] as Color, 0.3))
	canvas.draw_rect(liv_win, Color("#594435"), false, 3.0)
	canvas.draw_line(Vector2(777.0, 96.0), Vector2(777.0, 174.0), Color("#594435"), 2.2)
	canvas.draw_line(Vector2(710.0, 135.0), Vector2(844.0, 135.0), Color("#594435"), 2.0)

	# 垃圾桶与皱纸团 (锚点 640, 362)
	var bin := Rect2(624.0, 342.0, 32.0, 40.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(640.0, 384.0), 18.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(bin, Color("#495458"))
	canvas.draw_rect(bin, INK, false, 1.4)
	canvas.draw_circle(Vector2(635.0, 340.0), 5.5, PAPER)
	canvas.draw_circle(Vector2(645.0, 342.0), 5.0, PAPER_WARM)

	# A01 争吵演出：放在垃圾桶前景，确保老陈与背吉他的陈小满完整无遮挡对峙
	if a01_arguing:
		var shake_arg: float = sin(elapsed * 9.0) * 1.4
		Act1Art.draw_npc(canvas, font, Vector2(582.0 + shake_arg, 412.0), "", Color("#4c6463"), Color("#312c29"), {
			"height": 86.0, "gray_temples": true, "facing": 1, "emotion": "angry", "elapsed": elapsed,
		})
		Act1Art.draw_npc(canvas, font, Vector2(648.0 - shake_arg, 416.0), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 86.0, "facing": -1, "emotion": "angry", "elapsed": elapsed,
		})
		_place_pill(canvas, font, placed, 1480.0, Vector2(615.0, 316.0), "门帘后 · 父女争执", GOLD, 10)

	# 餐桌与压平的《出城记》谱子、桌角合影与证书 (锚点 716 / 785 / 854)
	var ltbl := Rect2(722.0, 362.0, 126.0, 68.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(785.0, 434.0), 66.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(ltbl, Color("#634332").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(728.0, 358.0, 114.0, 56.0), Color("#805841").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(736.0, 366.0, 42.0, 36.0), Color("#6b7c70")) # 桌布角
	# 玻璃板下的四阶段合影缩影
	for ph_i in 3:
		var pr := Rect2(724.0 + float(ph_i) * 8.0, 396.0 + float(ph_i % 2) * 3.0, 14.0, 11.0)
		canvas.draw_rect(pr, Color("#ece3ce"))
		canvas.draw_rect(Rect2(pr.position.x + 2.0, pr.position.y + 2.0, 10.0, 7.0), Color("#4c5c63"))
	# 压平的《出城记》手写曲谱
	var score_r := Rect2(778.0, 368.0, 40.0, 28.0)
	canvas.draw_rect(score_r, Color("#f5ebd6"))
	canvas.draw_rect(score_r, INK, false, 1.1)
	for sly: float in PackedFloat32Array([376.0, 383.0, 390.0]):
		canvas.draw_line(Vector2(783.0, sly), Vector2(813.0, sly), Color(INK, 0.45), 1.0)
	# 桌角压着的 1994 年旧奖状/证书
	var cert_r := Rect2(822.0, 376.0, 24.0, 30.0)
	canvas.draw_rect(cert_r, Color("#efe1c2"))
	canvas.draw_rect(cert_r, Color("#8b3b34"), false, 1.0)
	canvas.draw_circle(Vector2(838.0, 399.0), 3.0, Color("#a33e36"))
	canvas.draw_rect(ltbl, INK, false, 1.5)
	if xiaoman_pose == "living":
		Act1Art.draw_npc(canvas, font, Vector2(738.0, 358.0), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "holding_score": true, "height": 86.0, "elapsed": elapsed,
		})
		_place_pill(canvas, font, placed, 1480.0, Vector2(736.0, 260.0), "陈小满（压平曲谱）", GOLD, 10)

	# 客厅书桌抽屉 (锚点 935, 340)
	var ldesk := Rect2(886.0, 308.0, 98.0, 64.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(935.0, 374.0), 50.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(ldesk, Color("#5c402f").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(892.0, 304.0, 86.0, 42.0), Color("#7d5b42").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(908.0, 348.0, 52.0, 18.0), Color("#463022"))
	canvas.draw_rect(Rect2(916.0, 346.0, 16.0, 9.0), PAPER) # 夹缝白角
	canvas.draw_rect(Rect2(944.0, 312.0, 26.0, 18.0), Color("#e3cd9e"))
	canvas.draw_rect(ldesk, INK, false, 1.5)

	# ------------------------------------------------------------------ 内室门洞 (x=1020)
	canvas.draw_rect(Rect2(1014.0, 56.0, 12.0, 210.0), Color("#4f3a2c"))
	canvas.draw_rect(Rect2(1014.0, 456.0, 12.0, 40.0), Color("#4f3a2c"))

	# ------------------------------------------------------------------ 右室：陈守业房间 (1020..1480)
	var fwin := Rect2(1300.0, 96.0, 118.0, 84.0)
	canvas.draw_rect(fwin, (pal["sky_bot"] as Color).lerp(pal["sky_top"] as Color, 0.35))
	canvas.draw_rect(fwin, Color("#594435"), false, 3.0)
	canvas.draw_line(Vector2(1359.0, 96.0), Vector2(1359.0, 180.0), Color("#594435"), 2.2)
	canvas.draw_line(Vector2(1300.0, 138.0), Vector2(1418.0, 138.0), Color("#594435"), 2.0)

	# 木床
	var cbed := Rect2(1046.0, 252.0, 146.0, 74.0)
	canvas.draw_rect(cbed, Color("#63493a").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(1054.0, 258.0, 130.0, 62.0), Color("#697875").darkened(dark_f * 0.5))
	canvas.draw_rect(Rect2(1060.0, 264.0, 36.0, 26.0), Color("#d9ceb9").darkened(dark_f * 0.4))
	canvas.draw_rect(cbed, INK, false, 1.5)

	# 床头柜与黄铜四位密码盒 (锚点 1140, 356)
	var nstand := Rect2(1106.0, 330.0, 68.0, 52.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(1140.0, 384.0), 36.0, float(pal["shadow_alpha"]))
	canvas.draw_rect(nstand, Color("#5c4131").darkened(dark_f * 0.5))
	canvas.draw_rect(nstand, INK, false, 1.4)
	var lbox := Rect2(1118.0, 336.0, 44.0, 26.0)
	canvas.draw_rect(lbox, Color("#46595c") if not lockbox_opened else Color("#5e7a72"))
	canvas.draw_rect(lbox, GOLD if not lockbox_opened else Color("#a3d19a"), false, 1.5)
	for di in 4:
		canvas.draw_rect(Rect2(1123.0 + float(di) * 8.5, 345.0, 6.0, 9.0), Color("#d9b468"))

	# 编织地垫与露出一角的存折 (锚点 1245, 438)
	var mat := Rect2(1196.0, 412.0, 98.0, 52.0)
	canvas.draw_rect(mat, Color("#9c835d").darkened(dark_f * 0.45))
	for mx in range(1206, 1290, 12):
		canvas.draw_line(Vector2(float(mx), 414.0), Vector2(float(mx), 462.0), Color("#7d6443", 0.55), 1.1)
	canvas.draw_rect(mat, INK, false, 1.3)
	# 掀角下露出的暗红存折一角
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1272.0, 412.0), Vector2(1294.0, 412.0), Vector2(1294.0, 432.0),
	]), Color("#8c3b36"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1272.0, 412.0), Vector2(1294.0, 432.0), Vector2(1274.0, 430.0),
	]), Color("#bda47c"))

	# 靠在窗边的蒙尘旧木吉他 (锚点 1355, 348)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(1355.0, 388.0), 26.0, float(pal["shadow_alpha"]))
	canvas.draw_line(Vector2(1355.0, 268.0), Vector2(1355.0, 336.0), Color("#593720"), 9.0)
	canvas.draw_circle(Vector2(1355.0, 356.0), 24.0, Color("#8f5932").darkened(dark_f * 0.35))
	canvas.draw_circle(Vector2(1355.0, 336.0), 17.0, Color("#996138").darkened(dark_f * 0.35))
	canvas.draw_circle(Vector2(1355.0, 344.0), 8.5, Color("#241811"))
	for gs in 3:
		var gx: float = 1352.0 + float(gs) * 3.0
		canvas.draw_line(Vector2(gx, 272.0), Vector2(gx, 366.0), Color(GOLD, 0.72), 1.0)
	# 窗光斜洒吉他
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1300.0, 180.0), Vector2(1418.0, 180.0), Vector2(1446.0, 410.0), Vector2(1312.0, 410.0),
	]), pal["shaft_color"] as Color)

	canvas.draw_rect(Rect2(24.0, 56.0, 1432.0, 440.0), INK, false, 2.0)

	# 第一幕内宅调查期间：对尚未查清的关键旧物绘出柔和金色微光菱标，方便玩家辨认探索点
	var hs_a4_v: Variant = state.get("hometown_state", null)
	if hs_a4_v is HometownState:
		var hs_a4: HometownState = hs_a4_v as HometownState
		if hs_a4.is_act1_investigation_active():
			var prog: Dictionary = hs_a4.act1_core_progress()
			var clue_dots: Array = []
			if not bool(prog.get("signup", false)):
				clue_dots.append(Vector2(640.0, 326.0))
			if not bool(prog.get("box", false)):
				if not bool(prog.get("photos", false)):
					clue_dots.append(Vector2(736.0, 384.0))
				if not bool(prog.get("cert", false)):
					clue_dots.append(Vector2(834.0, 364.0))
				clue_dots.append(Vector2(1140.0, 316.0))
			elif not bool(prog.get("savings", false)):
				clue_dots.append(Vector2(1245.0, 398.0))
			if not bool(prog.get("notice", false)):
				clue_dots.append(Vector2(935.0, 294.0))
			if not bool(prog.get("guitar", false)):
				clue_dots.append(Vector2(1355.0, 252.0))
			var pulse_c: float = 0.5 + 0.5 * sin(elapsed * 4.2)
			for dp_v in clue_dots:
				var dp: Vector2 = dp_v as Vector2
				var bob_dp := dp + Vector2(0.0, -sin(elapsed * 3.6 + dp.x * 0.02) * 3.0)
				canvas.draw_circle(bob_dp, 8.0 + pulse_c * 3.0, Color(GOLD, 0.16 + 0.10 * pulse_c))
				UiChrome.draw_diamond(canvas, bob_dp, 4.2, GOLD.lerp(Color("#fff1c4"), pulse_c))

	# 仅保留出口与在场人物标注（房间家具与物证靠近自显 E 提示）
	_place_pill(canvas, font, placed, 1480.0, Vector2(86.0, 464.0), "← 回老街", GOLD, 11)
	if chen_pose == "counter" and not a01_arguing:
		_place_pill(canvas, font, placed, 1480.0, Vector2(390.0, 224.0), "老陈", GOLD, 11)


# ==============================================================================
# AREA 5: 镇东旧桥 · 河岸与老镇车站 (1480 × 540)
# ==============================================================================
static func draw_area_5_east_bridge(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var pal: Dictionary = get_time_palette(slot)
	var lamp_a: float = float(pal["lamp_alpha"])
	var is_night: bool = (slot == 3)
	var dark_f: float = 0.48 if is_night else (0.18 if slot == 2 else 0.0)
	var xiaoman_pose: String = _npc_pose(state, "xiaoman", 5, "")

	# 1) 四时段天空与远岸秋山柳影
	_draw_sky_bands(canvas, 1480.0, 195.0, slot, pal, elapsed)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 195.0), Vector2(0.0, 152.0), Vector2(210.0, 134.0), Vector2(460.0, 158.0),
		Vector2(740.0, 128.0), Vector2(1040.0, 154.0), Vector2(1290.0, 132.0), Vector2(1480.0, 150.0), Vector2(1480.0, 195.0),
	]), pal["hill_far"] as Color)
	var far_leaf: Color = pal["hill_near"] as Color
	for ti in 12:
		var tx: float = 48.0 + float(ti) * 124.0
		ArtKit.draw_layered_tree(canvas, Vector2(tx, 196.0), 0.48 + float(ti % 3) * 0.08, far_leaf, far_leaf.lightened(0.14), far_leaf.darkened(0.28), elapsed, float(ti) * 0.7)

	# 2) 粼粼宽阔河面 (y=195..325)
	var river_top: Color = Color("#5f8391") if slot == 0 else (Color("#527e8c") if slot == 1 else (Color("#694d57") if slot == 2 else Color("#122033")))
	var river_bot: Color = Color("#7ea0a6") if slot == 0 else (Color("#6d9ca6") if slot == 1 else (Color("#b87552") if slot == 2 else Color("#1b2e46")))
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 195.0, 1480.0, 130.0), river_top, river_bot, 10)
	# 日月水中倒影光带
	var orb_x: float = (pal["sun_or_moon_pos"] as Vector2).x * (1480.0 / 960.0)
	var refl_c: Color = pal["sun_color"] as Color
	for rrow in 9:
		var ry: float = 204.0 + float(rrow) * 13.0
		var rw: float = 26.0 + float(rrow) * 7.0 + sin(elapsed * 2.4 + float(rrow)) * 8.0
		canvas.draw_rect(Rect2(orb_x - rw * 0.5, ry, rw, 4.0), Color(refl_c.r, refl_c.g, refl_c.b, 0.24 - float(rrow) * 0.018))
	# 全幅动态水波纹
	for wi in 28:
		var wf: float = float(wi)
		var wx: float = fposmod(wf * 117.0 + elapsed * (14.0 + float(wi % 4) * 4.0), 1440.0) + 20.0
		var wy: float = 206.0 + float((wi * 29) % 108)
		var wa: float = 0.22 + 0.14 * sin(elapsed * 2.2 + wf)
		canvas.draw_line(Vector2(wx, wy), Vector2(wx + 24.0 + float(wi % 3) * 10.0, wy), Color(refl_c.r, refl_c.g, refl_c.b, wa), 1.3, true)

	# 3) 近岸步道、鹅卵石滩与石桥基座 (y=325..540)
	var road_c: Color = pal["ground_road"] as Color
	var grass_b: Color = pal["ground_grass"] as Color
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 325.0, 1480.0, 215.0), grass_b.lightened(0.05), grass_b.darkened(0.14), 6)
	ArtKit.draw_cobblestone_road(canvas, Rect2(0.0, 354.0, 1480.0, 134.0), road_c, dark_f)
	canvas.draw_line(Vector2(0.0, 325.0), Vector2(1480.0, 325.0), Color("#59564f").darkened(dark_f * 0.6), 3.0)

	# 西端回老街路牌 (84, 422)
	canvas.draw_rect(Rect2(60.0, 368.0, 7.0, 52.0), Color("#594435"))
	canvas.draw_rect(Rect2(34.0, 372.0, 64.0, 22.0), Color("#364546"))
	canvas.draw_rect(Rect2(34.0, 372.0, 64.0, 22.0), GOLD_DIM, false, 1.1)

	# 4) 河岸鹅卵石滩 · 打水漂 (锚点 330, 456)
	var cove := PackedVector2Array([
		Vector2(212.0, 488.0), Vector2(244.0, 408.0), Vector2(416.0, 408.0), Vector2(454.0, 488.0),
	])
	canvas.draw_colored_polygon(cove, Color("#b8ad95").darkened(dark_f * 0.6))
	canvas.draw_polyline(cove, Color("#736b5d").darkened(dark_f * 0.5), 1.6, true)
	for pi in 14:
		var px_s: float = 248.0 + float((pi * 37) % 168)
		var py_s: float = 420.0 + float((pi * 23) % 58)
		canvas.draw_circle(Vector2(px_s, py_s), 3.0 + float(pi % 3) * 1.1, Color("#858077").darkened(dark_f * 0.5))
	# 叠整齐的扁平水漂石堆 (330, 456)
	for si in 4:
		var sr := Rect2(316.0 + float(si) * 2.0, 456.0 - float(si) * 4.5, 28.0 - float(si) * 4.0, 5.5)
		canvas.draw_rect(sr, Color("#7c8487").darkened(dark_f * 0.4))
		canvas.draw_rect(sr, INK, false, 1.0)
	# 河面上淡淡涟漪暗示打水漂
	for ri in 3:
		var rt: float = fposmod(elapsed * 0.55 + float(ri) * 0.33, 1.0)
		canvas.draw_set_transform(Vector2(290.0 + float(ri) * 44.0, 296.0), 0.0, Vector2(1.0, 0.34))
		canvas.draw_arc(Vector2.ZERO, 6.0 + rt * 18.0, 0.0, TAU, 16, Color(refl_c.r, refl_c.g, refl_c.b, (1.0 - rt) * 0.38), 1.2)
		canvas.draw_set_transform(Vector2.ZERO)

	# 5) 镇东拱形旧石桥 (x=520..940，石栏杆 + 暖桥灯 + 桥上小满)
	var bridge_col: Color = Color("#999183").darkened(dark_f * 0.65)
	var bridge_dark: Color = Color("#6e685d").darkened(dark_f * 0.65)
	# 拱桥桥洞在水面下的剪影与倒影
	canvas.draw_rect(Rect2(520.0, 314.0, 420.0, 148.0), bridge_col)
	for arch_x: float in PackedFloat32Array([625.0, 730.0, 835.0]):
		canvas.draw_circle(Vector2(arch_x, 336.0), 32.0, river_bot.darkened(0.22))
	# 桥面青石纹理
	for bx in range(540, 932, 40):
		canvas.draw_line(Vector2(float(bx), 358.0), Vector2(float(bx), 456.0), Color(0.20, 0.18, 0.16, 0.24), 1.2)
	# 北侧与南侧雕石栏杆
	canvas.draw_rect(Rect2(520.0, 342.0, 420.0, 10.0), bridge_col.lightened(0.08))
	canvas.draw_rect(Rect2(520.0, 342.0, 420.0, 10.0), INK, false, 1.3)
	for bal_x in range(534, 934, 24):
		canvas.draw_rect(Rect2(float(bal_x), 352.0, 7.0, 18.0), bridge_dark)
	canvas.draw_rect(Rect2(520.0, 452.0, 420.0, 10.0), bridge_col.lightened(0.05))
	canvas.draw_rect(Rect2(520.0, 452.0, 420.0, 10.0), INK, false, 1.3)
	# 桥头石墩
	for px_b: float in PackedFloat32Array([520.0, 926.0]):
		canvas.draw_rect(Rect2(px_b, 332.0, 16.0, 26.0), bridge_col.lightened(0.10))
		canvas.draw_rect(Rect2(px_b, 332.0, 16.0, 26.0), INK, false, 1.3)
	# 桥畔老式暖桥灯
	_draw_streetlamp(canvas, Vector2(648.0, 346.0), 96.0, lamp_a, elapsed)
	if lamp_a > 0.08:
		# 桥灯在水面的金色晃动倒影
		for li in 5:
			var ly: float = 286.0 + float(li) * 7.0
			var lw: float = 26.0 - float(li) * 3.0 + sin(elapsed * 3.0 + float(li)) * 4.0
			canvas.draw_rect(Rect2(662.0 - lw * 0.5, ly, lw, 3.0), Color(1.0, 0.80, 0.40, 0.28 * lamp_a))

	# 陈小满坐在石桥栏杆上抱吉他 (锚点 730, 368) 或聊完后背着吉他步下东石阶
	var a02_leave_t: float = float(state.get("a02_leave_t", -1.0))
	if a02_leave_t >= 0.0 and a02_leave_t < 0.98:
		var lx: float = lerpf(730.0, 965.0, a02_leave_t)
		var lbob: float = absf(sin(a02_leave_t * TAU * 3.0)) * 3.5
		Act1Art.draw_npc(canvas, font, Vector2(lx, 382.0 - lbob), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 88.0, "facing": 1, "elapsed": elapsed,
		})
	elif xiaoman_pose == "bridge_guitar":
		if is_night or slot == 2:
			_draw_soft_glow(canvas, Vector2(730.0, 336.0), 62.0, Color("#a9cce8") if is_night else Color("#f7be72"), 0.22, 6)
		Act1Art.draw_npc(canvas, font, Vector2(730.0, 368.0), "", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 88.0, "facing": -1, "elapsed": elapsed,
		})
		if font != null:
			var mt: float = fposmod(elapsed * 0.45, 1.0)
			canvas.draw_string(font, Vector2(752.0 + sin(elapsed * 2.2) * 5.0, 314.0 - mt * 24.0), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(GOLD, sin(mt * PI) * 0.82))

	# 6) 老镇车站 (x=1000..1440：褪色时刻表 1120,326 + 拱形售票处 1285,344)
	var st_bldg := Rect2(1010.0, 174.0, 426.0, 194.0)
	ArtKit.draw_plaster_wall(canvas, st_bldg, Color("#b2afa4"), dark_f * 0.72)
	# 坡檐屋顶与「老镇客运站」匾额
	ArtKit.draw_tiled_roof(canvas, 1010.0, 1436.0, 178.0, 146.0, Color("#4b575c"), dark_f * 0.65, 14.0)
	canvas.draw_rect(Rect2(1140.0, 186.0, 172.0, 26.0), Color("#2c464f"))
	canvas.draw_rect(Rect2(1140.0, 186.0, 172.0, 26.0), GOLD_DIM, false, 1.3)
	if font != null:
		canvas.draw_string(font, Vector2(1176.0, 204.0), "老镇客运站", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)

	# 褪色时刻表看板 (锚点 1120, 326)
	var tboard := Rect2(1056.0, 254.0, 128.0, 76.0)
	canvas.draw_rect(tboard, Color("#2c3f45").darkened(dark_f * 0.45))
	canvas.draw_rect(tboard, GOLD_DIM, false, 1.4)
	if font != null:
		canvas.draw_string(font, tboard.position + Vector2(10.0, 20.0), "发车时刻表", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD)
		canvas.draw_string(font, tboard.position + Vector2(10.0, 40.0), "省城  07:30 / 13:20", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(PAPER, 0.80))
		canvas.draw_string(font, tboard.position + Vector2(10.0, 58.0), "狼城  07:30 (每日)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(PAPER, 0.80))

	# 拱形售票窗口 (锚点 1285, 344：暖内灯 + 统一绘本风售票员)
	var arch_box := Rect2(1228.0, 262.0, 114.0, 86.0)
	var arch_c := Vector2(1285.0, 268.0)
	# 暖黄内室灯光与拱顶玻璃
	canvas.draw_circle(arch_c, 57.0, Color("#574636"))
	canvas.draw_circle(arch_c, 52.0, Color("#f2c97d", 0.82 if is_night else 0.62))
	canvas.draw_rect(arch_box, Color("#f2c97d", 0.80 if is_night else 0.58))
	_draw_soft_glow(canvas, Vector2(1285.0, 300.0), 76.0, Color("#f8ca72"), 0.16 + lamp_a * 0.24, 6)
	# 窗内立体插画售票员（蓝色制服、眼镜、温和微笑）
	ArtKit.draw_character(canvas, Vector2(1285.0, 360.0), Color("#37526b"), Color("#2c2827"), {
		"height": 84.0, "glasses": true, "bun": true, "emotion": "warm", "shadow": false, "elapsed": elapsed,
	})
	# 玻璃窗棂、话筒圆孔与柜台台面
	canvas.draw_rect(Rect2(1218.0, 344.0, 134.0, 24.0), Color("#a8a59b").darkened(dark_f * 0.72))
	canvas.draw_rect(arch_box, INK, false, 2.0)
	canvas.draw_arc(arch_c, 56.0, PI, TAU, 20, INK, 2.2, true)
	canvas.draw_circle(Vector2(1285.0, 326.0), 7.0, Color("#403a34"), false, 1.4)
	canvas.draw_rect(Rect2(1218.0, 344.0, 134.0, 14.0), Color("#634d3c"))
	canvas.draw_rect(Rect2(1218.0, 344.0, 134.0, 14.0), INK, false, 1.3)
	# 登记簿
	canvas.draw_rect(Rect2(1262.0, 338.0, 44.0, 12.0), PAPER)
	canvas.draw_rect(Rect2(1262.0, 338.0, 44.0, 12.0), RED, false, 1.1)

	# 精简方位与车站窗口标注
	_place_pill(canvas, font, placed, 1480.0, Vector2(84.0, 422.0), "← 回小镇老街", GOLD, 11)
	if xiaoman_pose == "bridge_guitar":
		_place_pill(canvas, font, placed, 1480.0, Vector2(730.0, 272.0), "陈小满", GOLD, 11)
	_place_pill(canvas, font, placed, 1480.0, Vector2(1285.0, 224.0), "车站售票处", GOLD, 11)


# ==============================================================================
# AREA 6: 旧游乐场 (1480 × 560) — 委托 Act2Art + 标签采集防重叠
# ==============================================================================
static func draw_area_6_playground(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var slot: int = _slot_of(state)
	var is_night: bool = bool(state.get("is_night", slot == 3))
	var route_a_morning: bool = bool(state.get("route_a_morning", false))
	var ending_b_focus: bool = bool(state.get("ending_b_focus", false))

	var time_mode: String = str(state.get("time_mode", ""))
	if time_mode.is_empty():
		if route_a_morning:
			time_mode = "ending_a_dawn"
		elif ending_b_focus:
			time_mode = "ending_b_focus"
		elif is_night:
			time_mode = "night"
		else:
			time_mode = "day"

	var lit_lamps: int = 0
	if state.has("lit_lamps"):
		lit_lamps = clampi(int(state.get("lit_lamps", 0)), 0, 4)
	elif state.has("lamps_lit"):
		var lv: Variant = state.get("lamps_lit", false)
		lit_lamps = (4 if (lv as bool) else 0) if (lv is bool) else clampi(int(lv), 0, 4)
	elif bool(state.get("zhou_circuit_done", false)):
		lit_lamps = 4

	var zhou_pose: String = _npc_pose(state, "zhou", 6, "night_lantern" if is_night else "day_parts")
	var zhou_visible: bool = bool(state.get("zhou_visible", state.get("zhou_present", not zhou_pose.is_empty())))
	var zhou_action: String = str(state.get("zhou_action", ""))
	if zhou_action.is_empty():
		match zhou_pose:
			"day_parts": zhou_action = "crouch_parts"
			"night_lantern": zhou_action = "crouch_parts"
			"sit_corner": zhou_action = "sit_corner"
			"turn_screw": zhou_action = "turn_screw"
			"": zhou_action = "walk" if is_night else "crouch_parts"
			_: zhou_action = zhou_pose

	var pg_state: Dictionary = {
		"time_mode": time_mode,
		"lit_lamps": lit_lamps,
		"zhou_visible": zhou_visible,
		"zhou_action": zhou_action,
		"mouth_flashlight": bool(state.get("mouth_flashlight", is_night and zhou_pose == "night_lantern")),
		"sign_illuminated": bool(state.get("sign_illuminated", state.get("zhou_mirrors_done", false))),
		"shed_mirrors_taken": bool(state.get("shed_mirrors_taken", state.get("zhou_mirrors_done", false))),
		"shed_hairpin_taken": bool(state.get("shed_hairpin_taken", false)),
		"sign_placed_by_zhou": bool(state.get("sign_placed_by_zhou", ending_b_focus)),
		"show_npcs": bool(state.get("show_npcs", true)),
		"dusk_t": float(state.get("dusk_t", 0.20 if (slot == 2 and time_mode == "day") else 0.0)),
	}
	if state.has("lit_mask"):
		pg_state["lit_mask"] = int(state.get("lit_mask", 0))
	var passthrough_keys: Array[String] = [
		"zhou_pos", "zhou_arm_lift", "zhou_turn_away", "zhou_reveal_t", "zhou_ritual_step",
		"kid_bike_t", "route_a_peek", "route_b_peek", "route_b_focus", "lantern_pos",
		"lamp_cascade_t", "b05_empty_hold", "b05_empty_hold_t",
	]
	for passthrough_key: String in passthrough_keys:
		if state.has(passthrough_key):
			pg_state[passthrough_key] = state.get(passthrough_key)

	var prev_cap: bool = Act2Art.debug_capture_labels
	Act2Art.debug_capture_labels = true
	Act2Art.draw_area_1_playground(canvas, font, elapsed, pg_state)
	for entry_v in Act2Art.debug_captured_labels:
		if entry_v is Dictionary:
			var ed: Dictionary = entry_v as Dictionary
			var rv: Variant = ed.get("rect", null)
			if rv is Rect2:
				placed.append(rv as Rect2)
			if debug_capture_labels:
				debug_captured_labels.append({"text": str(ed.get("text", "")), "rect": rv})
	Act2Art.debug_capture_labels = prev_cap
	if not prev_cap:
		Act2Art.debug_captured_labels.clear()

	# 可选：若状态指定了手电照射方向，叠加柔和手电光束
	if is_night and zhou_visible and state.has("flashlight_dir"):
		var fd_v: Variant = state.get("flashlight_dir", Vector2.RIGHT)
		if fd_v is Vector2:
			var fdir: Vector2 = (fd_v as Vector2).normalized()
			if not fdir.is_zero_approx():
				var zp_v: Variant = pg_state.get("zhou_pos", Vector2(616.0, 282.0))
				var zp: Vector2 = zp_v as Vector2 if zp_v is Vector2 else Vector2(616.0, 282.0)
				var src: Vector2 = zp + Vector2(0.0, -40.0)
				var perp: Vector2 = Vector2(-fdir.y, fdir.x)
				canvas.draw_colored_polygon(PackedVector2Array([
					src,
					src + fdir * 145.0 + perp * 34.0,
					src + fdir * 145.0 - perp * 34.0,
				]), Color(1.0, 0.90, 0.58, 0.14))

	_place_pill(canvas, font, placed, 1480.0, Vector2(84.0, 428.0), "← 回小镇老街", GOLD, 12)


# ==============================================================================
# AREA 7: 吴叔修理店 (960 × 540) — 委托 Act3Art + 老收音机道具 + 标签同步
# ==============================================================================
static func draw_area_7_wu_shop(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var wu_state: Dictionary = {
		"car_present": bool(state.get("car_present", false)),
		"car_slide_t": float(state.get("car_slide_t", 1.0)),
		"car_depart_t": float(state.get("car_depart_t", 0.0)),
		"bell_swing_t": float(state.get("bell_swing_t", 0.0)),
		"tang_present": bool(state.get("tang_present", false)),
		"tang_walk_t": float(state.get("tang_walk_t", 1.0)),
		"tang_seated": bool(state.get("tang_seated", false)),
		"tang_holding_deck": bool(state.get("tang_holding_deck", false)),
		"repair_solved": bool(state.get("repair_solved", state.get("wu_repair_done", false))),
		"tape_locked": bool(state.get("tape_locked", state.get("tang_farewell_done", false))),
		"tape_spotted": bool(state.get("tape_spotted", state.get("wu_tape_spotted", false))),
		"stool_wiped": bool(state.get("stool_wiped", false)),
		"water_placed": bool(state.get("water_placed", false)),
		"wu_wipe_rinse_t": float(state.get("wu_wipe_rinse_t", 0.0)),
		"wu_at_door": bool(state.get("wu_at_door", false)),
	}

	var prev_cap: bool = Act3Art.debug_capture_labels
	Act3Art.debug_capture_labels = true
	Act3Art.draw_area_2_wu_shop(canvas, font, elapsed, wu_state)
	for entry_v in Act3Art.debug_captured_labels:
		if entry_v is Dictionary:
			var ed: Dictionary = entry_v as Dictionary
			var rv: Variant = ed.get("rect", null)
			if rv is Rect2:
				placed.append(rv as Rect2)
			if debug_capture_labels:
				debug_captured_labels.append({"text": str(ed.get("text", "")), "rect": rv})
	Act3Art.debug_capture_labels = prev_cap
	if not prev_cap:
		Act3Art.debug_captured_labels.clear()

	# 1) 左侧边柜与微亮复古台式老收音机 (锚点 690, 332)
	var stand := Rect2(656.0, 338.0, 68.0, 36.0)
	ProceduralArt.draw_ground_shadow(canvas, Vector2(690.0, 376.0), 36.0, 0.26)
	canvas.draw_rect(stand, Color("#594332"))
	canvas.draw_rect(Rect2(660.0, 334.0, 60.0, 8.0), Color("#73573f"))
	canvas.draw_rect(stand, INK, false, 1.3)
	_draw_vintage_radio(canvas, Vector2(690.0, 326.0), elapsed, true)

	# 2) 解析第三幕 C01~C05 状态，补充水渍老照片、油光旧磁带机、底抽屉指示与 C05 店外切片
	var hs_wu_v: Variant = state.get("hometown_state", null)
	var tang_holding_deck: bool = bool(wu_state.get("tang_holding_deck", false))
	var tape_locked: bool = bool(wu_state.get("tape_locked", false))
	var c05_active: bool = bool(state.get("c05_active", false))
	var c05_rewound: bool = bool(state.get("c05_tape_rewound", false))
	var c05_ext_active: bool = bool(state.get("c05_exterior_active", false))
	if hs_wu_v is HometownState:
		var hs_wu: HometownState = hs_wu_v as HometownState
		if hs_wu.wu_dream_done and not hs_wu.c05_exterior_done:
			c05_active = true
			if hs_wu.c05_tape_rewound:
				c05_ext_active = true
		c05_rewound = c05_rewound or hs_wu.c05_tape_rewound

	# 后墙水渍夏日老街合影相框 (Rect2(604, 110, 58, 44))
	var pf := Rect2(604.0, 110.0, 58.0, 44.0)
	canvas.draw_rect(Rect2(pf.position + Vector2(2.0, 3.0), pf.size), Color(0.06, 0.06, 0.05, 0.30))
	canvas.draw_rect(pf, Color("#593d2c"))
	var pf_in := pf.grow(-4.0)
	canvas.draw_rect(pf_in, Color("#e4d6b5"))
	canvas.draw_rect(Rect2(pf_in.position.x, pf_in.position.y, pf_in.size.x, 16.0), Color("#b4c9d1"))
	canvas.draw_rect(Rect2(pf_in.position.x, pf_in.position.y + 16.0, 22.0, 20.0), Color("#7a8078"))
	canvas.draw_line(Vector2(pf_in.position.x + 18.0, pf_in.position.y + 10.0), Vector2(pf_in.position.x + 18.0, pf_in.end.y), Color("#4f463d"), 1.6)
	canvas.draw_circle(Vector2(pf_in.position.x + 28.0, pf_in.position.y + 22.0), 2.5, Color("#495566"))
	canvas.draw_rect(Rect2(pf_in.position.x + 26.0, pf_in.position.y + 24.0, 4.0, 8.0), Color("#495566"))
	canvas.draw_circle(Vector2(pf_in.position.x + 38.0, pf_in.position.y + 22.0), 2.4, Color("#8a5d54"))
	canvas.draw_rect(Rect2(pf_in.position.x + 36.0, pf_in.position.y + 24.0, 4.0, 8.0), Color("#8a5d54"))
	# 泛黄陈年水渍斑痕与玻璃斜光
	canvas.draw_circle(Vector2(pf_in.end.x - 9.0, pf_in.end.y - 7.0), 9.0, Color(0.56, 0.41, 0.23, 0.40))
	canvas.draw_circle(Vector2(pf_in.end.x - 16.0, pf_in.end.y - 4.0), 5.5, Color(0.56, 0.41, 0.23, 0.30))
	canvas.draw_line(pf_in.position + Vector2(6.0, 3.0), pf_in.position + Vector2(20.0, 31.0), Color(1.0, 0.98, 0.92, 0.25), 3.0)
	canvas.draw_rect(pf, INK, false, 1.3)

	# 柜台右侧：磨出油光、断了一边提手的旧磁带机 / C05 复制磁带卡座 (Rect2(552, 224, 62, 30))
	if not tang_holding_deck or c05_active:
		var rec_r := Rect2(552.0, 224.0, 62.0, 30.0)
		if c05_active and not c05_rewound:
			_draw_soft_glow(canvas, rec_r.get_center(), 28.0, GOLD, 0.22 + 0.10 * sin(elapsed * 3.4), 5)
		# 断了一边的提手（左半截断口）
		canvas.draw_line(Vector2(rec_r.position.x + 8.0, rec_r.position.y - 4.0), Vector2(rec_r.position.x + 26.0, rec_r.position.y - 4.0), Color("#63696e"), 1.8)
		canvas.draw_line(Vector2(rec_r.position.x + 26.0, rec_r.position.y - 4.0), Vector2(rec_r.position.x + 26.0, rec_r.position.y), Color("#63696e"), 1.6)
		canvas.draw_rect(rec_r, Color("#2f363c"))
		canvas.draw_line(rec_r.position + Vector2(4.0, 3.0), rec_r.position + Vector2(56.0, 3.0), Color(1.0, 1.0, 1.0, 0.38), 1.6)
		canvas.draw_rect(Rect2(rec_r.position.x + 6.0, rec_r.position.y + 8.0, 28.0, 14.0), Color("#151a1f"))
		canvas.draw_circle(Vector2(rec_r.position.x + 14.0, rec_r.position.y + 15.0), 3.6, GOLD if c05_active else Color("#cfc7b4"))
		canvas.draw_circle(Vector2(rec_r.position.x + 26.0, rec_r.position.y + 15.0), 3.6, GOLD if c05_active else Color("#cfc7b4"))
		for sg_y: float in PackedFloat32Array([231.0, 236.0, 241.0, 246.0]):
			canvas.draw_line(Vector2(rec_r.position.x + 39.0, sg_y), Vector2(rec_r.end.x - 5.0, sg_y), Color("#707980"), 1.1)
		canvas.draw_rect(rec_r, GOLD if c05_active else INK, false, 1.2)
		if c05_active:
			# 摆在旁边的复制备份磁带
			var ct := Rect2(618.0, 232.0, 16.0, 20.0)
			canvas.draw_rect(ct, Color("#232a30"))
			canvas.draw_rect(Rect2(ct.position.x + 2.0, ct.position.y + 3.0, 12.0, 5.0), Color("#f4ede0"))
			canvas.draw_rect(ct, GOLD, false, 1.0)

	# 柜台最底抽屉醒目指示符 (587, 274)
	var drw_ind := Vector2(587.0, 274.0)
	if tape_locked or c05_active:
		var dp: float = 0.5 + 0.5 * sin(elapsed * 3.2)
		canvas.draw_rect(Rect2(546.0, 264.0, 82.0, 20.0), Color(GOLD, 0.55 + 0.30 * dp), false, 1.6)
		UiChrome.draw_diamond(canvas, drw_ind + Vector2(28.0, 0.0), 3.4, Color(GOLD, 0.80))

	# C05 室外路口切面画窗（店外电动车 + 灰蓝色轿车 + 唐棠手机照片提示）
	if c05_active or c05_ext_active:
		var cut_r := Rect2(742.0, 294.0, 110.0, 174.0)
		canvas.draw_rect(cut_r, Color("#182126"))
		canvas.draw_rect(Rect2(cut_r.position.x + 4.0, cut_r.position.y + 24.0, cut_r.size.x - 8.0, 58.0), Color("#8eb0bd"))
		canvas.draw_rect(Rect2(cut_r.position.x + 4.0, cut_r.position.y + 82.0, cut_r.size.x - 8.0, 86.0), Color("#8a8375"))
		# 缩微电动车（路口）与灰蓝色轿车（路沿稍隔几步）
		canvas.draw_set_transform(Vector2(cut_r.position.x + 30.0, cut_r.position.y + 114.0), 0.0, Vector2(0.74, 0.74))
		_draw_electric_scooter(canvas, Vector2.ZERO, elapsed, c05_ext_active, true)
		canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_set_transform(Vector2(cut_r.position.x + 68.0, cut_r.position.y + 154.0), 0.0, Vector2(0.56, 0.56))
		_draw_tang_sedan(canvas, Vector2.ZERO, elapsed, c05_ext_active)
		canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_rect(cut_r, GOLD if c05_ext_active else GOLD_DIM, false, 1.5)
		if font != null:
			canvas.draw_string(font, cut_r.position + Vector2(8.0, 16.0), "店外路口 · 告别", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GOLD)
		_place_pill(canvas, font, placed, 960.0, Vector2(797.0, 278.0), "店外 · 电动车与轿车", GOLD if c05_ext_active else PAPER, 10)

	_place_pill(canvas, font, placed, 960.0, Vector2(92.0, 422.0), "← 回小镇老街", GOLD, 11)


# ==============================================================================
# AREA 8: 梦境 · 陈守业 (960 × 540) — 委托 Act1Art
# ==============================================================================
static func draw_area_8_chen_dream(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var dream_stage: int = clampi(int(state.get("dream_stage", 0)), 0, 2)
	var visited_v: Variant = state.get("visited", state.get("dream_visited", {}))
	var visited: Dictionary = visited_v as Dictionary if visited_v is Dictionary else {}
	var flashback: String = str(state.get("flashback", ""))
	var title_timer: float = float(state.get("title_timer", state.get("dream_title_timer", 0.0)))
	var title_stage: int = int(state.get("title_stage", dream_stage))

	Act1Art.draw_area_7_dream(canvas, font, dream_stage, elapsed, visited, state)
	if bool(state.get("draw_framing", true)):
		Act1Art.draw_dream_framing(canvas, font, dream_stage, elapsed, title_timer, title_stage, flashback)


# ==============================================================================
# AREA 9: 梦境 · 周德海与阳光下的秋千 (960 × 540) — 全新原创标志性梦境美术
# ==============================================================================
static func draw_area_9_zhou_dream(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var dream_stage: int = clampi(int(state.get("dream_stage", 0)), 0, 3)
	var ribbon := Rect2(290.0, 58.0, 380.0, 28.0)
	placed.append(ribbon)

	# 1) 严格契合《灯下的秋千》文本：天刚黑，路灯只照到座板前方与红鞋尖，链扣始终在光圈外；阶段 3 才将提灯挂上横梁
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 0.0, 960.0, 226.0), Color("#182438"), Color("#4c576c"), 14)
	var lamp := Vector2(313.0, 139.0)
	canvas.draw_line(lamp + Vector2(-38.0, 254.0), lamp + Vector2(-38.0, -8.0), Color("#303b43"), 7.0)
	canvas.draw_line(lamp + Vector2(-38.0, -8.0), lamp, Color("#303b43"), 5.0)
	_draw_soft_glow(canvas, lamp, 57.0, Color("#e0ad68"), 0.27, 7)
	canvas.draw_circle(lamp, 5.0, Color("#ebc68e"))

	# 远处摇曳高大白杨/松树林剪影（统一层次树冠）
	for ti in 11:
		var tx: float = 36.0 + float(ti) * 90.0
		var tsc: float = 0.72 + float((ti * 19) % 36) / 110.0
		var foliage_c: Color = Color("#3a4847") if dream_stage < 2 else Color("#3c464c")
		ArtKit.draw_layered_tree(canvas, Vector2(tx, 228.0), tsc, foliage_c, foliage_c.lightened(0.14), Color("#463f38"), elapsed * (0.65 if dream_stage == 1 else 1.0), float(ti) * 0.8)

	# 2) 暮色游乐场砂石地面与柔和树影
	var gravel_top: Color = Color("#585664")
	var gravel_bot: Color = Color("#45444e")
	ArtKit.draw_v_gradient(canvas, Rect2(0.0, 224.0, 960.0, 316.0), gravel_top, gravel_bot, 12)
	# 细砂石质感微点
	for gi in 42:
		var gx: float = fposmod(float(gi) * 79.3 + 22.0, 920.0) + 20.0
		var gy: float = 240.0 + fposmod(float(gi) * 43.7, 260.0)
		canvas.draw_circle(Vector2(gx, gy), 1.6, Color("#a39579", 0.30))
	# 斜拉过砂地的长长白杨树影
	var tsh_sw: float = sin(elapsed * (0.9 if dream_stage == 1 else 1.7)) * 4.5
	for sh_x: float in PackedFloat32Array([76.0, 286.0, 742.0]):
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(sh_x, 224.0), Vector2(sh_x + 48.0, 224.0),
			Vector2(sh_x + 154.0 + tsh_sw, 510.0), Vector2(sh_x + 86.0 + tsh_sw, 510.0),
		]), Color(0.18, 0.20, 0.26, 0.20))

	# 路灯暖光锥：精确只照亮秋千座板前方与红鞋尖，顶部横梁链扣处于暗影中
	canvas.draw_colored_polygon(PackedVector2Array([lamp, Vector2(498.0, 400.0), Vector2(305.0, 401.0)]), Color(0.96, 0.77, 0.48, 0.13))

	# 3) 中央蓝漆铁艺秋千 A 字架 (x = 480)
	var frame_blue: Color = Color("#467696")
	var frame_dark: Color = Color("#2f536b")
	var top_y: float = 166.0
	var ground_y: float = 382.0
	# 地面 A 字架细长斜影
	canvas.draw_line(Vector2(382.0, ground_y), Vector2(452.0, ground_y + 42.0), Color(0.28, 0.29, 0.25, 0.22), 5.0, true)
	canvas.draw_line(Vector2(578.0, ground_y), Vector2(648.0, ground_y + 42.0), Color(0.28, 0.29, 0.25, 0.22), 5.0, true)
	# 左侧与右侧 A 字蓝漆铁腿 + 横梁
	canvas.draw_line(Vector2(382.0, ground_y), Vector2(416.0, top_y), frame_dark, 7.0, true)
	canvas.draw_line(Vector2(442.0, ground_y), Vector2(416.0, top_y), frame_blue, 6.5, true)
	canvas.draw_line(Vector2(518.0, ground_y), Vector2(544.0, top_y), frame_dark, 7.0, true)
	canvas.draw_line(Vector2(578.0, ground_y), Vector2(544.0, top_y), frame_blue, 6.5, true)
	canvas.draw_line(Vector2(404.0, top_y), Vector2(556.0, top_y), frame_blue, 8.0, true)
	canvas.draw_line(Vector2(404.0, top_y - 2.0), Vector2(556.0, top_y - 2.0), Color("#8ec0de", 0.55), 2.0, true)
	# 横梁上的两只铁链挂环支架
	var left_hook := Vector2(456.0, top_y + 2.0)
	var right_hook := Vector2(504.0, top_y + 2.0)
	canvas.draw_rect(Rect2(left_hook.x - 5.0, top_y - 5.0, 10.0, 12.0), Color("#3c4b54"))
	canvas.draw_rect(Rect2(right_hook.x - 5.0, top_y - 5.0, 10.0, 12.0), Color("#6e4632") if dream_stage < 2 else Color("#3c4b54"))

	# 5) 按 dream_stage 0 / 1 / 2 分流呈现核心文学画面
	match dream_stage:
		0:
			# ---- Stage 0: 晃动的旧螺丝 · 十岁囡囡穿红鞋高高荡起秋千 + 蹲着理纸壳的老周 ----
			var sw_ang: float = sin(elapsed * 2.15) * 0.42
			var chain_len: float = 148.0
			var l_seat: Vector2 = left_hook + Vector2(sin(sw_ang) * chain_len, cos(sw_ang) * chain_len)
			var r_seat: Vector2 = right_hook + Vector2(sin(sw_ang) * chain_len, cos(sw_ang) * chain_len)
			var seat_mid: Vector2 = (l_seat + r_seat) * 0.5
			# 摆动中的地面投影
			ProceduralArt.draw_ground_shadow(canvas, Vector2(seat_mid.x, ground_y + 16.0), 28.0 - absf(sw_ang) * 12.0, 0.20)
			# 两条铁链（右链顶扣带微颤）
			var vib_x: float = sin(elapsed * 22.0) * 1.4
			canvas.draw_line(left_hook, l_seat, Color("#565e63"), 2.4, true)
			canvas.draw_line(right_hook + Vector2(vib_x, 0.0), r_seat, Color("#734a36"), 2.4, true)
			# 木质秋千座板
			canvas.draw_line(l_seat + Vector2(-6.0, 0.0), r_seat + Vector2(6.0, 0.0), Color("#7d5638"), 7.5, true)
			canvas.draw_line(l_seat + Vector2(-6.0, 0.0), r_seat + Vector2(6.0, 0.0), INK, 1.2, true)

			# 十岁女孩囡囡坐在秋千上（双辫飘起、浅黄碎花裙、亮红小鞋与半松的蝴蝶结）
			var girl_sw: float = sw_ang * 14.0
			# 悬空晃动的双腿 + 亮红鞋（左红鞋带清晰半松蝴蝶结）
			var l_foot: Vector2 = seat_mid + Vector2(-9.0 + girl_sw * 0.45, 22.0 - absf(sw_ang) * 8.0)
			var r_foot: Vector2 = seat_mid + Vector2(9.0 + girl_sw * 0.45, 21.0 - absf(sw_ang) * 8.0)
			canvas.draw_line(seat_mid + Vector2(-8.0, 2.0), l_foot, SKIN, 4.4, true)
			canvas.draw_line(seat_mid + Vector2(8.0, 2.0), r_foot, SKIN, 4.4, true)
			# 白袜与亮红色皮鞋
			canvas.draw_circle(l_foot + Vector2(0.0, -3.5), 3.0, Color("#f7f4ec"))
			canvas.draw_circle(r_foot + Vector2(0.0, -3.5), 3.0, Color("#f7f4ec"))
			var l_shoe := Rect2(l_foot.x - 5.5, l_foot.y - 2.0, 12.5, 7.0)
			var r_shoe := Rect2(r_foot.x - 5.5, r_foot.y - 2.0, 12.5, 7.0)
			canvas.draw_rect(l_shoe, Color("#cc332d"))
			canvas.draw_rect(r_shoe, Color("#cc332d"))
			canvas.draw_rect(l_shoe, INK, false, 1.0)
			canvas.draw_rect(r_shoe, INK, false, 1.0)
			# 左红鞋上半松垂落的鞋带蝴蝶结
			var bow_p: Vector2 = l_foot + Vector2(2.0, -2.0)
			canvas.draw_arc(bow_p + Vector2(-3.0, -1.5), 3.2, 0.0, TAU, 10, Color("#f7e5d0"), 1.3, true)
			canvas.draw_line(bow_p, bow_p + Vector2(5.5, 7.5 + sin(elapsed * 5.0) * 1.5), Color("#f7e5d0"), 1.4, true)
			canvas.draw_line(bow_p, bow_p + Vector2(-2.0, 6.0), Color("#f7e5d0"), 1.2, true)
			# 连衣裙躯干、紧握铁链的双手与双马尾头部（统一绘本立体插画质感）
			var dress := PackedVector2Array([
				seat_mid + Vector2(-11.5, -34.0), seat_mid + Vector2(11.5, -34.0),
				seat_mid + Vector2(17.0, 3.0), seat_mid + Vector2(-17.0, 3.0),
			])
			canvas.draw_colored_polygon(dress, Color("#f2d68d"))
			canvas.draw_colored_polygon(PackedVector2Array([
				seat_mid + Vector2(-11.0, -34.0), seat_mid + Vector2(-3.0, -34.0),
				seat_mid + Vector2(-5.0, 3.0), seat_mid + Vector2(-16.0, 3.0),
			]), Color(1.0, 0.96, 0.82, 0.34))
			canvas.draw_colored_polygon(PackedVector2Array([
				seat_mid + Vector2(4.0, -34.0), seat_mid + Vector2(11.5, -34.0),
				seat_mid + Vector2(17.0, 3.0), seat_mid + Vector2(7.0, 3.0),
			]), Color("#c9a55b", 0.32))
			# 领口小碎花荷叶白领
			canvas.draw_circle(seat_mid + Vector2(-4.5, -32.0), 4.2, Color("#faf4e6"))
			canvas.draw_circle(seat_mid + Vector2(4.5, -32.0), 4.2, Color("#faf4e6"))
			canvas.draw_polyline(dress, INK, 1.3, true)
			canvas.draw_line(seat_mid + Vector2(-10.0, -26.0), l_seat + Vector2(0.0, -26.0), Color("#f0d38c"), 4.2, true)
			canvas.draw_line(seat_mid + Vector2(10.0, -26.0), r_seat + Vector2(0.0, -26.0), Color("#f0d38c"), 4.2, true)
			canvas.draw_circle(l_seat + Vector2(0.0, -26.0), 3.0, ArtKit.SKIN)
			canvas.draw_circle(r_seat + Vector2(0.0, -26.0), 3.0, ArtKit.SKIN)
			var g_head: Vector2 = seat_mid + Vector2(0.0, -46.5)
			var braid_fl: float = -sw_ang * 14.0
			# 飘起的双马尾与红发绳
			canvas.draw_circle(g_head + Vector2(-12.5 + braid_fl, 2.5), 6.0, Color("#241e1d"))
			canvas.draw_circle(g_head + Vector2(12.5 + braid_fl, 2.5), 6.0, Color("#241e1d"))
			canvas.draw_circle(g_head + Vector2(-9.5 + braid_fl * 0.4, -3.2), 2.4, Color("#d4463c"))
			canvas.draw_circle(g_head + Vector2(9.5 + braid_fl * 0.4, -3.2), 2.4, Color("#d4463c"))
			canvas.draw_circle(g_head, 11.4, INK)
			canvas.draw_circle(g_head, 10.4, ArtKit.SKIN)
			# 齐刘海与顶发高光
			canvas.draw_arc(g_head + Vector2(0.0, -1.5), 10.8, PI * 0.94, PI * 2.06, 16, Color("#241e1d"), 5.4, true)
			canvas.draw_colored_polygon(PackedVector2Array([
				g_head + Vector2(-8.8, -5.5), g_head + Vector2(8.8, -5.5),
				g_head + Vector2(7.0, -1.6), g_head + Vector2(2.0, -2.5),
				g_head + Vector2(-2.0, -1.6), g_head + Vector2(-7.0, -2.2),
			]), Color("#241e1d"))
			# 腮红、星眸高光与开心笑容
			canvas.draw_circle(g_head + Vector2(-5.4, 3.0), 2.3, Color("#e88478", 0.42))
			canvas.draw_circle(g_head + Vector2(5.4, 3.0), 2.3, Color("#e88478", 0.42))
			canvas.draw_circle(g_head + Vector2(-3.5, 1.0), 1.6, INK)
			canvas.draw_circle(g_head + Vector2(3.5, 1.0), 1.6, INK)
			canvas.draw_circle(g_head + Vector2(-4.0, 0.4), 0.65, Color(1.0, 1.0, 1.0, 0.92))
			canvas.draw_circle(g_head + Vector2(3.0, 0.4), 0.65, Color(1.0, 1.0, 1.0, 0.92))
			canvas.draw_arc(g_head + Vector2(0.0, 3.5), 3.4, 0.15, PI - 0.15, 10, Color("#b84b3e"), 1.4, true)

			# 老周蹲在纸壳堆旁 (315, 424)
			Act2Art.draw_lao_zhou(canvas, font, Vector2(315.0, 424.0), elapsed, {
				"action": "look_up", "is_night": false, "turn_away": 0.0,
			})

			_place_pill(canvas, font, placed, 960.0, Vector2(480.0, 356.0), "十岁囡囡 · 半松蝴蝶结红鞋", GOLD, 11)
			_place_pill(canvas, font, placed, 960.0, Vector2(292.0, 476.0), "等她荡回来的爷爷", PAPER, 11)

		1:
			# ---- Stage 1: 断链与静默 · 顶端铁链断裂垂晃 + 斜垂空座 + 孤零零沾灰红鞋 (535, 418) ----
			var slight_sw: float = sin(elapsed * 1.1) * 3.0
			# 左链仍连着歪斜空秋千板
			var l_low := Vector2(452.0 + slight_sw, 330.0)
			canvas.draw_line(left_hook, l_low, Color("#565e63"), 2.5, true)
			# 右侧顶端断口 + 垂晃的生锈断链节
			canvas.draw_line(right_hook, right_hook + Vector2(2.0, 22.0), Color("#7a462f"), 2.6, true)
			for dl in 4:
				var d_p := Vector2(506.0 + sin(elapsed * 1.6 + float(dl) * 0.4) * 3.0, 206.0 + float(dl) * 14.0)
				canvas.draw_arc(d_p, 4.5, 0.0, TAU, 10, Color("#854e34"), 1.8, true)
			# 斜斜垂落在地面的空木座板
			var r_drop := Vector2(488.0 + slight_sw * 0.5, 368.0)
			canvas.draw_line(l_low, r_drop, Color("#735035"), 7.5, true)
			canvas.draw_line(l_low, r_drop, INK, 1.3, true)
			canvas.draw_line(r_drop, Vector2(508.0, 384.0), Color("#6e4835"), 2.0, true)

			# 孤零零落在白昼砂地上的沾灰红鞋 (535, 418)
			var shoe_p := Vector2(535.0, 418.0)
			ProceduralArt.draw_ground_shadow(canvas, shoe_p + Vector2(2.0, 6.0), 18.0, 0.24)
			canvas.draw_circle(shoe_p, 26.0, Color(1.0, 0.94, 0.78, 0.22))
			canvas.draw_colored_polygon(PackedVector2Array([
				shoe_p + Vector2(-14.0, 4.0), shoe_p + Vector2(-11.0, -7.0),
				shoe_p + Vector2(4.0, -5.0), shoe_p + Vector2(16.0, 2.0),
				shoe_p + Vector2(14.0, 8.0), shoe_p + Vector2(-13.0, 8.0),
			]), Color("#bf3a32"))
			# 鞋面薄尘与散开的白色鞋带
			canvas.draw_circle(shoe_p + Vector2(4.0, 1.0), 4.5, Color("#d4cab2", 0.42))
			canvas.draw_polyline(PackedVector2Array([
				shoe_p + Vector2(-2.0, -4.0), shoe_p + Vector2(6.0, -10.0),
				shoe_p + Vector2(15.0, -3.0), shoe_p + Vector2(24.0, 5.0),
			]), Color("#f5ede0"), 1.5, true)

			_place_pill(canvas, font, placed, 960.0, Vector2(512.0, 224.0), "断开的锈铁链", GOLD, 11)
			_place_pill(canvas, font, placed, 960.0, Vector2(535.0, 460.0), "灯影外的小红鞋", GOLD, 11)

		3:
			var lantern := right_hook + Vector2(20, 15)
			_draw_soft_glow(canvas, lantern, 82, Color("#ffd18a"), 0.52, 8)
			canvas.draw_circle(lantern, 6, Color("#ffda97"))
			for hook in [left_hook, right_hook]:
				canvas.draw_line(hook, hook + Vector2(0, 147), Color("#bab6a7"), 3, true)
				canvas.draw_arc(hook, 5, 0, TAU, 14, GOLD, 2, true)
			canvas.draw_line(left_hook + Vector2(-5, 147), right_hook + Vector2(5, 147), Color("#b8946b"), 7, true)
			Act2Art.draw_lao_zhou(canvas, font, Vector2(512, 386), elapsed, {"action": "look_up"})
		_:
			# ---- Stage 2: 擦红鞋 · 老周蹲在搪瓷水盆旁 (640, 415) 轻轻擦净一双红鞋 ----
			# 背景安静静止的空秋千
			var l_rest := Vector2(456.0, 326.0)
			var r_rest := Vector2(504.0, 326.0)
			canvas.draw_line(left_hook, l_rest, Color("#565e63", 0.78), 2.2, true)
			canvas.draw_line(right_hook, r_rest, Color("#565e63", 0.78), 2.2, true)
			canvas.draw_line(l_rest + Vector2(-5.0, 0.0), r_rest + Vector2(5.0, 0.0), Color("#735035"), 6.5, true)

			# 搪瓷洗脸盆 (640, 415) + 柔和斜光微尘
			var basin := Vector2(640.0, 415.0)
			_draw_soft_glow(canvas, basin + Vector2(0.0, -14.0), 86.0, Color("#fae0a2"), 0.24, 8)
			ProceduralArt.draw_ground_shadow(canvas, basin + Vector2(0.0, 10.0), 34.0, 0.26)
			canvas.draw_set_transform(basin, 0.0, Vector2(1.0, 0.48))
			canvas.draw_circle(Vector2.ZERO, 30.0, Color("#e8e4da"))
			canvas.draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 24, Color("#2f607d"), 3.2, true)
			canvas.draw_circle(Vector2.ZERO, 24.0, Color("#8ab8c9", 0.85))
			var rip_r: float = 8.0 + fposmod(elapsed * 10.0, 13.0)
			canvas.draw_arc(Vector2.ZERO, rip_r, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.45), 1.2)
			canvas.draw_set_transform(Vector2.ZERO)

			# 老周安静蹲在盆侧 (592, 422)，手拿湿布来回擦净一双红鞋
			Act2Art.draw_lao_zhou(canvas, font, Vector2(592.0, 422.0), elapsed, {
				"action": "crouch_parts", "is_night": false, "turn_away": 0.0,
			})
			# 擦得发亮的一双红鞋摆在盆沿旁
			var wipe_dx: float = sin(elapsed * 3.6) * 4.5
			for s_i in 2:
				var sx: float = 618.0 + float(s_i) * 22.0
				var sr := Rect2(sx, 426.0, 17.0, 10.0)
				canvas.draw_rect(sr, Color("#d4332c"))
				canvas.draw_line(sr.position + Vector2(3.0, 2.5), sr.position + Vector2(11.0, 2.5), Color(1.0, 0.90, 0.85, 0.65), 1.4)
				canvas.draw_rect(sr, INK, false, 1.0)
			# 手中来回轻拭的白棉布
			canvas.draw_circle(Vector2(624.0 + wipe_dx, 426.0), 5.5, Color("#f5f2eb"))

			_place_pill(canvas, font, placed, 960.0, Vector2(480.0, 356.0), "灯下的空秋千", PAPER, 11)
			_place_pill(canvas, font, placed, 960.0, Vector2(636.0, 476.0), "搪瓷水盆 · 擦干净的红鞋", GOLD, 11)

	# 6) 漂浮金色花粉与微尘
	var mote_spd: float = 0.04 if dream_stage == 1 else 0.08
	for mi in 24:
		var mf: float = float(mi)
		var mt: float = fposmod(elapsed * mote_spd + mf * 0.137, 1.0)
		var mx: float = 48.0 + fposmod(mf * 91.7 + sin(elapsed * 0.9 + mf) * 18.0, 864.0)
		var my: float = lerpf(500.0, 74.0, mt)
		var ma: float = sin(mt * PI) * 0.56
		canvas.draw_circle(Vector2(mx, my), 1.7 + float(mi % 3) * 0.5, Color(1.0, 0.92, 0.62, ma))

	# 7) 柔焦暖白昼梦境画框与顶部丝带标题「梦境 · 周德海 · 灯下的秋千」
	for vi in 4:
		var th: float = 8.0 + float(vi) * 8.0
		var va: float = 0.18 - float(vi) * 0.038
		canvas.draw_rect(Rect2(th * 0.5, 44.0 + th * 0.4, 960.0 - th, 496.0 - th * 0.8), Color(0.24, 0.19, 0.13, va), false, th)
	var outer := Rect2(14.0, 48.0, 932.0, 484.0)
	canvas.draw_rect(outer, Color(GOLD, 0.55), false, 1.4)
	UiChrome.draw_corner_flourishes(canvas, outer, Color(GOLD, 0.82), 11.0, 1.8)

	if not bool(state.get("suppress_ribbon", false)):
		canvas.draw_rect(ribbon, Color(0.10, 0.09, 0.08, 0.78))
		canvas.draw_rect(ribbon, Color(GOLD, 0.62), false, 1.1)
		if font != null:
			var r_txt: String = "梦境 · 周德海 · 灯下的秋千"
			var rw: float = font.get_string_size(r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			canvas.draw_string(font, Vector2(480.0 - rw * 0.5, 77.0), r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)


# ==============================================================================
# AREA 10: 梦境 · 吴长庚 (1480 × 540) — 委托 Act3Art + 标签同步
# ==============================================================================
static func draw_area_10_wu_dream(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var road_spoken: bool = bool(state.get("road_spoken", false))
	var tape_rewound: bool = bool(state.get("tape_rewound", false))
	var wu_dream_state: Dictionary = {
		"road_spoken": road_spoken,
		"tape_rewound": tape_rewound,
		"tang_road_state": int(state.get("tang_road_state", 2 if road_spoken else 0)),
		"tang_walk_away_t": float(state.get("tang_walk_away_t", 1.0 if road_spoken else 0.0)),
	}

	var prev_cap: bool = Act3Art.debug_capture_labels
	Act3Art.debug_capture_labels = debug_capture_labels
	Act3Art.draw_area_3_dream(canvas, font, elapsed, wu_dream_state)
	if debug_capture_labels:
		for entry_v in Act3Art.debug_captured_labels:
			if entry_v is Dictionary:
				var ed: Dictionary = entry_v as Dictionary
				debug_captured_labels.append({"text": str(ed.get("text", "")), "rect": ed.get("rect", Rect2())})
	Act3Art.debug_capture_labels = prev_cap

	# 区 2 田埂水洼蛙鸣涟漪 + 区 3 雨夜桌上信笺与拆装旧零件细节
	for fi in 3:
		var ff: float = float(fi)
		var ft: float = fposmod(elapsed * 0.65 + ff * 0.34, 1.0)
		var fc := Vector2(534.0 + ff * 38.0, 356.0 + float(fi % 2) * 44.0)
		canvas.draw_set_transform(fc, 0.0, Vector2(1.0, 0.36))
		canvas.draw_arc(Vector2.ZERO, 4.0 + ft * 14.0, 0.0, TAU, 14, Color(0.56, 0.78, 0.66, (1.0 - ft) * 0.45), 1.2)
		canvas.draw_set_transform(Vector2.ZERO)

	# 桌灯下的未寄出信封与拆装零件剪影
	canvas.draw_rect(Rect2(1156.0, 276.0, 24.0, 16.0), Color("#ebe1cc"))
	canvas.draw_polyline(PackedVector2Array([
		Vector2(1156.0, 276.0), Vector2(1168.0, 285.0), Vector2(1180.0, 276.0),
	]), Color("#8a684b"), 1.1)
	canvas.draw_circle(Vector2(1276.0, 282.0), 4.2, Color("#6b747a"))
	canvas.draw_rect(Rect2(1284.0, 278.0, 10.0, 8.0), Color("#465057"))

	if bool(state.get("draw_framing", true)):
		var cam_x: float = float(state.get("camera_x", 0.0))
		if absf(cam_x) > 0.01:
			canvas.draw_set_transform(Vector2(cam_x, 0.0))
		Act3Art.draw_dream_framing(canvas, font, elapsed, road_spoken, tape_rewound)
		if absf(cam_x) > 0.01:
			canvas.draw_set_transform(Vector2.ZERO)


# ==============================================================================
# AREA 11: 尾声 · 狼城罐头厂 (960 × 540) — 委托 Act3Art + 贴黄标签流水线/退货区/窗影倒影
# ==============================================================================
static func draw_area_11_factory(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var placed: Array[Rect2] = []
	var can_steps: int = int(state.get("can_steps", state.get("factory_steps", 0)))
	var obs_line: bool = bool(state.get("e02_obs_line", false))
	var obs_pineapple: bool = bool(state.get("e02_obs_pineapple", false))
	var hs_fac_v: Variant = state.get("hometown_state", null)
	if hs_fac_v is HometownState:
		var hs_fac: HometownState = hs_fac_v as HometownState
		obs_line = obs_line or hs_fac.e02_obs_line
		obs_pineapple = obs_pineapple or hs_fac.e02_obs_pineapple

	var fac_state: Dictionary = {
		"can_steps": can_steps,
		"neighbor_swapped": bool(state.get("neighbor_swapped", can_steps >= 2)),
		"stamper_hit_t": float(state.get("stamper_hit_t", 0.0)),
		"e03_cinema_hold_t": float(state.get("e03_cinema_hold_t", 0.0)),
	}

	var prev_cap: bool = Act3Art.debug_capture_labels
	Act3Art.debug_capture_labels = true
	Act3Art.draw_area_5_factory(canvas, font, elapsed, fac_state)
	for entry_v in Act3Art.debug_captured_labels:
		if entry_v is Dictionary:
			var ed: Dictionary = entry_v as Dictionary
			var rv: Variant = ed.get("rect", null)
			if rv is Rect2:
				placed.append(rv as Rect2)
			if debug_capture_labels:
				debug_captured_labels.append({"text": str(ed.get("text", "")), "rect": rv})
	Act3Art.debug_capture_labels = prev_cap
	if not prev_cap:
		Act3Art.debug_captured_labels.clear()

	# 1) 厂房左侧冷青高窗 + 玻璃内隐约的腕表与人影反光
	var fwin := Rect2(74.0, 134.0, 96.0, 68.0)
	canvas.draw_rect(fwin, Color("#17232b"))
	canvas.draw_rect(Rect2(fwin.position.x + 4.0, fwin.position.y + 4.0, fwin.size.x - 8.0, fwin.size.y - 8.0), Color("#263a47"))
	canvas.draw_line(fwin.position + Vector2(14.0, 58.0), fwin.position + Vector2(46.0, 10.0), Color(0.75, 0.90, 0.98, 0.16), 6.0)
	# 玻璃微弱倒影（人物肩头剪影 + 手表圆环微光）
	var refl_a: float = 0.24 + 0.08 * sin(elapsed * 2.1)
	canvas.draw_circle(fwin.get_center() + Vector2(10.0, -4.0), 8.0, Color(0.84, 0.92, 0.98, refl_a))
	canvas.draw_rect(Rect2(fwin.get_center().x + 2.0, fwin.get_center().y + 5.0, 16.0, 20.0), Color(0.84, 0.92, 0.98, refl_a * 0.78))
	canvas.draw_circle(fwin.get_center() + Vector2(-14.0, 10.0), 6.5, Color(GOLD, 0.34))
	canvas.draw_rect(fwin, Color("#3a4852"), false, 2.2)
	canvas.draw_line(Vector2(fwin.get_center().x, fwin.position.y), Vector2(fwin.get_center().x, fwin.end.y), Color("#3a4852"), 1.6)

	# 2) 贴标机黄色卷标料盘 + 传送带移动的贴黄标签凤梨罐头
	var spool_c := Vector2(396.0, 214.0)
	canvas.draw_line(Vector2(388.0, 214.0), Vector2(368.0, 264.0), Color("#f2c641", 0.85), 2.2)
	canvas.draw_circle(spool_c, 12.0, Color("#f2c641"))
	canvas.draw_circle(spool_c, 5.0, Color("#343e44"))
	canvas.draw_circle(spool_c, 12.0, INK, false, 1.2)

	var scroll_off: float = fposmod(elapsed * 42.0, 44.0)
	for ci in 15:
		var cx: float = 124.0 + float(ci) * 44.0 + scroll_off
		if cx > 784.0:
			continue
		var labeled: bool = (cx >= 358.0)
		_draw_labeled_pineapple_can(canvas, Vector2(cx, 292.0), 22.0, 26.0, labeled, false, false)

	if not obs_line:
		var lp: float = 0.22 + 0.12 * sin(elapsed * 3.4)
		canvas.draw_rect(Rect2(430.0, 286.0, 140.0, 42.0), Color(GOLD, lp), false, 1.6)

	# 3) 退货区木托盘与成堆瘪角过期凤梨罐头箱 (686..878, 356..464)
	var pallet := Rect2(686.0, 440.0, 192.0, 14.0)
	canvas.draw_rect(pallet, Color("#5c442e"))
	canvas.draw_rect(pallet, INK, false, 1.2)
	var ret_crate := Rect2(692.0, 392.0, 56.0, 48.0)
	canvas.draw_rect(ret_crate, Color("#8c704b"))
	canvas.draw_rect(ret_crate, INK, false, 1.2)
	if font != null:
		canvas.draw_string(font, ret_crate.position + Vector2(8.0, 28.0), "退货区", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#332216"))
	for hi in 6:
		var hx: float = 696.0 + float(hi % 3) * 16.0
		var hy: float = 374.0 - float(floori(float(hi) / 3.0)) * 16.0
		var h_tilt: float = -0.22 + float(hi % 4) * 0.14
		canvas.draw_set_transform(Vector2(hx + 9.0, hy + 10.0), h_tilt, Vector2.ONE)
		_draw_labeled_pineapple_can(canvas, Vector2(-9.0, -10.0), 18.0, 20.0, true, true, true)
		canvas.draw_set_transform(Vector2.ZERO)
	# 散落在退货区地面的瘪罐头
	for sp_x: float in PackedFloat32Array([704.0, 728.0, 858.0]):
		canvas.draw_set_transform(Vector2(sp_x, 450.0), 0.35 if sp_x < 800.0 else -0.45, Vector2.ONE)
		_draw_labeled_pineapple_can(canvas, Vector2(-8.0, -9.0), 16.0, 18.0, true, true, true)
		canvas.draw_set_transform(Vector2.ZERO)

	if bool(state.get("show_window_overlay", false)):
		draw_cannery_window_reflection_overlay(canvas, font, elapsed, 0.85)

	_place_pill(canvas, font, placed, 960.0, Vector2(500.0, 366.0), "贴黄标签流水线（已察看）" if obs_line else "贴黄标签流水线", PAPER if obs_line else GOLD, 10)
	_place_pill(canvas, font, placed, 960.0, Vector2(780.0, 474.0), "退货区过期凤梨罐头（已察看）" if obs_pineapple else "退货区过期凤梨罐头", Color("#e8c374"), 10)


static func draw_cannery_window_reflection_overlay(canvas: CanvasItem, font: Font, elapsed: float, alpha: float = 1.0) -> void:
	## E02 尾声玻璃窗反光叠影：车间日光灯下的玻璃映射着兜里走慢的旧手表与自己的脸。
	var a: float = clampf(alpha, 0.0, 1.0)
	if a <= 0.01:
		return
	var pane := Rect2(54.0, 62.0, 852.0, 424.0)
	canvas.draw_rect(pane, Color(0.10, 0.16, 0.21, 0.34 * a))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(110.0, 62.0), Vector2(310.0, 62.0), Vector2(180.0, 486.0), Vector2(54.0, 486.0),
	]), Color(0.76, 0.90, 0.98, 0.09 * a))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(620.0, 62.0), Vector2(740.0, 62.0), Vector2(600.0, 486.0), Vector2(510.0, 486.0),
	]), Color(0.76, 0.90, 0.98, 0.07 * a))
	# 玻璃映出的手腕慢表光晕
	var wc := Vector2(480.0, 232.0)
	canvas.draw_circle(wc, 44.0, Color(GOLD, 0.14 * a))
	canvas.draw_circle(wc, 30.0, Color(0.88, 0.94, 0.98, 0.26 * a), false, 2.0)
	var sec_a: float = float(int(elapsed * 0.85) % 60) * TAU / 60.0 - PI * 0.5
	canvas.draw_line(wc, wc + Vector2.from_angle(sec_a) * 22.0, Color(GOLD, 0.72 * a), 1.8, true)
	canvas.draw_rect(pane, Color(0.56, 0.72, 0.80, 0.45 * a), false, 2.0)
	if font != null:
		canvas.draw_string(font, Vector2(480.0 - 96.0, 298.0), "明天，又有新罐头了。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(PAPER, 0.76 * a))


# ==============================================================================
# 老周白昼秋千梦境专属叙事画中画特写卡（右上角 330x154）
# ==============================================================================
static func draw_zhou_dream_pip(
	canvas: CanvasItem,
	font: Font,
	mode: String,
	open_t: float,
	elapsed: float
) -> void:
	if mode.is_empty() or open_t <= 0.01:
		return
	var caption: String = ""
	var accent: Color = GOLD
	match mode:
		"screw_wobble":
			caption = "秋千铁链 · 晃动的锈松螺丝"
			accent = Color("#e39b56")
		"red_shoes_basin":
			caption = "白搪瓷盆 · 默不作声擦净红鞋"
			accent = Color("#d96b5b")
		_:
			return

	var open_norm: float = clampf(open_t, 0.0, 1.0)
	var k: float = UiChrome.ease_out_cubic(open_norm)
	var alpha: float = clampf(0.25 + 0.75 * k, 0.0, 1.0)
	var inner: Rect2 = UiChrome.draw_pip_frame(
		canvas,
		font,
		Rect2(582.0, 60.0, 330.0, 154.0),
		caption,
		accent,
		open_norm,
		elapsed
	)
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var iw: float = inner.size.x
	var ih: float = inner.size.y

	if mode == "screw_wobble":
		# 刺眼午后阳光白金底色与斜光柱
		canvas.draw_rect(inner, Color(0.23, 0.26, 0.32, alpha))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 30.0, y0), Vector2(x0 + 130.0, y0),
			Vector2(x0 + 90.0, y0 + ih), Vector2(x0 - 10.0, y0 + ih),
		]), Color(1.0, 0.98, 0.88, 0.42 * alpha))
		# 蓝色锈漆秋千横梁
		canvas.draw_rect(Rect2(x0 + 18.0, y0 + 28.0, iw - 36.0, 22.0), Color("#4f7491", alpha))
		canvas.draw_rect(Rect2(x0 + 18.0, y0 + 28.0, iw - 36.0, 22.0), Color(INK, 0.72 * alpha), false, 1.4)
		# 悬垂旧铁链节
		var chain_x: float = x0 + iw * 0.5
		var sway: float = sin(elapsed * 8.5) * 4.5
		for ci in 3:
			var cy: float = y0 + 62.0 + float(ci) * 19.0
			canvas.draw_arc(Vector2(chain_x + sway * (float(ci + 1) * 0.35), cy), 7.0, 0.0, TAU, 16, Color("#5c4435", alpha), 2.8)
		# 明显松动晃动的锈色螺丝与震动提示弧
		var wob: float = sin(elapsed * 22.0) * 3.0
		var bolt_c := Vector2(chain_x + wob, y0 + 39.0)
		canvas.draw_circle(bolt_c, 13.0, Color("#8a4b2c", alpha))
		canvas.draw_circle(bolt_c, 13.0, Color(INK, alpha), false, 1.5)
		var slot_ang: float = 0.25 + sin(elapsed * 18.0) * 0.26
		var sd := Vector2.from_angle(slot_ang) * 8.5
		canvas.draw_line(bolt_c - sd, bolt_c + sd, Color("#2a170e", alpha), 2.8)
		var pulse: float = 0.55 + 0.45 * sin(elapsed * 9.0)
		canvas.draw_arc(bolt_c, 19.0, -0.7, 0.7, 10, Color("#c74636", pulse * alpha), 1.8)
		canvas.draw_arc(bolt_c, 19.0, PI - 0.7, PI + 0.7, 10, Color("#c74636", pulse * alpha), 1.8)
	elif mode == "red_shoes_basin":
		# 柔暖灰木地面与漂浮微尘
		canvas.draw_rect(inner, Color("#2c251e", alpha))
		canvas.draw_rect(Rect2(x0, y0 + ih * 0.55, iw, ih * 0.45), Color("#3b3127", alpha))
		# 经典白搪瓷水盆（蓝边与荡漾水纹）
		var bc := Vector2(x0 + 106.0, y0 + 68.0)
		canvas.draw_set_transform(bc, 0.0, Vector2(1.0, 0.58))
		canvas.draw_circle(Vector2.ZERO, 60.0, Color("#ebe4d5", alpha))
		canvas.draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 36, Color("#3a6285", alpha), 3.6)
		canvas.draw_circle(Vector2.ZERO, 52.0, Color("#7fa2b3", 0.72 * alpha))
		var rip: float = fposmod(elapsed * 0.65, 1.0)
		canvas.draw_arc(Vector2.ZERO, 14.0 + rip * 32.0, 0.0, TAU, 24, Color(1.0, 0.98, 0.92, (1.0 - rip) * 0.45 * alpha), 1.4)
		canvas.draw_set_transform(Vector2.ZERO)
		# 右侧被细心擦净的一双小红鞋 + 半松白色蝴蝶结
		var shoe_x: float = x0 + 224.0
		var shoe_y: float = y0 + 74.0
		for si in 2:
			var sx: float = shoe_x + float(si) * 32.0 - 16.0
			var sy: float = shoe_y + float(si) * 6.0
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(sx - 18.0, sy + 6.0),
				Vector2(sx + 18.0, sy + 6.0),
				Vector2(sx + 21.0, sy - 4.0),
				Vector2(sx + 6.0, sy - 10.0),
				Vector2(sx - 15.0, sy - 7.0),
			]), Color("#c63e34", alpha))
			canvas.draw_line(Vector2(sx - 18.0, sy + 7.0), Vector2(sx + 20.0, sy + 7.0), Color("#ece4d4", alpha), 2.5)
			# 半松蝴蝶结
			canvas.draw_arc(Vector2(sx + 2.0, sy - 9.0), 4.5, 0.0, TAU, 10, Color("#f5eee0", alpha), 1.4)
			canvas.draw_line(Vector2(sx + 5.0, sy - 7.0), Vector2(sx + 13.0, sy + 2.0), Color("#f5eee0", alpha), 1.4)
		# 轻轻擦拭的湿毛巾微动作
		var wipe_x: float = shoe_x - 10.0 + sin(elapsed * 3.2) * 14.0
		canvas.draw_rect(Rect2(wipe_x - 14.0, y0 + 44.0, 28.0, 14.0), Color("#e8dec8", 0.90 * alpha))
		canvas.draw_rect(Rect2(wipe_x - 14.0, y0 + 44.0, 28.0, 14.0), Color("#7a6b58", 0.70 * alpha), false, 1.0)
		# 暖阳浮尘
		for di in 5:
			var dm: float = fposmod(elapsed * 0.25 + float(di) * 0.21, 1.0)
			canvas.draw_circle(Vector2(x0 + 36.0 + float(di) * 58.0, y0 + ih - dm * ih), 1.6, Color(GOLD, sin(dm * PI) * 0.55 * alpha))

