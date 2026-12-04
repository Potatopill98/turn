extends RefCounted

# v3 UI 统一视觉：暖纸、墨色、金色描边与悬停按压微动效。
# 100% 程序化绘制与样式构建，零外部 PNG 依赖。

const INK := Color("#202a30")
const INK_SOFT := Color("#2b3438")
const PAPER := Color("#f2e9d8")
const PAPER_DIM := Color("#d9cdb8")
const GOLD := Color("#ebc389")
const GOLD_DIM := Color("#a98d63")
const RED := Color("#b8564a")
const GREEN := Color("#7f9c74")
const SHADOW := Color(0.05, 0.06, 0.07, 0.72)

const EMBEDDED_FONT: String = "res://fonts/NotoSansSC-Regular.ttf"

static var _font: Font = null
static var _hand: Font = null

static func font() -> Font:
	if _font == null:
		var packed: Resource = null
		if ResourceLoader.exists(EMBEDDED_FONT):
			packed = load(EMBEDDED_FONT)
		if packed is FontFile:
			_font = packed as FontFile
		else:
			var sys: SystemFont = SystemFont.new()
			sys.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC", "SimHei"])
			_font = sys
	return _font

static func hand() -> Font:
	if _hand == null:
		var sys: SystemFont = SystemFont.new()
		sys.font_names = PackedStringArray(["KaiTi", "STKaiti", "Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
		_hand = sys
	return _hand

static func style(bg: Color, border: Color, border_width: int = 1, radius: int = 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0.02, 0.03, 0.04, 0.24)
	box.shadow_size = 2
	box.shadow_offset = Vector2(0.0, 1.5)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box

static func make_label(text: String, size: int, color: Color, width: float = 0.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		label.size.x = width
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	return label

static func attach_button_motion(button: Button) -> void:
	if button == null:
		return
	button.resized.connect(func() -> void:
		if is_instance_valid(button):
			button.pivot_offset = button.size * 0.5
	)
	button.mouse_entered.connect(func() -> void:
		_tween_btn(button, Vector2(1.022, 1.022), Color(1.06, 1.05, 1.02, 1.0), 0.11)
	)
	button.mouse_exited.connect(func() -> void:
		_tween_btn(button, Vector2.ONE, Color.WHITE, 0.13)
	)
	button.focus_entered.connect(func() -> void:
		_tween_btn(button, Vector2(1.018, 1.018), Color(1.05, 1.04, 1.01, 1.0), 0.11)
	)
	button.focus_exited.connect(func() -> void:
		_tween_btn(button, Vector2.ONE, Color.WHITE, 0.13)
	)
	button.button_down.connect(func() -> void:
		_tween_btn(button, Vector2(0.972, 0.972), Color(0.96, 0.95, 0.92, 1.0), 0.06)
	)
	button.button_up.connect(func() -> void:
		var hover_s := Vector2(1.018, 1.018) if button.is_hovered() else Vector2.ONE
		_tween_btn(button, hover_s, Color.WHITE, 0.11)
	)

static func _tween_btn(button: Button, target_scale: Vector2, target_mod: Color, dur: float) -> void:
	if button == null or not is_instance_valid(button) or not button.is_inside_tree():
		return
	if button.disabled:
		button.scale = Vector2.ONE
		button.modulate = Color.WHITE
		return
	button.pivot_offset = button.size * 0.5
	if button.has_meta("_btn_tw"):
		var prev_tw: Variant = button.get_meta("_btn_tw")
		if prev_tw is Tween and is_instance_valid(prev_tw):
			(prev_tw as Tween).kill()
	var tw: Tween = button.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(button, "scale", target_scale, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(button, "self_modulate", target_mod, dur)
	button.set_meta("_btn_tw", tw)

static func make_button(text: String, size: int = 16, width: float = 0.0, height: float = 38.0) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", font())
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", Color(PAPER_DIM, 0.40))
	button.add_theme_stylebox_override("normal", style(INK_SOFT, GOLD_DIM, 1, 5))
	button.add_theme_stylebox_override("hover", style(Color("#344446"), GOLD, 1, 5))
	button.add_theme_stylebox_override("pressed", style(GOLD, GOLD, 1, 5))
	button.add_theme_stylebox_override("focus", style(Color("#344446"), GOLD, 2, 5))
	var dis := style(Color(0.14, 0.17, 0.19, 0.72), Color(GOLD_DIM, 0.22), 1, 5)
	dis.shadow_size = 0
	button.add_theme_stylebox_override("disabled", dis)
	if width > 0.0:
		button.custom_minimum_size = Vector2(width, height)
		button.size = Vector2(width, height)
		button.pivot_offset = Vector2(width * 0.5, height * 0.5)
	attach_button_motion(button)
	return button

static func paper_board(parent: Node, rect: Rect2) -> ColorRect:
	var board := ColorRect.new()
	board.color = PAPER
	board.position = rect.position
	board.size = rect.size
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(board)
	var edge := ColorRect.new()
	edge.color = Color(0.32, 0.24, 0.16, 0.26)
	edge.position = rect.position + Vector2(6, 6)
	edge.size = rect.size + Vector2(10, 10)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(edge)
	parent.move_child(edge, board.get_index())
	return board

static func divider(parent: Node, at: Vector2, length: float, vertical: bool = true) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.30, 0.24, 0.17, 0.28)
	line.position = at
	line.size = Vector2(1, length) if vertical else Vector2(length, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line
