extends Control

## 材料④交互调弦台：揭防尘布 -> 听参照音与调第三弦（指针 + 音差提示 + 音频） -> 稳住触发年轻陈守业记忆。
## 支持重新进入重播记忆，且失败或中途离开均保留其余调查进度。

signal tuned
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const Act1Data = preload("res://act1/act1_data.gd")

var font: Font
var hand_font: Font
var ref_player: AudioStreamPlayer
var string_player: AudioStreamPlayer
var fx_player: AudioStreamPlayer

var cloth_lifted: bool = false
var cent_offset: float = -26.0 # 初始第三弦偏低
var holding_ref: bool = false
var ref_repeat_timer: float = 0.0
var hold_in_zone_timer: float = 0.0
var tuned_done: bool = false
var showing_memory: bool = false
var memory_pulse: float = 0.0
var pluck_amp: float = 0.0
var wave_phase: float = 0.0
var feedback: String = ""

var _lift_btn: Button
var _pluck_btn: Button
var _ref_btn: Button
var _loosen_btn: Button
var _tighten_btn: Button
var _slider: HSlider
var _confirm_btn: Button
var _replay_btn: Button
var _close_btn: Button


func _ready() -> void:
	size = Vector2(960.0, 600.0)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeKit.font()
	hand_font = ThemeKit.hand()

	for p_target in [0, 1, 2]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		if p_target == 0:
			ref_player = p
		elif p_target == 1:
			string_player = p
		else:
			fx_player = p

	cloth_lifted = TurnState.has_flag(Act1Data.FLAG_GUITAR_CLOTH_LIFTED)
	tuned_done = TurnState.has_flag(Act1Data.FLAG_YOUTH_MEMORY)
	if tuned_done:
		cent_offset = 0.0
		feedback = "第三弦已调准。可重新试弹或重播年轻陈守业的空屋调琴记忆。"
	elif cloth_lifted:
		feedback = "旁边的字条写着：“弦换了，这副好。” 按住校音键听参照音，拨动旋钮把音差归零。"
	else:
		feedback = "墙角立着一把盖着灰布的旧木吉他。先掀开防尘布。"

	_build_ui()
	_sync_ui()


func _build_ui() -> void:
	_close_btn = ThemeKit.make_button("放回墙角 [Esc]", 13, 128.0, 32.0)
	_close_btn.position = Vector2(772.0, 38.0)
	_close_btn.pressed.connect(func() -> void: closed.emit())
	add_child(_close_btn)

	_lift_btn = ThemeKit.make_button("掀开防尘布 [E]", 16, 196.0, 42.0)
	_lift_btn.position = Vector2(382.0, 470.0)
	_lift_btn.pressed.connect(_on_lift_cloth)
	add_child(_lift_btn)

	_pluck_btn = ThemeKit.make_button("拨第三弦 [T]", 14, 138.0, 36.0)
	_pluck_btn.position = Vector2(90.0, 466.0)
	_pluck_btn.pressed.connect(_pluck_third_string)
	add_child(_pluck_btn)

	_ref_btn = ThemeKit.make_button("按住听参照音 [Space]", 14, 184.0, 36.0)
	_ref_btn.position = Vector2(240.0, 466.0)
	_ref_btn.button_down.connect(func() -> void:
		holding_ref = true
		ref_repeat_timer = 0.0
		_play_ref()
	)
	_ref_btn.button_up.connect(func() -> void: holding_ref = false)
	add_child(_ref_btn)

	_loosen_btn = ThemeKit.make_button("拧松 - [A]", 13, 108.0, 34.0)
	_loosen_btn.position = Vector2(442.0, 467.0)
	_loosen_btn.pressed.connect(_adjust_cent.bind(-5.0))
	add_child(_loosen_btn)

	_slider = HSlider.new()
	_slider.min_value = -50.0
	_slider.max_value = 50.0
	_slider.step = 1.0
	_slider.value = cent_offset
	_slider.position = Vector2(560.0, 476.0)
	_slider.size = Vector2(180.0, 20.0)
	_slider.value_changed.connect(func(v: float) -> void:
		if tuned_done:
			return
		cent_offset = v
		pluck_amp = maxf(pluck_amp, 4.2)
		hold_in_zone_timer = 0.0
		_confirm_btn.disabled = absf(cent_offset) > 4.0
		queue_redraw()
	)
	add_child(_slider)

	_tighten_btn = ThemeKit.make_button("拧紧 + [D]", 13, 108.0, 34.0)
	_tighten_btn.position = Vector2(752.0, 467.0)
	_tighten_btn.pressed.connect(_adjust_cent.bind(5.0))
	add_child(_tighten_btn)

	_confirm_btn = ThemeKit.make_button("稳住锁定音准 [Enter]", 14, 198.0, 36.0)
	_confirm_btn.position = Vector2(662.0, 514.0)
	_confirm_btn.pressed.connect(_try_lock_tuned)
	add_child(_confirm_btn)

	_replay_btn = ThemeKit.make_button("重播年轻调弦记忆", 14, 178.0, 36.0)
	_replay_btn.position = Vector2(662.0, 514.0)
	_replay_btn.pressed.connect(func() -> void:
		showing_memory = true
		memory_pulse = 0.0
		pluck_amp = 8.0
		_play_sfx(fx_player, "guitar_chord", -11.0, 1.0)
		queue_redraw()
	)
	add_child(_replay_btn)


func _on_lift_cloth() -> void:
	cloth_lifted = true
	TurnState.set_flag(Act1Data.FLAG_GUITAR_CLOTH_LIFTED, true)
	TurnState.unlock_item("e_note")
	TurnState.push_backlog("琴弦纸条", "防尘布下藏着一把旧木吉他，琴边留字：“弦换了，这副好。”")
	_play_sfx(fx_player, "paper_rustle", -13.0, 0.92)
	feedback = "布刚掀开就看见琴边留字：“弦换了，这副好。” 第三根弦略有些走音。"
	_sync_ui()


func _adjust_cent(delta: float) -> void:
	if not cloth_lifted or tuned_done:
		return
	cent_offset = clampf(cent_offset + delta, -50.0, 50.0)
	_slider.value = cent_offset
	pluck_amp = maxf(pluck_amp, 5.2)
	hold_in_zone_timer = 0.0
	_play_sfx(fx_player, "lock_dial", -20.0, 0.90 + (cent_offset + 50.0) * 0.002)
	_sync_ui()


func set_cent_for_test(val: float) -> void:
	cent_offset = clampf(val, -50.0, 50.0)
	_slider.value = cent_offset
	_sync_ui()


func _pluck_third_string() -> void:
	if not cloth_lifted:
		return
	pluck_amp = 7.5
	if absf(cent_offset) <= 4.0 or tuned_done:
		_play_sfx(string_player, "guitar_ref", -11.0, 1.0)
		feedback = "第三弦音色清亮，几乎和参照音重合（已对准）。"
	else:
		var ratio := pow(2.0, cent_offset / 1200.0) * 1.077 # 补偿 guitar_detuned 基础音差
		_play_sfx(string_player, "guitar_detuned", -11.0, clampf(ratio, 0.85, 1.2))
		feedback = "第三弦听上去" + _status_label() + "。"
	queue_redraw()


func _play_ref() -> void:
	pluck_amp = maxf(pluck_amp, 4.0)
	_play_sfx(ref_player, "guitar_ref", -13.0, 1.0)


func _status_label() -> String:
	if absf(cent_offset) <= 4.0:
		return "已对准"
	return "偏低" if cent_offset < 0.0 else "偏高"


func _try_lock_tuned() -> void:
	if not cloth_lifted:
		return
	if tuned_done:
		showing_memory = true
		return
	if absf(cent_offset) <= 4.0:
		_complete_tuning()
	else:
		_play_sfx(fx_player, "lock_fail", -14.0, 1.0)
		feedback = "现在音差还是 %+.0f 音分（%s），先转动旋钮让指针进入中间绿区再稳住！" % [cent_offset, _status_label()]
		queue_redraw()


func _complete_tuning() -> void:
	tuned_done = true
	showing_memory = true
	memory_pulse = 0.0
	pluck_amp = 9.0
	cent_offset = 0.0
	_slider.value = 0.0
	TurnState.set_flag(Act1Data.FLAG_GUITAR_TUNED, true)
	TurnState.set_flag(Act1Data.FLAG_YOUTH_MEMORY, true)
	TurnState.unlock_item("e_shell")
	TurnState.unlock_item("e_note")
	TurnState.push_backlog("年轻陈守业的记忆", "调准第三弦的那一刻，仿佛看见二十岁的陈守业独自坐在空屋窗前，一遍遍把那根弦拧准（材料④已登记）。")
	Act1Data.sync_letter_state()
	_play_sfx(fx_player, "guitar_chord", -10.0, 1.0)
	feedback = "清亮的第三弦声散开——二十岁陈守业在空屋调琴的短记忆涌了上来（材料④已登记）。"
	_sync_ui()
	tuned.emit()


func _process(delta: float) -> void:
	if not visible or not cloth_lifted:
		return
	wave_phase += delta * (44.0 + cent_offset * 0.28)
	pluck_amp = move_toward(pluck_amp * exp(-3.2 * delta), 0.0, delta * 0.55)
	if holding_ref:
		ref_repeat_timer += delta
		if ref_repeat_timer >= 0.85:
			ref_repeat_timer = 0.0
			_play_ref()
	if not tuned_done:
		if absf(cent_offset) <= 4.0:
			hold_in_zone_timer += delta
			if hold_in_zone_timer >= 0.45:
				_complete_tuning()
		else:
			hold_in_zone_timer = 0.0
	if showing_memory:
		memory_pulse += delta
	queue_redraw()


func _sync_ui() -> void:
	_lift_btn.visible = not cloth_lifted
	_pluck_btn.visible = cloth_lifted
	_ref_btn.visible = cloth_lifted
	_loosen_btn.visible = cloth_lifted and not tuned_done
	_slider.visible = cloth_lifted and not tuned_done
	_tighten_btn.visible = cloth_lifted and not tuned_done
	_confirm_btn.visible = cloth_lifted and not tuned_done
	_confirm_btn.disabled = absf(cent_offset) > 4.0
	_replay_btn.visible = cloth_lifted and tuned_done
	queue_redraw()


func _play_sfx(player: AudioStreamPlayer, clip: String, db := -12.0, pitch := 1.0) -> void:
	var st := Act1Data.load_sfx(clip)
	if st != null:
		player.stream = st
		player.volume_db = db
		player.pitch_scale = pitch
		player.play()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode
	if code == KEY_SPACE:
		holding_ref = ke.pressed
		if ke.pressed and not ke.echo and cloth_lifted:
			ref_repeat_timer = 0.0
			_play_ref()
		get_viewport().set_input_as_handled()
		return
	if not ke.pressed or ke.echo:
		return
	match code:
		KEY_ESCAPE:
			holding_ref = false
			closed.emit()
			get_viewport().set_input_as_handled()
		KEY_E:
			if not cloth_lifted:
				_on_lift_cloth()
				get_viewport().set_input_as_handled()
		KEY_T:
			_pluck_third_string()
			get_viewport().set_input_as_handled()
		KEY_A, KEY_LEFT:
			_adjust_cent(-2.0)
			get_viewport().set_input_as_handled()
		KEY_D, KEY_RIGHT:
			_adjust_cent(2.0)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			_try_lock_tuned()
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var outer_card := Rect2(44.0, 22.0, 872.0, 554.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.05, 0.89))
	draw_rect(outer_card, Color("#232a2e"))
	draw_rect(outer_card, ThemeKit.GOLD if tuned_done else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_card.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_card, ThemeKit.GOLD, 12.0, 2.0)

	draw_string(font, Vector2(68.0, 56.0), "墙角旧吉他 · 第三弦调弦台", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 82.0), feedback, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeKit.PAPER)

	# 吉他绘制区（左侧）
	var stage := Rect2(74.0, 108.0, 356.0, 336.0)
	draw_rect(stage, Color("#181f22"))
	draw_rect(stage, ThemeKit.GOLD_DIM, false, 1.2)
	if not cloth_lifted:
		# 灰白防尘布罩住琴身
		var cloth := PackedVector2Array([
			Vector2(214.0, 146.0), Vector2(288.0, 146.0),
			Vector2(328.0, 310.0), Vector2(316.0, 412.0),
			Vector2(182.0, 412.0), Vector2(174.0, 310.0),
		])
		draw_colored_polygon(cloth, Color("#b2a898"))
		draw_polyline(cloth, Color("#63594a"), 2.0, true)
		draw_string(font, Vector2(194.0, 286.0), "盖着灰尘布的旧琴", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.INK)
	else:
		# 显露旧木吉他 + 6 根弦，高亮第 3 根弦与阻尼驻波余振
		draw_rect(Rect2(240.0, 132.0, 22.0, 128.0), Color("#5c3a23"))
		draw_circle(Vector2(251.0, 326.0), 74.0, Color("#8f5932"))
		draw_circle(Vector2(251.0, 272.0), 54.0, Color("#996238"))
		draw_circle(Vector2(251.0, 304.0), 28.0, Color("#211610"))
		draw_circle(Vector2(251.0, 304.0), 31.0, Color("#dfc699"), false, 1.4)
		if pluck_amp > 0.12:
			var ring_norm: float = clampf(pluck_amp / 8.5, 0.0, 1.0)
			draw_arc(Vector2(251.0, 304.0), 33.0 + (1.0 - ring_norm) * 22.0, 0.0, TAU, 28, Color(ThemeKit.GOLD, ring_norm * 0.52), 1.6)
			draw_arc(Vector2(251.0, 304.0), 38.0 + (1.0 - ring_norm) * 34.0, 0.0, TAU, 28, Color(ThemeKit.GOLD, ring_norm * 0.24), 1.1)
		for s: int in range(6):
			var sx: float = 243.0 + float(s) * 3.2
			var is_3rd: bool = s == 2
			var is_neighbor: bool = (s == 1 or s == 3)
			var col: Color = ThemeKit.GOLD if is_3rd else Color("#d2cbbd", 0.55)
			var w: float = 2.4 if is_3rd else 1.0
			if is_3rd and pluck_amp > 0.06:
				var pts := PackedVector2Array()
				var ghost_pts := PackedVector2Array()
				for seg: int in range(25):
					var t: float = float(seg) / 24.0
					var sy: float = lerpf(138.0, 368.0, t)
					var env: float = sin(t * PI)
					var harmonic: float = sin(wave_phase * 1.9 + 0.7) * sin(t * TAU) * 0.18
					var dx: float = (sin(wave_phase) * env + harmonic) * pluck_amp
					pts.append(Vector2(sx + dx, sy))
					ghost_pts.append(Vector2(sx - dx * 0.58, sy))
				draw_polyline(ghost_pts, Color(ThemeKit.GOLD, clampf(pluck_amp * 0.05, 0.0, 0.34)), 1.6, true)
				draw_polyline(pts, col, w, true)
			elif is_neighbor and pluck_amp > 1.0:
				var sym_pts := PackedVector2Array()
				var sym_amp: float = pluck_amp * 0.15
				for seg_n: int in range(13):
					var tn: float = float(seg_n) / 12.0
					var syn: float = lerpf(138.0, 368.0, tn)
					var dxn: float = sin(wave_phase * 0.92 + float(s)) * sin(tn * PI) * sym_amp
					sym_pts.append(Vector2(sx + dxn, syn))
				draw_polyline(sym_pts, col, w, true)
			else:
				draw_line(Vector2(sx, 138.0), Vector2(sx, 368.0), col, w)
		# 字条
		var slip := Rect2(92.0, 362.0, 136.0, 62.0)
		draw_rect(slip, Color("#efe2c6"))
		draw_rect(slip, ThemeKit.GOLD_DIM, false, 1.2)
		draw_string(hand_font, slip.position + Vector2(12.0, 26.0), "陈守业留字：", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ThemeKit.INK)
		draw_string(hand_font, slip.position + Vector2(12.0, 48.0), "弦换了，这副好。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.RED)

	# 右侧调音表盘 + 年轻回忆窗
	var panel := Rect2(452.0, 108.0, 434.0, 336.0)
	draw_rect(panel, Color("#181f22"))
	draw_rect(panel, ThemeKit.GOLD_DIM, false, 1.2)
	if not cloth_lifted:
		draw_string(font, panel.position + Vector2(90.0, 174.0), "掀开防尘布后，再校准第三弦音高。", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ThemeKit.PAPER_DIM)
		return

	if showing_memory:
		# 短记忆剧场框
		var m_rect := Rect2(panel.position + Vector2(20.0, 20.0), Vector2(394.0, 296.0))
		draw_rect(m_rect, Color("#11171a"))
		draw_rect(m_rect, ThemeKit.GOLD, false, 1.6)
		draw_string(font, m_rect.position + Vector2(18.0, 32.0), "记忆浮现 · 二十岁的陈守业", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.GOLD)
		# 窗框剪影与少年调琴剪影
		draw_rect(Rect2(m_rect.position.x + 24.0, m_rect.position.y + 52.0, 118.0, 104.0), Color("#384a52"))
		draw_rect(Rect2(m_rect.position.x + 24.0, m_rect.position.y + 52.0, 118.0, 104.0), ThemeKit.GOLD_DIM, false, 2.0)
		draw_circle(Vector2(m_rect.position.x + 194.0, m_rect.position.y + 94.0), 18.0, Color("#c7a27c"))
		draw_rect(Rect2(m_rect.position.x + 172.0, m_rect.position.y + 114.0, 44.0, 62.0), Color("#465d5a"))
		draw_string(font, m_rect.position + Vector2(20.0, 204.0), "空屋窗口亮着下午的光。二十岁的陈守业抱着同一把琴，", HORIZONTAL_ALIGNMENT_LEFT, 354.0, 13, ThemeKit.PAPER)
		draw_string(font, m_rect.position + Vector2(20.0, 232.0), "把最常走音的第三根弦一遍遍拧到刚刚好，却终究没敢走出镇口。", HORIZONTAL_ALIGNMENT_LEFT, 354.0, 13, ThemeKit.PAPER)
		draw_string(font, m_rect.position + Vector2(20.0, 272.0), "材料④：调准第三弦并看见他年轻时的记忆（已登记）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a3d19a"))
		return

	# 状态栏 + 绿区稳住进度条（紧跟状态文字下方，完全位于表盘弧线之上）
	var in_zone := absf(cent_offset) <= 4.0
	var st_lbl := _status_label()
	var st_col := Color("#91cf8b") if in_zone else ThemeKit.GOLD
	draw_string(font, Vector2(panel.position.x + 16.0, 138.0), "当前音差：%+.0f 音分    状态：%s" % [cent_offset, st_lbl], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, st_col)

	if in_zone and not tuned_done:
		var prog: float = clampf(hold_in_zone_timer / 0.45, 0.0, 1.0)
		var pct: int = int(round(prog * 100.0))
		draw_string(font, Vector2(panel.position.x + 16.0, 162.0), "稳住音准中... %d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#a3d19a"))
		draw_string(font, Vector2(panel.position.x + 216.0, 162.0), "[Enter] 立即锁定", HORIZONTAL_ALIGNMENT_RIGHT, 202.0, 12, Color("#bed0c4"))
		var bar_bg := Rect2(panel.position.x + 16.0, 170.0, 400.0, 13.0)
		draw_rect(bar_bg, Color("#222d31"))
		if prog > 0.005:
			var fill_w: float = 396.0 * prog
			draw_rect(Rect2(bar_bg.position.x + 2.0, bar_bg.position.y + 2.0, fill_w, 9.0), Color("#79b875"))
			draw_rect(Rect2(bar_bg.position.x + 2.0, bar_bg.position.y + 2.0, fill_w, 3.0), Color("#bce8b5", 0.55))
		draw_rect(bar_bg, Color("#79b875", 0.8), false, 1.2)

	if holding_ref:
		draw_string(font, Vector2(panel.position.x + 16.0, 203.0), "● 正在播放第三弦参照音（196Hz G3）", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#93c4ce"))

	# 实时指针仪（弧顶 y=219，位于进度条与参照音提示之下）
	var meter_center := Vector2(669.0, 318.0)
	draw_arc(meter_center, 92.0, PI, TAU, 32, Color("#404d52"), 12.0)
	# 中心绿色准确带 (-4..+4 音分)
	draw_arc(meter_center, 92.0, -PI * 0.5 - 0.10, -PI * 0.5 + 0.10, 12, Color("#6fa676"), 14.0)
	draw_string(font, Vector2(544.0, 322.0), "-50", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)
	draw_string(font, Vector2(665.0, 244.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#91cf8b"))
	draw_string(font, Vector2(772.0, 322.0), "+50", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)
	var angle := -PI * 0.5 + clampf(cent_offset / 50.0, -1.0, 1.0) * (PI * 0.44)
	var needle_tip := meter_center + Vector2.from_angle(angle) * 78.0
	draw_line(meter_center, needle_tip, ThemeKit.GOLD if in_zone else ThemeKit.RED, 3.4, true)
	draw_circle(meter_center, 8.0, ThemeKit.GOLD)

	if in_zone and not tuned_done:
		draw_string(font, Vector2(panel.position.x, 386.0), "指针已稳入绿色准确带，保持不动即可触发记忆", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 13, Color("#a3d19a"))
	elif not in_zone:
		draw_string(font, Vector2(panel.position.x, 386.0), "向左（拧松）   ← 0 对准 →   向右（拧紧）", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 13, ThemeKit.PAPER_DIM)
