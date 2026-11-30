extends RefCounted

## 第一幕（A01 ~ A05）全程序化 2D 俯视角美术与中文标注渲染器（零外部 PNG）。
## 复用序章一致的暖纸墨色画风，并保证所有标签严格位于顶栏 (y=44) 之下、底栏 (y=540) 之上且零重叠。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act1Data = preload("res://act1/act1_data.gd")

const INK := ProceduralArt.INK
const PAPER := ProceduralArt.PAPER
const GOLD := ProceduralArt.GOLD
const GOLD_DIM := ProceduralArt.GOLD_DIM
const RED := ProceduralArt.RED
const GREEN := ProceduralArt.GREEN
const SKIN := ProceduralArt.SKIN
const COAT := ProceduralArt.COAT
const COAT_SHADE := ProceduralArt.COAT_SHADE
const HAIR := ProceduralArt.HAIR
const SCARF := ProceduralArt.SCARF


static func label_pill(canvas: CanvasItem, font: Font, center: Vector2, text: String, color := PAPER, px := 11) -> void:
	ProceduralArt.label_pill(canvas, font, center, text, color, px)


static func _draw_folded_score(canvas: CanvasItem, center: Vector2, s: float = 1.0) -> void:
	var w: float = 16.0 * s
	var h: float = 12.0 * s
	var rect := Rect2(center.x - w * 0.5, center.y - h * 0.5, w, h)
	canvas.draw_rect(rect, Color("#f4ead6"))
	canvas.draw_rect(rect, INK, false, 1.1)
	canvas.draw_line(rect.position + Vector2(3.0 * s, 4.0 * s), rect.position + Vector2(w - 3.0 * s, 4.0 * s), Color(INK, 0.55), 1.0)
	canvas.draw_line(rect.position + Vector2(3.0 * s, 8.0 * s), rect.position + Vector2(w - 4.0 * s, 8.0 * s), Color(INK, 0.55), 1.0)


static func _draw_envelope(canvas: CanvasItem, center: Vector2, s: float = 1.0) -> void:
	var w: float = 16.0 * s
	var h: float = 11.0 * s
	var r := Rect2(center.x - w * 0.5, center.y - h * 0.5, w, h)
	canvas.draw_rect(r, Color("#f2e1bc"))
	canvas.draw_rect(r, Color("#8f6c43"), false, 1.2)
	canvas.draw_polyline(PackedVector2Array([
		r.position,
		Vector2(center.x, center.y + 1.5 * s),
		Vector2(r.position.x + w, r.position.y),
	]), Color("#8f6c43"), 1.1, true)
	canvas.draw_circle(Vector2(center.x, center.y + 1.5 * s), 1.6 * s, RED)


static func _draw_grocery_bag(canvas: CanvasItem, top_handle: Vector2, s: float = 1.0) -> void:
	# 提手与鲜绿蔬菜塑料袋
	canvas.draw_arc(top_handle + Vector2(0.0, 2.0 * s), 4.5 * s, PI, TAU, 10, Color("#4b8058"), 1.6 * s, true)
	var bag_poly := PackedVector2Array([
		top_handle + Vector2(-8.0 * s, 4.0 * s),
		top_handle + Vector2(8.0 * s, 4.0 * s),
		top_handle + Vector2(10.5 * s, 23.0 * s),
		top_handle + Vector2(-10.5 * s, 23.0 * s),
	])
	canvas.draw_colored_polygon(bag_poly, Color("#4d8a5b"))
	canvas.draw_polyline(bag_poly, INK, 1.2, true)
	# 袋口露出的青菜叶与葱段
	canvas.draw_circle(top_handle + Vector2(-3.0 * s, 3.0 * s), 4.2 * s, Color("#6cb562"))
	canvas.draw_circle(top_handle + Vector2(3.5 * s, 2.5 * s), 3.8 * s, Color("#83cc70"))
	canvas.draw_line(top_handle + Vector2(1.0 * s, 4.0 * s), top_handle + Vector2(5.0 * s, -4.0 * s), Color("#9be07e"), 2.0 * s, true)
	canvas.draw_line(top_handle + Vector2(-4.0 * s, 8.0 * s), top_handle + Vector2(-5.5 * s, 19.0 * s), Color(PAPER, 0.28), 1.1)


static func draw_npc(canvas: CanvasItem, font: Font, pos: Vector2, tag: String, coat: Color, hair: Color, opts := {}) -> void:
	var h: float = float(opts.get("height", 92.0))
	var s: float = h / 100.0
	var bob: float = float(opts.get("bob", 0.0))
	var squat: float = clampf(float(opts.get("squat", 0.0)), 0.0, 1.0)
	var bend: float = clampf(float(opts.get("bend", 0.0)), 0.0, 1.0)
	var bend_dir: float = float(opts.get("bend_dir", 1.0))
	var lean_x: float = float(opts.get("lean_x", 0.0))

	var t_ms: float = float(Time.get_ticks_msec())
	var breath_wave: float = sin(t_ms * 0.0022 + pos.x * 0.03)
	var breath_y: float = -breath_wave * 0.85 * s
	var sh_swell: float = breath_wave * 0.38 * s
	var blinking: bool = fmod(t_ms * 0.001 + absf(pos.x) * 0.017, 4.1) < 0.11

	# 双层柔和落地软影
	var shadow_anchor: Vector2 = pos + Vector2(bend * bend_dir * 4.0 * s, 2.0)
	ProceduralArt.draw_ground_shadow(canvas, shadow_anchor + Vector2(-2.5 * s, 0.8), (21.5 + squat * 3.5) * s, 0.13)
	ProceduralArt.draw_ground_shadow(canvas, shadow_anchor, (16.8 + squat * 3.0 + breath_wave * 0.3) * s, 0.28)

	var squat_drop: float = squat * 26.0 * s
	var torso_drop: float = bend * 22.0 * s + squat_drop
	var head_drop: float = bend * 36.0 * s + squat_drop
	var head_shift_x: float = bend * bend_dir * 13.0 * s + lean_x * 6.0 * s
	var torso_shift_x: float = bend * bend_dir * 6.0 * s + lean_x * 3.0 * s

	var head_c: Vector2 = pos + Vector2(head_shift_x, -76.0 * s + bob + breath_y * 0.85 + head_drop)
	var torso_top: float = pos.y - 58.0 * s + bob + breath_y + torso_drop
	var torso_bot: float = pos.y - (20.0 - squat * 10.0) * s + bob + bend * 4.0 * s

	# Legs & shoes
	var leg_h: float = (22.0 - squat * 10.0) * s
	var leg_y: float = pos.y - leg_h - 2.0 * s
	canvas.draw_rect(Rect2(pos.x - 9.0 * s, leg_y, 7.0 * s, leg_h), Color("#252d30"))
	canvas.draw_rect(Rect2(pos.x + 2.0 * s, leg_y, 7.0 * s, leg_h), Color("#252d30"))
	canvas.draw_rect(Rect2(pos.x - 9.8 * s, pos.y - 4.2 * s, 8.2 * s, 3.6 * s), Color("#1b2123"))
	canvas.draw_rect(Rect2(pos.x + 1.6 * s, pos.y - 4.2 * s, 8.2 * s, 3.6 * s), Color("#1b2123"))

	# Coat + hem & collar shading
	var top_y: float = torso_top + 6.0 * s
	var top_half_w: float = 16.0 * s + sh_swell
	var bot_half_w: float = 19.0 * s + sh_swell * 0.5
	var body := PackedVector2Array([
		Vector2(pos.x - top_half_w + torso_shift_x, top_y),
		Vector2(pos.x + top_half_w + torso_shift_x, top_y),
		Vector2(pos.x + bot_half_w + torso_shift_x * 0.35, torso_bot),
		Vector2(pos.x - bot_half_w + torso_shift_x * 0.35, torso_bot),
	])
	canvas.draw_colored_polygon(body, coat)
	var hem_h: float = minf(6.2 * s, maxf(2.0 * s, (torso_bot - top_y) * 0.22))
	var hem_y: float = torso_bot - hem_h
	var hem_poly := PackedVector2Array([
		Vector2(pos.x - (bot_half_w - 0.6 * s) + torso_shift_x * 0.42, hem_y),
		Vector2(pos.x + (bot_half_w - 0.6 * s) + torso_shift_x * 0.42, hem_y),
		Vector2(pos.x + bot_half_w + torso_shift_x * 0.35, torso_bot),
		Vector2(pos.x - bot_half_w + torso_shift_x * 0.35, torso_bot),
	])
	canvas.draw_colored_polygon(hem_poly, coat.darkened(0.18))
	var collar_poly := PackedVector2Array([
		Vector2(pos.x - 6.5 * s + torso_shift_x, top_y),
		Vector2(pos.x + 6.5 * s + torso_shift_x, top_y),
		Vector2(pos.x + torso_shift_x * 0.85, top_y + 7.5 * s),
	])
	canvas.draw_colored_polygon(collar_poly, coat.darkened(0.24))
	canvas.draw_line(Vector2(pos.x - 7.5 * s + torso_shift_x, top_y + 0.8 * s), Vector2(pos.x + torso_shift_x * 0.85, top_y + 8.2 * s), coat.lightened(0.14), 1.3 * s, true)
	canvas.draw_line(Vector2(pos.x + 7.5 * s + torso_shift_x, top_y + 0.8 * s), Vector2(pos.x + torso_shift_x * 0.85, top_y + 8.2 * s), coat.lightened(0.14), 1.3 * s, true)
	canvas.draw_line(Vector2(pos.x + torso_shift_x * 0.8, top_y + 8.2 * s), Vector2(pos.x + torso_shift_x * 0.38, torso_bot - 1.0 * s), Color(INK, 0.28), 1.1)
	canvas.draw_polyline(body, INK, 1.5, true)
	canvas.draw_line(body[3], body[0], INK, 1.5, true)

	# Optional apron (妈妈)
	if bool(opts.get("apron", false)):
		var ap_h: float = maxf(14.0 * s, torso_bot - (torso_top + 14.0 * s))
		canvas.draw_rect(Rect2(pos.x - 12.0 * s + torso_shift_x * 0.6, torso_top + 14.0 * s, 24.0 * s, ap_h), Color("#c2baab"))
		canvas.draw_rect(Rect2(pos.x - 12.0 * s + torso_shift_x * 0.6, torso_top + 14.0 * s, 24.0 * s, ap_h), INK, false, 1.1)

	# Optional guitar case / guitar held (陈小满)
	if bool(opts.get("guitar", false)):
		var g_off := Vector2(torso_shift_x * 0.5, torso_drop * 0.6 + breath_y * 0.5)
		canvas.draw_line(pos + Vector2(-12.0 * s, -42.0 * s) + g_off, pos + Vector2(18.0 * s, -68.0 * s) + g_off, Color("#633e26"), 4.2)
		canvas.draw_circle(pos + Vector2(-10.0 * s, -36.0 * s) + g_off, 13.0 * s, Color("#9c6338"))
		canvas.draw_circle(pos + Vector2(-10.0 * s, -36.0 * s) + g_off, 4.0 * s, Color("#241913"))

	# Optional grocery bag in left hand (A01 玄关拎菜)
	if bool(opts.get("grocery_bag", false)):
		var l_shoulder := Vector2(pos.x - 15.0 * s + torso_shift_x, torso_top + 11.0 * s)
		var l_hand := Vector2(pos.x - 24.0 * s + torso_shift_x * 0.4, pos.y - 28.0 * s + bend * 9.0 * s)
		canvas.draw_line(l_shoulder, l_hand, coat.darkened(0.14), 4.6 * s, true)
		canvas.draw_circle(l_hand, 2.7 * s, SKIN)
		_draw_grocery_bag(canvas, l_hand + Vector2(-1.0 * s, 2.0 * s), s)

	# Reaching arm when stooping or squatting
	if bend > 0.08:
		var r_shoulder := Vector2(pos.x + bend_dir * 13.0 * s + torso_shift_x, torso_top + 12.0 * s)
		var r_hand := Vector2(pos.x + bend_dir * (10.0 + bend * 10.0) * s, lerpf(pos.y - 26.0 * s, pos.y - 4.0 * s, bend))
		canvas.draw_line(r_shoulder, r_hand, coat.darkened(0.12), 4.6 * s, true)
		canvas.draw_circle(r_hand, 2.8 * s, SKIN)
	elif squat > 0.25:
		var reach_shoulder := Vector2(pos.x - 12.0 * s, torso_top + 12.0 * s)
		var reach_hand := Vector2(pos.x - 19.0 * s, pos.y - 4.0 * s)
		canvas.draw_line(reach_shoulder, reach_hand, coat.darkened(0.12), 4.4 * s, true)
		canvas.draw_circle(reach_hand, 2.6 * s, SKIN)

	# Optional clapping/reaching arm (A04 拍肩同学)
	if bool(opts.get("clap_arm", false)):
		var c_sh := Vector2(pos.x - 14.0 * s, torso_top + 10.0 * s)
		var c_hd := Vector2(pos.x - 30.0 * s, torso_top + 4.0 * s)
		canvas.draw_line(c_sh, c_hd, coat.lightened(0.08), 5.0 * s, true)
		canvas.draw_circle(c_hd, 3.0 * s, SKIN)

	# Optional folded 《出城记》 in hand (A03 客厅小满)
	if bool(opts.get("holding_score", false)):
		var score_pt := Vector2(pos.x + 12.0 * s, torso_top + 26.0 * s)
		_draw_folded_score(canvas, score_pt, s)
		canvas.draw_circle(score_pt + Vector2(-6.0 * s, 2.0 * s), 2.5 * s, SKIN)

	# Optional warm-paper envelope near hand / guitar bag (A05 清晨小满)
	if bool(opts.get("holding_envelope", false)):
		var env_pt := Vector2(pos.x - 18.0 * s, torso_top + 24.0 * s)
		canvas.draw_circle(env_pt, 12.0 * s, Color(GOLD, 0.22))
		_draw_envelope(canvas, env_pt, s * 1.1)
		canvas.draw_circle(env_pt + Vector2(6.0 * s, 3.0 * s), 2.5 * s, SKIN)

	# Head & hair
	canvas.draw_circle(head_c, 13.0 * s, SKIN)
	canvas.draw_arc(head_c, 13.0 * s, PI * 1.0, TAU, 16, hair, 6.2 * s, true)
	if bool(opts.get("gray_temples", false)):
		canvas.draw_arc(head_c, 12.5 * s, PI * 0.88, PI * 1.30, 10, Color("#d8dad4"), 3.2 * s, true)
		canvas.draw_arc(head_c, 12.5 * s, PI * 1.70, PI * 2.12, 10, Color("#d8dad4"), 3.2 * s, true)
	if bool(opts.get("ponytail", false)):
		canvas.draw_circle(head_c + Vector2(12.0 * s, 2.0 * s), 5.5 * s, hair)

	var eye_y: float = 1.0 + bend * 2.5 * s
	if blinking:
		var ew: float = maxf(1.0, 1.2 * s)
		canvas.draw_line(head_c + Vector2(-5.4 * s, eye_y), head_c + Vector2(-2.5 * s, eye_y), INK, ew, true)
		canvas.draw_line(head_c + Vector2(2.5 * s, eye_y), head_c + Vector2(5.4 * s, eye_y), INK, ew, true)
	else:
		canvas.draw_circle(head_c + Vector2(-4.0 * s, eye_y), 1.4, INK)
		canvas.draw_circle(head_c + Vector2(4.0 * s, eye_y), 1.4, INK)

	if not tag.is_empty():
		var tag_off_v: Variant = opts.get("tag_offset", Vector2.ZERO)
		var tag_off: Vector2 = tag_off_v if tag_off_v is Vector2 else Vector2.ZERO
		var tag_px: int = int(opts.get("tag_px", 11))
		var tag_color: Color = GOLD if bool(opts.get("highlight", false)) else PAPER
		label_pill(canvas, font, pos + Vector2(0.0, -h - 14.0) + tag_off, tag, tag_color, tag_px)


# ------------------------------------------------------------------ 主角蹲身查看辅助 (A01 弯腰拾谱/扶瓶)
static func draw_crouching_player(canvas: CanvasItem, font: Font, pos: Vector2, direction: int = 1, state: Dictionary = {}) -> void:
	var h: float = float(state.get("height", 98.0))
	var s: float = h / 104.0
	var crouch: float = clampf(float(state.get("crouch_t", 1.0)), 0.0, 1.0)
	var h_face: int = 0
	if direction in [2, 4, 6]:
		h_face = 1
	elif direction in [3, 5, 7]:
		h_face = -1
	var facing_back: bool = direction in [0, 4, 5]
	var lean_dir: float = float(h_face) if h_face != 0 else 1.0

	ProceduralArt.draw_ground_shadow(canvas, pos + Vector2(lean_dir * 3.0 * s, 1.5), (15.5 + crouch * 2.5) * s, 0.34)

	var drop: float = crouch * 24.0 * s
	var fwd: float = lean_dir * crouch * 5.0 * s

	# 屈膝双腿与鞋
	var knee_y: float = pos.y - (18.0 - crouch * 6.0) * s
	canvas.draw_line(Vector2(pos.x - 5.5 * s, knee_y), Vector2(pos.x - 6.5 * s, pos.y - 2.0 * s), Color("#263033"), 5.4 * s, true)
	canvas.draw_line(Vector2(pos.x + 5.5 * s, knee_y), Vector2(pos.x + 6.5 * s, pos.y - 2.0 * s), Color("#263033"), 5.4 * s, true)
	canvas.draw_rect(Rect2(pos.x - 9.8 * s, pos.y - 4.5 * s, 7.2 * s, 4.5 * s), Color("#1d2324"))
	canvas.draw_rect(Rect2(pos.x + 2.6 * s, pos.y - 4.5 * s, 7.2 * s, 4.5 * s), Color("#1d2324"))

	# 前倾外套躯干
	var coat_w: float = (23.0 if h_face == 0 else 20.0) * s
	var torso_top: float = pos.y - 55.0 * s + drop
	var torso_bot: float = pos.y - 16.0 * s + crouch * 4.0 * s
	var coat_poly := PackedVector2Array([
		Vector2(pos.x - coat_w * 0.5 + fwd, torso_top),
		Vector2(pos.x + coat_w * 0.5 + fwd, torso_top),
		Vector2(pos.x + coat_w * 0.54, torso_bot),
		Vector2(pos.x - coat_w * 0.54, torso_bot),
	])
	canvas.draw_colored_polygon(coat_poly, COAT)
	canvas.draw_polyline(coat_poly, INK, 1.5, true)

	# 围巾领口
	canvas.draw_rect(Rect2(pos.x - coat_w * 0.42 + fwd, torso_top - 4.5 * s, coat_w * 0.84, 5.5 * s), SCARF)
	canvas.draw_rect(Rect2(pos.x - coat_w * 0.42 + fwd, torso_top - 4.5 * s, coat_w * 0.84, 5.5 * s), INK, false, 1.1)

	# 低头查看的头部
	var head_c := Vector2(pos.x + fwd * 1.45, pos.y - 68.0 * s + drop * 1.12)
	canvas.draw_circle(head_c, 10.8 * s, INK)
	if facing_back:
		canvas.draw_circle(head_c, 9.4 * s, HAIR)
	else:
		canvas.draw_circle(head_c + Vector2(0.0, 1.4 * s), 8.9 * s, SKIN)
		canvas.draw_arc(head_c + Vector2(0.0, -1.6 * s), 9.4 * s, PI * 0.96, PI * 2.04, 12, HAIR, 5.2 * s, true)
		if h_face == 0:
			canvas.draw_circle(head_c + Vector2(-3.0 * s, 2.8 * s), 1.1 * s, INK)
			canvas.draw_circle(head_c + Vector2(3.0 * s, 2.8 * s), 1.1 * s, INK)
		else:
			canvas.draw_circle(head_c + Vector2(float(h_face) * 4.2 * s, 2.4 * s), 1.2 * s, INK)

	# 向下伸向地面琴谱/汽水瓶的手臂
	var arm_sh := Vector2(pos.x + lean_dir * 8.0 * s + fwd * 0.6, torso_top + 7.0 * s)
	var arm_hd := Vector2(pos.x + lean_dir * (11.0 + crouch * 6.0) * s, pos.y - (18.0 - crouch * 11.0) * s)
	canvas.draw_line(arm_sh, arm_hd, COAT_SHADE, 4.8 * s, true)
	canvas.draw_circle(arm_hd, 2.7 * s, SKIN)

	if bool(state.get("holding_page", false)):
		_draw_folded_score(canvas, arm_hd + Vector2(lean_dir * 5.0 * s, 2.0 * s), s * 0.95)

	if bool(state.get("show_tag", false)):
		var tag_txt: String = str(state.get("tag", "旅人（蹲身查看）"))
		label_pill(canvas, font, pos + Vector2(0.0, -h * 0.72 - 14.0), tag_txt, Color(PAPER, 0.90), 10)


# ------------------------------------------------------------------ Area 0: 老宅 · 傍晚玄关与厨房 (A01)
static func draw_area_0_home(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var beat: int = int(state.get("kitchen_beat", 1))
	var has_bend_key: bool = state.has("bend_t")
	var raw_bend_t: float = float(state.get("bend_t", 0.0))
	var hair_focus: bool = bool(state.get("hair_focus", false))

	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#231e1c"))
	# 墙面与木地板（傍晚暖纸调）
	canvas.draw_rect(Rect2(88, 56, 784, 198), Color("#807160"))
	canvas.draw_rect(Rect2(88, 244, 784, 10), Color("#594637")) # 踢脚线
	canvas.draw_rect(Rect2(88, 254, 784, 240), Color("#6d5543"))
	for py in range(282, 492, 34):
		canvas.draw_line(Vector2(88, py), Vector2(872, py), Color(0.20, 0.15, 0.12, 0.36), 1.4)
	for px_s in [196.0, 326.0, 488.0, 622.0, 748.0]:
		var seg_y: float = 282.0 + float(int(px_s) % 3) * 34.0
		canvas.draw_line(Vector2(px_s, seg_y), Vector2(px_s, seg_y + 34.0), Color(0.18, 0.14, 0.11, 0.28), 1.2)
	canvas.draw_rect(Rect2(88, 56, 784, 438), INK, false, 2.0)

	# 中央晚霞木窗（衔接序章傍晚余晖：靛蓝→琥珀暮色）
	var win := Rect2(338, 82, 152, 86)
	canvas.draw_rect(Rect2(win.position - Vector2(5, 5), win.size + Vector2(10, 10)), Color("#4d3a2c"))
	canvas.draw_rect(win, Color("#333f5e"))
	canvas.draw_rect(Rect2(win.position.x, win.position.y + 24.0, win.size.x, 30.0), Color("#7d5852"))
	canvas.draw_rect(Rect2(win.position.x, win.position.y + 50.0, win.size.x, 36.0), Color("#cf8a4e"))
	canvas.draw_circle(Vector2(win.position.x + 114.0, win.position.y + 72.0), 22.0, Color("#f7cc86", 0.52))
	# 远处老镇屋脊剪影
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(338, 168), Vector2(362, 146), Vector2(396, 152), Vector2(432, 142), Vector2(468, 150), Vector2(490, 168),
	]), Color("#2b262a", 0.82))
	# 窗棂格
	canvas.draw_line(Vector2(414, 82), Vector2(414, 168), Color("#4d3a2c"), 3.0)
	canvas.draw_line(Vector2(338, 126), Vector2(490, 126), Color("#4d3a2c"), 2.6)
	canvas.draw_rect(win, INK, false, 1.5)
	# 窗外斜落进屋的傍晚暖余光
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(338, 168), Vector2(490, 168), Vector2(534, 290), Vector2(314, 290),
	]), Color(0.98, 0.72, 0.42, 0.08))

	# 顶部吊灯与暖灯晕（傍晚开灯）
	canvas.draw_line(Vector2(414, 56), Vector2(414, 72), Color("#3c332c"), 2.0)
	canvas.draw_circle(Vector2(480, 210), 178.0, Color(0.98, 0.80, 0.48, 0.14))
	canvas.draw_circle(Vector2(414, 356), 112.0, Color(0.98, 0.78, 0.46, 0.12))

	# 左侧玄关大门 + 门口地垫 + 双层鞋柜（下楼买盐）
	canvas.draw_rect(Rect2(138, 152, 62, 102), Color("#46382f"))
	canvas.draw_rect(Rect2(144, 158, 50, 94), Color("#2c383a"))
	canvas.draw_rect(Rect2(150, 166, 38, 36), Color("#374649"), false, 1.2)
	canvas.draw_circle(Vector2(186, 206), 2.8, GOLD_DIM)
	# 玄关编织地垫
	canvas.draw_rect(Rect2(136, 258, 66, 22), Color("#7a513b"))
	canvas.draw_rect(Rect2(141, 262, 56, 14), Color("#9c6f4e"), false, 1.2)
	canvas.draw_rect(Rect2(136, 258, 66, 22), INK, false, 1.1)
	# 玄关鞋柜（顶部钥匙盘 + 两格门板）
	canvas.draw_rect(Rect2(214, 214, 72, 42), Color("#664e3d"))
	canvas.draw_rect(Rect2(212, 210, 76, 6), Color("#7d604b"))
	canvas.draw_rect(Rect2(214, 214, 72, 42), INK, false, 1.3)
	canvas.draw_line(Vector2(250, 216), Vector2(250, 254), Color(INK, 0.55), 1.2)
	canvas.draw_circle(Vector2(244, 234), 1.8, GOLD_DIM)
	canvas.draw_circle(Vector2(256, 234), 1.8, GOLD_DIM)
	canvas.draw_circle(Vector2(232, 208), 5.5, Color("#d4c7b0")) # 钥匙小碟
	# 门口摆着两双鞋
	canvas.draw_rect(Rect2(224, 260, 14, 8), Color("#38332f"))
	canvas.draw_rect(Rect2(244, 260, 14, 8), Color("#38332f"))
	canvas.draw_rect(Rect2(264, 261, 13, 7), Color("#594238"))

	# 右侧厨房白瓷砖防油墙面 + 调料架与挂钩
	var tile_wall := Rect2(552, 98, 240, 108)
	canvas.draw_rect(tile_wall, Color("#c7bfb0"))
	for tx in range(572, 792, 20):
		canvas.draw_line(Vector2(float(tx), 98.0), Vector2(float(tx), 206.0), Color(0.55, 0.52, 0.46, 0.45), 1.0)
	for ty in range(118, 206, 18):
		canvas.draw_line(Vector2(552.0, float(ty)), Vector2(792.0, float(ty)), Color(0.55, 0.52, 0.46, 0.45), 1.0)
	canvas.draw_rect(tile_wall, Color("#6e6559"), false, 1.4)
	# 墙上调味架与挂着的汤勺/锅铲
	canvas.draw_rect(Rect2(572, 136, 114, 7), Color("#634935"))
	canvas.draw_rect(Rect2(582, 118, 10, 18), Color("#4a2d21")) # 酱油瓶
	canvas.draw_rect(Rect2(598, 121, 9, 15), Color("#8a5d2e")) # 醋瓶
	canvas.draw_rect(Rect2(614, 124, 11, 12), Color("#e6dcc8")) # 糖罐
	canvas.draw_line(Vector2(654, 143), Vector2(654, 166), Color("#6e7578"), 2.0)
	canvas.draw_circle(Vector2(654, 169), 4.2, Color("#6e7578"))
	canvas.draw_line(Vector2(672, 143), Vector2(672, 168), Color("#6e7578"), 2.0)
	canvas.draw_rect(Rect2(669, 166, 6, 7), Color("#6e7578"))

	# 右侧厨房灶台
	var stove := Rect2(560, 204, 224, 66)
	canvas.draw_rect(stove, Color("#5e5850"))
	canvas.draw_rect(Rect2(568, 210, 208, 48), Color("#857d72"))
	canvas.draw_rect(stove, INK, false, 1.5)

	# 右侧小汤锅（咕嘟冒热气）
	canvas.draw_circle(Vector2(688, 232), 14.5, Color("#7d4e38"))
	canvas.draw_circle(Vector2(688, 232), 10.5, Color("#b88e58"))
	canvas.draw_arc(Vector2(688, 232), 14.5, 0.0, TAU, 16, INK, 1.2, true)
	for bi in 3:
		var bt: float = fposmod(elapsed * 1.4 + float(bi) * 0.33, 1.0)
		var bx_b: float = 684.0 + float(bi) * 4.2
		var by_b: float = 232.0 + sin(elapsed * 4.0 + float(bi)) * 2.5
		canvas.draw_arc(Vector2(bx_b, by_b), 1.4 + bt * 2.4, 0.0, TAU, 8, Color(PAPER, (1.0 - bt) * 0.55), 1.0)
	for st_i in 3:
		var st_p: float = fposmod(elapsed * 0.56 + float(st_i) * 0.34, 1.0)
		var sx_p: float = 688.0 + sin(elapsed * 2.3 + float(st_i) * 2.0) * 5.0
		var sy_p: float = 220.0 - st_p * 36.0
		canvas.draw_circle(Vector2(sx_p, sy_p), 3.4 + st_p * 6.2, Color(0.95, 0.92, 0.86, (1.0 - st_p) * 0.24))

	if beat == 0:
		# Beat 0: 铁锅尚未开火，安静无烟
		canvas.draw_circle(Vector2(632, 232), 20.0, Color("#24282b"))
		canvas.draw_circle(Vector2(632, 232), 14.0, Color("#303538"))
		canvas.draw_arc(Vector2(632, 232), 15.5, PI * 0.15, PI * 0.72, 10, Color(PAPER, 0.16), 1.4, true)
	else:
		# Beat >= 1: 葱花下锅滋啦作响 + 青烟升腾
		canvas.draw_circle(Vector2(632, 232), 23.0, Color(0.96, 0.54, 0.22, 0.25 + 0.08 * sin(elapsed * 7.0)))
		canvas.draw_circle(Vector2(632, 232), 20.0, Color("#24282b"))
		canvas.draw_circle(Vector2(632, 232), 14.5, Color("#3a4d3a"))
		# 翠绿葱花碎在热油里轻跳
		var scallion_pts: Array[Vector2] = [
			Vector2(-6, -4), Vector2(5, -5), Vector2(-3, 4), Vector2(6, 3),
			Vector2(0, -1), Vector2(-8, 2), Vector2(2, 6), Vector2(8, -1),
		]
		for sc_i in scallion_pts.size():
			var base_off: Vector2 = scallion_pts[sc_i]
			var hop: float = sin(elapsed * 11.0 + float(sc_i) * 1.7) * 1.2
			var sc_pos := Vector2(632.0 + base_off.x, 232.0 + base_off.y + hop)
			canvas.draw_circle(sc_pos, 2.2, Color("#73c765") if sc_i % 2 == 0 else Color("#94de7c"))
		# 滋啦油烟气团
		for si in 4:
			var st: float = fposmod(elapsed * 0.78 + float(si) * 0.25, 1.0)
			var puff_x: float = 632.0 + sin(elapsed * 2.8 + float(si) * 1.4) * 7.0
			var puff_y: float = 216.0 - st * 46.0
			canvas.draw_circle(Vector2(puff_x, puff_y), 4.5 + st * 9.0, Color(0.93, 0.91, 0.85, (1.0 - st) * 0.28))

	# 空盐罐
	canvas.draw_rect(Rect2(726, 220, 18, 22), Color("#e8dfd0"))
	canvas.draw_rect(Rect2(726, 220, 18, 22), RED, false, 1.4)

	# 餐桌与温热碗筷
	canvas.draw_rect(Rect2(342, 326, 144, 72), Color("#634634"))
	canvas.draw_rect(Rect2(348, 330, 132, 60), Color("#7d5a42"))
	canvas.draw_rect(Rect2(342, 326, 144, 72), INK, false, 1.5)
	# 两副白瓷碗与竹筷
	canvas.draw_circle(Vector2(376, 358), 9.0, Color("#ebe3d3"))
	canvas.draw_circle(Vector2(376, 358), 6.2, Color("#d4c7b0"))
	canvas.draw_line(Vector2(389, 351), Vector2(396, 366), Color("#c29b67"), 1.4)
	canvas.draw_line(Vector2(392, 351), Vector2(399, 366), Color("#c29b67"), 1.4)
	canvas.draw_circle(Vector2(452, 358), 9.0, Color("#ebe3d3"))
	canvas.draw_circle(Vector2(452, 358), 6.2, Color("#d4c7b0"))
	canvas.draw_line(Vector2(436, 351), Vector2(441, 366), Color("#c29b67"), 1.4)
	canvas.draw_line(Vector2(439, 351), Vector2(444, 366), Color("#c29b67"), 1.4)
	# 餐桌中央一碟小菜
	canvas.draw_circle(Vector2(414, 358), 11.5, Color("#cfd9d2"))
	canvas.draw_circle(Vector2(414, 358), 7.5, Color("#56824d"))

	if beat == 0:
		# 玄关拎菜进门弯腰两次够鞋带
		var cycle_t: float = fposmod(raw_bend_t, 1.0001) if has_bend_key else fposmod(elapsed * 0.34, 1.0)
		var env_s: float = sin(clampf(cycle_t, 0.0, 1.0) * PI)
		var twin_wave: float = 0.5 - 0.5 * cos(clampf(cycle_t, 0.0, 1.0) * TAU * 2.0)
		var dip: float = clampf(env_s * 0.32 + twin_wave * (0.68 + 0.14 * clampf(cycle_t, 0.0, 1.0)), 0.0, 1.0)

		# 脚边松开的鞋带与微暖高亮圈
		var lace_pos := Vector2(246.0, 302.0)
		canvas.draw_circle(lace_pos, 15.0 + dip * 4.0, Color(GOLD, 0.12 + dip * 0.14))
		canvas.draw_rect(Rect2(226, 296, 12, 6), Color("#36312d"))
		canvas.draw_rect(Rect2(242, 296, 13, 6), Color("#36312d"))
		canvas.draw_arc(Vector2(248, 297), 4.5, PI * 0.1, PI * 1.15, 8, PAPER, 1.3, true)
		canvas.draw_arc(Vector2(252, 298), 4.0, PI * 0.85, PI * 1.9, 8, PAPER, 1.3, true)

		# 拎菜袋微光标注
		canvas.draw_circle(Vector2(214.0, 290.0 + dip * 8.0), 16.0, Color("#73c765", 0.14))

		draw_npc(canvas, font, Vector2(236.0, 304.0), "妈妈（拎菜弯腰系鞋带）", Color("#7f584d"), Color("#362f2c"), {
			"apron": false,
			"gray_temples": true,
			"height": 90.0,
			"bend": dip,
			"bend_dir": 1.0,
			"grocery_bag": true,
			"highlight": true,
		})
		label_pill(canvas, font, Vector2(236, 326), "拎菜袋 · 鞋带", GOLD, 10)
	else:
		# 厨房灶台炒菜（带锅铲翻炒）
		var stir_x: float = sin(elapsed * 5.2) * 4.0
		canvas.draw_line(Vector2(650.0, 272.0), Vector2(634.0 + stir_x, 236.0), Color("#8c6540"), 3.0, true)
		draw_npc(canvas, font, Vector2(636.0, 304.0), "妈妈（灶台炒菜）", Color("#7f584d"), Color("#362f2c"), {
			"apron": true,
			"gray_temples": true,
			"height": 90.0,
			"highlight": hair_focus,
		})

		if hair_focus:
			# 灯光底下花白鬓角的柔和金色聚焦光晕与指示环
			var temple_pt := Vector2(624.0, 235.0)
			var pulse_r: float = 16.0 + sin(elapsed * 3.8) * 2.0
			canvas.draw_circle(Vector2(636.0, 236.0), 42.0, Color(0.98, 0.84, 0.52, 0.14))
			canvas.draw_circle(temple_pt, 22.0, Color(0.98, 0.86, 0.58, 0.18))
			canvas.draw_arc(temple_pt, pulse_r, 0.0, TAU, 24, Color(GOLD, 0.88), 1.8, true)
			canvas.draw_arc(temple_pt, pulse_r + 5.0, 0.0, TAU, 24, Color(GOLD, 0.35), 1.1, true)
			# 引线指向安全位置标签（零重叠）
			canvas.draw_line(Vector2(578.0, 156.0), temple_pt + Vector2(-11.0, -11.0), Color(GOLD, 0.78), 1.4, true)
			canvas.draw_circle(Vector2(578.0, 156.0), 2.5, GOLD)
			label_pill(canvas, font, Vector2(534, 148), "鬓角花白的头发", GOLD, 11)

	label_pill(canvas, font, Vector2(169, 120), "下楼买盐（出门）", GOLD, 12)
	label_pill(canvas, font, Vector2(758, 174), "厨房灶台 · 缺盐", PAPER, 11)
	label_pill(canvas, font, Vector2(414, 312), "老宅餐桌", PAPER, 11)


# ------------------------------------------------------------------ Area 1: 夜色老街 (1680x560) — A01 & A02
static func draw_area_1_night_street(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	# 层次夜空 + 远山微光
	canvas.draw_rect(Rect2(0, 0, 1680, 118), Color("#0d1522"))
	canvas.draw_rect(Rect2(0, 118, 1680, 62), Color("#162130"))
	canvas.draw_rect(Rect2(0, 180, 1680, 90), Color("#242c34"))
	# 夜空星点与高悬弯月
	for st_i in 18:
		var sx: float = fposmod(float(st_i) * 97.3 + 42.0, 1640.0)
		var sy: float = 52.0 + fposmod(float(st_i) * 31.7, 56.0)
		var sa: float = 0.25 + 0.22 * sin(elapsed * 1.6 + float(st_i) * 1.9)
		canvas.draw_circle(Vector2(sx, sy), 1.3, Color(0.86, 0.91, 0.98, sa))
	canvas.draw_circle(Vector2(1432, 74), 13.0, Color("#efe2bd", 0.85))
	canvas.draw_circle(Vector2(1438, 70), 11.5, Color("#0d1522"))

	# 石板主街 (y=268..504)
	canvas.draw_rect(Rect2(0, 268, 1680, 236), Color("#444950"))
	canvas.draw_rect(Rect2(0, 504, 1680, 56), Color("#1e2722"))
	canvas.draw_line(Vector2(0, 268), Vector2(1680, 268), Color("#282e34"), 3.0)
	for row in range(286, 500, 34):
		canvas.draw_line(Vector2(20, row), Vector2(1660, row), Color(0.12, 0.14, 0.18, 0.35), 1.3)

	# 沿街老式砖木商铺外立面与暖光窗格（裁缝铺 / 面馆 / 杂货摊）
	var side_buildings: Array[Array] = [
		[Rect2(224, 134, 224, 134), Color("#363b40"), [Rect2(256, 174, 54, 42), Rect2(344, 174, 62, 42)]],
		[Rect2(728, 132, 198, 136), Color("#393c3d"), [Rect2(760, 176, 52, 40), Rect2(842, 176, 54, 40)]],
		[Rect2(1276, 140, 212, 128), Color("#333a40"), [Rect2(1312, 180, 52, 38), Rect2(1396, 180, 54, 38)]],
	]
	for b_idx in side_buildings.size():
		var b_item: Array = side_buildings[b_idx]
		var brect: Rect2 = b_item[0] as Rect2
		var bcol: Color = b_item[1] as Color
		var wins: Array = b_item[2] as Array
		canvas.draw_rect(brect, bcol)
		canvas.draw_rect(Rect2(brect.position.x - 4.0, brect.position.y - 6.0, brect.size.x + 8.0, 9.0), Color("#252a2f"))
		canvas.draw_rect(brect, INK, false, 1.5)
		for w_var in wins:
			var wr: Rect2 = w_var as Rect2
			var glow_a: float = 0.68 + 0.06 * sin(elapsed * 2.1 + wr.position.x * 0.02)
			canvas.draw_rect(wr, Color(0.92, 0.72, 0.42, glow_a))
			canvas.draw_line(Vector2(wr.position.x + wr.size.x * 0.5, wr.position.y), Vector2(wr.position.x + wr.size.x * 0.5, wr.position.y + wr.size.y), Color("#4a3a2c"), 1.6)
			canvas.draw_line(Vector2(wr.position.x, wr.position.y + wr.size.y * 0.52), Vector2(wr.position.x + wr.size.x, wr.position.y + wr.size.y * 0.52), Color("#4a3a2c"), 1.4)
			canvas.draw_rect(wr, INK, false, 1.4)
			# 窗光温柔地斜洒到石板街面
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(wr.position.x, 268.0),
				Vector2(wr.position.x + wr.size.x, 268.0),
				Vector2(wr.position.x + wr.size.x + 16.0, 318.0),
				Vector2(wr.position.x - 16.0, 318.0),
			]), Color(0.95, 0.76, 0.44, 0.09))

	# 木质电线杆与微微垂落的架空电线
	var pole_xs: Array[float] = [232.0, 728.0, 1280.0, 1618.0]
	for pi in pole_xs.size():
		var px_p: float = pole_xs[pi]
		canvas.draw_rect(Rect2(px_p - 3.5, 74.0, 7.0, 196.0), Color("#3b332c"))
		canvas.draw_line(Vector2(px_p - 16.0, 88.0), Vector2(px_p + 16.0, 88.0), Color("#4d433a"), 2.8)
		canvas.draw_line(Vector2(px_p - 12.0, 102.0), Vector2(px_p + 12.0, 102.0), Color("#4d433a"), 2.2)
		if pi < pole_xs.size() - 1:
			var nx_p: float = pole_xs[pi + 1]
			for wire_row in 2:
				var wy_top: float = 88.0 + float(wire_row) * 14.0
				var sag: float = 22.0 + float(wire_row) * 5.0
				var pts := PackedVector2Array()
				for seg in 13:
					var u: float = float(seg) / 12.0
					var wx_c: float = lerpf(px_p, nx_p, u)
					var wy_c: float = wy_top + sin(u * PI) * sag
					pts.append(Vector2(wx_c, wy_c))
				canvas.draw_polyline(pts, Color(0.14, 0.17, 0.21, 0.78), 1.3, true)

	# 1) 左侧老宅楼道 + 声控灯 (x=60..210)
	canvas.draw_rect(Rect2(60, 126, 150, 144), Color("#383a3d"))
	canvas.draw_rect(Rect2(108, 182, 54, 86), Color("#20282c"))
	var voice_lit: bool = bool(state.get("voice_lamp_lit", false))
	var stomp_t: float = clampf(float(state.get("voice_lamp_stomp_t", 0.0)), 0.0, 1.0)
	canvas.draw_circle(Vector2(135, 164), 7.0, Color("#f7dd94") if voice_lit else Color("#4a4f52"))
	if voice_lit:
		canvas.draw_circle(Vector2(135, 224), 84.0, Color(0.98, 0.85, 0.50, 0.20))
		if stomp_t > 0.02:
			var r_stomp: float = lerpf(8.0, 34.0, 1.0 - stomp_t)
			canvas.draw_set_transform(Vector2(135.0, 268.0), 0.0, Vector2(1.0, 0.36))
			canvas.draw_arc(Vector2.ZERO, r_stomp, 0.0, TAU, 24, Color("#f5dc93", stomp_t * 0.72), 1.8)
			canvas.draw_set_transform(Vector2.ZERO)
		for mi in 3:
			var ma: float = elapsed * (2.6 + float(mi) * 0.7) + float(mi) * 2.1
			var mp := Vector2(135.0 + cos(ma) * (16.0 + float(mi) * 5.0), 166.0 + sin(ma * 1.4) * 9.0)
			canvas.draw_circle(mp, 1.5, Color("#f7e7bc", 0.75))
	label_pill(canvas, font, Vector2(135, 112), "老宅楼道" + ("（声控灯亮）" if voice_lit else ""), GOLD if voice_lit else PAPER, 11)

	# 2) 老陈小卖部外立面 (x=470..710)
	var shop := Rect2(470, 114, 240, 154)
	canvas.draw_rect(shop, Color("#4a4f4a"))
	canvas.draw_rect(shop, INK, false, 2.0)
	canvas.draw_rect(Rect2(506, 126, 168, 28), Color("#32574a"))
	canvas.draw_rect(Rect2(506, 126, 168, 28), GOLD_DIM, false, 1.4)
	canvas.draw_string(font, Vector2(534, 146), "老陈小卖部", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPER)
	# 暖光店门与左右橱窗
	canvas.draw_rect(Rect2(486, 182, 54, 52), Color("#a67d4a", 0.58))
	canvas.draw_rect(Rect2(486, 182, 54, 52), INK, false, 1.4)
	canvas.draw_rect(Rect2(636, 182, 58, 52), Color("#a67d4a", 0.58))
	canvas.draw_rect(Rect2(636, 182, 58, 52), INK, false, 1.4)
	canvas.draw_rect(Rect2(552, 174, 72, 92), Color("#b58952", 0.76))
	canvas.draw_rect(Rect2(552, 174, 72, 92), INK, false, 2.0)
	# 门前暖光晕与绕灯飞蛾
	canvas.draw_circle(Vector2(588, 224), 76.0, Color(0.96, 0.80, 0.48, 0.13))
	for sm_i in 3:
		var sma: float = elapsed * (2.4 + float(sm_i) * 0.6) + float(sm_i) * 2.3
		var smp := Vector2(588.0 + cos(sma) * (18.0 + float(sm_i) * 6.0), 170.0 + sin(sma * 1.5) * 8.0)
		canvas.draw_circle(smp, 1.4, Color("#f5e4b8", 0.68))

	# 门顶晃动的黄铜门铃 (588, 178)
	var bell_swing: float = float(state.get("bell_swing", 0.0))
	var bell_pivot := Vector2(588.0, 178.0)
	var bell_amp: float = clampf(absf(bell_swing), 0.0, 1.5)
	var bell_ang: float = sin(elapsed * 13.5) * bell_amp * 0.68
	var bell_bob: Vector2 = bell_pivot + Vector2(sin(bell_ang), cos(bell_ang)) * 12.0
	canvas.draw_rect(Rect2(583, 174, 10, 4), Color("#8c6d3e"))
	canvas.draw_line(bell_pivot, bell_bob, Color("#d4ad64"), 1.8, true)
	canvas.draw_circle(bell_bob, 4.8, Color("#e3bc6b"))
	canvas.draw_arc(bell_bob, 4.8, 0.0, TAU, 12, Color("#6e5128"), 1.2, true)
	canvas.draw_circle(bell_bob + Vector2(sin(bell_ang) * 3.5, 4.0), 1.7, Color("#a37c3b"))
	if bell_amp > 0.06:
		var ring_a: float = clampf(bell_amp * 0.72, 0.15, 0.78)
		canvas.draw_arc(bell_bob, 9.5, PI * 0.72, PI * 1.28, 10, Color(GOLD, ring_a), 1.4, true)
		canvas.draw_arc(bell_bob, 9.5, -PI * 0.28, PI * 0.28, 10, Color(GOLD, ring_a), 1.4, true)
		canvas.draw_arc(bell_bob, 14.0, PI * 0.80, PI * 1.20, 8, Color(GOLD, ring_a * 0.55), 1.1, true)
		canvas.draw_arc(bell_bob, 14.0, -PI * 0.20, PI * 0.20, 8, Color(GOLD, ring_a * 0.55), 1.1, true)

	# 散落的《出城记》、飘落门阶的枯叶与滚落的汽水瓶（A01 摔门后、进店收谱前）
	var slam_done: bool = bool(state.get("slam_triggered", false))
	var shop_done: bool = bool(state.get("shop_done", false))
	if slam_done and not shop_done:
		# 门阶旁被晚风吹过的一片落叶
		var leaf_c := Vector2(564.0 + sin(elapsed * 2.2) * 3.2, 275.0 + cos(elapsed * 1.9) * 1.3)
		var leaf_poly := PackedVector2Array([
			leaf_c + Vector2(-7.0, 1.0),
			leaf_c + Vector2(-1.0, -4.0),
			leaf_c + Vector2(7.0, -1.0),
			leaf_c + Vector2(1.0, 4.0),
		])
		canvas.draw_colored_polygon(leaf_poly, Color("#9c6b3b"))
		canvas.draw_line(leaf_c + Vector2(-5.5, 0.6), leaf_c + Vector2(5.5, -0.6), Color("#593a1f"), 1.0, true)

		# 散落的两张底层乐谱页
		var base_pages: Array[Vector2] = [Vector2(518.0, 290.0), Vector2(578.0, 298.0)]
		for bp_i in base_pages.size():
			var ppos: Vector2 = base_pages[bp_i]
			canvas.draw_rect(Rect2(ppos, Vector2(22, 16)), Color("#e8dcc2"))
			canvas.draw_rect(Rect2(ppos, Vector2(22, 16)), INK, false, 1.0)
			canvas.draw_line(ppos + Vector2(3, 5), ppos + Vector2(18, 5), Color(INK, 0.55), 1.1)
			canvas.draw_line(ppos + Vector2(3, 10), ppos + Vector2(16, 10), Color(INK, 0.55), 1.1)

		# 最上面一张在夜风中轻掀一角的《出城记》
		var top_p := Vector2(544.0, 286.0)
		var lift: float = maxf(0.0, sin(elapsed * 5.0)) * 4.5 + 1.5
		canvas.draw_rect(Rect2(top_p + Vector2(1.0, 2.0), Vector2(30, 20)), Color(0.06, 0.08, 0.10, 0.28))
		var flutter_poly := PackedVector2Array([
			top_p,
			top_p + Vector2(30.0, -lift),
			top_p + Vector2(30.0, 20.0 - lift * 0.35),
			top_p + Vector2(0.0, 20.0),
		])
		canvas.draw_colored_polygon(flutter_poly, Color("#f5ebd6"))
		canvas.draw_polyline(flutter_poly, INK, 1.1, true)
		canvas.draw_string(font, top_p + Vector2(2.0, 12.0 - lift * 0.2), "出城记", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
		canvas.draw_line(top_p + Vector2(3.0, 16.0), top_p + Vector2(25.0, 15.0 - lift * 0.25), Color(INK, 0.45), 1.0)

		# 滚落的玻璃汽水瓶（由 bottle_t 驱动从 x=586 滚到 x=654）
		var bottle_t: float = clampf(float(state.get("bottle_t", 1.0)), 0.0, 1.0)
		var roll_ease: float = 1.0 - pow(1.0 - bottle_t, 2.2)
		var settle_wobble: float = sin(elapsed * 2.0) * 0.8 if bottle_t >= 0.99 else 0.0
		var bx: float = lerpf(586.0, 654.0, roll_ease) + settle_wobble
		var by: float = 306.0 - (absf(sin(bottle_t * TAU * 3.0)) * 1.4 if bottle_t < 0.98 else 0.0)
		if bottle_t > 0.05 and bottle_t < 0.95:
			canvas.draw_line(Vector2(bx - 16.0, by + 5.0), Vector2(bx - 4.0, by + 5.0), Color(PAPER, 0.25), 1.2)
		canvas.draw_rect(Rect2(bx, by + 6.0, 24, 4), Color(0.06, 0.08, 0.10, 0.28))
		canvas.draw_rect(Rect2(bx, by, 20, 8), Color("#63a37e"))
		canvas.draw_rect(Rect2(bx, by, 20, 8), INK, false, 1.0)
		canvas.draw_rect(Rect2(bx + 20, by + 2, 6, 4), Color("#e8dfd0"))
		var glint_y: float = by + 2.0 + (fposmod(bottle_t * 6.0, 1.0) * 3.0 if bottle_t < 0.98 else 1.0)
		canvas.draw_line(Vector2(bx + 3.0, glint_y), Vector2(bx + 15.0, glint_y), Color(PAPER, 0.50), 1.1)

		label_pill(canvas, font, Vector2(478, 326), "散落的《出城记》", GOLD, 10)
		label_pill(canvas, font, Vector2(688, 338), "滚落的汽水瓶", PAPER, 10)

		var chen_picking: bool = bool(state.get("chen_picking", false))
		if chen_picking:
			draw_npc(canvas, font, Vector2(582.0, 286.0), "老陈（蹲地拾谱）", Color("#4c6463"), Color("#312c29"), {
				"height": 84.0,
				"squat": 0.92,
				"tag_offset": Vector2(96.0, -2.0),
			})
		else:
			draw_npc(canvas, font, Vector2(588.0, 272.0), "老陈（隔门）", Color("#4c6463"), Color("#312c29"), {
				"height": 84.0,
				"tag_offset": Vector2(90.0, 12.0),
			})

	# 小满背吉他匆忙掠过残影动画（黑背带一甩一甩往东跑去）
	var flee_t: float = float(state.get("flee_progress", 1.0))
	if slam_done and flee_t < 1.0:
		var fx: float = lerpf(590.0, 1280.0, flee_t)
		var whip: float = sin(elapsed * 16.0) * 5.0
		var strap_pts := PackedVector2Array([
			Vector2(fx - 4.0, 272.0),
			Vector2(fx - 17.0, 281.0 + whip * 0.4),
			Vector2(fx - 29.0, 290.0 + whip),
		])
		canvas.draw_polyline(strap_pts, Color("#181c21"), 2.4, true)
		draw_npc(canvas, font, Vector2(fx, 332.0), "背吉他的姑娘（掠过）", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "height": 88.0, "highlight": true,
		})

	# 3) 旧游乐园围栏与最后一盏路灯（A02 伏笔 x=950..1250）
	var shadow_glimpsed: bool = bool(state.get("shadow_glimpsed", false))
	var amusement_checked: bool = bool(state.get("amusement_checked", false))
	var fence := Rect2(950, 132, 300, 136)
	canvas.draw_rect(fence, Color("#151e25"))

	# 远景老旧摩天轮剪影（呼应第二幕旧游乐场）
	var wheel_c := Vector2(1148.0, 152.0)
	var wheel_r: float = 54.0
	canvas.draw_line(wheel_c, Vector2(1118.0, 246.0), Color("#25313a"), 3.2)
	canvas.draw_line(wheel_c, Vector2(1178.0, 246.0), Color("#25313a"), 3.2)
	canvas.draw_arc(wheel_c, wheel_r, 0.0, TAU, 28, Color("#2c3a44"), 2.4, true)
	canvas.draw_arc(wheel_c, wheel_r * 0.66, 0.0, TAU, 22, Color("#233038"), 1.3, true)
	for sp_i in 8:
		var sang: float = float(sp_i) * PI * 0.25 + sin(elapsed * 0.35) * 0.04
		var rim_pt: Vector2 = wheel_c + Vector2(cos(sang), sin(sang)) * wheel_r
		canvas.draw_line(wheel_c, rim_pt, Color("#24313a"), 1.3)
		canvas.draw_rect(Rect2(rim_pt.x - 4.0, rim_pt.y + 1.0, 8.0, 7.0), Color("#2e3c45"))

	# 远景旧游乐园拱门剪影
	canvas.draw_line(Vector2(972, 166), Vector2(972, 232), Color("#2d3942"), 3.2)
	canvas.draw_line(Vector2(1086, 166), Vector2(1086, 232), Color("#2d3942"), 3.2)
	canvas.draw_arc(Vector2(1029, 174), 58.0, PI * 1.06, PI * 1.94, 20, Color("#37454f"), 3.6, true)

	# 暗影中的秋千与支架轮廓
	canvas.draw_line(Vector2(1010, 168), Vector2(1062, 168), Color("#36424a"), 3.0)
	canvas.draw_line(Vector2(1022, 168), Vector2(1018, 224), Color("#36424a"), 2.0)
	canvas.draw_line(Vector2(1050, 168), Vector2(1046, 224), Color("#36424a"), 2.0)
	var swing_ang: float = sin(elapsed * 3.0) * 8.0 if amusement_checked else sin(elapsed * 2.4) * 5.0
	canvas.draw_line(Vector2(1036, 168), Vector2(1036.0 + swing_ang, 222.0), Color("#626e75"), 1.6)
	canvas.draw_rect(Rect2(1028.0 + swing_ang, 222.0, 16.0, 4.0), Color("#786552"))
	if amusement_checked:
		# 停看后暗处秋千轻响的细微声波弧
		var wave_t: float = fposmod(elapsed * 1.1, 1.0)
		var wave_a: float = (1.0 - wave_t) * 0.42
		var chain_pt := Vector2(1036.0 + swing_ang * 0.45, 194.0)
		canvas.draw_arc(chain_pt, 10.0 + wave_t * 14.0, -PI * 0.32, PI * 0.32, 10, Color("#a9c4cf", wave_a), 1.3, true)
		canvas.draw_arc(chain_pt, 10.0 + wave_t * 14.0, PI * 0.68, PI * 1.32, 10, Color("#a9c4cf", wave_a), 1.3, true)

	# 铁围栏栅格
	for fx_i in range(954, 1254, 16):
		canvas.draw_line(Vector2(float(fx_i), 198.0), Vector2(float(fx_i), 268.0), Color("#465359"), 2.0)
	canvas.draw_line(Vector2(950, 212), Vector2(1250, 212), Color("#59686e"), 2.2)

	# 最后一盏路灯 + 绕灯飞蛾
	canvas.draw_rect(Rect2(1204, 128, 8, 142), Color("#59646b"))
	canvas.draw_circle(Vector2(1208, 126), 11.0, Color("#f2d084"))
	canvas.draw_circle(Vector2(1208, 126), 28.0, Color(0.95, 0.80, 0.44, 0.16))
	canvas.draw_circle(Vector2(1208, 232), 76.0, Color(0.95, 0.80, 0.44, 0.16))
	for lm_i in 4:
		var lma: float = elapsed * (2.8 + float(lm_i) * 0.55) + float(lm_i) * 1.7
		var lmp := Vector2(1208.0 + cos(lma) * (16.0 + float(lm_i) * 4.5), 128.0 + sin(lma * 1.6) * 10.0)
		canvas.draw_circle(lmp, 1.5, Color("#f7e7ba", 0.78))

	if shop_done and not amusement_checked and not shadow_glimpsed:
		# 蹲着的黑影（观察前清晰可见）
		ProceduralArt.draw_ground_shadow(canvas, Vector2(1203.0, 268.0), 19.0, 0.45)
		canvas.draw_circle(Vector2(1202, 245), 10.5, Color("#0a0e12"))
		canvas.draw_circle(Vector2(1204, 258), 16.0, Color("#0a0e12"))
		label_pill(canvas, font, Vector2(1204, 104), "最后一盏路灯 · 蹲着的黑影", GOLD, 11)
	elif shop_done and shadow_glimpsed and not amusement_checked:
		# 余光回望：只剩几乎散尽的淡薄残影与空灯柱
		var ghost_a: float = 0.16 + 0.03 * sin(elapsed * 4.0)
		canvas.draw_circle(Vector2(1202, 245), 10.5, Color(0.05, 0.08, 0.11, ghost_a))
		canvas.draw_circle(Vector2(1204, 258), 16.0, Color(0.05, 0.08, 0.11, ghost_a))
		label_pill(canvas, font, Vector2(1204, 104), "最后一盏路灯（只剩灯柱）", Color("#c7d1d4"), 11)
	else:
		label_pill(canvas, font, Vector2(1100, 104), "旧游乐园围栏（暗处秋千轻响）" if amusement_checked else "旧游乐园围栏", PAPER, 11)

	# 4) 东端去镇东旧桥指示牌 (x=1560)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(1540, 382), Vector2(1576, 382), Vector2(1576, 372), Vector2(1596, 390),
		Vector2(1576, 408), Vector2(1576, 398), Vector2(1540, 398),
	]), Color(GOLD, 0.78))
	label_pill(canvas, font, Vector2(1560, 230), "→ 往镇东旧桥", GOLD, 12)


# ------------------------------------------------------------------ Area 2: 镇东旧桥 (A02)
static func draw_area_2_bridge(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var river_focus: float = clampf(float(state.get("river_focus", 0.0)), 0.0, 1.0)
	var sitting_together: bool = bool(state.get("sitting_together", false))

	canvas.draw_rect(Rect2(0, 0, 960, 210), Color("#0d1724"))
	canvas.draw_rect(Rect2(0, 146, 960, 64), Color("#142231"))

	# 弯月与微弱星点
	for ms_i in 10:
		var msx: float = 64.0 + float(ms_i) * 88.0
		var msy: float = 56.0 + fposmod(float(ms_i) * 29.0, 62.0)
		canvas.draw_circle(Vector2(msx, msy), 1.2, Color(0.84, 0.90, 0.96, 0.25 + 0.18 * sin(elapsed * 1.8 + float(ms_i))))
	var moon_c := Vector2(182.0, 96.0)
	canvas.draw_circle(moon_c, 28.0, Color(0.92, 0.88, 0.72, 0.09))
	canvas.draw_circle(moon_c, 15.0, Color("#f2e4bd", 0.90))
	canvas.draw_circle(moon_c + Vector2(6.5, -3.5), 13.5, Color("#0d1724"))

	# 流动暗河
	canvas.draw_rect(Rect2(0, 210, 960, 330), Color("#152b3b"))
	# 河面碎银般的弯月倒影波纹（桥上与桥下双段）
	for mref_i in 6:
		var mry: float = 218.0 + float(mref_i) * 7.2
		var mrs: float = sin(elapsed * 2.4 + float(mref_i) * 1.1) * 5.0
		var mrw: float = maxf(10.0, 34.0 - float(mref_i) * 3.2)
		canvas.draw_line(Vector2(moon_c.x - mrw * 0.5 + mrs, mry), Vector2(moon_c.x + mrw * 0.5 + mrs, mry), Color(0.94, 0.88, 0.68, 0.30 - float(mref_i) * 0.03), 1.9)
	for mref_j in 7:
		var mry2: float = 434.0 + float(mref_j) * 11.5
		var mrs2: float = sin(elapsed * 2.1 + float(mref_j) * 0.9) * 6.5
		var mrw2: float = maxf(14.0, 44.0 - float(mref_j) * 3.8)
		var mra2: float = (0.28 + river_focus * 0.18) - float(mref_j) * 0.025
		canvas.draw_line(Vector2(moon_c.x - mrw2 * 0.5 + mrs2, mry2), Vector2(moon_c.x + mrw2 * 0.5 + mrs2, mry2), Color(0.94, 0.88, 0.68, clampf(mra2, 0.08, 0.52)), 2.1)

	for wi in 14:
		var wy: float = 228.0 + float(wi % 5) * 58.0
		var wx: float = fposmod(float(wi) * 112.0 + elapsed * 24.0, 920.0)
		var is_lower: bool = wy >= 424.0
		var ripple_a: float = 0.24 + (river_focus * 0.24 if is_lower else -river_focus * 0.08)
		canvas.draw_line(Vector2(wx, wy), Vector2(wx + 44.0, wy), Color(0.56, 0.76, 0.88, clampf(ripple_a, 0.08, 0.56)), 1.8)

	# 两岸垂柳与芦苇剪影（随晚风轻摆）
	for willow_side in [-1, 1]:
		var base_x: float = 28.0 if willow_side == -1 else 932.0
		canvas.draw_rect(Rect2(base_x - 28.0, 180.0, 56.0, 92.0), Color("#111d21"))
		for fr in 5:
			var fx0: float = base_x + float(willow_side) * (-18.0 + float(fr) * 11.0)
			var sway: float = sin(elapsed * 1.7 + float(fr) * 0.8) * (7.0 + float(fr) * 1.4)
			var fpts := PackedVector2Array([
				Vector2(fx0, 128.0),
				Vector2(fx0 + sway * 0.45, 174.0),
				Vector2(fx0 + sway, 224.0 + float(fr % 2) * 14.0),
			])
			canvas.draw_polyline(fpts, Color("#1a2b2c"), 2.4, true)
		for reed_i in 6:
			var rx_r: float = (18.0 + float(reed_i) * 11.0) if willow_side == -1 else (886.0 + float(reed_i) * 11.0)
			var r_sway: float = sin(elapsed * 2.2 + float(reed_i) * 0.7) * 4.5
			canvas.draw_line(Vector2(rx_r, 540.0), Vector2(rx_r + r_sway, 476.0 + float(reed_i % 3) * 10.0), Color("#152424"), 2.1, true)
			canvas.draw_circle(Vector2(rx_r + r_sway, 475.0 + float(reed_i % 3) * 10.0), 2.4, Color("#243634"))

	# 选项 B 河水特写：桥下月色水波提亮与双人长影探入暗河
	if river_focus > 0.01:
		canvas.draw_rect(Rect2(0, 424, 960, 116), Color(0.46, 0.68, 0.84, river_focus * 0.16))
		for mr in 9:
			var my: float = 434.0 + float(mr) * 11.5
			var mx: float = fposmod(float(mr) * 137.0 + elapsed * (22.0 + float(mr % 3) * 6.0), 860.0) + 30.0
			var mw: float = 52.0 + sin(elapsed * 2.1 + float(mr)) * 12.0
			canvas.draw_line(Vector2(mx, my), Vector2(mx + mw, my), Color(0.76, 0.89, 0.96, river_focus * 0.34), 1.9)
		# 双人被微弱路灯拉进桥下河水里的细长暗影
		var sway1: float = sin(elapsed * 2.2) * 4.5
		var sway2: float = sin(elapsed * 2.5 + 1.1) * 4.5
		var sh_alpha: float = river_focus * 0.62
		var shadow_a := PackedVector2Array([
			Vector2(548.0, 424.0), Vector2(574.0, 424.0),
			Vector2(532.0 + sway1, 534.0), Vector2(502.0 + sway1, 534.0),
		])
		var shadow_b := PackedVector2Array([
			Vector2(604.0, 424.0), Vector2(632.0, 424.0),
			Vector2(592.0 + sway2, 534.0), Vector2(560.0 + sway2, 534.0),
		])
		canvas.draw_colored_polygon(shadow_a, Color(0.03, 0.06, 0.09, sh_alpha))
		canvas.draw_colored_polygon(shadow_b, Color(0.03, 0.06, 0.09, sh_alpha))

	# 桥面石板 (y=264..424)
	canvas.draw_rect(Rect2(40, 264, 880, 162), Color("#636669"))
	canvas.draw_rect(Rect2(40, 264, 880, 12), Color("#464b4f"))
	canvas.draw_rect(Rect2(40, 414, 880, 12), Color("#464b4f"))
	for b_seam in range(110, 880, 86):
		canvas.draw_line(Vector2(float(b_seam), 278.0), Vector2(float(b_seam), 412.0), Color(0.24, 0.26, 0.28, 0.32), 1.3)
	for rx in range(72, 910, 74):
		canvas.draw_rect(Rect2(rx, 240, 10, 34), Color("#7a7e82"))
	canvas.draw_line(Vector2(40, 244), Vector2(920, 244), Color("#919599"), 4.0)

	# 拂过桥面的淡半透明晚风流线
	for wind_i in 4:
		var wt: float = fposmod(elapsed * (0.28 + float(wind_i) * 0.05) + float(wind_i) * 0.27, 1.0)
		var wx0: float = lerpf(-120.0, 980.0, wt)
		var wy0: float = 286.0 + float(wind_i) * 32.0 + sin(elapsed * 1.8 + float(wind_i)) * 6.0
		var wa: float = sin(wt * PI) * 0.20
		var wpts := PackedVector2Array([
			Vector2(wx0, wy0),
			Vector2(wx0 + 48.0, wy0 - 5.0),
			Vector2(wx0 + 96.0, wy0 + 3.0),
			Vector2(wx0 + 138.0, wy0 - 2.0),
		])
		canvas.draw_polyline(wpts, Color(0.80, 0.90, 0.96, wa), 1.5, true)

	# 桥面上接续入水的双人斜长影（在 river_focus 时加强）
	if river_focus > 0.01:
		var deck_sh: float = river_focus * 0.34
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(562.0, 336.0), Vector2(584.0, 336.0),
			Vector2(574.0, 424.0), Vector2(548.0, 424.0),
		]), Color(0.05, 0.07, 0.10, deck_sh))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(612.0, 296.0), Vector2(634.0, 296.0),
			Vector2(632.0, 424.0), Vector2(604.0, 424.0),
		]), Color(0.05, 0.07, 0.10, deck_sh))

	# 桥头微弱路灯
	canvas.draw_rect(Rect2(674, 102, 8, 160), Color("#515c63"))
	canvas.draw_circle(Vector2(678, 100), 10.0, Color("#f2d084"))
	canvas.draw_circle(Vector2(678, 272), 110.0, Color(0.95, 0.80, 0.45, 0.14))

	# 顶部微微压暗以凸显河水与影子
	if river_focus > 0.01:
		canvas.draw_rect(Rect2(0, 0, 960, 236), Color(0.03, 0.06, 0.11, river_focus * 0.34))

	# 并肩坐下时：柔和晚风暖晕中，主角与小满并肩坐在桥栏上 + 妥帖放着的《出城记》
	if sitting_together:
		var glow_p: float = 0.14 + 0.04 * sin(elapsed * 2.2)
		canvas.draw_circle(Vector2(598.0, 246.0), 76.0, Color(0.96, 0.80, 0.48, glow_p))
		canvas.draw_circle(Vector2(598.0, 246.0), 44.0, Color(0.98, 0.85, 0.56, glow_p * 0.9))

		# 栏杆上的《出城记》
		var rail_score := Vector2(536.0, 242.0)
		canvas.draw_circle(rail_score, 15.0, Color(GOLD, 0.18))
		_draw_folded_score(canvas, rail_score, 1.35)
		canvas.draw_line(Vector2(496.0, 224.0), rail_score + Vector2(-9.0, -5.0), Color(GOLD, 0.65), 1.2, true)
		label_pill(canvas, font, Vector2(452, 218), "栏杆上的《出城记》", GOLD, 10)

		# 主角坐在桥栏左侧（悬脚并肩）
		var lin_seat := Vector2(578.0, 250.0)
		canvas.draw_line(lin_seat + Vector2(-6.0, 2.0), lin_seat + Vector2(-7.0, 24.0), Color("#263033"), 5.5, true)
		canvas.draw_line(lin_seat + Vector2(5.0, 2.0), lin_seat + Vector2(6.0, 24.0), Color("#263033"), 5.5, true)
		canvas.draw_rect(Rect2(lin_seat.x - 13.0, lin_seat.y - 31.0, 26.0, 32.0), COAT)
		canvas.draw_rect(Rect2(lin_seat.x - 13.0, lin_seat.y - 31.0, 26.0, 32.0), INK, false, 1.4)
		canvas.draw_rect(Rect2(lin_seat.x - 10.0, lin_seat.y - 35.0, 20.0, 5.0), SCARF)
		canvas.draw_circle(lin_seat + Vector2(0.0, -45.0), 10.5, SKIN)
		canvas.draw_arc(lin_seat + Vector2(0.0, -46.0), 10.8, PI, TAU, 14, HAIR, 5.4, true)

		# 小满并肩坐在右侧抱吉他
		var xm_seat := Vector2(618.0, 250.0)
		canvas.draw_line(xm_seat + Vector2(-5.0, 2.0), xm_seat + Vector2(-6.0, 22.0), Color("#252d30"), 5.2, true)
		canvas.draw_line(xm_seat + Vector2(5.0, 2.0), xm_seat + Vector2(6.0, 22.0), Color("#252d30"), 5.2, true)
		canvas.draw_rect(Rect2(xm_seat.x - 12.0, xm_seat.y - 30.0, 24.0, 31.0), Color("#8c4e43"))
		canvas.draw_rect(Rect2(xm_seat.x - 12.0, xm_seat.y - 30.0, 24.0, 31.0), INK, false, 1.4)
		# 怀中木吉他与轻响弧线
		canvas.draw_line(xm_seat + Vector2(-10.0, -14.0), xm_seat + Vector2(14.0, -34.0), Color("#633e26"), 3.8)
		canvas.draw_circle(xm_seat + Vector2(-4.0, -10.0), 10.5, Color("#9c6338"))
		canvas.draw_circle(xm_seat + Vector2(-4.0, -10.0), 3.4, Color("#241913"))
		canvas.draw_circle(xm_seat + Vector2(0.0, -43.0), 10.0, SKIN)
		canvas.draw_arc(xm_seat + Vector2(0.0, -44.0), 10.3, PI, TAU, 14, Color("#242226"), 5.2, true)
		canvas.draw_circle(xm_seat + Vector2(10.0, -42.0), 4.6, Color("#242226"))
		var hum_a: float = 0.25 + 0.15 * sin(elapsed * 3.2)
		canvas.draw_arc(Vector2(616.0, 236.0), 21.0, PI * 0.72, PI * 1.28, 10, Color(GOLD, hum_a), 1.3, true)
		label_pill(canvas, font, Vector2(598, 186), "并肩坐在旧桥栏杆上", GOLD, 11)
	else:
		# 陈小满坐在桥栏边抱吉他
		draw_npc(canvas, font, Vector2(620.0, 294.0), "陈小满（抱吉他看河水）", Color("#8c4e43"), Color("#242226"), {
			"guitar": true, "ponytail": true, "highlight": true, "height": 90.0,
		})
	label_pill(canvas, font, Vector2(114, 224), "← 回夜色老街", GOLD, 12)
	label_pill(canvas, font, Vector2(420, 456), "镇东河水 · 晚风", Color("#b4d5e8") if river_focus > 0.3 else Color("#93b8cc"), 11)


# ------------------------------------------------------------------ Area 3: 小卖部前店 (A01 店里 & A05 清早门前)
static func draw_area_3_shop_front(canvas: CanvasItem, font: Font, is_morning: bool, has_letter: bool, state: Dictionary = {}) -> void:
	var t_sec: float = float(state.get("elapsed", float(Time.get_ticks_msec()) * 0.001))
	if not is_morning:
		var score_picked: bool = bool(state.get("score_picked", false))
		var score_slip: float = clampf(float(state.get("score_slip", 0.0)), 0.0, 1.5)
		var bottle_upright: bool = bool(state.get("bottle_upright", false))
		var show_score_closeup: bool = bool(state.get("show_score_closeup", false))

		# A01 夜晚小卖部内景
		canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#221e1a"))
		canvas.draw_rect(Rect2(90, 56, 780, 190), Color("#8a7963"))
		canvas.draw_rect(Rect2(90, 236, 780, 10), Color("#594736")) # 踢脚线
		canvas.draw_rect(Rect2(90, 246, 780, 248), Color("#735e4a"))
		for fy in range(278, 492, 34):
			canvas.draw_line(Vector2(90, fy), Vector2(870, fy), Color(0.22, 0.17, 0.13, 0.30), 1.3)
		canvas.draw_rect(Rect2(90, 56, 780, 438), INK, false, 2.0)

		# 顶部红白小卖部彩旗横幅（烟酒副食 · 日用百货）
		if not show_score_closeup:
			canvas.draw_line(Vector2(104, 72), Vector2(856, 72), Color("#593a2b"), 1.6)
			for flag_i in 12:
				var fx_f: float = 122.0 + float(flag_i) * 62.0
				var flag_col: Color = Color("#b84b3e") if flag_i % 2 == 0 else Color("#ede1ca")
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx_f - 12.0, 72.0), Vector2(fx_f + 12.0, 72.0), Vector2(fx_f, 94.0),
				]), flag_col)
				canvas.draw_polyline(PackedVector2Array([
					Vector2(fx_f - 12.0, 72.0), Vector2(fx_f, 94.0), Vector2(fx_f + 12.0, 72.0),
				]), Color(INK, 0.55), 1.0, true)
			canvas.draw_rect(Rect2(674, 78, 174, 24), Color("#9e3c33"))
			canvas.draw_rect(Rect2(674, 78, 174, 24), Color("#f2e4c8"), false, 1.3)
			canvas.draw_string(font, Vector2(692, 95), "日用百货 · 烟酒副食", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f7edd8"))

		# 左侧丰富木质货架（盐袋 / 酱油瓶 / 零食罐 / 腌菜罐）
		canvas.draw_rect(Rect2(118, 112, 214, 114), Color("#594435"))
		canvas.draw_rect(Rect2(124, 118, 202, 102), Color("#473528"))
		canvas.draw_rect(Rect2(118, 112, 214, 114), INK, false, 1.4)
		var shelf_ys: Array[float] = [148.0, 182.0, 214.0]
		for sh_y: float in shelf_ys:
			canvas.draw_rect(Rect2(122.0, sh_y, 206.0, 5.0), Color("#735640"))
		# 第一层：蓝白精盐袋 + 零食铁盒
		for bj in 6:
			var bx_s: float = 132.0 + float(bj) * 31.0
			if bj < 3:
				canvas.draw_rect(Rect2(bx_s, 127.0, 18.0, 20.0), Color("#e6dfd0"))
				canvas.draw_rect(Rect2(bx_s, 134.0, 18.0, 7.0), Color("#467794"))
				canvas.draw_rect(Rect2(bx_s, 127.0, 18.0, 20.0), INK, false, 1.0)
			else:
				var tin_col: Color = Color("#c75d46") if bj % 2 == 0 else Color("#d9a94e")
				canvas.draw_rect(Rect2(bx_s, 126.0, 20.0, 21.0), tin_col)
				canvas.draw_rect(Rect2(bx_s, 126.0, 20.0, 21.0), INK, false, 1.0)
		# 第二层：深色酱油/陈醋玻璃瓶与红盖泡菜罐
		for sj in 7:
			var sx_s: float = 132.0 + float(sj) * 27.0
			if sj < 4:
				canvas.draw_rect(Rect2(sx_s + 3.0, 155.0, 5.0, 7.0), Color("#362018"))
				canvas.draw_rect(Rect2(sx_s, 161.0, 11.0, 21.0), Color("#4d2c1f") if sj % 2 == 0 else Color("#784824"))
				canvas.draw_rect(Rect2(sx_s + 1.0, 167.0, 9.0, 7.0), Color("#eadbc0"))
			else:
				canvas.draw_rect(Rect2(sx_s, 162.0, 16.0, 20.0), Color("#85a882"))
				canvas.draw_rect(Rect2(sx_s + 1.0, 158.0, 14.0, 4.0), Color("#b5483a"))
				canvas.draw_rect(Rect2(sx_s, 162.0, 16.0, 20.0), INK, false, 1.0)
		# 第三层：彩色小包膨化零食与干货袋
		for kj in 6:
			var kx_s: float = 132.0 + float(kj) * 31.0
			var kcol: Color = Color("#5d8c68") if kj % 3 == 0 else (Color("#cf8846") if kj % 3 == 1 else Color("#b85852"))
			canvas.draw_rect(Rect2(kx_s, 192.0, 19.0, 22.0), kcol)
			canvas.draw_rect(Rect2(kx_s + 3.0, 197.0, 13.0, 7.0), Color(PAPER, 0.72))

		# 中间货架背柜（老陈身后）
		canvas.draw_rect(Rect2(354, 122, 220, 102), Color("#4a5851"))
		canvas.draw_rect(Rect2(354, 122, 220, 102), INK, false, 1.3)
		for mid_y in [156.0, 190.0]:
			canvas.draw_line(Vector2(358.0, mid_y), Vector2(570.0, mid_y), Color("#2f3834"), 2.0)
		for mj in 7:
			var mx_s: float = 366.0 + float(mj) * 28.0
			canvas.draw_rect(Rect2(mx_s, 133.0, 14.0, 21.0), Color("#d4c4a1") if mj % 2 == 0 else Color("#8f6046"))
			canvas.draw_rect(Rect2(mx_s + 2.0, 167.0, 13.0, 21.0), Color("#59806c") if mj % 2 == 0 else Color("#c79c56"))

		# 右侧微泛淡青冷光的玻璃汽水冰柜
		var freezer := Rect2(684, 152, 164, 78)
		var fz_pulse: float = 0.22 + 0.04 * sin(t_sec * 3.1)
		canvas.draw_circle(Vector2(766.0, 196.0), 86.0, Color(0.56, 0.88, 0.96, fz_pulse * 0.45))
		canvas.draw_rect(freezer, Color("#c9d4d6"))
		canvas.draw_rect(Rect2(692, 160, 148, 42), Color(0.68, 0.90, 0.95, 0.82))
		for fb_i in 8:
			var fbx: float = 702.0 + float(fb_i) * 17.5
			canvas.draw_circle(Vector2(fbx, 174.0), 4.2, Color("#4f916c"))
			canvas.draw_circle(Vector2(fbx, 189.0), 4.2, Color("#d48646") if fb_i % 2 == 0 else Color("#4f916c"))
		canvas.draw_line(Vector2(766, 160), Vector2(766, 202), Color("#7d9aa1"), 2.0)
		canvas.draw_rect(Rect2(692, 206, 148, 18), Color("#3b6e78"))
		canvas.draw_string(font, Vector2(732, 219), "冰镇汽水", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e8f7fa"))
		canvas.draw_rect(freezer, INK, false, 1.5)

		# 柜台与头顶暖光搪瓷吊灯光池
		canvas.draw_circle(Vector2(486.0, 256.0), 146.0, Color(0.98, 0.80, 0.48, 0.14))
		canvas.draw_rect(Rect2(316, 244, 344, 58), Color("#6b4f3b"))
		canvas.draw_rect(Rect2(322, 238, 332, 46), Color("#8a664b"))
		canvas.draw_rect(Rect2(316, 244, 344, 58), INK, false, 1.4)
		# 柜台左端一筐橘子与冷掉的水杯 + 右端老陈未熄烟灰与微弱烟缕
		canvas.draw_rect(Rect2(332, 232, 26, 13), Color("#9d7548"))
		canvas.draw_rect(Rect2(332, 232, 26, 13), INK, false, 1.0)
		for oi in 4:
			var oc_x: float = 337.0 + float(oi) * 5.2
			canvas.draw_circle(Vector2(oc_x, 231.0 - (3.0 if oi % 2 == 1 else 0.0)), 3.0, Color("#de7b2a"))
		canvas.draw_rect(Rect2(368, 244, 12, 15), Color("#cdd6d0"))
		canvas.draw_rect(Rect2(368, 244, 12, 15), INK, false, 1.0)
		canvas.draw_rect(Rect2(608, 249, 16, 7), Color("#494f54"))
		canvas.draw_line(Vector2(614, 251), Vector2(624, 248), Color("#dcd7ce"), 1.6)
		canvas.draw_circle(Vector2(624, 248), 1.6, Color("#e06e46", 0.85))
		for sm_i in 3:
			var sm_t: float = fposmod(t_sec * 0.34 + float(sm_i) * 0.33, 1.0)
			var sm_x: float = 624.0 + sin(t_sec * 1.6 + float(sm_i) * 1.4) * 5.0
			var sm_y: float = 244.0 - sm_t * 28.0
			canvas.draw_circle(Vector2(sm_x, sm_y), 2.4 + sm_t * 3.0, Color(0.84, 0.86, 0.88, (1.0 - sm_t) * 0.28))
		# 柜台吊灯暖光锥
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(474, 86), Vector2(498, 86), Vector2(598, 294), Vector2(374, 294),
		]), Color(0.98, 0.82, 0.50, 0.08))
		if not show_score_closeup:
			canvas.draw_line(Vector2(486, 56), Vector2(486, 80), Color("#36302a"), 2.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(470, 88), Vector2(502, 88), Vector2(494, 78), Vector2(478, 78),
			]), Color("#36614f"))
			canvas.draw_circle(Vector2(486, 90), 5.0, Color("#fae09b"))

		# 柜台上的《出城记》叠页 + 滑出颤动演出
		canvas.draw_rect(Rect2(464, 246, 40, 26), Color("#dfd2b6"))
		canvas.draw_rect(Rect2(464, 246, 40, 26), INK, false, 1.0)
		var vib_x: float = sin(t_sec * 42.0) * minf(score_slip, 1.0) * 1.8 if score_slip > 0.02 else 0.0
		var top_sheet_pos := Vector2(464.0 + vib_x, 248.0 + score_slip * 22.0)
		canvas.draw_rect(Rect2(top_sheet_pos + Vector2(1.0, 2.0), Vector2(40, 26)), Color(0.06, 0.08, 0.10, 0.26))
		canvas.draw_rect(Rect2(top_sheet_pos, Vector2(40, 26)), Color("#f4e8d0"))
		canvas.draw_rect(Rect2(top_sheet_pos, Vector2(40, 26)), GOLD if score_slip > 0.05 else INK, false, 1.3)
		canvas.draw_string(font, top_sheet_pos + Vector2(4.0, 16.0), "出城记", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
		if score_slip > 0.05:
			canvas.draw_line(top_sheet_pos + Vector2(-5.0, 6.0), top_sheet_pos + Vector2(-5.0, 18.0), Color(GOLD, 0.72), 1.4)
			canvas.draw_line(top_sheet_pos + Vector2(45.0, 6.0), top_sheet_pos + Vector2(45.0, 18.0), Color(GOLD, 0.72), 1.4)

		# 地上散落的一页乐谱（拾起前清晰可见）
		if not score_picked:
			var fp := Vector2(374.0, 344.0)
			canvas.draw_circle(fp + Vector2(14.0, 10.0), 22.0, Color(GOLD, 0.16))
			var page_poly := PackedVector2Array([
				fp + Vector2(2.0, 0.0),
				fp + Vector2(28.0, 2.0),
				fp + Vector2(25.0, 21.0),
				fp + Vector2(0.0, 19.0),
			])
			canvas.draw_colored_polygon(page_poly, Color("#f5ebd6"))
			canvas.draw_polyline(page_poly, INK, 1.2, true)
			canvas.draw_line(fp + Vector2(5.0, 6.0), fp + Vector2(23.0, 7.0), Color(INK, 0.55), 1.0)
			canvas.draw_line(fp + Vector2(4.0, 11.0), fp + Vector2(22.0, 12.0), Color(INK, 0.55), 1.0)
			canvas.draw_line(fp + Vector2(4.0, 16.0), fp + Vector2(16.0, 16.5), Color(INK, 0.55), 1.0)
			label_pill(canvas, font, Vector2(388, 376), "地上的乐谱页", GOLD, 10)

		# 地上滚过来的汽水瓶（横躺 / 选项 A 已扶起）
		if not bottle_upright:
			canvas.draw_rect(Rect2(256, 372, 24, 4), Color(0.06, 0.08, 0.10, 0.25))
			canvas.draw_rect(Rect2(254, 364, 22, 10), Color("#63a37e"))
			canvas.draw_rect(Rect2(254, 364, 22, 10), INK, false, 1.1)
			canvas.draw_rect(Rect2(276, 366, 6, 6), Color("#e8dfd0"))
			label_pill(canvas, font, Vector2(268, 392), "滚落的汽水瓶", PAPER, 10)
		else:
			canvas.draw_circle(Vector2(268.0, 372.0), 9.0, Color(0.06, 0.08, 0.10, 0.22))
			canvas.draw_rect(Rect2(263, 349, 10, 22), Color("#63a37e"))
			canvas.draw_rect(Rect2(263, 349, 10, 22), INK, false, 1.1)
			canvas.draw_rect(Rect2(265, 343, 6, 6), Color("#e8dfd0"))
			canvas.draw_line(Vector2(266, 353), Vector2(266, 366), Color(PAPER, 0.45), 1.2)
			label_pill(canvas, font, Vector2(268, 392), "已扶起的汽水瓶", Color("#a3d19a"), 10)

		# 柜台后的陈守业（展开特写卡时将标牌平滑让位至右侧避免任何重叠）
		var chen_tag_off: Vector2 = Vector2(230.0, 54.0) if show_score_closeup else Vector2.ZERO
		draw_npc(canvas, font, Vector2(486.0, 242.0), "陈守业（老陈）", Color("#4c6463"), Color("#312c29"), {
			"height": 88.0,
			"highlight": true,
			"tag_offset": chen_tag_off,
		})
		label_pill(canvas, font, Vector2(484, 214), "小卖部柜台 · 《出城记》", GOLD, 11)
		label_pill(canvas, font, Vector2(190, 474), "店门（回夜色老街）", GOLD, 11)

		# 弯腰看清地上琴谱的顶部特写卡 (320, 62, 320, 118)
		if show_score_closeup:
			var card := Rect2(320, 62, 320, 118)
			canvas.draw_rect(Rect2(card.position + Vector2(3, 4), card.size), Color(0.04, 0.05, 0.06, 0.55))
			canvas.draw_rect(card, Color("#1c2427", 0.96))
			canvas.draw_rect(card, GOLD, false, 1.6)
			canvas.draw_rect(Rect2(324, 66, 312, 24), Color("#2a3538"))
			canvas.draw_string(font, Vector2(334, 83), "弯腰看清地上的琴谱", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
			canvas.draw_string(font, Vector2(334, 105), "《出城记》 · 第 2 页（手写简谱）", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
			# 内嵌手写简谱页小图
			var mini := Rect2(334, 112, 292, 58)
			canvas.draw_rect(mini, Color("#f2e6ce"))
			canvas.draw_rect(mini, Color("#9c8662"), false, 1.2)
			for st_i in 3:
				var sy: float = 124.0 + float(st_i) * 14.0
				canvas.draw_line(Vector2(344.0, sy), Vector2(614.0, sy), Color(INK, 0.28), 1.0)
			canvas.draw_string(font, Vector2(348, 127), "3  5  6  |  5  -  3  2  |  1  2  3  5  |", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
			canvas.draw_string(font, Vector2(348, 144), "6  -  5  3  |  2  3  2  1  |  6, -  -  0", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
			canvas.draw_string(font, Vector2(348, 161), "（边角有铅笔改过的和弦记号）", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#5c4e3e"))
			canvas.draw_circle(Vector2(608, 158), 8.5, Color(RED, 0.16))
			canvas.draw_string(font, Vector2(604, 162), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, RED)
		return

	# A05 清早小卖部外景（晨光渐升）
	var curtain_open: float = clampf(float(state.get("curtain_open", 0.0)), 0.0, 1.0)
	var xiaoman_holding_letter: bool = bool(state.get("xiaoman_holding_letter", false))

	# 清晨梯度天色（淡青→暖金晨光）
	canvas.draw_rect(Rect2(0, 0, 960, 96), Color("#89adb5"))
	canvas.draw_rect(Rect2(0, 96, 960, 72), Color("#b7c9bd"))
	canvas.draw_rect(Rect2(0, 168, 960, 52), Color("#e3cca4"))
	# 清晨升起的太阳与温暖光晕
	canvas.draw_circle(Vector2(786, 114), 86.0, Color("#fae2a8", 0.22))
	canvas.draw_circle(Vector2(786, 114), 46.0, Color("#fae2a8", 0.54))
	canvas.draw_circle(Vector2(786, 114), 24.0, Color("#fff3cf", 0.85))
	# 远景老街屋檐与晨雾带
	canvas.draw_rect(Rect2(0, 164, 240, 56), Color("#8f948e", 0.72))
	canvas.draw_rect(Rect2(720, 168, 240, 52), Color("#8f948e", 0.72))
	canvas.draw_rect(Rect2(0, 206, 960, 22), Color("#f5ebd6", 0.22))

	# 清晨湿润石板路面
	canvas.draw_rect(Rect2(0, 220, 960, 320), Color("#9d9586"))
	for row in range(256, 510, 36):
		canvas.draw_line(Vector2(20, row), Vector2(940, row), Color(0.24, 0.22, 0.20, 0.20), 1.4)

	# 小卖部清晨门脸 + 橱窗货架剪影 + 蓝碎花门帘
	canvas.draw_rect(Rect2(250, 92, 460, 174), Color("#cbb99b"))
	canvas.draw_rect(Rect2(244, 86, 472, 10), Color("#7d6a52"))
	canvas.draw_rect(Rect2(250, 92, 460, 174), INK, false, 2.0)
	canvas.draw_rect(Rect2(374, 100, 212, 28), Color("#365c4e"))
	canvas.draw_rect(Rect2(374, 100, 212, 28), GOLD_DIM, false, 1.3)
	canvas.draw_string(font, Vector2(436, 120), "老陈小卖部", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)
	# 左右玻璃橱窗（清晨斜阳反光）
	for wx_m in [276.0, 560.0]:
		var win_m := Rect2(wx_m, 156.0, 124.0, 82.0)
		canvas.draw_rect(win_m, Color("#6e7a73", 0.65))
		canvas.draw_line(Vector2(wx_m + 18.0, 158.0), Vector2(wx_m + 52.0, 236.0), Color("#fff2cf", 0.24), 6.0)
		canvas.draw_rect(win_m, INK, false, 1.4)

	# 门框与帘后/探身的陈守业
	canvas.draw_rect(Rect2(430, 152, 100, 114), Color("#2a3538"))
	var chen_pos := Vector2(lerpf(480.0, 488.0, curtain_open), lerpf(256.0, 270.0, curtain_open))
	draw_npc(canvas, font, chen_pos, "", Color("#4c6463"), Color("#312c29"), {"height": 84.0})

	# 蓝花门帘（按 curtain_open 顺滑向左侧收拢褶皱）
	var curtain_w: float = lerpf(100.0, 26.0, curtain_open)
	var curtain_h: float = 68.0
	var curtain_rect := Rect2(430.0, 152.0, curtain_w, curtain_h)
	canvas.draw_rect(curtain_rect, Color("#56768a", 0.88))
	for fold_i in 4:
		var fx_fold: float = 430.0 + curtain_w * (float(fold_i) + 0.5) / 4.0
		canvas.draw_line(Vector2(fx_fold, 153.0), Vector2(fx_fold, 152.0 + curtain_h - 1.0), Color("#3c5566", 0.55), 1.6)
	# 细碎小白蓝花点
	var flower_cols: int = 5 if curtain_w > 56.0 else 2
	for fc in flower_cols:
		for fr in 3:
			var fl_x: float = 430.0 + curtain_w * (float(fc) + 0.5) / float(flower_cols)
			var fl_y: float = 164.0 + float(fr) * 20.0 + (4.0 if fc % 2 == 1 else 0.0)
			canvas.draw_circle(Vector2(fl_x, fl_y), 2.1, Color("#e8eff2", 0.78))
			canvas.draw_circle(Vector2(fl_x + 2.4, fl_y - 1.2), 1.1, Color("#c7dce6", 0.65))
	canvas.draw_rect(curtain_rect, PAPER, false, 1.2)
	canvas.draw_line(Vector2(426, 152), Vector2(534, 152), Color("#634935"), 3.0)

	# 斜洒过街面的温暖晨光束与微尘
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(690, 44), Vector2(960, 44), Vector2(680, 540), Vector2(360, 540),
	]), Color(1.0, 0.90, 0.66, 0.11))
	for md_i in 10:
		var md_x: float = fposmod(float(md_i) * 93.0 + t_sec * 9.0, 880.0) + 40.0
		var md_y: float = 110.0 + fposmod(float(md_i) * 47.0 - t_sec * 5.0, 340.0)
		var md_a: float = 0.25 + 0.20 * sin(t_sec * 2.1 + float(md_i))
		canvas.draw_circle(Vector2(md_x, md_y), 1.6, Color("#fff3cc", md_a))

	var chen_morning_tag: String = "陈守业（掀帘探身）" if curtain_open >= 0.45 else "陈守业（门帘后）"
	label_pill(canvas, font, Vector2(480, 142), chen_morning_tag, PAPER, 11)

	# 小满站在门前，脚边靠着行李箱
	canvas.draw_rect(Rect2(582, 286, 30, 42), Color("#4b5a63"))
	canvas.draw_rect(Rect2(582, 286, 30, 42), INK, false, 1.5)
	canvas.draw_rect(Rect2(591, 278, 12, 8), Color("#36424a"), false, 1.4)
	var xm_tag: String = "陈小满（背吉他 · 持信）" if xiaoman_holding_letter else "陈小满（背吉他 · 行李）"
	draw_npc(canvas, font, Vector2(546.0, 322.0), xm_tag, Color("#8c4e43"), Color("#242226"), {
		"guitar": true,
		"ponytail": true,
		"highlight": true,
		"height": 94.0,
		"holding_envelope": xiaoman_holding_letter,
		"tag_offset": Vector2(68.0, 0.0),
	})
	label_pill(canvas, font, Vector2(480, 74), "清晨 · 小卖部外" + ("（口袋里有真相信封）" if has_letter else ""), GOLD, 12)


# ------------------------------------------------------------------ Area 4: 小卖部内宅 · 客厅与书桌 (A03)
static func draw_area_4_living(canvas: CanvasItem, font: Font, elapsed: float, state: Dictionary = {}) -> void:
	var xiaoman_present: bool = bool(state.get("xiaoman_present", true))

	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#2a2520"))
	canvas.draw_rect(Rect2(84, 56, 792, 194), Color("#b3a48b"))
	canvas.draw_rect(Rect2(84, 240, 792, 10), Color("#6e5641")) # 木踢脚线
	canvas.draw_rect(Rect2(84, 250, 792, 246), Color("#917357"))
	for py in range(280, 494, 34):
		canvas.draw_line(Vector2(84, py), Vector2(876, py), Color(0.28, 0.21, 0.16, 0.28), 1.4)
	for plank_x in [186.0, 320.0, 498.0, 648.0, 774.0]:
		var seg_y: float = 280.0 + float(int(plank_x) % 3) * 34.0
		canvas.draw_line(Vector2(plank_x, seg_y), Vector2(plank_x, seg_y + 34.0), Color(0.26, 0.19, 0.14, 0.24), 1.2)
	canvas.draw_rect(Rect2(84, 56, 792, 440), INK, false, 2.0)

	# 复古挂历（2026年10月）于左侧墙面
	var cal := Rect2(124, 92, 62, 64)
	canvas.draw_rect(cal, Color("#f2e8d4"))
	canvas.draw_rect(Rect2(124, 92, 62, 18), Color("#a84237"))
	canvas.draw_rect(cal, INK, false, 1.2)
	canvas.draw_string(font, Vector2(128, 105), "2026年10月", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PAPER)
	canvas.draw_string(font, Vector2(142, 134), "02", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	canvas.draw_line(Vector2(130, 144), Vector2(180, 144), Color(INK, 0.35), 1.0)

	# 客厅老木窗（上午阳光斜射）+ 墙面木框老照片
	var lwin := Rect2(346, 76, 146, 86)
	canvas.draw_rect(Rect2(lwin.position - Vector2(4, 4), lwin.size + Vector2(8, 8)), Color("#634b38"))
	canvas.draw_rect(lwin, Color("#cde0dc"))
	canvas.draw_rect(Rect2(lwin.position.x, lwin.position.y + 44.0, lwin.size.x, 42.0), Color("#e6dcc1"))
	canvas.draw_line(Vector2(419, 76), Vector2(419, 162), Color("#634b38"), 2.8)
	canvas.draw_line(Vector2(346, 120), Vector2(492, 120), Color("#634b38"), 2.4)
	canvas.draw_rect(lwin, INK, false, 1.4)
	# 两张木框挂墙照
	canvas.draw_rect(Rect2(520, 86, 44, 36), Color("#59402e"))
	canvas.draw_rect(Rect2(524, 90, 36, 28), Color("#d9ccb2"))
	canvas.draw_circle(Vector2(542, 102), 5.0, Color("#736655"))
	canvas.draw_rect(Rect2(574, 92, 34, 30), Color("#59402e"))
	canvas.draw_rect(Rect2(578, 96, 26, 22), Color("#d4c7ad"))

	# 墙边小茶几上的红漆搪瓷热水瓶
	canvas.draw_rect(Rect2(494, 218, 42, 30), Color("#634735"))
	canvas.draw_rect(Rect2(494, 218, 42, 30), INK, false, 1.2)
	canvas.draw_rect(Rect2(508, 186, 14, 34), Color("#b34137")) # 红漆瓶身
	canvas.draw_rect(Rect2(508, 198, 14, 6), Color("#f2d594")) # 金花纹带
	canvas.draw_rect(Rect2(510, 180, 10, 6), Color("#c9c4b8")) # 金属瓶口
	canvas.draw_rect(Rect2(512, 177, 6, 4), Color("#8c623d")) # 软木塞
	canvas.draw_rect(Rect2(508, 186, 14, 34), INK, false, 1.0)

	# 0) 陈小满安静站在左后角，手里收好压平的《出城记》
	if xiaoman_present:
		draw_npc(canvas, font, Vector2(252.0, 242.0), "陈小满（收好曲谱）", Color("#8c4e43"), Color("#242226"), {
			"guitar": true,
			"ponytail": true,
			"holding_score": true,
			"height": 88.0,
			"tag_offset": Vector2(0.0, -2.0),
		})

	# 1) 客厅垃圾桶 (3 片报名表碎片)
	canvas.draw_rect(Rect2(148, 272, 34, 40), Color("#4c5659"))
	canvas.draw_rect(Rect2(148, 272, 34, 40), INK, false, 1.5)
	var mask: int = int(TurnState.get_flag(Act1Data.FLAG_SIGNUP_MASK, 0))
	var trash_left: int = (0 if (mask & 1) else 1) + (0 if (mask & 2) else 1) + (0 if (mask & 4) else 1)
	if trash_left > 0:
		canvas.draw_rect(Rect2(154, 266, 12, 10), PAPER)
		canvas.draw_rect(Rect2(166, 269, 10, 9), Color("#e6d8bd"))

	# 2) 八仙桌（玻璃下四阶段合影 + 桌布下两半证书）
	var btable := Rect2(318, 294, 158, 92)
	canvas.draw_rect(btable, Color("#634332"))
	canvas.draw_rect(Rect2(326, 288, 142, 76), Color("#805841"))
	canvas.draw_rect(Rect2(334, 296, 66, 52), Color("#6b7c70")) # 蓝格桌布角（证书）
	canvas.draw_rect(Rect2(408, 298, 52, 46), Color("#dfd0b2")) # 玻璃下合影
	canvas.draw_rect(btable, INK, false, 1.6)

	# 3) 书桌（夹缝最后 1 片报名表 + 桌角复试通知）
	var desk := Rect2(578, 212, 206, 68)
	canvas.draw_rect(desk, Color("#5c402f"))
	canvas.draw_rect(Rect2(584, 206, 194, 56), Color("#7d5b42"))
	canvas.draw_rect(desk, INK, false, 1.6)
	# 夹缝露出白角
	if (mask & 8) == 0:
		canvas.draw_rect(Rect2(604, 248, 18, 12), Color("#f5ebda"))
	# 桌角发黄复试通知
	canvas.draw_rect(Rect2(726, 218, 34, 24), Color("#e0cb9e"))
	canvas.draw_rect(Rect2(726, 218, 34, 24), RED, false, 1.2)

	# 窗户斜射入客厅的柔和阳光柱与悬浮微尘
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(346, 162), Vector2(492, 162), Vector2(586, 444), Vector2(408, 444),
	]), Color(1.0, 0.91, 0.70, 0.09))
	for dm_i in 10:
		var dt: float = fposmod(elapsed * 0.16 + float(dm_i) * 0.11, 1.0)
		var dx: float = lerpf(382.0, 536.0, dt) + sin(elapsed * 1.4 + float(dm_i) * 1.7) * 10.0
		var dy: float = lerpf(168.0, 412.0, dt)
		var da: float = sin(dt * PI) * 0.42
		canvas.draw_circle(Vector2(dx, dy), 1.6, Color("#fff2cc", da))

	# 若从手记点了“定位书桌”，给出脉冲定位圈
	if str(TurnState.get_flag(Act1Data.FLAG_TRACE_TARGET, "")) == "desk" and (mask & 8) == 0:
		var pulse: float = 18.0 + sin(elapsed * 6.0) * 5.0
		canvas.draw_arc(Vector2(616, 254), pulse, 0.0, TAU, 24, GOLD, 2.5)

	# 4) 右侧通往陈守业房间门 & 底部回宅/车站出口
	canvas.draw_rect(Rect2(820, 148, 52, 134), Color("#463529"))
	canvas.draw_rect(Rect2(826, 154, 40, 124), Color("#242c2e"))
	canvas.draw_rect(Rect2(138, 456, 114, 34), Color("#59493b"))
	canvas.draw_rect(Rect2(138, 456, 114, 34), GOLD_DIM, false, 1.4)

	label_pill(canvas, font, Vector2(165, 254), "垃圾桶（余 %d 片）" % trash_left if trash_left > 0 else "垃圾桶（已翻完）", GOLD if trash_left > 0 else PAPER, 10)
	label_pill(canvas, font, Vector2(362, 274), "桌布下：获奖证书", GOLD if not TurnState.has_flag(Act1Data.FLAG_CERT_SEEN) else PAPER, 10)
	label_pill(canvas, font, Vector2(442, 404), "玻璃下：四阶段合影", GOLD if not TurnState.has_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN) else PAPER, 10)
	label_pill(canvas, font, Vector2(616, 190), "书桌夹缝（碎片）" if (mask & 8) == 0 else "报名表拼合桌", GOLD, 10)
	label_pill(canvas, font, Vector2(746, 190), "桌角：发黄旧纸", GOLD if not TurnState.has_flag(Act1Data.FLAG_NOTICE_READ) else PAPER, 10)
	label_pill(canvas, font, Vector2(818, 132), "陈守业房间 →", GOLD, 11)
	label_pill(canvas, font, Vector2(195, 444), "回老宅休息过夜", GOLD, 11)
	if TurnState.has_flag(Act1Data.FLAG_STATION_UNLOCKED):
		canvas.draw_rect(Rect2(674, 456, 132, 34), Color("#364d54"))
		canvas.draw_rect(Rect2(674, 456, 132, 34), GOLD, false, 1.5)
		label_pill(canvas, font, Vector2(740, 444), "去车站售票处 →", GOLD, 11)


# ------------------------------------------------------------------ Area 5: 陈守业房间 (A03A)
static func draw_area_5_father_room(canvas: CanvasItem, font: Font, state: Dictionary = {}) -> void:
	var elapsed: float = float(state.get("elapsed", float(Time.get_ticks_msec()) * 0.001))

	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#24201c"))
	canvas.draw_rect(Rect2(96, 56, 768, 194), Color("#9d917c"))
	canvas.draw_rect(Rect2(96, 240, 768, 10), Color("#614c3a"))
	canvas.draw_rect(Rect2(96, 250, 768, 246), Color("#80654c"))
	for py in range(280, 494, 34):
		canvas.draw_line(Vector2(96, py), Vector2(864, py), Color(0.24, 0.19, 0.15, 0.30), 1.4)
	for px_f in [210.0, 376.0, 542.0, 710.0]:
		var sy_f: float = 280.0 + float(int(px_f) % 3) * 34.0
		canvas.draw_line(Vector2(px_f, sy_f), Vector2(px_f, sy_f + 34.0), Color(0.22, 0.17, 0.13, 0.25), 1.2)
	canvas.draw_rect(Rect2(96, 56, 768, 440), INK, false, 2.0)

	# 卧室木窗（斜阳微尘）
	var fwin := Rect2(230, 74, 132, 82)
	canvas.draw_rect(Rect2(fwin.position - Vector2(4, 4), fwin.size + Vector2(8, 8)), Color("#594332"))
	canvas.draw_rect(fwin, Color("#c7dbd8"))
	canvas.draw_rect(Rect2(fwin.position.x, fwin.position.y + 42.0, fwin.size.x, 40.0), Color("#e6d8ba"))
	canvas.draw_line(Vector2(296, 74), Vector2(296, 156), Color("#594332"), 2.6)
	canvas.draw_line(Vector2(230, 116), Vector2(362, 116), Color("#594332"), 2.2)
	canvas.draw_rect(fwin, INK, false, 1.4)

	# 墙面旧挂历（2026年10月）与相框
	var fcal := Rect2(528, 84, 58, 60)
	canvas.draw_rect(fcal, Color("#efe5d0"))
	canvas.draw_rect(Rect2(528, 84, 58, 16), Color("#9c3e35"))
	canvas.draw_rect(fcal, INK, false, 1.1)
	canvas.draw_string(font, Vector2(532, 96), "2026年10月", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, PAPER)
	canvas.draw_string(font, Vector2(545, 124), "02", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	canvas.draw_rect(Rect2(604, 88, 46, 38), Color("#59402e"))
	canvas.draw_rect(Rect2(608, 92, 38, 30), Color("#d6c8ad"))
	canvas.draw_line(Vector2(616, 112), Vector2(638, 112), Color("#736655"), 2.0)

	# 木床（带深绿格纹棉被与枕头）
	canvas.draw_rect(Rect2(174, 224, 198, 102), Color("#63493a"))
	canvas.draw_rect(Rect2(174, 212, 12, 114), Color("#4f392c"))
	canvas.draw_rect(Rect2(180, 230, 186, 88), Color("#697875"))
	for qx in range(214, 360, 28):
		canvas.draw_line(Vector2(float(qx), 232.0), Vector2(float(qx), 316.0), Color("#546360", 0.55), 1.2)
	canvas.draw_rect(Rect2(188, 238, 48, 34), Color("#d9ceb9"))
	canvas.draw_rect(Rect2(188, 238, 48, 34), Color("#9e937f"), false, 1.1)

	# 床头柜 + 密码铁盒
	canvas.draw_rect(Rect2(406, 228, 86, 62), Color("#5c4131"))
	canvas.draw_rect(Rect2(406, 228, 86, 62), INK, false, 1.3)
	canvas.draw_line(Vector2(412, 266), Vector2(486, 266), Color("#3d2b20"), 1.4)
	canvas.draw_circle(Vector2(449, 277), 2.2, GOLD_DIM)
	var box_open: bool = TurnState.has_flag(Act1Data.FLAG_BOX_OPENED)
	canvas.draw_rect(Rect2(424, 236, 48, 32), Color("#46595c") if not box_open else Color("#5e7875"))
	canvas.draw_rect(Rect2(424, 236, 48, 32), GOLD if not box_open else Color("#a3d19a"), false, 1.6)
	canvas.draw_circle(Vector2(448, 252), 4.0, GOLD)

	# 老式木斗柜 + 红漆搪瓷热水瓶与白瓷茶缸
	var dresser := Rect2(548, 222, 108, 66)
	canvas.draw_rect(dresser, Color("#5e4332"))
	canvas.draw_rect(Rect2(546, 218, 112, 6), Color("#75553f"))
	canvas.draw_rect(dresser, INK, false, 1.3)
	canvas.draw_line(Vector2(554, 248), Vector2(650, 248), Color("#3d2a1f"), 1.4)
	canvas.draw_line(Vector2(554, 268), Vector2(650, 268), Color("#3d2a1f"), 1.4)
	canvas.draw_circle(Vector2(602, 238), 2.0, GOLD_DIM)
	canvas.draw_circle(Vector2(602, 258), 2.0, GOLD_DIM)
	# 红漆热水瓶
	canvas.draw_rect(Rect2(572, 186, 15, 34), Color("#b34137"))
	canvas.draw_rect(Rect2(572, 198, 15, 6), Color("#f0d390"))
	canvas.draw_rect(Rect2(574, 180, 11, 6), Color("#c9c4b8"))
	canvas.draw_rect(Rect2(576, 177, 7, 4), Color("#8c623d"))
	canvas.draw_rect(Rect2(572, 186, 15, 34), INK, false, 1.0)
	# 白瓷茶缸
	canvas.draw_rect(Rect2(602, 206, 12, 13), Color("#ebe4d5"))
	canvas.draw_rect(Rect2(602, 206, 12, 13), Color("#385d75"), false, 1.1)

	# 墙角旧吉他（防尘布 / 已掀布）
	var cloth_lifted: bool = TurnState.has_flag(Act1Data.FLAG_GUITAR_CLOTH_LIFTED)
	if not cloth_lifted:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(716, 174), Vector2(760, 174), Vector2(778, 294), Vector2(702, 294)
		]), Color("#b5ac9b"))
		canvas.draw_rect(Rect2(708, 174, 62, 120), INK, false, 1.2)
	else:
		canvas.draw_rect(Rect2(733, 168, 12, 68), Color("#5c3a23"))
		canvas.draw_circle(Vector2(739, 268), 30.0, Color("#8f5932"))
		canvas.draw_circle(Vector2(739, 260), 11.0, Color("#241811"))
		for gs_i in 3:
			var gx_s: float = 735.0 + float(gs_i) * 3.5
			canvas.draw_line(Vector2(gx_s, 172.0), Vector2(gx_s, 276.0), Color(GOLD, 0.72), 1.0)

	# 斜射的阳光尘柱与漂浮尘埃
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(230, 156), Vector2(362, 156), Vector2(468, 438), Vector2(298, 438),
	]), Color(1.0, 0.90, 0.68, 0.09))
	for fd_i in 9:
		var fdt: float = fposmod(elapsed * 0.14 + float(fd_i) * 0.12, 1.0)
		var fdx: float = lerpf(256.0, 424.0, fdt) + sin(elapsed * 1.3 + float(fd_i) * 1.9) * 9.0
		var fdy: float = lerpf(162.0, 408.0, fdt)
		canvas.draw_circle(Vector2(fdx, fdy), 1.5, Color("#fff2cc", sin(fdt * PI) * 0.40))

	# 左侧回客厅门
	canvas.draw_rect(Rect2(114, 392, 62, 48), Color("#524032"))
	canvas.draw_rect(Rect2(114, 392, 62, 48), GOLD_DIM, false, 1.4)

	label_pill(canvas, font, Vector2(449, 206), "床头柜铁盒（已开启）" if box_open else "床头柜铁盒（六位密码）", GOLD, 11)
	var g_tag: String = "墙角旧吉他（已调准）" if TurnState.has_flag(Act1Data.FLAG_YOUTH_MEMORY) else ("墙角旧吉他（可调弦）" if TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN) else "墙角盖布旧吉他")
	label_pill(canvas, font, Vector2(739, 152), g_tag, GOLD if TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN) else PAPER, 11)
	label_pill(canvas, font, Vector2(154, 456), "← 回客厅", GOLD, 11)


# ------------------------------------------------------------------ Area 6: 老镇车站售票处 (A03B)
static func draw_area_6_station(canvas: CanvasItem, font: Font, _state: Dictionary = {}) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#252d30"))
	canvas.draw_rect(Rect2(80, 56, 800, 198), Color("#7d8b8c"))
	canvas.draw_rect(Rect2(80, 254, 800, 240), Color("#707575"))
	canvas.draw_rect(Rect2(80, 56, 800, 438), INK, false, 2.0)

	# 车站时刻表与标语
	canvas.draw_rect(Rect2(126, 98, 224, 96), Color("#2b3b40"))
	canvas.draw_rect(Rect2(126, 98, 224, 96), GOLD_DIM, false, 1.4)
	canvas.draw_string(font, Vector2(144, 126), "老镇客运站 · 发车时刻表", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	canvas.draw_string(font, Vector2(144, 152), "老镇 → 省城   07:30 / 13:20", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PAPER)
	canvas.draw_string(font, Vector2(144, 174), "老镇 → 县城   每小时一班", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PAPER)

	# 售票窗口与离镇记录簿
	canvas.draw_rect(Rect2(436, 114, 244, 140), Color("#465257"))
	canvas.draw_rect(Rect2(456, 134, 204, 88), Color("#9fb6ba", 0.72))
	canvas.draw_rect(Rect2(436, 252, 244, 22), Color("#635243"))
	# 登记簿
	canvas.draw_rect(Rect2(526, 244, 62, 24), Color("#ebe0c8"))
	canvas.draw_rect(Rect2(526, 244, 62, 24), RED, false, 1.4)

	canvas.draw_rect(Rect2(132, 444, 110, 38), Color("#46575c"))
	canvas.draw_rect(Rect2(132, 444, 110, 38), GOLD_DIM, false, 1.4)

	label_pill(canvas, font, Vector2(558, 98), "售票窗口 · 离镇登记簿", GOLD, 12)
	label_pill(canvas, font, Vector2(188, 430), "← 回小卖部内宅", GOLD, 11)


# ------------------------------------------------------------------ 梦境辅助：漂浮记忆孤岛与柔羽雾边
static func _draw_dream_island_void(canvas: CanvasItem, stage_tint: Color, elapsed: float) -> void:
	# 深靛蓝梦境虚空背景 + 角落微弱星云雾晕
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#0b0f1b"))
	canvas.draw_circle(Vector2(110.0, 120.0), 190.0, Color(0.14, 0.19, 0.34, 0.22 + 0.04 * sin(elapsed * 0.9)))
	canvas.draw_circle(Vector2(850.0, 440.0), 210.0, Color(0.18, 0.16, 0.30, 0.20 + 0.04 * cos(elapsed * 0.8)))

	# 多层柔羽记忆孤岛边缘（取代生硬边框）
	var core := Rect2(78.0, 68.0, 804.0, 420.0)
	for ring_i in 5:
		var pad: float = float(5 - ring_i) * 8.5
		var alpha: float = 0.08 + float(ring_i) * 0.055
		var r := Rect2(core.position.x - pad, core.position.y - pad * 0.65, core.size.x + pad * 2.0, core.size.y + pad * 1.3)
		canvas.draw_rect(r, Color(stage_tint.r * 0.72, stage_tint.g * 0.74, stage_tint.b * 0.86, alpha))
	canvas.draw_rect(core, stage_tint)

	# 孤岛四周淡雾羽化内收边（柔和融进虚空）
	for edge_i in 4:
		var inset: float = float(edge_i) * 9.0
		var ea: float = 0.26 - float(edge_i) * 0.055
		var er := Rect2(core.position.x + inset, core.position.y + inset * 0.7, core.size.x - inset * 2.0, core.size.y - inset * 1.4)
		canvas.draw_rect(er, Color(0.05, 0.07, 0.14, ea), false, 9.0)


static func _draw_dream_whisper(canvas: CanvasItem, font: Font, center: Vector2, text: String, elapsed: float, phase: float, accent: Color) -> void:
	var drift_y: float = sin(elapsed * 1.35 + phase) * 4.5
	var drift_x: float = cos(elapsed * 0.9 + phase * 1.3) * 3.0
	var pulse: float = 0.44 + 0.26 * (0.5 + 0.5 * sin(elapsed * 1.85 + phase))
	var pos := center + Vector2(drift_x, drift_y)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var pad_x: float = 10.0
	var rect := Rect2(pos.x - tw * 0.5 - pad_x, pos.y - 11.0, tw + pad_x * 2.0, 22.0)
	canvas.draw_rect(Rect2(rect.position - Vector2(3, 2), rect.size + Vector2(6, 4)), Color(accent.r, accent.g, accent.b, pulse * 0.12))
	canvas.draw_rect(rect, Color(0.07, 0.09, 0.16, pulse * 0.58))
	canvas.draw_rect(rect, Color(accent.r, accent.g, accent.b, pulse * 0.42), false, 1.0)
	canvas.draw_string(font, Vector2(rect.position.x + pad_x, rect.position.y + 15.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(accent.r, accent.g, accent.b, clampf(pulse + 0.22, 0.0, 0.92)))


static func _draw_dream_classmate_silhouette(canvas: CanvasItem, pos: Vector2, lean_dir: float, elapsed: float, phase: float, coat: Color) -> void:
	var bob: float = sin(elapsed * 4.8 + phase) * 2.0
	var clap_wave: float = absf(sin(elapsed * 7.2 + phase))
	ProceduralArt.draw_ground_shadow(canvas, pos + Vector2(lean_dir * 4.0, 2.0), 15.0, 0.26)
	var head_c := pos + Vector2(lean_dir * 7.0, -64.0 + bob)
	var torso := PackedVector2Array([
		pos + Vector2(-13.0 + lean_dir * 4.0, -49.0 + bob),
		pos + Vector2(13.0 + lean_dir * 4.0, -49.0 + bob),
		pos + Vector2(16.0, -14.0),
		pos + Vector2(-16.0, -14.0),
	])
	canvas.draw_rect(Rect2(pos.x - 8.0, pos.y - 16.0, 6.0, 15.0), Color("#1b2129"))
	canvas.draw_rect(Rect2(pos.x + 2.0, pos.y - 16.0, 6.0, 15.0), Color("#1b2129"))
	canvas.draw_colored_polygon(torso, coat)
	canvas.draw_polyline(torso, Color("#0f141c"), 1.3, true)
	canvas.draw_circle(head_c, 10.5, Color("#242a36"))
	canvas.draw_arc(head_c, 10.5, PI * 0.95, TAU * 1.02, 14, Color("#151923"), 4.2, true)
	# 动态拍手/起哄手臂
	var sh_l := pos + Vector2(lean_dir * 8.0, -42.0 + bob)
	var hand_base := pos + Vector2(lean_dir * 22.0, -34.0 + bob - clap_wave * 5.0)
	canvas.draw_line(sh_l, hand_base + Vector2(0.0, -2.5 * clap_wave), coat.lightened(0.08), 4.0, true)
	canvas.draw_line(sh_l + Vector2(0.0, 5.0), hand_base + Vector2(0.0, 3.0 * clap_wave), coat.darkened(0.08), 3.8, true)
	canvas.draw_circle(hand_base, 2.6, Color("#c7a685", 0.82))
	if clap_wave > 0.72:
		canvas.draw_arc(hand_base, 7.5, 0.0, TAU, 10, Color(GOLD, (clap_wave - 0.72) * 1.6), 1.1, true)


# ------------------------------------------------------------------ 梦境全屏氛围框（信箱黑边 / 星尘光点 / 梦境标题带）
static func draw_dream_framing(canvas: CanvasItem, font: Font, dream_stage: int, elapsed: float, title_timer: float, title_stage: int, flashback: String = "") -> void:
	if font == null:
		return
	# 1) 柔和梦境边缘暗角（仅作用于 y=44..540，绝不遮挡顶栏与底栏）
	for vig_i in 4:
		var thickness: float = 10.0 + float(vig_i) * 10.0
		var va: float = 0.24 - float(vig_i) * 0.05
		var vr := Rect2(thickness * 0.5, 44.0 + thickness * 0.4, 960.0 - thickness, 496.0 - thickness * 0.8)
		canvas.draw_rect(vr, Color(0.02, 0.03, 0.08, va), false, thickness)

	# 2) 缓慢上浮的金色与淡蓝记忆微光粒子（To the Moon / Finding Paradise 风格）
	for mote_i in 26:
		var seed_f: float = float(mote_i)
		var speed: float = 0.042 + fposmod(seed_f * 0.13, 0.036)
		var mt: float = fposmod(elapsed * speed + seed_f * 0.173, 1.0)
		var mx: float = 34.0 + fposmod(seed_f * 97.3 + 29.0, 892.0) + sin(elapsed * (0.9 + fposmod(seed_f, 0.7)) + seed_f) * 14.0
		var my: float = lerpf(516.0, 64.0, mt)
		var ma: float = sin(mt * PI) * (0.34 + 0.22 * (0.5 + 0.5 * sin(elapsed * 2.4 + seed_f * 1.7)))
		var is_gold: bool = (mote_i % 3 != 0) if dream_stage != 1 else (mote_i % 3 == 0)
		var mcol: Color = Color(0.96, 0.82, 0.52, ma) if is_gold else Color(0.64, 0.80, 0.96, ma)
		var rad: float = 1.4 + fposmod(seed_f * 0.7, 1.6)
		canvas.draw_circle(Vector2(mx, my), rad * 2.4, Color(mcol.r, mcol.g, mcol.b, ma * 0.24))
		canvas.draw_circle(Vector2(mx, my), rad, mcol)

	# 3) 电影感半透明深靛黑信箱上下条（严格位于 y=44..62 与 y=520..540，绝不挡 HUD 与对话框）
	canvas.draw_rect(Rect2(0.0, 44.0, 960.0, 18.0), Color(0.025, 0.035, 0.08, 0.88))
	canvas.draw_line(Vector2(0.0, 62.0), Vector2(960.0, 62.0), Color(0.76, 0.68, 0.52, 0.34), 1.0)
	canvas.draw_rect(Rect2(0.0, 520.0, 960.0, 20.0), Color(0.025, 0.035, 0.08, 0.88))
	canvas.draw_line(Vector2(0.0, 520.0), Vector2(960.0, 520.0), Color(0.76, 0.68, 0.52, 0.34), 1.0)

	# 4) 非阻塞悬浮梦境标题带（y=66..96，进入每一幕梦境自动淡入淡出）
	if title_timer > 0.0 and flashback.is_empty():
		var total_dur: float = 2.6
		var age: float = total_dur - title_timer
		var alpha_in: float = clampf(age / 0.35, 0.0, 1.0)
		var alpha_out: float = clampf(title_timer / 0.65, 0.0, 1.0)
		var a: float = minf(alpha_in, alpha_out)
		var main_title: String = "梦境一 · 三十年前的教室"
		var sub_title: String = "那时掌声很响，他以为门一直在开着"
		if title_stage == 1:
			main_title = "梦境二 · 窄巷、白炽灯与邮筒"
			sub_title = "回家的灯亮着，寄不出的通知折进了木箱"
		elif title_stage >= 2:
			main_title = "梦境三 · 白昼签字，入夜撕表"
			sub_title = "同一张柜台，被时间撕成两半"

		var ribbon := Rect2(238.0, 65.0, 484.0, 32.0)
		canvas.draw_rect(ribbon, Color(0.04, 0.06, 0.13, 0.82 * a))
		canvas.draw_line(Vector2(ribbon.position.x + 24.0, ribbon.position.y), Vector2(ribbon.end.x - 24.0, ribbon.position.y), Color(GOLD.r, GOLD.g, GOLD.b, 0.58 * a), 1.0)
		canvas.draw_line(Vector2(ribbon.position.x + 24.0, ribbon.end.y), Vector2(ribbon.end.x - 24.0, ribbon.end.y), Color(0.62, 0.76, 0.92, 0.44 * a), 1.0)
		# 左右菱形微饰点
		for end_x in [ribbon.position.x + 14.0, ribbon.end.x - 14.0]:
			var cy_d: float = ribbon.position.y + 16.0
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(end_x, cy_d - 4.0), Vector2(end_x + 4.0, cy_d),
				Vector2(end_x, cy_d + 4.0), Vector2(end_x - 4.0, cy_d),
			]), Color(GOLD.r, GOLD.g, GOLD.b, 0.65 * a))

		var mw: float = font.get_string_size(main_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var sw: float = font.get_string_size(sub_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		canvas.draw_string(font, Vector2(480.0 - mw * 0.5, 79.0), main_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(GOLD.r, GOLD.g, GOLD.b, 0.96 * a))
		canvas.draw_string(font, Vector2(480.0 - sw * 0.5, 93.0), sub_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.89, 0.95, 0.90 * a))


# ------------------------------------------------------------------ Area 7: 陈守业的梦 (A04 第一人称三幕梦境)
static func draw_area_7_dream(canvas: CanvasItem, font: Font, dream_stage: int, elapsed: float, visited: Dictionary, state: Dictionary = {}) -> void:
	var flashback: String = str(state.get("flashback", ""))
	var bang_ripple_t: float = clampf(float(state.get("bang_ripple_t", 1.0)), 0.0, 1.0)
	var mailbox_fold_t: float = clampf(float(state.get("mailbox_fold_t", 0.0)), 0.0, 1.0)

	var island_col: Color = Color("#212734") if dream_stage == 0 else (Color("#121926") if dream_stage == 1 else Color("#1c1c24"))
	_draw_dream_island_void(canvas, island_col, elapsed)

	match dream_stage:
		0:
			# 梦境一：三十年前 · 教室（记忆孤岛柔光地板 + 四周起哄同学 + 漂浮耳语回声）
			for fl_y in range(218, 482, 34):
				canvas.draw_line(Vector2(92.0, float(fl_y)), Vector2(868.0, float(fl_y)), Color(0.32, 0.28, 0.24, 0.22), 1.2)
			# 教室老黑板（位于标题带下方 y=102..156，零重叠）
			canvas.draw_rect(Rect2(276, 102, 408, 54), Color("#203b2f"))
			canvas.draw_rect(Rect2(276, 102, 408, 54), Color("#6e523a"), false, 2.6)
			# 粉笔五线谱淡痕
			for st_y in [116.0, 122.0, 128.0, 134.0]:
				canvas.draw_line(Vector2(298.0, st_y), Vector2(382.0, st_y), Color(PAPER, 0.22), 1.0)
				canvas.draw_line(Vector2(578.0, st_y), Vector2(662.0, st_y), Color(PAPER, 0.22), 1.0)
			canvas.draw_string(font, Vector2(416, 136), "三十年前 · 教室", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PAPER)

			# 三张木课桌（中间为二十岁陈守业的课桌）
			for col in 3:
				var desk_r := Rect2(204.0 + float(col) * 204.0, 260.0, 124.0, 56.0)
				canvas.draw_rect(desk_r, Color("#6b513c") if col != 1 else Color("#7d5d43"))
				canvas.draw_rect(desk_r, GOLD_DIM if col == 1 else INK, false, 1.4)
			# 中央课桌微暖聚光 + 桌面歌本
			canvas.draw_circle(Vector2(470.0, 288.0), 86.0, Color(0.95, 0.78, 0.48, 0.09))
			canvas.draw_rect(Rect2(444, 274, 48, 28), Color("#ebe0c8"))
			canvas.draw_rect(Rect2(444, 274, 48, 28), INK, false, 1.0)
			canvas.draw_line(Vector2(468, 274), Vector2(468, 302), Color(INK, 0.45), 1.0)

			# 拍桌声波扩散环（触发 desk / jacket / 入梦时由内向外轻柔荡开）
			if bang_ripple_t < 0.99:
				for rp_i in 3:
					var rt: float = clampf(bang_ripple_t * 1.35 - float(rp_i) * 0.16, 0.0, 1.0)
					if rt > 0.01 and rt < 1.0:
						var rad_r: float = lerpf(16.0, 126.0, rt)
						var ra: float = (1.0 - rt) * (0.58 - float(rp_i) * 0.12)
						canvas.draw_arc(Vector2(470.0, 288.0), rad_r, 0.0, TAU, 36, Color(GOLD.r, GOLD.g, GOLD.b, ra), 2.0 - rt * 0.9, true)

			# 4 位围拢在中央课桌四周起哄拍手的同学剪影 + 右侧蓝夹克同学
			_draw_dream_classmate_silhouette(canvas, Vector2(368.0, 294.0), 1.0, elapsed, 0.2, Color("#3f4959"))
			_draw_dream_classmate_silhouette(canvas, Vector2(452.0, 246.0), 0.4, elapsed, 1.4, Color("#494c57"))
			_draw_dream_classmate_silhouette(canvas, Vector2(564.0, 292.0), -1.0, elapsed, 2.5, Color("#4e4d42"))
			_draw_dream_classmate_silhouette(canvas, Vector2(716.0, 326.0), -1.0, elapsed, 3.6, Color("#3b4454"))
			draw_npc(canvas, font, Vector2(640.0, 318.0), "拍肩的蓝夹克同学", Color("#3b6485"), Color("#232528"), {
				"height": 90.0,
				"highlight": not visited.has("jacket"),
				"clap_arm": true,
				"bob": sin(elapsed * 4.4) * 1.5,
				"tag_offset": Vector2(0.0, -2.0),
			})

			# 教室半空缓缓浮动的半透明耳语记忆回声（避开黑板、角色与标签）
			_draw_dream_whisper(canvas, font, Vector2(168.0, 182.0), "唱一个呗！", elapsed, 0.0, Color("#f2d594"))
			_draw_dream_whisper(canvas, font, Vector2(772.0, 174.0), "将来上电视了可别忘了我们！", elapsed, 1.5, Color("#b5d1eb"))
			_draw_dream_whisper(canvas, font, Vector2(166.0, 236.0), "唱得真好", elapsed, 3.1, Color("#e8d9b8"))
			_draw_dream_whisper(canvas, font, Vector2(774.0, 228.0), "考上文工团了吧？", elapsed, 4.4, Color("#f2d594"))

			# 桌下磨破口的胶鞋 + 柔和暖聚光晕
			var shoe_c := Vector2(331.0, 386.0)
			var shoe_pulse: float = 0.14 + 0.04 * sin(elapsed * 2.6)
			canvas.draw_circle(shoe_c, 42.0, Color(0.96, 0.80, 0.48, shoe_pulse * 0.65))
			canvas.draw_circle(shoe_c, 26.0, Color(0.98, 0.84, 0.54, shoe_pulse))
			canvas.draw_arc(shoe_c, 28.0 + sin(elapsed * 2.6) * 2.0, 0.0, TAU, 24, Color(GOLD, 0.34), 1.1, true)
			canvas.draw_rect(Rect2(304, 376, 24, 22), Color("#464e52"))
			canvas.draw_rect(Rect2(334, 376, 24, 22), Color("#464e52"))
			canvas.draw_rect(Rect2(304, 376, 24, 22), INK, false, 1.3)
			canvas.draw_rect(Rect2(334, 376, 24, 22), INK, false, 1.3)
			# 鞋头磨破的开口与黑笔涂痕
			canvas.draw_line(Vector2(308, 394), Vector2(322, 392), Color("#d4c9b2"), 2.0)
			canvas.draw_line(Vector2(338, 393), Vector2(352, 394), Color("#15191d"), 2.2)

			label_pill(canvas, font, Vector2(331, 354), "磨破口的胶鞋", GOLD if not visited.has("shoes") else PAPER, 11)
			label_pill(canvas, font, Vector2(468, 336), "被拍响的课桌", GOLD if not visited.has("desk") else PAPER, 10)
			label_pill(canvas, font, Vector2(786, 434), "跑进窄巷 →", GOLD, 12)

		1:
			# 梦境二：深夜蓝窄巷、频闪白炽路灯、湿石板暖椭圆与邮筒
			canvas.draw_rect(Rect2(118, 86, 228, 370), Color("#1e2533"))
			canvas.draw_rect(Rect2(620, 86, 228, 370), Color("#1e2533"))
			canvas.draw_rect(Rect2(118, 86, 228, 370), Color("#0c111b"), false, 1.5)
			canvas.draw_rect(Rect2(620, 86, 228, 370), Color("#0c111b"), false, 1.5)
			# 窄巷湿润青石反光纹
			for st_y in range(286, 476, 28):
				canvas.draw_line(Vector2(354.0, float(st_y)), Vector2(612.0, float(st_y)), Color(0.24, 0.34, 0.48, 0.24), 1.3)

			# 真实频闪白炽路灯 + 地面温暖椭圆光池
			var cycle: float = fposmod(elapsed, 3.6)
			var lamp_on: bool = cycle > 0.72 and (cycle < 2.82 or fposmod(elapsed * 8.5, 1.0) > 0.48)
			canvas.draw_line(Vector2(480, 68), Vector2(480, 122), Color("#4f5866"), 3.0)
			canvas.draw_circle(Vector2(480, 128), 11.5, Color("#fae09b") if lamp_on else Color("#363e4a"))
			if lamp_on:
				var cone := PackedVector2Array([
					Vector2(464, 134), Vector2(496, 134),
					Vector2(616, 394), Vector2(344, 394),
				])
				canvas.draw_colored_polygon(cone, Color(0.96, 0.79, 0.44, 0.13))
				canvas.draw_circle(Vector2(480, 132), 36.0, Color(0.98, 0.84, 0.50, 0.18))
				# 湿石板上的温暖白炽椭圆光池 + 路灯照出瘦长歪斜的人影
				canvas.draw_set_transform(Vector2(480.0, 386.0), 0.0, Vector2(1.0, 0.34))
				canvas.draw_circle(Vector2.ZERO, 136.0, Color(0.96, 0.78, 0.44, 0.18))
				canvas.draw_circle(Vector2.ZERO, 78.0, Color(0.98, 0.85, 0.56, 0.20))
				canvas.draw_set_transform(Vector2.ZERO)
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(472, 396), Vector2(488, 396),
					Vector2(422, 434), Vector2(404, 426),
				]), Color(0.05, 0.07, 0.11, 0.45))

			# 墙根黑菜叶与湿碎红砖块
			canvas.draw_rect(Rect2(264, 372, 12, 8), Color("#59322c"))
			canvas.draw_rect(Rect2(278, 378, 10, 7), Color("#4a2924"))
			canvas.draw_circle(Vector2(296, 368), 18.0, Color("#1f3023"))
			canvas.draw_circle(Vector2(314, 376), 13.0, Color("#152217"))
			canvas.draw_line(Vector2(288, 364), Vector2(308, 374), Color("#3d5740"), 1.3)

			# 绿漆邮筒
			canvas.draw_rect(Rect2(548, 234, 46, 110), Color("#2f6347"))
			canvas.draw_rect(Rect2(544, 224, 54, 18), Color("#254f38"))
			canvas.draw_rect(Rect2(556, 260, 30, 8), Color("#11171b"))
			canvas.draw_rect(Rect2(548, 234, 46, 110), INK, false, 1.4)

			# 右侧巷口暗影中的旧木箱剪影（上方压着沉重纸箱，三折通知压锁其下）
			var trunk := Rect2(726, 336, 76, 46)
			canvas.draw_rect(trunk, Color(0.24, 0.19, 0.15, 0.82))
			canvas.draw_rect(Rect2(726, 336, 76, 14), Color(0.32, 0.24, 0.18, 0.84))
			canvas.draw_rect(trunk, Color(GOLD_DIM, 0.50), false, 1.3)
			canvas.draw_rect(Rect2(759, 346, 10, 9), Color(GOLD_DIM, 0.72))
			canvas.draw_rect(Rect2(750, 323, 36, 13), Color("#6b5944"))
			canvas.draw_rect(Rect2(750, 323, 36, 13), Color("#362b20"), false, 1.0)
			canvas.draw_line(Vector2(768, 323), Vector2(768, 336), Color("#8c7a5f"), 1.2)
			if visited.has("mailbox") and flashback != "mailbox":
				# 已折好的三折白色通知悄然落向木箱旁
				canvas.draw_rect(Rect2(730, 326, 18, 9), Color("#f2ead8"))
				canvas.draw_rect(Rect2(730, 326, 18, 9), Color("#7d694c"), false, 1.0)
			var corr_t: float = clampf(float(state.get("corridor_t", 0.0)), 0.0, 1.0)
			if corr_t > 0.02:
				canvas.draw_rect(Rect2(96, 86, 46, 280), Color(0.08, 0.11, 0.16, 0.58 * corr_t))
				canvas.draw_line(Vector2(142, 182), Vector2(124, 212), Color(0.75, 0.65, 0.45, 0.75 * corr_t), 2.5)
			label_pill(canvas, font, Vector2(764, 314), "回家锁进木箱", Color("#b8aa90"), 10)

			var has_inset: bool = flashback == "cabbage" or flashback == "mailbox"
			var mailbox_label_pos := Vector2(724.0, 272.0) if has_inset else Vector2(571.0, 210.0)
			label_pill(canvas, font, Vector2(218, 340), "墙根黑菜叶 · 母亲的手", GOLD if not visited.has("cabbage") else PAPER, 11)
			label_pill(canvas, font, mailbox_label_pos, "绿漆邮筒 · 复试通知", GOLD if not visited.has("mailbox") else PAPER, 11)
			label_pill(canvas, font, Vector2(786, 434), "多年之后 →", GOLD, 12)

			# 宽幅深情暖棕褐回忆画中画（y=72..246，绝不遮挡底部对话框）
			if flashback == "cabbage":
				canvas.draw_rect(Rect2(0, 62, 960, 458), Color(0.03, 0.04, 0.08, 0.56))
				var pip := Rect2(204.0, 72.0, 552.0, 174.0)
				canvas.draw_rect(Rect2(pip.position - Vector2(6, 5), pip.size + Vector2(12, 10)), Color(0.95, 0.74, 0.42, 0.20))
				canvas.draw_rect(pip, Color("#1d1510", 0.97))
				canvas.draw_rect(Rect2(pip.position + Vector2(5, 5), pip.size - Vector2(10, 10)), Color("#2b2017", 0.96))
				canvas.draw_rect(pip, GOLD, false, 1.6)
				# 顶部吊灯白炽灯锥
				canvas.draw_line(Vector2(480.0, 72.0), Vector2(480.0, 90.0), Color("#59493a"), 2.0)
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(468.0, 90.0), Vector2(492.0, 90.0), Vector2(486.0, 84.0), Vector2(474.0, 84.0),
				]), Color("#7d674d"))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(462.0, 92.0), Vector2(498.0, 92.0),
					Vector2(664.0, 224.0), Vector2(296.0, 224.0),
				]), Color(0.98, 0.80, 0.46, 0.16))
				canvas.draw_circle(Vector2(480.0, 95.0), 7.0, Color("#fae2a4"))
				canvas.draw_circle(Vector2(480.0, 95.0), 22.0, Color(0.98, 0.84, 0.50, 0.22))

				# 左侧搪瓷盆与深绿带露的新鲜菜叶
				canvas.draw_set_transform(Vector2(364.0, 198.0), 0.0, Vector2(1.0, 0.42))
				canvas.draw_circle(Vector2.ZERO, 94.0, Color("#3a322a"))
				canvas.draw_circle(Vector2.ZERO, 86.0, Color("#242b29"))
				canvas.draw_set_transform(Vector2.ZERO)
				var leaf_circles: Array[Array] = [
					[Vector2(318.0, 184.0), 26.0, Color("#1b3320")],
					[Vector2(354.0, 178.0), 30.0, Color("#234227")],
					[Vector2(394.0, 186.0), 25.0, Color("#294d2c")],
					[Vector2(342.0, 198.0), 24.0, Color("#172b1b")],
					[Vector2(382.0, 198.0), 22.0, Color("#1f3b22")],
				]
				for lc_v in leaf_circles:
					var lc: Array = lc_v as Array
					canvas.draw_circle(lc[0] as Vector2, float(lc[1]), lc[2] as Color)
				canvas.draw_line(Vector2(304.0, 180.0), Vector2(368.0, 192.0), Color("#4e7a4e"), 1.6, true)
				canvas.draw_line(Vector2(348.0, 168.0), Vector2(404.0, 188.0), Color("#5c8a58"), 1.4, true)
				canvas.draw_circle(Vector2(358.0, 182.0), 2.2, Color("#d4e6db", 0.62))
				canvas.draw_circle(Vector2(388.0, 178.0), 1.8, Color("#d4e6db", 0.55))

				# 右侧特写：母亲洗菜饱经风霜的双手与指节冻裂红口
				var palm_r := Vector2(582.0, 162.0)
				canvas.draw_line(Vector2(738.0, 148.0), palm_r + Vector2(18.0, 2.0), Color("#4a3a30"), 26.0, true) # 挽起的旧棉袖口
				canvas.draw_circle(palm_r, 22.0, Color("#c7976f"))
				canvas.draw_circle(palm_r + Vector2(-10.0, 14.0), 14.0, Color("#bd8c64"))
				var m_fingers: Array[Array] = [
					[palm_r + Vector2(-12.0, -14.0), Vector2(486.0, 140.0)],
					[palm_r + Vector2(-14.0, -5.0), Vector2(468.0, 154.0)],
					[palm_r + Vector2(-14.0, 4.0), Vector2(474.0, 169.0)],
					[palm_r + Vector2(-10.0, 13.0), Vector2(492.0, 182.0)],
					[palm_r + Vector2(-6.0, 19.0), Vector2(526.0, 196.0)],
				]
				for fi in m_fingers.size():
					var fpair: Array = m_fingers[fi] as Array
					var f_root: Vector2 = fpair[0] as Vector2
					var f_tip: Vector2 = fpair[1] as Vector2
					canvas.draw_line(f_root, f_tip, Color("#cfa076"), 8.0, true)
					canvas.draw_line(f_root, f_tip, Color("#6b4933"), 1.2, true)
					# 指节冻红微肿与细小血口裂纹
					var kn1: Vector2 = f_root.lerp(f_tip, 0.44)
					var kn2: Vector2 = f_root.lerp(f_tip, 0.76)
					canvas.draw_circle(kn1, 4.2, Color(0.80, 0.34, 0.28, 0.32))
					canvas.draw_circle(kn2, 3.8, Color(0.82, 0.32, 0.26, 0.38))
					canvas.draw_line(kn1 + Vector2(-2.2, -2.6), kn1 + Vector2(2.6, 2.2), Color("#c93c32"), 1.7, true)
					canvas.draw_line(kn2 + Vector2(-1.8, -2.2), kn2 + Vector2(2.4, 1.8), Color("#b8332a"), 1.5, true)
				# 底部暖褐说明条
				canvas.draw_rect(Rect2(pip.position.x + 8.0, pip.end.y - 26.0, pip.size.x - 16.0, 20.0), Color(0.08, 0.06, 0.05, 0.78))
				var cap_txt: String = "白炽灯下 · 母亲洗菜冻裂的红手"
				var cap_w: float = font.get_string_size(cap_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				canvas.draw_string(font, Vector2(480.0 - cap_w * 0.5, pip.end.y - 12.0), cap_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

			# 邮筒三折通知动画画中画（mailbox_fold_t 0 -> 1 平滑折成三折滑向暗影木箱）
			elif flashback == "mailbox":
				canvas.draw_rect(Rect2(0, 62, 960, 458), Color(0.03, 0.04, 0.08, 0.54))
				var mbox := Rect2(226.0, 74.0, 508.0, 174.0)
				canvas.draw_rect(Rect2(mbox.position - Vector2(5, 4), mbox.size + Vector2(10, 8)), Color(0.62, 0.76, 0.92, 0.16))
				canvas.draw_rect(mbox, Color("#141a26", 0.97))
				canvas.draw_rect(mbox, Color("#9ec0db"), false, 1.6)

				# 右侧暗影木箱（等待收起折好的通知）
				var t_box := Rect2(598.0, 146.0, 106.0, 64.0)
				var slide_p: float = clampf((mailbox_fold_t - 0.64) / 0.36, 0.0, 1.0)
				var lid_open: float = sin(slide_p * PI) * 14.0
				canvas.draw_rect(t_box, Color("#33271e"))
				canvas.draw_rect(Rect2(t_box.position.x, t_box.position.y - lid_open, t_box.size.x, 16.0), Color("#463528"))
				canvas.draw_rect(t_box, Color(GOLD_DIM, 0.65), false, 1.4)
				canvas.draw_rect(Rect2(644.0, 160.0, 14.0, 12.0), GOLD_DIM)
				canvas.draw_string(font, Vector2(616.0, 224.0), "旧木箱 · 锁起", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#c7b89c"))

				# 纸张折叠过程：0.0..0.64 上下两折依次合拢成三层；0.64..1.0 沿柔弧滑向木箱
				var fold_p: float = clampf(mailbox_fold_t / 0.64, 0.0, 1.0)
				var fold_ease: float = fold_p * fold_p * (3.0 - 2.0 * fold_p)
				var slide_ease: float = slide_p * slide_p * (3.0 - 2.0 * slide_p)
				var paper_cx: float = lerpf(396.0, 648.0, slide_ease)
				var paper_cy: float = lerpf(154.0, 164.0, slide_ease) - sin(slide_ease * PI) * 26.0
				var pw: float = lerpf(214.0, 74.0, slide_ease)
				var mid_h: float = lerpf(36.0, 22.0, slide_ease)
				var flap_h: float = mid_h * (1.0 - fold_ease * 0.88)

				# 纸张中段（始终可见）
				var mid_rect := Rect2(paper_cx - pw * 0.5, paper_cy - mid_h * 0.5, pw, mid_h)
				canvas.draw_rect(mid_rect, Color("#f2ead8"))
				canvas.draw_rect(mid_rect, Color("#7a6850"), false, 1.2)
				# 上折翼与下折翼（带折痕暗影向中段收拢）
				if flap_h > 2.5:
					var top_rect := Rect2(mid_rect.position.x, mid_rect.position.y - flap_h, pw, flap_h)
					var bot_rect := Rect2(mid_rect.position.x, mid_rect.end.y, pw, flap_h)
					var shade_top: float = 0.94 - fold_ease * 0.16
					canvas.draw_rect(top_rect, Color(0.95 * shade_top, 0.91 * shade_top, 0.84 * shade_top))
					canvas.draw_rect(top_rect, Color("#7a6850"), false, 1.1)
					canvas.draw_rect(bot_rect, Color(0.93 * shade_top, 0.89 * shade_top, 0.82 * shade_top))
					canvas.draw_rect(bot_rect, Color("#7a6850"), false, 1.1)
				# 三层厚度折边线（折拢后清晰显现三折层次）
				if fold_ease > 0.35:
					var layer_a: float = clampf((fold_ease - 0.35) / 0.4, 0.0, 1.0)
					canvas.draw_line(Vector2(mid_rect.position.x + 3.0, mid_rect.position.y + 3.0), Vector2(mid_rect.end.x - 3.0, mid_rect.position.y + 3.0), Color(0.55, 0.45, 0.32, 0.72 * layer_a), 1.3)
					canvas.draw_line(Vector2(mid_rect.position.x + 3.0, mid_rect.end.y - 3.0), Vector2(mid_rect.end.x - 3.0, mid_rect.end.y - 3.0), Color(0.55, 0.45, 0.32, 0.72 * layer_a), 1.3)
				# 展开阶段显示通知抬头与红章
				if slide_ease < 0.35:
					var txt_a: float = clampf(1.0 - fold_ease * 1.15, 0.0, 1.0)
					if txt_a > 0.05:
						canvas.draw_string(font, Vector2(mid_rect.position.x + 42.0, mid_rect.position.y - flap_h * 0.35 + 4.0), "市文工团复试通知", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK.r, INK.g, INK.b, txt_a))
						canvas.draw_circle(Vector2(mid_rect.end.x - 28.0, mid_rect.end.y + flap_h * 0.45), 8.0 * (1.0 - fold_ease * 0.6), Color(RED.r, RED.g, RED.b, 0.68 * txt_a))
					canvas.draw_string(font, Vector2(mid_rect.position.x + 32.0, paper_cy + 4.0), "受邀人：陈守业（三折折痕）", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(INK.r, INK.g, INK.b, clampf(1.0 - slide_ease * 2.5, 0.0, 1.0)))

				# 折纸轨迹微光虚弧
				if slide_ease > 0.02:
					canvas.draw_arc(Vector2(522.0, 180.0), 124.0, PI * 1.14, PI * 1.86, 18, Color(GOLD, 0.34 * slide_ease), 1.3, true)

				canvas.draw_rect(Rect2(mbox.position.x + 8.0, mbox.end.y - 26.0, mbox.size.x - 16.0, 20.0), Color(0.06, 0.08, 0.14, 0.80))
				var mcap: String = "市文工团复试通知 · 折成三折收进木箱"
				var mcap_w: float = font.get_string_size(mcap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				canvas.draw_string(font, Vector2(480.0 - mcap_w * 0.5, mbox.end.y - 12.0), mcap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

		_:
			# 梦境三：全房左右双时空分裂记忆走廊（左：白昼签字送行 | 中：时空裂隙 | 右：深夜换弦撕表）
			# 左半室（白昼暖阳 x=78..479）
			canvas.draw_rect(Rect2(78, 68, 401, 420), Color("#3b2f23"))
			canvas.draw_rect(Rect2(78, 68, 401, 180), Color("#63503c", 0.55))
			# 斜洒的午后日光柱
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(92, 68), Vector2(286, 68), Vector2(448, 488), Vector2(180, 488),
			]), Color(1.0, 0.85, 0.52, 0.14))
			canvas.draw_circle(Vector2(142, 112), 54.0, Color(1.0, 0.88, 0.58, 0.14))

			# 右半室（深夜冷蓝暗影 x=481..882）
			canvas.draw_rect(Rect2(481, 68, 401, 420), Color("#101929"))
			canvas.draw_rect(Rect2(481, 68, 401, 180), Color("#162338", 0.72))
			# 右上微弱寒月光窗影
			canvas.draw_rect(Rect2(786, 94, 58, 68), Color("#253b59", 0.65))
			canvas.draw_arc(Vector2(815, 118), 10.0, PI * 0.25, PI * 1.65, 12, Color("#cde2f5", 0.78), 2.2, true)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(786, 162), Vector2(844, 162), Vector2(760, 310), Vector2(656, 310),
			]), Color(0.52, 0.72, 0.94, 0.08))

			# 贯穿左右两个时空的同一张木质小卖部柜台
			# 左半柜台（日照暖木）
			canvas.draw_rect(Rect2(198, 206, 281, 68), Color("#7a583d"))
			canvas.draw_rect(Rect2(204, 200, 275, 54), Color("#9c7453"))
			canvas.draw_rect(Rect2(198, 206, 281, 68), INK, false, 1.5)
			# 右半柜台（深夜冷木）
			canvas.draw_rect(Rect2(481, 206, 283, 68), Color("#363d4a"))
			canvas.draw_rect(Rect2(481, 200, 277, 54), Color("#464d5c"))
			canvas.draw_rect(Rect2(481, 206, 283, 68), Color("#0d131d"), false, 1.5)

			# 左半主题视觉：工整签下「陈守业」的暖阳报名表卡片（带金光辉映）
			var sign_card := Rect2(316.0, 126.0, 134.0, 70.0)
			canvas.draw_circle(Vector2(383.0, 162.0), 66.0, Color(1.0, 0.84, 0.46, 0.16 + 0.04 * sin(elapsed * 2.4)))
			canvas.draw_rect(Rect2(sign_card.position - Vector2(3, 3), sign_card.size + Vector2(6, 6)), Color(GOLD, 0.26))
			canvas.draw_rect(sign_card, Color("#f5ebd6"))
			canvas.draw_rect(sign_card, Color("#997a49"), false, 1.4)
			canvas.draw_string(font, Vector2(326.0, 144.0), "家长同意意见：同意", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#5c4a36"))
			canvas.draw_line(Vector2(326.0, 150.0), Vector2(440.0, 150.0), Color("#b39b74"), 1.0)
			canvas.draw_string(font, Vector2(326.0, 166.0), "签名：", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#5c4a36"))
			canvas.draw_string(font, Vector2(362.0, 182.0), "陈守业", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
			# 柜台上压着的整张报名表、零钱路费、白昼旧账本 + 角落小筐橘子
			canvas.draw_rect(Rect2(214, 206, 30, 22), Color("#ede3cc"))
			canvas.draw_rect(Rect2(214, 206, 30, 22), INK, false, 1.0)
			canvas.draw_line(Vector2(229, 206), Vector2(229, 228), Color("#807361"), 1.0)
			canvas.draw_rect(Rect2(342, 214, 54, 30), Color("#f5ebd6"))
			canvas.draw_rect(Rect2(342, 214, 54, 30), GOLD, false, 1.2)
			canvas.draw_rect(Rect2(252, 216, 40, 22), Color("#5c8566")) # 塞给小满的路费纸币
			canvas.draw_rect(Rect2(252, 216, 40, 22), INK, false, 1.0)
			# 右侧角落黑夜电视雪花光晕与柜台底旧报纸盖住的撕碎白纸角
			var tv_rect := Rect2(780, 214, 54, 38)
			canvas.draw_rect(tv_rect, Color("#1f2630"))
			canvas.draw_rect(Rect2(786, 220, 42, 26), Color(0.58, 0.78, 0.96, 0.24 + 0.08 * sin(elapsed * 9.0)))
			canvas.draw_rect(tv_rect, Color("#0d131d"), false, 1.4)
			canvas.draw_rect(Rect2(604, 260, 44, 10), Color("#cfc9bc"))
			canvas.draw_rect(Rect2(616, 263, 38, 10), Color("#6c7682"))
			canvas.draw_rect(Rect2(616, 263, 38, 10), Color("#262f3b"), false, 1.0)

			# 右半主题视觉 1：单盏暖台灯照亮新换的第三根吉他弦 + 「弦换了，这副好。」纸条
			canvas.draw_circle(Vector2(546.0, 220.0), 78.0, Color(0.98, 0.80, 0.44, 0.17))
			canvas.draw_circle(Vector2(546.0, 222.0), 42.0, Color(0.98, 0.86, 0.56, 0.22))
			canvas.draw_line(Vector2(506, 240), Vector2(500, 206), Color("#59626b"), 3.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(492, 206), Vector2(514, 202), Vector2(522, 215), Vector2(488, 217),
			]), Color("#d4ad64"))
			# 吉他琴颈与发亮的第 3 弦
			canvas.draw_line(Vector2(548, 204), Vector2(598, 248), Color("#593720"), 10.0)
			canvas.draw_line(Vector2(545, 207), Vector2(595, 251), Color(PAPER, 0.35), 1.0)
			canvas.draw_line(Vector2(548, 204), Vector2(598, 248), Color(GOLD, 0.96), 1.8)
			canvas.draw_line(Vector2(551, 201), Vector2(601, 245), Color(PAPER, 0.35), 1.0)
			# 「弦换了，这副好。」字条
			var note_r := Rect2(500, 148, 108, 38)
			canvas.draw_rect(note_r, Color("#f2e6ce"))
			canvas.draw_rect(note_r, GOLD_DIM, false, 1.2)
			canvas.draw_string(font, Vector2(508, 165), "弦换了，这副好。", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
			canvas.draw_line(Vector2(508, 174), Vector2(598, 174), Color(INK, 0.28), 1.0)

			# 右半主题视觉 2：四片锯齿撕碎报名表在零重力梦境中缓缓悬浮于深夜柜台上方
			var float_shards: Array[Array] = [
				[Vector2(636.0, 142.0), "报名表", 0.0],
				[Vector2(706.0, 134.0), "陈小满", 1.3],
				[Vector2(648.0, 192.0), "出城记", 2.5],
				[Vector2(716.0, 186.0), "陈守业", 3.9],
			]
			for sh_i in float_shards.size():
				var sh_info: Array = float_shards[sh_i] as Array
				var base_p: Vector2 = sh_info[0] as Vector2
				var sh_txt: String = str(sh_info[1])
				var ph: float = float(sh_info[2])
				var dy_f: float = sin(elapsed * 1.45 + ph) * 6.5
				var dx_f: float = cos(elapsed * 1.05 + ph) * 3.5
				var tilt: float = sin(elapsed * 1.1 + ph) * 2.2
				var p0 := base_p + Vector2(dx_f, dy_f)
				var spoly := PackedVector2Array([
					p0 + Vector2(0.0, tilt),
					p0 + Vector2(44.0, -3.0 - tilt),
					p0 + Vector2(49.0, 12.0),
					p0 + Vector2(41.0, 25.0 + tilt),
					p0 + Vector2(24.0, 21.0),
					p0 + Vector2(12.0, 27.0 - tilt),
					p0 + Vector2(-3.0, 14.0),
				])
				canvas.draw_circle(p0 + Vector2(22.0, 13.0), 28.0, Color(0.56, 0.76, 0.96, 0.10))
				canvas.draw_colored_polygon(spoly, Color("#eae2d0"))
				canvas.draw_polyline(spoly, Color("#6b87a3"), 1.2, true)
				canvas.draw_string(font, p0 + Vector2(6.0, 16.0), sh_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)

			# 中央时空裂隙光缝（金光→冰蓝渐变 + 垂直飘散裂隙星火）
			canvas.draw_rect(Rect2(462.0, 68.0, 18.0, 420.0), Color(0.96, 0.78, 0.44, 0.14))
			canvas.draw_rect(Rect2(480.0, 68.0, 18.0, 420.0), Color(0.54, 0.78, 0.98, 0.16))
			var seam_pts := PackedVector2Array()
			for s_seg in 22:
				var sy_s: float = lerpf(68.0, 488.0, float(s_seg) / 21.0)
				var sx_s: float = 480.0 + sin(elapsed * 2.8 + float(s_seg) * 0.55) * 2.2
				seam_pts.append(Vector2(sx_s, sy_s))
			canvas.draw_polyline(seam_pts, Color(0.95, 0.91, 0.82, 0.68), 2.4, true)
			canvas.draw_polyline(seam_pts, Color(0.74, 0.90, 1.0, 0.88), 1.1, true)
			for rk_i in 12:
				var rkt: float = fposmod(elapsed * 0.16 + float(rk_i) * 0.085, 1.0)
				var rky: float = lerpf(476.0, 78.0, rkt)
				var rkx: float = 480.0 + sin(elapsed * 3.1 + float(rk_i) * 1.4) * 9.0
				var rka: float = sin(rkt * PI) * 0.78
				var rk_col: Color = Color(0.98, 0.84, 0.50, rka) if rk_i % 2 == 0 else Color(0.64, 0.86, 1.0, rka)
				canvas.draw_circle(Vector2(rkx, rky), 1.9, rk_col)

			# 左右半区标题徽章（避开顶部标题带 y=65..97）
			label_pill(canvas, font, Vector2(236, 108), "白昼 · 签字送行", GOLD, 11)
			label_pill(canvas, font, Vector2(700, 108), "深夜 · 换弦撕表", Color("#a8d0f0"), 11)

			# 左侧背琴出门的小满（带暖阳门影与兜里路费微光）
			canvas.draw_circle(Vector2(266.0, 326.0), 48.0, Color(0.98, 0.82, 0.48, 0.12))
			draw_npc(canvas, font, Vector2(266.0, 356.0), "背琴出门的小满（塞路费）", Color("#8c4e43"), Color("#242226"), {
				"guitar": true, "ponytail": true, "height": 88.0, "highlight": not visited.has("fare"),
			})
			label_pill(canvas, font, Vector2(548, 286), "夜里换弦纸条", GOLD if not visited.has("strings") else PAPER, 11)
			label_pill(canvas, font, Vector2(706, 286), "白天签字 · 入夜撕成四片", GOLD if not visited.has("tear_table") else PAPER, 11)
			label_pill(canvas, font, Vector2(784, 434), "梦醒 · 次日清晨 →", GOLD, 12)


# ==============================================================================
# 第一幕叙事画中画特写卡（右上角 328x152，绝不遮挡顶栏与底栏对话）
# ==============================================================================
static func draw_act1_pip(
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
		"mama_hair":
			caption = "灶台灯光下 · 妈妈鬓角的白发"
			accent = Color("#e8b878")
		"bridge_strings":
			caption = "河风里的吉他弦"
			accent = Color("#8ab4cf")
		"station_ledger":
			caption = "2023年08月17日 · 售票登记薄"
			accent = Color("#d99a6c")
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
		"mama_hair":
			_draw_pip_mama_hair(canvas, inner, alpha, elapsed)
		"bridge_strings":
			_draw_pip_bridge_strings(canvas, inner, alpha, elapsed)
		"station_ledger":
			_draw_pip_station_ledger(canvas, font, inner, alpha, open_t, elapsed)


static func _draw_pip_mama_hair(
	canvas: CanvasItem,
	inner: Rect2,
	alpha: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var w: float = inner.size.x
	var h: float = inner.size.y

	# 暖调厨房暗壁与瓷砖细缝
	canvas.draw_rect(inner, Color(0.10, 0.085, 0.075, alpha))
	for ty in [y0 + 30.0, y0 + 60.0, y0 + 90.0]:
		canvas.draw_line(Vector2(x0 + 4.0, ty), Vector2(x0 + w - 4.0, ty), Color(0.24, 0.20, 0.17, 0.35 * alpha), 1.0)
	for tx in [x0 + 62.0, x0 + 124.0, x0 + 186.0, x0 + 248.0]:
		canvas.draw_line(Vector2(tx, y0 + 2.0), Vector2(tx, y0 + 90.0), Color(0.24, 0.20, 0.17, 0.28 * alpha), 1.0)

	# 灶台桌面沿边
	canvas.draw_rect(Rect2(x0, y0 + 92.0, w, h - 92.0), Color(0.18, 0.16, 0.15, alpha))
	canvas.draw_line(Vector2(x0, y0 + 92.0), Vector2(x0 + w, y0 + 92.0), Color(0.45, 0.38, 0.30, 0.65 * alpha), 1.3)

	# 悬垂暖黄白炽灯泡与界内柔光锥（严格限定在 inner 框内不溢出）
	var bulb := Vector2(x0 + 78.0, y0 + 24.0)
	var pulse: float = 0.94 + 0.06 * sin(elapsed * 4.6)
	var lamp_spill := PackedVector2Array([
		Vector2(x0 + 42.0, y0 + 8.0),
		Vector2(x0 + 132.0, y0 + 8.0),
		Vector2(x0 + 236.0, y0 + 108.0),
		Vector2(x0 + 10.0, y0 + 108.0),
	])
	canvas.draw_colored_polygon(lamp_spill, Color(0.98, 0.76, 0.38, 0.11 * pulse * alpha))
	canvas.draw_line(Vector2(bulb.x, y0), bulb + Vector2(0.0, -7.0), Color(0.16, 0.15, 0.14, alpha), 2.0)
	canvas.draw_rect(Rect2(bulb.x - 4.0, bulb.y - 8.0, 8.0, 5.0), Color(0.48, 0.42, 0.30, alpha))
	for gi in 5:
		var r: float = 22.0 - float(gi) * 3.2
		var ga: float = (0.08 + float(gi) * 0.06) * pulse * alpha
		canvas.draw_circle(bulb + Vector2(0.0, 2.0), r, Color(0.98, 0.78, 0.42, ga))
	canvas.draw_circle(bulb + Vector2(0.0, 2.0), 5.8, Color(1.0, 0.91, 0.66, 0.92 * alpha))
	canvas.draw_circle(bulb + Vector2(0.0, 2.5), 2.5, Color(1.0, 0.98, 0.88, alpha))

	# 左下方热锅/水壶边缘与袅袅升起的热气曲线
	var kettle_c := Vector2(x0 + 62.0, y0 + 98.0)
	canvas.draw_rect(Rect2(x0 + 18.0, y0 + 82.0, 88.0, 30.0), Color(0.12, 0.13, 0.14, alpha))
	canvas.draw_rect(Rect2(x0 + 14.0, y0 + 79.0, 96.0, 6.0), Color(0.32, 0.34, 0.36, alpha))
	canvas.draw_arc(kettle_c + Vector2(0.0, -19.0), 22.0, PI * 1.05, PI * 1.95, 14, Color(0.42, 0.44, 0.46, alpha), 3.0, true)
	canvas.draw_circle(kettle_c + Vector2(0.0, -40.0), 3.5, Color(0.64, 0.56, 0.46, alpha))

	for si in 3:
		var sx_base: float = x0 + 36.0 + float(si) * 24.0
		var s_pts := PackedVector2Array()
		for step in 8:
			var ft: float = float(step) / 7.0
			var sy: float = lerpf(y0 + 75.0, y0 + 16.0, ft)
			var sx: float = sx_base + sin(elapsed * 2.4 + float(si) * 1.5 + ft * 4.5) * (4.0 + ft * 4.5)
			s_pts.append(Vector2(sx, sy))
		canvas.draw_polyline(s_pts, Color(0.96, 0.92, 0.84, (0.28 - float(si) * 0.04) * alpha), 1.8, true)

	# 右侧妈妈近景侧影（深灰鬓发、低垂眉眼、衣领）
	var face_anchor := Vector2(x0 + 210.0, y0 + 58.0)
	# 肩颈与暗灰青围裙衣领
	var torso := PackedVector2Array([
		Vector2(x0 + 178.0, y0 + h),
		Vector2(x0 + 194.0, y0 + 82.0),
		Vector2(x0 + 258.0, y0 + 80.0),
		Vector2(x0 + 286.0, y0 + h),
	])
	canvas.draw_colored_polygon(torso, Color(0.28, 0.33, 0.32, alpha))
	canvas.draw_line(Vector2(x0 + 192.0, y0 + 85.0), Vector2(x0 + 224.0, y0 + 106.0), Color(0.56, 0.52, 0.46, 0.72 * alpha), 1.6, true)

	# 颈部与朝左微低头的侧脸轮廓
	var head_profile := PackedVector2Array([
		face_anchor + Vector2(-28.0, -24.0),
		face_anchor + Vector2(-36.0, -6.0),
		face_anchor + Vector2(-42.0, 4.0),   # 鼻尖
		face_anchor + Vector2(-36.0, 9.0),
		face_anchor + Vector2(-35.0, 18.0),  # 下巴
		face_anchor + Vector2(-22.0, 26.0),
		face_anchor + Vector2(6.0, 28.0),
		face_anchor + Vector2(28.0, 12.0),
		face_anchor + Vector2(30.0, -18.0),
		face_anchor + Vector2(6.0, -34.0),
	])
	canvas.draw_colored_polygon(head_profile, Color(0.80, 0.64, 0.51, alpha))
	# 面向灶台灯泡一侧的暖色边缘光
	canvas.draw_polyline(PackedVector2Array([
		face_anchor + Vector2(-28.0, -24.0),
		face_anchor + Vector2(-36.0, -6.0),
		face_anchor + Vector2(-42.0, 4.0),
		face_anchor + Vector2(-35.0, 18.0),
	]), Color(1.0, 0.87, 0.62, 0.78 * alpha), 1.8, true)
	# 低垂的眉眼
	canvas.draw_arc(face_anchor + Vector2(-24.0, -1.0), 5.0, 0.15, PI - 0.15, 8, Color(0.20, 0.17, 0.16, alpha), 1.5, true)

	# 深灰发髻与覆盖鬓角的深灰发丝底块
	var hair_mass := PackedVector2Array([
		face_anchor + Vector2(-28.0, -24.0),
		face_anchor + Vector2(-10.0, -36.0),
		face_anchor + Vector2(18.0, -34.0),
		face_anchor + Vector2(36.0, -16.0),
		face_anchor + Vector2(34.0, 12.0),
		face_anchor + Vector2(14.0, 20.0),
		face_anchor + Vector2(2.0, 8.0),
		face_anchor + Vector2(-8.0, -10.0),
		face_anchor + Vector2(-22.0, -18.0),
	])
	canvas.draw_colored_polygon(hair_mass, Color(0.24, 0.26, 0.29, alpha))
	canvas.draw_circle(face_anchor + Vector2(38.0, 0.0), 13.0, Color(0.21, 0.23, 0.26, alpha))
	canvas.draw_arc(face_anchor + Vector2(38.0, 0.0), 13.0, -PI * 0.6, PI * 0.6, 10, Color(0.45, 0.44, 0.42, 0.45 * alpha), 1.2, true)

	# 鬓角 3 根清晰微闪的银白发丝
	var temple := face_anchor + Vector2(-12.0, -12.0)
	for wi in 3:
		var dy_off: float = float(wi) * 5.2
		var glint: float = 0.78 + 0.22 * sin(elapsed * 3.8 + float(wi) * 1.45)
		var strand := PackedVector2Array([
			temple + Vector2(-4.0, dy_off),
			temple + Vector2(6.0, dy_off + 7.5),
			temple + Vector2(14.0, dy_off + 18.0),
			temple + Vector2(20.0, dy_off + 26.0),
		])
		canvas.draw_polyline(strand, Color(0.95, 0.97, 1.0, glint * alpha), 1.65, true)
		var sparkle_pt: Vector2 = temple + Vector2(6.0 + float(wi) * 2.5, dy_off + 8.0 + float(wi) * 3.0)
		var sp_len: float = 3.2 * glint
		canvas.draw_line(sparkle_pt + Vector2(-sp_len, 0.0), sparkle_pt + Vector2(sp_len, 0.0), Color(1.0, 0.96, 0.84, glint * 0.85 * alpha), 1.0, true)
		canvas.draw_line(sparkle_pt + Vector2(0.0, -sp_len), sparkle_pt + Vector2(0.0, sp_len), Color(1.0, 0.96, 0.84, glint * 0.85 * alpha), 1.0, true)


static func _draw_pip_bridge_strings(
	canvas: CanvasItem,
	inner: Rect2,
	alpha: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var w: float = inner.size.x
	var h: float = inner.size.y

	# 月夜暗河水面底色
	canvas.draw_rect(inner, Color(0.055, 0.09, 0.135, alpha))
	canvas.draw_rect(Rect2(x0, y0, w, 34.0), Color(0.08, 0.13, 0.19, 0.72 * alpha))

	# 暗色流动河水波纹与月光微碎斑
	for ri in 6:
		var ry: float = y0 + 24.0 + float(ri) * 16.5
		var phase: float = elapsed * (1.5 + float(ri % 3) * 0.35) + float(ri) * 1.4
		var r_pts := PackedVector2Array()
		for seg in 11:
			var ft: float = float(seg) / 10.0
			var rx: float = x0 + 6.0 + ft * (w - 12.0)
			var wy: float = ry + sin(phase + ft * 8.0) * 2.1
			r_pts.append(Vector2(rx, wy))
		var r_alpha: float = (0.22 + 0.14 * sin(elapsed * 2.0 + float(ri))) * alpha
		canvas.draw_polyline(r_pts, Color(0.56, 0.74, 0.89, r_alpha), 1.3, true)

	# 吉他面板、音孔与琴码特写（斜切铺陈于画框中上部）
	var body_poly := PackedVector2Array([
		Vector2(x0 + 36.0, y0 + 6.0),
		Vector2(x0 + 286.0, y0 + 14.0),
		Vector2(x0 + 298.0, y0 + 92.0),
		Vector2(x0 + 52.0, y0 + 96.0),
		Vector2(x0 + 22.0, y0 + 54.0),
	])
	canvas.draw_colored_polygon(body_poly, Color(0.35, 0.23, 0.15, alpha))
	canvas.draw_polyline(body_poly, Color(0.68, 0.56, 0.42, 0.75 * alpha), 1.6, true)

	# 月光斜洒在琴面上的冷银反光带
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x0 + 58.0, y0 + 10.0),
		Vector2(x0 + 146.0, y0 + 12.0),
		Vector2(x0 + 114.0, y0 + 92.0),
		Vector2(x0 + 46.0, y0 + 90.0),
	]), Color(0.70, 0.84, 0.96, 0.08 * alpha))

	# 音孔与双圈镶边饰环
	var hole := Vector2(x0 + 124.0, y0 + 52.0)
	canvas.draw_circle(hole, 32.0, Color(0.24, 0.16, 0.11, alpha))
	canvas.draw_arc(hole, 30.5, 0.0, TAU, 28, Color(0.84, 0.73, 0.52, 0.72 * alpha), 1.4, true)
	canvas.draw_arc(hole, 27.5, 0.0, TAU, 28, Color(0.58, 0.48, 0.34, 0.65 * alpha), 1.0, true)
	canvas.draw_circle(hole, 25.0, Color(0.05, 0.04, 0.04, alpha))

	# 右侧木质琴码与白色弦枕
	var bridge_r := Rect2(x0 + 224.0, y0 + 30.0, 22.0, 46.0)
	canvas.draw_rect(bridge_r, Color(0.21, 0.13, 0.09, alpha))
	canvas.draw_rect(bridge_r, Color(0.10, 0.07, 0.05, alpha), false, 1.2)
	canvas.draw_rect(Rect2(bridge_r.position.x + 3.0, bridge_r.position.y + 4.0, 3.0, 38.0), Color(0.91, 0.87, 0.78, alpha))

	# 6 根冷月微光钢弦（越过音孔连至琴码弦钉）
	for si in 6:
		var sy: float = y0 + 38.0 + float(si) * 5.6
		var vib: float = sin(elapsed * 28.0 + float(si)) * (0.8 if si == 2 else 0.18)
		var glint: float = 0.68 + 0.32 * sin(elapsed * 3.1 + float(si) * 0.9)
		var p_start := Vector2(x0 + 30.0, sy)
		var p_mid := Vector2(hole.x, sy + vib)
		var p_end := Vector2(bridge_r.position.x + 14.0, sy)
		var str_col := Color(0.76, 0.88, 0.98, glint * alpha)
		canvas.draw_polyline(PackedVector2Array([p_start, p_mid, p_end]), str_col, 1.45 - float(si) * 0.08, true)
		canvas.draw_circle(p_end, 1.7, Color(0.92, 0.89, 0.80, alpha))

	# 小满轻搭在琴弦上的右手手指轮廓
	var palm := Vector2(x0 + 194.0, y0 + 20.0)
	canvas.draw_circle(palm + Vector2(6.0, -4.0), 14.0, Color(0.76, 0.64, 0.56, alpha))
	for fi in 4:
		var fx: float = x0 + 158.0 + float(fi) * 12.0
		var fy_top: float = y0 + 22.0 + float(fi) * 1.4
		var fy_tip: float = y0 + 49.0 + sin(elapsed * 1.8 + float(fi) * 0.7) * 1.0 + float(fi) * 2.0
		canvas.draw_line(Vector2(fx + 10.0, fy_top), Vector2(fx, fy_tip), Color(0.84, 0.72, 0.63, alpha), 5.6, true)
		canvas.draw_line(Vector2(fx + 10.0, fy_top), Vector2(fx, fy_tip), Color(0.45, 0.36, 0.32, 0.55 * alpha), 1.0, true)
		canvas.draw_circle(Vector2(fx, fy_tip), 2.5, Color(0.90, 0.80, 0.72, alpha))


static func _draw_pip_station_ledger(
	canvas: CanvasItem,
	font: Font,
	inner: Rect2,
	alpha: float,
	open_t: float,
	elapsed: float
) -> void:
	var x0: float = inner.position.x
	var y0: float = inner.position.y
	var w: float = inner.size.x
	var h: float = inner.size.y

	# 车站窗口内暗墙与木质售票柜台台面
	canvas.draw_rect(inner, Color(0.085, 0.10, 0.12, alpha))
	var counter := Rect2(x0, y0 + 76.0, w, h - 76.0)
	canvas.draw_rect(counter, Color(0.33, 0.23, 0.15, alpha))
	canvas.draw_line(Vector2(x0, y0 + 76.0), Vector2(x0 + w, y0 + 76.0), Color(0.58, 0.44, 0.30, alpha), 1.6)
	for gy in [y0 + 88.0, y0 + 101.0]:
		canvas.draw_line(Vector2(x0 + 8.0, gy), Vector2(x0 + w - 8.0, gy), Color(0.24, 0.16, 0.10, 0.65 * alpha), 1.0)

	# 摊开的线装发车登记簿（深灰布面边框 + 左右米黄横格页）
	var book := Rect2(x0 + 18.0, y0 + 14.0, 210.0, 88.0)
	canvas.draw_rect(Rect2(book.position + Vector2(3.0, 4.0), book.size), Color(0.03, 0.04, 0.05, 0.55 * alpha))
	canvas.draw_rect(book, Color(0.20, 0.24, 0.28, alpha))
	var left_page := Rect2(book.position.x + 5.0, book.position.y + 5.0, 97.0, 78.0)
	var right_page := Rect2(book.position.x + 108.0, book.position.y + 5.0, 97.0, 78.0)
	canvas.draw_rect(left_page, Color(0.93, 0.89, 0.80, alpha))
	canvas.draw_rect(right_page, Color(0.90, 0.85, 0.75, alpha))
	canvas.draw_line(Vector2(book.position.x + 105.0, book.position.y + 4.0), Vector2(book.position.x + 105.0, book.end.y - 4.0), Color(0.32, 0.28, 0.24, alpha), 2.0)

	# 横格线与手写车次墨迹
	for li in 5:
		var ly: float = left_page.position.y + 15.0 + float(li) * 12.5
		canvas.draw_line(Vector2(left_page.position.x + 6.0, ly), Vector2(left_page.end.x - 6.0, ly), Color(0.55, 0.66, 0.76, 0.55 * alpha), 1.0)
		canvas.draw_line(Vector2(right_page.position.x + 6.0, ly), Vector2(right_page.end.x - 6.0, ly), Color(0.55, 0.66, 0.76, 0.55 * alpha), 1.0)
		if li < 4:
			canvas.draw_line(Vector2(left_page.position.x + 10.0, ly - 4.0), Vector2(left_page.end.x - 16.0, ly - 4.0), Color(0.20, 0.22, 0.26, 0.65 * alpha), 1.3)

	# 右页醒目的蓝黑印章框："2023-08-17 出省"
	var stamp := Rect2(right_page.position.x + 7.0, right_page.position.y + 14.0, 83.0, 38.0)
	canvas.draw_rect(stamp, Color(0.20, 0.30, 0.46, 0.10 * alpha))
	canvas.draw_rect(stamp, Color(0.21, 0.32, 0.50, 0.88 * alpha), false, 1.5)
	if font != null:
		canvas.draw_string(font, stamp.position + Vector2(6.0, 16.0), "2023-08-17", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.18, 0.28, 0.45, alpha))
		canvas.draw_string(font, stamp.position + Vector2(24.0, 32.0), "出  省", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.68, 0.22, 0.20, alpha))

	# 右侧滑出的红章退票存根一角
	var slide_t: float = UiChrome.ease_out_cubic(clampf(open_t / 0.55, 0.0, 1.0))
	var slip_pos := Vector2(x0 + 206.0 + lerpf(-24.0, 6.0, slide_t), y0 + 38.0 + lerpf(-4.0, 4.0, slide_t))
	var slip := Rect2(slip_pos.x, slip_pos.y, 88.0, 56.0)
	canvas.draw_rect(Rect2(slip.position + Vector2(2.0, 3.0), slip.size), Color(0.03, 0.03, 0.04, 0.45 * alpha))
	canvas.draw_rect(slip, Color(0.96, 0.90, 0.84, alpha))
	canvas.draw_rect(slip, Color(0.75, 0.26, 0.24, 0.85 * alpha), false, 1.4)
	canvas.draw_line(slip.position + Vector2(6.0, 16.0), slip.position + Vector2(82.0, 16.0), Color(0.75, 0.26, 0.24, 0.65 * alpha), 1.2)
	var seal_c := slip.position + Vector2(60.0, 36.0)
	var seal_pulse: float = 0.82 + 0.18 * sin(elapsed * 3.5)
	canvas.draw_arc(seal_c, 11.5, 0.0, TAU, 18, Color(0.78, 0.22, 0.20, seal_pulse * alpha), 1.6, true)
	if font != null:
		canvas.draw_string(font, slip.position + Vector2(8.0, 13.0), "退票存根", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.74, 0.22, 0.20, alpha))
		canvas.draw_string(font, slip.position + Vector2(8.0, 34.0), "08-17", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.24, 0.18, 0.16, alpha))
		canvas.draw_string(font, seal_c + Vector2(-7.0, 4.0), "退", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 0.22, 0.20, seal_pulse * alpha))
