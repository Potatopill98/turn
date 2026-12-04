extends Control
class_name PuzzleTrialRepair

## 第三幕开场居家试修小游戏（C01）：用家用简易套件尝试修整老式磁带录音机。
## 100% 程序化 2D 矢量绘制（零外部位图依赖），支持鼠标真实拖拽与点选两用。

signal finished
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const SPOTS := [
	{
		"id": "casing_screw",
		"label": "外壳压片螺丝",
		"part_desc": "老化电容与松动压片",
		"tool_id": "screwdriver",
		"rect": Rect2(158.0, 166.0, 192.0, 132.0),
	},
	{
		"id": "head_oxide",
		"label": "氧化磁头积垢",
		"part_desc": "磁头架与灰尘",
		"tool_id": "cotton_swab",
		"rect": Rect2(384.0, 166.0, 192.0, 132.0),
	},
	{
		"id": "belt_spring",
		"label": "老化皮带与弹簧",
		"part_desc": "传动皮带与飞轮",
		"tool_id": "tweezers",
		"rect": Rect2(610.0, 166.0, 192.0, 132.0),
	},
]

const TOOLS := [
	{
		"id": "screwdriver",
		"label": "十字小螺丝刀",
		"hint": "紧固压片螺丝",
		"rect": Rect2(130.0, 428.0, 214.0, 74.0),
	},
	{
		"id": "cotton_swab",
		"label": "酒精棉签",
		"hint": "擦拭磁头积垢",
		"rect": Rect2(373.0, 428.0, 214.0, 74.0),
	},
	{
		"id": "tweezers",
		"label": "家用尖嘴镊",
		"hint": "拨正皮带弹簧",
		"rect": Rect2(616.0, 428.0, 214.0, 74.0),
	},
]

var attempts: int = 0
var last_feedback: String = ""
var solved_fail: bool = false

var _selected_tool: String = ""
var _press_tool: String = ""
var _dragging_tool: String = ""
var _is_dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _hover_pos: Vector2 = Vector2(-999.0, -999.0)

var _matched_spots: Dictionary = {}
var _fx_list: Array = []
var _wobble_t: float = 0.0
var _wobble_spot_id: String = ""
var _elapsed: float = 0.0
var _auto_wrap_active: bool = false
var _auto_wrap_t: float = 0.0
var _finished_emitted: bool = false

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _close_btn: Button = null
var _finish_btn: Button = null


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
	_close_btn = ThemeKit.make_button("×", 18, 36.0, 34.0)
	_close_btn.position = Vector2(852.0, 44.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)

	_finish_btn = ThemeKit.make_button("收起工具 · 送去街尾吴叔修理店", 14, 340.0, 38.0)
	_finish_btn.position = Vector2(310.0, 514.0)
	_finish_btn.visible = false
	_finish_btn.disabled = true
	_finish_btn.pressed.connect(_wrap_up)
	add_child(_finish_btn)


func try_tool_on_spot(tool_id: String, spot_id: String) -> bool:
	var spot: Dictionary = _find_spot(spot_id)
	if spot.is_empty():
		return false
	if _find_tool(tool_id).is_empty():
		return false

	var spot_rect: Rect2 = spot["rect"] as Rect2
	var spot_center: Vector2 = spot_rect.get_center()
	var expected_tool: String = str(spot.get("tool_id", ""))
	if tool_id != expected_tool:
		last_feedback = "该部位不对应这把工具，试试另一处点位。"
		_wobble_t = 0.45
		_wobble_spot_id = spot_id
		_play_sfx("tape_click", -18.0, 0.72)
		_sync_ui()
		return false

	if _matched_spots.has(spot_id):
		if attempts < 2:
			last_feedback = "这处已经用家用工具试过了，还是无法复原，试试另一处点位。"
		else:
			last_feedback = "家里这套简易工具已经试得差不多了，送去街尾找吴叔吧。"
		_wobble_t = 0.45
		_wobble_spot_id = spot_id
		_play_sfx("tape_click", -16.0, 0.85)
		_sync_ui()
		return true

	_matched_spots[spot_id] = true
	attempts += 1
	if attempts == 1:
		_spawn_fx(spot_center, "puff")
		_wobble_t = 0.55
		_wobble_spot_id = spot_id
		last_feedback = "工具不够，只是家里简易的套件，修不好这台老机器。"
		_play_sfx("tape_click", -13.0, 0.80)
	elif attempts == 2:
		_spawn_fx(spot_center, "wobble")
		_wobble_t = 1.0
		_wobble_spot_id = spot_id
		last_feedback = "内部的老化配件不是靠简单擦拭、紧固就能复原的。"
		solved_fail = true
		_auto_wrap_active = true
		_auto_wrap_t = 2.2
		_play_sfx("tape_click", -12.0, 0.68)
	else:
		_spawn_fx(spot_center, "puff")
		_spawn_fx(spot_center, "wobble")
		_wobble_t = 1.0
		_wobble_spot_id = spot_id
		last_feedback = "电机和旧电路不是靠手边这几件家用工具能修好的，还是送去街尾找吴叔看看。"
		solved_fail = true
		if _auto_wrap_active:
			_auto_wrap_t = maxf(_auto_wrap_t, 1.4)
		_play_sfx("tape_click", -12.0, 0.65)

	_sync_ui()
	return true


func complete_for_test() -> void:
	if attempts < 2:
		for spot_var in SPOTS:
			if attempts >= 2:
				break
			var spot: Dictionary = spot_var as Dictionary
			var spot_id: String = str(spot.get("id", ""))
			if not _matched_spots.has(spot_id):
				try_tool_on_spot(str(spot.get("tool_id", "")), spot_id)
	solved_fail = true
	_auto_wrap_active = false
	if not _finished_emitted:
		_finished_emitted = true
		finished.emit()
	_sync_ui()


func _wrap_up() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	_auto_wrap_active = false
	finished.emit()
	queue_free()


func _sync_ui() -> void:
	if _finish_btn != null:
		_finish_btn.visible = solved_fail
		_finish_btn.disabled = not solved_fail
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _wobble_t > 0.0:
		_wobble_t = maxf(0.0, _wobble_t - delta * 1.8)
	var idx: int = _fx_list.size() - 1
	while idx >= 0:
		var fx_item: Dictionary = _fx_list[idx] as Dictionary
		var t: float = float(fx_item.get("t", 0.0)) + delta
		var max_t: float = float(fx_item.get("max_t", 0.7))
		if t >= max_t:
			_fx_list.remove_at(idx)
		else:
			fx_item["t"] = t
		idx -= 1
	if _auto_wrap_active and not _finished_emitted:
		_auto_wrap_t -= delta
		if _auto_wrap_t <= 0.0:
			_wrap_up()
			return
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_hover_pos = mm.position
		if not _press_tool.is_empty():
			if not _is_dragging and mm.position.distance_to(_press_pos) > 8.0:
				_is_dragging = true
				_dragging_tool = _press_tool
				_selected_tool = _press_tool
			if _is_dragging:
				_drag_pos = mm.position
		queue_redraw()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_hover_pos = mb.position
		if mb.pressed:
			var hit_tool: String = _hit_tool_at(mb.position)
			if not hit_tool.is_empty():
				_press_tool = hit_tool
				_press_pos = mb.position
				_drag_pos = mb.position
				_is_dragging = false
				accept_event()
				return
			var hit_spot: String = _hit_spot_at(mb.position, 4.0)
			if not hit_spot.is_empty():
				if _selected_tool.is_empty():
					last_feedback = "请先从下方拖动或点选一把家用工具，再对准机器故障部位。"
					_play_sfx("tape_click", -18.0, 0.90)
					_sync_ui()
				else:
					try_tool_on_spot(_selected_tool, hit_spot)
				accept_event()
				return
		else:
			if _is_dragging and not _dragging_tool.is_empty():
				var drop_spot: String = _hit_spot_at(_drag_pos, 14.0)
				if not drop_spot.is_empty():
					try_tool_on_spot(_dragging_tool, drop_spot)
				_dragging_tool = ""
				_is_dragging = false
				_press_tool = ""
				queue_redraw()
				accept_event()
				return
			if not _press_tool.is_empty():
				_selected_tool = _press_tool
				var t_dict: Dictionary = _find_tool(_selected_tool)
				var t_label: String = str(t_dict.get("label", ""))
				if last_feedback.is_empty() or last_feedback.begins_with("请先从下方") or last_feedback.begins_with("已拿起"):
					last_feedback = "已拿起「" + t_label + "」，拖到或点击上方对应的维修点位。"
				_play_sfx("tape_click", -17.0, 1.08)
				_press_tool = ""
				_is_dragging = false
				_dragging_tool = ""
				queue_redraw()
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
		_select_tool_by_idx(0)
		get_viewport().set_input_as_handled()
	elif code == KEY_2:
		_select_tool_by_idx(1)
		get_viewport().set_input_as_handled()
	elif code == KEY_3:
		_select_tool_by_idx(2)
		get_viewport().set_input_as_handled()


func _select_tool_by_idx(idx: int) -> void:
	if idx < 0 or idx >= TOOLS.size():
		return
	var t_dict: Dictionary = TOOLS[idx] as Dictionary
	_selected_tool = str(t_dict.get("id", ""))
	last_feedback = "已拿起「" + str(t_dict.get("label", "")) + "」，拖到或点击上方对应的维修点位。"
	_play_sfx("tape_click", -17.0, 1.05 + float(idx) * 0.06)
	queue_redraw()


func _find_spot(spot_id: String) -> Dictionary:
	for s_var in SPOTS:
		var s: Dictionary = s_var as Dictionary
		if str(s.get("id", "")) == spot_id:
			return s
	return {}


func _find_tool(tool_id: String) -> Dictionary:
	for t_var in TOOLS:
		var t: Dictionary = t_var as Dictionary
		if str(t.get("id", "")) == tool_id:
			return t
	return {}


func _hit_tool_at(pos: Vector2) -> String:
	for t_var in TOOLS:
		var t: Dictionary = t_var as Dictionary
		var r: Rect2 = t["rect"] as Rect2
		if r.has_point(pos):
			return str(t.get("id", ""))
	return ""


func _hit_spot_at(pos: Vector2, pad: float = 8.0) -> String:
	var best_id: String = ""
	var best_dist: float = 99999.0
	for s_var in SPOTS:
		var s: Dictionary = s_var as Dictionary
		var r: Rect2 = s["rect"] as Rect2
		if r.grow(pad).has_point(pos):
			var d: float = pos.distance_to(r.get_center())
			if d < best_dist:
				best_dist = d
				best_id = str(s.get("id", ""))
	return best_id


func _get_matching_hover_spot() -> String:
	var active_tool: String = _dragging_tool if _is_dragging else _selected_tool
	if active_tool.is_empty():
		return ""
	var cursor: Vector2 = _drag_pos if _is_dragging else _hover_pos
	for s_var in SPOTS:
		var s: Dictionary = s_var as Dictionary
		var r: Rect2 = s["rect"] as Rect2
		var near_rect: bool = r.grow(18.0).has_point(cursor)
		var near_center: bool = cursor.distance_to(r.get_center()) <= 112.0
		if (near_rect or near_center) and str(s.get("tool_id", "")) == active_tool:
			return str(s.get("id", ""))
	return ""


func _spawn_fx(pos: Vector2, kind: String) -> void:
	_fx_list.append({
		"pos": pos,
		"kind": kind,
		"t": 0.0,
		"max_t": 0.72 if kind == "puff" else 0.58,
	})


func _play_sfx(clip_name: String, db: float = -15.0, pitch: float = 1.0) -> void:
	if _sfx == null or not _sfx.is_inside_tree():
		return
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
	draw_rect(panel, ThemeKit.GOLD if solved_fail else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(panel.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, panel, ThemeKit.GOLD, 11.0, 1.8)

	# 顶部标题与副标题
	draw_string(_font, Vector2(90.0, 68.0), "居家试修 · 老式磁带录音机", HORIZONTAL_ALIGNMENT_LEFT, 580.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(90.0, 92.0), "工科生的家用简易套件 — 先试试自己能不能修好", HORIZONTAL_ALIGNMENT_LEFT, 640.0, 13, ThemeKit.PAPER_DIM)

	# 居家木桌面垫布工作台 (y=106..358)
	var desk := Rect2(92.0, 106.0, 776.0, 252.0)
	draw_rect(Rect2(desk.position.x + 4.0, desk.position.y + 4.0, desk.size.x, desk.size.y), Color(0.02, 0.03, 0.04, 0.45))
	draw_rect(desk, Color("#2f2720"))
	draw_rect(desk, Color("#57493a"), false, 1.4)
	for dy in range(124, 352, 24):
		draw_line(Vector2(desk.position.x + 8.0, float(dy)), Vector2(desk.end.x - 8.0, float(dy)), Color(0.18, 0.14, 0.10, 0.35), 1.0)

	# 打开的泛黄老式磁带录音机外壳（右下角磕缺一块）
	_draw_yellowed_recorder()

	# 三个交互维修点位及匹配脉冲高亮
	var match_spot_id: String = _get_matching_hover_spot()
	for s_var in SPOTS:
		var s: Dictionary = s_var as Dictionary
		_draw_damage_spot(s, match_spot_id)

	# 火星 / 灰尘粒子特效
	_draw_particles()

	# 反馈文本框 (y=366..418)
	var fb_box := Rect2(92.0, 366.0, 776.0, 52.0)
	draw_rect(fb_box, Color("#13191e"))
	var fb_border: Color = ThemeKit.GOLD if solved_fail else Color("#4b5c69")
	draw_rect(fb_box, fb_border, false, 1.3)
	var fb_text: String = last_feedback
	var fb_col: Color = ThemeKit.GOLD if solved_fail else ThemeKit.PAPER
	if fb_text.is_empty():
		fb_text = "拖起下方工具到对应点位（或点击工具再点击点位），试试家里这几件简易工具。"
		fb_col = ThemeKit.PAPER_DIM
	elif fb_text.begins_with("该部位不对应"):
		fb_col = Color("#e8a47c")
	var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(110.0, 389.0), fb_text, HORIZONTAL_ALIGNMENT_LEFT, 740.0, 14, 2, fb_col, wrap_flags)

	# 底部家用工具托盘 (y=428..502)
	for t_var in TOOLS:
		var t: Dictionary = t_var as Dictionary
		_draw_tool_card(t)

	# 若已达 2 次以上失败尝试，在底部显示倒计时提示
	if solved_fail and _auto_wrap_active and _auto_wrap_t > 0.0:
		draw_string(
			_font,
			Vector2(664.0, 538.0),
			"%.1fs 后自动收起" % _auto_wrap_t,
			HORIZONTAL_ALIGNMENT_LEFT,
			190.0,
			12,
			ThemeKit.PAPER_DIM
		)

	# 鼠标拖拽中跟随光标的动态工具图标
	if _is_dragging and not _dragging_tool.is_empty():
		_draw_dragged_tool(_dragging_tool, _drag_pos, not match_spot_id.is_empty())


func _draw_yellowed_recorder() -> void:
	var shell := Rect2(132.0, 116.0, 696.0, 234.0)
	var x0: float = shell.position.x
	var y0: float = shell.position.y
	var x1: float = shell.end.x
	var y1: float = shell.end.y

	# 投影与发黄塑料外壳（右下角缺一角多边形）
	var body_poly := PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x1, y0),
		Vector2(x1, y1 - 36.0),
		Vector2(x1 - 14.0, y1 - 24.0),
		Vector2(x1 - 24.0, y1 - 14.0),
		Vector2(x1 - 40.0, y1),
		Vector2(x0, y1),
	])
	var shadow_poly := PackedVector2Array()
	for pt: Vector2 in body_poly:
		shadow_poly.append(pt + Vector2(5.0, 6.0))
	draw_colored_polygon(shadow_poly, Color(0.02, 0.03, 0.04, 0.45))
	draw_colored_polygon(body_poly, Color("#cbb98a"))

	# 泛黄老化渐变区与内部拆开暗色腔体
	draw_rect(Rect2(x0 + 10.0, y0 + 6.0, 160.0, 18.0), Color("#bcae80"))
	draw_rect(Rect2(x0 + 18.0, y0 + 26.0, 660.0, 192.0), Color("#262b28"))
	draw_rect(Rect2(x0 + 18.0, y0 + 26.0, 660.0, 192.0), Color("#5e533e"), false, 1.5)

	# 外壳描边与磕损缺角裂纹
	var outline_pts := PackedVector2Array()
	for pt: Vector2 in body_poly:
		outline_pts.append(pt)
	outline_pts.append(body_poly[0])
	draw_polyline(outline_pts, Color("#736449"), 2.0)

	# 缺角断面破损暗色棱边与裂纹
	draw_colored_polygon(PackedVector2Array([
		Vector2(x1, y1 - 36.0),
		Vector2(x1 - 14.0, y1 - 24.0),
		Vector2(x1 - 24.0, y1 - 14.0),
		Vector2(x1 - 40.0, y1),
		Vector2(x1 - 26.0, y1 - 28.0),
	]), Color("#6e5d40"))
	draw_line(Vector2(x1 - 24.0, y1 - 16.0), Vector2(x1 - 52.0, y1 - 28.0), Color("#594b34"), 1.5)
	draw_line(Vector2(x1 - 14.0, y1 - 24.0), Vector2(x1 - 30.0, y1 - 42.0), Color("#594b34"), 1.2)

	# 顶部铭牌与右下磕角注解
	draw_string(_font, Vector2(x0 + 22.0, y0 + 20.0), "STAR-88 便携磁带录音机 · 开盖检修中", HORIZONTAL_ALIGNMENT_LEFT, 360.0, 11, Color("#403627"))
	draw_string(_font, Vector2(x1 - 216.0, y1 - 5.0), "外壳发黄、角上磕了一块", HORIZONTAL_ALIGNMENT_LEFT, 174.0, 10, Color("#594b35"))

	# 扬声器栅格纹理 & 底部老绿电路底板条
	for gy in range(int(y0 + 34.0), int(y0 + 210.0), 16):
		draw_line(Vector2(x0 + 24.0, float(gy)), Vector2(x1 - 24.0, float(gy)), Color(0.45, 0.56, 0.48, 0.14), 1.0)
	draw_rect(Rect2(x0 + 24.0, y0 + 190.0, 560.0, 22.0), Color("#244334"))
	draw_line(Vector2(x0 + 32.0, y0 + 201.0), Vector2(x0 + 572.0, y0 + 201.0), Color("#c2974d", 0.55), 2.0)


func _draw_damage_spot(spot: Dictionary, match_spot_id: String) -> void:
	var spot_id: String = str(spot.get("id", ""))
	var base_rect: Rect2 = spot["rect"] as Rect2
	var wob_off := Vector2.ZERO
	if _wobble_t > 0.0 and _wobble_spot_id == spot_id:
		wob_off.x = sin(_elapsed * 52.0) * 5.0 * _wobble_t
		wob_off.y = cos(_elapsed * 41.0) * 2.0 * _wobble_t
	var r := Rect2(base_rect.position + wob_off, base_rect.size)

	var is_matched_hover: bool = (spot_id == match_spot_id)
	var is_tried: bool = _matched_spots.has(spot_id)

	# 琥珀/翠绿脉冲光环（鼠标拖拽或悬停对应点位时）
	if is_matched_hover:
		var pulse: float = 0.5 + 0.5 * sin(_elapsed * 7.2)
		var ring_col: Color = ThemeKit.GOLD.lerp(Color("#69d99a"), pulse)
		var glow_r: Rect2 = r.grow(6.0 + pulse * 4.0)
		draw_rect(glow_r, Color(ring_col, 0.14 + 0.10 * pulse))
		draw_rect(glow_r, Color(ring_col, 0.90), false, 2.4)
		draw_rect(r.grow(11.0 + pulse * 5.0), Color(ring_col, 0.35), false, 1.4)

	# 点位卡片底色与边框
	var bg_col: Color = Color("#1d2624") if is_tried else Color("#182022")
	var border_col: Color = Color("#69d99a") if is_matched_hover else (ThemeKit.GOLD_DIM if is_tried else Color("#718082", 0.72))
	draw_rect(r, bg_col)
	draw_rect(r, border_col, false, 2.0 if is_matched_hover else 1.3)

	# 顶部零件大类与具体故障点名
	draw_string(_font, Vector2(r.position.x + 8.0, r.position.y + 18.0), str(spot.get("part_desc", "")), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 11, Color("#b8c9bf"))
	draw_string(_font, Vector2(r.position.x + 8.0, r.end.y - 10.0), str(spot.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16.0, 12, ThemeKit.GOLD if is_matched_hover or is_tried else ThemeKit.PAPER)

	# 绘制内部机械结构细节
	var c: Vector2 = r.get_center() + Vector2(0.0, -2.0)
	if spot_id == "casing_screw":
		# 老化鼓包电容 + 松动压片螺丝
		draw_rect(Rect2(c.x - 46.0, c.y - 20.0, 32.0, 38.0), Color("#2e3c48"))
		draw_arc(c + Vector2(-30.0, -20.0), 16.0, PI, TAU, 12, Color("#6e543a"), 4.0)
		draw_rect(Rect2(c.x - 6.0, c.y - 8.0, 56.0, 18.0), Color("#9da5a8"))
		draw_circle(c + Vector2(28.0, 1.0), 9.0, Color("#cfd7db"))
		draw_circle(c + Vector2(28.0, 1.0), 9.0, ThemeKit.INK, false, 1.3)
		draw_line(c + Vector2(23.0, 1.0), c + Vector2(33.0, 1.0), ThemeKit.INK, 2.0)
		draw_line(c + Vector2(28.0, -4.0), c + Vector2(28.0, 6.0), ThemeKit.INK, 2.0)
	elif spot_id == "head_oxide":
		# 磁头支架 + 灰尘氧化锈斑
		draw_rect(Rect2(c.x - 38.0, c.y - 16.0, 76.0, 34.0), Color("#596269"))
		draw_rect(Rect2(c.x - 18.0, c.y - 24.0, 36.0, 22.0), Color("#8c969c"))
		draw_line(Vector2(c.x - 14.0, c.y - 13.0), Vector2(c.x + 14.0, c.y - 13.0), Color("#252a2e"), 2.0)
		for ox: Vector2 in PackedVector2Array([Vector2(-24.0, -8.0), Vector2(-6.0, -18.0), Vector2(16.0, -10.0), Vector2(4.0, 6.0)]):
			draw_circle(c + ox, 5.5, Color("#7d6c53", 0.72))
	else:
		# 传动皮带与飞轮 + 松脱弹簧
		var w1 := c + Vector2(-32.0, 0.0)
		var w2 := c + Vector2(26.0, 0.0)
		draw_line(w1 + Vector2(0.0, -17.0), w2 + Vector2(0.0, -13.0), Color("#181b1e"), 3.2)
		draw_line(w1 + Vector2(0.0, 17.0), w2 + Vector2(2.0, 18.0), Color("#181b1e"), 3.0)
		draw_circle(w1, 18.0, Color("#889499"))
		draw_circle(w1, 18.0, ThemeKit.INK, false, 1.3)
		draw_circle(w2, 13.0, Color("#9aa6ab"))
		draw_circle(w2, 13.0, ThemeKit.INK, false, 1.3)
		draw_polyline(PackedVector2Array([
			w2 + Vector2(14.0, -12.0),
			w2 + Vector2(22.0, -6.0),
			w2 + Vector2(14.0, 0.0),
			w2 + Vector2(22.0, 6.0),
			w2 + Vector2(14.0, 12.0),
		]), Color("#c9d2d6"), 1.6)

	# 顶部「位置匹配」脉冲徽章 或「已试过」小标
	if is_matched_hover:
		var badge := Rect2(r.position.x + 48.0, r.position.y - 21.0, 96.0, 20.0)
		draw_rect(badge, Color("#1a382c"))
		draw_rect(badge, Color("#69d99a"), false, 1.5)
		draw_string(_font, Vector2(badge.position.x, badge.position.y + 14.0), "位置匹配", HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 11, Color("#a8f2c8"))
	elif is_tried:
		var done_b := Rect2(r.end.x - 62.0, r.position.y + 6.0, 54.0, 18.0)
		draw_rect(done_b, Color("#2c251d"))
		draw_rect(done_b, ThemeKit.GOLD_DIM, false, 1.0)
		draw_string(_font, Vector2(done_b.position.x, done_b.position.y + 13.0), "未修好", HORIZONTAL_ALIGNMENT_CENTER, done_b.size.x, 10, ThemeKit.GOLD)


func _draw_particles() -> void:
	for fx_var in _fx_list:
		var fx_item: Dictionary = fx_var as Dictionary
		var pos: Vector2 = fx_item.get("pos", Vector2.ZERO) as Vector2
		var kind: String = str(fx_item.get("kind", "puff"))
		var t: float = float(fx_item.get("t", 0.0))
		var max_t: float = maxf(0.01, float(fx_item.get("max_t", 0.7)))
		var u: float = clampf(t / max_t, 0.0, 1.0)
		var alpha: float = 1.0 - u
		if kind == "puff":
			for pi in 6:
				var ang: float = float(pi) * (TAU / 6.0) + 0.3
				var dist: float = 10.0 + u * 34.0
				var pt: Vector2 = pos + Vector2(cos(ang), sin(ang)) * dist + Vector2(0.0, -u * 14.0)
				draw_circle(pt, 5.5 * (1.0 - u * 0.5), Color(0.84, 0.80, 0.72, 0.45 * alpha))
			draw_circle(pos, 14.0 * (1.0 - u), Color(1.0, 0.78, 0.34, 0.65 * alpha))
		else:
			for si in 5:
				var ang2: float = -PI * 0.8 + float(si) * 0.4
				var p0: Vector2 = pos + Vector2(cos(ang2), sin(ang2)) * (8.0 + u * 18.0)
				var p1: Vector2 = pos + Vector2(cos(ang2), sin(ang2)) * (16.0 + u * 28.0)
				draw_line(p0, p1, Color(1.0, 0.84, 0.46, 0.85 * alpha), 2.0)


func _draw_tool_card(tool: Dictionary) -> void:
	var tid: String = str(tool.get("id", ""))
	var r: Rect2 = tool["rect"] as Rect2
	var is_sel: bool = (_selected_tool == tid)
	var is_drag_src: bool = (_is_dragging and _dragging_tool == tid)
	var hovered: bool = r.has_point(_hover_pos)

	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, r.size.x, r.size.y), Color(0.02, 0.03, 0.04, 0.40))
	draw_rect(r, Color("#242f36") if is_sel or hovered else Color("#182026"))
	draw_rect(r, ThemeKit.GOLD if is_sel else (Color("#8aa0ad") if hovered else ThemeKit.GOLD_DIM), false, 2.0 if is_sel else 1.2)
	if is_sel:
		UiChrome.draw_corner_flourishes(self, r, ThemeKit.GOLD, 6.0, 1.4)

	var icon_c: Vector2 = Vector2(r.position.x + 38.0, r.get_center().y)
	_draw_tool_icon(tid, icon_c, 1.0, 0.35 if is_drag_src else 1.0)

	draw_string(_font, Vector2(r.position.x + 74.0, r.position.y + 32.0), str(tool.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, 132.0, 14, ThemeKit.GOLD if is_sel else ThemeKit.PAPER)
	draw_string(_font, Vector2(r.position.x + 74.0, r.position.y + 54.0), str(tool.get("hint", "")), HORIZONTAL_ALIGNMENT_LEFT, 132.0, 11, ThemeKit.PAPER_DIM)


func _draw_dragged_tool(tid: String, pos: Vector2, matched: bool) -> void:
	draw_circle(pos, 26.0, Color("#69d99a", 0.24) if matched else Color(ThemeKit.GOLD, 0.16))
	draw_circle(pos, 26.0, Color("#69d99a", 0.72) if matched else Color(ThemeKit.GOLD, 0.45), false, 1.5)
	_draw_tool_icon(tid, pos, 1.22, 1.0)


func _draw_tool_icon(tid: String, center: Vector2, sc: float, alpha: float) -> void:
	if tid == "screwdriver":
		# 十字小螺丝刀
		var h0: Vector2 = center + Vector2(-16.0, 14.0) * sc
		var h1: Vector2 = center + Vector2(-4.0, 2.0) * sc
		var tip: Vector2 = center + Vector2(18.0, -18.0) * sc
		draw_line(h0, h1, Color(0.84, 0.36, 0.28, alpha), 7.5 * sc, true)
		draw_line(h1, tip, Color(0.84, 0.89, 0.92, alpha), 2.6 * sc, true)
		draw_line(tip + Vector2(-3.0, -3.0) * sc, tip + Vector2(3.0, 3.0) * sc, Color(0.20, 0.24, 0.28, alpha), 1.6 * sc)
	elif tid == "cotton_swab":
		# 酒精棉签
		var a0: Vector2 = center + Vector2(-16.0, 14.0) * sc
		var a1: Vector2 = center + Vector2(16.0, -14.0) * sc
		draw_line(a0, a1, Color(0.88, 0.86, 0.80, alpha), 2.4 * sc, true)
		draw_circle(a0, 5.2 * sc, Color(0.95, 0.96, 0.96, alpha))
		draw_circle(a1, 5.6 * sc, Color(0.76, 0.90, 0.96, alpha))
	else:
		# 家用尖嘴镊
		var base: Vector2 = center + Vector2(-16.0, 14.0) * sc
		var t1: Vector2 = center + Vector2(16.0, -18.0) * sc
		var t2: Vector2 = center + Vector2(18.0, -11.0) * sc
		draw_line(base, t1, Color(0.82, 0.87, 0.90, alpha), 2.4 * sc, true)
		draw_line(base, t2, Color(0.68, 0.74, 0.78, alpha), 2.4 * sc, true)
		draw_circle(base, 3.4 * sc, Color(0.75, 0.80, 0.84, alpha))
