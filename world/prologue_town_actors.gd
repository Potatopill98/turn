extends Node2D
## 小镇老街（1860×580）100% 程序化镇民与动态摊位绘制（无任何 PNG 纹理）。

const ProceduralArt = preload("res://world/prologue_procedural_art.gd")
const Styles = preload("res://ui/theme.gd")

const CHEN := Vector2(590, 266)
const ZHOU := Vector2(960, 274)
const PLAY := Vector2(1310, 385)
const WU := Vector2(1660, 270)

const OUTLINE := Color("#232d2e")
const SKIN := Color("#dfb387")
const RUST := Color("#ac6d50")
const GREEN := Color("#5c7770")
const PAPER := Color("#f1e5cd")
const GOLD := Color("#edc486")
const GROUND_SHADOW := Color(0.11, 0.14, 0.14, 0.28)

var player_position := Vector2.ZERO
var soda_pending := false
var soda_given := false
var zhou_watching := false
var _zhou_look_t: float = 0.0
var phase := 0
var active := true:
	set(value):
		active = value
		set_process(value)
		queue_redraw()

var elapsed := 0.0
var freezer_open := 0.0
var _font: Font = null


func _ready() -> void:
	_font = Styles.font()


func _font_ref() -> Font:
	if _font == null:
		_font = Styles.font()
	return _font


func _process(delta: float) -> void:
	elapsed += delta
	freezer_open = move_toward(freezer_open, 1.0 if soda_pending and not soda_given else 0.0, delta * 3.4)
	zhou_watching = phase >= 1 and player_position.distance_to(ZHOU) < 115.0
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var f := _font_ref()
	_draw_shopkeeper(f)
	_draw_cardboard_worker(f)
	_draw_children(f)
	_draw_repairman(f)


func _draw_shopkeeper(f: Font) -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var fan_wave: float = sin(t_sec * 4.2)
	var chen_breath: float = sin(t_sec * 2.2 + CHEN.x * 0.027) * 0.9
	var face_dir: int = _face_player(CHEN)
	# 小卖部门口竹凉椅/木凳轮廓
	_box(Rect2(CHEN - Vector2(11.0, 14.0), Vector2(22.0, 13.0)), Color("#7e6549"))
	_person(CHEN, RUST, face_dir, 1.32)
	# 老陈小卖部围裙细节（随呼吸轻微起伏）
	var ap_y: float = CHEN.y - 31.0 + chen_breath * 0.7
	draw_rect(Rect2(CHEN.x - 7.5, ap_y, 15.0, 16.0), Color("#364546"))
	draw_rect(Rect2(CHEN.x - 7.5, ap_y, 15.0, 16.0), OUTLINE, false, 1.0)
	draw_rect(Rect2(CHEN.x - 4.0, ap_y + 8.0, 8.0, 4.5), Color("#2a3638"))
	# 另一只手搭在围裙边/膝头轻轻叩拍微动作
	var rest_dir: float = -1.0 if face_dir >= 0 else 1.0
	var tap_y: float = maxf(0.0, sin(elapsed * 2.1)) * 1.4
	var rest_hand := Vector2(CHEN.x + rest_dir * 8.5, CHEN.y - 17.5 - tap_y + chen_breath * 0.5)
	draw_line(Vector2(CHEN.x + rest_dir * 6.5, CHEN.y - 28.0 + chen_breath * 0.8), rest_hand, RUST.darkened(0.12), 4.2, true)
	draw_circle(rest_hand, 2.3, SKIN)
	# 老蒲扇：随手腕弧线慢慢摇动送风
	var fan_x: float = CHEN.x + (13.0 if face_dir >= 0 else -13.0) + fan_wave * 3.4
	var fan_y: float = CHEN.y - 25.0 + absf(fan_wave) * 1.8 + chen_breath * 0.5
	draw_line(Vector2(CHEN.x + (7.0 if face_dir >= 0 else -7.0), CHEN.y - 22.0 + chen_breath * 0.7), Vector2(fan_x, fan_y), Color("#7a5c35"), 1.6)
	var fan_c := Vector2(fan_x + fan_wave * 1.6, fan_y - 4.0)
	draw_circle(fan_c, 7.5, Color("#c9a96e"))
	draw_arc(fan_c, 7.5, 0.0, TAU, 16, Color("#7a5c35"), 1.1)
	draw_line(Vector2(fan_c.x - fan_wave * 0.8, fan_c.y + 6.5), Vector2(fan_c.x + fan_wave * 0.8, fan_c.y - 5.5), Color("#8c6b3d"), 1.0)
	var freezer: Vector2 = CHEN + Vector2(54.0, 4.0)
	_shadow(freezer, 26.0)
	_box(Rect2(freezer - Vector2(22.0, 26.0), Vector2(44.0, 25.0)), Color("#7b9797"))
	draw_rect(Rect2(freezer - Vector2(18.0, 22.0), Vector2(36.0, 12.0)), Color("#b7d2cf"))
	draw_line(Vector2(freezer.x - 18.0, freezer.y - 10.0), Vector2(freezer.x + 18.0, freezer.y - 10.0), Color("#597373"), 1.2)
	if freezer_open > 0.08:
		draw_rect(Rect2(freezer - Vector2(20.0, 27.0), Vector2(40.0, 6.0)), Color(0.75, 0.94, 0.96, 0.45 * freezer_open))
	var lid_y: float = freezer.y - 28.0 - freezer_open * 13.0
	draw_line(Vector2(freezer.x - 22.0, freezer.y - 26.0), Vector2(freezer.x + 22.0, lid_y), Color("#dde6da"), 4.2, true)
	# 打开冰柜时冷气上升 + 汽水瓶取出
	if freezer_open > 0.12:
		for i: int in range(4):
			var t: float = fposmod(elapsed * 1.4 + float(i) * 0.25, 1.0)
			var mx: float = freezer.x - 10.0 + float(i) * 6.5 + sin(elapsed * 4.0 + float(i)) * 3.0
			var my: float = freezer.y - 28.0 - t * 24.0
			draw_circle(Vector2(mx, my), 3.2 + t * 4.5, Color(0.86, 0.96, 0.96, (1.0 - t) * 0.45 * freezer_open))
	if freezer_open > 0.35:
		_bottle(freezer - Vector2(2.0, 26.0 + 10.0 * freezer_open))
	if soda_pending and not soda_given:
		_bottle(CHEN + Vector2(22.0, -32.0))
	ProceduralArt.label_pill(self, f, CHEN + Vector2(-4.0, -68.0), "老陈", GOLD, 11)
	ProceduralArt.label_pill(self, f, freezer + Vector2(18.0, -38.0), "冰柜", PAPER, 10)


func _draw_cardboard_worker(f: Font) -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var look_t: float = clampf(_zhou_look_t, 0.0, 1.0)
	var watching: bool = look_t > 0.35 or (zhou_watching and look_t > 0.05)
	var stack: Vector2 = ZHOU + Vector2(36.0, 4.0)
	_shadow(stack, 22.0)
	# 码好的硬纸壳堆（多层起伏 + 折痕）
	for index: int in range(5):
		var layer_rect := Rect2(stack + Vector2(-17.0 + float(index) * 0.8, -5.0 - float(index) * 3.8), Vector2(34.0 - float(index) * 1.4, 4.2))
		_box(layer_rect, Color("#b39167") if index % 2 == 0 else Color("#9e7d57"))
	# 脚边尼龙绳卷
	draw_circle(stack + Vector2(-18.0, 2.0), 4.2, Color("#d7c5a1"))
	draw_circle(stack + Vector2(-18.0, 2.0), 1.8, OUTLINE)
	# 尼龙绳缠绕纸壳堆
	draw_line(stack + Vector2(-6.0, -22.0), stack + Vector2(-6.0, 0.0), Color("#d7c5a1"), 1.6, true)
	draw_line(stack + Vector2(6.0, -22.0), stack + Vector2(6.0, 0.0), Color("#d7c5a1"), 1.6, true)

	# 老周蹲着捋平纸壳并拉紧尼龙绳；靠近时停手平滑抬头看主角
	var crouch: float = lerpf(1.10, 1.28, look_t)
	var zhou_breath: float = sin(t_sec * 2.1 + ZHOU.x * 0.027) * 0.85 * crouch
	var face_dir: int = _face_player(ZHOU) if look_t > 0.22 else 1
	_person(ZHOU, GREEN, face_dir, crouch, 0.0, look_t)
	# 老周旧布帽帽檐（随呼吸与平滑抬头微动）
	var cap_y: float = ZHOU.y - (46.5 + look_t * 2.0) * crouch + zhou_breath
	draw_rect(Rect2(ZHOU.x - 7.5 * crouch, cap_y, 15.0 * crouch, 3.6 * crouch), Color("#3c4b47"))
	# 副手微动作：平时按压抚平纸壳，抬头时平滑收回搭在膝边
	var smooth_press: float = sin(elapsed * 2.4) * 3.2 * (1.0 - look_t)
	var aux_work: Vector2 = stack + Vector2(-8.0 + smooth_press, -21.0 + absf(smooth_press) * 0.25)
	var aux_rest: Vector2 = ZHOU + Vector2(-7.5, -19.0 + zhou_breath * 0.5)
	var aux_hand: Vector2 = aux_work.lerp(aux_rest, look_t)
	draw_line(ZHOU + Vector2(-4.0, -30.0 + zhou_breath * 0.7), aux_hand, GREEN.darkened(0.14), 4.4, true)
	draw_circle(aux_hand, 2.4, SKIN)
	var pull: float = (sin(elapsed * 3.2) + 1.0) * 6.5 * (1.0 - look_t)
	var hand: Vector2 = ZHOU + Vector2(18.0 + pull, -28.0 + pull * 0.35 + zhou_breath * 0.4)
	draw_line(ZHOU + Vector2(6.0, -32.0 + zhou_breath * 0.7), hand, GREEN, 5.0, true)
	draw_circle(hand, 2.7, SKIN)
	draw_line(hand, stack + Vector2(0.0, -18.0), Color("#d9c8a6"), 1.5, true)

	ProceduralArt.label_pill(self, f, ZHOU + Vector2(-6.0, -64.0), "老周" + ("（正看着你）" if watching else ""), GOLD, 11)
	ProceduralArt.label_pill(self, f, stack + Vector2(20.0, -34.0), "硬纸壳堆", PAPER, 10)
	ProceduralArt.label_pill(self, f, stack + Vector2(2.0, 16.0), "尼龙绳", PAPER, 10)


func _draw_children(f: Font) -> void:
	var speed_mul: float = 0.65 if phase == 2 else 1.0
	var shirts: Array[Color] = [Color("#c28550"), Color("#5d8a85"), Color("#aa7485")]
	for index: int in range(3):
		var orbit: float = elapsed * 1.15 * speed_mul + float(index) * TAU / 3.0
		var point: Vector2 = PLAY + Vector2(cos(orbit) * 42.0, sin(orbit) * 15.0)
		var shirt: Color = shirts[index]
		var facing: int = 1 if sin(orbit) < 0.0 else -1
		_person(point, shirt, facing, 0.66, sin(elapsed * 14.0 * speed_mul + float(index)) * 3.0)
		var pin: Vector2 = point + Vector2(float(facing) * 12.0, -36.0)
		draw_line(pin + Vector2(0.0, 15.0), pin, Color("#c2a887"), 1.6, true)
		draw_arc(pin, 7.6, 0.0, TAU, 16, Color(PAPER, 0.16), 1.2)
		for blade: int in range(4):
			var direction: Vector2 = Vector2.from_angle(elapsed * 4.2 * speed_mul + float(blade) * PI * 0.5 + float(index))
			var b_size: float = 7.8
			var color: Color = Color("#ebd897") if blade % 2 == 0 else shirt.lightened(0.36)
			draw_colored_polygon(PackedVector2Array([pin, pin + direction * b_size, pin + direction.rotated(0.62) * b_size]), color)
		draw_circle(pin, 1.8, Color("#c85242"))
	ProceduralArt.label_pill(self, f, PLAY + Vector2(0.0, -58.0), "风车孩童", GOLD, 11)


func _draw_repairman(f: Font) -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	_shadow(WU, 20.0)
	# 矮凳
	_box(Rect2(WU - Vector2(10.0, 13.0), Vector2(21.0, 12.0)), Color("#847461"))
	var near_wu: bool = player_position.distance_to(WU) < 95.0
	var wu_dir: int = _face_player(WU) if near_wu else -1
	var wu_base: Vector2 = WU - Vector2(0.0, 4.0)
	var wu_breath: float = sin(t_sec * 2.0 + wu_base.x * 0.027) * 0.8
	var wu_nod: float = 0.0 if near_wu else sin(elapsed * 1.7) * 0.9
	_person(wu_base, Color("#5c6386"), wu_dir, 0.96)
	# 厚眼镜镜片反光（看不清眼睛）与微驼背倾身修收音机神态
	var glint_shift: float = sin(t_sec * 2.4) * 1.2
	var eye_cx: float = WU.x + (float(wu_dir) * 2.2)
	var eye_cy: float = WU.y - 42.5 + wu_breath + wu_nod
	draw_line(Vector2(eye_cx - 1.0, eye_cy - 0.5), Vector2(eye_cx + 1.0, eye_cy - 0.5), Color("#343942"), 1.0)
	draw_rect(Rect2(eye_cx - 5.5, eye_cy - 2.2, 4.5, 3.6), Color("#dbe6ec"))
	draw_rect(Rect2(eye_cx + 1.0, eye_cy - 2.2, 4.5, 3.6), Color("#dbe6ec"))
	draw_rect(Rect2(eye_cx - 5.5, eye_cy - 2.2, 4.5, 3.6), Color("#343942"), false, 1.0)
	draw_rect(Rect2(eye_cx + 1.0, eye_cy - 2.2, 4.5, 3.6), Color("#343942"), false, 1.0)
	draw_line(Vector2(eye_cx - 4.8 + glint_shift, eye_cy - 1.5), Vector2(eye_cx - 2.0 + glint_shift, eye_cy + 0.8), Color(1.0, 1.0, 1.0, 0.9), 1.2)
	draw_line(Vector2(eye_cx + 1.8 + glint_shift, eye_cy - 1.5), Vector2(eye_cx + 4.4 + glint_shift, eye_cy + 0.8), Color(1.0, 1.0, 1.0, 0.9), 1.2)
	# 手边摊开的彩色电线与螺丝刀
	draw_line(Vector2(WU.x + 8.0, WU.y - 20.0), Vector2(WU.x + 17.0, WU.y - 16.0), Color("#b4bec4"), 1.3)
	draw_line(Vector2(WU.x + 17.0, WU.y - 16.0), Vector2(WU.x + 22.0, WU.y - 14.0), Color("#c25243"), 2.1)
	draw_line(Vector2(WU.x - 16.0, WU.y - 2.0), Vector2(WU.x - 11.0, WU.y + 1.0), Color("#d66b4e"), 1.2)
	draw_line(Vector2(WU.x - 14.0, WU.y + 1.0), Vector2(WU.x - 8.0, WU.y + 3.0), Color("#589c78"), 1.2)
	# 旧收音机（扬声器格栅 + 暖黄调频刻度窗）
	var radio: Vector2 = WU + Vector2(-34.0, -4.0)
	_shadow(radio, 16.0)
	_box(Rect2(radio - Vector2(14.0, 16.0), Vector2(28.0, 15.0)), Color("#6d5e4f"))
	draw_rect(Rect2(radio.x - 11.0, radio.y - 13.0, 11.0, 9.0), Color("#3d352e"))
	for gr: int in range(3):
		draw_line(Vector2(radio.x - 10.0, radio.y - 11.0 + float(gr) * 3.0), Vector2(radio.x - 1.0, radio.y - 11.0 + float(gr) * 3.0), Color("#8c7c69"), 0.9)
	var led_alpha: float = 0.55 + 0.45 * sin(elapsed * 5.2)
	draw_rect(Rect2(radio.x + 2.0, radio.y - 13.0, 9.0, 5.0), Color(0.95, 0.78, 0.42, 0.40 + led_alpha * 0.45))
	draw_circle(radio + Vector2(7.0, -5.0), 2.1, OUTLINE)
	draw_line(radio + Vector2(9.0, -16.0), radio + Vector2(14.0, -29.0), Color("#c9c5af"), 1.6, true)
	# 微弱电波弧线
	if fposmod(elapsed * 1.6, 1.0) < 0.75:
		var pulse: float = fposmod(elapsed * 1.6, 1.0)
		draw_arc(radio + Vector2(14.0, -29.0), 5.0 + pulse * 8.0, -PI * 0.65, -PI * 0.15, 8, Color(GOLD, (1.0 - pulse) * 0.55), 1.2)
	var probe_tip: Vector2 = radio + Vector2(7.0 + sin(elapsed * 6.5) * 0.8, -14.0)
	var hand: Vector2 = WU + Vector2(-18.0, -28.0 + sin(elapsed * 3.6) * 2.6 + wu_breath * 0.5)
	draw_line(WU + Vector2(-3.0, -30.0 + wu_breath * 0.7), hand, Color("#5c6386"), 5.0, true)
	draw_circle(hand, 2.3, SKIN)
	draw_line(hand, probe_tip, Color("#d0c9b4"), 1.8, true)
	# 偶尔触点微光反馈
	if not near_wu and fposmod(elapsed * 0.95, 1.0) < 0.09:
		draw_circle(probe_tip, 2.4, Color(GOLD, 0.78))

	ProceduralArt.label_pill(self, f, WU + Vector2(2.0, -62.0), "吴叔", GOLD, 11)
	ProceduralArt.label_pill(self, f, radio + Vector2(-10.0, -34.0), "旧收音机", PAPER, 10)
	ProceduralArt.label_pill(self, f, WU + Vector2(36.0, 0.0), "矮凳", PAPER, 10)


func _person(foot: Vector2, shirt: Color, facing: int, scale_factor: float, step := 0.0, look_up: float = 0.0) -> void:
	var t_sec: float = float(Time.get_ticks_msec()) * 0.001
	var breath: float = (sin(t_sec * 2.2 + foot.x * 0.027) * 0.85 * scale_factor) if absf(step) < 0.05 else 0.0
	var blinking: bool = fmod(t_sec + absf(foot.x) * 0.017, 4.0) < 0.11
	_shadow(foot, 11.0 * scale_factor)
	for index: int in range(2):
		var side: float = float(index * 2 - 1)
		var ankle: Vector2 = foot + Vector2(side * (4.0 + step * 0.65) * scale_factor, 0.0)
		draw_line(foot + Vector2(side * 4.0, -15.0) * scale_factor, ankle, OUTLINE, 4.0 * scale_factor, true)
	draw_line(foot - Vector2(0.0, 18.0 * scale_factor), foot - Vector2(0.0, 33.0 * scale_factor - breath), OUTLINE, 18.0 * scale_factor, true)
	draw_line(foot - Vector2(0.0, 19.0 * scale_factor), foot - Vector2(0.0, 32.0 * scale_factor - breath), shirt, 15.0 * scale_factor, true)
	# 衣摆暗部与领口阴影细节
	draw_line(foot - Vector2(0.0, 18.5 * scale_factor), foot - Vector2(0.0, 21.5 * scale_factor), shirt.darkened(0.18), 15.0 * scale_factor, true)
	draw_line(foot - Vector2(0.0, 30.8 * scale_factor - breath), foot - Vector2(0.0, 32.4 * scale_factor - breath), shirt.lightened(0.14), 9.0 * scale_factor, true)
	var head: Vector2 = foot + Vector2(float(facing) * 1.5, -40.0 - look_up * 2.0) * scale_factor + Vector2(0.0, breath * 1.1)
	draw_circle(head, 8.6 * scale_factor, OUTLINE)
	draw_circle(head + Vector2(0.0, 1.6) * scale_factor, 6.6 * scale_factor, SKIN)
	var eye_pt: Vector2 = head + Vector2(float(facing) * 3.0, 1.0 - look_up * 1.5) * scale_factor
	if blinking:
		var ew: float = maxf(1.0, 1.05 * scale_factor)
		draw_line(
			eye_pt - Vector2(1.2 * scale_factor, 0.0),
			eye_pt + Vector2(1.2 * scale_factor, 0.0),
			OUTLINE, ew, true
		)
	else:
		draw_circle(eye_pt, 0.9 * scale_factor, OUTLINE)
		if look_up > 0.12:
			var glint_a: float = clampf(look_up * (0.68 + 0.24 * sin(elapsed * 3.2)) + sin(look_up * PI) * 0.35, 0.0, 1.0)
			var flare_len: float = (2.4 + 2.6 * sin(look_up * PI)) * scale_factor
			draw_circle(eye_pt, 3.2 * scale_factor, Color(GOLD, 0.30 * glint_a))
			draw_circle(eye_pt, 1.15 * scale_factor, Color("#ffd17a", 0.94 * glint_a))
			draw_line(eye_pt - Vector2(flare_len, 0.0), eye_pt + Vector2(flare_len, 0.0), Color("#ffe4a1", 0.76 * glint_a), 1.0, true)
			draw_line(eye_pt - Vector2(0.0, flare_len * 0.85), eye_pt + Vector2(0.0, flare_len * 0.85), Color("#ffe4a1", 0.76 * glint_a), 1.0, true)


func _shadow(point: Vector2, width: float) -> void:
	# 双层柔和方向地影 + 接触投影
	draw_set_transform(point + Vector2(-4.0, 2.0), 0.0, Vector2(1.22, 0.30))
	draw_circle(Vector2.ZERO, width, Color(0.09, 0.11, 0.12, 0.15))
	draw_set_transform(point, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, width * 0.84, GROUND_SHADOW)
	draw_set_transform(Vector2.ZERO)


func _box(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	draw_rect(rect, OUTLINE, false, 1.4)


func _bottle(point: Vector2) -> void:
	_box(Rect2(point - Vector2(2.8, 8), Vector2(6, 8)), Color("#5da37b"))
	draw_rect(Rect2(point - Vector2(1.6, 11), Vector2(3.4, 3)), Color("#ebe2b8"))


func _face_player(point: Vector2) -> int:
	return -1 if player_position.x < point.x else 1
