extends Control
class_name PuzzleTapeRewind

## 第三幕梦境与磁带倒带解谜（C05）：手动按住转轴顺时针匀速转动倒带，过快会打滑弹出；
## 接近末尾出现模糊人声杂音，抵达指定点位自动锁停后试听唐棠留言。
## 100% 程序化 2D 矢量绘制（零外部位图依赖），支持鼠标转轴拖拽与键盘 A/D 轻拨回退。

signal solved
signal closed
signal slipped

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const TOTAL_SEC: float = 48.0
const TARGET_SEC: float = 40.0
const FUZZY_START_SEC: float = 33.5
const SEC_PER_RAD: float = 2.0
const OVERSPEED_RAD_PER_SEC: float = 9.5
const OVERSPEED_MAX_STEP_RAD: float = 0.65
const OVERSPEED_SEC_PER_SEC: float = 22.0
const OVERSPEED_SUSTAIN_SEC: float = 0.06
const LEFT_REEL_CENTER := Vector2(396.0, 214.0)
const RIGHT_REEL_CENTER := Vector2(564.0, 214.0)
const REEL_HIT_RADIUS: float = 68.0

var tape_label: String = "给阿棠，明天九点，老地方。"
var locked: bool = false
var playing_msg: bool = false
var play_done: bool = false
var slip_count: int = 0
var ejected: bool = false
var auto_locked: bool = false

var current_sec: int = 0
var cur_sec: float = 0.0
var _pos_sec: float = 0.0
var reel_rot: float = 0.0
var _spin_phase: float = 0.0
var _spin_vel: float = 0.0
var _elapsed: float = 0.0
var _eject_anim: float = 0.0
var _track_warn_t: float = 0.0
var _play_anim_t: float = 0.0
var _solved_emitted: bool = false

var _dragging_reel: int = 0
var _hover_reel: int = 0
var _hover_pos: Vector2 = Vector2(-999.0, -999.0)
var _prev_angle: float = 0.0
var _has_prev_angle: bool = false
var _drag_last_usec: int = 0
var _overspeed_accum: float = 0.0

var _status_title: String = "手动倒带 · ↻ 按住转轴顺时针匀速转动"
var _status_body: String = "用鼠标按住左/右磁带转轴顺时针匀速转动，留意磁头传出的声音变化。"
var _status_col: Color = ThemeKit.PAPER

var _shell_base_rect := Rect2(256.0, 108.0, 448.0, 176.0)
var _track_rect := Rect2(142.0, 356.0, 676.0, 20.0)

var _sfx: AudioStreamPlayer = null
var _font: Font = null
var _play_btn: Button = null
var _reinsert_btn: Button = null
var _close_btn: Button = null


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
	_play_btn = ThemeKit.make_button("▶ 播放", 14, 220.0, 40.0)
	_play_btn.position = Vector2(370.0, 506.0)
	_play_btn.pressed.connect(play_current)
	add_child(_play_btn)

	_reinsert_btn = ThemeKit.make_button("重新装入磁带", 14, 220.0, 40.0)
	_reinsert_btn.position = Vector2(370.0, 506.0)
	_reinsert_btn.pressed.connect(reinsert_tape)
	add_child(_reinsert_btn)

	_close_btn = ThemeKit.make_button("收起 [Esc]", 13, 126.0, 34.0)
	_close_btn.position = Vector2(760.0, 44.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)


func scrub_to(sec: float) -> void:
	if ejected or locked or playing_msg or play_done:
		return
	var prev: float = cur_sec
	cur_sec = clampf(sec, 0.0, TOTAL_SEC)
	current_sec = int(roundf(cur_sec))
	_pos_sec = cur_sec
	_spin_phase += (cur_sec - prev) / SEC_PER_RAD
	reel_rot = _spin_phase
	_check_target_lock(false)
	_sync_ui()


func turn_reel_steady(delta_sec: float) -> void:
	if ejected or locked or playing_msg or play_done:
		return
	var prev: float = cur_sec
	cur_sec = clampf(cur_sec + delta_sec, 0.0, TOTAL_SEC)
	current_sec = int(roundf(cur_sec))
	var step_diff: float = cur_sec - prev
	_spin_phase += step_diff / SEC_PER_RAD
	_spin_vel = clampf(step_diff * 3.0, -8.0, 8.0)
	reel_rot = _spin_phase
	if absf(step_diff) > 0.01:
		_play_sfx("tape_rewind", -18.0, 1.02 if step_diff > 0.0 else 0.92)
	_check_target_lock(true)
	_sync_ui()


func trigger_overspeed_slip_for_test() -> void:
	_trigger_eject()


func reinsert_tape() -> void:
	if not ejected:
		return
	ejected = false
	_eject_anim = 0.0
	cur_sec = 0.0
	_pos_sec = 0.0
	current_sec = 0
	_overspeed_accum = 0.0
	_dragging_reel = 0
	_has_prev_angle = false
	_status_title = "手动倒带 · ↻ 按住转轴顺时针匀速转动"
	_status_body = "磁带已重新装入卡座，请按住转轴顺时针匀速转动。"
	_status_col = ThemeKit.PAPER
	_play_sfx("tape_click", -14.0, 1.0)
	_sync_ui()


func play_current() -> void:
	if ejected:
		reinsert_tape()
		return
	if play_done:
		_emit_solved_once()
		return
	if not locked or playing_msg:
		_status_title = "尚未找到留言点位"
		_status_body = "请先按住左/右转轴顺时针匀速转动，直到磁带自动停在指定点位。"
		_status_col = Color("#e8be7d")
		_play_sfx("tape_click", -17.0, 0.85)
		_sync_ui()
		return

	playing_msg = true
	_play_anim_t = 0.0
	_spin_vel = 2.4
	_status_title = "唐棠的留言（当年）："
	_status_body = "“明天下午三点，老桥底下等你。要是下雨，我就不去了。”"
	_status_col = ThemeKit.GOLD
	_play_sfx("tape_voice_soft", -10.0, 1.0)
	_sync_ui()


func complete_for_test() -> void:
	ejected = false
	_eject_anim = 0.0
	cur_sec = TARGET_SEC
	_pos_sec = TARGET_SEC
	current_sec = int(TARGET_SEC)
	locked = true
	auto_locked = true
	playing_msg = false
	play_done = true
	_status_title = "唐棠的留言（当年）："
	_status_body = "“明天下午三点，老桥底下等你。要是下雨，我就不去了。”\n（磁带沙沙转完最后一截空白，停住。）"
	_status_col = ThemeKit.GOLD
	_sync_ui()
	_emit_solved_once()


func _emit_solved_once() -> void:
	if _solved_emitted:
		return
	_solved_emitted = true
	solved.emit()


func _trigger_eject() -> void:
	ejected = true
	locked = false
	auto_locked = false
	playing_msg = false
	play_done = false
	slip_count += 1
	cur_sec = 0.0
	_pos_sec = 0.0
	current_sec = 0
	_eject_anim = 1.0
	_dragging_reel = 0
	_has_prev_angle = false
	_overspeed_accum = 0.0
	_spin_vel = -10.0
	_status_title = "⚠ 磁带打滑弹出"
	_status_body = "⚠ 拖动过快，磁带打滑弹出！请重新装入并保持匀速转动。"
	_status_col = Color("#e88a78")
	_play_sfx("tape_click", -10.0, 0.58)
	slipped.emit()
	_sync_ui()


func _check_target_lock(play_lock_sfx: bool) -> void:
	if cur_sec >= TARGET_SEC:
		cur_sec = TARGET_SEC
		_pos_sec = TARGET_SEC
		current_sec = int(TARGET_SEC)
		locked = true
		auto_locked = true
		_dragging_reel = 0
		_has_prev_angle = false
		_status_title = "已停在指定点位"
		_status_body = "已停在指定点位，点击下方【▶ 播放】收听留言。"
		_status_col = Color("#a8d69a")
		if play_lock_sfx:
			_play_sfx("tape_click", -12.0, 1.06)
	elif cur_sec >= FUZZY_START_SEC:
		_status_title = "滋滋杂音 · 靠近目标点位"
		_status_body = "……滋滋……磁带传出模糊的人声杂音……放慢匀速继续……"
		_status_col = ThemeKit.GOLD
	else:
		_status_title = "手动倒带 · ↻ 按住转轴顺时针匀速转动"
		_status_body = "用鼠标按住左/右磁带转轴顺时针匀速转动，留意磁头传出的声音变化。"
		_status_col = ThemeKit.PAPER


func _sync_ui() -> void:
	if _reinsert_btn != null:
		_reinsert_btn.visible = ejected
		_reinsert_btn.disabled = not ejected
	if _play_btn != null:
		_play_btn.visible = not ejected
		if play_done:
			_play_btn.text = "结束收听"
			_play_btn.disabled = false
		elif playing_msg:
			_play_btn.text = "正在播放留言……"
			_play_btn.disabled = true
		else:
			_play_btn.text = "▶ 播放"
			_play_btn.disabled = not locked or ejected
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	_pos_sec = lerpf(_pos_sec, cur_sec, 1.0 - exp(-14.0 * delta))
	if _track_warn_t > 0.0:
		_track_warn_t = maxf(0.0, _track_warn_t - delta * 1.4)
	if not ejected and _eject_anim > 0.0:
		_eject_anim = maxf(0.0, _eject_anim - delta * 6.0)

	if playing_msg:
		_play_anim_t += delta
		_spin_phase += delta * 2.2
		cur_sec = lerpf(TARGET_SEC, TOTAL_SEC, clampf(_play_anim_t / 1.35, 0.0, 1.0))
		if _play_anim_t >= 1.35:
			playing_msg = false
			play_done = true
			cur_sec = TOTAL_SEC
			_status_title = "唐棠的留言（当年）："
			_status_body = "“明天下午三点，老桥底下等你。要是下雨，我就不去了。”\n（磁带沙沙转完最后一截空白，停住。）"
			_status_col = ThemeKit.GOLD
			_play_sfx("tape_click", -15.0, 0.88)
			_sync_ui()
	elif _dragging_reel == 0:
		_spin_phase += _spin_vel * delta
		_spin_vel = move_toward(_spin_vel, 0.0, delta * 24.0)

	reel_rot = _spin_phase
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_hover_pos = mm.position
		_hover_reel = _hit_reel(mm.position)
		if _dragging_reel != 0:
			_handle_reel_drag(mm.position)
			accept_event()
		else:
			queue_redraw()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_hover_pos = mb.position
		if mb.pressed:
			if ejected:
				var popped_shell := Rect2(
					_shell_base_rect.position.x,
					_shell_base_rect.position.y - 26.0 * _eject_anim,
					_shell_base_rect.size.x,
					_shell_base_rect.size.y + 12.0
				)
				if popped_shell.has_point(mb.position):
					reinsert_tape()
					accept_event()
					return
			if _track_rect.grow(8.0).has_point(mb.position):
				_track_warn_t = 1.0
				_status_title = "不可直接点击进度条"
				_status_body = "请用鼠标按住转动磁带转轴（左/右转轮）进行倒带，勿直接点进度条"
				_status_col = Color("#e8a47c")
				_play_sfx("tape_click", -17.0, 0.72)
				_sync_ui()
				accept_event()
				return
			if not ejected and not locked and not playing_msg and not play_done:
				var reel_idx: int = _hit_reel(mb.position)
				if reel_idx != 0:
					_dragging_reel = reel_idx
					var hub: Vector2 = LEFT_REEL_CENTER if reel_idx == 1 else RIGHT_REEL_CENTER
					var v: Vector2 = mb.position - hub
					_has_prev_angle = v.length() >= 8.0
					if _has_prev_angle:
						_prev_angle = atan2(v.y, v.x)
					_drag_last_usec = Time.get_ticks_usec()
					_overspeed_accum = 0.0
					_spin_vel = 0.0
					accept_event()
					return
		else:
			if _dragging_reel != 0:
				_dragging_reel = 0
				_has_prev_angle = false
				_overspeed_accum = 0.0
				queue_redraw()
				accept_event()
				return


func _handle_reel_drag(pos: Vector2) -> void:
	if ejected or locked or playing_msg or play_done:
		_dragging_reel = 0
		return
	var hub: Vector2 = LEFT_REEL_CENTER if _dragging_reel == 1 else RIGHT_REEL_CENTER
	var v: Vector2 = pos - hub
	if v.length() < 8.0:
		return
	var ang: float = atan2(v.y, v.x)
	var now_usec: int = Time.get_ticks_usec()
	if not _has_prev_angle:
		_prev_angle = ang
		_has_prev_angle = true
		_drag_last_usec = now_usec
		return

	var d_ang: float = wrapf(ang - _prev_angle, -PI, PI)
	_prev_angle = ang
	var dt: float = maxf(float(now_usec - _drag_last_usec) / 1000000.0, 0.004)
	_drag_last_usec = now_usec

	var abs_rad: float = absf(d_ang)
	var d_sec: float = d_ang * SEC_PER_RAD
	var rad_per_sec: float = abs_rad / dt
	var sec_per_sec: float = absf(d_sec) / dt

	# 过快检测：单步瞬间猛拽 (>0.65 rad) 或持续超速 (>9.5 rad/s 或 >22 sec/s 持续 >0.06s)
	if abs_rad > OVERSPEED_MAX_STEP_RAD:
		_trigger_eject()
		return
	if rad_per_sec > OVERSPEED_RAD_PER_SEC or sec_per_sec > OVERSPEED_SEC_PER_SEC:
		_overspeed_accum += dt
		if _overspeed_accum >= OVERSPEED_SUSTAIN_SEC:
			_trigger_eject()
			return
	else:
		_overspeed_accum = maxf(0.0, _overspeed_accum - dt * 1.5)

	var prev: float = cur_sec
	cur_sec = clampf(cur_sec + d_sec, 0.0, TOTAL_SEC)
	current_sec = int(roundf(cur_sec))
	_spin_phase += d_ang
	reel_rot = _spin_phase
	if absf(cur_sec - prev) > 0.001:
		_check_target_lock(true)
	_sync_ui()


func _hit_reel(pos: Vector2) -> int:
	var d_left: float = pos.distance_to(LEFT_REEL_CENTER)
	var d_right: float = pos.distance_to(RIGHT_REEL_CENTER)
	if d_left <= REEL_HIT_RADIUS and d_left <= d_right:
		return 1
	if d_right <= REEL_HIT_RADIUS:
		return 2
	return 0


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode
	if code == KEY_ESCAPE and not ke.echo:
		closed.emit()
		get_viewport().set_input_as_handled()
	elif (code == KEY_D or code == KEY_RIGHT) and not ejected and not locked and not playing_msg and not play_done:
		turn_reel_steady(1.5 if not ke.echo else 0.5)
		get_viewport().set_input_as_handled()
	elif (code == KEY_A or code == KEY_LEFT) and not ejected and not locked and not playing_msg and not play_done:
		turn_reel_steady(-1.5 if not ke.echo else -0.5)
		get_viewport().set_input_as_handled()
	elif code == KEY_R and ejected and not ke.echo:
		reinsert_tape()
		get_viewport().set_input_as_handled()
	elif (code == KEY_E or code == KEY_SPACE or code == KEY_ENTER) and not ke.echo:
		if ejected:
			reinsert_tape()
		elif locked:
			play_current()
		get_viewport().set_input_as_handled()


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
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.06, 0.92))
	var panel := Rect2(56.0, 32.0, 848.0, 534.0)
	draw_rect(panel, Color("#151c24"))
	draw_rect(panel, ThemeKit.GOLD if play_done or locked else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(panel.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, panel, ThemeKit.GOLD, 11.0, 1.8)

	draw_string(_font, Vector2(90.0, 68.0), "旧磁带卡座 · 手动倒带", HORIZONTAL_ALIGNMENT_LEFT, 580.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(90.0, 92.0), "按住磁带左/右转轴顺时针匀速转动；若拖动过快，磁带会打滑弹出。", HORIZONTAL_ALIGNMENT_LEFT, 640.0, 13, ThemeKit.PAPER_DIM)

	# 卡座凹槽底影
	var bay := Rect2(248.0, 102.0, 464.0, 184.0)
	draw_rect(bay, Color("#0c1015"))
	draw_rect(bay, Color("#3a4652"), false, 1.2)

	# 磁带盒本体（打滑弹出时向上弹起）
	var y_shift: float = -26.0 * _eject_anim
	var shell := Rect2(_shell_base_rect.position.x, _shell_base_rect.position.y + y_shift, _shell_base_rect.size.x, _shell_base_rect.size.y)
	draw_rect(Rect2(shell.position.x + 4.0, shell.position.y + 6.0, shell.size.x, shell.size.y), Color(0.02, 0.03, 0.04, 0.50))
	draw_rect(shell, Color("#242a30"))
	draw_rect(shell, ThemeKit.RED if ejected else (ThemeKit.GOLD if locked else ThemeKit.GOLD_DIM), false, 2.0)

	for sp: Vector2 in PackedVector2Array([
		Vector2(shell.position.x + 12.0, shell.position.y + 12.0),
		Vector2(shell.end.x - 12.0, shell.position.y + 12.0),
		Vector2(shell.position.x + 12.0, shell.end.y - 12.0),
		Vector2(shell.end.x - 12.0, shell.end.y - 12.0),
	]):
		draw_circle(sp, 3.4, Color("#4a555e"))
		draw_line(sp + Vector2(-2.0, 0.0), sp + Vector2(2.0, 0.0), Color("#171c20"), 1.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(342.0, shell.end.y), Vector2(618.0, shell.end.y), Vector2(604.0, shell.end.y - 18.0), Vector2(356.0, shell.end.y - 18.0),
	]), Color("#1d2228"))

	# 白胶布标签（仅显示磁带手写题记，绝不剧透刻度数字）
	var sticker := Rect2(292.0, shell.position.y + 10.0, 376.0, 42.0)
	draw_rect(sticker, Color("#efe6d3"))
	draw_line(Vector2(sticker.position.x + 8.0, sticker.position.y + 28.0), Vector2(sticker.end.x - 8.0, sticker.position.y + 28.0), Color(0.35, 0.48, 0.62, 0.22), 1.0)
	draw_circle(Vector2(sticker.end.x - 36.0, sticker.end.y - 10.0), 9.0, Color(0.28, 0.38, 0.52, 0.10))
	draw_rect(sticker, Color("#857761"), false, 1.3)
	draw_string(_font, Vector2(sticker.position.x + 16.0, sticker.position.y + 21.0), "《夏日曲》 1998.07 · " + tape_label, HORIZONTAL_ALIGNMENT_LEFT, 344.0, 13, Color("#233245"))
	draw_string(_font, Vector2(sticker.position.x + 16.0, sticker.position.y + 37.0), "↻ 顺时针匀速转动转轴", HORIZONTAL_ALIGNMENT_LEFT, 260.0, 10, Color("#6b5c49"))

	# 透明观察窗与左右动态卷带轮（无任何数字计时剧透）
	var win := Rect2(326.0, shell.position.y + 58.0, 308.0, 86.0)
	draw_rect(win, Color("#11161b"))
	draw_rect(win, Color("#56626b"), false, 1.4)
	var tape_u: float = clampf(_pos_sec / TOTAL_SEC, 0.0, 1.0)
	var r_left: float = lerpf(32.0, 15.0, tape_u)
	var r_right: float = lerpf(15.0, 32.0, tape_u)
	var left_c: Vector2 = LEFT_REEL_CENTER + Vector2(0.0, y_shift)
	var right_c: Vector2 = RIGHT_REEL_CENTER + Vector2(0.0, y_shift)

	draw_line(Vector2(left_c.x, left_c.y + r_left - 1.0), Vector2(444.0, win.end.y - 8.0), Color("#4f3b2c"), 1.6)
	draw_line(Vector2(444.0, win.end.y - 8.0), Vector2(516.0, win.end.y - 8.0), Color("#5e4634"), 1.8)
	draw_line(Vector2(516.0, win.end.y - 8.0), Vector2(right_c.x, right_c.y + r_right - 1.0), Color("#4f3b2c"), 1.6)

	_draw_reel(left_c, r_left, _spin_phase, _dragging_reel == 1 or _hover_reel == 1)
	_draw_reel(right_c, r_right, _spin_phase * 0.92, _dragging_reel == 2 or _hover_reel == 2)

	# 观察窗中间机械刻度窗口（仅机械齿标，无时间数字）
	var bridge := Rect2(452.0, win.position.y + 26.0, 56.0, 30.0)
	draw_rect(bridge, Color("#0a0e12"))
	draw_rect(bridge, ThemeKit.GOLD if locked else Color("#3c4852"), false, 1.2)
	for tick_i in 5:
		var tx: float = bridge.position.x + 10.0 + float(tick_i) * 9.0
		draw_line(Vector2(tx, bridge.position.y + 8.0), Vector2(tx, bridge.end.y - 8.0), Color("#4e5b66"), 1.2)

	# 若已打滑弹出，在磁带上提示点击重装
	if ejected:
		draw_string(_font, Vector2(shell.position.x, shell.position.y - 8.0), "▲ 磁带已弹出 — 点击磁带或下方按钮重新装入 ▲", HORIZONTAL_ALIGNMENT_CENTER, shell.size.x, 12, Color("#f29b8a"))

	# 实时 16 段动态音频波形 / VU 电平表 (y=294..326)
	var is_fuzzy: bool = (not ejected and not locked and not playing_msg and not play_done and cur_sec >= FUZZY_START_SEC)
	_draw_live_vu_meter(Rect2(256.0, 294.0, 448.0, 32.0), is_fuzzy)

	# 【磁带进度】标题（仅此文字，不显示任何 00:18 / 百分比 / 目标刻度线）
	draw_string(_font, Vector2(_track_rect.position.x, _track_rect.position.y - 8.0), "【磁带进度】", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 13, ThemeKit.GOLD if locked else ThemeKit.PAPER)
	draw_rect(_track_rect, Color("#0e1318"))
	var track_border: Color = ThemeKit.RED if _track_warn_t > 0.05 else ThemeKit.GOLD_DIM
	draw_rect(_track_rect, track_border, false, 1.5 if _track_warn_t > 0.05 else 1.2)
	var fill_w: float = clampf(tape_u * (_track_rect.size.x - 4.0), 0.0, _track_rect.size.x - 4.0)
	if fill_w > 1.0:
		var fill_col: Color = ThemeKit.GOLD if (locked or playing_msg or play_done) else (Color("#d6a360") if is_fuzzy else Color("#526b80"))
		draw_rect(Rect2(_track_rect.position.x + 2.0, _track_rect.position.y + 3.0, fill_w, _track_rect.size.y - 6.0), fill_col)
	var cur_x: float = _track_rect.position.x + tape_u * _track_rect.size.x
	draw_line(Vector2(cur_x, _track_rect.position.y - 3.0), Vector2(cur_x, _track_rect.end.y + 3.0), Color("#fae3a8") if locked else ThemeKit.RED, 2.8)

	# 磁带听写 / 状态记录框 (y=392..494)
	var box := Rect2(92.0, 392.0, 776.0, 102.0)
	draw_rect(box, Color("#1f2830"))
	draw_rect(box, ThemeKit.RED if ejected else (ThemeKit.GOLD if locked or play_done else Color("#4a5c6b")), false, 1.4)
	draw_string(_font, Vector2(112.0, 416.0), _status_title, HORIZONTAL_ALIGNMENT_LEFT, 736.0, 14, ThemeKit.GOLD if (locked or playing_msg or play_done) else _status_col)
	var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(112.0, 440.0), _status_body, HORIZONTAL_ALIGNMENT_LEFT, 736.0, 14, 3, _status_col, wrap_flags)


func _draw_live_vu_meter(rect: Rect2, is_fuzzy: bool) -> void:
	draw_rect(rect, Color("#0c1117"))
	var active_voice: bool = locked or playing_msg or play_done
	draw_rect(rect, Color(ThemeKit.GOLD, 0.60) if active_voice else (Color("#d69e5c", 0.55) if is_fuzzy else Color("#3c4b57")), false, 1.1)
	var mode_tag: String = "EJECTED" if ejected else ("LOCKED" if active_voice else ("STATIC" if is_fuzzy else "TAPE HISS"))
	var tag_col: Color = Color("#e88a78") if ejected else (ThemeKit.GOLD if active_voice else (Color("#e8be7d") if is_fuzzy else Color("#7f909e")))
	draw_string(_font, Vector2(rect.position.x + 10.0, rect.position.y + 20.0), mode_tag, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, tag_col)

	var bars_start_x: float = rect.position.x + 104.0
	var cy: float = rect.get_center().y
	for bi in 16:
		var bf: float = float(bi)
		var bx: float = bars_start_x + bf * 19.6
		var h_half: float = 1.5
		var col := Color("#3d4a56", 0.55)
		if ejected:
			h_half = 1.5
			col = Color("#6e433d", 0.55)
		elif active_voice:
			var env: float = sin(bf / 15.0 * PI)
			var boost: float = 1.3 if playing_msg else 0.85
			var osc: float = 0.52 + 0.48 * sin(_elapsed * 7.2 + bf * 0.65)
			h_half = clampf((2.5 + 9.5 * env * osc) * boost, 2.0, 12.5)
			col = ThemeKit.GOLD.lerp(Color("#fff0cc"), osc * 0.45)
		elif is_fuzzy:
			var static_osc: float = absf(sin(_elapsed * 26.0 + bf * 3.1) * cos(_elapsed * 17.5 - bf * 1.9))
			var spike: float = 1.0 if (bi % 3 == 0) else 0.6
			h_half = clampf(2.0 + 10.5 * static_osc * spike, 2.0, 12.5)
			col = Color("#e3ad68").lerp(Color("#d9dde0"), 0.35 * static_osc)
		else:
			var hiss: float = absf(sin(_elapsed * 14.0 + bf * 2.1))
			h_half = clampf(1.5 + 3.2 * hiss, 1.5, 5.5)
			col = Color("#6a7b8a", 0.65)
		draw_rect(Rect2(bx, cy - h_half, 12.0, h_half * 2.0), col)


func _draw_reel(center: Vector2, r: float, phase: float, highlight: bool) -> void:
	draw_circle(center, r, Color("#3b2d22"))
	if r > 17.5:
		draw_arc(center, (r + 12.0) * 0.5, 0.0, TAU, 24, Color("#574333", 0.55), 1.0)
	draw_circle(center, 11.5, Color("#e8dfd0"))
	draw_circle(center, 5.2, Color("#151c24"))
	for i in 6:
		var a: float = phase + float(i) * (TAU / 6.0)
		draw_line(center + Vector2(cos(a), sin(a)) * 5.8, center + Vector2(cos(a), sin(a)) * 10.8, Color("#242a30"), 1.7)

	# 顺时针转动方向引导弧与箭头 ↻
	if not locked and not ejected:
		var arc_r: float = maxf(r + 7.0, 25.0)
		var arc_col: Color = Color("#fae3a8") if highlight else Color(ThemeKit.GOLD, 0.55)
		draw_arc(center, arc_r, -PI * 0.75, PI * 0.15, 16, arc_col, 2.0 if highlight else 1.4)
		var tip_a: float = PI * 0.15
		var tip: Vector2 = center + Vector2(cos(tip_a), sin(tip_a)) * arc_r
		draw_colored_polygon(PackedVector2Array([
			tip + Vector2(3.5, 4.0),
			tip + Vector2(-5.5, 2.0),
			tip + Vector2(1.0, -4.5),
		]), arc_col)
