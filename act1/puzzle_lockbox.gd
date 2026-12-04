extends Control

## 父亲房间床头柜铁盒 · 六位密码锁（4位“她” + 2位“我”）。
## 输错保留已看线索缩略图与当前拨轮数字；输对 "061814" 一次给出 活期存折 / 训练照 / 旧车票存根。

signal unlocked
signal closed
signal inspect_item_requested(item_kind: String) # "savings" / "training" / "ticket"

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")
const Act1Data = preload("res://act1/act1_data.gd")

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer

var digits := [0, 0, 0, 0, 0, 0]
var focused_slot: int = 0
var box_open: bool = false
var open_anim: float = 0.0
var feedback: String = "拨动六位密码盘开盒：前四格“她”（月日），后两格“我”（日）。"
var wrong_hint_active: bool = false

var _dial_labels: Array[Label] = []
var _dial_bevel_overlay: Control
var _unlock_btn: Button
var _close_btn: Button
var _open_tray: Control


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeKit.font()
	hand_font = ThemeKit.hand()

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	box_open = TurnState.has_flag(Act1Data.FLAG_BOX_OPENED)
	if box_open:
		open_anim = 1.0
		var code := Act1Data.LOCKBOX_CODE
		for i in 6:
			digits[i] = int(code[i])
		feedback = "铁盒已弹开，里面放着双人存折、褪色训练照与旧车票存根。"
	else:
		open_anim = 0.0
	_build_ui()
	_sync_state()


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("合上离开 [Esc]", 13, 128.0, 32.0)
	_close_btn.position = Vector2(772.0, 38.0)
	_close_btn.pressed.connect(func() -> void: closed.emit())
	add_child(_close_btn)

	# 6 位数字拨轮（前4位“她”在左侧，后2位“我”在右侧）
	_dial_labels.clear()
	for i in 6:
		var gx := 100.0 + float(i) * 84.0 + (46.0 if i >= 4 else 0.0)
		var up := ThemeKit.make_button("▲", 14, 62.0, 28.0)
		up.position = Vector2(gx, 168.0)
		up.pressed.connect(_step_digit.bind(i, 1))
		add_child(up)

		var num_btn := ThemeKit.make_button("0", 26, 62.0, 56.0)
		num_btn.position = Vector2(gx, 200.0)
		num_btn.pressed.connect(func() -> void:
			focused_slot = i
			queue_redraw()
		)
		add_child(num_btn)

		var lbl := ThemeKit.make_label("0", 26, ThemeKit.GOLD, 62.0, HORIZONTAL_ALIGNMENT_CENTER)
		lbl.position = Vector2(gx, 210.0)
		add_child(lbl)
		_dial_labels.append(lbl)
		num_btn.text = ""

		var down := ThemeKit.make_button("▼", 14, 62.0, 28.0)
		down.position = Vector2(gx, 260.0)
		down.pressed.connect(_step_digit.bind(i, -1))
		add_child(down)

	_dial_bevel_overlay = Control.new()
	_dial_bevel_overlay.size = Vector2(960.0, 600.0)
	_dial_bevel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial_bevel_overlay.draw.connect(_draw_dial_slot_bevels)
	add_child(_dial_bevel_overlay)

	_unlock_btn = ThemeKit.make_button("按下锁扣开盒 [Enter]", 15, 198.0, 44.0)
	_unlock_btn.position = Vector2(692.0, 204.0)
	_unlock_btn.pressed.connect(submit_code)
	add_child(_unlock_btn)

	# 已开盒三件套快捷面板（开盒后可见，含精致手绘微缩物证图）
	_open_tray = Control.new()
	_open_tray.position = Vector2(68.0, 148.0)
	_open_tray.size = Vector2(824.0, 232.0)
	add_child(_open_tray)

	var specs := [
		["活期存折（材料②）", "户名：陈守业 / 陈小满\n含艺术培训、报名费与路费记录", "savings", 0],
		["褪色黑白训练照", "年轻陈守业抱着墙角同款吉他\n查看后可检查角落旧琴", "training", 1],
		["旧车票存根", "出镇日：%s\n指向车站售票处离镇记录" % Act1Data.DEPARTURE_DATE, "ticket", 2],
	]
	for s in specs:
		var idx: int = int(s[3])
		var card_x: float = float(idx) * 278.0
		var panel := Control.new()
		panel.position = Vector2(card_x, 12.0)
		panel.size = Vector2(264.0, 208.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.draw.connect(_draw_open_tray_card.bind(panel, idx))
		_open_tray.add_child(panel)

		var t := ThemeKit.make_label(str(s[0]), 15, ThemeKit.GOLD, 240.0)
		t.position = Vector2(card_x + 14.0, 96.0)
		_open_tray.add_child(t)

		var desc := ThemeKit.make_label(str(s[1]), 12, ThemeKit.PAPER, 236.0)
		desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		desc.position = Vector2(card_x + 14.0, 120.0)
		_open_tray.add_child(desc)
		desc.size = Vector2(236.0, 44.0)

		var btn := ThemeKit.make_button("拿出细看", 14, 150.0, 34.0)
		btn.position = Vector2(card_x + 14.0, 172.0)
		var kind: String = str(s[2])
		btn.pressed.connect(func() -> void:
			inspect_item_requested.emit(kind)
		)
		_open_tray.add_child(btn)


func _draw_open_tray_card(card: Control, idx: int) -> void:
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_rect(Rect2(Vector2(3.0, 4.0), card.size), Color(0.01, 0.01, 0.02, 0.45))
	ArtKit.draw_v_gradient(card, r, Color("#20282c"), Color("#161d20"), 8)
	card.draw_rect(r, Color(ThemeKit.GOLD_DIM, 0.72), false, 1.3)
	UiChrome.draw_corner_flourishes(card, r, Color(ThemeKit.GOLD, 0.78), 7.0, 1.4)

	# 顶部微缩物证展示窗 (240 x 68)
	var art_r := Rect2(12.0, 10.0, 240.0, 68.0)
	ArtKit.draw_v_gradient(card, art_r, Color("#2a191b"), Color("#1b1012"), 6)
	card.draw_rect(art_r, Color(ThemeKit.GOLD_DIM, 0.35), false, 1.0)

	match idx:
		0:
			# 迷你枣红老式活期存折（烫金封边 + 摊开内页 + 墨绿表头 + 红椭圆验讫章）
			var pb := Rect2(art_r.position + Vector2(34.0, 7.0), Vector2(172.0, 54.0))
			card.draw_rect(Rect2(pb.position + Vector2(3.0, 4.0), pb.size), Color(0.0, 0.0, 0.0, 0.42))
			card.draw_rect(pb, Color("#6b2427"))
			card.draw_rect(pb.grow(-2.0), Color("#d9b162", 0.65), false, 1.0)
			var inner := pb.grow(-4.5)
			card.draw_rect(inner, Color("#f2e8d2"))
			card.draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, 8.0), Color("#264f4b"))
			card.draw_line(Vector2(inner.position.x, inner.get_center().y), Vector2(inner.end.x, inner.get_center().y), Color("#9c8566", 0.42), 1.0)
			for li: int in range(3):
				var ly: float = inner.position.y + 15.0 + float(li) * 9.5
				card.draw_line(Vector2(inner.position.x + 8.0, ly), Vector2(inner.position.x + 56.0, ly), Color("#263d52", 0.65), 1.4)
				card.draw_line(Vector2(inner.position.x + 68.0, ly), Vector2(inner.position.x + 118.0, ly), Color("#384a45", 0.55), 1.4)
				card.draw_line(Vector2(inner.position.x + 128.0, ly), Vector2(inner.end.x - 10.0, ly), Color("#276143", 0.72), 1.4)
			card.draw_set_transform(inner.end - Vector2(22.0, 11.0), -0.15, Vector2(1.4, 0.8))
			card.draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 16, Color("#b8352c", 0.78), 1.4)
			card.draw_set_transform(Vector2.ZERO)
		1:
			# 迷你银盐黑白训练照（花边相纸 + 右侧亮窗光柱 + 二十岁陈守业怀抱木吉他）
			var fr := Rect2(art_r.position + Vector2(40.0, 5.0), Vector2(160.0, 58.0))
			card.draw_rect(Rect2(fr.position + Vector2(3.0, 4.0), fr.size), Color(0.0, 0.0, 0.0, 0.42))
			card.draw_rect(fr, Color("#e3d8c1"))
			var ph := fr.grow(-4.0)
			ArtKit.draw_v_gradient(card, ph, Color("#4a4136"), Color("#29231d"), 6)
			# 右侧明亮老木窗与斜射光柱
			var wr := Rect2(ph.end.x - 36.0, ph.position.y + 4.0, 30.0, 34.0)
			card.draw_rect(wr, Color("#efe5cf"))
			card.draw_line(Vector2(wr.get_center().x, wr.position.y), Vector2(wr.get_center().x, wr.end.y), Color("#383028"), 1.5)
			card.draw_line(Vector2(wr.position.x, wr.get_center().y), Vector2(wr.end.x, wr.get_center().y), Color("#383028"), 1.5)
			card.draw_colored_polygon(PackedVector2Array([
				wr.position, Vector2(wr.position.x, wr.end.y),
				Vector2(ph.position.x + 28.0, ph.end.y), Vector2(ph.position.x + 12.0, ph.end.y),
			]), Color("#f5ebd4", 0.16))
			# 迷你二十岁陈守业
			var yp := Vector2(ph.position.x + 56.0, ph.end.y - 2.0)
			ArtKit.draw_character(card, yp, Color("#cfc4b0"), Color("#24201c"), {
				"height": 46.0, "facing": 1, "squat": 0.2,
				"skin": Color("#cfc2ac"), "pants": Color("#38322c"),
			})
			card.draw_circle(yp + Vector2(10.0, -16.0), 7.5, Color("#8a7862"))
			card.draw_circle(yp + Vector2(10.0, -16.0), 2.8, Color("#1f1a16"))
			card.draw_line(yp + Vector2(12.0, -18.0), yp + Vector2(28.0, -30.0), Color("#3b3228"), 2.4)
			card.draw_rect(ph, Color("#3e342a"), false, 1.0)
		_:
			# 迷你赭黄撕口老车票（左圆检票缺口 + 右锯齿副券 + 红蓝双框 + 检讫红章）
			var tk := Rect2(art_r.position + Vector2(28.0, 10.0), Vector2(184.0, 48.0))
			var poly := PackedVector2Array([
				tk.position, Vector2(tk.end.x, tk.position.y),
				Vector2(tk.end.x - 4.0, tk.position.y + 10.0), Vector2(tk.end.x, tk.position.y + 18.0),
				Vector2(tk.end.x - 4.0, tk.position.y + 26.0), Vector2(tk.end.x, tk.position.y + 34.0),
				Vector2(tk.end.x - 4.0, tk.position.y + 42.0), tk.end,
				Vector2(tk.position.x, tk.end.y),
				Vector2(tk.position.x + 6.0, tk.get_center().y),
			])
			card.draw_colored_polygon(poly, Color("#ead9b4"))
			var f_in := Rect2(tk.position + Vector2(10.0, 5.0), Vector2(128.0, 38.0))
			card.draw_rect(f_in, Color("#a33a32"), false, 1.4)
			card.draw_rect(f_in.grow(-2.5), Color("#324c66"), false, 0.9)
			card.draw_line(Vector2(tk.position.x + 144.0, tk.position.y + 4.0), Vector2(tk.position.x + 144.0, tk.end.y - 4.0), Color("#8a6f50"), 1.2)
			card.draw_line(f_in.position + Vector2(8.0, 12.0), f_in.position + Vector2(88.0, 12.0), Color("#2a2622", 0.72), 2.0)
			card.draw_line(f_in.position + Vector2(8.0, 22.0), f_in.position + Vector2(72.0, 22.0), ThemeKit.RED, 2.0)
			card.draw_line(f_in.position + Vector2(8.0, 30.0), f_in.position + Vector2(56.0, 30.0), Color("#4a4238", 0.55), 1.4)
			card.draw_arc(f_in.end - Vector2(20.0, 15.0), 10.0, 0.0, TAU, 16, Color("#b8352c", 0.76), 1.6)
			card.draw_circle(f_in.end - Vector2(20.0, 15.0), 2.5, Color("#b8352c", 0.76))


func _step_digit(idx: int, delta: int) -> void:
	if box_open:
		return
	focused_slot = idx
	digits[idx] = wrapi(digits[idx] + delta, 0, 10)
	_play("lock_dial", -14.0, 0.95 + float(idx) * 0.04)
	_sync_state()


func set_code_string(code: String) -> void:
	for i in mini(6, code.length()):
		digits[i] = clampi(int(code[i]), 0, 9)
	_sync_state()


func current_code() -> String:
	var s := ""
	for d in digits:
		s += str(d)
	return s


func submit_code() -> bool:
	if box_open:
		return true
	var entered := current_code()
	if entered == Act1Data.LOCKBOX_CODE:
		box_open = true
		open_anim = 0.0
		wrong_hint_active = false
		TurnState.set_flag(Act1Data.FLAG_BOX_OPENED, true)
		TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
		TurnState.set_flag(Act1Data.FLAG_TICKET_SEEN, true)
		TurnState.set_flag(Act1Data.FLAG_STATION_UNLOCKED, true)
		TurnState.unlock_item("e_savings")
		TurnState.unlock_item("e_ticket")
		TurnState.push_backlog("铁盒三件物", "开盒一次得到《陈守业/陈小满活期存折》（材料②）、褪色训练照，以及一张 %s 的旧车票存根。" % Act1Data.DEPARTURE_DATE)
		Act1Data.sync_letter_state()
		_play("lock_open", -11.0, 1.0)
		feedback = "“咔嗒”一声锁扣弹开！存折已记为材料②，可逐一查看盒中三件物品。"
		_sync_state()
		unlocked.emit()
		return true
	wrong_hint_active = true
	_play("lock_fail", -12.0, 0.9)
	feedback = "密码不对，当前输入已保留。回看提示：前四格“她”（合影背面月日），后两格“我”（证书背面日期）！"
	_sync_state()
	return false


func _process(delta: float) -> void:
	if box_open and open_anim < 1.0:
		open_anim = minf(1.0, open_anim + delta * 3.4)
		if _open_tray != null:
			_open_tray.modulate.a = clampf(0.25 + open_anim * 0.75, 0.0, 1.0)
		queue_redraw()


func _sync_state() -> void:
	for i in _dial_labels.size():
		_dial_labels[i].text = str(digits[i])
		_dial_labels[i].visible = not box_open
	for child in get_children():
		if child is Button and child != _close_btn and child != _unlock_btn:
			child.visible = not box_open
	_unlock_btn.visible = not box_open
	if _dial_bevel_overlay != null:
		_dial_bevel_overlay.visible = not box_open
		_dial_bevel_overlay.queue_redraw()
	_open_tray.visible = box_open
	_open_tray.modulate.a = 1.0 if (not box_open or open_anim >= 1.0) else clampf(0.25 + open_anim * 0.75, 0.0, 1.0)
	queue_redraw()


func _play(clip: String, db := -14.0, pitch := 1.0) -> void:
	var st := Act1Data.load_sfx(clip)
	if st != null:
		sfx_player.stream = st
		sfx_player.volume_db = db
		sfx_player.pitch_scale = pitch
		sfx_player.play()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode
	if code == KEY_ESCAPE:
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if box_open:
		return
	if code >= KEY_0 and code <= KEY_9:
		digits[focused_slot] = code - KEY_0
		_play("lock_dial", -14.0, 1.02)
		focused_slot = mini(5, focused_slot + 1)
		_sync_state()
		get_viewport().set_input_as_handled()
	elif code == KEY_UP:
		_step_digit(focused_slot, 1)
		get_viewport().set_input_as_handled()
	elif code == KEY_DOWN:
		_step_digit(focused_slot, -1)
		get_viewport().set_input_as_handled()
	elif code == KEY_LEFT:
		focused_slot = wrapi(focused_slot - 1, 0, 6)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif code == KEY_RIGHT:
		focused_slot = wrapi(focused_slot + 1, 0, 6)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		submit_code()
		get_viewport().set_input_as_handled()


func _draw_dial_slot_bevels() -> void:
	if _dial_bevel_overlay == null or box_open:
		return
	for i: int in range(6):
		var gx: float = 100.0 + float(i) * 84.0 + (46.0 if i >= 4 else 0.0)
		var is_foc: bool = (i == focused_slot)
		var bezel := Rect2(gx - 3.0, 197.0, 68.0, 62.0)
		_dial_bevel_overlay.draw_line(bezel.position, Vector2(bezel.end.x, bezel.position.y), Color(0.03, 0.04, 0.05, 0.72), 2.0)
		_dial_bevel_overlay.draw_line(bezel.position, Vector2(bezel.position.x, bezel.end.y), Color(0.04, 0.05, 0.06, 0.55), 1.6)
		_dial_bevel_overlay.draw_line(Vector2(bezel.position.x, bezel.end.y), bezel.end, Color(ThemeKit.GOLD_DIM, 0.55), 1.5)
		_dial_bevel_overlay.draw_line(Vector2(bezel.end.x, bezel.position.y), bezel.end, Color(ThemeKit.GOLD_DIM, 0.42), 1.4)
		_dial_bevel_overlay.draw_rect(Rect2(gx + 2.0, 201.0, 58.0, 7.0), Color(0.03, 0.04, 0.05, 0.36))
		_dial_bevel_overlay.draw_rect(Rect2(gx + 2.0, 248.0, 58.0, 7.0), Color(0.03, 0.04, 0.05, 0.38))
		_dial_bevel_overlay.draw_rect(Rect2(gx + 4.0, 211.0, 54.0, 3.0), Color(1.0, 0.96, 0.84, 0.11 if is_foc else 0.07))
		for ky: int in range(207, 252, 8):
			var tick_y: float = float(ky)
			var tick_col: Color = Color(ThemeKit.GOLD, 0.48) if is_foc else Color(ThemeKit.GOLD_DIM, 0.28)
			_dial_bevel_overlay.draw_line(Vector2(gx + 2.0, tick_y), Vector2(gx + 6.5, tick_y), tick_col, 1.1)
			_dial_bevel_overlay.draw_line(Vector2(gx + 55.5, tick_y), Vector2(gx + 60.0, tick_y), tick_col, 1.1)
		if is_foc:
			_dial_bevel_overlay.draw_rect(bezel, ThemeKit.GOLD, false, 2.0)
			UiChrome.draw_corner_flourishes(_dial_bevel_overlay, bezel.grow(2.0), Color("#f7dca8"), 6.5, 1.6)


func _draw_rivet(center: Vector2) -> void:
	draw_circle(center + Vector2(1.0, 1.5), 5.0, Color(0.02, 0.03, 0.04, 0.55))
	draw_circle(center, 4.8, Color("#4a585e"))
	draw_arc(center, 4.8, 0.0, TAU, 14, Color("#182024"), 1.2)
	draw_circle(center + Vector2(-1.4, -1.4), 1.6, Color("#98adb5", 0.72))


func _draw_thumb_photo(r: Rect2, seen: bool) -> void:
	if not seen:
		ArtKit.draw_v_gradient(self, r, Color("#2f373b"), Color("#22282b"), 5)
		draw_rect(r, Color("#525c61"), false, 1.2)
		draw_string(font, r.position + Vector2(0.0, 44.0), "？", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color("#6e7a80"))
		return

	# 迷你复古合影相片（白相纸边 + 小卖部暖金背景 + 塑料凳 + 老陈 + 抱吉他的四岁小满 + 相角贴）
	draw_rect(r, Color("#efe3cc"))
	var inner := Rect2(r.position.x + 4.0, r.position.y + 4.0, r.size.x - 8.0, r.size.y - 12.0)
	ArtKit.draw_v_gradient(self, inner, Color("#dfb982"), Color("#9c7852"), 6)
	# 红白遮阳篷条纹
	for si: int in range(6):
		draw_rect(Rect2(inner.position.x + float(si) * 9.0, inner.position.y, 9.0, 7.0), Color("#b54339") if si % 2 == 0 else Color("#efe5d0"))
	# 门口地面与鲜红小塑料凳
	draw_rect(Rect2(inner.position.x, inner.end.y - 14.0, inner.size.x, 14.0), Color("#8c7c66"))
	draw_rect(Rect2(inner.position.x + 8.0, inner.end.y - 12.0, 12.0, 10.0), Color("#c7382e"))
	# 迷你老陈与抱琴四岁小满
	ArtKit.draw_character(self, Vector2(inner.position.x + 36.0, inner.end.y - 2.0), Color("#496366"), Color("#241f1e"), {
		"height": 42.0, "facing": -1, "emotion": "happy", "squat": 0.25,
	})
	ArtKit.draw_character(self, Vector2(inner.position.x + 17.0, inner.end.y - 1.0), Color("#b85343"), Color("#241e1f"), {
		"height": 28.0, "facing": 0, "emotion": "happy", "twin_buns": true,
	})
	# 小木吉他斜影
	draw_line(Vector2(inner.position.x + 19.0, inner.end.y - 12.0), Vector2(inner.position.x + 28.0, inner.end.y - 28.0), Color("#4a2917"), 2.2)
	draw_circle(Vector2(inner.position.x + 18.0, inner.end.y - 10.0), 5.2, Color("#a86a38"))
	draw_circle(Vector2(inner.position.x + 18.0, inner.end.y - 10.0), 1.8, Color("#24160e"))
	# 玻璃斜反光与相角贴
	draw_line(inner.position + Vector2(10.0, 0.0), Vector2(inner.position.x + 2.0, inner.end.y), Color(1.0, 0.99, 0.94, 0.24), 4.0)
	draw_rect(inner, Color("#594432"), false, 1.0)
	draw_rect(r, Color("#73533d"), false, 1.1)
	for cp in [r.position, Vector2(r.end.x - 6.0, r.position.y), Vector2(r.position.x, r.end.y - 6.0), r.end - Vector2(6.0, 6.0)]:
		draw_rect(Rect2(cp as Vector2, Vector2(6.0, 6.0)), Color("#241e1b"))


func _draw_thumb_cert(r: Rect2, seen: bool) -> void:
	if not seen:
		# 暗示尚未掀开的蓝白格桌布
		draw_rect(r, Color("#3a4d5c"))
		for xi: int in range(3):
			draw_rect(Rect2(r.position.x + 6.0 + float(xi) * 20.0, r.position.y, 8.0, r.size.y), Color("#546d80", 0.45))
		for yi: int in range(3):
			draw_rect(Rect2(r.position.x, r.position.y + 8.0 + float(yi) * 22.0, r.size.x, 8.0), Color("#2a3a47", 0.45))
		draw_rect(r, Color("#525c61"), false, 1.2)
		return

	# 暗木桌面上真实锯齿撕裂的红金获奖证书双半 + 微缩五角星 + 微缩鲜红公章
	draw_rect(r, Color("#33241a"))
	var lh := PackedVector2Array([
		Vector2(r.position.x + 3.0, r.position.y + 4.0),
		Vector2(r.position.x + 28.0, r.position.y + 4.0),
		Vector2(r.position.x + 30.5, r.position.y + 19.0),
		Vector2(r.position.x + 26.0, r.position.y + 34.0),
		Vector2(r.position.x + 30.0, r.position.y + 52.0),
		Vector2(r.position.x + 27.5, r.end.y - 4.0),
		Vector2(r.position.x + 3.0, r.end.y - 4.0),
	])
	var rh := PackedVector2Array([
		Vector2(r.position.x + 34.0, r.position.y + 4.0),
		Vector2(r.end.x - 3.0, r.position.y + 4.0),
		Vector2(r.end.x - 3.0, r.end.y - 4.0),
		Vector2(r.position.x + 33.5, r.end.y - 4.0),
		Vector2(r.position.x + 36.0, r.position.y + 52.0),
		Vector2(r.position.x + 32.0, r.position.y + 34.0),
		Vector2(r.position.x + 36.5, r.position.y + 19.0),
	])
	draw_colored_polygon(lh, Color("#efe2c6"))
	draw_colored_polygon(rh, Color("#efe2c6"))
	# 红金外边与撕口白毛边
	draw_polyline(PackedVector2Array([lh[1], lh[0], lh[6], lh[5]]), ThemeKit.RED, 1.6)
	draw_polyline(PackedVector2Array([rh[0], rh[1], rh[2], rh[3]]), ThemeKit.RED, 1.6)
	draw_polyline(PackedVector2Array([lh[1], lh[2], lh[3], lh[4], lh[5]]), Color("#faf3e4"), 2.0)
	draw_polyline(PackedVector2Array([rh[0], rh[6], rh[5], rh[4], rh[3]]), Color("#faf3e4"), 2.0)
	# 微缩金色五角星与印刷字行
	draw_circle(Vector2(r.position.x + 17.0, r.position.y + 14.0), 3.0, Color("#d4a44a"))
	draw_circle(Vector2(r.position.x + 46.0, r.position.y + 14.0), 3.0, Color("#d4a44a"))
	draw_line(Vector2(r.position.x + 8.0, r.position.y + 26.0), Vector2(r.position.x + 24.0, r.position.y + 26.0), ThemeKit.RED, 1.4)
	draw_line(Vector2(r.position.x + 8.0, r.position.y + 36.0), Vector2(r.position.x + 23.0, r.position.y + 36.0), Color("#4a3f35"), 1.1)
	draw_line(Vector2(r.position.x + 39.0, r.position.y + 26.0), Vector2(r.end.x - 8.0, r.position.y + 26.0), ThemeKit.RED, 1.4)
	draw_line(Vector2(r.position.x + 39.0, r.position.y + 36.0), Vector2(r.end.x - 10.0, r.position.y + 36.0), Color("#4a3f35"), 1.1)
	# 迷你圆形鲜红公章（外圈+五角星点）
	var sc := Vector2(r.position.x + 48.0, r.position.y + 52.0)
	draw_arc(sc, 6.5, 0.0, TAU, 16, Color("#b8352c", 0.85), 1.4)
	draw_circle(sc, 2.0, Color("#b8352c", 0.85))
	draw_rect(r, Color("#6b513b"), false, 1.1)


func _draw() -> void:
	if _dial_bevel_overlay != null and _dial_bevel_overlay.visible:
		_dial_bevel_overlay.queue_redraw()
	var outer_card := Rect2(44.0, 22.0, 872.0, 554.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.04, 0.90))
	draw_rect(Rect2(outer_card.position + Vector2(6.0, 8.0), outer_card.size), Color(0.01, 0.01, 0.02, 0.56))

	# 拉丝枪灰钢板铁盒外壳（金属垂直渐变 + 细腻横拉丝纹 + 金属斜光泽 + 凹槽压边 + 四角钢铆钉）
	ArtKit.draw_v_gradient(self, outer_card, Color("#2d373d"), Color("#1b2226"), 14)
	var by: float = outer_card.position.y + 12.0
	while by < outer_card.end.y - 10.0:
		draw_line(Vector2(outer_card.position.x + 8.0, by), Vector2(outer_card.end.x - 8.0, by), Color(1.0, 0.99, 0.95, 0.025), 1.0)
		by += 6.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(170.0, outer_card.position.y), Vector2(310.0, outer_card.position.y),
		Vector2(140.0, outer_card.end.y), Vector2(44.0, outer_card.end.y),
	]), Color(0.86, 0.92, 0.96, 0.045))

	# 压印内凹槽线
	var groove := outer_card.grow(-9.0)
	draw_line(groove.position, Vector2(groove.end.x, groove.position.y), Color(0.05, 0.07, 0.08, 0.65), 1.6)
	draw_line(groove.position, Vector2(groove.position.x, groove.end.y), Color(0.05, 0.07, 0.08, 0.55), 1.6)
	draw_line(Vector2(groove.position.x, groove.end.y), groove.end, Color(0.68, 0.78, 0.82, 0.22), 1.4)
	draw_line(Vector2(groove.end.x, groove.position.y), groove.end, Color(0.68, 0.78, 0.82, 0.22), 1.4)

	# 四角金属铆钉
	_draw_rivet(outer_card.position + Vector2(18.0, 18.0))
	_draw_rivet(Vector2(outer_card.end.x - 18.0, outer_card.position.y + 18.0))
	_draw_rivet(Vector2(outer_card.position.x + 18.0, outer_card.end.y - 18.0))
	_draw_rivet(outer_card.end - Vector2(18.0, 18.0))

	draw_rect(outer_card, ThemeKit.GOLD if box_open else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_card.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_card, ThemeKit.GOLD, 12.0, 2.0)

	draw_string(font, Vector2(68.0, 56.0), "床头柜铁盒 · 六位密码锁", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 82.0), feedback, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e88c7d") if wrong_hint_active else ThemeKit.PAPER)

	if not box_open:
		# “她” 4位框 & “我” 2位框
		var group_her := Rect2(84.0, 114.0, 356.0, 196.0)
		ArtKit.draw_v_gradient(self, group_her, Color("#1f272b"), Color("#161d20"), 6)
		draw_rect(group_her, ThemeKit.GOLD_DIM, false, 1.4)
		UiChrome.draw_corner_flourishes(self, group_her, Color(ThemeKit.GOLD, 0.65), 8.0, 1.4)
		draw_string(font, Vector2(102.0, 146.0), "「她」（4位：月 / 日）", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.GOLD)

		var group_me := Rect2(466.0, 114.0, 196.0, 196.0)
		ArtKit.draw_v_gradient(self, group_me, Color("#1f272b"), Color("#161d20"), 6)
		draw_rect(group_me, ThemeKit.GOLD_DIM, false, 1.4)
		UiChrome.draw_corner_flourishes(self, group_me, Color(ThemeKit.GOLD, 0.65), 8.0, 1.4)
		draw_string(font, Vector2(484.0, 146.0), "「我」（2位：日）", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.GOLD)

		# 当前焦点底托柔晕
		var fx: float = 100.0 + float(focused_slot) * 84.0 + (46.0 if focused_slot >= 4 else 0.0)
		draw_rect(Rect2(fx - 4.0, 196.0, 70.0, 64.0), Color(ThemeKit.GOLD, 0.14))
		draw_rect(Rect2(fx - 2.0, 198.0, 66.0, 60.0), ThemeKit.GOLD, false, 2.0)
	else:
		# 开盒后温暖深酒红绒布内衬底盘
		var velvet_r := Rect2(68.0, 146.0, 824.0, 238.0)
		ArtKit.draw_v_gradient(self, velvet_r, Color("#3b1c20"), Color("#241013"), 10)
		for vi: int in range(8):
			var vx: float = velvet_r.position.x + 28.0 + float(vi) * 108.0
			draw_rect(Rect2(vx, velvet_r.position.y + 4.0, 32.0, velvet_r.size.y - 8.0), Color(1.0, 0.88, 0.80, 0.025))
		draw_rect(velvet_r, Color(ThemeKit.GOLD_DIM, 0.55), false, 1.4)

		# 掀起的铁盒上盖横栏 + 弹开黄铜锁扣
		var ease_t: float = 1.0 - pow(1.0 - open_anim, 3.0)
		var spring_bump: float = sin(open_anim * PI) * 4.0 * (1.0 - open_anim * 0.45)
		var lid_y: float = 110.0 - ease_t * 7.0
		var lid_r := Rect2(68.0, lid_y, 824.0, 36.0)
		draw_rect(Rect2(lid_r.position.x + 2.0, lid_r.position.y + lid_r.size.y, lid_r.size.x - 4.0, 4.0 + ease_t * 3.0), Color(0.02, 0.03, 0.04, 0.42))
		ArtKit.draw_v_gradient(self, lid_r, Color("#344147"), Color("#242e33"), 4)
		draw_rect(Rect2(lid_r.position.x, lid_r.position.y, lid_r.size.x, 4.0), Color("#566970"))
		draw_rect(lid_r, ThemeKit.GOLD_DIM, false, 1.5)
		for rx in [84.0, 876.0]:
			_draw_rivet(Vector2(rx, lid_y + 18.0))
		var cx: float = 480.0
		var slot_r := Rect2(cx - 22.0, lid_y + 22.0, 44.0, 14.0)
		draw_rect(slot_r, Color("#161d20"))
		draw_rect(slot_r, Color("#7f673c"), false, 1.0)
		var latch_lift: float = ease_t * 9.0 + spring_bump
		var latch_r := Rect2(cx - 17.0, lid_y + 14.0 - latch_lift, 34.0, 20.0)
		draw_rect(latch_r, Color("#c99d56"))
		draw_rect(Rect2(latch_r.position.x + 3.0, latch_r.position.y + 3.0, latch_r.size.x - 6.0, 5.0), Color("#f0cf8c"))
		draw_rect(latch_r, Color("#6e4e24"), false, 1.4)
		draw_circle(Vector2(cx, latch_r.position.y + 13.0), 2.8, Color("#3b2a14"))

		draw_string(font, Vector2(100.0, lid_y + 23.0), "铁盒上盖已掀开 · 盒内三件物证", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.GOLD)
		draw_string(font, Vector2(560.0, lid_y + 23.0), "密码 %s · %s  已弹开 ✓" % [Act1Data.XIAOMAN_BIRTH_MMDD, Act1Data.FATHER_CERT_DD], HORIZONTAL_ALIGNMENT_RIGHT, 302.0, 13, Color("#a3d19a"))

	# 底部保留已见线索缩略图（无论是否输错均始终可见）
	var thumb_box := Rect2(68.0, 398.0, 824.0, 154.0)
	ArtKit.draw_v_gradient(self, thumb_box, Color("#1b2326"), Color("#13191c"), 6)
	draw_rect(thumb_box, ThemeKit.GOLD_DIM, false, 1.2)
	draw_string(font, thumb_box.position + Vector2(16.0, 26.0), "已见线索缩略图对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.GOLD)

	var seen_photos := TurnState.has_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN)
	var seen_cert := TurnState.has_flag(Act1Data.FLAG_CERT_SEEN)

	# 缩略卡 1：四阶段合影
	var c1 := Rect2(84.0, 434.0, 388.0, 102.0)
	draw_rect(c1, Color("#242d30"))
	draw_rect(c1, ThemeKit.GOLD if seen_photos else Color("#525c61"), false, 1.2)
	_draw_thumb_photo(Rect2(96.0, 448.0, 62.0, 74.0), seen_photos)
	draw_string(font, Vector2(170.0, 468.0), "缩略图①：四阶段合影（“她”）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)
	draw_string(font, Vector2(170.0, 492.0), "小满最小那张背面：%s（月日 %s）" % [Act1Data.XIAOMAN_BIRTH_DATE, Act1Data.XIAOMAN_BIRTH_MMDD] if seen_photos else "尚未在客厅八仙桌玻璃下翻看小满出生合影背面", HORIZONTAL_ALIGNMENT_LEFT, 290.0, 12, ThemeKit.GOLD if seen_photos else ThemeKit.PAPER_DIM)

	# 缩略卡 2：两半证书
	var c2 := Rect2(490.0, 434.0, 388.0, 102.0)
	draw_rect(c2, Color("#242d30"))
	draw_rect(c2, ThemeKit.GOLD if seen_cert else Color("#525c61"), false, 1.2)
	_draw_thumb_cert(Rect2(502.0, 448.0, 62.0, 74.0), seen_cert)
	draw_string(font, Vector2(576.0, 468.0), "缩略图②：获奖证书残半（“我”）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)
	draw_string(font, Vector2(576.0, 492.0), "右半 %s日 · 背面手写：「记住日子就行」（两位 %s）" % [Act1Data.FATHER_CERT_DD, Act1Data.FATHER_CERT_DD] if seen_cert else "尚未掀开客厅桌布一角并翻看证书背面字条", HORIZONTAL_ALIGNMENT_LEFT, 290.0, 12, ThemeKit.GOLD if seen_cert else ThemeKit.PAPER_DIM)
