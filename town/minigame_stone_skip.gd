extends Control

## 镇东河岸 · 打水漂（100% 程序化 2D 日常小游戏）
## 3 枚扁平河石一轮：把握黄金水切角区间抛出，观看石片弹跳抛物线、水波同心涟漪与飞溅水花。

signal finished(bounces: int)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const CARD_RECT: Rect2 = Rect2(120.0, 58.0, 720.0, 484.0)
const RIVER_RECT: Rect2 = Rect2(146.0, 122.0, 668.0, 224.0)
const BAR_RECT: Rect2 = Rect2(166.0, 368.0, 628.0, 32.0)
const MAX_PEBBLES: int = 3

const PHASE_AIM: int = 0
const PHASE_FLYING: int = 1
const PHASE_SETTLE: int = 2
const PHASE_SUMMARY: int = 3

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _built: bool = false

var _best_record: int = 0
var _round_best: int = 0
var _pebble_index: int = 0
var _pebble_scores: Array[int] = []
var _phase: int = PHASE_AIM

var _elapsed: float = 0.0
var _open_t: float = 0.0
var _cursor_phase: float = 0.0
var _cursor_pos: float = 0.5
var _locked_pos: float = 0.5
var _lock_flash: float = 0.0
var _feedback_text: String = "在金色水切角区间按下空格或点击抛出石片"
var _feedback_color: Color = UiChrome.PAPER

# 当前石片飞行状态
var _planned_bounces: int = 0
var _current_hop: int = 0
var _hop_t: float = 0.0
var _hop_duration: float = 0.34
var _hop_start: Vector2 = Vector2.ZERO
var _hop_end: Vector2 = Vector2.ZERO
var _hop_height: float = 30.0
var _pebble_pos: Vector2 = Vector2.ZERO
var _pebble_visible: bool = false
var _pebble_spin: float = 0.0
var _settle_timer: float = 0.0

# 动态水面粒子
var _ripples: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _glints: Array[Dictionary] = []

# UI 按钮
var _close_btn: Button = null
var _throw_btn: Button = null
var _stop_btn: Button = null
var _retry_btn: Button = null
var _finish_btn: Button = null


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(960.0, 600.0)
	custom_minimum_size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = ThemeKit.font()

	_sfx = AudioStreamPlayer.new()
	_sfx.volume_db = -10.0
	add_child(_sfx)

	_init_glints()
	_build_ui()
	_built = true
	_refresh_ui()
	queue_redraw()


func setup(best_record: int = 0) -> void:
	_best_record = maxi(0, best_record)
	_start_new_round()


func complete_for_test(bounces: int = 6) -> void:
	var clamped: int = maxi(0, bounces)
	_round_best = clamped
	if clamped > _best_record:
		_best_record = clamped
	_pebble_index = MAX_PEBBLES
	_pebble_scores = [clamped]
	_phase = PHASE_SUMMARY
	_pebble_visible = false
	_feedback_text = _summary_comment(_round_best)
	_feedback_color = UiChrome.GOLD_BRIGHT
	if _built:
		_refresh_ui()
	queue_redraw()
	finished.emit(clamped)


func _start_new_round() -> void:
	_round_best = 0
	_pebble_index = 0
	_pebble_scores.clear()
	_phase = PHASE_AIM
	_cursor_phase = randf_range(0.0, TAU)
	_cursor_pos = 0.5
	_lock_flash = 0.0
	_pebble_visible = false
	_ripples.clear()
	_splashes.clear()
	_popups.clear()
	_feedback_text = "河面正好无风：在金色区间按下空格或点击，让石片贴水掠出去"
	_feedback_color = UiChrome.PAPER
	if _built:
		_refresh_ui()
	queue_redraw()


func _init_glints() -> void:
	_glints.clear()
	for i in 28:
		var gx: float = RIVER_RECT.position.x + 28.0 + fmod(float(i) * 97.3, RIVER_RECT.size.x - 56.0)
		var gy: float = RIVER_RECT.position.y + 84.0 + fmod(float(i) * 43.7, RIVER_RECT.size.y - 98.0)
		var gw: float = 10.0 + fmod(float(i) * 7.1, 18.0)
		var ph: float = float(i) * 0.85
		_glints.append({"x": gx, "y": gy, "w": gw, "phase": ph})


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("返回 (Esc)", 13, 98.0, 30.0)
	_close_btn.position = Vector2(CARD_RECT.end.x - 116.0, CARD_RECT.position.y + 13.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_throw_btn = ThemeKit.make_button("抛出石片 (Space)", 15, 196.0, 38.0)
	_throw_btn.position = Vector2(284.0, 466.0)
	_throw_btn.focus_mode = Control.FOCUS_NONE
	_throw_btn.pressed.connect(_on_throw_pressed)
	add_child(_throw_btn)

	_stop_btn = ThemeKit.make_button("收手回去", 14, 136.0, 38.0)
	_stop_btn.position = Vector2(506.0, 466.0)
	_stop_btn.focus_mode = Control.FOCUS_NONE
	_stop_btn.pressed.connect(_on_stop_pressed)
	add_child(_stop_btn)

	_retry_btn = ThemeKit.make_button("再来一局", 14, 156.0, 38.0)
	_retry_btn.position = Vector2(284.0, 466.0)
	_retry_btn.focus_mode = Control.FOCUS_NONE
	_retry_btn.pressed.connect(_on_retry_pressed)
	add_child(_retry_btn)

	_finish_btn = ThemeKit.make_button("带着余波回去", 15, 196.0, 38.0)
	_finish_btn.position = Vector2(468.0, 466.0)
	_finish_btn.focus_mode = Control.FOCUS_NONE
	_finish_btn.pressed.connect(_on_finish_pressed)
	add_child(_finish_btn)


func _refresh_ui() -> void:
	if not _built:
		return
	var in_summary: bool = (_phase == PHASE_SUMMARY)
	_throw_btn.visible = not in_summary
	_throw_btn.disabled = (_phase != PHASE_AIM)
	_stop_btn.visible = not in_summary
	_retry_btn.visible = in_summary
	_finish_btn.visible = in_summary


func _play_sfx(path: String, vol_db: float = -10.0, pitch: float = 1.0) -> void:
	if _sfx == null or not ResourceLoader.exists(path):
		return
	var res: Resource = load(path)
	if res is AudioStream:
		_sfx.stream = res as AudioStream
		_sfx.volume_db = vol_db
		_sfx.pitch_scale = pitch
		_sfx.play()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE:
				_consume_input()
				_on_close_pressed()
			elif kev.keycode == KEY_SPACE:
				_consume_input()
				if _phase == PHASE_AIM:
					_on_throw_pressed()
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT:
			if _phase == PHASE_AIM:
				if RIVER_RECT.has_point(mev.position) or BAR_RECT.grow(10.0).has_point(mev.position):
					_consume_input()
					_on_throw_pressed()


func _consume_input() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	closed.emit()


func _on_retry_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -14.0, 1.05)
	_start_new_round()


func _on_stop_pressed() -> void:
	_phase = PHASE_SUMMARY
	_pebble_visible = false
	_feedback_text = _summary_comment(_round_best)
	_feedback_color = UiChrome.GOLD_BRIGHT
	_refresh_ui()
	queue_redraw()


func _on_finish_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -14.0, 1.0)
	finished.emit(_round_best)


func _on_throw_pressed() -> void:
	if _phase != PHASE_AIM:
		return
	_locked_pos = _cursor_pos
	_lock_flash = 1.0
	var dist: float = absf(_locked_pos - 0.5)
	var bounces: int = 1
	if dist <= 0.032:
		bounces = 9
		_feedback_text = "绝佳水切角！石片贴着夕照连掠九跳！"
		_feedback_color = UiChrome.GOLD_BRIGHT
	elif dist <= 0.068:
		bounces = 8
		_feedback_text = "手腕极稳！水花串成了一道亮银弧线！"
		_feedback_color = UiChrome.GOLD_BRIGHT
	elif dist <= 0.105:
		bounces = 7
		_feedback_text = "好角度！石片擦着水面轻盈滑飞！"
		_feedback_color = UiChrome.GOLD
	elif dist <= 0.145:
		bounces = 6
		_feedback_text = "干脆利落！一连跳出六圈清波！"
		_feedback_color = UiChrome.GOLD
	elif dist <= 0.205:
		bounces = 5
		_feedback_text = "力道挺顺手，石片稳稳连跳五下！"
		_feedback_color = UiChrome.SAGE
	elif dist <= 0.265:
		bounces = 4
		_feedback_text = "贴水不错，轻快点出四道水纹。"
		_feedback_color = UiChrome.SAGE
	elif dist <= 0.335:
		bounces = 3
		_feedback_text = "还行，跃过三圈涟漪。"
		_feedback_color = UiChrome.PAPER
	elif dist <= 0.415:
		bounces = 2
		_feedback_text = "抛得稍高了些，点了两下就往下沉。"
		_feedback_color = UiChrome.PAPER_DIM
	else:
		bounces = 1
		_feedback_text = "入水太急，“扑通”只溅起一朵水花。"
		_feedback_color = UiChrome.PAPER_DIM

	_planned_bounces = bounces
	_current_hop = 0
	_phase = PHASE_FLYING
	_pebble_visible = true
	_pebble_spin = 0.0
	_setup_hop(0)
	_play_sfx("res://audio/prologue/stone.wav", -12.0, 0.96)
	_refresh_ui()
	queue_redraw()


func _setup_hop(hop_idx: int) -> void:
	_current_hop = hop_idx
	_hop_t = 0.0
	var bank_y: float = RIVER_RECT.position.y + 136.0
	var water_base_y: float = RIVER_RECT.position.y + 156.0
	var max_span_x: float = RIVER_RECT.size.x - 118.0
	var step_scale: float = max_span_x / float(maxi(4, _planned_bounces + 1))

	if hop_idx == 0:
		_hop_start = Vector2(RIVER_RECT.position.x + 56.0, RIVER_RECT.position.y + 120.0)
		var first_dx: float = clampf(step_scale * 1.38, 72.0, 168.0)
		_hop_end = Vector2(_hop_start.x + first_dx, water_base_y + 6.0)
		_hop_height = 24.0
		_hop_duration = 0.30
	else:
		_hop_start = _hop_end
		var decay: float = pow(0.84, float(hop_idx))
		var dx: float = clampf(step_scale * (1.16 * decay), 32.0, 118.0)
		var target_x: float = minf(RIVER_RECT.end.x - 28.0, _hop_start.x + dx)
		var target_y: float = water_base_y + sin(float(hop_idx) * 0.75) * 8.0 - float(hop_idx) * 2.2
		_hop_end = Vector2(target_x, clampf(target_y, RIVER_RECT.position.y + 108.0, RIVER_RECT.end.y - 24.0))
		_hop_height = clampf(30.0 * decay, 8.0, 30.0)
		_hop_duration = clampf(0.28 * pow(0.90, float(hop_idx)), 0.14, 0.28)
	_pebble_pos = _hop_start


func _spawn_impact(pt: Vector2, bounce_num: int, is_sink: bool) -> void:
	var ring_count: int = 3 if is_sink else 2
	for r_i in ring_count:
		var max_r: float = (42.0 if is_sink else 28.0) + float(r_i) * 14.0
		_ripples.append({
			"x": pt.x,
			"y": pt.y,
			"r": 3.0 + float(r_i) * 4.0,
			"max_r": max_r,
			"alpha": 0.82 - float(r_i) * 0.18,
			"speed": 42.0 + float(r_i) * 10.0,
		})

	var drop_count: int = 12 if is_sink else 7
	for d_i in drop_count:
		var ang: float = randf_range(-PI * 0.85, -PI * 0.15)
		var spd: float = randf_range(42.0, 115.0 if is_sink else 84.0)
		_splashes.append({
			"x": pt.x + randf_range(-4.0, 4.0),
			"y": pt.y,
			"vx": cos(ang) * spd + (18.0 if not is_sink else 0.0),
			"vy": sin(ang) * spd,
			"life": 0.0,
			"max_life": randf_range(0.32, 0.56),
			"size": randf_range(1.6, 3.1),
		})

	if not is_sink:
		var lbl: String = "%d!" % bounce_num if bounce_num >= 6 else "%d" % bounce_num
		var col: Color = UiChrome.GOLD_BRIGHT if bounce_num >= 6 else UiChrome.PAPER
		_popups.append({
			"x": pt.x,
			"y": pt.y - 14.0,
			"text": lbl,
			"color": col,
			"life": 0.0,
			"max_life": 0.95,
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_open_t = minf(1.0, _open_t + delta * 5.8)
	if _lock_flash > 0.0:
		_lock_flash = maxf(0.0, _lock_flash - delta * 2.2)

	if _phase == PHASE_AIM:
		var speed_mult: float = 2.65 + float(_pebble_index) * 0.25
		_cursor_phase += delta * speed_mult
		_cursor_pos = 0.5 + 0.46 * sin(_cursor_phase)
	elif _phase == PHASE_FLYING:
		_hop_t += delta / maxf(0.05, _hop_duration)
		_pebble_spin += delta * 15.0
		var u: float = clampf(_hop_t, 0.0, 1.0)
		var base_pt: Vector2 = _hop_start.lerp(_hop_end, u)
		var arc_y: float = 4.0 * u * (1.0 - u) * _hop_height
		_pebble_pos = Vector2(base_pt.x, base_pt.y - arc_y)

		if _hop_t >= 1.0:
			var impact_num: int = _current_hop + 1
			var is_final_sink: bool = (impact_num > _planned_bounces)
			if is_final_sink:
				_spawn_impact(_hop_end, impact_num, true)
				_play_sfx("res://audio/act3/water_rinse.wav", -12.0, 1.15)
				_pebble_visible = false
				_record_pebble_result(_planned_bounces)
			else:
				_spawn_impact(_hop_end, impact_num, false)
				var pitch: float = clampf(0.95 + float(impact_num) * 0.075, 0.95, 1.65)
				_play_sfx("res://audio/prologue/stone.wav", -11.0, pitch)
				_setup_hop(_current_hop + 1)
	elif _phase == PHASE_SETTLE:
		_settle_timer -= delta
		if _settle_timer <= 0.0:
			if _pebble_index >= MAX_PEBBLES:
				_phase = PHASE_SUMMARY
				_feedback_text = _summary_comment(_round_best)
				_feedback_color = UiChrome.GOLD_BRIGHT
			else:
				_phase = PHASE_AIM
				_feedback_text = "拿起第 %d 枚河石：看准金色区间再次抛出" % (_pebble_index + 1)
				_feedback_color = UiChrome.PAPER
			_refresh_ui()

	_update_particles(delta)
	queue_redraw()


func _record_pebble_result(bounces: int) -> void:
	_pebble_scores.append(bounces)
	_pebble_index += 1
	if bounces > _round_best:
		_round_best = bounces
	if bounces > _best_record:
		_best_record = bounces
	_phase = PHASE_SETTLE
	_settle_timer = 0.72
	_refresh_ui()


func _update_particles(delta: float) -> void:
	var next_ripples: Array[Dictionary] = []
	for item in _ripples:
		var r: float = float(item.get("r", 0.0)) + float(item.get("speed", 40.0)) * delta
		var max_r: float = float(item.get("max_r", 30.0))
		if r < max_r:
			var frac: float = 1.0 - r / maxf(1.0, max_r)
			item["r"] = r
			item["alpha"] = clampf(frac * 0.85, 0.0, 0.85)
			next_ripples.append(item)
	_ripples = next_ripples

	var next_splashes: Array[Dictionary] = []
	for sp in _splashes:
		var life: float = float(sp.get("life", 0.0)) + delta
		var max_l: float = float(sp.get("max_life", 0.4))
		if life < max_l:
			var vx: float = float(sp.get("vx", 0.0))
			var vy: float = float(sp.get("vy", 0.0)) + 260.0 * delta
			sp["x"] = float(sp.get("x", 0.0)) + vx * delta
			sp["y"] = float(sp.get("y", 0.0)) + vy * delta
			sp["vy"] = vy
			sp["life"] = life
			next_splashes.append(sp)
	_splashes = next_splashes

	var next_popups: Array[Dictionary] = []
	for pop in _popups:
		var life: float = float(pop.get("life", 0.0)) + delta
		var max_l: float = float(pop.get("max_life", 0.9))
		if life < max_l:
			pop["y"] = float(pop.get("y", 0.0)) - 22.0 * delta
			pop["life"] = life
			next_popups.append(pop)
	_popups = next_popups


func _summary_comment(best_bounces: int) -> String:
	if best_bounces >= 6:
		return "一连串轻快水花一直掠到桥影边——连岸边芦苇都像替你轻轻拍了拍手。"
	if best_bounces >= 3:
		return "石片贴着夕照连跳几下，像小时候放学路过老桥，什么也不用急着赶。"
	if best_bounces >= 1:
		return "石片沉得快了些，倒也把水面敲开了几圈晃悠悠的银边。"
	return "还没来得及让石片贴水，河风先替你把皱着的眉吹松了些。"


func _draw() -> void:
	var k: float = UiChrome.ease_out_cubic(_open_t)
	# 全屏暖暗角遮罩
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.04, 0.05, 0.06, 0.78 * k))
	draw_circle(Vector2(480.0, 300.0), 380.0, Color(0.85, 0.68, 0.42, 0.06 * k))

	# 主框架卡片
	var y_off: float = (1.0 - k) * 10.0
	var card: Rect2 = Rect2(CARD_RECT.position.x, CARD_RECT.position.y + y_off, CARD_RECT.size.x, CARD_RECT.size.y)
	draw_rect(Rect2(card.position + Vector2(6.0, 8.0), card.size), Color(0.02, 0.03, 0.04, 0.56 * k))
	draw_rect(card, Color(UiChrome.INK_DEEP, 0.97 * k))
	draw_rect(Rect2(card.position.x + 2.0, card.position.y + 2.0, card.size.x - 4.0, 48.0), Color(UiChrome.INK_HEADER, 0.84 * k))
	draw_rect(card, Color(UiChrome.GOLD, 0.72 * k), false, 1.6)
	draw_rect(card.grow(-4.0), Color(UiChrome.GOLD_DIM, 0.28 * k), false, 1.0)
	UiChrome.draw_corner_flourishes(self, card, Color(UiChrome.GOLD_BRIGHT, 0.88 * k), 11.0, 1.8)

	if _font != null:
		UiChrome.draw_diamond(self, Vector2(card.position.x + 24.0, card.position.y + 27.0), 4.5, UiChrome.GOLD)
		draw_string(_font, Vector2(card.position.x + 38.0, card.position.y + 33.0), "镇东河岸 · 打水漂", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiChrome.GOLD_BRIGHT)
		var pebble_shown: int = mini(_pebble_index + (0 if _phase == PHASE_SUMMARY else 1), MAX_PEBBLES)
		var stat_txt: String = "石片 %d/%d   ·   本轮最佳 %d 跳   ·   最高纪录 %d 跳" % [pebble_shown, MAX_PEBBLES, _round_best, _best_record]
		draw_string(_font, Vector2(card.position.x + 240.0, card.position.y + 32.0), stat_txt, HORIZONTAL_ALIGNMENT_LEFT, 360.0, 13, UiChrome.PAPER_DIM)

	_draw_river_scene(y_off)
	_draw_timing_bar(y_off)
	_draw_pebble_dots_and_feedback(y_off)
	_draw_footer_hints(card)


func _draw_river_scene(y_off: float) -> void:
	var r: Rect2 = Rect2(RIVER_RECT.position.x, RIVER_RECT.position.y + y_off, RIVER_RECT.size.x, RIVER_RECT.size.y)
	var horizon_y: float = r.position.y + 82.0

	# 夕照天空分层渐变
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 34.0), Color("#364e5b"))
	draw_rect(Rect2(r.position.x, r.position.y + 34.0, r.size.x, 26.0), Color("#6d6d68"))
	draw_rect(Rect2(r.position.x, r.position.y + 60.0, r.size.x, 24.0), Color("#c49768"))

	# 夕阳与暖晕
	var sun_pos: Vector2 = Vector2(r.end.x - 146.0, horizon_y - 18.0)
	draw_circle(sun_pos, 42.0, Color(0.97, 0.80, 0.50, 0.14))
	draw_circle(sun_pos, 24.0, Color(0.98, 0.84, 0.56, 0.28))
	draw_circle(sun_pos, 13.0, Color("#f7dda4"))

	# 远山与镇东老石桥剪影
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x, horizon_y),
		Vector2(r.position.x + 120.0, horizon_y - 20.0),
		Vector2(r.position.x + 260.0, horizon_y - 8.0),
		Vector2(r.position.x + 410.0, horizon_y - 24.0),
		Vector2(r.end.x, horizon_y - 10.0),
		Vector2(r.end.x, horizon_y),
	]), Color("#3c4b4f"))

	# 拱桥远影
	var bx0: float = r.end.x - 248.0
	var bx1: float = r.end.x - 36.0
	draw_rect(Rect2(bx0, horizon_y - 14.0, bx1 - bx0, 6.0), Color("#2c383c"))
	draw_rect(Rect2(bx0 + 18.0, horizon_y - 8.0, 12.0, 10.0), Color("#2c383c"))
	draw_rect(Rect2(bx0 + 100.0, horizon_y - 8.0, 14.0, 10.0), Color("#2c383c"))
	draw_rect(Rect2(bx1 - 30.0, horizon_y - 8.0, 12.0, 10.0), Color("#2c383c"))
	draw_arc(Vector2(bx0 + 64.0, horizon_y + 2.0), 34.0, PI, TAU, 18, Color("#2c383c"), 4.0)
	draw_arc(Vector2(bx0 + 148.0, horizon_y + 2.0), 34.0, PI, TAU, 18, Color("#2c383c"), 4.0)

	# 河水分层（远浅金、中青碧、近深墨蓝）
	var water_h: float = r.end.y - horizon_y
	draw_rect(Rect2(r.position.x, horizon_y, r.size.x, water_h), Color("#26444e"))
	draw_rect(Rect2(r.position.x, horizon_y, r.size.x, 32.0), Color(0.76, 0.58, 0.36, 0.30))
	draw_rect(Rect2(r.position.x, horizon_y + 32.0, r.size.x, 54.0), Color("#2f5560"))
	draw_rect(Rect2(r.position.x, horizon_y + 86.0, r.size.x, water_h - 86.0), Color("#1e363f"))

	# 水面流动金光波纹
	for gl in _glints:
		var gx: float = float(gl.get("x", 0.0)) + sin(_elapsed * 1.4 + float(gl.get("phase", 0.0))) * 7.0
		var gy: float = float(gl.get("y", 0.0)) + y_off
		var gw: float = float(gl.get("w", 12.0))
		var pulse: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_elapsed * 2.8 + float(gl.get("phase", 0.0))))
		var sun_prox: float = clampf(1.0 - absf(gx - sun_pos.x) / 240.0, 0.15, 1.0)
		var gcol: Color = Color("#f6d99a", pulse * sun_prox)
		draw_line(Vector2(gx - gw * 0.5, gy), Vector2(gx + gw * 0.5, gy), gcol, 1.6)

	# 左侧近岸石阶与摇曳芦苇
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x, r.end.y),
		Vector2(r.position.x, horizon_y + 42.0),
		Vector2(r.position.x + 62.0, horizon_y + 56.0),
		Vector2(r.position.x + 92.0, r.end.y),
	]), Color("#4d473d"))
	draw_line(Vector2(r.position.x, horizon_y + 42.0), Vector2(r.position.x + 62.0, horizon_y + 56.0), Color("#7d7261"), 2.0)

	for reed_i in 5:
		var rx: float = r.position.x + 12.0 + float(reed_i) * 11.0
		var ry: float = r.end.y - 6.0
		var sway: float = sin(_elapsed * 2.3 + float(reed_i) * 0.9) * 5.0
		var top_pt: Vector2 = Vector2(rx + sway + 4.0, ry - 48.0 - float(reed_i % 3) * 10.0)
		draw_line(Vector2(rx, ry), top_pt, Color("#5f7356"), 1.8)
		draw_line(top_pt, top_pt + Vector2(sway * 0.4 + 3.0, -9.0), Color("#c6a97c"), 3.2)

	# 瞄准态待抛扁石与微倾角度线
	if _phase == PHASE_AIM:
		var hand_pt: Vector2 = Vector2(r.position.x + 56.0, horizon_y + 38.0)
		var aim_deg: float = (_cursor_pos - 0.5) * 0.55
		draw_line(hand_pt, hand_pt + Vector2(cos(aim_deg) * 54.0, sin(aim_deg) * 32.0), Color(UiChrome.GOLD, 0.45), 1.4)
		draw_set_transform(hand_pt, aim_deg, Vector2(1.0, 0.48))
		draw_circle(Vector2.ZERO, 9.5, Color("#9ca4a8"))
		draw_circle(Vector2(-1.5, -2.0), 4.5, Color("#cfd6d9"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 展开的同心椭圆形水波涟漪
	for rip in _ripples:
		var rx: float = float(rip.get("x", 0.0))
		var ry: float = float(rip.get("y", 0.0)) + y_off
		var rad: float = float(rip.get("r", 8.0))
		var alpha: float = float(rip.get("alpha", 0.5))
		draw_set_transform(Vector2(rx, ry), 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 28, Color("#e7f2ef", alpha), 1.6)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 飞行中的扁石与水面投影
	if _pebble_visible:
		var u: float = clampf(_hop_t, 0.0, 1.0)
		var shadow_pt: Vector2 = _hop_start.lerp(_hop_end, u) + Vector2(0.0, y_off)
		draw_set_transform(shadow_pt, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 6.5, Color(0.04, 0.09, 0.11, 0.42))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var p_pt: Vector2 = _pebble_pos + Vector2(0.0, y_off)
		draw_set_transform(p_pt, sin(_pebble_spin) * 0.35, Vector2(1.0, 0.46))
		draw_circle(Vector2.ZERO, 8.0, Color("#aeb7bb"))
		draw_circle(Vector2(-1.5, -1.5), 3.6, Color("#e5ecee"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 飞溅水珠
	for sp in _splashes:
		var sx: float = float(sp.get("x", 0.0))
		var sy: float = float(sp.get("y", 0.0)) + y_off
		var life: float = float(sp.get("life", 0.0))
		var max_l: float = maxf(0.01, float(sp.get("max_life", 0.4)))
		var alpha: float = clampf(1.0 - life / max_l, 0.0, 1.0)
		var sz: float = float(sp.get("size", 2.0))
		draw_circle(Vector2(sx, sy), sz, Color("#eef6f4", alpha * 0.92))

	# 弹跳次数漂浮数字
	if _font != null:
		for pop in _popups:
			var px: float = float(pop.get("x", 0.0))
			var py: float = float(pop.get("y", 0.0)) + y_off
			var life: float = float(pop.get("life", 0.0))
			var max_l: float = maxf(0.01, float(pop.get("max_life", 0.9)))
			var alpha: float = clampf(1.0 - life / max_l, 0.0, 1.0)
			var txt: String = str(pop.get("text", ""))
			var col: Color = pop.get("color", UiChrome.PAPER) as Color
			draw_string(_font, Vector2(px - 10.0, py), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col, alpha))

	# 画布边框
	draw_rect(r, Color(UiChrome.GOLD_DIM, 0.72), false, 1.4)


func _draw_timing_bar(y_off: float) -> void:
	var b: Rect2 = Rect2(BAR_RECT.position.x, BAR_RECT.position.y + y_off, BAR_RECT.size.x, BAR_RECT.size.y)
	draw_rect(b, Color("#152025"))

	# 区域划分：中段青绿（3-5跳）、核心金色（6-9跳）
	var med_w: float = b.size.x * 0.54
	var med_rect: Rect2 = Rect2(b.position.x + (b.size.x - med_w) * 0.5, b.position.y + 3.0, med_w, b.size.y - 6.0)
	draw_rect(med_rect, Color("#466960", 0.65))

	var sweet_w: float = b.size.x * 0.28
	var sweet_rect: Rect2 = Rect2(b.position.x + (b.size.x - sweet_w) * 0.5, b.position.y + 2.0, sweet_w, b.size.y - 4.0)
	draw_rect(sweet_rect, Color(UiChrome.GOLD, 0.52))
	draw_rect(sweet_rect, Color(UiChrome.GOLD_BRIGHT, 0.85), false, 1.2)

	var core_w: float = b.size.x * 0.075
	var core_rect: Rect2 = Rect2(b.position.x + (b.size.x - core_w) * 0.5, b.position.y + 2.0, core_w, b.size.y - 4.0)
	draw_rect(core_rect, Color("#f9e6b8", 0.78))

	# 中心基准菱形
	var mid_x: float = b.position.x + b.size.x * 0.5
	UiChrome.draw_diamond(self, Vector2(mid_x, b.position.y - 5.0), 4.0, UiChrome.GOLD_BRIGHT)

	# 活动指示针
	var show_pos: float = _cursor_pos if _phase == PHASE_AIM else _locked_pos
	var px: float = b.position.x + clampf(show_pos, 0.02, 0.98) * b.size.x
	var pin_col: Color = UiChrome.GOLD_BRIGHT if _lock_flash > 0.1 else UiChrome.PAPER
	draw_rect(Rect2(px - 3.0, b.position.y - 4.0, 6.0, b.size.y + 8.0), pin_col)
	draw_rect(Rect2(px - 3.0, b.position.y - 4.0, 6.0, b.size.y + 8.0), UiChrome.INK_DEEP, false, 1.1)

	if _lock_flash > 0.02:
		draw_rect(b.grow(2.0), Color(UiChrome.GOLD_BRIGHT, _lock_flash * 0.55), false, 2.0)

	draw_rect(b, Color(UiChrome.GOLD_DIM, 0.78), false, 1.3)

	if _font != null:
		draw_string(_font, Vector2(b.position.x, b.position.y - 7.0), "太急", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(b.position.x, b.position.y - 7.0), "黄金水切角", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 12, UiChrome.GOLD_BRIGHT)
		draw_string(_font, Vector2(b.end.x - 28.0, b.position.y - 7.0), "偏高", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)


func _draw_pebble_dots_and_feedback(y_off: float) -> void:
	if _font == null:
		return
	# 三枚石片成绩槽
	var start_x: float = 340.0
	var py: float = 414.0 + y_off
	for i in MAX_PEBBLES:
		var cx: float = start_x + float(i) * 140.0
		var done: bool = i < _pebble_scores.size()
		var active: bool = (i == _pebble_index and _phase != PHASE_SUMMARY)
		var pill: Rect2 = Rect2(cx - 56.0, py - 2.0, 112.0, 22.0)
		var bg: Color = Color(UiChrome.GOLD, 0.18) if active else Color("#1b272c", 0.85)
		var bd: Color = UiChrome.GOLD if active else Color(UiChrome.GOLD_DIM, 0.45)
		draw_rect(pill, bg)
		draw_rect(pill, bd, false, 1.0)
		var lbl: String = "石片%d: %d跳" % [i + 1, _pebble_scores[i]] if done else ("石片%d: 瞄准中" % (i + 1) if active else "石片%d: 待抛" % (i + 1))
		var tc: Color = UiChrome.GOLD_BRIGHT if (done and _pebble_scores[i] >= 6) else (UiChrome.PAPER if done or active else UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(pill.position.x, pill.position.y + 15.5), lbl, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 12, tc)

	# 反馈与文学结语
	draw_string(
		_font,
		Vector2(CARD_RECT.position.x + 28.0, 454.0 + y_off),
		_feedback_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		CARD_RECT.size.x - 56.0,
		14,
		_feedback_color
	)


func _draw_footer_hints(card: Rect2) -> void:
	if _font == null:
		return
	var hx: float = card.position.x + 24.0
	var hy: float = card.end.y - 24.0
	var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Space", 10, _phase == PHASE_AIM)
	hx += w1 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "或点击河面抛出", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
	hx += 116.0
	var w2: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Esc", 10, false)
	hx += w2 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "返回河岸", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
