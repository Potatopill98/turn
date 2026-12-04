extends Control

## 老宅厨房 · 帮妈妈炒菜（100% 程序化 2D 日常小游戏）
## 三步家常火候：热油爆香葱花 -> 大火翻炒颠勺 -> 放盐调味出锅。

signal finished(score: int, dish_name: String)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const CARD_RECT: Rect2 = Rect2(120.0, 58.0, 720.0, 484.0)
const STAGE_RECT: Rect2 = Rect2(146.0, 120.0, 668.0, 218.0)
const HEAT_RECT: Rect2 = Rect2(166.0, 386.0, 628.0, 30.0)

const DISHES: Array[String] = [
	"番茄炒蛋",
	"青椒土豆丝",
	"葱花蛋炒饭",
	"蒜蓉油麦菜",
]

const PHASE_TITLES: Array[String] = [
	"1. 热油爆香葱花",
	"2. 大火翻炒颠勺",
	"3. 放盐调味出锅",
]

const PHASE_BTN_LABELS: Array[String] = [
	"下料爆香 (Space)",
	"大火颠勺 (Space)",
	"放盐出锅 (Space)",
]

const SWEET_CENTERS: Array[float] = [0.46, 0.56, 0.50]
const SWEET_HALF_W: Array[float] = [0.13, 0.115, 0.105]
const CURSOR_SPEEDS: Array[float] = [2.35, 2.85, 2.65]

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _built: bool = false

var _dish_idx: int = 0
var _dish_name: String = "番茄炒蛋"
var _phase: int = 0 # 0, 1, 2 = 炒菜三步, 3 = 出锅总结
var _phase_results: Array[int] = [-1, -1, -1]
var _score: int = 0
var _waiting_next: bool = false
var _next_timer: float = 0.0

var _elapsed: float = 0.0
var _open_t: float = 0.0
var _cursor_phase: float = 0.0
var _cursor_pos: float = 0.5
var _locked_pos: float = 0.5
var _lock_flash: float = 0.0
var _wok_toss_t: float = 0.0
var _sizzle_boost: float = 0.0

var _feedback_text: String = "看准暖金火候带，按下空格或点击下料！"
var _feedback_color: Color = UiChrome.PAPER
var _mama_quote: String = "油刚起细纹，听见滋啦声就下葱花，别急，妈在旁边给你看着火。"

# 锅内动态粒子
var _steam_puffs: Array[Dictionary] = []
var _oil_sparks: Array[Dictionary] = []
var _food_bits: Array[Dictionary] = []
var _steam_spawn_acc: float = 0.0

var _close_btn: Button = null
var _action_btn: Button = null
var _serve_btn: Button = null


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


func setup(play_count: int = 0) -> void:
	_dish_idx = posmod(play_count, DISHES.size())
	_dish_name = DISHES[_dish_idx]
	_phase = 0
	_phase_results = [-1, -1, -1]
	_score = 0
	_waiting_next = false
	_next_timer = 0.0
	_cursor_phase = randf_range(0.0, TAU)
	_cursor_pos = 0.5
	_lock_flash = 0.0
	_wok_toss_t = 0.0
	_sizzle_boost = 0.0
	_steam_puffs.clear()
	_oil_sparks.clear()
	_food_bits.clear()
	_feedback_text = "今晚加一道「%s」：看准金色火候区间按下空格或点击！" % _dish_name
	_feedback_color = UiChrome.PAPER
	_mama_quote = "锅热好了，先下葱花爆香。你在外头总吃外卖，今晚咱俩一块儿炒盘热乎的。"
	if _built:
		_refresh_ui()
	queue_redraw()


func complete_for_test(score: int = 3) -> void:
	_score = clampi(score, 0, 3)
	_phase = 3
	_waiting_next = false
	_phase_results = [
		1 if _score >= 1 else 0,
		1 if _score >= 2 else 0,
		1 if _score >= 3 else 0,
	]
	_mama_quote = _summary_mama_quote()
	_feedback_text = "「%s」热腾腾出锅啦（火候 %d / 3）" % [_dish_name, _score]
	_feedback_color = UiChrome.GOLD_BRIGHT
	if _built:
		_refresh_ui()
	queue_redraw()
	finished.emit(_score, _dish_name)


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("返回 (Esc)", 13, 98.0, 30.0)
	_close_btn.position = Vector2(CARD_RECT.end.x - 116.0, CARD_RECT.position.y + 13.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_action_btn = ThemeKit.make_button("下料爆香 (Space)", 15, 224.0, 38.0)
	_action_btn.position = Vector2(368.0, 462.0)
	_action_btn.focus_mode = Control.FOCUS_NONE
	_action_btn.pressed.connect(_on_action_pressed)
	add_child(_action_btn)

	_serve_btn = ThemeKit.make_button("端上饭桌", 15, 224.0, 38.0)
	_serve_btn.position = Vector2(368.0, 462.0)
	_serve_btn.focus_mode = Control.FOCUS_NONE
	_serve_btn.pressed.connect(_on_serve_pressed)
	add_child(_serve_btn)


func _refresh_ui() -> void:
	if not _built:
		return
	var in_summary: bool = (_phase >= 3)
	_action_btn.visible = not in_summary
	_action_btn.disabled = _waiting_next or in_summary
	if not in_summary:
		_action_btn.text = PHASE_BTN_LABELS[clampi(_phase, 0, 2)]
	_serve_btn.visible = in_summary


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
				if _phase < 3 and not _waiting_next:
					_on_action_pressed()
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT:
			if _phase < 3 and not _waiting_next:
				if STAGE_RECT.has_point(mev.position) or HEAT_RECT.grow(10.0).has_point(mev.position):
					_consume_input()
					_on_action_pressed()


func _consume_input() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	closed.emit()


func _on_serve_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -12.0, 1.05)
	finished.emit(_score, _dish_name)


func _on_action_pressed() -> void:
	if _phase >= 3 or _waiting_next:
		return
	_locked_pos = _cursor_pos
	_lock_flash = 1.0
	_wok_toss_t = 1.0
	_sizzle_boost = 1.0

	var center: float = SWEET_CENTERS[_phase]
	var half_w: float = SWEET_HALF_W[_phase]
	var hit: bool = absf(_locked_pos - center) <= half_w

	if hit:
		_score += 1
		_phase_results[_phase] = 1
		_feedback_text = "火候刚刚好！"
		_feedback_color = UiChrome.GOLD_BRIGHT
		if _phase == 0:
			_mama_quote = "火候刚刚好！听这滋啦一声，葱香味一下就窜出来了！"
		elif _phase == 1:
			_mama_quote = "火候刚刚好！你这手腕颠勺还真有几分老家灶台的味道！"
		else:
			_mama_quote = "火候刚刚好！盐放得恰到好处，色泽油亮，可以出锅咯！"
		_play_sfx("res://audio/act3/water_rinse.wav", -10.0, 1.28)
	else:
		_phase_results[_phase] = 0
		_feedback_text = "稍微急了点，妈帮你救回来了"
		_feedback_color = UiChrome.PAPER
		if _phase == 0:
			_mama_quote = "稍微急了点，妈帮你救回来了——火拧小半格，葱丝还没焦呢。"
		elif _phase == 1:
			_mama_quote = "稍微急了点，妈帮你救回来了，铲子贴着锅边兜两下，照样香。"
		else:
			_mama_quote = "稍微急了点，妈帮你救回来了，添半勺温水收个汁，立马鲜亮！"
		_play_sfx("res://audio/prologue/stone.wav", -12.0, 0.92)

	_spawn_toss_burst(hit)
	_waiting_next = true
	_next_timer = 0.92
	_refresh_ui()
	queue_redraw()


func _dish_palette() -> Array[Color]:
	if _dish_idx == 0: # 番茄炒蛋
		return [Color("#d95341"), Color("#f3cb62"), Color("#6da358"), Color("#e87454")]
	if _dish_idx == 1: # 青椒土豆丝
		return [Color("#5ca35d"), Color("#edd994"), Color("#d45b43"), Color("#78b86a")]
	if _dish_idx == 2: # 葱花蛋炒饭
		return [Color("#f4ebd4"), Color("#f2c85b"), Color("#639c57"), Color("#e08b7e")]
	# 蒜蓉油麦菜
	return [Color("#4f9959"), Color("#7ec06b"), Color("#f4e8c8"), Color("#d8c27e")]


func _spawn_toss_burst(perfect: bool) -> void:
	var wok_center: Vector2 = Vector2(STAGE_RECT.position.x + 196.0, STAGE_RECT.position.y + 132.0)
	var pal: Array[Color] = _dish_palette()
	var bit_count: int = 18 if perfect else 11
	for i in bit_count:
		var ang: float = randf_range(-PI * 0.80, -PI * 0.20)
		var spd: float = randf_range(95.0, 185.0 if perfect else 145.0)
		var col: Color = pal[i % pal.size()]
		_food_bits.append({
			"x": wok_center.x + randf_range(-44.0, 44.0),
			"y": wok_center.y - 4.0,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"rot": randf_range(0.0, TAU),
			"vrot": randf_range(-7.0, 7.0),
			"size": randf_range(3.5, 6.2),
			"color": col,
			"life": 0.0,
			"max_life": randf_range(0.58, 0.88),
		})

	var spark_count: int = 16 if perfect else 9
	for s_i in spark_count:
		var ang: float = randf_range(-PI * 0.88, -PI * 0.12)
		var spd: float = randf_range(60.0, 140.0)
		_oil_sparks.append({
			"x": wok_center.x + randf_range(-36.0, 36.0),
			"y": wok_center.y - 6.0,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"life": 0.0,
			"max_life": randf_range(0.28, 0.52),
			"color": UiChrome.GOLD_BRIGHT if perfect else Color("#f2a65a"),
		})

	for st_i in 5:
		_steam_puffs.append({
			"x": wok_center.x + randf_range(-42.0, 42.0),
			"y": wok_center.y - 16.0,
			"r": randf_range(10.0, 18.0),
			"vy": randf_range(-36.0, -54.0),
			"phase": randf_range(0.0, TAU),
			"life": 0.0,
			"max_life": randf_range(1.1, 1.65),
		})


func _summary_mama_quote() -> String:
	if _score >= 3:
		return "「这盘%s端出去，半条老街闻着味儿都得夸！快去洗手，米饭刚好焖熟。」" % _dish_name
	if _score == 2:
		return "「%s火候匀称，带着自家铁锅的锅气，吃着比外头任何馆子都踏实。」" % _dish_name
	return "「有妈在灶边兜着呢，这盘%s照样热乎喷香！回家吃饭哪讲那么多规矩。」" % _dish_name


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_open_t = minf(1.0, _open_t + delta * 5.8)
	if _lock_flash > 0.0:
		_lock_flash = maxf(0.0, _lock_flash - delta * 2.2)
	if _wok_toss_t > 0.0:
		_wok_toss_t = maxf(0.0, _wok_toss_t - delta * 2.4)
	if _sizzle_boost > 0.0:
		_sizzle_boost = maxf(0.0, _sizzle_boost - delta * 1.4)

	if _phase < 3:
		if not _waiting_next:
			var spd: float = CURSOR_SPEEDS[clampi(_phase, 0, 2)]
			_cursor_phase += delta * spd
			_cursor_pos = 0.5 + 0.45 * sin(_cursor_phase)
		else:
			_next_timer -= delta
			if _next_timer <= 0.0:
				_waiting_next = false
				_phase += 1
				if _phase >= 3:
					_mama_quote = _summary_mama_quote()
					_feedback_text = "「%s」热腾腾出锅啦 · 今日火候 %d / 3" % [_dish_name, _score]
					_feedback_color = UiChrome.GOLD_BRIGHT
				else:
					_cursor_phase = randf_range(0.0, TAU)
					_feedback_text = "下一步：%s — 抓准暖金火候带！" % PHASE_TITLES[_phase]
					_feedback_color = UiChrome.PAPER
				_refresh_ui()

	# 持续产生柔和炊烟蒸汽
	_steam_spawn_acc += delta * (4.6 if _phase < 3 else 2.5)
	while _steam_spawn_acc >= 1.0:
		_steam_spawn_acc -= 1.0
		var base_x: float = STAGE_RECT.position.x + 196.0 + randf_range(-38.0, 38.0)
		var base_y: float = STAGE_RECT.position.y + (126.0 if _phase < 3 else 138.0)
		_steam_puffs.append({
			"x": base_x,
			"y": base_y,
			"r": randf_range(8.0, 15.0),
			"vy": randf_range(-24.0, -38.0),
			"phase": randf_range(0.0, TAU),
			"life": 0.0,
			"max_life": randf_range(1.2, 1.9),
		})

	_update_particles(delta)
	queue_redraw()


func _update_particles(delta: float) -> void:
	var next_steam: Array[Dictionary] = []
	for p in _steam_puffs:
		var life: float = float(p.get("life", 0.0)) + delta
		var max_l: float = float(p.get("max_life", 1.4))
		if life < max_l:
			p["y"] = float(p.get("y", 0.0)) + float(p.get("vy", -30.0)) * delta
			p["x"] = float(p.get("x", 0.0)) + sin(_elapsed * 2.4 + float(p.get("phase", 0.0))) * 12.0 * delta
			p["r"] = float(p.get("r", 10.0)) + 9.0 * delta
			p["life"] = life
			next_steam.append(p)
	_steam_puffs = next_steam

	var next_sparks: Array[Dictionary] = []
	for sp in _oil_sparks:
		var life: float = float(sp.get("life", 0.0)) + delta
		var max_l: float = float(sp.get("max_life", 0.4))
		if life < max_l:
			var vy: float = float(sp.get("vy", 0.0)) + 290.0 * delta
			sp["x"] = float(sp.get("x", 0.0)) + float(sp.get("vx", 0.0)) * delta
			sp["y"] = float(sp.get("y", 0.0)) + vy * delta
			sp["vy"] = vy
			sp["life"] = life
			next_sparks.append(sp)
	_oil_sparks = next_sparks

	var next_food: Array[Dictionary] = []
	for fb in _food_bits:
		var life: float = float(fb.get("life", 0.0)) + delta
		var max_l: float = float(fb.get("max_life", 0.7))
		if life < max_l:
			var vy: float = float(fb.get("vy", 0.0)) + 420.0 * delta
			fb["x"] = float(fb.get("x", 0.0)) + float(fb.get("vx", 0.0)) * delta
			fb["y"] = float(fb.get("y", 0.0)) + vy * delta
			fb["vy"] = vy
			fb["rot"] = float(fb.get("rot", 0.0)) + float(fb.get("vrot", 3.0)) * delta
			fb["life"] = life
			next_food.append(fb)
	_food_bits = next_food


func _draw() -> void:
	var k: float = UiChrome.ease_out_cubic(_open_t)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.05, 0.04, 0.03, 0.78 * k))
	draw_circle(Vector2(480.0, 300.0), 390.0, Color(0.95, 0.68, 0.36, 0.07 * k))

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
		draw_string(_font, Vector2(card.position.x + 38.0, card.position.y + 33.0), "老宅厨房 · 帮妈妈炒菜", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiChrome.GOLD_BRIGHT)
		var dish_tag: String = "今日家常菜：%s   ·   火候 %d / 3" % [_dish_name, _score]
		draw_string(_font, Vector2(card.position.x + 276.0, card.position.y + 32.0), dish_tag, HORIZONTAL_ALIGNMENT_LEFT, 320.0, 13, UiChrome.PAPER)

	_draw_kitchen_stage(y_off)
	_draw_phase_pills(y_off)
	_draw_heat_bar(y_off)
	_draw_feedback_and_footer(card, y_off)


func _draw_kitchen_stage(y_off: float) -> void:
	var r: Rect2 = Rect2(STAGE_RECT.position.x, STAGE_RECT.position.y + y_off, STAGE_RECT.size.x, STAGE_RECT.size.y)
	var stove_area_w: float = 396.0
	var stove_rect: Rect2 = Rect2(r.position.x, r.position.y, stove_area_w, r.size.y)

	# 怀旧米黄瓷砖墙面
	draw_rect(stove_rect, Color("#3a3731"))
	var tile_sz: float = 32.0
	var gx: float = stove_rect.position.x
	while gx < stove_rect.end.x:
		draw_line(Vector2(gx, stove_rect.position.y), Vector2(gx, stove_rect.end.y - 46.0), Color("#4c473e", 0.48), 1.0)
		gx += tile_sz
	var gy: float = stove_rect.position.y
	while gy < stove_rect.end.y - 46.0:
		draw_line(Vector2(stove_rect.position.x, gy), Vector2(stove_rect.end.x, gy), Color("#4c473e", 0.48), 1.0)
		gy += tile_sz

	# 厨房顶灯暖黄光晕
	var lamp_pt: Vector2 = Vector2(stove_rect.position.x + 196.0, stove_rect.position.y + 12.0)
	draw_circle(lamp_pt + Vector2(0.0, 20.0), 118.0, Color(0.98, 0.78, 0.44, 0.11))
	draw_circle(lamp_pt + Vector2(0.0, 8.0), 10.0, Color("#f7dda4"))
	draw_colored_polygon(PackedVector2Array([
		lamp_pt + Vector2(-22.0, 8.0),
		lamp_pt + Vector2(22.0, 8.0),
		lamp_pt + Vector2(12.0, -4.0),
		lamp_pt + Vector2(-12.0, -4.0),
	]), Color("#5a4d3f"))

	# 墙挂大勺与调味架剪影
	draw_line(Vector2(stove_rect.position.x + 36.0, stove_rect.position.y + 40.0), Vector2(stove_rect.position.x + 114.0, stove_rect.position.y + 40.0), Color("#6e5d4a"), 2.0)
	draw_line(Vector2(stove_rect.position.x + 56.0, stove_rect.position.y + 40.0), Vector2(stove_rect.position.x + 56.0, stove_rect.position.y + 84.0), Color("#8a837a"), 2.2)
	draw_circle(Vector2(stove_rect.position.x + 56.0, stove_rect.position.y + 88.0), 8.0, Color("#736d66"))
	draw_rect(Rect2(stove_rect.position.x + 78.0, stove_rect.position.y + 48.0, 12.0, 26.0), Color("#7d4f38"))
	draw_rect(Rect2(stove_rect.position.x + 96.0, stove_rect.position.y + 52.0, 11.0, 22.0), Color("#c2b494"))

	# 灶台台面
	var counter_y: float = stove_rect.end.y - 46.0
	draw_rect(Rect2(stove_rect.position.x, counter_y, stove_rect.size.x, 46.0), Color("#252d30"))
	draw_line(Vector2(stove_rect.position.x, counter_y), Vector2(stove_rect.end.x, counter_y), Color("#586569"), 2.0)

	var cx: float = stove_rect.position.x + 196.0
	if _phase < 3:
		# 燃气炉架
		draw_rect(Rect2(cx - 72.0, counter_y - 12.0, 144.0, 14.0), Color("#181f22"))
		draw_rect(Rect2(cx - 56.0, counter_y - 18.0, 112.0, 6.0), Color("#363e42"))

		# 跃动燃气火苗（随步骤与颠勺增强）
		var flame_scale: float = (0.95 if _phase == 0 else (1.30 if _phase == 1 else 0.80)) + _sizzle_boost * 0.35
		for fi in 9:
			var fx: float = cx - 44.0 + float(fi) * 11.0
			var flick: float = 0.78 + 0.28 * sin(_elapsed * 16.0 + float(fi) * 1.45)
			var fh: float = 17.0 * flame_scale * flick
			draw_colored_polygon(PackedVector2Array([
				Vector2(fx - 5.5, counter_y - 16.0),
				Vector2(fx + 5.5, counter_y - 16.0),
				Vector2(fx + sin(_elapsed * 12.0 + float(fi)) * 2.5, counter_y - 16.0 - fh),
			]), Color("#e88a38", 0.84))
			draw_colored_polygon(PackedVector2Array([
				Vector2(fx - 3.2, counter_y - 16.0),
				Vector2(fx + 3.2, counter_y - 16.0),
				Vector2(fx, counter_y - 16.0 - fh * 0.56),
			]), Color("#6bc7f2", 0.90))

		# 老铁锅与木柄（颠勺时抬起微倾）
		var toss_lift: float = sin(_wok_toss_t * PI) * 18.0
		var toss_tilt: float = sin(_wok_toss_t * PI) * -0.14
		var wok_pivot: Vector2 = Vector2(cx, counter_y - 26.0 - toss_lift)
		draw_set_transform(wok_pivot, toss_tilt, Vector2.ONE)

		# 木质长锅柄
		draw_colored_polygon(PackedVector2Array([
			Vector2(66.0, -14.0),
			Vector2(132.0, -28.0),
			Vector2(135.0, -17.0),
			Vector2(68.0, -5.0),
		]), Color("#8c5e3c"))
		draw_line(Vector2(70.0, -12.0), Vector2(130.0, -24.0), Color("#b58359"), 1.6)

		# 铸铁大圆弧锅身
		var wok_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-82.0, -16.0),
			Vector2(-68.0, 8.0),
			Vector2(-38.0, 20.0),
			Vector2(38.0, 20.0),
			Vector2(68.0, 8.0),
			Vector2(82.0, -16.0),
		])
		draw_colored_polygon(wok_pts, Color("#1f2529"))
		draw_polyline(wok_pts, Color("#49545c"), 2.0)
		# 锅内油亮底面与正在翻炒的食材色块
		draw_set_transform(wok_pivot + Vector2(0.0, -14.0), toss_tilt, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, 76.0, Color("#2f373c"))
		draw_circle(Vector2.ZERO, 60.0, Color("#6e532b", 0.55))
		var pal: Array[Color] = _dish_palette()
		for di in 12:
			var ang: float = float(di) * 0.55 + _elapsed * 0.6
			var dist: float = 14.0 + fmod(float(di) * 13.7, 36.0)
			var dx: float = cos(ang) * dist
			var dy: float = sin(ang) * dist
			draw_circle(Vector2(dx, dy), 7.5, pal[di % pal.size()])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# 总结阶段：温润白瓷盘盛好成品菜
		var plate_pt: Vector2 = Vector2(cx, counter_y - 10.0)
		draw_set_transform(plate_pt, 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2(0.0, 8.0), 82.0, Color(0.03, 0.04, 0.05, 0.45))
		draw_circle(Vector2.ZERO, 80.0, Color("#ebe3d3"))
		draw_arc(Vector2.ZERO, 76.0, 0.0, TAU, 36, Color("#739099", 0.72), 2.6)
		draw_circle(Vector2.ZERO, 58.0, Color("#ded3be"))
		var pal: Array[Color] = _dish_palette()
		for ci in 18:
			var ang: float = float(ci) * 1.1
			var rr: float = 10.0 + fmod(float(ci) * 9.3, 38.0)
			draw_circle(Vector2(cos(ang) * rr, sin(ang) * rr), 10.5, pal[ci % pal.size()])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 锅内翻飞的彩色食材丁
	for fb in _food_bits:
		var fx: float = float(fb.get("x", 0.0))
		var fy: float = float(fb.get("y", 0.0)) + y_off
		var sz: float = float(fb.get("size", 4.5))
		var rot: float = float(fb.get("rot", 0.0))
		var col: Color = fb.get("color", UiChrome.GOLD) as Color
		draw_set_transform(Vector2(fx, fy), rot, Vector2.ONE)
		draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz * 0.8), col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 飞溅热油金星
	for sp in _oil_sparks:
		var sx: float = float(sp.get("x", 0.0))
		var sy: float = float(sp.get("y", 0.0)) + y_off
		var life: float = float(sp.get("life", 0.0))
		var max_l: float = maxf(0.01, float(sp.get("max_life", 0.4)))
		var alpha: float = clampf(1.0 - life / max_l, 0.0, 1.0)
		var col: Color = sp.get("color", UiChrome.GOLD_BRIGHT) as Color
		draw_circle(Vector2(sx, sy), 2.3, Color(col, alpha))

	# 袅袅上升的半透明蒸汽云团
	for st in _steam_puffs:
		var sx: float = float(st.get("x", 0.0))
		var sy: float = float(st.get("y", 0.0)) + y_off
		var rad: float = float(st.get("r", 12.0))
		var life: float = float(st.get("life", 0.0))
		var max_l: float = maxf(0.01, float(st.get("max_life", 1.5)))
		var frac: float = life / max_l
		var alpha: float = sin(frac * PI) * 0.24
		if sy > stove_rect.position.y + 6.0:
			draw_circle(Vector2(sx, sy), rad, Color("#f7efe1", alpha))

	draw_rect(stove_rect, Color(UiChrome.GOLD_DIM, 0.72), false, 1.3)

	# 右侧：妈妈的暖语卡片
	var quote_rect: Rect2 = Rect2(stove_rect.end.x + 12.0, r.position.y, r.end.x - stove_rect.end.x - 12.0, r.size.y)
	draw_rect(quote_rect, Color("#1b262b", 0.94))
	draw_rect(quote_rect, Color(UiChrome.GOLD_DIM, 0.65), false, 1.2)
	UiChrome.draw_corner_flourishes(self, quote_rect, Color(UiChrome.GOLD, 0.65), 7.0, 1.3)

	# 妈妈简笔暖色头像徽章
	var av_c: Vector2 = Vector2(quote_rect.position.x + 42.0, quote_rect.position.y + 42.0)
	draw_circle(av_c, 22.0, Color("#2c3b41"))
	draw_arc(av_c, 22.0, 0.0, TAU, 24, Color(UiChrome.GOLD, 0.72), 1.4)
	# 盘发与圆润脸庞、围裙领口
	draw_circle(av_c + Vector2(0.0, -14.0), 7.5, Color("#2b2624"))
	draw_circle(av_c + Vector2(0.0, -2.0), 10.5, Color("#e8cbb0"))
	draw_arc(av_c + Vector2(0.0, -4.0), 10.8, PI * 1.05, PI * 1.95, 16, Color("#332d2a"), 3.6)
	draw_colored_polygon(PackedVector2Array([
		av_c + Vector2(-12.0, 16.0),
		av_c + Vector2(12.0, 16.0),
		av_c + Vector2(9.0, 8.0),
		av_c + Vector2(-9.0, 8.0),
	]), Color("#b86b58"))

	if _font != null:
		draw_string(_font, Vector2(quote_rect.position.x + 74.0, quote_rect.position.y + 38.0), "妈妈", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiChrome.GOLD_BRIGHT)
		draw_string(_font, Vector2(quote_rect.position.x + 74.0, quote_rect.position.y + 56.0), "站在灶台边", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		draw_line(
			Vector2(quote_rect.position.x + 16.0, quote_rect.position.y + 74.0),
			Vector2(quote_rect.end.x - 16.0, quote_rect.position.y + 74.0),
			Color(UiChrome.GOLD_DIM, 0.38),
			1.0
		)
		var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
		draw_multiline_string(
			_font,
			Vector2(quote_rect.position.x + 16.0, quote_rect.position.y + 98.0),
			_mama_quote,
			HORIZONTAL_ALIGNMENT_LEFT,
			quote_rect.size.x - 32.0,
			14,
			5,
			UiChrome.PAPER,
			wrap_flags
		)


func _draw_phase_pills(y_off: float) -> void:
	if _font == null:
		return
	var pill_w: float = 200.0
	var gap: float = 14.0
	var start_x: float = 480.0 - (pill_w * 3.0 + gap * 2.0) * 0.5
	var py: float = 348.0 + y_off

	for i in 3:
		var px: float = start_x + float(i) * (pill_w + gap)
		var rect: Rect2 = Rect2(px, py, pill_w, 24.0)
		var res: int = _phase_results[i]
		var active: bool = (_phase == i)
		var bg: Color = Color(UiChrome.GOLD, 0.22) if active else (Color("#273b33", 0.85) if res == 1 else Color("#1b252a", 0.85))
		var bd: Color = UiChrome.GOLD_BRIGHT if active else (ThemeKit.GREEN if res == 1 else Color(UiChrome.GOLD_DIM, 0.45))
		draw_rect(rect, bg)
		draw_rect(rect, bd, false, 1.1)
		var suffix: String = " ✓" if res == 1 else (" ·" if res == 0 else "")
		var col: Color = UiChrome.GOLD_BRIGHT if active else (UiChrome.PAPER if res >= 0 else UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(rect.position.x, rect.position.y + 16.5), PHASE_TITLES[i] + suffix, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, col)


func _draw_heat_bar(y_off: float) -> void:
	var b: Rect2 = Rect2(HEAT_RECT.position.x, HEAT_RECT.position.y + y_off, HEAT_RECT.size.x, HEAT_RECT.size.y)
	draw_rect(b, Color("#182127"))

	# 温度色带：文火微蓝 -> 中火暖橙 -> 过火赤红
	draw_rect(Rect2(b.position.x + 2.0, b.position.y + 4.0, b.size.x * 0.30, b.size.y - 8.0), Color("#36596e", 0.65))
	draw_rect(Rect2(b.position.x + b.size.x * 0.30, b.position.y + 4.0, b.size.x * 0.42, b.size.y - 8.0), Color("#a86c36", 0.55))
	draw_rect(Rect2(b.position.x + b.size.x * 0.72, b.position.y + 4.0, b.size.x * 0.28 - 2.0, b.size.y - 8.0), Color("#8c3b32", 0.65))

	var idx: int = clampi(_phase, 0, 2)
	var center: float = SWEET_CENTERS[idx]
	var half_w: float = SWEET_HALF_W[idx]
	var sx0: float = b.position.x + (center - half_w) * b.size.x
	var sw: float = half_w * 2.0 * b.size.x
	var sweet_rect: Rect2 = Rect2(sx0, b.position.y + 2.0, sw, b.size.y - 4.0)
	draw_rect(sweet_rect, Color(UiChrome.GOLD, 0.62))
	draw_rect(sweet_rect, UiChrome.GOLD_BRIGHT, false, 1.5)

	var show_pos: float = _cursor_pos if (_phase < 3 and not _waiting_next) else _locked_pos
	if _phase >= 3:
		show_pos = center
	var px: float = b.position.x + clampf(show_pos, 0.02, 0.98) * b.size.x
	draw_rect(Rect2(px - 3.5, b.position.y - 4.0, 7.0, b.size.y + 8.0), UiChrome.PAPER)
	draw_rect(Rect2(px - 3.5, b.position.y - 4.0, 7.0, b.size.y + 8.0), UiChrome.INK_DEEP, false, 1.1)

	if _lock_flash > 0.02:
		draw_rect(b.grow(2.0), Color(UiChrome.GOLD_BRIGHT, _lock_flash * 0.55), false, 2.0)

	draw_rect(b, Color(UiChrome.GOLD_DIM, 0.80), false, 1.3)

	if _font != null:
		draw_string(_font, Vector2(b.position.x + 6.0, b.position.y + 19.0), "火偏小", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(sx0, b.position.y + 19.0), "最佳火候", HORIZONTAL_ALIGNMENT_CENTER, sw, 12, UiChrome.INK_DEEP)
		draw_string(_font, Vector2(b.end.x - 42.0, b.position.y + 19.0), "火过旺", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)


func _draw_feedback_and_footer(card: Rect2, y_off: float) -> void:
	if _font == null:
		return
	draw_string(
		_font,
		Vector2(card.position.x + 28.0, 444.0 + y_off),
		_feedback_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		card.size.x - 56.0,
		15,
		_feedback_color
	)

	var hx: float = card.position.x + 24.0
	var hy: float = card.end.y - 24.0
	var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Space", 10, _phase < 3 and not _waiting_next)
	hx += w1 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "或点击灶台下料 / 颠勺", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
	hx += 144.0
	var w2: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Esc", 10, false)
	hx += w2 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "离开厨房", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
