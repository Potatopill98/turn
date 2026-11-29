extends Control

## 材料①交互拼图：被撕成四片的《演艺参赛报名表》。
## 支持鼠标拖拽、右键/按键 R 旋转 90°、自动吸附、连续错拼显示接缝轮廓、拼完展示“陈守业”工整签字。

signal solved
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const Act1Data = preload("res://act1/act1_data.gd")

const MAT_RECT := Rect2(70.0, 98.0, 396.0, 408.0)
const SLOT_W := 184.0
const SLOT_H := 190.0
const SNAP_DIST := 66.0

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer
var chime_player: AudioStreamPlayer

var pieces: Array = [] # {"index", "pos", "rot", "snapped", "label", "lines", "slot_pos"}
var selected_idx: int = 0
var dragging_idx: int = -1
var drag_offset := Vector2.ZERO
var wrong_attempts: int = 0
var show_seams: bool = false
var completed: bool = false
var settle_timer: float = 0.0
var feedback: String = "把右侧四块撕碎的报名表拼回左侧框格（拖动移动，右键或按 R 旋转 90°）。"

var _close_btn: Button
var _rotate_btn: Button
var _seam_btn: Button
var _confirm_btn: Button


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeKit.font()
	hand_font = ThemeKit.hand()

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	chime_player = AudioStreamPlayer.new()
	add_child(chime_player)

	var already_done := TurnState.has_flag(Act1Data.FLAG_SIGNUP_DONE)
	_init_pieces(already_done)
	_build_buttons()
	if already_done:
		completed = true
		settle_timer = 1.2
		feedback = "家长签字栏工整写着“陈守业”，纸边撕口参差不齐（材料①已登记）。"
	_sync_buttons()
	queue_redraw()


func _init_pieces(already_done: bool) -> void:
	pieces.clear()
	var tray_coords := [
		Vector2(548.0, 118.0),
		Vector2(738.0, 128.0),
		Vector2(552.0, 314.0),
		Vector2(742.0, 322.0),
	]
	for i in 4:
		var def: Dictionary = Act1Data.SIGNUP_PIECES[i] as Dictionary
		var slot_p := _slot_pos(i)
		pieces.append({
			"index": i,
			"label": str(def.get("label", "")),
			"lines": def.get("lines", []),
			"slot_pos": slot_p,
			"pos": slot_p if already_done else tray_coords[i],
			"rot": 0 if already_done else int(def.get("init_rot", 1)),
			"snapped": already_done,
		})


func _slot_pos(idx: int) -> Vector2:
	var col := idx % 2
	var row := idx / 2
	return Vector2(MAT_RECT.position.x + 12.0 + float(col) * (SLOT_W + 4.0), MAT_RECT.position.y + 12.0 + float(row) * (SLOT_H + 4.0))


func _build_buttons() -> void:
	_close_btn = ThemeKit.make_button("收起 [Esc]", 13, 108.0, 32.0)
	_close_btn.position = Vector2(792.0, 38.0)
	_close_btn.pressed.connect(_close)
	add_child(_close_btn)

	_rotate_btn = ThemeKit.make_button("旋转碎片 [R]", 13, 144.0, 34.0)
	_rotate_btn.position = Vector2(492.0, 520.0)
	_rotate_btn.pressed.connect(_rotate_selected)
	add_child(_rotate_btn)

	_seam_btn = ThemeKit.make_button("接缝轮廓", 13, 102.0, 34.0)
	_seam_btn.position = Vector2(646.0, 520.0)
	_seam_btn.pressed.connect(func() -> void:
		show_seams = not show_seams
		queue_redraw()
	)
	add_child(_seam_btn)

	_confirm_btn = ThemeKit.make_button("放入格中 [Enter]", 13, 146.0, 34.0)
	_confirm_btn.position = Vector2(758.0, 520.0)
	_confirm_btn.pressed.connect(_place_selected_smart)
	add_child(_confirm_btn)


func _sync_buttons() -> void:
	_rotate_btn.visible = not completed
	_seam_btn.visible = not completed
	if completed:
		_confirm_btn.text = "收下材料① [E]"
		_confirm_btn.position = Vector2(756.0, 520.0)
	else:
		_confirm_btn.text = "放入格中 [Enter]"
		_confirm_btn.position = Vector2(758.0, 520.0)


func _play_sfx(clip_name: String, db := -14.0, pitch := 1.0) -> void:
	var stream := Act1Data.load_sfx(clip_name)
	if stream == null:
		return
	var target := chime_player if clip_name == "match_chime" else sfx_player
	target.stream = stream
	target.volume_db = db
	target.pitch_scale = pitch
	target.play()


func _process(delta: float) -> void:
	if completed and settle_timer < 1.2:
		settle_timer += delta
		queue_redraw()


func _rotate_selected() -> void:
	if completed or selected_idx < 0 or selected_idx >= pieces.size():
		return
	var p: Dictionary = pieces[selected_idx]
	if bool(p["snapped"]):
		_select_next_unsnapped()
		return
	p["rot"] = (int(p["rot"]) + 1) % 4
	_play_sfx("paper_rustle", -15.0, 1.15)
	_check_auto_snap(selected_idx)
	queue_redraw()


func _place_selected_smart() -> void:
	if completed:
		_close()
		return
	if selected_idx < 0 or selected_idx >= pieces.size():
		return
	var p: Dictionary = pieces[selected_idx]
	if bool(p["snapped"]):
		_select_next_unsnapped()
		return
	p["pos"] = p["slot_pos"]
	_try_drop(selected_idx)
	queue_redraw()


func _select_next_unsnapped() -> void:
	for i in 4:
		var idx := (selected_idx + 1 + i) % 4
		if not bool(pieces[idx]["snapped"]):
			selected_idx = idx
			queue_redraw()
			return


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not completed:
			var hit := _hit_piece(mb.position)
			if hit >= 0:
				selected_idx = hit
			_rotate_selected()
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not completed:
				var hit := _hit_piece(mb.position)
				if hit >= 0 and not bool(pieces[hit]["snapped"]):
					selected_idx = hit
					dragging_idx = hit
					drag_offset = (pieces[hit]["pos"] as Vector2) - mb.position
					_play_sfx("paper_rustle", -18.0, 1.04)
					queue_redraw()
					accept_event()
					return
			elif not mb.pressed and dragging_idx >= 0:
				var drop_idx := dragging_idx
				dragging_idx = -1
				_try_drop(drop_idx)
				queue_redraw()
				accept_event()
				return
	elif event is InputEventMouseMotion and dragging_idx >= 0 and not completed:
		var mm := event as InputEventMouseMotion
		var p: Dictionary = pieces[dragging_idx]
		var target := mm.position + drag_offset
		target.x = clampf(target.x, 54.0, 760.0)
		target.y = clampf(target.y, 92.0, 390.0)
		p["pos"] = target
		queue_redraw()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode
	match code:
		KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()
		KEY_R:
			_rotate_selected()
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4:
			selected_idx = code - KEY_1
			queue_redraw()
			get_viewport().set_input_as_handled()
		KEY_TAB:
			_select_next_unsnapped()
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			if completed:
				_close()
			else:
				_place_selected_smart()
			get_viewport().set_input_as_handled()
		KEY_E:
			if completed:
				_close()
				get_viewport().set_input_as_handled()


func _hit_piece(pt: Vector2) -> int:
	# Check selected first, then reverse order
	var order := [selected_idx]
	for i in [3, 2, 1, 0]:
		if i != selected_idx:
			order.append(i)
	for idx in order:
		if idx < 0 or idx >= pieces.size():
			continue
		var p: Dictionary = pieces[idx]
		if bool(p["snapped"]):
			continue
		var rect := Rect2(p["pos"] as Vector2, Vector2(160.0, 166.0))
		if rect.has_point(pt):
			return idx
	return -1


func _try_drop(idx: int) -> void:
	var p: Dictionary = pieces[idx]
	var center := (p["pos"] as Vector2) + Vector2(86.0, 90.0)
	var nearest_slot := -1
	var best_d := SNAP_DIST
	for s in 4:
		var sc := _slot_pos(s) + Vector2(SLOT_W * 0.5, SLOT_H * 0.5)
		var d := center.distance_to(sc)
		if d < best_d:
			best_d = d
			nearest_slot = s
	if nearest_slot == -1:
		return
	if nearest_slot == int(p["index"]) and int(p["rot"]) == 0:
		_snap_piece(idx)
	else:
		wrong_attempts += 1
		_play_sfx("lock_dial", -16.0, 0.72)
		if wrong_attempts >= 2:
			show_seams = true
			feedback = "接缝对齐或朝向还没对上，已为你打开接缝轮廓参照（可右键/按 R 旋转）。"
		else:
			feedback = "这一片落在这里还合不上撕口，试着旋转方向或换个位置（碎片仍可自由拖动）。"


func _check_auto_snap(idx: int) -> void:
	var p: Dictionary = pieces[idx]
	var sc := (p["slot_pos"] as Vector2) + Vector2(SLOT_W * 0.5, SLOT_H * 0.5)
	var pc := (p["pos"] as Vector2) + Vector2(86.0, 90.0)
	if int(p["rot"]) == 0 and pc.distance_to(sc) <= SNAP_DIST:
		_snap_piece(idx)


func _snap_piece(idx: int) -> void:
	var p: Dictionary = pieces[idx]
	p["pos"] = p["slot_pos"]
	p["rot"] = 0
	p["snapped"] = true
	_play_sfx("paper_rustle", -11.0, 0.96)
	var done_cnt := 0
	for item in pieces:
		if bool(item["snapped"]):
			done_cnt += 1
	feedback = "已合上 %d / 4 片。" % done_cnt
	if done_cnt == 4:
		_complete_puzzle()
	else:
		_select_next_unsnapped()


func _complete_puzzle() -> void:
	completed = true
	settle_timer = 0.0
	dragging_idx = -1
	TurnState.set_flag(Act1Data.FLAG_SIGNUP_DONE, true)
	TurnState.unlock_item("e_form")
	TurnState.push_backlog("演艺参赛报名表", "四片报名表拼齐后，家长签字栏工工整整写着“陈守业”，纸边撕口却参差不齐。")
	Act1Data.sync_letter_state()
	_play_sfx("match_chime", -12.0, 1.0)
	feedback = "最后一角合拢后停住：家长签名栏工工整整签着“陈守业”——材料①已登记。"
	_sync_buttons()
	solved.emit()


## 供自动化测试直接驱动验证（真实逻辑同手工点击）。
func force_snap_for_test() -> void:
	for i in 4:
		pieces[i]["rot"] = 0
		pieces[i]["pos"] = pieces[i]["slot_pos"]
		_snap_piece(i)
	queue_redraw()


func _close() -> void:
	closed.emit()


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.05, 0.88))
	draw_rect(Rect2(40.0, 22.0, 880.0, 554.0), Color("#263034"))
	draw_rect(Rect2(40.0, 22.0, 880.0, 554.0), ThemeKit.GOLD_DIM, false, 1.8)

	var done_cnt := 0
	for p in pieces:
		if bool(p["snapped"]):
			done_cnt += 1
	draw_string(font, Vector2(68.0, 56.0), "演艺参赛报名表拼图（%d / 4 片）" % done_cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 82.0), feedback, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeKit.PAPER)

	# 左侧拼合底垫
	draw_rect(MAT_RECT, Color("#1a2225"))
	draw_rect(MAT_RECT, ThemeKit.GOLD if completed else ThemeKit.GOLD_DIM, false, 1.8)
	for s in 4:
		var sp := _slot_pos(s)
		var r := Rect2(sp, Vector2(SLOT_W, SLOT_H))
		draw_rect(r, Color("#20292c"))
		draw_rect(r, Color(ThemeKit.GOLD_DIM, 0.45), false, 1.0)
		if show_seams and not bool(pieces[s]["snapped"]):
			draw_rect(r.grow(-5.0), Color(ThemeKit.GOLD, 0.55), false, 1.4)
			var slot_names := ["抬头区", "参赛人区", "曲目区", "家长签字区"]
			draw_string(font, sp + Vector2(18.0, 32.0), "接缝提示：" + slot_names[s], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ThemeKit.GOLD)
		else:
			draw_string(font, sp + Vector2(14.0, 28.0), "格 %d" % (s + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ThemeKit.PAPER_DIM, 0.5))

	# 撕口十字虚线接缝提示（未拼完时显示在底垫上作参照）
	var cx := MAT_RECT.position.x + 12.0 + SLOT_W + 2.0
	var cy := MAT_RECT.position.y + 12.0 + SLOT_H + 2.0
	var v_seam := _jagged_line(Vector2(cx, MAT_RECT.position.y + 12.0), Vector2(cx, MAT_RECT.position.y + 394.0), true)
	var h_seam := _jagged_line(Vector2(MAT_RECT.position.x + 12.0, cy), Vector2(MAT_RECT.position.x + 384.0, cy), false)
	if show_seams and not completed:
		var guide_col := Color(ThemeKit.GOLD, 0.65)
		draw_polyline(v_seam, guide_col, 2.0)
		draw_polyline(h_seam, guide_col, 2.0)

	# 绘制未吸附碎片（右托盘），已吸附放底垫
	for pass_snapped in [true, false]:
		for i in 4:
			var p: Dictionary = pieces[i]
			if bool(p["snapped"]) != pass_snapped:
				continue
			_draw_piece(p, i == selected_idx and not completed)

	# 完成态 0.55s 戏剧性停顿：红光撕缝 + 签名脉冲 -> 右侧对照卡淡入
	if completed:
		var beat_glow: float = sin(clampf(settle_timer / 0.55, 0.0, 1.0) * PI)
		var settle_in: float = clampf(settle_timer / 0.25, 0.0, 1.0)
		var halo_col := Color("#e24a3b", 0.52 * beat_glow + 0.14 * settle_in)
		var seam_col := Color("#a1342b", 0.94)
		draw_polyline(v_seam, halo_col, 6.0 + 3.0 * beat_glow, true)
		draw_polyline(h_seam, halo_col, 6.0 + 3.0 * beat_glow, true)
		draw_polyline(v_seam, seam_col, 2.2, true)
		draw_polyline(h_seam, seam_col, 2.2, true)

		# 拼合表格右下角“陈守业”手写签字脉冲特写
		var sig_slot := _slot_pos(3)
		var sig_box := Rect2(sig_slot.x + 8.0, sig_slot.y + 74.0, 118.0, 36.0)
		if beat_glow > 0.02:
			draw_rect(sig_box.grow(3.0 * beat_glow), Color("#f0c66c", 0.30 * beat_glow))
		draw_rect(sig_box, Color(ThemeKit.RED, 0.35 + 0.55 * beat_glow), false, 1.4 + 1.2 * beat_glow)
		var sig_col := ThemeKit.RED.lerp(Color("#d94c3d"), beat_glow)
		draw_string(hand_font, sig_slot + Vector2(12.0, 100.0), "陈守业", HORIZONTAL_ALIGNMENT_LEFT, SLOT_W - 22.0, 26, sig_col)

		var card_alpha: float = clampf((settle_timer - 0.35) / 0.45, 0.0, 1.0)
		if card_alpha > 0.01:
			var card := Rect2(506.0, 134.0, 384.0, 342.0)
			draw_rect(card, Color(0.094, 0.125, 0.133, 0.98 * card_alpha))
			draw_rect(card, Color(ThemeKit.GOLD, card_alpha), false, 1.6)
			draw_string(font, card.position + Vector2(22.0, 38.0), "拼合结果 · 报名表对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(ThemeKit.GOLD, card_alpha))
			draw_string(hand_font, card.position + Vector2(26.0, 96.0), "陈守业", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(ThemeKit.PAPER, card_alpha))
			draw_line(card.position + Vector2(26.0, 108.0), card.position + Vector2(180.0, 108.0), Color(ThemeKit.RED, card_alpha), 2.0)
			draw_string(font, card.position + Vector2(22.0, 146.0), "1. 家长签字比小满的字还工整。", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ThemeKit.PAPER, card_alpha))
			draw_string(font, card.position + Vector2(22.0, 176.0), "2. 纸中间却是后来亲手撕开、参差不齐的四片撕口。", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ThemeKit.PAPER, card_alpha))
			draw_string(font, card.position + Vector2(22.0, 214.0), "材料①：已签字却又被撕碎的报名表（已登记）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.639, 0.820, 0.604, card_alpha))


func _draw_piece(p: Dictionary, is_sel: bool) -> void:
	var pos: Vector2 = p["pos"]
	var snapped := bool(p["snapped"])
	var w := SLOT_W if snapped else 156.0
	var h := SLOT_H if snapped else 160.0
	var r := Rect2(pos, Vector2(w, h))
	if not snapped:
		var lift := Vector2(6.0, 8.0) if int(p["index"]) == dragging_idx else Vector2(3.0, 4.0)
		draw_rect(Rect2(pos + lift, Vector2(w, h)), Color(0.02, 0.03, 0.04, 0.42))
	var bg := Color("#efe3ca") if snapped else Color("#e6d8bd")
	draw_rect(r, bg)
	var border := ThemeKit.GOLD if is_sel else (Color("#73533d") if snapped else Color("#5e4d3e"))
	draw_rect(r, border, false, 2.6 if is_sel else 1.5)

	var idx := int(p["index"])
	var rot := int(p["rot"])
	if not snapped:
		_draw_piece_tear_edges(r, idx, rot)

	var rot_labels: PackedStringArray = ["正", "横90°", "倒180°", "横270°"]
	var rot_text: String = rot_labels[rot]
	if not snapped:
		draw_rect(Rect2(pos.x + 6.0, pos.y + 6.0, 74.0, 18.0), Color("#263034", 0.88))
		draw_string(font, pos + Vector2(10.0, 19.0), "片%d · %s" % [idx + 1, rot_text], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeKit.GOLD)

	var lines: Array = p["lines"]
	var text_col := ThemeKit.INK if rot == 0 else Color("#595044")
	var start_y := 48.0 if not snapped else 36.0
	if rot == 0 or snapped:
		for li in lines.size():
			var ln := str(lines[li])
			var is_sig := idx == 3 and li == 2
			var f_use := hand_font if is_sig else font
			var px := 26 if is_sig else 13
			draw_string(f_use, pos + Vector2(12.0, start_y + float(li) * 32.0), ln, HORIZONTAL_ALIGNMENT_LEFT, w - 22.0, px, ThemeKit.RED if is_sig else text_col)
	else:
		# 旋转状态清楚提示旋转方向，玩家一眼就能看懂需要按 R / 右键摆正
		draw_string(font, pos + Vector2(16.0, h * 0.48), str(lines[0]).left(8), HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 12, text_col)
		draw_string(font, pos + Vector2(16.0, h * 0.66), "当前：" + rot_text + "（请摆正）", HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 11, ThemeKit.RED)


func _draw_piece_tear_edges(r: Rect2, idx: int, rot: int) -> void:
	# 0=上 1=右 2=下 3=左；随碎片旋转一起转动，呈现真实的内侧参差撕口
	var base_edges: PackedInt32Array
	match idx:
		0:
			base_edges = PackedInt32Array([1, 2])
		1:
			base_edges = PackedInt32Array([3, 2])
		2:
			base_edges = PackedInt32Array([1, 0])
		_:
			base_edges = PackedInt32Array([3, 0])

	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.position.x + r.size.x
	var y1 := r.position.y + r.size.y
	for e in base_edges:
		var edge: int = (e + rot) % 4
		var pts := PackedVector2Array()
		var steps := 12
		var vertical := edge == 1 or edge == 3
		var from_pt := Vector2(x0, y0)
		var to_pt := Vector2(x1, y0)
		var inward := Vector2(0.0, 1.0)
		match edge:
			0:
				from_pt = Vector2(x0 + 3.0, y0 + 2.0)
				to_pt = Vector2(x1 - 3.0, y0 + 2.0)
				inward = Vector2(0.0, 1.0)
			1:
				from_pt = Vector2(x1 - 2.0, y0 + 3.0)
				to_pt = Vector2(x1 - 2.0, y1 - 3.0)
				inward = Vector2(-1.0, 0.0)
			2:
				from_pt = Vector2(x0 + 3.0, y1 - 2.0)
				to_pt = Vector2(x1 - 3.0, y1 - 2.0)
				inward = Vector2(0.0, -1.0)
			3:
				from_pt = Vector2(x0 + 2.0, y0 + 3.0)
				to_pt = Vector2(x0 + 2.0, y1 - 3.0)
				inward = Vector2(1.0, 0.0)
		for s in steps + 1:
			var t := float(s) / float(steps)
			var pt := from_pt.lerp(to_pt, t)
			if s > 0 and s < steps:
				var tooth := 3.6 if s % 2 == 1 else 0.6
				if vertical:
					pt.x += inward.x * tooth
				else:
					pt.y += inward.y * tooth
			pts.append(pt)
		draw_polyline(pts, Color("#f5ebd7", 0.92), 3.0, true)
		draw_polyline(pts, Color("#8a5743", 0.88), 1.4, true)


func _jagged_line(from_pt: Vector2, to_pt: Vector2, vertical: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		var t := float(i) / float(steps)
		var pt := from_pt.lerp(to_pt, t)
		var jag := 4.5 if i % 2 == 0 else -4.5
		if i > 0 and i < steps:
			if vertical:
				pt.x += jag
			else:
				pt.y += jag
		pts.append(pt)
	return pts
