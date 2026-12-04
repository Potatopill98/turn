extends Control

## 国庆七日日程手账与手绘老镇地图（按 M 或点击顶栏按钮随时打开，零强制传送）。
## 展示：10月2日~10月7日假期日历条、「转变」心境刻度、8 处连通地点与人物去向、今日可做日常与剧情线索条件。

signal closed
signal rest_slot_requested

const ThemeKit = preload("res://ui/theme.gd")
const UiChrome = preload("res://ui/ui_chrome.gd")
const HometownState = preload("res://town/hometown_state.gd")

var state: HometownState = null
var current_area: int = 0
var _font: Font = null
var _elapsed: float = 0.0
var _close_btn: Button = null
var _rest_btn: Button = null

const MAP_NODES: Array[Dictionary] = [
	{"area": 0, "pos": Vector2(108.0, 354.0), "short": "镇口中巴站"},
	{"area": 2, "pos": Vector2(166.0, 272.0), "short": "老宅客厅厨房"},
	{"area": 3, "pos": Vector2(166.0, 206.0), "short": "我的卧室(床)"},
	{"area": 1, "pos": Vector2(288.0, 354.0), "short": "小镇老街"},
	{"area": 4, "pos": Vector2(256.0, 272.0), "short": "老陈小卖部"},
	{"area": 6, "pos": Vector2(352.0, 272.0), "short": "旧游乐场"},
	{"area": 7, "pos": Vector2(442.0, 272.0), "short": "吴叔修理店"},
	{"area": 5, "pos": Vector2(560.0, 354.0), "short": "旧桥与车站"},
]

const MAP_EDGES: Array = [
	[0, 3], [3, 7], [1, 2],
]


func _ready() -> void:
	custom_minimum_size = Vector2(960.0, 600.0)
	size = Vector2(960.0, 600.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeKit.font()

	_close_btn = ThemeKit.make_button("合上手账 [M / Esc]", 13, 152.0, 32.0)
	_close_btn.position = Vector2(746.0, 44.0)
	_close_btn.pressed.connect(func() -> void:
		closed.emit()
	)
	add_child(_close_btn)

	_rest_btn = ThemeKit.make_button("在原地吹会风（推进时段）", 12, 270.0, 34.0)
	_rest_btn.position = Vector2(626.0, 514.0)
	_rest_btn.pressed.connect(func() -> void:
		rest_slot_requested.emit()
	)
	add_child(_rest_btn)


func bind_state(p_state: HometownState, p_area: int) -> void:
	state = p_state
	current_area = p_area
	if _rest_btn != null and state != null:
		var urgent: String = state.active_story_in_current_slot()
		if not urgent.is_empty():
			_rest_btn.disabled = true
			_rest_btn.text = "此刻有待推进剧情 · 暂不跳时段"
		elif state.slot >= HometownState.SLOT_NIGHT or (state.day >= 6 and state.dawn_eggs_received):
			_rest_btn.disabled = true
			_rest_btn.text = "夜深了 · 走回卧室睡觉"
		else:
			_rest_btn.disabled = false
			_rest_btn.text = "歇一会儿（→ %s）" % HometownState.SLOT_NAMES[mini(3, state.slot + 1)]
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var code: int = ke.physical_keycode if ke.physical_keycode else ke.keycode
	if code == KEY_ESCAPE or code == KEY_M:
		closed.emit()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if _font == null:
		_font = ThemeKit.font()
	draw_rect(Rect2(0.0, 0.0, 960.0, 600.0), Color(0.03, 0.04, 0.05, 0.86))
	var panel := Rect2(44.0, 28.0, 872.0, 544.0)
	draw_rect(panel, Color("#172025"))
	draw_rect(panel, ThemeKit.GOLD_DIM, false, 1.8)
	draw_rect(panel.grow(-4.0), Color(ThemeKit.GOLD_DIM, 0.22), false, 1.0)
	UiChrome.draw_corner_flourishes(self, panel, ThemeKit.GOLD, 11.0, 1.8)

	if state == null:
		return

	# 标题与七日日历条
	draw_string(_font, Vector2(72.0, 66.0), "国庆七日归乡手账 · 手绘老镇图", HORIZONTAL_ALIGNMENT_LEFT, 520.0, 21, ThemeKit.GOLD)
	draw_string(_font, Vector2(72.0, 90.0), "自由漫步老镇，不用被剧情推着走；想结束一天时，自己走回老宅卧室上床休息。", HORIZONTAL_ALIGNMENT_LEFT, 660.0, 12, ThemeKit.PAPER_DIM)

	for d_idx in range(1, 7):
		var bx: float = 72.0 + float(d_idx - 1) * 136.0
		var cal_r := Rect2(bx, 102.0, 128.0, 44.0)
		var is_cur: bool = d_idx == state.day
		var is_past: bool = d_idx < state.day
		var bg: Color = Color("#3a3222") if is_cur else (Color("#1d272c") if is_past else Color("#141b20"))
		draw_rect(cal_r, bg)
		draw_rect(cal_r, ThemeKit.GOLD if is_cur else Color(ThemeKit.GOLD_DIM, 0.35), false, 1.8 if is_cur else 1.0)
		var d_title: String = "%s · 第%d天" % [HometownState.DAY_DATES[d_idx], d_idx]
		draw_string(_font, Vector2(bx + 8.0, 120.0), d_title, HORIZONTAL_ALIGNMENT_LEFT, 114.0, 12, UiChrome.GOLD_BRIGHT if is_cur else ThemeKit.PAPER)
		var d_sub: String = state.slot_label() if is_cur else ("已度过" if is_past else ("返程日" if d_idx == 6 else "未到"))
		draw_string(_font, Vector2(bx + 8.0, 138.0), d_sub, HORIZONTAL_ALIGNMENT_LEFT, 114.0, 11, ThemeKit.GOLD if is_cur else Color("#8fa0a8"))

	# 左侧：连通手绘镇图 (72..612, 160..438)
	var map_r := Rect2(72.0, 158.0, 540.0, 282.0)
	draw_rect(map_r, Color("#11181c"))
	draw_rect(map_r, Color(ThemeKit.GOLD_DIM, 0.45), false, 1.3)
	draw_string(_font, Vector2(86.0, 178.0), "老镇东西长街总览（自西向东与实际步行路线完全一致）", HORIZONTAL_ALIGNMENT_LEFT, 420.0, 12, ThemeKit.GOLD)

	# 东端河道、旧桥与老街东西干道
	draw_rect(Rect2(498.0, 186.0, 36.0, 248.0), Color("#192c38", 0.62))
	draw_line(Vector2(498.0, 186.0), Vector2(498.0, 434.0), Color("#3c5666", 0.45), 1.0)
	draw_line(Vector2(534.0, 186.0), Vector2(534.0, 434.0), Color("#3c5666", 0.45), 1.0)
	draw_line(Vector2(108.0, 354.0), Vector2(560.0, 354.0), Color("#4f585c", 0.70), 8.0)
	draw_line(Vector2(496.0, 347.0), Vector2(536.0, 347.0), Color(ThemeKit.GOLD_DIM, 0.72), 1.5)
	draw_line(Vector2(496.0, 361.0), Vector2(536.0, 361.0), Color(ThemeKit.GOLD_DIM, 0.72), 1.5)

	for edge in MAP_EDGES:
		var a_node: Dictionary = MAP_NODES[int(edge[0])] as Dictionary
		var b_node: Dictionary = MAP_NODES[int(edge[1])] as Dictionary
		draw_line(a_node["pos"] as Vector2, b_node["pos"] as Vector2, Color(ThemeKit.GOLD_DIM, 0.55), 2.0, true)
	for node_d in MAP_NODES:
		var a_id_br: int = int(node_d["area"])
		if a_id_br in [2, 4, 6, 7]:
			var np: Vector2 = node_d["pos"] as Vector2
			draw_line(np, Vector2(np.x, 354.0), Color(ThemeKit.GOLD_DIM, 0.55), 2.0, true)

	var markers: Dictionary = state.get_area_markers()
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 4.5)
	for node_d in MAP_NODES:
		var a_id: int = int(node_d["area"])
		var p: Vector2 = node_d["pos"] as Vector2
		var pg_locked: bool = (a_id == 6 and not state.is_playground_unlocked())
		var short_name: String = "旧游乐场(锁)" if pg_locked else str(node_d["short"])
		var info: Dictionary = markers.get(a_id, {}) as Dictionary
		var has_story: bool = (not pg_locked) and (not str(info.get("story", "")).is_empty())
		var has_daily: bool = (not pg_locked) and (not str(info.get("daily", "")).is_empty())
		var is_here: bool = a_id == current_area

		if is_here:
			draw_circle(p, 15.0 + pulse * 3.0, Color(UiChrome.SAGE, 0.28))
		if has_story:
			draw_circle(p, 12.0 + pulse * 2.5, Color(ThemeKit.GOLD, 0.24))
		draw_circle(p, 8.5, Color("#2c3438") if pg_locked else (UiChrome.SAGE if is_here else (ThemeKit.GOLD if has_story else Color("#46555c"))))
		draw_circle(p, 8.5, Color("#566066") if pg_locked else (ThemeKit.PAPER if is_here else Color("#12181c")), false, 1.5)
		if pg_locked:
			draw_string(_font, Vector2(p.x - 4.0, p.y + 4.0), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#7c878d"))
		elif has_story:
			draw_string(_font, Vector2(p.x - 3.0, p.y + 4.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#11171b"))
		elif has_daily:
			draw_string(_font, Vector2(p.x - 5.0, p.y + 4.0), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeKit.PAPER)
		var tw: float = _font.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(p.x - tw * 0.5 - 4.0, p.y + 12.0, tw + 8.0, 16.0), Color(0.08, 0.11, 0.13, 0.90))
		draw_string(_font, Vector2(p.x - tw * 0.5, p.y + 24.0), short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#737f86") if pg_locked else (UiChrome.GOLD_BRIGHT if is_here else ThemeKit.PAPER))

	draw_string(_font, Vector2(86.0, 428.0), "● 青圈：当前所在    ! 金点：可触发剧情线索    ★ 星标：随时可玩日常小游戏", HORIZONTAL_ALIGNMENT_LEFT, 510.0, 11, Color("#a9b8bd"))

	# 右侧：当前人物去向 + 「转变」心境刻度 (626..896, 158..500)
	var right_r := Rect2(626.0, 158.0, 270.0, 342.0)
	draw_rect(right_r, Color("#12191e"))
	draw_rect(right_r, Color(ThemeKit.GOLD_DIM, 0.45), false, 1.2)
	draw_string(_font, Vector2(640.0, 180.0), "「转变」心境与假期刻度", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 13, ThemeKit.GOLD)
	draw_string(_font, Vector2(640.0, 200.0), "当前心境：" + state.mood_label(), HORIZONTAL_ALIGNMENT_LEFT, 240.0, 12, ThemeKit.PAPER)
	var bar_bg := Rect2(640.0, 210.0, 240.0, 12.0)
	draw_rect(bar_bg, Color("#243038"))
	var relax_ratio: float = clampf(1.0 - float(state.tension) / 100.0, 0.05, 1.0)
	draw_rect(Rect2(bar_bg.position.x, bar_bg.position.y, bar_bg.size.x * relax_ratio, bar_bg.size.y), UiChrome.SAGE.lerp(ThemeKit.GOLD, relax_ratio))
	draw_rect(bar_bg, ThemeKit.GOLD_DIM, false, 1.0)
	draw_string(_font, Vector2(640.0, 236.0), "狼城紧绷", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8fa0a8"))
	draw_string(_font, Vector2(838.0, 236.0), "老镇松弛", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeKit.GOLD)

	draw_line(Vector2(640.0, 248.0), Vector2(880.0, 248.0), Color(ThemeKit.GOLD_DIM, 0.30), 1.0)
	draw_string(_font, Vector2(640.0, 268.0), "此刻老镇街坊动向（" + state.slot_label() + "）", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 13, ThemeKit.GOLD)
	var sched: Dictionary = state.get_npc_schedule()
	var npc_rows: Array = [
		["妈妈", "mama"],
		["老陈", "chen"],
		["陈小满", "xiaoman"],
		["老周", "zhou"],
		["吴叔", "wu"],
		["孩子们", "kids"],
	]
	for ri in npc_rows.size():
		var pair: Array = npc_rows[ri] as Array
		var key: String = str(pair[1])
		var info: Dictionary = sched.get(key, {}) as Dictionary
		var ry: float = 290.0 + float(ri) * 32.0
		draw_string(_font, Vector2(640.0, ry), str(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, 54.0, 12, ThemeKit.GOLD)
		draw_string(_font, Vector2(688.0, ry), str(info.get("desc", "在镇上某处")), HORIZONTAL_ALIGNMENT_LEFT, 198.0, 11, ThemeKit.PAPER_DIM)

	# 底部栏：日常小游戏战绩与当前引导（左列对齐 72..612，与右列零重叠）
	var bot_r := Rect2(72.0, 452.0, 540.0, 96.0)
	draw_rect(bot_r, Color("#11171b"))
	draw_rect(bot_r, Color(ThemeKit.GOLD_DIM, 0.42), false, 1.2)
	draw_string(_font, Vector2(86.0, 474.0), "当前心头惦记：" + state.current_gentle_objective().split("（")[0], HORIZONTAL_ALIGNMENT_LEFT, 512.0, 13, UiChrome.GOLD_BRIGHT)
	var stats_a: String = "打水漂最高 %d 漂 · 帮妈炒菜 %d 次 · 捆纸壳 %d 次" % [state.stone_skip_best, state.cook_mama_count, state.zhou_cardboard_count]
	var stats_b: String = "帮陈叔理货 %d 次 · 收音机 %d/4 · 转风车 %d 分 · 日记 %d 篇" % [state.chen_stock_count, state.radio_tuned_ids.size(), state.pinwheel_best, state.diary_entries.size()]
	draw_string(_font, Vector2(86.0, 502.0), stats_a, HORIZONTAL_ALIGNMENT_LEFT, 512.0, 12, ThemeKit.PAPER)
	draw_string(_font, Vector2(86.0, 526.0), stats_b, HORIZONTAL_ALIGNMENT_LEFT, 512.0, 12, Color("#bed0c4"))
