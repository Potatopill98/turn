extends RefCounted

## 《Turn（转变）》国庆七日老镇自由探索 · 文学对白与日常片段资料库。
## 所有对白序列统一采用 `Array[Dictionary]`，每条为 `{"s": 说话人, "t": 文本}`（`"s": ""` 表示旁白或内心独白）。
## 纯数据与无状态静态辅助函数，负责：
##   1. 第 2~6 日动态晨醒独白（随心境紧绷度自然切换）
##   2. 第一日忘买盐晚饭（「盐呢？」「忘了。」）
##   3. 第二幕·第四章《白昼的秋千》老周梦境四幕互动文本
##   4. 七位镇上人物按天、按时段、按主线与小游戏好感动态变化的日常闲谈
##   5. 六款老镇日常小游戏结束后的温和反馈对白
##   6. 卧室七日假期日记本选项（`DIARY_PROMPTS` + `get_diary_choices`）
##   7. 收拢玩家七日真实经历与抉择的定制化尾声记忆总览（`build_epilogue_summary`）


# ==============================================================================
# 1. 第一日 · 忘买盐晚饭（「盐呢？」「忘了。」）
# ==============================================================================

const DLG_FORGOT_SALT_DINNER: Array[Dictionary] = [
	{"s": "", "t": "从镇东旧桥走回老宅时，天色已经沉成了灰蓝。胳膊底下还夹着小满托你收一宿的《出城记》，纸角被河风吹得微微发潮。"},
	{"s": "", "t": "刚推开院门，厨房里先飘出一股蒜末炝锅和青菜下油的香气。抽油烟机嗡嗡转着，灶台那盏白炽灯把窗纸照得暖黄。"},
	{"s": "", "t": "妈妈听见门响，端着一盘刚出锅的炒青菜转身，脚边的塑料菜篮还沾着水珠。她低头看了一眼你空空的两只手。"},
	{"s": "妈妈", "t": "盐呢？"},
	{"s": "", "t": "厨房里那阵炒菜的滋啦声刚好落下去，客厅墙上的旧挂钟嘀嗒走了一格。"},
	{"s": "我", "t": "忘了。"},
	{"s": "", "t": "妈妈顿了半秒。围裙角还沾着一点面粉，她没有数落，也没有问你在外头磨蹭了什么，只是顺手把那盘青菜往油布桌中间推了推。"},
	{"s": "妈妈", "t": "没事，还有半袋，明天再说。"},
	{"s": "", "t": "她转身回灶台，拿豁了小口的白瓷碗盛了两碗米饭，又把那碟咸菜挪到你筷子够得着的地方。"},
	{"s": "妈妈", "t": "坐下吃吧，菜凉了就不好吃了。刚回来这几天，别老绷着脸。"},
	{"s": "", "t": "油布桌面有些粘手，热气从碗沿慢慢往上升。菜确实稍微淡了一点，可咬在嘴里是自家灶火的味道。"},
	{"s": "", "t": "客厅墙钟慢悠悠地嘀嗒响着，每一声都比狼城出租屋里的闹钟宽裕半拍。吃完这顿饭，随时可以回卧室把《出城记》压平、歇一歇。"},
]


# ==============================================================================
# 2. 第二幕 · 第四章 · 《白昼的秋千》（老周梦境四幕互动文本）
# ==============================================================================

const DLG_ZHOU_DREAM_INTRO: Array[Dictionary] = [
	{"s": "", "t": "不是夜里。一睁眼，午后的太阳把整片旧游乐场晒得发白，白得晃眼，连石子地上的影子都被烤得缩成窄窄一条。"},
	{"s": "", "t": "那时候铁围栏还没缺栏杆，滑梯漆色也还亮。你眯起眼睛，看见十岁的囡囡正坐在秋千木板上，双脚使劲往前蹬。"},
	{"s": "", "t": "她穿着一双小红布鞋，左脚鞋面上的蝴蝶结已经松开了一半，随着风一起一落，在发白的日头底下像两片小火苗。"},
	{"s": "囡囡", "t": "爸，推高点！"},
	{"s": "", "t": "声音清脆，穿过蝉鸣和晃眼的白光落进耳朵里。秋千荡到最高处时，小红鞋尖几乎擦着树荫边缘，她笑得仰起头。"},
	{"s": "", "t": "你伸手往前送了一下，掌心贴着她温热的背脊。太阳太亮了，亮得人几乎睁不开眼，却又舍不得移开视线。"},
]

const DLG_ZHOU_DREAM_SCREW: Array[Dictionary] = [
	{"s": "", "t": "秋千荡回来时，铁链接口处轻轻响了一声——咔嗒。"},
	{"s": "", "t": "你顺着声音抬头看了一眼。木板上方连着铁链的那颗老螺丝已经生了红锈，螺帽松出半截，跟着秋千一晃一晃地轻颤。"},
	{"s": "", "t": "手刚抬到一半，余光却扫见脚边膝盖高的一摞废纸壳。那是刚从街口收来的，还没来得及压平捆紧，红尼龙绳散在地上，再晚半小时收购站就要关门。"},
	{"s": "", "t": "日光晒得后背发烫。你在心里极平常地盘算了一句——平常得像往常每一天一样。"},
	{"s": "", "t": "「把这捆纸壳先收完，再回来拧紧，来得及的。」"},
	{"s": "", "t": "不过三五分钟的事。你弯下腰，抓起了膝边那根扎手的尼龙绳。"},
]

const DLG_ZHOU_DREAM_SNAP: Array[Dictionary] = [
	{"s": "", "t": "你把硬纸壳的折耳按平，膝盖顶上去，双手用力拉紧尼龙绳，指节勒出一道白印。"},
	{"s": "", "t": "就在绳结系紧的那一秒，身后传来极清脆的一声金属崩响——啪嗒。"},
	{"s": "", "t": "没有凄厉的尖叫，也没有乱成一团的嘈杂。蝉声像是忽然被人按住了，白花花的午后阳光底下，世界只剩下一片刺眼的安静。"},
	{"s": "", "t": "你慢慢转过身。那根断了半截的铁链还悬在横杠上，空荡荡地来回摆动，一下，又一下，轻敲在铁柱上。"},
	{"s": "", "t": "不远处的白灰石子地上，静静躺着一只小红鞋。那只原本就半松的蝴蝶结，这会儿彻底散开了。"},
]

const DLG_ZHOU_DREAM_SHOES: Array[Dictionary] = [
	{"s": "", "t": "刺眼的白光慢慢退成屋檐下一小片阴凉。水泥地上摆着一只边缘磕掉蓝漆的白搪瓷水盆，水很清，水面浮着一点细灰。"},
	{"s": "", "t": "你蹲在盆边，把拧干的旧毛巾折成小块，低头擦那双小红鞋。鞋头的灰擦掉，鞋帮的泥擦掉，再把松掉的鞋带仔细系回一个平整的蝴蝶结。"},
	{"s": "", "t": "从头到尾没有说一句话，也没有哭。只是水盆里的水一点点变浑，一双粗糙的手把两只小鞋擦得像刚买回来那天一样干净。"},
	{"s": "", "t": "搪瓷盆里的倒影慢慢暗下去，凉风从窗缝溜进来，耳边重新响起老宅客厅墙钟缓慢的嘀嗒声。"},
	{"s": "", "t": "你在自己卧室的黑暗里缓缓睁开眼。被角还温着，可眼眶发干——你终于明白，为什么三年来老周要在每个夜里，一声不吭地去拧紧那些螺丝、试遍每一盏早已亮着的灯。"},
]


# ==============================================================================
# 3. 卧室七日假期日记本选项（10月2日 ~ 10月7日）
# ==============================================================================

const DIARY_PROMPTS: Dictionary = {
	1: [
		{
			"label": "记下厨房那句「忘了」",
			"entry": "10月2日：替妈买盐却在旧桥聊忘了，她停了半秒说还有半袋，客厅墙钟走得比城里慢半拍。",
			"relax": 8,
		},
		{
			"label": "记下旧日记本里的半句话",
			"entry": "10月2日：翻开桌上的旧本子，当年写着「我要离开这里」，下面不知何时补了四个字——「也走不远」。",
			"relax": 7,
		},
		{
			"label": "记下冰汽水与没电的手机",
			"entry": "10月2日：手机没电反而清净，陈叔递来的汽水凉得透手，走在老街石板上不用赶三号线。",
			"relax": 9,
		},
	],
	2: [
		{
			"label": "记下压平折角的《出城记》",
			"entry": "10月3日：替小满把《出城记》的折角压平了一宿，才发现陈叔嘴上嫌她折腾，却把散页按页码理得整整齐齐。",
			"relax": 8,
		},
		{
			"label": "记下锁进木箱的二十岁",
			"entry": "10月3日：原来大人不是天生就会拦人，有些人把当年没敢拆开的路锁进旧木箱，三十年后还卡在喉咙口。",
			"relax": 9,
		},
		{
			"label": "记下旧桥晚风与慢慢松开的肩",
			"entry": "10月3日：在镇东河边吹了很久的风，看水波一圈圈散开，忽然发现自己一整天没算过加班费。",
			"relax": 10,
		},
	],
	3: [
		{
			"label": "记下清晨门帘前的背影",
			"entry": "10月4日：清早小卖部的门帘被风撩起，谁都没有把话说透，可有些结松了一寸，人就能迈出一步。",
			"relax": 8,
		},
		{
			"label": "记下白日光里的旧游乐场",
			"entry": "10月4日：午后太阳把旧游乐场晒得发白，秋千铁链上那颗松了半圈的螺丝，在风里轻轻响了一下。",
			"relax": 7,
		},
		{
			"label": "记下老街午后的烟火气",
			"entry": "10月4日：替街坊搭了把手，看小孩举着风车跑过石板路，原来不赶产量的一天也可以这么长。",
			"relax": 10,
		},
	],
	4: [
		{
			"label": "记下夜里亮起的一排路灯",
			"entry": "10月5日：电路箱合闸那一刻，老街路灯一盏接一盏亮了，飞蛾扑进暖黄光晕，老周仰着头站了很久。",
			"relax": 9,
		},
		{
			"label": "记下蓝皮本上发抖的字迹",
			"entry": "10月5日：连续三年，每天一行，笔画越往后越抖——不是所有东西都能修好，但有人愿意替暗处留一盏灯。",
			"relax": 8,
		},
		{
			"label": "记下白昼秋千与小红鞋",
			"entry": "10月5日：梦里的午后太阳太白了，原来一句平常的「来得及的」，能把一个人留在原地这么多年。",
			"relax": 9,
		},
	],
	5: [
		{
			"label": "记下锁进抽屉底的旧磁带",
			"entry": "10月6日：吴叔把「给阿棠，明天九点，老地方」擦净锁进抽屉最底，有些告别一辈子没说出口，也算体面送完了。",
			"relax": 9,
		},
		{
			"label": "记下松香与老收音机的电流声",
			"entry": "10月6日：在修理店坐了半天，松香味混着老电台的沙沙声，吴叔说表慢两分钟没坏处，人不用总被时间催。",
			"relax": 10,
		},
		{
			"label": "记下房门后压低声音的电话",
			"entry": "10月6日：夜里听见妈在门后说家里缺钱却不敢告诉我；月光下摸着旧手表，心里沉沉的，也醒过来了。",
			"relax": 8,
		},
	],
	6: [
		{
			"label": "记下塞进包里的热煮鸡蛋",
			"entry": "10月7日：临走前妈什么难处也没提，只追出来往红蓝袋里塞了几个热煮鸡蛋，晨光把她挥手的影子拉得很长。",
			"relax": 10,
		},
		{
			"label": "记下带回狼城的慢半拍",
			"entry": "10月7日：过期凤梨罐头和流水线还在城里等着，但这七天我终于看清了老镇上每个人的脸，不再只盯着表盘走。",
			"relax": 10,
		},
		{
			"label": "记下「离开的下一步」",
			"entry": "10月7日：把写满字的旧本子装回包里——离开不是为了逃掉这里，是知道无论走多远，我都记得他们怎么活着。",
			"relax": 10,
		},
	],
}


# ==============================================================================
# 内部类型安全访问辅助（严格遵守 Godot 4.7 显式类型）
# ==============================================================================

static func _line(speaker: String, text: String) -> Dictionary:
	var entry: Dictionary = {"s": speaker, "t": text}
	return entry


static func _s_int(state: RefCounted, prop: String, fallback: int = 0) -> int:
	if state == null:
		return fallback
	var v: Variant = state.get(prop)
	if v == null:
		return fallback
	return int(v)


static func _s_bool(state: RefCounted, prop: String, fallback: bool = false) -> bool:
	if state == null:
		return fallback
	var v: Variant = state.get(prop)
	if v == null:
		return fallback
	return bool(v)


static func _s_str(state: RefCounted, prop: String, fallback: String = "") -> String:
	if state == null:
		return fallback
	var v: Variant = state.get(prop)
	if v == null:
		return fallback
	return str(v)


static func _s_arr(state: RefCounted, prop: String) -> Array:
	if state == null:
		return []
	var v: Variant = state.get(prop)
	if v is Array:
		return v as Array
	return []


static func _s_mood_label(state: RefCounted) -> String:
	if state != null and state.has_method("mood_label"):
		var v: Variant = state.call("mood_label")
		return str(v)
	var t: int = _s_int(state, "tension", 50)
	if t >= 66:
		return "狼城惯性 · 紧绷"
	if t >= 42:
		return "渐慢下来 · 喘口气"
	if t >= 20:
		return "融入老镇 · 松弛"
	return "看见彼此 · 澄明"


static func _s_total_minigames(state: RefCounted) -> int:
	if state != null and state.has_method("total_minigame_plays"):
		var v: Variant = state.call("total_minigame_plays")
		return int(v)
	var r_arr: Array = _s_arr(state, "radio_tuned_ids")
	return (
		_s_int(state, "stone_skip_plays", 0)
		+ _s_int(state, "cook_mama_count", 0)
		+ _s_int(state, "zhou_cardboard_count", 0)
		+ _s_int(state, "chen_stock_count", 0)
		+ r_arr.size()
		+ _s_int(state, "pinwheel_plays", 0)
	)


# ==============================================================================
# 4. 动态晨醒独白（第 2 ~ 6 日，随 tension 紧绷度变化）
# ==============================================================================

static func get_morning_wakeup_lines(day: int, tension: int, mood_text: String) -> Array[Dictionary]:
	var d: int = clampi(day, 1, 6)
	var is_tense: bool = tension >= 50
	var mood_note: String = mood_text.strip_edges()
	var lines: Array[Dictionary] = []

	match d:
		1:
			if is_tense:
				lines.append(_line("", "10月2日。长途车颠簸的余劲还留在小腿肚里，睁眼第一反应仍是伸手去摸枕边那台没电的手机。"))
				lines.append(_line("", "屋里飘着晒过太阳的旧棉被和樟脑丸气味。肩膀端得还是太高，像是下一秒就要赶早班地铁。"))
			else:
				lines.append(_line("", "10月2日。细尘在木窗格斜进来的光柱里缓缓打转，院外静得能听见竹扫帚划过石板的声音。"))
				lines.append(_line("", "不急着赶路了。先把行李放下，在老镇慢慢走一圈吧。"))
		2:
			if is_tense:
				lines.append(_line("", "10月3日，清晨。没有闹钟，你却在六点五十八分准时醒了过来——身体还记着狼城三号线早高峰的钟点。"))
				lines.append(_line("", "伸手往枕边一摸，摸到的不是冰凉的手机壳，而是桌沿那只豁了小口的白瓷缸，和台灯下压了一宿的《出城记》。"))
				lines.append(_line("", "明明在放假，后颈却还像挂着无形的工牌。先去老陈小卖部把谱子还给小满吧，顺道提醒自己——今天走路慢半拍。"))
			else:
				lines.append(_line("", "10月3日，清晨。你是被院子里竹扫帚轻扫青砖的沙沙声、还有厨房里白瓷碗碰勺子的清响叫醒的。"))
				lines.append(_line("", "没有早高峰的人流，也没有流水线的蜂鸣。书桌台灯下，《出城记》原本翘起的纸角已经乖乖压平了。"))
				lines.append(_line("", "呼吸不知不觉合上了客厅老挂钟的拍子。吃完早饭去把谱子还给小满，午后要是有空，再去旧桥边吹吹风。"))
		3:
			if is_tense:
				lines.append(_line("", "10月4日，清晨。醒来时耳边还留着木吉他第三根弦落准的那一声颤音，心里却莫名犯急，总觉得漏看了什么工作群消息。"))
				lines.append(_line("", "昨夜梦里二十岁的陈守业把复试通知折进箱子的模样，沉甸甸地压在胸口。窗外天光把窄巷照得泛白。"))
				lines.append(_line("", "别再像过地铁闸机一样把老街一晃而过了。今天去小卖部门前看看，午后也去街角那座锈蚀的旧游乐场站一会儿。"))
			else:
				lines.append(_line("", "10月4日，清晨。碎花窗帘漏进一缕浅金天光，正好落在枕边那块泛黄表盘的旧手表上。"))
				lines.append(_line("", "做过昨夜那个三十年前的梦，再想起街口那间小卖部，父女俩的争执忽然不再只是呛人的火气。"))
				lines.append(_line("", "厨房里水壶轻轻哼了起来。假期刚好过半，吃过早饭去店口见见小满，下午再去那片总是绕路而过的旧游乐场走走。"))
		4:
			if is_tense:
				lines.append(_line("", "10月5日，清晨。昨晚似有若无的金属轻响还挂在耳际，也可能是狼城高架桥边常年浅眠落下的毛病。"))
				lines.append(_line("", "日历翻到十月五号，离返程只剩两天，一想到罐头厂四号流水线，下颌又不自觉咬紧了一分。"))
				lines.append(_line("", "可推开窗往东头望去，旧游乐场围栏边那盏路灯在发白的天色里还亮着——有人守了一整夜，只为了不让它灭掉。"))
			else:
				lines.append(_line("", "10月5日，清晨。一夜无梦，直到檐下两只麻雀为半粒米吵起来才慢悠悠睁眼。"))
				lines.append(_line("", "窗缝里飘进巷口早点摊的煤炉气和热馒头香。你忽然想起老周那双手——白天捋平一摞摞硬纸壳，夜里提灯写字却微微发抖。"))
				lines.append(_line("", "不必急着把今天排满。老镇的慢呼吸好像已经悄悄顺进你的手腕里了。"))
		5:
			if is_tense:
				lines.append(_line("", "10月6日，清晨。客厅那口老挂钟把你震醒时，天还没亮透，后颈一层细汗——梦里白花花的午后秋千和那只小红鞋还晃在眼前。"))
				lines.append(_line("", "明天一早就要坐中巴回狼城，心里有一股焦躁催着你现在就把红蓝编织袋装满、早点结束这趟假期。"))
				lines.append(_line("", "先别急着收拾包。东屋柜子最里头还有台磕角的旧录音机，拿去街尾吴叔那儿看看，顺便在矮凳上坐一会儿吧。"))
			else:
				lines.append(_line("", "10月6日，清晨。灰蓝色的天光里，客厅挂钟轻敲了一声。闭眼片刻，白搪瓷盆边擦得干干净净的那双小红鞋还在心口发暖，也发酸。"))
				lines.append(_line("", "你在床沿静静坐了整整一分钟，没有摸手机，没有看时间，也没有盘算返程的车次。"))
				lines.append(_line("", "街尾吴叔修理店的卷帘门这会儿大概刚拉起来。翻出东屋柜里的旧录音机，去听听老电台的电流声吧。"))
		_:
			if is_tense:
				lines.append(_line("", "10月7日，清晨。返程的中巴已经在镇口等着了，狼城流水线单调的嗡鸣仿佛隔着几百公里又来拽你的袖口。"))
				lines.append(_line("", "换洗衣服、身份证、旧日记本和那块走慢的旧手表都装进了包。灶台上传来开水滚过蛋壳的轻响——妈妈大概绝口不会提昨晚那通电话。"))
				lines.append(_line("", "胸口虽然还紧着，这一次走出门槛，别走得太快了。"))
			else:
				lines.append(_line("", "10月7日，清晨。晨光又薄又暖，斜斜铺在磨旧的木地板上。行李早已收妥，包里多出了一块慢慢走的表，和这六天攒下的许多轻声瞬间。"))
				lines.append(_line("", "厨房锅里水波咕嘟轻响，煮鸡蛋的香气漫进客厅。昨夜门缝里的低语没有神奇解开，狼城的凤梨罐头也还堆在工位旁，可你脚下头一回觉得稳当。"))
				lines.append(_line("", "去门口见见妈妈吧。中巴发车前，好好看她一眼。"))

	if not mood_note.is_empty():
		if is_tense:
			lines.append(_line("", "低头瞥见腕上慢半拍的表针，心口像是还贴着一张未撕下的便签：「%s」。" % mood_note))
		else:
			lines.append(_line("", "窗外风声很轻，腕上旧表不紧不慢地走着。此刻心境停在「%s」这一格。" % mood_note))

	return lines


# ==============================================================================
# 5. 七位老镇人物每日动态闲谈（按 day、slot、主线进度与小游戏温暖度）
# ==============================================================================

static func get_npc_daily_banter(npc_id: String, state: RefCounted) -> Array[Dictionary]:
	var day: int = clampi(_s_int(state, "day", 1), 1, 6)
	var slot: int = clampi(_s_int(state, "slot", 1), 0, 3)

	match npc_id:
		"mama":
			return _banter_mama(day, slot, state)
		"chen":
			return _banter_chen(day, slot, state)
		"xiaoman":
			return _banter_xiaoman(day, slot, state)
		"zhou":
			return _banter_zhou(day, slot, state)
		"wu":
			return _banter_wu(day, slot, state)
		"kids":
			return _banter_kids(day, slot, state)
		"station_clerk":
			return _banter_station_clerk(day, slot, state)
		_:
			var fallback: Array[Dictionary] = [
				_line("", "巷子里风吹过晾衣绳，远处隐约传来谁家收音机模糊的调子。"),
			]
			return fallback


static func _banter_mama(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var cook_cnt: int = _s_int(state, "cook_mama_count", 0)
	var warmth: int = _s_int(state, "warmth_mama", 0)
	var tension: int = _s_int(state, "tension", 70)
	var salt_done: bool = _s_bool(state, "forgot_salt_dinner_done", false)
	var phone_heard: bool = _s_bool(state, "mama_phone_heard", false)
	var eggs_done: bool = _s_bool(state, "dawn_eggs_received", false)
	var skip_best: int = _s_int(state, "stone_skip_best", 0)
	var lines: Array[Dictionary] = []

	if day == 6 and slot == 0:
		if eggs_done:
			lines.append(_line("妈妈", "煮鸡蛋剥壳小心烫手，红蓝袋子里我还多塞了张纸巾。"))
			lines.append(_line("妈妈", "车上空调要是凉，把外套披上。到了厂里，先吃口热饭再发信息。"))
		else:
			lines.append(_line("", "妈妈系着洗得发白的碎花围裙站在门槛边，手里攥着一只冒着微热的红蓝条纹塑料袋。"))
			lines.append(_line("妈妈", "锅里刚煮好的鸡蛋，带着路上吃。别老买车站那些又贵又硬的面包。"))
		if cook_cnt > 0:
			lines.append(_line("妈妈", "这回回家你还帮我炒了%d顿菜，往后一个人在城里，别老拿泡面凑合。" % cook_cnt))
		return lines

	if slot == 3:
		if phone_heard:
			lines.append(_line("", "房门虚掩着一条窄缝，屋里灯已经灭了。听见你的脚步，里头隔了两秒才传来轻轻一声。"))
			lines.append(_line("妈妈", "还没睡呢？刚才是你表姨打来问点家常，没事。快回去躺着，明早别着凉。"))
		else:
			lines.append(_line("", "客厅只留了一盏小瓦数节能灯，妈妈把折好的衣服压在沙发扶手上，揉了揉后腰。"))
			lines.append(_line("妈妈", "怎么还不睡？外头起风了，老宅夜里潮，回屋早点盖好被子。"))
		return lines

	if slot == 0:
		lines.append(_line("", "厨房灶台上熬着稀饭，豁口白瓷碗并排摆在油布桌上，蒸笼缝里冒出淡淡白气。"))
		if day <= 2:
			lines.append(_line("妈妈", "起这么早干啥，放假不多睡会儿？米粥在锅里温着，先垫一口再出门。"))
		elif day <= 4:
			lines.append(_line("妈妈", "今儿太阳不错，我把你屋那床薄被抱院里晒了晒。中午要是去街坊那儿坐，别空着手乱跑。"))
		else:
			lines.append(_line("妈妈", "一晃就到假期尾巴了。多喝碗热粥，明天坐车颠簸，胃里别空着。"))
		if tension < 45:
			lines.append(_line("妈妈", "瞧你这两天气色倒比刚下车那会儿舒展多了，眉头没拧成疙瘩。"))
		return lines

	if slot == 2:
		lines.append(_line("", "铁锅刚刷净，妈妈正低头择一把嫩青菜，灯光照出她鬓角新添的一大片霜白。"))
		if salt_done and day == 2:
			lines.append(_line("妈妈", "今天盐罐满着呢，不用再跑老陈那儿忘了买回来啦。"))
		elif cook_cnt >= 2 or warmth >= 15:
			lines.append(_line("妈妈", "有你在旁边递盘子切蒜，这灶台倒热闹不少。平时我一个人，经常一碗面条就打发了。"))
			lines.append(_line("我", "妈，腰要是不舒服别硬撑着弯腰。"))
			lines.append(_line("妈妈", "没事，老毛病，活动活动反倒松快。趁热端菜吧。"))
		elif cook_cnt == 1:
			lines.append(_line("妈妈", "上回你炒的那盘菜火候挺稳，没白在城里自己开火。今晚还想搭把手不？"))
		else:
			lines.append(_line("妈妈", "逛累了吧？歇会儿就开饭。菜市场那家豆腐今天嫩得很。"))
		if skip_best >= 4 and day >= 3:
			lines.append(_line("妈妈", "刚听桥头买菜的婶子说你在河边打水漂呢——小时候你裤脚湿半截回家，也是这样。"))
		return lines

	lines.append(_line("", "客厅安静得很，茶几上留着半杯温水、两包未拆的感冒冲剂，和妈妈出门上班前顺手压好的围裙。"))
	lines.append(_line("", "傍晚五点半左右她才会拎着菜篮回家。"))
	return lines


static func _banter_chen(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var stock_cnt: int = _s_int(state, "chen_stock_count", 0)
	var warmth: int = _s_int(state, "warmth_chen", 0)
	var slam_seen: bool = _s_bool(state, "shop_slam_seen", false)
	var resolved: bool = _s_bool(state, "chen_morning_resolved", false)
	var ending_id: String = _s_str(state, "chen_ending_id", "")
	var lines: Array[Dictionary] = []

	if slot == 3:
		lines.append(_line("", "卷帘门已经拉下一大半，门缝里透出柜台后一截昏黄灯泡的光。老陈正拨拉着旧算盘核今日零钱。"))
		lines.append(_line("陈叔", "这么晚了还不回家睡觉？桥那头风硬，当心吹头疼。买酱油明天早起再来。"))
		return lines

	if day == 1 and not slam_seen:
		lines.append(_line("", "陈叔坐在店门口摇着磨边蒲扇，听见脚步抬头眯眼一认，顺手就拉开嗡嗡作响的旧冰柜。"))
		lines.append(_line("陈叔", "回来啦？瘦了一圈啊。拿着，橘子汽水，请你的，别客气。"))
		lines.append(_line("陈叔", "城里厂子忙归忙，放假就好好喘口气，别跟老镇抢时间。"))
		return lines

	if slam_seen and not resolved:
		lines.append(_line("", "老陈站在柜台后，嘴上绷着，手里却把一排饼干盒反反复复对齐了三遍，目光时不时往门帘外飘。"))
		lines.append(_line("陈叔", "哼，一个个翅膀硬了就觉得老镇容不下。你别替她说话——要买什么自己拿，零钱搁盒里。"))
		if stock_cnt > 0:
			lines.append(_line("陈叔", "……倒谢谢你前头帮我理那排货架，省得我弯腰找半天。"))
		return lines

	if resolved:
		if ending_id == "reread_give":
			lines.append(_line("", "柜台上的收音机声音调低了些。老陈擦着玻璃瓶，脸上的拧巴散开了一小半。"))
			lines.append(_line("陈叔", "那丫头现在车票自己攥着，也好。我操心半辈子，到底替不了她走路。"))
			lines.append(_line("陈叔", "对了，后头屋里那把老吉他我让风透了透气，弦没锈。"))
		elif ending_id == "unreread_give":
			lines.append(_line("", "老陈泡了一缸子浓茶，看见你进来，罕见地先笑了半声，又很快收住。"))
			lines.append(_line("陈叔", "小满今天帮我点了半小时货，没摔门。这孩子……其实就是脾气像我，犟。"))
		else:
			lines.append(_line("", "店里安静得能听见冰柜压缩机启动的轻颤。老陈把一包新拆封的吉他弦悄悄压在饼干桶后头。"))
			lines.append(_line("陈叔", "人总归得按着安稳的路走。……来，喝瓶汽水，别站着。"))
	else:
		if slot == 0:
			lines.append(_line("陈叔", "起得挺早啊。刚到的绿豆糕还松软，带两块回家给你妈配粥。"))
		elif slot == 2:
			lines.append(_line("陈叔", "傍晚买醋买盐的人最多，刚消停一会儿。老镇这几年买卖清淡，倒图个自在。"))
		else:
			lines.append(_line("陈叔", "午后困得睁不开眼，全靠收音机里那点戏文提神。坐小凳上歇会儿呗。"))

	if stock_cnt >= 2:
		lines.append(_line("陈叔", "你帮我理了%d回货架，摆得比我在镇上找过的小工都齐整——你们厂里练出来的眼力吧？别累着，汽水随便拿。" % stock_cnt))
	elif stock_cnt == 1:
		lines.append(_line("陈叔", "上回谢你帮着理货，老货架清亮多了。放假少操点心，慢慢逛。"))
	elif warmth >= 15:
		lines.append(_line("陈叔", "这几天常来小店坐，店里都比平时热闹。别客气，冰柜里汽水自己拿。"))

	if day >= 5:
		lines.append(_line("陈叔", "快返程了吧？在狼城要是遇着什么卡壳的事，别一个人死扛，回来歇两天不丢人。"))

	return lines


static func _banter_xiaoman(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var bridge_done: bool = _s_bool(state, "bridge_xiaoman_talked", false)
	var resolved: bool = _s_bool(state, "chen_morning_resolved", false)
	var ending_id: String = _s_str(state, "chen_ending_id", "")
	var skip_best: int = _s_int(state, "stone_skip_best", 0)
	var tension: int = _s_int(state, "tension", 70)
	var lines: Array[Dictionary] = []

	if not bridge_done:
		lines.append(_line("", "陈小满抱着吉他坐在桥栏杆阴影里，指腹上磨着一层薄茧，目光一直落在缓缓流走的秋水上。"))
		lines.append(_line("陈小满", "哥，你也觉得我是在瞎折腾吗？"))
		return lines

	if not resolved:
		if slot == 0:
			lines.append(_line("陈小满", "昨晚没怎么睡踏实，又把《出城记》副歌改了两个和弦。谢谢你帮我把谱子折角压平。"))
		elif slot == 2:
			lines.append(_line("陈小满", "傍晚这会儿店里最安静，我爸在前面算账，我就趁机多练两遍指法。"))
		else:
			lines.append(_line("陈小满", "哥，狼城真像电视里那样，晚上十一点马路还亮得像白天吗？"))
		if tension < 50:
			lines.append(_line("陈小满", "不过你今天说话慢了好多，不像刚回来那天老下意识看手表。"))
		if skip_best > 0:
			lines.append(_line("陈小满", "刚才路过桥头看见你在河边打水漂了。说真的，能安安静静发会儿呆，比写完一首歌还难。"))
		return lines

	if ending_id == "reread_give":
		lines.append(_line("", "陈小满把吉他背带理顺，眼神比前两天清亮许多，没了那股绷紧的刺。"))
		lines.append(_line("陈小满", "去县里的车票我这次自己买了，塞在琴包最里层。"))
		lines.append(_line("陈小满", "走之前，我想把《出城记》完完整整弹一遍给我爸听——他爱听不听，至少我不再躲着弹了。"))
	elif ending_id == "unreread_give":
		lines.append(_line("陈小满", "哥，谢谢你那封信。我以前真以为他从来没支持过我。"))
		lines.append(_line("陈小满", "虽然他嘴上还是硬邦邦的，可我心里轻了好多。比赛我还是想试试。"))
	else:
		lines.append(_line("", "陈小满把几页手写谱折好塞回琴袋，拉链拉到一半停了一下。"))
		lines.append(_line("陈小满", "没事，哥。至少那晚在桥上，有人认真听我把话说完了。以后有机会，再把新歌寄给你听。"))

	if day >= 5:
		lines.append(_line("陈小满", "你回狼城路上注意安全啊。等哪天我也走出去了，说不定能在大站台上撞见。"))

	return lines


static func _banter_zhou(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var cb_cnt: int = _s_int(state, "zhou_cardboard_count", 0)
	var warmth: int = _s_int(state, "warmth_zhou", 0)
	var pg_day: bool = _s_bool(state, "playground_day_visited", false)
	var choice_done: bool = _s_bool(state, "zhou_choice_done", false)
	var dream_done: bool = _s_bool(state, "zhou_dream_done", false)
	var ending_id: String = _s_str(state, "zhou_ending_id", "")
	var lines: Array[Dictionary] = []

	if slot == 3 and pg_day:
		if choice_done:
			lines.append(_line("", "暖黄的街灯光落满石子地，几只飞蛾绕着灯罩缓缓打转。老周提着灯站在秋千旁，手轻轻搭在铁链上。"))
			if ending_id.find("B") != -1 or ending_id.find("reveal") != -1 or ending_id == "branch_b":
				lines.append(_line("老周", "……灯都亮着。"))
				lines.append(_line("老周", "天凉，回去吧。我再看一会儿就走。"))
			else:
				lines.append(_line("老周", "……路灯好了，夜里走路亮堂。"))
				lines.append(_line("", "他抬手试了试最近那盏灯的开关，停了半秒，又放下来。"))
		else:
			lines.append(_line("", "手电微光在铁柱上缓慢移动。老周咬着手电柄，低头把一颗生锈的螺帽一点点往里拧紧。"))
			lines.append(_line("老周", "……别靠太近，地上有碎玻璃。"))
		return lines

	if choice_done or dream_done:
		lines.append(_line("", "废品站门口的硬纸壳码得方方正正。老周听见脚步抬头看了你一眼，这次没有立刻低回下去。"))
		if ending_id.find("B") != -1 or ending_id.find("reveal") != -1 or ending_id == "branch_b":
			lines.append(_line("老周", "……知道了，就知道了。"))
			lines.append(_line("老周", "纸壳还剩两捆，不急。"))
		else:
			lines.append(_line("老周", "游乐场围挡那几颗螺丝，我今早又紧了一遍。"))
			lines.append(_line("老周", "……稳当了。"))
		if cb_cnt >= 2 or warmth >= 15:
			lines.append(_line("", "他从帆布包旁拿出一副干净的线手套，推到你手边的矮木箱上。"))
			lines.append(_line("老周", "回城了，走夜路……脚下看着点，别光低头赶。"))
		elif cb_cnt == 1:
			lines.append(_line("老周", "上回你捆那摞纸壳，结打得紧。坐会儿吧。"))
		return lines

	if slot == 0:
		lines.append(_line("", "清晨露水还没干，老周已经蹲在废品站门前，把受潮的纸箱一张张挑出来晒在砖墙边。"))
		lines.append(_line("老周", "……"))
		if cb_cnt > 0:
			lines.append(_line("老周", "纸边别踩湿。……上回谢了。"))
		else:
			lines.append(_line("老周", "地上滑，绕着走。"))
	elif slot == 2:
		lines.append(_line("", "傍晚天色暗下来，老周把捆好的纸壳拖回檐下，又顺手往旧帆布包里塞了一把钢扳手。"))
		if cb_cnt > 0:
			lines.append(_line("老周", "绳结拉得不错。……天黑了，早点回家吃饭。"))
		else:
			lines.append(_line("老周", "……快黑天了，回家吧。"))
	else:
		lines.append(_line("", "老周低头把硬纸壳捋平，拉紧尼龙绳，动作又慢又稳。"))
		if cb_cnt > 0:
			lines.append(_line("老周", "……想搭手的话，绳子在箱边。不急。"))
		else:
			if day <= 2:
				lines.append(_line("老周", "……"))
			else:
				lines.append(_line("老周", "……走吧。"))

	return lines


static func _banter_wu(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var tuned_arr: Array = _s_arr(state, "radio_tuned_ids")
	var tuned_cnt: int = tuned_arr.size()
	var warmth: int = _s_int(state, "warmth_wu", 0)
	var repair_done: bool = _s_bool(state, "wu_repair_done", false)
	var tang_done: bool = _s_bool(state, "tang_farewell_done", false)
	var dream_done: bool = _s_bool(state, "wu_dream_done", false)
	var heard_wolf: bool = false
	var heard_oldies: bool = false
	for item: Variant in tuned_arr:
		var sid: String = str(item)
		if sid == "wolf_city":
			heard_wolf = true
		elif sid == "oldies":
			heard_oldies = true
	var lines: Array[Dictionary] = []

	if slot == 3:
		lines.append(_line("", "街尾修理店的木门已经合紧，里头黑着灯，只从门缝里飘出一缕还没散尽的松香和机油味。"))
		return lines

	if tang_done or dream_done:
		lines.append(_line("", "工作台擦得比前两天更干净。吴叔摘下厚眼镜用衣角哈了口气擦着，桌角那只底抽屉安安静静地合着。"))
		lines.append(_line("吴叔", "来了？坐小马扎歇会儿。刚烧的开水，晾温了。"))
		lines.append(_line("吴叔", "海南暖和。人能去个暖和地方享清福，挺好的。"))
		if day >= 5:
			lines.append(_line("", "他低头瞥见你腕上那块走慢的旧表，轻轻点了点头。"))
			lines.append(_line("吴叔", "表走慢两分钟没坏处。省得人一天到晚被它赶着跑，连回头看一眼的工夫都没有。"))
		return lines

	if day == 1 and slot == 1:
		lines.append(_line("", "吴叔坐在店门外矮凳上，隔着厚镜片低头拧一台老式晶体管收音机的旋钮，沙沙电流声混着秋风。"))
		lines.append(_line("吴叔", "回来了？进屋坐。……开着呢，总得吃饭。"))
		lines.append(_line("吴叔", "老东西都这样，毛病慢慢找，急不得。"))
		return lines

	if repair_done:
		lines.append(_line("吴叔", "那台旧录音机换完电容走带稳多了，声音清亮。放家里还能听好些年。"))
	elif slot == 0:
		lines.append(_line("吴叔", "早。刚把电烙铁通上电，一早手稳，最适合焊细线。"))
	elif slot == 2:
		lines.append(_line("吴叔", "傍晚光线暗了，细活儿干不动，就听听老电台。"))
	else:
		lines.append(_line("吴叔", "午后街尾静，正好修点小玩意儿。桌上那台老收音机你要是闲着，随便拧着玩。"))

	if tuned_cnt >= 3:
		lines.append(_line("吴叔", "难得现在还有年轻人耐着性子拧老收音机，都调出%d个台了。" % tuned_cnt))
		if heard_oldies:
			lines.append(_line("吴叔", "96.8 那首老吉他调子，我听着耳熟得很，像是二十多年前夏夜里常放的。"))
		elif heard_wolf:
			lines.append(_line("吴叔", "狼城那个广播语速太急，听得人脑仁发紧。还是咱们老镇气象台听着踏实。"))
	elif tuned_cnt > 0:
		lines.append(_line("吴叔", "刚才你调出来的波段信号挺稳，天线角度正好。"))
	elif warmth >= 15:
		lines.append(_line("吴叔", "这几天难得有人肯在街尾坐得住，陪我这老头子听会儿电流声也挺好。"))

	return lines


static func _banter_kids(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var pw_plays: int = _s_int(state, "pinwheel_plays", 0)
	var pw_best: int = _s_int(state, "pinwheel_best", 0)
	var skip_best: int = _s_int(state, "stone_skip_best", 0)
	var lamps_lit: bool = _s_bool(state, "zhou_circuit_done", false) or _s_bool(state, "zhou_choice_done", false)
	var lines: Array[Dictionary] = []

	if slot >= 2:
		lines.append(_line("", "巷口传出几声家长喊回家吃饭的吆喝，举风车的小孩们一溜烟跑回了各自院门。"))
		return lines

	if pw_plays > 0:
		if pw_best > 0:
			lines.append(_line("小孩", "大哥哥！你刚才带我们转风车转得最稳啦，最高转了%d分呢！" % pw_best))
		else:
			lines.append(_line("小孩", "大哥哥！你刚才带我们转风车可好玩啦，风一吹呼呼响！"))
		lines.append(_line("扎羊角辫的小女孩", "风从旧桥那边吹过来的时候，彩纸一转就变成一朵大花！待会儿还玩不玩？"))
	elif slot == 0:
		lines.append(_line("小孩", "早呀！今天风大，我们在街心比赛谁的风车转得久！"))
		lines.append(_line("扎羊角辫的小女孩", "你从大城市回来的，大城市里也有卖五毛钱一只的纸风车吗？"))
	else:
		lines.append(_line("小孩", "哇，快看，风来了！跑起来就能转得飞快！"))
		lines.append(_line("扎羊角辫的小女孩", "我妈说放假回来的人都老累老累的，可你现在看起来没那么困啦。"))

	if lamps_lit:
		lines.append(_line("小孩", "对了！昨晚东头游乐场的路灯全亮起来啦，暖黄暖黄的，老周爷爷还帮我们把滚进去的弹珠捡出来了！"))
	if skip_best >= 3:
		lines.append(_line("扎羊角辫的小女孩", "听说你在河边甩石片连跳了%d下！下次教教我们挑扁石头呗！" % skip_best))
	if day >= 5:
		lines.append(_line("小孩", "你明天就要坐镇口中巴回去了呀？那下次放假，还来街心看我们转风车好不好？"))

	return lines


static func _banter_station_clerk(day: int, slot: int, state: RefCounted) -> Array[Dictionary]:
	var bridge_done: bool = _s_bool(state, "bridge_xiaoman_talked", false)
	var chen_done: bool = _s_bool(state, "chen_morning_resolved", false)
	var tension: int = _s_int(state, "tension", 70)
	var skip_best: int = _s_int(state, "stone_skip_best", 0)
	var lines: Array[Dictionary] = []

	if day == 6:
		lines.append(_line("", "售票窗口里挂着泛黄的班车时刻表，戴蓝袖套的售票员盖完章，抬眼朝你点点头。"))
		lines.append(_line("售票员", "十月七号回狼城的早班中巴在镇口牌子边候着呢，别落了东西。"))
		lines.append(_line("售票员", "包里挺香啊，家里煮的鸡蛋？路上慢点，下回歇假别隔太久再回来。"))
		return lines

	if slot == 3:
		lines.append(_line("", "老镇车站售票窗拉下了木挡板，只剩屋檐下一盏小灯照着空荡荡的长条木椅。"))
		return lines

	if bridge_done and not chen_done and day <= 3:
		lines.append(_line("售票员", "查旧票根记录啊？柜台里那几本发黄的登记簿我都收着呢。"))
		lines.append(_line("售票员", "前两年夏天出镇的年轻人多，买完票当天又来退的也不是头一回见——老镇不大，家里的绳总牵得紧。"))
		return lines

	if day == 1:
		lines.append(_line("售票员", "国庆回老家呀？镇口那块红漆牌子前两天才新描过，看着精神多了吧。"))
		lines.append(_line("售票员", "回程票不急，十月七号早上再买也来得及，先把步子放慢两天。"))
	elif day <= 4:
		lines.append(_line("售票员", "午后车少，就剩两趟去县里的班车。闲着听听河风挺清静。"))
		if tension < 48:
			lines.append(_line("售票员", "说起来，你今天神色比前两天刚下车时松快多了，像真回到老家歇过劲了。"))
		if skip_best > 0:
			lines.append(_line("售票员", "刚隔着窗见你在旧桥那头往河面甩石片呢，手腕挺稳。"))
	else:
		lines.append(_line("售票员", "明天就是十月七号返程高峰了，每次长假都这样——刚在老镇睡踏实两天，就又该拎包回城。"))
		lines.append(_line("售票员", "今儿趁天色还早，多陪家里人吃顿热饭吧。"))

	return lines


# ==============================================================================
# 6. 日常小游戏结束后的温和反馈对白
# ==============================================================================

static func get_minigame_reaction(game_id: String, result_val: int, extra: String = "") -> Array[Dictionary]:
	var lines: Array[Dictionary] = []

	match game_id:
		"stone_skip":
			if result_val >= 5:
				lines.append(_line("", "扁石片贴着秋水连跳了 %d 下，轻巧地掠过桥洞倒影，一直滑到对岸芦苇影里才沉下去。" % result_val))
				lines.append(_line("", "一只灰褐蜻蜓惊起又落回苇尖。整整一分钟里，你完全忘了狼城今天是星期几。"))
			elif result_val >= 2:
				lines.append(_line("", "石片在水面清脆地弹了 %d 下，涟漪一圈套着一圈往桥墩散开。" % result_val))
				lines.append(_line("", "手腕终于不再像拧螺丝那样死死较劲了。秋风吹在脸上，有些凉，也很清醒。"))
			else:
				lines.append(_line("", "扑通一声，石片刚碰水就直直沉了下去，只溅起一朵小小的白水花。"))
				lines.append(_line("", "换作平时大概会懊恼没做好，可站在这条慢悠悠的老河边，打不漂一块石头，竟然也挺轻松的。"))

		"cook_mama":
			var dish: String = extra.strip_edges()
			if dish.is_empty():
				dish = "家常小炒"
			if result_val >= 80:
				lines.append(_line("", "锅气裹着蒜香在厨房里铺开，一盘热腾腾的「%s」稳稳落进白瓷盘。" % dish))
				lines.append(_line("妈妈", "哟，火候正好，咸淡也稳！比你刚离家那会儿强多了。"))
				lines.append(_line("", "她笑着拿筷子先把最嫩的几片拨进你那只豁口瓷碗，眼里难得没有挂着操心事。"))
			elif result_val >= 50:
				lines.append(_line("", "油星滋啦收住，一盘「%s」虽然卖相朴素，端上桌却满是熟悉的葱油香。" % dish))
				lines.append(_line("妈妈", "挺香！自家吃饭不讲究摆盘，趁热吃。有你在旁边搭把手，我倒省了不少劲。"))
			else:
				lines.append(_line("", "锅铲翻得慢了半拍，这盘「%s」边角微焦了一点，厨房里飘着淡淡烟火味。" % dish))
				lines.append(_line("妈妈", "没事，老灶火急，你多年没掌勺忘它脾气了。焦的夹给我，里头嫩着呢，快盛饭。"))

		"zhou_cardboard":
			if result_val >= 80:
				lines.append(_line("", "纸箱折耳压得平平整整，尼龙绳十字兜底扎得方正紧实，摞在墙根像一块规矩的砖。"))
				lines.append(_line("", "老周伸手提了提绳结，停顿半秒，极轻地点了一下头。"))
				lines.append(_line("老周", "……结实。"))
				lines.append(_line("", "他从矮木箱角摸出只一次性纸杯，给你倒了半杯温开水，放稳便退回原地继续干活。"))
			elif result_val >= 50:
				lines.append(_line("", "一摞硬纸壳总算规整地码了起来，指腹被尼龙绳勒出浅浅一道红印。"))
				lines.append(_line("老周", "行。歇会儿吧，这活儿磨手。"))
			else:
				lines.append(_line("", "纸壳角稍微有点歪，绳结拉得也松了半寸。老周蹲过来，一言不发地重新绕了两圈压实。"))
				lines.append(_line("老周", "绳要从底下穿两道才不散。……没事，慢慢来。"))

		"chen_stock":
			if result_val >= 80:
				lines.append(_line("", "酱油瓶、方便面和老式铁盒饼干标签齐齐朝外，昏暗的木货架一下清亮了不少。"))
				lines.append(_line("陈叔", "好家伙，码得比我这老掌柜还齐整！在城里流水线练出来的手脚吧？"))
				lines.append(_line("", "他转身拉开冰柜，把一瓶挂满水珠的汽水塞进你手里：「别客气，解解乏。」"))
			elif result_val >= 50:
				lines.append(_line("", "货架腾出了好几块空当，柜台前顺眼多了。老陈拿起蒲扇拍了拍身上的灰。"))
				lines.append(_line("陈叔", "多谢搭手啊，找货省事多了。快坐小凳上歇会儿，回家放假别把自己当小工使。"))
			else:
				lines.append(_line("", "几罐罐头摆得略微错开半指，老陈走过去顺手扶正，倒一点不介意。"))
				lines.append(_line("陈叔", "行了行了，放着我慢慢挪。难得回来一趟，多去外头晒晒太阳。"))

		"radio_tune":
			var st_name: String = extra.strip_edges()
			if st_name.is_empty():
				st_name = "老电台"
			lines.append(_line("", "旋钮轻轻一停，杂音退成柔和的电流底噪，「%s」的声音在松香味弥漫的小店里缓缓流了出来。" % st_name))
			if st_name.find("狼城") != -1:
				lines.append(_line("", "播音员急促的语速听得人下意识攥了攥拳。吴叔抬眼看了看你，轻轻笑了下。"))
				lines.append(_line("吴叔", "城里的声音总是赶趟儿似的。不爱听就拧开，在这儿没人催你。"))
			elif st_name.find("金曲") != -1:
				lines.append(_line("", "清亮的旧木吉他前奏飘出来时，吴叔手里的电烙铁停在半空半拍，又低头点下一颗亮晶晶的锡珠。"))
				lines.append(_line("吴叔", "老歌还是听得住。"))
			elif st_name.find("夜班") != -1:
				lines.append(_line("吴叔", "深夜台说话轻，陪过不少睡不着的人。你听着顺耳就多听会儿。"))
			else:
				lines.append(_line("吴叔", "老镇气象台报得倒准，明天大概还是晴天。"))
			if result_val >= 4:
				lines.append(_line("吴叔", "这台旧机子好些年没让人把四个波段都听全过了。信号一直在，只是平时没人耐着性子慢慢拧。"))

		"pinwheel":
			if result_val >= 80:
				lines.append(_line("", "四色纸风车在秋风里转成一圈透亮的彩晕，呼呼作响。几个小孩欢呼着顺着石板路追起你的影子。"))
				lines.append(_line("小孩", "转成一朵大花啦！大哥哥你跑得比风还稳！"))
				lines.append(_line("", "胸口吸进满满一口带着桂花和河水味的十月空气，好久没有这么单纯地跑出过汗了。"))
			elif result_val >= 50:
				lines.append(_line("", "风车迎着巷口穿堂风稳稳转着，扎羊角辫的小女孩跟在你旁边认真数着圈数，最后两人都笑停在老槐树下。"))
				lines.append(_line("扎羊角辫的小女孩", "下次风再大点，我们看它能不能转一整条街！"))
			else:
				lines.append(_line("", "阵风刚好歇了一拍，纸叶片懒洋洋地晃了两下便停住了。小孩一本正经地踮脚帮你把竹签往桥头方向偏了一点。"))
				lines.append(_line("小孩", "别急嘛，风是从旧桥那边吹过来的，等它一下就转起来啦！"))

		_:
			lines.append(_line("", "做完这件不紧不慢的小事，心里像落下一小片安稳的灰尘。"))

	return lines


# ==============================================================================
# 7. 卧室假期日记选项获取
# ==============================================================================

static func get_diary_choices(day: int) -> Array[Dictionary]:
	var d: int = clampi(day, 1, 6)
	var raw_val: Variant = DIARY_PROMPTS.get(d, [])
	var out: Array[Dictionary] = []
	if raw_val is Array:
		var raw_arr: Array = raw_val as Array
		for item: Variant in raw_arr:
			if item is Dictionary:
				out.append((item as Dictionary).duplicate())
	return out


# ==============================================================================
# 8. 定制化七日尾声记忆总览（收拢玩家全部主线抉择、日常小游戏与日记）
# ==============================================================================

static func build_epilogue_summary(state: RefCounted) -> Dictionary:
	var tension: int = _s_int(state, "tension", 50)
	var mood_str: String = _s_mood_label(state)
	var chen_end: String = _s_str(state, "chen_ending_id", "")
	var zhou_end: String = _s_str(state, "zhou_ending_id", "")
	var zhou_dream: bool = _s_bool(state, "zhou_dream_done", false)
	var zhou_lit: bool = _s_bool(state, "zhou_circuit_done", false)
	var wu_dream: bool = _s_bool(state, "wu_dream_done", false)
	var tang_done: bool = _s_bool(state, "tang_farewell_done", false)
	var wu_repair: bool = _s_bool(state, "wu_repair_done", false)
	var phone_heard: bool = _s_bool(state, "mama_phone_heard", false)
	var eggs_done: bool = _s_bool(state, "dawn_eggs_received", false)

	var skip_best: int = _s_int(state, "stone_skip_best", 0)
	var cook_cnt: int = _s_int(state, "cook_mama_count", 0)
	var cb_cnt: int = _s_int(state, "zhou_cardboard_count", 0)
	var stock_cnt: int = _s_int(state, "chen_stock_count", 0)
	var radio_arr: Array = _s_arr(state, "radio_tuned_ids")
	var radio_cnt: int = radio_arr.size()
	var pw_plays: int = _s_int(state, "pinwheel_plays", 0)
	var pw_best: int = _s_int(state, "pinwheel_best", 0)
	var diary_arr: Array = _s_arr(state, "diary_entries")
	var total_mg: int = _s_total_minigames(state)

	var title: String = ""
	var subtitle: String = ""
	if tension < 25:
		title = "转变 · 慢下来，终于看见彼此"
		subtitle = "10月2日 — 10月7日 · 带着老镇的呼吸回到狼城"
	elif tension < 48:
		title = "转变 · 走在慢半拍的指针里"
		subtitle = "10月2日 — 10月7日 · 有些路，走回来才算走完"
	elif tension < 68:
		title = "转变 · 在喘口气与赶路之间"
		subtitle = "10月2日 — 10月7日 · 离家七日，尚未彻底松开却已不同"
	else:
		title = "转变 · 带着狼城惯性路过故乡"
		subtitle = "10月2日 — 10月7日 · 车票折痕犹在，秋风已吹过耳畔"

	var mood_badge: String = "%s · 紧绷度 %d" % [mood_str, tension]
	var lines: Array[String] = []

	# 1. 陈家父女线收束
	match chen_end:
		"reread_give":
			lines.append("【陈家父女】你拼齐了签过又撕碎的报名表，查清 2023年08月17日 购票、退票与存入路费重合在同一天的真相，把完整的信递到陈小满手中。门帘后陈守业的话卡在半截，小满把信收进琴袋，平静地说以后车票由自己管。")
		"unreread_give":
			lines.append("【陈家父女】你把装着四份材料的信交给了陈小满。她看见父亲曾工整签下的名字、旧存折与三十年前的复试通知，神色松软下来；只有你心里记着梦里入夜撕表的另一面。")
		"reread_keep":
			lines.append("【陈家父女】你对上了 2023年08月17日 那三处重合的日子，最终还是把信封攥紧收进了兜里。看着陈守业撩开门帘、小满拎起行李走回去，你明白有些真相太沉，不是门前几句话能替他们解开的。")
		"unreread_keep":
			lines.append("【陈家父女】你把写着「给小满」的信留在了自己兜里。门帘落下时，你回头看了一眼第一晚被狠狠摔上的那扇旧木门，只留下压平过折角的《出城记》。")
		"no_letter", "no_letter_reread", "no_letter_unreread":
			lines.append("【陈家父女】那封真相信终究没能拼齐递出。清早小卖部门前风很轻，小满拎包跨回门槛，留下一串尚未唱完的《出城记》和弦。")
		_:
			lines.append("【陈家父女】镇东旧桥上的晚风吹散了半页曲谱，小卖部柜台后那对嘴硬心软的父女，仍按着老镇缓慢的方式彼此拉扯。")

	# 2. 老周与旧游乐场线收束
	if zhou_end == "B_reveal" or zhou_end == "branch_b":
		lines.append("【白昼与提灯人】你在亮起的街灯下用碎镜照出歪角里 2023年09月12日 的锈蚀警示牌，没有假装一切能被修好。梦里白晃晃的午后秋千与擦净的小红鞋不再只压在老周一个人心底——转变不是原谅，只是这件事终于不再只有他一个人知道。")
	elif zhou_end == "A_silent" or zhou_end == "branch_a":
		lines.append("【白昼与提灯人】游乐场的路灯修好了，孩子们还是很少靠近，老周每晚把灯开到天亮。围挡警示牌上那几颗螺丝是他亲手拧紧的；而你在梦里见过白日下的秋千与搪瓷水盆，选择了陪他守住这份沉默。")
	elif zhou_dream or zhou_lit:
		lines.append("【白昼与提灯人】老街东头的路灯重新在夜里亮起暖黄光晕。见过那个白花花的午后梦境后，你终于读懂了废品站老人常年低头拧螺丝的沉默。")
	else:
		lines.append("【白昼与提灯人】废品站门口一摞摞捋平的硬纸壳旁，老周始终少言寡语，把无人问津的夜色留给了街角空荡的旧秋千。")

	# 3. 吴叔与唐棠线收束
	if wu_dream:
		lines.append("【街尾修理店】你替吴叔焊稳了旧录音机鼓包的滤波电容，目送唐棠的灰蓝色轿车拐出巷口，又在梦里的青灰土路上将磁带倒回 00:18。那盘写着「给阿棠，明天九点，老地方。」的磁带被擦净锁进抽屉最底，没说出口的告别终于有了落处。")
	elif tang_done or wu_repair:
		lines.append("【街尾修理店】松香与机油味里，老式录音机重新转了起来。吴叔隔着厚镜片看着手机里海南的暖阳点头称好，转身把旧磁带收进了柜台深处。")
	else:
		lines.append("【街尾修理店】街尾那盏孤灯下，吴叔仍戴着厚镜片守着满墙老零件，不紧不慢地修着镇上别人懒得再修的旧物件。")

	# 4. 七日日常小游戏真实记忆拼图
	var daily_bits: Array[String] = []
	if cook_cnt > 0:
		daily_bits.append("陪妈妈在老宅厨房炒了 %d 顿热菜，油烟与豁口瓷碗里的米香填回了几分常年不在家的空落" % cook_cnt)
	if skip_best > 0:
		daily_bits.append("在旧桥秋水边打水漂最高跳出 %d 下，手腕终于学会了不较劲" % skip_best)
	if cb_cnt > 0:
		daily_bits.append("替沉默的老周捋平捆紧了 %d 摞硬纸壳，尼龙绳勒出的红印比安慰更有分量" % cb_cnt)
	if stock_cnt > 0:
		daily_bits.append("帮陈叔码齐了 %d 次小卖部货架，换来他从冰柜深处递出的冰汽水" % stock_cnt)
	if radio_cnt > 0:
		daily_bits.append("在吴叔修理台拧出了 %d 个老收音机波段，电流沙沙声比城里的消息提醒温柔得多" % radio_cnt)
	if pw_plays > 0:
		if pw_best > 0:
			daily_bits.append("陪街心孩子们转了 %d 回纸风车（最高稳转 %d 分），像替小时候的自己又迎风跑了一圈" % [pw_plays, pw_best])
		else:
			daily_bits.append("陪街心孩子们转了 %d 回纸风车，像替小时候的自己又迎风跑了一圈" % pw_plays)

	if daily_bits.size() > 0:
		var joined_daily: String = "；".join(PackedStringArray(daily_bits))
		var stops_cnt: int = maxi(total_mg, daily_bits.size())
		lines.append("【老镇日常 · 共 %d 次驻足】这七天里，你%s。" % [stops_cnt, joined_daily])
	else:
		lines.append("【老镇日常】这七天你多半只是在老街巷口慢慢走着，听风吹过电线与石桥，让一直端得太高的肩膀悄悄放下来半寸。")

	# 5. 卧室假期日记回响
	if diary_arr.size() > 0:
		var last_idx: int = diary_arr.size() - 1
		var last_entry: String = str(diary_arr[last_idx])
		lines.append("【假期手记】你在卧室旧日记本里补写了 %d 篇日记。合上本子前的最后一页写着——「%s」" % [diary_arr.size(), last_entry])
	else:
		lines.append("【假期手记】桌上的旧日记本你没有落笔，却重新读懂了当年那句「我要离开这里——也走不远」。")

	# 6. 妈妈与清晨离乡
	if phone_heard and eggs_done:
		lines.append("【老宅晨离】十月六日夜里你听见妈妈在虚掩的门后压低声音说家里用钱却不敢烦你；次日清晨她绝口未提，只往红蓝袋里塞进几个热乎乎的煮鸡蛋。中巴开动时，晨光把她系着围裙挥手的影子拉得很长。")
	elif eggs_done:
		lines.append("【老宅晨离】十月七日清晨，妈妈往你包里塞进几个还烫手的煮鸡蛋，站在门槛边反复叮嘱到地方报平安。车窗外，新描红漆的镇口牌子渐渐退成了灰影。")
	else:
		lines.append("【老宅晨离】假期走到尽头，厨房白瓷碗与客厅老挂钟留在身后，你重新背上行囊踏上了回往狼城的中巴。")

	# 7. 凤梨罐头、慢手表与「转变」主题收尾
	if tension < 45:
		lines.append("【离开的下一步】回到狼城罐头厂四号流水线，过期凤梨罐头依旧哐当落进铁皮垃圾桶，身旁工位换了新人的工牌。可兜里那块走慢两分钟的旧手表还在轻轻走——转变不是逃离流水线，也不是一夜修好所有遗憾；只是当你终于肯慢半拍停下来，才真正看见了身边的每一个人。")
	else:
		lines.append("【离开的下一步】回到狼城罐头厂四号流水线，过期凤梨罐头哐当撞进铁桶，机器照旧转，人也照旧转。兜里那块旧手表走得还是比厂里的挂钟慢半拍——也许你还没能彻底松开这股惯性，但这一次再回头看，老镇不再只是急着逃离的起点。明天又有新罐头了；离开的下一步，你心里已经有了不一样的重量。")

	var summary: Dictionary = {
		"title": title,
		"subtitle": subtitle,
		"lines": lines,
		"mood_badge": mood_badge,
	}
	return summary
