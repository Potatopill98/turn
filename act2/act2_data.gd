extends RefCounted

## 第二幕「白昼与提灯人」（B01 ~ B05，老周线）唯一真相源与状态机辅助。
## 所有锁定日期、状态 Flag、克制对白文本、物证正文、规则判定及双结局收束均从此模块统一读取。

# ------------------------------------------------------------------ 锁定角色与关键日期
const ZHOU_NAME := "周德海"
const ZHOU_ALIAS := "老周"
const NANNAN_NAME := "囡囡"
const SIGN_INSTALL_DATE := "2023年09月12日" # 锈蚀警示牌立牌日 == 蓝皮维修记录本首页日期（2026年10月的三年前）
const SIGN_NOTICE_TEXT := "设施老化，请勿靠近"
const OBJECTIVE_CIRCUIT_SOFT := "这里的灯还没亮"

# ------------------------------------------------------------------ 阶段标识
const STAGE_B01_DAY := "B01_day"
const STAGE_B02_BEDROOM := "B02_bedroom"
const STAGE_B02_NIGHT_OBSERVE := "B02_night_observe"
const STAGE_B03_CIRCUIT := "B03_circuit"
const STAGE_B04_MIRRORS := "B04_mirrors"
const STAGE_B05_CHOICE := "B05_choice"
const STAGE_B05_DONE := "B05_done"

# ------------------------------------------------------------------ 统一状态 Flag Key
const FLAG_PROCEDURAL := "procedural_mode"
const FLAG_STAGE := "a2_stage" # B01_day / B02_bedroom / B02_night_observe / B03_circuit / B04_mirrors / B05_choice / B05_done
const FLAG_OBJECTIVE := "a2_objective"
const FLAG_DAY_VISITED := "a2_day_visited" # 规则1：白天阶段不可跳过
const FLAG_DAY_SWING_SEEN := "a2_day_swing_seen"
const FLAG_DAY_LAMP_SEEN := "a2_day_lamp_seen"
const FLAG_DAY_BOOKS_SEEN := "a2_day_books_seen"
const FLAG_DAY_LOGBOOK_SEEN := "a2_day_logbook_seen"
const FLAG_DAY_SHOES_WARNED := "a2_day_shoes_warned"
const FLAG_DAY_ZHOU_TALKED := "a2_day_zhou_talked" # int 计数：第1次“……”，第2次起“…… 走吧。”
const FLAG_DAY_SHOP_TALKED := "a2_day_shop_talked"
const FLAG_DAY_GRANNY_TALKED := "a2_day_granny_talked"
const FLAG_NIGHT_ROUTE_A := "a2_night_route_a" # 墙后偷看：帆布包 + 扳手 -> 身份
const FLAG_NIGHT_ROUTE_B := "a2_night_route_b" # 沿围栏换位：灯柱边的手 -> 动作
const FLAG_FOLLOW_SWING := "a2_follow_swing" # 老周经过秋千轻摸链子
const FLAG_FOLLOW_RITUAL := "a2_follow_ritual" # 老周连亮着的灯也抬手停半秒试三遍
const FLAG_FOLLOW_WRITE := "a2_follow_write" # 老周在未亮灯下提灯写记录本手抖
const FLAG_LOGBOOK_NIGHT_READ := "a2_logbook_night_read" # 规则2：三年完整正文仅夜晚可读
const FLAG_NIGHT_GRANNY_TALKED := "a2_night_granny_talked"
const FLAG_CIRCUIT_SOLVED := "a2_circuit_solved" # 规则3：解开电路后才开放拾取镜面与发夹
const FLAG_MIRRORS_TAKEN := "a2_mirrors_taken"
const FLAG_HAIRPIN_TAKEN := "a2_hairpin_taken"
const FLAG_SIGN_ILLUMINATED := "a2_sign_illuminated" # 规则4：光束照亮后才激活警示牌物证
const FLAG_ENDING_LOCKED := "a2_ending_locked" # 规则6："branch_a" 或 "branch_b"，选定即锁定
const FLAG_COMPLETED := "a2_completed"

# ------------------------------------------------------------------ 关键物证结构化内容（单一真相源）
const LOGBOOK_DATA := {
	"title": "磨损的维修记录本",
	"preface": "修灯记录。每天一行。",
	"first_page_date": SIGN_INSTALL_DATE,
	"stroke_angle_step_deg": 45,
	"day_glare_note": "白天强光把纸面反成一片泛白，正文糊成深浅不一的墨块，只看得清前言、首页钟表盘与方向箭头、页角夹着的孙女照片，以及每页顺时针旋转四十五度的一笔。",
	"night_summary": "借提灯微光看清了整本字迹：从 %s 起连续三年，每天一行，越往后笔画越抖。" % SIGN_INSTALL_DATE,
	"night_entries": [
		{"date": SIGN_INSTALL_DATE, "line": "东头灯罩裂了，秋千螺丝拧紧。", "tremor": 0.10},
		{"date": "2023年09月13日", "line": "三盏灯全试了一遍。没坏。", "tremor": 0.16},
		{"date": "2024年09月12日", "line": "换旧灯罩。秋千链子又响了。", "tremor": 0.42},
		{"date": "2025年09月12日", "line": "灯亮着。我又拧了一遍螺丝。", "tremor": 0.72},
		{"date": "2026年10月04日", "line": "东侧那盏没亮。明晚再来。", "tremor": 0.94},
	],
}

const CIRCUIT_BOOKS_DATA := {
	"title": "翻旧的电路书",
	"subtitle": "《农村低压照明线路维护》《常用电工接线图册》",
	"detail": "压在废纸下的两本旧书，书脊早磨开线，页边密密麻麻画着铅笔标注和箭头。旁边整齐叠着一摞换下来的旧灯罩。",
}

const HAIRPIN_DATA := {
	"title": "孙女的旧发夹",
	"detail": "废弃工具棚角落尘土里捡到的一枚小孩发夹，漆色已经褪成淡红，弹簧扣微微发松。",
}

const WARNING_SIGN_DATA := {
	"header": "安全警示牌",
	"notice": SIGN_NOTICE_TEXT,
	"install_date": SIGN_INSTALL_DATE,
	"detail": "被镜面折射出的黄光照亮后，锈斑下的字口逐层显影：牌面写着「%s」，右下角钢印立牌日期 %s——和蓝皮记录本第一页完全同一天。" % [SIGN_NOTICE_TEXT, SIGN_INSTALL_DATE],
}

# ------------------------------------------------------------------ 结局收束原文（与策划案严格一致）
const BRANCH_A_LETTER := "路灯修好了，孩子们还是不去那儿玩。老周每天晚上把灯开到天亮，说怕黑。游乐场围了围挡，牌子上写着“设施老化，请勿靠近”，那几颗螺丝是他亲手拧上去的。"
const BRANCH_B_THEME := "真相被揭开，但人的心结不会立刻被“修好”。\n转变不是原谅。只是这件东西，不再只有他一个人知道。"

# ------------------------------------------------------------------ 克制对白常量（短句、少形容词、不解释情绪）
const DLG_B01_ARRIVE := [
	["旁白", "太阳升起来了，天光把老街照得发白。回老宅的路绕不过这片旧游乐场。"],
	["旁白", "铁围栏缺了两根栏杆，滑梯漆色斑驳，空秋千的铁链垂在原地。"],
	["旁白", "角落里蹲着一个人，低着头拧手里的旧零件。"],
]

const DLG_B01_SWING := [
	["旁白", "秋千木板底下一颗螺丝松出了半圈，铁链接口处结着厚锈。"],
	["旁白", "风吹过来，链子轻响了一声。"],
]

const DLG_B01_LAMP := [
	["旁白", "场边三四盏路灯的灯罩已经碎裂，外露的电线缠过胶布，又从接头处断开了。"],
]

const DLG_B01_BOOKS := [
	["旁白", "废纸底下压着两本翻旧的电路书，空白处全是铅笔标注。"],
	["旁白", "旁边码着一摞拆下来的旧灯罩。"],
]

const DLG_B01_SHOES_FIRST := [
	["老周", "别动那些。"],
	["主角", "我不动。"],
	["旁白", "他盯着你的手，等你退开半步走远，才重新低头拧零件。"],
]

const DLG_B01_SHOES_REPEAT := [
	["老周", "放下。"],
]

const DLG_B01_ZHOU_FIRST := [
	["主角", "周叔，这些灯……"],
	["老周", "……"],
	["旁白", "他侧过脸，握着扳手的手停了半拍，又继续拧起手里的零件。"],
]

const DLG_B01_ZHOU_SECOND := [
	["老周", "……"],
	["老周", "（极轻地）走吧。"],
]

const DLG_B01_NPC_SHOP := [
	["小卖部老板", "那老头白天一句话没有，谁家的孩子都不让靠近这边。"],
]

const DLG_B01_NPC_GRANNY := [
	["街口婆婆", "他以前不这样。三年前开始，白天就不怎么搭理人了。"],
]

const DLG_B02_BEDROOM := [
	["旁白", "夜里在床上翻来覆去睡不着，墙上挂钟走得格外响。"],
	["旁白", "窗外断断续续传来细小的金属碰击声，间隔不匀，方向正对着游乐场。"],
	["主角", "这么晚了……出去看看。"],
]

const DLG_B02_ROUTE_A := [
	["旁白", "你在矮墙后停下。手电余光扫过地上的破帆布包，露出半截钢扳手。"],
	["旁白", "灯柱下的黑影直起身抬了抬头——是老周。"],
]

const DLG_B02_ROUTE_B := [
	["旁白", "你沿着铁围栏换了个位置，先看见一双手稳稳沿着灯柱移动。"],
	["旁白", "提灯微光扫过侧脸，是老周。你往后退了半步，保持着距离。"],
]

const DLG_B02_FOLLOW_SWING := [
	["旁白", "老周从秋千旁走过，顺手伸出去，轻轻摸了一下垂着的铁链。"],
]

const DLG_B02_FOLLOW_RITUAL := [
	["旁白", "坏掉的路灯他蹲下去修；连还亮着的灯，他也会走到灯下抬起手，停半秒，放下。"],
	["旁白", "一盏接一盏，连试了三遍。那不像修灯，倒像一场每天重复的仪式。"],
]

const DLG_B02_FOLLOW_WRITE := [
	["旁白", "在一盏没亮的路灯下，他把灯罩装回去，灯还是暗的。"],
	["旁白", "他摸出那本磨损的蓝皮记录本，借着提灯写下一行字。他的手一直在抖。"],
]

const DLG_B02_NPC_GRANNY_NIGHT := [
	["街口婆婆", "夜里总看见那边有灯火。白天他从不和人说话。"],
]

const DLG_B02_CIRCUIT_READY := [
	["旁白", "老周走到东侧电路箱前，抬手拍了两下箱盖。没有动静，整条老街仍暗着。"],
]

const DLG_B03_ALL_LIT := [
	["旁白", "老街的路灯一盏接一盏亮起来。灯晕里浮起几只飞蛾，路面水洼反出暖黄的光，虫鸣慢慢铺开。"],
	["旁白", "老周在路灯下仰起头，手停在半空，片刻后又放下去，继续拧手里的螺丝。"],
]

const DLG_B03_TOOLSHED_MIRRORS := [
	["旁白", "工具棚边靠着几块旧梳妆镜的碎片。"],
	["旁白", "现在路灯亮着，光可以拐个弯，照到原本照不到的角落去。"],
]

const DLG_B03_TOOLSHED_HAIRPIN := [
	["旁白", "工具棚角落的尘土里躺着一枚小孩的旧发夹，漆色已经褪淡。"],
]

const DLG_B04_SHADOW_CORNER_LOCKED := [
	["旁白", "游乐场最深处的歪角里立着一块锈蚀铁牌，大半截埋在墙影里，看不清上面的字。"],
]

const DLG_B04_SIGN_REVEALED := [
	["旁白", "折射过来的黄光落在铁牌上，锈迹下的刻字一点点浮出来：「%s」，立牌日期 %s。" % [SIGN_NOTICE_TEXT, SIGN_INSTALL_DATE]],
	["旁白", "那个日期，和蓝皮记录本第一页完全同一天。"],
	["旁白", "远处的老周抬头看见那束折进歪角的光。他没有走过来，也没有说话。"],
]


# ------------------------------------------------------------------ 状态重置与规则判定
static func reset_act2_state() -> void:
	TurnState.set_flag(FLAG_PROCEDURAL, true)
	TurnState.start_act("A2")
	TurnState.set_flag(FLAG_PROCEDURAL, true)
	# 立即解锁老周；囡囡需在见到旧童鞋 / 记录本 / 旧发夹后再解锁
	TurnState.unlock_person("p_zhou", false)
	if TurnState.people.has("p_nannan"):
		TurnState.people.erase("p_nannan")

	var keys: Array[String] = [
		FLAG_DAY_VISITED,
		FLAG_DAY_SWING_SEEN,
		FLAG_DAY_LAMP_SEEN,
		FLAG_DAY_BOOKS_SEEN,
		FLAG_DAY_LOGBOOK_SEEN,
		FLAG_DAY_SHOES_WARNED,
		FLAG_DAY_ZHOU_TALKED,
		FLAG_DAY_SHOP_TALKED,
		FLAG_DAY_GRANNY_TALKED,
		FLAG_NIGHT_ROUTE_A,
		FLAG_NIGHT_ROUTE_B,
		FLAG_FOLLOW_SWING,
		FLAG_FOLLOW_RITUAL,
		FLAG_FOLLOW_WRITE,
		FLAG_LOGBOOK_NIGHT_READ,
		FLAG_NIGHT_GRANNY_TALKED,
		FLAG_CIRCUIT_SOLVED,
		FLAG_MIRRORS_TAKEN,
		FLAG_HAIRPIN_TAKEN,
		FLAG_SIGN_ILLUMINATED,
		FLAG_ENDING_LOCKED,
		FLAG_COMPLETED,
	]
	for key: String in keys:
		TurnState.erase_flag(key)

	TurnState.set_flag(FLAG_DAY_ZHOU_TALKED, 0)
	TurnState.set_flag(FLAG_STAGE, STAGE_B01_DAY)
	TurnState.set_flag(FLAG_OBJECTIVE, "白天经过旧游乐场，四处看看再回老宅")
	TurnState.journal_changed.emit()


static func can_leave_daytime() -> bool:
	# 规则1 + 规则8：至少经过一次白天游乐场即可自然回家入夜，不强制全收集
	return TurnState.has_flag(FLAG_DAY_VISITED)


static func can_read_logbook_full() -> bool:
	# 规则2：白天只给前言，进入夜晚及之后阶段才可读完整正文
	var stage: String = str(TurnState.get_flag(FLAG_STAGE, STAGE_B01_DAY))
	return stage != STAGE_B01_DAY


static func can_pickup_shed_items() -> bool:
	# 规则3：点亮路灯（电路解谜完成）后才开放拾取镜面碎片与旧发夹
	return TurnState.has_flag(FLAG_CIRCUIT_SOLVED)


static func can_interact_warning_sign() -> bool:
	# 规则4：警示牌被光束照亮后才激活交互与物证入账
	return TurnState.has_flag(FLAG_SIGN_ILLUMINATED)


static func is_ending_locked() -> bool:
	# 规则6：两结局互斥，选定即锁定
	return TurnState.has_flag(FLAG_ENDING_LOCKED)


static func resolve_b05_ending(show_sign: bool) -> Dictionary:
	# 规则6：一旦锁定 FLAG_ENDING_LOCKED，绝不允许覆盖或切换分支
	var branch_id: String = ""
	if TurnState.has_flag(FLAG_ENDING_LOCKED):
		branch_id = str(TurnState.get_flag(FLAG_ENDING_LOCKED, "branch_a"))
	else:
		branch_id = "branch_b" if show_sign else "branch_a"
		TurnState.set_flag(FLAG_ENDING_LOCKED, branch_id)
		TurnState.set_flag(FLAG_STAGE, STAGE_B05_DONE)
		TurnState.set_flag(FLAG_COMPLETED, true)

	if branch_id == "branch_b":
		return {
			"ending_id": "branch_b",
			"show_sign": true,
			"locked": true,
			"title": "分支 B：出示锈蚀警示牌",
			"sfx": "low_drone",
			"lines": [
				["旁白", "你把那块锈蚀警示牌轻轻放在他脚边。"],
				["旁白", "老周弯腰捡起来，举到路灯光下看清了上面的字和日期。他没有哭，没有辩解，也没有问你是从哪儿找到的。"],
				["老周", "我知道是我。"],
				["旁白", "他把牌子放回地上，转过身，继续去拧那颗早已拧平的螺丝。"],
				["旁白", "灯光落下来，停在他不停转动的手和脚边那块锈牌之间。"],
			],
			"letter_excerpt": "",
			"theme_text": BRANCH_B_THEME,
			"epilogue_text": BRANCH_B_THEME,
		}

	return {
		"ending_id": "branch_a",
		"show_sign": false,
		"locked": true,
		"title": "分支 A：把牌子收起来",
		"sfx": "piano_note",
		"lines": [
			["旁白", "你把锈蚀警示牌收回包里，没有拿出来，只说起今晚亮起来的路灯和那架秋千。"],
			["老周", "灯亮着，孩子就敢来了。"],
			["旁白", "他望了一会儿亮着的老街，停了很久。"],
			["老周", "……谢谢。"],
			["旁白", "天渐渐亮了。白天他仍蹲在角落里不说话，路过的孩子还是绕着围栏走；到了夜里，他依旧把灯一直开到天明。"],
		],
		"letter_excerpt": BRANCH_A_LETTER,
		"theme_text": "",
		"epilogue_text": BRANCH_A_LETTER,
	}


static func load_sfx(clip_name: String) -> AudioStream:
	var act2_path := "res://audio/act2/" + clip_name + ".wav"
	if ResourceLoader.exists(act2_path):
		return load(act2_path) as AudioStream
	var pro_path := "res://audio/prologue/" + clip_name + ".wav"
	if ResourceLoader.exists(pro_path):
		return load(pro_path) as AudioStream
	return null
