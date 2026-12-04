extends RefCounted

## 全剧统一程序化 UI 装饰与动态交互绘制库（纯几何矢量与字体绘制）。
## 提供：文学感双线对话框、按键徽章底栏、浮动交互提示、引导光标、滑入通知条与弹窗入场微动效。

const PortraitKit = preload("res://ui/portrait_kit.gd")

const INK := Color("#1a2327")
const INK_DEEP := Color("#11181b")
const INK_HEADER := Color("#243137")
const PAPER := Color("#f2e9d8")
const PAPER_DIM := Color("#cfc2ab")
const GOLD := Color("#ebc389")
const GOLD_BRIGHT := Color("#f7dca8")
const GOLD_DIM := Color("#a98d63")
const SAGE := Color("#88a899")
const KEYCAP_BG := Color("#26343a")


static func ease_out_cubic(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	var inv: float = 1.0 - x
	return 1.0 - inv * inv * inv


static func draw_corner_flourishes(canvas: CanvasItem, rect: Rect2, color: Color, arm: float = 9.0, width: float = 1.6) -> void:
	var x0: float = rect.position.x
	var y0: float = rect.position.y
	var x1: float = rect.end.x
	var y1: float = rect.end.y
	# 左上
	canvas.draw_line(Vector2(x0, y0 + arm), Vector2(x0, y0), color, width)
	canvas.draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), color, width)
	# 右上
	canvas.draw_line(Vector2(x1 - arm, y0), Vector2(x1, y0), color, width)
	canvas.draw_line(Vector2(x1, y0), Vector2(x1, y0 + arm), color, width)
	# 左下
	canvas.draw_line(Vector2(x0, y1 - arm), Vector2(x0, y1), color, width)
	canvas.draw_line(Vector2(x0, y1), Vector2(x0 + arm, y1), color, width)
	# 右下
	canvas.draw_line(Vector2(x1 - arm, y1), Vector2(x1, y1), color, width)
	canvas.draw_line(Vector2(x1, y1 - arm), Vector2(x1, y1), color, width)


static func draw_diamond(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r, 0.0),
	]), color)


static func draw_keycap(canvas: CanvasItem, font: Font, pos: Vector2, key_text: String, font_size: int = 11, highlighted: bool = false) -> float:
	if font == null:
		return 0.0
	var tw: float = font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var kw: float = maxf(20.0, tw + 11.0)
	var kh: float = float(font_size) + 7.0
	var rect := Rect2(pos.x, pos.y, kw, kh)
	# 键帽底影与高光面
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y + 1.5, kw, kh), Color(0.03, 0.05, 0.06, 0.65))
	var fill: Color = GOLD if highlighted else KEYCAP_BG
	var border: Color = GOLD_BRIGHT if highlighted else Color(GOLD_DIM, 0.62)
	var fg: Color = INK_DEEP if highlighted else GOLD
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, border, false, 1.1)
	canvas.draw_string(
		font,
		Vector2(rect.position.x + (kw - tw) * 0.5, rect.position.y + float(font_size) + 1.5),
		key_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		fg
	)
	return kw


static func draw_bottom_hud(
	canvas: CanvasItem,
	font: Font,
	objective_text: String,
	controls: Array,
	nearby_action: String,
	elapsed: float,
	pulse_t: float = 0.0
) -> void:
	if font == null:
		return
	var p: float = clampf(pulse_t, 0.0, 1.0)
	# 底栏双层墨色底板与金线压边 (y=540..600)
	canvas.draw_rect(Rect2(0.0, 540.0, 960.0, 60.0), INK)
	canvas.draw_rect(Rect2(0.0, 541.0, 960.0, 18.0), Color(INK_HEADER, 0.42))
	canvas.draw_line(Vector2(0.0, 540.0), Vector2(960.0, 540.0), Color(GOLD, 0.58 + 0.30 * p), 1.2)
	canvas.draw_line(Vector2(0.0, 543.0), Vector2(960.0, 543.0), Color(GOLD_DIM, 0.22), 1.0)

	# 目标行动态菱形书签 + 文本
	var gem_r: float = 4.2 + 0.8 * sin(elapsed * 3.2) + 1.8 * p
	var gem_col: Color = GOLD.lerp(GOLD_BRIGHT, 0.5 + 0.5 * sin(elapsed * 3.2))
	if p > 0.02:
		canvas.draw_circle(Vector2(22.0, 560.0), gem_r + 4.5 * p, Color(GOLD, 0.22 * p))
	draw_diamond(canvas, Vector2(22.0, 560.0), gem_r, gem_col)

	var max_obj_w: float = 904.0
	var obj_col: Color = PAPER.lerp(GOLD_BRIGHT, p * 0.65)
	canvas.draw_string(
		font,
		Vector2(34.0, 566.0),
		"此刻 · " + objective_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		max_obj_w,
		16,
		obj_col
	)

	# 底部键位徽章条
	var cx: float = 20.0
	var cy: float = 576.0
	for item in controls:
		if not (item is Array):
			continue
		var pair: Array = item as Array
		if pair.size() < 2:
			continue
		var k_txt: String = str(pair[0])
		var desc_txt: String = str(pair[1])
		var kw: float = draw_keycap(canvas, font, Vector2(cx, cy), k_txt, 10, false)
		cx += kw + 5.0
		canvas.draw_string(font, Vector2(cx, cy + 13.0), desc_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#bed0c4"))
		cx += font.get_string_size(desc_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 15.0


static func draw_dialogue_box(
	canvas: CanvasItem,
	font: Font,
	speaker: String,
	full_text: String,
	revealed_chars: int,
	remaining_count: int,
	elapsed: float,
	open_t: float = 1.0,
	emotion: String = ""
) -> void:
	if font == null:
		return
	var k: float = ease_out_cubic(open_t)
	var y_off: float = (1.0 - k) * 9.0
	var alpha: float = clampf(0.28 + 0.72 * k, 0.0, 1.0)

	# 鸣潮式底部渐变电影暗幕衬托对话框，让角色与文字层级拉满
	for gi in 5:
		var gt: float = float(gi) / 4.0
		canvas.draw_rect(Rect2(0.0, 392.0 + float(gi) * 30.0, 960.0, 31.0), Color(0.03, 0.04, 0.06, (0.08 + gt * 0.44) * alpha))

	var box := Rect2(46.0, 418.0 + y_off, 868.0, 116.0)
	# 柔和投影
	canvas.draw_rect(Rect2(box.position.x + 4.0, box.position.y + 5.0, box.size.x, box.size.y), Color(0.02, 0.03, 0.04, 0.58 * alpha))
	# 主体底板与顶部渐变辉光条
	canvas.draw_rect(box, Color(INK_DEEP, 0.96 * alpha))
	canvas.draw_rect(Rect2(box.position.x + 2.0, box.position.y + 2.0, box.size.x - 4.0, 33.0), Color(INK_HEADER, 0.62 * alpha))
	canvas.draw_line(Vector2(box.position.x + 6.0, box.position.y + 35.0), Vector2(box.end.x - 6.0, box.position.y + 35.0), Color(GOLD_DIM, 0.30 * alpha), 1.0)
	# 外金框 + 内衬细线 + 四角书签折角
	canvas.draw_rect(box, Color(GOLD, 0.64 * alpha), false, 1.5)
	var inner := Rect2(box.position.x + 4.0, box.position.y + 4.0, box.size.x - 8.0, box.size.y - 8.0)
	canvas.draw_rect(inner, Color(GOLD_DIM, 0.24 * alpha), false, 1.0)
	draw_corner_flourishes(canvas, box, Color(GOLD_BRIGHT, 0.86 * alpha), 9.0, 1.8)

	var total_len: int = full_text.length()
	var n_chars: int = clampi(revealed_chars, 0, total_len)
	var typing: bool = n_chars < total_len

	# 星露谷物语 × 鸣潮式动态半身立绘框（有名有姓说话人自动展示精致手绘立绘与表情）
	var spk: String = speaker.strip_edges()
	var has_port: bool = PortraitKit.has_portrait(spk)
	var content_x: float = 72.0
	var content_w: float = 816.0
	var role_sub: String = ""
	if has_port:
		var port_slide: float = (1.0 - k) * -10.0
		var port_r := Rect2(56.0 + port_slide, box.position.y - 16.0, 108.0, 122.0)
		role_sub = PortraitKit.draw_portrait_card(canvas, font, port_r, spk, full_text, typing, elapsed, alpha, emotion)
		content_x = 180.0
		content_w = 708.0

	# 说话人铭牌与鸣潮风身份副标（旁白 / 我 / 小镇人物）
	if not spk.is_empty():
		var is_narrator: bool = (spk == "旁白")
		var is_self: bool = spk.begins_with("我") or spk.begins_with("主角")
		var accent: Color = PAPER_DIM if is_narrator else (SAGE if is_self else GOLD)
		if is_narrator:
			canvas.draw_line(Vector2(content_x, box.position.y + 20.0), Vector2(content_x + 14.0, box.position.y + 20.0), Color(GOLD_DIM, 0.65 * alpha), 1.4)
			canvas.draw_string(font, Vector2(content_x + 20.0, box.position.y + 25.0), spk, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(PAPER_DIM, 0.92 * alpha))
		else:
			var sw: float = font.get_string_size(spk, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var tag_r := Rect2(content_x - 2.0, box.position.y + 7.0, sw + 22.0, 24.0)
			canvas.draw_rect(tag_r, Color(accent, 0.16 * alpha))
			canvas.draw_rect(Rect2(tag_r.position.x, tag_r.position.y, 3.2, tag_r.size.y), Color(accent, 0.96 * alpha))
			canvas.draw_string(font, Vector2(tag_r.position.x + 11.0, tag_r.position.y + 18.0), spk, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(accent, alpha))
			if not role_sub.is_empty():
				canvas.draw_string(font, Vector2(tag_r.end.x + 10.0, tag_r.position.y + 17.5), "·  " + role_sub, HORIZONTAL_ALIGNMENT_LEFT, 260.0, 12, Color(PAPER_DIM, 0.76 * alpha))

	# 多句对话剩余节拍点提示
	if remaining_count > 1:
		var dots: int = mini(remaining_count, 6)
		var start_x: float = box.end.x - 22.0 - float(dots - 1) * 10.0
		var dy: float = box.position.y + 19.0
		for di in dots:
			var pt := Vector2(start_x + float(di) * 10.0, dy)
			if di == 0:
				draw_diamond(canvas, pt, 3.4, Color(GOLD, 0.92 * alpha))
			else:
				canvas.draw_circle(pt, 2.0, Color(GOLD_DIM, 0.42 * alpha))

	# 对话正文（打字机揭示 + 游标或继续浮标）
	var shown: String = full_text.left(n_chars)
	if typing and fmod(elapsed * 6.0, 1.0) < 0.65:
		shown += "▍"
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	canvas.draw_multiline_string(
		font,
		Vector2(content_x, box.position.y + 56.0),
		shown,
		HORIZONTAL_ALIGNMENT_LEFT,
		content_w,
		17,
		3,
		Color(PAPER, alpha),
		wrap_flags
	)

	if not typing:
		var bob: float = sin(elapsed * 5.0) * 2.2
		var prompt_pt := Vector2(box.end.x - 148.0, box.end.y - 11.0)
		draw_diamond(canvas, Vector2(prompt_pt.x - 10.0, prompt_pt.y - 5.0 + bob * 0.6), 3.6, Color(GOLD, 0.88 * alpha))
		canvas.draw_string(
			font,
			prompt_pt,
			"E / 空格 继续",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			13,
			Color(GOLD, (0.72 + 0.22 * sin(elapsed * 4.2)) * alpha)
		)


static func draw_interact_prompt(
	canvas: CanvasItem,
	font: Font,
	screen_pt: Vector2,
	action_label: String,
	elapsed: float
) -> void:
	if font == null or action_label.is_empty():
		return
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 4.4)
	# 地面热点涟漪光圈（仅在视野主区时绘制）
	if screen_pt.x >= 16.0 and screen_pt.x <= 944.0 and screen_pt.y >= 56.0 and screen_pt.y <= 532.0:
		canvas.draw_set_transform(screen_pt, 0.0, Vector2(1.0, 0.38))
		canvas.draw_arc(Vector2.ZERO, 15.0 + pulse * 4.0, 0.0, TAU, 24, Color(GOLD, 0.34 - 0.14 * pulse), 1.5)
		canvas.draw_circle(Vector2.ZERO, 4.0, Color(GOLD, 0.22))
		canvas.draw_set_transform(Vector2.ZERO)

	var clean: String = action_label
	if clean.begins_with("[E]"):
		clean = clean.trim_prefix("[E]").strip_edges()
	var tw: float = font.get_string_size(clean, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var pw: float = tw + 46.0
	var ph: float = 28.0
	var bob: float = sin(elapsed * 4.2) * 2.0
	var x: float = clampf(screen_pt.x - pw * 0.5, 12.0, 948.0 - pw)
	var y: float = clampf(screen_pt.y + 14.0 + bob, 62.0, 502.0)
	var rect := Rect2(x, y, pw, ph)

	# 阴影 + 胶囊底 + 边框
	canvas.draw_rect(Rect2(x + 2.0, y + 3.0, pw, ph), Color(0.02, 0.03, 0.04, 0.48))
	canvas.draw_rect(rect, Color(INK_DEEP, 0.94))
	canvas.draw_rect(rect, Color(GOLD, 0.72 + 0.22 * pulse), false, 1.3)
	# 顶部小三角指向交互点
	var tri_x: float = clampf(screen_pt.x, x + 12.0, x + pw - 12.0)
	if screen_pt.y < y + 4.0:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(tri_x - 5.0, y),
			Vector2(tri_x + 5.0, y),
			Vector2(tri_x, y - 5.0),
		]), Color(GOLD, 0.85))
	draw_keycap(canvas, font, Vector2(x + 6.0, y + 4.5), "E", 11, true)
	canvas.draw_string(font, Vector2(x + 34.0, y + 19.5), clean, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)


static func draw_guide_marker(canvas: CanvasItem, screen_pt: Vector2, elapsed: float) -> void:
	if screen_pt.x < 16.0 or screen_pt.x > 944.0 or screen_pt.y < 54.0 or screen_pt.y > 532.0:
		return
	var bob: float = sin(elapsed * 4.5) * 3.2
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 3.8)
	canvas.draw_set_transform(screen_pt, 0.0, Vector2(1.0, 0.36))
	canvas.draw_arc(Vector2.ZERO, 12.0 + pulse * 5.0, 0.0, TAU, 20, Color(GOLD, 0.26 * (1.0 - pulse * 0.5)), 1.3)
	canvas.draw_set_transform(Vector2.ZERO)

	var tip := screen_pt + Vector2(0.0, -9.0 + bob)
	canvas.draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-7.0, -10.0),
		tip + Vector2(7.0, -10.0),
		tip,
	]), Color(GOLD, 0.92))
	draw_diamond(canvas, tip + Vector2(0.0, -15.5), 3.2, Color(GOLD_BRIGHT, 0.85))


static func draw_toast(
	canvas: CanvasItem,
	font: Font,
	text: String,
	toast_time: float,
	max_time: float,
	elapsed: float
) -> void:
	if font == null or text.is_empty() or toast_time <= 0.0:
		return
	var age: float = maxf(0.0, max_time - toast_time)
	var intro: float = ease_out_cubic(clampf(age / 0.22, 0.0, 1.0))
	var outro: float = clampf(toast_time / 0.42, 0.0, 1.0)
	var alpha: float = minf(intro, outro)
	var y_slide: float = (1.0 - intro) * -8.0

	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var bw: float = clampf(tw + 48.0, 120.0, 928.0)
	var bx: float = (960.0 - bw) * 0.5
	var by: float = 50.0 + y_slide
	var rect := Rect2(bx, by, bw, 30.0)

	canvas.draw_rect(Rect2(bx + 2.0, by + 3.0, bw, 30.0), Color(0.02, 0.03, 0.04, 0.42 * alpha))
	canvas.draw_rect(rect, Color(INK_DEEP, 0.94 * alpha))
	canvas.draw_rect(rect, Color(GOLD, 0.68 * alpha), false, 1.2)
	var shimmer: float = 0.75 + 0.25 * sin(elapsed * 4.0)
	draw_diamond(canvas, Vector2(bx + 13.0, by + 15.0), 3.2, Color(GOLD, shimmer * alpha))
	draw_diamond(canvas, Vector2(bx + bw - 13.0, by + 15.0), 3.2, Color(GOLD, shimmer * alpha))
	canvas.draw_string(
		font,
		Vector2(bx + 24.0, by + 20.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		bw - 48.0,
		14,
		Color(GOLD_BRIGHT, alpha)
	)


static func animate_modal_open(panel: Control, duration: float = 0.16) -> void:
	if panel == null or not is_instance_valid(panel) or not panel.is_inside_tree():
		return
	if panel.size.x > 1.0 and panel.size.y > 1.0:
		panel.pivot_offset = panel.size * 0.5
	else:
		panel.pivot_offset = Vector2(480.0, 300.0)
	panel.scale = Vector2(0.965, 0.965)
	panel.modulate = Color(1.0, 1.0, 1.0, 0.25)
	var tw: Tween = panel.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, duration * 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func draw_chapter_curtain(
	canvas: CanvasItem,
	font: Font,
	act_tag: String,
	title_text: String,
	subtitle_text: String,
	curtain_age: float,
	total_dur: float = 2.8
) -> void:
	if font == null or title_text.is_empty() or curtain_age < 0.0 or curtain_age >= total_dur:
		return
	var intro: float = ease_out_cubic(clampf(curtain_age / 0.36, 0.0, 1.0))
	var outro: float = clampf((total_dur - curtain_age) / 0.52, 0.0, 1.0)
	var alpha: float = minf(intro, outro)
	if alpha <= 0.01:
		return

	var y_slide: float = (1.0 - intro) * -8.0
	var cx: float = 480.0
	var top_y: float = 60.0 + y_slide
	var plate_w: float = 436.0
	var plate_h: float = 68.0 if not subtitle_text.is_empty() else 52.0
	var plate := Rect2(cx - plate_w * 0.5, top_y, plate_w, plate_h)

	# 半透明文学场记底衬与上下金丝线延展
	canvas.draw_rect(Rect2(plate.position.x + 3.0, plate.position.y + 4.0, plate.size.x, plate.size.y), Color(0.02, 0.03, 0.04, 0.36 * alpha))
	canvas.draw_rect(plate, Color(INK_DEEP, 0.84 * alpha))
	var wing: float = (plate_w * 0.5 + 34.0) * intro
	canvas.draw_line(Vector2(cx - wing, plate.position.y), Vector2(cx + wing, plate.position.y), Color(GOLD, 0.72 * alpha), 1.3)
	canvas.draw_line(Vector2(cx - wing * 0.86, plate.end.y), Vector2(cx + wing * 0.86, plate.end.y), Color(GOLD_DIM, 0.52 * alpha), 1.0)
	draw_diamond(canvas, Vector2(cx - wing, plate.position.y), 3.0, Color(GOLD_BRIGHT, 0.85 * alpha))
	draw_diamond(canvas, Vector2(cx + wing, plate.position.y), 3.0, Color(GOLD_BRIGHT, 0.85 * alpha))

	# 顶部幕次小标 + 主标题 + 副标题
	if not act_tag.is_empty():
		canvas.draw_string(
			font,
			Vector2(plate.position.x, plate.position.y + 16.0),
			"——  " + act_tag + "  ——",
			HORIZONTAL_ALIGNMENT_CENTER,
			plate_w,
			11,
			Color(GOLD_DIM, 0.94 * alpha)
		)
	canvas.draw_string(
		font,
		Vector2(plate.position.x, plate.position.y + 39.0),
		title_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		plate_w,
		19,
		Color(GOLD_BRIGHT, alpha)
	)
	if not subtitle_text.is_empty():
		canvas.draw_string(
			font,
			Vector2(plate.position.x, plate.position.y + 58.0),
			subtitle_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			plate_w,
			12,
			Color(PAPER_DIM, 0.90 * alpha)
		)

	# 两侧漂浮微尘粒子
	for mi in 4:
		var side: float = -1.0 if mi % 2 == 0 else 1.0
		var mx: float = cx + side * (118.0 + float(mi) * 26.0 + curtain_age * 8.0)
		var my: float = plate.position.y + 24.0 + sin(curtain_age * 2.6 + float(mi) * 1.7) * 9.0
		canvas.draw_circle(Vector2(mx, my), 1.6, Color(GOLD, 0.42 * alpha))


static func draw_dialogue_cinematic_bars(canvas: CanvasItem, strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	if s <= 0.01:
		return
	# 顶栏下方与左右边缘柔和暗角压框，凸显叙事对白舞台感（绝不遮盖 0..44 顶栏与 540..600 底栏）
	var bar_h: float = 14.0 * s
	canvas.draw_rect(Rect2(0.0, 44.0, 960.0, bar_h), Color(0.03, 0.04, 0.05, 0.56 * s))
	canvas.draw_line(Vector2(0.0, 44.0 + bar_h), Vector2(960.0, 44.0 + bar_h), Color(GOLD_DIM, 0.18 * s), 1.0)
	canvas.draw_rect(Rect2(0.0, 44.0, 22.0 * s, 496.0), Color(0.02, 0.03, 0.04, 0.28 * s))
	canvas.draw_rect(Rect2(960.0 - 22.0 * s, 44.0, 22.0 * s, 496.0), Color(0.02, 0.03, 0.04, 0.28 * s))


static func draw_pip_frame(
	canvas: CanvasItem,
	font: Font,
	rect: Rect2,
	caption: String,
	accent: Color,
	open_t: float,
	elapsed: float
) -> Rect2:
	var k: float = ease_out_cubic(clampf(open_t, 0.0, 1.0))
	var y_off: float = (1.0 - k) * -8.0
	var alpha: float = clampf(0.25 + 0.75 * k, 0.0, 1.0)
	var box := Rect2(rect.position.x, rect.position.y + y_off, rect.size.x, rect.size.y)

	canvas.draw_rect(Rect2(box.position.x + 4.0, box.position.y + 5.0, box.size.x, box.size.y), Color(0.02, 0.03, 0.04, 0.56 * alpha))
	canvas.draw_rect(box, Color(INK_DEEP, 0.96 * alpha))
	canvas.draw_rect(box, Color(accent, 0.78 * alpha), false, 1.6)
	canvas.draw_rect(box.grow(-3.0), Color(GOLD_DIM, 0.24 * alpha), false, 1.0)
	draw_corner_flourishes(canvas, box, Color(GOLD_BRIGHT, 0.86 * alpha), 8.0, 1.6)

	var cap_h: float = 24.0
	var cap_rect := Rect2(box.position.x + 2.0, box.end.y - cap_h - 2.0, box.size.x - 4.0, cap_h)
	canvas.draw_rect(cap_rect, Color(INK_HEADER, 0.82 * alpha))
	canvas.draw_line(Vector2(cap_rect.position.x, cap_rect.position.y), Vector2(cap_rect.end.x, cap_rect.position.y), Color(accent, 0.35 * alpha), 1.0)
	if font != null and not caption.is_empty():
		var pulse: float = 0.72 + 0.28 * sin(elapsed * 4.2)
		draw_diamond(canvas, Vector2(cap_rect.position.x + 12.0, cap_rect.position.y + 12.0), 3.0, Color(accent, pulse * alpha))
		canvas.draw_string(
			font,
			Vector2(cap_rect.position.x + 22.0, cap_rect.position.y + 16.5),
			caption,
			HORIZONTAL_ALIGNMENT_LEFT,
			cap_rect.size.x - 28.0,
			12,
			Color(PAPER, alpha)
		)
	return Rect2(box.position.x + 7.0, box.position.y + 7.0, box.size.x - 14.0, box.size.y - cap_h - 11.0)


static func draw_speaker_halo(
	canvas: CanvasItem,
	world_foot: Vector2,
	elapsed: float,
	accent: Color = GOLD
) -> void:
	var p: float = 0.5 + 0.5 * sin(elapsed * 5.2)
	canvas.draw_set_transform(world_foot + Vector2(0.0, 1.5), 0.0, Vector2(1.0, 0.34))
	canvas.draw_arc(Vector2.ZERO, 17.0 + p * 3.5, 0.0, TAU, 24, Color(accent, 0.42 - 0.14 * p), 1.8)
	canvas.draw_circle(Vector2.ZERO, 13.0, Color(accent, 0.10))
	canvas.draw_set_transform(Vector2.ZERO)

