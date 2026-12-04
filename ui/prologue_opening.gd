extends Control

signal finished

const ThemeKit := preload("res://ui/theme.gd")
const UiChrome := preload("res://ui/ui_chrome.gd")

const PAGE_SOUND := preload("res://audio/prologue/page.wav")
const PEN_SIGN_SOUND := preload("res://audio/prologue/pen_sign.wav")
const LATCH_SOUND := preload("res://audio/prologue/latch.wav")
const HINGE_SOUND := preload("res://audio/prologue/hinge.wav")
const APPLAUSE_SOUND := preload("res://audio/prologue/applause.wav")
const DOOR_CLOSE_SOUND := preload("res://audio/prologue/door_close.wav")
const TICK_SOUND := preload("res://audio/prologue/tick.wav")
const PHONE_PING_SOUND := preload("res://audio/prologue/phone_ping.wav")
const ZIPPER_SOUND := preload("res://audio/prologue/zipper.wav")

const SCREEN := Rect2(0.0, 0.0, 960.0, 600.0)
const VIEW := Rect2(0.0, 0.0, 960.0, 440.0)
const STAGE := Rect2(14.0, 58.0, 932.0, 374.0)
const SFX_POOL_SIZE := 4

const BEATS := [
	["办公室", "领导", "成功转正。把这份合同签了，你就是正式员工了。"],
	["门外的工位", "众人", "恭喜恭喜"],
	["地铁", "旁白", "这座城市原本不叫狼城，但在这里生活的人，都叫它狼城"],
	["出租屋", "旁白", "月租占了工资的三分之一，白天进屋也得开灯"],
	["出租屋 · 夜", "旁白", "脑子里挤满了东西，又好像什么都没有"],
	["第二天早上", "旁白", "国庆有七天假。我原本不打算回去。可昨晚连躺在床上都觉得像在等下一条消息，就想回镇上看看妈，也看看那条老街。"],
	["出租屋门口", "旁白", "回家"],
	["回乡的大巴", "主角", "我回来了"],
]

const SIGNATURE_STROKE: Array[Vector2] = [
	Vector2(544.0, 356.0),
	Vector2(549.0, 344.0),
	Vector2(554.0, 353.0),
	Vector2(560.0, 342.0),
	Vector2(564.0, 354.0),
	Vector2(571.0, 345.0),
	Vector2(576.0, 355.0),
	Vector2(583.0, 341.0),
	Vector2(588.0, 353.0),
	Vector2(597.0, 347.0),
	Vector2(607.0, 350.0),
]

var beat_index: int = 0
var pack_started_at := -1.0
var signed_contract: bool = false
var finished_once: bool = false
var elapsed: float = 0.0
var sign_elapsed: float = 0.0
var shown_characters: float = 0.0
var scene_cover: float = 0.0
var city_x: float = 0.0

var body: Label
var name_tag: Label
var continue_button: Button
var skip_button: Button
var transport_audio: AudioStreamPlayer
var action_audio: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var transport_loop: AudioStreamWAV
var transition_cover: ColorRect
var last_drawn_tags: Array[Dictionary] = []
var _fired_cues: Dictionary = {}


func _ready() -> void:
	size = SCREEN.size
	custom_minimum_size = SCREEN.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	TurnState.set_flag("procedural_mode", true)

	transport_audio = AudioStreamPlayer.new()
	add_child(transport_audio)
	for _idx in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		sfx_pool.append(player)
	action_audio = sfx_pool[0]
	transport_loop = _create_vehicle_sound()

	name_tag = ThemeKit.make_label("", 18, ThemeKit.GOLD)
	name_tag.position = Vector2(42.0, 450.0)
	add_child(name_tag)

	body = ThemeKit.make_label("", 21, ThemeKit.PAPER, 668.0)
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.position = Vector2(42.0, 482.0)
	body.custom_minimum_size = Vector2(668.0, 108.0)
	body.size = Vector2(668.0, 108.0)
	body.add_theme_constant_override("line_spacing", 4)
	add_child(body)

	continue_button = ThemeKit.make_button("", 17, 182.0, 42.0)
	continue_button.position = Vector2(734.0, 526.0)
	continue_button.pressed.connect(_advance)
	add_child(continue_button)

	skip_button = ThemeKit.make_button("跳过开场  Esc", 13, 121.0, 36.0)
	skip_button.position = Vector2(813.0, 19.0)
	skip_button.pressed.connect(_finish)
	add_child(skip_button)

	transition_cover = ColorRect.new()
	transition_cover.color = Color.BLACK
	transition_cover.size = SCREEN.size
	transition_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(transition_cover)

	_begin_beat()


func _begin_beat() -> void:
	elapsed = 0.0
	sign_elapsed = 0.0
	shown_characters = 0.0
	_fired_cues.clear()
	scene_cover = 0.36 if beat_index in [2, 5, 7] else 0.0
	transition_cover.color.a = scene_cover

	body.text = str(BEATS[beat_index][2])
	body.visible_characters = 0
	name_tag.text = str(BEATS[beat_index][1])
	_refresh_advance_label()

	transport_audio.stop()
	for player in sfx_pool:
		player.stop()

	match beat_index:
		0:
			_sound(PAGE_SOUND, -10.0, 1.0)
		1:
			_sound(HINGE_SOUND, -10.0, 0.96)
			_sound(APPLAUSE_SOUND, -8.0, 1.0)
		2:
			_sound(DOOR_CLOSE_SOUND, -11.0, 0.96)
			_start_transport(-18.0, 1.0)
		7:
			_start_transport(-22.0, 0.72)

	queue_redraw()


func _start_transport(volume_db: float, pitch_scale: float) -> void:
	transport_audio.stream = transport_loop
	transport_audio.volume_db = volume_db
	transport_audio.pitch_scale = pitch_scale
	transport_audio.play()


func _refresh_advance_label() -> void:
	if beat_index == 6 and pack_started_at < 0:
		continue_button.text = "E  收拾背包"
		return
	continue_button.text = "E  签字" if beat_index == 0 and not signed_contract else "空格  继续"


func _cue(cue_id: String, at_time: float, clip: AudioStream, volume: float, pitch: float) -> void:
	if elapsed >= at_time and not _fired_cues.has(cue_id):
		_fired_cues[cue_id] = true
		_sound(clip, volume, pitch)


func _process(delta: float) -> void:
	elapsed += delta
	shown_characters += delta * 42.0
	if body.visible_characters >= 0:
		body.visible_characters = mini(int(shown_characters), body.text.length())

	if not finished_once:
		scene_cover = move_toward(scene_cover, 0.0, delta * 2.6)
		transition_cover.color.a = scene_cover

	match beat_index:
		0:
			if signed_contract:
				sign_elapsed += delta
				if sign_elapsed >= 0.50 and not _fired_cues.has("stamp"):
					_fired_cues["stamp"] = true
					_sound(LATCH_SOUND, -9.0, 1.08)
		3:
			_cue("light_switch", 0.25, TICK_SOUND, -7.0, 1.0)
		4:
			_cue("ping_1", 0.35, PHONE_PING_SOUND, -9.0, 1.0)
			_cue("ping_2", 1.05, PHONE_PING_SOUND, -9.0, 1.06)
			_cue("ping_3", 1.75, PHONE_PING_SOUND, -10.0, 0.96)
		5:
			_cue("morning_wake", 0.45, PHONE_PING_SOUND, -19.0, 1.25)
		6:
			if pack_started_at < 0:
				queue_redraw()
				return
			_cue("pack_zip", pack_started_at + 0.55, ZIPPER_SOUND, -7.0, 1.0)
			_cue("pack_door", pack_started_at + 1.15, DOOR_CLOSE_SOUND, -7.0, 0.95)

	city_x += delta * (138.0 if beat_index == 2 else 74.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if finished_once or not is_visible_in_tree() or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed:
		return
	if key_event.physical_keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		if key_event.echo:
			return
		if key_event.physical_keycode == KEY_ESCAPE:
			_finish()
		else:
			_advance()


func _advance() -> void:
	if finished_once:
		return
	if beat_index == 6 and pack_started_at < 0:
		pack_started_at = elapsed
		body.visible_characters = -1
		_refresh_advance_label()
		return
	if beat_index == 0 and not signed_contract:
		signed_contract = true
		sign_elapsed = 0.0
		body.visible_characters = -1
		_sound(PEN_SIGN_SOUND, -7.0, 1.0)
		_refresh_advance_label()
		queue_redraw()
		return
	if body.visible_characters >= 0 and body.visible_characters < body.text.length():
		body.visible_characters = -1
		return
	if beat_index == BEATS.size() - 1:
		_finish()
		return
	beat_index += 1
	_begin_beat()


func _finish() -> void:
	if finished_once:
		return
	finished_once = true
	transport_audio.stop()
	for player in sfx_pool:
		player.stop()
	continue_button.disabled = true
	skip_button.disabled = true
	var ending := create_tween()
	ending.tween_property(transition_cover, "color:a", 1.0, 0.28)
	await ending.finished
	hide()
	finished.emit()


func _sound(clip: AudioStream, volume: float, pitch: float) -> void:
	var target: AudioStreamPlayer = sfx_pool[0]
	for player in sfx_pool:
		if not player.playing:
			target = player
			break
	target.stream = clip
	target.volume_db = volume
	target.pitch_scale = pitch
	target.play()


func _create_vehicle_sound() -> AudioStreamWAV:
	var result := AudioStreamWAV.new()
	var samples := PackedByteArray()
	var noise := RandomNumberGenerator.new()
	noise.seed = 624
	var filtered := 0.0
	for sample in 16000:
		var t := float(sample) / 8000.0
		filtered = lerpf(filtered, noise.randf_range(-1.0, 1.0), 0.13)
		var roll := sin(t * TAU * 44.0) * 0.18 + filtered * 0.64
		samples.append(int(roll * 104.0) & 255)
	result.format = AudioStreamWAV.FORMAT_8_BITS
	result.mix_rate = 8000
	result.data = samples
	result.loop_mode = AudioStreamWAV.LOOP_FORWARD
	result.loop_end = samples.size()
	return result


func _caption(at: Vector2, value: String, points: int, ink: Color = ThemeKit.PAPER) -> void:
	draw_string(ThemeKit.font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _tag(
	anchor: Vector2,
	text: String,
	accent: Color = ThemeKit.GOLD,
	align_x: float = 0.5,
	font_size: int = 12,
	pointer_to: Variant = null,
	alpha: float = 1.0
) -> Rect2:
	if alpha <= 0.02:
		return Rect2()
	var font := ThemeKit.font()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pad_x := 8.0
	var pill_w := text_size.x + pad_x * 2.0 + 3.0
	var pill_h := float(font_size) + 9.0
	var x := clampf(anchor.x - pill_w * align_x, STAGE.position.x, STAGE.end.x - pill_w)
	var y := clampf(anchor.y - pill_h * 0.5, STAGE.position.y, STAGE.end.y - pill_h)
	var rect := Rect2(x, y, pill_w, pill_h)

	if pointer_to is Vector2:
		var target := pointer_to as Vector2
		var start := Vector2(clampf(target.x, rect.position.x + 6.0, rect.end.x - 6.0), rect.end.y if target.y > rect.end.y else rect.position.y)
		if target.y >= rect.position.y and target.y <= rect.end.y:
			start = Vector2(rect.end.x if target.x > rect.end.x else rect.position.x, rect.get_center().y)
		draw_line(start, target, Color(accent, 0.70 * alpha), 1.3, true)
		draw_circle(target, 2.8, Color(accent, 0.90 * alpha))

	draw_rect(Rect2(rect.position + Vector2(1.0, 2.0), rect.size), Color(0.02, 0.03, 0.04, 0.58 * alpha))
	draw_rect(rect, Color(0.05, 0.07, 0.09, 0.90 * alpha))
	draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), Color(accent, 0.95 * alpha))
	draw_rect(rect, Color(accent, 0.72 * alpha), false, 1.0)
	draw_string(
		font,
		Vector2(rect.position.x + pad_x + 2.0, rect.position.y + float(font_size) + 2.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color(ThemeKit.PAPER, alpha)
	)
	last_drawn_tags.append({"text": text, "rect": rect})
	return rect


func _draw_character(
	foot: Vector2,
	height: float,
	coat: Color,
	hair: Color,
	opts: Dictionary = {}
) -> void:
	var skin: Color = Color(opts.get("skin", Color("#d3b597")))
	var alpha: float = float(opts.get("alpha", 1.0))
	var shoulder_w: float = height * float(opts.get("width_ratio", 0.36))
	var torso_h: float = height * 0.56
	var head_r: float = height * 0.12
	var torso_bob: float = float(opts.get("torso_bob", 0.0))
	var head_bob: float = float(opts.get("head_bob", 0.0))
	var head_center: Vector2 = foot - Vector2(0.0, height * 0.74) + Vector2(0.0, head_bob)
	var neck_top: Vector2 = head_center + Vector2(0.0, head_r * 0.65)
	var torso_top: float = foot.y - torso_h + torso_bob

	if bool(opts.get("shadow", false)):
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.30))
		draw_circle(Vector2.ZERO, shoulder_w * 0.65, Color(0.04, 0.05, 0.07, 0.42 * alpha))
		draw_set_transform(Vector2.ZERO)

	var body_poly := PackedVector2Array([
		Vector2(foot.x - shoulder_w * 0.52, foot.y),
		Vector2(foot.x - shoulder_w * 0.48, torso_top + height * 0.06),
		Vector2(foot.x - shoulder_w * 0.22, torso_top),
		Vector2(foot.x + shoulder_w * 0.22, torso_top),
		Vector2(foot.x + shoulder_w * 0.48, torso_top + height * 0.06),
		Vector2(foot.x + shoulder_w * 0.52, foot.y),
	])
	draw_colored_polygon(body_poly, Color(coat, alpha))
	draw_polyline(body_poly, Color(coat.darkened(0.25), 0.75 * alpha), 1.2, true)

	# Collar & optional tie
	if bool(opts.get("collar", true)):
		var collar_pts := PackedVector2Array([
			Vector2(foot.x - shoulder_w * 0.17, torso_top),
			Vector2(foot.x, torso_top + height * 0.09),
			Vector2(foot.x + shoulder_w * 0.17, torso_top),
		])
		draw_colored_polygon(collar_pts, Color(ThemeKit.PAPER_DIM, 0.88 * alpha))
	if opts.has("tie"):
		var tie_col := Color(opts["tie"])
		var tie_pts := PackedVector2Array([
			Vector2(foot.x - 2.5, torso_top + height * 0.04),
			Vector2(foot.x + 2.5, torso_top + height * 0.04),
			Vector2(foot.x + 3.5, torso_top + height * 0.24),
			Vector2(foot.x, torso_top + height * 0.28),
			Vector2(foot.x - 3.5, torso_top + height * 0.24),
		])
		draw_colored_polygon(tie_pts, Color(tie_col, alpha))

	# Neck (natural proportion)
	draw_rect(Rect2(foot.x - head_r * 0.42, neck_top.y, head_r * 0.84, torso_top - neck_top.y + 4.0), Color(skin, alpha))

	# Clapping or gesturing arms
	if bool(opts.get("clapping", false)):
		var phase := float(opts.get("clap_phase", 0.0))
		var clap_gap := absf(sin(elapsed * 11.5 + phase)) * height * 0.09 + 2.0
		var hand_y := torso_top + height * 0.21
		draw_line(
			Vector2(foot.x - shoulder_w * 0.44, torso_top + height * 0.09),
			Vector2(foot.x - clap_gap, hand_y),
			Color(coat.lightened(0.1), alpha),
			maxf(4.0, height * 0.065),
			true
		)
		draw_line(
			Vector2(foot.x + shoulder_w * 0.44, torso_top + height * 0.09),
			Vector2(foot.x + clap_gap, hand_y),
			Color(coat.lightened(0.1), alpha),
			maxf(4.0, height * 0.065),
			true
		)
		draw_circle(Vector2(foot.x - clap_gap, hand_y), height * 0.036, Color(skin, alpha))
		draw_circle(Vector2(foot.x + clap_gap, hand_y), height * 0.036, Color(skin, alpha))
		if clap_gap < height * 0.042:
			for spark_dir in [-1.0, 1.0]:
				draw_line(
					Vector2(foot.x + spark_dir * 7.0, hand_y - 10.0),
					Vector2(foot.x + spark_dir * 13.0, hand_y - 16.0),
					Color(ThemeKit.GOLD, 0.65 * alpha),
					1.3,
					true
				)
	elif opts.get("reach_to") is Vector2:
		var reach_target: Vector2 = opts["reach_to"]
		var reach_side: float = float(opts.get("reach_side", 1.0))
		var shoulder_pt := Vector2(foot.x + shoulder_w * 0.42 * reach_side, torso_top + height * 0.11)
		var max_reach: float = height * float(opts.get("max_reach_ratio", 0.42))
		if reach_target.distance_to(shoulder_pt) > max_reach:
			reach_target = shoulder_pt + (reach_target - shoulder_pt).normalized() * max_reach
		if opts.get("elbow") is Vector2:
			var elbow_pt: Vector2 = opts["elbow"]
			if elbow_pt.distance_to(shoulder_pt) > max_reach * 0.62:
				elbow_pt = shoulder_pt + (elbow_pt - shoulder_pt).normalized() * (max_reach * 0.62)
			draw_polyline(
				PackedVector2Array([shoulder_pt, elbow_pt, reach_target]),
				Color(coat.lightened(0.12), alpha),
				maxf(5.0, height * 0.068),
				true
			)
		else:
			draw_line(
				shoulder_pt,
				reach_target,
				Color(coat.lightened(0.12), alpha),
				maxf(5.0, height * 0.068),
				true
			)
		draw_circle(reach_target, height * 0.036, Color(skin, alpha))

	# Head + varied Hair silhouettes
	var back_view := bool(opts.get("back_view", false))
	var hair_style := int(opts.get("hair_style", 0))
	if not back_view and hair_style == 2:
		# Bob / medium hair behind face
		draw_rect(Rect2(head_center.x - head_r * 1.10, head_center.y - head_r * 0.3, head_r * 2.20, head_r * 1.55), Color(hair, alpha))
	elif not back_view and hair_style == 3:
		# Low bun at side
		draw_circle(head_center + Vector2(head_r * 0.85, head_r * 0.25), head_r * 0.48, Color(hair, alpha))

	draw_circle(head_center + Vector2(-head_r * 0.96, head_r * 0.10), head_r * 0.22, Color(skin.darkened(0.06), alpha))
	draw_circle(head_center + Vector2(head_r * 0.96, head_r * 0.10), head_r * 0.22, Color(skin.darkened(0.06), alpha))
	draw_circle(head_center, head_r, Color(skin, alpha))
	draw_arc(head_center, head_r, 0.0, TAU, 22, Color(ThemeKit.INK, 0.72 * alpha), 1.3, true)
	if back_view:
		draw_circle(head_center + Vector2(0.0, -head_r * 0.08), head_r * 1.04, Color(hair, alpha))
		draw_rect(Rect2(head_center.x - head_r * 0.78, head_center.y - head_r * 0.1, head_r * 1.56, head_r * 0.88), Color(hair, alpha))
		draw_arc(head_center + Vector2(0.0, -head_r * 0.22), head_r * 0.72, PI * 1.15, PI * 1.85, 10, Color(hair.lightened(0.24), 0.36 * alpha), 2.0, true)
	else:
		var tilt := float(opts.get("head_tilt", 0.0))
		# 腮红 + 有神高光眼 + 眉毛 + 鼻唇线条（与主世界统一手绘插画风）
		draw_circle(head_center + Vector2(-head_r * 0.50 + tilt, head_r * 0.28), head_r * 0.19, Color(0.86, 0.52, 0.46, 0.24 * alpha))
		draw_circle(head_center + Vector2(head_r * 0.50 + tilt, head_r * 0.28), head_r * 0.19, Color(0.86, 0.52, 0.46, 0.24 * alpha))
		for sgn in [-1.0, 1.0]:
			var ep := head_center + Vector2(sgn * head_r * 0.34 + tilt, 0.5)
			draw_circle(ep, maxf(1.8, head_r * 0.15), Color(0.16, 0.13, 0.13, 0.92 * alpha))
			draw_circle(ep + Vector2(-0.6, -0.7), maxf(0.65, head_r * 0.055), Color(1.0, 0.99, 0.96, 0.88 * alpha))
			draw_line(ep + Vector2(-head_r * 0.19, -head_r * 0.14), ep + Vector2(head_r * 0.19, -head_r * 0.14), Color(ThemeKit.INK, 0.82 * alpha), 1.3, true)
			draw_line(ep + Vector2(-head_r * 0.18, -head_r * 0.34), ep + Vector2(head_r * 0.18, -head_r * 0.34), Color(hair.darkened(0.15), 0.78 * alpha), 1.2, true)
		draw_line(head_center + Vector2(tilt, head_r * 0.16), head_center + Vector2(tilt + 0.8, head_r * 0.30), Color(skin.darkened(0.22), 0.65 * alpha), 1.1, true)
		draw_line(head_center + Vector2(-head_r * 0.16 + tilt, head_r * 0.48), head_center + Vector2(head_r * 0.16 + tilt, head_r * 0.48), Color(0.55, 0.32, 0.30, 0.72 * alpha), 1.2, true)
		# 立体层次发冠与刘海分束
		var h_crown := PackedVector2Array([
			head_center + Vector2(-head_r * 1.06, -head_r * 0.08),
			head_center + Vector2(-head_r * 0.92, -head_r * 0.88),
			head_center + Vector2(-head_r * 0.25, -head_r * 1.14),
			head_center + Vector2(head_r * 0.35, -head_r * 1.12),
			head_center + Vector2(head_r * 0.92, -head_r * 0.86),
			head_center + Vector2(head_r * 1.06, -head_r * 0.06),
			head_center + Vector2(head_r * 0.78, -head_r * 0.32),
			head_center + Vector2(head_r * 0.28 + tilt * 0.5, -head_r * 0.62),
			head_center + Vector2(tilt * 0.5, -head_r * 0.28),
			head_center + Vector2(-head_r * 0.32 + tilt * 0.5, -head_r * 0.60),
			head_center + Vector2(-head_r * 0.78, -head_r * 0.30),
		])
		draw_colored_polygon(h_crown, Color(hair, alpha))
		draw_arc(head_center + Vector2(0.0, -head_r * 0.32), head_r * 0.78, PI * 1.16, PI * 1.84, 12, Color(hair.lightened(0.28), 0.38 * alpha), 2.0, true)
		draw_polyline(h_crown, Color(ThemeKit.INK, 0.75 * alpha), 1.2, true)


func _draw() -> void:
	last_drawn_tags.clear()
	draw_rect(SCREEN, Color("#141d23"))
	match beat_index:
		0: _draw_office_sign()
		1: _draw_office_bullpen()
		2: _draw_subway()
		3: _draw_rental_day()
		4: _draw_rental_night()
		5: _draw_rental_morning()
		6: _draw_rental_pack_leave()
		7: _draw_bus()

	# Stage decorative frame & corner flourishes
	draw_rect(STAGE, Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, STAGE, Color(ThemeKit.GOLD, 0.78), 11.0, 1.7)

	# Top bar
	draw_rect(Rect2(0.0, 0.0, 960.0, 52.0), Color(0.04, 0.06, 0.07, 0.88))
	draw_line(Vector2(0.0, 52.0), Vector2(960.0, 52.0), Color("#74614b", 0.55), 1.0)
	_caption(Vector2(35.0, 34.0), "序章  /  " + str(BEATS[beat_index][0]), 18)

	# Beat progress pips on header (active beat glows as a gold diamond)
	for i in BEATS.size():
		var px: float = 720.0 + float(i) * 10.0
		var pt := Vector2(px, 27.0)
		var active: bool = i == beat_index
		var past: bool = i < beat_index
		if active:
			var pulse: float = 0.5 + 0.5 * sin(elapsed * 4.2)
			draw_circle(pt, 6.4 + pulse * 1.5, Color(ThemeKit.GOLD, 0.24 + 0.12 * pulse))
			UiChrome.draw_diamond(self, pt, 4.1 + pulse * 0.45, ThemeKit.GOLD.lerp(Color("#f7dca8"), pulse))
		elif past:
			UiChrome.draw_diamond(self, pt, 2.5, Color(ThemeKit.GOLD_DIM, 0.76))
		else:
			draw_circle(pt, 2.0, Color("#3c484f"))

	# Bottom narrative plaque & corner flourishes
	draw_rect(Rect2(0.0, 440.0, 960.0, 160.0), Color("#141d23"))
	var lower_plaque := Rect2(24.0, 444.0, 912.0, 144.0)
	draw_rect(lower_plaque, Color(0.06, 0.09, 0.11, 0.68))
	draw_rect(lower_plaque, Color("#74614b", 0.45), false, 1.0)
	draw_line(Vector2(42.0, 476.0), Vector2(710.0, 476.0), Color("#74614b", 0.28), 1.0)
	UiChrome.draw_corner_flourishes(self, lower_plaque, Color(ThemeKit.GOLD, 0.80), 10.0, 1.7)


func _draw_office_sign() -> void:
	# Back wall + cool corporate gradient
	draw_rect(VIEW, Color("#202a31"))
	draw_rect(Rect2(0.0, 52.0, 960.0, 165.0), Color("#26333c"))

	# Ceiling fluorescent panels + downward cones
	for lx in [210.0, 520.0, 790.0]:
		draw_rect(Rect2(lx - 58.0, 56.0, 116.0, 8.0), Color("#b9d4d9", 0.85))
		draw_colored_polygon(PackedVector2Array([
			Vector2(lx - 58.0, 64.0),
			Vector2(lx + 58.0, 64.0),
			Vector2(lx + 110.0, 280.0),
			Vector2(lx - 110.0, 280.0),
		]), Color(0.75, 0.86, 0.89, 0.04))

	# Left glass partition + silhouettes outside
	var glass := Rect2(44.0, 72.0, 290.0, 212.0)
	draw_rect(glass, Color("#2f414b"))
	for gx in [100.0, 168.0, 236.0]:
		draw_rect(Rect2(gx, 145.0, 44.0, 32.0), Color("#1e2b33", 0.75))
		draw_circle(Vector2(gx + 22.0, 128.0), 9.0, Color("#223039", 0.75))
	for mullion_x in [44.0, 140.0, 237.0, 334.0]:
		draw_line(Vector2(mullion_x, 72.0), Vector2(mullion_x, 284.0), Color("#56666e"), 3.0)
	draw_rect(glass, Color("#56666e"), false, 3.0)
	draw_line(Vector2(62.0, 92.0), Vector2(126.0, 210.0), Color(0.76, 0.88, 0.92, 0.14), 5.0)
	draw_line(Vector2(178.0, 88.0), Vector2(238.0, 198.0), Color(0.76, 0.88, 0.92, 0.11), 4.0)

	# Filing cabinet + potted plant on right
	draw_rect(Rect2(764.0, 108.0, 128.0, 178.0), Color("#303b42"))
	draw_rect(Rect2(764.0, 108.0, 128.0, 178.0), Color("#4c5961"), false, 2.0)
	for row_y in [120.0, 176.0, 232.0]:
		draw_rect(Rect2(774.0, row_y, 108.0, 44.0), Color("#252f36"))
		draw_rect(Rect2(814.0, row_y + 18.0, 28.0, 5.0), Color("#808e94"))
	# Small desk plant
	draw_rect(Rect2(716.0, 230.0, 26.0, 24.0), Color("#7d614b"))
	draw_circle(Vector2(729.0, 222.0), 14.0, Color("#3f5e4d"))
	draw_circle(Vector2(721.0, 214.0), 9.0, Color("#4c705b"))

	# Manager across desk
	_draw_character(Vector2(598.0, 274.0), 156.0, Color("#2c373d"), Color("#262425"), {
		"collar": true,
		"tie": Color("#7d403c"),
		"reach_to": Vector2(534.0, 294.0),
	})

	# Office Desk
	var desk := Rect2(315.0, 268.0, 445.0, 172.0)
	draw_rect(desk, Color("#564539"))
	draw_rect(Rect2(315.0, 268.0, 445.0, 14.0), Color("#6d594a"))
	draw_rect(desk, Color("#3a2e25"), false, 2.0)

	# Contract pages on desk
	var back_page := Rect2(442.0, 282.0, 184.0, 124.0)
	draw_rect(Rect2(447.0, 287.0, 184.0, 124.0), Color("#c2b398"))
	draw_rect(back_page, Color("#ebe1cc"))
	draw_rect(back_page, Color("#968871"), false, 1.5)
	_caption(Vector2(495.0, 312.0), "劳动合同", 18, ThemeKit.INK)
	for clause_y in [322.0, 330.0, 338.0]:
		draw_line(Vector2(462.0, clause_y), Vector2(604.0, clause_y), Color("#8d8372"), 1.3)
	_caption(Vector2(462.0, 358.0), "乙方签字：", 11, Color("#49443d"))
	draw_line(Vector2(538.0, 360.0), Vector2(614.0, 360.0), Color("#7a6f5e"), 1.4)

	# Signature stroke animation + fountain pen + red stamp
	if signed_contract:
		var sign_progress := clampf(sign_elapsed / 0.48, 0.0, 1.0)
		var stroke_pts := PackedVector2Array()
		var total_segs := SIGNATURE_STROKE.size() - 1
		var exact_seg := sign_progress * float(total_segs)
		var full_segs := int(exact_seg)
		for idx in mini(full_segs + 1, SIGNATURE_STROKE.size()):
			stroke_pts.append(SIGNATURE_STROKE[idx])
		var pen_tip: Vector2 = SIGNATURE_STROKE[mini(full_segs, total_segs)]
		if full_segs < total_segs:
			var frac := exact_seg - float(full_segs)
			pen_tip = SIGNATURE_STROKE[full_segs].lerp(SIGNATURE_STROKE[full_segs + 1], frac)
			stroke_pts.append(pen_tip)
		if stroke_pts.size() >= 2:
			draw_polyline(stroke_pts, ThemeKit.INK, 2.2, true)
		if sign_progress < 1.0:
			draw_line(pen_tip, pen_tip + Vector2(18.0, -32.0), Color("#1d262b"), 4.2, true)
			draw_circle(pen_tip, 2.4, ThemeKit.GOLD)
		else:
			# Pen set down cleanly beside page
			draw_line(Vector2(634.0, 364.0), Vector2(656.0, 330.0), Color("#1d262b"), 4.0, true)
			draw_line(Vector2(634.0, 364.0), Vector2(638.0, 358.0), ThemeKit.GOLD, 2.5, true)

		# Red "已转正" stamp lands at 0.50s
		if sign_elapsed >= 0.48:
			var stamp_t := clampf((sign_elapsed - 0.48) / 0.14, 0.0, 1.0)
			var stamp_scale := lerpf(1.42, 1.0, stamp_t)
			var stamp_center := Vector2(588.0, 385.0)
			var ring_t: float = clampf((sign_elapsed - 0.48) / 0.26, 0.0, 1.0)
			if ring_t < 1.0:
				var ring_ease: float = UiChrome.ease_out_cubic(ring_t)
				var ring_r: float = lerpf(18.0, 56.0, ring_ease)
				var ring_a: float = (1.0 - ring_t) * 0.78
				var ring_col: Color = Color("#c84d40").lerp(ThemeKit.GOLD, ring_t * 0.6)
				draw_arc(stamp_center, ring_r, 0.0, TAU, 32, Color(ring_col, ring_a), 2.2)
				draw_arc(stamp_center, ring_r * 0.74, 0.0, TAU, 24, Color(ThemeKit.GOLD, ring_a * 0.52), 1.3)
			var stamp_rect := Rect2(stamp_center - Vector2(30.0, 13.0) * stamp_scale, Vector2(60.0, 26.0) * stamp_scale)
			draw_rect(stamp_rect, Color(0.72, 0.24, 0.20, 0.16 * stamp_t))
			draw_rect(stamp_rect, Color("#b84035", 0.92 * stamp_t), false, 2.0)
			if stamp_t > 0.3:
				_caption(stamp_center + Vector2(-21.0, 5.0), "已转正", 14, Color("#b84035", stamp_t))
	else:
		# Resting pen + gentle E prompt pulse
		var pulse := 0.55 + 0.45 * sin(elapsed * 4.5)
		draw_circle(Vector2(638.0, 350.0), 12.0 + pulse * 4.0, Color(ThemeKit.GOLD, 0.14 * pulse))
		draw_line(Vector2(630.0, 360.0), Vector2(652.0, 326.0), Color("#1d262b"), 4.2, true)
		draw_line(Vector2(630.0, 360.0), Vector2(635.0, 352.0), ThemeKit.GOLD, 2.5, true)

	# Protagonist seated close to desk edge with natural forearm pose
	_draw_character(Vector2(342.0, 442.0), 178.0, Color("#5f564e"), Color("#232224"), {
		"back_view": true,
		"collar": false,
		"elbow": Vector2(382.0, 354.0),
		"reach_to": Vector2(414.0, 336.0),
	})

	if not signed_contract:
		# Subtle non-intrusive interactive cue beside pen
		draw_circle(Vector2(638.0, 350.0), 6.0, Color(ThemeKit.GOLD, 0.25))


func _draw_office_bullpen() -> void:
	# Open office floor & back wall
	draw_rect(VIEW, Color("#1f282e"))
	draw_rect(Rect2(0.0, 260.0, 960.0, 180.0), Color("#28333a"))
	for fx in range(80, 960, 120):
		draw_line(Vector2(float(fx), 260.0), Vector2(float(fx) + (float(fx) - 480.0) * 0.45, 440.0), Color("#334048", 0.55), 1.0)

	# Overhead light troughs
	for lx in [260.0, 580.0, 840.0]:
		draw_rect(Rect2(lx - 70.0, 56.0, 140.0, 8.0), Color("#bdd3d8", 0.72))

	# Frosted door on left (just exited)
	draw_rect(Rect2(42.0, 78.0, 92.0, 286.0), Color("#151c20"))
	var door_pts := PackedVector2Array([
		Vector2(42.0, 78.0),
		Vector2(114.0, 94.0),
		Vector2(114.0, 352.0),
		Vector2(42.0, 364.0),
	])
	draw_colored_polygon(door_pts, Color("#3a4d57"))
	draw_polyline(door_pts, Color("#6b7f87"), 2.0, true)
	draw_circle(Vector2(102.0, 224.0), 4.0, ThemeKit.GOLD)

	# Background cubicles row
	for cx in [195.0, 345.0, 745.0]:
		draw_rect(Rect2(cx, 175.0, 125.0, 105.0), Color("#323f46"))
		draw_rect(Rect2(cx, 175.0, 125.0, 8.0), Color("#58676e"))
		draw_rect(Rect2(cx + 28.0, 194.0, 58.0, 38.0), Color("#192227"))
		draw_rect(Rect2(cx + 32.0, 198.0, 50.0, 30.0), Color("#4f686e"))

	# Spotlighted Protagonist Workstation ("我的工位")
	var desk_box := Rect2(476.0, 184.0, 232.0, 176.0)
	draw_rect(Rect2(476.0, 184.0, 232.0, 96.0), Color("#3a4952"))
	draw_rect(Rect2(476.0, 184.0, 232.0, 8.0), Color("#6d7e85"))
	# Sticky notes on partition
	draw_rect(Rect2(492.0, 202.0, 20.0, 18.0), Color("#d4b979"))
	draw_rect(Rect2(516.0, 206.0, 18.0, 17.0), Color("#99b3a7"))
	# Monitor
	draw_rect(Rect2(552.0, 198.0, 94.0, 58.0), Color("#1b2328"))
	draw_rect(Rect2(557.0, 203.0, 84.0, 48.0), Color("#6c888c"))
	draw_rect(Rect2(593.0, 256.0, 12.0, 16.0), Color("#2c363b"))
	for bar_i in 4:
		draw_line(Vector2(564.0, 214.0 + float(bar_i) * 9.0), Vector2(630.0 - float(bar_i % 2) * 14.0, 214.0 + float(bar_i) * 9.0), Color("#d7e5e2", 0.55), 2.0)
	# Desk surface
	draw_rect(Rect2(476.0, 272.0, 232.0, 88.0), Color("#6a5a4d"))
	draw_rect(Rect2(476.0, 272.0, 232.0, 10.0), Color("#7f6d5e"))
	# Stacked folders & cold coffee mug
	for f_idx in 4:
		draw_rect(Rect2(490.0, 260.0 - float(f_idx) * 8.0, 46.0, 7.0), Color("#c2b398") if f_idx % 2 == 0 else Color("#8f9aa0"))
	draw_rect(Rect2(654.0, 253.0, 18.0, 21.0), Color("#d8d0c0"))
	draw_arc(Vector2(673.0, 263.0), 5.0, -PI * 0.5, PI * 0.5, 8, Color("#d8d0c0"), 2.0)

	# Clapping colleagues around corridor
	var colleagues := [
		[Vector2(204.0, 366.0), 124.0, Color("#495b62"), Color("#242225"), 0.0, 2],
		[Vector2(276.0, 354.0), 118.0, Color("#6b5954"), Color("#332925"), 1.3, 1],
		[Vector2(354.0, 372.0), 126.0, Color("#44544e"), Color("#1f2326"), 2.4, 0],
		[Vector2(776.0, 364.0), 124.0, Color("#56616a"), Color("#2a2626"), 0.7, 3],
		[Vector2(856.0, 376.0), 130.0, Color("#61564a"), Color("#232123"), 1.9, 1],
	]
	for item in colleagues:
		var c: Array = item as Array
		var c_pos: Vector2 = c[0] as Vector2
		var c_h: float = float(c[1])
		var c_coat: Color = c[2] as Color
		var c_hair: Color = c[3] as Color
		var c_phase: float = float(c[4])
		var c_style: int = int(c[5])
		var sway_wave: float = sin(elapsed * 5.8 + c_phase)
		var shoulder_bob: float = absf(sway_wave) * 2.2
		var head_nod: float = sin(elapsed * 5.8 + c_phase + 0.55) * 1.8
		var tilt_dir: float = 1.4 if c_pos.x < 500.0 else -1.4
		_draw_character(c_pos, c_h, c_coat, c_hair, {
			"clapping": true,
			"clap_phase": c_phase,
			"hair_style": c_style,
			"shadow": true,
			"torso_bob": -shoulder_bob,
			"head_bob": -shoulder_bob * 0.85 + head_nod,
			"head_tilt": tilt_dir + sway_wave * 0.9,
		})

	# Gaze focus: dims outer distractions while glowing softly on "我的工位"
	var gaze_t := clampf(elapsed / 1.4, 0.15, 1.0)
	var vignette_alpha := 0.36 * gaze_t
	draw_rect(Rect2(0.0, 52.0, 468.0, 388.0), Color(0.04, 0.05, 0.07, vignette_alpha))
	draw_rect(Rect2(716.0, 52.0, 244.0, 388.0), Color(0.04, 0.05, 0.07, vignette_alpha))
	draw_rect(desk_box.grow(5.0), Color(ThemeKit.GOLD, 0.25 + 0.65 * gaze_t), false, 2.0)
	# Subtle gaze spotlight circle sweeping onto desk
	var spot_center := Vector2(360.0, 270.0).lerp(desk_box.get_center(), gaze_t)
	draw_circle(spot_center, 118.0, Color(ThemeKit.GOLD, 0.07 * gaze_t))

	# Gentle floating warm celebration motes
	for m_idx in 14:
		var mt: float = fposmod(elapsed * (0.18 + float(m_idx % 3) * 0.05) + float(m_idx) * 0.13, 1.0)
		var base_x: float = 175.0 + float((m_idx * 59) % 700)
		var mx: float = base_x + sin(elapsed * 1.9 + float(m_idx) * 1.1) * 10.0
		var my: float = lerpf(330.0, 128.0, mt)
		var ma: float = sin(mt * PI) * 0.48
		var mr: float = 1.6 + float(m_idx % 3) * 0.65
		var m_col: Color = ThemeKit.GOLD if m_idx % 2 == 0 else Color("#f7dca8")
		draw_circle(Vector2(mx, my), mr + 2.2, Color(m_col, ma * 0.26))
		draw_circle(Vector2(mx, my), mr, Color(m_col, ma))

	# Protagonist back-view looking toward "我的工位" while turning work badge over to the front
	var hand_pt := Vector2(214.0, 338.0)
	_draw_character(Vector2(138.0, 442.0), 166.0, Color("#5c544d"), Color("#232224"), {
		"back_view": true,
		"collar": false,
		"elbow": Vector2(182.0, 366.0),
		"reach_to": hand_pt,
	})

	var flip_t := clampf(elapsed / 0.55, 0.0, 1.0)
	var flip_cos := cos(PI * (1.0 - flip_t))
	var badge_center := Vector2(214.0, 366.0)
	draw_line(Vector2(148.0, 344.0), hand_pt, Color("#5f7480"), 2.0, true)
	draw_line(hand_pt, badge_center + Vector2(0.0, -16.0), Color("#8ea2ab"), 1.8, true)
	if flip_cos > 0.15:
		draw_circle(badge_center, 26.0, Color(ThemeKit.GOLD, 0.14 * flip_cos))
	var card_w := 28.0 * maxf(0.18, absf(flip_cos))
	var card_rect := Rect2(badge_center.x - card_w * 0.5, badge_center.y - 17.0, card_w, 34.0)
	if flip_cos >= 0.0:
		draw_rect(card_rect, ThemeKit.PAPER)
		draw_rect(Rect2(card_rect.position.x, card_rect.position.y, card_w, 8.0), Color("#3b6d7c"))
		if card_w > 12.0:
			draw_circle(Vector2(badge_center.x, badge_center.y + 1.0), 3.6, Color("#56666e"))
			draw_rect(Rect2(badge_center.x - card_w * 0.28, badge_center.y + 6.0, card_w * 0.56, 5.0), Color("#46555c"))
			draw_line(Vector2(card_rect.position.x + 3.0, card_rect.end.y - 3.0), Vector2(card_rect.end.x - 3.0, card_rect.end.y - 3.0), Color("#b84035"), 2.0)
		draw_rect(card_rect, ThemeKit.GOLD, false, 1.4)
	else:
		draw_rect(card_rect, Color("#414d54"))
		draw_rect(Rect2(card_rect.position.x, card_rect.position.y + 7.0, card_w, 5.0), Color("#1b2226"))
		draw_rect(card_rect, Color("#73828a"), false, 1.2)


func _draw_subway() -> void:
	# Metro carriage interior wall
	draw_rect(VIEW, Color("#2c3a40"))
	draw_rect(Rect2(0.0, 52.0, 960.0, 52.0), Color("#37474e"))

	# Panoramic dark window showing rushing Wolf City night skyline
	var win := Rect2(96.0, 110.0, 768.0, 194.0)
	draw_rect(win, Color("#0d151d"))

	# Distant towers
	for i in 16:
		var bx := 96.0 + fposmod(float(i) * 58.0 - city_x * 0.45, 768.0)
		var bh := float(46 + (i * 37) % 92)
		var bw := 26.0
		if bx + bw > win.end.x:
			bw = win.end.x - bx
		if bw > 2.0:
			draw_rect(Rect2(bx, win.end.y - bh, bw, bh), Color("#192530"))

	# Closer neon skyscrapers + overtime window grids
	for i in 18:
		var sx := 96.0 + fposmod(float(i) * 47.0 - city_x, 768.0)
		var sh := float(62 + (i * 43) % 118)
		var sw := minf(26.0, win.end.x - sx)
		if sw <= 2.0:
			continue
		var top_y := win.end.y - sh
		draw_rect(Rect2(sx, top_y, sw, sh), Color("#22323e"))
		if i % 3 == 0:
			draw_circle(Vector2(sx + sw * 0.5, top_y - 3.0), 2.0, Color("#c94b42", 0.65 + 0.35 * sin(elapsed * 5.0 + float(i))))
		for wy in range(int(top_y) + 10, int(win.end.y) - 10, 16):
			var lit := (i + wy) % 3 != 0
			var glow := Color("#c4a875") if (i % 4 == 0) else Color("#6ea7b8")
			if lit:
				draw_rect(Rect2(sx + 5.0, float(wy), minf(6.0, sw - 7.0), 7.0), glow)

	# Rushing light streaks across night city
	for s_idx in 6:
		var streak_x := 110.0 + fposmod(float(s_idx) * 145.0 - city_x * 1.85, 720.0)
		var streak_y := 142.0 + float((s_idx * 29) % 130)
		var streak_col := Color("#e0b86e", 0.28) if s_idx % 2 == 0 else Color("#5ea9ba", 0.25)
		draw_line(Vector2(streak_x, streak_y), Vector2(minf(win.end.x - 4.0, streak_x + 42.0), streak_y), streak_col, 2.0)

	# Reflection of commuters & crisp cool-white phone glow inside dark glass + diagonal glass sheen
	for r_idx in 6:
		var rx := 155.0 + float(r_idx) * 114.0
		var has_phone_glow := r_idx in [0, 1, 3, 4, 5]
		if has_phone_glow:
			draw_circle(Vector2(rx, 266.0), 22.0, Color(0.80, 0.93, 1.0, 0.16))
		draw_circle(Vector2(rx, 248.0), 16.0, Color(0.76, 0.88, 0.96, 0.24 if has_phone_glow else 0.14))
		draw_rect(Rect2(rx - 22.0, 264.0, 44.0, 40.0), Color(0.56, 0.68, 0.76, 0.16 if has_phone_glow else 0.12))
		if has_phone_glow:
			draw_rect(Rect2(rx - 5.0, 268.0, 10.0, 14.0), Color(0.92, 0.98, 1.0, 0.58))
			draw_rect(Rect2(rx - 3.0, 270.0, 6.0, 10.0), Color(0.98, 1.0, 1.0, 0.78))
	draw_line(Vector2(130.0, 122.0), Vector2(315.0, 294.0), Color(0.75, 0.88, 0.92, 0.14), 5.0)
	draw_line(Vector2(510.0, 122.0), Vector2(685.0, 294.0), Color(0.75, 0.88, 0.92, 0.12), 4.0)
	draw_rect(win, Color("#4b5c63"), false, 4.0)

	# Tiny rail micro-vibration shimmer along window edge
	var vib_y: float = sin(elapsed * 46.0) * 0.8
	var vib_x: float = cos(elapsed * 37.0) * 0.9
	var shimmer_a: float = 0.22 + 0.14 * absf(sin(elapsed * 29.0))
	draw_line(Vector2(win.position.x + 6.0, win.end.y - 3.0 + vib_y), Vector2(win.end.x - 6.0, win.end.y - 3.0 + vib_y), Color(0.78, 0.90, 0.95, shimmer_a * 0.75), 1.2)
	draw_line(Vector2(win.position.x + 6.0, win.position.y + 3.0 - vib_y * 0.7), Vector2(win.end.x - 6.0, win.position.y + 3.0 - vib_y * 0.7), Color(0.74, 0.86, 0.92, shimmer_a * 0.55), 1.0)
	for sh_i in 6:
		var sx: float = win.position.x + 44.0 + float(sh_i) * 126.0 + vib_x * (1.0 if sh_i % 2 == 0 else -1.0)
		var tick_a: float = shimmer_a * (0.55 + 0.45 * sin(elapsed * 34.0 + float(sh_i) * 1.7))
		draw_line(Vector2(sx, win.end.y - 4.0 + vib_y), Vector2(sx + 22.0, win.end.y - 4.0 + vib_y), Color(0.86, 0.95, 1.0, tick_a), 1.5)
	for edge_y: float in [148.0, 206.0, 262.0]:
		var ey: float = edge_y + vib_y * 0.8
		draw_line(Vector2(win.position.x + 3.0, ey), Vector2(win.position.x + 3.0, ey + 14.0), Color(0.78, 0.90, 0.96, shimmer_a * 0.65), 1.2)
		draw_line(Vector2(win.end.x - 3.0, ey + 6.0), Vector2(win.end.x - 3.0, ey + 20.0), Color(0.78, 0.90, 0.96, shimmer_a * 0.65), 1.2)

	# Overhead ceiling brackets + realistic-height horizontal handrail & swinging straps (within natural reach!)
	var rail_y: float = 194.0
	for br_x: float in PackedFloat32Array([112.0, 356.0, 604.0, 848.0]):
		draw_line(Vector2(br_x, 102.0), Vector2(br_x, rail_y), Color("#6f7e83"), 3.2)
		draw_circle(Vector2(br_x, rail_y), 4.0, Color("#a3b1b5"))
	draw_line(Vector2(16.0, rail_y), Vector2(944.0, rail_y), Color("#909ea0"), 4.6)
	draw_line(Vector2(16.0, rail_y - 1.4), Vector2(944.0, rail_y - 1.4), Color("#c6d1d4", 0.55), 1.3)

	var pro_sway: float = sin(elapsed * 3.5 + 3.0 * 0.9) * 2.5
	var pro_x: float = 68.0 + 3.0 * 82.0 + pro_sway
	var strap_xs: Array[float] = [94.0, 206.0, pro_x + 36.0, 464.0, 586.0, 704.0, 822.0]
	var strap_grips: Array[Vector2] = []
	for h_idx in strap_xs.size():
		var hx: float = strap_xs[h_idx]
		var is_held: bool = h_idx in [1, 2, 5]
		var swing: float = sin(elapsed * 3.5 + float(h_idx) * 0.9) * (2.2 if is_held else 5.5)
		var cord_bot := Vector2(hx + swing, rail_y + 34.0)
		var grip_y: float = cord_bot.y + 18.0
		var grip_c := Vector2(cord_bot.x, grip_y)
		strap_grips.append(grip_c)
		draw_line(Vector2(hx, rail_y), cord_bot, Color("#566368"), 2.4)
		draw_polyline(PackedVector2Array([
			cord_bot,
			Vector2(cord_bot.x - 9.0, grip_y),
			Vector2(cord_bot.x + 9.0, grip_y),
			cord_bot,
		]), Color("#c6cecd"), 2.2, true)
		# 扶手环下方防滑塑料握把
		draw_line(Vector2(cord_bot.x - 8.5, grip_y), Vector2(cord_bot.x + 8.5, grip_y), Color("#dce2e0"), 3.6, true)

	# Vertical brushed-steel commuter stanchion pole (mid-right aisle depth)
	var pole_x := 526.0
	draw_rect(Rect2(pole_x - 3.0, 102.0, 6.0, 338.0), Color("#7f8c91"))
	draw_line(Vector2(pole_x - 1.5, 102.0), Vector2(pole_x - 1.5, 440.0), Color("#b4c0c4", 0.65), 1.5)

	# Crowded commuters (closer natural scale so raised hands naturally hold overhead straps)
	var coats: Array[Color] = [Color("#3b474d"), Color("#4b585d"), Color("#313a40"), Color("#56504b"), Color("#424b54")]
	var hairs: Array[Color] = [Color("#242326"), Color("#332c28"), Color("#1f2226"), Color("#3b3530")]
	for i in 11:
		var sway := sin(elapsed * 3.5 + float(i) * 0.9) * 2.5
		var px := 68.0 + float(i) * 82.0 + sway
		var is_protagonist := i == 3
		var h := 188.0 if is_protagonist else float(170 + (i % 3) * 14)
		var coat_col: Color = Color("#6b5e54") if is_protagonist else coats[i % coats.size()]
		var hair_col: Color = Color("#242326") if is_protagonist else hairs[i % hairs.size()]
		var char_opts: Dictionary = {
			"collar": not is_protagonist,
			"hair_style": 1 if is_protagonist else (i % 4),
			"head_tilt": 2.0 if is_protagonist else 0.0,
		}
		if is_protagonist:
			# Protagonist raises right arm naturally to hold the hanging subway strap right above shoulder
			var grip_pt: Vector2 = strap_grips[2]
			char_opts["elbow"] = Vector2(px + 42.0, 304.0)
			char_opts["reach_to"] = grip_pt
			char_opts["max_reach_ratio"] = 0.68
		elif i == 2:
			var grip_l: Vector2 = strap_grips[1]
			char_opts["reach_side"] = -1.0
			char_opts["elbow"] = Vector2(px - 34.0, 310.0)
			char_opts["reach_to"] = grip_l
			char_opts["max_reach_ratio"] = 0.68
		elif i == 8:
			var grip_r: Vector2 = strap_grips[5]
			char_opts["reach_side"] = -1.0
			char_opts["elbow"] = Vector2(px - 30.0, 310.0)
			char_opts["reach_to"] = grip_r
			char_opts["max_reach_ratio"] = 0.68
		_draw_character(Vector2(px, 442.0), h, coat_col, hair_col, char_opts)
		if is_protagonist:
			# Draw fingers wrapped cleanly over the gripped strap bar
			var gp: Vector2 = strap_grips[2]
			draw_line(gp + Vector2(-4.0, -1.0), gp + Vector2(4.0, -1.0), Color("#d3b597"), 4.2, true)
		if not is_protagonist and (i in [1, 5, 7, 9]):
			var phone_y := 442.0 - h * 0.44
			var face_y := 442.0 - h * 0.70
			var pulse := 0.88 + 0.12 * sin(float(Time.get_ticks_msec()) * 0.004 + float(i) * 1.3)
			# 手机冷蓝屏幕上照，把低头族下半张脸映成同一种青蓝色
			var beam := PackedVector2Array([
				Vector2(px - 3.0, phone_y - 5.0),
				Vector2(px + 5.0, phone_y - 5.0),
				Vector2(px + 12.0, face_y - 4.0),
				Vector2(px - 10.0, face_y - 4.0),
			])
			draw_colored_polygon(beam, Color(0.56, 0.84, 1.0, 0.13 * pulse))
			draw_circle(Vector2(px + 1.0, face_y), 11.5, Color(0.54, 0.82, 0.98, 0.25 * pulse))
			draw_circle(Vector2(px + 1.0, face_y + 2.5), 7.5, Color(0.68, 0.90, 1.0, 0.22 * pulse))
			draw_circle(Vector2(px + 2.0, phone_y - 4.0), 16.0, Color(0.76, 0.92, 1.0, 0.16 * pulse))
			draw_rect(Rect2(px - 4.0, phone_y - 6.0, 10.0, 14.0), Color("#1e282e"))
			draw_rect(Rect2(px - 2.5, phone_y - 4.5, 7.0, 11.0), Color(0.92, 0.98, 1.0, 0.95))

	# Sliding train doors parting smoothly from partial gap
	var door_w := 175.0 * (1.0 - smoothstep(0.0, 0.48, elapsed))
	if door_w > 1.0:
		var steel := Color("#212c31")
		draw_rect(Rect2(0.0, 52.0, door_w, 388.0), steel)
		draw_rect(Rect2(960.0 - door_w, 52.0, door_w, 388.0), steel)
		draw_line(Vector2(door_w, 52.0), Vector2(door_w, 440.0), Color("#c29b4a", 0.75), 3.0)
		draw_line(Vector2(960.0 - door_w, 52.0), Vector2(960.0 - door_w, 440.0), Color("#c29b4a", 0.75), 3.0)


func _draw_rental_day() -> void:
	var lit := elapsed >= 0.25
	var flicker := 1.0
	if lit and elapsed < 0.34:
		flicker = 0.72 if int(elapsed * 60.0) % 2 == 0 else 1.0

	# Cramped 7sqm room perspective box
	draw_rect(VIEW, Color("#12171b"))
	var wall_col := Color("#3d4245") if lit else Color("#12171b")
	var side_col := Color("#2f3437") if lit else Color("#0e1216")
	var floor_col := Color("#4e463e") if lit else Color("#111316")

	# Left, right, back walls & narrow floor
	draw_colored_polygon(PackedVector2Array([Vector2(90.0, 52.0), Vector2(236.0, 110.0), Vector2(236.0, 342.0), Vector2(90.0, 440.0)]), side_col)
	draw_colored_polygon(PackedVector2Array([Vector2(870.0, 52.0), Vector2(724.0, 110.0), Vector2(724.0, 342.0), Vector2(870.0, 440.0)]), side_col)
	draw_rect(Rect2(236.0, 110.0, 488.0, 232.0), wall_col)
	draw_colored_polygon(PackedVector2Array([Vector2(236.0, 342.0), Vector2(724.0, 342.0), Vector2(870.0, 440.0), Vector2(90.0, 440.0)]), floor_col)
	draw_rect(Rect2(236.0, 110.0, 488.0, 232.0), Color("#252a2d"), false, 2.0)

	# Narrow blocked window looking straight into towering neighboring concrete wall
	var win := Rect2(298.0, 134.0, 162.0, 122.0)
	draw_rect(win, Color("#2b343b"))
	# Opposite building concrete wall completely filling the window
	draw_rect(Rect2(304.0, 140.0, 150.0, 110.0), Color("#363e44") if lit else Color("#1b2229"))
	for row_y in [154.0, 198.0]:
		for col_x in [318.0, 366.0, 412.0]:
			draw_rect(Rect2(col_x, row_y, 26.0, 28.0), Color("#21282e"))
	# AC condenser unit bolted on opposite wall
	draw_rect(Rect2(398.0, 174.0, 42.0, 28.0), Color("#586166") if lit else Color("#242b31"))
	draw_circle(Vector2(414.0, 188.0), 8.0, Color("#293036"))
	draw_rect(win, Color("#565e61") if lit else Color("#273036"), false, 4.0)

	# Light switch on left wall
	var sw := Rect2(148.0, 224.0, 18.0, 26.0)
	draw_rect(sw, Color("#cfd2cd") if lit else Color("#343b40"))
	draw_circle(Vector2(157.0, 241.0), 2.2, Color("#6e7370") if lit else Color("#b86852"))

	# Narrow bed on left side
	var bed := Rect2(168.0, 274.0, 228.0, 118.0)
	draw_rect(bed, Color("#292e31") if lit else Color("#121619"))
	draw_rect(Rect2(168.0, 250.0, 10.0, 148.0), Color("#393d40") if lit else Color("#181c20"))
	draw_rect(Rect2(178.0, 282.0, 218.0, 74.0), Color("#596366") if lit else Color("#1a2024"))
	draw_rect(Rect2(182.0, 268.0, 56.0, 22.0), Color("#bcb4a6") if lit else Color("#24282b"))
	draw_rect(Rect2(252.0, 282.0, 142.0, 68.0), Color("#465054") if lit else Color("#151a1d"))
	draw_rect(Rect2(168.0, 354.0, 228.0, 12.0), Color("#303437") if lit else Color("#14181b"))

	# Small table + cold takeout box on right side
	draw_rect(Rect2(548.0, 294.0, 176.0, 14.0), Color("#7a6856") if lit else Color("#221f1c"))
	draw_rect(Rect2(558.0, 308.0, 10.0, 88.0), Color("#4b4137") if lit else Color("#171513"))
	draw_rect(Rect2(704.0, 308.0, 10.0, 88.0), Color("#4b4137") if lit else Color("#171513"))
	# Cold takeout box & chopsticks
	draw_rect(Rect2(592.0, 276.0, 44.0, 18.0), Color("#dcd7cc") if lit else Color("#2b2d2e"))
	draw_line(Vector2(586.0, 277.0), Vector2(640.0, 273.0), Color("#9c7852") if lit else Color("#2a241f"), 2.0)
	draw_rect(Rect2(656.0, 268.0, 14.0, 26.0), Color("#73979c") if lit else Color("#1e292b"))

	# Overhead ceiling lamp + light cone
	draw_line(Vector2(480.0, 52.0), Vector2(480.0, 94.0), Color("#22272a"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(464.0, 102.0), Vector2(496.0, 102.0), Vector2(488.0, 90.0), Vector2(472.0, 90.0)]), Color("#c7c1b3") if lit else Color("#2d3236"))
	if lit:
		var burst_t: float = clampf((elapsed - 0.25) / 0.32, 0.0, 1.0)
		if burst_t < 1.0:
			var burst_ease: float = UiChrome.ease_out_cubic(burst_t)
			var burst_a: float = (1.0 - burst_t) * 0.42
			draw_circle(Vector2(480.0, 104.0), lerpf(12.0, 72.0, burst_ease), Color(1.0, 0.94, 0.72, burst_a))
			draw_arc(Vector2(480.0, 104.0), lerpf(16.0, 62.0, burst_ease), 0.0, TAU, 28, Color("#fff5d4", burst_a * 0.85), 1.6)
			for ray_i in 6:
				var r_ang: float = float(ray_i) * TAU / 6.0 + 0.25
				var r_dir: Vector2 = Vector2.from_angle(r_ang)
				draw_line(Vector2(480.0, 104.0) + r_dir * 12.0, Vector2(480.0, 104.0) + r_dir * (18.0 + 22.0 * burst_ease), Color("#fff5d4", burst_a), 1.4, true)
		draw_circle(Vector2(480.0, 104.0), 7.0, Color("#fff5d4", flicker))
		draw_circle(Vector2(480.0, 104.0), 34.0, Color(1.0, 0.92, 0.68, 0.16 * flicker))
		draw_colored_polygon(PackedVector2Array([
			Vector2(462.0, 104.0),
			Vector2(498.0, 104.0),
			Vector2(760.0, 440.0),
			Vector2(200.0, 440.0),
		]), Color(0.98, 0.91, 0.72, 0.11 * flicker))
		# Faint drifting dust motes inside ceiling light cone
		for dm_idx in 12:
			var dt: float = fposmod(elapsed * (0.06 + float(dm_idx % 4) * 0.015) + float(dm_idx) * 0.19, 1.0)
			var cone_f: float = lerpf(0.14, 0.92, dt)
			var left_x: float = lerpf(462.0, 200.0, cone_f)
			var right_x: float = lerpf(498.0, 760.0, cone_f)
			var h_frac: float = clampf(0.16 + 0.68 * fposmod(float(dm_idx) * 0.37, 1.0), 0.14, 0.86)
			var mx: float = lerpf(left_x, right_x, h_frac) + sin(elapsed * 0.95 + float(dm_idx) * 1.4) * 8.0
			var my: float = lerpf(104.0, 440.0, cone_f) + cos(elapsed * 0.75 + float(dm_idx)) * 4.0
			var ma: float = sin(dt * PI) * 0.34 * flicker
			draw_circle(Vector2(mx, my), 1.3 + float(dm_idx % 2) * 0.5, Color("#fff2cc", ma))
	else:
		# Subtle dark overlay before switch click at 0.25s
		draw_rect(VIEW, Color(0.02, 0.03, 0.05, 0.42))


func _draw_rental_night() -> void:
	draw_rect(VIEW, Color("#0a0f14"))
	# Subtle dark room ceiling & wall boundary
	draw_line(Vector2(60.0, 242.0), Vector2(900.0, 242.0), Color("#1b242c"), 1.5)

	# Growing jagged crack across ceiling
	var crack_pts := PackedVector2Array([
		Vector2(252.0, 78.0),
		Vector2(326.0, 116.0),
		Vector2(374.0, 112.0),
		Vector2(436.0, 156.0),
		Vector2(494.0, 162.0),
		Vector2(552.0, 198.0),
	])
	var crack_vis := clampf(0.45 + elapsed * 0.25, 0.45, 0.95)
	draw_polyline(crack_pts, Color("#998d81", crack_vis), 2.2, true)
	draw_line(Vector2(374.0, 112.0), Vector2(354.0, 154.0), Color("#8c8075", crack_vis * 0.85), 1.4, true)
	draw_line(Vector2(436.0, 156.0), Vector2(468.0, 124.0), Color("#8c8075", crack_vis * 0.80), 1.3, true)

	# Notification intensity fades down after 2.6s into heavy night silence
	var msg_fade := 1.0 - smoothstep(2.6, 3.6, elapsed)
	var phone_glow := 0.25 + maxf(0.0, sin(elapsed * 8.0)) * 0.35
	if elapsed < 0.35:
		phone_glow = 0.14
	phone_glow *= maxf(0.18, msg_fade)

	# Protagonist lying on bed looking upward
	draw_rect(Rect2(92.0, 328.0, 410.0, 96.0), Color("#1b2228"))
	draw_rect(Rect2(88.0, 304.0, 10.0, 120.0), Color("#252d33"))
	draw_rect(Rect2(104.0, 314.0, 74.0, 26.0), Color("#343c42"))
	# Lying torso under blanket
	draw_rect(Rect2(182.0, 326.0, 290.0, 44.0), Color("#2b363d"))
	draw_line(Vector2(190.0, 336.0), Vector2(464.0, 336.0), Color("#3b4952"), 1.5)
	# Head looking quietly upward toward dark ceiling crack (subtle streetlight wash, no weird gaze beam)
	draw_circle(Vector2(146.0, 314.0), 17.0, Color("#a38c76", 0.55 + phone_glow * 0.45))
	draw_arc(Vector2(141.0, 316.0), 17.0, PI * 0.65, PI * 1.55, 14, Color("#1c1f24"), 7.0, true)
	draw_circle(Vector2(398.0, 140.0), 115.0, Color(0.56, 0.68, 0.78, 0.045))

	# Phone held near chest/pillow glowing blue
	var phone_rect := Rect2(264.0, 296.0, 24.0, 40.0)
	var phone_center: Vector2 = phone_rect.get_center()
	draw_circle(phone_center, 46.0, Color(0.38, 0.68, 0.82, 0.20 * phone_glow))
	# Expanding cool blue-white notification glow ripples synced to 0.35s, 1.05s, 1.75s
	for ping_t: float in [0.35, 1.05, 1.75]:
		if elapsed >= ping_t:
			var rt: float = clampf((elapsed - ping_t) / 0.72, 0.0, 1.0)
			if rt < 1.0:
				var r_ease: float = UiChrome.ease_out_cubic(rt)
				var ripple_r: float = lerpf(14.0, 64.0, r_ease)
				var ripple_a: float = (1.0 - rt) * 0.72 * maxf(0.25, msg_fade)
				draw_arc(phone_center, ripple_r, 0.0, TAU, 32, Color(0.66, 0.88, 1.0, ripple_a), 2.0)
				draw_arc(phone_center, ripple_r * 0.68, 0.0, TAU, 24, Color(0.86, 0.96, 1.0, ripple_a * 0.55), 1.2)
	draw_rect(phone_rect, Color("#1c252b"))
	draw_rect(Rect2(267.0, 300.0, 18.0, 32.0), Color(0.56, 0.80, 0.88, 0.85 * maxf(0.18, msg_fade)))
	# Subtle glowing unread count badge (1 / 2 / 3) above the phone
	var unread_count: int = 0
	if elapsed >= 0.35:
		unread_count += 1
	if elapsed >= 1.05:
		unread_count += 1
	if elapsed >= 1.75:
		unread_count += 1
	if unread_count > 0:
		var last_ping_t: float = 0.35 if unread_count == 1 else (1.05 if unread_count == 2 else 1.75)
		var pop_k: float = clampf((elapsed - last_ping_t) / 0.18, 0.0, 1.0)
		var badge_scale: float = lerpf(1.32, 1.0, UiChrome.ease_out_cubic(pop_k))
		var badge_a: float = clampf((elapsed - 0.35) / 0.12, 0.0, 1.0) * maxf(0.32, msg_fade)
		var badge_pos: Vector2 = Vector2(phone_center.x, phone_rect.position.y - 12.0)
		var badge_r: float = 8.5 * badge_scale
		draw_circle(badge_pos, badge_r + 5.0, Color(0.45, 0.80, 0.96, 0.24 * badge_a))
		draw_circle(badge_pos, badge_r, Color(0.22, 0.56, 0.74, 0.94 * badge_a))
		draw_arc(badge_pos, badge_r, 0.0, TAU, 20, Color(0.76, 0.94, 1.0, 0.88 * badge_a), 1.3)
		var count_txt: String = str(unread_count)
		var c_sz: Vector2 = ThemeKit.font().get_string_size(count_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(ThemeKit.font(), badge_pos + Vector2(-c_sz.x * 0.5, 4.0), count_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.99, 1.0, badge_a))

	# Ambient night window sky crane / street car sweep / subtle neighbor murmur wave

	# 3 sequential phone notification popups
	var alerts := [
		[0.35, "领导：今晚把第11版改出来", 136.0],
		[1.05, "工作群：@所有人 收到请回复", 204.0],
		[1.75, "提醒：明早8点例会", 272.0],
	]
	for item in alerts:
		var t_on := float(item[0])
		if elapsed >= t_on and msg_fade > 0.04:
			var pop_in := clampf((elapsed - t_on) / 0.16, 0.0, 1.0)
			var card_alpha := pop_in * msg_fade
			var card := Rect2(582.0, float(item[2]) + (1.0 - pop_in) * 8.0, 316.0, 50.0)
			draw_rect(card, Color(0.09, 0.14, 0.18, 0.92 * card_alpha))
			draw_rect(Rect2(card.position, Vector2(4.0, card.size.y)), Color(0.45, 0.78, 0.88, card_alpha))
			draw_rect(card, Color(0.48, 0.72, 0.80, 0.65 * card_alpha), false, 1.0)
			draw_circle(card.position + Vector2(20.0, 25.0), 6.0, Color("#56a3b8", card_alpha))
			draw_string(ThemeKit.font(), card.position + Vector2(36.0, 30.0), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ThemeKit.PAPER, card_alpha))

	# 高窗狭缝外的远处塔吊轮廓与红点警示灯 + 楼下零星车灯扫过 + 右墙隔壁隐约争吵声波
	var nt := float(Time.get_ticks_msec()) * 0.001
	var slit := Rect2(54.0, 114.0, 64.0, 56.0)
	draw_rect(slit, Color("#0a1218"))
	draw_rect(slit, Color("#2f3e46"), false, 1.5)
	draw_line(Vector2(76.0, 170.0), Vector2(76.0, 128.0), Color("#2a373f"), 2.0)
	draw_line(Vector2(66.0, 132.0), Vector2(108.0, 126.0), Color("#2a373f"), 1.6)
	var beacon_a := 0.25 + 0.70 * maxf(0.0, sin(nt * 2.2))
	draw_circle(Vector2(108.0, 126.0), 2.3, Color(0.95, 0.36, 0.30, beacon_a))
	var horn_sweep := fmod(nt * 0.35, 1.0)
	if horn_sweep < 0.45:
		var sx := lerpf(40.0, 440.0, horn_sweep / 0.45)
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, 390.0),
			Vector2(sx + 76.0, 390.0),
			Vector2(sx + 28.0, 290.0),
			Vector2(sx - 12.0, 290.0),
		]), Color(0.95, 0.84, 0.56, 0.045))
	var wall_pulse := 0.5 + 0.5 * sin(nt * 5.2)
	for wi in 3:
		var wr := 12.0 + float(wi) * 14.0 + wall_pulse * 5.0
		var wa := maxf(0.03, (0.20 - float(wi) * 0.05) * (0.55 + 0.45 * wall_pulse))
		draw_arc(Vector2(944.0, 206.0), wr, PI * 0.65, PI * 1.35, 16, Color(0.76, 0.44, 0.40, wa), 1.4)


func _draw_rental_morning() -> void:
	# Dawn rental room warmed by slanting morning sunbeam
	draw_rect(VIEW, Color("#293035"))
	draw_rect(Rect2(215.0, 96.0, 335.0, 240.0), Color("#464844"))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, 336.0), Vector2(960.0, 336.0), Vector2(960.0, 440.0), Vector2(0.0, 440.0)]), Color("#54493c"))

	# Narrow window letting in morning golden sunlight
	var win := Rect2(262.0, 112.0, 124.0, 108.0)
	draw_rect(win, Color("#8aa3a8"))
	draw_rect(Rect2(262.0, 112.0, 56.0, 108.0), Color("#e6c48c", 0.52))
	# Gently swaying translucent sheer curtain edge at right half of window
	var curtain_sway: float = sin(elapsed * 1.8) * 6.5
	var curtain_mid: float = sin(elapsed * 1.8 - 0.55) * 4.0
	var curtain_poly := PackedVector2Array([
		Vector2(win.position.x + win.size.x * 0.54, win.position.y + 2.0),
		Vector2(win.end.x - 2.0, win.position.y + 2.0),
		Vector2(win.end.x - 2.0, win.end.y - 2.0),
		Vector2(win.position.x + win.size.x * 0.48 + curtain_sway, win.end.y - 2.0),
		Vector2(win.position.x + win.size.x * 0.51 + curtain_mid, win.position.y + win.size.y * 0.5),
	])
	draw_colored_polygon(curtain_poly, Color(0.96, 0.93, 0.86, 0.42))
	draw_line(
		Vector2(win.position.x + win.size.x * 0.54, win.position.y + 2.0),
		Vector2(win.position.x + win.size.x * 0.48 + curtain_sway, win.end.y - 2.0),
		Color(1.0, 0.95, 0.82, 0.62),
		1.6,
		true
	)
	draw_line(
		Vector2(win.position.x + win.size.x * 0.76, win.position.y + 2.0),
		Vector2(win.position.x + win.size.x * 0.72 + curtain_sway * 0.55, win.end.y - 2.0),
		Color(0.92, 0.88, 0.78, 0.34),
		1.2,
		true
	)
	draw_rect(win, Color("#5e5347"), false, 4.0)

	# Diagonal sunbeam + floating dust motes
	draw_colored_polygon(PackedVector2Array([
		Vector2(262.0, 116.0),
		Vector2(382.0, 116.0),
		Vector2(500.0, 440.0),
		Vector2(118.0, 440.0),
	]), Color(0.98, 0.80, 0.48, 0.22))
	for m_idx in 14:
		var mx := 230.0 + float((m_idx * 47) % 210) + sin(elapsed * 0.9 + float(m_idx)) * 8.0
		var my := 140.0 + float((m_idx * 39) % 240) + cos(elapsed * 0.7 + float(m_idx)) * 5.0
		draw_circle(Vector2(mx, my), 1.8, Color("#f7dfb0", 0.45))

	# Bed + Protagonist sitting up holding phone
	draw_rect(Rect2(96.0, 326.0, 360.0, 92.0), Color("#626d6d"))
	draw_rect(Rect2(108.0, 298.0, 68.0, 32.0), Color("#cfc6b6"))
	_draw_character(Vector2(218.0, 368.0), 144.0, Color("#6e655b"), Color("#272527"), {
		"collar": false,
		"reach_to": Vector2(288.0, 304.0),
		"head_tilt": 2.0,
	})
	draw_rect(Rect2(284.0, 292.0, 16.0, 24.0), Color("#1e282d"))
	draw_rect(Rect2(286.0, 295.0, 12.0, 18.0), Color("#b4d0cb"))

	# Close-up Phone Inset Card on right: "10月1日 · 国庆7天假" + "购票软件"
	var phone_card := Rect2(576.0, 122.0, 256.0, 278.0)
	draw_rect(Rect2(phone_card.position + Vector2(4.0, 6.0), phone_card.size), Color(0.03, 0.04, 0.05, 0.55))
	draw_rect(phone_card, Color("#1f272b"))
	draw_rect(phone_card, Color("#606e74"), false, 2.0)
	var screen := Rect2(592.0, 144.0, 224.0, 232.0)
	draw_rect(screen, Color("#ece5d6"))

	# Holiday header banner
	draw_rect(Rect2(screen.position.x, screen.position.y, screen.size.x, 58.0), Color("#b44a3f"))
	_caption(screen.position + Vector2(18.0, 26.0), "10月1日", 19, ThemeKit.PAPER)
	_caption(screen.position + Vector2(18.0, 48.0), "国庆7天假", 15, Color("#f7dfb0"))

	# Ticket booking app card inside phone
	var app_card := Rect2(screen.position.x + 14.0, screen.position.y + 74.0, screen.size.x - 28.0, 140.0)
	draw_rect(app_card, Color("#e0d6c2"))
	draw_rect(app_card, Color("#a89b84"), false, 1.0)
	# App icon badge
	draw_rect(Rect2(app_card.position.x + 12.0, app_card.position.y + 12.0, 26.0, 26.0), Color("#3b6d7c"))
	draw_line(app_card.position + Vector2(17.0, 25.0), app_card.position + Vector2(33.0, 25.0), ThemeKit.PAPER, 2.0)
	_caption(app_card.position + Vector2(46.0, 30.0), "购票软件", 13, ThemeKit.INK)
	_caption(app_card.position + Vector2(14.0, 66.0), "狼城  →  老家镇", 16, ThemeKit.INK)
	_caption(app_card.position + Vector2(14.0, 88.0), "10月1日  大巴余票", 12, Color("#57524a"))
	var buy_btn := Rect2(app_card.position.x + 14.0, app_card.position.y + 102.0, 168.0, 26.0)
	draw_rect(buy_btn, Color("#3b6d7c"))
	_caption(buy_btn.position + Vector2(56.0, 18.0), "查看车次", 12, ThemeKit.PAPER)


func _draw_rental_pack_leave() -> void:
	draw_rect(VIEW, Color("#1f262b"))
	draw_rect(Rect2(0.0, 334.0, 960.0, 106.0), Color("#3d352c"))

	var packing := elapsed - pack_started_at if pack_started_at >= 0 else 0.0
	var pack_t := clampf(packing / 0.55, 0.0, 1.0)
	var zip_t := clampf((packing - 0.55) / 0.50, 0.0, 1.0)
	var door_t := clampf((packing - 1.05) / 0.25, 0.0, 1.0)
	var quiet_t := smoothstep(1.22, 1.60, packing)
	var scene_label_alpha := 1.0 - quiet_t

	# Open backpack on bed/table center-left (tapered traveler pack silhouette)
	var bag_rect := Rect2(316.0, 198.0, 184.0, 162.0)
	draw_rect(Rect2(bag_rect.position.x + 48.0, bag_rect.position.y - 18.0, 88.0, 22.0), Color("#453d35"), false, 5.0)
	var bag_poly := PackedVector2Array([
		Vector2(332.0, 198.0),
		Vector2(484.0, 198.0),
		Vector2(504.0, 358.0),
		Vector2(312.0, 358.0),
	])
	draw_colored_polygon(bag_poly, Color("#5e5347"))
	draw_polyline(bag_poly, Color("#8a7b69"), 2.0, true)
	draw_rect(Rect2(346.0, 274.0, 124.0, 62.0), Color("#4d443a"))
	draw_rect(Rect2(346.0, 274.0, 124.0, 62.0), Color("#7d6f5e"), false, 1.5)
	# Inner dark mouth when packing
	if zip_t < 1.0:
		draw_rect(Rect2(334.0, 210.0, 148.0, 36.0 * (1.0 - zip_t * 0.7)), Color("#24201c"))

	# Packing items arcing into backpack (0.0 .. 0.55s)
	var bag_target := Vector2(408.0, 232.0)
	if pack_t < 1.0:
		var item_scale := 1.0 - pack_t * 0.45
		# 1. Folded clothes
		var c_pos := Vector2(168.0, 186.0).lerp(bag_target, smoothstep(0.0, 0.85, pack_t))
		draw_rect(Rect2(c_pos - Vector2(24.0, 14.0) * item_scale, Vector2(48.0, 28.0) * item_scale), Color("#5c6d75"))
		draw_line(c_pos + Vector2(-18.0, 0.0) * item_scale, c_pos + Vector2(18.0, 0.0) * item_scale, Color("#8aa0ab"), 2.0)
		# 2. Charger
		var ch_pos := Vector2(172.0, 266.0).lerp(bag_target, smoothstep(0.10, 0.95, pack_t))
		draw_rect(Rect2(ch_pos - Vector2(11.0, 11.0) * item_scale, Vector2(22.0, 22.0) * item_scale), Color("#d6d5ce"))
		draw_arc(ch_pos + Vector2(16.0, 0.0) * item_scale, 10.0 * item_scale, 0.0, TAU, 14, Color("#bfc2be"), 2.0)
		# 3. Medicine bottle
		var m_pos := Vector2(176.0, 342.0).lerp(bag_target, smoothstep(0.20, 1.0, pack_t))
		draw_rect(Rect2(m_pos - Vector2(9.0, 14.0) * item_scale, Vector2(18.0, 28.0) * item_scale), Color("#8c5534"))
		draw_rect(Rect2(m_pos - Vector2(7.0, 19.0) * item_scale, Vector2(14.0, 6.0) * item_scale), Color("#ded9cc"))

	# Zipper tooth track & animated brass slider
	var zip_left := 332.0
	var zip_right := 484.0
	var zip_y := 228.0
	draw_line(Vector2(zip_left, zip_y), Vector2(zip_right, zip_y), Color("#463f37"), 4.0)
	for tooth_x in range(int(zip_left), int(zip_right), 8):
		draw_line(Vector2(float(tooth_x), zip_y - 2.0), Vector2(float(tooth_x), zip_y + 2.0), Color("#a8987c"), 1.5)
	var zip_x := lerpf(zip_left, zip_right, zip_t)
	draw_line(Vector2(zip_left, zip_y), Vector2(zip_x, zip_y), Color("#d4c09a"), 3.0)
	draw_rect(Rect2(zip_x - 5.0, zip_y - 4.0, 10.0, 12.0), ThemeKit.GOLD)
	draw_circle(Vector2(zip_x, zip_y + 11.0), 4.0, ThemeKit.GOLD)

	# Rental door closing on right
	var door_frame := Rect2(640.0, 112.0, 146.0, 248.0)
	draw_rect(door_frame, Color("#12171b"))
	var open_gap := 54.0 * (1.0 - door_t)
	var leaf := PackedVector2Array([
		Vector2(door_frame.position.x, door_frame.position.y),
		Vector2(door_frame.end.x - open_gap, door_frame.position.y + open_gap * 0.16),
		Vector2(door_frame.end.x - open_gap, door_frame.end.y - open_gap * 0.12),
		Vector2(door_frame.position.x, door_frame.end.y),
	])
	draw_colored_polygon(leaf, Color("#4c433b"))
	draw_polyline(leaf, Color("#736558"), 2.0, true)
	draw_circle(Vector2(door_frame.end.x - open_gap - 16.0, 240.0), 4.0, ThemeKit.GOLD)

	# Quiet dark fade into centered "回家"
	if quiet_t > 0.01:
		draw_rect(VIEW, Color(0.04, 0.05, 0.06, 0.92 * quiet_t))
		var pulse := 0.85 + 0.15 * sin(elapsed * 2.5)
		draw_circle(Vector2(480.0, 242.0), 82.0, Color(ThemeKit.GOLD, 0.10 * quiet_t * pulse))
		draw_rect(Rect2(400.0, 208.0, 160.0, 68.0), Color(0.06, 0.08, 0.10, 0.94 * quiet_t))
		draw_rect(Rect2(400.0, 208.0, 160.0, 68.0), Color(ThemeKit.GOLD, 0.65 * quiet_t), false, 1.6)
		_caption(Vector2(440.0, 253.0), "回  家", 32, Color(ThemeKit.GOLD, quiet_t))


func _draw_bus() -> void:
	# Transition from steel-gray Wolf City to warm golden hometown over ~4.8s
	var morph := clampf(elapsed / 4.8, 0.0, 1.0)
	var sky_col := Color("#5b6d74").lerp(Color("#d9be8d"), morph)
	var interior_col := Color("#3d4c52").lerp(Color("#4f4b42"), morph)

	draw_rect(VIEW, interior_col)
	var win := Rect2(86.0, 74.0, 788.0, 254.0)
	draw_rect(win, sky_col)

	# Warm afternoon sun rising into comfort as hometown nears
	var sun_pos := Vector2(675.0, lerpf(168.0, 146.0, morph))
	draw_circle(sun_pos, 52.0, Color(0.98, 0.86, 0.56, 0.16 + 0.22 * morph))
	draw_circle(sun_pos, 30.0, Color("#f2d59a", 0.55 + 0.40 * morph))

	# Receding steel city skyline on left (fades/shrinks as morph grows)
	var city_vis := 1.0 - smoothstep(0.25, 0.82, morph)
	if city_vis > 0.02:
		for t_idx in 8:
			var tx := 92.0 + float(t_idx) * 28.0 - morph * 95.0
			if tx + 22.0 > win.position.x and tx < win.end.x - 10.0:
				var th := float(54 + (t_idx * 29) % 72) * (1.0 - morph * 0.4)
				var cx0 := maxf(tx, win.position.x)
				var cw := minf(tx + 22.0, win.end.x) - cx0
				if cw > 1.0:
					draw_rect(Rect2(cx0, 286.0 - th, cw, th), Color("#3c4852", 0.72 * city_vis))

	# Rolling green hills & farmland opening out
	var hill_col := Color("#556963").lerp(Color("#6b8766"), morph)
	draw_colored_polygon(PackedVector2Array([
		Vector2(win.position.x, 272.0),
		Vector2(260.0, 224.0),
		Vector2(490.0, 252.0),
		Vector2(700.0, 214.0),
		Vector2(win.end.x, 246.0),
		Vector2(win.end.x, 294.0),
		Vector2(win.position.x, 294.0),
	]), hill_col)

	# Scrolling roadside trees & low tile-roof village houses
	for i in 12:
		var rx := win.position.x + fposmod(float(i) * 72.0 - city_x, win.size.x - 18.0)
		if i % 3 == 0:
			# Low gray-tile village house
			draw_rect(Rect2(rx, 268.0, 34.0, 22.0), Color("#cfc3ae"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(rx - 4.0, 268.0),
				Vector2(rx + 17.0, 254.0),
				Vector2(rx + 38.0, 268.0),
			]), Color("#51585e"))
		else:
			var tree_h := float(26 + (i * 17) % 24)
			draw_line(Vector2(rx + 6.0, 290.0), Vector2(rx + 6.0, 290.0 - tree_h * 0.55), Color("#5e4d3c"), 3.0)
			draw_circle(Vector2(rx + 6.0, 290.0 - tree_h * 0.75), 11.0, Color("#567355").lerp(Color("#698a5b"), morph))

	# Road shoulder
	draw_rect(Rect2(win.position.x, 290.0, win.size.x, 38.0), Color("#7d7362"))
	draw_line(Vector2(win.position.x, 304.0), Vector2(win.end.x, 304.0), Color("#b5aa95", 0.55), 2.0)

	# Scrolling roadside utility poles & overhead wires + kilometre markers
	var pole_span: float = win.size.x + 180.0
	var pole_step: float = pole_span / 5.0
	var pole_xs: Array[float] = []
	for p_i in 5:
		var px: float = win.position.x - 90.0 + fposmod(float(p_i) * pole_step - city_x * 1.45, pole_span)
		pole_xs.append(px)
		draw_line(Vector2(px, 294.0), Vector2(px, 134.0), Color("#3b4447", 0.72), 3.0)
		draw_line(Vector2(px - 10.0, 144.0), Vector2(px + 10.0, 144.0), Color("#465054", 0.78), 2.2)
	pole_xs.sort()
	for w_i in pole_xs.size() - 1:
		var x0: float = pole_xs[w_i]
		var x1: float = pole_xs[w_i + 1]
		if x1 - x0 < pole_step * 1.35:
			var prev_w: Vector2 = Vector2(x0, 144.0)
			for s_i in 6:
				var ft: float = float(s_i + 1) / 6.0
				var cur_w: Vector2 = Vector2(lerpf(x0, x1, ft), 144.0 + sin(ft * PI) * 14.0)
				draw_line(prev_w, cur_w, Color("#2f383b", 0.45), 1.1, true)
				prev_w = cur_w
	var km_span: float = win.size.x + 140.0
	for k_i in 4:
		var kx: float = win.position.x - 70.0 + fposmod(float(k_i) * (km_span / 4.0) - city_x * 1.85, km_span)
		var km_r := Rect2(kx - 5.0, 288.0, 10.0, 15.0)
		draw_rect(km_r, Color("#d8d1c1"))
		draw_rect(Rect2(km_r.position.x, km_r.position.y, km_r.size.x, 4.0), Color("#b44c3f"))
		draw_rect(km_r, Color("#49443c"), false, 1.0)

	# Approaching "镇口红漆牌子" along right roadside
	var sign_t := smoothstep(0.18, 0.92, morph)
	var sign_x := lerpf(834.0, 692.0, sign_t)
	var sign_scale := lerpf(0.72, 1.08, sign_t)
	var sign_post := Rect2(sign_x - 3.0 * sign_scale, 232.0, 6.0 * sign_scale, 64.0)
	draw_rect(sign_post, Color("#6e5642"))
	var sign_board := Rect2(sign_x - 38.0 * sign_scale, 214.0, 76.0 * sign_scale, 34.0 * sign_scale)
	draw_rect(sign_board, Color("#b6463b"))
	draw_rect(sign_board, Color("#efe2c8"), false, 1.6)
	var sign_font_sz := int(14.0 * sign_scale)
	var sign_txt := "镇  口"
	var sign_txt_w := ThemeKit.font().get_string_size(sign_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sign_font_sz).x
	_caption(Vector2(sign_board.get_center().x - sign_txt_w * 0.5, sign_board.position.y + 22.0 * sign_scale), sign_txt, sign_font_sz, Color("#efe2c8"))

	# Warm diagonal sun-flare rays from sun_pos as morph approaches hometown
	var flare_strength: float = clampf(0.18 * morph + 0.82 * sign_t, 0.0, 1.0)
	if flare_strength > 0.02:
		var ray_specs: Array = [
			[-155.0, 34.0, 0.08],
			[-265.0, 56.0, 0.065],
			[-385.0, 44.0, 0.05],
		]
		for r_idx in ray_specs.size():
			var spec: Array = ray_specs[r_idx] as Array
			var dx_far: float = float(spec[0])
			var ray_w: float = float(spec[1])
			var base_a: float = float(spec[2])
			var shimmer: float = 0.85 + 0.15 * sin(elapsed * 1.6 + float(r_idx) * 1.4)
			var ray_poly := PackedVector2Array([
				sun_pos + Vector2(-8.0, 4.0),
				sun_pos + Vector2(12.0, 8.0),
				Vector2(sun_pos.x + dx_far + ray_w, win.end.y),
				Vector2(sun_pos.x + dx_far, win.end.y),
			])
			draw_colored_polygon(ray_poly, Color(1.0, 0.88, 0.56, base_a * flare_strength * shimmer))

	# Mask exterior scenery cleanly behind bus interior walls around window
	draw_rect(Rect2(0.0, 52.0, win.position.x, 388.0), interior_col)
	draw_rect(Rect2(win.end.x, 52.0, 960.0 - win.end.x, 388.0), interior_col)
	draw_rect(Rect2(0.0, 52.0, 960.0, win.position.y - 52.0), interior_col)
	draw_rect(Rect2(0.0, win.end.y, 960.0, 440.0 - win.end.y), interior_col)

	var bus_bob := sin(elapsed * 5.6) * 1.3

	# 1) 车厢顶部行李架、圆形出风口与编织袋/旧帆布包（一眼认出城乡长途大巴）
	draw_rect(Rect2(0.0, 52.0, 960.0, 38.0), interior_col.lightened(0.08))
	draw_line(Vector2(0.0, 90.0), Vector2(960.0, 90.0), Color("#252d30"), 2.0)
	# 顶灯与空调出风口
	draw_rect(Rect2(396.0, 56.0, 168.0, 7.0), Color("#f0e5c8", 0.55))
	for vx: float in PackedFloat32Array([230.0, 330.0, 630.0, 730.0]):
		draw_circle(Vector2(vx, 68.0), 6.0, Color("#242c30"))
		draw_circle(Vector2(vx, 68.0), 4.0, Color("#49555c"))
	# 顶部不锈钢行李架横杆与支架
	var rack_y: float = 84.0 + bus_bob * 0.25
	draw_line(Vector2(78.0, rack_y), Vector2(882.0, rack_y), Color("#aeb8bc"), 3.2)
	draw_line(Vector2(78.0, rack_y + 8.0), Vector2(882.0, rack_y + 8.0), Color("#7f8c90"), 2.0)
	for rx_b: float in PackedFloat32Array([118.0, 342.0, 618.0, 842.0]):
		draw_line(Vector2(rx_b, 56.0), Vector2(rx_b, rack_y + 9.0), Color("#637075"), 2.4)
	# 行李架上放着的红白蓝编织袋与旧旅行包
	var weave := Rect2(148.0, 60.0 + bus_bob * 0.25, 68.0, 26.0)
	draw_rect(weave, Color("#d4d8dc"))
	for ws in 5:
		var wc: Color = Color("#b44a3f") if ws % 2 == 0 else Color("#3b648c")
		draw_rect(Rect2(weave.position.x + float(ws) * 13.6, weave.position.y, 7.0, weave.size.y), wc)
	draw_rect(weave, Color("#293236"), false, 1.3)
	var bag_top := Rect2(716.0, 62.0 + bus_bob * 0.25, 72.0, 24.0)
	draw_rect(bag_top, Color("#6a5b4a"))
	draw_line(Vector2(bag_top.position.x + 14.0, bag_top.position.y), Vector2(bag_top.position.x + 14.0, bag_top.end.y), Color("#3b3228"), 2.0)
	draw_line(Vector2(bag_top.end.x - 14.0, bag_top.position.y), Vector2(bag_top.end.x - 14.0, bag_top.end.y), Color("#3b3228"), 2.0)
	draw_rect(bag_top, Color("#262b2d"), false, 1.3)

	# 2) 三段式大巴全景车窗立柱、上部推拉气窗横槽、摇曳浅蓝百褶窗帘与路线牌
	var frame_r := Rect2(win.position.x, 90.0, win.size.x, win.end.y - 90.0)
	draw_line(Vector2(frame_r.position.x, 134.0), Vector2(frame_r.end.x, 134.0), Color("#2a3438"), 4.2)
	draw_line(Vector2(frame_r.position.x, 132.5), Vector2(frame_r.end.x, 132.5), Color("#869499", 0.55), 1.2)
	# 推拉小窗银色卡扣
	for lx_c: float in PackedFloat32Array([224.0, 478.0, 738.0]):
		draw_rect(Rect2(lx_c - 6.0, 126.0, 12.0, 5.0), Color("#b4bec2"))
	# 两条黑色橡胶宽立柱（把玻璃分为三扇大巴窗）
	for pil_x: float in PackedFloat32Array([342.0, 618.0]):
		draw_rect(Rect2(pil_x - 8.0, frame_r.position.y, 16.0, frame_r.size.y), Color("#232c30"))
		draw_line(Vector2(pil_x - 3.0, frame_r.position.y), Vector2(pil_x - 3.0, frame_r.end.y), Color("#465459", 0.65), 1.4)
		# 立柱两侧系着轻轻摆动的浅蓝百褶遮阳窗帘
		var cur_sw: float = sin(elapsed * 2.4 + pil_x * 0.01) * 3.5
		for side_d in [-1.0, 1.0]:
			var c_top: float = pil_x + side_d * 8.0
			var c_poly := PackedVector2Array([
				Vector2(c_top, frame_r.position.y + 4.0),
				Vector2(c_top + side_d * 24.0, frame_r.position.y + 4.0),
				Vector2(c_top + side_d * 18.0 + cur_sw, frame_r.end.y - 10.0),
				Vector2(c_top + side_d * 2.0 + cur_sw * 0.4, frame_r.end.y - 10.0),
			])
			draw_colored_polygon(c_poly, Color("#6a8696", 0.72))
			draw_line(Vector2(c_top + side_d * 12.0, frame_r.position.y + 6.0), Vector2(c_top + side_d * 10.0 + cur_sw * 0.7, frame_r.end.y - 12.0), Color("#4a6270", 0.55), 1.3)
	# 车窗右立柱上醒目的红色安全锤（中国客运大巴标志性细节）
	var ham_x: float = 618.0
	draw_rect(Rect2(ham_x - 2.0, 166.0, 4.0, 22.0), Color("#b84035"))
	draw_rect(Rect2(ham_x - 7.0, 164.0, 14.0, 5.0), Color("#d45244"))
	draw_circle(Vector2(ham_x, 166.5), 1.8, Color("#dfe6e8"))

	# 车窗左上角「狼城 ⇄ 老镇」复古客运线路牌（挂在玻璃内侧清晰可见，不占标签位）
	var route_card := Rect2(106.0, 152.0, 108.0, 26.0)
	draw_rect(route_card, Color("#f2e8d2", 0.94))
	draw_rect(route_card, Color("#b6463b"), false, 1.6)
	_caption(Vector2(route_card.position.x + 14.0, route_card.position.y + 18.0), "狼城 ⇄ 老镇", 12, Color("#8f2f27"))

	# Bus window outer frame & glass sheen
	draw_line(Vector2(148.0, 96.0), Vector2(265.0, 316.0), Color(1.0, 0.96, 0.88, 0.12), 5.0)
	draw_rect(frame_r, Color("#242f33"), false, 9.0)

	# Coach speaker grille on right wall
	var speaker := Rect2(888.0, 158.0, 38.0, 36.0)
	draw_rect(speaker, Color("#242e33"))
	draw_rect(speaker, Color("#607078"), false, 1.5)
	for sy in [167.0, 174.0, 181.0, 188.0]:
		draw_line(Vector2(895.0, sy), Vector2(919.0, sy), Color("#80949c"), 1.6)

	# 3) 中央防滑过道 + 前排双侧蓝色客车座椅 + 黄色防滑立柱（层次鲜明的大巴纵深）
	draw_colored_polygon(PackedVector2Array([
		Vector2(422.0, 326.0), Vector2(538.0, 326.0),
		Vector2(604.0, 440.0), Vector2(356.0, 440.0),
	]), Color("#222a2e"))
	draw_line(Vector2(426.0, 326.0), Vector2(368.0, 440.0), Color("#c9a24b", 0.52), 2.2)
	draw_line(Vector2(534.0, 326.0), Vector2(592.0, 440.0), Color("#c9a24b", 0.52), 2.2)
	for fl_y in range(344, 438, 18):
		draw_line(Vector2(396.0, float(fl_y)), Vector2(564.0, float(fl_y)), Color("#323d42", 0.45), 1.2)

	# 前排客车蓝布座椅（带白布头枕巾与不锈钢拉手）
	for mid_r: Rect2 in [Rect2(256.0, 294.0 + bus_bob * 0.5, 134.0, 114.0), Rect2(570.0, 294.0 + bus_bob * 0.5, 134.0, 114.0)]:
		draw_rect(mid_r, Color("#2c4a5e"))
		draw_rect(Rect2(mid_r.position.x + 8.0, mid_r.position.y + 4.0, mid_r.size.x - 16.0, 24.0), Color("#dedad0", 0.85))
		draw_line(Vector2(mid_r.position.x + 12.0, mid_r.position.y + 28.0), Vector2(mid_r.end.x - 12.0, mid_r.position.y + 28.0), Color("#9ea9ae"), 2.4)
		draw_rect(mid_r, Color("#1a242a"), false, 1.6)
	# 过道右侧黄色防滑扶手立杆
	draw_rect(Rect2(582.0, 90.0, 6.0, 350.0), Color("#caa044"))
	draw_line(Vector2(583.5, 90.0), Vector2(583.5, 440.0), Color("#f2d68a", 0.65), 1.4)

	# 4) 前景左右双人大巴高背座椅（带白头枕巾、不锈钢扶手与磨裂露黄海绵） + 靠窗主角
	var left_seat := Rect2(86.0, 266.0 + bus_bob, 186.0, 174.0)
	var right_seat := Rect2(688.0, 266.0 + bus_bob, 186.0, 174.0)
	for seat_i in 2:
		var seat: Rect2 = left_seat if seat_i == 0 else right_seat
		draw_rect(seat, Color("#355266"))
		# 白色防污布头枕巾
		var cover_r := Rect2(seat.position.x + 12.0, seat.position.y + 4.0, seat.size.x - 24.0, 30.0)
		draw_rect(cover_r, Color("#e8e3d8"))
		draw_rect(cover_r, Color("#a39c8e"), false, 1.0)
		# 椅背不锈钢横向拉手
		var bar_y: float = seat.position.y + 40.0
		draw_line(Vector2(seat.position.x + 18.0, bar_y), Vector2(seat.end.x - 18.0, bar_y), Color("#b9c4c8"), 3.2)
		draw_rect(seat, Color("#1d262b"), false, 2.0)
		# 过道侧扶手
		var arm_x: float = seat.end.x - 6.0 if seat_i == 0 else seat.position.x - 6.0
		draw_rect(Rect2(arm_x, seat.position.y + 92.0, 12.0, 56.0), Color("#2b363c"))
		# 老旧人造革磨裂，露出发黄海绵内芯
		var tear_x := seat.position.x + (128.0 if seat_i == 0 else 28.0)
		var tear_y := seat.position.y + (56.0 if seat_i == 0 else 86.0)
		var sponge_poly := PackedVector2Array([
			Vector2(tear_x, tear_y),
			Vector2(tear_x + 24.0, tear_y - 4.0),
			Vector2(tear_x + 30.0, tear_y + 11.0),
			Vector2(tear_x + 8.0, tear_y + 16.0),
		])
		draw_colored_polygon(sponge_poly, Color("#d6b656"))
		draw_polyline(sponge_poly + PackedVector2Array([sponge_poly[0]]), Color("#262b2d"), 1.6)
		draw_circle(Vector2(tear_x + 15.0, tear_y + 6.0), 3.0, Color("#b99438"))
		if seat_i == 1:
			draw_line(Vector2(seat.position.x + 98.0, tear_y + 34.0), Vector2(seat.position.x + 124.0, tear_y + 48.0), Color("#262b2d"), 2.0)
			draw_line(Vector2(seat.position.x + 104.0, tear_y + 38.0), Vector2(seat.position.x + 118.0, tear_y + 52.0), Color("#cfa948"), 1.8)
	_draw_character(Vector2(178.0, 442.0 + bus_bob * 0.6), 156.0, Color("#665c52"), Color("#242225"), {
		"back_view": true,
		"collar": false,
	})
	# 主角肩上斜挎的旅行背包背带
	draw_line(Vector2(158.0, 356.0 + bus_bob * 0.6), Vector2(182.0, 434.0 + bus_bob * 0.6), Color("#3d352e"), 5.2, true)

	_tag(Vector2(62.0, 72.0), "十月二日", ThemeKit.GOLD, 0.5, 12)
