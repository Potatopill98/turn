extends Control

## 老镇帮手日常小游戏（100% 程序化 2D）：
## - 模式 "zhou_cardboard"：废品站 · 帮老周捆纸壳（折平 4 只瓦楞纸箱 + 第 5 步尼龙绳收紧打结）
## - 模式 "chen_stock"：老陈小卖部 · 帮陈叔理货（6 件来货按 [1] 冰柜饮品 / [2] 零食糖果 / [3] 日用调料 归架）

signal finished(mode: String, score: int)
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")

const CARD_RECT: Rect2 = Rect2(120.0, 58.0, 720.0, 484.0)
const STAGE_RECT: Rect2 = Rect2(146.0, 118.0, 668.0, 246.0)
const ZHOU_BAR_RECT: Rect2 = Rect2(166.0, 382.0, 628.0, 30.0)

const CHEN_SHELF_TITLES: Array[String] = [
	"[1] 冰柜饮品",
	"[2] 零食糖果",
	"[3] 日用调料",
]

const CHEN_GOODS: Array[Dictionary] = [
	{"name": "橘子汽水", "cat": 0, "kind": "orange_soda", "sub": "玻璃瓶 · 橘味气泡"},
	{"name": "金桔糖", "cat": 1, "kind": "kumquat_candy", "sub": "老式铁盒 · 酸甜润喉"},
	{"name": "精制食盐", "cat": 2, "kind": "salt_bag", "sub": "蓝白盐袋 · 厨房常备"},
	{"name": "北冰洋汽水", "cat": 0, "kind": "arctic_soda", "sub": "冰镇汽水 · 进冰柜"},
	{"name": "麦芽糖", "cat": 1, "kind": "malt_candy", "sub": "竹签糖罐 · 甜软拉丝"},
	{"name": "老抽酱油", "cat": 2, "kind": "soy_bottle", "sub": "深棕玻璃瓶 · 灶台提色"},
]

const ZHOU_BOX_LABELS: Array[String] = [
	"罐头纸箱",
	"汽水外箱",
	"旧书快递箱",
	"零件瓦楞箱",
]

var _font: Font = null
var _sfx: AudioStreamPlayer = null
var _built: bool = false

var _mode: String = "zhou_cardboard"
var _score: int = 0
var _done: bool = false
var _elapsed: float = 0.0
var _open_t: float = 0.0

# 老周捆纸壳状态
var _zhou_step: int = 0 # 0..3 压平纸箱, 4 尼龙绳打结, 5 完成
var _zhou_stack: Array[Dictionary] = [] # {"tilt": float, "neat": bool, "label": String}
var _zhou_bar_phase: float = 0.0
var _zhou_bar_pos: float = 0.5
var _zhou_lock_pos: float = 0.5
var _zhou_lock_flash: float = 0.0
var _zhou_fold_anim: float = 0.0
var _zhou_pending_layer: Dictionary = {}
var _zhou_cinch_anim: float = 0.0
var _zhou_knot_snug: bool = false
var _zhou_nod_t: float = 0.0
var _zhou_waiting: bool = false
var _zhou_wait_timer: float = 0.0
var _zhou_quote: String = "纸箱角压实了，待会儿捆上白尼龙绳才不散架。"
var _feedback_text: String = ""
var _feedback_color: Color = UiChrome.PAPER

# 陈叔理货状态
var _chen_index: int = 0
var _chen_shelf_items: Array = [[], [], []]
var _chen_results: Array[int] = []
var _chen_fly_active: bool = false
var _chen_fly_t: float = 0.0
var _chen_fly_from: Vector2 = Vector2.ZERO
var _chen_fly_to: Vector2 = Vector2.ZERO
var _chen_fly_item: Dictionary = {}
var _chen_fly_target_shelf: int = 0
var _chen_shelf_flash: Array[float] = [0.0, 0.0, 0.0]
var _chen_quote: String = "刚卸的货全堆柜台上了，帮叔按架子归归类吧。"

# 粒子火花
var _sparkles: Array[Dictionary] = []

# UI 按钮
var _close_btn: Button = null
var _zhou_action_btn: Button = null
var _chen_btns: Array[Button] = []
var _confirm_btn: Button = null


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


func setup_mode(p_mode: String) -> void:
	_mode = "chen_stock" if p_mode == "chen_stock" else "zhou_cardboard"
	_score = 0
	_done = false
	_sparkles.clear()

	if _mode == "zhou_cardboard":
		_zhou_step = 0
		_zhou_stack.clear()
		_zhou_bar_phase = randf_range(0.0, TAU)
		_zhou_bar_pos = 0.5
		_zhou_lock_flash = 0.0
		_zhou_fold_anim = 0.0
		_zhou_pending_layer = {}
		_zhou_cinch_anim = 0.0
		_zhou_knot_snug = false
		_zhou_nod_t = 0.0
		_zhou_waiting = false
		_zhou_wait_timer = 0.0
		_zhou_quote = "慢点折，折痕对齐了，待会儿捆上尼龙绳才紧实。"
		_feedback_text = "第 1/4 只纸箱：在金色对齐区内按空格或点击压平！"
		_feedback_color = UiChrome.PAPER
	else:
		_chen_index = 0
		_chen_shelf_items = [[], [], []]
		_chen_results.clear()
		_chen_fly_active = false
		_chen_fly_t = 0.0
		_chen_shelf_flash = [0.0, 0.0, 0.0]
		_chen_quote = "刚卸的六样货堆柜台上了，按 [1][2][3] 或直接点货架归位。"
		_feedback_text = "来货 1/6：把「橘子汽水」放进对应的货架！"
		_feedback_color = UiChrome.PAPER

	if _built:
		_refresh_ui()
	queue_redraw()


func complete_for_test(score: int = 6) -> void:
	_score = score
	_done = true
	if _mode == "zhou_cardboard":
		_zhou_step = 5
		_zhou_waiting = false
		_zhou_pending_layer = {}
		if _zhou_stack.is_empty():
			for bi in ZHOU_BOX_LABELS.size():
				_zhou_stack.append({"tilt": 0.0, "neat": true, "label": ZHOU_BOX_LABELS[bi]})
		_zhou_cinch_anim = 1.0
		_zhou_knot_snug = true
		_zhou_quote = "嗯，捆得结实，搬上三轮车一路不散。"
		_feedback_text = "四层瓦楞纸壳捆扎齐整！（评分 %d）" % _score
	else:
		_chen_index = CHEN_GOODS.size()
		_chen_fly_active = false
		_chen_quote = "利索！歇口气吧，冰柜边那瓶橘子汽水自己拿。"
		_feedback_text = "小卖部六样来货全部归架！（归对 %d / 6）" % _score
	_feedback_color = UiChrome.GOLD_BRIGHT
	if _built:
		_refresh_ui()
	queue_redraw()
	finished.emit(_mode, score)


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("返回 (Esc)", 13, 98.0, 30.0)
	_close_btn.position = Vector2(CARD_RECT.end.x - 116.0, CARD_RECT.position.y + 13.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_on_close_pressed)
	add_child(_close_btn)

	_zhou_action_btn = ThemeKit.make_button("压平纸箱 (Space)", 15, 224.0, 38.0)
	_zhou_action_btn.position = Vector2(368.0, 456.0)
	_zhou_action_btn.focus_mode = Control.FOCUS_NONE
	_zhou_action_btn.pressed.connect(_on_zhou_action_pressed)
	add_child(_zhou_action_btn)

	_chen_btns.clear()
	var btn_w: float = 196.0
	var gap: float = 18.0
	var start_x: float = 480.0 - (btn_w * 3.0 + gap * 2.0) * 0.5
	for i in 3:
		var shelf_idx: int = i
		var b: Button = ThemeKit.make_button(CHEN_SHELF_TITLES[i], 14, btn_w, 38.0)
		b.position = Vector2(start_x + float(i) * (btn_w + gap), 456.0)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _on_chen_shelf_chosen(shelf_idx))
		add_child(b)
		_chen_btns.append(b)

	_confirm_btn = ThemeKit.make_button("拍拍灰收工", 15, 224.0, 38.0)
	_confirm_btn.position = Vector2(368.0, 456.0)
	_confirm_btn.focus_mode = Control.FOCUS_NONE
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	add_child(_confirm_btn)


func _refresh_ui() -> void:
	if not _built:
		return
	var is_zhou: bool = (_mode == "zhou_cardboard")
	_zhou_action_btn.visible = is_zhou and not _done
	_zhou_action_btn.disabled = _zhou_waiting or _done
	if is_zhou and not _done:
		_zhou_action_btn.text = "拉紧打结 (Space)" if _zhou_step == 4 else "压平纸箱 (Space)"

	for i in _chen_btns.size():
		var b: Button = _chen_btns[i]
		b.visible = (not is_zhou) and (not _done)
		b.disabled = _chen_fly_active or _done

	_confirm_btn.visible = _done
	_confirm_btn.text = "拍拍灰收工" if is_zhou else "拍手算理完"


func _play_sfx(path: String, vol_db: float = -11.0, pitch: float = 1.0) -> void:
	if _sfx == null or not ResourceLoader.exists(path):
		return
	var res: Resource = load(path)
	if res is AudioStream:
		_sfx.stream = res as AudioStream
		_sfx.volume_db = vol_db
		_sfx.pitch_scale = pitch
		_sfx.play()


func _shelf_rect(idx: int, y_off: float = 0.0) -> Rect2:
	var gap: float = 14.0
	var sw: float = (STAGE_RECT.size.x - gap * 2.0) / 3.0
	var sx: float = STAGE_RECT.position.x + float(idx) * (sw + gap)
	return Rect2(sx, STAGE_RECT.position.y + 8.0 + y_off, sw, 126.0)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE:
				_consume_input()
				_on_close_pressed()
			elif _mode == "zhou_cardboard" and not _done:
				if kev.keycode == KEY_SPACE:
					_consume_input()
					_on_zhou_action_pressed()
			elif _mode == "chen_stock" and not _done:
				if kev.keycode == KEY_1 or kev.keycode == KEY_KP_1:
					_consume_input()
					_on_chen_shelf_chosen(0)
				elif kev.keycode == KEY_2 or kev.keycode == KEY_KP_2:
					_consume_input()
					_on_chen_shelf_chosen(1)
				elif kev.keycode == KEY_3 or kev.keycode == KEY_KP_3:
					_consume_input()
					_on_chen_shelf_chosen(2)
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT and not _done:
			if _mode == "zhou_cardboard":
				if STAGE_RECT.has_point(mev.position) or ZHOU_BAR_RECT.grow(10.0).has_point(mev.position):
					_consume_input()
					_on_zhou_action_pressed()
			else:
				for i in 3:
					if _shelf_rect(i, 0.0).has_point(mev.position):
						_consume_input()
						_on_chen_shelf_chosen(i)
						break


func _consume_input() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	closed.emit()


func _on_confirm_pressed() -> void:
	_play_sfx("res://audio/prologue/page.wav", -12.0, 1.0)
	var final_score: int = _score
	if _mode == "zhou_cardboard":
		final_score = clampi(maxi(1, _score), 1, 5)
	finished.emit(_mode, final_score)


func _on_zhou_action_pressed() -> void:
	if _done or _zhou_waiting:
		return
	_zhou_lock_pos = _zhou_bar_pos
	_zhou_lock_flash = 1.0
	var dist: float = absf(_zhou_lock_pos - 0.5)

	if _zhou_step < 4:
		var neat: bool = dist <= 0.24
		if neat:
			_score += 1
			_feedback_text = "压得平平整整！(+1 齐整叠放)"
			_feedback_color = UiChrome.GOLD_BRIGHT
			_zhou_quote = "手劲挺匀，这折痕一压就服帖。"
			_zhou_nod_t = 1.0
			_play_sfx("res://audio/prologue/page.wav", -9.0, 0.92 + float(_zhou_step) * 0.06)
		else:
			_feedback_text = "边角略歪了半寸，也稳稳叠上去了"
			_feedback_color = UiChrome.PAPER
			_zhou_quote = "没事，压实了就行，待会儿用绳子兜住。"
			_play_sfx("res://audio/prologue/stone.wav", -13.0, 0.88)

		var tilt: float = 0.0 if neat else randf_range(-0.045, 0.045)
		_zhou_pending_layer = {
			"tilt": tilt,
			"neat": neat,
			"label": ZHOU_BOX_LABELS[_zhou_step],
		}
		_zhou_fold_anim = 0.01
		_spawn_sparkles(Vector2(STAGE_RECT.position.x + 220.0, STAGE_RECT.position.y + 165.0 - float(_zhou_stack.size() + 1) * 14.0), 10 if neat else 4)
		_zhou_waiting = true
		_zhou_wait_timer = 0.54
	elif _zhou_step == 4:
		var snug: bool = dist <= 0.18
		_zhou_knot_snug = snug
		if snug:
			_score += 1
			_feedback_text = "白尼龙绳咔哒勒紧，结打得牢靠！(+1)"
			_feedback_color = UiChrome.GOLD_BRIGHT
			_zhou_quote = "嗯……老周朝你轻轻点了点头：「这样拎上三轮车一路不散。」"
			_play_sfx("res://audio/prologue/page.wav", -9.0, 1.22)
		else:
			_feedback_text = "尼龙绳绕两圈系好了，拎起来照样稳当"
			_feedback_color = UiChrome.PAPER
			_zhou_quote = "老周伸手又替你拽了半寸线头，轻轻点了点头：「妥了。」"
			_play_sfx("res://audio/prologue/page.wav", -11.0, 0.95)

		_zhou_cinch_anim = 0.01
		_zhou_nod_t = 1.2
		_spawn_sparkles(Vector2(STAGE_RECT.position.x + 220.0, STAGE_RECT.position.y + 132.0), 16 if snug else 8)
		_zhou_waiting = true
		_zhou_wait_timer = 0.82

	_refresh_ui()
	queue_redraw()


func _on_chen_shelf_chosen(shelf_idx: int) -> void:
	if _done or _chen_fly_active or _chen_index >= CHEN_GOODS.size():
		return
	var item: Dictionary = CHEN_GOODS[_chen_index]
	var expected: int = int(item.get("cat", 0))
	var item_name: String = str(item.get("name", ""))
	var correct: bool = (shelf_idx == expected)

	if correct:
		_score += 1
		_chen_results.append(1)
		_feedback_text = "归架准确！「%s」放进了%s" % [item_name, CHEN_SHELF_TITLES[expected]]
		_feedback_color = UiChrome.GOLD_BRIGHT
		_chen_shelf_flash[expected] = 1.0
		var praises: Array[String] = [
			"手脚挺利索嘛，没忘咱小卖部这老摆法。",
			"对头！这瓶摆靠前，街坊一眼就能瞧见。",
			"行啊，比前些年个儿高了，上层货架顺手就够着。",
		]
		_chen_quote = praises[_chen_index % praises.size()]
		_play_sfx("res://audio/prologue/page.wav", -10.0, 1.08 + float(_score) * 0.03)
	else:
		_chen_results.append(0)
		_feedback_text = "放岔啦，陈叔笑着把「%s」挪回了%s" % [item_name, CHEN_SHELF_TITLES[expected]]
		_feedback_color = UiChrome.PAPER
		if expected == 0:
			_chen_quote = "哎，汽水搁外头可不冰咯，来，塞进一号冰柜去。"
		elif expected == 1:
			_chen_quote = "糖罐子得放二号零食架，不然放学的小娃儿找不着。"
		else:
			_chen_quote = "调料挪三号架——别把酱油冻进冰柜成冰坨咯。"
		_play_sfx("res://audio/prologue/stone.wav", -12.0, 0.86)

	var target_r: Rect2 = _shelf_rect(expected, 0.0)
	var existing_arr: Array = _chen_shelf_items[expected] as Array
	var slot_offset_x: float = 56.0 + float(existing_arr.size()) * 86.0
	_chen_fly_active = true
	_chen_fly_t = 0.0
	_chen_fly_from = Vector2(STAGE_RECT.position.x + 68.0, STAGE_RECT.position.y + 228.0)
	_chen_fly_to = Vector2(target_r.position.x + slot_offset_x, target_r.end.y - 22.0)
	_chen_fly_item = item
	_chen_fly_target_shelf = expected
	_refresh_ui()
	queue_redraw()


func _spawn_sparkles(center: Vector2, count: int) -> void:
	for i in count:
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(35.0, 110.0)
		_sparkles.append({
			"x": center.x + randf_range(-20.0, 20.0),
			"y": center.y + randf_range(-12.0, 12.0),
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd - 24.0,
			"life": 0.0,
			"max_life": randf_range(0.38, 0.68),
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	_open_t = minf(1.0, _open_t + delta * 5.8)

	if _mode == "zhou_cardboard":
		if _zhou_lock_flash > 0.0:
			_zhou_lock_flash = maxf(0.0, _zhou_lock_flash - delta * 2.4)
		if _zhou_fold_anim > 0.0 and _zhou_fold_anim < 1.0:
			_zhou_fold_anim = minf(1.0, _zhou_fold_anim + delta * 2.4)
		if _zhou_nod_t > 0.0:
			_zhou_nod_t = maxf(0.0, _zhou_nod_t - delta * 1.8)
		if _zhou_cinch_anim > 0.0 and _zhou_cinch_anim < 1.0:
			_zhou_cinch_anim = minf(1.0, _zhou_cinch_anim + delta * 2.6)

		if not _done:
			if not _zhou_waiting:
				var spd: float = 2.95 if _zhou_step == 4 else (2.25 + float(_zhou_step) * 0.18)
				_zhou_bar_phase += delta * spd
				_zhou_bar_pos = 0.5 + 0.45 * sin(_zhou_bar_phase)
			else:
				_zhou_wait_timer -= delta
				if _zhou_wait_timer <= 0.0:
					_zhou_waiting = false
					if not _zhou_pending_layer.is_empty():
						_zhou_stack.append(_zhou_pending_layer)
						_zhou_pending_layer = {}
					_zhou_fold_anim = 0.0
					_zhou_step += 1
					if _zhou_step >= 5:
						_done = true
						var final_s: int = clampi(maxi(1, _score), 1, 5)
						_score = final_s
						_feedback_text = "整整齐齐一大摞纸壳捆好啦！（整洁度 %d / 5）" % final_s
						_feedback_color = UiChrome.GOLD_BRIGHT
					elif _zhou_step == 4:
						_zhou_bar_phase = randf_range(0.0, TAU)
						_feedback_text = "最后一步：绕上白尼龙绳，在收紧区内按空格打结！"
						_feedback_color = UiChrome.GOLD
						_zhou_quote = "四层齐活了。拉紧白绳子，一口气打个活扣。"
					else:
						_zhou_bar_phase = randf_range(0.0, TAU)
						_feedback_text = "第 %d/4 只纸箱（%s）：看准金色对齐区压平！" % [_zhou_step + 1, ZHOU_BOX_LABELS[_zhou_step]]
						_feedback_color = UiChrome.PAPER
					_refresh_ui()
	else:
		for i in 3:
			if _chen_shelf_flash[i] > 0.0:
				_chen_shelf_flash[i] = maxf(0.0, _chen_shelf_flash[i] - delta * 2.0)

		if _chen_fly_active:
			_chen_fly_t += delta * 2.8
			if _chen_fly_t >= 1.0:
				_chen_fly_active = false
				var arr: Array = _chen_shelf_items[_chen_fly_target_shelf] as Array
				arr.append(_chen_fly_item)
				_spawn_sparkles(_chen_fly_to, 8)
				_chen_index += 1
				if _chen_index >= CHEN_GOODS.size():
					_done = true
					_feedback_text = "六样来货全理顺啦！归对 %d / 6 样" % _score
					_feedback_color = UiChrome.GOLD_BRIGHT
					if _score >= 5:
						_chen_quote = "「手脚真利索！歇会儿吧，冰柜边橘子汽水自己拿一瓶喝。」"
					else:
						_chen_quote = "「货架清爽多了，忙活这一通也该歇口气，坐凳子上喝口凉白开。」"
				else:
					var next_item: Dictionary = CHEN_GOODS[_chen_index]
					_feedback_text = "来货 %d/6：把「%s」归到对应货架" % [_chen_index + 1, str(next_item.get("name", ""))]
					_feedback_color = UiChrome.PAPER
				_refresh_ui()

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
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.04, 0.05, 0.06, 0.78 * k))
	draw_circle(Vector2(480.0, 300.0), 385.0, Color(0.84, 0.68, 0.44, 0.06 * k))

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
		var title: String = "废品站 · 帮老周捆纸壳" if _mode == "zhou_cardboard" else "老陈小卖部 · 帮陈叔理货"
		draw_string(_font, Vector2(card.position.x + 38.0, card.position.y + 33.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiChrome.GOLD_BRIGHT)
		var stat: String = ""
		if _mode == "zhou_cardboard":
			var shown_step: int = mini(_zhou_step + 1, 5)
			stat = "步骤 %d / 5   ·   齐整评分 %d / 5" % [shown_step, _score]
		else:
			stat = "已理货 %d / 6   ·   归对 %d 件" % [_chen_index, _score]
		draw_string(_font, Vector2(card.position.x + 286.0, card.position.y + 32.0), stat, HORIZONTAL_ALIGNMENT_LEFT, 310.0, 13, UiChrome.PAPER_DIM)

	if _mode == "zhou_cardboard":
		_draw_zhou_stage(y_off)
		_draw_zhou_bar(y_off)
	else:
		_draw_chen_stage(y_off)
		_draw_chen_pips(y_off)

	# 闪光粒子
	for sp in _sparkles:
		var sx: float = float(sp.get("x", 0.0))
		var sy: float = float(sp.get("y", 0.0)) + y_off
		var life: float = float(sp.get("life", 0.0))
		var max_l: float = maxf(0.01, float(sp.get("max_life", 0.5)))
		var alpha: float = clampf(1.0 - life / max_l, 0.0, 1.0)
		UiChrome.draw_diamond(self, Vector2(sx, sy), 3.4 * alpha + 1.0, Color(UiChrome.GOLD_BRIGHT, alpha))

	if _font != null:
		draw_string(
			_font,
			Vector2(card.position.x + 28.0, 438.0 + y_off),
			_feedback_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			card.size.x - 56.0,
			14,
			_feedback_color
		)
	_draw_footer_hints(card)


func _draw_zhou_stage(y_off: float) -> void:
	var r: Rect2 = Rect2(STAGE_RECT.position.x, STAGE_RECT.position.y + y_off, STAGE_RECT.size.x, STAGE_RECT.size.y)
	var work_w: float = 418.0
	var work: Rect2 = Rect2(r.position.x, r.position.y, work_w, r.size.y)

	# 废品站铁皮棚与水泥地背景
	draw_rect(work, Color("#2c3234"))
	# 棚顶波纹铁皮斜线
	for ri in 14:
		var rx: float = work.position.x + float(ri) * 32.0
		draw_line(Vector2(rx, work.position.y), Vector2(rx + 18.0, work.position.y + 26.0), Color("#3d4649", 0.55), 3.0)
	draw_rect(Rect2(work.position.x, work.position.y + 26.0, work.size.x, 4.0), Color("#4f5a5e"))
	# 背景捆好的旧报纸堆剪影
	draw_rect(Rect2(work.position.x + 18.0, work.end.y - 108.0, 62.0, 56.0), Color("#434946"))
	draw_line(Vector2(work.position.x + 49.0, work.end.y - 108.0), Vector2(work.position.x + 49.0, work.end.y - 52.0), Color("#b5b0a4", 0.45), 1.4)
	draw_rect(Rect2(work.end.x - 74.0, work.end.y - 96.0, 54.0, 44.0), Color("#4c4338"))
	# 水泥工作垫
	var floor_y: float = work.end.y - 52.0
	draw_rect(Rect2(work.position.x, floor_y, work.size.x, 52.0), Color("#383c3d"))
	draw_line(Vector2(work.position.x, floor_y), Vector2(work.end.x, floor_y), Color("#5c6365"), 2.0)

	# 中央已压平的瓦楞纸壳堆（含波纹横截面纹理）
	var stack_cx: float = work.position.x + 210.0
	var stack_base_y: float = floor_y + 12.0
	var squeeze: float = _zhou_cinch_anim * 5.0
	var layer_h: float = 17.0 - _zhou_cinch_anim * 1.4
	var slab_w: float = 198.0

	for li in _zhou_stack.size():
		var layer: Dictionary = _zhou_stack[li]
		var tilt: float = float(layer.get("tilt", 0.0))
		var neat: bool = bool(layer.get("neat", true))
		var ly: float = stack_base_y - float(li) * layer_h - layer_h * 0.5
		draw_set_transform(Vector2(stack_cx, ly), tilt, Vector2.ONE)
		# 牛皮纸正面与顶边
		draw_rect(Rect2(-slab_w * 0.5, -layer_h * 0.5, slab_w, layer_h), Color("#b08456"))
		draw_rect(Rect2(-slab_w * 0.5, -layer_h * 0.5, slab_w, 4.0), Color("#cca172"))
		draw_rect(Rect2(-slab_w * 0.5, -layer_h * 0.5, slab_w, layer_h), Color("#6e4d2d"), false, 1.1)
		# 瓦楞芯孔细纹
		var fx: float = -slab_w * 0.5 + 8.0
		while fx < slab_w * 0.5 - 6.0:
			draw_line(Vector2(fx, -1.0), Vector2(fx + 3.0, 4.0), Color("#7a5735", 0.72), 1.2)
			fx += 10.0
		# 中央封箱透明胶带痕
		draw_rect(Rect2(-18.0, -layer_h * 0.5, 36.0, 4.0), Color("#e5d5b3", 0.55))
		if neat:
			draw_circle(Vector2(slab_w * 0.5 - 10.0, 0.0), 3.0, Color(UiChrome.GOLD_BRIGHT, 0.75))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 当前待折的立体敞口纸箱（步骤 0..3 且未等待时）
	if _zhou_step < 4 and not _done:
		var fold_p: float = _zhou_fold_anim
		var box_y: float = stack_base_y - float(_zhou_stack.size()) * layer_h - 46.0 + fold_p * 34.0
		var box_h: float = lerpf(58.0, 18.0, fold_p)
		var box_w: float = lerpf(154.0, slab_w, fold_p)
		var box_r: Rect2 = Rect2(stack_cx - box_w * 0.5, box_y - box_h * 0.5, box_w, box_h)
		draw_rect(box_r, Color("#bd9060"))
		draw_rect(box_r, Color("#735130"), false, 1.4)
		# 折痕虚线与张开的上箱盖（随 fold_p 收拢压平）
		var flap_open: float = (1.0 - fold_p) * 28.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(box_r.position.x, box_r.position.y),
			Vector2(box_r.position.x + box_w * 0.45, box_r.position.y),
			Vector2(box_r.position.x + box_w * 0.32, box_r.position.y - flap_open),
			Vector2(box_r.position.x - 16.0 * (1.0 - fold_p), box_r.position.y - flap_open),
		]), Color("#cfa475"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(box_r.end.x, box_r.position.y),
			Vector2(box_r.end.x - box_w * 0.45, box_r.position.y),
			Vector2(box_r.end.x - box_w * 0.32, box_r.position.y - flap_open),
			Vector2(box_r.end.x + 16.0 * (1.0 - fold_p), box_r.position.y - flap_open),
		]), Color("#cfa475"))
		# 纸箱印字标识
		if _font != null and fold_p < 0.5:
			draw_string(_font, Vector2(box_r.position.x, box_r.position.y + box_h * 0.58), ZHOU_BOX_LABELS[_zhou_step], HORIZONTAL_ALIGNMENT_CENTER, box_w, 12, Color("#4a331d"))

	# 第 5 步及完成后：白尼龙绳十字捆扎与拉紧动画
	if _zhou_step >= 4 and _zhou_stack.size() > 0:
		var top_y: float = stack_base_y - float(_zhou_stack.size()) * layer_h
		var bot_y: float = stack_base_y
		var slack: float = (1.0 - _zhou_cinch_anim) * 14.0
		var twine_col: Color = Color("#f5f1e6")
		var twine_shd: Color = Color("#b5afa0")
		# 两条竖向尼龙绳
		var twine_xs: Array[float] = [-48.0, 48.0]
		for sx_off: float in twine_xs:
			var tx: float = stack_cx + sx_off
			draw_line(Vector2(tx + 1.5, top_y - slack), Vector2(tx + 1.5, bot_y + 2.0), twine_shd, 3.2)
			draw_line(Vector2(tx, top_y - slack + squeeze * 0.5), Vector2(tx, bot_y + 2.0), twine_col, 2.6)
		# 横向拉紧绳与中央活结
		var mid_y: float = (top_y + bot_y) * 0.5
		draw_line(Vector2(stack_cx - slab_w * 0.5 - slack, mid_y), Vector2(stack_cx + slab_w * 0.5 + slack, mid_y), twine_col, 2.4)
		# 顶部收紧蝴蝶结
		var knot_pt: Vector2 = Vector2(stack_cx, top_y - slack * 0.6 + squeeze * 0.4)
		draw_line(Vector2(stack_cx - 48.0, top_y - slack + squeeze * 0.5), knot_pt, twine_col, 2.4)
		draw_line(Vector2(stack_cx + 48.0, top_y - slack + squeeze * 0.5), knot_pt, twine_col, 2.4)
		var bow_r: float = 9.0 + _zhou_cinch_anim * 4.0
		draw_arc(knot_pt + Vector2(-bow_r * 0.8, -4.0), bow_r * 0.65, 0.0, TAU, 16, twine_col, 2.2)
		draw_arc(knot_pt + Vector2(bow_r * 0.8, -4.0), bow_r * 0.65, 0.0, TAU, 16, twine_col, 2.2)
		draw_circle(knot_pt, 4.2, Color("#fffdf7"))

	draw_rect(work, Color(UiChrome.GOLD_DIM, 0.72), false, 1.3)

	# 右侧：老周沉静点头卡片
	var card_r: Rect2 = Rect2(work.end.x + 12.0, r.position.y, r.end.x - work.end.x - 12.0, r.size.y)
	draw_rect(card_r, Color("#1b2529", 0.94))
	draw_rect(card_r, Color(UiChrome.GOLD_DIM, 0.65), false, 1.2)
	UiChrome.draw_corner_flourishes(self, card_r, Color(UiChrome.GOLD, 0.65), 7.0, 1.3)

	var nod_dy: float = sin(_zhou_nod_t * PI * 2.0) * 4.0 if _zhou_nod_t > 0.0 else 0.0
	var av: Vector2 = Vector2(card_r.position.x + 42.0, card_r.position.y + 44.0)
	draw_circle(av, 22.0, Color("#2a373b"))
	draw_arc(av, 22.0, 0.0, TAU, 24, Color(UiChrome.GOLD_DIM, 0.80), 1.4)
	# 老周蓝灰工装肩与微低头颅
	draw_colored_polygon(PackedVector2Array([
		av + Vector2(-13.0, 16.0),
		av + Vector2(13.0, 16.0),
		av + Vector2(10.0, 7.0),
		av + Vector2(-10.0, 7.0),
	]), Color("#465d6e"))
	draw_circle(av + Vector2(0.0, -2.0 + nod_dy), 10.0, Color("#d8b698"))
	draw_arc(av + Vector2(0.0, -5.0 + nod_dy), 10.2, PI * 1.05, PI * 1.95, 16, Color("#7d7e7c"), 3.2)

	if _font != null:
		draw_string(_font, Vector2(card_r.position.x + 74.0, card_r.position.y + 39.0), "老周", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiChrome.GOLD_BRIGHT)
		draw_string(_font, Vector2(card_r.position.x + 74.0, card_r.position.y + 57.0), "废品站 · 默然点头", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		draw_line(
			Vector2(card_r.position.x + 16.0, card_r.position.y + 76.0),
			Vector2(card_r.end.x - 16.0, card_r.position.y + 76.0),
			Color(UiChrome.GOLD_DIM, 0.38),
			1.0
		)
		var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
		draw_multiline_string(
			_font,
			Vector2(card_r.position.x + 16.0, card_r.position.y + 100.0),
			_zhou_quote,
			HORIZONTAL_ALIGNMENT_LEFT,
			card_r.size.x - 32.0,
			14,
			5,
			UiChrome.PAPER,
			wrap_flags
		)
		# 步骤进度条点
		var dot_y: float = card_r.end.y - 24.0
		for di in 5:
			var dx: float = card_r.position.x + 28.0 + float(di) * 38.0
			var filled: bool = di < _zhou_step
			var curr: bool = (di == _zhou_step and not _done)
			var dc: Color = UiChrome.GOLD_BRIGHT if curr else (ThemeKit.GREEN if filled else Color(UiChrome.GOLD_DIM, 0.35))
			draw_circle(Vector2(dx, dot_y), 5.0 if curr else 3.8, dc)


func _draw_zhou_bar(y_off: float) -> void:
	var b: Rect2 = Rect2(ZHOU_BAR_RECT.position.x, ZHOU_BAR_RECT.position.y + y_off, ZHOU_BAR_RECT.size.x, ZHOU_BAR_RECT.size.y)
	draw_rect(b, Color("#172126"))

	var half_w: float = 0.18 if _zhou_step >= 4 else 0.24
	var sw: float = half_w * 2.0 * b.size.x
	var sx: float = b.position.x + (0.5 - half_w) * b.size.x
	var sweet: Rect2 = Rect2(sx, b.position.y + 2.0, sw, b.size.y - 4.0)
	draw_rect(sweet, Color(UiChrome.GOLD if _zhou_step >= 4 else ThemeKit.GREEN, 0.52))
	draw_rect(sweet, UiChrome.GOLD_BRIGHT, false, 1.4)

	var show_p: float = _zhou_bar_pos if (not _done and not _zhou_waiting) else _zhou_lock_pos
	if _done:
		show_p = 0.5
	var px: float = b.position.x + clampf(show_p, 0.02, 0.98) * b.size.x
	draw_rect(Rect2(px - 3.5, b.position.y - 4.0, 7.0, b.size.y + 8.0), UiChrome.PAPER)
	draw_rect(Rect2(px - 3.5, b.position.y - 4.0, 7.0, b.size.y + 8.0), UiChrome.INK_DEEP, false, 1.1)

	if _zhou_lock_flash > 0.02:
		draw_rect(b.grow(2.0), Color(UiChrome.GOLD_BRIGHT, _zhou_lock_flash * 0.55), false, 2.0)

	draw_rect(b, Color(UiChrome.GOLD_DIM, 0.78), false, 1.3)

	if _font != null:
		var zone_lbl: String = "尼龙绳收紧打结区" if _zhou_step >= 4 else "折痕齐整压平区"
		draw_string(_font, Vector2(sx, b.position.y + 19.5), zone_lbl, HORIZONTAL_ALIGNMENT_CENTER, sw, 12, UiChrome.INK_DEEP)


func _draw_chen_stage(y_off: float) -> void:
	var r: Rect2 = Rect2(STAGE_RECT.position.x, STAGE_RECT.position.y + y_off, STAGE_RECT.size.x, STAGE_RECT.size.y)

	# 顶部三组木质货架 / 冰柜
	for si in 3:
		var sr: Rect2 = _shelf_rect(si, y_off)
		var flash: float = _chen_shelf_flash[si]
		if si == 0:
			# 一号：玻璃门小冰柜（冷青雾光）
			draw_rect(sr, Color("#1f333a"))
			draw_rect(Rect2(sr.position.x + 6.0, sr.position.y + 28.0, sr.size.x - 12.0, sr.size.y - 36.0), Color("#2c4c57", 0.75))
			draw_line(Vector2(sr.position.x + 16.0, sr.position.y + 34.0), Vector2(sr.position.x + 42.0, sr.position.y + 62.0), Color("#a8dce6", 0.25), 4.0)
		elif si == 1:
			# 二号：暖木零食糖果架
			draw_rect(sr, Color("#3a2b20"))
			draw_rect(Rect2(sr.position.x + 6.0, sr.position.y + 28.0, sr.size.x - 12.0, sr.size.y - 36.0), Color("#4c3829"))
		else:
			# 三号：日用调料老木架
			draw_rect(sr, Color("#332c24"))
			draw_rect(Rect2(sr.position.x + 6.0, sr.position.y + 28.0, sr.size.x - 12.0, sr.size.y - 36.0), Color("#453b2f"))

		# 木隔板与小价签
		var ledge_y: float = sr.end.y - 18.0
		draw_rect(Rect2(sr.position.x + 4.0, ledge_y, sr.size.x - 8.0, 9.0), Color("#7d5b3e"))
		draw_rect(Rect2(sr.position.x + 14.0, ledge_y + 1.0, 30.0, 7.0), Color("#efe6d2"))
		draw_rect(Rect2(sr.position.x + sr.size.x - 44.0, ledge_y + 1.0, 30.0, 7.0), Color("#efe6d2"))

		# 顶部货架铭牌
		draw_rect(Rect2(sr.position.x, sr.position.y, sr.size.x, 24.0), Color("#1d282d", 0.94))
		if _font != null:
			draw_string(_font, Vector2(sr.position.x, sr.position.y + 16.5), CHEN_SHELF_TITLES[si], HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 13, UiChrome.GOLD_BRIGHT)

		# 已上架商品绘制
		var items_on_shelf: Array = _chen_shelf_items[si] as Array
		for ii in items_on_shelf.size():
			var it: Dictionary = items_on_shelf[ii] as Dictionary
			var ix: float = sr.position.x + 56.0 + float(ii) * 86.0
			var iy: float = ledge_y - 4.0
			_draw_shop_good(str(it.get("kind", "")), Vector2(ix, iy), 0.88)
			if _font != null:
				draw_string(_font, Vector2(ix - 38.0, sr.position.y + 42.0), str(it.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 76.0, 11, UiChrome.PAPER)

		var border_col: Color = UiChrome.GOLD_BRIGHT if flash > 0.1 else Color(UiChrome.GOLD_DIM, 0.72)
		draw_rect(sr, border_col, false, 1.5 if flash > 0.1 else 1.2)
		if flash > 0.02:
			draw_rect(sr.grow(2.0), Color(UiChrome.GOLD_BRIGHT, flash * 0.45), false, 2.0)

	# 底部木柜台：左为待归架商品，右为陈叔暖评
	var counter_r: Rect2 = Rect2(r.position.x, r.position.y + 144.0, 312.0, 100.0)
	draw_rect(counter_r, Color("#2c251f"))
	draw_rect(Rect2(counter_r.position.x, counter_r.position.y, counter_r.size.x, 12.0), Color("#6b4e35"))
	draw_rect(counter_r, Color(UiChrome.GOLD_DIM, 0.68), false, 1.2)

	if not _done and _chen_index < CHEN_GOODS.size():
		if not _chen_fly_active:
			var cur: Dictionary = CHEN_GOODS[_chen_index]
			var bob: float = sin(_elapsed * 4.2) * 2.5
			_draw_shop_good(str(cur.get("kind", "")), Vector2(counter_r.position.x + 68.0, counter_r.end.y - 16.0 + bob), 1.12)
			if _font != null:
				draw_string(_font, Vector2(counter_r.position.x + 116.0, counter_r.position.y + 38.0), "柜台来货", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.GOLD_DIM)
				draw_string(_font, Vector2(counter_r.position.x + 116.0, counter_r.position.y + 62.0), str(cur.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiChrome.GOLD_BRIGHT)
				draw_string(_font, Vector2(counter_r.position.x + 116.0, counter_r.position.y + 82.0), str(cur.get("sub", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiChrome.PAPER_DIM)
		else:
			if _font != null:
				draw_string(_font, Vector2(counter_r.position.x, counter_r.position.y + 56.0), "正在摆上货架……", HORIZONTAL_ALIGNMENT_CENTER, counter_r.size.x, 14, UiChrome.PAPER_DIM)
	else:
		if _font != null:
			draw_string(_font, Vector2(counter_r.position.x, counter_r.position.y + 54.0), "柜台已清空整齐 ✓", HORIZONTAL_ALIGNMENT_CENTER, counter_r.size.x, 16, UiChrome.GOLD_BRIGHT)

	# 右侧：陈叔语录卡
	var chen_r: Rect2 = Rect2(counter_r.end.x + 12.0, counter_r.position.y, r.end.x - counter_r.end.x - 12.0, counter_r.size.y)
	draw_rect(chen_r, Color("#1b252a", 0.94))
	draw_rect(chen_r, Color(UiChrome.GOLD_DIM, 0.65), false, 1.2)
	var av: Vector2 = Vector2(chen_r.position.x + 36.0, chen_r.position.y + 50.0)
	draw_circle(av, 20.0, Color("#2c383d"))
	draw_arc(av, 20.0, 0.0, TAU, 24, Color(UiChrome.GOLD, 0.72), 1.3)
	draw_colored_polygon(PackedVector2Array([
		av + Vector2(-11.0, 14.0),
		av + Vector2(11.0, 14.0),
		av + Vector2(9.0, 6.0),
		av + Vector2(-9.0, 6.0),
	]), Color("#6c5842"))
	draw_circle(av + Vector2(0.0, -2.0), 9.5, Color("#dfb895"))
	draw_arc(av + Vector2(0.0, -4.0), 9.8, PI * 1.05, PI * 1.95, 16, Color("#3a3430"), 3.4)

	if _font != null:
		draw_string(_font, Vector2(chen_r.position.x + 68.0, chen_r.position.y + 26.0), "陈叔（老陈小卖部）", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiChrome.GOLD_BRIGHT)
		var wrap_flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
		draw_multiline_string(
			_font,
			Vector2(chen_r.position.x + 68.0, chen_r.position.y + 46.0),
			_chen_quote,
			HORIZONTAL_ALIGNMENT_LEFT,
			chen_r.size.x - 82.0,
			13,
			3,
			UiChrome.PAPER,
			wrap_flags
		)

	# 飞行中的商品弧线
	if _chen_fly_active:
		var u: float = UiChrome.ease_out_cubic(clampf(_chen_fly_t, 0.0, 1.0))
		var pt: Vector2 = _chen_fly_from.lerp(_chen_fly_to, u)
		pt.y -= sin(u * PI) * 44.0
		_draw_shop_good(str(_chen_fly_item.get("kind", "")), pt + Vector2(0.0, y_off), 0.96)


func _draw_shop_good(kind: String, foot: Vector2, sc: float) -> void:
	draw_set_transform(foot, 0.0, Vector2(sc, sc))
	if kind == "orange_soda":
		# 橙色玻璃汽水瓶
		draw_rect(Rect2(-11.0, -34.0, 22.0, 34.0), Color("#df7b2e"))
		draw_rect(Rect2(-6.0, -48.0, 12.0, 15.0), Color("#e89a54"))
		draw_rect(Rect2(-7.0, -52.0, 14.0, 5.0), Color("#d9483b"))
		draw_rect(Rect2(-11.0, -24.0, 22.0, 11.0), Color("#f6e8c8"))
		draw_circle(Vector2(0.0, -18.5), 3.6, Color("#e36d24"))
	elif kind == "arctic_soda":
		# 浅青玻璃汽水瓶（北冰洋）
		draw_rect(Rect2(-11.0, -34.0, 22.0, 34.0), Color("#e69138"))
		draw_rect(Rect2(-6.0, -48.0, 12.0, 15.0), Color("#cde8ec"))
		draw_rect(Rect2(-7.0, -52.0, 14.0, 5.0), Color("#2c6f8c"))
		draw_rect(Rect2(-11.0, -24.0, 22.0, 11.0), Color("#dff3f7"))
		draw_circle(Vector2(0.0, -18.5), 3.6, Color("#2c6f8c"))
	elif kind == "kumquat_candy":
		# 圆形金桔糖铁盒
		draw_rect(Rect2(-18.0, -28.0, 36.0, 28.0), Color("#d99c38"))
		draw_rect(Rect2(-20.0, -33.0, 40.0, 6.0), Color("#b56431"))
		draw_circle(Vector2(0.0, -14.0), 8.0, Color("#f7d66d"))
		draw_circle(Vector2(0.0, -14.0), 4.2, Color("#de7824"))
	elif kind == "malt_candy":
		# 玻璃麦芽糖罐与小竹签
		draw_line(Vector2(6.0, -34.0), Vector2(14.0, -50.0), Color("#d4b47c"), 2.4)
		draw_rect(Rect2(-16.0, -32.0, 32.0, 32.0), Color("#c98834", 0.92))
		draw_rect(Rect2(-16.0, -32.0, 32.0, 32.0), Color("#f0e6d2", 0.65), false, 1.6)
		draw_rect(Rect2(-13.0, -38.0, 26.0, 7.0), Color("#a84336"))
	elif kind == "salt_bag":
		# 蓝白精制食盐袋
		draw_rect(Rect2(-17.0, -38.0, 34.0, 38.0), Color("#eef4f7"))
		draw_rect(Rect2(-17.0, -24.0, 34.0, 14.0), Color("#3872a6"))
		draw_rect(Rect2(-17.0, -38.0, 34.0, 38.0), Color("#8ea9bf"), false, 1.2)
		draw_circle(Vector2(0.0, -17.0), 4.0, Color("#eef4f7"))
	else:
		# 老抽酱油深棕大瓶
		draw_rect(Rect2(-12.0, -36.0, 24.0, 36.0), Color("#3b2319"))
		draw_rect(Rect2(-6.0, -50.0, 12.0, 15.0), Color("#4f3023"))
		draw_rect(Rect2(-7.0, -54.0, 14.0, 5.0), Color("#c43b31"))
		draw_rect(Rect2(-12.0, -26.0, 24.0, 14.0), Color("#c94336"))
		draw_rect(Rect2(-8.0, -22.0, 16.0, 6.0), Color("#f2d588"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_chen_pips(y_off: float) -> void:
	if _font == null:
		return
	var start_x: float = 245.0
	var py: float = 384.0 + y_off
	for i in CHEN_GOODS.size():
		var cx: float = start_x + float(i) * 94.0
		var pill: Rect2 = Rect2(cx - 40.0, py, 80.0, 24.0)
		var active: bool = (i == _chen_index and not _done)
		var done_i: bool = i < _chen_results.size()
		var ok: bool = done_i and _chen_results[i] == 1
		var bg: Color = Color(UiChrome.GOLD, 0.22) if active else (Color("#273b33", 0.85) if ok else Color("#1c262b", 0.85))
		var bd: Color = UiChrome.GOLD_BRIGHT if active else (ThemeKit.GREEN if ok else Color(UiChrome.GOLD_DIM, 0.45))
		draw_rect(pill, bg)
		draw_rect(pill, bd, false, 1.0)
		var g_name: String = str((CHEN_GOODS[i] as Dictionary).get("name", ""))
		var short_lbl: String = g_name.left(3) + ("✓" if ok else "")
		var tc: Color = UiChrome.GOLD_BRIGHT if active else (UiChrome.PAPER if done_i else UiChrome.PAPER_DIM)
		draw_string(_font, Vector2(pill.position.x, pill.position.y + 16.5), short_lbl, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11, tc)


func _draw_footer_hints(card: Rect2) -> void:
	if _font == null:
		return
	var hx: float = card.position.x + 24.0
	var hy: float = card.end.y - 24.0
	if _mode == "zhou_cardboard":
		var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Space", 10, not _done)
		hx += w1 + 6.0
		draw_string(_font, Vector2(hx, hy + 13.0), "或点击压平 / 打结", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		hx += 124.0
	else:
		var w1: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "1 / 2 / 3", 10, not _done)
		hx += w1 + 6.0
		draw_string(_font, Vector2(hx, hy + 13.0), "或直接点击上方货架归位", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
		hx += 150.0
	var w2: float = UiChrome.draw_keycap(self, _font, Vector2(hx, hy), "Esc", 10, false)
	hx += w2 + 6.0
	draw_string(_font, Vector2(hx, hy + 13.0), "先歇会儿", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiChrome.PAPER_DIM)
