extends Control

## 第二幕 Stage 3 · 老街总配电箱四色回路接线谜题（7×6 网格，无惩罚、无倒计时、可重置与提示）
## 四条街灯回路互不交叉绕过绝缘柱：
## - 0: 1号 西入口灯（琥珀黄 #e8b84b）
## - 1: 2号 秋千主灯（暖橙   #e07b42）
## - 2: 3号 街心路灯（青绿   #58b88a）
## - 3: 4号 东口路灯（浅蓝   #5ba3d9）

signal lamp_connected(lamp_idx: int)
signal solved
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const COLS: int = 7
const ROWS: int = 6
const CELL_SIZE: float = 58.0
const BOX_RECT := Rect2(96.0, 114.0, 476.0, 378.0)
const STRIP_RECT := Rect2(602.0, 114.0, 274.0, 378.0)
const GRID_ORIGIN := Vector2(131.0, 129.0) # 7*58=406 centered in 96..572; 6*58=348 centered in 114..492

const OBSTACLES: Array[Vector2i] = [
	Vector2i(2, 1),
	Vector2i(4, 2),
	Vector2i(2, 4),
	Vector2i(4, 4),
]

const LAMP_NAMES: Array[String] = [
	"1号 西入口灯",
	"2号 秋千主灯",
	"3号 街心路灯",
	"4号 东口路灯",
]

const LAMP_COLORS: Array[Color] = [
	Color("#e8b84b"),
	Color("#e07b42"),
	Color("#58b88a"),
	Color("#5ba3d9"),
]

const LAMP_TAGS: Array[String] = ["1", "2", "3", "4"]

const TERMINAL_STARTS: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(0, 2),
	Vector2i(0, 4),
	Vector2i(1, 5),
]

const TERMINAL_ENDS: Array[Vector2i] = [
	Vector2i(5, 0),
	Vector2i(6, 1),
	Vector2i(6, 3),
	Vector2i(6, 4),
]

# 数学验证 100% 互不交叉、全正交、避开全部绝缘柱的标准路径（用于提示虚线与测试校验）
const VERIFIED_PATHS: Array = [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)],
	[Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1)],
	[Vector2i(0, 4), Vector2i(1, 4), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3)],
	[Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4), Vector2i(6, 4)],
]

var font: Font
var sfx_player: AudioStreamPlayer

var paths: Array = [[], [], [], []]
var connected: Array[bool] = [false, false, false, false]
var active_color: int = -1
var dragging: bool = false
var hover_cell: Vector2i = Vector2i(-1, -1)
var show_hint: bool = false
var puzzle_solved: bool = false
var feedback_text: String = "点击任意彩色端子开始布线，绕开深色绝缘柱连到同色另一端。"

var _anim_time: float = 0.0
var _ui_built: bool = false

var _close_btn: Button
var _reset_btn: Button
var _hint_btn: Button
var _status_label: Label
var _clear_btns: Array[Button] = []


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_setup()
	_sync_ui()


func _ensure_setup() -> void:
	if font == null:
		font = ThemeKit.font()
	if sfx_player == null:
		sfx_player = AudioStreamPlayer.new()
		add_child(sfx_player)
	if not _ui_built:
		_build_ui()
		_ui_built = true


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("合上离开 [Esc]", 13, 124.0, 34.0)
	_close_btn.position = Vector2(772.0, 38.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)

	_reset_btn = ThemeKit.make_button("重置全部线路 [R]", 14, 168.0, 38.0)
	_reset_btn.position = Vector2(96.0, 520.0)
	_reset_btn.pressed.connect(reset_board)
	add_child(_reset_btn)

	_hint_btn = ThemeKit.make_button("走线提示 [H]", 14, 148.0, 38.0)
	_hint_btn.position = Vector2(278.0, 520.0)
	_hint_btn.pressed.connect(toggle_hint)
	add_child(_hint_btn)

	_status_label = ThemeKit.make_label("", 13, ThemeKit.PAPER, 434.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_status_label.position = Vector2(442.0, 520.0)
	_status_label.size = Vector2(434.0, 38.0)
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_status_label)

	# 右侧 4 盏街灯状态条中每路配一个独立小清除键（绝不与文字重叠）
	_clear_btns.clear()
	for i: int in range(4):
		var card_y: float = 156.0 + float(i) * 82.0
		var btn: Button = ThemeKit.make_button("清除", 12, 54.0, 26.0)
		btn.position = Vector2(804.0, card_y + 24.0)
		var color_idx: int = i
		btn.pressed.connect(func() -> void:
			clear_wire(color_idx)
		)
		add_child(btn)
		_clear_btns.append(btn)


func reset_board() -> void:
	_ensure_setup()
	for i: int in range(4):
		paths[i] = []
		connected[i] = false
	active_color = -1
	dragging = false
	puzzle_solved = false
	feedback_text = "线路已全部清空。点击彩色端子重新布线，四路通电即可点亮整条街灯。"
	_play_sfx("wire_click", -15.0, 0.85, "tick")
	_sync_ui()


func toggle_hint() -> void:
	_ensure_setup()
	show_hint = not show_hint
	_play_sfx("wire_click", -16.0, 1.12, "tick")
	if show_hint:
		feedback_text = "已显示未接通线路的参考虚线，顺着虚线拖曳即可接通。"
	else:
		feedback_text = "已隐藏走线提示。右键点击任意线格或右侧「清除」可单路重连。"
	_sync_ui()


func clear_wire(color_idx: int) -> void:
	if color_idx < 0 or color_idx >= 4:
		return
	var p: Array = paths[color_idx]
	if p.is_empty():
		return
	paths[color_idx] = []
	if active_color == color_idx:
		active_color = -1
		dragging = false
	_validate_all_connections(false)
	feedback_text = "已清除 %s 的导线，可从端子重新布线。" % LAMP_NAMES[color_idx]
	_play_sfx("wire_click", -15.0, 0.9, "tick")
	_sync_ui()


func is_solved() -> bool:
	return puzzle_solved


func get_connected_count() -> int:
	var n: int = 0
	for c: bool in connected:
		if c:
			n += 1
	return n


func solve_for_test() -> void:
	_ensure_setup()
	for i: int in range(4):
		paths[i] = []
		connected[i] = false
	active_color = -1
	dragging = false
	puzzle_solved = false

	for color_idx: int in range(4):
		var target_path: Array = VERIFIED_PATHS[color_idx]
		var built: Array = []
		for step_idx: int in range(target_path.size()):
			var cell: Vector2i = target_path[step_idx]
			if step_idx == 0:
				built.append(cell)
				paths[color_idx] = built
			else:
				active_color = color_idx
				_try_step_active_to(cell, true)
	active_color = -1
	dragging = false
	_sync_ui()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	queue_redraw()


func _cell_from_pos(pos: Vector2) -> Vector2i:
	var rel: Vector2 = pos - GRID_ORIGIN
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var c: int = int(floor(rel.x / CELL_SIZE))
	var r: int = int(floor(rel.y / CELL_SIZE))
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return Vector2i(-1, -1)
	return Vector2i(c, r)


func _cell_center(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + Vector2((float(cell.x) + 0.5) * CELL_SIZE, (float(cell.y) + 0.5) * CELL_SIZE)


func _is_obstacle(cell: Vector2i) -> bool:
	return OBSTACLES.has(cell)


func _terminal_color_at(cell: Vector2i) -> int:
	for i: int in range(4):
		if TERMINAL_STARTS[i] == cell or TERMINAL_ENDS[i] == cell:
			return i
	return -1


func _wire_owner_at(cell: Vector2i) -> int:
	for i: int in range(4):
		var p: Array = paths[i]
		if p.has(cell):
			return i
	return -1


func _is_orthogonal(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var cell: Vector2i = _cell_from_pos(mm.position)
		if cell != hover_cell:
			hover_cell = cell
			queue_redraw()
		if dragging and active_color >= 0 and cell.x >= 0:
			_handle_drag_to(cell)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var cell: Vector2i = _cell_from_pos(mb.position)
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if cell.x >= 0:
				var owner: int = _wire_owner_at(cell)
				if owner >= 0:
					clear_wire(owner)
					accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if cell.x >= 0:
					_handle_left_press(cell)
					accept_event()
			else:
				dragging = false
				queue_redraw()


func _handle_left_press(cell: Vector2i) -> void:
	if _is_obstacle(cell):
		feedback_text = "深色绝缘柱无法穿线，需要从旁边绕过去。"
		_play_sfx("wire_click", -18.0, 0.72, "tick")
		_sync_ui()
		return

	# 如果当前已选中某色线且点击的是其末端正交相邻可走格，则单步延长（支持点按逐格连线）
	if active_color >= 0 and not connected[active_color]:
		var cur_path: Array = paths[active_color]
		if not cur_path.is_empty():
			var tail: Vector2i = cur_path[cur_path.size() - 1]
			if _is_orthogonal(tail, cell):
				if _try_step_active_to(cell, false):
					dragging = not connected[active_color]
					_sync_ui()
					return

	# 点击已有导线的某格：退回到该格继续布线
	var owner: int = _wire_owner_at(cell)
	if owner >= 0:
		var p: Array = paths[owner]
		var idx: int = p.find(cell)
		if idx >= 0:
			var trimmed: Array = []
			for k: int in range(idx + 1):
				trimmed.append(p[k])
			paths[owner] = trimmed
			active_color = owner
			dragging = true
			_validate_all_connections(false)
			feedback_text = "正在布线：%s（拖曳或点按相邻空格继续延伸）" % LAMP_NAMES[owner]
			_play_sfx("wire_click", -15.0, 1.0, "tick")
			_sync_ui()
			return

	# 点击某色起/止端子：重新开始该色布线
	var term_c: int = _terminal_color_at(cell)
	if term_c >= 0:
		paths[term_c] = [cell]
		active_color = term_c
		dragging = true
		_validate_all_connections(false)
		feedback_text = "已选定 %s，拖向同色另一端端子。" % LAMP_NAMES[term_c]
		_play_sfx("wire_click", -14.0, 1.04, "tick")
		_sync_ui()


func _handle_drag_to(cell: Vector2i) -> void:
	if active_color < 0:
		return
	var p: Array = paths[active_color]
	if p.is_empty():
		return
	var tail: Vector2i = p[p.size() - 1]
	if cell == tail:
		return

	# 若快速拖过直线上两格，尝试自动补齐中间格以提升手感
	var diff: Vector2i = cell - tail
	if (absi(diff.x) == 2 and diff.y == 0) or (absi(diff.y) == 2 and diff.x == 0):
		var mid := Vector2i(tail.x + diff.x / 2, tail.y + diff.y / 2)
		if _try_step_active_to(mid, false):
			if active_color >= 0 and not connected[active_color]:
				_try_step_active_to(cell, false)
			_sync_ui()
		return

	if _is_orthogonal(tail, cell):
		if _try_step_active_to(cell, false):
			_sync_ui()


func _try_step_active_to(cell: Vector2i, silent: bool) -> bool:
	if active_color < 0 or cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS:
		return false
	if _is_obstacle(cell):
		return false

	var p: Array = paths[active_color]
	if p.is_empty():
		return false
	var tail: Vector2i = p[p.size() - 1]
	if not _is_orthogonal(tail, cell):
		return false

	# 回退到自己已有路径中的格
	var existing_idx: int = p.find(cell)
	if existing_idx >= 0:
		var trimmed: Array = []
		for k: int in range(existing_idx + 1):
			trimmed.append(p[k])
		paths[active_color] = trimmed
		_validate_all_connections(silent)
		if not silent:
			_play_sfx("wire_click", -16.0, 0.92, "tick")
		return true

	# 若当前路径已接通两端，不再越过终点继续延伸
	if _is_path_valid_complete(active_color, p):
		return false

	# 不能压到其他颜色的端子或导线
	var term_c: int = _terminal_color_at(cell)
	if term_c >= 0 and term_c != active_color:
		return false
	var owner: int = _wire_owner_at(cell)
	if owner >= 0 and owner != active_color:
		return false

	p.append(cell)
	paths[active_color] = p
	if not silent:
		_play_sfx("wire_click", -15.0, 0.96 + float(mini(p.size(), 10)) * 0.025, "tick")
	_validate_all_connections(silent)
	if active_color >= 0 and connected[active_color]:
		dragging = false
		active_color = -1
	return true


func _is_path_valid_complete(color_idx: int, p: Array) -> bool:
	if p.size() < 2:
		return false
	var first_c: Vector2i = p[0]
	var last_c: Vector2i = p[p.size() - 1]
	var start_t: Vector2i = TERMINAL_STARTS[color_idx]
	var end_t: Vector2i = TERMINAL_ENDS[color_idx]
	var matches_ends: bool = (first_c == start_t and last_c == end_t) or (first_c == end_t and last_c == start_t)
	if not matches_ends:
		return false

	var seen: Dictionary = {}
	for i: int in range(p.size()):
		var cur: Vector2i = p[i]
		if cur.x < 0 or cur.x >= COLS or cur.y < 0 or cur.y >= ROWS:
			return false
		if _is_obstacle(cur):
			return false
		if seen.has(cur):
			return false
		seen[cur] = true
		var tc: int = _terminal_color_at(cur)
		if tc >= 0 and tc != color_idx:
			return false
		if i > 0:
			var prev: Vector2i = p[i - 1]
			if not _is_orthogonal(prev, cur):
				return false
		# 确认与其它回路无任何格重叠
		for other_idx: int in range(4):
			if other_idx == color_idx:
				continue
			var other_p: Array = paths[other_idx]
			if other_p.has(cur):
				return false
	return true


func _validate_all_connections(silent: bool) -> void:
	var newly_connected: Array[int] = []
	for i: int in range(4):
		var was_on: bool = connected[i]
		var now_on: bool = _is_path_valid_complete(i, paths[i])
		connected[i] = now_on
		if now_on and not was_on:
			newly_connected.append(i)

	for idx: int in newly_connected:
		if not silent:
			_play_sfx("lamp_hum", -12.0, 0.96 + float(idx) * 0.06, "latch")
		feedback_text = "%s 已通电亮起！" % LAMP_NAMES[idx]
		lamp_connected.emit(idx)

	if get_connected_count() == 4:
		if not puzzle_solved:
			puzzle_solved = true
			if TurnState != null:
				TurnState.note_progress()
			feedback_text = "四路街灯全部接通！整条老街与秋千场的路灯次第亮了起来。"
			if not silent:
				_play_sfx("lamp_all_on", -10.0, 1.0, "watch_chime")
			solved.emit()
	else:
		puzzle_solved = false


func _sync_ui() -> void:
	if not _ui_built:
		return
	var done_count: int = get_connected_count()
	_hint_btn.text = "隐藏提示 [H]" if show_hint else "走线提示 [H]"
	for i: int in range(4):
		var p: Array = paths[i]
		_clear_btns[i].disabled = p.is_empty()
	if puzzle_solved:
		_status_label.text = "✓ 四路街灯已全部点亮（4 / 4）· 按 [Esc] 返回街道"
		_status_label.add_theme_color_override("font_color", Color("#a9d99e"))
	else:
		_status_label.text = "已通电街灯：%d / 4  ·  右键格子可快速清除单路" % done_count
		_status_label.add_theme_color_override("font_color", ThemeKit.GOLD if done_count > 0 else ThemeKit.PAPER_DIM)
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
			closed.emit()
			get_viewport().set_input_as_handled()
		KEY_R:
			reset_board()
			get_viewport().set_input_as_handled()
		KEY_H:
			toggle_hint()
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4:
			var idx: int = code - KEY_1
			active_color = idx
			var cur_p: Array = paths[idx]
			if cur_p.is_empty():
				paths[idx] = [TERMINAL_STARTS[idx]]
			feedback_text = "已选择 %s（可用方向键或 WASD 走线）" % LAMP_NAMES[idx]
			_play_sfx("wire_click", -16.0, 1.04, "tick")
			_sync_ui()
			get_viewport().set_input_as_handled()
		KEY_UP, KEY_W:
			_keyboard_step(Vector2i(0, -1))
			get_viewport().set_input_as_handled()
		KEY_DOWN, KEY_S:
			_keyboard_step(Vector2i(0, 1))
			get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_A:
			_keyboard_step(Vector2i(-1, 0))
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			_keyboard_step(Vector2i(1, 0))
			get_viewport().set_input_as_handled()
		KEY_BACKSPACE:
			if active_color >= 0:
				var p: Array = paths[active_color]
				if p.size() > 1:
					p.pop_back()
					paths[active_color] = p
					_validate_all_connections(false)
					_play_sfx("wire_click", -16.0, 0.9, "tick")
					_sync_ui()
			get_viewport().set_input_as_handled()


func _keyboard_step(delta_cell: Vector2i) -> void:
	if active_color < 0:
		for i: int in range(4):
			if not connected[i]:
				active_color = i
				if (paths[i] as Array).is_empty():
					paths[i] = [TERMINAL_STARTS[i]]
				break
	if active_color < 0:
		return
	var p: Array = paths[active_color]
	if p.is_empty():
		p = [TERMINAL_STARTS[active_color]]
		paths[active_color] = p
	var tail: Vector2i = p[p.size() - 1]
	if _try_step_active_to(tail + delta_cell, false):
		_sync_ui()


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

	var outer_frame := Rect2(44.0, 22.0, 872.0, 556.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.05, 0.91))
	draw_rect(outer_frame, Color("#1d2429"))
	draw_rect(outer_frame, ThemeKit.GOLD if puzzle_solved else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_frame.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_frame, ThemeKit.GOLD, 12.0, 2.0)

	# 顶部标题与反馈（x=70..750，彻底避开右上角关闭按钮 x=772..896）
	draw_string(font, Vector2(70.0, 54.0), "老街总配电箱 · 四色街灯接线盒", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(70.0, 80.0), feedback_text, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 13, Color("#a9d99e") if puzzle_solved else ThemeKit.PAPER)

	_draw_junction_box()
	_draw_streetlamp_strip()


func _draw_junction_box() -> void:
	# 深色钢铁配电箱外框与铆钉
	draw_rect(Rect2(BOX_RECT.position + Vector2(5.0, 6.0), BOX_RECT.size), Color(0.0, 0.0, 0.0, 0.40))
	draw_rect(BOX_RECT, Color("#151c20"))
	draw_rect(BOX_RECT, Color("#56666e"), false, 2.2)
	draw_rect(Rect2(BOX_RECT.position + Vector2(6.0, 6.0), BOX_RECT.size - Vector2(12.0, 12.0)), Color("#2b363c"), false, 1.0)

	var rivets: Array[Vector2] = [
		BOX_RECT.position + Vector2(14.0, 14.0),
		Vector2(BOX_RECT.end.x - 14.0, BOX_RECT.position.y + 14.0),
		Vector2(BOX_RECT.position.x + 14.0, BOX_RECT.end.y - 14.0),
		BOX_RECT.end - Vector2(14.0, 14.0),
	]
	for rv: Vector2 in rivets:
		draw_circle(rv, 4.5, Color("#3a474f"))
		draw_circle(rv, 2.0, Color("#151c20"))

	# 绘制 7×6 网格槽底
	for r: int in range(ROWS):
		for c: int in range(COLS):
			var cell := Vector2i(c, r)
			var cr := Rect2(GRID_ORIGIN + Vector2(float(c) * CELL_SIZE, float(r) * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
			var inner := Rect2(cr.position + Vector2(3.0, 3.0), cr.size - Vector2(6.0, 6.0))
			var is_hov: bool = cell == hover_cell and not _is_obstacle(cell)
			var cell_bg: Color = Color("#243038") if is_hov else Color("#1c2429")
			draw_rect(inner, cell_bg)
			draw_rect(inner, Color("#384750") if is_hov else Color("#28333a"), false, 1.2)
			# 网格中心接线孔点
			if not _is_obstacle(cell) and _terminal_color_at(cell) < 0:
				draw_circle(_cell_center(cell), 3.0, Color("#2f3c44"))

	# 提示模式：在所有尚未接通的线路上绘制柔和脉冲虚线参考轨
	if show_hint:
		for color_idx: int in range(4):
			if connected[color_idx]:
				continue
			var vp: Array = VERIFIED_PATHS[color_idx]
			var col: Color = LAMP_COLORS[color_idx]
			var pulse: float = 0.34 + 0.16 * sin(_anim_time * 3.4 + float(color_idx))
			for k: int in range(vp.size() - 1):
				var p0: Vector2 = _cell_center(vp[k])
				var p1: Vector2 = _cell_center(vp[k + 1])
				_draw_dotted_segment(p0, p1, Color(col, pulse), 4.0)

	# 绘制 4 根已布导线
	for color_idx: int in range(4):
		var p: Array = paths[color_idx]
		if p.size() < 2:
			continue
		var col: Color = LAMP_COLORS[color_idx]
		var is_on: bool = connected[color_idx]
		var pts := PackedVector2Array()
		for k: int in range(p.size()):
			pts.append(_cell_center(p[k]))
		# 导线底影
		var shadow_pts := PackedVector2Array()
		for pt: Vector2 in pts:
			shadow_pts.append(pt + Vector2(0.0, 3.0))
		draw_polyline(shadow_pts, Color(0.0, 0.0, 0.0, 0.35), 14.0, true)
		# 通电外晕
		if is_on:
			var glow_a: float = 0.22 + 0.08 * sin(_anim_time * 4.0 + float(color_idx))
			draw_polyline(pts, Color(col, glow_a), 20.0, true)
		# 绝缘包皮主线与高光芯线
		draw_polyline(pts, col.darkened(0.24), 12.0, true)
		draw_polyline(pts, col, 8.0, true)
		draw_polyline(pts, col.lightened(0.38 if is_on else 0.16), 2.8, true)
		for pt: Vector2 in pts:
			draw_circle(pt, 6.0, col)
			draw_circle(pt, 2.2, col.lightened(0.4))

		# 通电回路双脉冲流光与彗尾
		if is_on:
			for pulse_idx: int in range(2):
				var head_u: float = fposmod(_anim_time * 0.68 + float(color_idx) * 0.23 + float(pulse_idx) * 0.5, 1.0)
				for tail_step: int in range(4, 0, -1):
					var tail_u: float = head_u - float(tail_step) * 0.026
					if tail_u >= 0.0:
						var tail_pt: Vector2 = _sample_polyline_at(pts, tail_u)
						var tail_ratio: float = 1.0 - float(tail_step) / 5.0
						draw_circle(tail_pt, 2.4 + tail_ratio * 2.2, Color(col.lightened(0.38), 0.14 + tail_ratio * 0.30))
				var pulse_pt: Vector2 = _sample_polyline_at(pts, head_u)
				draw_circle(pulse_pt, 10.5, Color(col, 0.28))
				draw_circle(pulse_pt, 6.4, Color(col.lightened(0.45), 0.62))
				draw_circle(pulse_pt, 3.6, Color(1.0, 0.98, 0.90, 0.96))
		elif active_color == color_idx:
			var scout_u: float = fposmod(_anim_time * 0.85, 1.0)
			var scout_pt: Vector2 = _sample_polyline_at(pts, scout_u)
			draw_circle(scout_pt, 6.2, Color(col, 0.24))
			draw_circle(scout_pt, 3.0, Color(1.0, 0.97, 0.86, 0.78))

	# 绘制深色绝缘阻挡柱（4 个障碍格）
	for obs: Vector2i in OBSTACLES:
		var c_pos: Vector2 = _cell_center(obs)
		var r_box := Rect2(c_pos - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
		draw_rect(r_box, Color("#11161a"))
		draw_rect(r_box, Color("#49545c"), false, 1.6)
		draw_circle(c_pos, 15.0, Color("#2c3338"))
		draw_circle(c_pos, 11.0, Color("#1c2125"))
		draw_line(c_pos + Vector2(-6.0, -6.0), c_pos + Vector2(6.0, 6.0), Color("#6a737a"), 2.0)
		draw_line(c_pos + Vector2(6.0, -6.0), c_pos + Vector2(-6.0, 6.0), Color("#6a737a"), 2.0)

	# 绘制 4 对彩色接线端子
	for color_idx: int in range(4):
		var col: Color = LAMP_COLORS[color_idx]
		var is_on: bool = connected[color_idx]
		var is_act: bool = active_color == color_idx
		var ends: Array[Vector2i] = [TERMINAL_STARTS[color_idx], TERMINAL_ENDS[color_idx]]
		for term_cell: Vector2i in ends:
			var tc: Vector2 = _cell_center(term_cell)
			if is_on or is_act:
				var ring_r: float = 22.0 + (2.0 * sin(_anim_time * 5.0) if is_act else 0.0)
				draw_circle(tc, ring_r, Color(col, 0.24 if is_on else 0.30))
			draw_circle(tc, 18.0, Color("#12181c"))
			draw_arc(tc, 18.0, 0.0, TAU, 28, col, 3.0, true)
			draw_circle(tc, 12.5, col if is_on else col.darkened(0.15))
			draw_string(font, tc + Vector2(-12.0, 5.5), LAMP_TAGS[color_idx], HORIZONTAL_ALIGNMENT_CENTER, 24.0, 14, Color("#141a1e"))


func _sample_polyline_at(pts: PackedVector2Array, u: float) -> Vector2:
	var n: int = pts.size()
	if n == 0:
		return Vector2.ZERO
	if n == 1:
		return pts[0]
	var total_len: float = 0.0
	for i: int in range(n - 1):
		total_len += pts[i].distance_to(pts[i + 1])
	if total_len <= 0.001:
		return pts[0]
	var target_d: float = clampf(u, 0.0, 1.0) * total_len
	var accum: float = 0.0
	for i: int in range(n - 1):
		var seg_d: float = pts[i].distance_to(pts[i + 1])
		if accum + seg_d >= target_d or i == n - 2:
			var local_t: float = clampf((target_d - accum) / maxf(0.001, seg_d), 0.0, 1.0)
			return pts[i].lerp(pts[i + 1], local_t)
		accum += seg_d
	return pts[n - 1]


func _draw_dotted_segment(a: Vector2, b: Vector2, col: Color, dot_r: float) -> void:
	for step: int in range(1, 5):
		var t: float = float(step) / 5.0
		draw_circle(a.lerp(b, t), dot_r * 0.55, col)


func _draw_streetlamp_strip() -> void:
	draw_rect(STRIP_RECT, Color("#161d22"))
	draw_rect(STRIP_RECT, ThemeKit.GOLD_DIM, false, 1.5)
	UiChrome.draw_corner_flourishes(self, STRIP_RECT, Color(ThemeKit.GOLD, 0.65), 8.0, 1.4)

	var done_count: int = get_connected_count()
	draw_string(font, Vector2(STRIP_RECT.position.x + 14.0, STRIP_RECT.position.y + 28.0), "街灯实时通电状态（%d / 4）" % done_count, HORIZONTAL_ALIGNMENT_LEFT, 246.0, 15, ThemeKit.GOLD)
	draw_line(Vector2(STRIP_RECT.position.x + 14.0, STRIP_RECT.position.y + 38.0), Vector2(STRIP_RECT.end.x - 14.0, STRIP_RECT.position.y + 38.0), Color("#3c4b54"), 1.2)

	for i: int in range(4):
		var card_y: float = 156.0 + float(i) * 82.0
		var card := Rect2(STRIP_RECT.position.x + 12.0, card_y, STRIP_RECT.size.x - 24.0, 74.0)
		var col: Color = LAMP_COLORS[i]
		var is_on: bool = connected[i]
		var is_act: bool = active_color == i

		var bg_col: Color = Color("#243036") if is_on else (Color("#202a30") if is_act else Color("#1a2227"))
		var bd_col: Color = col if is_on else (Color(col, 0.75) if is_act else Color("#36444d"))
		draw_rect(card, bg_col)
		draw_rect(card, bd_col, false, 1.8 if (is_on or is_act) else 1.2)

		# 左侧小型街灯灯罩与实时发光球
		var lamp_c := Vector2(card.position.x + 30.0, card.position.y + 37.0)
		# 灯杆与灯伞
		draw_line(Vector2(lamp_c.x, lamp_c.y - 22.0), Vector2(lamp_c.x, lamp_c.y - 12.0), Color("#63727a"), 2.4)
		draw_arc(Vector2(lamp_c.x, lamp_c.y - 8.0), 14.0, PI, TAU, 16, Color("#7d8e96"), 2.4, true)
		if is_on:
			var pulse: float = 1.0 + sin(_anim_time * 3.8 + float(i)) * 0.08
			draw_circle(lamp_c + Vector2(0.0, 2.0), 22.0 * pulse, Color(col, 0.16))
			draw_circle(lamp_c + Vector2(0.0, 2.0), 13.0 * pulse, Color(col, 0.34))
			draw_circle(lamp_c + Vector2(0.0, 2.0), 8.5, col.lightened(0.28))
			draw_circle(lamp_c + Vector2(0.0, 2.0), 4.2, Color("#fff8e6"))
		else:
			draw_circle(lamp_c + Vector2(0.0, 2.0), 8.5, Color("#2c3438"))
			draw_arc(lamp_c + Vector2(0.0, 2.0), 8.5, 0.0, TAU, 18, col.darkened(0.3), 1.6, true)

		# 中间灯具名称与状态（x=card.x+56..card.x+184，绝不碰右侧清除键 x=804..858！）
		var text_x: float = card.position.x + 56.0
		draw_string(font, Vector2(text_x, card.position.y + 30.0), LAMP_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, 128.0, 14, col.lightened(0.2) if is_on else ThemeKit.PAPER)
		var state_str: String = "已通电亮起 ✓" if is_on else ("正在连线中…" if is_act else "未接通")
		var state_col: Color = Color("#a9d99e") if is_on else (ThemeKit.GOLD if is_act else ThemeKit.PAPER_DIM)
		draw_string(font, Vector2(text_x, card.position.y + 53.0), state_str, HORIZONTAL_ALIGNMENT_LEFT, 128.0, 12, state_col)
