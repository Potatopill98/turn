extends Control

## 第二幕「白昼与提灯人」多模式交互查看器（全程序化绘制 + 清晰中文排版）
## 支持模式：
## - "logbook_day"   : 蓝皮修灯记录（白昼强光反光，第 1~4 页字迹被眩光吞没）
## - "logbook_night" : 蓝皮修灯记录（提灯暖光全显，逐年发抖笔迹 + 45° 顺时针逐笔旋转）
## - "circuit_books" : 工具棚两本翻旧电工教材（含并联接线法与胶布受潮批注）
## - "hairpin"       : 工具棚缝隙里的褪色小女孩发卡
## - "warning_sign"  : 游乐场暗角被照亮的锈蚀安全警示牌（2023年09月12日）

signal night_logbook_completed
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")

const KEY_DATE := "2023年09月12日"
const TOTAL_PAGES: int = 5
const WRAP_FLAGS: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND

const PAGE_YEARS: Array[String] = [
	"封面与首页",
	"2023年秋 · 第一年",
	"2024年 · 第二年",
	"2025年 · 第三年",
	"2026年秋 · 最近几页",
]

const PAGE_ANGLES_DEG: Array[float] = [0.0, 0.0, 45.0, 90.0, 135.0]
const PAGE_ANGLE_LABELS: Array[String] = ["", "偏转 0°", "偏转 +45°", "偏转 +90°", "偏转 +135°"]

const PAGE_STROKE_CAPTIONS_DAY: Array[String] = [
	"",
	"第一笔 · 顺时针基准 0°",
	"第二笔 · 顺时针偏转 +45°",
	"第三笔 · 顺时针偏转 +90°",
	"第四笔 · 顺时针偏转 +135°",
]

const PAGE_STROKE_CAPTIONS_NIGHT: Array[String] = [
	"",
	"第一笔（孙·子旁起笔）· 顺时针 0°",
	"第二笔（孙·小旁落钩）· 顺时针 +45°",
	"第三笔（女·撇点折笔）· 顺时针 +90°",
	"第四笔（女·收横合印）· 顺时针 +135°",
]

const NIGHT_LOG_ENTRIES: Array = [
	[],
	[
		"2023.09.12  开始学电路，把东头第一盏灯拆开看了。",
		"2023.09.18  修秋千。螺丝换了半圈还是松。",
		"2023.10.04  学习并修路灯。每天一行。",
	],
	[
		"2024.03.11  修路灯。换了三号灯罩，胶布缠紧。",
		"2024.08.22  换链子。亮着的灯也挨个试了一遍，怕夜里又灭。",
		"2024.11.19  天冷，手有点抖，还是每天过来。",
	],
	[
		"2025.04.06  修灯、摸秋千、绕一圈。孩子还是不来。",
		"2025.09.12  三年了。要是我那时候早点看见……",
	],
	[
		"修灯。修灯。换线。别再黑着了。",
		"亮着的时候，好像还来得及。",
	],
]

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer

var mode: String = "logbook_day"
var page_idx: int = 0
var night_read_completed: bool = false
var _anim_time: float = 0.0
var _page_flash: float = 0.0
var _ui_built: bool = false

var _close_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _status_label: Label


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_setup()
	_sync_ui()


func _ensure_setup() -> void:
	if font == null:
		font = ThemeKit.font()
	if hand_font == null:
		hand_font = ThemeKit.hand()
	if sfx_player == null:
		sfx_player = AudioStreamPlayer.new()
		add_child(sfx_player)
	if not _ui_built:
		_build_buttons()
		_ui_built = true


func _build_buttons() -> void:
	_close_btn = ThemeKit.make_button("合上 [Esc]", 13, 118.0, 34.0)
	_close_btn.position = Vector2(776.0, 36.0)
	_close_btn.pressed.connect(func() -> void:
		_play_sfx("page", -16.0, 0.92)
		closed.emit()
	)
	add_child(_close_btn)

	_prev_btn = ThemeKit.make_button("上一页 [A]", 14, 122.0, 38.0)
	_prev_btn.position = Vector2(68.0, 520.0)
	_prev_btn.pressed.connect(prev_page)
	add_child(_prev_btn)

	_next_btn = ThemeKit.make_button("下一页 [D]", 14, 122.0, 38.0)
	_next_btn.position = Vector2(202.0, 520.0)
	_next_btn.pressed.connect(next_page)
	add_child(_next_btn)

	_status_label = ThemeKit.make_label("", 13, ThemeKit.PAPER, 550.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_status_label.position = Vector2(342.0, 524.0)
	_status_label.size = Vector2(550.0, 38.0)
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_status_label)


func open_mode(target_mode: String) -> void:
	_ensure_setup()
	match target_mode:
		"logbook_day", "logbook_night", "circuit_books", "hairpin", "warning_sign":
			mode = target_mode
		_:
			mode = "logbook_day"
	page_idx = 0
	_page_flash = 0.0
	if mode == "logbook_day" or mode == "logbook_night":
		_play_sfx("page_turn", -14.0, 1.0, "page")
	elif mode == "circuit_books":
		_play_sfx("paper_rustle", -15.0, 1.0, "page")
	elif mode == "hairpin":
		_play_sfx("latch", -17.0, 1.15, "tick")
	elif mode == "warning_sign":
		_play_sfx("lantern_warm", -15.0, 1.0, "watch_chime")
	_sync_ui()


func get_current_mode() -> String:
	return mode


func get_page_index() -> int:
	return page_idx


func prev_page() -> void:
	if not _is_logbook_mode():
		return
	if page_idx > 0:
		_go_to_page(page_idx - 1)


func next_page() -> void:
	if not _is_logbook_mode():
		return
	if page_idx < TOTAL_PAGES - 1:
		_go_to_page(page_idx + 1)


func _go_to_page(target_page: int) -> void:
	var clamped: int = clampi(target_page, 0, TOTAL_PAGES - 1)
	if clamped == page_idx:
		return
	page_idx = clamped
	_page_flash = 1.0
	_play_sfx("page_turn", -14.0, 0.96 + float(page_idx) * 0.03, "page")
	if mode == "logbook_night" and page_idx == TOTAL_PAGES - 1:
		_trigger_night_completion()
	_sync_ui()


func _trigger_night_completion() -> void:
	if mode != "logbook_night":
		return
	if not night_read_completed:
		night_read_completed = true
		if TurnState != null:
			TurnState.note_progress()
		_play_sfx("lantern_warm", -13.0, 1.0, "watch_chime")
		night_logbook_completed.emit()


func complete_night_read_for_test() -> void:
	open_mode("logbook_night")
	for p: int in range(1, TOTAL_PAGES):
		_go_to_page(p)


func _is_logbook_mode() -> bool:
	return mode == "logbook_day" or mode == "logbook_night"


func _sync_ui() -> void:
	if not _ui_built:
		return
	var is_book: bool = _is_logbook_mode()
	_prev_btn.visible = is_book
	_next_btn.visible = is_book
	if is_book:
		_prev_btn.disabled = page_idx <= 0
		_next_btn.disabled = page_idx >= TOTAL_PAGES - 1
		_status_label.position = Vector2(342.0, 520.0)
		_status_label.size = Vector2(550.0, 38.0)
		_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if mode == "logbook_day":
			if page_idx == 0:
				_status_label.text = "翻开内页看看，白天的日头正斜照在纸面上。"
				_status_label.add_theme_color_override("font_color", Color("#dfd4bc"))
			else:
				_status_label.text = "正午强光正对纸面，字迹被反光糊成一片，白天看不清后面写的内容。"
				_status_label.add_theme_color_override("font_color", Color("#f2d085"))
		else:
			if page_idx == TOTAL_PAGES - 1 or night_read_completed:
				_status_label.text = "读完三年记录：他每晚都来，在这里守了三年。"
				_status_label.add_theme_color_override("font_color", Color("#a9d99e"))
			else:
				_status_label.text = "提灯暖光照透纸面 · 第 %d / %d 页（按 [D] 或 [E] 向后翻页）" % [page_idx + 1, TOTAL_PAGES]
				_status_label.add_theme_color_override("font_color", ThemeKit.GOLD)
	else:
		_status_label.position = Vector2(68.0, 520.0)
		_status_label.size = Vector2(824.0, 38.0)
		_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		match mode:
			"circuit_books":
				_status_label.text = "两本电工入门教材从 2023 年秋起被翻旧——他原本并不是电工，是为了路灯从头学的。"
				_status_label.add_theme_color_override("font_color", ThemeKit.GOLD)
			"hairpin":
				_status_label.text = "工具棚板缝里拾到的褪色小女孩发卡：淡粉珐琅微微磨白，金属弹片已经松动。"
				_status_label.add_theme_color_override("font_color", Color("#ebc4be"))
			"warning_sign":
				_status_label.text = "立牌日期 2023年09月12日 —— 与老周蓝色笔记本第一页写下「开始学电路」的日期完全一致。"
				_status_label.add_theme_color_override("font_color", Color("#a9d99e"))
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	if _page_flash > 0.0:
		_page_flash = maxf(0.0, _page_flash - delta * 4.5)
	if mode == "logbook_night" or mode == "warning_sign" or _page_flash > 0.0:
		queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
	match code:
		KEY_ESCAPE:
			_play_sfx("page", -16.0, 0.92)
			closed.emit()
			get_viewport().set_input_as_handled()
		KEY_A, KEY_LEFT:
			if _is_logbook_mode():
				prev_page()
				get_viewport().set_input_as_handled()
		KEY_D, KEY_RIGHT:
			if _is_logbook_mode():
				next_page()
				get_viewport().set_input_as_handled()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if _is_logbook_mode():
				if page_idx < TOTAL_PAGES - 1:
					next_page()
				else:
					if mode == "logbook_night":
						_trigger_night_completion()
					closed.emit()
			else:
				closed.emit()
			get_viewport().set_input_as_handled()


func _load_sfx(clip_name: String, fallback_clip: String = "") -> AudioStream:
	var candidates: Array[String] = [
		"res://audio/act2/" + clip_name + ".wav",
		"res://audio/prologue/" + clip_name + ".wav",
	]
	if not fallback_clip.is_empty():
		candidates.append("res://audio/act2/" + fallback_clip + ".wav")
		candidates.append("res://audio/prologue/" + fallback_clip + ".wav")
		candidates.append("res://audio/act1/" + fallback_clip + ".wav")
	for path: String in candidates:
		if ResourceLoader.exists(path):
			var loaded: Resource = load(path)
			if loaded is AudioStream:
				return loaded as AudioStream
	return null


func _play_sfx(clip_name: String, db: float = -14.0, pitch: float = 1.0, fallback_clip: String = "") -> void:
	if sfx_player == null or not is_inside_tree():
		return
	var st: AudioStream = _load_sfx(clip_name, fallback_clip)
	if st != null:
		sfx_player.stream = st
		sfx_player.volume_db = db
		sfx_player.pitch_scale = pitch
		sfx_player.play()


func _draw() -> void:
	if font == null:
		font = ThemeKit.font()
	if hand_font == null:
		hand_font = ThemeKit.hand()

	var is_night: bool = mode == "logbook_night" or mode == "warning_sign"
	var backdrop_col: Color = Color(0.02, 0.03, 0.06, 0.92) if is_night else Color(0.05, 0.06, 0.07, 0.88)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), backdrop_col)

	var frame_rect := Rect2(44.0, 22.0, 872.0, 556.0)
	var frame_bg: Color = Color("#181f2a") if is_night else Color("#242c31")
	var frame_border: Color = ThemeKit.GOLD if mode == "logbook_night" else ThemeKit.GOLD_DIM
	draw_rect(frame_rect, frame_bg)
	draw_rect(frame_rect, frame_border, false, 1.8)
	draw_rect(frame_rect.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, frame_rect, ThemeKit.GOLD, 12.0, 2.0)

	match mode:
		"logbook_day":
			_draw_logbook(false)
		"logbook_night":
			_draw_logbook(true)
		"circuit_books":
			_draw_circuit_books()
		"hairpin":
			_draw_hairpin()
		"warning_sign":
			_draw_warning_sign()


# ==============================================================================
# 1. HERO PROP: 蓝皮修灯记录（昼夜信息差 + 首页钟表盘顺时针回望 + 一页一笔顺时针 45°）
# ==============================================================================
func _draw_logbook(is_night: bool) -> void:
	var year_label: String = PAGE_YEARS[page_idx]
	var title_str: String = "老周的蓝皮修灯记录 · 夜色提灯重读" if is_night else "老周的蓝皮修灯记录 · 正午查看"
	var sub_str: String = "第 %d / %d 页 · %s" % [page_idx + 1, TOTAL_PAGES, year_label]
	draw_string(font, Vector2(68.0, 54.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD if is_night else Color("#e6d5b3"))
	draw_string(font, Vector2(68.0, 80.0), sub_str, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 14, ThemeKit.PAPER_DIM)

	# 顶部页码小点进度条（x=530..746，完全避开关闭按钮 x=776）
	for i: int in range(TOTAL_PAGES):
		var dx: float = 592.0 + float(i) * 32.0
		var dy: float = 74.0
		var active: bool = i == page_idx
		var dot_col: Color = ThemeKit.GOLD if active else Color("#52606b")
		draw_circle(Vector2(dx, dy), 5.5 if active else 3.8, dot_col)
		if i < TOTAL_PAGES - 1:
			draw_line(Vector2(dx + 7.0, dy), Vector2(dx + 25.0, dy), Color("#46545e"), 1.2)

	var book_rect := Rect2(88.0, 102.0, 784.0, 398.0)

	# 夜晚提灯暖色外晕（映照在背景桌面与书页边缘）
	if is_night:
		var flicker: float = 1.0 + sin(_anim_time * 2.9) * 0.03 + sin(_anim_time * 7.1) * 0.015
		var glow_center := Vector2(480.0, 290.0)
		draw_circle(glow_center, 315.0 * flicker, Color(0.95, 0.72, 0.34, 0.07))
		draw_circle(glow_center, 235.0 * flicker, Color(0.98, 0.78, 0.42, 0.09))
		draw_circle(glow_center, 150.0 * flicker, Color(1.0, 0.84, 0.52, 0.08))

	# 书本底影与硬皮外边
	draw_rect(Rect2(book_rect.position + Vector2(8.0, 9.0), book_rect.size), Color(0.0, 0.0, 0.0, 0.45))
	var cover_outer_col: Color = Color("#21354a") if is_night else Color("#2f4b68")
	draw_rect(book_rect, cover_outer_col)
	draw_rect(book_rect, Color("#172736"), false, 2.0)

	if page_idx == 0:
		_draw_logbook_page_zero(book_rect, is_night)
	else:
		_draw_logbook_inner_spread(book_rect, is_night)

	# 翻页瞬间淡淡纸光过渡
	if _page_flash > 0.01:
		draw_rect(book_rect, Color(1.0, 0.96, 0.86, _page_flash * 0.14))


func _draw_logbook_page_zero(book_rect: Rect2, is_night: bool) -> void:
	var left_r := Rect2(book_rect.position.x + 8.0, book_rect.position.y + 8.0, 378.0, book_rect.size.y - 16.0)
	var right_r := Rect2(book_rect.position.x + 398.0, book_rect.position.y + 8.0, 378.0, book_rect.size.y - 16.0)

	# 左侧：磨损脱皮的蓝色硬壳封面
	var cover_col: Color = Color("#243b54") if is_night else Color("#335375")
	draw_rect(left_r, cover_col)
	draw_rect(left_r, Color("#182838"), false, 2.0)

	# 磨损脱皮边角（露出底下泛黄硬纸板底色）
	var peel_tl := PackedVector2Array([
		left_r.position,
		left_r.position + Vector2(36.0, 0.0),
		left_r.position + Vector2(18.0, 14.0),
		left_r.position + Vector2(0.0, 34.0),
	])
	draw_colored_polygon(peel_tl, Color("#96866e"))
	var peel_bl := PackedVector2Array([
		Vector2(left_r.position.x, left_r.end.y),
		Vector2(left_r.position.x + 28.0, left_r.end.y),
		Vector2(left_r.position.x + 12.0, left_r.end.y - 16.0),
		Vector2(left_r.position.x, left_r.end.y - 30.0),
	])
	draw_colored_polygon(peel_bl, Color("#8a7b64"))
	# 封面磨白细划痕与装订压线
	draw_line(Vector2(left_r.end.x - 22.0, left_r.position.y + 4.0), Vector2(left_r.end.x - 22.0, left_r.end.y - 4.0), Color("#18293a"), 3.0)
	draw_line(Vector2(left_r.end.x - 16.0, left_r.position.y + 4.0), Vector2(left_r.end.x - 16.0, left_r.end.y - 4.0), Color("#4f7396", 0.35), 1.4)
	draw_line(left_r.position + Vector2(36.0, 56.0), left_r.position + Vector2(92.0, 74.0), Color("#9eb2c4", 0.16), 1.5)
	draw_line(left_r.position + Vector2(280.0, 336.0), left_r.position + Vector2(344.0, 314.0), Color("#9eb2c4", 0.15), 1.4)

	# 首页钟表盘（12刻度 + 指针 + 外圈顺时针缠绕箭头 —— "Turn / 角度与方向" 核心意象）
	var dial_center := Vector2(left_r.position.x + 180.0, left_r.position.y + 180.0)
	var dial_r: float = 84.0
	var brass_col: Color = Color("#e0c286") if is_night else Color("#cad4de")
	var brass_dim: Color = Color("#9e875c") if is_night else Color("#8096ab")

	draw_circle(dial_center, dial_r, Color("#1b2e42"))
	draw_arc(dial_center, dial_r, 0.0, TAU, 56, brass_col, 2.4, true)
	draw_arc(dial_center, dial_r - 9.0, 0.0, TAU, 48, Color(brass_dim, 0.55), 1.1, true)

	# 12 个表盘刻度
	for h: int in range(12):
		var a: float = -PI * 0.5 + float(h) * (TAU / 12.0)
		var is_major: bool = (h % 3 == 0)
		var r_in: float = dial_r - (17.0 if is_major else 12.0)
		var r_out: float = dial_r - 3.0
		var p0 := dial_center + Vector2(cos(a), sin(a)) * r_in
		var p1 := dial_center + Vector2(cos(a), sin(a)) * r_out
		draw_line(p0, p1, brass_col if is_major else brass_dim, 2.4 if is_major else 1.3, true)

	# 时针与分针（指向 9:12，暗合 09月12日）
	var hour_angle: float = -PI * 0.5 + (9.2 / 12.0) * TAU
	var min_angle: float = -PI * 0.5 + (12.0 / 60.0) * TAU
	draw_line(dial_center, dial_center + Vector2(cos(hour_angle), sin(hour_angle)) * 42.0, brass_col, 3.4, true)
	draw_line(dial_center, dial_center + Vector2(cos(min_angle), sin(min_angle)) * 60.0, Color("#f2e3c2"), 2.1, true)
	draw_circle(dial_center, 4.8, brass_col)
	draw_circle(dial_center, 2.0, Color("#1b2e42"))

	# 外圈顺时针缠绕箭头（从 -125° 顺时针扫过 295° 到 +170°）
	var wrap_r: float = 104.0
	var arc_start: float = deg_to_rad(-125.0)
	var arc_end: float = deg_to_rad(170.0)
	draw_arc(dial_center, wrap_r, arc_start, arc_end, 52, ThemeKit.GOLD if is_night else Color("#e4cfa0"), 3.0, true)
	# 顺时针箭头尖端（切线方向：(-sin(a), cos(a))）
	var tip_pt := dial_center + Vector2(cos(arc_end), sin(arc_end)) * wrap_r
	var tangent := Vector2(-sin(arc_end), cos(arc_end)).normalized()
	var radial := Vector2(cos(arc_end), sin(arc_end)).normalized()
	var arrow_poly := PackedVector2Array([
		tip_pt + tangent * 12.0,
		tip_pt - tangent * 4.0 + radial * 8.0,
		tip_pt - tangent * 4.0 - radial * 8.0,
	])
	draw_colored_polygon(arrow_poly, ThemeKit.GOLD if is_night else Color("#e4cfa0"))

	# 封面底部烫印字样
	draw_string(font, Vector2(left_r.position.x + 16.0, left_r.end.y - 44.0), "旧蓝皮检修笔记本", HORIZONTAL_ALIGNMENT_CENTER, left_r.size.x - 42.0, 16, Color("#e8dcc2"))
	draw_string(font, Vector2(left_r.position.x + 16.0, left_r.end.y - 20.0), "表盘外圈顺时针回转印记", HORIZONTAL_ALIGNMENT_CENTER, left_r.size.x - 42.0, 12, Color("#9eb2c4"))

	# 中缝装订阴影
	draw_rect(Rect2(book_rect.position.x + 386.0, book_rect.position.y + 4.0, 12.0, book_rect.size.y - 8.0), Color("#111b26"))

	# 右侧：首页扉页
	var paper_col: Color = Color("#eadab8") if is_night else Color("#f3ebd8")
	draw_rect(right_r, paper_col)
	draw_rect(right_r, Color("#99886e"), false, 1.5)
	_draw_notebook_rules(right_r, 8, is_night)

	# 顶部角落隐约可见的起始日期 2023年09月12日
	var date_col: Color = Color("#7d5f44", 0.78) if is_night else Color("#7d6b56", 0.72)
	draw_string(font, Vector2(right_r.position.x + 22.0, right_r.position.y + 30.0), KEY_DATE, HORIZONTAL_ALIGNMENT_LEFT, 160.0, 13, date_col)
	draw_line(Vector2(right_r.position.x + 22.0, right_r.position.y + 35.0), Vector2(right_r.position.x + 132.0, right_r.position.y + 35.0), Color(date_col, 0.45), 1.0)

	# 右上角夹着的旧照：扎双辫小女孩的暖色褪色剪影（无面部特写）
	_draw_tucked_girl_photo(Vector2(right_r.end.x - 102.0, right_r.position.y + 114.0), is_night)

	# 扉页清晰题字：「修灯记录。每天一行。」
	var preface_y: float = right_r.position.y + 242.0
	draw_string(hand_font, Vector2(right_r.position.x + 28.0, preface_y), "「修灯记录。每天一行。」", HORIZONTAL_ALIGNMENT_LEFT, 330.0, 24, Color("#1f2933"))
	draw_line(Vector2(right_r.position.x + 36.0, preface_y + 12.0), Vector2(right_r.position.x + 298.0, preface_y + 12.0), Color("#6e5b46", 0.55), 1.6)
	draw_string(font, Vector2(right_r.position.x + 34.0, preface_y + 44.0), "—— 东头老周 记于路灯与游乐场旁", HORIZONTAL_ALIGNMENT_LEFT, 320.0, 14, Color("#574939"))

	var tip_text: String = "在暖灯下向后翻看 2023 ~ 2026 四年逐页记录 →" if is_night else "白昼日光很强，先往后翻页看看里面的字迹 →"
	draw_string(font, Vector2(right_r.position.x + 34.0, right_r.end.y - 28.0), tip_text, HORIZONTAL_ALIGNMENT_LEFT, 324.0, 13, Color("#735332") if is_night else Color("#6a5f52"))

	# 白天扉页边缘淡淡高光（不遮挡扉页文字，反光集中在第 1~4 页内文）
	if not is_night:
		var edge_glare := PackedVector2Array([
			Vector2(right_r.end.x - 74.0, right_r.position.y),
			Vector2(right_r.end.x, right_r.position.y),
			Vector2(right_r.end.x, right_r.position.y + 84.0),
		])
		draw_colored_polygon(edge_glare, Color(1.0, 0.99, 0.93, 0.28))
	else:
		_draw_lantern_paper_wash(book_rect)


func _draw_tucked_girl_photo(center: Vector2, is_night: bool) -> void:
	draw_set_transform(center, deg_to_rad(4.5), Vector2.ONE)
	var card := Rect2(-64.0, -76.0, 128.0, 152.0)
	var photo := Rect2(-54.0, -66.0, 108.0, 114.0)
	var ink_col := Color("#2a2220")

	# 1) 柔和双层投影与微泛黄拍立得相纸底卡
	draw_rect(Rect2(card.position + Vector2(6.0, 7.0), card.size), Color(0.14, 0.10, 0.07, 0.18))
	draw_rect(Rect2(card.position + Vector2(3.0, 4.0), card.size), Color(0.16, 0.12, 0.08, 0.28))
	var border_col: Color = Color("#f4ecda") if not is_night else Color("#e8d8b6")
	draw_rect(card, border_col)

	# 2) 晒褪色的 1998 盛夏晴空与金色逆光暖雾（不调用重置 transform 的辅助函数）
	var sky_top: Color = Color("#8fb2b9") if not is_night else Color("#809ea3")
	var sky_mid: Color = Color("#ded2aa") if not is_night else Color("#d2c298")
	var sky_low: Color = Color("#f4d69c") if not is_night else Color("#e6c486")
	ArtKit.draw_v_gradient(self, Rect2(photo.position.x, photo.position.y, photo.size.x, 42.0), sky_top, sky_mid, 6)
	ArtKit.draw_v_gradient(self, Rect2(photo.position.x, photo.position.y + 42.0, photo.size.x, 38.0), sky_mid, sky_low, 6)
	# 远处一小朵软绵盛夏浮云
	ArtKit.draw_cloud_cluster(self, Vector2(14.0, -48.0), 0.32, Color("#fcf6e4"), Color("#cbbda2"), 0.80)
	# 右上方逆光暖阳光晕与斜射金光柱
	ArtKit.draw_soft_glow(self, Vector2(36.0, -48.0), 34.0, Color("#fff2bd"), 0.44, 5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(18.0, -66.0), Vector2(54.0, -66.0), Vector2(24.0, 48.0), Vector2(-22.0, 48.0),
	]), Color(1.0, 0.94, 0.74, 0.16))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-2.0, -66.0), Vector2(12.0, -66.0), Vector2(-28.0, 48.0), Vector2(-42.0, 48.0),
	]), Color(1.0, 0.95, 0.78, 0.10))

	# 3) 远景草坡与被夏阳晒暖的游乐场土坪
	ArtKit.draw_v_gradient(self, Rect2(photo.position.x, 12.0, photo.size.x, 16.0), Color("#8da16d"), Color("#788c5b"), 4)
	ArtKit.draw_v_gradient(self, Rect2(photo.position.x, 26.0, photo.size.x, 22.0), Color("#cab082"), Color("#af9164"), 5)
	# 秋千与人物在沙地上的柔和圆影（直接绘制扁椭圆多边形，保持外层旋转）
	var sh_poly := PackedVector2Array()
	for si: int in range(12):
		var sa: float = TAU * float(si) / 12.0
		sh_poly.append(Vector2(2.0 + cos(sa) * 24.0, 39.0 + sin(sa) * 4.5))
	draw_colored_polygon(sh_poly, Color(0.28, 0.20, 0.12, 0.22))

	# 4) 左上角随风轻摇的迎光白杨枝叶（暖绿、金黄叶尖层次）
	draw_line(Vector2(-54.0, -54.0), Vector2(-18.0, -40.0), Color("#634b35"), 2.4, true)
	draw_line(Vector2(-46.0, -66.0), Vector2(-26.0, -48.0), Color("#634b35"), 1.8, true)
	draw_line(Vector2(-54.0, -34.0), Vector2(-34.0, -28.0), Color("#6b5139"), 1.6, true)
	var leaf_sh: Array = [
		[Vector2(-46.0, -52.0), 10.5], [Vector2(-32.0, -56.0), 10.0],
		[Vector2(-22.0, -44.0), 8.5], [Vector2(-44.0, -36.0), 9.0], [Vector2(-34.0, -30.0), 7.5],
	]
	for lf in leaf_sh:
		draw_circle(lf[0] as Vector2, float(lf[1]), Color("#5a7a4a", 0.90))
	var leaf_mid: Array = [
		[Vector2(-42.0, -56.0), 8.5], [Vector2(-28.0, -52.0), 8.0],
		[Vector2(-18.0, -41.0), 6.5], [Vector2(-40.0, -38.0), 7.2], [Vector2(-30.0, -29.0), 6.0],
	]
	for lm in leaf_mid:
		draw_circle(lm[0] as Vector2, float(lm[1]), Color("#83a65d", 0.88))
	var leaf_lit: Array = [
		[Vector2(-24.0, -50.0), 5.0], [Vector2(-15.0, -39.0), 4.2],
		[Vector2(-36.0, -40.0), 4.6], [Vector2(-26.0, -28.0), 3.8], [Vector2(-38.0, -58.0), 4.5],
	]
	for ll in leaf_lit:
		draw_circle(ll[0] as Vector2, float(ll[1]), Color("#cdd87e", 0.82))

	# 5) 蓝漆 A 字铁秋千架、双股铁链与微倾木坐板
	draw_line(Vector2(-32.0, -66.0), Vector2(-48.0, 48.0), Color("#4c7991"), 3.6, true)
	draw_line(Vector2(-30.8, -66.0), Vector2(-46.8, 48.0), Color("#85b1c7", 0.78), 1.1, true)
	draw_line(Vector2(-54.0, -62.0), Vector2(36.0, -62.0), Color("#3f687d"), 4.2, true)
	draw_line(Vector2(-54.0, -63.0), Vector2(36.0, -63.0), Color("#7da9bf"), 1.2, true)
	# 后链（右侧铁链，微微向前倾出荡起弧度）
	draw_line(Vector2(10.0, -62.0), Vector2(15.0, 14.0), Color("#58636b"), 1.7, true)
	for cli: int in range(11):
		var lt: float = float(cli) / 10.0
		var lp: Vector2 = Vector2(10.0, -57.0).lerp(Vector2(14.5, 11.0), lt)
		draw_circle(lp, 1.1, Color("#adb8bf", 0.85))
	# 木质秋千坐板
	var seat_poly := PackedVector2Array([
		Vector2(-18.0, 11.0), Vector2(21.0, 13.0), Vector2(20.0, 17.5), Vector2(-19.0, 15.5),
	])
	draw_colored_polygon(seat_poly, Color("#8a5d3a"))
	draw_line(Vector2(-17.0, 12.2), Vector2(20.0, 14.2), Color("#ba895c", 0.75), 1.3, true)
	draw_polyline(seat_poly, ink_col, 1.0, true)
	draw_line(seat_poly[3], seat_poly[0], ink_col, 1.0, true)

	# 6) 秋千上的小囡囡（统一温润插画比例：双辫红发带+红发卡、逆光向日葵黄荷叶裙、欢快前踢小红皮鞋）
	# 后侧小腿与前踢圆头小红皮鞋（踢向金色阳光！）
	draw_line(Vector2(10.0, 12.0), Vector2(26.0, 21.0), Color("#f5ecd8"), 4.0, true)
	draw_circle(Vector2(28.0, 22.0), 3.6, Color("#c43a32"))
	draw_circle(Vector2(29.8, 21.6), 2.8, Color("#c43a32"))
	draw_circle(Vector2(29.5, 20.5), 1.0, Color("#f7b2a6", 0.85))
	draw_arc(Vector2(28.5, 21.8), 3.5, 0.0, TAU, 10, ink_col, 0.85, true)
	# 前侧小腿与前踢小红皮鞋
	draw_line(Vector2(2.0, 13.0), Vector2(19.0, 26.0), Color("#faf2e2"), 4.2, true)
	draw_circle(Vector2(21.0, 27.2), 3.8, Color("#d14037"))
	draw_circle(Vector2(23.0, 26.8), 2.9, Color("#d14037"))
	draw_circle(Vector2(22.4, 25.5), 1.1, Color("#fab8ad", 0.90))
	draw_arc(Vector2(21.6, 27.0), 3.7, 0.0, TAU, 10, ink_col, 0.9, true)

	# 随风向后轻扬的左右两条小辫 + 鲜红小发带
	var braid_l := PackedVector2Array([
		Vector2(-9.0, -25.0), Vector2(-21.0, -18.0), Vector2(-26.0, -7.0), Vector2(-19.0, -5.0), Vector2(-11.0, -15.0),
	])
	var braid_r := PackedVector2Array([
		Vector2(9.0, -23.0), Vector2(17.0, -14.0), Vector2(16.0, -4.0), Vector2(11.0, -5.0), Vector2(8.0, -15.0),
	])
	draw_colored_polygon(braid_l, Color("#2c2321"))
	draw_colored_polygon(braid_r, Color("#2c2321"))
	draw_polyline(braid_l, ink_col, 0.9, true)
	draw_line(braid_l[4], braid_l[0], ink_col, 0.9, true)
	# 红发带结与飘尾
	draw_circle(Vector2(-10.5, -23.0), 2.4, Color("#d94b40"))
	draw_line(Vector2(-11.5, -22.0), Vector2(-16.0, -17.5), Color("#d94b40"), 1.6, true)
	draw_circle(Vector2(10.0, -21.5), 2.2, Color("#d94b40"))

	# 阳光下蓬松微扬的黄色荷叶边连衣裙（带奶白娃娃领、裙摆褶皱与金色逆光边！）
	var dress_poly := PackedVector2Array([
		Vector2(-7.0, -11.0), Vector2(8.0, -11.0),
		Vector2(18.0, 12.0), Vector2(2.0, 16.0), Vector2(-18.0, 12.5),
	])
	draw_colored_polygon(dress_poly, Color("#f2cf62"))
	# 裙褶暖影 + 右侧沐浴阳光的金色高亮边缘
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7.0, -11.0), Vector2(-2.0, -11.0), Vector2(-8.0, 14.0), Vector2(-18.0, 12.5),
	]), Color("#d1a33f", 0.55))
	draw_line(Vector2(8.0, -10.0), Vector2(17.5, 11.5), Color("#fff5c2", 0.85), 2.4, true)
	draw_line(Vector2(0.0, -4.0), Vector2(-2.0, 14.0), Color("#c99b38", 0.55), 1.1, true)
	draw_line(Vector2(5.0, -3.0), Vector2(9.0, 13.5), Color("#c99b38", 0.45), 1.1, true)
	# 奶油白娃娃领与荷叶边蕾丝裙脚
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, -11.0), Vector2(7.0, -11.0), Vector2(1.0, -5.0),
	]), Color("#faf4e6"))
	draw_polyline(PackedVector2Array([
		Vector2(-18.0, 12.5), Vector2(-10.0, 15.0), Vector2(2.0, 16.0), Vector2(11.0, 14.5), Vector2(18.0, 12.0),
	]), Color("#fbf5e4"), 1.8, true)
	draw_polyline(dress_poly, ink_col, 1.05, true)
	draw_line(dress_poly[4], dress_poly[0], ink_col, 1.05, true)

	# 伸向右链与左链的黄色泡泡袖小手
	draw_line(Vector2(7.0, -7.0), Vector2(14.0, 0.5), Color("#ecc655"), 4.2, true)
	draw_circle(Vector2(14.5, 0.5), 2.4, Color("#f2d2b5"))
	draw_arc(Vector2(14.5, 0.5), 2.4, 0.0, TAU, 8, ink_col, 0.8, true)

	# 温润插画比例小脸（欢笑弯弯眼、浅粉腮红、金色逆光发丝与小红发卡）
	var head_c := Vector2(1.0, -23.0)
	draw_circle(head_c, 10.6, Color("#f2d2b5"))
	draw_arc(head_c, 10.2, -0.55, 0.95, 10, Color("#fff5d4", 0.72), 1.8, true)
	draw_arc(head_c, 10.6, 0.0, TAU, 20, ink_col, 1.1, true)
	# 柔粉腮红与阳光下开怀眯弯的笑眼与笑嘴
	draw_circle(head_c + Vector2(-3.2, 2.6), 2.1, Color("#e38b7d", 0.42))
	draw_circle(head_c + Vector2(6.2, 2.4), 2.1, Color("#e38b7d", 0.42))
	draw_arc(head_c + Vector2(-1.6, 0.4), 2.2, PI * 1.15, PI * 1.85, 6, ink_col, 1.25, true)
	draw_arc(head_c + Vector2(4.8, 0.4), 2.2, PI * 1.15, PI * 1.85, 6, ink_col, 1.25, true)
	draw_arc(head_c + Vector2(2.0, 3.8), 2.6, 0.25, PI - 0.25, 8, Color("#994c42"), 1.15, true)
	# 层次刘海、暖金逆光发顶与一枚亮眼小红发卡
	var hair_crown := PackedVector2Array([
		head_c + Vector2(-11.2, -1.0), head_c + Vector2(-9.5, -9.8), head_c + Vector2(-2.0, -12.0),
		head_c + Vector2(6.0, -11.2), head_c + Vector2(10.8, -6.5), head_c + Vector2(10.2, -1.5),
		head_c + Vector2(5.5, -5.2), head_c + Vector2(1.5, -2.5), head_c + Vector2(-3.5, -5.8),
		head_c + Vector2(-8.8, -2.8),
	])
	draw_colored_polygon(hair_crown, Color("#2b2220"))
	draw_arc(head_c + Vector2(1.0, -2.5), 9.4, PI * 1.22, PI * 1.92, 10, Color("#f2d088", 0.56), 1.6, true)
	draw_polyline(hair_crown, ink_col, 1.0, true)
	draw_line(hair_crown[9], hair_crown[0], ink_col, 1.0, true)
	# 小红发卡（呼应工具棚拾到的发卡线索！）
	draw_rect(Rect2(head_c.x + 3.2, head_c.y - 8.2, 4.4, 2.2), Color("#e05248"))

	# 前侧左铁链与抓紧铁链的小左手（压在前景增强前后层次）
	draw_line(Vector2(-14.0, -62.0), Vector2(-10.0, 14.0), Color("#58636b"), 1.8, true)
	for cli2: int in range(11):
		var lt2: float = float(cli2) / 10.0
		var lp2: Vector2 = Vector2(-14.0, -57.0).lerp(Vector2(-10.4, 11.0), lt2)
		draw_circle(lp2, 1.15, Color("#bac5cc", 0.88))
	draw_line(Vector2(-6.5, -7.0), Vector2(-11.2, 0.0), Color("#f2cf62"), 4.2, true)
	draw_circle(Vector2(-11.5, 0.2), 2.5, Color("#f2d2b5"))
	draw_arc(Vector2(-11.5, 0.2), 2.5, 0.0, TAU, 8, ink_col, 0.85, true)

	# 7) 历经数十载的日晒褪色胶片轻纱、柔和暗角与右上微漏光
	var wash_col: Color = Color(0.96, 0.89, 0.72, 0.23) if not is_night else Color(0.92, 0.80, 0.56, 0.21)
	draw_rect(photo, wash_col)
	draw_rect(Rect2(photo.position.x, photo.position.y, photo.size.x, 8.0), Color(0.28, 0.20, 0.12, 0.10))
	draw_rect(Rect2(photo.position.x, photo.end.y - 10.0, photo.size.x, 10.0), Color(0.28, 0.20, 0.12, 0.12))
	draw_colored_polygon(PackedVector2Array([
		Vector2(photo.end.x - 28.0, photo.position.y), Vector2(photo.end.x, photo.position.y),
		Vector2(photo.end.x, photo.position.y + 34.0),
	]), Color(1.0, 0.90, 0.66, 0.18))

	# 8) 拍立得米白外框遮罩（保证相片内景物绝对干净裁切）+ 塞进扉页的斜向折痕 + 回形针
	draw_rect(Rect2(card.position.x, card.position.y, card.size.x, photo.position.y - card.position.y), border_col)
	draw_rect(Rect2(card.position.x, photo.end.y, card.size.x, card.end.y - photo.end.y), border_col)
	draw_rect(Rect2(card.position.x, photo.position.y, photo.position.x - card.position.x, photo.size.y), border_col)
	draw_rect(Rect2(photo.end.x, photo.position.y, card.end.x - photo.end.x, photo.size.y), border_col)
	draw_rect(photo, Color("#9c8a6e", 0.85), false, 1.1)
	draw_rect(card, Color("#a18f72"), false, 1.3)

	# 右上角塞进纸页留下的陈年细微斜折痕
	draw_line(Vector2(28.0, -76.0), Vector2(64.0, -40.0), Color("#b5a283", 0.45), 1.1, true)
	draw_line(Vector2(29.0, -76.0), Vector2(64.0, -41.0), Color(1.0, 0.98, 0.92, 0.45), 0.9, true)

	# 折角护角贴纸（把照片稳妥夹在纸角）
	var corner_tr := PackedVector2Array([Vector2(44.0, -76.0), Vector2(64.0, -76.0), Vector2(64.0, -56.0)])
	var corner_bl := PackedVector2Array([Vector2(-64.0, 56.0), Vector2(-64.0, 76.0), Vector2(-44.0, 76.0)])
	draw_colored_polygon(corner_tr, Color("#3f5469", 0.86))
	draw_colored_polygon(corner_bl, Color("#3f5469", 0.86))

	# 左上角一枚泛旧金属回形针（把旧照牢牢别在扉页边缘）
	var clip_pts := PackedVector2Array([
		Vector2(-38.0, -55.0), Vector2(-38.0, -79.0), Vector2(-31.0, -82.0),
		Vector2(-25.0, -79.0), Vector2(-25.0, -56.0), Vector2(-29.0, -53.0),
		Vector2(-33.5, -56.0), Vector2(-33.5, -74.0),
	])
	var clip_sh := PackedVector2Array()
	for cp: Vector2 in clip_pts:
		clip_sh.append(cp + Vector2(1.6, 2.0))
	draw_polyline(clip_sh, Color(0.10, 0.08, 0.06, 0.24), 2.3, true)
	draw_polyline(clip_pts, Color("#858e96"), 2.1, true)
	draw_polyline(clip_pts, Color("#dce3e8", 0.72), 0.9, true)

	draw_string(font, Vector2(-56.0, 66.0), "夹在首页角里的旧照", HORIZONTAL_ALIGNMENT_CENTER, 112.0, 10, Color("#73624d"))
	draw_set_transform(Vector2.ZERO)


func _draw_logbook_inner_spread(book_rect: Rect2, is_night: bool) -> void:
	var left_r := Rect2(book_rect.position.x + 8.0, book_rect.position.y + 8.0, 378.0, book_rect.size.y - 16.0)
	var right_r := Rect2(book_rect.position.x + 398.0, book_rect.position.y + 8.0, 378.0, book_rect.size.y - 16.0)

	var paper_left: Color = Color("#e5d5b5") if is_night else Color("#efe6d3")
	var paper_right: Color = Color("#e9dab9") if is_night else Color("#f4ecda")
	draw_rect(left_r, paper_left)
	draw_rect(right_r, paper_right)
	draw_rect(left_r, Color("#99886e"), false, 1.4)
	draw_rect(right_r, Color("#99886e"), false, 1.4)
	# 中缝折痕阴影
	draw_rect(Rect2(book_rect.position.x + 386.0, book_rect.position.y + 6.0, 12.0, book_rect.size.y - 12.0), Color("#3b3227", 0.52))
	draw_line(Vector2(book_rect.position.x + 392.0, book_rect.position.y + 6.0), Vector2(book_rect.position.x + 392.0, book_rect.end.y - 6.0), Color("#1c1712", 0.65), 1.6)

	_draw_notebook_rules(left_r, 8, is_night)
	_draw_notebook_rules(right_r, 8, is_night)

	# ------------------------------------------------------------------
	# 左页：一页一笔画 · 每笔顺时针旋转 45° 的「孙女」渐成书法与角度罗盘
	# ------------------------------------------------------------------
	var angle_deg: float = PAGE_ANGLES_DEG[page_idx]
	var angle_tag: String = PAGE_ANGLE_LABELS[page_idx]
	var stroke_caption: String = PAGE_STROKE_CAPTIONS_NIGHT[page_idx] if is_night else PAGE_STROKE_CAPTIONS_DAY[page_idx]

	draw_string(font, Vector2(left_r.position.x + 20.0, left_r.position.y + 30.0), "第 %d 页 · 一页一笔" % page_idx, HORIZONTAL_ALIGNMENT_LEFT, 200.0, 14, Color("#4a3f32"))

	# 右上角顺时针角度徽章
	var badge_r := Rect2(left_r.end.x - 118.0, left_r.position.y + 12.0, 102.0, 26.0)
	draw_rect(badge_r, Color("#24374a") if is_night else Color("#3c556e"))
	draw_rect(badge_r, ThemeKit.GOLD if is_night else Color("#8ba4bd"), false, 1.3)
	draw_string(font, Vector2(badge_r.position.x, badge_r.position.y + 18.0), angle_tag, HORIZONTAL_ALIGNMENT_CENTER, badge_r.size.x, 13, ThemeKit.GOLD if is_night else Color("#f2ead8"))

	# 中央罗盘与顺时针偏转扇弧
	var pivot := Vector2(left_r.position.x + left_r.size.x * 0.5, left_r.position.y + 198.0)
	var compass_r: float = 116.0
	draw_arc(pivot, compass_r, 0.0, TAU, 56, Color("#7d6c56", 0.34), 1.3, true)
	draw_arc(pivot, compass_r - 22.0, 0.0, TAU, 48, Color("#7d6c56", 0.18), 1.0, true)

	# 每 45° 标出罗盘刻度（基准 0° 在正上方 -90°，顺时针递增）
	for step: int in range(8):
		var a: float = -PI * 0.5 + float(step) * (PI * 0.25)
		var is_cur: bool = step == (page_idx - 1)
		var p0 := pivot + Vector2(cos(a), sin(a)) * (compass_r - (12.0 if is_cur else 7.0))
		var p1 := pivot + Vector2(cos(a), sin(a)) * (compass_r + (4.0 if is_cur else 0.0))
		draw_line(p0, p1, ThemeKit.RED if is_cur else Color("#7a6b58", 0.52), 2.6 if is_cur else 1.2, true)

	# 顺时针偏转引导弧（从 0° 顺时针扫到当前 angle_deg）
	if angle_deg > 0.5:
		var a0: float = -PI * 0.5
		var a1: float = a0 + deg_to_rad(angle_deg)
		draw_arc(pivot, compass_r, a0, a1, 32, Color("#b8564a", 0.78), 3.0, true)
		var tip := pivot + Vector2(cos(a1), sin(a1)) * compass_r
		var tan_v := Vector2(-sin(a1), cos(a1)).normalized()
		var rad_v := Vector2(cos(a1), sin(a1)).normalized()
		draw_colored_polygon(PackedVector2Array([
			tip + tan_v * 9.0,
			tip - tan_v * 4.0 + rad_v * 6.0,
			tip - tan_v * 4.0 - rad_v * 6.0,
		]), Color("#b8564a", 0.86))
	else:
		# 0° 基准箭头点
		draw_circle(pivot + Vector2(0.0, -compass_r), 4.5, Color("#b8564a", 0.85))

	# 逐笔累积绘制「孙女」书法笔画：前面页的笔画作极淡叠影，当前页第 k 笔以 (k-1)*45° 顺时针旋转浓墨呈现！
	for prev_k: int in range(1, page_idx):
		_draw_calligraphy_stroke_rotated(pivot, prev_k, PAGE_ANGLES_DEG[prev_k], Color("#2d3942", 0.18), 0.92)
	var ink_col: Color = Color("#18212b", 0.94) if is_night else Color("#24303b", 0.78)
	_draw_calligraphy_stroke_rotated(pivot, page_idx, angle_deg, ink_col, 1.0)

	# 夜晚第 4 页：在纸底轻轻透出完整的「孙女」淡朱印暗纹
	if is_night and page_idx == 4:
		var seal_r := Rect2(left_r.end.x - 66.0, left_r.end.y - 98.0, 48.0, 48.0)
		draw_rect(seal_r, Color("#b8564a", 0.16))
		draw_rect(seal_r, Color("#b8564a", 0.55), false, 1.4)
		draw_string(hand_font, Vector2(seal_r.position.x, seal_r.position.y + 32.0), "孙女", HORIZONTAL_ALIGNMENT_CENTER, seal_r.size.x, 20, Color("#9e3e36", 0.78))

	# 左页底部：4 步顺时针角度进度条 + 说明
	var strip_y: float = left_r.end.y - 46.0
	for s_idx: int in range(4):
		var bx: float = left_r.position.x + 26.0 + float(s_idx) * 86.0
		var box := Rect2(bx, strip_y, 72.0, 22.0)
		var is_reached: bool = (s_idx + 1) <= page_idx
		var is_this: bool = (s_idx + 1) == page_idx
		draw_rect(box, Color("#2f455c") if is_this else (Color("#d2c2a3") if is_reached else Color("#dfd3ba")))
		draw_rect(box, Color("#b8564a") if is_this else Color("#8f7e67"), false, 1.4 if is_this else 1.0)
		var deg_str: String = ["0°", "+45°", "+90°", "+135°"][s_idx]
		draw_string(font, Vector2(box.position.x, box.position.y + 15.5), deg_str, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12, Color("#f7eed8") if is_this else Color("#4a3f32"))

	draw_string(font, Vector2(left_r.position.x + 20.0, left_r.end.y - 10.0), stroke_caption, HORIZONTAL_ALIGNMENT_LEFT, left_r.size.x - 40.0, 12, Color("#524538"))

	# ------------------------------------------------------------------
	# 右页：三年每日修灯记录（白天强反光遮蔽 vs 夜晚提灯清晰可读 + 笔迹逐年发抖）
	# ------------------------------------------------------------------
	var year_title: String = PAGE_YEARS[page_idx]
	draw_string(font, Vector2(right_r.position.x + 22.0, right_r.position.y + 30.0), year_title, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 15, Color("#3a3228"))
	draw_line(Vector2(right_r.position.x + 20.0, right_r.position.y + 40.0), Vector2(right_r.end.x - 20.0, right_r.position.y + 40.0), Color("#8c7b63", 0.55), 1.3)

	if not is_night:
		_draw_daytime_glared_page(right_r)
	else:
		_draw_night_revealed_page(right_r)
		_draw_lantern_paper_wash(book_rect)


func _draw_calligraphy_stroke_rotated(pivot: Vector2, stroke_idx: int, angle_deg: float, col: Color, scale_f: float) -> void:
	draw_set_transform(pivot, deg_to_rad(angle_deg), Vector2(scale_f, scale_f))
	var w_main: float = 11.0
	var w_sub: float = 8.5
	match stroke_idx:
		1:
			# 第 1 笔（0°）：「孙」左部「子」横撇竖钩起笔
			_draw_brush_polyline([Vector2(-46.0, -52.0), Vector2(18.0, -56.0), Vector2(-14.0, -24.0)], w_main, col)
			_draw_brush_polyline([Vector2(-12.0, -24.0), Vector2(-8.0, 18.0), Vector2(-10.0, 52.0), Vector2(-26.0, 38.0)], w_main, col)
			_draw_brush_polyline([Vector2(-50.0, 8.0), Vector2(22.0, -6.0)], w_sub, col)
		2:
			# 第 2 笔（+45°）：「孙」右部「小」竖钩与双侧点，整体顺时针偏转 +45°
			_draw_brush_polyline([Vector2(4.0, -62.0), Vector2(4.0, 48.0), Vector2(-16.0, 34.0)], w_main, col)
			_draw_brush_polyline([Vector2(-26.0, -14.0), Vector2(-46.0, 26.0)], w_sub, col)
			_draw_brush_polyline([Vector2(30.0, -12.0), Vector2(52.0, 26.0)], w_sub, col)
		3:
			# 第 3 笔（+90°）：「女」字撇点大折笔，整体顺时针偏转 +90°
			_draw_brush_polyline([Vector2(-6.0, -62.0), Vector2(-36.0, 8.0), Vector2(42.0, 50.0)], w_main, col)
			_draw_brush_polyline([Vector2(26.0, -24.0), Vector2(-2.0, 26.0), Vector2(-42.0, 54.0)], w_sub * 0.72, Color(col, col.a * 0.45))
		4:
			# 第 4 笔（+135°）：「女」字撇与长横收笔，整体顺时针偏转 +135°
			_draw_brush_polyline([Vector2(24.0, -48.0), Vector2(0.0, 12.0), Vector2(-42.0, 52.0)], w_main, col)
			_draw_brush_polyline([Vector2(-60.0, -6.0), Vector2(58.0, -12.0)], w_main, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_brush_polyline(pts: Array, width: float, col: Color) -> void:
	if pts.size() < 2:
		return
	var packed := PackedVector2Array()
	for i: int in range(pts.size()):
		var pt: Vector2 = pts[i]
		packed.append(pt)
	draw_polyline(packed, col, width, true)
	# 起笔与顿笔墨圆头，营造毛笔/粗钢笔笔锋
	var first_pt: Vector2 = pts[0]
	var last_pt: Vector2 = pts[pts.size() - 1]
	draw_circle(first_pt, width * 0.56, col)
	draw_circle(last_pt, width * 0.44, col)
	for i: int in range(1, pts.size() - 1):
		var mid_pt: Vector2 = pts[i]
		draw_circle(mid_pt, width * 0.50, col)


func _draw_daytime_glared_page(right_r: Rect2) -> void:
	# 底层被晒白糊掉的极淡不可读行痕（绝不透露夜间日记正文）
	for row: int in range(6):
		var ry: float = right_r.position.y + 74.0 + float(row) * 44.0
		var seg_w: float = 210.0 + float((row * 47 + page_idx * 31) % 96)
		draw_rect(Rect2(right_r.position.x + 26.0, ry, seg_w, 10.0), Color("#b0a48e", 0.20))
		draw_rect(Rect2(right_r.position.x + 26.0, ry + 15.0, seg_w * 0.68, 8.0), Color("#b0a48e", 0.14))

	# 斜切过整片右下半纸面的致盲正午强光多边形与高光光带
	var glare_poly_wide := PackedVector2Array([
		Vector2(right_r.position.x + 34.0, right_r.position.y + 18.0),
		Vector2(right_r.end.x, right_r.position.y),
		Vector2(right_r.end.x, right_r.end.y),
		Vector2(right_r.position.x, right_r.end.y),
		Vector2(right_r.position.x, right_r.position.y + 92.0),
	])
	draw_colored_polygon(glare_poly_wide, Color(1.0, 0.99, 0.92, 0.80))

	var glare_band_1 := PackedVector2Array([
		Vector2(right_r.position.x + 120.0, right_r.position.y + 40.0),
		Vector2(right_r.end.x, right_r.position.y + 40.0),
		Vector2(right_r.end.x, right_r.end.y - 36.0),
		Vector2(right_r.position.x + 16.0, right_r.end.y - 36.0),
	])
	draw_colored_polygon(glare_band_1, Color(1.0, 1.0, 0.96, 0.82))

	# 洗白眩光色块覆盖每一行文字区
	for row: int in range(5):
		var gy: float = right_r.position.y + 68.0 + float(row) * 48.0
		draw_rect(Rect2(right_r.position.x + 16.0, gy, right_r.size.x - 32.0, 28.0), Color(1.0, 0.99, 0.94, 0.72))

	# 对角刺眼太阳光束条纹
	draw_line(Vector2(right_r.end.x - 16.0, right_r.position.y + 12.0), Vector2(right_r.position.x + 28.0, right_r.end.y - 24.0), Color(1.0, 1.0, 0.98, 0.78), 34.0)
	draw_line(Vector2(right_r.end.x - 86.0, right_r.position.y + 12.0), Vector2(right_r.position.x + 8.0, right_r.end.y - 110.0), Color(1.0, 0.99, 0.92, 0.55), 22.0)

	# 清晰提示牌
	var tag_r := Rect2(right_r.position.x + 24.0, right_r.end.y - 84.0, right_r.size.x - 48.0, 58.0)
	draw_rect(tag_r, Color("#3a3730", 0.86))
	draw_rect(tag_r, Color("#f0cf80"), false, 1.4)
	draw_string(font, tag_r.position + Vector2(14.0, 24.0), "正午强光反光区 · 字迹被白光糊成一片", HORIZONTAL_ALIGNMENT_LEFT, tag_r.size.x - 28.0, 14, Color("#f7dc94"))
	draw_string(font, tag_r.position + Vector2(14.0, 45.0), "等天黑后借提灯暗光再读，或许才能看清这里写的内容。", HORIZONTAL_ALIGNMENT_LEFT, tag_r.size.x - 28.0, 12, Color("#ebe2d0"))


func _draw_night_revealed_page(right_r: Rect2) -> void:
	var entries: Array = NIGHT_LOG_ENTRIES[page_idx]
	# 逐年手抖与字距挤紧参数（1页稳健 -> 4页剧烈发抖挤成一团）
	var shake_amp: float = [0.0, 0.35, 1.25, 2.45, 3.85][page_idx]
	var font_sz: int = [17, 17, 17, 18, 20][page_idx]
	var line_step: float = [32.0, 34.0, 31.0, 29.0, 26.0][page_idx]
	var entry_gap: float = [16.0, 22.0, 18.0, 22.0, 14.0][page_idx]
	var char_squeeze: float = [0.0, 0.0, -0.3, -0.7, -1.5][page_idx]
	var ink_col: Color = [
		Color("#1f2b36"),
		Color("#21303d"),
		Color("#1f2933"),
		Color("#1a2026"),
		Color("#16181c"),
	][page_idx]

	var start_x: float = right_r.position.x + 24.0
	var max_x: float = right_r.end.x - 22.0
	var cur_y: float = right_r.position.y + 76.0

	# 第 3、4 页添加纸面墨迹晕开（泪痕或停笔发抖的洇墨）
	if page_idx == 3:
		draw_circle(Vector2(right_r.position.x + 154.0, right_r.position.y + 194.0), 18.0, Color("#242a30", 0.12))
		draw_circle(Vector2(right_r.position.x + 278.0, right_r.position.y + 226.0), 14.0, Color("#242a30", 0.10))
	elif page_idx == 4:
		draw_circle(Vector2(right_r.position.x + 112.0, right_r.position.y + 104.0), 16.0, Color("#1f2428", 0.13))
		draw_circle(Vector2(right_r.position.x + 236.0, right_r.position.y + 168.0), 21.0, Color("#1f2428", 0.11))

	for e_idx: int in range(entries.size()):
		var line_str: String = str(entries[e_idx])
		cur_y = _draw_shaky_hand_entry(line_str, start_x, cur_y, max_x, font_sz, line_step, char_squeeze, shake_amp, ink_col, e_idx, page_idx >= 3)
		cur_y += entry_gap

	# 第 3 页额外注记：墨迹晕开批注
	if page_idx == 3:
		draw_string(font, Vector2(start_x, right_r.end.y - 68.0), "（纸面在这里有明显的洇墨与停顿压痕，笔画开始发抖。）", HORIZONTAL_ALIGNMENT_LEFT, right_r.size.x - 44.0, 12, Color("#6e533b"))
	elif page_idx == 4:
		# 最近几页边缘重复发抖涂写感
		_draw_shaky_hand_entry("修灯……换线……别灭……", start_x + 12.0, cur_y + 10.0, max_x, 15, 22.0, -1.4, 3.6, Color("#3a3530", 0.56), 9, true)
		var done_box := Rect2(right_r.position.x + 20.0, right_r.end.y - 64.0, right_r.size.x - 40.0, 44.0)
		draw_rect(done_box, Color("#20332a", 0.90))
		draw_rect(done_box, Color("#88bd84"), false, 1.4)
		draw_string(font, done_box.position + Vector2(12.0, 27.0), "读完三年记录：他每晚都来，在这里守了三年。", HORIZONTAL_ALIGNMENT_LEFT, done_box.size.x - 24.0, 13, Color("#bce8b2"))


func _draw_shaky_hand_entry(text: String, start_x: float, start_y: float, max_x: float, font_sz: int, line_step: float, char_squeeze: float, shake_amp: float, ink_col: Color, entry_idx: int, draw_tremor_double: bool) -> float:
	var x: float = start_x
	var y: float = start_y
	var char_count: int = text.length()
	for ci: int in range(char_count):
		var ch: String = text.substr(ci, 1)
		var ch_w: float = hand_font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		if ch_w < 4.0:
			ch_w = float(font_sz) * 0.45
		if x + ch_w > max_x and x > start_x:
			x = start_x
			y += line_step
		var seed_v: float = float((page_idx * 131 + entry_idx * 53 + ci * 19) % 97)
		var jx: float = sin(seed_v * 1.73) * shake_amp * 0.65
		var jy: float = cos(seed_v * 2.41) * shake_amp
		var draw_pos := Vector2(x + jx, y + jy)
		if draw_tremor_double:
			draw_string(hand_font, draw_pos + Vector2(0.9, 0.7), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(ink_col, 0.34))
		draw_string(hand_font, draw_pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, ink_col)
		x += maxf(4.0, ch_w + char_squeeze)
	return y + line_step


func _draw_notebook_rules(page_r: Rect2, count: int, is_night: bool) -> void:
	var rule_col: Color = Color("#7d6c56", 0.24) if is_night else Color("#8f836d", 0.24)
	var step: float = (page_r.size.y - 76.0) / float(count)
	for i: int in range(count):
		var ly: float = page_r.position.y + 52.0 + float(i) * step
		draw_line(Vector2(page_r.position.x + 14.0, ly), Vector2(page_r.end.x - 14.0, ly), rule_col, 1.0)


func _draw_lantern_paper_wash(book_rect: Rect2) -> void:
	var flicker: float = 1.0 + sin(_anim_time * 3.1) * 0.025
	var center := Vector2(book_rect.position.x + book_rect.size.x * 0.56, book_rect.position.y + book_rect.size.y * 0.45)
	draw_circle(center, 220.0 * flicker, Color(1.0, 0.80, 0.40, 0.07))
	draw_circle(center, 130.0 * flicker, Color(1.0, 0.86, 0.54, 0.06))


# ==============================================================================
# 2. MODE "circuit_books": 工具棚两本翻旧的电工教材
# ==============================================================================
func _draw_circuit_books() -> void:
	draw_string(font, Vector2(68.0, 54.0), "工具棚木架 · 两本翻旧的电工教材", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 80.0), "封面边角卷毛，里页折着红笔与铅笔折角批注。", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 14, ThemeKit.PAPER_DIM)

	# 左书：《农村低压照明线路基础》
	var b1 := Rect2(86.0, 114.0, 376.0, 382.0)
	draw_rect(Rect2(b1.position + Vector2(6.0, 7.0), b1.size), Color(0.0, 0.0, 0.0, 0.38))
	draw_rect(b1, Color("#3a5955"))
	draw_rect(b1, Color("#1f3330"), false, 2.0)
	draw_rect(Rect2(b1.position.x, b1.position.y, 22.0, b1.size.y), Color("#29423f"))
	# 折角狗耳书签（红笔折角）
	var dog_ear_1 := PackedVector2Array([
		Vector2(b1.end.x - 42.0, b1.position.y),
		Vector2(b1.end.x, b1.position.y),
		Vector2(b1.end.x, b1.position.y + 42.0),
	])
	draw_colored_polygon(dog_ear_1, Color("#c75a4c"))

	# 标题贴条
	var t1 := Rect2(b1.position.x + 38.0, b1.position.y + 28.0, 314.0, 62.0)
	draw_rect(t1, Color("#efe5cf"))
	draw_rect(t1, Color("#85735c"), false, 1.4)
	draw_string(font, t1.position + Vector2(14.0, 28.0), "《农村低压照明线路基础》", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 18, ThemeKit.INK)
	draw_string(font, t1.position + Vector2(14.0, 50.0), "实用科普读本 · 书页折角最多的一册", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 12, Color("#635747"))

	# 内页并联接线示意图
	var diag1 := Rect2(b1.position.x + 38.0, b1.position.y + 112.0, 314.0, 162.0)
	draw_rect(diag1, Color("#f2e9d6"))
	draw_rect(diag1, Color("#9c8c72"), false, 1.2)
	var lx0: float = diag1.position.x + 32.0
	var lx1: float = diag1.end.x - 32.0
	var top_rail_y: float = diag1.position.y + 44.0
	var bot_rail_y: float = diag1.end.y - 40.0
	draw_line(Vector2(lx0, top_rail_y), Vector2(lx1, top_rail_y), Color("#9e3e36"), 2.4)
	draw_line(Vector2(lx0, bot_rail_y), Vector2(lx1, bot_rail_y), Color("#335578"), 2.4)
	draw_string(font, Vector2(lx0 - 18.0, top_rail_y + 5.0), "L", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9e3e36"))
	draw_string(font, Vector2(lx0 - 18.0, bot_rail_y + 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#335578"))
	for bi: int in range(3):
		var bx: float = lx0 + 54.0 + float(bi) * 74.0
		var mid_y: float = (top_rail_y + bot_rail_y) * 0.5
		draw_line(Vector2(bx, top_rail_y), Vector2(bx, mid_y - 14.0), Color("#38332e"), 1.8)
		draw_line(Vector2(bx, mid_y + 14.0), Vector2(bx, bot_rail_y), Color("#38332e"), 1.8)
		draw_circle(Vector2(bx, mid_y), 14.0, Color("#f7e2a6"))
		draw_arc(Vector2(bx, mid_y), 14.0, 0.0, TAU, 24, Color("#4a3c2a"), 1.6, true)
		draw_line(Vector2(bx - 8.0, mid_y - 8.0), Vector2(bx + 8.0, mid_y + 8.0), Color("#4a3c2a"), 1.4)
		draw_line(Vector2(bx + 8.0, mid_y - 8.0), Vector2(bx - 8.0, mid_y + 8.0), Color("#4a3c2a"), 1.4)
	# 红笔圈注
	draw_arc(Vector2(diag1.position.x + 158.0, (top_rail_y + bot_rail_y) * 0.5), 42.0, 0.0, TAU, 36, Color("#c24338", 0.72), 2.0, true)

	# 批注卡 1
	var note1 := Rect2(b1.position.x + 38.0, b1.position.y + 292.0, 314.0, 72.0)
	draw_rect(note1, Color("#ebe0c7"))
	draw_rect(Rect2(note1.position.x, note1.position.y, 4.0, note1.size.y), ThemeKit.RED)
	draw_string(hand_font, note1.position + Vector2(14.0, 28.0), "红笔眉批：「路灯并联接线法」", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 17, ThemeKit.RED)
	draw_string(hand_font, note1.position + Vector2(14.0, 56.0), "“这样一盏坏了，别让整条街都黑下来。”", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 15, ThemeKit.INK)

	# 右书：《实用电工检修手册》
	var b2 := Rect2(498.0, 114.0, 376.0, 382.0)
	draw_rect(Rect2(b2.position + Vector2(6.0, 7.0), b2.size), Color(0.0, 0.0, 0.0, 0.38))
	draw_rect(b2, Color("#6b513a"))
	draw_rect(b2, Color("#3d2d1f"), false, 2.0)
	draw_rect(Rect2(b2.position.x, b2.position.y, 22.0, b2.size.y), Color("#4f3b29"))
	# 黄色夹页纸条
	draw_rect(Rect2(b2.end.x - 56.0, b2.position.y - 6.0, 26.0, 44.0), Color("#e3be68"))

	var t2 := Rect2(b2.position.x + 38.0, b2.position.y + 28.0, 314.0, 62.0)
	draw_rect(t2, Color("#efe5cf"))
	draw_rect(t2, Color("#85735c"), false, 1.4)
	draw_string(font, t2.position + Vector2(14.0, 28.0), "《实用电工检修手册》", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 18, ThemeKit.INK)
	draw_string(font, t2.position + Vector2(14.0, 50.0), "书脊用黑色绝缘胶布粘补过两道", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 12, Color("#635747"))

	# 内页接线缠胶布示意
	var diag2 := Rect2(b2.position.x + 38.0, b2.position.y + 112.0, 314.0, 162.0)
	draw_rect(diag2, Color("#f2e9d6"))
	draw_rect(diag2, Color("#9c8c72"), false, 1.2)
	var wy: float = diag2.position.y + 82.0
	draw_line(Vector2(diag2.position.x + 28.0, wy), Vector2(diag2.position.x + 116.0, wy), Color("#425c73"), 6.0)
	draw_line(Vector2(diag2.position.x + 198.0, wy), Vector2(diag2.end.x - 28.0, wy), Color("#425c73"), 6.0)
	# 中央缠绕黑胶布接头
	draw_rect(Rect2(diag2.position.x + 114.0, wy - 11.0, 86.0, 22.0), Color("#26292e"))
	for ti: int in range(5):
		var tx: float = diag2.position.x + 122.0 + float(ti) * 16.0
		draw_line(Vector2(tx, wy - 11.0), Vector2(tx + 8.0, wy + 11.0), Color("#586069"), 2.0)
	# 水汽露珠小图标
	for drop_x: float in [diag2.position.x + 132.0, diag2.position.x + 162.0, diag2.position.x + 186.0]:
		draw_circle(Vector2(drop_x, wy - 32.0), 4.5, Color("#5b8fb8", 0.72))
	draw_string(font, Vector2(diag2.position.x + 24.0, diag2.end.y - 16.0), "室外接头防潮缠绕示意 · 铅笔划了双横线", HORIZONTAL_ALIGNMENT_LEFT, 270.0, 12, Color("#615547"))

	# 批注卡 2
	var note2 := Rect2(b2.position.x + 38.0, b2.position.y + 292.0, 314.0, 72.0)
	draw_rect(note2, Color("#ebe0c7"))
	draw_rect(Rect2(note2.position.x, note2.position.y, 4.0, note2.size.y), Color("#425c73"))
	draw_string(hand_font, note2.position + Vector2(14.0, 28.0), "铅笔圈注：「胶布受潮会断」", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 17, Color("#24394a"))
	draw_string(hand_font, note2.position + Vector2(14.0, 56.0), "“夜里露水重，接头要双层绕紧再压灯罩。”", HORIZONTAL_ALIGNMENT_LEFT, 288.0, 15, ThemeKit.INK)


# ==============================================================================
# 3. MODE "hairpin": 工具棚缝隙里的褪色小女孩发卡
# ==============================================================================
func _draw_hairpin() -> void:
	draw_string(font, Vector2(68.0, 54.0), "工具棚板缝 · 一枚褪色的小女孩发卡", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 80.0), "掉在扳手箱后面的木缝里，和一屋子电工铁具格格不入。", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 14, ThemeKit.PAPER_DIM)

	var mat := Rect2(150.0, 114.0, 660.0, 382.0)
	draw_rect(mat, Color("#1f2529"))
	draw_rect(mat, ThemeKit.GOLD_DIM, false, 1.6)

	# 木纹底托与柔光光圈
	var wood_box := Rect2(182.0, 138.0, 596.0, 224.0)
	draw_rect(wood_box, Color("#3a3129"))
	for wi: int in range(6):
		var wy: float = wood_box.position.y + 28.0 + float(wi) * 34.0
		draw_line(Vector2(wood_box.position.x + 8.0, wy), Vector2(wood_box.end.x - 8.0, wy), Color("#2c241d", 0.55), 1.6)
	draw_circle(Vector2(480.0, 248.0), 146.0, Color("#f2d9b8", 0.09))
	draw_circle(Vector2(480.0, 248.0), 86.0, Color("#f5e3cc", 0.08))

	# 发卡大特写（微倾 -8°）
	draw_set_transform(Vector2(480.0, 246.0), deg_to_rad(-8.0), Vector2.ONE)
	# 投影
	draw_rect(Rect2(-128.0, 18.0, 260.0, 28.0), Color(0.0, 0.0, 0.0, 0.28))

	# 微微松脱错位的下金属弹片（表现 "slightly loose metal clasp"）
	var clasp_pts := PackedVector2Array([
		Vector2(-106.0, 12.0),
		Vector2(128.0, 26.0),
		Vector2(132.0, 16.0),
		Vector2(-102.0, 4.0),
	])
	draw_colored_polygon(clasp_pts, Color("#969ea3"))
	draw_polyline(clasp_pts, Color("#565c61"), 1.5, true)
	# 金属铰链处一点微锈
	draw_circle(Vector2(-106.0, 6.0), 7.0, Color("#7e858a"))
	draw_circle(Vector2(-105.0, 7.0), 3.2, Color("#855237", 0.8))

	# 上层淡粉/米白珐琅发卡本体（柔和胶囊水滴造型）
	var body_poly := PackedVector2Array([
		Vector2(-126.0, -8.0),
		Vector2(-98.0, -24.0),
		Vector2(96.0, -18.0),
		Vector2(130.0, -6.0),
		Vector2(130.0, 6.0),
		Vector2(96.0, 14.0),
		Vector2(-98.0, 18.0),
		Vector2(-126.0, 6.0),
	])
	draw_colored_polygon(body_poly, Color("#e8c5c0"))
	# 米白高光条与磨损剥漆底色
	draw_line(Vector2(-86.0, -14.0), Vector2(96.0, -10.0), Color("#f6ebe0", 0.72), 4.5)
	draw_circle(Vector2(62.0, 4.0), 9.0, Color("#c7b59d", 0.78)) # 磨掉漆露出的底色
	draw_circle(Vector2(-24.0, 10.0), 5.5, Color("#d4c3ac", 0.65))
	draw_polyline(body_poly, Color("#9c7873"), 1.8, true)

	# 发卡左端褪色五瓣小花装饰
	var flower_c := Vector2(-82.0, -2.0)
	for pi: int in range(5):
		var pa: float = float(pi) * (TAU / 5.0) - PI * 0.5
		draw_circle(flower_c + Vector2(cos(pa), sin(pa)) * 10.0, 7.2, Color("#f7efe4"))
	draw_circle(flower_c, 6.0, Color("#d9b366"))

	# 标注引导线指出松动的弹片扣
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(Vector2(614.0, 260.0), Vector2(656.0, 294.0), Color("#d4b483", 0.75), 1.3)
	draw_string(font, Vector2(604.0, 314.0), "金属弹片微微松开", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 12, Color("#e0c69b"))

	# 底部文字说明卡
	var desc_box := Rect2(182.0, 378.0, 596.0, 98.0)
	draw_rect(desc_box, Color("#292f34"))
	draw_rect(desc_box, Color("#6b5c54"), false, 1.2)
	draw_string(font, desc_box.position + Vector2(20.0, 32.0), "淡粉与米白珐琅漆已经磨白，金属扣略微松了口。", HORIZONTAL_ALIGNMENT_LEFT, 556.0, 16, ThemeKit.PAPER)
	draw_string(font, desc_box.position + Vector2(20.0, 62.0), "它不属于这个摆满绝缘胶布、扳手和灯泡的工具棚——倒像哪个孩子曾经落下的。", HORIZONTAL_ALIGNMENT_LEFT, 556.0, 14, ThemeKit.PAPER_DIM)


# ==============================================================================
# 4. MODE "warning_sign": 被照亮的锈蚀安全警示牌（2023年09月12日）
# ==============================================================================
func _draw_warning_sign() -> void:
	draw_string(font, Vector2(68.0, 54.0), "游乐场暗角 · 被照亮的锈蚀安全警示牌", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 80.0), "三面镜子折射来的暖黄光柱落满铁牌，锈斑下方的刻字与落款日期清晰浮现。", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 14, ThemeKit.PAPER_DIM)

	var sign_r := Rect2(148.0, 112.0, 664.0, 304.0)

	# 斜照进暗角的暖黄光柱
	var flicker: float = 1.0 + sin(_anim_time * 2.5) * 0.03
	var beam_poly := PackedVector2Array([
		Vector2(690.0, 94.0),
		Vector2(842.0, 94.0),
		Vector2(822.0, 424.0),
		Vector2(142.0, 424.0),
	])
	draw_colored_polygon(beam_poly, Color(1.0, 0.84, 0.42, 0.09 * flicker))

	# 锈蚀铁牌底板与剥落黄黑警示边
	draw_rect(Rect2(sign_r.position + Vector2(6.0, 7.0), sign_r.size), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(sign_r, Color("#4d3c33"))
	draw_rect(sign_r, Color("#d4a246"), false, 3.2)
	draw_rect(Rect2(sign_r.position + Vector2(10.0, 10.0), sign_r.size - Vector2(20.0, 20.0)), Color("#8a6835", 0.55), false, 1.4)

	# 顶部剥落的警示斜纹条
	for si: int in range(14):
		var sx: float = sign_r.position.x + 18.0 + float(si) * 45.0
		var stripe := PackedVector2Array([
			Vector2(sx, sign_r.position.y + 10.0),
			Vector2(sx + 20.0, sign_r.position.y + 10.0),
			Vector2(sx + 10.0, sign_r.position.y + 24.0),
			Vector2(sx - 10.0, sign_r.position.y + 24.0),
		])
		draw_colored_polygon(stripe, Color("#d19f43", 0.52 if si % 3 != 1 else 0.25))

	# 铁锈斑块
	draw_circle(Vector2(sign_r.position.x + 76.0, sign_r.end.y - 52.0), 34.0, Color("#7d4024", 0.42))
	draw_circle(Vector2(sign_r.end.x - 84.0, sign_r.position.y + 84.0), 42.0, Color("#854627", 0.36))
	draw_circle(Vector2(sign_r.end.x - 42.0, sign_r.end.y - 36.0), 26.0, Color("#6e361c", 0.48))

	# 四角锈蚀铆钉
	var bolts: Array[Vector2] = [
		sign_r.position + Vector2(22.0, 34.0),
		Vector2(sign_r.end.x - 22.0, sign_r.position.y + 34.0),
		Vector2(sign_r.position.x + 22.0, sign_r.end.y - 22.0),
		sign_r.end - Vector2(22.0, 22.0),
	]
	for bp: Vector2 in bolts:
		draw_circle(bp, 6.0, Color("#30251f"))
		draw_circle(bp, 3.0, Color("#734932"))

	# 左侧警示三角标
	var tri := PackedVector2Array([
		Vector2(sign_r.position.x + 88.0, sign_r.position.y + 68.0),
		Vector2(sign_r.position.x + 126.0, sign_r.position.y + 136.0),
		Vector2(sign_r.position.x + 50.0, sign_r.position.y + 136.0),
	])
	draw_colored_polygon(tri, Color("#d4a246", 0.22))
	draw_polyline(tri, Color("#e8b95a"), 2.8, true)
	draw_line(tri[2], tri[0], Color("#e8b95a"), 2.8, true)
	draw_string(font, Vector2(sign_r.position.x + 50.0, sign_r.position.y + 128.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 76.0, 34, Color("#f2cc72"))

	# 警示牌正文
	var tx: float = sign_r.position.x + 152.0
	draw_string(font, Vector2(tx, sign_r.position.y + 92.0), "游乐设施安全警示", HORIZONTAL_ALIGNMENT_LEFT, 480.0, 26, Color("#f5d78c"))
	draw_line(Vector2(tx, sign_r.position.y + 106.0), Vector2(sign_r.end.x - 36.0, sign_r.position.y + 106.0), Color("#c99d4e", 0.55), 1.6)
	draw_string(font, Vector2(tx, sign_r.position.y + 146.0), "设施老化，注意防滑与螺丝松动", HORIZONTAL_ALIGNMENT_LEFT, 480.0, 20, Color("#f2e6cf"))
	draw_string(font, Vector2(tx, sign_r.position.y + 184.0), "夜间照明不足区域请勿靠近，儿童游玩须由成人陪同。", HORIZONTAL_ALIGNMENT_LEFT, 480.0, 14, Color("#cfc1a7"))

	# 高亮落款日期框：2023年09月12日
	var date_box := Rect2(tx, sign_r.position.y + 216.0, 446.0, 56.0)
	draw_rect(date_box, Color("#2c221b", 0.85))
	draw_rect(date_box, Color("#f2c86b"), false, 1.8)
	draw_string(font, date_box.position + Vector2(18.0, 36.0), "立牌日期：%s" % KEY_DATE, HORIZONTAL_ALIGNMENT_LEFT, 412.0, 22, Color("#f7d57c"))

	# 底部对照发现栏
	var match_bar := Rect2(148.0, 430.0, 664.0, 64.0)
	draw_rect(match_bar, Color("#1f2e27"))
	draw_rect(match_bar, Color("#88bd84"), false, 1.5)
	draw_string(font, match_bar.position + Vector2(18.0, 26.0), "★ 关键时间重合", HORIZONTAL_ALIGNMENT_LEFT, 628.0, 14, Color("#a9d99e"))
	draw_string(font, match_bar.position + Vector2(18.0, 50.0), "立牌日期「%s」与老周蓝色修灯记录第 1 页第一条完全是同一天！" % KEY_DATE, HORIZONTAL_ALIGNMENT_LEFT, 628.0, 14, ThemeKit.PAPER)
