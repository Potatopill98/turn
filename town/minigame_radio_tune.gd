extends Control

## 街尾修理店 · 调老收音机频道（100% 程序化 2D 日常小游戏）
## 复古木壳台式收音机（88.0 ~ 108.0 MHz）：支持 A/D 或左右方向键、鼠标点击/拖动调谐玻璃窗及快捷微调。

signal finished(station_id: String, station_title: String)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const HometownState = preload("res://town/hometown_state.gd")

const CARD_RECT: Rect2 = Rect2(116.0, 48.0, 728.0, 504.0)
const RADIO_RECT: Rect2 = Rect2(142.0, 106.0, 676.0, 194.0)
const DIAL_RECT: Rect2 = Rect2(314.0, 124.0, 484.0, 66.0)
const SCOPE_RECT: Rect2 = Rect2(314.0, 204.0, 294.0, 78.0)
const TRANSCRIPT_RECT: Rect2 = Rect2(142.0, 310.0, 676.0, 88.0)

const FREQ_MIN: float = 88.0
const FREQ_MAX: float = 108.0
const LOCK_TOLERANCE: float = 0.6

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _built: bool = false

var _already_tuned: Array[String] = []
var _freq: float = 89.6
var _target_freq: float = -1.0 # 非负时平滑滑向目标频率
var _dragging_dial: bool = false
var _locked_idx: int = -1
var _prev_locked_idx: int = -1
var _lock_strength: float = 0.0 # 0.0..1.0
var _knob_angle: float = 0.0

var _elapsed: float = 0.0
var _open_t: float = 0.0
var _lock_flash: float = 0.0

var _close_btn: Button = null
var _confirm_btn: Button = null
var _nudge_btns: Array[Button] = []


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(960.0, 600.0)
	custom_minimum_size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = ThemeKit.font()

	_sfx = AudioStreamPlayer.new()
	_sfx.volume_db = -12.0
	add_child(_sfx)

	_build_ui()
	_built = true
	_evaluate_signal()
	_refresh_ui()
	queue_redraw()


func setup(already_tuned: Array[String] = []) -> void:
	_already_tuned.clear()
	for sid: String in already_tuned:
		if not sid.is_empty() and not _already_tuned.has(sid):
			_already_tuned.append(sid)

	# 默认落在一个尚未锁定但在某个未听频道附近的频率，方便玩家一拨就感到讯号渐强
	_freq = 89.6
	for i in HometownState.RADIO_STATIONS.size():
		var st: Dictionary = HometownState.RADIO_STATIONS[i]
		var st_id: String = str(st.get("id", ""))
		if not _already_tuned.has(st_id):
			var st_f: float = float(st.get("freq", 91.4))
			_freq = clampf(st_f - 1.6, FREQ_MIN + 0.4, FREQ_MAX - 0.4)
			break

	_target_freq = -1.0
	_dragging_dial = false
	_prev_locked_idx = -1
	_lock_flash = 0.0
	_evaluate_signal()
	if _built:
		_refresh_ui()
	queue_redraw()


func tune_station_for_test(idx: int = 0) -> void:
	var stations: Array[Dictionary] = HometownState.RADIO_STATIONS
	var clamped: int = clampi(idx, 0, stations.size() - 1)
	var st: Dictionary = stations[clamped]
	var st_id: String = str(st.get("id", ""))
	var st_name: String = str(st.get("name", ""))
	_freq = float(st.get("freq", 91.4))
	_target_freq = -1.0
	_evaluate_signal()
	if _built:
		_refresh_ui()
	queue_redraw()
	finished.emit(st_id, st_name)


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("返回 (Esc)", 13, 98.0, 30.0)
	_close_btn.position = Vector2(CARD_RECT.end.x - 116.0, CARD_RECT.position.y + 12.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_nudge_btns.clear()
	var nudges: Array[Dictionary] = [
		{"label": "« -1.0", "delta": -1.0},
		{"label": "‹ -0.2", "delta": -0.2},
		{"label": "+0.2 ›", "delta": 0.2},
		{"label": "+1.0 »", "delta": 1.0},
	]
	var nx: float = 142.0
	for item in nudges:
		var lbl: String = str(item.get("label", ""))
		var d_val: float = float(item.get("delta", 0.0))
		var b: Button = ThemeKit.make_button(lbl, 13, 66.0, 34.0)
		b.position = Vector2(nx, 408.0)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _nudge_frequency(d_val))
		add_child(b)
		_nudge_btns.append(b)
		nx += 72.0

	_confirm_btn = ThemeKit.make_button("听完记下频道 (Space/E)", 14, 248.0, 36.0)
	_confirm_btn.position = Vector2(570.0, 407.0)
	_confirm_btn.focus_mode = Control.FOCUS_NONE
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	add_child(_confirm_btn)


func _refresh_ui() -> void:
	if not _built:
		return
	var locked: bool = (_locked_idx >= 0)
	_confirm_btn.disabled = not locked
	if locked:
		var st: Dictionary = HometownState.RADIO_STATIONS[_locked_idx]
		var st_id: String = str(st.get("id", ""))
		_confirm_btn.text = "再次记下频道 (Space/E)" if _already_tuned.has(st_id) else "听完记下频道 (Space/E)"
	else:
		_confirm_btn.text = "请先对准清晰电台信号"


func _play_sfx(path: String, vol_db: float = -12.0, pitch: float = 1.0) -> void:
	if _sfx == null or not ResourceLoader.exists(path):
		return
	var res: Resource = load(path)
	if res is AudioStream:
		_sfx.stream = res as AudioStream
		_sfx.volume_db = vol_db
		_sfx.pitch_scale = pitch
		_sfx.play()


func _nudge_frequency(delta_mhz: float) -> void:
	_target_freq = -1.0
	_freq = clampf(snappedf(_freq + delta_mhz, 0.05), FREQ_MIN, FREQ_MAX)
	_play_sfx("res://audio/prologue/stone.wav", -18.0, 1.35 if delta_mhz > 0.0 else 1.15)
	_evaluate_signal()
	_refresh_ui()
	queue_redraw()


func _freq_from_dial_x(x_pos: float) -> float:
	var pad: float = 18.0
	var x0: float = DIAL_RECT.position.x + pad
	var x1: float = DIAL_RECT.end.x - pad
	var frac: float = clampf((x_pos - x0) / maxf(1.0, x1 - x0), 0.0, 1.0)
	return lerpf(FREQ_MIN, FREQ_MAX, frac)


func _badge_rect(idx: int, y_off: float = 0.0) -> Rect2:
	var gap: float = 10.0
	var total_w: float = 676.0
	var bw: float = (total_w - gap * 3.0) / 4.0
	var bx: float = 142.0 + float(idx) * (bw + gap)
	return Rect2(bx, 456.0 + y_off, bw, 46.0)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE:
				_consume_input()
				_on_close_pressed()
			elif kev.keycode == KEY_SPACE or kev.keycode == KEY_E:
				_consume_input()
				if _locked_idx >= 0:
					_on_confirm_pressed()
			elif kev.keycode == KEY_A or kev.keycode == KEY_LEFT:
				_consume_input()
				_target_freq = -1.0
				_freq = clampf(_freq - 0.12, FREQ_MIN, FREQ_MAX)
				_evaluate_signal()
				_refresh_ui()
			elif kev.keycode == KEY_D or kev.keycode == KEY_RIGHT:
				_consume_input()
				_target_freq = -1.0
				_freq = clampf(_freq + 0.12, FREQ_MIN, FREQ_MAX)
				_evaluate_signal()
				_refresh_ui()
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.button_index == MOUSE_BUTTON_LEFT:
			if mev.pressed:
				if DIAL_RECT.grow(8.0).has_point(mev.position):
					_consume_input()
					_dragging_dial = true
					_target_freq = -1.0
					_freq = _freq_from_dial_x(mev.position.x)
					_evaluate_signal()
					_refresh_ui()
					queue_redraw()
				else:
					for bi in HometownState.RADIO_STATIONS.size():
						if _badge_rect(bi, 0.0).has_point(mev.position):
							_consume_input()
							var st: Dictionary = HometownState.RADIO_STATIONS[bi]
							_target_freq = float(st.get("freq", 91.4))
							_play_sfx("res://audio/prologue/page.wav", -14.0, 1.1)
							break
			else:
				_dragging_dial = false
	elif event is InputEventMouseMotion:
		var mmv: InputEventMouseMotion = event as InputEventMouseMotion
		if _dragging_dial:
			_target_freq = -1.0
			_freq = _freq_from_dial_x(mmv.position.x)
			_evaluate_signal()
			_refresh_ui()
			queue_redraw()


func _consume_input() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	closed.emit()


func _on_confirm_pressed() -> void:
	if _locked_idx < 0 or _locked_idx >= HometownState.RADIO_STATIONS.size():
		return
	var st: Dictionary = HometownState.RADIO_STATIONS[_locked_idx]
	var st_id: String = str(st.get("id", ""))
	var st_name: String = str(st.get("name", ""))
	_play_sfx("res://audio/prologue/page.wav", -10.0, 1.08)
	finished.emit(st_id, st_name)


func _evaluate_signal() -> void:
	var best_idx: int = -1
	var best_dist: float = 999.0
	for i in HometownState.RADIO_STATIONS.size():
		var st: Dictionary = HometownState.RADIO_STATIONS[i]
		var st_f: float = float(st.get("freq", 91.4))
		var d: float = absf(_freq - st_f)
		if d < best_dist:
			best_dist = d
			best_idx = i

	if best_dist <= LOCK_TOLERANCE:
		_locked_idx = best_idx
		_lock_strength = clampf(1.0 - (best_dist / LOCK_TOLERANCE) * 0.28, 0.72, 1.0)
	else:
		_locked_idx = -1
		if best_dist <= 2.2:
			_lock_strength = clampf((1.0 - (best_dist - LOCK_TOLERANCE) / 1.6) * 0.58, 0.0, 0.58)
		else:
			_lock_strength = 0.0

	if _locked_idx >= 0 and _locked_idx != _prev_locked_idx:
		_lock_flash = 1.0
		_play_sfx("res://audio/prologue/page.wav", -13.0, 1.24)
	_prev_locked_idx = _locked_idx


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_open_t = minf(1.0, _open_t + delta * 5.8)
	if _lock_flash > 0.0:
		_lock_flash = maxf(0.0, _lock_flash - delta * 2.0)

	# 连续按键微调（A/D 或 左/右方向键）
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	if absf(dir) > 0.01:
		_target_freq = -1.0
		var tune_spd: float = 2.6 if _locked_idx >= 0 else 4.2
		_freq = clampf(_freq + dir * tune_spd * delta, FREQ_MIN, FREQ_MAX)
		_evaluate_signal()
		_refresh_ui()
	elif _target_freq >= FREQ_MIN:
		var diff: float = _target_freq - _freq
		if absf(diff) <= 0.04:
			_freq = _target_freq
			_target_freq = -1.0
		else:
			_freq += signf(diff) * minf(absf(diff), 9.5 * delta)
		_evaluate_signal()
		_refresh_ui()

	_knob_angle = ((_freq - FREQ_MIN) / (FREQ_MAX - FREQ_MIN)) * TAU * 2.2
	queue_redraw()


func _draw() -> void:
	var k: float = UiChrome.ease_out_cubic(_open_t)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.04, 0.05, 0.06, 0.80 * k))
	draw_circle(Vector2(480.0, 290.0), 390.0, Color(0.92, 0.65, 0.32, 0.08 * k))

	var y_off: float = (1.0 - k) * 10.0
	var card: Rect2 = Rect2(CARD_RECT.position.x, CARD_RECT.position.y + y_off, CARD_RECT.size.x, CARD_RECT.size.y)
	draw_rect(Rect2(card.position + Vector2(6.0, 8.0), card.size), Color(0.02, 0.03, 0.04, 0.58 * k))
	draw_rect(card, Color(UiChrome.INK_DEEP, 0.97 * k))
	draw_rect(Rect2(card.position.x + 2.0, card.position.y + 2.0, card.size.x - 4.0, 46.0), Color(UiChrome.INK_HEADER, 0.85 * k))
	draw_rect(card, Color(UiChrome.GOLD, 0.72 * k), false, 1.6)
	draw_rect(card.grow(-4.0), Color(UiChrome.GOLD_DIM, 0.28 * k), false, 1.0)
	UiChrome.draw_corner_flourishes(self, card, Color(UiChrome.GOLD_BRIGHT, 0.88 * k), 11.0, 1.8)

	if _font != null:
		UiChrome.draw_diamond(self, Vector2(card.position.x + 24.0, card.position.y + 26.0), 4.5, UiChrome.GOLD)
		draw_string(_font, Vector2(card.position.x + 38.0, card.position.y + 32.0), "街尾修理店 · 调老收音机频道", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiChrome.GOLD_BRIGHT)
		var tuned_cnt: int = _already_tuned.size()
		var stat: String = "FM %.1f MHz   ·   已收听 %d / %d 个频道" % [_freq, tuned_cnt, HometownState.RADIO_STATIONS.size()]
		draw_string(_font, Vector2(card.position.x + 322.0, card.position.y + 31.0), stat, HORIZONTAL_ALIGNMENT_LEFT, 280.0, 13, UiChrome.PAPER)

	_draw_wooden_radio(y_off)
	_draw_transcript_panel(y_off)
	_draw_station_badges(y_off)
	_draw_footer_hints(card)


func _draw_wooden_radio(y_off: float) -> void:
	var r: Rect2 = Rect2(RADIO_RECT.position.x, RADIO_RECT.position.y + y_off, RADIO_RECT.size.x, RADIO_RECT.size.y)
	# 胡桃木收音机机箱 + 质感木纹 + 铜角饰
	draw_rect(Rect2(r.position + Vector2(3.0, 5.0), r.size), Color(0.02, 0.02, 0.02, 0.50))
	draw_rect(r, Color("#4a3122"))
	for gi in 8:
		var gy: float = r.position.y + 12.0 + float(gi) * 23.0
		draw_line(Vector2(r.position.x + 4.0, gy), Vector2(r.end.x - 4.0, gy), Color("#382317", 0.45), 2.0)
	draw_rect(r, Color("#8a6443"), false, 2.2)
	draw_rect(r.grow(-5.0), Color("#b58f5e", 0.42), false, 1.0)

	# 左侧复古横栅扬声器布网
	var spk: Rect2 = Rect2(r.position.x + 18.0, r.position.y + 18.0, 140.0, r.size.y - 36.0)
	draw_rect(spk, Color("#241b15"))
	draw_rect(spk, Color("#a37f52"), false, 1.5)
	var spk_pulse: float = (0.5 + 0.5 * sin(_elapsed * 7.5)) * _lock_strength
	draw_circle(spk.get_center(), 38.0 + spk_pulse * 4.0, Color("#3a2b20", 0.55 + spk_pulse * 0.25))
	draw_circle(spk.get_center(), 18.0, Color("#1b130e", 0.85))
	var slat_y: float = spk.position.y + 10.0
	while slat_y < spk.end.y - 6.0:
		draw_line(Vector2(spk.position.x + 6.0, slat_y), Vector2(spk.end.x - 6.0, slat_y), Color("#94744c", 0.65), 2.0)
		slat_y += 10.0
	# 品牌小铭牌
	draw_rect(Rect2(spk.position.x + 34.0, spk.end.y - 26.0, 72.0, 15.0), Color("#b89258"))
	if _font != null:
		draw_string(_font, Vector2(spk.position.x + 34.0, spk.end.y - 14.5), "老镇 · 1988", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 10, UiChrome.INK_DEEP)

	# 右上：暖琥珀背光调谐玻璃窗 (88.0 ~ 108.0 MHz)
	var dial: Rect2 = Rect2(DIAL_RECT.position.x, DIAL_RECT.position.y + y_off, DIAL_RECT.size.x, DIAL_RECT.size.y)
	draw_rect(dial, Color("#291f14"))
	var glow_boost: float = 0.24 + 0.14 * _lock_strength
	draw_rect(dial.grow(-3.0), Color("#8c5e24", glow_boost))
	draw_rect(Rect2(dial.position.x + 3.0, dial.position.y + 3.0, dial.size.x - 6.0, 16.0), Color("#f5d18c", 0.14))
	draw_rect(dial, Color("#cfa768"), false, 1.6)

	var pad: float = 18.0
	var x0: float = dial.position.x + pad
	var x1: float = dial.end.x - pad
	var base_y: float = dial.position.y + 42.0
	draw_line(Vector2(x0, base_y), Vector2(x1, base_y), Color("#ebd099", 0.55), 1.2)

	# 频率刻度 (88..108)
	for mhz in range(88, 109):
		var frac: float = float(mhz - 88) / 20.0
		var tx: float = lerpf(x0, x1, frac)
		var major: bool = (mhz % 2 == 0)
		var tick_h: float = 11.0 if major else 6.0
		draw_line(Vector2(tx, base_y - tick_h), Vector2(tx, base_y), Color("#f2d59b", 0.85 if major else 0.45), 1.3 if major else 1.0)
		if major and _font != null:
			draw_string(_font, Vector2(tx - 14.0, base_y - 15.0), str(mhz), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 10, Color("#f2dcb1", 0.88))

	# 四个电台在刻度玻璃上的微弱金点标示
	for si in HometownState.RADIO_STATIONS.size():
		var st: Dictionary = HometownState.RADIO_STATIONS[si]
		var st_f: float = float(st.get("freq", 91.4))
		var st_id: String = str(st.get("id", ""))
		var sf_x: float = lerpf(x0, x1, (st_f - FREQ_MIN) / (FREQ_MAX - FREQ_MIN))
		var tuned: bool = _already_tuned.has(st_id)
		var is_cur: bool = (si == _locked_idx)
		var dot_col: Color = UiChrome.GOLD_BRIGHT if is_cur else (ThemeKit.GREEN if tuned else Color("#d4ad70", 0.50))
		draw_circle(Vector2(sf_x, base_y + 11.0), 4.0 if is_cur else 2.8, dot_col)

	# 鲜明红铜指示指针
	var needle_frac: float = clampf((_freq - FREQ_MIN) / (FREQ_MAX - FREQ_MIN), 0.0, 1.0)
	var nx: float = lerpf(x0, x1, needle_frac)
	draw_line(Vector2(nx + 1.5, dial.position.y + 4.0), Vector2(nx + 1.5, dial.end.y - 4.0), Color(0.05, 0.02, 0.01, 0.55), 3.0)
	draw_line(Vector2(nx, dial.position.y + 4.0), Vector2(nx, dial.end.y - 4.0), Color("#df533f"), 2.4)
	draw_colored_polygon(PackedVector2Array([
		Vector2(nx - 5.0, dial.position.y + 2.0),
		Vector2(nx + 5.0, dial.position.y + 2.0),
		Vector2(nx, dial.position.y + 10.0),
	]), Color("#f26b55"))

	if _lock_flash > 0.02:
		draw_rect(dial.grow(2.0), Color(UiChrome.GOLD_BRIGHT, _lock_flash * 0.55), false, 2.0)

	# 右下左：实时示波器波形 + 信号强度条
	var sc: Rect2 = Rect2(SCOPE_RECT.position.x, SCOPE_RECT.position.y + y_off, SCOPE_RECT.size.x, SCOPE_RECT.size.y)
	draw_rect(sc, Color("#121d1c"))
	draw_line(Vector2(sc.position.x + 4.0, sc.get_center().y), Vector2(sc.end.x - 4.0, sc.get_center().y), Color("#2a4742", 0.55), 1.0)
	draw_rect(sc, Color("#7d6a4c"), false, 1.4)

	var wave_pts: PackedVector2Array = PackedVector2Array()
	var wave_w: float = sc.size.x - 74.0
	var wave_x0: float = sc.position.x + 10.0
	var wave_cy: float = sc.get_center().y
	var segs: int = 56
	for wi in segs + 1:
		var u: float = float(wi) / float(segs)
		var wx: float = wave_x0 + u * wave_w
		var env: float = sin(u * PI)
		var clean_y: float = (sin(u * TAU * 3.0 - _elapsed * 6.5) * 16.0 + sin(u * TAU * 6.0 - _elapsed * 10.0) * 5.0) * env
		var noise_seed: float = sin(float(wi) * 19.7 + _elapsed * 42.0) * cos(float(wi) * 7.3 - _elapsed * 29.0)
		var static_y: float = noise_seed * 20.0
		var wy: float = wave_cy + lerpf(static_y, clean_y, _lock_strength)
		wave_pts.append(Vector2(wx, wy))
	var wave_col: Color = Color("#7ca89d").lerp(UiChrome.GOLD_BRIGHT, _lock_strength)
	draw_polyline(wave_pts, wave_col, 2.0, true)

	# 示波器右侧 5 格信号强度条 + 锁定指示灯
	var bars_x0: float = sc.end.x - 56.0
	var bars_base: float = sc.end.y - 12.0
	var lit_bars: int = int(round(_lock_strength * 5.0))
	if _locked_idx >= 0:
		lit_bars = 5
	for bi in 5:
		var bh: float = 8.0 + float(bi) * 6.0
		var bx: float = bars_x0 + float(bi) * 9.0
		var active: bool = bi < lit_bars
		var bcol: Color = UiChrome.GOLD_BRIGHT if (active and _locked_idx >= 0) else (UiChrome.SAGE if active else Color("#243635"))
		draw_rect(Rect2(bx, bars_base - bh, 6.0, bh), bcol)

	var led_pt: Vector2 = Vector2(sc.end.x - 30.0, sc.position.y + 14.0)
	var led_on: bool = (_locked_idx >= 0)
	if led_on:
		draw_circle(led_pt, 8.0, Color(UiChrome.GOLD_BRIGHT, 0.25))
	draw_circle(led_pt, 4.2, UiChrome.GOLD_BRIGHT if led_on else Color("#3c3329"))
	if _font != null:
		draw_string(_font, Vector2(sc.position.x + 10.0, sc.position.y + 15.0), "LOCKED · 清晰信号" if led_on else "STATIC · 搜台电流", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiChrome.GOLD_BRIGHT if led_on else UiChrome.PAPER_DIM)

	# 右下右：频率数字窗 + 旋转黄铜调频旋钮
	var freq_box: Rect2 = Rect2(sc.end.x + 12.0, sc.position.y, 92.0, 78.0)
	draw_rect(freq_box, Color("#1c1712"))
	draw_rect(freq_box, Color("#8f6f44"), false, 1.3)
	if _font != null:
		draw_string(_font, Vector2(freq_box.position.x, freq_box.position.y + 22.0), "FM 频段", HORIZONTAL_ALIGNMENT_CENTER, freq_box.size.x, 11, UiChrome.GOLD_DIM)
		draw_string(_font, Vector2(freq_box.position.x, freq_box.position.y + 49.0), "%.1f" % _freq, HORIZONTAL_ALIGNMENT_CENTER, freq_box.size.x, 22, UiChrome.GOLD_BRIGHT if led_on else UiChrome.PAPER)
		draw_string(_font, Vector2(freq_box.position.x, freq_box.position.y + 68.0), "MHz", HORIZONTAL_ALIGNMENT_CENTER, freq_box.size.x, 11, UiChrome.PAPER_DIM)

	var knob_c: Vector2 = Vector2(freq_box.end.x + 48.0, sc.get_center().y)
	draw_circle(knob_c + Vector2(2.0, 3.0), 31.0, Color(0.03, 0.02, 0.01, 0.55))
	draw_circle(knob_c, 30.0, Color("#6e5334"))
	draw_arc(knob_c, 30.0, 0.0, TAU, 32, Color("#cfa768"), 2.0)
	draw_circle(knob_c, 22.0, Color("#36271a"))
	draw_arc(knob_c, 22.0, 0.0, TAU, 24, Color("#a37f4b"), 1.2)
	var notch: Vector2 = knob_c + Vector2(cos(_knob_angle) * 14.0, sin(_knob_angle) * 14.0)
	draw_circle(notch, 3.8, UiChrome.GOLD_BRIGHT)


func _draw_transcript_panel(y_off: float) -> void:
	var tr: Rect2 = Rect2(TRANSCRIPT_RECT.position.x, TRANSCRIPT_RECT.position.y + y_off, TRANSCRIPT_RECT.size.x, TRANSCRIPT_RECT.size.y)
	var locked: bool = (_locked_idx >= 0)
	draw_rect(tr, Color("#1b252a", 0.94))
	draw_rect(tr, UiChrome.GOLD if locked else Color(UiChrome.GOLD_DIM, 0.55), false, 1.3)
	if _font == null:
		return

	var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	if locked:
		var st: Dictionary = HometownState.RADIO_STATIONS[_locked_idx]
		var tag: String = str(st.get("tag", ""))
		var st_name: String = str(st.get("name", ""))
		var lines_var: Variant = st.get("lines", [])
		var full_txt: String = ""
		if lines_var is Array:
			var arr: Array = lines_var as Array
			for li in arr.size():
				if li > 0:
					full_txt += "\n"
				full_txt += str(arr[li])
		UiChrome.draw_diamond(self, Vector2(tr.position.x + 16.0, tr.position.y + 18.0), 3.6, UiChrome.GOLD_BRIGHT)
		draw_string(_font, Vector2(tr.position.x + 28.0, tr.position.y + 23.0), "%s · %s" % [tag, st_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiChrome.GOLD_BRIGHT)
		draw_multiline_string(_font, Vector2(tr.position.x + 20.0, tr.position.y + 46.0), full_txt, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 40.0, 13, 3, UiChrome.PAPER, wrap_flags)
	else:
		var hint_msg: String = "……沙沙……隐约飘来一点人声，再慢慢微调旋钮……" if _lock_strength > 0.15 else "……沙沙……旧木壳里只有轻轻的电流声，试着按 A/D 或拖动调频玻璃窗寻台……"
		draw_string(_font, Vector2(tr.position.x + 20.0, tr.position.y + 24.0), "未锁定频道", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiChrome.PAPER_DIM)
		draw_multiline_string(_font, Vector2(tr.position.x + 20.0, tr.position.y + 52.0), hint_msg, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 40.0, 14, 2, Color(UiChrome.PAPER_DIM, 0.86), wrap_flags)


func _draw_station_badges(y_off: float) -> void:
	if _font == null:
		return
	for i in HometownState.RADIO_STATIONS.size():
		var st: Dictionary = HometownState.RADIO_STATIONS[i]
		var st_id: String = str(st.get("id", ""))
		var st_f: float = float(st.get("freq", 91.4))
		var st_name: String = str(st.get("name", ""))
		var tuned: bool = _already_tuned.has(st_id)
		var locked_here: bool = (i == _locked_idx)
		var br: Rect2 = _badge_rect(i, y_off)

		var bg: Color = Color(UiChrome.GOLD, 0.22) if locked_here else (Color("#233730", 0.90) if tuned else Color("#1b2429", 0.88))
		var bd: Color = UiChrome.GOLD_BRIGHT if locked_here else (ThemeKit.GREEN if tuned else Color(UiChrome.GOLD_DIM, 0.45))
		draw_rect(br, bg)
		draw_rect(br, bd, false, 1.3 if locked_here else 1.0)

		var status: String = "● 收听中" if locked_here else ("✓ 已记下" if tuned else "点击拨至")
		var status_col: Color = UiChrome.GOLD_BRIGHT if locked_here else (ThemeKit.GREEN if tuned else UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(br.position.x + 8.0, br.position.y + 17.0), "FM %.1f" % st_f, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.GOLD)
		draw_string(_font, Vector2(br.position.x, br.position.y + 17.0), status, HORIZONTAL_ALIGNMENT_RIGHT, br.size.x - 8.0, 10, status_col)
		draw_string(_font, Vector2(br.position.x + 8.0, br.position.y + 36.0), st_name, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 16.0, 12, UiChrome.PAPER if (locked_here or tuned) else UiChrome.PAPER_DIM)


func _draw_footer_hints(card: Rect2) -> void:
	if _font == null:
		return
	var hx: float = card.position.x + 24.0
	var hy: float = card.end.y - 24.0
	var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "A / D", 10, true)
	hx += w1 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "或拖动玻璃窗调频", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
	hx += 116.0
	var w2: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Space / E", 10, _locked_idx >= 0)
	hx += w2 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "记下当前频道", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
	hx += 96.0
	var w3: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Esc", 10, false)
	hx += w3 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "放回工作台", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
