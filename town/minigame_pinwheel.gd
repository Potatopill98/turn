extends Control

## 街心空地 · 陪孩子迎风转风车（100% 程序化 2D 日常小游戏）
## 5 阵轻柔秋风飘带先后掠过中央风环：在风带穿过风环时按空格或点击「迎风举高」，让四叶彩纸风车飞转起来！

signal finished(score: int)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const CARD_RECT: Rect2 = Rect2(120.0, 56.0, 720.0, 488.0)
const STAGE_RECT: Rect2 = Rect2(146.0, 118.0, 668.0, 266.0)
const WHEEL_CENTER: Vector2 = Vector2(480.0, 236.0)
const BREEZE_RING_R: float = 58.0
const HIT_WINDOW_X: float = 72.0
const TOTAL_GUSTS: int = 5

const BLADE_COLORS: Array[Color] = [
	Color("#cc5b4b"), # 暖红
	Color("#ebc389"), # 柔金
	Color("#589c94"), # 青绿
	Color("#f2e9d8"), # 暖米白
]

const BLADE_SHADES: Array[Color] = [
	Color("#9c3e32"),
	Color("#c29659"),
	Color("#3c746d"),
	Color("#cfc2ab"),
]

const GUST_SPEEDS: Array[float] = [175.0, 198.0, 218.0, 188.0, 232.0]

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _built: bool = false

var _best_record: int = 0
var _score: int = 0
var _done: bool = false

var _elapsed: float = 0.0
var _open_t: float = 0.0

# 风车角速度与惯性
var _wheel_angle: float = 0.0
var _wheel_vel: float = 1.4
var _lift_t: float = 0.0
var _ring_flash: float = 0.0
var _kid_cheer_t: float = 0.0
var _press_cd: float = 0.0

# 5 阵飘风状态
var _gust_index: int = 0
var _gust_results: Array[int] = [] # 1 = 接住, 0 = 错过
var _gust_active: bool = false
var _gust_caught: bool = false
var _gust_x: float = 0.0
var _gust_y: float = 236.0
var _gust_speed: float = 180.0
var _gust_delay: float = 0.55

var _feedback_text: String = "风带飘进中央光环时，按空格或点击「迎风举高」！"
var _feedback_color: Color = UiChrome.PAPER

# 蒲公英绒毛与金色微光粒子
var _seeds: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []

var _close_btn: Button = null
var _lift_btn: Button = null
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
	_sfx.volume_db = -11.0
	add_child(_sfx)

	_build_ui()
	_built = true
	_refresh_ui()
	queue_redraw()


func setup(best_record: int = 0) -> void:
	_best_record = maxi(0, best_record)
	_start_round()


func complete_for_test(score: int = 5) -> void:
	var clamped: int = clampi(score, 0, TOTAL_GUSTS)
	_score = clamped
	if clamped > _best_record:
		_best_record = clamped
	_done = true
	_gust_index = TOTAL_GUSTS
	_gust_active = false
	_gust_results.clear()
	for i in TOTAL_GUSTS:
		_gust_results.append(1 if i < clamped else 0)
	_wheel_vel = 11.0
	_kid_cheer_t = 1.4
	_feedback_text = _summary_reaction(_score)
	_feedback_color = UiChrome.GOLD_BRIGHT
	if _built:
		_refresh_ui()
	queue_redraw()
	finished.emit(clamped)


func _start_round() -> void:
	_score = 0
	_done = false
	_gust_index = 0
	_gust_results.clear()
	_gust_active = false
	_gust_caught = false
	_gust_delay = 0.52
	_wheel_vel = 1.6
	_lift_t = 0.0
	_ring_flash = 0.0
	_kid_cheer_t = 0.0
	_press_cd = 0.0
	_seeds.clear()
	_sparkles.clear()
	_feedback_text = "街心起了秋风：等风带飘过中央光环时按空格或点击举高风车！"
	_feedback_color = UiChrome.PAPER
	if _built:
		_refresh_ui()
	queue_redraw()


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("返回 (Esc)", 13, 98.0, 30.0)
	_close_btn.position = Vector2(CARD_RECT.end.x - 116.0, CARD_RECT.position.y + 12.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_lift_btn = ThemeKit.make_button("迎风举高 (Space)", 15, 224.0, 38.0)
	_lift_btn.position = Vector2(368.0, 464.0)
	_lift_btn.focus_mode = Control.FOCUS_NONE
	_lift_btn.pressed.connect(_on_lift_pressed)
	add_child(_lift_btn)

	_retry_btn = ThemeKit.make_button("再迎一阵风", 14, 152.0, 38.0)
	_retry_btn.position = Vector2(282.0, 464.0)
	_retry_btn.focus_mode = Control.FOCUS_NONE
	_retry_btn.pressed.connect(_on_retry_pressed)
	add_child(_retry_btn)

	_finish_btn = ThemeKit.make_button("把风车还给孩子", 15, 210.0, 38.0)
	_finish_btn.position = Vector2(464.0, 464.0)
	_finish_btn.focus_mode = Control.FOCUS_NONE
	_finish_btn.pressed.connect(_on_finish_pressed)
	add_child(_finish_btn)


func _refresh_ui() -> void:
	if not _built:
		return
	_lift_btn.visible = not _done
	_retry_btn.visible = _done
	_finish_btn.visible = _done


func _play_sfx(path: String, vol_db: float = -11.0, pitch: float = 1.0) -> void:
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
				if not _done:
					_on_lift_pressed()
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT and not _done:
			if STAGE_RECT.has_point(mev.position):
				_consume_input()
				_on_lift_pressed()


func _consume_input() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	closed.emit()


func _on_retry_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -13.0, 1.08)
	_start_round()


func _on_finish_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -12.0, 1.05)
	finished.emit(_score)


func _spawn_next_gust() -> void:
	_gust_active = true
	_gust_caught = false
	_gust_x = STAGE_RECT.position.x - 42.0
	_gust_y = WHEEL_CENTER.y + randf_range(-16.0, 16.0)
	_gust_speed = GUST_SPEEDS[clampi(_gust_index, 0, GUST_SPEEDS.size() - 1)]


func _is_gust_in_ring() -> bool:
	return _gust_active and not _gust_caught and absf(_gust_x - WHEEL_CENTER.x) <= HIT_WINDOW_X


func _on_lift_pressed() -> void:
	if _done or _press_cd > 0.0:
		return
	_lift_t = 1.0
	_press_cd = 0.22

	if _is_gust_in_ring():
		_gust_caught = true
		_score += 1
		if _score > _best_record:
			_best_record = _score
		_gust_results.append(1)
		_wheel_vel = clampf(_wheel_vel + 10.5, 8.0, 20.0)
		_ring_flash = 1.0
		_kid_cheer_t = 1.15
		_spawn_dandelion_burst()
		_play_sfx("res://audio/prologue/page.wav", -9.0, 1.05 + float(_score) * 0.07)

		var cheers: Array[String] = [
			"接住一阵好风！彩纸叶片哗啦啦转起来啦！",
			"风正好！小家伙在旁边拍手笑个不停！",
			"转成一道彩色的光圈啦！风车迎风呼呼作响！",
		]
		_feedback_text = cheers[(_score - 1) % cheers.size()]
		_feedback_color = UiChrome.GOLD_BRIGHT
		_advance_gust()
	else:
		_wheel_vel = maxf(_wheel_vel, 3.0)
		if _gust_active and _gust_x < WHEEL_CENTER.x - HIT_WINDOW_X:
			_feedback_text = "风带还在左侧飘来呢，再等半拍举高！"
		else:
			_feedback_text = "这会儿风歇了半息，盯着下一阵风带！"
		_feedback_color = UiChrome.PAPER
		_play_sfx("res://audio/prologue/stone.wav", -16.0, 1.25)
	queue_redraw()


func _advance_gust() -> void:
	_gust_index += 1
	if _gust_index >= TOTAL_GUSTS:
		_done = true
		_gust_active = false
		if _score > _best_record:
			_best_record = _score
		_feedback_text = _summary_reaction(_score)
		_feedback_color = UiChrome.GOLD_BRIGHT
		_refresh_ui()
	else:
		_gust_delay = 0.58


func _spawn_dandelion_burst() -> void:
	for i in 14:
		var ang: float = randf_range(-PI * 0.72, PI * 0.18)
		var spd: float = randf_range(46.0, 138.0)
		_seeds.append({
			"x": WHEEL_CENTER.x + randf_range(-26.0, 26.0),
			"y": WHEEL_CENTER.y + randf_range(-24.0, 24.0),
			"vx": cos(ang) * spd + 32.0,
			"vy": sin(ang) * spd - 14.0,
			"phase": randf_range(0.0, TAU),
			"life": 0.0,
			"max_life": randf_range(1.1, 1.85),
		})
	for s_i in 12:
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(40.0, 115.0)
		_sparkles.append({
			"x": WHEEL_CENTER.x + cos(ang) * 20.0,
			"y": WHEEL_CENTER.y + sin(ang) * 20.0,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"life": 0.0,
			"max_life": randf_range(0.35, 0.70),
		})


func _summary_reaction(sc: int) -> String:
	if sc >= 5:
		return "「哇——转得都看不清颜色啦！」三个孩子仰着脸咯咯笑，街心满是蒲公英绒毛。"
	if sc >= 3:
		return "「转起来啦转起来啦！」扎辫子的小姑娘拍着手，风车在阳光里哗啦啦响成一片。"
	return "「没关系，等会儿风大了还会转！」小家伙踮脚把风车举高了些，眼睛亮晶晶的。"


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_open_t = minf(1.0, _open_t + delta * 5.8)
	if _lift_t > 0.0:
		_lift_t = maxf(0.0, _lift_t - delta * 2.8)
	if _ring_flash > 0.0:
		_ring_flash = maxf(0.0, _ring_flash - delta * 2.1)
	if _kid_cheer_t > 0.0:
		_kid_cheer_t = maxf(0.0, _kid_cheer_t - delta * 1.1)
	if _press_cd > 0.0:
		_press_cd = maxf(0.0, _press_cd - delta)

	# 物理惯性旋转与平滑风阻衰减
	var idle_vel: float = 2.6 if _done else 1.25
	_wheel_angle = fmod(_wheel_angle + _wheel_vel * delta, TAU)
	_wheel_vel = lerpf(_wheel_vel, idle_vel, clampf(delta * 0.72, 0.0, 1.0))

	if not _done:
		if not _gust_active:
			_gust_delay -= delta
			if _gust_delay <= 0.0:
				_spawn_next_gust()
		else:
			_gust_x += _gust_speed * delta
			if _gust_caught and _gust_x > STAGE_RECT.end.x + 70.0:
				_gust_active = false
			elif not _gust_caught and _gust_x > WHEEL_CENTER.x + HIT_WINDOW_X + 26.0:
				_gust_results.append(0)
				_feedback_text = "这阵风轻轻擦过去了，准备迎下一阵！"
				_feedback_color = UiChrome.PAPER_DIM
				_gust_active = false
				_advance_gust()

	# 更新蒲公英绒毛与星光粒子
	var next_seeds: Array[Dictionary] = []
	for sd in _seeds:
		var life: float = float(sd.get("life", 0.0)) + delta
		var max_l: float = float(sd.get("max_life", 1.4))
		if life < max_l:
			var ph: float = float(sd.get("phase", 0.0))
			var vx: float = lerpf(float(sd.get("vx", 20.0)), 44.0, delta * 1.4)
			var vy: float = lerpf(float(sd.get("vy", -10.0)), -16.0 + sin(_elapsed * 3.5 + ph) * 18.0, delta * 2.0)
			sd["x"] = float(sd.get("x", 0.0)) + vx * delta
			sd["y"] = float(sd.get("y", 0.0)) + vy * delta
			sd["vx"] = vx
			sd["vy"] = vy
			sd["life"] = life
			next_seeds.append(sd)
	_seeds = next_seeds

	var next_sp: Array[Dictionary] = []
	for sp in _sparkles:
		var life: float = float(sp.get("life", 0.0)) + delta
		var max_l: float = float(sp.get("max_life", 0.5))
		if life < max_l:
			sp["x"] = float(sp.get("x", 0.0)) + float(sp.get("vx", 0.0)) * delta
			sp["y"] = float(sp.get("y", 0.0)) + float(sp.get("vy", 0.0)) * delta
			sp["life"] = life
			next_sp.append(sp)
	_sparkles = next_sp
	queue_redraw()


func _draw() -> void:
	var k: float = UiChrome.ease_out_cubic(_open_t)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.04, 0.06, 0.07, 0.76 * k))
	draw_circle(Vector2(480.0, 290.0), 390.0, Color(0.92, 0.80, 0.54, 0.08 * k))

	var y_off: float = (1.0 - k) * 10.0
	var card: Rect2 = Rect2(CARD_RECT.position.x, CARD_RECT.position.y + y_off, CARD_RECT.size.x, CARD_RECT.size.y)
	draw_rect(Rect2(card.position + Vector2(6.0, 8.0), card.size), Color(0.02, 0.03, 0.04, 0.54 * k))
	draw_rect(card, Color(UiChrome.INK_DEEP, 0.97 * k))
	draw_rect(Rect2(card.position.x + 2.0, card.position.y + 2.0, card.size.x - 4.0, 48.0), Color(UiChrome.INK_HEADER, 0.84 * k))
	draw_rect(card, Color(UiChrome.GOLD, 0.72 * k), false, 1.6)
	draw_rect(card.grow(-4.0), Color(UiChrome.GOLD_DIM, 0.28 * k), false, 1.0)
	UiChrome.draw_corner_flourishes(self, card, Color(UiChrome.GOLD_BRIGHT, 0.88 * k), 11.0, 1.8)

	if _font != null:
		UiChrome.draw_diamond(self, Vector2(card.position.x + 24.0, card.position.y + 27.0), 4.5, UiChrome.GOLD)
		draw_string(_font, Vector2(card.position.x + 38.0, card.position.y + 33.0), "街心空地 · 陪孩子迎风转风车", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiChrome.GOLD_BRIGHT)
		var stat: String = "接住秋风 %d / %d   ·   最高纪录 %d 阵" % [_score, TOTAL_GUSTS, _best_record]
		draw_string(_font, Vector2(card.position.x + 324.0, card.position.y + 32.0), stat, HORIZONTAL_ALIGNMENT_LEFT, 270.0, 13, UiChrome.PAPER)

	_draw_square_stage(y_off)
	_draw_feedback_and_footer(card, y_off)


func _draw_square_stage(y_off: float) -> void:
	var r: Rect2 = Rect2(STAGE_RECT.position.x, STAGE_RECT.position.y + y_off, STAGE_RECT.size.x, STAGE_RECT.size.y)

	# 晴朗午后老镇天空渐变
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 78.0), Color("#4e7c8f"))
	draw_rect(Rect2(r.position.x, r.position.y + 78.0, r.size.x, 66.0), Color("#7ea8b0"))
	draw_rect(Rect2(r.position.x, r.position.y + 144.0, r.size.x, 56.0), Color("#c4c9b2"))

	# 缓缓飘动的白云
	for ci in 3:
		var base_cx: float = r.position.x + fmod(float(ci) * 230.0 + _elapsed * (10.0 + float(ci) * 3.0), r.size.x + 80.0) - 40.0
		var cy: float = r.position.y + 36.0 + float(ci % 2) * 22.0
		if base_cx > r.position.x + 12.0 and base_cx < r.end.x - 12.0:
			draw_circle(Vector2(base_cx, cy), 17.0, Color("#f7f1e3", 0.50))
			draw_circle(Vector2(base_cx + 16.0, cy + 2.0), 13.0, Color("#f7f1e3", 0.46))
			draw_circle(Vector2(base_cx - 15.0, cy + 3.0), 12.0, Color("#f7f1e3", 0.44))

	# 远景老镇青瓦屋檐与随风轻晃的彩旗绳
	var ground_y: float = r.end.y - 68.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x, ground_y),
		Vector2(r.position.x, ground_y - 44.0),
		Vector2(r.position.x + 92.0, ground_y - 54.0),
		Vector2(r.position.x + 164.0, ground_y - 34.0),
		Vector2(r.position.x + 220.0, ground_y),
	]), Color("#4b595e", 0.72))
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.end.x - 210.0, ground_y),
		Vector2(r.end.x - 160.0, ground_y - 38.0),
		Vector2(r.end.x - 76.0, ground_y - 56.0),
		Vector2(r.end.x, ground_y - 42.0),
		Vector2(r.end.x, ground_y),
	]), Color("#4b595e", 0.72))

	# 街心彩旗小三角（随风摇曳）
	var flag_cols: Array[Color] = [Color("#cc5b4b"), Color("#ebc389"), Color("#589c94"), Color("#f2e9d8")]
	var flag_pts: PackedVector2Array = PackedVector2Array()
	for fi in 13:
		var u: float = float(fi) / 12.0
		var fx: float = lerpf(r.position.x + 16.0, r.end.x - 16.0, u)
		var sag: float = sin(u * PI) * 26.0
		var fy: float = r.position.y + 18.0 + sag + sin(_elapsed * 3.0 + u * 5.0) * 2.0
		flag_pts.append(Vector2(fx, fy))
		if fi > 0 and fi < 12:
			var sway: float = sin(_elapsed * 4.5 + float(fi) * 0.7) * 3.5
			draw_colored_polygon(PackedVector2Array([
				Vector2(fx - 7.0, fy),
				Vector2(fx + 7.0, fy),
				Vector2(fx + sway, fy + 13.0),
			]), Color(flag_cols[fi % flag_cols.size()], 0.85))
	draw_polyline(flag_pts, Color("#5a4d3f", 0.65), 1.2)

	# 暖阳青石街心空地地面
	draw_rect(Rect2(r.position.x, ground_y, r.size.x, r.end.y - ground_y), Color("#9d8a6d"))
	draw_rect(Rect2(r.position.x, ground_y, r.size.x, 8.0), Color("#b8a586"))
	for ti in 8:
		var tx: float = r.position.x + float(ti) * 86.0
		draw_line(Vector2(tx, ground_y + 8.0), Vector2(tx - 22.0, r.end.y), Color("#806e54", 0.45), 1.1)

	# 三个活泼的孩童剪影（接风时欢呼雀跃）
	_draw_kid(Vector2(r.position.x + 110.0, r.end.y - 16.0), 0.94, Color("#cc5b4b"), 0.0)
	_draw_kid(Vector2(r.position.x + 172.0, r.end.y - 12.0), 0.82, Color("#ebc389"), 1.3)
	_draw_kid(Vector2(r.end.x - 118.0, r.end.y - 14.0), 0.90, Color("#589c94"), 2.4)

	# 顶部 5 阵秋风进度小圆点
	for gi in TOTAL_GUSTS:
		var gx: float = r.get_center().x - 76.0 + float(gi) * 38.0
		var gy: float = r.position.y + 16.0
		var done_g: bool = gi < _gust_results.size()
		var caught_g: bool = done_g and _gust_results[gi] == 1
		var curr_g: bool = (gi == _gust_index and not _done)
		var gc: Color = ThemeKit.GREEN if caught_g else (Color("#73544e") if done_g else (UiChrome.GOLD_BRIGHT if curr_g else Color("#263840", 0.8)))
		draw_circle(Vector2(gx, gy), 6.5 if curr_g else 5.2, gc)
		draw_arc(Vector2(gx, gy), 6.5 if curr_g else 5.2, 0.0, TAU, 16, UiChrome.PAPER, 1.1)

	# 中央发光迎风感应环
	var lift_dy: float = -sin(_lift_t * PI) * 14.0
	var wc: Vector2 = Vector2(WHEEL_CENTER.x, WHEEL_CENTER.y + y_off + lift_dy)
	var in_ring: bool = _is_gust_in_ring()
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 5.2)
	var ring_r: float = BREEZE_RING_R + (5.0 * pulse if in_ring else 0.0)
	var ring_col: Color = UiChrome.GOLD_BRIGHT if (in_ring or _ring_flash > 0.1) else Color("#f4ead4", 0.52)
	if in_ring or _ring_flash > 0.05:
		draw_circle(wc, ring_r + 8.0, Color(UiChrome.GOLD_BRIGHT, 0.18 + _ring_flash * 0.22))
	draw_arc(wc, ring_r, 0.0, TAU, 40, ring_col, 2.8 if in_ring else 1.8)
	draw_arc(wc, ring_r - 7.0, 0.0, TAU, 32, Color(ring_col, 0.35), 1.1)

	# 漂浮的半透明秋风飘带（共 5 阵依次掠过风环）
	if _gust_active:
		_draw_wind_gust_ribbon(_gust_x, _gust_y + y_off, in_ring)

	# 中心四叶彩纸大风车与木棍
	_draw_pinwheel(wc, r.end.y - 10.0)

	# 蒲公英绒毛与星芒粒子
	for sd in _seeds:
		var sx: float = float(sd.get("x", 0.0))
		var sy: float = float(sd.get("y", 0.0)) + y_off
		var life: float = float(sd.get("life", 0.0))
		var max_l: float = maxf(0.01, float(sd.get("max_life", 1.5)))
		var alpha: float = sin(clampf(life / max_l, 0.0, 1.0) * PI)
		if r.has_point(Vector2(sx, sy)):
			draw_line(Vector2(sx, sy), Vector2(sx - 2.0, sy + 6.0), Color("#f5efe0", alpha * 0.8), 1.0)
			draw_circle(Vector2(sx, sy - 1.5), 3.6, Color("#fffdf7", alpha * 0.85))

	for sp in _sparkles:
		var sx: float = float(sp.get("x", 0.0))
		var sy: float = float(sp.get("y", 0.0)) + y_off
		var life: float = float(sp.get("life", 0.0))
		var max_l: float = maxf(0.01, float(sp.get("max_life", 0.5)))
		var alpha: float = clampf(1.0 - life / max_l, 0.0, 1.0)
		UiChrome.draw_diamond(self, Vector2(sx, sy), 3.8 * alpha + 1.0, Color(UiChrome.GOLD_BRIGHT, alpha))

	draw_rect(r, Color(UiChrome.GOLD_DIM, 0.74), false, 1.4)


func _draw_kid(foot: Vector2, sc: float, accent: Color, phase_off: float) -> void:
	var jump: float = 0.0
	var arm_raise: float = 0.0
	if _kid_cheer_t > 0.0:
		jump = absf(sin(_elapsed * 11.0 + phase_off)) * 12.0 * minf(1.0, _kid_cheer_t)
		arm_raise = 1.0
	else:
		jump = absf(sin(_elapsed * 2.2 + phase_off)) * 2.0
		arm_raise = 0.25 + 0.15 * sin(_elapsed * 3.0 + phase_off)

	var base: Vector2 = foot + Vector2(0.0, -jump)
	draw_set_transform(foot, 0.0, Vector2(sc, 0.32 * sc))
	draw_circle(Vector2.ZERO, 14.0, Color(0.18, 0.16, 0.12, 0.34))
	draw_set_transform(base, 0.0, Vector2(sc, sc))

	# 小身子剪影与彩衣围巾
	draw_line(Vector2(-5.0, -14.0), Vector2(-6.0, 0.0), Color("#263036"), 4.0)
	draw_line(Vector2(5.0, -14.0), Vector2(6.0, 0.0), Color("#263036"), 4.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, -12.0),
		Vector2(10.0, -12.0),
		Vector2(8.0, -34.0),
		Vector2(-8.0, -34.0),
	]), Color("#2e3b42"))
	# 彩色围巾/衣领点缀
	draw_rect(Rect2(-9.0, -35.0, 18.0, 6.0), accent)
	# 举起欢呼的小手臂
	var arm_y: float = lerpf(-22.0, -45.0, arm_raise)
	draw_line(Vector2(-8.0, -30.0), Vector2(-18.0, arm_y), Color("#2e3b42"), 3.6)
	draw_line(Vector2(8.0, -30.0), Vector2(18.0, arm_y), Color("#2e3b42"), 3.6)
	# 圆润小脑袋
	draw_circle(Vector2(0.0, -44.0), 10.5, Color("#242e33"))
	draw_arc(Vector2(0.0, -45.0), 10.8, PI * 1.1, PI * 1.9, 14, accent, 2.8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_wind_gust_ribbon(gx: float, gy: float, highlighted: bool) -> void:
	var rib_col: Color = UiChrome.GOLD_BRIGHT if highlighted else Color("#eef7f5")
	var alpha: float = 0.90 if highlighted else 0.72
	for lane in 3:
		var lane_off: float = (float(lane) - 1.0) * 14.0
		var pts: PackedVector2Array = PackedVector2Array()
		var segs: int = 24
		var span: float = 112.0 - absf(lane_off) * 1.5
		for si in segs + 1:
			var u: float = float(si) / float(segs)
			var px: float = gx - span * 0.55 + u * span
			var py: float = gy + lane_off + sin(u * TAU * 1.35 - _elapsed * 7.5 + float(lane)) * 8.5
			pts.append(Vector2(px, py))
		var w: float = (3.4 if lane == 1 else 2.0) + (0.9 if highlighted else 0.0)
		draw_polyline(pts, Color(rib_col, alpha * (0.95 if lane == 1 else 0.62)), w, true)

	# 风头卷涡与领航光点
	var head: Vector2 = Vector2(gx + 34.0, gy + sin(_elapsed * 7.5) * 5.0)
	draw_arc(head + Vector2(-8.0, -7.0), 8.0, -0.4, PI * 1.45, 16, Color(rib_col, alpha * 0.85), 2.2)
	draw_circle(Vector2(gx, gy), 5.0 if highlighted else 3.2, Color(rib_col, alpha))


func _draw_pinwheel(center: Vector2, stick_bottom_y: float) -> void:
	# 细木棍手把
	draw_line(center + Vector2(2.0, 2.0), Vector2(center.x + 2.0, stick_bottom_y), Color(0.12, 0.09, 0.06, 0.35), 6.0)
	draw_line(center, Vector2(center.x, stick_bottom_y), Color("#9c744c"), 5.2)
	draw_line(center + Vector2(-1.2, 0.0), Vector2(center.x - 1.2, stick_bottom_y), Color("#c99f72"), 1.6)

	# 高速旋转时的柔和动态光环残影
	if _wheel_vel > 5.0:
		var blur_a: float = clampf((_wheel_vel - 5.0) / 15.0, 0.0, 0.42)
		draw_arc(center, 44.0, 0.0, TAU, 36, Color(UiChrome.GOLD_BRIGHT, blur_a), 5.0)
		draw_arc(center, 30.0, 0.0, TAU, 30, Color("#f2e9d8", blur_a * 0.7), 3.0)

	# 四叶折纸彩片（每片含外翼与内折暗影）
	var blade_r: float = 52.0
	draw_set_transform(center, _wheel_angle, Vector2.ONE)
	for bi in 4:
		var ang: float = float(bi) * (PI * 0.5)
		var c: float = cos(ang)
		var s: float = sin(ang)
		var p_tip: Vector2 = Vector2(c * blade_r - s * 10.0, s * blade_r + c * 10.0)
		var p_side: Vector2 = Vector2(c * 24.0 - s * 36.0, s * 24.0 + c * 36.0)
		var p_mid: Vector2 = Vector2(c * 20.0 - s * 6.0, s * 20.0 + c * 6.0)

		draw_colored_polygon(PackedVector2Array([
			Vector2.ZERO,
			p_side,
			p_tip,
		]), BLADE_COLORS[bi])
		draw_colored_polygon(PackedVector2Array([
			Vector2.ZERO,
			p_mid,
			p_tip,
		]), BLADE_SHADES[bi])
		draw_polyline(PackedVector2Array([Vector2.ZERO, p_side, p_tip, Vector2.ZERO]), Color("#263034", 0.35), 1.1)

	# 中央黄铜图钉
	draw_circle(Vector2.ZERO, 6.8, Color("#4a3a26"))
	draw_circle(Vector2.ZERO, 5.2, UiChrome.GOLD_BRIGHT)
	draw_circle(Vector2(-1.4, -1.4), 1.8, Color("#fff8e7"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_feedback_and_footer(card: Rect2, y_off: float) -> void:
	if _font == null:
		return
	var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	draw_multiline_string(
		_font,
		Vector2(card.position.x + 36.0, 412.0 + y_off),
		_feedback_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		card.size.x - 72.0,
		15,
		2,
		_feedback_color,
		wrap_flags
	)

	var hx: float = card.position.x + 24.0
	var hy: float = card.end.y - 24.0
	var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Space", 10, not _done)
	hx += w1 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "或点击空地迎风举高风车", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
	hx += 146.0
	var w2: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Esc", 10, false)
	hx += w2 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "回到街心", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
