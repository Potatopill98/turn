extends RefCounted

## 星露谷物语 × 鸣潮风格 · 统一手绘感全角色动态半身立绘系统（100% 程序化 2D 矢量，零外部贴图）。
## - 自动识别全剧 13+ 位人物（主角、妈妈、老陈、年轻陈守业、陈小满、老周、囡囡、吴叔、年少吴长庚、唐棠、年少唐棠、售票员、街坊孩童等）。
## - 根据对白语境与标点自动推演 8 种细腻表情（neutral / warm / happy / sad / angry / stern / shocked / flustered）。
## - 附带自然呼吸起伏、周期性眨眼、打字机期间嘴唇微动、情绪背景光效与人物身份副标题。

const INK := Color("#1e1a1c")
const GOLD := Color("#ebc386")
const GOLD_DIM := Color("#a98d63")
const PAPER := Color("#f3e8d4")


static func has_portrait(speaker: String) -> bool:
	var sp: String = speaker.strip_edges()
	if sp.is_empty() or sp == "旁白" or sp == "妈妈的字条":
		return false
	return not resolve_profile(sp).is_empty()


static func resolve_profile(speaker: String) -> Dictionary:
	var sp: String = speaker.strip_edges()
	if sp.is_empty() or sp == "旁白" or sp == "妈妈的字条":
		return {}

	if sp.contains("年轻") and sp.contains("陈"):
		return {
			"id": "young_chen", "role": "1994 · 二十岁的琴声",
			"skin": Color("#e8c39d"), "hair": Color("#242022"), "coat": Color("#ece6d8"),
			"shirt": Color("#d6cebe"), "bg_top": Color("#3a322a"), "bg_bot": Color("#6e5338"),
			"style": "young_man", "guitar_strap": true,
		}
	if sp.contains("吴长庚") and (sp.contains("梦") or sp.contains("少年")):
		return {
			"id": "young_wu", "role": "夏末土路 · 少年",
			"skin": Color("#e8c49e"), "hair": Color("#272426"), "coat": Color("#e8e4da"),
			"shirt": Color("#ccd6dd"), "bg_top": Color("#2b3648"), "bg_bot": Color("#7c5846"),
			"style": "young_man", "collar_school": true,
		}
	if sp.contains("唐棠") and sp.contains("年少"):
		return {
			"id": "young_tang", "role": "夏末教室 · 少女",
			"skin": Color("#efd0b0"), "hair": Color("#282124"), "coat": Color("#f0e9dc"),
			"shirt": Color("#c8d6df"), "bg_top": Color("#35394f"), "bg_bot": Color("#9c6348"),
			"style": "young_woman", "hairclip": true, "bag_strap": true,
		}
	if sp.contains("主角") or sp == "我":
		return {
			"id": "player", "role": "归乡旅人",
			"skin": Color("#e8c49f"), "hair": Color("#292323"), "coat": Color("#42615e"),
			"shirt": Color("#ede4d3"), "scarf": Color("#e6d5b5"),
			"bg_top": Color("#1d2b31"), "bg_bot": Color("#324a4c"),
			"style": "player",
		}
	if sp.contains("妈妈"):
		return {
			"id": "mama", "role": "老宅 · 母亲",
			"skin": Color("#e6be99"), "hair": Color("#36302d"), "coat": Color("#87594d"),
			"shirt": Color("#ebe2d0"), "apron": Color("#ddd4c3"),
			"bg_top": Color("#302520"), "bg_bot": Color("#5c4132"),
			"style": "mama", "gray_temples": true, "bun": true,
		}
	if sp.contains("陈小满") or sp.contains("小满"):
		return {
			"id": "xiaoman", "role": "抱吉他的姑娘",
			"skin": Color("#f0cfb0"), "hair": Color("#262126"), "coat": Color("#964e44"),
			"shirt": Color("#f2eadc"), "bg_top": Color("#2e242a"), "bg_bot": Color("#5c3a3a"),
			"style": "xiaoman", "ponytail": true, "guitar_strap": true,
		}
	if sp.contains("陈守业") or sp.contains("陈叔") or sp.contains("老陈"):
		return {
			"id": "chen", "role": "老陈小卖部",
			"skin": Color("#dfb38a"), "hair": Color("#3a3533"), "coat": Color("#4b6362"),
			"shirt": Color("#dfd7c6"), "bg_top": Color("#262926"), "bg_bot": Color("#4a4236"),
			"style": "elder_man", "gray_temples": true, "thick_brows": true,
		}
	if sp.contains("囡囡"):
		return {
			"id": "nannan", "role": "秋千上的女孩",
			"skin": Color("#f2d2b5"), "hair": Color("#292222"), "coat": Color("#ebd17c"),
			"shirt": Color("#faf4e6"), "bg_top": Color("#222d42"), "bg_bot": Color("#4b4958"),
			"style": "child_girl", "twin_buns": true, "hairclip": true,
		}
	if sp.contains("老周") or sp.contains("周德海") or sp.contains("周叔"):
		return {
			"id": "zhou", "role": "废品站 · 提灯人",
			"skin": Color("#d9af89"), "hair": Color("#c9c7c0"), "coat": Color("#596051"),
			"shirt": Color("#cfc8b8"), "bg_top": Color("#1d2329"), "bg_bot": Color("#3b3f39"),
			"style": "zhou", "white_hair": true,
		}
	if sp.contains("吴叔") or sp.contains("吴长庚"):
		return {
			"id": "wu", "role": "街尾修理铺",
			"skin": Color("#dfba95"), "hair": Color("#7c8080"), "coat": Color("#4d5a78"),
			"shirt": Color("#e0dbd0"), "bg_top": Color("#1e2430"), "bg_bot": Color("#3c4654"),
			"style": "wu", "glasses": true, "gray_temples": true,
		}
	if sp.contains("唐棠"):
		return {
			"id": "tang", "role": "远行故人",
			"skin": Color("#edd0b4"), "hair": Color("#2f2626"), "coat": Color("#cbbba0"),
			"shirt": Color("#f2ebe0"), "scarf": Color("#a66e6e"),
			"bg_top": Color("#292936"), "bg_bot": Color("#534a54"),
			"style": "tang", "wavy_hair": true,
		}
	if sp.contains("售票员"):
		return {
			"id": "clerk", "role": "老镇客运站",
			"skin": Color("#e5be9a"), "hair": Color("#332d2b"), "coat": Color("#374d61"),
			"shirt": Color("#e8eef2"), "bg_top": Color("#202c36"), "bg_bot": Color("#3b4c57"),
			"style": "clerk", "glasses": true, "cap": true,
		}
	if sp.contains("小孩") or sp.contains("小女孩") or sp.contains("孩子"):
		return {
			"id": "kid", "role": "街心风车孩童",
			"skin": Color("#f0ceb0"), "hair": Color("#26201f"), "coat": Color("#c9864c"),
			"shirt": Color("#f5ebd6"), "bg_top": Color("#243336"), "bg_bot": Color("#4b5c4a"),
			"style": "child_girl", "twin_buns": sp.contains("女孩"),
		}
	return {}


static func infer_emotion(speaker: String, text: String) -> String:
	var s: String = speaker + " " + text
	if s.contains("拍桌") or s.contains("发颤") or s.contains("行不行") or s.contains("？！") or s.contains("瞎折腾") or s.contains("凭什么") or s.contains("不让") or s.contains("不准") or s.contains("破吉他") or s.contains("珠帘后") or s.contains("胡闹") or s.contains("今天就走"):
		return "angry"
	if s.contains("僵住") or s.contains("哗啦") or s.contains("抓紧") or s.contains("快停下"):
		return "shocked"
	if s.contains("哈哈") or s.contains("笑了") or s.contains("大花啦") or s.contains("挺好") or s.contains("不错") or s.contains("欢迎"):
		return "happy"
	if s.contains("杀了") or s.contains("恨我") or s.contains("对不起") or s.contains("不敢跟他说") or s.contains("为什么没说") or s.contains("干啥呢") or s.contains("怕") or s.contains("哭") or s.contains("难受"):
		return "sad"
	if s.contains("你、你") or s.contains("忘了") or s.contains("不好意思") or s.contains("老了"):
		return "flustered"
	if s.contains("别动") or s.contains("放下") or s.contains("哼") or s.contains("少拿") or s.contains("别替她"):
		return "stern"
	if s.contains("谢谢") or s.contains("平安") or s.contains("热饭") or s.contains("顺风") or s.contains("稳当") or s.contains("暖和") or s.contains("常联系") or s.contains("早点") or s.contains("辛苦"):
		return "warm"
	return "neutral"


static func draw_portrait_card(
	canvas: CanvasItem,
	font: Font,
	card_rect: Rect2,
	speaker: String,
	text: String,
	typing: bool,
	elapsed: float,
	alpha: float = 1.0,
	explicit_emotion: String = ""
) -> String:
	var prof: Dictionary = resolve_profile(speaker)
	if prof.is_empty():
		return ""
	var emotion: String = explicit_emotion if not explicit_emotion.is_empty() else infer_emotion(speaker, text)
	var role_txt: String = str(prof.get("role", ""))

	# 1) 卡片阴影 + 金属描边画框（星露谷立绘框 × 鸣潮氛围背光）
	canvas.draw_rect(Rect2(card_rect.position + Vector2(3.0, 4.0), card_rect.size), Color(0.02, 0.03, 0.04, 0.56 * alpha))
	var bg_top: Color = prof.get("bg_top", Color("#1b252b")) as Color
	var bg_bot: Color = prof.get("bg_bot", Color("#33444c")) as Color
	if emotion == "angry":
		bg_bot = bg_bot.lerp(Color("#6b2f2a"), 0.45)
	elif emotion == "sad":
		bg_top = bg_top.lerp(Color("#152033"), 0.50)
		bg_bot = bg_bot.lerp(Color("#25364d"), 0.45)
	elif emotion == "warm" or emotion == "happy":
		bg_bot = bg_bot.lerp(Color("#735334"), 0.35)

	var inner := card_rect.grow(-3.0)
	var bands: int = 8
	var bh: float = inner.size.y / float(bands)
	for bi in bands:
		var t: float = float(bi) / float(bands - 1)
		var bc: Color = bg_top.lerp(bg_bot, t)
		canvas.draw_rect(Rect2(inner.position.x, inner.position.y + float(bi) * bh, inner.size.x, bh + 0.8), Color(bc.r, bc.g, bc.b, alpha))

	# 背景柔和径向人像轮光
	var aura_c := inner.get_center() + Vector2(0.0, -4.0)
	var aura_col := Color("#f5d79b") if emotion in ["warm", "happy"] else (Color("#e8826b") if emotion == "angry" else Color("#b8d4e6"))
	canvas.draw_circle(aura_c, inner.size.x * 0.44, Color(aura_col.r, aura_col.g, aura_col.b, 0.14 * alpha))
	canvas.draw_circle(aura_c, inner.size.x * 0.28, Color(aura_col.r, aura_col.g, aura_col.b, 0.12 * alpha))

	# 2) 半身像骨架坐标（呼吸微动 + 说话微晃 + 眨眼）
	var cx: float = inner.get_center().x
	var bot_y: float = inner.end.y
	var breath: float = sin(elapsed * 2.4) * 1.2
	var speak_bob: float = sin(elapsed * 13.0) * 0.9 if typing else 0.0
	var blinking: bool = fmod(elapsed + float(str(prof.get("id", "")).length()) * 0.37, 3.9) < 0.12

	var skin: Color = prof.get("skin", Color("#e8c39d")) as Color
	var skin_sh: Color = skin.darkened(0.14)
	var hair: Color = prof.get("hair", Color("#262123")) as Color
	var coat: Color = prof.get("coat", Color("#465f5c")) as Color
	var shirt: Color = prof.get("shirt", Color("#eee6d6")) as Color
	var style: String = str(prof.get("style", ""))
	var head_c := Vector2(cx, inner.position.y + inner.size.y * 0.43 + breath * 0.7 + speak_bob)
	var sh_y: float = head_c.y + 27.5
	var hr_x: float = 20.5 if style != "child_girl" else 19.0
	var hr_y: float = 22.8 if style != "child_girl" else 20.0

	# 3) 后层头发（长发/波浪发/马尾/发髻）
	if bool(prof.get("wavy_hair", false)):
		var wh := PackedVector2Array([
			head_c + Vector2(-24.0, -4.0), head_c + Vector2(24.0, -4.0),
			head_c + Vector2(27.0, 29.0), head_c + Vector2(-27.0, 29.0),
		])
		canvas.draw_colored_polygon(wh, Color(hair.darkened(0.14), alpha))
		canvas.draw_polyline(wh, Color(INK, alpha), 1.4, true)
	elif style == "young_woman":
		var yw := PackedVector2Array([
			head_c + Vector2(-23.0, -5.0), head_c + Vector2(23.0, -5.0),
			head_c + Vector2(25.0, 26.0), head_c + Vector2(-25.0, 26.0),
		])
		canvas.draw_colored_polygon(yw, Color(hair.darkened(0.12), alpha))
		canvas.draw_polyline(yw, Color(INK, alpha), 1.4, true)
	if bool(prof.get("ponytail", false)):
		var sw: float = sin(elapsed * 2.8) * 2.2
		var pt := PackedVector2Array([
			head_c + Vector2(18.0, -4.0), head_c + Vector2(31.0 + sw * 0.5, 4.0),
			head_c + Vector2(28.0 + sw, 26.0), head_c + Vector2(17.0 + sw * 0.6, 20.0),
		])
		canvas.draw_colored_polygon(pt, Color(hair.darkened(0.10), alpha))
		canvas.draw_polyline(pt, Color(INK, alpha), 1.3, true)
		canvas.draw_circle(head_c + Vector2(19.0, -2.0), 4.0, Color(Color("#c44e40"), alpha))
	if bool(prof.get("bun", false)):
		canvas.draw_circle(head_c + Vector2(20.0, 6.0), 8.5, Color(hair.darkened(0.10), alpha))
		canvas.draw_arc(head_c + Vector2(20.0, 6.0), 8.5, 0.0, TAU, 14, Color(INK, alpha), 1.3)
	if bool(prof.get("twin_buns", false)):
		for sgn in [-1.0, 1.0]:
			var bp := head_c + Vector2(sgn * 21.0, 4.0)
			canvas.draw_circle(bp, 7.2, Color(hair, alpha))
			canvas.draw_arc(bp, 7.2, 0.0, TAU, 12, Color(INK, alpha), 1.2)
			canvas.draw_circle(bp + Vector2(-sgn * 3.0, -4.0), 2.4, Color(Color("#d9574e"), alpha))

	# 4) 肩膀与服饰（衣领、翻领、围巾、围裙、吉他背带/书包带）
	var sh_w: float = 34.0 if style != "child_girl" else 26.0
	var shoulder_poly := PackedVector2Array([
		Vector2(cx - sh_w, bot_y),
		Vector2(cx - sh_w + 5.0, sh_y + 4.0),
		Vector2(cx - 12.0, sh_y - 2.0),
		Vector2(cx + 12.0, sh_y - 2.0),
		Vector2(cx + sh_w - 5.0, sh_y + 4.0),
		Vector2(cx + sh_w, bot_y),
	])
	canvas.draw_colored_polygon(shoulder_poly, Color(coat, alpha))
	# 立体衣肩明暗
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 3.0, sh_y - 1.0), Vector2(cx + 12.0, sh_y - 2.0),
		Vector2(cx + sh_w - 5.0, sh_y + 4.0), Vector2(cx + sh_w, bot_y), Vector2(cx + 5.0, bot_y),
	]), Color(coat.darkened(0.22), 0.55 * alpha))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - sh_w, bot_y), Vector2(cx - sh_w + 5.0, sh_y + 4.0),
		Vector2(cx - 12.0, sh_y - 2.0), Vector2(cx - 14.0, bot_y),
	]), Color(coat.lightened(0.16), 0.35 * alpha))
	# 内衬领口
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 11.0, sh_y - 2.0), Vector2(cx + 11.0, sh_y - 2.0), Vector2(cx, sh_y + 15.0),
	]), Color(shirt, alpha))
	canvas.draw_line(Vector2(cx - 12.5, sh_y - 1.0), Vector2(cx, sh_y + 15.5), Color(coat.lightened(0.18), alpha), 2.2, true)
	canvas.draw_line(Vector2(cx + 12.5, sh_y - 1.0), Vector2(cx, sh_y + 15.5), Color(coat.lightened(0.14), alpha), 2.2, true)

	if prof.has("apron"):
		var ap_c: Color = prof.get("apron", Color("#ddd4c3")) as Color
		canvas.draw_rect(Rect2(cx - 15.0, sh_y + 11.0, 30.0, bot_y - (sh_y + 11.0)), Color(ap_c, alpha))
		canvas.draw_line(Vector2(cx - 12.0, sh_y + 11.0), Vector2(cx - 11.0, sh_y - 1.0), Color(ap_c, alpha), 3.0)
		canvas.draw_line(Vector2(cx + 12.0, sh_y + 11.0), Vector2(cx + 11.0, sh_y - 1.0), Color(ap_c, alpha), 3.0)
	if prof.has("scarf"):
		var sc_c: Color = prof.get("scarf", Color("#e6d5b5")) as Color
		var sc_r := Rect2(cx - 17.0, sh_y - 6.0, 34.0, 10.5)
		canvas.draw_rect(sc_r, Color(sc_c, alpha))
		canvas.draw_rect(Rect2(cx + 4.0, sh_y + 3.0, 9.0, bot_y - (sh_y + 3.0)), Color(sc_c.darkened(0.08), alpha))
		canvas.draw_rect(sc_r, Color(INK, alpha), false, 1.3)
	if bool(prof.get("guitar_strap", false)) or bool(prof.get("bag_strap", false)):
		var strap_c: Color = Color("#5e3c26") if bool(prof.get("guitar_strap", false)) else Color("#6e7f70")
		canvas.draw_line(Vector2(cx - 21.0, sh_y + 1.0), Vector2(cx + 12.0, bot_y), Color(strap_c, alpha), 5.2, true)
		canvas.draw_line(Vector2(cx - 21.0, sh_y + 1.0), Vector2(cx + 12.0, bot_y), Color(strap_c.lightened(0.22), 0.55 * alpha), 1.4, true)
	canvas.draw_polyline(shoulder_poly, Color(INK, alpha), 1.5, true)

	# 5) 颈部与柔和下颌影
	canvas.draw_rect(Rect2(cx - 6.5, head_c.y + 16.0, 13.0, 15.0), Color(skin.darkened(0.06), alpha))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 6.5, head_c.y + 19.0), Vector2(cx + 6.5, head_c.y + 19.0), Vector2(cx, head_c.y + 26.0),
	]), Color(skin_sh, 0.55 * alpha))

	# 6) 雕塑感椭圆脸型 + 双耳 + 温暖腮红
	canvas.draw_circle(head_c + Vector2(-hr_x + 0.5, 2.5), 4.2, Color(skin.darkened(0.06), alpha))
	canvas.draw_circle(head_c + Vector2(hr_x - 0.5, 2.5), 4.2, Color(skin.darkened(0.06), alpha))
	canvas.draw_set_transform(head_c, 0.0, Vector2(1.0, hr_y / hr_x))
	canvas.draw_circle(Vector2.ZERO, hr_x, Color(skin, alpha))
	canvas.draw_arc(Vector2(1.2, 1.0), hr_x * 0.88, -0.1, PI * 0.72, 18, Color(skin_sh, 0.34 * alpha), 2.8, true)
	canvas.draw_arc(Vector2.ZERO, hr_x, 0.0, TAU, 26, Color(INK, alpha), 1.6, true)
	canvas.draw_set_transform(Vector2.ZERO)

	# 腮红（flustered/warm/happy 加浓）
	var blush_a: float = 0.44 if emotion in ["flustered", "happy", "warm"] else 0.24
	canvas.draw_circle(head_c + Vector2(-11.0, 6.0), 4.5, Color(0.88, 0.50, 0.44, blush_a * alpha))
	canvas.draw_circle(head_c + Vector2(11.0, 6.0), 4.5, Color(0.88, 0.50, 0.44, blush_a * alpha))

	# 7) 细腻神采五官（眼白 + 虹膜 + 高光 + 上睫毛 + 8 种情绪眉眼与嘴型）
	var eye_y: float = head_c.y + 1.5
	var ex_l: float = head_c.x - 8.2
	var ex_r: float = head_c.x + 8.2

	if blinking or emotion == "happy":
		var arc_start: float = PI * 1.12 if emotion == "happy" else PI * 0.14
		var arc_end: float = PI * 1.88 if emotion == "happy" else PI * 0.86
		var ay_o: float = 2.0 if emotion == "happy" else -1.0
		canvas.draw_arc(Vector2(ex_l, eye_y + ay_o), 4.2, arc_start, arc_end, 10, Color(INK, alpha), 1.8, true)
		canvas.draw_arc(Vector2(ex_r, eye_y + ay_o), 4.2, arc_start, arc_end, 10, Color(INK, alpha), 1.8, true)
	else:
		var iris_r: float = 3.2 if emotion == "shocked" else 3.6
		var eye_h: float = 0.82 if emotion == "stern" else 1.0
		for ex in [ex_l, ex_r]:
			# 柔和眼白与深茶色虹膜
			canvas.draw_set_transform(Vector2(ex, eye_y), 0.0, Vector2(1.15, eye_h))
			canvas.draw_circle(Vector2.ZERO, 4.1, Color(0.98, 0.96, 0.92, 0.92 * alpha))
			canvas.draw_circle(Vector2(0.0, 0.2), iris_r, Color(0.18, 0.14, 0.14, alpha))
			canvas.draw_circle(Vector2(-1.1, -1.2), 1.35, Color(1.0, 0.99, 0.96, 0.96 * alpha))
			canvas.draw_circle(Vector2(1.0, 1.1), 0.65, Color(0.95, 0.90, 0.80, 0.62 * alpha))
			canvas.draw_set_transform(Vector2.ZERO)
			# 上睫毛弧线
			canvas.draw_arc(Vector2(ex, eye_y + 1.0), 5.0, PI * 1.14, PI * 1.86, 10, Color(INK, alpha), 1.9, true)
			if emotion == "sad":
				# 微润眼角泪光
				canvas.draw_circle(Vector2(ex + (2.5 if ex == ex_l else -2.5), eye_y + 3.0), 1.2, Color(0.75, 0.90, 1.0, 0.72 * alpha))

	# 眉毛
	var brow_w: float = 2.4 if bool(prof.get("thick_brows", false)) else 1.6
	var bt: float = 0.0
	var by_shift: float = 0.0
	match emotion:
		"angry": bt = 3.2; by_shift = 1.2
		"stern": bt = 2.0; by_shift = 0.8
		"sad", "flustered": bt = -2.6; by_shift = -0.6
		"shocked": bt = -1.2; by_shift = -2.4
		"warm", "happy": bt = -0.8; by_shift = -1.0
	canvas.draw_line(Vector2(ex_l - 4.4, eye_y - 7.5 + by_shift - bt * 0.4), Vector2(ex_l + 4.0, eye_y - 7.5 + by_shift + bt), Color(hair.darkened(0.12), alpha), brow_w, true)
	canvas.draw_line(Vector2(ex_r - 4.0, eye_y - 7.5 + by_shift + bt), Vector2(ex_r + 4.4, eye_y - 7.5 + by_shift - bt * 0.4), Color(hair.darkened(0.12), alpha), brow_w, true)

	# 鼻尖柔和光影 + 嘴巴（打字机说话时自然张合）
	canvas.draw_line(Vector2(cx, eye_y + 3.5), Vector2(cx + 1.4, eye_y + 6.8), Color(skin_sh, 0.85 * alpha), 1.3, true)
	var mp := Vector2(cx, head_c.y + 13.0)
	var talk_open: bool = typing and fmod(elapsed * 9.5, 1.0) > 0.42
	if talk_open:
		var mh: float = 3.2 if emotion in ["angry", "shocked", "happy"] else 2.2
		canvas.draw_set_transform(mp, 0.0, Vector2(1.4, mh / 2.6))
		canvas.draw_circle(Vector2.ZERO, 2.6, Color(0.62, 0.30, 0.28, alpha))
		canvas.draw_arc(Vector2.ZERO, 2.6, 0.0, TAU, 12, Color(INK, 0.75 * alpha), 1.0)
		canvas.draw_set_transform(Vector2.ZERO)
	elif emotion in ["warm", "happy"]:
		canvas.draw_arc(mp - Vector2(0.0, 2.8), 5.4, 0.28, PI - 0.28, 10, Color(0.56, 0.28, 0.25, alpha), 1.6, true)
	elif emotion == "angry":
		canvas.draw_arc(mp + Vector2(0.0, 3.2), 5.0, PI + 0.32, TAU - 0.32, 10, Color(0.56, 0.26, 0.24, alpha), 1.7, true)
	elif emotion == "sad":
		canvas.draw_arc(mp + Vector2(0.0, 3.2), 4.2, PI + 0.42, TAU - 0.42, 10, Color(0.56, 0.30, 0.28, alpha), 1.4, true)
	elif emotion == "shocked":
		canvas.draw_circle(mp, 2.4, Color(0.60, 0.30, 0.28, alpha))
	else:
		canvas.draw_line(mp + Vector2(-4.2, 0.2), mp + Vector2(4.2, -0.3), Color(0.56, 0.30, 0.28, alpha), 1.5, true)

	# 8) 眼镜（吴叔 / 售票员）
	if bool(prof.get("glasses", false)):
		var gl := Rect2(ex_l - 6.8, eye_y - 5.2, 13.6, 10.6)
		var gr := Rect2(ex_r - 6.8, eye_y - 5.2, 13.6, 10.6)
		canvas.draw_rect(gl, Color(0.78, 0.89, 0.96, 0.28 * alpha))
		canvas.draw_rect(gr, Color(0.78, 0.89, 0.96, 0.28 * alpha))
		canvas.draw_line(gl.position + Vector2(2.2, 8.2), gl.position + Vector2(7.5, 2.0), Color(1.0, 1.0, 1.0, 0.56 * alpha), 1.6)
		canvas.draw_line(gr.position + Vector2(2.2, 8.2), gr.position + Vector2(7.5, 2.0), Color(1.0, 1.0, 1.0, 0.56 * alpha), 1.6)
		canvas.draw_rect(gl, Color(0.32, 0.26, 0.20, alpha), false, 1.8)
		canvas.draw_rect(gr, Color(0.32, 0.26, 0.20, alpha), false, 1.8)
		canvas.draw_line(Vector2(gl.end.x, eye_y - 0.8), Vector2(gr.position.x, eye_y - 0.8), Color(0.32, 0.26, 0.20, alpha), 1.7)

	# 9) 层次感主发冠 + 立体刘海分束 + 发顶高光 + 鬓角白发/发夹/制服帽
	var hair_poly := PackedVector2Array([
		head_c + Vector2(-hr_x - 2.4, 2.0),
		head_c + Vector2(-hr_x - 1.5, -14.0),
		head_c + Vector2(-10.0, -hr_y - 4.2),
		head_c + Vector2(8.0, -hr_y - 4.2),
		head_c + Vector2(hr_x + 1.5, -13.5),
		head_c + Vector2(hr_x + 2.4, 2.0),
		head_c + Vector2(hr_x - 1.8, -5.0),
		head_c + Vector2(10.0, -13.0),
		head_c + Vector2(3.5, -6.5),
		head_c + Vector2(-2.0, -13.5),
		head_c + Vector2(-8.0, -6.0),
		head_c + Vector2(-hr_x + 2.0, -5.0),
	])
	canvas.draw_colored_polygon(hair_poly, Color(hair, alpha))
	canvas.draw_arc(head_c + Vector2(0.0, -5.5), hr_x * 0.88, PI * 1.16, PI * 1.84, 14, Color(hair.lightened(0.28), 0.44 * alpha), 2.8, true)
	canvas.draw_polyline(hair_poly, Color(INK, alpha), 1.5, true)

	if bool(prof.get("gray_temples", false)):
		canvas.draw_line(head_c + Vector2(-hr_x - 0.4, -7.0), head_c + Vector2(-hr_x + 1.8, 3.0), Color(0.88, 0.90, 0.87, alpha), 3.4, true)
		canvas.draw_line(head_c + Vector2(hr_x + 0.4, -7.0), head_c + Vector2(hr_x - 1.8, 3.0), Color(0.88, 0.90, 0.87, alpha), 3.4, true)
	if bool(prof.get("hairclip", false)):
		canvas.draw_rect(Rect2(head_c.x + 8.5, head_c.y - 14.5, 7.5, 3.6), Color(Color("#d95346"), alpha))
	if bool(prof.get("cap", false)):
		canvas.draw_colored_polygon(PackedVector2Array([
			head_c + Vector2(-22.0, -13.0), head_c + Vector2(-17.0, -28.0),
			head_c + Vector2(17.0, -28.0), head_c + Vector2(22.0, -13.0),
		]), Color(Color("#2d4357"), alpha))
		canvas.draw_rect(Rect2(head_c.x - 24.0, head_c.y - 15.0, 48.0, 4.0), Color(Color("#1f2e3b"), alpha))
		canvas.draw_circle(head_c + Vector2(0.0, -20.5), 3.0, Color(GOLD, alpha))

	# 10) 情绪微粒点缀（flustered 汗滴 / angry 怒气筋 / warm 暖星光）
	if emotion == "flustered":
		var sp_pt := head_c + Vector2(18.0, -10.0)
		canvas.draw_circle(sp_pt, 3.0, Color(0.54, 0.82, 0.96, 0.88 * alpha))
		canvas.draw_colored_polygon(PackedVector2Array([sp_pt + Vector2(0.0, -6.0), sp_pt + Vector2(2.6, 0.0), sp_pt + Vector2(-2.6, 0.0)]), Color(0.54, 0.82, 0.96, 0.88 * alpha))
	elif emotion == "warm" or emotion == "happy":
		var gp: float = 0.5 + 0.5 * sin(elapsed * 4.0)
		var st_p := inner.position + Vector2(14.0, 14.0)
		canvas.draw_line(st_p + Vector2(-4.0, 0.0), st_p + Vector2(4.0, 0.0), Color(GOLD, 0.72 * gp * alpha), 1.4)
		canvas.draw_line(st_p + Vector2(0.0, -4.0), st_p + Vector2(0.0, 4.0), Color(GOLD, 0.72 * gp * alpha), 1.4)

	# 11) 画框双线金饰与底角微妙暗角
	canvas.draw_rect(Rect2(inner.position.x, inner.end.y - 14.0, inner.size.x, 14.0), Color(0.06, 0.08, 0.10, 0.38 * alpha))
	canvas.draw_rect(card_rect, Color(GOLD, 0.82 * alpha), false, 1.8)
	canvas.draw_rect(inner, Color(GOLD_DIM, 0.45 * alpha), false, 1.0)
	if font != null and not role_txt.is_empty():
		var short_role: String = role_txt.split("·")[0].strip_edges()
		canvas.draw_string(font, Vector2(inner.position.x + 4.0, inner.end.y - 3.5), short_role, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x - 8.0, 10, Color(PAPER, 0.88 * alpha))

	return role_txt
