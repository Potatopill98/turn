extends Control

## 第一幕可交互物证查看器（全程序化 + 清晰中文标注）：
## 支持 mode: "photos" / "cert" / "notice" / "training" / "ticket" / "station" / "passbook" / "letter" / "scorebook"

signal state_changed
signal reread_completed
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act1Data = preload("res://act1/act1_data.gd")

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer

var mode: String = "photos"

# Photos state
var photo_idx: int = 0
var photo_flipped: bool = false

# Cert state
var cert_cloth_lifted: bool = false
var cert_flipped: bool = false

# Rehearsal notice state (材料③)
var notice_step: int = 0 # 0=垫在桌角 1=抽出展平 2=放大读取日期/团名 3=翻背面(完成)
var notice_zoom: bool = false

# Passbook & Reread state (材料② + A03B)
var reread_mode: bool = false
var highlight_step: int = 0 # 0=未开始对照 1=旧票根 2=车站记录 3=存折入账日(完成)
var step_timer: float = 0.0
var auto_reread_playing: bool = false

# Scorebook corner-flattening state (A02)
var score_flattened: bool = false
var score_flatten_anim: float = 0.0 # 0=卷起折角, 1=压平展开

const WRAP_FLAGS: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND

var _close_btn: Button
var _btn_a: Button
var _btn_b: Button
var _btn_c: Button
var _status_label: Label


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeKit.font()
	hand_font = ThemeKit.hand()
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	_build_buttons()


func open_mode(target_mode: String, force_reread := false) -> void:
	mode = target_mode
	reread_mode = false
	highlight_step = 0
	auto_reread_playing = false
	step_timer = 0.0
	match mode:
		"photos":
			photo_idx = 0
			photo_flipped = false
		"cert":
			cert_cloth_lifted = TurnState.has_flag(Act1Data.FLAG_CERT_SEEN)
			cert_flipped = TurnState.has_flag(Act1Data.FLAG_CERT_SEEN)
		"notice":
			notice_step = 3 if TurnState.has_flag(Act1Data.FLAG_NOTICE_READ) else 0
			notice_zoom = false
		"training":
			if not TurnState.has_flag(Act1Data.FLAG_TRAINING_SEEN):
				TurnState.set_flag(Act1Data.FLAG_TRAINING_SEEN, true)
				TurnState.unlock_item("e_photo")
				TurnState.push_backlog("训练照", "褪色照片里年轻陈守业抱着墙角同一把木吉他——墙角旧琴现已可去查看。")
				state_changed.emit()
		"ticket":
			TurnState.set_flag(Act1Data.FLAG_TICKET_SEEN, true)
			TurnState.set_flag(Act1Data.FLAG_STATION_UNLOCKED, true)
			TurnState.unlock_item("e_ticket")
			TurnState.push_backlog("旧车票存根", "出镇日 %s，目的地省城。主角怀疑：“她那天去了车站？”地图已标记车站售票处。" % Act1Data.DEPARTURE_DATE)
			state_changed.emit()
		"station":
			pass
		"passbook":
			if not TurnState.has_flag(Act1Data.FLAG_MAT_SAVINGS):
				TurnState.set_flag(Act1Data.FLAG_MAT_SAVINGS, true)
				TurnState.unlock_item("e_savings")
				Act1Data.sync_letter_state()
				state_changed.emit()
			if force_reread and Act1Data.can_reread():
				reread_mode = true
		"letter":
			Act1Data.sync_letter_state()
		"scorebook":
			score_flattened = TurnState.has_flag(Act1Data.FLAG_SCORE_FLATTENED)
			score_flatten_anim = 1.0 if score_flattened else 0.0
	_play("paper_rustle", -15.0, 1.0)
	_sync_ui()


func _build_buttons() -> void:
	_close_btn = ThemeKit.make_button("合上 [Esc]", 13, 108.0, 32.0)
	_close_btn.position = Vector2(784.0, 38.0)
	_close_btn.pressed.connect(func() -> void:
		auto_reread_playing = false
		closed.emit()
	)
	add_child(_close_btn)

	_btn_a = ThemeKit.make_button("", 14, 186.0, 38.0)
	_btn_a.position = Vector2(76.0, 520.0)
	_btn_a.pressed.connect(_on_btn_a)
	add_child(_btn_a)

	_btn_b = ThemeKit.make_button("", 14, 184.0, 38.0)
	_btn_b.position = Vector2(272.0, 520.0)
	_btn_b.pressed.connect(_on_btn_b)
	add_child(_btn_b)

	_btn_c = ThemeKit.make_button("", 14, 152.0, 38.0)
	_btn_c.position = Vector2(466.0, 520.0)
	_btn_c.pressed.connect(_on_btn_c)
	add_child(_btn_c)

	_status_label = ThemeKit.make_label("", 13, Color("#a3d19a"), 270.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_status_label.position = Vector2(620.0, 528.0)
	add_child(_status_label)


func _on_btn_a() -> void:
	match mode:
		"photos":
			photo_idx = wrapi(photo_idx + 1, 0, Act1Data.FAMILY_PHOTOS.size())
			photo_flipped = false
			_play("page", -15.0, 1.04)
		"cert":
			if not cert_cloth_lifted:
				cert_cloth_lifted = true
				_play("paper_rustle", -14.0, 1.0)
			else:
				cert_flipped = not cert_flipped
				if cert_flipped:
					_mark_cert_seen()
				_play("page", -15.0, 1.0)
		"notice":
			if notice_step < 3:
				notice_step += 1
				_play("paper_rustle", -13.0, 1.0 + float(notice_step) * 0.05)
				if notice_step == 3:
					_mark_notice_read()
		"station":
			if not TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN):
				TurnState.set_flag(Act1Data.FLAG_DEPARTURE_SEEN, true)
				TurnState.push_backlog("车站离镇记录", "%s 小满购票前往省城，同一天由父亲陈守业退票销票。手记里的存折出现「可重读」角标。" % Act1Data.DEPARTURE_DATE)
				_play("match_chime", -14.0, 1.0)
				state_changed.emit()
		"passbook":
			if not reread_mode:
				if Act1Data.can_reread():
					reread_mode = true
					highlight_step = 0
					auto_reread_playing = false
					_play("page", -14.0, 1.0)
			else:
				if highlight_step < 3:
					_advance_highlight_step()
		"scorebook":
			if not score_flattened:
				score_flattened = true
				TurnState.set_flag(Act1Data.FLAG_SCORE_FLATTENED, true)
				_play("paper_rustle", -13.0, 0.96)
				TurnState.push_backlog("《出城记》", "你在台灯下把《出城记》右上角卷起的折角一厘一厘压平，露出了角落里的页码。")
				state_changed.emit()
			else:
				closed.emit()
				return
	_sync_ui()


func _on_btn_b() -> void:
	match mode:
		"photos":
			photo_flipped = not photo_flipped
			_play("page", -15.0, 1.08)
			if photo_flipped and bool(Act1Data.FAMILY_PHOTOS[photo_idx].get("has_code", false)):
				if not TurnState.has_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN):
					TurnState.set_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN, true)
					TurnState.push_backlog("四阶段合影背面", "小满最小那张合影背后写着生日 %s（密码前四位：%s）。" % [Act1Data.XIAOMAN_BIRTH_DATE, Act1Data.XIAOMAN_BIRTH_MMDD])
					state_changed.emit()
		"notice":
			if notice_step >= 1:
				notice_zoom = not notice_zoom
				_play("lock_dial", -16.0, 1.0)
		"station":
			if TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN) and Act1Data.can_reread():
				open_mode("passbook", true)
				return
		"passbook":
			if reread_mode and highlight_step < 3:
				auto_reread_playing = true
				step_timer = 0.28
	_sync_ui()


func _on_btn_c() -> void:
	if mode == "passbook" and reread_mode:
		reread_mode = false
		auto_reread_playing = false
		_sync_ui()


func _mark_cert_seen() -> void:
	if not TurnState.has_flag(Act1Data.FLAG_CERT_SEEN):
		TurnState.set_flag(Act1Data.FLAG_CERT_SEEN, true)
		TurnState.push_backlog("获奖证书背面", "证书左半为 %s，右半为 %s日，背面陈守业字迹写着：「记住日子就行」（密码后两位：%s）。" % [Act1Data.FATHER_CERT_YM, Act1Data.FATHER_CERT_DD, Act1Data.FATHER_CERT_DD])
		state_changed.emit()


func _mark_notice_read() -> void:
	if not TurnState.has_flag(Act1Data.FLAG_NOTICE_READ):
		TurnState.set_flag(Act1Data.FLAG_NOTICE_READ, true)
		TurnState.unlock_item("e_notice")
		TurnState.push_backlog("省歌舞团复试通知", "确认陈守业二十岁（%s）时收到过省歌舞团器乐组复试通知，背面地址被划掉——材料③已登记。" % Act1Data.NOTICE_DATE)
		Act1Data.sync_letter_state()
		_play("match_chime", -12.0, 1.0)
		state_changed.emit()


func _advance_highlight_step() -> void:
	highlight_step = mini(3, highlight_step + 1)
	_play("match_chime", -14.0, 0.92 + float(highlight_step) * 0.08)
	if highlight_step == 3:
		auto_reread_playing = false
		if not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
			TurnState.set_flag(Act1Data.FLAG_REREAD_DONE, true)
			TurnState.push_backlog("重读存折完成", Act1Data.STATION_RECORD["reread_narration"])
			Act1Data.sync_letter_state()
			reread_completed.emit()
			state_changed.emit()
	_sync_ui()


func complete_reread_sequence_for_test() -> void:
	open_mode("passbook", true)
	for _i in 3:
		if highlight_step < 3:
			_advance_highlight_step()


func _process(delta: float) -> void:
	if not visible:
		return
	if mode == "passbook" and reread_mode and auto_reread_playing and highlight_step < 3:
		step_timer += delta
		if step_timer >= 0.45:
			step_timer = 0.0
			_advance_highlight_step()
	elif mode == "scorebook" and score_flattened and score_flatten_anim < 1.0:
		score_flatten_anim = minf(1.0, score_flatten_anim + delta * 3.2)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible or mode != "scorebook" or score_flattened:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var corner_hit := Rect2(684.0, 110.0, 122.0, 114.0)
			if corner_hit.has_point(mb.position):
				_on_btn_a()
				accept_event()


func _sync_ui() -> void:
	_btn_a.visible = false
	_btn_b.visible = false
	_btn_c.visible = false
	_status_label.text = ""
	match mode:
		"photos":
			_btn_a.visible = true
			_btn_a.text = "切换下一张 (%d/4)" % (photo_idx + 1)
			_btn_b.visible = true
			_btn_b.text = "翻回正面 [E]" if photo_flipped else "翻到照片背面 [E]"
			_status_label.text = "已抄录月日：%s" % Act1Data.XIAOMAN_BIRTH_MMDD if TurnState.has_flag(Act1Data.FLAG_FAMILY_PHOTOS_SEEN) else "线索提示：留意最小那张的背面"
		"cert":
			_btn_a.visible = true
			if not cert_cloth_lifted:
				_btn_a.text = "掀开桌布一角 [E]"
			else:
				_btn_a.text = "翻看正面残页" if cert_flipped else "翻看证书背面 [E]"
			_status_label.text = "已抄录背面日子：%s" % Act1Data.FATHER_CERT_DD if TurnState.has_flag(Act1Data.FLAG_CERT_SEEN) else ""
		"notice":
			_btn_a.visible = notice_step < 3
			_btn_a.text = ["抽出这张旧纸 [E]", "把皱角展平 [E]", "翻看背面划掉的地址 [E]", ""][notice_step]
			_btn_b.visible = notice_step >= 1
			_btn_b.text = "退出放大" if notice_zoom else "放大看清日期团名"
			_status_label.text = "材料③：省歌舞团复试通知已登记" if notice_step == 3 else ""
		"station":
			var seen := TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN)
			_btn_a.visible = not seen
			_btn_a.text = "用旧票根日期查离镇记录 [E]"
			if seen and Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
				_btn_b.visible = true
				_btn_b.text = "立刻重读随身存折"
			_status_label.text = "记录已抄入日志 · 存折出现「可重读」" if seen else ""
		"passbook":
			if not reread_mode:
				if Act1Data.can_reread():
					_btn_a.visible = true
					_btn_a.text = "进入并排对照（可重读） [E]"
				_status_label.text = "已重读完成 · 同日对照生效中" if TurnState.has_flag(Act1Data.FLAG_REREAD_DONE) else "存折已记为材料②"
			else:
				if highlight_step < 3:
					_btn_a.visible = true
					_btn_a.text = "逐项高亮下一条 (%d/3) [E]" % highlight_step
					_btn_b.visible = true
					_btn_b.text = "自动连续对照"
					_btn_c.position = Vector2(466.0, 520.0)
				else:
					_btn_c.position = Vector2(76.0, 520.0)
				_btn_c.visible = true
				_btn_c.text = "退回存折内页"
				_status_label.text = "重读对照完成！" if highlight_step == 3 else "中途关闭下次可补完"
		"training":
			_status_label.text = "已认出年轻陈守业与墙角那把旧吉他"
		"ticket":
			_status_label.text = "车站售票处已加入可追踪地点"
		"letter":
			_status_label.text = "版本：已含 %s 同日对照" % Act1Data.DEPARTURE_DATE if TurnState.has_flag(Act1Data.FLAG_REREAD_DONE) else "版本：四份材料基础摘要"
		"scorebook":
			_btn_a.visible = true
			_btn_a.text = "收好《出城记》 [E]" if score_flattened else "压平卷起的折角 [E]"
			_status_label.text = "折角已压平，露出了角落页码" if score_flattened else "右上角卷起了一道折角"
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
	match code:
		KEY_ESCAPE:
			auto_reread_playing = false
			closed.emit()
			get_viewport().set_input_as_handled()
		KEY_E, KEY_ENTER, KEY_KP_ENTER:
			if mode == "photos":
				_on_btn_b()
			elif _btn_a.visible:
				_on_btn_a()
			else:
				closed.emit()
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var outer_frame := Rect2(52.0, 24.0, 856.0, 550.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.05, 0.89))
	draw_rect(outer_frame, Color("#232b2f"))
	draw_rect(outer_frame, ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_frame.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_frame, ThemeKit.GOLD, 12.0, 2.0)

	match mode:
		"photos":
			_draw_photos()
		"cert":
			_draw_cert()
		"notice":
			_draw_notice()
		"training":
			_draw_training()
		"ticket":
			_draw_ticket()
		"station":
			_draw_station()
		"passbook":
			_draw_passbook()
		"letter":
			_draw_letter()
		"scorebook":
			_draw_scorebook()


func _draw_photos() -> void:
	var p: Dictionary = Act1Data.FAMILY_PHOTOS[photo_idx]
	draw_string(font, Vector2(78.0, 58.0), "八仙桌玻璃下 · 父女四阶段合影（第 %d / 4 张）" % (photo_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(78.0, 86.0), "拍摄地点：%s · %s" % [p["stage"], p["scene"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)

	var card := Rect2(200.0, 114.0, 560.0, 376.0)
	draw_rect(card, Color("#ede0c7") if photo_flipped else Color("#d8c8a9"))
	draw_rect(card, Color("#73533d"), false, 2.0)
	if not photo_flipped:
		draw_rect(Rect2(236.0, 138.0, 488.0, 250.0), Color("#6a5846"))
		# 女儿在前，父亲在后程序化剪影
		draw_circle(Vector2(506.0, 214.0), 22.0, Color("#2f2a27"))
		draw_rect(Rect2(476.0, 240.0, 60.0, 96.0), Color("#46585c"))
		var kid_scale := 0.55 + float(photo_idx) * 0.14
		draw_circle(Vector2(420.0, 316.0 - 52.0 * kid_scale), 16.0 * kid_scale, Color("#2a2422"))
		draw_rect(Rect2(420.0 - 20.0 * kid_scale, 316.0 - 34.0 * kid_scale, 40.0 * kid_scale, 64.0 * kid_scale), Color("#9c5649"))
		draw_rect(Rect2(404.0, 294.0, 38.0, 20.0), Color("#a87444")) # 木吉他横影
		draw_string(font, Vector2(236.0, 424.0), str(p["front"]), HORIZONTAL_ALIGNMENT_LEFT, 488.0, 15, ThemeKit.INK)
		draw_string(font, Vector2(236.0, 466.0), "点击下方「翻到照片背面」看陈守业留在背面的笔迹。", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#6e5840"))
	else:
		draw_string(font, Vector2(236.0, 166.0), "照片背面 · 手写字迹", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#73533d"))
		draw_line(Vector2(236.0, 180.0), Vector2(724.0, 180.0), Color("#a89274"), 1.5)
		draw_multiline_string(hand_font, Vector2(236.0, 232.0), str(p["back"]), HORIZONTAL_ALIGNMENT_LEFT, 488.0, 22, -1, ThemeKit.RED if bool(p["has_code"]) else ThemeKit.INK, WRAP_FLAGS)


func _draw_cert() -> void:
	draw_string(font, Vector2(78.0, 58.0), "八仙桌桌布下 · 破成两半的获奖证书", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	if not cert_cloth_lifted:
		draw_rect(Rect2(170.0, 122.0, 620.0, 356.0), Color("#6d7b6f"))
		draw_rect(Rect2(170.0, 122.0, 620.0, 356.0), ThemeKit.GOLD_DIM, false, 1.5)
		draw_string(font, Vector2(310.0, 294.0), "蓝格棉布压在桌面玻璃下面，边角好像垫着纸……", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.PAPER)
		return

	if not cert_flipped:
		var left_r := Rect2(146.0, 134.0, 314.0, 336.0)
		var right_r := Rect2(496.0, 134.0, 314.0, 336.0)
		draw_rect(left_r, Color("#efe2c6"))
		draw_rect(left_r, Color("#9e3e36"), false, 3.0)
		draw_rect(right_r, Color("#efe2c6"))
		draw_rect(right_r, Color("#9e3e36"), false, 3.0)
		draw_string(font, left_r.position + Vector2(24.0, 48.0), str(Act1Data.CERT_DATA["left_title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ThemeKit.RED)
		draw_multiline_string(font, left_r.position + Vector2(24.0, 118.0), str(Act1Data.CERT_DATA["left_body"]), HORIZONTAL_ALIGNMENT_LEFT, 270.0, 16, -1, ThemeKit.INK, WRAP_FLAGS)
		draw_string(font, right_r.position + Vector2(24.0, 48.0), str(Act1Data.CERT_DATA["right_title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ThemeKit.RED)
		draw_multiline_string(font, right_r.position + Vector2(24.0, 118.0), str(Act1Data.CERT_DATA["right_body"]), HORIZONTAL_ALIGNMENT_LEFT, 270.0, 16, -1, ThemeKit.INK, WRAP_FLAGS)
		draw_circle(Vector2(692.0, 372.0), 28.0, Color(ThemeKit.RED, 0.35))
	else:
		var back_r := Rect2(204.0, 138.0, 552.0, 332.0)
		draw_rect(back_r, Color("#ebe0c9"))
		draw_rect(back_r, ThemeKit.GOLD_DIM, false, 2.0)
		draw_string(font, back_r.position + Vector2(36.0, 54.0), "右半证书背面 · 钢笔注记", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#73533d"))
		draw_multiline_string(hand_font, back_r.position + Vector2(44.0, 148.0), str(Act1Data.CERT_DATA["back_note"]), HORIZONTAL_ALIGNMENT_LEFT, 470.0, 26, -1, ThemeKit.RED, WRAP_FLAGS)


func _draw_notice() -> void:
	draw_string(font, Vector2(78.0, 58.0), "书桌一角 · 发黄的旧纸（材料③）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var paper_r := Rect2(142.0, 114.0, 676.0, 378.0) if not notice_zoom else Rect2(94.0, 92.0, 772.0, 412.0)
	var bg := Color("#dfd0af") if notice_step == 0 else Color("#f0e4ca")
	draw_rect(paper_r, bg)
	draw_rect(paper_r, Color("#8a463d"), false, 2.0)
	if notice_step == 0:
		draw_string(font, paper_r.position + Vector2(88.0, 184.0), "桌角玻璃板下面垫着一张发黄、折过好几道的旧通知纸。", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.INK)
		return
	if notice_step < 3:
		var sz := 23 if notice_zoom else 18
		var header_pos := paper_r.position + Vector2(44.0, 62.0)
		var date_pos := paper_r.position + Vector2(44.0, 184.0)
		if notice_step >= 2:
			var org_w: float = font.get_string_size("省歌舞团", HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 3).x
			draw_rect(Rect2(header_pos.x - 3.0, header_pos.y - float(sz + 3) + 1.0, org_w + 6.0, float(sz + 3) + 6.0), Color("#f2ca6b", 0.36))
			draw_line(Vector2(header_pos.x, header_pos.y + 6.0), Vector2(header_pos.x + org_w, header_pos.y + 6.0), ThemeKit.RED, 2.4)
			draw_line(Vector2(header_pos.x, header_pos.y + 9.5), Vector2(header_pos.x + org_w, header_pos.y + 9.5), Color(ThemeKit.GOLD_DIM, 0.85), 1.4)

			var date_prefix_w: float = font.get_string_size("报到日期：", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var date_w: float = font.get_string_size(Act1Data.NOTICE_DATE, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var dx := date_pos.x + date_prefix_w
			draw_rect(Rect2(dx - 3.0, date_pos.y - float(sz) + 1.0, date_w + 6.0, float(sz) + 6.0), Color("#f2ca6b", 0.36))
			draw_line(Vector2(dx, date_pos.y + 6.0), Vector2(dx + date_w, date_pos.y + 6.0), ThemeKit.RED, 2.4)
			draw_line(Vector2(dx, date_pos.y + 9.5), Vector2(dx + date_w, date_pos.y + 9.5), Color(ThemeKit.GOLD_DIM, 0.85), 1.4)

			var badge_r := Rect2(paper_r.position.x + paper_r.size.x - 168.0, paper_r.position.y + 20.0, 132.0, 24.0)
			draw_rect(badge_r, Color("#dce7d3"))
			draw_rect(badge_r, Color("#2f6343"), false, 1.2)
			draw_string(font, badge_r.position + Vector2(10.0, 16.5), "已点读团名与日期", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#245238"))

		draw_string(font, header_pos, str(Act1Data.REHEARSAL_NOTICE["header"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 3, ThemeKit.RED)
		draw_line(paper_r.position + Vector2(44.0, 82.0), paper_r.position + Vector2(paper_r.size.x - 44.0, 82.0), Color("#a89375"), 1.6)
		draw_string(font, paper_r.position + Vector2(44.0, 134.0), str(Act1Data.REHEARSAL_NOTICE["recipient"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ThemeKit.INK)
		draw_string(font, date_pos, str(Act1Data.REHEARSAL_NOTICE["date_line"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("#993830"))
		draw_multiline_string(font, paper_r.position + Vector2(44.0, 244.0), str(Act1Data.REHEARSAL_NOTICE["note"]), HORIZONTAL_ALIGNMENT_LEFT, paper_r.size.x - 88.0, 14, -1, Color("#574f45"), WRAP_FLAGS)
		if notice_step >= 2:
			draw_string(font, paper_r.position + Vector2(44.0, 326.0), "★ 主角确认：陈守业二十岁那年确实收到过省歌舞团的复试通知！", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))
	else:
		draw_string(font, paper_r.position + Vector2(44.0, 62.0), "复试通知书背面 · 被划掉的报到地址", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ThemeKit.INK)
		draw_line(paper_r.position + Vector2(44.0, 82.0), paper_r.position + Vector2(paper_r.size.x - 44.0, 82.0), Color("#a89375"), 1.6)
		var addr_lines: PackedStringArray = str(Act1Data.REHEARSAL_NOTICE["back_address"]).split("\n")
		var line0: String = addr_lines[0] if addr_lines.size() > 0 else ""
		var line1: String = addr_lines[1] if addr_lines.size() > 1 else ""
		var addr_pos := paper_r.position + Vector2(44.0, 148.0)
		draw_string(font, addr_pos, line0, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#3a444a"))
		var addr_w: float = font.get_string_size(line0, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_line(addr_pos + Vector2(-4.0, -9.0), addr_pos + Vector2(addr_w + 6.0, -7.0), Color("#25374a"), 3.2)
		draw_line(addr_pos + Vector2(-2.0, -2.0), addr_pos + Vector2(addr_w + 4.0, -4.0), Color("#25374a"), 2.4)
		if not line1.is_empty():
			draw_string(font, paper_r.position + Vector2(44.0, 192.0), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#574f45"))
		draw_string(font, paper_r.position + Vector2(44.0, 272.0), "材料③已登记：他当年有没有去复试，或许只有陈守业自己知道。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))


func _draw_training() -> void:
	draw_string(font, Vector2(78.0, 58.0), Act1Data.TRAINING_PHOTO["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	draw_rect(Rect2(180.0, 118.0, 600.0, 368.0), Color("#d7ccb8"))
	draw_rect(Rect2(216.0, 144.0, 528.0, 218.0), Color("#4f4d48"))
	draw_circle(Vector2(436.0, 224.0), 22.0, Color("#cfc6b6"))
	draw_rect(Rect2(404.0, 248.0, 64.0, 96.0), Color("#383836"))
	draw_circle(Vector2(500.0, 286.0), 34.0, Color("#807360"))
	draw_string(font, Vector2(216.0, 404.0), Act1Data.TRAINING_PHOTO["front"], HORIZONTAL_ALIGNMENT_LEFT, 528.0, 15, ThemeKit.INK)
	draw_string(hand_font, Vector2(216.0, 452.0), Act1Data.TRAINING_PHOTO["back"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.RED)


func _draw_ticket() -> void:
	var t: Dictionary = Act1Data.TICKET_STUB
	draw_string(font, Vector2(78.0, 58.0), str(t["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var stub := Rect2(190.0, 154.0, 580.0, 244.0)
	draw_rect(stub, Color("#e8d9bc"))
	draw_rect(stub, ThemeKit.RED, false, 2.0)
	draw_line(Vector2(620.0, 154.0), Vector2(620.0, 398.0), Color("#8c7356"), 2.0)
	draw_string(font, stub.position + Vector2(30.0, 56.0), "线路：" + str(t["route"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.INK)
	draw_string(font, stub.position + Vector2(30.0, 112.0), "出镇日期：" + str(t["date"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.RED)
	draw_string(font, stub.position + Vector2(30.0, 158.0), "席位：" + str(t["seat"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#4a4238"))
	draw_string(font, stub.position + Vector2(30.0, 212.0), str(t["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))
	draw_string(font, Vector2(640.0, 276.0), "已撕副券", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#73533d"))


func _draw_station() -> void:
	var rec: Dictionary = Act1Data.STATION_RECORD
	draw_string(font, Vector2(78.0, 58.0), str(rec["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var ledger := Rect2(130.0, 114.0, 700.0, 376.0)
	draw_rect(ledger, Color("#ede0c8"))
	draw_rect(ledger, Color("#6b513e"), false, 2.0)
	if not TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN):
		draw_multiline_string(font, ledger.position + Vector2(56.0, 162.0), "柜台窗口里摊着发旧的离镇登记簿。\n按下下方按钮，拿铁盒里的旧车票日期去对一遍。", HORIZONTAL_ALIGNMENT_LEFT, 588.0, 17, -1, ThemeKit.INK, WRAP_FLAGS)
		return
	draw_string(font, ledger.position + Vector2(36.0, 44.0), "登记日期检索结果（已按旧票根日期查到同一天）：", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.INK)
	draw_line(ledger.position + Vector2(36.0, 60.0), ledger.position + Vector2(664.0, 60.0), Color("#a08d72"), 1.5)
	draw_string(font, ledger.position + Vector2(44.0, 98.0), "乘车人：%s   ·   线路：%s" % [rec["passenger"], rec["route"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.INK)
	draw_string(font, ledger.position + Vector2(44.0, 138.0), "购票日期：%s" % rec["buy_date"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
	draw_string(font, ledger.position + Vector2(44.0, 178.0), "退票/销票日期：%s   （同一日，并无日内时刻先后标注）" % rec["refund_date"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
	draw_string(font, ledger.position + Vector2(44.0, 218.0), "办理人：%s" % rec["handler"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#3a4b4f"))

	var quote_box := Rect2(ledger.position.x + 36.0, ledger.position.y + 240.0, 628.0, 56.0)
	draw_rect(quote_box, Color("#e2d2b4"))
	draw_rect(Rect2(quote_box.position.x, quote_box.position.y, 4.0, quote_box.size.y), ThemeKit.RED)
	draw_rect(quote_box, Color("#b09a7a"), false, 1.0)
	var p_quote: String = str(rec.get("protagonist_quote", "这个日子，好像在哪见过……"))
	draw_string(font, quote_box.position + Vector2(18.0, 34.0), "主角看着存折上的日期低声道：「%s」" % p_quote, HORIZONTAL_ALIGNMENT_LEFT, 594.0, 16, Color("#522620"))

	draw_string(font, ledger.position + Vector2(44.0, 336.0), "▶ 记录已抄入手记！再回去重看存折（角标现已变成「可重读」）。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))


func _draw_passbook() -> void:
	if not reread_mode:
		draw_string(font, Vector2(78.0, 58.0), "双人活期存折 · 内页明细（材料②）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
		var book := Rect2(126.0, 110.0, 708.0, 380.0)
		draw_rect(book, Color("#efe3ca"))
		draw_rect(book, Color("#7d3832"), false, 2.4)
		draw_string(font, book.position + Vector2(28.0, 44.0), Act1Data.SAVINGS_ACCOUNT_HOLDER, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
		draw_line(book.position + Vector2(28.0, 62.0), book.position + Vector2(680.0, 62.0), Color("#a89375"), 1.5)
		draw_string(font, book.position + Vector2(36.0, 94.0), "存入日期", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e5c48"))
		draw_string(font, book.position + Vector2(236.0, 94.0), "摘要备注", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e5c48"))
		draw_string(font, book.position + Vector2(516.0, 94.0), "存入金额", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e5c48"))
		for ri in Act1Data.SAVINGS_ROWS.size():
			var row: Dictionary = Act1Data.SAVINGS_ROWS[ri]
			var ry := book.position.y + 138.0 + float(ri) * 58.0
			draw_rect(Rect2(book.position.x + 28.0, ry - 24.0, 652.0, 42.0), Color("#e3d5b7"))
			var is_dep := bool(row.get("is_departure", false))
			draw_string(font, Vector2(book.position.x + 38.0, ry + 3.0), str(row["date"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.RED if is_dep and TurnState.has_flag(Act1Data.FLAG_REREAD_DONE) else ThemeKit.INK)
			draw_string(font, Vector2(book.position.x + 236.0, ry + 3.0), str(row["remark"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.INK)
			draw_string(font, Vector2(book.position.x + 516.0, ry + 3.0), str(row["amount"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#245238"))
		if Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
			draw_rect(Rect2(674.0, 122.0, 140.0, 32.0), ThemeKit.GOLD)
			draw_string(font, Vector2(692.0, 144.0), "角标：可重读", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.INK)
		return

	# 并排对照模式（A03B 重读）
	draw_string(font, Vector2(78.0, 58.0), "重读存折 · 三处同日记录并排对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(78.0, 86.0), "把旧车票、车站销票记录和存折上写着“路费”的入账日摆到一起看。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)

	var cols := [
		["1. 旧车票存根出镇日", Act1Data.TICKET_STUB["date"], "老镇 → 省城（副券已撕）"],
		["2. 车站记录购票 / 销票日", Act1Data.STATION_RECORD["buy_date"], "小满买票，同日由父亲退票"],
		["3. 存折「路费」存入日", Act1Data.DEPARTURE_DATE, "存折第 3 行：+800.00 元"],
	]
	for ci in 3:
		var col: Array = cols[ci]
		var rx := 76.0 + float(ci) * 276.0
		var box := Rect2(rx, 126.0, 256.0, 250.0)
		var lit := highlight_step >= ci + 1
		draw_rect(box, Color("#2f3c3e") if lit else Color("#192023"))
		draw_rect(box, ThemeKit.GOLD if lit else ThemeKit.GOLD_DIM, false, 2.4 if lit else 1.2)
		draw_string(font, box.position + Vector2(16.0, 36.0), str(col[0]), HORIZONTAL_ALIGNMENT_LEFT, 224.0, 15, ThemeKit.GOLD)
		draw_rect(Rect2(box.position.x + 16.0, box.position.y + 74.0, 224.0, 54.0), Color("#f0e3c7") if lit else Color("#283135"))
		draw_string(font, box.position + Vector2(28.0, 108.0), str(col[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.RED if lit else ThemeKit.PAPER_DIM)
		draw_string(font, box.position + Vector2(16.0, 174.0), str(col[2]), HORIZONTAL_ALIGNMENT_LEFT, 224.0, 14, ThemeKit.PAPER)
		if lit:
			draw_string(font, box.position + Vector2(16.0, 224.0), "✓ 日期完全重合", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a3d19a"))

	if highlight_step >= 3:
		var narr := Rect2(76.0, 396.0, 808.0, 98.0)
		draw_rect(narr, Color("#151c1f"))
		draw_rect(narr, ThemeKit.GOLD, false, 1.5)
		draw_string(font, narr.position + Vector2(20.0, 36.0), "旁白：", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.GOLD)
		draw_string(font, narr.position + Vector2(20.0, 68.0), Act1Data.STATION_RECORD["reread_narration"], HORIZONTAL_ALIGNMENT_LEFT, 768.0, 17, ThemeKit.PAPER)


func _draw_letter() -> void:
	draw_string(font, Vector2(78.0, 58.0), "背包 · 真相信封（封面：给小满）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var paper := Rect2(130.0, 108.0, 700.0, 388.0)
	draw_rect(paper, Color("#f2e6ce"))
	draw_rect(paper, ThemeKit.GOLD_DIM, false, 2.0)
	var body := Act1Data.build_letter_text(TurnState.has_flag(Act1Data.FLAG_REREAD_DONE))
	var paragraphs: PackedStringArray = body.split("\n")
	var y := paper.position.y + 42.0
	for para in paragraphs:
		if para.is_empty():
			y += 12.0
			continue
		var is_hl := para.begins_with("【")
		var col := ThemeKit.RED if is_hl else ThemeKit.INK
		draw_multiline_string(font, Vector2(paper.position.x + 36.0, y), para, HORIZONTAL_ALIGNMENT_LEFT, 628.0, 16, -1, col, WRAP_FLAGS)
		var para_sz := font.get_multiline_string_size(para, HORIZONTAL_ALIGNMENT_LEFT, 628.0, 16, -1, WRAP_FLAGS)
		y += maxf(26.0, para_sz.y + 8.0)


func _draw_scorebook() -> void:
	var fully_flat := score_flattened and score_flatten_anim >= 0.99
	var title_str := "《出城记》手写词曲谱 · 折角已压平" if fully_flat else "《出城记》手写词曲谱 · 台灯下"
	draw_string(font, Vector2(78.0, 58.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

	var sheet := Rect2(160.0, 114.0, 640.0, 376.0)
	var fold_t: float = 1.0 - score_flatten_anim
	var f_size: float = 88.0 * fold_t
	var x0 := sheet.position.x
	var y0 := sheet.position.y
	var x1 := sheet.position.x + sheet.size.x
	var y1 := sheet.position.y + sheet.size.y

	# 台灯暖光与底影
	draw_circle(Vector2(480.0, 290.0), 260.0, Color("#f5d99c", 0.06))
	draw_rect(Rect2(x0 + 6.0, y0 + 7.0, sheet.size.x, sheet.size.y), Color(0.02, 0.03, 0.04, 0.44))

	if f_size > 1.5:
		var poly := PackedVector2Array([
			Vector2(x0, y0),
			Vector2(x1 - f_size, y0),
			Vector2(x1, y0 + f_size),
			Vector2(x1, y1),
			Vector2(x0, y1),
		])
		draw_colored_polygon(poly, Color("#efe2c8"))
		draw_polyline(poly, Color("#73533d"), 2.0, true)
	else:
		draw_rect(sheet, Color("#efe2c8"))
		draw_rect(sheet, Color("#73533d"), false, 2.0)

	# 展平后显现右上角页码与手写原稿标注（折角盖住时不可见）
	var reveal_alpha: float = clampf((score_flatten_anim - 0.35) / 0.65, 0.0, 1.0)
	if reveal_alpha > 0.01:
		draw_string(font, Vector2(540.0, 144.0), "第 1 页 · 陈小满手写原稿", HORIZONTAL_ALIGNMENT_RIGHT, 240.0, 13, Color("#6e533b", reveal_alpha))
		# 压平后仍留一道极淡的旧折痕记忆
		draw_line(Vector2(x1 - 76.0, y0 + 2.0), Vector2(x1 - 2.0, y0 + 76.0), Color("#8a7459", 0.24 * reveal_alpha), 1.2)

	# 标题与五线谱细节
	draw_string(hand_font, Vector2(x0, 178.0), "《出城记》", HORIZONTAL_ALIGNMENT_CENTER, sheet.size.x, 30, ThemeKit.INK)
	for sy in [226.0, 272.0, 318.0, 364.0]:
		draw_line(Vector2(210.0, sy), Vector2(750.0, sy), Color("#63594a", 0.55), 1.4)
	for bx in [210.0, 390.0, 570.0, 750.0]:
		draw_line(Vector2(bx, 226.0), Vector2(bx, 364.0), Color("#63594a", 0.32), 1.0)
	draw_string(hand_font, Vector2(218.0, 260.0), "词/曲：陈小满    调式：1 = G    第三弦稍微吃紧", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#52473c"))
	draw_string(hand_font, Vector2(218.0, 310.0), "“站台那盏灯还没熄，琴箱背上肩，走出去才知道天多宽……”", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ThemeKit.INK)
	draw_string(font, Vector2(218.0, 354.0), "G          Em          C          D7          G", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#73533d"))

	# 卷起的右上折角（折起态清晰遮住右上角页码，按下压平平滑展开）
	if f_size > 1.5:
		var tip := Vector2(x1 - f_size * 0.90, y0 + f_size * 0.94)
		var shadow_flap := PackedVector2Array([
			Vector2(x1 - f_size, y0 + 3.0),
			Vector2(x1 - 2.0, y0 + f_size + 4.0),
			tip + Vector2(-4.0, 6.0),
		])
		draw_colored_polygon(shadow_flap, Color(0.18, 0.13, 0.08, 0.25 * fold_t))
		var flap := PackedVector2Array([
			Vector2(x1 - f_size, y0),
			Vector2(x1, y0 + f_size),
			tip,
		])
		draw_colored_polygon(flap, Color("#dfd0b2"))
		draw_polyline(flap, Color("#73533d"), 1.8, true)
		draw_line(Vector2(x1 - f_size, y0), Vector2(x1, y0 + f_size), Color("#9c8364"), 1.3)

	if not score_flattened:
		draw_string(font, Vector2(218.0, 444.0), "最上面那一页的右上角卷了起来，盖住了页码。按下下方按钮把它一点点压平。", HORIZONTAL_ALIGNMENT_LEFT, 536.0, 14, Color("#6e533b"))
	else:
		draw_string(font, Vector2(218.0, 444.0), "最上面折起的那只角，此刻已被你在灯下一厘一厘压平，页码整整齐齐露了出来。", HORIZONTAL_ALIGNMENT_LEFT, 536.0, 14, Color("#245238"))
