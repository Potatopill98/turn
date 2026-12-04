extends RefCounted

## 第一幕（A01 ~ A06）统一数据源与状态机辅助（唯一真相源）。
## 所有角色名、日期字段、物证文本、解锁链及结局矩阵均从此模块读取，避免多处硬编码失真。

# 锁定角色名与关键日期（满足 A06 同日对照一致性）
const FATHER_NAME := "陈守业"
const DAUGHTER_NAME := "陈小满"
const XIAOMAN_BIRTH_DATE := "2004年06月18日"
const XIAOMAN_BIRTH_MMDD := "0618" # 合影最小那张背面月日（密码前4位："她"）
const FATHER_CERT_YM := "1994年09月"
const FATHER_CERT_DD := "14" # 获奖证书右半日（密码后2位："我"）
const LOCKBOX_CODE := "061814"
const NOTICE_DATE := "1994年10月08日" # 二十岁收到省歌舞团复试通知报到日
const DEPARTURE_DATE := "2023年08月17日" # 车票出镇日 == 车站购/销票日 == 存折"路费"入账日

# 统一状态 Flag Key（与 A06 及策划流转图严格对齐）
const FLAG_PROCEDURAL := "procedural_mode"
const FLAG_STAGE := "a1_stage"
const FLAG_OBJECTIVE := "a1_objective"
const FLAG_AMUSEMENT_OBS := "a1_amusement_observed"
const FLAG_GLIMPSED_SHADOW := "a1_glimpsed_shadow"
const FLAG_SHOP_CHOICE := "a1_shop_choice"
const FLAG_BRIDGE_CHOICE := "a1_bridge_choice"
const FLAG_SIGNUP_MASK := "a1_signup_mask"
const FLAG_SIGNUP_DONE := "puzzle_signup_done"
const FLAG_BOX_OPENED := "box_opened"
const FLAG_FAMILY_PHOTOS_SEEN := "a1_family_photos_seen"
const FLAG_CERT_SEEN := "a1_cert_seen"
const FLAG_MAT_SAVINGS := "a1_mat_savings"
const FLAG_TRAINING_SEEN := "training_photo_seen"
const FLAG_TICKET_SEEN := "a1_has_ticket_stub"
const FLAG_NOTICE_READ := "rehearsal_notice_read"
const FLAG_GUITAR_CLOTH_LIFTED := "a1_guitar_cloth_lifted"
const FLAG_GUITAR_TUNED := "guitar_tuned"
const FLAG_YOUTH_MEMORY := "youth_memory_unlocked"
const FLAG_STATION_UNLOCKED := "a1_station_unlocked"
const FLAG_DEPARTURE_SEEN := "departure_record_seen"
const FLAG_REREAD_DONE := "reread_done"
const FLAG_LETTER_EXISTS := "letter_exists"
const FLAG_LETTER_TEXT := "a1_letter_text"
const FLAG_LETTER_SHOWN := "letter_shown"
const FLAG_TRACE_TARGET := "a1_trace_target"
const FLAG_SCORE_FLATTENED := "a1_score_flattened"
const FLAG_OVERNIGHT_SNAP := "a1_overnight_snapshot"
const FLAG_ENDING_ID := "a1_ending_id"

# 报名表 4 片拼图定义
const SIGNUP_PIECES := [
	{
		"index": 0,
		"source": "trash_1",
		"label": "左上片：比赛抬头",
		"lines": ["全国青少年吉他演艺大赛", "县级选拔赛 · 报名表", "编号：2026-041"],
		"init_rot": 1,
		"target_slot": 0,
	},
	{
		"index": 1,
		"source": "trash_2",
		"label": "右上片：参赛人栏",
		"lines": ["参赛人：陈小满", "年龄：22 岁", "曲目：《出城记》（原创）"],
		"init_rot": 2,
		"target_slot": 1,
	},
	{
		"index": 2,
		"source": "trash_3",
		"label": "左下片：曲目说明",
		"lines": ["附：自带木吉他一把", "参赛声明：自愿前往县文化馆", "盖章区（撕口参差）"],
		"init_rot": 3,
		"target_slot": 2,
	},
	{
		"index": 3,
		"source": "desk_crack",
		"label": "右下片：家长签名",
		"lines": ["家长同意意见：同意参赛", "家长签名：", "陈守业"],
		"init_rot": 1,
		"target_slot": 3,
	},
]

# 四阶段合影（客厅八仙桌玻璃下）
const FAMILY_PHOTOS := [
	{
		"stage": "四岁左右",
		"scene": "小卖部门口塑料凳上",
		"front": "扎两个小辫的小满抱着比她个头还长的旧木吉他。",
		"back": "陈守业手写笔记：「%s · 小满出生纪念」\n背后标注：%s（月日四位：%s）" % [XIAOMAN_BIRTH_DATE, XIAOMAN_BIRTH_DATE, XIAOMAN_BIRTH_MMDD],
		"has_code": true,
	},
	{
		"stage": "小学三年级",
		"scene": "县城少年宫台阶前",
		"front": "小满穿着浅色毛衣，老陈站在她身后半步帮她拎着琴盒。",
		"back": "「文化馆演出，那天回来雨下很大。」",
		"has_code": false,
	},
	{
		"stage": "初中毕业那年",
		"scene": "老镇旧桥边",
		"front": "女孩把吉他在护栏上斜靠着笑，老陈站在最边上正往镜头外看。",
		"back": "「背影照，小满拍完不肯重来。」",
		"has_code": false,
	},
	{
		"stage": "高中毕业演出前",
		"scene": "学校礼堂后台走廊",
		"front": "十八岁的小满背着琴包准备上台，父亲在门边手里还拿着瓶水。",
		"back": "「台上站得稳，就比什么都强。」",
		"has_code": false,
	},
]

# 获奖证书（客厅桌面桌布下）
const CERT_DATA := {
	"left_title": "省青年民间文艺汇演",
	"left_body": "获奖时间：%s\n奖项：民间弹拨组 · 一等奖（残半）" % FATHER_CERT_YM,
	"right_title": "荣誉证书",
	"right_body": "颁发日期：%s日\n获奖者：%s" % [FATHER_CERT_DD, FATHER_NAME],
	"back_note": "陈守业笔迹：\n「记住日子就行。」（后两位：%s）" % FATHER_CERT_DD,
}

# 省歌舞团复试通知（书桌一角 · 材料③）
const REHEARSAL_NOTICE := {
	"header": "省歌舞团 · 器乐组复试通知书",
	"recipient": "受邀人：%s（二十岁）" % FATHER_NAME,
	"date_line": "报到日期：%s  上午九时" % NOTICE_DATE,
	"note": "纸边有反复展开与折起的深痕，左下角被指甲掐过。",
	"back_address": "原印地址：省城文化东路 42 号院排练楼\n（被粗蓝钢笔重重划掉两道，旁边无落款。）",
}

# 训练照（铁盒内）
const TRAINING_PHOTO := {
	"title": "褪色黑白训练照",
	"front": "三十年前空屋窗户前，二十岁的陈守业抱着墙角一模一样的那把木吉他低头调弦。",
	"back": "背面小字：「备考那阵每天调三遍，第三根弦最容易走音。」",
}

# 活期存折（铁盒内 · 材料②，读取锁定日期常量）
const SAVINGS_ACCOUNT_HOLDER := "户名：%s / %s（双人共名活期存折）" % [FATHER_NAME, DAUGHTER_NAME]
const SAVINGS_ROWS := [
	{"date": "2022年04月12日", "remark": "艺术培训班费用", "amount": "+1,200.00", "is_departure": false},
	{"date": "2022年11月05日", "remark": "县级比赛报名费", "amount": "+400.00", "is_departure": false},
	{"date": DEPARTURE_DATE, "remark": "路费（省城往返）", "amount": "+800.00", "is_departure": true},
]

# 旧车票存根 & 车站离镇记录（共用 DEPARTURE_DATE）
const TICKET_STUB := {
	"title": "老镇客运站 · 旧车票存根",
	"route": "老镇  →  省城客运总站",
	"date": DEPARTURE_DATE,
	"seat": "07 号靠窗（已检副券撕缺）",
	"note": "主角收起时低声：「她那天去了车站？」",
}

const STATION_RECORD := {
	"title": "老镇车站售票处 · 离镇及退票登记簿",
	"passenger": DAUGHTER_NAME,
	"route": "老镇 → 省城",
	"buy_date": DEPARTURE_DATE,
	"refund_date": DEPARTURE_DATE,
	"handler": "%s（家长到场办理退票销票）" % FATHER_NAME,
	"protagonist_quote": "这个日子，好像在哪见过……",
	"reread_narration": "她买了票，又被带回来。那笔写着路费的钱，也是这一天存进去的。",
}

# 对话常量（A01 ~ A05）
const DLG_A01_ENTRY := [
	["旁白", "天擦黑，母亲拎着一袋青菜进门，站在玄关弯腰够了两次才摸到鞋带。"],
	["主角", "妈，你慢点，别硬弯着腰。"],
	["妈妈", "你才岁数大，我还能上房揭瓦呢。"],
]

const DLG_A01_KITCHEN := [
	["旁白", "灶台切到厨房，葱花刚下锅滋啦作响。油烟灯光底下，你看见她鬓角已经花白了一大片。"],
	["妈妈", "家里没盐了。下楼买包盐去。快点，菜要糊了。"],
]

const DLG_A01_DOOR_OUTSIDE := [
	["陈守业", "（隔着门）我不让你去县里，你就这么跟我说话？"],
]

const DLG_A01_SHOP_PART1 := [
	["主角", "陈叔，我来买盐。刚出去的是小满吗？"],
]

const DLG_A01_SHOP_PART2 := [
	["主角", "这谱是她落下的吧？"],
	["旁白", "老陈接过你顺手递去的那页，低头照着页数插回整叠谱子里，理齐搁在柜台上，闷声确认那是他闺女。"],
	["旁白", "最上面露出《出城记》三个字时，他的手猛地一抖，纸滑出去一截，你连忙伸手按住。"],
	["主角（内心）", "刚才还说不许参赛的人，居然连页码都排好了啊。"],
]

const DLG_A01_ENTER_SHOP := [
	["主角", "陈叔，我来买盐。刚出去的是小满吗？"],
	["主角", "这谱是她落下的吧？"],
	["旁白", "老陈接过你顺手递去的那页，低头照着页数插回整叠谱子里，理齐搁在柜台上，闷声确认那是他闺女。"],
	["旁白", "最上面露出《出城记》三个字时，他的手猛地一抖，纸滑出去一截，你连忙伸手按住。"],
	["主角（内心）", "刚才还说不许参赛的人，居然连页码都排好了啊。"],
]

const DLG_A01_CONVERGE := [
	["陈守业", "爱回来不回来，少拿比赛那套瞎折腾。"],
	["旁白", "嘴上还硬着，老陈的眼睛却一直顺着店门往外头巷口看。"],
	["主角", "陈叔，这谱落柜台上了，我拿出去顺道找找小满，替你把谱带给她。"],
]

const DLG_A02_AMUSEMENT_A := [
	["旁白", "主角在旧游乐园铁围栏外停下细看。最后一盏路灯底下空空的，只剩孤零零一根灯柱。"],
	["旁白", "暗处那架旧秋千轻轻吱呀响了一声。你在日志补记了“旧游乐园的黑影”。"],
]

const DLG_A02_AMUSEMENT_B := [
	["旁白", "经过最后一盏路灯时，你从余光瞥见围栏边似乎蹲着一团黑影——好像有什么东西……"],
]

const DLG_A02_BRIDGE_OPEN := [
	["主角", "小满。你的《出城记》刚才落小卖部门口了，陈叔一页一页按页码理齐的，我顺路给你带过来。"],
	["旁白", "小满盯着河水没回头，听见“按页码理齐”时指尖在琴箱上停了一下，还是没伸手接。"],
	["陈小满", "哥，你当年不也想走吗？你走了。你走了之后呢？"],
]

const DLG_A02_BRIDGE_END := [
	["陈小满", "我怕我出去了也成不了。可我要是不去，我恨我自己一辈子。"],
	["旁白", "两人在旧桥上并肩坐了一会儿，晚风吹过河面。"],
	["旁白", "小满自己跳下栏杆往镇里走，走到自家巷口前忽然停步回头。"],
	["陈小满", "哥，这本《出城记》今晚先放你那儿帮我收一宿吧。我现在拎回去，撞见我爸准又要吵。明天我再找你拿。"],
	["妈妈", "（回到老宅后）……盐呢？"],
	["主角", "妈，我撞见小满聊了会儿，把买盐给忘了。"],
	["妈妈", "你这孩子，净指望我拿空气炒菜！行了快歇着吧，明天再说。"],
]

const DLG_A03_INTRO := [
	["旁白", "第二天上午，你回到小卖部把压平折角的《出城记》还给小满。她把折角又细细抹平，抽出一页核对过页码，才轻声开口。"],
	["陈小满", "谱我先收着。报名表要是还在，你帮我看看我爸到底签没签。"],
	["旁白", "她带你进了与小卖部相连的住处，指了指客厅和书桌。老陈转身回前面看店去了。"],
]

const DREAM_SCENES := [
	{
		"id": "classroom",
		"title": "三十年前 · 教室",
		"monologue": "同学们围在课桌边起哄。桌板一响，声音一叠起来，人反而开不了口。",
		"hotspots": [
			{"id": "shoes", "label": "低头看磨破的胶鞋", "text": "鞋头张开了一条口子，拿黑笔涂过一圈，走起路来鞋底还是硬的。"},
			{"id": "jacket", "label": "看拍肩的蓝夹克男生", "text": "同学（起哄）：「陈守业，唱一个呗。将来上电视了，可别忘了我们。」有人真心夸过唱得好，话叠多了，反而开不了口。"},
		],
	},
	{
		"id": "alley_mailbox",
		"title": "窄巷尽头与邮筒",
		"monologue": "路灯坏了一阵又亮起来。手里这封省歌舞团复试通知被汗攥皱了边角。",
		"hotspots": [
			{"id": "cabbage", "label": "墙根黑菜叶与母亲的手", "text": "闪回母亲夜里在灯下择菜，十根指头上全是一道道干裂的血口子。"},
			{"id": "mailbox", "label": "绿漆邮筒前的复试通知", "text": "陈守业（独白）：「我没有去。想去，又不敢去。这件事，我不能让任何人知道。」他把复试通知仔细折起，回家锁进了木箱。"},
		],
	},
	{
		"id": "shop_counter_dream",
		"title": "多年后 · 小卖部白天与深夜",
		"monologue": "一念之间被自己挡住的门，如今落到了闺女背上的那把吉他上。",
		"hotspots": [
			{"id": "fare", "label": "看她背琴出门与存折账本", "text": "嘴上埋怨她不帮店里，转头往她兜里塞路费。人一走，他翻开账本和存折又添了一笔。"},
			{"id": "strings", "label": "夜里换弦纸条", "text": "深夜亮一盏小灯给她换好第三根弦，留下一张字条：「弦换了，这副好。」"},
			{"id": "tear_table", "label": "白日签字与入夜撕表", "text": "白天在家长签字栏工工整整签下“陈守业”，相隔数小时，入夜后却亲手把报名表撕成了四片。\n陈守业（独白）：「她要是真成了，我算什么？凭什么她敢？」"},
		],
	},
]


static func reset_act1_state() -> void:
	TurnState.set_flag(FLAG_PROCEDURAL, true)
	TurnState.start_act("A1")
	TurnState.set_flag(FLAG_PROCEDURAL, true)
	for key in [
		FLAG_AMUSEMENT_OBS, FLAG_GLIMPSED_SHADOW, FLAG_SHOP_CHOICE, FLAG_BRIDGE_CHOICE,
		FLAG_SIGNUP_DONE, FLAG_BOX_OPENED, FLAG_FAMILY_PHOTOS_SEEN, FLAG_CERT_SEEN,
		FLAG_MAT_SAVINGS, FLAG_TRAINING_SEEN, FLAG_TICKET_SEEN, FLAG_NOTICE_READ,
		FLAG_GUITAR_CLOTH_LIFTED, FLAG_GUITAR_TUNED, FLAG_YOUTH_MEMORY,
		FLAG_STATION_UNLOCKED, FLAG_DEPARTURE_SEEN, FLAG_REREAD_DONE,
		FLAG_LETTER_EXISTS, FLAG_LETTER_SHOWN, FLAG_TRACE_TARGET, FLAG_SCORE_FLATTENED,
		FLAG_OVERNIGHT_SNAP, FLAG_ENDING_ID, FLAG_LETTER_TEXT,
		"a1_notice_extracted", "a1_notice_flattened", "a1_notice_read_date", "a1_notice_flipped_back",
	]:
		TurnState.erase_flag(key)
	TurnState.set_flag(FLAG_SIGNUP_MASK, 0)
	TurnState.set_flag(FLAG_STAGE, "A01_kitchen")
	TurnState.set_flag(FLAG_OBJECTIVE, "妈妈做菜缺盐，下楼去老陈小卖部买盐")
	TurnState.unlock_person("p_mama", false)
	TurnState.unlock_person("p_shouye", false)
	TurnState.unlock_person("p_xiaoman", false)


static func signup_piece_collected(idx: int) -> bool:
	var mask := int(TurnState.get_flag(FLAG_SIGNUP_MASK, 0))
	return (mask & (1 << idx)) != 0


static func signup_piece_count() -> int:
	var mask := int(TurnState.get_flag(FLAG_SIGNUP_MASK, 0))
	var cnt := 0
	for i in 4:
		if (mask & (1 << i)) != 0:
			cnt += 1
	return cnt


static func collect_signup_piece(idx: int) -> int:
	var mask := int(TurnState.get_flag(FLAG_SIGNUP_MASK, 0))
	mask = mask | (1 << idx)
	TurnState.set_flag(FLAG_SIGNUP_MASK, mask)
	if idx == 3:
		TurnState.erase_flag(FLAG_TRACE_TARGET)
	return signup_piece_count()


static func material_count() -> int:
	var n := 0
	if TurnState.has_flag(FLAG_SIGNUP_DONE):
		n += 1
	if TurnState.has_flag(FLAG_MAT_SAVINGS):
		n += 1
	if TurnState.has_flag(FLAG_NOTICE_READ):
		n += 1
	if TurnState.has_flag(FLAG_YOUTH_MEMORY):
		n += 1
	return n


static func has_all_materials() -> bool:
	return material_count() == 4


static func can_reread() -> bool:
	return TurnState.has_flag(FLAG_MAT_SAVINGS) and TurnState.has_flag(FLAG_DEPARTURE_SEEN)


static func build_letter_text(is_reread: bool) -> String:
	var base := (
		"给小满：\n"
		+ "报名表是他亲手签的，签得比谁都工整，后来自己又把它撕成四片。\n"
		+ "老存折上写着他存过的几笔钱，用途栏写着艺术培训费、报名费和路费。\n"
		+ "他二十岁那年也曾收到过省歌舞团的复试通知，一直锁在箱子里，没去成。"
	)
	if not is_reread:
		return base
	return (
		base
		+ "\n\n【补充对照】\n"
		+ "那张车票显示 %s 她买票准备出镇；车站记录上也是 %s 父亲当场办的退票；"
		+ "而存折里那笔写着“路费”的 +800.00 元，同样存入于 %s。购票、销票与存入路费，全都重合在同一天。"
	) % [DEPARTURE_DATE, DEPARTURE_DATE, DEPARTURE_DATE]


static func sync_letter_state() -> Dictionary:
	var prev_exists := TurnState.has_flag(FLAG_LETTER_EXISTS)
	var prev_text := str(TurnState.get_flag(FLAG_LETTER_TEXT, ""))
	var ready := has_all_materials()
	if not ready:
		return {"crafted_now": false, "updated_now": false}
	var is_rr := TurnState.has_flag(FLAG_REREAD_DONE)
	var txt := build_letter_text(is_rr)
	TurnState.set_flag(FLAG_LETTER_EXISTS, true)
	TurnState.set_flag(FLAG_LETTER_TEXT, txt)
	TurnState.unlock_item("e_letter1")
	if not prev_exists:
		TurnState.push_backlog("真相信封", "四份材料已集齐，装进封面写着“给小满”的真相信封。")
	elif prev_text != txt and is_rr:
		TurnState.push_backlog("真相信封 · 更新", "同一封“给小满”的信里，补进了 %s 购票、销票与路费入账的同日对照。" % DEPARTURE_DATE)
	return {
		"crafted_now": not prev_exists,
		"updated_now": prev_exists and prev_text != txt,
	}


static func save_overnight_snapshot() -> void:
	sync_letter_state()
	var snap := {
		"mat1": TurnState.has_flag(FLAG_SIGNUP_DONE),
		"mat2": TurnState.has_flag(FLAG_MAT_SAVINGS),
		"mat3": TurnState.has_flag(FLAG_NOTICE_READ),
		"mat4": TurnState.has_flag(FLAG_YOUTH_MEMORY),
		"departure": TurnState.has_flag(FLAG_DEPARTURE_SEEN),
		"reread": TurnState.has_flag(FLAG_REREAD_DONE),
		"letter": TurnState.has_flag(FLAG_LETTER_EXISTS),
		"letter_text": str(TurnState.get_flag(FLAG_LETTER_TEXT, "")),
		"guitar_tuned": TurnState.has_flag(FLAG_GUITAR_TUNED),
	}
	TurnState.set_flag(FLAG_OVERNIGHT_SNAP, snap)


static func restore_overnight_snapshot() -> void:
	var snap_var: Variant = TurnState.get_flag(FLAG_OVERNIGHT_SNAP, {})
	if not (snap_var is Dictionary) or (snap_var as Dictionary).is_empty():
		return
	var snap: Dictionary = snap_var as Dictionary
	TurnState.set_flag(FLAG_SIGNUP_DONE, bool(snap.get("mat1", false)))
	TurnState.set_flag(FLAG_MAT_SAVINGS, bool(snap.get("mat2", false)))
	TurnState.set_flag(FLAG_NOTICE_READ, bool(snap.get("mat3", false)))
	TurnState.set_flag(FLAG_YOUTH_MEMORY, bool(snap.get("mat4", false)))
	TurnState.set_flag(FLAG_DEPARTURE_SEEN, bool(snap.get("departure", false)))
	TurnState.set_flag(FLAG_REREAD_DONE, bool(snap.get("reread", false)))
	TurnState.set_flag(FLAG_LETTER_EXISTS, bool(snap.get("letter", false)))
	TurnState.set_flag(FLAG_LETTER_TEXT, str(snap.get("letter_text", "")))
	TurnState.set_flag(FLAG_GUITAR_TUNED, bool(snap.get("guitar_tuned", false)))


static func resolve_a05_branch(gave_letter: bool) -> Dictionary:
	var has_letter := TurnState.has_flag(FLAG_LETTER_EXISTS)
	var is_rr := TurnState.has_flag(FLAG_REREAD_DONE)
	if not has_letter:
		TurnState.set_flag(FLAG_LETTER_SHOWN, false)
		var eid := "no_letter_reread" if is_rr else "no_letter_unreread"
		TurnState.set_flag(FLAG_ENDING_ID, eid)
		return {
			"ending_id": eid,
			"has_letter": false,
			"reread": is_rr,
			"letter_shown": false,
			"title": "未合成信封 · 门前收敛",
			"lines": (
				[
					["旁白", "陈守业把门帘撩开，小满拎起行李走回去。"],
					["主角", "我记得那些对得上的日子，还是只看着她走回去。"],
				] if is_rr else [
					["旁白", "陈守业把门帘撩开，小满拎起行李走回去。"],
					["旁白", "你站在门外，看了一眼那扇当初被摔上的门。"],
				]
			),
		}

	TurnState.set_flag(FLAG_LETTER_SHOWN, gave_letter)
	var branch_id := ("reread_" if is_rr else "unreread_") + ("give" if gave_letter else "keep")
	TurnState.set_flag(FLAG_ENDING_ID, branch_id)
	match branch_id:
		"unreread_keep":
			return {
				"ending_id": branch_id,
				"has_letter": true,
				"reread": false,
				"letter_shown": false,
				"title": "分支一：未重读 × 把信收起来",
				"lines": [
					["旁白", "你攥紧兜里那封写着“给小满”的信，最终没有拿出来。"],
					["旁白", "陈守业把门帘撩开，小满拎起行李走回去。"],
					["旁白", "你站在门外，看了一眼那扇当初被摔上的门。"],
				],
			}
		"unreread_give":
			return {
				"ending_id": branch_id,
				"has_letter": true,
				"reread": false,
				"letter_shown": true,
				"title": "分支二：未重读 × 把信递给小满",
				"lines": [
					["主角", "小满，这是我昨天拼齐和找出来的几样东西。你自己看吧。"],
					["旁白", "她接过信展平纸页，一行一行读到签名、存款与三十年前那张省歌舞团复试通知。"],
					["陈小满", "我还以为他从来没想过让我去。"],
					["旁白", "她把纸叠好带进屋。你已经在梦里见过他入夜撕表的一幕，知道这份宽慰只看到了事情的一面。"],
				],
			}
		"reread_keep":
			return {
				"ending_id": branch_id,
				"has_letter": true,
				"reread": true,
				"letter_shown": false,
				"title": "分支三：已重读 × 把信收起来",
				"lines": [
					["旁白", "陈守业把门帘撩开，小满拎起行李走回去。"],
					["主角", "我攥着那封信，看她又走回去。"],
				],
			}
		_:
			return {
				"ending_id": "reread_give",
				"has_letter": true,
				"reread": true,
				"letter_shown": true,
				"title": "分支四：已重读 × 把信递给小满",
				"lines": [
					["主角", "小满，你看看这页上面的日期对照。"],
					["旁白", "陈小满接过信摊开整张纸，目光很快定在同日重合的三处记录上。"],
					["陈小满", "我那天的票是你退的？同一天，你还给我存了路费？"],
					["陈守业", "我都是为你……"],
					["旁白", "话说到一半，陈守业自己在门帘后面卡住了。"],
					["陈小满", "我的票，以后我自己管。"],
					["旁白", "她把信收进琴袋，再跨进门槛。"],
				],
			}


static func load_sfx(clip_name: String) -> AudioStream:
	var act1_path := "res://audio/act1/" + clip_name + ".wav"
	if ResourceLoader.exists(act1_path):
		return load(act1_path) as AudioStream
	var pro_path := "res://audio/prologue/" + clip_name + ".wav"
	if ResourceLoader.exists(pro_path):
		return load(pro_path) as AudioStream
	return null
