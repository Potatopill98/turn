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
	zhou_watching = player_position.distance_to(ZHOU) < 115.0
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
	_person(CHEN, RUST, _face_player(CHEN), 1.32)
	# 老陈小卖部围裙细节
	draw_rect(Rect2(CHEN.x - 7.5, CHEN.y - 31.0, 15.0, 16.0), Color("#364546"))
	draw_rect(Rect2(CHEN.x - 7.5, CHEN.y - 31.0, 15.0, 16.0), OUTLINE, false, 1.0)
	draw_rect(Rect2(CHEN.x - 4.0, CHEN.y - 23.0, 8.0, 4.5), Color("#2a3638"))
	var freezer := CHEN + Vector2(54, 4)
	_shadow(freezer, 26)
	_box(Rect2(freezer - Vector2(22, 26), Vector2(44, 25)), Color("#7b9797"))
	draw_rect(Rect2(freezer - Vector2(18, 22), Vector2(36, 12)), Color("#b7d2cf"))
	draw_line(Vector2(freezer.x - 18, freezer.y - 10), Vector2(freezer.x + 18, freezer.y - 10), Color("#597373"), 1.2)
	if freezer_open > 0.08:
		draw_rect(Rect2(freezer - Vector2(20, 27), Vector2(40, 6)), Color(0.75, 0.94, 0.96, 0.45 * freezer_open))
	var lid_y := freezer.y - 28.0 - freezer_open * 13.0
	draw_line(Vector2(freezer.x - 22, freezer.y - 26), Vector2(freezer.x + 22, lid_y), Color("#dde6da"), 4.2, true)
	# 打开冰柜时冷气上升 + 汽水瓶取出
	if freezer_open > 0.12:
		for i in 4:
			var t := fposmod(elapsed * 1.4 + float(i) * 0.25, 1.0)
			var mx := freezer.x - 10.0 + float(i) * 6.5 + sin(elapsed * 4.0 + i) * 3.0
			var my := freezer.y - 28.0 - t * 24.0
			draw_circle(Vector2(mx, my), 3.2 + t * 4.5, Color(0.86, 0.96, 0.96, (1.0 - t) * 0.45 * freezer_open))
	if freezer_open > 0.35:
		_bottle(freezer - Vector2(2, 26.0 + 10.0 * freezer_open))
	if soda_pending and not soda_given:
		_bottle(CHEN + Vector2(22, -32))
	ProceduralArt.label_pill(self, f, CHEN + Vector2(-4, -68), "老陈", GOLD, 11)
	ProceduralArt.label_pill(self, f, freezer + Vector2(18, -38), "冰柜", PAPER, 10)


func _draw_cardboard_worker(f: Font) -> void:
	var watching := zhou_watching or player_position.distance_to(ZHOU) < 115.0
	var stack := ZHOU + Vector2(36, 4)
	_shadow(stack, 22)
	# 码好的硬纸壳堆（多层起伏 + 折痕）
	for index in range(5):
		var layer_rect := Rect2(stack + Vector2(-17 + index * 0.8, -5.0 - float(index) * 3.8), Vector2(34 - index * 1.4, 4.2))
		_box(layer_rect, Color("#b39167") if index % 2 == 0 else Color("#9e7d57"))
	# 脚边尼龙绳卷
	draw_circle(stack + Vector2(-18, 2), 4.2, Color("#d7c5a1"))
	draw_circle(stack + Vector2(-18, 2), 1.8, OUTLINE)
	# 尼龙绳缠绕纸壳堆
	draw_line(stack + Vector2(-6, -22), stack + Vector2(-6, 0), Color("#d7c5a1"), 1.6, true)
	draw_line(stack + Vector2(6, -22), stack + Vector2(6, 0), Color("#d7c5a1"), 1.6, true)

	# 老周蹲着捋平纸壳并拉紧尼龙绳；靠近时停手抬头看主角
	var crouch := 1.28 if watching else 1.10
	_person(ZHOU, GREEN, _face_player(ZHOU) if watching else 1, crouch)
	# 老周旧布帽帽檐
	var cap_y := ZHOU.y - 46.5 * crouch
	draw_rect(Rect2(ZHOU.x - 7.5 * crouch, cap_y, 15.0 * crouch, 3.6 * crouch), Color("#3c4b47"))
	var pull := 0.0 if watching else (sin(elapsed * 3.2) + 1.0) * 6.5
	var hand := ZHOU + Vector2(18.0 + pull, -28.0 + pull * 0.35)
	draw_line(ZHOU + Vector2(6, -32), hand, GREEN, 5, true)
	draw_circle(hand, 2.7, SKIN)
	draw_line(hand, stack + Vector2(0, -18), Color("#d9c8a6"), 1.5, true)

	ProceduralArt.label_pill(self, f, ZHOU + Vector2(-6, -64), "老周" + ("（正看着你）" if watching else ""), GOLD, 11)
	ProceduralArt.label_pill(self, f, stack + Vector2(20, -34), "硬纸壳堆", PAPER, 10)
	ProceduralArt.label_pill(self, f, stack + Vector2(2, 16), "尼龙绳", PAPER, 10)


func _draw_children(f: Font) -> void:
	var speed_mul := 0.65 if phase == 2 else 1.0
	var shirts: Array[Color] = [Color("#c28550"), Color("#5d8a85"), Color("#aa7485")]
	for index in range(3):
		var orbit := elapsed * 1.15 * speed_mul + float(index) * TAU / 3.0
		var point := PLAY + Vector2(cos(orbit) * 42.0, sin(orbit) * 15.0)
		var shirt: Color = shirts[index]
		var facing := 1 if sin(orbit) < 0.0 else -1
		_person(point, shirt, facing, 0.66, sin(elapsed * 14.0 * speed_mul + float(index)) * 3.0)
		var pin := point + Vector2(facing * 12, -36)
		draw_line(pin + Vector2(0, 15), pin, Color("#c2a887"), 1.6, true)
		draw_arc(pin, 7.6, 0.0, TAU, 16, Color(PAPER, 0.16), 1.2)
		for blade in range(4):
			var direction := Vector2.from_angle(elapsed * 4.2 * speed_mul + float(blade) * PI * 0.5 + float(index))
			var size := 7.8
			var color := Color("#ebd897") if blade % 2 == 0 else shirt.lightened(0.36)
			draw_colored_polygon(PackedVector2Array([pin, pin + direction * size, pin + direction.rotated(0.62) * size]), color)
		draw_circle(pin, 1.8, Color("#c85242"))
	ProceduralArt.label_pill(self, f, PLAY + Vector2(0, -58), "风车孩童", GOLD, 11)


func _draw_repairman(f: Font) -> void:
	_shadow(WU, 20)
	# 矮凳
	_box(Rect2(WU - Vector2(10, 13), Vector2(21, 12)), Color("#847461"))
	_person(WU - Vector2(0, 4), Color("#5c6386"), _face_player(WU) if player_position.distance_to(WU) < 95.0 else -1, 0.96)
	# 旧收音机（扬声器格栅 + 暖黄调频刻度窗）
	var radio := WU + Vector2(-34, -4)
	_shadow(radio, 16)
	_box(Rect2(radio - Vector2(14, 16), Vector2(28, 15)), Color("#6d5e4f"))
	draw_rect(Rect2(radio.x - 11, radio.y - 13, 11, 9), Color("#3d352e"))
	for gr in 3:
		draw_line(Vector2(radio.x - 10, radio.y - 11 + gr * 3), Vector2(radio.x - 1, radio.y - 11 + gr * 3), Color("#8c7c69"), 0.9)
	var led_alpha := 0.55 + 0.45 * sin(elapsed * 5.2)
	draw_rect(Rect2(radio.x + 2, radio.y - 13, 9, 5), Color(0.95, 0.78, 0.42, 0.40 + led_alpha * 0.45))
	draw_circle(radio + Vector2(7, -5), 2.1, OUTLINE)
	draw_line(radio + Vector2(9, -16), radio + Vector2(14, -29), Color("#c9c5af"), 1.6, true)
	# 微弱电波弧线
	if fposmod(elapsed * 1.6, 1.0) < 0.75:
		var pulse := fposmod(elapsed * 1.6, 1.0)
		draw_arc(radio + Vector2(14, -29), 5.0 + pulse * 8.0, -PI * 0.65, -PI * 0.15, 8, Color(GOLD, (1.0 - pulse) * 0.55), 1.2)
	var hand := WU + Vector2(-18, -28 + sin(elapsed * 3.6) * 2.8)
	draw_line(WU + Vector2(-3, -30), hand, Color("#5c6386"), 5, true)
	draw_line(hand, radio + Vector2(7, -14), Color("#d0c9b4"), 1.8, true)

	ProceduralArt.label_pill(self, f, WU + Vector2(2, -62), "吴叔", GOLD, 11)
	ProceduralArt.label_pill(self, f, radio + Vector2(-10, -34), "旧收音机", PAPER, 10)
	ProceduralArt.label_pill(self, f, WU + Vector2(36, 0), "矮凳", PAPER, 10)


func _person(foot: Vector2, shirt: Color, facing: int, scale_factor: float, step := 0.0) -> void:
	_shadow(foot, 11 * scale_factor)
	for index in range(2):
		var side := index * 2 - 1
		var ankle := foot + Vector2(side * (4 + step * 0.65) * scale_factor, 0)
		draw_line(foot + Vector2(side * 4, -15) * scale_factor, ankle, OUTLINE, 4 * scale_factor, true)
	draw_line(foot - Vector2(0, 18 * scale_factor), foot - Vector2(0, 33 * scale_factor), OUTLINE, 18 * scale_factor, true)
	draw_line(foot - Vector2(0, 19 * scale_factor), foot - Vector2(0, 32 * scale_factor), shirt, 15 * scale_factor, true)
	var head := foot + Vector2(facing * 1.5, -40) * scale_factor
	draw_circle(head, 8.6 * scale_factor, OUTLINE)
	draw_circle(head + Vector2(0, 1.6) * scale_factor, 6.6 * scale_factor, SKIN)
	draw_circle(head + Vector2(facing * 3, 1) * scale_factor, 0.9 * scale_factor, OUTLINE)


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
