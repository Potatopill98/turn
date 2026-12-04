extends Control

## 材料④交互调弦台：揭防尘布 -> 听参照音与调第三弦（指针 + 音差提示 + 音频） -> 稳住触发年轻陈守业记忆。
## 支持重新进入重播记忆，且失败或中途离开均保留其余调查进度。

signal tuned
signal closed

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const ArtKit = preload("res://ui/art_kit.gd")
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

var _elapsed: float = 0.0
var _cloth_slide: float = 0.0 # 0=防尘布覆琴, 1=已掀开滑走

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
	_cloth_slide = 1.0 if cloth_lifted else 0.0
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
	if not visible:
		return
	_elapsed += delta
	if cloth_lifted and _cloth_slide < 1.0:
		_cloth_slide = minf(1.0, _cloth_slide + delta * 2.8)
	if not cloth_lifted:
		queue_redraw()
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


# ==============================================================================
# 博物级 D 型民谣木吉他（云杉日落渐变 + 音孔花纹厂签 + 玳瑁护板 + 品记贝点 + 铜旋钮）
# ==============================================================================
func _dreadnought_poly(cx: float, cy: float, sx: float, sy: float) -> PackedVector2Array:
	# 基准以音孔上方腰际为原点，上箱 -56..0，下箱 0..+126
	var half: Array = [
		Vector2(0.0, -58.0),
		Vector2(18.0, -56.0),
		Vector2(38.0, -48.0),
		Vector2(54.0, -34.0),
		Vector2(59.0, -16.0),
		Vector2(54.0, 2.0),
		Vector2(45.0, 16.0), # 优雅收腰
		Vector2(55.0, 34.0),
		Vector2(72.0, 56.0),
		Vector2(77.0, 80.0),
		Vector2(72.0, 102.0),
		Vector2(56.0, 118.0),
		Vector2(30.0, 127.0),
		Vector2(0.0, 129.0),
	]
	var pts := PackedVector2Array()
	for v in half:
		var p: Vector2 = v as Vector2
		pts.append(Vector2(cx + p.x * sx, cy + p.y * sy))
	for ri: int in range(half.size() - 2, 0, -1):
		var pr: Vector2 = half[ri] as Vector2
		pts.append(Vector2(cx - pr.x * sx, cy + pr.y * sy))
	return pts


func _draw_dreadnought_guitar(stage: Rect2) -> void:
	# 墙角暖木背景与淡淡台灯背光
	ArtKit.draw_v_gradient(self, stage, Color("#211d1a"), Color("#151311"), 10)
	draw_line(Vector2(stage.position.x + 86.0, stage.position.y), Vector2(stage.position.x + 86.0, stage.end.y - 34.0), Color("#0d0b09", 0.55), 2.0)
	draw_rect(Rect2(stage.position.x, stage.end.y - 34.0, stage.size.x, 34.0), Color("#2b2119"))
	draw_line(Vector2(stage.position.x, stage.end.y - 34.0), Vector2(stage.end.x, stage.end.y - 34.0), Color("#4a3829"), 1.6)
	ArtKit.draw_soft_glow(self, Vector2(272.0, 304.0), 145.0, Color("#f0c67a"), 0.12, 5)

	var gx: float = 272.0
	var cy: float = 296.0 # 吉他上腰 / 音孔中心基准

	# 1) 琴身墙角柔和投影 + 桃花心木侧板厚度
	draw_colored_polygon(_dreadnought_poly(gx + 8.0, cy + 7.0, 1.02, 1.02), Color(0.02, 0.01, 0.01, 0.45))
	draw_colored_polygon(_dreadnought_poly(gx + 4.5, cy + 3.5, 1.01, 1.01), Color("#472615"))

	# 2) 三层暖日落云杉面板（外深琥珀 -> 中蜜糖云杉 -> 中心亮金木色）
	var outer_body := _dreadnought_poly(gx, cy, 1.0, 1.0)
	draw_colored_polygon(outer_body, Color("#6b391d"))
	draw_colored_polygon(_dreadnought_poly(gx, cy + 2.0, 0.88, 0.90), Color("#9c5c2f"))
	draw_colored_polygon(_dreadnought_poly(gx - 2.0, cy + 4.0, 0.64, 0.68), Color("#c7874a", 0.88))

	# 细腻竖向云杉木纹
	for wi: int in range(-6, 7):
		var wx: float = gx + float(wi) * 8.5
		var top_pad: float = absf(float(wi)) * 4.5
		var bot_pad: float = absf(float(wi)) * 2.5
		draw_line(Vector2(wx, cy - 42.0 + top_pad), Vector2(wx, cy + 120.0 - bot_pad), Color("#3b1e0f", 0.14), 1.0)

	# 象牙白包边 + 墨线轮廓 + 左上漆面高光曲线
	draw_polyline(outer_body, Color("#efe1c2"), 2.4, true)
	draw_line(outer_body[outer_body.size() - 1], outer_body[0], Color("#efe1c2"), 2.4, true)
	draw_polyline(outer_body, Color("#24150d"), 1.3, true)
	draw_line(outer_body[outer_body.size() - 1], outer_body[0], Color("#24150d"), 1.3, true)
	draw_polyline(PackedVector2Array([
		Vector2(gx - 48.0, cy - 26.0), Vector2(gx - 40.0, cy - 42.0), Vector2(gx - 24.0, cy - 50.0),
	]), Color(1.0, 0.97, 0.90, 0.28), 3.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(gx - 66.0, cy + 68.0), Vector2(gx - 64.0, cy + 92.0), Vector2(gx - 48.0, cy + 110.0),
	]), Color(1.0, 0.97, 0.90, 0.18), 2.8, true)

	# 3) 玳瑁色水滴形护板（含琥珀斑纹）
	var pg := PackedVector2Array([
		Vector2(gx + 25.0, cy - 10.0), Vector2(gx + 39.0, cy + 2.0),
		Vector2(gx + 52.0, cy + 28.0), Vector2(gx + 48.0, cy + 54.0),
		Vector2(gx + 30.0, cy + 56.0), Vector2(gx + 20.0, cy + 36.0),
		Vector2(gx + 23.0, cy + 12.0),
	])
	draw_colored_polygon(pg, Color("#3a180f"))
	draw_circle(Vector2(gx + 36.0, cy + 20.0), 5.0, Color("#73341b", 0.52))
	draw_circle(Vector2(gx + 41.0, cy + 40.0), 4.2, Color("#853f1f", 0.46))
	draw_circle(Vector2(gx + 31.0, cy + 44.0), 3.2, Color("#6e3118", 0.45))
	draw_polyline(pg, Color("#cfa26a", 0.34), 1.0, true)

	# 4) 音孔 + 内部复古牛皮厂签 + 同心金贝音孔环饰
	var hole_c := Vector2(gx, cy + 2.0)
	draw_circle(hole_c, 24.0, Color("#170f0b"))
	# 音孔内隐约可见米色老厂标「1993 · 东江乐器」
	var lbl_r := Rect2(gx - 15.0, cy - 7.0, 30.0, 18.0)
	draw_rect(lbl_r, Color("#d4c099", 0.30))
	draw_rect(lbl_r, Color("#994c38", 0.32), false, 0.8)
	draw_line(Vector2(lbl_r.position.x + 4.0, lbl_r.position.y + 6.0), Vector2(lbl_r.end.x - 4.0, lbl_r.position.y + 6.0), Color("#4a3a28", 0.42), 1.0)
	draw_line(Vector2(lbl_r.position.x + 6.0, lbl_r.position.y + 11.0), Vector2(lbl_r.end.x - 6.0, lbl_r.position.y + 11.0), Color("#4a3a28", 0.36), 1.0)
	# 金贝双圈音孔环
	draw_arc(hole_c, 26.8, 0.0, TAU, 32, Color("#efe1c2"), 1.6, true)
	draw_arc(hole_c, 29.4, 0.0, TAU, 32, Color("#d9ad5b", 0.88), 1.8, true)
	draw_arc(hole_c, 31.4, 0.0, TAU, 32, Color("#24150d", 0.72), 1.0, true)

	# 拨弦声波扩散涟漪
	if pluck_amp > 0.12 and cloth_lifted:
		var ring_norm: float = clampf(pluck_amp / 8.5, 0.0, 1.0)
		draw_arc(hole_c, 33.0 + (1.0 - ring_norm) * 24.0, 0.0, TAU, 32, Color(ThemeKit.GOLD, ring_norm * 0.56), 1.8, true)
		draw_arc(hole_c, 40.0 + (1.0 - ring_norm) * 38.0, 0.0, TAU, 32, Color(ThemeKit.GOLD, ring_norm * 0.25), 1.2, true)

	# 5) 玫瑰木琴桥 + 白色牛骨下弦枕 + 6 颗象牙白固弦锥
	var bridge := PackedVector2Array([
		Vector2(gx - 31.0, cy + 72.0), Vector2(gx - 22.0, cy + 68.0),
		Vector2(gx + 22.0, cy + 68.0), Vector2(gx + 31.0, cy + 72.0),
		Vector2(gx + 31.0, cy + 86.0), Vector2(gx - 31.0, cy + 86.0),
	])
	draw_colored_polygon(bridge, Color("#2c1911"))
	draw_polyline(bridge, Color("#140b07"), 1.2, true)
	draw_line(Vector2(gx - 21.0, cy + 73.5), Vector2(gx + 21.0, cy + 72.0), Color("#f5edd8"), 2.4)
	for pi: int in range(6):
		var px: float = gx - 12.5 + float(pi) * 5.0
		draw_circle(Vector2(px, cy + 80.5), 2.1, Color("#f2e8d2"))
		draw_circle(Vector2(px, cy + 80.5), 0.7, Color("#3a261a"))

	# 6) 玫瑰木指板 + 镍银品丝 + 珍珠母贝品记圆点（3/5/7/9/12品）
	var neck_top: float = 148.0
	var neck_bot: float = cy - 22.0
	var neck_poly := PackedVector2Array([
		Vector2(gx - 9.5, neck_top), Vector2(gx + 9.5, neck_top),
		Vector2(gx + 13.0, neck_bot), Vector2(gx - 13.0, neck_bot),
	])
	draw_colored_polygon(neck_poly, Color("#3b2316"))
	draw_line(Vector2(gx - 9.5, neck_top), Vector2(gx - 13.0, neck_bot), Color("#e6d6b5", 0.72), 1.4)
	draw_line(Vector2(gx + 9.5, neck_top), Vector2(gx + 13.0, neck_bot), Color("#e6d6b5", 0.72), 1.4)
	draw_line(Vector2(gx - 10.0, neck_top), Vector2(gx + 10.0, neck_top), Color("#f5edd8"), 3.0) # 上弦枕

	var fret_y: float = neck_top + 9.0
	var fret_step: float = 11.2
	for fi: int in range(1, 13):
		var frac: float = clampf((fret_y - neck_top) / maxf(1.0, neck_bot - neck_top), 0.0, 1.0)
		var fw: float = lerpf(9.5, 13.0, frac)
		draw_line(Vector2(gx - fw + 1.0, fret_y), Vector2(gx + fw - 1.0, fret_y), Color("#d6d0c4", 0.78), 1.1)
		if fi in [3, 5, 7, 9]:
			draw_circle(Vector2(gx, fret_y - fret_step * 0.48), 2.0, Color("#f2ebd8", 0.90))
		elif fi == 12:
			draw_circle(Vector2(gx - 4.5, fret_y - fret_step * 0.48), 1.7, Color("#f2ebd8", 0.90))
			draw_circle(Vector2(gx + 4.5, fret_y - fret_step * 0.48), 1.7, Color("#f2ebd8", 0.90))
		fret_step = maxf(6.8, fret_step * 0.945)
		fret_y += fret_step
		if fret_y >= neck_bot - 2.0:
			break

	# 7) 复古桃花心木琴头 + 6 颗黄铜卷弦旋钮（第 3 弦旋钮暖金脉冲高亮！）
	var head_poly := PackedVector2Array([
		Vector2(gx - 10.0, neck_top), Vector2(gx - 15.0, neck_top - 8.0),
		Vector2(gx - 14.0, 116.0), Vector2(gx, 113.0),
		Vector2(gx + 14.0, 116.0), Vector2(gx + 15.0, neck_top - 8.0),
		Vector2(gx + 10.0, neck_top),
	])
	draw_colored_polygon(head_poly, Color("#301b10"))
	draw_polyline(head_poly, Color("#170d08"), 1.3, true)
	# 琴头装饰金丝
	draw_line(Vector2(gx - 6.0, 119.0), Vector2(gx + 6.0, 119.0), Color("#d9b162", 0.72), 1.2)

	var peg_ys: Array = [140.0, 130.0, 120.5]
	var post_pts: Array = []
	for li: int in range(3):
		var py: float = float(peg_ys[li])
		var is_3rd_peg: bool = (li == 2) # 左上第 3 弦旋钮 (G 弦)
		if is_3rd_peg and cloth_lifted:
			var pulse: float = 0.55 + 0.45 * sin(_elapsed * 4.5)
			ArtKit.draw_soft_glow(self, Vector2(gx - 22.0, py), 15.0, ThemeKit.GOLD, 0.34 * pulse, 4)
		draw_line(Vector2(gx - 14.0, py), Vector2(gx - 21.0, py), Color("#99773d"), 2.2)
		draw_circle(Vector2(gx - 22.5, py), 4.0 if is_3rd_peg else 3.4, Color("#f2cc77") if is_3rd_peg else Color("#cfa457"))
		draw_arc(Vector2(gx - 22.5, py), 4.0 if is_3rd_peg else 3.4, 0.0, TAU, 12, Color("#4a3414"), 1.0)
		draw_circle(Vector2(gx - 6.5, py), 2.1, Color("#e3be71"))
		post_pts.append(Vector2(gx - 6.5, py))
	for ri: int in range(2, -1, -1):
		var py: float = float(peg_ys[ri])
		draw_line(Vector2(gx + 14.0, py), Vector2(gx + 21.0, py), Color("#99773d"), 2.2)
		draw_circle(Vector2(gx + 22.5, py), 3.4, Color("#cfa457"))
		draw_arc(Vector2(gx + 22.5, py), 3.4, 0.0, TAU, 12, Color("#4a3414"), 1.0)
		draw_circle(Vector2(gx + 6.5, py), 2.1, Color("#e3be71"))
		post_pts.append(Vector2(gx + 6.5, py))

	# 8) 6 根清晰琴弦（第 3 弦亮金 + 阻尼驻波余振与双影）
	var y_bridge: float = cy + 73.0
	for s: int in range(6):
		var sx_b: float = gx - 12.5 + float(s) * 5.0
		var sx_n: float = gx - 7.5 + float(s) * 3.0
		var is_3rd: bool = (s == 2)
		var is_neighbor: bool = (s == 1 or s == 3)
		var col: Color = ThemeKit.GOLD if is_3rd else Color("#dfd7c6", 0.62)
		var w: float = 2.3 if is_3rd else lerpf(1.35, 0.85, float(s) / 5.0)
		# 琴头弦轴引线
		draw_line(Vector2(sx_n, neck_top), post_pts[s] as Vector2, Color(col, 0.68), maxf(0.8, w * 0.75), true)
		if is_3rd and pluck_amp > 0.06 and cloth_lifted:
			var pts := PackedVector2Array()
			var ghost_pts := PackedVector2Array()
			for seg: int in range(25):
				var t: float = float(seg) / 24.0
				var sy: float = lerpf(neck_top, y_bridge, t)
				var sx_base: float = lerpf(sx_n, sx_b, t)
				var env: float = sin(t * PI)
				var harmonic: float = sin(wave_phase * 1.9 + 0.7) * sin(t * TAU) * 0.18
				var dx: float = (sin(wave_phase) * env + harmonic) * pluck_amp
				pts.append(Vector2(sx_base + dx, sy))
				ghost_pts.append(Vector2(sx_base - dx * 0.58, sy))
			draw_polyline(ghost_pts, Color(ThemeKit.GOLD, clampf(pluck_amp * 0.05, 0.0, 0.36)), 1.6, true)
			draw_polyline(pts, col, w, true)
		elif is_neighbor and pluck_amp > 1.0 and cloth_lifted:
			var sym_pts := PackedVector2Array()
			var sym_amp: float = pluck_amp * 0.15
			for seg_n: int in range(13):
				var tn: float = float(seg_n) / 12.0
				var syn: float = lerpf(neck_top, y_bridge, tn)
				var sx_base: float = lerpf(sx_n, sx_b, tn)
				var dxn: float = sin(wave_phase * 0.92 + float(s)) * sin(tn * PI) * sym_amp
				sym_pts.append(Vector2(sx_base + dxn, syn))
			draw_polyline(sym_pts, col, w, true)
		else:
			draw_line(Vector2(sx_n, neck_top), Vector2(sx_b, y_bridge), col, w, true)

	# 9) 陈守业留字便签（左下胶带贴在琴旁，绝不遮挡音孔与琴弦）
	if cloth_lifted:
		var slip := Rect2(84.0, 366.0, 124.0, 64.0)
		draw_rect(Rect2(slip.position + Vector2(3.0, 4.0), slip.size), Color(0.02, 0.02, 0.03, 0.38))
		ArtKit.draw_v_gradient(self, slip, Color("#f4e8cd"), Color("#e3d2b0"), 5)
		draw_rect(slip, Color("#8c7356"), false, 1.2)
		# 顶边半透明小胶带条
		draw_rect(Rect2(slip.get_center().x - 16.0, slip.position.y - 5.0, 32.0, 10.0), Color("#f5ebd2", 0.52))
		draw_string(hand_font, slip.position + Vector2(10.0, 24.0), "陈守业留字：", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ThemeKit.INK)
		draw_string(hand_font, slip.position + Vector2(10.0, 48.0), "弦换了，这副好。", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ThemeKit.RED)

	# 10) 灰白亚麻防尘布罩（未掀开时柔和垂挂琴身，掀开时顺滑向左侧滑落消散）
	if _cloth_slide < 0.99:
		var a: float = clampf(1.0 - _cloth_slide, 0.0, 1.0)
		var sx_off: float = -_cloth_slide * 116.0
		var cloth := PackedVector2Array([
			Vector2(gx - 38.0 + sx_off, 122.0),
			Vector2(gx + 38.0 + sx_off, 122.0),
			Vector2(gx + 66.0 + sx_off, 250.0),
			Vector2(gx + 88.0 + sx_off, 362.0),
			Vector2(gx + 80.0 + sx_off, 428.0),
			Vector2(gx - 80.0 + sx_off, 428.0),
			Vector2(gx - 88.0 + sx_off, 362.0),
			Vector2(gx - 66.0 + sx_off, 250.0),
		])
		draw_colored_polygon(cloth, Color("#c7beae", a))
		# 亚麻织纹与立体垂坠褶皱阴影
		for fi: int in range(5):
			var fx: float = gx - 54.0 + float(fi) * 27.0 + sx_off
			draw_line(Vector2(fx * 0.45 + (gx + sx_off) * 0.55, 134.0), Vector2(fx, 424.0), Color("#857b6b", 0.34 * a), 3.6, true)
			draw_line(Vector2(fx * 0.45 + (gx + sx_off) * 0.55 + 3.0, 134.0), Vector2(fx + 3.0, 424.0), Color("#ebe4d6", 0.36 * a), 1.6, true)
		var hy: float = 152.0
		while hy < 420.0:
			draw_line(Vector2(gx - 58.0 + sx_off, hy), Vector2(gx + 58.0 + sx_off, hy), Color("#9e9484", 0.14 * a), 1.0)
			hy += 18.0
		# 底边流苏锁边针脚
		var bx: float = gx - 74.0 + sx_off
		while bx < gx + 74.0 + sx_off:
			draw_line(Vector2(bx, 422.0), Vector2(bx + 7.0, 422.0), Color("#6e6454", 0.55 * a), 1.2)
			bx += 13.0
		draw_polyline(cloth, Color("#63594a", a), 1.8, true)
		draw_line(cloth[cloth.size() - 1], cloth[0], Color("#63594a", a), 1.8, true)

		if not cloth_lifted:
			var tag := Rect2(gx - 74.0, 270.0, 148.0, 32.0)
			draw_rect(tag, Color("#1a2225", 0.86))
			draw_rect(tag, ThemeKit.GOLD_DIM, false, 1.2)
			draw_string(font, tag.position + Vector2(0.0, 21.0), "盖着灰尘布的旧琴", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 14, ThemeKit.PAPER)


func _draw_memory_vignette(panel: Rect2) -> void:
	# 短记忆剧场框（暖棕日光排练室插画 + 二十岁陈守业怀抱旧琴）
	var m_rect := Rect2(panel.position + Vector2(18.0, 16.0), Vector2(398.0, 304.0))
	draw_rect(m_rect, Color("#12171a"))
	draw_rect(m_rect, ThemeKit.GOLD, false, 1.6)
	UiChrome.draw_corner_flourishes(self, m_rect, ThemeKit.GOLD, 8.0, 1.5)
	draw_string(font, m_rect.position + Vector2(18.0, 28.0), "记忆浮现 · 二十岁的陈守业", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ThemeKit.GOLD)

	var scene_r := Rect2(m_rect.position.x + 18.0, m_rect.position.y + 40.0, 362.0, 140.0)
	# 暖棕空屋背景与木地板
	ArtKit.draw_v_gradient(self, scene_r, Color("#4a3d2f"), Color("#292119"), 8)
	var fl_y: float = scene_r.end.y - 34.0
	ArtKit.draw_wood_planks(self, Rect2(scene_r.position.x, fl_y, scene_r.size.x, 34.0), Color("#594938"), 10.0, 0.18)

	# 左侧沐浴午后暖阳的多格老木窗
	var win_r := Rect2(scene_r.position.x + 18.0, scene_r.position.y + 10.0, 102.0, 96.0)
	draw_rect(win_r, Color("#2c2219"))
	var wg := win_r.grow(-4.0)
	ArtKit.draw_v_gradient(self, wg, Color("#f7e7be"), Color("#d6b274"), 6)
	draw_line(Vector2(wg.get_center().x, wg.position.y), Vector2(wg.get_center().x, wg.end.y), Color("#423325"), 2.8)
	draw_line(Vector2(wg.position.x, wg.get_center().y), Vector2(wg.end.x, wg.get_center().y), Color("#423325"), 2.6)
	draw_rect(Rect2(win_r.position.x - 4.0, win_r.end.y, win_r.size.x + 8.0, 5.0), Color("#6e5a44"))

	# 斜射暖金体积阳光与漂浮微尘
	var glow_wave: float = 0.15 + 0.04 * sin(memory_pulse * 2.4)
	draw_colored_polygon(PackedVector2Array([
		Vector2(win_r.end.x, win_r.position.y + 4.0),
		Vector2(scene_r.end.x - 24.0, scene_r.end.y),
		Vector2(scene_r.position.x + 116.0, scene_r.end.y),
		Vector2(win_r.end.x, win_r.end.y),
	]), Color("#f7dca0", glow_wave))
	for di: int in range(9):
		var dx: float = scene_r.position.x + 96.0 + fposmod(float(di) * 29.0 + sin(_elapsed + float(di)) * 7.0, 210.0)
		var dy: float = scene_r.position.y + 22.0 + fposmod(float(di) * 17.0 - _elapsed * 5.0, 104.0)
		draw_circle(Vector2(dx, dy), 1.4, Color("#fff2cc", 0.55))

	# 简朴木椅 + 暖棕单色二十岁陈守业坐姿调弦
	var yc_pos := Vector2(scene_r.position.x + 226.0, scene_r.end.y - 8.0)
	draw_rect(Rect2(yc_pos.x + 8.0, yc_pos.y - 54.0, 5.0, 56.0), Color("#382c21"))
	draw_rect(Rect2(yc_pos.x - 16.0, yc_pos.y - 24.0, 30.0, 6.0), Color("#594735"))
	ArtKit.draw_character(self, yc_pos, Color("#d9ccb2"), Color("#241e1a"), {
		"height": 112.0,
		"facing": -1,
		"emotion": "neutral",
		"squat": 0.22,
		"bend": 0.08,
		"bend_dir": -1.0,
		"skin": Color("#d6be9c"),
		"shirt": Color("#ece2cd"),
		"pants": Color("#38312a"),
		"shoe": Color("#211b17"),
	})

	# 怀中微缩木吉他与发光第三弦
	draw_set_transform(yc_pos + Vector2(-24.0, -40.0), -0.78, Vector2(0.32, 0.32))
	draw_colored_polygon(_dreadnought_poly(0.0, 0.0, 1.0, 1.0), Color("#a87849"))
	draw_circle(Vector2(0.0, 2.0), 22.0, Color("#1f140d"))
	draw_arc(Vector2(0.0, 2.0), 26.0, 0.0, TAU, 16, Color("#ebd2a0"), 3.0)
	draw_rect(Rect2(-10.0, -148.0, 20.0, 126.0), Color("#3b2316"))
	draw_line(Vector2(0.0, -146.0), Vector2(0.0, 72.0), ThemeKit.GOLD, 4.5)
	draw_set_transform(Vector2.ZERO)

	# 画框与胶片暗角
	draw_rect(scene_r, Color("#c9a362", 0.72), false, 1.4)

	# 底部说明文案（严格位于 scene_r 之下，零遮挡）
	draw_string(font, m_rect.position + Vector2(18.0, 206.0), "空屋窗口亮着下午的光。二十岁的陈守业抱着同一把琴，", HORIZONTAL_ALIGNMENT_LEFT, 360.0, 13, ThemeKit.PAPER)
	draw_string(font, m_rect.position + Vector2(18.0, 232.0), "把最常走音的第三根弦一遍遍拧到刚刚好，却终究没敢走出镇口。", HORIZONTAL_ALIGNMENT_LEFT, 360.0, 13, ThemeKit.PAPER)
	draw_string(font, m_rect.position + Vector2(18.0, 274.0), "材料④：调准第三弦并看见他年轻时的记忆（已登记）", HORIZONTAL_ALIGNMENT_LEFT, 362.0, 14, Color("#a3d19a"))


func _draw() -> void:
	var outer_card := Rect2(44.0, 22.0, 872.0, 554.0)
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.02, 0.03, 0.04, 0.90))
	draw_rect(Rect2(outer_card.position + Vector2(5.0, 7.0), outer_card.size), Color(0.01, 0.01, 0.02, 0.55))
	ArtKit.draw_v_gradient(self, outer_card, Color("#262e33"), Color("#1a2024"), 12)
	draw_rect(outer_card, ThemeKit.GOLD if tuned_done else ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(outer_card.grow(-5.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, outer_card, ThemeKit.GOLD, 12.0, 2.0)

	draw_string(font, Vector2(68.0, 56.0), "墙角旧吉他 · 第三弦调弦台", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ThemeKit.GOLD)
	draw_string(font, Vector2(68.0, 82.0), feedback, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeKit.PAPER)

	# 左侧博物级吉他台
	var stage := Rect2(74.0, 108.0, 356.0, 336.0)
	_draw_dreadnought_guitar(stage)
	draw_rect(stage, ThemeKit.GOLD_DIM, false, 1.4)

	# 右侧调音表盘 + 年轻回忆窗
	var panel := Rect2(452.0, 108.0, 434.0, 336.0)
	ArtKit.draw_v_gradient(self, panel, Color("#1b2327"), Color("#13191c"), 8)
	draw_rect(panel, ThemeKit.GOLD_DIM, false, 1.4)
	if not cloth_lifted:
		draw_string(font, panel.position + Vector2(0.0, 174.0), "掀开防尘布后，再校准第三弦音高。", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 15, ThemeKit.PAPER_DIM)
		return

	if showing_memory:
		_draw_memory_vignette(panel)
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

	# 复古黄铜模拟校音指针仪（弧顶 y=219，完全位于上方信息之下）
	var meter_center := Vector2(669.0, 318.0)
	draw_arc(meter_center, 102.0, PI, TAU, 36, Color("#2a3438"), 22.0)
	draw_arc(meter_center, 92.0, PI, TAU, 32, Color("#404d52"), 12.0)
	# 刻度线（-50 到 +50 每 10 音分一道黄铜刻痕）
	for ti: int in range(-5, 6):
		var ta: float = -PI * 0.5 + (float(ti) / 5.0) * (PI * 0.44)
		var d_v := Vector2.from_angle(ta)
		var r_in: float = 78.0 if ti == 0 else 83.0
		var r_out: float = 98.0
		draw_line(meter_center + d_v * r_in, meter_center + d_v * r_out, Color("#91cf8b") if ti == 0 else Color(ThemeKit.GOLD_DIM, 0.72), 2.0 if ti == 0 else 1.2, true)
	# 中心绿色准确带 (-4..+4 音分)
	draw_arc(meter_center, 92.0, -PI * 0.5 - 0.10, -PI * 0.5 + 0.10, 12, Color("#6fa676"), 14.0)
	draw_string(font, Vector2(544.0, 322.0), "-50", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)
	draw_string(font, Vector2(665.0, 244.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#91cf8b"))
	draw_string(font, Vector2(772.0, 322.0), "+50", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeKit.PAPER_DIM)
	var angle := -PI * 0.5 + clampf(cent_offset / 50.0, -1.0, 1.0) * (PI * 0.44)
	var needle_tip := meter_center + Vector2.from_angle(angle) * 78.0
	draw_line(meter_center + Vector2(2.0, 2.0), needle_tip + Vector2(2.0, 2.0), Color(0.0, 0.0, 0.0, 0.35), 3.6, true)
	draw_line(meter_center, needle_tip, ThemeKit.GOLD if in_zone else ThemeKit.RED, 3.4, true)
	draw_circle(meter_center, 9.5, Color("#8c6c38"))
	draw_circle(meter_center, 6.5, ThemeKit.GOLD)
	draw_circle(meter_center + Vector2(-2.0, -2.0), 2.0, Color("#fff4d2", 0.80))

	if in_zone and not tuned_done:
		draw_string(font, Vector2(panel.position.x, 386.0), "指针已稳入绿色准确带，保持不动即可触发记忆", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 13, Color("#a3d19a"))
	elif not in_zone:
		draw_string(font, Vector2(panel.position.x, 386.0), "向左（拧松）   ← 0 对准 →   向右（拧紧）", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 13, ThemeKit.PAPER_DIM)
