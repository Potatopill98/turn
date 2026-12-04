extends Control

## 第一幕可交互物证查看器（全程序化博物级手绘插画 + 清晰中文标注）：
## 支持 mode: "photos" / "cert" / "notice" / "training" / "ticket" / "station" / "passbook" / "letter" / "scorebook"

signal state_changed
signal reread_completed
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")
const Act1Data = preload("res://act1/act1_data.gd")

var font: Font
var hand_font: Font
var sfx_player: AudioStreamPlayer

var mode: String = "photos"
var _elapsed: float = 0.0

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
	match target_mode:
		"score":
			target_mode = "scorebook"
		"rehearsal":
			target_mode = "notice"
		"savings":
			target_mode = "passbook"
		"envelope":
			target_mode = "letter"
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
	_elapsed += delta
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
			_status_label.text = "已抄录背面日子：%s" % Act1Data.FATHER_CERT_DD if TurnState.has_flag(Act1Data.FLAG_CERT_SEEN) else "证书正面印着年份，翻过来看手写日期。"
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


# ==============================================================================
# 博物级程序化材质与通用绘图原语
# ==============================================================================
func _draw_desk_backdrop(outer_frame: Rect2) -> void:
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.04, 0.90))
	draw_rect(Rect2(outer_frame.position + Vector2(6.0, 8.0), outer_frame.size), Color(0.01, 0.01, 0.02, 0.55))
	ArtKit.draw_v_gradient(self, outer_frame, Color("#242b2f"), Color("#181e21"), 14)

	# 细腻陈年青灰木桌纹理
	var plank_y: float = outer_frame.position.y + 44.0
	var p_idx: int = 0
	while plank_y < outer_frame.end.y - 12.0:
		if p_idx % 2 == 0:
			draw_rect(Rect2(outer_frame.position.x + 6.0, plank_y, outer_frame.size.x - 12.0, 42.0), Color(0.0, 0.0, 0.0, 0.035))
		draw_line(Vector2(outer_frame.position.x + 8.0, plank_y), Vector2(outer_frame.end.x - 8.0, plank_y), Color(0.07, 0.08, 0.09, 0.28), 1.0)
		draw_line(Vector2(outer_frame.position.x + 8.0, plank_y + 1.4), Vector2(outer_frame.end.x - 8.0, plank_y + 1.4), Color(0.85, 0.80, 0.70, 0.03), 1.0)
		p_idx += 1
		plank_y += 46.0

	# 顶部微暖书案台灯光晕
	var lamp_pulse: float = 0.075 + 0.012 * sin(_elapsed * 1.6)
	ArtKit.draw_soft_glow(self, Vector2(480.0, 274.0), 330.0, Color("#f2cf8c"), lamp_pulse, 6)

	# 顶栏衬底与金丝双框
	draw_rect(Rect2(outer_frame.position.x + 2.0, outer_frame.position.y + 2.0, outer_frame.size.x - 4.0, 74.0), Color(0.08, 0.11, 0.13, 0.42))
	draw_line(Vector2(outer_frame.position.x + 16.0, outer_frame.position.y + 74.0), Vector2(outer_frame.end.x - 16.0, outer_frame.position.y + 74.0), Color(ThemeKit.GOLD_DIM, 0.26), 1.0)
	draw_rect(outer_frame, ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_frame.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_frame, ThemeKit.GOLD, 12.0, 2.0)


func _draw_vintage_paper(rect: Rect2, base_col: Color, fold_h: bool = false, fold_v: bool = false, edge_wear: bool = true) -> void:
	# 柔和双层桌面投影
	draw_rect(Rect2(rect.position + Vector2(6.0, 8.0), rect.size), Color(0.02, 0.02, 0.03, 0.34))
	draw_rect(Rect2(rect.position + Vector2(2.5, 3.5), rect.size), Color(0.02, 0.02, 0.03, 0.24))

	# 温润泛黄纸张纵向明暗渐变
	ArtKit.draw_v_gradient(self, rect, base_col.lightened(0.045), base_col.darkened(0.075), 12)

	# 细腻棉纸纤维横向暗丝与浅丝
	var seed_v: int = int(absf(rect.position.x * 11.0 + rect.position.y * 17.0))
	for fi: int in range(14):
		var fy: float = rect.position.y + 10.0 + fposmod(float((seed_v + fi * 43) % 197) / 197.0 * maxf(16.0, rect.size.y - 20.0), maxf(16.0, rect.size.y - 20.0))
		var fx: float = rect.position.x + 8.0 + float((seed_v + fi * 31) % maxi(20, int(rect.size.x * 0.42)))
		var fw: float = minf(rect.end.x - fx - 8.0, 48.0 + float((fi * 29) % 120))
		var fc: Color = Color(base_col.darkened(0.14), 0.16) if (fi % 2 == 0) else Color(1.0, 0.98, 0.92, 0.18)
		draw_line(Vector2(fx, fy), Vector2(fx + fw, fy), fc, 1.0)

	# 四边旧纸茶色包浆与微暗角
	if edge_wear:
		var ew: float = minf(16.0, rect.size.x * 0.06)
		var wear_col := Color("#8a6842", 0.11)
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, ew * 0.7), wear_col)
		draw_rect(Rect2(rect.position.x, rect.end.y - ew * 0.9, rect.size.x, ew * 0.9), Color("#7a5a38", 0.15))
		draw_rect(Rect2(rect.position.x, rect.position.y, ew * 0.65, rect.size.y), wear_col)
		draw_rect(Rect2(rect.end.x - ew * 0.75, rect.position.y, ew * 0.75, rect.size.y), Color("#7a5a38", 0.13))

	# 清晰纸张对折折痕（暗线 + 亮脊）
	if fold_h:
		var cy: float = rect.get_center().y
		draw_rect(Rect2(rect.position.x + 1.0, cy - 5.0, rect.size.x - 2.0, 5.0), Color(0.24, 0.17, 0.10, 0.08))
		draw_line(Vector2(rect.position.x + 2.0, cy), Vector2(rect.end.x - 2.0, cy), Color(0.32, 0.23, 0.14, 0.32), 1.4)
		draw_line(Vector2(rect.position.x + 2.0, cy + 1.6), Vector2(rect.end.x - 2.0, cy + 1.6), Color(1.0, 0.98, 0.92, 0.44), 1.2)
	if fold_v:
		var cx: float = rect.get_center().x
		draw_rect(Rect2(cx - 4.0, rect.position.y + 1.0, 4.0, rect.size.y - 2.0), Color(0.24, 0.17, 0.10, 0.07))
		draw_line(Vector2(cx, rect.position.y + 2.0), Vector2(cx, rect.end.y - 2.0), Color(0.32, 0.23, 0.14, 0.30), 1.4)
		draw_line(Vector2(cx + 1.5, rect.position.y + 2.0), Vector2(cx + 1.5, rect.end.y - 2.0), Color(1.0, 0.98, 0.92, 0.42), 1.1)


func _draw_star_polygon(center: Vector2, outer_r: float, inner_r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (TAU / 10.0)
		var rad: float = outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, col)


func _draw_red_seal(center: Vector2, radius: float, ring_label: String = "", alpha_mult: float = 1.0) -> void:
	var verm := Color("#b8332a")
	var ink_a: float = 0.82 * alpha_mult
	# 轻微印泥外渗与内外双圆环
	draw_arc(center, radius + 0.8, 0.0, TAU, 36, Color(verm, 0.16 * alpha_mult), 2.4, true)
	draw_arc(center, radius, 0.0, TAU, 36, Color(verm, ink_a), maxf(2.0, radius * 0.088), true)
	draw_arc(center, radius * 0.86, 0.0, TAU, 32, Color(verm, 0.62 * alpha_mult), maxf(1.0, radius * 0.032), true)

	# 上弧 14 组仿宋体公章环字短划，营造真实公章文字节奏
	for ti: int in range(14):
		var frac: float = float(ti) / 13.0
		var ang: float = lerpf(PI * 0.92, PI * 2.08, frac)
		var dir := Vector2(cos(ang), sin(ang))
		var tang := Vector2(-dir.y, dir.x)
		var p_in := center + dir * (radius * 0.58)
		var p_out := center + dir * (radius * 0.77)
		var p_mid := center + dir * (radius * 0.68)
		draw_line(p_in, p_out, Color(verm, 0.76 * alpha_mult), maxf(1.2, radius * 0.044), true)
		draw_line(p_mid - tang * (radius * 0.06), p_mid + tang * (radius * 0.06), Color(verm, 0.72 * alpha_mult), maxf(1.1, radius * 0.036), true)

	# 底部装饰圆点
	for bi: int in range(3):
		var bang: float = lerpf(PI * 0.34, PI * 0.66, float(bi) / 2.0)
		draw_circle(center + Vector2(cos(bang), sin(bang)) * (radius * 0.72), maxf(1.1, radius * 0.036), Color(verm, 0.68 * alpha_mult))

	# 中心正五角星
	_draw_star_polygon(center, radius * 0.34, radius * 0.135, Color(verm, ink_a))

	# 可选印章下弧简称
	if not ring_label.is_empty() and radius >= 26.0 and font != null:
		var lbl_sz: int = clampi(int(round(radius * 0.24)), 8, 11)
		draw_string(font, Vector2(center.x - radius * 0.65, center.y + radius * 0.56), ring_label, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.30, lbl_sz, Color(verm, 0.80 * alpha_mult))


func _draw_photo_mounts_and_glare(outer_r: Rect2, photo_r: Rect2) -> void:
	# 胶片照片内暗角与边缘柔晕
	var vig_c := Color("#2a1c12", 0.18)
	draw_rect(Rect2(photo_r.position.x, photo_r.position.y, photo_r.size.x, 12.0), vig_c)
	draw_rect(Rect2(photo_r.position.x, photo_r.end.y - 12.0, photo_r.size.x, 12.0), Color("#2a1c12", 0.22))
	draw_rect(Rect2(photo_r.position.x, photo_r.position.y, 12.0, photo_r.size.y), vig_c)
	draw_rect(Rect2(photo_r.end.x - 12.0, photo_r.position.y, 12.0, photo_r.size.y), vig_c)

	# 桌面玻璃斜向反光带（严格裁切于相片框内）
	var gx0: float = photo_r.position.x + photo_r.size.x * 0.16
	var gx1: float = photo_r.position.x + photo_r.size.x * 0.31
	draw_colored_polygon(PackedVector2Array([
		Vector2(gx0, photo_r.position.y),
		Vector2(gx1, photo_r.position.y),
		Vector2(maxf(photo_r.position.x, gx1 - photo_r.size.y * 0.55), photo_r.end.y),
		Vector2(maxf(photo_r.position.x, gx0 - photo_r.size.y * 0.55), photo_r.end.y),
	]), Color(1.0, 0.99, 0.95, 0.085))
	var gx2: float = photo_r.position.x + photo_r.size.x * 0.36
	var gx3: float = photo_r.position.x + photo_r.size.x * 0.40
	draw_colored_polygon(PackedVector2Array([
		Vector2(gx2, photo_r.position.y),
		Vector2(gx3, photo_r.position.y),
		Vector2(maxf(photo_r.position.x, gx3 - photo_r.size.y * 0.55), photo_r.end.y),
		Vector2(maxf(photo_r.position.x, gx2 - photo_r.size.y * 0.55), photo_r.end.y),
	]), Color(1.0, 0.99, 0.95, 0.055))

	# 相框细双线与白边卡纸阴影
	draw_rect(photo_r, Color("#3e2f23", 0.72), false, 1.6)
	draw_rect(photo_r.grow(2.5), Color(1.0, 0.98, 0.92, 0.42), false, 1.0)
	draw_rect(outer_r, Color("#73533d"), false, 1.8)

	# 四角复古黑色三角相角贴（相册插角）
	var cs: float = 24.0
	var mount_col := Color("#231e1b")
	var mount_hi := Color("#8a7356", 0.65)
	var corners: Array = [
		[outer_r.position, Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(outer_r.end.x, outer_r.position.y), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(outer_r.position.x, outer_r.end.y), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[outer_r.end, Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
	]
	for c_it in corners:
		var cp: Vector2 = c_it[0] as Vector2
		var dx: Vector2 = c_it[1] as Vector2
		var dy: Vector2 = c_it[2] as Vector2
		var tri := PackedVector2Array([
			cp - dx * 2.0 - dy * 2.0,
			cp + dx * cs - dy * 2.0,
			cp - dx * 2.0 + dy * cs,
		])
		draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(1.5, 2.0), tri[1] + Vector2(1.5, 2.0), tri[2] + Vector2(1.5, 2.0)]), Color(0.0, 0.0, 0.0, 0.24))
		draw_colored_polygon(tri, mount_col)
		draw_line(tri[1], tri[2], mount_hi, 1.2, true)


func _build_guitar_body_poly(scale_x: float = 1.0, scale_y: float = 1.0, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var half_pts: Array = [
		Vector2(0.0, -35.0),
		Vector2(11.0, -34.0),
		Vector2(22.0, -28.0),
		Vector2(27.5, -18.0),
		Vector2(26.5, -7.0),
		Vector2(20.5, 2.0),
		Vector2(25.0, 12.0),
		Vector2(34.0, 24.0),
		Vector2(35.5, 36.0),
		Vector2(30.0, 46.0),
		Vector2(17.0, 52.0),
		Vector2(0.0, 53.5),
	]
	var out := PackedVector2Array()
	for pt in half_pts:
		var v: Vector2 = pt as Vector2
		out.append(Vector2(v.x * scale_x, v.y * scale_y) + offset)
	for ri: int in range(half_pts.size() - 2, 0, -1):
		var vr: Vector2 = half_pts[ri] as Vector2
		out.append(Vector2(-vr.x * scale_x, vr.y * scale_y) + offset)
	return out


func _draw_acoustic_guitar(center: Vector2, sc: float, angle_rad: float, highlight_3rd: bool = false, sepia: bool = false) -> void:
	draw_set_transform(center, angle_rad, Vector2(sc, sc))

	var c_side := Color("#3d2d22") if sepia else Color("#4a2917")
	var c_edge := Color("#615140") if sepia else Color("#7d4623")
	var c_mid := Color("#85735e") if sepia else Color("#b06e3a")
	var c_lit := Color("#a8957c") if sepia else Color("#d29456")
	var c_bind := Color("#dfd5c0") if sepia else Color("#f0e2c4")
	var c_neck := Color("#3b3228") if sepia else Color("#3c2214")
	var c_guard := Color("#2f2720") if sepia else Color("#3c1810")
	var c_ink := Color("#1e1a16")

	# 1) 琴箱侧厚与云杉渐层日落色共鸣箱
	var side_poly := _build_guitar_body_poly(1.02, 1.01, Vector2(3.2, 3.6))
	draw_colored_polygon(side_poly, c_side)
	var body_poly := _build_guitar_body_poly(1.0, 1.0, Vector2.ZERO)
	draw_colored_polygon(body_poly, c_edge)
	draw_colored_polygon(_build_guitar_body_poly(0.86, 0.88, Vector2(0.0, 1.5)), c_mid)
	draw_colored_polygon(_build_guitar_body_poly(0.60, 0.64, Vector2(-1.5, 2.5)), Color(c_lit, 0.85))

	# 竖向云杉木纹与左上油漆高光
	for gi: int in range(-4, 5):
		var gx: float = float(gi) * 5.2
		var gy0: float = -24.0 + absf(gx) * 0.45
		var gy1: float = 47.0 - absf(gx) * 0.35
		draw_line(Vector2(gx, gy0), Vector2(gx, gy1), Color(c_side, 0.16), 0.9)
	draw_polyline(PackedVector2Array([
		Vector2(-22.0, -18.0), Vector2(-18.0, -25.0), Vector2(-10.0, -29.0),
	]), Color(1.0, 0.97, 0.90, 0.34), 2.4, true)
	draw_polyline(PackedVector2Array([
		Vector2(-29.0, 26.0), Vector2(-27.0, 38.0), Vector2(-20.0, 45.0),
	]), Color(1.0, 0.97, 0.90, 0.24), 2.2, true)

	# 象牙白包边 + 墨线外框
	draw_polyline(body_poly, c_bind, 2.0, true)
	draw_line(body_poly[body_poly.size() - 1], body_poly[0], c_bind, 2.0, true)
	draw_polyline(body_poly, c_ink, 1.2, true)
	draw_line(body_poly[body_poly.size() - 1], body_poly[0], c_ink, 1.2, true)

	# 2) 玳瑁色水滴护板
	var pg := PackedVector2Array([
		Vector2(12.0, -9.0), Vector2(19.0, -3.0), Vector2(24.0, 10.0),
		Vector2(22.0, 22.0), Vector2(14.0, 24.0), Vector2(9.0, 14.0), Vector2(11.0, 2.0),
	])
	draw_colored_polygon(pg, c_guard)
	draw_polyline(pg, Color(c_lit, 0.30), 0.9, true)

	# 3) 音孔 + 同心金贝镶嵌音孔花纹
	var hole_c := Vector2(0.0, -5.0)
	draw_circle(hole_c, 11.2, Color("#17110d"))
	draw_rect(Rect2(-6.5, -9.5, 13.0, 8.0), Color("#d6c39c", 0.32))
	draw_arc(hole_c, 12.8, 0.0, TAU, 24, c_bind, 1.2, true)
	draw_arc(hole_c, 14.5, 0.0, TAU, 24, Color("#d4a459" if not sepia else "#b5a68e", 0.85), 1.0, true)

	# 4) 玫瑰木琴桥 + 骨质弦枕 + 6颗象牙固弦锥
	var bridge := PackedVector2Array([
		Vector2(-15.5, 22.0), Vector2(-12.0, 20.5), Vector2(12.0, 20.5),
		Vector2(15.5, 22.0), Vector2(15.5, 28.5), Vector2(-15.5, 28.5),
	])
	draw_colored_polygon(bridge, c_neck)
	draw_line(Vector2(-11.0, 22.8), Vector2(11.0, 22.2), c_bind, 1.5)
	for pi: int in range(6):
		var px: float = -7.5 + float(pi) * 3.0
		draw_circle(Vector2(px, 26.2), 1.15, c_bind)

	# 5) 玫瑰木指板 + 金属品丝 + 珍珠贝品记点
	var neck_poly := PackedVector2Array([
		Vector2(-6.6, -18.0), Vector2(6.6, -18.0),
		Vector2(4.8, -104.0), Vector2(-4.8, -104.0),
	])
	draw_colored_polygon(neck_poly, c_neck)
	draw_polyline(neck_poly, c_ink, 1.1, true)
	draw_line(Vector2(-5.0, -104.0), Vector2(5.0, -104.0), c_bind, 2.2) # 上弦枕
	var fret_y: float = -98.0
	for fi: int in range(13):
		var fw: float = lerpf(4.8, 6.4, float(fi) / 12.0)
		draw_line(Vector2(-fw, fret_y), Vector2(fw, fret_y), Color("#cfc6b4", 0.72), 0.9)
		if fi in [2, 4, 6, 8, 11]:
			draw_circle(Vector2(0.0, fret_y - 2.6), 1.15, Color("#f2ead8", 0.88))
		fret_y += 6.2

	# 6) 琴头与 6 颗黄铜卷弦器旋钮
	var head_poly := PackedVector2Array([
		Vector2(-5.0, -104.0), Vector2(-7.8, -110.0), Vector2(-7.0, -128.0),
		Vector2(0.0, -130.5), Vector2(7.0, -128.0), Vector2(7.8, -110.0), Vector2(5.0, -104.0),
	])
	draw_colored_polygon(head_poly, c_neck.darkened(0.12))
	draw_polyline(head_poly, c_ink, 1.1, true)
	var peg_col := Color("#c8b89a") if sepia else Color("#e0b668")
	for side_i in [-1.0, 1.0]:
		for ki: int in range(3):
			var ky: float = -111.5 - float(ki) * 6.2
			draw_line(Vector2(side_i * 6.8, ky), Vector2(side_i * 11.0, ky), peg_col.darkened(0.25), 1.4)
			draw_circle(Vector2(side_i * 11.4, ky), 2.1, peg_col)
			draw_circle(Vector2(side_i * 3.2, ky), 1.25, peg_col.lightened(0.15))

	# 7) 六根细琴弦（可选高亮第三弦）
	for si: int in range(6):
		var sx_b: float = -7.5 + float(si) * 3.0
		var sx_n: float = -3.8 + float(si) * 1.52
		var is_3rd: bool = (si == 2)
		var scol: Color = ThemeKit.GOLD if (highlight_3rd and is_3rd) else Color("#ede5d3", 0.65)
		var sw: float = 1.65 if (highlight_3rd and is_3rd) else 0.72
		draw_line(Vector2(sx_b, 25.0), Vector2(sx_n, -104.0), scol, sw, true)

	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var outer_frame := Rect2(52.0, 24.0, 856.0, 550.0)
	_draw_desk_backdrop(outer_frame)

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


# ==============================================================================
# 模式 1：八仙桌玻璃下 · 父女四阶段合影（4 幕独立绘本级场景 + 真实乐凯相纸背面）
# ==============================================================================
func _draw_photos() -> void:
	var p: Dictionary = Act1Data.FAMILY_PHOTOS[photo_idx]
	draw_string(font, Vector2(78.0, 58.0), "八仙桌玻璃下 · 父女四阶段合影（第 %d / 4 张）" % (photo_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(78.0, 86.0), "拍摄地点：%s · %s" % [p["stage"], p["scene"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)

	var card := Rect2(196.0, 110.0, 568.0, 392.0)
	if not photo_flipped:
		_draw_vintage_paper(card, Color("#eee3cd"), false, false, true)
		var photo_r := Rect2(214.0, 126.0, 532.0, 266.0)
		match photo_idx:
			0:
				_draw_photo_scene_0(photo_r)
			1:
				_draw_photo_scene_1(photo_r)
			2:
				_draw_photo_scene_2(photo_r)
			_:
				_draw_photo_scene_3(photo_r)
		_draw_photo_mounts_and_glare(card, photo_r)

		# 相片下方说明与 4 阶段胶片圆点（严格 y=406..492，绝不遮挡画面）
		draw_multiline_string(font, Vector2(218.0, 418.0), str(p["front"]), HORIZONTAL_ALIGNMENT_LEFT, 524.0, 15, 2, ThemeKit.INK, WRAP_FLAGS)
		draw_line(Vector2(218.0, 464.0), Vector2(742.0, 464.0), Color("#b59f7f", 0.55), 1.0)
		draw_string(font, Vector2(218.0, 486.0), "点击下方「翻到照片背面」看陈守业留在背面的笔迹。", HORIZONTAL_ALIGNMENT_LEFT, 410.0, 12, Color("#6e5840"))
		for di: int in range(4):
			var dp := Vector2(678.0 + float(di) * 18.0, 481.0)
			if di == photo_idx:
				draw_circle(dp, 4.5, ThemeKit.RED)
			else:
				draw_circle(dp, 3.0, Color("#a89375", 0.65))
	else:
		_draw_photo_back(card, p)


func _draw_photo_scene_0(r: Rect2) -> void:
	# 第 1 张：四岁左右 · 小卖部门口塑料凳上（暖金午后夕阳胶片色调）
	ArtKit.draw_v_gradient(self, r, Color("#dfbe88"), Color("#bf905c"), 10)
	ArtKit.draw_soft_glow(self, Vector2(r.position.x + 86.0, r.position.y + 52.0), 140.0, Color("#ffdf9e"), 0.24, 5)

	# 老陈小卖部外墙与门廊
	var wall_r := Rect2(r.position.x, r.position.y + 24.0, r.size.x, 186.0)
	ArtKit.draw_plaster_wall(self, wall_r, Color("#d9c6a3"), 0.04)
	# 绿漆木质护墙板
	draw_rect(Rect2(r.position.x, r.position.y + 158.0, r.size.x, 52.0), Color("#5c7464"))
	draw_line(Vector2(r.position.x, r.position.y + 158.0), Vector2(r.end.x, r.position.y + 158.0), Color("#3d4f43"), 2.0)

	# 店铺木门框与温暖暗部内景
	var door_r := Rect2(r.position.x + 88.0, r.position.y + 62.0, 134.0, 148.0)
	draw_rect(door_r, Color("#3a281d"))
	draw_rect(door_r.grow(-5.0), Color("#4e3625"))
	ArtKit.draw_soft_glow(self, door_r.get_center(), 52.0, Color("#f2c179"), 0.16, 4)
	draw_rect(door_r, Color("#241912"), false, 2.0)
	# 门楣木招牌「老陈小卖部」
	var sign_r := Rect2(r.position.x + 76.0, r.position.y + 34.0, 158.0, 26.0)
	draw_rect(sign_r, Color("#7d342b"))
	draw_rect(sign_r, Color("#e2be79"), false, 1.4)
	draw_string(font, sign_r.position + Vector2(0.0, 18.0), "老陈小卖部", HORIZONTAL_ALIGNMENT_CENTER, sign_r.size.x, 14, Color("#f7e8c4"))

	# 右侧橱窗与玻璃罐剪影（糖果罐、汽水瓶）
	var win_r := Rect2(r.position.x + 266.0, r.position.y + 68.0, 212.0, 96.0)
	ArtKit.draw_window_pane(self, win_r, Color("#997c59"), Color("#573a27"), true, false, _elapsed)
	for ji: int in range(5):
		var jx: float = win_r.position.x + 18.0 + float(ji) * 38.0
		var jar_col := Color("#c76e4e", 0.55) if ji % 2 == 0 else Color("#6e9678", 0.55)
		draw_rect(Rect2(jx, win_r.end.y - 30.0, 18.0, 24.0), jar_col)
		draw_rect(Rect2(jx + 2.0, win_r.end.y - 34.0, 14.0, 5.0), Color("#b54b3c", 0.72))

	# 顶部红白条纹遮阳篷与波浪花边
	var stripe_w: float = 26.6
	for si: int in range(20):
		var sx: float = r.position.x + float(si) * stripe_w
		var sw: float = minf(stripe_w + 0.5, r.end.x - sx)
		var scol := Color("#b84339") if (si % 2 == 0) else Color("#efe5d0")
		draw_rect(Rect2(sx, r.position.y, sw, 26.0), scol)
		draw_circle(Vector2(sx + sw * 0.5, r.position.y + 26.0), sw * 0.48, scol.darkened(0.08))
	draw_rect(Rect2(r.position.x, r.position.y + 30.0, r.size.x, 8.0), Color(0.14, 0.08, 0.05, 0.22))

	# 屋檐小暖红灯笼
	var lan_c := Vector2(r.position.x + 48.0, r.position.y + 52.0)
	draw_line(Vector2(lan_c.x, r.position.y + 26.0), lan_c + Vector2(0.0, -10.0), Color("#3a271c"), 1.6)
	ArtKit.draw_soft_glow(self, lan_c, 28.0, Color("#f2a154"), 0.22, 4)
	draw_set_transform(lan_c, 0.0, Vector2(1.15, 0.92))
	draw_circle(Vector2.ZERO, 11.5, Color("#c73f33"))
	draw_arc(Vector2.ZERO, 11.5, 0.0, TAU, 16, Color("#521b16"), 1.2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(lan_c.x - 5.0, lan_c.y - 12.0, 10.0, 3.0), Color("#d9ad5b"))
	draw_rect(Rect2(lan_c.x - 5.0, lan_c.y + 9.5, 10.0, 3.0), Color("#d9ad5b"))
	draw_line(lan_c + Vector2(0.0, 12.5), lan_c + Vector2(0.0, 22.0), Color("#d9ad5b"), 1.6)

	# 门口青石台阶与午后暖地面
	var ground_r := Rect2(r.position.x, r.position.y + 210.0, r.size.x, r.size.y - 210.0)
	ArtKit.draw_cobblestone_road(self, ground_r, Color("#9b8c74"), 0.05)

	# 鲜红四脚塑料凳（含手提椭圆孔与立体凳脚投影）
	var stool_c := Vector2(r.position.x + 178.0, r.position.y + 220.0)
	ArtKit.draw_shadow_ellipse(self, stool_c + Vector2(3.0, 30.0), 28.0, 7.0, 0.30)
	var leg_col := Color("#a82c26")
	draw_colored_polygon(PackedVector2Array([stool_c + Vector2(-20.0, 0.0), stool_c + Vector2(-13.0, 0.0), stool_c + Vector2(-18.0, 30.0), stool_c + Vector2(-24.0, 30.0)]), leg_col)
	draw_colored_polygon(PackedVector2Array([stool_c + Vector2(20.0, 0.0), stool_c + Vector2(13.0, 0.0), stool_c + Vector2(18.0, 30.0), stool_c + Vector2(24.0, 30.0)]), leg_col.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([stool_c + Vector2(-12.0, 2.0), stool_c + Vector2(-6.0, 2.0), stool_c + Vector2(-8.0, 25.0), stool_c + Vector2(-13.0, 25.0)]), leg_col.darkened(0.22))
	draw_colored_polygon(PackedVector2Array([stool_c + Vector2(12.0, 2.0), stool_c + Vector2(6.0, 2.0), stool_c + Vector2(8.0, 25.0), stool_c + Vector2(13.0, 25.0)]), leg_col.darkened(0.25))
	var seat := PackedVector2Array([
		stool_c + Vector2(-23.0, -4.0), stool_c + Vector2(23.0, -4.0),
		stool_c + Vector2(20.0, 4.0), stool_c + Vector2(-20.0, 4.0),
	])
	draw_colored_polygon(seat, Color("#d43f35"))
	draw_polyline(seat, Color("#5c1814"), 1.2, true)
	draw_rect(Rect2(stool_c.x - 5.0, stool_c.y - 2.0, 10.0, 3.0), Color("#701e19"))

	# 年轻老陈（满头黑发、蹲身笑着守在女儿身旁）
	ArtKit.draw_character(self, Vector2(r.position.x + 292.0, r.position.y + 246.0), Color("#496366"), Color("#241f1e"), {
		"height": 148.0,
		"facing": -1,
		"emotion": "happy",
		"squat": 0.30,
		"bend": 0.14,
		"bend_dir": -1.0,
		"shirt": Color("#efe4ce"),
		"pants": Color("#2a3238"),
	})

	# 四岁陈小满（红砖毛衣、双髻红发绳、欢喜笑脸）
	var xm_pos := Vector2(r.position.x + 204.0, r.position.y + 248.0)
	ArtKit.draw_character(self, xm_pos, Color("#b85343"), Color("#241e1f"), {
		"height": 84.0,
		"facing": 0,
		"emotion": "happy",
		"twin_buns": true,
		"hairclip": true,
		"dress": true,
		"shirt": Color("#f6ecda"),
		"pants": Color("#383a44"),
	})
	# 双小辫红蝴蝶结细节
	var head_y_approx: float = xm_pos.y - 56.0
	for sgn in [-1.0, 1.0]:
		draw_circle(Vector2(xm_pos.x + sgn * 10.5, head_y_approx - 1.0), 2.5, Color("#d6433a"))
		draw_line(Vector2(xm_pos.x + sgn * 12.0, head_y_approx + 1.0), Vector2(xm_pos.x + sgn * 16.0, head_y_approx + 9.0), Color("#262022"), 3.2, true)

	# 比四岁小满还高的旧木吉他（斜抱怀中）
	_draw_acoustic_guitar(Vector2(r.position.x + 220.0, r.position.y + 206.0), 0.56, -0.34, false, false)

	# 暖棕老相片统一滤镜釉层
	draw_rect(r, Color("#d6a360", 0.11))


func _draw_photo_scene_1(r: Rect2) -> void:
	# 第 2 张：小学三年级 · 县城少年宫台阶前（澄澈秋空 + 石阶立柱 + 银杏金叶 + 拎琴盒老陈）
	ArtKit.draw_v_gradient(self, r, Color("#89b2cc"), Color("#dfd0ab"), 10)
	ArtKit.draw_cloud_cluster(self, Vector2(r.position.x + 112.0, r.position.y + 38.0), 0.85, Color("#f7f1e3"), Color("#c7baa6"), 0.82)
	ArtKit.draw_cloud_cluster(self, Vector2(r.position.x + 412.0, r.position.y + 44.0), 0.72, Color("#f7f1e3"), Color("#c7baa6"), 0.74)

	# 县城少年宫宏伟立面
	var bldg_r := Rect2(r.position.x + 56.0, r.position.y + 36.0, 420.0, 146.0)
	ArtKit.draw_plaster_wall(self, bldg_r, Color("#e4d9c3"), 0.0)
	# 传统红褐挑檐屋顶
	ArtKit.draw_tiled_roof(self, bldg_r.position.x - 10.0, bldg_r.end.x + 10.0, bldg_r.position.y + 6.0, r.position.y + 8.0, Color("#8c4338"), 0.0, 14.0)
	# 红底金字牌匾「县城少年宫」
	var plaque := Rect2(r.get_center().x - 76.0, r.position.y + 40.0, 152.0, 26.0)
	draw_rect(plaque, Color("#8a2f29"))
	draw_rect(plaque, Color("#ebc37b"), false, 1.6)
	draw_string(font, plaque.position + Vector2(0.0, 18.0), "县城少年宫", HORIZONTAL_ALIGNMENT_CENTER, plaque.size.x, 14, Color("#f7e5be"))

	# 中央双开大门与两根凹槽浅石柱
	var gate_r := Rect2(r.get_center().x - 62.0, r.position.y + 76.0, 124.0, 104.0)
	draw_rect(gate_r, Color("#4a3428"))
	draw_rect(gate_r.grow(-5.0), Color("#634634"))
	draw_line(Vector2(r.get_center().x, gate_r.position.y), Vector2(r.get_center().x, gate_r.end.y), Color("#261a14"), 2.0)
	draw_rect(Rect2(gate_r.position.x + 10.0, gate_r.position.y + 10.0, 44.0, 34.0), Color("#a9c4d1", 0.55))
	draw_rect(Rect2(gate_r.end.x - 54.0, gate_r.position.y + 10.0, 44.0, 34.0), Color("#a9c4d1", 0.55))

	for col_x in [r.position.x + 114.0, r.end.x - 142.0]:
		var cr := Rect2(col_x, r.position.y + 68.0, 28.0, 114.0)
		ArtKit.draw_v_gradient(self, cr, Color("#efe6d4"), Color("#cfc1a8"), 6)
		draw_rect(Rect2(col_x - 4.0, cr.position.y - 4.0, 36.0, 8.0), Color("#e6dac4"))
		draw_rect(Rect2(col_x - 4.0, cr.end.y - 6.0, 36.0, 8.0), Color("#c4b59c"))
		for fl: int in range(3):
			var fx: float = col_x + 6.0 + float(fl) * 7.5
			draw_line(Vector2(fx, cr.position.y + 6.0), Vector2(fx, cr.end.y - 8.0), Color("#9c8f7a", 0.45), 1.2)
		draw_rect(cr, Color("#6b5e4e"), false, 1.2)

	# 宽阔石阶（5 级阶梯明暗分明）
	var step_top: float = r.position.y + 180.0
	for si: int in range(5):
		var sy: float = step_top + float(si) * 17.5
		var tread_c := Color("#ded5c3").darkened(float(si) * 0.03)
		draw_rect(Rect2(r.position.x, sy, r.size.x, 12.0), tread_c)
		draw_rect(Rect2(r.position.x, sy + 12.0, r.size.x, 5.5), tread_c.darkened(0.20))
		draw_line(Vector2(r.position.x, sy), Vector2(r.end.x, sy), Color("#6e6558", 0.35), 1.0)

	# 两侧秋日金黄银杏树与随风飘落的银杏叶
	ArtKit.draw_layered_tree(self, Vector2(r.position.x + 44.0, r.position.y + 186.0), 0.92, Color("#cf9432"), Color("#f2c85c"), Color("#57402e"), _elapsed, 0.4)
	ArtKit.draw_layered_tree(self, Vector2(r.end.x - 44.0, r.position.y + 188.0), 0.95, Color("#c78c2c"), Color("#f0c454"), Color("#57402e"), _elapsed, 2.1)
	for li: int in range(7):
		var lx: float = r.position.x + 36.0 + fposmod(float(li) * 78.0 + _elapsed * 11.0, r.size.x - 72.0)
		var ly: float = r.position.y + 42.0 + fposmod(float(li) * 34.0 + _elapsed * 16.0, 178.0)
		var l_sw: float = sin(_elapsed * 2.5 + float(li)) * 5.0
		draw_circle(Vector2(lx + l_sw, ly), 2.8, Color("#f0c14b", 0.82))

	# 老陈（站在半步后台阶上，温和带笑拎着棕色硬壳吉他琴盒）
	var chen_p := Vector2(r.position.x + 308.0, r.position.y + 228.0)
	ArtKit.draw_character(self, chen_p, Color("#4a6263"), Color("#2e2a28"), {
		"height": 144.0,
		"facing": -1,
		"emotion": "warm",
		"shirt": Color("#eae0cc"),
		"pants": Color("#2a3238"),
	})
	# 手拎精致棕色硬壳吉他琴盒（葫芦箱轮廓 + 缝线 + 黄铜搭扣）
	var case_c := Vector2(chen_p.x + 34.0, chen_p.y - 34.0)
	ArtKit.draw_shadow_ellipse(self, Vector2(case_c.x, chen_p.y + 1.0), 16.0, 4.5, 0.28)
	var case_poly := PackedVector2Array([
		case_c + Vector2(-9.0, -34.0), case_c + Vector2(9.0, -34.0),
		case_c + Vector2(12.0, -10.0), case_c + Vector2(15.0, 10.0),
		case_c + Vector2(13.0, 30.0), case_c + Vector2(-13.0, 30.0),
		case_c + Vector2(-15.0, 10.0), case_c + Vector2(-12.0, -10.0),
	])
	draw_colored_polygon(case_poly, Color("#4f311f"))
	draw_polyline(case_poly, Color("#24150d"), 1.5, true)
	draw_line(case_poly[case_poly.size() - 1], case_poly[0], Color("#24150d"), 1.5, true)
	# 提手与三颗黄铜锁扣
	draw_arc(case_c + Vector2(-13.0, -4.0), 6.0, PI * 0.5, PI * 1.5, 8, Color("#2e1c11"), 2.4)
	for clasp_y in [-18.0, 2.0, 20.0]:
		draw_rect(Rect2(case_c.x + 8.0, case_c.y + clasp_y, 5.0, 3.5), Color("#e3be6e"))

	# 九岁小满（浅米毛衣配深蓝裙，马尾轻扬）
	ArtKit.draw_character(self, Vector2(r.position.x + 224.0, r.position.y + 248.0), Color("#e6d9bf"), Color("#262022"), {
		"height": 105.0,
		"facing": 0,
		"emotion": "happy",
		"ponytail": true,
		"dress": true,
		"shirt": Color("#faf4e8"),
		"pants": Color("#2d394a"),
	})


func _draw_photo_scene_2(r: Rect2) -> void:
	# 第 3 张：初中毕业那年 · 老镇旧桥边（蓝金河景 + 远镇瓦顶 + 垂柳摇曳 + 栏杆靠琴 + 老陈躲镜头）
	ArtKit.draw_v_gradient(self, Rect2(r.position.x, r.position.y, r.size.x, 122.0), Color("#7ea8c4"), Color("#e6d2aa"), 8)
	ArtKit.draw_cloud_cluster(self, Vector2(r.position.x + 360.0, r.position.y + 34.0), 0.80, Color("#f7f2e8"), Color("#c4cad1"), 0.78)

	# 远岸老镇粉墙黛瓦
	var bank_y: float = r.position.y + 114.0
	draw_rect(Rect2(r.position.x, bank_y - 8.0, r.size.x, 12.0), Color("#637568"))
	var town_houses: Array = [
		[118.0, 56.0, 30.0], [180.0, 74.0, 38.0], [264.0, 62.0, 34.0], [344.0, 82.0, 40.0], [434.0, 66.0, 32.0],
	]
	for th in town_houses:
		var hx: float = r.position.x + float(th[0])
		var hw: float = float(th[1])
		var hh: float = float(th[2])
		draw_rect(Rect2(hx, bank_y - hh, hw, hh), Color("#ded7c8"))
		ArtKit.draw_tiled_roof(self, hx - 2.0, hx + hw + 2.0, bank_y - hh, bank_y - hh - 13.0, Color("#565e66"), 0.0, 4.0)

	# 粼粼河水与动态水波反光
	var river_r := Rect2(r.position.x, bank_y, r.size.x, 78.0)
	ArtKit.draw_v_gradient(self, river_r, Color("#638fa3"), Color("#99b0a6"), 8)
	for wi: int in range(14):
		var wy: float = river_r.position.y + 8.0 + float(wi) * 5.0
		var wx: float = r.position.x + fposmod(float(wi) * 63.0 + sin(_elapsed * 1.4 + float(wi)) * 12.0, r.size.x - 68.0)
		var ww: float = 28.0 + float((wi * 17) % 36)
		draw_line(Vector2(wx, wy), Vector2(wx + ww, wy), Color("#f5e8c8", 0.32), 1.4)

	# 石桥护栏与桥面青石板
	var rail_top: float = r.position.y + 152.0
	var deck_y: float = r.position.y + 196.0
	# 护栏柱列
	var bx: float = r.position.x + 18.0
	while bx < r.end.x - 10.0:
		draw_rect(Rect2(bx, rail_top + 9.0, 9.0, deck_y - rail_top - 9.0), Color("#bcb4a4"))
		draw_rect(Rect2(bx + 6.0, rail_top + 9.0, 3.0, deck_y - rail_top - 9.0), Color("#8c8476"))
		bx += 32.0
	# 石桥扶手顶梁与桥墩
	draw_rect(Rect2(r.position.x, rail_top, r.size.x, 11.0), Color("#d6cebe"))
	draw_rect(Rect2(r.position.x, rail_top + 11.0, r.size.x, 3.0), Color("#7d7568"))
	for pier_x in [r.position.x + 10.0, r.position.x + 258.0, r.end.x - 28.0]:
		draw_rect(Rect2(pier_x, rail_top - 8.0, 18.0, deck_y - rail_top + 10.0), Color("#cfc6b6"))
		draw_rect(Rect2(pier_x, rail_top - 8.0, 18.0, deck_y - rail_top + 10.0), Color("#6e665a"), false, 1.2)
	ArtKit.draw_cobblestone_road(self, Rect2(r.position.x, deck_y, r.size.x, r.end.y - deck_y), Color("#9d978a"), 0.02)

	# 左侧拂风垂柳枝条
	for wi: int in range(6):
		var root := Vector2(r.position.x + 8.0 + float(wi) * 19.0, r.position.y)
		var wlen: float = 88.0 + float((wi * 29) % 58)
		var sway: float = sin(_elapsed * 1.9 + float(wi) * 0.8) * 5.0
		var wpts := PackedVector2Array([
			root,
			root + Vector2(6.0 + sway * 0.4, wlen * 0.45),
			root + Vector2(14.0 + sway, wlen),
		])
		draw_polyline(wpts, Color("#5f7d4e", 0.85), 1.8, true)
		for lfi: int in range(5):
			var lt: float = 0.25 + float(lfi) * 0.17
			var lp := root.lerp(wpts[2], lt)
			draw_circle(lp + Vector2(3.0, 0.0), 3.0, Color("#7fa163", 0.78))
			draw_circle(lp + Vector2(-2.5, 3.0), 2.6, Color("#567346", 0.72))

	# 斜靠在石桥护栏上的木吉他
	_draw_acoustic_guitar(Vector2(r.position.x + 148.0, r.position.y + 196.0), 0.54, 0.24, false, false)

	# 少女陈小满（酒红夹克、长马尾、面对镜头开怀笑）
	ArtKit.draw_character(self, Vector2(r.position.x + 212.0, r.position.y + 248.0), Color("#964e44"), Color("#262126"), {
		"height": 132.0,
		"facing": 0,
		"emotion": "happy",
		"ponytail": true,
		"shirt": Color("#f2eadc"),
		"pants": Color("#2a3442"),
	})

	# 老陈（拘谨地站在画面最右侧边缘，头偏往镜头外看）
	ArtKit.draw_character(self, Vector2(r.end.x - 82.0, r.position.y + 246.0), Color("#4b6362"), Color("#34302e"), {
		"height": 138.0,
		"facing": 1,
		"emotion": "neutral",
		"lean_x": 0.24,
		"shirt": Color("#dfd7c6"),
		"pants": Color("#2a3236"),
	})


func _draw_photo_scene_3(r: Rect2) -> void:
	# 第 4 张：高中毕业演出前 · 学校礼堂后台走廊（冷暖光对比：左舞台金光猩红帷幕 vs 后台走廊）
	# 右侧后台走廊墙与墙裙
	ArtKit.draw_v_gradient(self, r, Color("#d4ccb8"), Color("#afa592"), 8)
	draw_rect(Rect2(r.position.x + 122.0, r.position.y + 138.0, r.size.x - 122.0, 78.0), Color("#6f7b72"))
	draw_line(Vector2(r.position.x + 122.0, r.position.y + 138.0), Vector2(r.end.x, r.position.y + 138.0), Color("#4d5750"), 2.0)
	# 后台公告栏与演出顺序表
	var board_r := Rect2(r.position.x + 332.0, r.position.y + 56.0, 128.0, 68.0)
	draw_rect(board_r, Color("#7d5e41"))
	draw_rect(board_r, Color("#3e2c1d"), false, 2.0)
	draw_rect(Rect2(board_r.position.x + 12.0, board_r.position.y + 10.0, 42.0, 48.0), Color("#f2e8d2"))
	draw_rect(Rect2(board_r.position.x + 64.0, board_r.position.y + 14.0, 50.0, 40.0), Color("#e6d8bd"))
	draw_circle(board_r.position + Vector2(33.0, 12.0), 2.2, ThemeKit.RED)
	draw_circle(board_r.position + Vector2(89.0, 16.0), 2.2, Color("#4a7099"))

	# 木地板走廊
	ArtKit.draw_wood_planks(self, Rect2(r.position.x, r.position.y + 214.0, r.size.x, r.size.y - 214.0), Color("#694d38"), 16.0, 0.08)

	# 左侧通向礼堂舞台的木门洞 + 猩红丝绒幕布 + 舞台金色斜射追光
	var stage_door := Rect2(r.position.x, r.position.y + 20.0, 128.0, 196.0)
	ArtKit.draw_v_gradient(self, stage_door, Color("#f2c874"), Color("#875229"), 8)
	# 猩红丝绒幕布褶皱
	for ci: int in range(4):
		var cx: float = stage_door.position.x + float(ci) * 16.0
		draw_rect(Rect2(cx, stage_door.position.y, 16.0, stage_door.size.y), Color("#8c2828") if ci % 2 == 0 else Color("#6e1d1d"))
	draw_line(Vector2(stage_door.position.x, stage_door.position.y + 120.0), Vector2(stage_door.position.x + 56.0, stage_door.position.y + 114.0), Color("#ebc06a"), 3.0)
	# 门框木柱
	draw_rect(Rect2(stage_door.end.x - 10.0, stage_door.position.y - 6.0, 12.0, stage_door.size.y + 6.0), Color("#422c1d"))
	# 舞台暖金光束斜洒进后台走廊
	draw_colored_polygon(PackedVector2Array([
		Vector2(stage_door.end.x - 4.0, stage_door.position.y + 12.0),
		Vector2(stage_door.end.x + 168.0, r.end.y),
		Vector2(stage_door.position.x + 30.0, r.end.y),
		Vector2(stage_door.end.x - 4.0, stage_door.end.y),
	]), Color("#f7d68d", 0.16))

	# 走廊顶悬挂暖灯
	var bulb := Vector2(r.position.x + 308.0, r.position.y + 30.0)
	draw_line(Vector2(bulb.x, r.position.y), bulb + Vector2(0.0, -6.0), Color("#2b2a29"), 1.6)
	draw_colored_polygon(PackedVector2Array([bulb + Vector2(-14.0, 0.0), bulb + Vector2(14.0, 0.0), bulb + Vector2(8.0, -9.0), bulb + Vector2(-8.0, -9.0)]), Color("#3b4a45"))
	ArtKit.draw_soft_glow(self, bulb + Vector2(0.0, 6.0), 68.0, Color("#f7da99"), 0.24, 5)
	draw_circle(bulb + Vector2(0.0, 3.0), 4.0, Color("#fff5d4"))

	# 十八岁小满（背着黑色加厚琴包，准备登台）
	var xm_p := Vector2(r.position.x + 244.0, r.position.y + 248.0)
	# 背后的黑色软琴包（露出琴头与琴身轮廓）
	draw_set_transform(xm_p + Vector2(14.0, -66.0), 0.34, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7.0, -48.0), Vector2(7.0, -48.0), Vector2(10.0, -10.0),
		Vector2(18.0, 14.0), Vector2(15.0, 42.0), Vector2(-15.0, 42.0),
		Vector2(-18.0, 14.0), Vector2(-10.0, -10.0),
	]), Color("#2b2d32"))
	draw_polyline(PackedVector2Array([
		Vector2(-7.0, -48.0), Vector2(7.0, -48.0), Vector2(10.0, -10.0),
		Vector2(18.0, 14.0), Vector2(15.0, 42.0), Vector2(-15.0, 42.0),
		Vector2(-18.0, 14.0), Vector2(-10.0, -10.0),
	]), Color("#16171a"), 1.3, true)
	draw_rect(Rect2(-9.0, 12.0, 18.0, 16.0), Color("#3b3e45"))
	draw_set_transform(Vector2.ZERO)

	ArtKit.draw_character(self, xm_p, Color("#964e44"), Color("#262126"), {
		"height": 136.0,
		"facing": -1,
		"emotion": "warm",
		"ponytail": true,
		"shirt": Color("#f2eadc"),
		"pants": Color("#252d36"),
	})
	# 胸前斜挎琴包肩带
	draw_line(xm_p + Vector2(-12.0, -72.0), xm_p + Vector2(14.0, -40.0), Color("#302c2a"), 4.2, true)

	# 门边微生白鬓的老陈，手里安静攥着一瓶矿泉水
	var chen_p := Vector2(r.position.x + 388.0, r.position.y + 248.0)
	ArtKit.draw_character(self, chen_p, Color("#4b6362"), Color("#3a3533"), {
		"height": 140.0,
		"facing": -1,
		"emotion": "warm",
		"gray_temples": true,
		"shirt": Color("#dfd7c6"),
		"pants": Color("#2a3236"),
	})
	# 手中透明矿泉水瓶（蓝瓶盖 + 淡青水光 + 蓝白瓶签）
	var bt := Vector2(chen_p.x - 24.0, chen_p.y - 54.0)
	draw_rect(Rect2(bt.x - 4.5, bt.y - 11.0, 9.0, 22.0), Color("#cde9f5", 0.78))
	draw_rect(Rect2(bt.x - 4.5, bt.y - 2.0, 9.0, 8.0), Color("#3c7db0", 0.85))
	draw_rect(Rect2(bt.x - 2.5, bt.y - 14.5, 5.0, 3.8), Color("#2c68a3"))
	draw_line(bt + Vector2(-2.2, -9.0), bt + Vector2(-2.2, 9.0), Color(1.0, 1.0, 1.0, 0.72), 1.3)
	draw_rect(Rect2(bt.x - 4.5, bt.y - 11.0, 9.0, 22.0), Color("#3c5c6e", 0.75), false, 1.0)


func _draw_photo_back(card: Rect2, p: Dictionary) -> void:
	_draw_vintage_paper(card, Color("#f3ead8"), false, false, true)

	# 复古相纸背面斜排「LUCKY COLOR · 乐凯相纸」淡淡水印
	var wm_col := Color("#8a7d68", 0.115)
	for row_i: int in range(4):
		var wy: float = card.position.y + 78.0 + float(row_i) * 86.0
		var wx: float = card.position.x + 48.0 + (34.0 if row_i % 2 == 1 else 0.0)
		draw_set_transform(Vector2(wx, wy), -0.22, Vector2.ONE)
		draw_string(font, Vector2.ZERO, "LUCKY COLOR  ·  乐凯相纸  ·  LUCKY COLOR", HORIZONTAL_ALIGNMENT_LEFT, 430.0, 13, wm_col)
		draw_set_transform(Vector2.ZERO)

	# 卷曲右下角微弱纸角阴影 + 复古墨线边框
	draw_colored_polygon(PackedVector2Array([
		card.end + Vector2(-28.0, 0.0), card.end, card.end + Vector2(0.0, -28.0),
	]), Color("#d9ccb3"))
	draw_line(card.end + Vector2(-28.0, 0.0), card.end + Vector2(0.0, -28.0), Color("#9c896c", 0.55), 1.2)
	draw_rect(card, Color("#73533d"), false, 1.8)
	draw_rect(card.grow(-14.0), Color("#b09a7a", 0.45), false, 1.0)

	# 钢笔抬头与手写笔迹
	draw_string(font, Vector2(232.0, 160.0), "照片背面 · 钢笔手写字迹", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#6e5038"))
	draw_line(Vector2(232.0, 174.0), Vector2(728.0, 174.0), Color("#a89274", 0.75), 1.4)
	var is_code := bool(p.get("has_code", false))
	var ink_col := Color("#9c342b") if is_code else Color("#24364a")
	draw_multiline_string(hand_font, Vector2(232.0, 224.0), str(p["back"]), HORIZONTAL_ALIGNMENT_LEFT, 496.0, 22, -1, ink_col, WRAP_FLAGS)
	draw_line(Vector2(232.0, 324.0), Vector2(468.0, 326.0), Color(ink_col, 0.25), 1.5)

	if is_code:
		var badge := Rect2(232.0, 368.0, 496.0, 82.0)
		draw_rect(badge, Color("#f2d590", 0.28))
		draw_rect(badge, ThemeKit.RED, false, 1.5)
		draw_rect(Rect2(badge.position.x, badge.position.y, 5.0, badge.size.y), ThemeKit.RED)
		draw_string(font, badge.position + Vector2(18.0, 30.0), "重要日期线索 · 「她」的生日月日", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#6e362a"))
		draw_string(hand_font, badge.position + Vector2(18.0, 64.0), "%s   →   四位月日：%s" % [Act1Data.XIAOMAN_BIRTH_DATE, Act1Data.XIAOMAN_BIRTH_MMDD], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ThemeKit.RED)


# ==============================================================================
# 模式 2：八仙桌桌布下 · 破成两半的获奖证书（蓝格棉布 / 参差撕裂双半 / 背面注记）
# ==============================================================================
func _build_cert_half_poly(r: Rect2, tear_right: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps: int = 14
	if tear_right:
		pts.append(r.position)
		pts.append(Vector2(r.end.x, r.position.y))
		for i: int in range(1, steps):
			var t: float = float(i) / float(steps)
			var y: float = lerpf(r.position.y, r.end.y, t)
			var jag: float = 6.5 if (i % 3 == 1) else (-5.5 if (i % 3 == 2) else 2.0)
			pts.append(Vector2(r.end.x + jag, y))
		pts.append(r.end)
		pts.append(Vector2(r.position.x, r.end.y))
	else:
		pts.append(r.position)
		pts.append(Vector2(r.end.x, r.position.y))
		pts.append(r.end)
		pts.append(Vector2(r.position.x, r.end.y))
		for i: int in range(steps - 1, 0, -1):
			var t: float = float(i) / float(steps)
			var y: float = lerpf(r.position.y, r.end.y, t)
			var jag: float = 6.5 if (i % 3 == 1) else (-5.5 if (i % 3 == 2) else 2.0)
			pts.append(Vector2(r.position.x + jag, y))
	return pts


func _build_cert_tear_line(x_base: float, y0: float, y1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps: int = 14
	pts.append(Vector2(x_base, y0))
	for i: int in range(1, steps):
		var t: float = float(i) / float(steps)
		var y: float = lerpf(y0, y1, t)
		var jag: float = 6.5 if (i % 3 == 1) else (-5.5 if (i % 3 == 2) else 2.0)
		pts.append(Vector2(x_base + jag, y))
	pts.append(Vector2(x_base, y1))
	return pts


func _draw_cert() -> void:
	draw_string(font, Vector2(78.0, 58.0), "八仙桌桌布下 · 破成两半的获奖证书", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var desk_r := Rect2(108.0, 106.0, 744.0, 394.0)
	ArtKit.draw_wood_planks(self, desk_r, Color("#3a291e"), 34.0, 0.16)
	draw_rect(desk_r, Color("#6b513b", 0.55), false, 1.4)

	if not cert_cloth_lifted:
		# 桌布右下角隐约露出一角红金获奖证书
		var peek := Rect2(604.0, 344.0, 186.0, 126.0)
		draw_rect(peek, Color("#efe1c2"))
		draw_rect(peek.grow(-5.0), Color("#a83b32"), false, 2.5)
		draw_rect(peek.grow(-10.0), Color("#cfa152"), false, 1.2)
		_draw_red_seal(peek.end - Vector2(46.0, 42.0), 22.0, "", 0.65)

		# 蓝白格棉布桌布（右下角略微掀起折边，织物经纬格纹 + 白线锁边）
		var cloth_r := Rect2(142.0, 120.0, 650.0, 354.0)
		var cloth_poly := PackedVector2Array([
			cloth_r.position,
			Vector2(cloth_r.end.x, cloth_r.position.y),
			Vector2(cloth_r.end.x, cloth_r.end.y - 104.0),
			Vector2(cloth_r.end.x - 122.0, cloth_r.end.y),
			Vector2(cloth_r.position.x, cloth_r.end.y),
		])
		draw_colored_polygon(PackedVector2Array([
			cloth_poly[0] + Vector2(5.0, 7.0), cloth_poly[1] + Vector2(5.0, 7.0),
			cloth_poly[2] + Vector2(5.0, 7.0), cloth_poly[3] + Vector2(5.0, 7.0),
			cloth_poly[4] + Vector2(5.0, 7.0),
		]), Color(0.02, 0.02, 0.03, 0.45))
		draw_colored_polygon(cloth_poly, Color("#ded7c8"))

		# 织布经纬蓝格纹（裁切在翻角线之上）
		var gx: float = cloth_r.position.x + 12.0
		while gx < cloth_r.end.x - 6.0:
			var max_y: float = cloth_r.end.y
			if gx > cloth_r.end.x - 122.0:
				var f_cut: float = (gx - (cloth_r.end.x - 122.0)) / 122.0
				max_y = lerpf(cloth_r.end.y, cloth_r.end.y - 104.0, f_cut)
			draw_rect(Rect2(gx, cloth_r.position.y + 1.0, 18.0, maxf(0.0, max_y - cloth_r.position.y - 2.0)), Color("#496982", 0.34))
			gx += 40.0
		var gy: float = cloth_r.position.y + 14.0
		while gy < cloth_r.end.y - 6.0:
			var max_x: float = cloth_r.end.x
			if gy > cloth_r.end.y - 104.0:
				var f_cut_y: float = (gy - (cloth_r.end.y - 104.0)) / 104.0
				max_x = lerpf(cloth_r.end.x, cloth_r.end.x - 122.0, f_cut_y)
			draw_rect(Rect2(cloth_r.position.x + 1.0, gy, maxf(0.0, max_x - cloth_r.position.x - 2.0), 18.0), Color("#38546b", 0.34))
			gy += 40.0

		# 桌布折角反面与针脚缝线
		var fold_tri := PackedVector2Array([
			Vector2(cloth_r.end.x, cloth_r.end.y - 104.0),
			Vector2(cloth_r.end.x - 122.0, cloth_r.end.y),
			Vector2(cloth_r.end.x - 106.0, cloth_r.end.y - 92.0),
		])
		draw_colored_polygon(fold_tri, Color("#c7bfb0"))
		draw_polyline(fold_tri, Color("#496070"), 1.5, true)
		draw_polyline(cloth_poly, Color("#2f4659"), 1.8, true)
		draw_line(cloth_poly[4], cloth_poly[0], Color("#2f4659"), 1.8, true)
		# 白线锁边小虚线
		var sx: float = cloth_r.position.x + 12.0
		while sx < cloth_r.end.x - 14.0:
			draw_line(Vector2(sx, cloth_r.position.y + 7.0), Vector2(sx + 8.0, cloth_r.position.y + 7.0), Color("#f5f0e4", 0.72), 1.1)
			sx += 16.0

		# 玻璃桌面斜反光与清晰说明底板
		draw_colored_polygon(PackedVector2Array([
			Vector2(210.0, 106.0), Vector2(316.0, 106.0), Vector2(184.0, 500.0), Vector2(108.0, 500.0),
		]), Color(1.0, 0.99, 0.96, 0.06))
		var tip_box := Rect2(246.0, 266.0, 468.0, 50.0)
		draw_rect(tip_box, Color("#161d21", 0.88))
		draw_rect(tip_box, ThemeKit.GOLD, false, 1.4)
		draw_string(font, tip_box.position + Vector2(0.0, 31.0), "蓝格棉布压在桌面玻璃下面，边角好像垫着纸……", HORIZONTAL_ALIGNMENT_CENTER, tip_box.size.x, 16, ThemeKit.PAPER)
		return

	if not cert_flipped:
		# 真实锯齿撕裂两半证书（中间留 18px 裂隙 + 撕口白毛边 + 1994 红金双框 + 麦穗五角星 + 组委会公章）
		var left_r := Rect2(132.0, 126.0, 332.0, 352.0)
		var right_r := Rect2(486.0, 126.0, 336.0, 352.0)
		var l_poly := _build_cert_half_poly(left_r, true)
		var r_poly := _build_cert_half_poly(right_r, false)

		for pair in [[l_poly, left_r, true], [r_poly, right_r, false]]:
			var poly: PackedVector2Array = pair[0] as PackedVector2Array
			var sh_poly := PackedVector2Array()
			for v in poly:
				sh_poly.append((v as Vector2) + Vector2(5.0, 7.0))
			draw_colored_polygon(sh_poly, Color(0.02, 0.02, 0.03, 0.44))
			draw_colored_polygon(poly, Color("#f0e3c6"))

		# 左半红金双框与半枚顶部麦穗五角星徽
		draw_line(left_r.position, Vector2(left_r.end.x, left_r.position.y), Color("#a6362e"), 3.4)
		draw_line(left_r.position, Vector2(left_r.position.x, left_r.end.y), Color("#a6362e"), 3.4)
		draw_line(Vector2(left_r.position.x, left_r.end.y), left_r.end, Color("#a6362e"), 3.4)
		draw_polyline(PackedVector2Array([
			Vector2(left_r.end.x - 4.0, left_r.position.y + 10.0),
			Vector2(left_r.position.x + 10.0, left_r.position.y + 10.0),
			Vector2(left_r.position.x + 10.0, left_r.end.y - 10.0),
			Vector2(left_r.end.x - 4.0, left_r.end.y - 10.0),
		]), Color("#c99c4a"), 1.6)
		draw_rect(Rect2(left_r.position + Vector2(10.0, 10.0), Vector2(14.0, 14.0)), Color("#c99c4a"), false, 1.4)
		draw_rect(Rect2(left_r.position.x + 10.0, left_r.end.y - 24.0, 14.0, 14.0), Color("#c99c4a"), false, 1.4)

		# 右半红金双框
		draw_line(right_r.position, Vector2(right_r.end.x, right_r.position.y), Color("#a6362e"), 3.4)
		draw_line(Vector2(right_r.end.x, right_r.position.y), right_r.end, Color("#a6362e"), 3.4)
		draw_line(Vector2(right_r.position.x, right_r.end.y), right_r.end, Color("#a6362e"), 3.4)
		draw_polyline(PackedVector2Array([
			Vector2(right_r.position.x + 4.0, right_r.position.y + 10.0),
			Vector2(right_r.end.x - 10.0, right_r.position.y + 10.0),
			Vector2(right_r.end.x - 10.0, right_r.end.y - 10.0),
			Vector2(right_r.position.x + 4.0, right_r.end.y - 10.0),
		]), Color("#c99c4a"), 1.6)
		draw_rect(Rect2(right_r.end.x - 24.0, right_r.position.y + 10.0, 14.0, 14.0), Color("#c99c4a"), false, 1.4)
		draw_rect(Rect2(right_r.end.x - 24.0, right_r.end.y - 24.0, 14.0, 14.0), Color("#c99c4a"), false, 1.4)

		# 顶部金色五角星与麦穗装饰（左右呼应）
		_draw_star_polygon(Vector2(left_r.end.x - 36.0, left_r.position.y + 40.0), 11.0, 4.5, Color("#d4a44a"))
		draw_arc(Vector2(left_r.end.x - 36.0, left_r.position.y + 42.0), 18.0, PI * 0.65, PI * 1.35, 10, Color("#c7963e"), 1.8)
		_draw_star_polygon(Vector2(right_r.position.x + 36.0, right_r.position.y + 40.0), 11.0, 4.5, Color("#d4a44a"))
		draw_arc(Vector2(right_r.position.x + 36.0, right_r.position.y + 42.0), 18.0, -PI * 0.35, PI * 0.35, 10, Color("#c7963e"), 1.8)

		# 撕口白毛边与纤维阴影
		var l_tear := _build_cert_tear_line(left_r.end.x, left_r.position.y, left_r.end.y)
		var r_tear := _build_cert_tear_line(right_r.position.x, right_r.position.y, right_r.end.y)
		draw_polyline(l_tear, Color("#faf3e4", 0.96), 4.0, true)
		draw_polyline(l_tear, Color("#8a6848", 0.72), 1.3, true)
		draw_polyline(r_tear, Color("#faf3e4", 0.96), 4.0, true)
		draw_polyline(r_tear, Color("#8a6848", 0.72), 1.3, true)

		# 清晰中文证书正文排版
		draw_string(font, left_r.position + Vector2(28.0, 92.0), str(Act1Data.CERT_DATA["left_title"]), HORIZONTAL_ALIGNMENT_LEFT, 272.0, 20, ThemeKit.RED)
		draw_line(left_r.position + Vector2(28.0, 108.0), left_r.position + Vector2(292.0, 108.0), Color("#c99c4a", 0.72), 1.4)
		draw_multiline_string(font, left_r.position + Vector2(28.0, 146.0), str(Act1Data.CERT_DATA["left_body"]), HORIZONTAL_ALIGNMENT_LEFT, 276.0, 16, -1, ThemeKit.INK, WRAP_FLAGS)

		draw_string(font, right_r.position + Vector2(30.0, 92.0), str(Act1Data.CERT_DATA["right_title"]), HORIZONTAL_ALIGNMENT_LEFT, 276.0, 22, ThemeKit.RED)
		draw_line(right_r.position + Vector2(30.0, 108.0), right_r.position + Vector2(298.0, 108.0), Color("#c99c4a", 0.72), 1.4)
		draw_multiline_string(font, right_r.position + Vector2(30.0, 146.0), str(Act1Data.CERT_DATA["right_body"]), HORIZONTAL_ALIGNMENT_LEFT, 276.0, 16, -1, ThemeKit.INK, WRAP_FLAGS)

		# 真实红公章（省青年艺术大赛组委会）
		_draw_red_seal(Vector2(722.0, 396.0), 38.0, "组委会", 0.95)
	else:
		# 证书右半背面（匹配锯齿撕口硬纸板背面 + 透印浅红章 + 钢笔手写）
		var back_r := Rect2(204.0, 128.0, 552.0, 344.0)
		var b_poly := _build_cert_half_poly(back_r, true)
		var sh_b := PackedVector2Array()
		for v in b_poly:
			sh_b.append((v as Vector2) + Vector2(5.0, 7.0))
		draw_colored_polygon(sh_b, Color(0.02, 0.02, 0.03, 0.44))
		draw_colored_polygon(b_poly, Color("#e8dcc2"))
		# 牛皮硬卡纸纤维线
		for fi: int in range(10):
			var fy: float = back_r.position.y + 24.0 + float(fi) * 32.0
			draw_line(Vector2(back_r.position.x + 14.0, fy), Vector2(back_r.end.x - 16.0, fy), Color("#9c8566", 0.14), 1.0)
		var b_tear := _build_cert_tear_line(back_r.end.x, back_r.position.y, back_r.end.y)
		draw_polyline(b_tear, Color("#f7efdc", 0.95), 4.0, true)
		draw_polyline(b_tear, Color("#8a6848", 0.72), 1.3, true)
		draw_polyline(PackedVector2Array([
			Vector2(back_r.end.x, back_r.position.y), back_r.position,
			Vector2(back_r.position.x, back_r.end.y), back_r.end,
		]), Color("#8c7356"), 1.8)
		# 背面隐约透出正面公章红印
		_draw_red_seal(Vector2(296.0, 392.0), 34.0, "", 0.14)

		draw_string(font, back_r.position + Vector2(38.0, 56.0), "右半证书背面 · 钢笔注记", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#73533d"))
		draw_line(back_r.position + Vector2(38.0, 72.0), back_r.position + Vector2(496.0, 72.0), Color("#a89274", 0.75), 1.4)
		draw_multiline_string(hand_font, back_r.position + Vector2(44.0, 146.0), str(Act1Data.CERT_DATA["back_note"]), HORIZONTAL_ALIGNMENT_LEFT, 470.0, 26, -1, ThemeKit.RED, WRAP_FLAGS)
		draw_line(back_r.position + Vector2(46.0, 232.0), back_r.position + Vector2(356.0, 234.0), Color("#d9a94e", 0.72), 2.4)


# ==============================================================================
# 模式 3：书桌一角 · 1994 省歌舞团红头复试通知（材料③）
# ==============================================================================
func _draw_notice() -> void:
	draw_string(font, Vector2(78.0, 58.0), "书桌一角 · 发黄的旧纸（材料③）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var paper_r := Rect2(142.0, 110.0, 676.0, 384.0) if not notice_zoom else Rect2(94.0, 92.0, 772.0, 412.0)

	if notice_step == 0:
		# 俯视胡桃木书桌角 + 斜压厚玻璃板 + 玻璃下折叠露出红头与红章的旧纸
		var desk_r := Rect2(126.0, 106.0, 708.0, 392.0)
		ArtKit.draw_wood_planks(self, desk_r, Color("#402d20"), 34.0, 0.14)
		draw_rect(desk_r, Color("#785c42", 0.65), false, 1.5)

		# 折成三折的发黄通知书压在玻璃角下
		var folded := Rect2(268.0, 152.0, 424.0, 238.0)
		_draw_vintage_paper(folded, Color("#e4d4b2"), true, false, true)
		draw_rect(folded, Color("#8a6848"), false, 1.5)
		draw_line(Vector2(folded.position.x + 28.0, folded.position.y + 42.0), Vector2(folded.end.x - 28.0, folded.position.y + 42.0), ThemeKit.RED, 2.8)
		draw_line(Vector2(folded.position.x + 28.0, folded.position.y + 47.0), Vector2(folded.end.x - 28.0, folded.position.y + 47.0), ThemeKit.RED, 1.0)
		draw_string(font, folded.position + Vector2(28.0, 32.0), "省歌舞团 · ……通知书", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(ThemeKit.RED, 0.72))
		_draw_red_seal(folded.end - Vector2(68.0, 62.0), 30.0, "歌舞团", 0.52)

		# 厚玻璃板倒角边与冰凉玻璃斜反光
		var glass_poly := PackedVector2Array([
			desk_r.position, Vector2(desk_r.end.x - 68.0, desk_r.position.y),
			Vector2(desk_r.end.x - 160.0, desk_r.end.y), Vector2(desk_r.position.x, desk_r.end.y),
		])
		draw_colored_polygon(glass_poly, Color("#d4ebe6", 0.08))
		draw_line(Vector2(desk_r.end.x - 68.0, desk_r.position.y), Vector2(desk_r.end.x - 160.0, desk_r.end.y), Color("#d8f0ec", 0.55), 3.6)
		draw_line(Vector2(desk_r.end.x - 64.0, desk_r.position.y), Vector2(desk_r.end.x - 156.0, desk_r.end.y), Color("#1b2626", 0.45), 1.6)
		draw_colored_polygon(PackedVector2Array([
			Vector2(214.0, 106.0), Vector2(310.0, 106.0), Vector2(186.0, 498.0), Vector2(126.0, 498.0),
		]), Color(1.0, 1.0, 0.96, 0.08))

		var tip := Rect2(204.0, 418.0, 552.0, 50.0)
		draw_rect(tip, Color("#161d21", 0.88))
		draw_rect(tip, ThemeKit.GOLD, false, 1.4)
		draw_string(font, tip.position + Vector2(0.0, 31.0), "桌角玻璃板下面垫着一张发黄、折过好几道的旧通知纸。", HORIZONTAL_ALIGNMENT_CENTER, tip.size.x, 16, ThemeKit.PAPER)
		return

	_draw_vintage_paper(paper_r, Color("#f2e6cc"), false, false, true)
	# 三等分横向折叠旧痕
	for fi in [0.33, 0.67]:
		var fy: float = paper_r.position.y + paper_r.size.y * fi
		draw_line(Vector2(paper_r.position.x + 2.0, fy), Vector2(paper_r.end.x - 2.0, fy), Color(0.32, 0.23, 0.14, 0.28), 1.3)
		draw_line(Vector2(paper_r.position.x + 2.0, fy + 1.5), Vector2(paper_r.end.x - 2.0, fy + 1.5), Color(1.0, 0.98, 0.92, 0.40), 1.1)
	draw_rect(paper_r, Color("#8a463d"), false, 1.8)

	if notice_step < 3:
		# 左下角反复被手指捏皱暗沉的折耳细节
		var dog_c := Vector2(paper_r.position.x, paper_r.end.y)
		draw_circle(dog_c + Vector2(26.0, -24.0), 34.0, Color("#735232", 0.16))
		draw_colored_polygon(PackedVector2Array([dog_c, dog_c + Vector2(44.0, 0.0), dog_c + Vector2(0.0, -44.0)]), Color("#c7b28d"))
		draw_colored_polygon(PackedVector2Array([dog_c + Vector2(44.0, 0.0), dog_c + Vector2(0.0, -44.0), dog_c + Vector2(36.0, -34.0)]), Color("#dfd0b0"))
		draw_line(dog_c + Vector2(44.0, 0.0), dog_c + Vector2(0.0, -44.0), Color("#785c3e"), 1.4)
		for ci: int in range(3):
			draw_line(dog_c + Vector2(18.0 + float(ci) * 8.0, -8.0), dog_c + Vector2(36.0 + float(ci) * 10.0, -24.0 - float(ci) * 6.0), Color("#6e5236", 0.35), 1.0)

		var sz := 22 if notice_zoom else 18
		var header_pos := paper_r.position + Vector2(44.0, 62.0)
		var date_pos := paper_r.position + Vector2(44.0, 186.0)
		if notice_step >= 2:
			var org_w: float = font.get_string_size("省歌舞团", HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 3).x
			draw_rect(Rect2(header_pos.x - 3.0, header_pos.y - float(sz + 3) + 1.0, org_w + 6.0, float(sz + 3) + 6.0), Color("#f2ca6b", 0.40))
			draw_line(Vector2(header_pos.x, header_pos.y + 6.0), Vector2(header_pos.x + org_w, header_pos.y + 6.0), ThemeKit.RED, 2.4)
			draw_line(Vector2(header_pos.x, header_pos.y + 9.5), Vector2(header_pos.x + org_w, header_pos.y + 9.5), Color(ThemeKit.GOLD_DIM, 0.85), 1.4)

			var date_prefix_w: float = font.get_string_size("报到日期：", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var date_w: float = font.get_string_size(Act1Data.NOTICE_DATE, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var dx := date_pos.x + date_prefix_w
			draw_rect(Rect2(dx - 3.0, date_pos.y - float(sz) + 1.0, date_w + 6.0, float(sz) + 6.0), Color("#f2ca6b", 0.40))
			draw_line(Vector2(dx, date_pos.y + 6.0), Vector2(dx + date_w, date_pos.y + 6.0), ThemeKit.RED, 2.4)
			draw_line(Vector2(dx, date_pos.y + 9.5), Vector2(dx + date_w, date_pos.y + 9.5), Color(ThemeKit.GOLD_DIM, 0.85), 1.4)

			var badge_r := Rect2(paper_r.end.x - 168.0, paper_r.position.y + 18.0, 134.0, 24.0)
			draw_rect(badge_r, Color("#dce7d3"))
			draw_rect(badge_r, Color("#2f6343"), false, 1.2)
			draw_string(font, badge_r.position + Vector2(10.0, 16.5), "已点读团名与日期", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#245238"))

		# 正宗红头文件粗细双红横线与中心小红星
		draw_string(font, header_pos, str(Act1Data.REHEARSAL_NOTICE["header"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 3, ThemeKit.RED)
		var bar_y: float = paper_r.position.y + 82.0
		var bar_mid: float = paper_r.get_center().x
		draw_line(Vector2(paper_r.position.x + 42.0, bar_y), Vector2(bar_mid - 14.0, bar_y), ThemeKit.RED, 3.0)
		draw_line(Vector2(bar_mid + 14.0, bar_y), Vector2(paper_r.end.x - 42.0, bar_y), ThemeKit.RED, 3.0)
		_draw_star_polygon(Vector2(bar_mid, bar_y), 7.0, 2.8, ThemeKit.RED)
		draw_line(Vector2(paper_r.position.x + 42.0, bar_y + 5.5), Vector2(paper_r.end.x - 42.0, bar_y + 5.5), Color(ThemeKit.RED, 0.72), 1.1)

		draw_string(font, paper_r.position + Vector2(44.0, 134.0), str(Act1Data.REHEARSAL_NOTICE["recipient"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ThemeKit.INK)
		draw_string(font, date_pos, str(Act1Data.REHEARSAL_NOTICE["date_line"]), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("#993830"))
		draw_multiline_string(font, paper_r.position + Vector2(44.0, 240.0), str(Act1Data.REHEARSAL_NOTICE["note"]), HORIZONTAL_ALIGNMENT_LEFT, paper_r.size.x - 196.0, 14, -1, Color("#574f45"), WRAP_FLAGS)
		if notice_step >= 2:
			draw_string(font, paper_r.position + Vector2(44.0, 336.0), "★ 主角确认：陈守业二十岁那年确实收到过省歌舞团的复试通知！", HORIZONTAL_ALIGNMENT_LEFT, paper_r.size.x - 180.0, 15, Color("#245238"))

		# 右下角省歌舞团圆形鲜红公章
		_draw_red_seal(Vector2(paper_r.end.x - 98.0, paper_r.end.y - 84.0), 42.0, "歌舞团", 0.94)
	else:
		# 背面：透出正面红公章淡淡印痕 + 钢笔用力划掉的省城地址
		_draw_red_seal(Vector2(paper_r.position.x + 98.0, paper_r.end.y - 84.0), 40.0, "", 0.13)
		draw_string(font, paper_r.position + Vector2(44.0, 62.0), "复试通知书背面 · 被划掉的报到地址", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ThemeKit.INK)
		draw_line(paper_r.position + Vector2(44.0, 82.0), paper_r.position + Vector2(paper_r.size.x - 44.0, 82.0), Color("#a89375"), 1.6)
		var addr_lines: PackedStringArray = str(Act1Data.REHEARSAL_NOTICE["back_address"]).split("\n")
		var line0: String = addr_lines[0] if addr_lines.size() > 0 else ""
		var line1: String = addr_lines[1] if addr_lines.size() > 1 else ""
		var addr_pos := paper_r.position + Vector2(44.0, 150.0)
		draw_string(hand_font, addr_pos, line0, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#26384d"))
		var addr_w: float = hand_font.get_string_size(line0, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		# 钢笔用力反复涂划的折线墨迹与墨点
		var slash1 := PackedVector2Array()
		var slash2 := PackedVector2Array()
		for si: int in range(11):
			var st: float = float(si) / 10.0
			var sx: float = addr_pos.x - 6.0 + st * (addr_w + 14.0)
			slash1.append(Vector2(sx, addr_pos.y - 10.0 + sin(float(si) * 2.1) * 2.8))
			slash2.append(Vector2(sx, addr_pos.y - 2.0 + cos(float(si) * 1.9) * 2.4))
		draw_polyline(slash1, Color("#1c2e45"), 3.4, true)
		draw_polyline(slash2, Color("#1c2e45", 0.88), 2.5, true)
		draw_circle(addr_pos + Vector2(addr_w + 12.0, -6.0), 2.2, Color("#1c2e45", 0.80))
		draw_circle(addr_pos + Vector2(addr_w * 0.42, 6.0), 1.5, Color("#1c2e45", 0.65))
		if not line1.is_empty():
			draw_string(font, paper_r.position + Vector2(44.0, 198.0), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#574f45"))
		draw_string(font, paper_r.position + Vector2(44.0, 276.0), "材料③已登记：他当年有没有去复试，或许只有陈守业自己知道。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))


# ==============================================================================
# 模式 4：褪色黑白训练照（银盐暖棕单色胶片 + 阳光斜窗微尘 + 二十岁陈守业怀抱旧琴）
# ==============================================================================
func _draw_training() -> void:
	draw_string(font, Vector2(78.0, 58.0), Act1Data.TRAINING_PHOTO["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	var card := Rect2(174.0, 106.0, 612.0, 396.0)
	_draw_vintage_paper(card, Color("#dfd4be"), false, false, true)
	# 花边相纸边缘细齿与右上折痕
	var dx: float = card.position.x + 8.0
	while dx < card.end.x - 8.0:
		draw_circle(Vector2(dx, card.position.y), 2.2, Color("#1e2427"))
		draw_circle(Vector2(dx, card.end.y), 2.2, Color("#1e2427"))
		dx += 16.0
	draw_line(Vector2(card.end.x - 62.0, card.position.y + 2.0), Vector2(card.end.x - 2.0, card.position.y + 62.0), Color("#7a6b54", 0.36), 1.4)

	var photo_r := Rect2(198.0, 124.0, 564.0, 248.0)
	# 1990s 暖棕银盐排练空屋
	ArtKit.draw_v_gradient(self, photo_r, Color("#4c4338"), Color("#2c261f"), 10)
	# 墙裙踢脚与木地板
	var floor_y: float = photo_r.position.y + 180.0
	draw_rect(Rect2(photo_r.position.x, floor_y - 34.0, photo_r.size.x, 34.0), Color("#3b342b"))
	ArtKit.draw_wood_planks(self, Rect2(photo_r.position.x, floor_y, photo_r.size.x, photo_r.end.y - floor_y), Color("#594f42"), 14.0, 0.20)

	# 右侧高大六格老木窗与耀眼银盐日光
	var win_r := Rect2(photo_r.end.x - 164.0, photo_r.position.y + 14.0, 140.0, 152.0)
	draw_rect(win_r, Color("#29231d"))
	var wg := win_r.grow(-5.0)
	ArtKit.draw_v_gradient(self, wg, Color("#f2ead6"), Color("#cfc2a7"), 6)
	draw_line(Vector2(wg.get_center().x, wg.position.y), Vector2(wg.get_center().x, wg.end.y), Color("#3b3228"), 3.4)
	draw_line(Vector2(wg.position.x, wg.position.y + wg.size.y * 0.34), Vector2(wg.end.x, wg.position.y + wg.size.y * 0.34), Color("#3b3228"), 3.0)
	draw_line(Vector2(wg.position.x, wg.position.y + wg.size.y * 0.67), Vector2(wg.end.x, wg.position.y + wg.size.y * 0.67), Color("#3b3228"), 3.0)
	draw_rect(Rect2(win_r.position.x - 5.0, win_r.end.y, win_r.size.x + 10.0, 6.0), Color("#6e6354"))

	# 斜射体积光柱与缓缓漂浮微尘
	draw_colored_polygon(PackedVector2Array([
		Vector2(win_r.position.x, win_r.position.y + 6.0),
		Vector2(win_r.position.x, win_r.end.y),
		Vector2(photo_r.position.x + 120.0, photo_r.end.y),
		Vector2(photo_r.position.x + 48.0, photo_r.end.y),
	]), Color("#f5ebd4", 0.14))
	draw_colored_polygon(PackedVector2Array([
		Vector2(win_r.position.x + 20.0, win_r.position.y + 42.0),
		Vector2(win_r.position.x + 20.0, win_r.end.y),
		Vector2(photo_r.position.x + 230.0, photo_r.end.y),
		Vector2(photo_r.position.x + 150.0, photo_r.end.y),
	]), Color("#f5ebd4", 0.09))
	for mi: int in range(12):
		var mx: float = photo_r.position.x + 160.0 + fposmod(float(mi) * 39.0 + sin(_elapsed * 0.7 + float(mi)) * 10.0, 340.0)
		var my: float = photo_r.position.y + 38.0 + fposmod(float(mi) * 23.0 - _elapsed * 6.0, 180.0)
		draw_circle(Vector2(mx, my), 1.5, Color("#f7efdc", 0.35 + 0.25 * sin(_elapsed * 2.0 + float(mi))))

	# 简朴旧木排练椅
	var chair_x: float = photo_r.position.x + 174.0
	var chair_y: float = photo_r.position.y + 186.0
	draw_rect(Rect2(chair_x - 24.0, chair_y - 44.0, 6.0, 90.0), Color("#383128"))
	draw_rect(Rect2(chair_x - 24.0, chair_y - 36.0, 30.0, 7.0), Color("#4a4136"))
	draw_rect(Rect2(chair_x - 24.0, chair_y - 22.0, 30.0, 6.0), Color("#4a4136"))
	draw_rect(Rect2(chair_x - 24.0, chair_y, 52.0, 8.0), Color("#5c5143"))
	draw_rect(Rect2(chair_x + 20.0, chair_y + 8.0, 6.0, 40.0), Color("#383128"))

	# 二十岁的陈守业（暖棕银盐黑白单色渲染，端坐窗前低头调琴）
	var yc_pos := Vector2(photo_r.position.x + 204.0, photo_r.end.y - 12.0)
	ArtKit.draw_character(self, yc_pos, Color("#cfc4b0"), Color("#24201c"), {
		"height": 144.0,
		"facing": 1,
		"emotion": "neutral",
		"squat": 0.22,
		"bend": 0.10,
		"bend_dir": 1.0,
		"skin": Color("#cfc2ac"),
		"shirt": Color("#e8dec9"),
		"pants": Color("#38322c"),
		"shoe": Color("#211d19"),
	})
	# 斜抱怀中的同款木吉他（银盐单色）
	_draw_acoustic_guitar(Vector2(yc_pos.x + 42.0, yc_pos.y - 54.0), 0.56, 0.74, false, true)

	# 银盐胶片细腻划痕与相角反光
	for gi: int in range(6):
		var gx: float = photo_r.position.x + 44.0 + float(gi) * 92.0
		draw_line(Vector2(gx, photo_r.position.y + 4.0), Vector2(gx, photo_r.end.y - 4.0), Color("#f0e6d2", 0.06), 0.8)
	_draw_photo_mounts_and_glare(card, photo_r)

	# 底部照片说明与背面红字
	draw_multiline_string(font, Vector2(204.0, 400.0), str(Act1Data.TRAINING_PHOTO["front"]), HORIZONTAL_ALIGNMENT_LEFT, 552.0, 15, 2, ThemeKit.INK, WRAP_FLAGS)
	draw_string(hand_font, Vector2(204.0, 474.0), str(Act1Data.TRAINING_PHOTO["back"]), HORIZONTAL_ALIGNMENT_LEFT, 552.0, 15, ThemeKit.RED)


# ==============================================================================
# 模式 5：老镇客运站 · 旧车票存根（防伪底纹 + 左侧检票圆缺口 + 右侧撕裂副券齿孔 + 红戳）
# ==============================================================================
func _draw_ticket() -> void:
	var t: Dictionary = Act1Data.TICKET_STUB
	draw_string(font, Vector2(78.0, 58.0), str(t["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

	# 暗色绒垫展示衬底
	var mat_r := Rect2(126.0, 124.0, 708.0, 316.0)
	draw_rect(mat_r, Color("#171e21"))
	draw_rect(mat_r, Color(ThemeKit.GOLD_DIM, 0.42), false, 1.2)
	UiChrome.draw_corner_flourishes(self, mat_r, Color(ThemeKit.GOLD, 0.55), 8.0, 1.4)

	var stub := Rect2(166.0, 152.0, 628.0, 260.0)
	# 构造带左检票半圆缺口 + 右侧副券锯齿撕口的车票外形多边形
	var t_poly := PackedVector2Array()
	t_poly.append(stub.position)
	t_poly.append(Vector2(stub.end.x, stub.position.y))
	# 右侧 16 个真实撕裂齿孔
	var teeth: int = 16
	for ti: int in range(1, teeth):
		var ty: float = lerpf(stub.position.y, stub.end.y, float(ti) / float(teeth))
		var tx: float = stub.end.x - (5.5 if ti % 2 == 1 else 0.5)
		t_poly.append(Vector2(tx, ty))
	t_poly.append(stub.end)
	t_poly.append(Vector2(stub.position.x, stub.end.y))
	# 左侧检票员圆孔剪口（y=268..296）
	for ni: int in range(9):
		var ang: float = lerpf(PI * 0.5, -PI * 0.5, float(ni) / 8.0)
		t_poly.append(Vector2(stub.position.x + cos(ang) * 13.0, stub.get_center().y + sin(ang) * 13.0))

	var sh_t := PackedVector2Array()
	for v in t_poly:
		sh_t.append((v as Vector2) + Vector2(6.0, 8.0))
	draw_colored_polygon(sh_t, Color(0.01, 0.02, 0.03, 0.48))
	draw_colored_polygon(t_poly, Color("#eadab6"))
	# 票面上下暖黄微渐变
	draw_rect(Rect2(stub.position.x + 14.0, stub.position.y + 4.0, stub.size.x - 24.0, 50.0), Color("#f5e9cc", 0.35))
	draw_rect(Rect2(stub.position.x + 14.0, stub.end.y - 54.0, stub.size.x - 24.0, 50.0), Color("#cbb483", 0.22))

	# 复古防伪波浪底纹（Guilloche）
	for gi: int in range(7):
		var gy_base: float = stub.position.y + 32.0 + float(gi) * 32.0
		var wpts := PackedVector2Array()
		for gx_i: int in range(28):
			var gx: float = lerpf(stub.position.x + 20.0, stub.end.x - 18.0, float(gx_i) / 27.0)
			wpts.append(Vector2(gx, gy_base + sin(float(gx_i) * 0.72 + float(gi)) * 4.5))
		draw_polyline(wpts, Color("#b5965e", 0.16), 1.1, true)

	# 红蓝双色印刷外框 + 虚线副券撕扯线
	var frame_r := Rect2(stub.position.x + 18.0, stub.position.y + 12.0, 456.0, stub.size.y - 24.0)
	draw_rect(frame_r, Color("#a33a32"), false, 2.2)
	draw_rect(frame_r.grow(-4.0), Color("#324c66"), false, 1.0)
	var perf_x: float = stub.position.x + 486.0
	var py: float = stub.position.y + 10.0
	while py < stub.end.y - 8.0:
		draw_line(Vector2(perf_x, py), Vector2(perf_x, minf(stub.end.y - 8.0, py + 7.0)), Color("#8a6f50"), 1.6)
		py += 13.0

	# 斜向旧钱包折痕
	draw_line(Vector2(stub.position.x + 216.0, stub.position.y + 2.0), Vector2(stub.position.x + 178.0, stub.end.y - 2.0), Color(0.32, 0.24, 0.14, 0.22), 1.4)
	draw_polyline(t_poly, Color("#73563a"), 1.5, true)
	draw_line(t_poly[t_poly.size() - 1], t_poly[0], Color("#73563a"), 1.5, true)

	# 车票抬头、编号与清晰正文
	draw_string(font, frame_r.position + Vector2(14.0, 22.0), "老镇汽车客运站 · 长途客票", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#324c66"))
	draw_string(font, frame_r.position + Vector2(318.0, 22.0), "No. 0817042", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeKit.RED)
	draw_line(frame_r.position + Vector2(10.0, 32.0), Vector2(frame_r.end.x - 10.0, frame_r.position.y + 32.0), Color("#324c66", 0.45), 1.0)

	draw_string(font, frame_r.position + Vector2(16.0, 68.0), "线路：" + str(t["route"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.INK)
	draw_string(font, frame_r.position + Vector2(16.0, 114.0), "出镇日期：" + str(t["date"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.RED)
	draw_string(font, frame_r.position + Vector2(16.0, 156.0), "席位：" + str(t["seat"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#4a4238"))
	draw_string(font, frame_r.position + Vector2(16.0, 208.0), str(t["note"]), HORIZONTAL_ALIGNMENT_LEFT, 428.0, 15, Color("#245238"))

	# 客运站检讫红印
	_draw_red_seal(Vector2(576.0, 322.0), 30.0, "检讫", 0.84)

	# 右侧已撕副券残边标注
	draw_string(font, Vector2(perf_x + 16.0, 246.0), "副券残边", HORIZONTAL_ALIGNMENT_LEFT, 108.0, 13, Color("#7a5c40"))
	draw_string(font, Vector2(perf_x + 16.0, 276.0), "已撕副券", HORIZONTAL_ALIGNMENT_LEFT, 108.0, 16, ThemeKit.RED)
	draw_string(font, Vector2(perf_x + 16.0, 304.0), "07号 靠窗", HORIZONTAL_ALIGNMENT_LEFT, 108.0, 12, Color("#594938"))


# ==============================================================================
# 模式 6：老镇车站售票处 · 离镇及退票登记簿（布面精装摊开账簿 + 钢笔 + 日期章）
# ==============================================================================
func _draw_station() -> void:
	var rec: Dictionary = Act1Data.STATION_RECORD
	draw_string(font, Vector2(78.0, 58.0), str(rec["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

	# 售票窗口深木柜台 + 墨绿布面精装外封
	var cover := Rect2(114.0, 108.0, 732.0, 392.0)
	draw_rect(Rect2(cover.position + Vector2(6.0, 8.0), cover.size), Color(0.01, 0.02, 0.03, 0.48))
	draw_rect(cover, Color("#293f37"))
	draw_rect(cover, Color("#1a2923"), false, 2.0)
	UiChrome.draw_corner_flourishes(self, cover, Color("#c7a258"), 10.0, 2.2)

	# 摊开的双页账簿内页 + 中缝装订线影
	var ledger := Rect2(126.0, 118.0, 708.0, 372.0)
	_draw_vintage_paper(ledger, Color("#f0e4cc"), false, true, true)
	var spine_x: float = ledger.get_center().x
	draw_rect(Rect2(spine_x - 10.0, ledger.position.y + 1.0, 10.0, ledger.size.y - 2.0), Color(0.24, 0.18, 0.11, 0.14))
	draw_rect(Rect2(spine_x, ledger.position.y + 1.0, 10.0, ledger.size.y - 2.0), Color(0.24, 0.18, 0.11, 0.10))
	for si: int in range(5):
		var sy: float = ledger.position.y + 42.0 + float(si) * 72.0
		draw_line(Vector2(spine_x - 3.0, sy), Vector2(spine_x + 3.0, sy), Color("#7d684f"), 1.6)

	# 蓝红账簿纵横表格线
	draw_line(Vector2(ledger.position.x + 22.0, ledger.position.y + 56.0), Vector2(ledger.end.x - 22.0, ledger.position.y + 56.0), Color("#b0473e", 0.65), 1.8)
	draw_line(Vector2(ledger.position.x + 22.0, ledger.position.y + 60.0), Vector2(ledger.end.x - 22.0, ledger.position.y + 60.0), Color("#b0473e", 0.45), 1.0)
	for ri: int in range(7):
		var ry: float = ledger.position.y + 98.0 + float(ri) * 38.0
		draw_line(Vector2(ledger.position.x + 22.0, ry), Vector2(ledger.end.x - 22.0, ry), Color("#587a8c", 0.24), 1.0)
	for vx in [ledger.position.x + 144.0, ledger.end.x - 166.0]:
		draw_line(Vector2(vx, ledger.position.y + 60.0), Vector2(vx, ledger.end.y - 24.0), Color("#b0473e", 0.22), 1.0)

	# 摊放在右下角留白处的黑漆黄铜钢笔
	draw_set_transform(Vector2(792.0, 418.0), 0.56, Vector2.ONE)
	draw_rect(Rect2(-4.0, -56.0, 10.0, 104.0), Color(0.02, 0.02, 0.03, 0.26))
	draw_rect(Rect2(-5.5, -58.0, 11.0, 92.0), Color("#1e2328"))
	draw_rect(Rect2(-5.5, -14.0, 11.0, 6.0), Color("#d9b162")) # 黄铜笔环
	draw_line(Vector2(-3.0, -54.0), Vector2(-3.0, 26.0), Color(1.0, 0.98, 0.90, 0.24), 1.6)
	draw_line(Vector2(5.5, -48.0), Vector2(5.5, -18.0), Color("#d9b162"), 2.0) # 笔夹
	draw_colored_polygon(PackedVector2Array([Vector2(-4.5, 34.0), Vector2(4.5, 34.0), Vector2(0.0, 50.0)]), Color("#e0b96a"))
	draw_line(Vector2(0.0, 38.0), Vector2(0.0, 50.0), Color("#26201a"), 1.0)
	draw_set_transform(Vector2.ZERO)

	if not TurnState.has_flag(Act1Data.FLAG_DEPARTURE_SEEN):
		draw_string(font, ledger.position + Vector2(36.0, 42.0), "2023 年度 · 客运站退票 / 离镇手工登记簿", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#594938"))
		draw_multiline_string(font, ledger.position + Vector2(56.0, 162.0), "柜台窗口里摊着发旧的离镇登记簿。\n按下下方按钮，拿铁盒里的旧车票日期去对一遍。", HORIZONTAL_ALIGNMENT_LEFT, 588.0, 17, -1, ThemeKit.INK, WRAP_FLAGS)
		return

	# 右上圆形日期戳
	draw_arc(Vector2(768.0, 152.0), 24.0, 0.0, TAU, 24, Color("#6b3c70", 0.55), 1.8, true)
	draw_string(font, Vector2(736.0, 156.0), "08.17", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 12, Color("#6b3c70", 0.72))

	# 醒目红底高亮条与红勾标记命中记录行
	draw_rect(Rect2(ledger.position.x + 28.0, ledger.position.y + 114.0, 650.0, 78.0), Color("#d94c3d", 0.11))
	draw_string(font, ledger.position + Vector2(36.0, 42.0), "登记日期检索结果（已按旧票根日期查到同一天）：", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.INK)
	draw_string(font, ledger.position + Vector2(44.0, 96.0), "乘车人：%s   ·   线路：%s" % [rec["passenger"], rec["route"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.INK)
	draw_string(font, ledger.position + Vector2(30.0, 138.0), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ThemeKit.RED)
	draw_string(font, ledger.position + Vector2(48.0, 138.0), "购票日期：%s" % rec["buy_date"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
	draw_string(font, ledger.position + Vector2(48.0, 176.0), "退票/销票日期：%s   （同一日，并无日内时刻先后标注）" % rec["refund_date"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
	draw_string(font, ledger.position + Vector2(44.0, 214.0), "办理人：%s" % rec["handler"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#3a4b4f"))

	var quote_box := Rect2(ledger.position.x + 36.0, ledger.position.y + 236.0, 594.0, 56.0)
	draw_rect(quote_box, Color("#e2d2b4"))
	draw_rect(Rect2(quote_box.position.x, quote_box.position.y, 4.0, quote_box.size.y), ThemeKit.RED)
	draw_rect(quote_box, Color("#b09a7a"), false, 1.0)
	var p_quote: String = str(rec.get("protagonist_quote", "这个日子，好像在哪见过……"))
	draw_string(font, quote_box.position + Vector2(18.0, 34.0), "主角看着存折上的日期低声道：「%s」" % p_quote, HORIZONTAL_ALIGNMENT_LEFT, 564.0, 16, Color("#522620"))

	draw_string(font, ledger.position + Vector2(44.0, 334.0), "▶ 记录已抄入手记！再回去重看存折（角标现已变成「可重读」）。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#245238"))


# ==============================================================================
# 模式 7：双人活期存折 · 枣红老式信用社存折 + 三证并排同日对照
# ==============================================================================
func _draw_passbook() -> void:
	if not reread_mode:
		draw_string(font, Vector2(78.0, 58.0), "双人活期存折 · 内页明细（材料②）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

		# 枣红人造革老式存折硬封边（上下露出烫金细线与铜钱纹徽）
		var cover := Rect2(114.0, 102.0, 732.0, 398.0)
		draw_rect(Rect2(cover.position + Vector2(6.0, 8.0), cover.size), Color(0.01, 0.02, 0.03, 0.48))
		ArtKit.draw_v_gradient(self, cover, Color("#73292b"), Color("#521b1d"), 8)
		draw_rect(cover, Color("#3b1214"), false, 2.0)
		draw_rect(cover.grow(-5.0), Color("#d9b162", 0.55), false, 1.0)

		# 展开的存折安全纹内页 + 中缝横折装订线
		var book := Rect2(126.0, 118.0, 708.0, 366.0)
		_draw_vintage_paper(book, Color("#f2ebd8"), true, false, true)

		# 信用社墨绿顶条
		var top_bar := Rect2(book.position.x, book.position.y, book.size.x, 30.0)
		draw_rect(top_bar, Color("#264f4b"))
		draw_string(font, top_bar.position + Vector2(20.0, 20.0), "老镇农村信用合作社 · 活期储蓄存折", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f2e6ca"))
		draw_string(font, top_bar.position + Vector2(468.0, 20.0), "账号：4108-1994-0618", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#cde0d8"))

		draw_string(font, book.position + Vector2(28.0, 62.0), Act1Data.SAVINGS_ACCOUNT_HOLDER, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.RED)
		draw_line(book.position + Vector2(24.0, 76.0), book.position + Vector2(684.0, 76.0), Color("#2c615b", 0.65), 1.6)

		# 绿色银行会计表头
		draw_rect(Rect2(book.position.x + 24.0, book.position.y + 82.0, 660.0, 28.0), Color("#d8e5d8", 0.72))
		draw_string(font, book.position + Vector2(36.0, 101.0), "存入日期", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#24524a"))
		draw_string(font, book.position + Vector2(236.0, 101.0), "摘要备注", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#24524a"))
		draw_string(font, book.position + Vector2(516.0, 101.0), "存入金额（元）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#24524a"))

		for ri: int in range(Act1Data.SAVINGS_ROWS.size()):
			var row: Dictionary = Act1Data.SAVINGS_ROWS[ri]
			var ry: float = book.position.y + 146.0 + float(ri) * 58.0
			var row_r := Rect2(book.position.x + 24.0, ry - 24.0, 660.0, 44.0)
			draw_rect(row_r, Color("#e4ebd9", 0.62) if ri % 2 == 0 else Color("#ede5cf", 0.65))
			draw_rect(row_r, Color("#7d998d", 0.36), false, 1.0)
			var is_dep := bool(row.get("is_departure", false))
			var dt_col := ThemeKit.RED if (is_dep and TurnState.has_flag(Act1Data.FLAG_REREAD_DONE)) else Color("#1e3044")
			draw_string(font, Vector2(book.position.x + 36.0, ry + 4.0), str(row["date"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, dt_col)
			draw_string(font, Vector2(book.position.x + 236.0, ry + 4.0), str(row["remark"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#24333d"))
			draw_string(font, Vector2(book.position.x + 516.0, ry + 4.0), str(row["amount"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#1f593b"))

		# 右下角椭圆出纳验讫章
		draw_set_transform(Vector2(746.0, 442.0), -0.14, Vector2(1.45, 0.85))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, Color("#b8352c", 0.72), 2.0, true)
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 24, Color("#335c85", 0.55), 1.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_string(font, Vector2(710.0, 446.0), "出纳验讫", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 11, Color("#b8352c", 0.78))

		if Act1Data.can_reread() and not TurnState.has_flag(Act1Data.FLAG_REREAD_DONE):
			var tag_r := Rect2(674.0, 122.0, 144.0, 30.0)
			draw_rect(tag_r, ThemeKit.GOLD)
			draw_rect(tag_r, Color("#6e4d23"), false, 1.4)
			draw_string(font, Vector2(688.0, 142.0), "角标：可重读", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.INK)
		return

	# 并排对照模式（A03B 重读 · 三张博物级迷你物证对照卡 + 金色连线）
	draw_string(font, Vector2(78.0, 58.0), "重读存折 · 三处同日记录并排对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)
	draw_string(font, Vector2(78.0, 86.0), "把旧车票、车站销票记录和存折上写着“路费”的入账日摆到一起看。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.PAPER)

	var cols: Array = [
		["1. 旧车票存根出镇日", Act1Data.TICKET_STUB["date"], "老镇 → 省城（副券已撕）", Color("#b88e4e"), "客运票根"],
		["2. 车站记录购票 / 销票日", Act1Data.STATION_RECORD["buy_date"], "小满买票，同日由父亲退票", Color("#3a6354"), "车站登记簿"],
		["3. 存折「路费」存入日", Act1Data.DEPARTURE_DATE, "存折第 3 行：+800.00 元", Color("#7d2e30"), "活期存折"],
	]
	for ci: int in range(3):
		var col: Array = cols[ci] as Array
		var rx: float = 76.0 + float(ci) * 276.0
		var box := Rect2(rx, 126.0, 256.0, 250.0)
		var lit: bool = highlight_step >= ci + 1
		var accent: Color = col[3] as Color
		draw_rect(Rect2(box.position + Vector2(4.0, 5.0), box.size), Color(0.01, 0.02, 0.03, 0.42))
		ArtKit.draw_v_gradient(self, box, Color("#2c383b") if lit else Color("#192023"), Color("#1e272a") if lit else Color("#14191c"), 8)
		# 顶部迷你物证色带（车票赭黄 / 账簿墨绿 / 存折枣红）
		draw_rect(Rect2(box.position.x + 1.0, box.position.y + 1.0, box.size.x - 2.0, 22.0), accent if lit else accent.darkened(0.55))
		draw_string(font, box.position + Vector2(12.0, 16.0), str(col[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#f5ebd6") if lit else Color("#a6a094"))
		draw_rect(box, ThemeKit.GOLD if lit else ThemeKit.GOLD_DIM, false, 2.4 if lit else 1.2)
		if lit:
			UiChrome.draw_corner_flourishes(self, box, ThemeKit.GOLD, 8.0, 1.6)

		draw_string(font, box.position + Vector2(16.0, 50.0), str(col[0]), HORIZONTAL_ALIGNMENT_LEFT, 224.0, 15, ThemeKit.GOLD)
		var date_plaque := Rect2(box.position.x + 16.0, box.position.y + 78.0, 224.0, 54.0)
		draw_rect(date_plaque, Color("#f2e5c9") if lit else Color("#283135"))
		draw_rect(date_plaque, ThemeKit.RED if lit else Color("#3c484d"), false, 1.4)
		draw_string(font, box.position + Vector2(28.0, 112.0), str(col[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.RED if lit else ThemeKit.PAPER_DIM)
		draw_string(font, box.position + Vector2(16.0, 176.0), str(col[2]), HORIZONTAL_ALIGNMENT_LEFT, 224.0, 14, ThemeKit.PAPER)
		if lit:
			draw_string(font, box.position + Vector2(16.0, 226.0), "✓ 日期完全重合", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a3d19a"))

	# 同日金色连接桥（卡片 1↔2，2↔3）
	for link_i: int in range(2):
		if highlight_step >= link_i + 2:
			var lx0: float = 76.0 + float(link_i) * 276.0 + 256.0
			var lx1: float = lx0 + 20.0
			var ly: float = 231.0
			draw_line(Vector2(lx0, ly), Vector2(lx1, ly), ThemeKit.GOLD, 3.0)
			draw_circle(Vector2((lx0 + lx1) * 0.5, ly), 4.5, ThemeKit.GOLD)

	if highlight_step >= 3:
		var narr := Rect2(76.0, 396.0, 808.0, 98.0)
		draw_rect(narr, Color("#151c1f"))
		draw_rect(narr, ThemeKit.GOLD, false, 1.6)
		UiChrome.draw_corner_flourishes(self, narr, ThemeKit.GOLD, 8.0, 1.5)
		draw_string(font, narr.position + Vector2(20.0, 36.0), "旁白：", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.GOLD)
		draw_string(font, narr.position + Vector2(20.0, 68.0), Act1Data.STATION_RECORD["reread_narration"], HORIZONTAL_ALIGNMENT_LEFT, 768.0, 17, ThemeKit.PAPER)


# ==============================================================================
# 模式 8：背包 · 真相信封（航空红蓝斜纹牛皮信封 + 80分老邮票邮戳 + 铜回形针 + 泪渍晕）
# ==============================================================================
func _draw_letter() -> void:
	draw_string(font, Vector2(78.0, 58.0), "背包 · 真相信封（封面：给小满）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

	# 压在信纸背后的旧航空牛皮信封（红蓝相间航空边条 + 80分邮票 + 老镇邮戳）
	var env_r := Rect2(114.0, 102.0, 732.0, 396.0)
	_draw_vintage_paper(env_r, Color("#d8c29d"), false, false, true)
	draw_rect(env_r, Color("#785c3e"), false, 1.6)
	# 顶部与底边航空红蓝斜条纹
	var ax: float = env_r.position.x + 8.0
	var a_idx: int = 0
	while ax < env_r.end.x - 18.0:
		var acol := Color("#b83e36", 0.72) if a_idx % 2 == 0 else Color("#2f557d", 0.72)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ax, env_r.position.y + 3.0), Vector2(ax + 12.0, env_r.position.y + 3.0),
			Vector2(ax + 7.0, env_r.position.y + 11.0), Vector2(ax - 5.0, env_r.position.y + 11.0),
		]), acol)
		a_idx += 1
		ax += 18.0

	# 右上露出 80 分老式邮票与老镇圆形邮戳
	var st_r := Rect2(782.0, 114.0, 52.0, 62.0)
	draw_rect(st_r, Color("#f2ebd8"))
	draw_rect(st_r.grow(-4.0), Color("#3f6e78"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(st_r.position.x + 6.0, st_r.end.y - 18.0),
		Vector2(st_r.position.x + 22.0, st_r.position.y + 22.0),
		Vector2(st_r.end.x - 6.0, st_r.end.y - 18.0),
	]), Color("#d9c298", 0.78))
	draw_string(font, st_r.position + Vector2(6.0, 56.0), "80分", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f5ebd4"))
	draw_rect(st_r, Color("#735a42"), false, 1.0)
	# 邮票齿孔点
	for pi: int in range(6):
		draw_circle(Vector2(st_r.position.x + 4.0 + float(pi) * 8.8, st_r.position.y), 1.6, Color("#d8c29d"))
		draw_circle(Vector2(st_r.position.x + 4.0 + float(pi) * 8.8, st_r.end.y), 1.6, Color("#d8c29d"))
	# 圆形老镇邮戳与波浪销票线
	var pm_c := Vector2(772.0, 166.0)
	draw_arc(pm_c, 22.0, 0.0, TAU, 24, Color("#242426", 0.56), 1.5, true)
	draw_arc(pm_c, 16.0, 0.0, TAU, 20, Color("#242426", 0.36), 0.9, true)
	draw_string(font, pm_c + Vector2(-18.0, 4.0), "老镇", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, Color("#242426", 0.65))

	# 展开的横格信纸（温润对折纸面 + 浅蓝横格 + 竖红边线）
	var paper := Rect2(138.0, 114.0, 646.0, 380.0)
	_draw_vintage_paper(paper, Color("#f5ebd4"), true, false, true)
	draw_rect(paper, Color("#997c5c"), false, 1.5)
	draw_line(Vector2(paper.position.x + 28.0, paper.position.y + 8.0), Vector2(paper.position.x + 28.0, paper.end.y - 8.0), Color("#c25b52", 0.34), 1.2)
	var ly: float = paper.position.y + 48.0
	while ly < paper.end.y - 14.0:
		draw_line(Vector2(paper.position.x + 18.0, ly), Vector2(paper.end.x - 18.0, ly), Color("#6d8da3", 0.20), 1.0)
		ly += 28.0

	# 左上角黄铜回形针
	var clip_p := Vector2(166.0, 112.0)
	draw_polyline(PackedVector2Array([
		clip_p + Vector2(-6.0, 12.0), clip_p + Vector2(-6.0, -5.0),
		clip_p + Vector2(6.0, -5.0), clip_p + Vector2(6.0, 32.0),
		clip_p + Vector2(-3.5, 32.0), clip_p + Vector2(-3.5, 6.0),
		clip_p + Vector2(2.5, 6.0), clip_p + Vector2(2.5, 24.0),
	]), Color("#cfa24e"), 2.4, true)
	draw_line(clip_p + Vector2(4.8, -3.0), clip_p + Vector2(4.8, 28.0), Color("#fff1c4", 0.55), 0.9)

	# 右下角隐约浅色水渍晕痕
	draw_circle(Vector2(736.0, 446.0), 18.0, Color("#b89d76", 0.14))
	draw_arc(Vector2(736.0, 446.0), 18.0, 0.0, TAU, 22, Color("#9c825c", 0.22), 1.3, true)

	# 信纸正文
	var body := Act1Data.build_letter_text(TurnState.has_flag(Act1Data.FLAG_REREAD_DONE))
	var paragraphs: PackedStringArray = body.split("\n")
	var y: float = paper.position.y + 44.0
	for para in paragraphs:
		if para.is_empty():
			y += 10.0
			continue
		var is_hl := para.begins_with("【")
		var col := ThemeKit.RED if is_hl else ThemeKit.INK
		draw_multiline_string(font, Vector2(paper.position.x + 38.0, y), para, HORIZONTAL_ALIGNMENT_LEFT, 586.0, 15, -1, col, WRAP_FLAGS)
		var para_sz := font.get_multiline_string_size(para, HORIZONTAL_ALIGNMENT_LEFT, 586.0, 15, -1, WRAP_FLAGS)
		y += maxf(24.0, para_sz.y + 8.0)


# ==============================================================================
# 模式 9：《出城记》手写词曲谱（台灯光晕 + 4枚吉他和弦图 + 双行五线谱与高音谱号 + 铅笔 + 动态压平折角）
# ==============================================================================
func _draw_chord_diagram(origin: Vector2, chord_name: String, frets: Array, muted: Array) -> void:
	draw_string(font, origin + Vector2(0.0, -4.0), chord_name, HORIZONTAL_ALIGNMENT_CENTER, 50.0, 13, Color("#4a3626"))
	var gx: float = origin.x + 5.0
	var gy: float = origin.y + 4.0
	var w: float = 40.0
	var h: float = 34.0
	# 粗上弦枕
	draw_line(Vector2(gx, gy), Vector2(gx + w, gy), Color("#261e18"), 2.6)
	# 4 道品线与 6 根琴弦
	for fi: int in range(1, 5):
		var fy: float = gy + float(fi) * (h / 4.0)
		draw_line(Vector2(gx, fy), Vector2(gx + w, fy), Color("#6e5d4b", 0.72), 1.0)
	for si: int in range(6):
		var sx: float = gx + float(si) * (w / 5.0)
		draw_line(Vector2(sx, gy), Vector2(sx, gy + h), Color("#59493b", 0.78), 1.0)
		var f_val: int = int(frets[si])
		if f_val > 0:
			var dot_y: float = gy + (float(f_val) - 0.5) * (h / 4.0)
			draw_circle(Vector2(sx, dot_y), 3.1, Color("#241b15"))
		elif bool(muted[si]):
			draw_line(Vector2(sx - 2.2, gy - 5.2), Vector2(sx + 2.2, gy - 1.2), Color("#8a3e34"), 1.1)
			draw_line(Vector2(sx + 2.2, gy - 5.2), Vector2(sx - 2.2, gy - 1.2), Color("#8a3e34"), 1.1)
		else:
			draw_arc(Vector2(sx, gy - 3.6), 2.1, 0.0, TAU, 10, Color("#59493b"), 1.0)


func _draw_music_stave(x0: float, x1: float, y_top: float, notes: Array) -> void:
	var sp: float = 8.0
	for li: int in range(5):
		var ly: float = y_top + float(li) * sp
		draw_line(Vector2(x0, ly), Vector2(x1, ly), Color("#594d3f", 0.62), 1.1)
	# 小节线与终止双竖线
	var st_h: float = sp * 4.0
	draw_line(Vector2(x0, y_top), Vector2(x0, y_top + st_h), Color("#3d3228"), 1.6)
	draw_line(Vector2(lerpf(x0, x1, 0.50), y_top), Vector2(lerpf(x0, x1, 0.50), y_top + st_h), Color("#594d3f", 0.65), 1.2)
	draw_line(Vector2(x1 - 4.0, y_top), Vector2(x1 - 4.0, y_top + st_h), Color("#3d3228"), 1.1)
	draw_line(Vector2(x1, y_top), Vector2(x1, y_top + st_h), Color("#3d3228"), 2.4)

	# 优雅手绘高音谱号（Treble Clef）
	var cx: float = x0 + 14.0
	draw_line(Vector2(cx, y_top - 6.0), Vector2(cx - 2.0, y_top + st_h + 7.0), Color("#332820"), 1.5, true)
	draw_arc(Vector2(cx + 2.5, y_top + 4.0), 5.2, -PI * 0.6, PI * 0.55, 10, Color("#332820"), 1.5, true)
	draw_arc(Vector2(cx, y_top + st_h - 9.0), 7.4, PI * 0.2, TAU * 0.85, 14, Color("#332820"), 1.6, true)
	draw_circle(Vector2(cx - 3.5, y_top + st_h + 7.0), 2.1, Color("#332820"))

	# 乐句音符与连音符杠
	var prev_stem := Vector2.ZERO
	var prev_beam: bool = false
	for n_it in notes:
		var pair: Array = n_it as Array
		var nx: float = x0 + float(pair[0])
		var step: float = float(pair[1]) # 0=顶线, 8=底线
		var is_beam: bool = bool(pair[2])
		var ny: float = y_top + step * (sp * 0.5)
		draw_set_transform(Vector2(nx, ny), -0.32, Vector2(1.25, 0.85))
		draw_circle(Vector2.ZERO, 3.4, Color("#29201a"))
		draw_set_transform(Vector2.ZERO)
		var stem_top := Vector2(nx + 3.4, ny - 20.0)
		draw_line(Vector2(nx + 3.4, ny), stem_top, Color("#29201a"), 1.3)
		if is_beam and prev_beam:
			draw_line(prev_stem, stem_top, Color("#29201a"), 2.6)
		prev_stem = stem_top
		prev_beam = is_beam


func _draw_scorebook() -> void:
	var fully_flat := score_flattened and score_flatten_anim >= 0.99
	var title_str := "《出城记》手写词曲谱 · 折角已压平" if fully_flat else "《出城记》手写词曲谱 · 台灯下"
	draw_string(font, Vector2(78.0, 58.0), title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThemeKit.GOLD)

	var sheet := Rect2(158.0, 112.0, 644.0, 382.0)
	var fold_t: float = 1.0 - score_flatten_anim
	var f_size: float = 88.0 * fold_t
	var x0: float = sheet.position.x
	var y0: float = sheet.position.y
	var x1: float = sheet.end.x
	var y1: float = sheet.end.y

	# 暖黄台灯光晕与右侧桌面斜放的削尖木铅笔
	ArtKit.draw_soft_glow(self, Vector2(440.0, 260.0), 300.0, Color("#f7d894"), 0.14 + 0.02 * sin(_elapsed * 1.8), 6)
	draw_set_transform(Vector2(840.0, 336.0), 0.14, Vector2.ONE)
	draw_rect(Rect2(-4.0, -96.0, 10.0, 198.0), Color(0.02, 0.02, 0.03, 0.34))
	draw_rect(Rect2(-5.5, -90.0, 11.0, 162.0), Color("#dfb04a"))
	draw_rect(Rect2(-2.0, -90.0, 4.0, 162.0), Color("#f2ca6b"))
	draw_rect(Rect2(-5.5, -104.0, 11.0, 14.0), Color("#b5b8bd")) # 银金属箍
	draw_rect(Rect2(-5.5, -118.0, 11.0, 14.0), Color("#cf8386")) # 粉橡皮擦
	draw_colored_polygon(PackedVector2Array([Vector2(-5.5, 72.0), Vector2(5.5, 72.0), Vector2(0.0, 96.0)]), Color("#e3c598"))
	draw_colored_polygon(PackedVector2Array([Vector2(-2.0, 87.0), Vector2(2.0, 87.0), Vector2(0.0, 96.0)]), Color("#2b2a2d"))
	draw_set_transform(Vector2.ZERO)

	# 乐谱纸页投影与主体（带右上动态折角裁剪）
	draw_rect(Rect2(x0 + 6.0, y0 + 8.0, sheet.size.x, sheet.size.y), Color(0.02, 0.03, 0.04, 0.44))
	if f_size > 1.5:
		var poly := PackedVector2Array([
			Vector2(x0, y0), Vector2(x1 - f_size, y0),
			Vector2(x1, y0 + f_size), Vector2(x1, y1), Vector2(x0, y1),
		])
		draw_colored_polygon(poly, Color("#f2e6ce"))
		draw_polyline(poly, Color("#73533d"), 2.0, true)
		draw_line(poly[4], poly[0], Color("#73533d"), 2.0, true)
	else:
		_draw_vintage_paper(sheet, Color("#f2e6ce"), false, false, true)
		draw_rect(sheet, Color("#73533d"), false, 2.0)

	# 左侧线装装订孔与棉线
	for hi: int in range(6):
		var hy: float = y0 + 38.0 + float(hi) * 60.0
		draw_circle(Vector2(x0 + 18.0, hy), 4.0, Color("#242a2e"))
		draw_arc(Vector2(x0 + 18.0, hy), 4.0, 0.0, TAU, 10, Color("#8a7459"), 1.0)
		draw_line(Vector2(x0 - 3.0, hy), Vector2(x0 + 15.0, hy), Color("#d6cab2"), 2.2)

	# 展平后显现右上角页码与老陈铅笔旁注
	var reveal_alpha: float = clampf((score_flatten_anim - 0.35) / 0.65, 0.0, 1.0)
	if reveal_alpha > 0.01:
		draw_string(font, Vector2(544.0, 142.0), "第 1 页 · 陈小满手写原稿", HORIZONTAL_ALIGNMENT_RIGHT, 240.0, 13, Color("#6e533b", reveal_alpha))
		draw_string(hand_font, Vector2(586.0, 162.0), "（页码已理齐）", HORIZONTAL_ALIGNMENT_RIGHT, 198.0, 12, Color("#8a5846", reveal_alpha * 0.85))
		draw_line(Vector2(x1 - 76.0, y0 + 2.0), Vector2(x1 - 2.0, y0 + 76.0), Color("#8a7459", 0.24 * reveal_alpha), 1.2)

	# 歌名与 4 个真实吉他和弦指法图（G / Em / C / D7）
	draw_string(hand_font, Vector2(x0 + 24.0, 154.0), "《出城记》", HORIZONTAL_ALIGNMENT_CENTER, 520.0, 28, ThemeKit.INK)
	draw_string(hand_font, Vector2(204.0, 180.0), "词/曲：陈小满    调式：1 = G    注：第三弦微紧", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#57493c"))

	_draw_chord_diagram(Vector2(214.0, 200.0), "G", [3, 2, 0, 0, 0, 3], [false, false, false, false, false, false])
	_draw_chord_diagram(Vector2(334.0, 200.0), "Em", [0, 2, 2, 0, 0, 0], [false, false, false, false, false, false])
	_draw_chord_diagram(Vector2(454.0, 200.0), "C", [0, 3, 2, 0, 1, 0], [true, false, false, false, false, false])
	_draw_chord_diagram(Vector2(574.0, 200.0), "D7", [0, 0, 0, 2, 1, 2], [true, true, false, false, false, false])

	# 两行清晰五线谱（含高音谱号、四分/连尾八分音符与手写歌词）
	var notes_1: Array = [
		[62.0, 5.0, false], [116.0, 4.0, true], [156.0, 3.0, true], [210.0, 4.0, false],
		[306.0, 2.0, true], [346.0, 3.0, true], [402.0, 4.0, false], [476.0, 5.0, false],
	]
	_draw_music_stave(204.0, 766.0, 266.0, notes_1)
	draw_string(hand_font, Vector2(238.0, 326.0), "“站台那盏灯还没熄，琴箱背上肩，”", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.INK)

	var notes_2: Array = [
		[62.0, 4.0, true], [104.0, 3.0, true], [158.0, 2.0, false], [220.0, 1.0, false],
		[312.0, 2.0, true], [354.0, 3.0, true], [412.0, 4.0, false], [486.0, 5.0, false],
	]
	_draw_music_stave(204.0, 766.0, 348.0, notes_2)
	draw_string(hand_font, Vector2(238.0, 408.0), "“走出去才知道天多宽……”", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.INK)

	# 卷起的右上折角（带柔影与纸背反光，压平后流畅展开）
	if f_size > 1.5:
		var tip := Vector2(x1 - f_size * 0.90, y0 + f_size * 0.94)
		var shadow_flap := PackedVector2Array([
			Vector2(x1 - f_size, y0 + 3.0), Vector2(x1 - 2.0, y0 + f_size + 4.0), tip + Vector2(-4.0, 6.0),
		])
		draw_colored_polygon(shadow_flap, Color(0.18, 0.13, 0.08, 0.26 * fold_t))
		var flap := PackedVector2Array([
			Vector2(x1 - f_size, y0), Vector2(x1, y0 + f_size), tip,
		])
		draw_colored_polygon(flap, Color("#dfd0b2"))
		draw_polyline(flap, Color("#73533d"), 1.8, true)
		draw_line(Vector2(x1 - f_size, y0), Vector2(x1, y0 + f_size), Color("#9c8364"), 1.3)

	draw_line(Vector2(204.0, 434.0), Vector2(766.0, 434.0), Color("#b09a7a", 0.55), 1.0)
	if not score_flattened:
		draw_string(font, Vector2(204.0, 464.0), "最上面那一页的右上角卷了起来，盖住了页码。按下下方按钮把它一点点压平。", HORIZONTAL_ALIGNMENT_LEFT, 560.0, 14, Color("#6e533b"))
	else:
		draw_string(font, Vector2(204.0, 464.0), "最上面折起的那只角，此刻已被你在灯下一厘一厘压平，页码整整齐齐露了出来。", HORIZONTAL_ALIGNMENT_LEFT, 560.0, 14, Color("#245238"))
