extends Control
class_name ViewerTangProps

## 第三幕与尾声多用途程序化近景查看器（纯矢量几何绘制，零外部位图依赖）：
## 支持模式：
## - "phone_album"（唐棠手机相册 3 张，吴叔贴着屏幕看孙子照片）
## - "checklist"（搬家清单「带走又划掉」）
## - "watch_moon"（尾声月光下看表与四段回望：把仍在走的旧表放回口袋 / 轻拨表冠再放回口袋）
## - "recorder" / "tape"（手记回看细看模式）

signal album_finished
signal watch_decided(choice_id: String)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")
const ArtKit = preload("res://ui/art_kit.gd")

const WATCH_REFLECTIONS := [
	{"key": "chen", "btn": "A · 老陈的复试", "vignette": "邮筒前，通知摊开，又折起。"},
	{"key": "zhou", "btn": "B · 老周的螺丝", "vignette": "老周举起提灯，光落在拧紧的链扣上。"},
	{"key": "wu", "btn": "C · 吴叔的那句话", "vignette": "唐棠回头问他想去哪儿。"},
	{"key": "mama", "btn": "D · 母亲的难处", "vignette": "门缝里露着灯光，电话已挂断。"},
]

var mode: String = "phone_album"
var slide_idx: int = 0
var seen_slides: Dictionary = {0: true}
var watch_attempted_turn: bool = false
var viewed_reflections: Array[String] = []
var current_reflection: String = ""
var _font: Font
var _elapsed: float = 0.0

var _prev_btn: Button
var _next_btn: Button
var _done_btn: Button
var _opt_a_btn: Button
var _opt_b_btn: Button
var _close_btn: Button
var _refl_btns: Array[Button] = []


func _ready() -> void:
	custom_minimum_size = Vector2(960.0, 600.0)
	size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeKit.font()
	_build_ui()
	_sync_ui()


func _build_ui() -> void:
	_prev_btn = ThemeKit.make_button("< 上一张 [A]", 13, 134.0, 34.0)
	_prev_btn.position = Vector2(126.0, 504.0)
	_prev_btn.pressed.connect(func() -> void:
		step_slide(-1)
	)
	add_child(_prev_btn)

	_next_btn = ThemeKit.make_button("下一张 [D] >", 13, 134.0, 34.0)
	_next_btn.position = Vector2(272.0, 504.0)
	_next_btn.pressed.connect(func() -> void:
		step_slide(1)
	)
	add_child(_next_btn)

	_done_btn = ThemeKit.make_button("翻看下一张 [D]", 13, 250.0, 34.0)
	_done_btn.position = Vector2(610.0, 504.0)
	_done_btn.pressed.connect(func() -> void:
		if seen_slides.size() < Act3Data.PHONE_ALBUM_SLIDES.size():
			step_slide(1)
		else:
			album_finished.emit()
	)
	add_child(_done_btn)

	for i in WATCH_REFLECTIONS.size():
		var item: Dictionary = WATCH_REFLECTIONS[i] as Dictionary
		var key_str: String = str(item.get("key", ""))
		var btn: Button = ThemeKit.make_button(str(item.get("btn", "")), 13, 176.0, 32.0)
		btn.position = Vector2(104.0 + float(i) * 192.0, 110.0)
		btn.pressed.connect(select_reflection.bind(key_str))
		add_child(btn)
		_refl_btns.append(btn)

	_opt_a_btn = ThemeKit.make_button("把仍在走的旧表放回口袋", 14, 276.0, 40.0)
	_opt_a_btn.position = Vector2(182.0, 492.0)
	_opt_a_btn.pressed.connect(func() -> void:
		_emit_watch_decision("keep")
	)
	add_child(_opt_a_btn)

	_opt_b_btn = ThemeKit.make_button("轻拨表冠再放回口袋", 14, 276.0, 40.0)
	_opt_b_btn.position = Vector2(502.0, 492.0)
	_opt_b_btn.pressed.connect(func() -> void:
		_emit_watch_decision("nudge")
	)
	add_child(_opt_b_btn)

	_close_btn = ThemeKit.make_button("合上 [E / Esc]", 13, 138.0, 34.0)
	_close_btn.position = Vector2(746.0, 46.0)
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)


func open_mode(p_mode: String) -> void:
	if p_mode == "album":
		p_mode = "phone_album"
	mode = p_mode
	slide_idx = 0
	seen_slides = {0: true}
	watch_attempted_turn = false
	current_reflection = ""
	viewed_reflections.clear()
	visible = true
	_sync_ui()


func select_reflection(key: String) -> void:
	var found: bool = false
	for item_var in WATCH_REFLECTIONS:
		var item: Dictionary = item_var as Dictionary
		if str(item.get("key", "")) == key:
			found = true
			break
	if not found:
		return
	current_reflection = key
	if not viewed_reflections.has(key):
		viewed_reflections.append(key)
	_sync_ui()


func select_reflection_for_test(key: String) -> void:
	select_reflection(key)


func step_slide(delta_i: int) -> void:
	var max_s: int = Act3Data.PHONE_ALBUM_SLIDES.size() - 1
	slide_idx = clampi(slide_idx + delta_i, 0, max_s)
	seen_slides[slide_idx] = true
	_sync_ui()


func finish_album_for_test() -> void:
	for i in Act3Data.PHONE_ALBUM_SLIDES.size():
		seen_slides[i] = true
	slide_idx = Act3Data.PHONE_ALBUM_SLIDES.size() - 1
	_sync_ui()
	album_finished.emit()


func _emit_watch_decision(choice_id: String) -> void:
	if choice_id == "nudge":
		watch_attempted_turn = true
	watch_decided.emit(choice_id)


func _on_close_pressed() -> void:
	if mode == "phone_album" and seen_slides.size() >= Act3Data.PHONE_ALBUM_SLIDES.size():
		album_finished.emit()
	else:
		closed.emit()


func _sync_ui() -> void:
	var is_album: bool = mode == "phone_album"
	var is_watch: bool = mode == "watch_moon"
	var all_seen: bool = seen_slides.size() >= Act3Data.PHONE_ALBUM_SLIDES.size()
	_prev_btn.visible = is_album
	_next_btn.visible = is_album
	_prev_btn.disabled = slide_idx <= 0
	_next_btn.disabled = slide_idx >= Act3Data.PHONE_ALBUM_SLIDES.size() - 1
	if _done_btn != null:
		_done_btn.visible = is_album
		if all_seen:
			_done_btn.text = "收起手机继续 [E]"
		else:
			_done_btn.text = "看下一张照片（已看 %d / 3）[D]" % seen_slides.size()

	for i in _refl_btns.size():
		var btn: Button = _refl_btns[i]
		btn.visible = is_watch
		if is_watch and i < WATCH_REFLECTIONS.size():
			var item: Dictionary = WATCH_REFLECTIONS[i] as Dictionary
			var key_str: String = str(item.get("key", ""))
			var is_active: bool = (current_reflection == key_str)
			var is_viewed: bool = viewed_reflections.has(key_str)
			if is_active:
				btn.add_theme_stylebox_override("normal", ThemeKit.style(Color("#2a373f"), ThemeKit.GOLD, 2, 5))
				btn.add_theme_color_override("font_color", ThemeKit.GOLD)
			elif is_viewed:
				btn.add_theme_stylebox_override("normal", ThemeKit.style(Color("#222d33"), Color(ThemeKit.GOLD_DIM, 0.90), 1, 5))
				btn.add_theme_color_override("font_color", ThemeKit.PAPER)
			else:
				btn.add_theme_stylebox_override("normal", ThemeKit.style(ThemeKit.INK_SOFT, ThemeKit.GOLD_DIM, 1, 5))
				btn.add_theme_color_override("font_color", ThemeKit.PAPER)

	_opt_a_btn.visible = is_watch
	_opt_a_btn.disabled = false
	_opt_b_btn.visible = is_watch
	_opt_b_btn.disabled = false
	_close_btn.visible = not is_watch
	if is_album and seen_slides.size() >= Act3Data.PHONE_ALBUM_SLIDES.size():
		_close_btn.text = "收起手机 [E]"
	else:
		_close_btn.text = "收起 [E / Esc]"
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_elapsed += delta
		queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode
	if mode == "watch_moon":
		if code == KEY_A:
			select_reflection("chen")
			get_viewport().set_input_as_handled()
		elif code == KEY_B:
			select_reflection("zhou")
			get_viewport().set_input_as_handled()
		elif code == KEY_C:
			select_reflection("wu")
			get_viewport().set_input_as_handled()
		elif code == KEY_D:
			select_reflection("mama")
			get_viewport().set_input_as_handled()
		elif code == KEY_1 or code == KEY_E or code == KEY_SPACE:
			_emit_watch_decision("keep")
			get_viewport().set_input_as_handled()
		elif code == KEY_2:
			_emit_watch_decision("nudge")
			get_viewport().set_input_as_handled()
		return
	if mode == "phone_album":
		if code == KEY_A or code == KEY_LEFT:
			step_slide(-1)
			get_viewport().set_input_as_handled()
			return
		elif code == KEY_D or code == KEY_RIGHT:
			step_slide(1)
			get_viewport().set_input_as_handled()
			return
	if code == KEY_E or code == KEY_ESCAPE or code == KEY_SPACE:
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if _font == null:
		_font = ThemeKit.font()
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.06, 0.90))
	var card := Rect2(74.0, 32.0, 812.0, 534.0)
	draw_rect(card, Color("#1a2026"))
	draw_rect(card, ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(card.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, card, ThemeKit.GOLD, 11.0, 1.8)

	match mode:
		"phone_album":
			_draw_phone_album(card)
		"checklist":
			_draw_checklist(card)
		"watch_moon":
			_draw_watch_moon(card)
		"tape":
			_draw_static_card("给阿棠的旧磁带", Act3Data.TAPE_LABEL, "盒壳完好擦得干净，白胶布脊上是陈旧圆珠笔字。唐棠走后被吴叔锁进了柜台最底层抽屉。")
		_:
			_draw_static_card("泛黄磕角的旧录音机", "滤波电容 C3 已焊新", "老宅东屋柜子里翻出来的老机器。插电起先只嗡嗡响，换了电容后磁鼓又转了起来。")


func _draw_phone_album(_card: Rect2) -> void:
	var slide: Dictionary = Act3Data.PHONE_ALBUM_SLIDES[slide_idx] as Dictionary
	var all_seen: bool = seen_slides.size() >= Act3Data.PHONE_ALBUM_SLIDES.size()
	draw_string(_font, Vector2(104.0, 70.0), "唐棠递过来的手机 · 相册近照（%d / 3）" % (slide_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, 600.0, 20, ThemeKit.GOLD)
	draw_string(_font, Vector2(104.0, 96.0), str(slide.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 620.0, 14, ThemeKit.PAPER)

	# 左侧：修理台木桌面背景 + 温润屏幕反光下的手机实体框架
	var desk_bg := Rect2(104.0, 114.0, 326.0, 372.0)
	draw_rect(desk_bg, Color("#241f1a"))
	for gy in range(132, 482, 22):
		draw_line(Vector2(desk_bg.position.x + 4.0, float(gy)), Vector2(desk_bg.end.x - 4.0, float(gy)), Color("#362d24", 0.42), 1.2)
	# 桌面一角搁着的旧木柄螺丝刀（呼应吴叔刚放下的工具）
	draw_line(Vector2(114.0, 466.0), Vector2(158.0, 434.0), Color("#8f9ba3", 0.55), 2.4, true)
	draw_line(Vector2(106.0, 472.0), Vector2(126.0, 458.0), Color("#8a5836", 0.72), 6.2, true)
	draw_rect(desk_bg, Color(ThemeKit.GOLD_DIM, 0.36), false, 1.1)

	var phone := Rect2(134.0, 124.0, 266.0, 352.0)
	draw_circle(phone.get_center(), 156.0, Color(0.96, 0.88, 0.74, 0.08))
	draw_rect(Rect2(phone.position.x + 5.0, phone.position.y + 6.0, phone.size.x, phone.size.y), Color(0.02, 0.02, 0.03, 0.55))
	draw_rect(phone, Color("#13181e"))
	draw_rect(phone, Color("#566470"), false, 2.0)
	draw_rect(phone.grow(-2.0), Color("#263038"), false, 1.0)
	# 顶部听筒、前摄与手机状态栏
	draw_line(Vector2(phone.get_center().x - 16.0, phone.position.y + 10.0), Vector2(phone.get_center().x + 16.0, phone.position.y + 10.0), Color("#3d4a54"), 2.0)
	draw_circle(Vector2(phone.get_center().x - 25.0, phone.position.y + 10.0), 2.0, Color("#2c4254"))

	var scr_full := Rect2(phone.position + Vector2(12.0, 20.0), phone.size - Vector2(24.0, 42.0))
	draw_rect(scr_full, Color("#12161b"))
	# 手机相册顶栏（时间与信号）
	draw_string(_font, scr_full.position + Vector2(8.0, 14.0), "16:42", HORIZONTAL_ALIGNMENT_LEFT, 54.0, 10, Color("#d4dde3", 0.82))
	draw_rect(Rect2(scr_full.end.x - 26.0, scr_full.position.y + 6.0, 16.0, 8.0), Color("#85b58a", 0.85))
	draw_rect(Rect2(scr_full.end.x - 26.0, scr_full.position.y + 6.0, 18.0, 8.0), Color("#cfd8de", 0.75), false, 1.0)

	# 照片画框区（四周留出简洁相册暗边与拍立得感微白框）
	var scr := Rect2(scr_full.position + Vector2(8.0, 22.0), Vector2(scr_full.size.x - 16.0, scr_full.size.y - 48.0))
	draw_rect(scr.grow(2.0), Color("#e8e0cf", 0.88))

	if slide_idx == 0:
		# 第 1 张：窗边暖光下被棉被轻轻裹着的小孙子（温馨精细的婴儿床构图）
		draw_rect(scr, Color("#f2e4ca"))
		# 浅米色婴儿床围栏与窗帘折影
		for bar_x in range(int(scr.position.x) + 14, int(scr.end.x), 28):
			draw_line(Vector2(float(bar_x), scr.position.y), Vector2(float(bar_x), scr.position.y + 76.0), Color("#d4bfa0", 0.65), 3.0)
		draw_line(Vector2(scr.position.x, scr.position.y + 74.0), Vector2(scr.end.x, scr.position.y + 74.0), Color("#c2a984"), 4.0)
		# 斜落进婴儿床的金色日光束
		draw_colored_polygon(PackedVector2Array([
			scr.position,
			scr.position + Vector2(120.0, 0.0),
			scr.position + Vector2(216.0, scr.size.y),
			scr.position + Vector2(32.0, scr.size.y),
		]), Color(1.0, 0.96, 0.84, 0.36))
		# 浅杏色小棉被与软枕
		draw_rect(Rect2(scr.position.x, scr.position.y + 82.0, scr.size.x, scr.size.y - 82.0), Color("#e6d4b3"))
		var pillow := Rect2(scr.get_center().x - 66.0, scr.position.y + 66.0, 132.0, 62.0)
		draw_rect(pillow, Color("#f7f1e3"))
		draw_rect(pillow, Color("#ccb896"), false, 1.3)
		# 温暖的浅黄斜纹棉布襁褓
		var swad_c := scr.get_center() + Vector2(0.0, 42.0)
		var swad_poly := PackedVector2Array([
			swad_c + Vector2(-46.0, -34.0),
			swad_c + Vector2(46.0, -34.0),
			swad_c + Vector2(58.0, 56.0),
			swad_c + Vector2(-58.0, 56.0),
		])
		draw_colored_polygon(swad_poly, Color("#edd198"))
		draw_line(swad_c + Vector2(-42.0, -28.0), swad_c + Vector2(36.0, 26.0), Color("#d1ad69", 0.72), 1.8)
		draw_line(swad_c + Vector2(42.0, -28.0), swad_c + Vector2(-34.0, 24.0), Color("#d1ad69", 0.72), 1.8)
		draw_polyline(swad_poly, Color("#bf9c5e"), 1.4, true)
		# 婴儿笑脸、柔软小胎发、红扑扑脸颊与戴着细红绳的小拳头
		var head_c := scr.get_center() + Vector2(0.0, -18.0)
		draw_circle(head_c, 28.0, Color("#f0cfb4"))
		draw_circle(head_c, 28.0, Color("#cfa78a"), false, 1.0)
		draw_arc(head_c + Vector2(0.0, -20.0), 10.0, PI * 1.15, PI * 1.85, 10, Color("#4a382c"), 2.4)
		draw_arc(head_c + Vector2(-6.0, -24.0), 6.0, PI * 0.8, PI * 1.6, 8, Color("#4a382c"), 1.6)
		# 弯弯的月牙笑眼与甜笑嘴角
		draw_arc(head_c + Vector2(-10.0, -1.0), 4.5, PI * 1.12, PI * 1.88, 10, Color("#3a2b22"), 1.7)
		draw_arc(head_c + Vector2(10.0, -1.0), 4.5, PI * 1.12, PI * 1.88, 10, Color("#3a2b22"), 1.7)
		draw_circle(head_c + Vector2(-14.0, 6.0), 5.0, Color(0.94, 0.56, 0.50, 0.36))
		draw_circle(head_c + Vector2(14.0, 6.0), 5.0, Color(0.94, 0.56, 0.50, 0.36))
		draw_arc(head_c + Vector2(0.0, 6.0), 5.5, 0.2, PI - 0.2, 10, Color("#a35749"), 1.6)
		# 露在襁褓边的小手腕与平安红绳
		var fist_c := head_c + Vector2(28.0, 26.0)
		draw_circle(fist_c, 7.5, Color("#f0cfb4"))
		draw_line(fist_c + Vector2(-5.0, 5.0), fist_c + Vector2(5.0, 5.0), Color("#c23e36"), 2.0)
		for di in 5:
			var dx: float = scr.position.x + 28.0 + float(di) * 38.0 + sin(_elapsed * 1.2 + float(di)) * 4.0
			var dy: float = scr.position.y + 34.0 + float((di * 37) % 130)
			draw_circle(Vector2(dx, dy), 1.6, Color(1.0, 0.98, 0.88, 0.55))
	elif slide_idx == 1:
		# 第 2 张：海南阳光椰林大道、碧海白栏杆与穿白衬衫的年轻儿子
		draw_rect(scr, Color("#b8dceb"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 62.0, scr.size.x, 58.0), Color("#dcead8"))
		draw_circle(scr.position + Vector2(182.0, 42.0), 34.0, Color(1.0, 0.93, 0.66, 0.32))
		draw_circle(scr.position + Vector2(182.0, 42.0), 17.0, Color("#fae5a0"))
		_draw_gull(scr.position + Vector2(74.0, 46.0), 7.5, _elapsed * 3.4)
		_draw_gull(scr.position + Vector2(108.0, 60.0), 5.5, _elapsed * 3.4 + 1.3)
		# 碧海与闪烁白浪
		var sea_y: float = scr.position.y + 114.0
		draw_rect(Rect2(scr.position.x, sea_y, scr.size.x, 78.0), Color("#387fa3"))
		for ri in 5:
			var rf: float = float(ri)
			var ry: float = sea_y + 12.0 + rf * 13.0
			var rx_shift: float = sin(_elapsed * 2.1 + rf * 1.4) * 9.0
			draw_line(Vector2(scr.position.x + 16.0 + rx_shift, ry), Vector2(scr.position.x + 86.0 + rx_shift, ry), Color(0.86, 0.96, 1.0, 0.44), 1.4)
			draw_line(Vector2(scr.position.x + 128.0 - rx_shift, ry + 3.0), Vector2(scr.position.x + 204.0 - rx_shift, ry + 3.0), Color(0.99, 0.94, 0.78, 0.48), 1.4)
		# 滨海步道与白色栏杆
		var walk_y: float = scr.end.y - 68.0
		draw_rect(Rect2(scr.position.x, walk_y, scr.size.x, 68.0), Color("#dbd2c2"))
		draw_line(Vector2(scr.position.x, walk_y - 26.0), Vector2(scr.end.x, walk_y - 26.0), Color("#f5f7f8"), 2.8)
		draw_line(Vector2(scr.position.x, walk_y - 12.0), Vector2(scr.end.x, walk_y - 12.0), Color("#e2e8ec"), 1.6)
		for post_x in range(int(scr.position.x) + 16, int(scr.end.x), 34):
			draw_line(Vector2(float(post_x), walk_y - 26.0), Vector2(float(post_x), walk_y + 2.0), Color("#edf1f2"), 2.2)
		# 两侧舒展的海南椰树叶
		for palm_side in [0, 1]:
			var p_root := scr.position + (Vector2(6.0, 6.0) if palm_side == 0 else Vector2(scr.size.x - 6.0, 10.0))
			var p_dir: float = 1.0 if palm_side == 0 else -1.0
			for br in 3:
				var ang: float = (0.35 + float(br) * 0.36) if palm_side == 0 else (PI - 0.35 - float(br) * 0.36)
				var tip := p_root + Vector2.from_angle(ang) * (58.0 - float(br) * 8.0)
				draw_line(p_root, tip, Color("#3a6345"), 2.6, true)
				for lf in 4:
					var lp := p_root.lerp(tip, 0.28 + float(lf) * 0.20)
					draw_line(lp, lp + Vector2(p_dir * 4.0, 12.0), Color("#4e8059"), 1.5)
		# 站在阳光步道栏杆旁、穿卷袖白衬衫与深色长裤的儿子（比例自然、带领口手臂与草帽）
		var sx_c: float = scr.get_center().x + 6.0
		var sy_bot: float = scr.end.y - 10.0
		# 长裤双腿与鞋
		draw_line(Vector2(sx_c - 6.0, sy_bot - 42.0), Vector2(sx_c - 8.0, sy_bot - 4.0), Color("#3a4b5c"), 6.5, true)
		draw_line(Vector2(sx_c + 6.0, sy_bot - 42.0), Vector2(sx_c + 8.0, sy_bot - 4.0), Color("#3a4b5c"), 6.5, true)
		# 白衬衫躯干与领口、自然搭在栏杆上的手臂
		var shirt := PackedVector2Array([
			Vector2(sx_c - 15.0, sy_bot - 84.0), Vector2(sx_c + 15.0, sy_bot - 84.0),
			Vector2(sx_c + 13.0, sy_bot - 40.0), Vector2(sx_c - 13.0, sy_bot - 40.0),
		])
		draw_colored_polygon(shirt, Color("#f2f4f5"))
		draw_polyline(shirt, Color("#b8c2c7"), 1.2, true)
		draw_line(Vector2(sx_c - 14.0, sy_bot - 78.0), Vector2(sx_c - 26.0, walk_y - 25.0), Color("#e6ecef"), 5.5, true)
		draw_circle(Vector2(sx_c - 26.0, walk_y - 25.0), 3.6, Color("#dfb390"))
		draw_line(Vector2(sx_c + 14.0, sy_bot - 78.0), Vector2(sx_c + 22.0, sy_bot - 48.0), Color("#e6ecef"), 5.5, true)
		# 手里拎着一只草帽
		draw_circle(Vector2(sx_c + 24.0, sy_bot - 40.0), 10.0, Color("#e0c282"))
		draw_circle(Vector2(sx_c + 24.0, sy_bot - 40.0), 5.5, Color("#cca864"))
		# 头颈、短发与微笑五官
		draw_rect(Rect2(sx_c - 4.0, sy_bot - 92.0, 8.0, 9.0), Color("#dfb390"))
		var sh_head := Vector2(sx_c, sy_bot - 101.0)
		draw_circle(sh_head, 12.0, Color("#dfb390"))
		draw_arc(sh_head + Vector2(0.0, -2.5), 12.5, PI * 0.96, PI * 2.04, 14, Color("#292421"), 6.0, true)
		draw_circle(sh_head + Vector2(-4.0, 0.5), 1.2, ThemeKit.INK)
		draw_circle(sh_head + Vector2(4.0, 0.5), 1.2, ThemeKit.INK)
		draw_arc(sh_head + Vector2(0.0, 4.0), 3.4, 0.15, PI - 0.15, 8, Color("#9c5d4c"), 1.2)
	else:
		# 第 3 张：暖橘黄昏海滩、碎金海浪、木栈道与手拉手散步的一家三口
		draw_rect(Rect2(scr.position.x, scr.position.y, scr.size.x, 44.0), Color("#c96b4d"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 44.0, scr.size.x, 42.0), Color("#e6985e"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 86.0, scr.size.x, 38.0), Color("#f5ce8d"))
		draw_circle(scr.position + Vector2(114.0, 90.0), 21.0, Color("#fff2bd", 0.82))
		_draw_gull(scr.position + Vector2(56.0, 40.0), 6.5, _elapsed * 3.1)
		_draw_gull(scr.position + Vector2(174.0, 52.0), 5.5, _elapsed * 3.1 + 1.6)
		var s2_y: float = scr.position.y + 122.0
		draw_rect(Rect2(scr.position.x, s2_y, scr.size.x, 52.0), Color("#3b647a"))
		for wi in 5:
			var wf: float = float(wi)
			var wy: float = s2_y + 8.0 + wf * 9.0
			var w_off: float = sin(_elapsed * 2.4 + wf * 1.4) * 7.0
			draw_line(Vector2(scr.position.x + 76.0 + w_off, wy), Vector2(scr.position.x + 152.0 + w_off, wy), Color(1.0, 0.88, 0.58, 0.62), 1.7)
		var sand_y: float = scr.position.y + 174.0
		draw_rect(Rect2(scr.position.x, sand_y, scr.size.x, scr.end.y - sand_y), Color("#c9ad83"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(scr.end.x - 46.0, sand_y), Vector2(scr.end.x, sand_y),
			Vector2(scr.end.x, scr.end.y), Vector2(scr.end.x - 76.0, scr.end.y),
		]), Color("#8c6f52"))
		for plank_y in range(int(sand_y) + 12, int(scr.end.y), 14):
			draw_line(Vector2(scr.end.x - 66.0, float(plank_y)), Vector2(scr.end.x, float(plank_y)), Color("#5e4833", 0.55), 1.2)
		# 一家三口暖金逆光背影（父母牵着中间戴遮阳帽、拎沙滩小桶的小孙子）
		var f_base: float = scr.end.y - 16.0
		var dad_x: float = scr.get_center().x - 36.0
		var mom_x: float = scr.get_center().x + 34.0
		var kid_x: float = scr.get_center().x - 2.0
		# 脚下暖阳拉长的淡淡沙影
		draw_circle(Vector2(dad_x + 4.0, f_base + 1.5), 11.0, Color(0.55, 0.42, 0.28, 0.28))
		draw_circle(Vector2(kid_x + 3.0, f_base + 1.5), 8.0, Color(0.55, 0.42, 0.28, 0.28))
		draw_circle(Vector2(mom_x + 4.0, f_base + 1.5), 10.5, Color(0.55, 0.42, 0.28, 0.28))
		# 爸爸（衬衫折叠暗影、后颈、短发耳廓与橘金逆光轮廓线）
		draw_line(Vector2(dad_x - 4.0, f_base - 24.0), Vector2(dad_x - 5.0, f_base), Color("#2f3e4a"), 5.2, true)
		draw_line(Vector2(dad_x + 4.0, f_base - 24.0), Vector2(dad_x + 5.0, f_base), Color("#2f3e4a"), 5.2, true)
		draw_rect(Rect2(dad_x - 10.0, f_base - 56.0, 20.0, 34.0), Color("#4c6678"))
		draw_rect(Rect2(dad_x + 4.0, f_base - 56.0, 6.0, 34.0), Color("#3b5263"))
		draw_line(Vector2(dad_x - 10.0, f_base - 56.0), Vector2(dad_x + 10.0, f_base - 56.0), Color("#f6c57a", 0.72), 1.4)
		draw_rect(Rect2(dad_x - 3.0, f_base - 60.0, 6.0, 5.0), Color("#d6a682"))
		draw_circle(Vector2(dad_x - 8.5, f_base - 65.0), 2.2, Color("#d6a682"))
		draw_circle(Vector2(dad_x + 8.5, f_base - 65.0), 2.2, Color("#d6a682"))
		draw_circle(Vector2(dad_x, f_base - 66.0), 8.6, Color("#2c2522"))
		draw_arc(Vector2(dad_x, f_base - 66.0), 8.6, PI * 1.05, PI * 1.95, 10, Color("#f7cd88", 0.55), 1.2)
		draw_line(Vector2(dad_x + 9.0, f_base - 48.0), Vector2(kid_x - 9.0, f_base - 26.0), Color("#4c6678"), 3.4, true)
		# 妈妈（长裙折痕、盘发低马尾、耳坠与暖阳金边）
		draw_line(Vector2(mom_x - 3.5, f_base - 22.0), Vector2(mom_x - 4.5, f_base), Color("#4d3b38"), 4.2, true)
		draw_line(Vector2(mom_x + 3.5, f_base - 22.0), Vector2(mom_x + 4.5, f_base), Color("#4d3b38"), 4.2, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mom_x - 8.5, f_base - 52.0), Vector2(mom_x + 8.5, f_base - 52.0),
			Vector2(mom_x + 13.5, f_base - 17.0), Vector2(mom_x - 13.5, f_base - 17.0),
		]), Color("#ab6d5d"))
		draw_line(Vector2(mom_x - 3.0, f_base - 48.0), Vector2(mom_x - 6.0, f_base - 18.0), Color("#8c5244", 0.65), 1.4)
		draw_line(Vector2(mom_x - 8.5, f_base - 52.0), Vector2(mom_x + 8.5, f_base - 52.0), Color("#f6c57a", 0.72), 1.3)
		draw_rect(Rect2(mom_x - 2.6, f_base - 56.0, 5.2, 5.0), Color("#deb08e"))
		draw_circle(Vector2(mom_x, f_base - 62.0), 8.2, Color("#2c2522"))
		draw_circle(Vector2(mom_x, f_base - 56.5), 4.0, Color("#221b18"))
		draw_arc(Vector2(mom_x, f_base - 62.0), 8.2, PI * 1.05, PI * 1.95, 10, Color("#f7cd88", 0.55), 1.2)
		draw_line(Vector2(mom_x - 8.0, f_base - 44.0), Vector2(kid_x + 9.0, f_base - 26.0), Color("#ab6d5d"), 3.2, true)
		# 中间学步小孙子 + 遮阳草帽丝带 + 晃动红黄沙滩小桶
		draw_line(Vector2(kid_x - 3.0, f_base - 8.0), Vector2(kid_x - 3.5, f_base), Color("#deb08e"), 3.0, true)
		draw_line(Vector2(kid_x + 3.0, f_base - 8.0), Vector2(kid_x + 3.5, f_base), Color("#deb08e"), 3.0, true)
		draw_rect(Rect2(kid_x - 7.5, f_base - 28.0, 15.0, 21.0), Color("#f2d57e"))
		draw_rect(Rect2(kid_x - 7.5, f_base - 28.0, 15.0, 21.0), Color("#d4b157"), false, 1.0)
		draw_circle(Vector2(kid_x, f_base - 35.0), 6.8, Color("#deb08e"))
		draw_arc(Vector2(kid_x, f_base - 37.0), 9.0, PI, TAU, 10, Color("#f5efe0"), 3.4)
		draw_line(Vector2(kid_x - 9.5, f_base - 37.0), Vector2(kid_x + 9.5, f_base - 37.0), Color("#d96548"), 1.6)
		var bkt_dx: float = sin(_elapsed * 3.0) * 1.6
		var bkt_pos := Vector2(kid_x + 12.0 + bkt_dx, f_base - 16.0)
		draw_arc(bkt_pos + Vector2(5.0, 0.0), 4.6, PI, TAU, 8, Color("#eaeff2"), 1.2)
		draw_colored_polygon(PackedVector2Array([
			bkt_pos, bkt_pos + Vector2(10.0, 0.0),
			bkt_pos + Vector2(8.5, 10.0), bkt_pos + Vector2(1.5, 10.0),
		]), Color("#d95343"))
		draw_line(bkt_pos, bkt_pos + Vector2(10.0, 0.0), Color("#f5d156"), 1.8)

	draw_rect(scr, Color("#2b3640"), false, 1.2)
	# 屏幕底部三圆点页码指示器
	for dot_i in 3:
		var dot_x: float = scr_full.get_center().x + float(dot_i - 1) * 16.0
		var dot_y: float = scr_full.end.y - 12.0
		var is_cur_d: bool = dot_i == slide_idx
		draw_circle(Vector2(dot_x, dot_y), 3.6 if is_cur_d else 2.5, ThemeKit.GOLD if is_cur_d else (Color("#7aa88e") if seen_slides.has(dot_i) else Color("#4b5862")))
	draw_line(Vector2(phone.get_center().x - 28.0, phone.end.y - 10.0), Vector2(phone.get_center().x + 28.0, phone.end.y - 10.0), Color("#4a5864"), 2.4)

	# 右侧：雅致叙事手记卡（上半部为工作台上的老花镜与半杯凉白开静物，告别突兀大头简笔画）
	var note_card := Rect2(454.0, 124.0, 404.0, 352.0)
	draw_rect(note_card, Color("#141a20"))
	draw_rect(note_card, ThemeKit.GOLD_DIM, false, 1.3)

	# 上半静物画幅：摊在旧报纸上的厚框眼镜 + 刚端来的半杯凉白开（映着手机微光）
	var still_r := Rect2(470.0, 140.0, 372.0, 96.0)
	draw_rect(still_r, Color("#1d2329"))
	draw_rect(Rect2(still_r.position.x, still_r.end.y - 26.0, still_r.size.x, 26.0), Color("#2b251f"))
	# 手机暖光落向右侧的柔和光斑
	draw_colored_polygon(PackedVector2Array([
		still_r.position, still_r.position + Vector2(180.0, 0.0),
		still_r.position + Vector2(240.0, still_r.size.y), still_r.position + Vector2(0.0, still_r.size.y),
	]), Color(0.95, 0.88, 0.72, 0.06))
	# 搁在桌上的厚框眼镜（镜片缓缓滑过一缕屏幕反光）
	var gl_c := Vector2(still_r.position.x + 116.0, still_r.position.y + 56.0)
	var l_lens := Rect2(gl_c.x - 42.0, gl_c.y - 12.0, 34.0, 22.0)
	var r_lens := Rect2(gl_c.x + 8.0, gl_c.y - 12.0, 34.0, 22.0)
	draw_line(gl_c + Vector2(-42.0, -4.0), gl_c + Vector2(-66.0, -18.0), Color("#6e5d47"), 2.2)
	draw_line(gl_c + Vector2(42.0, -4.0), gl_c + Vector2(68.0, -16.0), Color("#6e5d47"), 2.2)
	var glint_shift: float = sin(_elapsed * 1.8) * 5.0
	for lr: Rect2 in [l_lens, r_lens]:
		draw_rect(lr, Color("#b9d4e3", 0.36))
		var gx0: float = clampf(lr.position.x + 8.0 + glint_shift, lr.position.x + 3.0, lr.end.x - 10.0)
		draw_line(Vector2(gx0, lr.end.y - 3.0), Vector2(gx0 + 9.0, lr.position.y + 3.0), Color(1.0, 0.98, 0.92, 0.62), 2.0)
		draw_rect(lr, Color("#73624c"), false, 2.0)
	draw_line(Vector2(l_lens.end.x, gl_c.y - 3.0), Vector2(r_lens.position.x, gl_c.y - 3.0), Color("#73624c"), 2.2)
	# 一旁兑好的半杯凉白开（细腻水光波纹）
	var cup_r := Rect2(still_r.end.x - 94.0, still_r.position.y + 24.0, 42.0, 56.0)
	draw_rect(cup_r, Color(0.82, 0.90, 0.95, 0.14))
	draw_rect(Rect2(cup_r.position.x + 3.0, cup_r.position.y + 26.0, cup_r.size.x - 6.0, 27.0), Color(0.68, 0.84, 0.92, 0.34))
	draw_line(Vector2(cup_r.position.x + 3.0, cup_r.position.y + 26.0), Vector2(cup_r.end.x - 3.0, cup_r.position.y + 26.0), Color(0.95, 0.98, 1.0, 0.55), 1.4)
	draw_rect(cup_r, Color("#8fa6b5", 0.72), false, 1.5)
	draw_rect(still_r, Color("#3a4650"), false, 1.1)

	# 下半正文：清晰的场景旁白 + 金色竖线引用的吴叔话语 + 进度提示
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(468.0, 266.0), str(slide.get("caption", "")), HORIZONTAL_ALIGNMENT_LEFT, 376.0, 13, 4, ThemeKit.PAPER, wrap_flags)

	var quote_box := Rect2(468.0, 332.0, 376.0, 84.0)
	draw_rect(quote_box, Color("#1b232a"))
	draw_rect(Rect2(quote_box.position, Vector2(3.5, quote_box.size.y)), ThemeKit.GOLD)
	draw_multiline_string(_font, Vector2(484.0, 356.0), str(slide.get("wu_line", "")), HORIZONTAL_ALIGNMENT_LEFT, 350.0, 13, 4, ThemeKit.GOLD, wrap_flags)

	var hint_col: Color = Color("#96cfa0") if all_seen else ThemeKit.PAPER_DIM
	var hint_txt: String = "三张近照已全部看完 · 按 E 或点下方按钮收起继续" if all_seen else ("请按 A / D 或按钮翻看全部近照（已查看 %d / 3 张）" % seen_slides.size())
	draw_string(_font, Vector2(474.0, 452.0), hint_txt, HORIZONTAL_ALIGNMENT_LEFT, 364.0, 12, hint_col)


func _draw_gull(center: Vector2, span: float, phase: float) -> void:
	var flap: float = sin(phase) * 2.2
	draw_polyline(PackedVector2Array([
		center + Vector2(-span, flap),
		center + Vector2(-span * 0.4, -2.2),
		center,
		center + Vector2(span * 0.4, -2.2),
		center + Vector2(span, flap),
	]), Color("#324554", 0.78), 1.4)


func _draw_checklist(_card: Rect2) -> void:
	draw_string(_font, Vector2(104.0, 72.0), str(Act3Data.MOVING_CHECKLIST["header"]), HORIZONTAL_ALIGNMENT_LEFT, 560.0, 21, ThemeKit.GOLD)
	var sheet := Rect2(160.0, 122.0, 640.0, 354.0)
	draw_rect(Rect2(sheet.position.x + 5.0, sheet.position.y + 6.0, sheet.size.x, sheet.size.y), Color(0.03, 0.04, 0.05, 0.36))
	draw_rect(sheet, Color("#efe5cf"))
	# 笔记本横格线与左侧红色装订竖线
	for ly in range(198, 464, 22):
		draw_line(Vector2(sheet.position.x + 14.0, float(ly)), Vector2(sheet.end.x - 14.0, float(ly)), Color(0.38, 0.50, 0.60, 0.22), 1.0)
	draw_line(Vector2(186.0, sheet.position.y + 10.0), Vector2(186.0, sheet.end.y - 10.0), Color(0.76, 0.34, 0.30, 0.35), 1.2)
	for hole_y in range(148, 456, 48):
		draw_circle(Vector2(172.0, float(hole_y)), 4.0, Color("#1a2026"))
	draw_rect(sheet, Color("#85745b"), false, 1.8)

	draw_string(_font, Vector2(198.0, 164.0), "装箱人：" + str(Act3Data.MOVING_CHECKLIST["owner"]), HORIZONTAL_ALIGNMENT_LEFT, 400.0, 16, ThemeKit.INK)
	draw_line(Vector2(194.0, 178.0), Vector2(772.0, 178.0), Color("#8f7c60"), 1.5)
	var rows: Array = Act3Data.MOVING_CHECKLIST["rows"] as Array
	for ri in rows.size():
		var row: Dictionary = rows[ri] as Dictionary
		var y: float = 222.0 + float(ri) * 64.0
		var chk_box := Rect2(198.0, y - 13.0, 14.0, 14.0)
		draw_rect(chk_box, Color("#6e604c"), false, 1.2)
		if ri < 2:
			# 红笔打勾已装箱项
			draw_polyline(PackedVector2Array([
				chk_box.position + Vector2(2.5, 7.5),
				chk_box.position + Vector2(6.0, 11.5),
				chk_box.position + Vector2(14.5, 1.5),
			]), ThemeKit.RED, 2.1)
		else:
			# 第三项犹豫后涂改痕迹
			draw_line(chk_box.position + Vector2(3.0, 7.0), chk_box.position + Vector2(11.0, 7.0), ThemeKit.RED, 1.6)
		draw_string(_font, Vector2(220.0, y), str(row.get("item", "")), HORIZONTAL_ALIGNMENT_LEFT, 360.0, 15, ThemeKit.INK)
		draw_string(_font, Vector2(220.0, y + 24.0), str(row.get("status", "")), HORIZONTAL_ALIGNMENT_LEFT, 540.0, 14, ThemeKit.RED if ri == 2 else Color("#574d40"))
		if ri == 2:
			draw_line(Vector2(334.0, y + 18.0), Vector2(384.0, y + 18.0), ThemeKit.RED, 2.0)
			draw_line(Vector2(336.0, y + 21.0), Vector2(382.0, y + 21.0), Color(ThemeKit.RED, 0.65), 1.3)
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(198.0, 424.0), str(Act3Data.MOVING_CHECKLIST["note"]), HORIZONTAL_ALIGNMENT_LEFT, 566.0, 13, 2, Color("#665643"), wrap_flags)


func _draw_watch_moon(_card: Rect2) -> void:
	draw_string(_font, Vector2(104.0, 68.0), "母亲的电话与旧表 · 月光下看表", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(104.0, 92.0), "门后那通电话刚挂断，月光落进屋里。表针在掌心一下一下慢吞吞走着。", HORIZONTAL_ALIGNMENT_LEFT, 740.0, 13, ThemeKit.PAPER_DIM)

	# 左侧：月光下的银质旧怀表特写（带表链、表冠与走动秒针）
	var watch_box := Rect2(104.0, 156.0, 292.0, 258.0)
	draw_rect(watch_box, Color("#141a21"))
	draw_rect(watch_box, Color("#3f5061"), false, 1.3)
	# 弯月微光装饰
	var moon_c := Vector2(142.0, 192.0)
	draw_circle(moon_c, 13.0, Color("#dce7f5", 0.78))
	draw_circle(moon_c + Vector2(5.0, -3.0), 11.5, Color("#141a21"))

	var wc := Vector2(250.0, 292.0)
	draw_circle(wc, 108.0, Color(0.62, 0.78, 0.96, 0.11))
	# 银表链弧线与顶部表冠提环
	for li in 7:
		var lf: float = float(li) / 6.0
		var l_pt := Vector2(lerpf(wc.x, 146.0, lf), wc.y - 78.0 - sin(lf * PI) * 26.0 + lf * 16.0)
		draw_arc(l_pt, 3.6, 0.0, TAU, 12, Color("#adb8c2"), 1.4)
	draw_arc(Vector2(wc.x, wc.y - 79.0), 11.0, 0.0, TAU, 20, Color("#b9c4ce"), 3.0)
	draw_rect(Rect2(wc.x - 9.0, wc.y - 74.0, 18.0, 12.0), Color("#9aa6b2"))
	draw_rect(Rect2(wc.x - 11.0, wc.y - 80.0, 22.0, 6.0), Color("#d7e0e8"))

	# 银色怀表表壳与表盘
	draw_circle(wc, 66.0, Color("#b8c3cc"))
	draw_circle(wc, 66.0, Color("#6e7b85"), false, 2.0)
	draw_circle(wc, 57.0, Color("#eef1f2"))
	draw_circle(wc, 57.0, ThemeKit.INK, false, 1.8)
	for h in 12:
		var a: float = -PI * 0.5 + float(h) * (TAU / 12.0)
		draw_line(wc + Vector2(cos(a), sin(a)) * 42.0, wc + Vector2(cos(a), sin(a)) * 51.0, ThemeKit.INK, 2.0 if h % 3 == 0 else 1.2)
	var sec_ang: float = -PI * 0.5 + floorf(_elapsed) * (TAU / 60.0)
	draw_line(wc, wc + Vector2(cos(sec_ang), sin(sec_ang)) * 46.0, ThemeKit.RED, 1.7, true)
	draw_line(wc, wc + Vector2(-20.0, -24.0), ThemeKit.INK, 3.0, true)
	draw_line(wc, wc + Vector2(32.0, -7.0), ThemeKit.INK, 2.1, true)
	draw_circle(wc, 4.0, ThemeKit.INK)
	draw_line(wc + Vector2(-32.0, -22.0), wc + Vector2(-10.0, -40.0), Color(1.0, 1.0, 1.0, 0.48), 2.4)

	# 右侧：微型记忆微缩画框 (x=414..856, y=156..414)
	var vig_card := Rect2(414.0, 156.0, 442.0, 258.0)
	draw_rect(vig_card, Color("#141a21"))
	draw_rect(vig_card, ThemeKit.GOLD if not current_reflection.is_empty() else Color("#3f5061"), false, 1.4)
	var refl_info: Dictionary = _find_reflection(current_reflection)
	var vig_head: String = "回忆片段 · " + str(refl_info.get("btn", "")) if not refl_info.is_empty() else "月光静夜 · 心中所念"
	var vig_sub: String = str(refl_info.get("vignette", "")) if not refl_info.is_empty() else "可点选上方 A~D 回望那些时刻，或直接决定旧表去留。"
	draw_string(_font, Vector2(430.0, 180.0), vig_head, HORIZONTAL_ALIGNMENT_LEFT, 410.0, 13, ThemeKit.GOLD if not refl_info.is_empty() else ThemeKit.PAPER_DIM)

	var canvas_r := Rect2(430.0, 192.0, 410.0, 156.0)
	_draw_reflection_vignette(canvas_r, current_reflection)
	draw_rect(canvas_r, Color("#495866"), false, 1.2)
	draw_string(_font, Vector2(430.0, 378.0), vig_sub, HORIZONTAL_ALIGNMENT_LEFT, 410.0, 14, ThemeKit.PAPER if not refl_info.is_empty() else ThemeKit.PAPER_DIM)

	# 底部独白行
	var quote_r := Rect2(104.0, 424.0, 752.0, 48.0)
	draw_rect(quote_r, Color("#13181e"))
	draw_rect(quote_r, Color(ThemeKit.GOLD_DIM, 0.55), false, 1.1)
	draw_string(_font, Vector2(104.0, 454.0), "我是不是能改变点什么？要是能改，我会先改哪一件？", HORIZONTAL_ALIGNMENT_CENTER, 752.0, 15, ThemeKit.GOLD if not current_reflection.is_empty() else ThemeKit.PAPER)


func _find_reflection(key: String) -> Dictionary:
	if key.is_empty():
		return {}
	for item_var in WATCH_REFLECTIONS:
		var item: Dictionary = item_var as Dictionary
		if str(item.get("key", "")) == key:
			return item
	return {}


func _draw_reflection_vignette(r: Rect2, key: String) -> void:
	var x0: float = r.position.x
	var y0: float = r.position.y
	var w: float = r.size.x
	var h: float = r.size.y

	if key == "chen":
		# A · 老陈的复试：邮筒与摊开又折起的通知书
		draw_rect(r, Color("#24313c"))
		draw_rect(Rect2(x0, y0 + 106.0, w, h - 106.0), Color("#38434d"))
		# 绿色老邮筒
		var mb_x: float = x0 + 82.0
		draw_circle(Vector2(mb_x + 26.0, y0 + 36.0), 26.0, Color("#357a5b"))
		draw_rect(Rect2(mb_x, y0 + 36.0, 52.0, 96.0), Color("#2c6b4f"))
		draw_rect(Rect2(mb_x + 8.0, y0 + 48.0, 36.0, 8.0), Color("#162b21"))
		draw_rect(Rect2(mb_x - 3.0, y0 + 34.0, 58.0, 6.0), Color("#46916e"))
		# 摊开又折起的复试通知单
		var note := Rect2(x0 + 188.0, y0 + 30.0, 158.0, 98.0)
		draw_rect(Rect2(note.position.x + 4.0, note.position.y + 4.0, note.size.x, note.size.y), Color(0.03, 0.04, 0.05, 0.45))
		draw_rect(note, Color("#efe6d2"))
		draw_rect(note, Color("#99886e"), false, 1.2)
		# 折痕斜线与字迹
		draw_line(Vector2(note.position.x, note.position.y + 48.0), Vector2(note.end.x, note.position.y + 48.0), Color("#b5a48a"), 1.3)
		draw_line(Vector2(note.position.x + 79.0, note.position.y), Vector2(note.position.x + 79.0, note.end.y), Color("#b5a48a", 0.55), 1.0)
		for li in 4:
			var ly: float = note.position.y + 20.0 + float(li) * 16.0
			draw_line(Vector2(note.position.x + 16.0, ly), Vector2(note.end.x - 26.0, ly), Color("#4b4338", 0.70), 1.6)
		draw_arc(Vector2(note.end.x - 28.0, note.end.y - 22.0), 11.0, 0.0, TAU, 18, Color("#b84b3e", 0.72), 1.6)
	elif key == "zhou":
		# B · 老周的螺丝：提灯照亮拧紧的链扣
		draw_rect(r, Color("#354255"))
		draw_rect(Rect2(x0, y0 + 114.0, w, h - 114.0), Color("#565251"))
		# 提灯照到横梁
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 260.0, y0), Vector2(x0 + 380.0, y0),
			Vector2(x0 + 220.0, y0 + h), Vector2(x0 + 90.0, y0 + h),
		]), Color(1.0, 0.91, 0.64, 0.16))
		# 秋千横梁与拧紧的螺丝特写
		draw_line(Vector2(x0 + 40.0, y0 + 22.0), Vector2(x0 + 370.0, y0 + 22.0), Color("#3c464f"), 5.0)
		var sway: float = sin(_elapsed * 2.1) * 0.08
		var pivot_l := Vector2(x0 + 158.0, y0 + 24.0)
		var pivot_r := Vector2(x0 + 252.0, y0 + 24.0)
		for pv: Vector2 in PackedVector2Array([pivot_l, pivot_r]):
			draw_circle(pv, 5.5, Color("#d4b068"))
			draw_circle(pv, 2.2, Color("#242a30"))
		var seat_l: Vector2 = pivot_l + Vector2(sin(sway) * 84.0, cos(sway) * 84.0)
		var seat_r: Vector2 = pivot_r + Vector2(sin(sway) * 84.0, cos(sway) * 84.0)
		for ci in 8:
			var u0: float = float(ci) / 8.0
			var u1: float = float(ci + 1) / 8.0
			draw_line(pivot_l.lerp(seat_l, u0), pivot_l.lerp(seat_l, u1), Color("#d6dee3") if ci % 2 == 0 else Color("#8f9ba3"), 2.2)
			draw_line(pivot_r.lerp(seat_r, u0), pivot_r.lerp(seat_r, u1), Color("#d6dee3") if ci % 2 == 0 else Color("#8f9ba3"), 2.2)
		draw_line(seat_l + Vector2(-8.0, 0.0), seat_r + Vector2(8.0, 0.0), Color("#b85842"), 7.0)
	elif key == "wu":
		# C · 吴叔的那句话：夏末夕阳教室走廊门口逆光回眸的年少唐棠
		var floor_y: float = y0 + 114.0
		ArtKit.draw_v_gradient(self, Rect2(x0, y0, w, floor_y - y0), Color("#543834"), Color("#392826"), 7)
		ArtKit.draw_v_gradient(self, Rect2(x0, floor_y, w, y0 + h - floor_y), Color("#634937"), Color("#3e2d22"), 5)
		# 老教室木地板透视线与夕阳暖反光
		for f_i in 4:
			var fy: float = floor_y + 8.0 + float(f_i) * 9.5
			draw_line(Vector2(x0, fy), Vector2(x0 + w, fy), Color("#2d2018", 0.45), 1.0)
		draw_line(Vector2(x0, floor_y), Vector2(x0 + w, floor_y), Color("#2c1f18"), 1.6)
		# 墙裙木护板
		draw_rect(Rect2(x0, y0 + 86.0, 240.0, 28.0), Color("#47352c"))
		draw_line(Vector2(x0, y0 + 86.0), Vector2(x0 + 240.0, y0 + 86.0), Color("#735644", 0.72), 1.4)

		# 左侧三扇夏末琥珀夕阳高窗（天空金橘渐变 + 窗外歪脖子树剪影 + 木窗棂）
		for wi in 3:
			var win_r := Rect2(x0 + 18.0 + float(wi) * 72.0, y0 + 14.0, 56.0, 66.0)
			ArtKit.draw_v_gradient(self, win_r, Color("#f7cc7e"), Color("#d66e46"), 6)
			# 窗外远山与歪脖子树枝剪影
			draw_colored_polygon(PackedVector2Array([
				Vector2(win_r.position.x, win_r.end.y),
				Vector2(win_r.position.x, win_r.end.y - 14.0 - float(wi) * 2.0),
				Vector2(win_r.get_center().x, win_r.end.y - 20.0 + float(wi % 2) * 4.0),
				Vector2(win_r.end.x, win_r.end.y - 12.0),
				Vector2(win_r.end.x, win_r.end.y),
			]), Color("#8c4435", 0.56))
			if wi == 1:
				draw_line(Vector2(win_r.position.x + 8.0, win_r.end.y), Vector2(win_r.position.x + 30.0, win_r.position.y + 18.0), Color("#592f29", 0.65), 3.0, true)
				draw_circle(Vector2(win_r.position.x + 34.0, win_r.position.y + 18.0), 12.0, Color("#6e362c", 0.45))
			# 窗框与十字木格
			draw_line(Vector2(win_r.get_center().x, win_r.position.y), Vector2(win_r.get_center().x, win_r.end.y), Color("#4a3328"), 2.0)
			draw_line(Vector2(win_r.position.x, win_r.position.y + 38.0), Vector2(win_r.end.x, win_r.position.y + 38.0), Color("#4a3328"), 1.8)
			draw_rect(win_r, Color("#4a3328"), false, 2.4)
			draw_rect(Rect2(win_r.position.x - 3.0, win_r.end.y, win_r.size.x + 6.0, 4.0), Color("#8f6243"))

		# 斜倾洒落教室的金色暮光光束与浮尘微粒
		for bi in 3:
			var bx0: float = x0 + 20.0 + float(bi) * 72.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx0, y0 + 18.0),
				Vector2(bx0 + 52.0, y0 + 18.0),
				Vector2(minf(x0 + w - 4.0, bx0 + 116.0), y0 + h),
				Vector2(minf(x0 + w - 4.0, bx0 + 46.0), y0 + h),
			]), Color(1.0, 0.84, 0.52, 0.13))
		for mi in 10:
			var mf: float = float(mi)
			var mx: float = x0 + 34.0 + fposmod(mf * 37.0 + _elapsed * 5.0, 290.0)
			var my: float = y0 + 28.0 + fposmod(mf * 23.0 + sin(_elapsed * 1.4 + mf) * 6.0, 108.0)
			draw_circle(Vector2(mx, my), 1.3 + float(mi % 2) * 0.5, Color(1.0, 0.93, 0.72, 0.55 + 0.25 * sin(_elapsed * 2.5 + mf)))

		# 两张排着旧书斗的空木课桌（逆光微染金边）
		for di in 2:
			var dx: float = x0 + 36.0 + float(di) * 86.0
			var desk_top := Rect2(dx, y0 + 96.0, 52.0, 7.0)
			draw_rect(Rect2(dx + 4.0, y0 + 103.0, 44.0, 12.0), Color("#382820"))
			draw_line(Vector2(dx + 7.0, y0 + 115.0), Vector2(dx + 7.0, y0 + 138.0), Color("#261b16"), 3.0)
			draw_line(Vector2(dx + 45.0, y0 + 115.0), Vector2(dx + 45.0, y0 + 138.0), Color("#261b16"), 3.0)
			draw_rect(desk_top, Color("#523a2c"))
			draw_line(desk_top.position, Vector2(desk_top.end.x, desk_top.position.y), Color("#f2ba72", 0.70), 1.4)
			# 课桌旁旧木凳
			draw_rect(Rect2(dx + 14.0, y0 + 118.0, 24.0, 5.0), Color("#453024"))
			draw_line(Vector2(dx + 18.0, y0 + 123.0), Vector2(dx + 18.0, y0 + 138.0), Color("#261b16"), 2.2)
			draw_line(Vector2(dx + 34.0, y0 + 123.0), Vector2(dx + 34.0, y0 + 138.0), Color("#261b16"), 2.2)

		# 右侧教室木门框 + 走廊暖金逆光气窗 + 半敞木门扇
		var door_r := Rect2(x0 + 256.0, y0 + 12.0, 108.0, 134.0)
		draw_rect(door_r.grow(5.0), Color("#453025"))
		ArtKit.draw_v_gradient(self, door_r, Color("#fbe09e"), Color("#e89a56"), 7)
		# 门口走廊夕阳光晕（半径严格留在画幅内）
		ArtKit.draw_soft_glow(self, Vector2(x0 + 308.0, y0 + 78.0), 62.0, Color("#ffe3a6"), 0.34, 5)
		# 门框顶部玻璃气窗横梁与门扇
		draw_line(Vector2(door_r.position.x, door_r.position.y + 22.0), Vector2(door_r.end.x, door_r.position.y + 22.0), Color("#453025"), 3.2)
		draw_line(Vector2(door_r.get_center().x, door_r.position.y), Vector2(door_r.get_center().x, door_r.position.y + 22.0), Color("#453025"), 2.0)
		# 右侧向内半敞开的木门扇与铜门把手
		var open_door := PackedVector2Array([
			Vector2(door_r.end.x, door_r.position.y + 22.0),
			Vector2(door_r.end.x + 28.0, door_r.position.y + 16.0),
			Vector2(door_r.end.x + 28.0, door_r.end.y + 6.0),
			Vector2(door_r.end.x, door_r.end.y),
		])
		draw_colored_polygon(open_door, Color("#5c4030"))
		draw_polyline(open_door, Color("#2b1d16"), 1.4, true)
		draw_circle(Vector2(door_r.end.x + 7.0, door_r.position.y + 84.0), 2.5, Color("#e3be76"))
		draw_rect(door_r, Color("#3a261c"), false, 2.8)
		# 门口投射在地板上的暖金光毯
		draw_colored_polygon(PackedVector2Array([
			Vector2(door_r.position.x, door_r.end.y),
			Vector2(door_r.end.x, door_r.end.y),
			Vector2(door_r.end.x - 16.0, y0 + h),
			Vector2(door_r.position.x - 42.0, y0 + h),
		]), Color(1.0, 0.85, 0.54, 0.24))

		# 站在夕阳逆光门口、温柔回头相问的年少唐棠（ArtKit.draw_character + 蓝灰百褶校服裙 + 帆布书包带 + 金边逆光）
		var girl_pos := Vector2(x0 + 306.0, y0 + 144.0)
		ArtKit.draw_character(
			self,
			girl_pos,
			Color("#f2eadc"),
			Color("#261f22"),
			{
				"height": 78.0,
				"facing": -1,
				"emotion": "warm",
				"skin": Color("#efd0b0"),
				"shirt": Color("#c8d6df"),
				"pants": Color("#d9c2a8"),
				"shoe": Color("#383436"),
				"long_hair": true,
				"hairclip": true,
				"dress": false,
			}
		)
		# 叠绘蓝灰校园百褶裙、斜跨帆布书包带与肩头温暖金边逆光
		var s_g: float = 0.78
		var skirt_top_y: float = girl_pos.y - 31.0 * s_g
		var skirt_bot_y: float = girl_pos.y - 13.0 * s_g
		var skirt_poly := PackedVector2Array([
			Vector2(girl_pos.x - 10.5 * s_g, skirt_top_y),
			Vector2(girl_pos.x + 10.5 * s_g, skirt_top_y),
			Vector2(girl_pos.x + 16.5 * s_g, skirt_bot_y),
			Vector2(girl_pos.x - 16.5 * s_g, skirt_bot_y),
		])
		draw_colored_polygon(skirt_poly, Color("#41556b"))
		for pli in 4:
			var pu: float = (float(pli) + 1.0) / 5.0
			draw_line(
				Vector2(lerpf(girl_pos.x - 9.5 * s_g, girl_pos.x + 9.5 * s_g, pu), skirt_top_y + 1.0),
				Vector2(lerpf(girl_pos.x - 14.5 * s_g, girl_pos.x + 14.5 * s_g, pu), skirt_bot_y - 1.0),
				Color("#2b394a", 0.75), 1.1, true
			)
		draw_polyline(skirt_poly, ArtKit.INK, 1.1, true)
		# 斜跨帆布书包带与身侧帆布包角
		draw_line(Vector2(girl_pos.x - 7.0 * s_g, girl_pos.y - 52.0 * s_g), Vector2(girl_pos.x + 11.0 * s_g, skirt_top_y + 3.0), Color("#7d8768"), 3.2, true)
		draw_rect(Rect2(girl_pos.x + 8.0 * s_g, skirt_top_y + 1.0, 9.0 * s_g, 11.0 * s_g), Color("#6b7558"))
		draw_rect(Rect2(girl_pos.x + 8.0 * s_g, skirt_top_y + 1.0, 9.0 * s_g, 11.0 * s_g), ArtKit.INK, false, 1.0)
		# 发丝与右肩暖金色逆光轮光
		draw_arc(Vector2(girl_pos.x + 1.5, girl_pos.y - 68.0 * s_g), 10.8 * s_g, -0.75, 0.85, 10, Color("#ffe39e", 0.82), 1.8, true)
	elif key == "mama":
		# D · 母亲的难处：门缝透出的暖光与挂断的座机电话
		draw_rect(r, Color("#10141a"))
		draw_rect(Rect2(x0, y0 + 114.0, w, h - 114.0), Color("#1c2229"))
		# 门框与虚掩房门门缝亮光
		var door_r := Rect2(x0 + 58.0, y0 + 14.0, 88.0, 108.0)
		draw_rect(door_r, Color("#26201c"))
		draw_rect(Rect2(door_r.end.x - 12.0, door_r.position.y + 2.0, 12.0, door_r.size.y - 2.0), Color("#f5cb86"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(door_r.end.x - 12.0, door_r.end.y),
			Vector2(door_r.end.x, door_r.end.y),
			Vector2(door_r.end.x + 74.0, y0 + h),
			Vector2(door_r.end.x + 16.0, y0 + h),
		]), Color(0.96, 0.78, 0.46, 0.28))
		# 桌角静静扣在座上的老座机电话
		draw_rect(Rect2(x0 + 236.0, y0 + 96.0, 126.0, 38.0), Color("#3b2f26"))
		var ph := Rect2(x0 + 272.0, y0 + 70.0, 54.0, 26.0)
		draw_rect(ph, Color("#284539"))
		draw_line(Vector2(ph.position.x - 4.0, ph.position.y - 2.0), Vector2(ph.end.x + 4.0, ph.position.y - 2.0), Color("#1e362c"), 6.0)
		draw_circle(Vector2(ph.position.x + 2.0, ph.position.y), 4.5, Color("#1e362c"))
		draw_circle(Vector2(ph.end.x - 2.0, ph.position.y), 4.5, Color("#1e362c"))
	else:
		# 初始未选状态：月光映照的窗格与行囊剪影
		draw_rect(r, Color("#151c26"))
		var win_night := Rect2(x0 + 132.0, y0 + 18.0, 146.0, 88.0)
		draw_rect(win_night, Color("#25364a"))
		draw_rect(win_night, Color("#495d73"), false, 2.0)
		draw_line(Vector2(win_night.get_center().x, win_night.position.y), Vector2(win_night.get_center().x, win_night.end.y), Color("#182330"), 2.0)
		draw_line(Vector2(win_night.position.x, win_night.get_center().y), Vector2(win_night.end.x, win_night.get_center().y), Color("#182330"), 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 132.0, y0 + 106.0),
			Vector2(x0 + 278.0, y0 + 106.0),
			Vector2(x0 + 320.0, y0 + h),
			Vector2(x0 + 92.0, y0 + h),
		]), Color(0.68, 0.80, 0.96, 0.14))


func _draw_static_card(title: String, headline: String, body: String) -> void:
	draw_string(_font, Vector2(104.0, 72.0), title, HORIZONTAL_ALIGNMENT_LEFT, 580.0, 22, ThemeKit.GOLD)

	# 中央博物级实物近景展台（绝不与顶标题/关闭按钮/底部说明铭牌重叠）
	var stage := Rect2(104.0, 96.0, 752.0, 314.0)
	if mode == "tape":
		_draw_artifact_tape(stage)
	else:
		_draw_artifact_recorder(stage)
	draw_rect(stage, ThemeKit.GOLD_DIM, false, 1.6)
	draw_rect(stage.grow(-3.0), Color(ThemeKit.GOLD_DIM, 0.24), false, 1.0)
	UiChrome.draw_corner_flourishes(self, stage, ThemeKit.GOLD, 9.0, 1.5)

	# 底部温润羊皮纸典藏说明铭牌（标题 + 金线 + 正文，清晰好读）
	var plaque := Rect2(104.0, 422.0, 752.0, 122.0)
	draw_rect(Rect2(plaque.position + Vector2(3.0, 4.0), plaque.size), Color(0.02, 0.03, 0.04, 0.42))
	draw_rect(plaque, Color("#efe5cf"))
	draw_rect(plaque, ThemeKit.GOLD_DIM, false, 1.6)
	UiChrome.draw_corner_flourishes(self, plaque.grow(-5.0), Color("#8f7c60"), 7.0, 1.3)
	draw_string(_font, Vector2(128.0, 450.0), headline, HORIZONTAL_ALIGNMENT_CENTER, 704.0, 17, ThemeKit.INK)
	draw_line(Vector2(138.0, 463.0), Vector2(822.0, 463.0), Color("#9c8868"), 1.3)
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(138.0, 488.0), body, HORIZONTAL_ALIGNMENT_LEFT, 684.0, 14, 3, Color("#3a3126"), wrap_flags)


func _draw_artifact_tape(stage: Rect2) -> void:
	# 1) 午后暖阳老木桌面与斜射光柱、旧报角、抽屉铜钥匙微光
	ArtKit.draw_wood_planks(self, stage, Color("#6b4d34"), 38.0, 0.10)
	draw_colored_polygon(PackedVector2Array([
		stage.position + Vector2(30.0, 0.0),
		stage.position + Vector2(340.0, 0.0),
		stage.position + Vector2(560.0, stage.size.y),
		stage.position + Vector2(130.0, stage.size.y),
	]), Color(1.0, 0.90, 0.68, 0.14))
	ArtKit.draw_soft_glow(self, stage.get_center() + Vector2(-40.0, -18.0), 128.0, Color("#f7d494"), 0.18, 6)
	# 左下桌角压着的一角泛黄旧报纸
	var np_poly := PackedVector2Array([
		stage.position + Vector2(6.0, stage.size.y - 86.0),
		stage.position + Vector2(118.0, stage.size.y - 46.0),
		stage.position + Vector2(88.0, stage.size.y - 4.0),
		stage.position + Vector2(6.0, stage.size.y - 4.0),
	])
	draw_colored_polygon(np_poly, Color("#d9ccb2", 0.84))
	draw_line(stage.position + Vector2(18.0, stage.size.y - 60.0), stage.position + Vector2(92.0, stage.size.y - 34.0), Color("#6e6556", 0.55), 1.4)
	draw_line(stage.position + Vector2(14.0, stage.size.y - 46.0), stage.position + Vector2(82.0, stage.size.y - 22.0), Color("#6e6556", 0.45), 1.2)
	draw_polyline(np_poly, Color("#8c7c64", 0.72), 1.1, true)
	# 右下抽屉铜钥匙（呼应锁进柜台底抽屉的旧事）
	var key_c := stage.end + Vector2(-64.0, -48.0)
	draw_set_transform(key_c, -0.45, Vector2.ONE)
	draw_circle(Vector2(-20.0, 0.0), 11.0, Color("#cfa75b"))
	draw_circle(Vector2(-20.0, 0.0), 5.0, Color("#59402b"))
	draw_rect(Rect2(-9.0, -3.0, 34.0, 6.0), Color("#c29a4f"))
	draw_rect(Rect2(14.0, 3.0, 4.5, 6.5), Color("#c29a4f"))
	draw_rect(Rect2(21.0, 3.0, 3.5, 5.0), Color("#c29a4f"))
	draw_line(Vector2(-9.0, -1.5), Vector2(24.0, -1.5), Color("#f2d899", 0.72), 1.2)
	draw_set_transform(Vector2.ZERO)

	# 2) 中央 1990 年代经典哑光炭黑盒式磁带特写（456 x 244 px）
	var cw: float = 456.0
	var ch: float = 244.0
	var cx: float = stage.get_center().x
	var cy: float = stage.get_center().y + 2.0
	var c_r := Rect2(cx - cw * 0.5, cy - ch * 0.5, cw, ch)
	var cham: float = 12.0

	# 桌面柔和双层落地投影
	draw_rect(Rect2(c_r.position + Vector2(8.0, 11.0), c_r.size), Color(0.05, 0.03, 0.02, 0.44))
	draw_rect(Rect2(c_r.position + Vector2(4.0, 6.0), c_r.size), Color(0.04, 0.03, 0.02, 0.34))

	# 切角哑光炭黑塑胶外壳主体
	var shell_poly := PackedVector2Array([
		Vector2(c_r.position.x + cham, c_r.position.y),
		Vector2(c_r.end.x - cham, c_r.position.y),
		Vector2(c_r.end.x, c_r.position.y + cham),
		Vector2(c_r.end.x, c_r.end.y - cham),
		Vector2(c_r.end.x - cham, c_r.end.y),
		Vector2(c_r.position.x + cham, c_r.end.y),
		Vector2(c_r.position.x, c_r.end.y - cham),
		Vector2(c_r.position.x, c_r.position.y + cham),
	])
	draw_colored_polygon(shell_poly, Color("#24292e"))
	# 塑胶顶缘受光倒角与底部暗面
	draw_colored_polygon(PackedVector2Array([
		Vector2(c_r.position.x + cham, c_r.position.y + 1.0),
		Vector2(c_r.end.x - cham, c_r.position.y + 1.0),
		Vector2(c_r.end.x - 4.0, c_r.position.y + 10.0),
		Vector2(c_r.position.x + 4.0, c_r.position.y + 10.0),
	]), Color("#464f59", 0.55))
	draw_colored_polygon(PackedVector2Array([
		Vector2(c_r.position.x + 4.0, c_r.end.y - 12.0),
		Vector2(c_r.end.x - 4.0, c_r.end.y - 12.0),
		Vector2(c_r.end.x - cham, c_r.end.y),
		Vector2(c_r.position.x + cham, c_r.end.y),
	]), Color("#12161a", 0.72))

	# 左右外框防滑凸纹压痕（经典老磁带手感细节）
	var inner_m := c_r.grow(-10.0)
	draw_rect(inner_m, Color("#343c44"), false, 1.3)
	for ri in 18:
		var ry: float = c_r.position.y + 26.0 + float(ri) * 10.2
		draw_line(Vector2(c_r.position.x + 3.0, ry), Vector2(c_r.position.x + 9.0, ry), Color("#3f4852", 0.78), 1.6)
		draw_line(Vector2(c_r.end.x - 9.0, ry), Vector2(c_r.end.x - 3.0, ry), Color("#3f4852", 0.78), 1.6)

	# 3) 泛黄米白手写贴纸标签（蓝细横格 + 怀旧红橙色带 + 淡淡水渍圆印 + 钢笔字迹）
	var lbl := Rect2(c_r.position.x + 28.0, c_r.position.y + 18.0, cw - 56.0, 154.0)
	ArtKit.draw_v_gradient(self, lbl, Color("#f4ebd6"), Color("#e3d3b3"), 8)
	# 顶部 90 年代怀旧双色装饰色带
	draw_rect(Rect2(lbl.position.x, lbl.position.y, lbl.size.x, 12.0), Color("#b84b39"))
	draw_rect(Rect2(lbl.position.x, lbl.position.y + 12.0, lbl.size.x, 5.0), Color("#d98b45"))
	draw_string(_font, lbl.position + Vector2(12.0, 10.5), "SIDE A   ·   HIGH BIAS   C-60", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 9, Color("#faf2e1", 0.92))
	draw_string(_font, Vector2(lbl.end.x - 74.0, lbl.position.y + 10.5), "90 MIN", HORIZONTAL_ALIGNMENT_RIGHT, 62.0, 9, Color("#faf2e1", 0.85))
	# 蓝灰色手写贴纸细横线
	for li in 3:
		var ly: float = lbl.position.y + 42.0 + float(li) * 23.0
		draw_line(Vector2(lbl.position.x + 14.0, ly), Vector2(lbl.end.x - 14.0, ly), Color("#6c8fa8", 0.48), 1.0)
	# 右上角淡淡旧茶水/雨水年久水渍圆痕
	var stain_c := Vector2(lbl.end.x - 42.0, lbl.position.y + 38.0)
	draw_circle(stain_c, 19.0, Color("#b59262", 0.14))
	draw_arc(stain_c, 19.0, 0.0, TAU, 22, Color("#9c7849", 0.30), 1.6, true)
	draw_arc(stain_c + Vector2(2.0, -1.0), 14.0, 0.5, PI * 1.6, 16, Color("#a88352", 0.22), 1.1, true)
	# 温润蓝黑钢笔手写字迹
	draw_string(_font, lbl.position + Vector2(18.0, 38.0), "《夏日曲》   1998.07", HORIZONTAL_ALIGNMENT_LEFT, lbl.size.x - 40.0, 15, Color("#24446b"))
	draw_string(_font, lbl.position + Vector2(18.0, 61.0), "给阿棠，明天九点，老地方。", HORIZONTAL_ALIGNMENT_LEFT, lbl.size.x - 40.0, 14, Color("#2b4f7a"))
	draw_rect(lbl, Color("#b09d7c"), false, 1.2)

	# 4) 中央下凹熏黑透明观测窗 + 双六齿白卷轴 + 深棕磁带卷 + 刻度线
	var win := Rect2(cx - 134.0, lbl.position.y + 92.0, 268.0, 56.0)
	draw_rect(win.grow(3.0), Color("#171b1f"))
	draw_rect(win, Color("#12171c"))
	# 顶部余量刻度线 (100 · 50 · 0)
	for ti in 11:
		var tx: float = lerpf(win.position.x + 68.0, win.end.x - 68.0, float(ti) / 10.0)
		var th: float = 6.0 if ti % 5 == 0 else 3.5
		draw_line(Vector2(tx, win.position.y + 3.0), Vector2(tx, win.position.y + 3.0 + th), Color("#d4c9b2", 0.55), 1.0)
	# 两个磁带卷轴中心（左侧卷得饱满、右侧略薄，恰好呼应 40s/48s 的位置！）
	var reel_l := Vector2(cx - 72.0, win.get_center().y + 1.0)
	var reel_r := Vector2(cx + 72.0, win.get_center().y + 1.0)
	# 缠绕在卷轴外围的深棕氧化铁磁带卷（左厚右薄，多层金属光泽同心圈）
	var tape_packs: Array = [
		[reel_l, 48.0, 23.0],
		[reel_r, 34.0, 23.0],
	]
	for tp_var in tape_packs:
		var tp: Array = tp_var as Array
		var rc: Vector2 = tp[0] as Vector2
		var r_out: float = float(tp[1])
		# 仅在观测窗高度范围内自然裁切感（外暗环画在窗外深槽内，窗内清晰）
		var clamped_r: float = minf(r_out, win.size.y * 0.48)
		draw_circle(rc, clamped_r, Color("#3b2315"))
		draw_arc(rc, clamped_r - 2.0, 0.0, TAU, 24, Color("#573620", 0.72), 2.0, true)
		draw_arc(rc, clamped_r * 0.84, 0.0, TAU, 22, Color("#26150c", 0.78), 1.6, true)
		draw_arc(rc, clamped_r * 0.72, -PI * 0.75, -PI * 0.15, 10, Color("#8a5c3a", 0.52), 1.4, true)
	# 中央透视槽可见的深棕磁带带面与导柱
	draw_rect(Rect2(cx - 32.0, win.position.y + 12.0, 64.0, 32.0), Color("#1b2229"))
	draw_line(Vector2(cx - 32.0, win.position.y + 22.0), Vector2(cx + 32.0, win.position.y + 22.0), Color("#633d24", 0.72), 2.0)
	draw_line(Vector2(cx - 32.0, win.position.y + 34.0), Vector2(cx + 32.0, win.position.y + 34.0), Color("#4a2d1b", 0.78), 2.2)

	# 两个精致 6 齿白色磁带卷轴轮毂
	var reel_rot: float = _elapsed * 0.18
	for rc_pt in [reel_l, reel_r]:
		var rc: Vector2 = rc_pt as Vector2
		draw_circle(rc, 21.0, Color("#eae2d1"))
		draw_circle(rc, 18.0, Color("#cfc4b0"))
		draw_circle(rc, 14.5, Color("#171c21"))
		for tooth_i in 6:
			var ang: float = reel_rot + float(tooth_i) * (TAU / 6.0)
			var p_out := rc + Vector2(cos(ang), sin(ang)) * 15.0
			var p_in := rc + Vector2(cos(ang), sin(ang)) * 9.5
			draw_line(p_out, p_in, Color("#f2ebdc"), 3.2, true)
		draw_circle(rc, 5.5, Color("#0d1014"))
		draw_arc(rc, 21.0, 0.0, TAU, 24, Color("#635c50"), 1.2, true)

	# 透明亚克力窗口斜向玻璃高光条
	draw_colored_polygon(PackedVector2Array([
		win.position + Vector2(26.0, 0.0),
		win.position + Vector2(60.0, 0.0),
		win.position + Vector2(18.0, win.size.y),
		win.position + Vector2(-4.0, win.size.y),
	]), Color(1.0, 0.99, 0.95, 0.13))
	draw_colored_polygon(PackedVector2Array([
		win.position + Vector2(168.0, 0.0),
		win.position + Vector2(186.0, 0.0),
		win.position + Vector2(150.0, win.size.y),
		win.position + Vector2(134.0, win.size.y),
	]), Color(1.0, 0.99, 0.95, 0.09))
	draw_rect(win, Color("#49545e"), false, 1.4)

	# 5) 底部经典梯形磁头窗槽（定位孔、主动轮孔、裸露棕色磁带与黄铜弹簧毡垫）
	var bay := PackedVector2Array([
		Vector2(cx - 122.0, c_r.end.y),
		Vector2(cx - 102.0, c_r.end.y - 46.0),
		Vector2(cx + 102.0, c_r.end.y - 46.0),
		Vector2(cx + 122.0, c_r.end.y),
	])
	draw_colored_polygon(bay, Color("#1b2024"))
	draw_polyline(bay, Color("#454e57"), 1.5, true)
	# 梯形槽内两个圆形定位孔 + 两个方形主导轴槽
	draw_circle(Vector2(cx - 64.0, c_r.end.y - 16.0), 8.5, Color("#0d1013"))
	draw_arc(Vector2(cx - 64.0, c_r.end.y - 16.0), 8.5, 0.0, TAU, 16, Color("#4c5661"), 1.3)
	draw_circle(Vector2(cx + 64.0, c_r.end.y - 16.0), 8.5, Color("#0d1013"))
	draw_arc(Vector2(cx + 64.0, c_r.end.y - 16.0), 8.5, 0.0, TAU, 16, Color("#4c5661"), 1.3)
	draw_rect(Rect2(cx - 38.0, c_r.end.y - 21.0, 12.0, 10.0), Color("#0d1013"))
	draw_rect(Rect2(cx + 26.0, c_r.end.y - 21.0, 12.0, 10.0), Color("#0d1013"))
	# 底部裸露的一段深棕磁带、铜片弹簧与米棕毛毡压垫
	draw_rect(Rect2(cx - 20.0, c_r.end.y - 11.0, 40.0, 11.0), Color("#0b0d0f"))
	draw_line(Vector2(cx - 18.0, c_r.end.y - 2.0), Vector2(cx + 18.0, c_r.end.y - 2.0), Color("#5c361e"), 3.0)
	draw_rect(Rect2(cx - 14.0, c_r.end.y - 9.0, 28.0, 3.0), Color("#b89552"))
	draw_rect(Rect2(cx - 8.0, c_r.end.y - 7.5, 16.0, 5.5), Color("#cbb38a"))

	# 6) 五颗银色十字槽精密小螺丝（四角 + 底部中央）
	var screw_pts: Array = [
		[c_r.position + Vector2(18.0, 18.0), 0.3],
		[Vector2(c_r.end.x - 18.0, c_r.position.y + 18.0), 0.9],
		[Vector2(c_r.position.x + 18.0, c_r.end.y - 18.0), 1.2],
		[Vector2(c_r.end.x - 18.0, c_r.end.y - 18.0), 0.5],
		[Vector2(cx, c_r.end.y - 34.0), 0.15],
	]
	for sc_var in screw_pts:
		var sc_item: Array = sc_var as Array
		var sp: Vector2 = sc_item[0] as Vector2
		var sa: float = float(sc_item[1])
		draw_circle(sp, 6.4, Color("#111518"))
		draw_circle(sp, 5.0, Color("#aeb8bf"))
		draw_arc(sp, 4.4, PI * 1.1, PI * 1.85, 8, Color("#eef5f8"), 1.2, true)
		var v1 := Vector2(cos(sa), sin(sa)) * 3.4
		var v2 := Vector2(-sin(sa), cos(sa)) * 3.4
		draw_line(sp - v1, sp + v1, Color("#3a424a"), 1.3, true)
		draw_line(sp - v2, sp + v2, Color("#3a424a"), 1.3, true)

	# 外壳整体斜向丝滑塑胶反光与墨色外轮廓
	draw_colored_polygon(PackedVector2Array([
		Vector2(c_r.position.x + 68.0, c_r.position.y),
		Vector2(c_r.position.x + 120.0, c_r.position.y),
		Vector2(c_r.position.x + 26.0, c_r.end.y),
		Vector2(c_r.position.x + 12.0, c_r.end.y),
	]), Color(1.0, 0.98, 0.94, 0.055))
	draw_polyline(shell_poly, Color("#0d1014"), 1.8, true)
	draw_line(shell_poly[7], shell_poly[0], Color("#0d1014"), 1.8, true)


func _draw_artifact_recorder(stage: Rect2) -> void:
	# 1) 暖木修理台背景 + 台灯柔光 + 角落焊锡丝小卷
	ArtKit.draw_wood_planks(self, stage, Color("#614630"), 36.0, 0.12)
	ArtKit.draw_soft_glow(self, stage.get_center() + Vector2(-60.0, -34.0), 124.0, Color("#f5cb84"), 0.19, 6)
	# 左下桌角一卷细焊锡丝（呼应刚焊好的滤波电容 C3）
	var spool_c := stage.position + Vector2(62.0, stage.size.y - 46.0)
	draw_circle(spool_c + Vector2(2.0, 3.0), 22.0, Color(0.05, 0.03, 0.02, 0.38))
	draw_circle(spool_c, 21.0, Color("#355970"))
	draw_circle(spool_c, 16.5, Color("#bac4c9"))
	for sri in 3:
		draw_arc(spool_c, 11.0 + float(sri) * 2.2, 0.0, TAU, 18, Color("#859199", 0.72), 1.1)
	draw_circle(spool_c, 7.5, Color("#243d4d"))
	draw_line(spool_c + Vector2(18.0, -6.0), spool_c + Vector2(44.0, -18.0), Color("#cfd8de"), 1.8, true)

	# 2) 中央便携式泛黄旧磁带录音机「STAR-88」（486 x 226 px）
	var rw: float = 486.0
	var rh: float = 220.0
	var cx: float = stage.get_center().x - 6.0
	var cy: float = stage.get_center().y + 18.0
	var body_r := Rect2(cx - rw * 0.5, cy - rh * 0.5, rw, rh)

	# 机身顶部：断了一半的金属折柄提手（左完好拱臂 + 中段参差断口 + 右空支架）
	var h_l_x: float = body_r.position.x + 36.0
	var h_r_x: float = body_r.end.x - 36.0
	var h_top_y: float = body_r.position.y - 34.0
	# 左固定金属耳座
	draw_rect(Rect2(h_l_x - 10.0, body_r.position.y - 10.0, 20.0, 12.0), Color("#636c73"))
	draw_rect(Rect2(h_l_x - 10.0, body_r.position.y - 10.0, 20.0, 12.0), ThemeKit.INK, false, 1.2)
	# 左半段镀铬提手弯杆（延至中偏右处突然锯齿断裂！）
	var break_x: float = cx + 26.0
	var handle_pts := PackedVector2Array([
		Vector2(h_l_x, body_r.position.y - 8.0),
		Vector2(h_l_x + 4.0, h_top_y + 4.0),
		Vector2(h_l_x + 18.0, h_top_y),
		Vector2(break_x, h_top_y),
	])
	draw_polyline(handle_pts, Color("#40474d"), 10.0, true)
	draw_polyline(handle_pts, Color("#adb8bf"), 7.2, true)
	draw_polyline(handle_pts, Color("#eef5f8", 0.78), 2.2, true)
	# 参差锯齿金属断口
	var jag_poly := PackedVector2Array([
		Vector2(break_x - 2.0, h_top_y - 4.5),
		Vector2(break_x + 8.0, h_top_y - 2.5),
		Vector2(break_x + 3.0, h_top_y + 0.5),
		Vector2(break_x + 10.0, h_top_y + 3.8),
		Vector2(break_x - 2.0, h_top_y + 4.5),
	])
	draw_colored_polygon(jag_poly, Color("#858f96"))
	draw_polyline(jag_poly, Color("#24292e"), 1.2, true)
	# 右侧空荡磨损的残余提手支架座
	draw_rect(Rect2(h_r_x - 10.0, body_r.position.y - 10.0, 20.0, 12.0), Color("#596168"))
	draw_line(Vector2(h_r_x - 4.0, body_r.position.y - 10.0), Vector2(h_r_x + 2.0, body_r.position.y - 16.0), Color("#8c969e"), 3.2, true)
	draw_rect(Rect2(h_r_x - 10.0, body_r.position.y - 10.0, 20.0, 12.0), ThemeKit.INK, false, 1.2)

	# 顶部一排 5 颗金属面机械琴键按钮（REC / PLAY / REW / FF / STOP）
	var key_names: Array = ["REC", "PLAY", "REW", "FF", "STOP"]
	var keys_x0: float = body_r.position.x + 172.0
	var key_w: float = 42.0
	var key_gap: float = 6.0
	draw_rect(Rect2(keys_x0 - 5.0, body_r.position.y - 13.0, 5.0 * (key_w + key_gap) + 4.0, 14.0), Color("#23282d"))
	for ki in 5:
		var kx: float = keys_x0 + float(ki) * (key_w + key_gap)
		var depress: float = 3.0 if ki == 1 else 0.0
		var kr := Rect2(kx, body_r.position.y - 16.0 + depress, key_w, 16.0 - depress)
		draw_rect(kr, Color("#b9c3c9"))
		draw_rect(Rect2(kr.position.x, kr.position.y, kr.size.x, 4.5), Color("#edf3f6"))
		draw_rect(Rect2(kr.position.x, kr.end.y - 3.5, kr.size.x, 3.5), Color("#707b82"))
		if ki == 0:
			draw_circle(Vector2(kr.get_center().x, kr.position.y + 8.5), 3.0, Color("#c73c32"))
		draw_rect(kr, ThemeKit.INK, false, 1.1)

	# 右侧突出滚花金属音量旋钮与耳机/电源插孔
	var wheel_r := Rect2(body_r.end.x - 1.0, body_r.position.y + 42.0, 14.0, 52.0)
	draw_rect(wheel_r, Color("#343b42"))
	for kn_i in 10:
		var kny: float = wheel_r.position.y + 3.0 + float(kn_i) * 5.0
		draw_line(Vector2(wheel_r.position.x + 1.0, kny), Vector2(wheel_r.end.x - 1.0, kny), Color("#8c98a1", 0.85), 1.4)
	draw_rect(wheel_r, ThemeKit.INK, false, 1.3)
	draw_rect(Rect2(body_r.end.x - 1.0, body_r.position.y + 114.0, 7.0, 14.0), Color("#596269"))
	draw_rect(Rect2(body_r.end.x - 1.0, body_r.position.y + 138.0, 7.0, 14.0), Color("#596269"))

	# 机身落地阴影
	draw_rect(Rect2(body_r.position + Vector2(8.0, 10.0), body_r.size), Color(0.04, 0.03, 0.02, 0.44))

	# 3) 标志性泛黄象牙白塑胶外壳（右下角清晰缺角磕痕 + 露出灰黑内架 + 细密发丝裂纹！）
	var chip_w: float = 34.0
	var chip_h: float = 28.0
	# 缺角处露出的内部深灰金属内骨架
	draw_colored_polygon(PackedVector2Array([
		Vector2(body_r.end.x - chip_w - 2.0, body_r.end.y - 2.0),
		Vector2(body_r.end.x - 2.0, body_r.end.y - chip_h - 2.0),
		Vector2(body_r.end.x - 5.0, body_r.end.y - 5.0),
	]), Color("#32383e"))
	# 泛黄老化机身主多边形（右下锯齿缺角）
	var case_poly := PackedVector2Array([
		Vector2(body_r.position.x + 8.0, body_r.position.y),
		Vector2(body_r.end.x - 8.0, body_r.position.y),
		Vector2(body_r.end.x, body_r.position.y + 8.0),
		Vector2(body_r.end.x, body_r.end.y - chip_h),
		Vector2(body_r.end.x - 12.0, body_r.end.y - chip_h + 7.0),
		Vector2(body_r.end.x - 18.0, body_r.end.y - 12.0),
		Vector2(body_r.end.x - chip_w, body_r.end.y),
		Vector2(body_r.position.x + 8.0, body_r.end.y),
		Vector2(body_r.position.x, body_r.end.y - 8.0),
		Vector2(body_r.position.x, body_r.position.y + 8.0),
	])
	draw_colored_polygon(case_poly, Color("#d9cba8"))
	# 上半受光淡象牙高光 + 下半泛黄老化暗部
	draw_colored_polygon(PackedVector2Array([
		Vector2(body_r.position.x + 8.0, body_r.position.y + 1.0),
		Vector2(body_r.end.x - 8.0, body_r.position.y + 1.0),
		Vector2(body_r.end.x - 2.0, body_r.position.y + 28.0),
		Vector2(body_r.position.x + 2.0, body_r.position.y + 28.0),
	]), Color("#ebe2c8", 0.65))
	draw_colored_polygon(PackedVector2Array([
		Vector2(body_r.position.x + 2.0, body_r.end.y - 26.0),
		Vector2(body_r.end.x - 22.0, body_r.end.y - 26.0),
		Vector2(body_r.end.x - chip_w, body_r.end.y),
		Vector2(body_r.position.x + 8.0, body_r.end.y),
	]), Color("#b5a179", 0.56))
	# 磕角亮白塑胶断面边与向左上蔓延的两道发丝裂纹
	draw_polyline(PackedVector2Array([
		Vector2(body_r.end.x, body_r.end.y - chip_h),
		Vector2(body_r.end.x - 12.0, body_r.end.y - chip_h + 7.0),
		Vector2(body_r.end.x - 18.0, body_r.end.y - 12.0),
		Vector2(body_r.end.x - chip_w, body_r.end.y),
	]), Color("#f5eee0"), 2.4, true)
	draw_polyline(PackedVector2Array([
		Vector2(body_r.end.x - 16.0, body_r.end.y - 15.0),
		Vector2(body_r.end.x - 36.0, body_r.end.y - 28.0),
		Vector2(body_r.end.x - 54.0, body_r.end.y - 34.0),
	]), Color("#6e5f48", 0.78), 1.1, true)
	draw_line(Vector2(body_r.end.x - 36.0, body_r.end.y - 28.0), Vector2(body_r.end.x - 42.0, body_r.end.y - 44.0), Color("#6e5f48", 0.56), 0.9, true)

	# 顶部按键丝印字样与金属装饰腰线
	for ki in 5:
		var kx: float = keys_x0 + float(ki) * (key_w + key_gap)
		draw_string(_font, Vector2(kx, body_r.position.y + 15.0), str(key_names[ki]), HORIZONTAL_ALIGNMENT_CENTER, key_w, 9, Color("#524739"))
	draw_line(Vector2(body_r.position.x + 12.0, body_r.position.y + 24.0), Vector2(body_r.end.x - 12.0, body_r.position.y + 24.0), Color("#9e8e70"), 1.4)

	# 4) 左侧拉丝枪灰金属扬声器格栅（内部隐约纸盆阴晕 + 清晰横向百叶槽 + STAR-88 铭牌）
	var spk := Rect2(body_r.position.x + 22.0, body_r.position.y + 42.0, 178.0, 148.0)
	# 银色铭牌「STAR-88」
	var badge := Rect2(spk.position.x, body_r.position.y + 28.0, 96.0, 12.0)
	draw_rect(badge, Color("#2b3238"))
	draw_rect(Rect2(badge.position.x, badge.position.y, 12.0, badge.size.y), Color("#b84336"))
	draw_string(_font, badge.position + Vector2(16.0, 10.0), "STAR-88", HORIZONTAL_ALIGNMENT_LEFT, 78.0, 9, Color("#e8edf0"))
	# 格栅金属底板与镀铬边框
	draw_rect(spk.grow(2.5), Color("#9ca7ae"))
	ArtKit.draw_v_gradient(self, spk, Color("#3f474f"), Color("#292f36"), 6)
	# 格栅背后隐约可见的圆形喇叭纸盆与防尘帽阴影
	var cone_c := spk.get_center()
	draw_circle(cone_c, 58.0, Color("#181c20", 0.72))
	draw_arc(cone_c, 52.0, 0.0, TAU, 26, Color("#49535c", 0.35), 2.0)
	draw_circle(cone_c, 18.0, Color("#111417", 0.85))
	# 清晰等距横向百叶栅条与金属上缘细高光
	for li in 14:
		var ly: float = spk.position.y + 8.0 + float(li) * 10.2
		draw_line(Vector2(spk.position.x + 5.0, ly), Vector2(spk.end.x - 5.0, ly), Color("#15191d"), 3.2)
		draw_line(Vector2(spk.position.x + 5.0, ly - 2.0), Vector2(spk.end.x - 5.0, ly - 2.0), Color("#8c98a1", 0.65), 1.1)
	draw_rect(spk, Color("#1e2328"), false, 1.5)

	# 5) 右侧下凹深色磁带仓门（透明观测窗 + 缓慢转动双卷轴 + 机械计数器 + 修复后温柔亮起的电源 LED）
	var deck := Rect2(body_r.position.x + 218.0, body_r.position.y + 42.0, 236.0, 148.0)
	draw_rect(deck.grow(2.0), Color("#9e8e70"))
	ArtKit.draw_v_gradient(self, deck, Color("#2d343b"), Color("#1d2228"), 6)
	draw_rect(deck, Color("#737f87"), false, 1.4)
	# 仓门顶部丝印字样
	draw_string(_font, deck.position + Vector2(12.0, 16.0), "CASSETTE DECK  ·  AUTO STOP", HORIZONTAL_ALIGNMENT_LEFT, 196.0, 9, Color("#c9d2d8", 0.82))

	# 仓门中央透明视窗（内置缓缓旋转的磁带卷轴，宣告电容 C3 已焊好复生！）
	var dwin := Rect2(deck.position.x + 20.0, deck.position.y + 28.0, deck.size.x - 40.0, 82.0)
	draw_rect(dwin.grow(2.0), Color("#111519"))
	draw_rect(dwin, Color("#181f26"))
	# 窗内微型磁带标签与双转轴
	draw_rect(Rect2(dwin.position.x + 12.0, dwin.position.y + 8.0, dwin.size.x - 24.0, 22.0), Color("#dfd4bc", 0.82))
	draw_rect(Rect2(dwin.position.x + 12.0, dwin.position.y + 8.0, dwin.size.x - 24.0, 5.0), Color("#b34a39", 0.85))
	var d_rot: float = _elapsed * 1.1
	for r_off_x in [-44.0, 44.0]:
		var rc := Vector2(dwin.get_center().x + float(r_off_x), dwin.position.y + 52.0)
		draw_circle(rc, 22.0 if r_off_x < 0.0 else 17.0, Color("#3d2517"))
		draw_circle(rc, 12.5, Color("#e8e0cf"))
		draw_circle(rc, 8.5, Color("#161b20"))
		for ti in 6:
			var a: float = d_rot + float(ti) * (TAU / 6.0)
			draw_line(rc + Vector2(cos(a), sin(a)) * 9.0, rc + Vector2(cos(a), sin(a)) * 5.0, Color("#f2ebdc"), 2.0, true)
		draw_circle(rc, 3.0, Color("#0d1014"))
	# 视窗斜向玻璃反光
	draw_colored_polygon(PackedVector2Array([
		dwin.position + Vector2(22.0, 0.0), dwin.position + Vector2(56.0, 0.0),
		dwin.position + Vector2(20.0, dwin.size.y), dwin.position + Vector2(0.0, dwin.size.y),
	]), Color(1.0, 0.99, 0.96, 0.14))
	draw_rect(dwin, Color("#57646e"), false, 1.3)

	# 仓门左下：机械三位磁带计数器「0 4 0」
	var cnt := Rect2(deck.position.x + 20.0, deck.end.y - 26.0, 58.0, 16.0)
	draw_rect(cnt, Color("#0f1317"))
	draw_rect(cnt, Color("#6e7a82"), false, 1.1)
	draw_string(_font, cnt.position + Vector2(6.0, 12.5), "0 4 0", HORIZONTAL_ALIGNMENT_LEFT, 48.0, 11, Color("#ebe5d5"))
	draw_string(_font, Vector2(cnt.end.x + 8.0, cnt.position.y + 12.0), "COUNTER", HORIZONTAL_ALIGNMENT_LEFT, 62.0, 8, Color("#8f9ba3"))

	# 右上柔和呼吸的绿色修复电源指示 LED（C3 已焊新 · 机芯重转！）
	var led_c := Vector2(body_r.end.x - 42.0, body_r.position.y + 32.0)
	var led_pulse: float = 0.78 + 0.22 * sin(_elapsed * 3.4)
	ArtKit.draw_soft_glow(self, led_c, 18.0, Color("#5be082"), 0.42 * led_pulse, 4)
	draw_circle(led_c, 5.2, Color("#6a737a"))
	draw_circle(led_c, 3.6, Color("#3fc768").lerp(Color("#a8ffba"), 0.35 * led_pulse))
	draw_circle(led_c + Vector2(-1.1, -1.1), 1.3, Color(1.0, 1.0, 1.0, 0.92))
	draw_string(_font, Vector2(led_c.x - 58.0, led_c.y + 3.5), "POWER", HORIZONTAL_ALIGNMENT_RIGHT, 48.0, 8, Color("#524739"))

	# 机身外轮廓黑线描边
	draw_polyline(case_poly, ThemeKit.INK, 1.8, true)
	draw_line(case_poly[9], case_poly[0], ThemeKit.INK, 1.8, true)
