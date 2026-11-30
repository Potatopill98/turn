extends RefCounted

## 《Turn（转变）》国庆七日自由探索老镇核心状态机（10月2日 ~ 10月7日）。
## 负责：柔和时段制（清晨/午后/傍晚/深夜）、NPC 每日动态日程、五款日常小游戏记录、
## 主角「转变」心境刻度（狼城紧绷 <-> 老镇呼吸）、按天与条件解锁的主线/梦境，以及存读档序列化。

const SLOT_MORNING := 0
const SLOT_AFTERNOON := 1
const SLOT_DUSK := 2
const SLOT_NIGHT := 3

const SLOT_NAMES: Array[String] = ["清晨", "午后", "傍晚", "深夜"]
const DAY_DATES: Array[String] = [
	"",
	"10月2日",
	"10月3日",
	"10月4日",
	"10月5日",
	"10月6日",
	"10月7日",
]
const DAY_THEMES: Array[String] = [
	"",
	"归乡 · 初回老街",
	"寻迹 · 出城记与旧物",
	"晨帘 · 白昼游乐场",
	"提灯 · 街灯与折光",
	"街尾 · 修理店与告别",
	"归期 · 老宅晨离",
]

const AREA_NAMES: Array[String] = [
	"镇口 · 中巴站",
	"小镇老街",
	"老宅 · 院子与客厅厨房",
	"老宅 · 我的卧室",
	"老陈小卖部（前店与内宅）",
	"镇东旧桥 · 河岸与车站",
	"旧游乐场",
	"街尾 · 吴叔修理店",
	"梦境 · 陈守业的二十岁",
	"梦境 · 周德海与阳光下的秋千",
	"梦境 · 吴长庚的青灰土路",
	"尾声 · 狼城罐头厂四号流水线",
]

const RADIO_STATIONS: Array[Dictionary] = [
	{
		"id": "weather",
		"freq": 91.4,
		"name": "老镇气象台",
		"tag": "本地 FM 91.4",
		"lines": [
			"「各位街坊早安，国庆期间老镇多云转晴，傍晚河边风凉，晾晒被单记得早点收。」",
			"「镇东老桥石阶有露水，早起买菜的大爷大妈慢着点走。」",
		],
	},
	{
		"id": "oldies",
		"freq": 96.8,
		"name": "1998 怀旧金曲",
		"tag": "金曲 FM 96.8",
		"lines": [
			"「沙沙电流声里飘出一段清亮木吉他前奏——像是很多年前谁在夏夜天台哼过的老调。」",
			"「吴叔听见这曲子，手里的电烙铁停了半拍，又继续低头点锡。」",
		],
	},
	{
		"id": "wolf_city",
		"freq": 102.2,
		"name": "狼城交通与职场快讯",
		"tag": "狼城 FM 102.2",
		"lines": [
			"「三号线早高峰客流突破峰值，请乘客抓稳扶好；假日加班补贴与返程高速车流持续走高……」",
			"「语速又快又紧，听得人下意识想摸一下兜里没电的手机。你慢慢把旋钮转开了。」",
		],
	},
	{
		"id": "midnight",
		"freq": 106.5,
		"name": "夜班车点歌台",
		"tag": "深夜 FM 106.5",
		"lines": [
			"「主持人声音很轻：『给所有坐长途车回小城的人——就算走不远，也允许自己先歇两天。』」",
			"「电流声像夏末的蝉鸣，在修理店满墙零件间缓缓散开。」",
		],
	},
]

# 核心时间与「转变」心境
var day: int = 1 # 1..6 (10月2日 ~ 10月7日)
var slot: int = SLOT_AFTERNOON
var tension: int = 78 # 0..100: 越高越紧绷(狼城惯性)，越低越松弛(老镇呼吸)
var warmth_mama: int = 0
var warmth_chen: int = 0
var warmth_zhou: int = 0
var warmth_wu: int = 0
var warmth_town: int = 0

# 日常小游戏统计与成就记录
var stone_skip_best: int = 0
var stone_skip_plays: int = 0
var cook_mama_count: int = 0
var zhou_cardboard_count: int = 0
var chen_stock_count: int = 0
var radio_tuned_ids: Array[String] = []
var pinwheel_best: int = 0
var pinwheel_plays: int = 0
var diary_days_written: Array[int] = []
var diary_entries: Array[String] = []
var today_activities: int = 0

# 主线事件与自由进度标志（无强制瞬移，全由条件触发）
var arrived_home: bool = false
var sign_seen: bool = false
var footprints_seen: bool = false
var clock_glitched: bool = false
var diary_read: bool = false
var watch_taken: bool = false
var met_chen: bool = false
var met_zhou: bool = false
var met_wu: bool = false
var met_kids: bool = false

# 陈家父女线（第一幕）
var salt_errand_started: bool = false
var shop_slam_seen: bool = false
var shop_chen_talked: bool = false
var bridge_xiaoman_talked: bool = false
var forgot_salt_dinner_done: bool = false
var chen_dream_done: bool = false
var chen_morning_resolved: bool = false
var chen_ending_id: String = "" # reread_give / reread_keep / unreread_give / unreread_keep / no_letter

# 老周线（第二幕）
var playground_day_visited: bool = false
var zhou_shed_noticed: bool = false
var night_clink_heard: bool = false
var zhou_night_discovered: bool = false
var zhou_circuit_done: bool = false
var zhou_mirrors_done: bool = false
var zhou_choice_done: bool = false
var zhou_ending_id: String = "" # A_silent / B_reveal
var zhou_dream_done: bool = false

# 吴叔与唐棠线（第三幕）
var recorder_found: bool = false
var wu_tape_spotted: bool = false
var wu_repair_done: bool = false
var tang_farewell_done: bool = false
var wu_dream_done: bool = false

# 尾声（第5夜 -> 第6晨 -> 狼城）
var mama_phone_heard: bool = false
var moon_watch_decided: bool = false
var dawn_eggs_received: bool = false
var factory_steps: int = 0
var finale_done: bool = false

# 当晚入睡将触发的梦境队列
var pending_dream: String = "" # "" / "chen" / "zhou" / "wu"


func reset() -> void:
	day = 1
	slot = SLOT_AFTERNOON
	tension = 78
	warmth_mama = 0
	warmth_chen = 0
	warmth_zhou = 0
	warmth_wu = 0
	warmth_town = 0
	stone_skip_best = 0
	stone_skip_plays = 0
	cook_mama_count = 0
	zhou_cardboard_count = 0
	chen_stock_count = 0
	radio_tuned_ids.clear()
	pinwheel_best = 0
	pinwheel_plays = 0
	diary_days_written.clear()
	diary_entries.clear()
	today_activities = 0

	arrived_home = false
	sign_seen = false
	footprints_seen = false
	clock_glitched = false
	diary_read = false
	watch_taken = false
	met_chen = false
	met_zhou = false
	met_wu = false
	met_kids = false

	salt_errand_started = false
	shop_slam_seen = false
	shop_chen_talked = false
	bridge_xiaoman_talked = false
	forgot_salt_dinner_done = false
	chen_dream_done = false
	chen_morning_resolved = false
	chen_ending_id = ""

	playground_day_visited = false
	zhou_shed_noticed = false
	night_clink_heard = false
	zhou_night_discovered = false
	zhou_circuit_done = false
	zhou_mirrors_done = false
	zhou_choice_done = false
	zhou_ending_id = ""
	zhou_dream_done = false

	recorder_found = false
	wu_tape_spotted = false
	wu_repair_done = false
	tang_farewell_done = false
	wu_dream_done = false

	mama_phone_heard = false
	moon_watch_decided = false
	dawn_eggs_received = false
	factory_steps = 0
	finale_done = false
	pending_dream = ""


func date_label() -> String:
	return DAY_DATES[clampi(day, 1, 6)]


func slot_label() -> String:
	return SLOT_NAMES[clampi(slot, 0, 3)]


func day_theme() -> String:
	return DAY_THEMES[clampi(day, 1, 6)]


func days_until_return() -> int:
	return maxi(0, 6 - day)


func hud_time_summary() -> String:
	var rem: int = days_until_return()
	var rem_txt: String = "今日返程" if rem == 0 else ("距返程 %d 天" % rem)
	return "%s · 第%d天 · %s · %s" % [date_label(), day, slot_label(), rem_txt]


func mood_label() -> String:
	if tension >= 66:
		return "狼城惯性 · 紧绷"
	if tension >= 42:
		return "渐慢下来 · 喘口气"
	if tension >= 20:
		return "融入老镇 · 松弛"
	return "看见彼此 · 澄明"


func relax_tension(delta_relax: int) -> void:
	tension = clampi(tension - delta_relax, 6, 95)


func advance_slot(allow_to_night: bool = true) -> bool:
	var cap: int = SLOT_NIGHT if allow_to_night else SLOT_DUSK
	if slot < cap:
		slot += 1
		return true
	return false


func sleep_to_next_day() -> String:
	## 玩家自己走回卧室上床睡觉：若已酝酿人物梦境则先入梦，随后迎来次日清晨。
	var dream_to_play: String = _resolve_pending_dream()
	if day < 6:
		day += 1
	slot = SLOT_MORNING
	today_activities = 0
	return dream_to_play


func _resolve_pending_dream() -> String:
	if not pending_dream.is_empty():
		var d: String = pending_dream
		pending_dream = ""
		return d
	if not chen_dream_done and (bridge_xiaoman_talked and day >= 2):
		return "chen"
	if not zhou_dream_done and zhou_choice_done:
		return "zhou"
	if not wu_dream_done and tang_farewell_done:
		return "wu"
	return ""


func can_trigger_salt_errand() -> bool:
	return arrived_home and watch_taken and not salt_errand_started and (slot >= SLOT_DUSK or (met_chen and met_wu))


func can_investigate_chen_home() -> bool:
	return bridge_xiaoman_talked and not chen_morning_resolved


func can_trigger_chen_morning_farewell() -> bool:
	return chen_dream_done and not chen_morning_resolved and slot <= SLOT_AFTERNOON


func can_trigger_night_clink() -> bool:
	return playground_day_visited and not zhou_choice_done and slot == SLOT_NIGHT


func can_find_old_recorder() -> bool:
	return (zhou_dream_done or day >= 5) and not recorder_found


func can_trigger_epilogue_phone() -> bool:
	return wu_dream_done and not mama_phone_heard and slot == SLOT_NIGHT


func can_leave_for_wolf_city() -> bool:
	return dawn_eggs_received and day >= 6


func active_story_in_current_slot() -> String:
	## 返回当前时段正待推进的关键剧情描述；非空时禁止通过「歇一会儿」或小游戏误跳过时段。
	if can_trigger_salt_errand():
		return "老宅厨房 · 听妈妈嘱咐去小卖部买盐"
	if salt_errand_started and not shop_slam_seen:
		return "老陈小卖部 · 买盐（正撞见父女争执）"
	if shop_slam_seen and not bridge_xiaoman_talked:
		return "镇东旧桥 · 找抱吉他的陈小满"
	if bridge_xiaoman_talked and not forgot_salt_dinner_done:
		return "老宅客厅 · 吃晚饭（忘了买盐）"
	if can_trigger_chen_morning_farewell():
		return "老陈小卖部门前 · 与清晨出发的陈小满道别"
	if slot == SLOT_NIGHT and playground_day_visited and not zhou_choice_done:
		return "旧游乐场 · 深夜提灯人与路灯电路"
	if recorder_found and not wu_repair_done and slot != SLOT_NIGHT:
		return "吴叔修理店 · 检修磕角旧录音机"
	if wu_repair_done and not tang_farewell_done and slot != SLOT_NIGHT:
		return "吴叔修理店 · 唐棠正坐在店里告别"
	if can_trigger_epilogue_phone():
		return "老宅客厅 · 听妈妈虚掩门缝里的低语"
	if mama_phone_heard and not moon_watch_decided:
		return "我的卧室 · 月光下端详慢走旧手表"
	if day == 6 and not dawn_eggs_received:
		return "老宅门口 · 10月7日清晨与妈妈道别"
	if can_leave_for_wolf_city() and not finale_done:
		return "镇口中巴站 · 返程中巴正在等候"
	return ""


func has_urgent_story_now() -> bool:
	return not active_story_in_current_slot().is_empty()


func npc_has_pending_story(npc_id: String) -> bool:
	## 精确按角色判定当前是否有待推进剧情：有剧情时该角色不显示任何小游戏选项。
	match npc_id:
		"mama":
			return can_trigger_salt_errand() or (bridge_xiaoman_talked and not forgot_salt_dinner_done) or can_trigger_epilogue_phone() or (day == 6 and not dawn_eggs_received)
		"chen":
			return (salt_errand_started and not shop_slam_seen) or can_trigger_chen_morning_farewell()
		"xiaoman":
			return (shop_slam_seen and not bridge_xiaoman_talked) or can_trigger_chen_morning_farewell()
		"zhou":
			return (chen_morning_resolved and not playground_day_visited) or (slot == SLOT_NIGHT and playground_day_visited and not zhou_choice_done)
		"wu":
			return (recorder_found and not wu_repair_done) or (wu_repair_done and not tang_farewell_done)
		_:
			return false


func can_minigame_advance_slot() -> bool:
	## 小游戏可以温和推进一格时段（清晨→午后→傍晚），但严格护栏保证绝不干涉或跳过任何正常剧情。
	if has_urgent_story_now():
		return false
	if day >= 6:
		return false
	if slot >= SLOT_DUSK:
		return false
	# 第1天午后在老街初见陈叔和吴叔前，不把午后推掉影响初见
	if day == 1 and slot == SLOT_AFTERNOON and not (met_chen and met_wu):
		return false
	# 陈家线收束后、初访白天游乐场前，不把午后推掉影响老周白昼初遇
	if chen_morning_resolved and not playground_day_visited and slot == SLOT_AFTERNOON:
		return false
	return true


func total_minigame_plays() -> int:
	return stone_skip_plays + cook_mama_count + zhou_cardboard_count + chen_stock_count + radio_tuned_ids.size() + pinwheel_plays


func get_area_markers() -> Dictionary:
	## 返回每个区域的动态标注 {area_idx: {"story": String, "daily": String}}，供日程地图(M)与自由引导使用。
	var m: Dictionary = {}
	for i in 8:
		m[i] = {"story": "", "daily": ""}

	# 日常小游戏常驻标记（按时段动态变化；该角色当前有待推进剧情时不展示其小游戏标注）
	if slot != SLOT_NIGHT:
		if not npc_has_pending_story("xiaoman"):
			(m[5] as Dictionary)["daily"] = "★ 河岸打水漂"
		(m[1] as Dictionary)["daily"] = "★ 迎风转风车" if npc_has_pending_story("zhou") else "★ 捆纸壳 / 迎风转风车"
		if not npc_has_pending_story("wu"):
			(m[7] as Dictionary)["daily"] = "★ 调老收音机"
		if not npc_has_pending_story("chen"):
			(m[4] as Dictionary)["daily"] = "★ 帮陈叔理货"
	if slot in [SLOT_MORNING, SLOT_DUSK] and not npc_has_pending_story("mama"):
		(m[2] as Dictionary)["daily"] = "★ 帮妈妈炒菜"
	if slot == SLOT_NIGHT:
		(m[3] as Dictionary)["daily"] = "★ 写日记 / 上床休息"
	else:
		(m[3] as Dictionary)["daily"] = "★ 写假期日记 / 歇一会"

	# 主线故事线索标记（完全基于当前条件，不强制传送）
	if not arrived_home or not watch_taken:
		(m[2] as Dictionary)["story"] = "! 回老宅放包、看墙钟与旧日记"
		(m[3] as Dictionary)["story"] = "! 书桌旧日记与抽屉旧手表"
	elif not salt_errand_started:
		if not met_chen or not met_wu:
			(m[1] as Dictionary)["story"] = "! 午后老街散步（拜访陈叔、老周、吴叔）"
		else:
			(m[2] as Dictionary)["story"] = "! 傍晚回老宅厨房找妈妈"
	elif not shop_slam_seen or not shop_chen_talked:
		(m[4] as Dictionary)["story"] = "! 去老陈小卖部买盐"
	elif not bridge_xiaoman_talked:
		(m[5] as Dictionary)["story"] = "! 去镇东旧桥找抱吉他的陈小满"
	elif not forgot_salt_dinner_done:
		(m[2] as Dictionary)["story"] = "! 走回老宅吃晚饭（忘了买盐）"
	elif not chen_dream_done:
		if day == 1:
			(m[3] as Dictionary)["story"] = "! 回卧室上床休息（进入10月3日）"
		else:
			(m[4] as Dictionary)["story"] = "! 调查小卖部内宅与陈守业房间的四件旧物"
			if TurnState.has_flag("a1_station_unlocked"):
				(m[5] as Dictionary)["story"] = "! 去老镇车站售票处查 2023-08-17 记录"
			if slot == SLOT_NIGHT or _chen_clues_ready_count() >= 4:
				(m[3] as Dictionary)["story"] = "! 线索已渐明，回卧室睡觉（触发梦境）"
	elif not chen_morning_resolved:
		(m[4] as Dictionary)["story"] = "! 清早去小卖部门前见背着吉他的陈小满"
	elif not playground_day_visited:
		(m[6] as Dictionary)["story"] = "! 午后逛逛锈蚀的旧游乐场"
	elif not zhou_night_discovered:
		if slot < SLOT_NIGHT:
			(m[3] as Dictionary)["story"] = "! 自由活动后回房歇息至深夜"
			(m[1] as Dictionary)["story"] = "! 废品站帮老周理纸壳，也可自由逛街"
		else:
			(m[6] as Dictionary)["story"] = "! 循着深夜金属声前往旧游乐场"
	elif not zhou_choice_done:
		if slot < SLOT_NIGHT:
			(m[3] as Dictionary)["story"] = "! 白天可自由玩日常小游戏，入夜再去游乐场"
		else:
			(m[6] as Dictionary)["story"] = "! 夜间修通电路箱并借镜面照亮歪角警示牌"
	elif not zhou_dream_done:
		(m[3] as Dictionary)["story"] = "! 走回老宅卧室休息（老周的梦）"
	elif not recorder_found:
		(m[3] as Dictionary)["story"] = "! 翻看卧室东柜里的磕角旧录音机"
	elif not tang_farewell_done:
		(m[7] as Dictionary)["story"] = "! 带旧录音机去街尾吴叔修理店"
	elif not wu_dream_done:
		(m[3] as Dictionary)["story"] = "! 告别后走回老宅卧室休息（吴长庚的梦）"
	elif not mama_phone_heard:
		(m[2] as Dictionary)["story"] = "! 深夜起夜，听见妈妈虚掩房门里的低语"
	elif not moon_watch_decided:
		(m[3] as Dictionary)["story"] = "! 在卧室月光下端详慢走的旧手表"
	elif not dawn_eggs_received:
		if day < 6:
			(m[3] as Dictionary)["story"] = "! 上床睡到 10月7日 清晨"
		else:
			(m[2] as Dictionary)["story"] = "! 10月7日清晨 · 门口与妈妈道别"
	elif not finale_done:
		(m[0] as Dictionary)["story"] = "! 走到镇口中巴站，乘车回狼城"
	return m


func _chen_clues_ready_count() -> int:
	var n: int = 0
	if TurnState.has_flag("puzzle_signup_done"): n += 1
	if TurnState.has_flag("a1_mat_savings"): n += 1
	if TurnState.has_flag("rehearsal_notice_read"): n += 1
	if TurnState.has_flag("youth_memory_unlocked"): n += 1
	return n


func current_gentle_objective() -> String:
	var markers: Dictionary = get_area_markers()
	var priority: Array[int] = [2, 3, 4, 5, 6, 7, 1, 0]
	for a_idx: int in priority:
		var info: Dictionary = markers[a_idx] as Dictionary
		var st: String = str(info.get("story", ""))
		if not st.is_empty():
			return st.trim_prefix("! ").strip_edges() + "（按 M 看全镇地图与日常小游戏）"
	return "在老镇自由散步，随时按 M 查看七日日程与日常小游戏"


func get_npc_schedule() -> Dictionary:
	## 返回当前 (day, slot) 下老镇主要人物的所在区域与行为状态（类似星露谷动态作息）。
	var sched: Dictionary = {}
	# 妈妈：清晨与傍晚（以及买盐委托触发后）在老宅厨房；午后上班不在家（Day 6 清晨在老宅门口送行）；深夜在房内
	if day == 6 and slot == SLOT_MORNING:
		sched["mama"] = {"area": 2, "pose": "threshold", "desc": "系着围裙站在老宅门槛边"}
	elif slot in [SLOT_MORNING, SLOT_DUSK] or can_trigger_salt_errand():
		sched["mama"] = {"area": 2, "pose": "kitchen", "desc": "拎菜回来了，在厨房灶台边忙活"}
	elif slot == SLOT_AFTERNOON:
		sched["mama"] = {"area": -1, "pose": "work", "desc": "出门上班去了（傍晚回家）"}
	else:
		sched["mama"] = {"area": 2, "pose": "door_slit", "desc": "在房里歇息（门虚掩着）"}

	# 老陈：白天与傍晚在小卖部前店（Day 1 午后在老街店口摇蒲扇）；深夜拉下半截卷帘门
	if day == 1 and slot == SLOT_AFTERNOON and not salt_errand_started:
		sched["chen"] = {"area": 1, "pose": "street_front", "desc": "在小卖部门口摇着蒲扇听收音机"}
	elif slot != SLOT_NIGHT or (salt_errand_started and not shop_chen_talked):
		sched["chen"] = {"area": 4, "pose": "counter", "desc": "守在老陈小卖部柜台后"}
	else:
		sched["chen"] = {"area": 4, "pose": "closed", "desc": "拉下了小卖部卷帘门"}

	# 陈小满：争执夜在镇东旧桥；Day 2 在小卖部内宅客厅；Day 3 清早站在门前；之后根据去留更新
	if shop_slam_seen and not bridge_xiaoman_talked:
		sched["xiaoman"] = {"area": 5, "pose": "bridge_guitar", "desc": "抱着吉他坐在镇东旧桥栏杆上"}
	elif bridge_xiaoman_talked and not chen_morning_resolved:
		sched["xiaoman"] = {"area": 4, "pose": "morning_front" if chen_dream_done else "living", "desc": "背着吉他在门前等你说句话" if chen_dream_done else "在客厅里压平《出城记》谱子"}
	else:
		sched["xiaoman"] = {"area": -1, "pose": "away", "desc": "出门练琴或已踏上自己的路"}

	# 老周：清晨/午后在废品站捋纸壳（Day 3 午后在白天游乐场捡零件）；深夜在旧游乐场提灯修灯
	if slot == SLOT_NIGHT and playground_day_visited:
		sched["zhou"] = {"area": 6, "pose": "night_lantern", "desc": "咬着手电在旧游乐场暗处修路灯"}
	elif (day == 3 or (chen_morning_resolved and not playground_day_visited)) and slot == SLOT_AFTERNOON:
		sched["zhou"] = {"area": 6, "pose": "day_parts", "desc": "蹲在旧游乐场角落捡零件"}
	else:
		sched["zhou"] = {"area": 1, "pose": "scrap_yard", "desc": "蹲在废品站门口低头捋纸壳"}

	# 吴叔：Day 1 午后在街尾店门口；其余白天/傍晚在修理店工作台；深夜歇业
	if day == 1 and slot == SLOT_AFTERNOON and not salt_errand_started:
		sched["wu"] = {"area": 1, "pose": "street_bench", "desc": "坐在修理店门口矮凳拧旧收音机"}
	elif slot != SLOT_NIGHT:
		sched["wu"] = {"area": 7, "pose": "workbench", "desc": "戴着厚眼镜在修理台点电烙铁"}
	else:
		sched["wu"] = {"area": -1, "pose": "rest", "desc": "店门合上，里面灯熄了"}

	# 孩子们：清晨/午后在街心空地追风车，傍晚/夜回家吃饭
	if slot in [SLOT_MORNING, SLOT_AFTERNOON]:
		sched["kids"] = {"area": 1, "pose": "square_play", "desc": "举着彩色风车在街心空地追跑"}
	else:
		sched["kids"] = {"area": -1, "pose": "home", "desc": "被家长叫回家吃饭了"}

	return sched


func to_dict() -> Dictionary:
	return {
		"day": day,
		"slot": slot,
		"tension": tension,
		"warmth_mama": warmth_mama,
		"warmth_chen": warmth_chen,
		"warmth_zhou": warmth_zhou,
		"warmth_wu": warmth_wu,
		"warmth_town": warmth_town,
		"stone_skip_best": stone_skip_best,
		"stone_skip_plays": stone_skip_plays,
		"cook_mama_count": cook_mama_count,
		"zhou_cardboard_count": zhou_cardboard_count,
		"chen_stock_count": chen_stock_count,
		"radio_tuned_ids": radio_tuned_ids.duplicate(),
		"pinwheel_best": pinwheel_best,
		"pinwheel_plays": pinwheel_plays,
		"diary_days_written": diary_days_written.duplicate(),
		"diary_entries": diary_entries.duplicate(),
		"today_activities": today_activities,
		"arrived_home": arrived_home,
		"sign_seen": sign_seen,
		"footprints_seen": footprints_seen,
		"clock_glitched": clock_glitched,
		"diary_read": diary_read,
		"watch_taken": watch_taken,
		"met_chen": met_chen,
		"met_zhou": met_zhou,
		"met_wu": met_wu,
		"met_kids": met_kids,
		"salt_errand_started": salt_errand_started,
		"shop_slam_seen": shop_slam_seen,
		"shop_chen_talked": shop_chen_talked,
		"bridge_xiaoman_talked": bridge_xiaoman_talked,
		"forgot_salt_dinner_done": forgot_salt_dinner_done,
		"chen_dream_done": chen_dream_done,
		"chen_morning_resolved": chen_morning_resolved,
		"chen_ending_id": chen_ending_id,
		"playground_day_visited": playground_day_visited,
		"zhou_shed_noticed": zhou_shed_noticed,
		"night_clink_heard": night_clink_heard,
		"zhou_night_discovered": zhou_night_discovered,
		"zhou_circuit_done": zhou_circuit_done,
		"zhou_mirrors_done": zhou_mirrors_done,
		"zhou_choice_done": zhou_choice_done,
		"zhou_ending_id": zhou_ending_id,
		"zhou_dream_done": zhou_dream_done,
		"recorder_found": recorder_found,
		"wu_tape_spotted": wu_tape_spotted,
		"wu_repair_done": wu_repair_done,
		"tang_farewell_done": tang_farewell_done,
		"wu_dream_done": wu_dream_done,
		"mama_phone_heard": mama_phone_heard,
		"moon_watch_decided": moon_watch_decided,
		"dawn_eggs_received": dawn_eggs_received,
		"factory_steps": factory_steps,
		"finale_done": finale_done,
		"pending_dream": pending_dream,
	}


func from_dict(d: Dictionary) -> void:
	reset()
	day = clampi(int(d.get("day", 1)), 1, 6)
	slot = clampi(int(d.get("slot", SLOT_AFTERNOON)), 0, 3)
	tension = clampi(int(d.get("tension", 78)), 0, 100)
	warmth_mama = int(d.get("warmth_mama", 0))
	warmth_chen = int(d.get("warmth_chen", 0))
	warmth_zhou = int(d.get("warmth_zhou", 0))
	warmth_wu = int(d.get("warmth_wu", 0))
	warmth_town = int(d.get("warmth_town", 0))
	stone_skip_best = int(d.get("stone_skip_best", 0))
	stone_skip_plays = int(d.get("stone_skip_plays", 0))
	cook_mama_count = int(d.get("cook_mama_count", 0))
	zhou_cardboard_count = int(d.get("zhou_cardboard_count", 0))
	chen_stock_count = int(d.get("chen_stock_count", 0))
	var r_raw: Variant = d.get("radio_tuned_ids", [])
	if r_raw is Array:
		for item in (r_raw as Array):
			radio_tuned_ids.append(str(item))
	pinwheel_best = int(d.get("pinwheel_best", 0))
	pinwheel_plays = int(d.get("pinwheel_plays", 0))
	var dw_raw: Variant = d.get("diary_days_written", [])
	if dw_raw is Array:
		for item in (dw_raw as Array):
			diary_days_written.append(int(item))
	var de_raw: Variant = d.get("diary_entries", [])
	if de_raw is Array:
		for item in (de_raw as Array):
			diary_entries.append(str(item))
	today_activities = int(d.get("today_activities", 0))

	arrived_home = bool(d.get("arrived_home", false))
	sign_seen = bool(d.get("sign_seen", false))
	footprints_seen = bool(d.get("footprints_seen", false))
	clock_glitched = bool(d.get("clock_glitched", false))
	diary_read = bool(d.get("diary_read", false))
	watch_taken = bool(d.get("watch_taken", false))
	met_chen = bool(d.get("met_chen", false))
	met_zhou = bool(d.get("met_zhou", false))
	met_wu = bool(d.get("met_wu", false))
	met_kids = bool(d.get("met_kids", false))

	salt_errand_started = bool(d.get("salt_errand_started", false))
	shop_slam_seen = bool(d.get("shop_slam_seen", false))
	shop_chen_talked = bool(d.get("shop_chen_talked", false))
	bridge_xiaoman_talked = bool(d.get("bridge_xiaoman_talked", false))
	forgot_salt_dinner_done = bool(d.get("forgot_salt_dinner_done", false))
	chen_dream_done = bool(d.get("chen_dream_done", false))
	chen_morning_resolved = bool(d.get("chen_morning_resolved", false))
	chen_ending_id = str(d.get("chen_ending_id", ""))

	playground_day_visited = bool(d.get("playground_day_visited", false))
	zhou_shed_noticed = bool(d.get("zhou_shed_noticed", false))
	night_clink_heard = bool(d.get("night_clink_heard", false))
	zhou_night_discovered = bool(d.get("zhou_night_discovered", false))
	zhou_circuit_done = bool(d.get("zhou_circuit_done", false))
	zhou_mirrors_done = bool(d.get("zhou_mirrors_done", false))
	zhou_choice_done = bool(d.get("zhou_choice_done", false))
	zhou_ending_id = str(d.get("zhou_ending_id", ""))
	zhou_dream_done = bool(d.get("zhou_dream_done", false))

	recorder_found = bool(d.get("recorder_found", false))
	wu_tape_spotted = bool(d.get("wu_tape_spotted", false))
	wu_repair_done = bool(d.get("wu_repair_done", false))
	tang_farewell_done = bool(d.get("tang_farewell_done", false))
	wu_dream_done = bool(d.get("wu_dream_done", false))

	mama_phone_heard = bool(d.get("mama_phone_heard", false))
	moon_watch_decided = bool(d.get("moon_watch_decided", false))
	dawn_eggs_received = bool(d.get("dawn_eggs_received", false))
	factory_steps = int(d.get("factory_steps", 0))
	finale_done = bool(d.get("finale_done", false))
	pending_dream = str(d.get("pending_dream", ""))
