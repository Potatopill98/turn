extends Control

## 第三幕修理台解谜（C02）：排查拆开的老式录音机电路板，识别鼓包烧毁电容、点锡焊新并通电试机。
## 100% 程序化 2D 矢量绘制（零外部位图），无惩罚设计，支持鼠标与键盘 1/2/3/E/Esc 全操作。

signal solved
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")

var selected_idx: int = 0
var capacitor_replaced: bool = false
var _c3_replaced: bool = false
var power_tested: bool = false
var solder_anim: float = 0.0
var _solder_fx_t: float = 0.0
var reel_angle: float = 0.0
var _elapsed: float = 0.0
var _status_text: String = "录音机外壳已拆开铺在旧报纸上。用鼠标或 [1/2/3] 检查三处部件，找出烧坏的一处。"
var _status_col: Color = Color("#dfd4bc")
var _part_rects: Array[Rect2] = [
	Rect2(174.0, 178.0, 146.0, 126.0), # 0: 电源铜片
	Rect2(376.0, 166.0, 168.0, 146.0), # 1: 滤波电容 C3 (鼓包)
	Rect2(598.0, 178.0, 152.0, 126.0), # 2: 橡胶皮带
]

var _sfx: AudioStreamPlayer
var _font: Font
var _action_btn: Button
var _power_btn: Button
var _close_btn: Button
var _status_lbl: Label


func _ready() -> void:
	custom_minimum_size = Vector2(960.0, 600.0)
	size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeKit.font()
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_build_ui()
	_sync_ui()


func _build_ui() -> void:
	_action_btn = ThemeKit.make_button("点锡换上新电容 [E]", 14, 210.0, 38.0)
	_action_btn.position = Vector2(214.0, 496.0)
	_action_btn.pressed.connect(_on_action_pressed)
	add_child(_action_btn)

	_power_btn = ThemeKit.make_button("通电试机确认 [空格]", 14, 210.0, 38.0)
	_power_btn.position = Vector2(450.0, 496.0)
	_power_btn.pressed.connect(_on_power_pressed)
	add_child(_power_btn)

	_close_btn = ThemeKit.make_button("收起 [Esc]", 13, 126.0, 34.0)
	_close_btn.position = Vector2(760.0, 46.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)

	_status_lbl = ThemeKit.make_label(_status_text, 14, ThemeKit.PAPER, 780.0, HORIZONTAL_ALIGNMENT_LEFT)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_status_lbl.position = Vector2(92.0, 434.0)
	add_child(_status_lbl)
	_status_lbl.size = Vector2(780.0, 48.0)


func select_component(idx: int) -> void:
	selected_idx = clampi(idx, 0, Act3Data.REPAIR_COMPONENTS.size() - 1)
	var comp: Dictionary = Act3Data.REPAIR_COMPONENTS[selected_idx] as Dictionary
	var is_faulty: bool = bool(comp.get("faulty", false))
	if capacitor_replaced and is_faulty:
		_status_text = "新 220uF 电容已焊好、焊点银亮。点击「通电试机确认」看看马达能否出声。"
		_status_col = Color("#a8d69a")
	else:
		_status_text = str(comp.get("label", "")) + "（" + str(comp.get("spec", "")) + "）：" + str(comp.get("feedback", ""))
		_status_col = ThemeKit.GOLD if is_faulty else Color("#d9ceb8")
	_play_sfx("tape_click", -16.0, 1.0 + float(selected_idx) * 0.08)
	_sync_ui()


func solder_capacitor() -> void:
	if selected_idx != 1:
		select_component(selected_idx)
		return
	if capacitor_replaced:
		return
	capacitor_replaced = true
	_c3_replaced = true
	solder_anim = 1.0
	_solder_fx_t = 1.0
	_status_text = "电烙铁轻轻一点，锡丝化开——烧黑的旧电容拆下，新电容焊稳。再通电试机确认吧。"
	_status_col = Color("#a8d69a")
	_play_sfx("solder_hiss", -12.0, 1.0)
	_sync_ui()


func test_power() -> void:
	if not capacitor_replaced:
		_status_text = "还没换掉烧坏的滤波电容，插上电仍旧只有一阵嗡嗡杂音。"
		_status_col = Color("#e8a87c")
		_play_sfx("tape_click", -18.0, 0.72)
		_sync_ui()
		return
	if power_tested:
		return
	power_tested = true
	_status_text = "红灯亮起，磁鼓平稳转了起来——老式录音机修好了。"
	_status_col = Color("#9ad694")
	_play_sfx("tape_rewind", -14.0, 1.15)
	_sync_ui()
	await get_tree().create_timer(0.45).timeout
	solved.emit()


func complete_for_test() -> void:
	select_component(1)
	capacitor_replaced = true
	_c3_replaced = true
	power_tested = true
	_sync_ui()
	solved.emit()


func _on_action_pressed() -> void:
	if selected_idx != 1:
		var comp: Dictionary = Act3Data.REPAIR_COMPONENTS[selected_idx] as Dictionary
		_status_text = str(comp.get("label", "")) + "没坏，不需要更换：" + str(comp.get("feedback", ""))
		_status_col = Color("#e8be7d")
		_play_sfx("tape_click", -18.0, 0.78)
		_sync_ui()
		return
	solder_capacitor()


func _on_power_pressed() -> void:
	test_power()


func _sync_ui() -> void:
	_c3_replaced = capacitor_replaced
	if _status_lbl != null:
		_status_lbl.text = _status_text
		_status_lbl.add_theme_color_override("font_color", _status_col)
	if _action_btn != null:
		_action_btn.disabled = capacitor_replaced
		_action_btn.text = "新电容已焊稳" if capacitor_replaced else ("点锡换上新电容 [E]" if selected_idx == 1 else "检查该处无需更换")
	if _power_btn != null:
		_power_btn.disabled = not capacitor_replaced or power_tested
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if solder_anim > 0.0:
		solder_anim = maxf(0.0, solder_anim - delta * 1.4)
	if _solder_fx_t > 0.0:
		_solder_fx_t = maxf(0.0, _solder_fx_t - delta * 0.36)
	if power_tested:
		reel_angle += delta * 4.2
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for i in _part_rects.size():
				if _part_rects[i].has_point(mb.position):
					select_component(i)
					accept_event()
					return


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode
	if code == KEY_ESCAPE:
		closed.emit()
		get_viewport().set_input_as_handled()
	elif code == KEY_1:
		select_component(0)
		get_viewport().set_input_as_handled()
	elif code == KEY_2:
		select_component(1)
		get_viewport().set_input_as_handled()
	elif code == KEY_3:
		select_component(2)
		get_viewport().set_input_as_handled()
	elif code == KEY_LEFT or code == KEY_A:
		select_component((selected_idx + 2) % 3)
		get_viewport().set_input_as_handled()
	elif code == KEY_RIGHT or code == KEY_D:
		select_component((selected_idx + 1) % 3)
		get_viewport().set_input_as_handled()
	elif code == KEY_E:
		_on_action_pressed()
		get_viewport().set_input_as_handled()
	elif code == KEY_SPACE or code == KEY_ENTER:
		_on_power_pressed()
		get_viewport().set_input_as_handled()


func _play_sfx(clip_name: String, db: float = -15.0, pitch: float = 1.0) -> void:
	var path: String = "res://audio/act3/" + clip_name + ".wav"
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is AudioStream:
			_sfx.stream = res as AudioStream
			_sfx.volume_db = db
			_sfx.pitch_scale = pitch
			_sfx.play()


func _draw() -> void:
	if _font == null:
		_font = ThemeKit.font()
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.04, 0.05, 0.06, 0.90))
	var panel := Rect2(56.0, 32.0, 848.0, 534.0)
	draw_rect(panel, Color("#1b2126"))
	draw_rect(panel, ThemeKit.GOLD if power_tested else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(panel.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, panel, ThemeKit.GOLD, 11.0, 1.8)

	draw_string(_font, Vector2(90.0, 72.0), "街尾修理台 · 拆开的老式录音机", HORIZONTAL_ALIGNMENT_LEFT, 560.0, 22, ThemeKit.GOLD)
	draw_string(_font, Vector2(90.0, 98.0), "旧报纸垫在桌上，七零八落的零件中间露出一块绿色电路板。找出烧坏的那一处。", HORIZONTAL_ALIGNMENT_LEFT, 640.0, 13, ThemeKit.PAPER_DIM)

	# 铺开在台面上的泛黄旧报纸垫底
	var news := Rect2(106.0, 118.0, 748.0, 298.0)
	draw_rect(Rect2(news.position.x + 4.0, news.position.y + 4.0, news.size.x, news.size.y), Color(0.03, 0.04, 0.05, 0.38))
	draw_rect(news, Color("#d4cab4"))
	draw_rect(Rect2(118.0, 126.0, 180.0, 12.0), Color(0.28, 0.24, 0.19, 0.22))
	draw_rect(news, Color("#6e6350"), false, 1.5)
	for ny in range(146, 404, 22):
		draw_line(Vector2(122.0, float(ny)), Vector2(838.0, float(ny)), Color(0.32, 0.28, 0.22, 0.15), 1.0)
	draw_line(Vector2(480.0, 124.0), Vector2(480.0, 408.0), Color(0.28, 0.24, 0.19, 0.25), 1.2)

	# 绿色旧电路基板 (PCB-REC-88)
	var pcb := Rect2(142.0, 142.0, 668.0, 248.0)
	draw_rect(pcb, Color("#244a38"))
	draw_rect(pcb, Color("#14291f"), false, 2.0)

	# 丝印网格、四角定位焊孔与板号标识
	for gx in range(170, 800, 44):
		draw_line(Vector2(float(gx), pcb.position.y + 4.0), Vector2(float(gx), pcb.end.y - 4.0), Color(0.75, 0.90, 0.80, 0.06), 1.0)
	for gy in range(164, 384, 36):
		draw_line(Vector2(pcb.position.x + 4.0, float(gy)), Vector2(pcb.end.x - 4.0, float(gy)), Color(0.75, 0.90, 0.80, 0.06), 1.0)
	draw_rect(pcb.grow(-6.0), Color(0.84, 0.94, 0.86, 0.30), false, 1.0)
	for mh: Vector2 in PackedVector2Array([
		Vector2(pcb.position.x + 14.0, pcb.position.y + 14.0),
		Vector2(pcb.end.x - 14.0, pcb.position.y + 14.0),
		Vector2(pcb.position.x + 14.0, pcb.end.y - 14.0),
		Vector2(pcb.end.x - 14.0, pcb.end.y - 14.0),
	]):
		draw_circle(mh, 5.2, Color("#c9a255"))
		draw_circle(mh, 2.6, Color("#151c20"))
	draw_string(_font, Vector2(166.0, 162.0), "PCB-REC-88 · DC 6V AUDIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.86, 0.96, 0.88, 0.72))

	# 金色铜箔走线与过孔
	var trace_col := Color("#d4a755", 0.78)
	draw_polyline(PackedVector2Array([
		Vector2(246.0, 304.0), Vector2(246.0, 336.0), Vector2(342.0, 336.0), Vector2(354.0, 324.0), Vector2(448.0, 324.0), Vector2(448.0, 312.0),
	]), trace_col, 2.4)
	draw_polyline(PackedVector2Array([
		Vector2(476.0, 312.0), Vector2(476.0, 338.0), Vector2(566.0, 338.0), Vector2(582.0, 322.0), Vector2(674.0, 322.0), Vector2(674.0, 304.0),
	]), trace_col, 2.4)
	draw_polyline(PackedVector2Array([
		Vector2(346.0, 198.0), Vector2(346.0, 162.0), Vector2(460.0, 162.0), Vector2(460.0, 168.0),
	]), Color("#d4a755", 0.56), 1.8)
	for vp: Vector2 in PackedVector2Array([Vector2(246.0, 336.0), Vector2(448.0, 324.0), Vector2(476.0, 338.0), Vector2(674.0, 322.0)]):
		draw_circle(vp, 3.2, Color("#e2be74"))
		draw_circle(vp, 1.3, Color("#182b21"))

	# 8 脚功放集成块 IC (U1 AN7112)
	var ic_r := Rect2(328.0, 212.0, 38.0, 56.0)
	for pi in 4:
		var py_pin: float = ic_r.position.y + 8.0 + float(pi) * 12.5
		draw_rect(Rect2(ic_r.position.x - 5.0, py_pin, 5.0, 4.0), Color("#d5dfe3"))
		draw_rect(Rect2(ic_r.end.x, py_pin, 5.0, 4.0), Color("#d5dfe3"))
	draw_rect(ic_r, Color("#1a2024"))
	draw_rect(ic_r, Color("#49565e"), false, 1.1)
	draw_arc(Vector2(ic_r.get_center().x, ic_r.position.y), 4.5, 0.0, PI, 8, Color("#56646e"), 1.3)
	draw_string(_font, Vector2(ic_r.position.x + 5.0, ic_r.position.y + 32.0), "7112", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8c5cc"))
	draw_string(_font, Vector2(ic_r.position.x + 2.0, ic_r.position.y - 4.0), "U1", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.86, 0.96, 0.88, 0.68))

	# 色环轴向电阻 (R1, R2)
	_draw_axial_resistor(Vector2(228.0, 360.0), "R1 2.2k", [Color("#8c4a27"), Color("#b83d35"), Color("#b83d35"), ThemeKit.GOLD])
	_draw_axial_resistor(Vector2(374.0, 360.0), "R2 470R", [Color("#d9b43b"), Color("#7c4da8"), Color("#8c4a27"), ThemeKit.GOLD])

	# 实时信号/滤波纹波 LED 读数条 (右下侧 PCB 监测排)
	_draw_signal_bar(Rect2(506.0, 346.0, 282.0, 32.0))

	# 0: 电源铜片 (174, 178)
	_draw_part_card(0, _part_rects[0], "1 · 电源铜片", "接触良好")
	var f_r: Rect2 = _part_rects[0]
	draw_rect(Rect2(f_r.position.x + 28.0, f_r.position.y + 44.0, 90.0, 30.0), Color("#363d42"))
	draw_rect(Rect2(f_r.position.x + 38.0, f_r.position.y + 52.0, 70.0, 14.0), Color("#d1b26b"))
	draw_line(Vector2(f_r.position.x + 42.0, f_r.position.y + 55.0), Vector2(f_r.position.x + 104.0, f_r.position.y + 55.0), Color(1.0, 0.96, 0.82, 0.55), 1.4)
	var pwr_led: Color = Color("#6ef283") if power_tested else (Color("#ebc389") if _c3_replaced else Color("#b84b3e", 0.65))
	draw_circle(Vector2(f_r.position.x + 124.0, f_r.position.y + 30.0), 6.0, pwr_led)

	# 1: 滤波电容 C3 (376, 166)
	var cap_hint: String = "新电容已焊稳" if _c3_replaced else "顶部发黑鼓包"
	_draw_part_card(1, _part_rects[1], "2 · 滤波电容 C3", cap_hint)
	var c_r: Rect2 = _part_rects[1]
	var cap_pos := c_r.get_center() + Vector2(0.0, 2.0)
	if not _c3_replaced:
		draw_circle(cap_pos + Vector2(-10.0, 34.0), 4.0, Color("#736b5e"))
		draw_circle(cap_pos + Vector2(10.0, 34.0), 4.0, Color("#736b5e"))
		draw_rect(Rect2(cap_pos.x - 22.0, cap_pos.y - 24.0, 44.0, 56.0), Color("#243342"))
		draw_rect(Rect2(cap_pos.x - 22.0, cap_pos.y - 24.0, 44.0, 56.0), Color("#0e1318"), false, 1.5)
		# 鼓包渗液焦痕
		draw_arc(cap_pos + Vector2(0.0, -24.0), 22.0, PI, TAU, 16, Color("#5e4632"), 6.0)
		draw_circle(cap_pos + Vector2(-4.0, -25.0), 7.0, Color("#b58c3c", 0.80))
		draw_line(cap_pos + Vector2(-12.0, -18.0), cap_pos + Vector2(12.0, -12.0), Color("#17191c"), 2.0)
	else:
		# 银亮新焊盘与引脚
		for pad_dx: float in PackedFloat32Array([-10.0, 10.0]):
			var pad_pt := cap_pos + Vector2(pad_dx, 35.0)
			draw_line(cap_pos + Vector2(pad_dx, 26.0), pad_pt, Color("#dce5e8"), 2.2)
			draw_circle(pad_pt, 5.2, Color("#d4dfe3"))
			draw_circle(pad_pt + Vector2(-1.2, -1.2), 2.1, Color("#ffffff"))
		# 崭新亮蓝直插电解电容 220uF
		var body_r := Rect2(cap_pos.x - 20.0, cap_pos.y - 22.0, 40.0, 52.0)
		draw_rect(body_r, Color("#1f5fa8"))
		draw_rect(Rect2(body_r.position.x + 5.0, body_r.position.y + 2.0, 8.0, body_r.size.y - 4.0), Color("#5ca0eb", 0.55))
		# 负极灰白侧带
		draw_rect(Rect2(body_r.end.x - 9.0, body_r.position.y + 1.0, 7.0, body_r.size.y - 2.0), Color("#dce6ed"))
		draw_line(Vector2(body_r.end.x - 5.5, body_r.position.y + 12.0), Vector2(body_r.end.x - 5.5, body_r.position.y + 20.0), Color("#1f5fa8"), 1.6)
		draw_line(Vector2(body_r.end.x - 5.5, body_r.position.y + 30.0), Vector2(body_r.end.x - 5.5, body_r.position.y + 38.0), Color("#1f5fa8"), 1.6)
		# 顶部银白铝壳十字防爆纹
		draw_rect(Rect2(cap_pos.x - 17.0, cap_pos.y - 27.0, 34.0, 6.0), Color("#e2eaed"))
		draw_line(Vector2(cap_pos.x - 10.0, cap_pos.y - 24.0), Vector2(cap_pos.x + 10.0, cap_pos.y - 24.0), Color("#929fa6"), 1.0)
		draw_rect(body_r, Color("#0f2b4d"), false, 1.4)
		draw_string(_font, Vector2(body_r.position.x + 4.0, cap_pos.y + 8.0), "220u", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#eef6fc"))

	# 电烙铁点焊火光与缓缓飘散的松香青烟 (_solder_fx_t)
	if solder_anim > 0.02:
		var tip := cap_pos + Vector2(20.0 * solder_anim, -12.0 * solder_anim)
		draw_line(tip + Vector2(48.0, -48.0), tip, Color("#adb8bd"), 4.2, true)
		draw_circle(tip, 14.0 * solder_anim, Color(1.0, 0.78, 0.36, 0.55 * solder_anim))
	if _solder_fx_t > 0.01:
		var rise: float = (1.0 - _solder_fx_t) * 34.0
		var smk := PackedVector2Array()
		for si in 9:
			var sf: float = float(si)
			var sy: float = cap_pos.y + 24.0 - rise - sf * 9.5
			var sx: float = cap_pos.x + 8.0 + sin(_elapsed * 3.6 + sf * 0.75) * (2.5 + sf * 1.2)
			smk.append(Vector2(sx, sy))
		draw_polyline(smk, Color(0.88, 0.93, 0.96, 0.52 * _solder_fx_t), 2.0)
		draw_circle(smk[smk.size() - 1], 6.0 * (1.2 - _solder_fx_t * 0.5), Color(0.90, 0.94, 0.96, 0.22 * _solder_fx_t))

	# 2: 橡胶皮带与磁鼓飞轮 (598, 178)
	_draw_part_card(2, _part_rects[2], "3 · 传动带轮", "转动顺滑" if power_tested else "皮带完好")
	var b_r: Rect2 = _part_rects[2]
	var w1 := b_r.position + Vector2(46.0, 64.0)
	var w2 := b_r.position + Vector2(106.0, 64.0)
	draw_line(w1 + Vector2(0.0, -18.0), w2 + Vector2(0.0, -14.0), Color("#1d2124"), 3.2)
	draw_line(w1 + Vector2(0.0, 18.0), w2 + Vector2(0.0, 14.0), Color("#1d2124"), 3.2)
	for wp: Vector2 in PackedVector2Array([w1, w2]):
		draw_circle(wp, 18.0, Color("#889296"))
		draw_circle(wp, 18.0, ThemeKit.INK, false, 1.4)
		for sp in 3:
			var a: float = reel_angle + float(sp) * (TAU / 3.0)
			draw_line(wp, wp + Vector2(cos(a), sin(a)) * 13.0, Color("#333a3d"), 2.0)


func _draw_axial_resistor(center: Vector2, label: String, bands: Array) -> void:
	draw_line(center + Vector2(-28.0, 0.0), center + Vector2(28.0, 0.0), Color("#cfd8dc"), 1.8)
	draw_circle(center + Vector2(-28.0, 0.0), 3.0, Color("#d4a755"))
	draw_circle(center + Vector2(28.0, 0.0), 3.0, Color("#d4a755"))
	var body := Rect2(center.x - 16.0, center.y - 5.5, 32.0, 11.0)
	draw_rect(body, Color("#d9c59a"))
	for bi in bands.size():
		var b_col: Color = bands[bi] as Color
		var bx: float = body.position.x + 5.0 + float(bi) * 6.5
		draw_rect(Rect2(bx, body.position.y + 0.5, 3.0, body.size.y - 1.0), b_col)
	draw_rect(body, Color("#4a3e2a"), false, 1.0)
	draw_string(_font, center + Vector2(-20.0, 18.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.86, 0.96, 0.88, 0.68))


func _draw_signal_bar(rect: Rect2) -> void:
	draw_rect(rect, Color("#102119"))
	draw_rect(rect, Color(0.76, 0.92, 0.82, 0.35), false, 1.0)
	var tag: String = "MOTOR OK" if power_tested else ("FILTER READY" if _c3_replaced else "HUM FAULT")
	var tag_col: Color = Color("#7ef296") if power_tested else (ThemeKit.GOLD if _c3_replaced else Color("#e06d5e"))
	draw_string(_font, Vector2(rect.position.x + 8.0, rect.position.y + 20.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, tag_col)
	var bars_x0: float = rect.position.x + 104.0
	for bi in 12:
		var bf: float = float(bi)
		var bx: float = bars_x0 + bf * 14.0
		var lit: bool = false
		var b_col := Color("#23382d")
		if not _c3_replaced:
			var hum_n: int = 1 + int(absf(sin(_elapsed * 13.0)) * 2.6)
			lit = bi < hum_n
			if lit:
				b_col = Color("#d95b4c")
		elif not power_tested:
			var wave_n: int = 5 + int((0.5 + 0.5 * sin(_elapsed * 3.8)) * 3.0)
			lit = bi < wave_n
			if lit:
				b_col = ThemeKit.GOLD if bi >= 5 else Color("#6be088")
		else:
			var run_n: int = 8 + int((0.5 + 0.5 * sin(_elapsed * 6.4)) * 4.0)
			lit = bi < run_n
			if lit:
				b_col = ThemeKit.GOLD if bi >= 9 else Color("#6ef283")
		draw_rect(Rect2(bx, rect.position.y + 7.0, 10.0, 18.0), b_col)


func _draw_part_card(idx: int, rect: Rect2, title: String, sub: String) -> void:
	var active: bool = selected_idx == idx
	draw_rect(rect, Color(0.11, 0.16, 0.14, 0.52 if active else 0.25))
	draw_rect(rect, ThemeKit.GOLD if active else Color("#8fa197", 0.55), false, 2.2 if active else 1.2)
	if active:
		UiChrome.draw_corner_flourishes(self, rect, ThemeKit.GOLD, 6.0, 1.4)
	draw_string(_font, Vector2(rect.position.x + 8.0, rect.position.y + 18.0), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, 12, ThemeKit.GOLD if active else ThemeKit.PAPER)
	draw_string(_font, Vector2(rect.position.x + 8.0, rect.end.y - 8.0), sub, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, 11, Color("#d4e3d4") if active else ThemeKit.PAPER_DIM)
