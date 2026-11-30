extends Control

## 第三幕与尾声多用途程序化近景查看器（纯矢量几何绘制，零外部位图依赖）：
## 支持模式：
## - "phone_album"（唐棠手机相册 3 张，吴叔贴着屏幕看孙子照片）
## - "checklist"（搬家清单「带走又划掉」）
## - "watch_moon"（尾声夜里掏出走得很慢的旧手表：尝试拨回表针 / 放回兜里不再动）
## - "recorder" / "tape"（手记回看细看模式）

signal album_finished
signal watch_decided(choice_id: String)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")

var mode: String = "phone_album"
var slide_idx: int = 0
var seen_slides: Dictionary = {0: true}
var watch_attempted_turn: bool = false
var _font: Font
var _elapsed: float = 0.0

var _prev_btn: Button
var _next_btn: Button
var _opt_a_btn: Button
var _opt_b_btn: Button
var _close_btn: Button


func _ready() -> void:
	custom_minimum_size = Vector2(960.0, 600.0)
	size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeKit.font()
	_build_ui()
	_sync_ui()


func _build_ui() -> void:
	_prev_btn = ThemeKit.make_button("< 上一张 [A]", 13, 140.0, 34.0)
	_prev_btn.position = Vector2(210.0, 502.0)
	_prev_btn.pressed.connect(func() -> void:
		step_slide(-1)
	)
	add_child(_prev_btn)

	_next_btn = ThemeKit.make_button("下一张 [D] >", 13, 140.0, 34.0)
	_next_btn.position = Vector2(368.0, 502.0)
	_next_btn.pressed.connect(func() -> void:
		step_slide(1)
	)
	add_child(_next_btn)

	_opt_a_btn = ThemeKit.make_button("试着伸指摸向表冠 [1]", 14, 240.0, 38.0)
	_opt_a_btn.position = Vector2(210.0, 496.0)
	_opt_a_btn.pressed.connect(_on_watch_try_turn)
	add_child(_opt_a_btn)

	_opt_b_btn = ThemeKit.make_button("把表放回兜里，不再动它 [2]", 14, 250.0, 38.0)
	_opt_b_btn.position = Vector2(476.0, 496.0)
	_opt_b_btn.pressed.connect(func() -> void:
		watch_decided.emit("rest_pocket")
	)
	add_child(_opt_b_btn)

	_close_btn = ThemeKit.make_button("合上 [E / Esc]", 13, 138.0, 34.0)
	_close_btn.position = Vector2(746.0, 46.0)
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)


func open_mode(p_mode: String) -> void:
	mode = p_mode
	slide_idx = 0
	seen_slides = {0: true}
	watch_attempted_turn = false
	visible = true
	_sync_ui()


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


func _on_watch_try_turn() -> void:
	if not watch_attempted_turn:
		watch_attempted_turn = true
		_sync_ui()
		return
	watch_decided.emit("touched_then_kept")


func _on_close_pressed() -> void:
	if mode == "phone_album" and seen_slides.size() >= Act3Data.PHONE_ALBUM_SLIDES.size():
		album_finished.emit()
	else:
		closed.emit()


func _sync_ui() -> void:
	var is_album: bool = mode == "phone_album"
	var is_watch: bool = mode == "watch_moon"
	_prev_btn.visible = is_album
	_next_btn.visible = is_album
	_prev_btn.disabled = slide_idx <= 0
	_next_btn.disabled = slide_idx >= Act3Data.PHONE_ALBUM_SLIDES.size() - 1
	_opt_a_btn.visible = is_watch
	_opt_b_btn.visible = is_watch
	if is_watch:
		_opt_a_btn.text = "指尖停在表冠上——还是放下了" if watch_attempted_turn else "试着拨回表针 [1]"
		_opt_a_btn.disabled = watch_attempted_turn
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
		if code == KEY_1:
			_on_watch_try_turn()
			get_viewport().set_input_as_handled()
		elif code == KEY_2 or code == KEY_E or code == KEY_SPACE:
			watch_decided.emit("touched_then_kept" if watch_attempted_turn else "rest_pocket")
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
	draw_string(_font, Vector2(104.0, 72.0), "唐棠的手机相册（%d / 3）" % (slide_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, 560.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(104.0, 98.0), str(slide.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 600.0, 14, ThemeKit.PAPER)

	# 发光手机边框与写真插画
	var phone := Rect2(146.0, 126.0, 276.0, 336.0)
	draw_circle(phone.get_center(), 170.0, Color(0.72, 0.88, 1.0, 0.09))
	draw_rect(Rect2(phone.position.x + 4.0, phone.position.y + 5.0, phone.size.x, phone.size.y), Color(0.02, 0.03, 0.05, 0.48))
	draw_rect(phone, Color("#11161c"))
	draw_rect(phone, Color("#607280"), false, 2.0)
	# 听筒与底部导航横条
	draw_line(Vector2(phone.get_center().x - 16.0, phone.position.y + 12.0), Vector2(phone.get_center().x + 16.0, phone.position.y + 12.0), Color("#3c4852"), 2.2)
	draw_circle(Vector2(phone.get_center().x - 26.0, phone.position.y + 12.0), 2.2, Color("#2c4152"))
	draw_line(Vector2(phone.get_center().x - 28.0, phone.end.y - 11.0), Vector2(phone.get_center().x + 28.0, phone.end.y - 11.0), Color("#4a5864"), 2.4)

	var scr := Rect2(phone.position + Vector2(16.0, 24.0), phone.size - Vector2(32.0, 48.0))
	if slide_idx == 0:
		# 第 1 张：暖光襁褓满月孙子照片
		draw_rect(scr, Color("#f4e6ce"))
		draw_colored_polygon(PackedVector2Array([
			scr.position,
			scr.position + Vector2(126.0, 0.0),
			scr.position + Vector2(218.0, scr.size.y),
			scr.position + Vector2(42.0, scr.size.y),
		]), Color(1.0, 0.97, 0.88, 0.45))
		var b_center := scr.get_center() + Vector2(0.0, 18.0)
		# 棉布花纹小襁褓
		draw_circle(b_center, 54.0, Color("#efd196"))
		draw_circle(b_center, 54.0, Color("#c9a362"), false, 1.4)
		for qx: float in PackedFloat32Array([-24.0, 0.0, 24.0]):
			draw_line(b_center + Vector2(qx - 12.0, -14.0), b_center + Vector2(qx + 12.0, 28.0), Color("#d9b471", 0.55), 1.1)
		# 婴儿笑脸、胎发与红扑扑脸蛋
		var head_c := scr.get_center() + Vector2(0.0, -20.0)
		draw_circle(head_c, 26.0, Color("#edd0b4"))
		draw_arc(head_c + Vector2(0.0, -22.0), 6.0, PI * 0.2, PI * 1.4, 8, Color("#4a382b"), 1.6)
		draw_arc(head_c + Vector2(-8.0, -2.0), 4.0, PI * 1.1, PI * 1.9, 8, ThemeKit.INK, 1.6)
		draw_arc(head_c + Vector2(8.0, -2.0), 4.0, PI * 1.1, PI * 1.9, 8, ThemeKit.INK, 1.6)
		draw_circle(head_c + Vector2(-13.0, 5.0), 4.5, Color(0.92, 0.56, 0.50, 0.36))
		draw_circle(head_c + Vector2(13.0, 5.0), 4.5, Color(0.92, 0.56, 0.50, 0.36))
		draw_arc(head_c + Vector2(0.0, 5.0), 5.0, 0.15, PI - 0.15, 8, Color("#9e5648"), 1.5)
	elif slide_idx == 1:
		# 第 2 张：海南阳光海风、波光海鸥与滨海步道栏杆
		draw_rect(scr, Color("#cfe6f2"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 84.0, scr.size.x, 56.0), Color("#e6ecd8"))
		draw_circle(scr.position + Vector2(192.0, 46.0), 32.0, Color(1.0, 0.92, 0.64, 0.32))
		draw_circle(scr.position + Vector2(192.0, 46.0), 19.0, Color("#fae29b"))
		# 远空双海鸥轻扇翅
		_draw_gull(scr.position + Vector2(82.0, 52.0), 7.5, _elapsed * 3.6)
		_draw_gull(scr.position + Vector2(114.0, 66.0), 5.5, _elapsed * 3.6 + 1.2)
		# 碧海与动态轻柔水波纹
		var sea_y: float = scr.position.y + 136.0
		draw_rect(Rect2(scr.position.x, sea_y, scr.size.x, 96.0), Color("#3d82a3"))
		for ri in 6:
			var rf: float = float(ri)
			var ry: float = sea_y + 12.0 + rf * 14.0
			var rx_shift: float = sin(_elapsed * 2.2 + rf * 1.3) * 10.0
			draw_line(Vector2(scr.position.x + 18.0 + rx_shift, ry), Vector2(scr.position.x + 96.0 + rx_shift, ry), Color(0.86, 0.96, 1.0, 0.42), 1.4)
			draw_line(Vector2(scr.position.x + 136.0 - rx_shift, ry + 4.0), Vector2(scr.position.x + 216.0 - rx_shift, ry + 4.0), Color(0.98, 0.94, 0.78, 0.46), 1.4)
		# 前景滨海石板步道与白色护栏
		var walk_y: float = scr.end.y - 56.0
		draw_rect(Rect2(scr.position.x, walk_y, scr.size.x, 56.0), Color("#d9d2c3"))
		draw_line(Vector2(scr.position.x, walk_y - 18.0), Vector2(scr.end.x, walk_y - 18.0), Color("#f5f7f8"), 2.4)
		for post_x in range(int(scr.position.x) + 18, int(scr.end.x), 36):
			draw_line(Vector2(float(post_x), walk_y - 18.0), Vector2(float(post_x), walk_y + 2.0), Color("#e2e8ec"), 2.0)
		# 左上椰叶剪影与步道边吹海风人影
		draw_line(scr.position, scr.position + Vector2(58.0, 34.0), Color("#3b5e44"), 3.0)
		for fi in 4:
			var fx_end: float = 18.0 + float(fi) * 12.0
			draw_line(scr.position + Vector2(fx_end, fx_end * 0.55), scr.position + Vector2(fx_end - 8.0, fx_end * 0.55 + 18.0), Color("#4b7554"), 1.8)
		draw_rect(Rect2(scr.get_center().x - 12.0, scr.get_center().y + 4.0, 24.0, 58.0), Color("#f2f4f5"))
		draw_circle(scr.get_center() + Vector2(0.0, -8.0), 11.5, Color("#d4a482"))
	else:
		# 第 3 张：暖橘黄昏海滩、波光远鸥、沿海栈道与拎沙滩小桶的学步小孙子
		draw_rect(Rect2(scr.position.x, scr.position.y, scr.size.x, 48.0), Color("#cf6f4e"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 48.0, scr.size.x, 46.0), Color("#e89b61"))
		draw_rect(Rect2(scr.position.x, scr.position.y + 94.0, scr.size.x, 42.0), Color("#f5cd8c"))
		draw_circle(scr.position + Vector2(124.0, 94.0), 22.0, Color("#fff0b8", 0.78))
		_draw_gull(scr.position + Vector2(64.0, 44.0), 6.5, _elapsed * 3.2)
		_draw_gull(scr.position + Vector2(182.0, 56.0), 5.5, _elapsed * 3.2 + 1.7)
		# 暮色海面与碎金波纹
		var s2_y: float = scr.position.y + 132.0
		draw_rect(Rect2(scr.position.x, s2_y, scr.size.x, 54.0), Color("#3a647a"))
		for wi in 5:
			var wf: float = float(wi)
			var wy: float = s2_y + 8.0 + wf * 9.5
			var w_off: float = sin(_elapsed * 2.5 + wf * 1.4) * 8.0
			draw_line(Vector2(scr.position.x + 86.0 + w_off, wy), Vector2(scr.position.x + 158.0 + w_off, wy), Color(1.0, 0.86, 0.56, 0.58), 1.6)
		# 沙滩与右侧沿海木栈道边沿
		var sand_y: float = scr.position.y + 186.0
		draw_rect(Rect2(scr.position.x, sand_y, scr.size.x, scr.end.y - sand_y), Color("#c9ae84"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(scr.end.x - 54.0, sand_y),
			Vector2(scr.end.x, sand_y),
			Vector2(scr.end.x, scr.end.y),
			Vector2(scr.end.x - 86.0, scr.end.y),
		]), Color("#8c6f52"))
		for plank_y in range(int(sand_y) + 12, int(scr.end.y), 14):
			draw_line(Vector2(scr.end.x - 74.0, float(plank_y)), Vector2(scr.end.x, float(plank_y)), Color("#5e4833", 0.55), 1.2)
		# 父母背影 + 中间戴遮阳帽拎红黄沙滩小桶的学步幼儿
		var fam_y: float = sand_y + 16.0
		draw_rect(Rect2(scr.get_center().x - 52.0, fam_y - 22.0, 20.0, 54.0), Color("#4e6675"))
		draw_circle(Vector2(scr.get_center().x - 42.0, fam_y - 31.0), 8.5, Color("#2c2724"))
		draw_rect(Rect2(scr.get_center().x + 22.0, fam_y - 18.0, 18.0, 50.0), Color("#9e6b5e"))
		draw_circle(Vector2(scr.get_center().x + 31.0, fam_y - 26.0), 8.0, Color("#2c2724"))
		# 学步幼儿与轻晃小沙桶
		var kid_c := Vector2(scr.get_center().x - 6.0, fam_y + 6.0)
		draw_rect(Rect2(kid_c.x - 7.0, kid_c.y, 14.0, 24.0), Color("#f2d57e"))
		draw_circle(kid_c + Vector2(0.0, -6.0), 6.8, Color("#deb08e"))
		draw_arc(kid_c + Vector2(0.0, -8.0), 8.5, PI, TAU, 10, Color("#f5efe0"), 3.0)
		var bkt_dx: float = sin(_elapsed * 3.0) * 1.8
		var bkt_pos := kid_c + Vector2(11.0 + bkt_dx, 10.0)
		draw_arc(bkt_pos + Vector2(5.5, 0.0), 5.0, PI, TAU, 8, Color("#eaeff2"), 1.3)
		draw_colored_polygon(PackedVector2Array([
			bkt_pos,
			bkt_pos + Vector2(11.0, 0.0),
			bkt_pos + Vector2(9.5, 11.0),
			bkt_pos + Vector2(1.5, 11.0),
		]), Color("#d95343"))
		draw_line(bkt_pos, bkt_pos + Vector2(11.0, 0.0), Color("#f5d156"), 2.0)

	draw_rect(scr, Color("#2b3640"), false, 1.2)

	# 右侧：吴叔凑近看屏幕的反光镜片与台词框
	var wu_card := Rect2(460.0, 134.0, 392.0, 320.0)
	draw_rect(wu_card, Color("#141a20"))
	draw_rect(wu_card, ThemeKit.GOLD_DIM, false, 1.3)
	var wu_head := Vector2(656.0, 212.0)
	# 肩领剪影
	draw_colored_polygon(PackedVector2Array([
		wu_head + Vector2(-46.0, 38.0),
		wu_head + Vector2(-18.0, 22.0),
		wu_head + Vector2(18.0, 22.0),
		wu_head + Vector2(46.0, 38.0),
	]), Color("#4c5473"))
	draw_circle(wu_head, 28.0, Color("#cca07c"))
	draw_arc(wu_head + Vector2(0.0, -4.0), 29.0, PI * 0.96, PI * 2.04, 18, Color("#c2c9c4"), 8.0)
	var l_lens := Rect2(wu_head.x - 20.0, wu_head.y - 6.0, 17.0, 12.0)
	var r_lens := Rect2(wu_head.x + 3.0, wu_head.y - 6.0, 17.0, 12.0)
	draw_rect(l_lens, Color("#d8ecf5"))
	draw_rect(r_lens, Color("#d8ecf5"))
	draw_line(Vector2(l_lens.end.x, wu_head.y - 1.0), Vector2(r_lens.position.x, wu_head.y - 1.0), Color("#594c3b"), 1.6)
	# 镜片上缓慢滑过的斜向手机屏幕反光
	var glint_shift: float = sin(_elapsed * 1.9) * 3.8
	var lenses: Array[Rect2] = [l_lens, r_lens]
	for lr: Rect2 in lenses:
		var gx0: float = clampf(lr.position.x + 3.5 + glint_shift, lr.position.x + 1.5, lr.end.x - 6.0)
		draw_line(Vector2(gx0, lr.end.y - 2.0), Vector2(gx0 + 5.5, lr.position.y + 2.0), Color(1.0, 1.0, 1.0, 0.88), 1.9)
		draw_rect(lr, Color("#594c3b"), false, 1.2)

	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(470.0, 278.0), str(slide.get("caption", "")), HORIZONTAL_ALIGNMENT_LEFT, 372.0, 12, 3, ThemeKit.PAPER, wrap_flags)
	draw_multiline_string(_font, Vector2(470.0, 348.0), str(slide.get("wu_line", "")), HORIZONTAL_ALIGNMENT_LEFT, 372.0, 12, 3, ThemeKit.GOLD, wrap_flags)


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
	draw_string(_font, Vector2(104.0, 72.0), "月光下的旧手表 · 假期最后一夜", HORIZONTAL_ALIGNMENT_LEFT, 640.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(104.0, 98.0), "表针在冷清的月光里一下一下慢吞吞走着。能改哪一件呢？小满的复试、老周的螺丝、吴叔的那句话、还是妈电话里的难处？", HORIZONTAL_ALIGNMENT_LEFT, 740.0, 13, ThemeKit.PAPER_DIM)

	# 老旧手表放大特写（月光银蓝光泽与表镜流光）
	var wc := Vector2(480.0, 264.0)
	draw_circle(wc, 130.0, Color(0.54, 0.72, 0.92, 0.11))
	draw_rect(Rect2(wc.x - 28.0, 128.0, 56.0, 272.0), Color("#4a3426"))
	draw_rect(Rect2(wc.x - 28.0, 128.0, 56.0, 272.0), Color("#2b1e15"), false, 1.3)
	draw_circle(wc, 74.0, Color("#b89151"))
	draw_circle(wc, 64.0, Color("#eae0ca"))
	draw_circle(wc, 64.0, ThemeKit.INK, false, 2.0)
	for h in 12:
		var a: float = -PI * 0.5 + float(h) * (TAU / 12.0)
		draw_line(wc + Vector2(cos(a), sin(a)) * 48.0, wc + Vector2(cos(a), sin(a)) * 58.0, ThemeKit.INK, 2.0 if h % 3 == 0 else 1.2)
	# 表冠（若尝试伸指，略带暖金呼吸光圈）
	if watch_attempted_turn:
		draw_circle(Vector2(wc.x + 77.0, wc.y), 16.0, Color(ThemeKit.GOLD, 0.20 + 0.10 * sin(_elapsed * 4.0)))
	draw_rect(Rect2(wc.x + 70.0, wc.y - 10.0, 14.0, 20.0), ThemeKit.GOLD if watch_attempted_turn else Color("#9e7c44"))
	var sec_ang: float = -PI * 0.5 + floorf(_elapsed) * (TAU / 60.0)
	draw_line(wc, wc + Vector2(cos(sec_ang), sin(sec_ang)) * 52.0, ThemeKit.RED, 1.8, true)
	draw_line(wc, wc + Vector2(-24.0, -28.0), ThemeKit.INK, 3.2, true)
	draw_line(wc, wc + Vector2(36.0, -8.0), ThemeKit.INK, 2.2, true)
	draw_circle(wc, 4.5, ThemeKit.INK)
	draw_line(wc + Vector2(-36.0, -26.0), wc + Vector2(-12.0, -46.0), Color(1.0, 1.0, 1.0, 0.35), 2.4)

	var sub_txt: String = (
		"指尖在表冠上停了很久——别人的日子，自己伸手拨得回去吗？还是不碰了。"
		if watch_attempted_turn
		else "你把它从兜里掏出来，借着窗外一点月光端详着。"
	)
	draw_string(_font, Vector2(90.0, 444.0), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, 780.0, 15, ThemeKit.GOLD if watch_attempted_turn else ThemeKit.PAPER)


func _draw_static_card(title: String, headline: String, body: String) -> void:
	draw_string(_font, Vector2(104.0, 72.0), title, HORIZONTAL_ALIGNMENT_LEFT, 560.0, 22, ThemeKit.GOLD)
	var sheet := Rect2(180.0, 150.0, 600.0, 260.0)
	draw_rect(sheet, Color("#efe5cf"))
	draw_rect(sheet, ThemeKit.GOLD_DIM, false, 1.8)
	UiChrome.draw_corner_flourishes(self, sheet.grow(-6.0), Color("#8f7c60"), 8.0, 1.4)
	draw_string(_font, Vector2(210.0, 210.0), headline, HORIZONTAL_ALIGNMENT_CENTER, 540.0, 20, ThemeKit.INK)
	draw_line(Vector2(220.0, 232.0), Vector2(740.0, 232.0), Color("#8f7c60"), 1.4)
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(220.0, 264.0), body, HORIZONTAL_ALIGNMENT_LEFT, 520.0, 16, 4, Color("#3a3126"), wrap_flags)
