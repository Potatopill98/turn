extends Control

## 第二幕 Stage 4 · 2D 光线折射镜面谜题 + 无声暖灰剪影闪回
## 顶部视角游乐场转角：路灯暖黄光柱经 3 面可调镜架绕过两道断墙，照亮墙后深角的锈蚀安全警示牌。
## 特性：真实 2D 射线-线段相交与反射；软黄光与漂浮尘光；光触墙柔晕无硬火花；
## 照亮后显现 2023年09月12日 刻字，触发无声暖灰小辫女孩剪影闪回，获物证【锈蚀警示牌碎片】。

signal sign_illuminated
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const STAGE_RECT := Rect2(72.0, 104.0, 816.0, 372.0)
const SOURCE_POS := Vector2(116.0, 384.0)
const SOURCE_DIR := Vector2(1.0, 0.0)

const WALLS: Array[Rect2] = [
	Rect2(390.0, 250.0, 34.0, 226.0), # 断墙 A：挡住路灯直射
	Rect2(620.0, 240.0, 34.0, 236.0), # 曲折护栏墙 B：遮住深角警示牌
]

const SIGN_RECT := Rect2(758.0, 356.0, 76.0, 86.0)

const MIRROR_POSITIONS: Array[Vector2] = [
	Vector2(300.0, 384.0),
	Vector2(300.0, 176.0),
	Vector2(796.0, 176.0),
]

const MIRROR_NAMES: Array[String] = ["1号镜", "2号镜", "3号镜"]
const INITIAL_ANGLES: Array[float] = [105.0, 165.0, 15.0]
const TARGET_ANGLES: Array[float] = [135.0, 135.0, 45.0]
const MIRROR_HALF_LEN: float = 34.0
const STEP_DEG: float = 15.0
const MAX_BOUNCES: int = 8
const REVEAL_DURATION: float = 1.1
const FLASHBACK_DURATION: float = 2.2

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer

var mirror_angles: Array[float] = [105.0, 165.0, 15.0]
var selected_mirror: int = 0
var hint_stage: int = 0 # 0=未提示 1=已显示目标角度提示(再次点击直接对准牌子)

var beam_points: Array[Vector2] = []
var beam_hit_kind: String = "border"
var mirror_hit_flags: Array[bool] = [false, false, false]
var ray_hitting_sign: bool = false

var reveal_t: float = 0.0
var flashback_active: bool = false
var flashback_t: float = 0.0
var flashback_played: bool = false
var illuminated_done: bool = false

var _anim_time: float = 0.0
var _ui_built: bool = false
var _dragging_mirror: int = -1
var _drag_started_pos: Vector2 = Vector2.ZERO
var _did_drag_rotate: bool = false
var _feedback_text: String = "转动三面镜架，让路灯的暖黄光线绕过墙面，照进右下角的暗处。"

var _close_btn: Button
var _rot_left_btn: Button
var _rot_right_btn: Button
var _cycle_btn: Button
var _reset_btn: Button
var _hint_align_btn: Button


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_setup()
	_trace_ray()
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
		_build_ui()
		_ui_built = true


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("合上离开 [Esc]", 13, 124.0, 34.0)
	_close_btn.position = Vector2(772.0, 38.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)

	# 底部 5 枚按钮严格排布在 x=72..888，y=520..558，零重叠
	_rot_left_btn = ThemeKit.make_button("左转 -15° [A]", 13, 134.0, 38.0)
	_rot_left_btn.position = Vector2(72.0, 520.0)
	_rot_left_btn.pressed.connect(rotate_selected.bind(-STEP_DEG))
	add_child(_rot_left_btn)

	_rot_right_btn = ThemeKit.make_button("右转 +15° [D]", 13, 134.0, 38.0)
	_rot_right_btn.position = Vector2(216.0, 520.0)
	_rot_right_btn.pressed.connect(rotate_selected.bind(STEP_DEG))
	add_child(_rot_right_btn)

	_cycle_btn = ThemeKit.make_button("切换镜面 [Tab]", 13, 140.0, 38.0)
	_cycle_btn.position = Vector2(360.0, 520.0)
	_cycle_btn.pressed.connect(cycle_mirror)
	add_child(_cycle_btn)

	_reset_btn = ThemeKit.make_button("重置镜面 [R]", 13, 130.0, 38.0)
	_reset_btn.position = Vector2(510.0, 520.0)
	_reset_btn.pressed.connect(reset_mirrors)
	add_child(_reset_btn)

	_hint_align_btn = ThemeKit.make_button("光线提示 [H]", 13, 238.0, 38.0)
	_hint_align_btn.position = Vector2(650.0, 520.0)
	_hint_align_btn.pressed.connect(_on_hint_or_align)
	add_child(_hint_align_btn)


func reset_mirrors() -> void:
	_ensure_setup()
	for i: int in range(3):
		mirror_angles[i] = INITIAL_ANGLES[i]
	selected_mirror = 0
	hint_stage = 0
	reveal_t = 0.0
	flashback_active = false
	flashback_t = 0.0
	_feedback_text = "镜面已恢复初位。试着先调好 1 号镜，把暖光送过上方缺口。"
	_trace_ray()
	_play_sfx("mirror_turn", -15.0, 0.9, "tick")
	_sync_ui()


func cycle_mirror() -> void:
	if flashback_active:
		return
	selected_mirror = (selected_mirror + 1) % 3
	_play_sfx("mirror_turn", -17.0, 1.12, "tick")
	_sync_ui()


func rotate_selected(delta_deg: float) -> void:
	if flashback_active:
		return
	mirror_angles[selected_mirror] = _normalize_angle(mirror_angles[selected_mirror] + delta_deg)
	_trace_ray()
	_play_sfx("mirror_turn", -14.0, 0.96 + float(selected_mirror) * 0.05, "tick")
	if ray_hitting_sign and not illuminated_done:
		_feedback_text = "暖黄光线稳稳落上了角落铁牌，铁锈下的刻字正在浮现……"
	elif not illuminated_done:
		_feedback_text = "已调整 %s 至 %d°（已照亮 %d / 3 面镜架）。" % [MIRROR_NAMES[selected_mirror], int(round(mirror_angles[selected_mirror])), _lit_mirror_count()]
	_sync_ui()


func _on_hint_or_align() -> void:
	if flashback_active:
		return
	if hint_stage == 0:
		hint_stage = 1
		_feedback_text = "光线提示：1号镜 135°（↗）→ 2号镜 135°（↗）→ 3号镜 45°（↘）。再按一次直接对准牌子。"
		_play_sfx("mirror_turn", -16.0, 1.08, "tick")
		_sync_ui()
	else:
		align_mirrors_for_player()


func align_mirrors_for_player() -> void:
	_ensure_setup()
	if flashback_active:
		return
	for i: int in range(3):
		mirror_angles[i] = TARGET_ANGLES[i]
	hint_stage = 1
	_trace_ray()
	_play_sfx("mirror_turn", -13.0, 1.0, "latch")
	_feedback_text = "三面镜架已对准角落警示牌，暖黄光柱正慢慢照亮铁锈下的字迹……"
	_sync_ui()


func align_for_test() -> void:
	_ensure_setup()
	flashback_active = false
	flashback_t = 0.0
	for i: int in range(3):
		mirror_angles[i] = TARGET_ANGLES[i]
	_trace_ray()
	if ray_hitting_sign:
		reveal_t = 1.0
		_start_flashback()
		flashback_t = FLASHBACK_DURATION
		_finish_flashback()
	_sync_ui()


func is_illuminated() -> bool:
	return illuminated_done


func is_ray_hitting_sign() -> bool:
	return ray_hitting_sign


func _normalize_angle(deg: float) -> float:
	var a: float = fmod(deg, 180.0)
	if a < 0.0:
		a += 180.0
	return a


func _lit_mirror_count() -> int:
	var count: int = 0
	for hit: bool in mirror_hit_flags:
		if hit:
			count += 1
	return count


# ==============================================================================
# 真实 2D 射线追踪与镜面反射计算
# ==============================================================================
func _mirror_segment(idx: int) -> Array[Vector2]:
	var center: Vector2 = MIRROR_POSITIONS[idx]
	var rad: float = deg_to_rad(mirror_angles[idx])
	var tangent := Vector2(cos(rad), sin(rad))
	return [center - tangent * MIRROR_HALF_LEN, center + tangent * MIRROR_HALF_LEN]


func _ray_intersect_segment(orig: Vector2, dir: Vector2, a: Vector2, b: Vector2) -> float:
	var seg: Vector2 = b - a
	var rxs: float = dir.x * seg.y - dir.y * seg.x
	if absf(rxs) < 0.00001:
		return -1.0
	var qp: Vector2 = a - orig
	var t: float = (qp.x * seg.y - qp.y * seg.x) / rxs
	var u: float = (qp.x * dir.y - qp.y * dir.x) / rxs
	if t > 1.5 and u >= -0.001 and u <= 1.001:
		return t
	return -1.0


func _ray_intersect_rect(orig: Vector2, dir: Vector2, rect: Rect2) -> float:
	var p0 := rect.position
	var p1 := Vector2(rect.end.x, rect.position.y)
	var p2 := rect.end
	var p3 := Vector2(rect.position.x, rect.end.y)
	var best_t: float = -1.0
	var edges: Array = [[p0, p1], [p1, p2], [p2, p3], [p3, p0]]
	for e_idx: int in range(edges.size()):
		var edge: Array = edges[e_idx]
		var ea: Vector2 = edge[0]
		var eb: Vector2 = edge[1]
		var t: float = _ray_intersect_segment(orig, dir, ea, eb)
		if t > 0.0 and (best_t < 0.0 or t < best_t):
			best_t = t
	return best_t


func _trace_ray() -> void:
	beam_points.clear()
	beam_points.append(SOURCE_POS)
	for i: int in range(3):
		mirror_hit_flags[i] = false
	ray_hitting_sign = false
	beam_hit_kind = "border"

	var cur_orig: Vector2 = SOURCE_POS
	var cur_dir: Vector2 = SOURCE_DIR.normalized()
	var last_mirror: int = -1

	for _bounce: int in range(MAX_BOUNCES):
		var best_t: float = 1e9
		var hit_kind: String = "border"
		var hit_mirror_idx: int = -1

		# 1. 检测 3 面镜架
		for mi: int in range(3):
			if mi == last_mirror:
				continue
			var seg: Array[Vector2] = _mirror_segment(mi)
			var tm: float = _ray_intersect_segment(cur_orig, cur_dir, seg[0], seg[1])
			if tm > 0.0 and tm < best_t:
				best_t = tm
				hit_kind = "mirror"
				hit_mirror_idx = mi

		# 2. 检测两道断墙 / 曲折护栏
		for wi: int in range(WALLS.size()):
			var tw: float = _ray_intersect_rect(cur_orig, cur_dir, WALLS[wi])
			if tw > 0.0 and tw < best_t:
				best_t = tw
				hit_kind = "wall"
				hit_mirror_idx = -1

		# 3. 检测目标锈蚀安全警示牌
		var ts: float = _ray_intersect_rect(cur_orig, cur_dir, SIGN_RECT)
		if ts > 0.0 and ts < best_t:
			best_t = ts
			hit_kind = "sign"
			hit_mirror_idx = -1

		# 4. 检测场景外框
		var tb: float = _ray_intersect_rect(cur_orig, cur_dir, STAGE_RECT)
		if tb > 0.0 and tb < best_t:
			best_t = tb
			hit_kind = "border"
			hit_mirror_idx = -1

		if best_t > 1e8:
			break

		var hit_pt: Vector2 = cur_orig + cur_dir * best_t
		beam_points.append(hit_pt)
		beam_hit_kind = hit_kind

		if hit_kind == "mirror" and hit_mirror_idx >= 0:
			mirror_hit_flags[hit_mirror_idx] = true
			var rad: float = deg_to_rad(mirror_angles[hit_mirror_idx])
			var tangent := Vector2(cos(rad), sin(rad))
			var normal := Vector2(-tangent.y, tangent.x).normalized()
			if cur_dir.dot(normal) > 0.0:
				normal = -normal
			var reflected: Vector2 = (cur_dir - 2.0 * cur_dir.dot(normal) * normal).normalized()
			cur_orig = hit_pt + reflected * 0.6
			cur_dir = reflected
			last_mirror = hit_mirror_idx
		elif hit_kind == "sign":
			ray_hitting_sign = true
			break
		else:
			break


func _start_flashback() -> void:
	if flashback_active or flashback_played:
		return
	flashback_active = true
	flashback_t = 0.0
	# 闪回段严格保持无声，静静停掉任何正在播放的按钮音效
	if sfx_player != null and sfx_player.playing:
		sfx_player.stop()
	_sync_ui()


func _finish_flashback() -> void:
	flashback_active = false
	flashback_played = true
	if not illuminated_done:
		illuminated_done = true
		if TurnState != null:
			TurnState.note_progress()
		_feedback_text = "已获得物证：【锈蚀警示牌碎片】（立牌日期 2023年09月12日）"
		sign_illuminated.emit()
	_sync_ui()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta

	if flashback_active:
		flashback_t += delta
		if flashback_t >= FLASHBACK_DURATION:
			_finish_flashback()
		queue_redraw()
		return

	if ray_hitting_sign:
		if reveal_t < 1.0:
			reveal_t = minf(1.0, reveal_t + delta / REVEAL_DURATION)
			if reveal_t >= 1.0 and not flashback_played:
				_start_flashback()
	else:
		if not illuminated_done and reveal_t > 0.0:
			reveal_t = maxf(0.0, reveal_t - delta * 1.4)

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if flashback_active:
		if event is InputEventMouseButton:
			var mb_fb: InputEventMouseButton = event as InputEventMouseButton
			if mb_fb.pressed and flashback_t >= 0.8:
				_finish_flashback()
				accept_event()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			rotate_selected(-STEP_DEG)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			rotate_selected(STEP_DEG)
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_idx: int = _find_mirror_near(mb.position, 52.0)
				if hit_idx >= 0:
					var already_sel: bool = (hit_idx == selected_mirror)
					selected_mirror = hit_idx
					_dragging_mirror = hit_idx
					_drag_started_pos = mb.position
					_did_drag_rotate = false
					if not already_sel:
						_play_sfx("mirror_turn", -17.0, 1.12, "tick")
					_sync_ui()
					accept_event()
			else:
				if _dragging_mirror >= 0:
					if not _did_drag_rotate and mb.position.distance_to(_drag_started_pos) < 8.0:
						rotate_selected(STEP_DEG)
					_dragging_mirror = -1
					_did_drag_rotate = false
					accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var hit_r: int = _find_mirror_near(mb.position, 52.0)
			if hit_r >= 0:
				selected_mirror = hit_r
				rotate_selected(-STEP_DEG)
				accept_event()
			return

	if event is InputEventMouseMotion and _dragging_mirror >= 0:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.position.distance_to(_drag_started_pos) >= 8.0:
			_did_drag_rotate = true
			var center: Vector2 = MIRROR_POSITIONS[_dragging_mirror]
			var v: Vector2 = mm.position - center
			if v.length() > 10.0:
				var raw_deg: float = rad_to_deg(atan2(v.y, v.x))
				var snapped: float = _normalize_angle(round(raw_deg / 5.0) * 5.0)
				if absf(snapped - mirror_angles[_dragging_mirror]) >= 0.5:
					mirror_angles[_dragging_mirror] = snapped
					_trace_ray()
					_sync_ui()
			accept_event()


func _find_mirror_near(pos: Vector2, max_dist: float) -> int:
	var best_idx: int = -1
	var best_d: float = max_dist
	for i: int in range(3):
		var d: float = pos.distance_to(MIRROR_POSITIONS[i])
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode

	if flashback_active:
		if code == KEY_E or code == KEY_SPACE or code == KEY_ENTER or code == KEY_KP_ENTER:
			if flashback_t >= 0.8:
				_finish_flashback()
			get_viewport().set_input_as_handled()
		elif code == KEY_ESCAPE:
			_finish_flashback()
			get_viewport().set_input_as_handled()
		return

	match code:
		KEY_ESCAPE:
			closed.emit()
			get_viewport().set_input_as_handled()
		KEY_A, KEY_LEFT:
			rotate_selected(-STEP_DEG)
			get_viewport().set_input_as_handled()
		KEY_D, KEY_RIGHT:
			rotate_selected(STEP_DEG)
			get_viewport().set_input_as_handled()
		KEY_TAB:
			cycle_mirror()
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3:
			selected_mirror = code - KEY_1
			_play_sfx("mirror_turn", -17.0, 1.12, "tick")
			_sync_ui()
			get_viewport().set_input_as_handled()
		KEY_R:
			reset_mirrors()
			get_viewport().set_input_as_handled()
		KEY_H:
			_on_hint_or_align()
			get_viewport().set_input_as_handled()


func _sync_ui() -> void:
	if not _ui_built:
		return
	var locked: bool = flashback_active
	var show_btns: bool = not locked
	_close_btn.visible = show_btns
	_rot_left_btn.visible = show_btns
	_rot_right_btn.visible = show_btns
	_cycle_btn.visible = show_btns
	_reset_btn.visible = show_btns
	_hint_align_btn.visible = show_btns
	_rot_left_btn.disabled = locked
	_rot_right_btn.disabled = locked
	_cycle_btn.disabled = locked
	_reset_btn.disabled = locked
	_hint_align_btn.disabled = locked
	if hint_stage == 0:
		_hint_align_btn.text = "光线提示 [H]"
	else:
		_hint_align_btn.text = "把镜面对准牌子 [H]"
	queue_redraw()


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


# ==============================================================================
# 全部程序化绘制：游乐场暗角、镜架、软黄折射光束、锈蚀警示牌与无声剪影闪回
# ==============================================================================
func _draw() -> void:
	if font == null:
		font = ThemeKit.font()
	if hand_font == null:
		hand_font = ThemeKit.hand()

	# B04 静默剪影闪回期间严格零文字、零对白、零按钮，纯画面呈现
	if flashback_active:
		_draw_silent_flashback_overlay()
		return

	var outer_frame := Rect2(44.0, 22.0, 872.0, 556.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.05, 0.92))
	draw_rect(outer_frame, Color("#171e26"))
	draw_rect(outer_frame, ThemeKit.GOLD if illuminated_done else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_frame.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_frame, ThemeKit.GOLD, 12.0, 2.0)

	# 顶部标题与当前提示（x=72..750，彻底避开右上角关闭按钮 x=772..896）
	draw_string(font, Vector2(72.0, 54.0), "游乐场深角 · 路灯借光镜面折射", HORIZONTAL_ALIGNMENT_LEFT, 680.0, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(72.0, 80.0), _feedback_text, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 13, Color("#a9d99e") if illuminated_done else ThemeKit.PAPER)

	_draw_stage_ground()
	_draw_walls()
	_draw_warning_sign_target()
	_draw_light_source()
	_draw_beam_and_dust()
	_draw_mirrors()

	# 底部独立信息条（y=484..512，完全位于画布 y=476 之下、按钮 y=520 之上，零重叠）
	_draw_status_strip()


func _draw_stage_ground() -> void:
	draw_rect(STAGE_RECT, Color("#10161e"))
	# 细微俯视石砖纹理与角落暗影
	var grid_col := Color("#1e2834", 0.36)
	var gx: float = STAGE_RECT.position.x + 68.0
	while gx < STAGE_RECT.end.x:
		draw_line(Vector2(gx, STAGE_RECT.position.y), Vector2(gx, STAGE_RECT.end.y), grid_col, 1.0)
		gx += 68.0
	var gy: float = STAGE_RECT.position.y + 62.0
	while gy < STAGE_RECT.end.y:
		draw_line(Vector2(STAGE_RECT.position.x, gy), Vector2(STAGE_RECT.end.x, gy), grid_col, 1.0)
		gy += 62.0

	# 右下墙后深角暗影区（未照亮前明显深沉）
	var corner_shadow_a: float = lerpf(0.62, 0.14, reveal_t)
	draw_rect(Rect2(654.0, 240.0, 234.0, 236.0), Color(0.02, 0.03, 0.05, corner_shadow_a))

	# 顶部通道淡淡导引标语
	draw_string(font, Vector2(442.0, 128.0), "游乐场北侧空廊（光可越过断墙）", HORIZONTAL_ALIGNMENT_LEFT, 260.0, 12, Color("#607385", 0.72))

	# 舞台外框
	draw_rect(STAGE_RECT, Color("#495968"), false, 2.0)


func _draw_walls() -> void:
	for i: int in range(WALLS.size()):
		var w: Rect2 = WALLS[i]
		# 墙体厚重冷硬质感（光很软、墙很硬）
		draw_rect(Rect2(w.position + Vector2(4.0, 4.0), w.size), Color(0.0, 0.0, 0.0, 0.42))
		draw_rect(w, Color("#2b333b"))
		draw_rect(Rect2(w.position.x + 3.0, w.position.y + 3.0, w.size.x - 6.0, w.size.y - 6.0), Color("#36404a"))
		draw_rect(w, Color("#57636e"), false, 1.8)
		# 砌块水平分缝
		var sy: float = w.position.y + 28.0
		while sy < w.end.y - 8.0:
			draw_line(Vector2(w.position.x + 3.0, sy), Vector2(w.end.x - 3.0, sy), Color("#232a30"), 1.4)
			sy += 28.0
	draw_string(font, Vector2(382.0, 466.0), "旧断墙", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 11, Color("#8b99a6"))
	draw_string(font, Vector2(612.0, 466.0), "护栏墙", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 11, Color("#8b99a6"))


func _draw_warning_sign_target() -> void:
	var r: Rect2 = SIGN_RECT
	var lit: float = clampf(reveal_t, 0.0, 1.0)
	if illuminated_done:
		lit = 1.0

	# 照亮时的暖黄散射光晕
	if lit > 0.02:
		var center := r.get_center()
		draw_circle(center, 74.0 * (0.7 + 0.3 * lit), Color(1.0, 0.85, 0.42, 0.14 * lit))
		draw_circle(center, 46.0 * (0.75 + 0.25 * lit), Color(1.0, 0.88, 0.50, 0.18 * lit))

	var base_col: Color = Color("#241f1c").lerp(Color("#694a36"), lit)
	var border_col: Color = Color("#4d4239").lerp(Color("#e6b655"), lit)
	draw_rect(r, base_col)
	draw_rect(r, border_col, false, 2.2)

	# 锈斑细节随光线浮现
	draw_circle(r.position + Vector2(18.0, 62.0), 12.0, Color("#854424", 0.18 + 0.36 * lit))
	draw_circle(r.end - Vector2(16.0, 56.0), 10.0, Color("#783a1d", 0.15 + 0.34 * lit))

	# 警示小三角
	var tri := PackedVector2Array([
		Vector2(r.get_center().x, r.position.y + 12.0),
		Vector2(r.get_center().x + 15.0, r.position.y + 36.0),
		Vector2(r.get_center().x - 15.0, r.position.y + 36.0),
	])
	draw_polyline(tri, Color("#d9a94e", 0.22 + 0.78 * lit), 1.8, true)
	draw_line(tri[2], tri[0], Color("#d9a94e", 0.22 + 0.78 * lit), 1.8, true)
	draw_string(font, Vector2(r.position.x, r.position.y + 33.0), "!", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("#f2cc72", 0.22 + 0.78 * lit))

	# 随照亮渐显的铭文与日期
	if lit > 0.15:
		var text_a: float = clampf((lit - 0.15) / 0.85, 0.0, 1.0)
		draw_string(font, Vector2(r.position.x - 18.0, r.position.y + 56.0), "安全警示", HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 36.0, 12, Color("#f5dfb0", text_a))
		draw_string(font, Vector2(r.position.x - 18.0, r.position.y + 74.0), "2023.09.12", HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 36.0, 11, Color("#f7cc6a", text_a))
	else:
		draw_string(font, Vector2(r.position.x - 22.0, r.end.y + 18.0), "暗角铁牌（未照亮）", HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 44.0, 11, Color("#6e7d8a"))

	# 照亮中浮现清晰悬浮读条与大号字样
	if lit > 0.25:
		var callout := Rect2(666.0, 254.0, 212.0, 86.0)
		var ca: float = clampf((lit - 0.25) / 0.75, 0.0, 1.0)
		draw_rect(callout, Color("#1f1b17", 0.88 * ca))
		draw_rect(callout, Color("#e8be63", ca), false, 1.4)
		draw_string(font, callout.position + Vector2(10.0, 24.0), "设施老化安全警示", HORIZONTAL_ALIGNMENT_LEFT, 192.0, 13, Color("#f5dfb0", ca))
		draw_string(font, callout.position + Vector2(10.0, 48.0), "2023年09月12日", HORIZONTAL_ALIGNMENT_LEFT, 192.0, 15, Color("#f7ce68", ca))
		var bar_w: float = 192.0 * lit
		draw_rect(Rect2(callout.position.x + 10.0, callout.position.y + 62.0, 192.0, 8.0), Color("#2d2720", ca))
		draw_rect(Rect2(callout.position.x + 10.0, callout.position.y + 62.0, bar_w, 8.0), Color("#a9d99e" if illuminated_done else "#f0c762", ca))


func _draw_light_source() -> void:
	var pulse: float = 1.0 + sin(_anim_time * 3.0) * 0.06
	# 柔和暖黄灯晕
	draw_circle(SOURCE_POS, 42.0 * pulse, Color(1.0, 0.85, 0.42, 0.12))
	draw_circle(SOURCE_POS, 26.0 * pulse, Color(1.0, 0.88, 0.50, 0.24))
	# 路灯灯罩与灯芯
	draw_rect(Rect2(SOURCE_POS.x - 28.0, SOURCE_POS.y - 16.0, 24.0, 32.0), Color("#36424a"))
	draw_rect(Rect2(SOURCE_POS.x - 28.0, SOURCE_POS.y - 16.0, 24.0, 32.0), Color("#8c9aa3"), false, 1.4)
	draw_circle(SOURCE_POS, 12.0, Color("#f7d87c"))
	draw_circle(SOURCE_POS, 6.5, Color("#fff8e0"))
	draw_string(font, Vector2(SOURCE_POS.x - 36.0, SOURCE_POS.y + 38.0), "已点亮路灯", HORIZONTAL_ALIGNMENT_LEFT, 96.0, 12, ThemeKit.GOLD)


func _draw_beam_and_dust() -> void:
	if beam_points.size() < 2:
		return
	var flicker: float = 0.94 + 0.06 * sin(_anim_time * 3.4)

	# 分层绘制半透明软黄光柱
	for i: int in range(beam_points.size() - 1):
		var p0: Vector2 = beam_points[i]
		var p1: Vector2 = beam_points[i + 1]
		draw_line(p0, p1, Color(1.0, 0.86, 0.44, 0.10 * flicker), 26.0, true)
		draw_line(p0, p1, Color(1.0, 0.90, 0.54, 0.24 * flicker), 12.0, true)
		draw_line(p0, p1, Color(1.0, 0.96, 0.78, 0.82 * flicker), 3.6, true)

		# 沿每段光柱缓慢漂浮并微光闪烁的金色细小光尘
		var seg_vec: Vector2 = p1 - p0
		var seg_len: float = seg_vec.length()
		if seg_len > 12.0:
			var perp: Vector2 = Vector2(-seg_vec.y, seg_vec.x).normalized()
			var mote_count: int = clampi(int(seg_len / 26.0), 3, 16)
			for mi: int in range(mote_count):
				var seed_f: float = float(i * 41 + mi * 19)
				var u: float = fposmod(float(mi) / float(mote_count) + _anim_time * (0.042 + 0.014 * float(mi % 3)), 1.0)
				var drift: float = sin(_anim_time * (1.25 + 0.22 * float(mi % 3)) + seed_f) * 8.8
				var mp: Vector2 = p0.lerp(p1, u) + perp * drift
				var shimmer: float = 0.5 + 0.5 * sin(_anim_time * (4.3 + 0.95 * float(mi % 4)) + seed_f * 2.1)
				var mr: float = 1.15 + 0.95 * shimmer
				var ma: float = (0.22 + 0.42 * sin(u * PI)) * flicker
				draw_circle(mp, mr * 2.3, Color(1.0, 0.86, 0.42, ma * 0.30 * (0.55 + 0.45 * shimmer)))
				draw_circle(mp, mr, Color(1.0, 0.97, 0.80, ma * (0.52 + 0.48 * shimmer)))
				if shimmer > 0.80:
					var star_arm: float = mr * 2.1
					var star_col := Color(1.0, 0.96, 0.78, ma * 0.62 * ((shimmer - 0.80) / 0.20))
					draw_line(mp + Vector2(-star_arm, 0.0), mp + Vector2(star_arm, 0.0), star_col, 0.9, true)
					draw_line(mp + Vector2(0.0, -star_arm), mp + Vector2(0.0, star_arm), star_col, 0.9, true)

	# 光束末端反馈：触墙/边框时只产生柔和渐隐光斑（无刺眼火花），触牌时产生暖光铺展
	var end_pt: Vector2 = beam_points[beam_points.size() - 1]
	if beam_hit_kind == "sign":
		draw_circle(end_pt, 24.0, Color(1.0, 0.88, 0.48, 0.28 * flicker))
		draw_circle(end_pt, 10.0, Color(1.0, 0.96, 0.78, 0.72 * flicker))
	else:
		# 光很软、墙很硬：柔和消散的淡黄光点
		draw_circle(end_pt, 16.0, Color(1.0, 0.88, 0.50, 0.16 * flicker))
		draw_circle(end_pt, 6.5, Color(1.0, 0.92, 0.65, 0.46 * flicker))


func _draw_mirrors() -> void:
	for i: int in range(3):
		var center: Vector2 = MIRROR_POSITIONS[i]
		var is_sel: bool = i == selected_mirror
		var is_lit: bool = mirror_hit_flags[i]
		var seg: Array[Vector2] = _mirror_segment(i)
		var p0: Vector2 = seg[0]
		var p1: Vector2 = seg[1]

		# 选中圆环与底座
		if is_sel:
			var ring_r: float = 42.0 + sin(_anim_time * 4.5) * 1.6
			draw_arc(center, ring_r, 0.0, TAU, 36, ThemeKit.GOLD, 1.8, true)
		else:
			draw_arc(center, 38.0, 0.0, TAU, 28, Color("#566878", 0.38), 1.0, true)

		# 提示态：画出半透明虚线目标角度参考线
		if hint_stage >= 1 and absf(_angle_diff_180(mirror_angles[i], TARGET_ANGLES[i])) > 1.0:
			var t_rad: float = deg_to_rad(TARGET_ANGLES[i])
			var t_vec := Vector2(cos(t_rad), sin(t_rad)) * (MIRROR_HALF_LEN + 4.0)
			draw_line(center - t_vec, center + t_vec, Color("#88bd84", 0.48), 2.0, true)

		# 镜架圆底座
		draw_circle(center, 11.0, Color("#242e38"))
		draw_arc(center, 11.0, 0.0, TAU, 20, ThemeKit.GOLD if is_sel else Color("#6b7c8a"), 1.6, true)

		# 镜面受光微光
		if is_lit:
			draw_line(p0, p1, Color(1.0, 0.90, 0.54, 0.30), 14.0, true)

		# 镜框背板 + 银亮反射镜面
		draw_line(p0, p1, Color("#3a4652"), 8.0, true)
		draw_line(p0, p1, Color("#dbeeff") if is_lit else Color("#a7bfd4"), 3.6, true)
		draw_circle(p0, 3.6, Color("#738494"))
		draw_circle(p1, 3.6, Color("#738494"))
		draw_circle(center, 4.2, ThemeKit.GOLD if is_sel else Color("#95a8b8"))

		# 镜架编号与当前角度标注（放置在避免遮挡镜面与光束的固定偏移）
		var label_y: float = center.y + 52.0 if i == 0 else center.y - 46.0
		var lbl_text: String = "%s · %d°" % [MIRROR_NAMES[i], int(round(mirror_angles[i]))]
		draw_string(font, Vector2(center.x - 56.0, label_y), lbl_text, HORIZONTAL_ALIGNMENT_CENTER, 112.0, 12, ThemeKit.GOLD if is_sel else Color("#c9d4de"))


func _angle_diff_180(a: float, b: float) -> float:
	var d: float = absf(_normalize_angle(a) - _normalize_angle(b))
	return minf(d, 180.0 - d)


func _draw_silent_flashback_overlay() -> void:
	# 低饱和暖灰无声剪影闪回（严格：零文字、零对白、零面部特写、零事故画面）
	var p: float = clampf(flashback_t / FLASHBACK_DURATION, 0.0, 1.0)
	var fade_in: float = clampf(p / 0.18, 0.0, 1.0)
	var fade_out: float = clampf((1.0 - p) / 0.20, 0.0, 1.0)
	var alpha: float = minf(fade_in, fade_out)

	# 1) 全画幅底色与晨光暖灰渐层天空
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color("#151311", 0.96 * alpha))
	var bar_h: float = lerpf(42.0, 72.0, clampf(p / 0.16, 0.0, 1.0))
	var frame := Rect2(0.0, bar_h, 960.0, 600.0 - bar_h * 2.0)

	# 分层天空暖灰到晨白顺滑晕染（36层无色带）
	var sky_bands: int = 36
	var sky_top: float = frame.position.y
	var ground_y: float = frame.end.y - 78.0
	var sky_h: float = ground_y - sky_top
	for bi: int in range(sky_bands):
		var bt: float = float(bi) / float(sky_bands)
		var band_col: Color = Color("#5d5850").lerp(Color("#b8ae9c"), bt * bt * 0.72 + bt * 0.28)
		var by: float = sky_top + sky_h * bt
		draw_rect(Rect2(0.0, by, 960.0, sky_h / float(sky_bands) + 1.5), Color(band_col, 0.96 * alpha))

	# 右侧柔和晨光辉晕（24层顺滑径向渐层，女孩奔向晨光并轻轻融化其中）
	var sun_c := Vector2(764.0, sky_top + sky_h * 0.46)
	var glow_boost: float = 1.0 + 0.28 * clampf((p - 0.55) / 0.45, 0.0, 1.0)
	for gi: int in range(24):
		var gt: float = float(gi) / 24.0
		var gr: float = lerpf(330.0, 36.0, gt)
		var ga: float = (0.014 + 0.018 * gt) * alpha * glow_boost
		draw_circle(sun_c, gr, Color("#f2e8d4", ga))

	# 斜射的柔和晨光光柱
	for si: int in range(3):
		var sx: float = 540.0 + float(si) * 124.0
		var ray_poly := PackedVector2Array([
			Vector2(sx + 68.0, sky_top),
			Vector2(sx + 132.0, sky_top),
			Vector2(sx - 44.0, ground_y),
			Vector2(sx - 122.0, ground_y),
		])
		draw_colored_polygon(ray_poly, Color("#f2e8d6", (0.065 + 0.02 * float(si % 2)) * alpha))

	# 2) 远景低饱和剪影：树影、旧围栏与庭院地平线
	var far_col := Color("#4e4942", 0.52 * alpha)
	for ti: int in range(7):
		var tx: float = 70.0 + float(ti) * 145.0
		var tr: float = 34.0 + float((ti * 13) % 22)
		draw_circle(Vector2(tx, ground_y - 26.0 - float((ti * 7) % 14)), tr, far_col)
	var fence_col := Color("#423e38", 0.58 * alpha)
	draw_line(Vector2(0.0, ground_y - 34.0), Vector2(960.0, ground_y - 34.0), fence_col, 1.8)
	draw_line(Vector2(0.0, ground_y - 16.0), Vector2(960.0, ground_y - 16.0), fence_col, 1.4)
	for fx: int in range(16, 960, 26):
		draw_line(Vector2(float(fx), ground_y - 40.0), Vector2(float(fx), ground_y), fence_col, 1.5)

	# 地面剪影与淡淡晨光反光边缘
	draw_rect(Rect2(0.0, ground_y, 960.0, frame.end.y - ground_y), Color("#38342f", 0.96 * alpha))
	draw_line(Vector2(0.0, ground_y), Vector2(960.0, ground_y), Color("#d9ceb9", 0.34 * alpha), 1.6)
	# 极远左背景：静默无面容的老人远远蹲在树丛旁捆硬纸板（无字、无车祸，只作温情呼应）
	var dist_sil := Color("#3a3530", 0.62 * alpha)
	var old_pos := Vector2(114.0, ground_y - 2.0)
	draw_circle(old_pos + Vector2(0.0, -24.0), 7.5, dist_sil)
	draw_colored_polygon(PackedVector2Array([
		old_pos + Vector2(-9.0, -18.0), old_pos + Vector2(9.0, -17.0),
		old_pos + Vector2(10.0, -2.0), old_pos + Vector2(-10.0, -2.0),
	]), dist_sil)
	draw_rect(Rect2(old_pos.x + 12.0, old_pos.y - 10.0, 15.0, 10.0), Color("#463f38", 0.64 * alpha))

	# 3) 微风中轻轻摇荡的空秋千架与分段摆动铁链 + 横梁链扣处丝丝松动螺丝微光
	var sw_x: float = 256.0
	var sw_top_y: float = sky_top + 66.0
	var sil_col := Color("#2a2724", 0.88 * alpha)
	draw_line(Vector2(sw_x - 74.0, ground_y + 2.0), Vector2(sw_x - 16.0, sw_top_y), sil_col, 6.5, true)
	draw_line(Vector2(sw_x - 42.0, ground_y + 2.0), Vector2(sw_x - 16.0, sw_top_y), Color("#34302b", 0.72 * alpha), 4.5, true)
	draw_line(Vector2(sw_x + 148.0, ground_y + 2.0), Vector2(sw_x + 90.0, sw_top_y), sil_col, 6.5, true)
	draw_line(Vector2(sw_x + 116.0, ground_y + 2.0), Vector2(sw_x + 90.0, sw_top_y), Color("#34302b", 0.72 * alpha), 4.5, true)
	draw_line(Vector2(sw_x - 30.0, sw_top_y), Vector2(sw_x + 104.0, sw_top_y), sil_col, 7.0, true)
	draw_circle(Vector2(sw_x + 12.0, sw_top_y + 2.0), 2.3, Color("#f2e4c4", (0.55 + 0.35 * sin(p * 18.0)) * alpha))

	# 两条空秋千微风错相轻轻摆动（含细小链节与微倾木板）
	var breeze_a: float = sin(p * PI * 2.4 + 0.35) * 18.0
	var breeze_b: float = sin(p * PI * 2.0 - 0.55) * 11.0
	_draw_flashback_swing_chain(Vector2(sw_x + 12.0, sw_top_y), Vector2(sw_x + 12.0 + breeze_a, ground_y - 54.0), breeze_a * 0.16, sil_col)
	_draw_flashback_swing_chain(Vector2(sw_x + 48.0, sw_top_y), Vector2(sw_x + 48.0 + breeze_a * 1.04, ground_y - 52.0), breeze_a * 0.16, sil_col)
	draw_line(
		Vector2(sw_x + 4.0 + breeze_a, ground_y - 54.0),
		Vector2(sw_x + 56.0 + breeze_a * 1.04, ground_y - 52.0),
		sil_col, 6.0, true
	)
	# 旁边另一副更轻晃的空秋千
	var far_chain_col := Color("#36322d", 0.74 * alpha)
	_draw_flashback_swing_chain(Vector2(sw_x + 68.0, sw_top_y), Vector2(sw_x + 68.0 + breeze_b, ground_y - 60.0), breeze_b * 0.14, far_chain_col)
	_draw_flashback_swing_chain(Vector2(sw_x + 86.0, sw_top_y), Vector2(sw_x + 86.0 + breeze_b * 1.03, ground_y - 59.0), breeze_b * 0.14, far_chain_col)
	draw_line(
		Vector2(sw_x + 64.0 + breeze_b, ground_y - 60.0),
		Vector2(sw_x + 90.0 + breeze_b * 1.03, ground_y - 59.0),
		far_chain_col, 4.4, true
	)

	# 4) 扎双辫小女孩多帧流畅奔跑剪影（无任何五官面部、欢快跑过空游乐场并渐融晨光）
	var dissolve: float = clampf((p - 0.66) / 0.30, 0.0, 1.0)
	var girl_alpha: float = alpha * (1.0 - dissolve * 0.88)
	var gx: float = lerpf(322.0, 728.0, p)
	var run_phase: float = p * 23.0
	var bob: float = absf(sin(run_phase)) * 7.5
	var gy: float = ground_y - bob
	var girl_col: Color = Color("#24211e").lerp(Color("#e8dec8"), dissolve * 0.72)
	girl_col.a = 0.92 * girl_alpha
	var rim_col := Color("#f2e8d4", (0.28 + 0.35 * dissolve) * girl_alpha)

	# 脚下极轻的落地投影
	var shadow_r: float = lerpf(22.0, 14.0, bob / 7.5)
	draw_set_transform(Vector2(gx, ground_y + 2.0), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, shadow_r, Color("#1f1c19", 0.34 * girl_alpha))
	draw_set_transform(Vector2.ZERO)

	# 双腿二段关节奔跑步态（大腿+小腿屈膝交替迈步）
	var hip := Vector2(gx - 1.0, gy - 30.0)
	_draw_flashback_leg(hip, run_phase, girl_col)
	_draw_flashback_leg(hip + Vector2(3.0, 0.0), run_phase + PI, girl_col)

	# 后摆手臂（在躯干后）
	var shoulder := Vector2(gx + 3.0, gy - 59.0)
	_draw_flashback_arm(shoulder, run_phase + PI, Color(girl_col.r, girl_col.g, girl_col.b, girl_col.a * 0.86))

	# 略向前倾的轻盈连衣裙摆（后摆随跑动轻扬）
	var hem_flutter: float = sin(run_phase * 2.0) * 4.5
	var dress := PackedVector2Array([
		Vector2(gx - 5.0, gy - 64.0),
		Vector2(gx + 10.0, gy - 63.0),
		Vector2(gx + 21.0, gy - 26.0 + hem_flutter * 0.3),
		Vector2(gx - 25.0 - hem_flutter * 0.4, gy - 24.0 - hem_flutter * 0.3),
	])
	draw_colored_polygon(dress, girl_col)
	# 面向晨光的前缘柔光描边
	draw_line(Vector2(gx + 10.0, gy - 63.0), Vector2(gx + 21.0, gy - 26.0 + hem_flutter * 0.3), rim_col, 1.8, true)

	# 前摆手臂
	_draw_flashback_arm(shoulder + Vector2(2.0, 0.0), run_phase, girl_col)

	# 头部（纯圆润侧影，绝无五官）+ 两条随步伐上下轻弹飘扬的双马尾小辫
	var head_c := Vector2(gx + 6.0, gy - 77.0)
	draw_circle(head_c, 12.2, girl_col)
	draw_arc(head_c, 12.2, -PI * 0.35, PI * 0.35, 10, rim_col, 1.8, true)
	# 两条带延迟弹性起伏的飘动小辫
	_draw_flashback_pigtail(head_c + Vector2(-8.0, -4.0), run_phase - 0.75, 1.0, girl_col)
	_draw_flashback_pigtail(head_c + Vector2(-4.0, 3.0), run_phase - 1.35, 0.82, girl_col)

	# 渐融晨光时从身影散出的柔和微光粒子
	if dissolve > 0.04:
		for di: int in range(10):
			var da: float = float(di) * 0.63 + p * 4.0
			var dp := Vector2(
				gx - 12.0 + cos(da * 1.7) * 26.0 + dissolve * 34.0,
				gy - 52.0 + sin(da * 2.1) * 28.0 - dissolve * 22.0
			)
			draw_circle(dp, 2.2 + 1.4 * sin(da), Color("#f8efe0", dissolve * 0.55 * alpha))

	# 5) 复古电影胶片浮尘与随风飘散的蒲公英绒毛
	for mi: int in range(28):
		var seed_f: float = float(mi) * 19.37 + 3.1
		var mx: float = fposmod(float(mi) * 41.0 + p * (55.0 + float(mi % 5) * 18.0) + sin(p * 3.0 + seed_f) * 12.0, 960.0)
		var my: float = sky_top + 14.0 + fposmod(float(mi) * 29.0 - p * (14.0 + float(mi % 4) * 7.0) + cos(p * 2.6 + seed_f) * 8.0, frame.size.y - 28.0)
		var mr: float = 1.2 + float(mi % 3) * 0.9
		var ma: float = (0.14 + 0.22 * (0.5 + 0.5 * sin(p * 7.0 + seed_f))) * alpha
		draw_circle(Vector2(mx, my), mr, Color("#efe5d2", ma))

	# 10 枚轻盈漂浮的蒲公英种子（细弯茎 + 放射状绒羽）
	for di: int in range(10):
		var df: float = float(di) * 11.7
		var dx: float = fposmod(110.0 + float(di) * 88.0 + p * (120.0 + float(di % 3) * 32.0), 980.0) - 10.0
		var dy: float = sky_top + 48.0 + float((di * 43) % 260) - p * 36.0 + sin(p * 4.2 + df) * 14.0
		var d_rot: float = -0.35 + sin(p * 3.1 + df) * 0.28
		var d_col := Color("#f5ecdc", (0.48 + 0.22 * sin(p * 5.0 + df)) * alpha)
		var base_pt := Vector2(dx, dy)
		var tip_pt := base_pt + Vector2(sin(d_rot) * 9.0, -cos(d_rot) * 9.0)
		draw_line(base_pt, tip_pt, d_col, 1.0, true)
		draw_circle(base_pt, 1.1, d_col)
		for fi: int in range(5):
			var fang: float = d_rot - PI * 0.5 - 0.72 + float(fi) * 0.36
			draw_line(tip_pt, tip_pt + Vector2(cos(fang), sin(fang)) * 5.8, Color(d_col.r, d_col.g, d_col.b, d_col.a * 0.82), 0.9, true)

	# 极淡的胶片竖纹闪烁（微不可察的老电影质感）
	var scratch_x: float = fposmod(188.0 + floorf(flashback_t * 14.0) * 173.0, 920.0) + 20.0
	draw_line(Vector2(scratch_x, frame.position.y), Vector2(scratch_x, frame.end.y), Color("#e6dcc8", 0.06 * alpha), 1.0)

	# 6) 柔和电影上下黑边遮幅（Letterbox，严格无任何文字）
	draw_rect(Rect2(0.0, 0.0, 960.0, bar_h), Color("#0b0a09", 0.98 * alpha))
	draw_rect(Rect2(0.0, 600.0 - bar_h, 960.0, bar_h), Color("#0b0a09", 0.98 * alpha))
	draw_line(Vector2(0.0, bar_h), Vector2(960.0, bar_h), Color("#cfc4b0", 0.22 * alpha), 1.0)
	draw_line(Vector2(0.0, 600.0 - bar_h), Vector2(960.0, 600.0 - bar_h), Color("#cfc4b0", 0.22 * alpha), 1.0)


func _draw_flashback_swing_chain(top_pt: Vector2, bot_pt: Vector2, bend: float, col: Color) -> void:
	var segs: int = 8
	var prev: Vector2 = top_pt
	for si: int in range(1, segs + 1):
		var t: float = float(si) / float(segs)
		var curve: float = sin(t * PI) * bend
		var pt: Vector2 = top_pt.lerp(bot_pt, t) + Vector2(curve, 0.0)
		draw_line(prev, pt, col, 2.0, true)
		if si % 2 == 0 and si < segs:
			draw_circle(pt, 1.8, col)
		prev = pt


func _draw_flashback_leg(hip: Vector2, phase: float, col: Color) -> void:
	var thigh_ang: float = sin(phase) * 0.72 + 0.14
	var knee_bend: float = maxf(0.0, -cos(phase)) * 0.95 + 0.16
	var knee: Vector2 = hip + Vector2(sin(thigh_ang) * 16.5, cos(thigh_ang) * 16.5)
	var shin_ang: float = thigh_ang - knee_bend
	var foot: Vector2 = knee + Vector2(sin(shin_ang) * 15.5, cos(shin_ang) * 15.5)
	draw_line(hip, knee, col, 4.8, true)
	draw_line(knee, foot, col, 4.0, true)
	draw_line(foot, foot + Vector2(5.5, 0.6), col, 3.6, true)


func _draw_flashback_arm(shoulder: Vector2, phase: float, col: Color) -> void:
	var upper_ang: float = sin(phase) * 0.68 + 0.10
	var elbow: Vector2 = shoulder + Vector2(sin(upper_ang) * 13.0, cos(upper_ang) * 13.0)
	var fore_ang: float = upper_ang + 0.65 + maxf(0.0, sin(phase)) * 0.35
	var hand: Vector2 = elbow + Vector2(sin(fore_ang) * 11.5, cos(fore_ang) * 11.5)
	draw_line(shoulder, elbow, col, 3.8, true)
	draw_line(elbow, hand, col, 3.2, true)


func _draw_flashback_pigtail(anchor: Vector2, phase: float, scale_f: float, col: Color) -> void:
	var wave1: float = sin(phase) * 5.2 * scale_f
	var wave2: float = sin(phase - 0.9) * 7.8 * scale_f
	var mid: Vector2 = anchor + Vector2(-15.0 * scale_f, 3.0 + wave1)
	var tip: Vector2 = anchor + Vector2(-31.0 * scale_f, 10.0 + wave2)
	# 小发结
	draw_circle(anchor + Vector2(-1.5, 0.0), 3.2 * scale_f, col)
	# 分段柔软发辫
	draw_line(anchor, mid, col, 6.4 * scale_f, true)
	draw_line(mid, tip, col, 4.2 * scale_f, true)
	draw_circle(tip, 2.2 * scale_f, col)


func _draw_status_strip() -> void:
	var strip := Rect2(72.0, 484.0, 816.0, 28.0)
	draw_rect(strip, Color("#121820"))
	draw_rect(strip, Color("#354452"), false, 1.0)
	var left_msg: String
	if flashback_active:
		left_msg = "……静默闪回中（无声）……"
	elif illuminated_done:
		left_msg = "已获得物证：【锈蚀警示牌碎片】 · 立牌日期 2023年09月12日"
	else:
		left_msg = "当前选中：%s（%d°） · 点击镜面或按 [A]/[D] 转动，拖动镜面可微调" % [MIRROR_NAMES[selected_mirror], int(round(mirror_angles[selected_mirror]))]
	draw_string(font, Vector2(strip.position.x + 12.0, strip.position.y + 19.0), left_msg, HORIZONTAL_ALIGNMENT_LEFT, 560.0, 13, Color("#a9d99e") if illuminated_done else ThemeKit.PAPER)

	var right_msg: String = "✓ 警示牌已照亮" if illuminated_done else ("暖光正在照亮警示牌…" if ray_hitting_sign else "已受光镜面：%d / 3" % _lit_mirror_count())
	var right_col: Color = Color("#a9d99e") if illuminated_done else (ThemeKit.GOLD if ray_hitting_sign else ThemeKit.PAPER_DIM)
	draw_string(font, Vector2(strip.end.x - 236.0, strip.position.y + 19.0), right_msg, HORIZONTAL_ALIGNMENT_RIGHT, 224.0, 13, right_col)
