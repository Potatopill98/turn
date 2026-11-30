extends RefCounted

## 第三幕（街尾修理店 · 吴长庚与唐棠）及 尾声（老宅晨离与罐头厂）统一数据源。
## 对齐《主要内容全文.docx》与 data/journal.json、data/dialogue.json。

const WU_NAME := "吴长庚"
const TANG_NAME := "唐棠"
const MAMA_NAME := "妈妈"

const TAPE_LABEL := "给阿棠，明天九点，老地方。"
const TAPE_TARGET_SEC := 18
const WATCH_STOP_HINT := "那块走得很慢的旧手表，停在了兜里"

const STAGE_C01_MORNING := "C01_morning"
const STAGE_C01_STREET := "C01_street"
const STAGE_C01_SHOP_WAIT := "C01_shop_wait"
const STAGE_C02_REPAIR := "C02_repair"
const STAGE_C02_TANG := "C02_tang"
const STAGE_C03_FAREWELL := "C03_farewell"
const STAGE_C04_DREAM := "C04_dream"
const STAGE_E01_HOME_NIGHT := "E01_home_night"
const STAGE_E02_DAWN_LEAVE := "E02_dawn_leave"
const STAGE_E03_FACTORY := "E03_factory"
const STAGE_DONE := "C_done"

const FLAG_STAGE := "a3_stage"
const FLAG_OBJECTIVE := "a3_objective"
const FLAG_RECORDER_TAKEN := "a3_recorder_taken"
const FLAG_TAPE_SPOTTED := "a3_tape_spotted"
const FLAG_REPAIR_SOLVED := "a3_repair_solved"
const FLAG_TANG_VISITED := "a3_tang_visited"
const FLAG_PHOTO_SEEN := "a3_photo_seen"
const FLAG_CHECKLIST_SEEN := "a3_checklist_seen"
const FLAG_DREAM_ROAD_SPOKEN := "a3_dream_road_spoken"
const FLAG_TAPE_REWOUND := "a3_tape_rewound"
const FLAG_MAMA_CALL_HEARD := "a3_mama_call_heard"
const FLAG_WATCH_DECIDED := "a3_watch_decided"
const FLAG_WATCH_CHOICE := "a3_watch_choice"
const FLAG_LEFT_HOME := "a3_left_home"
const FLAG_FACTORY_DONE := "a3_factory_done"

const REPAIR_COMPONENTS := [
	{
		"id": "fuse",
		"label": "电源铜片",
		"spec": "3A 保险簧片",
		"faulty": false,
		"feedback": "电源指示能通电，只剩微弱嗡嗡声——铜片接触良好，烧毁的不是这处。",
	},
	{
		"id": "capacitor",
		"label": "滤波电容 C3",
		"spec": "220uF / 16V（顶面发黑鼓包）",
		"faulty": true,
		"feedback": "顶部铝壳鼓包渗出淡黄电解液——烧了的正是这颗滤波电容，换上新电容点锡即可。",
	},
	{
		"id": "belt",
		"label": "橡胶皮带",
		"spec": "副轮传动胶圈",
		"faulty": false,
		"feedback": "橡胶圈还有弹性，马达能转只是放不出声，问题不在传动皮带。",
	},
]

const TAPE_SEGMENTS := [
	{"sec": 4, "title": "00:04 · 杂音与旧歌前奏", "body": "嘶嘶底噪里隐约飘过一段走调的老流行曲吉他前奏——前面是以前常唱的歌。"},
	{"sec": 10, "title": "00:10 · 一阵雨水扑打窗玻璃", "body": "空白走带声里掺着一阵大雨哗啦，像是当年没关紧窗时录进去的风雨。"},
	{"sec": 18, "title": "00:18 · 轻声录音留言", "body": "「……阿棠，要是明天九点码头风太大，我就先去老地方等你。其实……你考去省城哪儿，我都跟你去。」"},
	{"sec": 26, "title": "00:26 · 磁带尾段空白", "body": "只剩下磁头擦过空白片基的沙沙声，磁带走到了尽头。"},
]

const PHONE_ALBUM_SLIDES := [
	{
		"title": "第 1 张 · 刚满一岁的孙子（满月照）",
		"caption": "唐棠滑出屏幕转向吴叔：婴儿裹在浅黄襁褓里，对着镜头笑。",
		"wu_line": "吴叔厚镜片几乎贴到屏幕上，看了很久，点点头：「好……挺好。」",
	},
	{
		"title": "第 2 张 · 前年在海南拍的儿子",
		"caption": "照片上是海边大道与椰子树影，穿白衬衫的年轻人站在亮处。",
		"wu_line": "「海南。」吴叔重复了一遍，用力地点头，「海南好。暖和。」",
	},
	{
		"title": "第 3 张 · 一家人海边散步",
		"caption": "唐棠忽然滑停屏幕，抬头看吴叔：「长庚，你不用这样。」",
		"wu_line": "吴叔一愣，手在裤子上蹭了又蹭，最后只挤出一句：「喝水吗？」",
	},
]

const MOVING_CHECKLIST := {
	"header": "搬家随车物品清单",
	"owner": "唐棠",
	"rows": [
		{"item": "换季衣物与相册两箱", "status": "已封箱装车"},
		{"item": "父母旧瓷碗与相框", "status": "副驾随身"},
		{"item": "旧磁带机（原街尾带修件）", "status": "手写标注：「带走」——随后被细笔轻轻划掉"},
	],
	"note": "吴叔把它搬出来摆在柜台上时，外壳磨得发亮，提手早已断了一边。",
}

const DLG_C01_CLOCK_WAKE := [
	["旁白", "你是被客厅那口老钟的报时声弄醒的。天还没亮透，屋里灰蒙蒙一片。"],
	["旁白", "后颈一层汗，脑子里还是老周蹲在游乐场里反复拧那颗螺丝的影子。披上衣服出去走走吧。"],
]

const DLG_C01_RECORDER_PICK := [
	["旁白", "东屋柜子最深处翻出一台泛黄磕角的旧录音机，插上电试了试，灯不亮，只有一阵低低的嗡嗡声。"],
	["旁白", "拿去街尾吴叔修理店看看吧，说不定还能修出声。"],
]

const DLG_C01_ZHOU_MORNING := [
	["旁白", "废品站门口，老周已经蹲在那儿了，低着头把硬纸壳一张一张捋平。"],
	["旁白", "他听见你的脚步，没抬头。街口游乐场围栏里那盏路灯还亮着，在泛白的天色里慢慢淡下去。"],
]

const DLG_C01_SHOP_WAIT := [
	["吴叔", "来了。"],
	["旁白", "他接过录音机翻来覆去看了看，又凑近闻了一口：「老东西了。电容怕是烧了，先拆开看。」"],
	["旁白", "你拉过墙角磨发白的小马扎坐下。等待的工夫，可以看看货架角落那一排旧磁带。"],
]

const DLG_C01_TAPE_FOUND := [
	["旁白", "最里层有一盘盒壳完好、擦得干净的旧磁带，白胶布脊上用蓝圆珠笔写着：「给阿棠，明天九点，老地方。」"],
	["我", "吴叔，这磁带谁的？"],
	["旁白", "吴叔低着头捏电烙铁的手停了半拍：「放那儿吧，别动。」"],
	["我", "阿棠是谁啊？"],
	["吴叔", "……一个朋友。要搬走了。"],
]

const DLG_C02_TANG_ARRIVAL := [
	["旁白", "电容刚点锡焊稳，巷口传来一阵低沉的汽车引擎声。一辆灰蓝色轿车停在修理店外。"],
	["唐棠", "长庚，还修着呢。"],
	["旁白", "吴叔整个人僵住了，手里的螺丝刀在旧报纸上极轻地滚了一下。好半天，他推了推眼镜：「唐棠。」"],
	["吴叔", "你起来，让、让她坐——"],
	["旁白", "他拎起小马扎，拿袖子在发白的帆布面上来回擦了两遍，又转身到水龙头底下洗了两次玻璃杯，用手背试温兑了半杯凉水才端过来。"],
	["唐棠", "你还是老样子。"],
	["旁白", "吴叔低头看了一眼指甲缝里洗不掉的机油黑印，默默把手背到身后：「老了。都老了。」"],
]

const DLG_C03_TAPE_MACHINE := [
	["旁白", "唐棠是来取那台修好磁头的老磁带机的。清点到那张「带走，又划了」的清单，她又掏出手机滑给你和吴叔看孙子的照片。"],
	["旁白", "门外忽然响起短促的一声汽车喇叭。儿子帮她把沉重的磁带机拎进后备箱，客气地冲吴叔点了点头。"],
	["唐棠", "长庚，以后常联系。"],
	["吴叔", "……一定。一定。"],
	["旁白", "灰蓝色轿车倒出巷口，转过街角看不见了。吴叔还站在门口像生了根——这场告别从头到尾，谁也没有真正说再见。"],
	["旁白", "很久之后他慢慢转身进店，取下那盘「给阿棠，明天九点，老地方。」，用袖子擦净，锁进了柜台最底下的抽屉。"],
]

const DLG_C04_CLASSROOM := [
	["旁白", "回到家躺下，你渐渐合上眼。梦里的灯管白晃晃的，教室里课桌已空，窗外是那几棵歪脖子树。"],
	["唐棠（年少）", "吴长庚，你还不走？"],
	["吴长庚（梦）", "……等你呢。"],
]

const DLG_C04_DIRT_ROAD := [
	["唐棠（年少）", "今天那道附加题我想出两种解法……你呢，吴长庚，你以后想去哪儿？省城？还是留在这儿？"],
	["旁白", "天光从她身后照过来，她的眼睛亮亮的，像等着什么答案。"],
	["吴长庚（梦）", "「你去哪儿，我跟你去」——这话太重了，就卡在喉咙口。到嘴边只剩一句：天晚了，走快点吧。"],
	["旁白", "她的眼神暗了暗，转过身走回我前头。此后十年、一场暴雨、一间修不完电器的店，隔开了一整段路。"],
]

const DLG_E01_PACK_AND_PHONE := [
	["旁白", "十一假期的最后一天。衣服、充电器、身份证、旧日记与旧手表都收进了包。夜里起夜路过妈妈虚掩的房门——"],
	["妈妈（门内电话低语）", "「……是，家里急着用钱。不敢跟他说。他在外头，也不容易。」"],
	["妈妈（门内电话低语）", "「去那么老远，一年回不来一趟。生这么个孩子干啥呢……我说了，他也不听。」"],
	["旁白", "你站在门外没动，听见屋里挂了电话、床板轻轻吱呀了一声。回到黑黢黢的房间，兜里那块走得很慢的旧手表凉凉地硌着掌心。"],
]

const DLG_E02_DAWN_LEAVE := [
	["旁白", "第二天一早你背上包站在门槛前，妈妈追出来往包里硬塞进几个煮鸡蛋：「路上吃，别买那些乱七八糟的。」"],
	["我", "妈，我走了。"],
	["妈妈", "哎。到地方，给家里报个平安。"],
	["旁白", "走到巷口回头时，清晨的阳光把系着围裙挥手的她影子拉得很长。中巴开动后，整座老镇在窗外混成一片灰影。"],
]

const DLG_E03_FACTORY_END := [
	["旁白", "你回到城里的罐头厂工位。机器转，人也转；一罐又一罐贴标封口滑过去。"],
	["旁白", "仓库角退回最多、堆成小山的正是黄澄澄的过期凤梨罐头——哗啦倒进垃圾桶，铁皮碰铁皮，哐当响了半天。"],
	["旁白", "上个月旁边的工位还是个小伙子，这个月已经换了一名中年男人。工牌换了名字，位置没变。"],
	["独白", "也是。明天，又有新罐头了。真好啊——离开的下一步，是哪里呢？"],
]


static func reset_act3_state() -> void:
	for k in [
		FLAG_STAGE, FLAG_OBJECTIVE, FLAG_RECORDER_TAKEN, FLAG_TAPE_SPOTTED,
		FLAG_REPAIR_SOLVED, FLAG_TANG_VISITED, FLAG_PHOTO_SEEN, FLAG_CHECKLIST_SEEN,
		FLAG_DREAM_ROAD_SPOKEN, FLAG_TAPE_REWOUND, FLAG_MAMA_CALL_HEARD,
		FLAG_WATCH_DECIDED, FLAG_WATCH_CHOICE, FLAG_LEFT_HOME, FLAG_FACTORY_DONE,
	]:
		TurnState.erase_flag(k)
