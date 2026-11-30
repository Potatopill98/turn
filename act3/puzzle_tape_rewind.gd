extends Control

## 第三幕梦境与磁带倒带解谜（C04）：在旧卡座上拨动卷轴、拖动或按 A/D 寻找 00:18（第 12 分钟录音留言点）并试播。
## 100% 程序化 2D 矢量绘制，无惩罚试错，支持鼠标点击进度槽与键盘全操作。

signal solved
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act3Data = preload("res://act3/act3_data.gd")

var current_sec: int = 26
var _pos_sec: float = 26.0
var reel_rot: float = 0.0
var _spin_phase: float = 0.0
var _spin_vel: float = 0.0
var _play_wave_t: float = 0.0
var _elapsed: float = 0.0
var _rewound_done: bool = false
var _last_transcript: String = "「前面是我们以前常唱的歌；第 12 分钟（00:18 刻度处），是我想跟你说的话。」"
var _last_title: String = "磁带停在 00:26 · 按 [A/D] 或点击刻度倒带"
var _track_rect := Rect2(142.0, 338.0, 676.0, 28.0)

var _sfx: AudioStreamPlayer
var _font: Font
var _rew_btn: Button
var _play_btn: Button
var _fwd_btn: Button
var _close_btn: Button


func _ready() -> void:
	custom_minimum_size = Vector2(960.0, 600.0)
	size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeKit.font()
	_pos_sec = float(current_sec)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_build_ui()


func _build_ui() -> void:
	_rew_btn = ThemeKit.make_button("<< 倒带 -2s [A]", 13, 150.0, 36.0)
	_rew_btn.position = Vector2(210.0, 502.0)
	_rew_btn.pressed.connect(func() -> void:
		scrub_by(-2)
	)
	add_child(_rew_btn)

	_play_btn = ThemeKit.make_button("▶ 试播此处 [E / 空格]", 14, 210.0, 38.0)
	_play_btn.position = Vector2(376.0, 501.0)
	_play_btn.pressed.connect(play_current)
	add_child(_play_btn)

	_fwd_btn = ThemeKit.make_button("快进 +2s >> [D]", 13, 150.0, 36.0)
	_fwd_btn.position = Vector2(602.0, 502.0)
	_fwd_btn.pressed.connect(func() -> void:
		scrub_by(2)
	)
	add_child(_fwd_btn)

	_close_btn = ThemeKit.make_button("收起 [Esc]", 13, 126.0, 34.0)
	_close_btn.position = Vector2(760.0, 46.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)


func scrub_by(delta_sec: int) -> void:
	var prev: int = current_sec
	current_sec = clampi(current_sec + delta_sec, 0, 30)
	var step_diff: float = float(current_sec - prev)
	_spin_vel = clampf(step_diff * 7.5, -22.0, 22.0)
	_spin_phase += step_diff * 0.45
	reel_rot = _spin_phase
	_play_sfx("tape_rewind", -16.0, 1.08 if delta_sec < 0 else 0.92)
	queue_redraw()


func scrub_to(target_sec: int) -> void:
	var prev: int = current_sec
	current_sec = clampi(target_sec, 0, 30)
	var step_diff: float = float(current_sec - prev)
	_spin_vel = clampf(step_diff * 5.2, -24.0, 24.0)
	_spin_phase += step_diff * 0.35
	reel_rot = _spin_phase
	_play_sfx("tape_rewind", -16.0, 1.0)
	queue_redraw()


func play_current() -> void:
	_play_wave_t = 2.2
	_spin_vel = 4.6
	if absf(float(current_sec - Act3Data.TAPE_TARGET_SEC)) <= 2.0:
		current_sec = Act3Data.TAPE_TARGET_SEC
		_last_title = "00:18 · 找回当年没说出口的留言"
		_last_transcript = "「……阿棠，要是明天九点码头风太大，我就先去老地方等你。其实……你考去省城哪儿，我都跟你去。」"
		_play_sfx("tape_voice_soft", -10.0, 1.0)
		queue_redraw()
		if not _rewound_done:
			_rewound_done = true
			await get_tree().create_timer(0.65).timeout
			solved.emit()
		return

	var seg: Dictionary = _closest_segment(current_sec)
	_last_title = str(seg.get("title", "00:%02d · 走带沙沙声" % current_sec))
	_last_transcript = str(seg.get("body", "")) + "（试试往 00:18 附近拨一拨。）"
	_play_sfx("tape_click", -15.0, 0.95)
	queue_redraw()


func complete_for_test() -> void:
	current_sec = Act3Data.TAPE_TARGET_SEC
	_pos_sec = float(current_sec)
	var seg2: Dictionary = Act3Data.TAPE_SEGMENTS[2] as Dictionary
	_last_title = "00:18 · 找回当年没说出口的留言"
	_last_transcript = str(seg2.get("body", ""))
	_rewound_done = true
	queue_redraw()
	solved.emit()


func _closest_segment(sec: int) -> Dictionary:
	var best: Dictionary = Act3Data.TAPE_SEGMENTS[0] as Dictionary
	var best_d: int = 999
	for item in Act3Data.TAPE_SEGMENTS:
		var d_item: Dictionary = item as Dictionary
		var s: int = int(d_item.get("sec", 0))
		if s == Act3Data.TAPE_TARGET_SEC:
			continue
		var dist: int = absi(sec - s)
		if dist < best_d:
			best_d = dist
			best = d_item
	return best


func _process(delta: float) -> void:
	_elapsed += delta
	_pos_sec = lerpf(_pos_sec, float(current_sec), 1.0 - exp(-12.0 * delta))
	if _play_wave_t > 0.0:
		_play_wave_t = maxf(0.0, _play_wave_t - delta)
		_spin_phase += delta * 2.6
	if _rewound_done:
		_spin_phase += delta * 1.8
	_spin_phase += _spin_vel * delta
	_spin_vel = move_toward(_spin_vel, 0.0, delta * 28.0)
	reel_rot = _spin_phase
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _track_rect.grow(8.0).has_point(mb.position):
			var u: float = clampf((mb.position.x - _track_rect.position.x) / _track_rect.size.x, 0.0, 1.0)
			scrub_to(int(roundf(u * 15.0)) * 2)
			accept_event()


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
	elif code == KEY_A or code == KEY_LEFT:
		scrub_by(-2)
		get_viewport().set_input_as_handled()
	elif code == KEY_D or code == KEY_RIGHT:
		scrub_by(2)
		get_viewport().set_input_as_handled()
	elif code == KEY_E or code == KEY_SPACE or code == KEY_ENTER:
		play_current()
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
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.06, 0.92))
	var panel := Rect2(56.0, 32.0, 848.0, 534.0)
	draw_rect(panel, Color("#151c24"))
	draw_rect(panel, ThemeKit.GOLD if _rewound_done else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(panel.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, panel, ThemeKit.GOLD, 11.0, 1.8)

	draw_string(_font, Vector2(90.0, 72.0), "旧磁带卡座 · 「给阿棠，明天九点，老地方。」", HORIZONTAL_ALIGNMENT_LEFT, 620.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(90.0, 96.0), "借着修好的录音机磁鼓倒带，拨到第 12 分钟留言刻度（00:18）试播看看。", HORIZONTAL_ALIGNMENT_LEFT, 640.0, 13, ThemeKit.PAPER_DIM)

	# 磁带盒外观 (y=112..288)
	var shell := Rect2(268.0, 112.0, 424.0, 176.0)
	draw_rect(Rect2(shell.position.x + 4.0, shell.position.y + 5.0, shell.size.x, shell.size.y), Color(0.02, 0.03, 0.04, 0.45))
	draw_rect(shell, Color("#242a30"))
	draw_rect(shell, ThemeKit.GOLD_DIM, false, 2.0)
	# 四角壳体螺丝与底部磁头梯形护块
	for sp: Vector2 in PackedVector2Array([
		Vector2(shell.position.x + 12.0, shell.position.y + 12.0),
		Vector2(shell.end.x - 12.0, shell.position.y + 12.0),
		Vector2(shell.position.x + 12.0, shell.end.y - 12.0),
		Vector2(shell.end.x - 12.0, shell.end.y - 12.0),
	]):
		draw_circle(sp, 3.4, Color("#4a555e"))
		draw_line(sp + Vector2(-2.0, 0.0), sp + Vector2(2.0, 0.0), Color("#171c20"), 1.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(342.0, 288.0), Vector2(618.0, 288.0), Vector2(604.0, 270.0), Vector2(356.0, 270.0),
	]), Color("#1d2228"))

	# 白胶布背脊标签与微浸水圆珠笔晕染
	var sticker := Rect2(302.0, 124.0, 356.0, 50.0)
	draw_rect(sticker, Color("#efe6d3"))
	draw_line(Vector2(308.0, 152.0), Vector2(652.0, 152.0), Color(0.35, 0.48, 0.62, 0.22), 1.0)
	draw_circle(Vector2(614.0, 160.0), 11.0, Color(0.28, 0.38, 0.52, 0.10))
	draw_rect(sticker, Color("#857761"), false, 1.3)
	draw_string(_font, Vector2(318.0, 146.0), "《夏日曲》 1998.07 · 给阿棠，明天九点，老地方。", HORIZONTAL_ALIGNMENT_LEFT, 324.0, 13, Color("#233245"))
	draw_string(_font, Vector2(318.0, 166.0), "第 12 分钟处 / 刻度 00:18 留有短语（微浸水晕开）", HORIZONTAL_ALIGNMENT_LEFT, 324.0, 11, Color("#6b5c49"))

	# 透明观察窗与左右动态卷带轮（随 _pos_sec / 30.0 实时转移磁带卷径）
	var win := Rect2(336.0, 184.0, 288.0, 78.0)
	draw_rect(win, Color("#11161b"))
	draw_rect(win, Color("#56626b"), false, 1.4)
	var tape_u: float = clampf(_pos_sec / 30.0, 0.0, 1.0)
	var r_left: float = lerpf(31.0, 15.0, tape_u)
	var r_right: float = lerpf(15.0, 31.0, tape_u)
	var left_c := Vector2(400.0, 223.0)
	var right_c := Vector2(560.0, 223.0)
	# 底部走带路径紧绷磁带线
	draw_line(Vector2(left_c.x, left_c.y + r_left - 1.0), Vector2(442.0, 256.0), Color("#4f3b2c"), 1.6)
	draw_line(Vector2(442.0, 256.0), Vector2(518.0, 256.0), Color("#5e4634"), 1.8)
	draw_line(Vector2(518.0, 256.0), Vector2(right_c.x, right_c.y + r_right - 1.0), Color("#4f3b2c"), 1.6)
	_draw_reel(left_c, r_left, _spin_phase)
	_draw_reel(right_c, r_right, _spin_phase * 0.92)

	# 磁带数字计数器
	var near_target: bool = absf(_pos_sec - float(Act3Data.TAPE_TARGET_SEC)) <= 2.2
	var cnt_r := Rect2(448.0, 206.0, 64.0, 34.0)
	draw_rect(cnt_r, Color("#0a0e12"))
	draw_rect(cnt_r, ThemeKit.GOLD if near_target else Color("#4a5761"), false, 1.4)
	draw_string(_font, Vector2(448.0, 228.0), "00:%02d" % current_sec, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 16, ThemeKit.GOLD if near_target else ThemeKit.PAPER)

	# 实时 16 段动态音频波形 / VU 电平表 (y=295..329)
	_draw_live_vu_meter(Rect2(268.0, 295.0, 424.0, 34.0), near_target)

	# 底部磁带总览波形与可点击进度条 (_track_rect = Rect2(142, 338, 676, 28))
	draw_rect(_track_rect, Color("#0e1318"))
	draw_rect(_track_rect, ThemeKit.GOLD_DIM, false, 1.2)
	for wi in 34:
		var wu: float = float(wi) / 33.0
		var wx: float = _track_rect.position.x + 8.0 + wu * (_track_rect.size.x - 16.0)
		var peak_d: float = absf(wu - (float(Act3Data.TAPE_TARGET_SEC) / 30.0))
		var amp: float = 3.0 + (11.5 if peak_d < 0.08 else float((wi * 7) % 6))
		var w_col: Color = ThemeKit.GOLD if peak_d < 0.08 else Color("#5e768c", 0.72)
		draw_line(Vector2(wx, _track_rect.get_center().y - amp), Vector2(wx, _track_rect.get_center().y + amp), w_col, 2.0)
	# 播放头滑块
	var cur_x: float = _track_rect.position.x + tape_u * _track_rect.size.x
	draw_line(Vector2(cur_x, _track_rect.position.y - 4.0), Vector2(cur_x, _track_rect.end.y + 4.0), ThemeKit.RED, 3.0)
	draw_string(_font, Vector2(_track_rect.position.x, _track_rect.end.y + 18.0), "00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)
	draw_string(_font, Vector2(_track_rect.position.x + _track_rect.size.x * 0.6 - 18.0, _track_rect.end.y + 18.0), "00:18", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.GOLD)
	draw_string(_font, Vector2(_track_rect.end.x - 36.0, _track_rect.end.y + 18.0), "00:30", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)

	# 磁带听写记录框
	var box := Rect2(92.0, 396.0, 776.0, 90.0)
	draw_rect(box, Color("#1f2830"))
	draw_rect(box, ThemeKit.GOLD if _rewound_done else Color("#4a5c6b"), false, 1.3)
	draw_string(_font, Vector2(110.0, 420.0), _last_title, HORIZONTAL_ALIGNMENT_LEFT, 740.0, 14, ThemeKit.GOLD)
	var wrap_flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(_font, Vector2(110.0, 444.0), _last_transcript, HORIZONTAL_ALIGNMENT_LEFT, 740.0, 14, 2, ThemeKit.PAPER, wrap_flags)


func _draw_live_vu_meter(rect: Rect2, is_voice: bool) -> void:
	draw_rect(rect, Color("#0c1117"))
	draw_rect(rect, Color(ThemeKit.GOLD, 0.55) if is_voice else Color("#3c4b57"), false, 1.1)
	var mode_tag: String = "VOICE 00:18" if is_voice else "TAPE HISS"
	var tag_col: Color = ThemeKit.GOLD if is_voice else Color("#7f909e")
	draw_string(_font, Vector2(rect.position.x + 10.0, rect.position.y + 21.0), mode_tag, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, tag_col)

	var bars_start_x: float = rect.position.x + 104.0
	var cy: float = rect.get_center().y
	var boost: float = 1.35 if _play_wave_t > 0.0 else 1.0
	for bi in 16:
		var bf: float = float(bi)
		var bx: float = bars_start_x + bf * 19.2
		var h_half: float = 2.0
		var col := Color("#6a7b8a", 0.78)
		if is_voice:
			var env: float = sin(bf / 15.0 * PI)
			var osc: float = 0.55 + 0.45 * sin(_elapsed * 7.4 + bf * 0.68) * cos(_elapsed * 3.1 - bf * 0.35)
			h_half = clampf((3.0 + 11.0 * env * osc) * boost, 2.0, 13.5)
			col = ThemeKit.GOLD.lerp(Color("#fff0cc"), osc * 0.45)
		else:
			var hiss: float = absf(sin(_elapsed * 18.5 + bf * 2.3) * cos(_elapsed * 11.2 - bf * 1.4))
			h_half = clampf((1.8 + 4.2 * hiss) * boost, 1.5, 7.5)
			col = Color("#6c7d8c", 0.65 + 0.25 * hiss)
		draw_rect(Rect2(bx, cy - h_half, 12.0, h_half * 2.0), col)


func _draw_reel(center: Vector2, r: float, phase: float) -> void:
	draw_circle(center, r, Color("#3b2d22"))
	if r > 17.5:
		draw_arc(center, (r + 12.0) * 0.5, 0.0, TAU, 24, Color("#574333", 0.55), 1.0)
	draw_circle(center, 11.5, Color("#e8dfd0"))
	draw_circle(center, 5.2, Color("#151c24"))
	for i in 6:
		var a: float = phase + float(i) * (TAU / 6.0)
		draw_line(center + Vector2(cos(a), sin(a)) * 5.8, center + Vector2(cos(a), sin(a)) * 10.8, Color("#242a30"), 1.7)
