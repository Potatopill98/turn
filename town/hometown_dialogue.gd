extends RefCounted

## 《Turn（转变）》国庆七日老镇自由探索 · 文学对白与日常片段资料库。
## 所有对白序列统一采用 `Array[Dictionary]`，每条为 `{"s": 说话人, "t": 文本}`（`"s": ""` 表示旁白或内心独白）。
## 纯数据与无状态静态辅助函数，负责：
##   1. 第 2~6 日动态晨醒独白（随心境紧绷度自然切换）
##   2. 第一日忘买盐晚饭（「盐呢？」「忘了。」）
##   3. 第二幕·第四章《灯下的秋千》老周梦境四幕互动文本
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
# 2. 第二幕 · 第四章 · 《灯下的秋千》（老周梦境四幕互动文本）
# ==============================================================================

const DLG_ZHOU_DREAM_INTRO: Array[Dictionary] = [
	{"s": "", "t": "天刚黑。秋千一来一回，红鞋尖每次都从灯影里探出来。"},
	{"s": "囡囡", "t": "爷爷，你看我荡得高不高？"},
	{"s": "老周", "t": "高！我孙女荡得高。"},
	{"s": "", "t": "她荡回来，冲你伸出一只手。你也举起手，等她下一趟拍过来。"},
]

const DLG_ZHOU_DREAM_SCREW: Array[Dictionary] = [
	{"s": "", "t": "吱呀声里混进一声轻响。你抬头找，路灯只照亮了她的鞋尖。"},
	{"s": "老周", "t": "囡囡，先慢点。爷爷看一眼。"},
]

const DLG_ZHOU_DREAM_SNAP: Array[Dictionary] = [
	{"s": "", "t": "右边的链扣滑脱了。木板猛地一斜，你伸出去的手接了个空。"},
	{"s": "老周", "t": "囡囡？"},
	{"s": "", "t": "灯下剩了一只红鞋。那晚，囡囡从秋千上摔下来，再也没能回家。"},
]

const DLG_ZHOU_DREAM_SHOES: Array[Dictionary] = [
	{"s": "", "t": "水盆边，老周把两只红鞋摆好。左边那只鞋带散了，他系了两遍。"},
	{"s": "老周", "t": "锁链是松的。灯太暗了，我没看清秋千的锁链是松的。"},
	{"s": "老周", "t": "她还叫我看呢。……是我杀了孙女。"},
	{"s": "", "t": "水面一晃，眼前又是今晚的公园。老周扳了扳修好的链子，把提灯挂到横梁旁。"},
	{"s": "老周", "t": "站在这儿，得看得清。明天还有别家孩子来。"},
]


# ==============================================================================
# 2B. 第三幕 C01 ~ C05 · 吴叔与唐棠（完整七日老镇对白库）
# ==============================================================================

const DLG_C01_MAMA_ASK: Array[Dictionary] = [
	{"s": "", "t": "清晨老宅里天光还浅，墙上的老挂钟慢悠悠敲过六点。妈妈端着晾凉的白瓷碗走过东屋门口，停下脚步望了一眼里头的木柜。"},
	{"s": "妈妈", "t": "对了，前阵子你爸收拾旧东西翻出来一台磁带机，说是怕潮坏了，一直搁在东屋木柜最里层。"},
	{"s": "妈妈", "t": "通电试了试只嗡嗡响不出声。你在厂里常摸机器，先拿出来试试能不能修；真弄不好，再拎去街尾吴叔修理店请他瞧瞧。"},
]

const DLG_C01_HOME_TRIAL_FAIL: Array[Dictionary] = [
	{"s": "", "t": "你从东屋木柜最深处搬出那台泛黄磕角的旧磁带机。外壳边角磨掉了一小块漆，拎在手里沉甸甸的。"},
	{"s": "", "t": "你借着桌角的小改锥拧开后盖，吹净灰尘，又拿棉签擦过磁头、拨了拨橡胶传动皮带和电源铜片。"},
	{"s": "", "t": "插上电源按下播放键，指示灯暗淡地闪了一下，马达只发出一阵低沉闷响，紧接着从主板缝里飘出一缕极淡的焦糊味。"},
	{"s": "我", "t": "……里面的滤波电容好像烧鼓了，光靠手头这些家伙修不好。"},
	{"s": "", "t": "你把背盖螺丝重新拧稳。看来还是得把这台旧磁带机送去街尾吴叔修理店。"},
]

const DLG_C01_WU_DISASSEMBLE: Array[Dictionary] = [
	{"s": "吴叔", "t": "来了。"},
	{"s": "", "t": "吴叔摘下搁在工作台边的厚镜片架上鼻梁，接过你怀里磕角的旧磁带机，翻来覆去端详了两眼，又凑近散热缝闻了闻。"},
	{"s": "吴叔", "t": "老东西了，多半是里面电容烧鼓了。我先拆开量量线路。"},
	{"s": "", "t": "他从桌角拖出一张摊平的旧报纸垫在台灯下，拧下四颗生锈的小螺丝。你拉过墙角磨白的小马扎坐下等。"},
]

const DLG_C01_POI_PHOTO_FRAME: Array[Dictionary] = [
	{"s": "", "t": "工作台后方的砖墙上挂着一只旧木框照片，照片右下角渗着一团淡褐色的陈年水渍，边角微微发卷。"},
	{"s": "", "t": "画面里是二十多年前夏天的老镇街尾，阳光晒得白花花的，两个年轻身影隔着半步站在电线杆影子里，谁也没有看镜头。"},
]

const DLG_C01_POI_COUNTER_RECORDER: Array[Dictionary] = [
	{"s": "", "t": "柜台另一侧摆着一台已经修好的旧磁带机。外壳不知被擦过多少遍，油光泛亮得几乎能照出人影，只有提手早年断了一边。"},
	{"s": "", "t": "机器旁压着一张折了半折的纸条，看得出一直放在最显眼的地方等失主来取。"},
]

const DLG_C01_POI_SHELF_TAPE: Array[Dictionary] = [
	{"s": "", "t": "等待拆机的工夫，你起身看了看靠墙那排木货架。几盘裂了壳的旧磁带积着薄灰，最里层却立着一盘擦得干干净净、连背脊都没发黄的磁带。"},
	{"s": "", "t": "白色胶布脊上用蓝色圆珠笔工工整整写着一行字：「给阿棠，明天九点，老地方。」"},
]

const DLG_C01_CHOICE_ASK: Array[Dictionary] = [
	{"s": "我", "t": "这磁带谁的？"},
	{"s": "", "t": "吴叔低头捏着电烙铁的手在半空停了半拍，松香烟丝笔直地往棚顶飘。"},
	{"s": "吴叔", "t": "放那儿吧，别动。"},
	{"s": "我", "t": "阿棠是谁啊？"},
	{"s": "", "t": "他没有抬头，隔了好几秒才把烙铁搁回铁架上。"},
	{"s": "吴叔", "t": "……一个朋友。要搬走了。"},
]

const DLG_C01_CHOICE_QUIET: Array[Dictionary] = [
	{"s": "", "t": "你没有伸手去翻，默默把那盘擦得干净的磁带放回货架角落，走回磨白的小马扎坐下继续等。"},
	{"s": "", "t": "电烙铁滋啦点下一颗锡珠，吴叔余光却往货架最里层扫了一眼，蓝布袖口顺手压住桌沿。"},
	{"s": "我", "t": "……吴叔，刚才架子角落写着的「阿棠」，是谁啊？"},
	{"s": "吴叔", "t": "……以前一起听磁带的朋友。要搬去远处了。"},
]

const DLG_C01_BIKE_BELL_WAIT: Array[Dictionary] = [
	{"s": "", "t": "门外巷口忽然响起一串清脆的自行车铃声，两只车轮碾过青石板咕噜噜滚远了。"},
	{"s": "", "t": "吴叔弯腰翻了翻工作台底下的铁皮零件盒，挑出一颗品相完好的 220 微法老电容，拿松香沾了沾烙铁尖。"},
	{"s": "吴叔", "t": "运气不错，底箱里还剩一颗耐压对得上的好件。你不是学工科的么？凑近工作台，帮我稳住板子一起焊上吧。"},
]

const DLG_C02_TANG_ARRIVAL: Array[Dictionary] = [
	{"s": "", "t": "门楣铜铃轻轻晃出一串清响。穿浅色风衣的中年女人推门进来，在门槛边停顿半步，开口叫了一声。"},
	{"s": "唐棠", "t": "长庚，还修着呢。"},
	{"s": "", "t": "吴叔整个人僵住了，手里的螺丝刀在摊开的旧报纸上极轻地滚了半圈。好半天，他才抬手推了推厚眼镜。"},
	{"s": "吴叔", "t": "……唐棠。你、你坐——"},
	{"s": "", "t": "他一把拎起墙边那只磨白的小马扎，低头拿蓝布袖子在凳面上来来回回擦了两遍；又快步转身到水池边，把玻璃杯里外仔细涮了两次，拿手背试过水温才兑了半杯凉白开端过来。"},
	{"s": "唐棠", "t": "你还是老样子。"},
	{"s": "", "t": "吴叔低头看见自己指甲缝里怎么洗也洗不掉的一圈黑机油印，默默把手背到裤缝后面。"},
	{"s": "吴叔", "t": "老了。都老了。"},
	{"s": "", "t": "唐棠的目光落在柜台另一侧那台擦得发亮的老磁带机上，轻轻笑了一下，从手提包里抽出一张折过的搬家清单。"},
	{"s": "唐棠", "t": "本来想着带不走这么沉的老机器了，清单上写了「带走」又划掉，临走前还是想来看看它能不能转起来。"},
	{"s": "", "t": "她又把手机屏幕点亮，轻轻往柜台前推了半寸，嘴角带着温和的笑意。"},
	{"s": "唐棠", "t": "你看，去年冬天和前阵子拍的照片。长庚，你也看看吧。"},
]

const DLG_C03_TANG_VISIT_AND_HIDE: Array[Dictionary] = [
	{"s": "", "t": "唐棠把手机收回风衣兜里，屋里的松香味静静浮在暖光中。柜台上那台老磁带机擦得几乎能照出人影。"},
	{"s": "唐棠", "t": "谢谢你帮我把它修好，一直替我留着。"},
	{"s": "", "t": "门外路沿旁传来短促轻柔的一声车笛。唐棠的儿子推门进来，双手稳稳托起柜台上沉甸甸的磁带机送进轿车后备箱，转身冲吴叔礼貌地点了点头。"},
	{"s": "吴叔", "t": "……路上慢着点开。"},
	{"s": "", "t": "他站在门口像生了根，目送灰蓝色轿车缓缓滑过青石老街、拐出巷口，直到再也听不见引擎声，才慢半拍地转身回屋。"},
	{"s": "", "t": "吴叔从木货架最里层取下那盘「给阿棠，明天九点，老地方。」，拿蓝布袖口仔细擦净盒壳，弯腰放进柜台最底下的抽屉，轻轻合拢落锁。"},
	{"s": "吴叔", "t": "你那台机器刚换完电容，放店里烤一夜稳稳音。明儿白天有空，再来拿吧。"},
]

const DLG_C04_CLASSROOM: Array[Dictionary] = [
	{"s": "", "t": "回到家躺在床上合上眼。再睁开时，头顶日光灯管白晃晃地嗡嗡作响，夏末暑热把细汗粘在衬衫后背上。"},
	{"s": "", "t": "空的木课桌一排排退在暮色里，西窗外歪脖子老树被晚霞染成橘金。背着帆布书包的年少唐棠站在讲台旁，回头看了一眼还坐在后排的少年吴长庚。"},
	{"s": "唐棠（年少）", "t": "吴长庚，你还不走？"},
	{"s": "吴长庚（梦）", "t": "……等你呢。"},
]

const DLG_C04_DIRT_ROAD_OPEN: Array[Dictionary] = [
	{"s": "", "t": "走出校门，暮色压低在田埂上。脚下是弯弯曲曲的青灰土路，两侧水洼和野芦苇丛里断断续续传来闷闷的蛙声。"},
	{"s": "唐棠（年少）", "t": "今天那道附加题我想出两种解法……一种从辅助线切过去，另一种直接代角就能顺下来。"},
	{"s": "", "t": "她停在电线杆影子里转过头，晚霞的光从她肩后照过来，眼睛亮得让人不敢直视。"},
	{"s": "唐棠（年少）", "t": "你呢，吴长庚？你以后想去哪儿？考去省城？还是就留在这儿？"},
]

const DLG_C04_BEAT_A_CHOICE_GO: Array[Dictionary] = [
	{"s": "", "t": "胸口猛地顶上来一股热气——「你考哪儿，我跟你去。」"},
	{"s": "", "t": "六个字在舌尖滚了又滚，却沉得像一块压在秤盘上的铁，刚到齿缝又被家里那间窄窄的修理铺咽回喉咙里。"},
]

const DLG_C04_BEAT_A_CHOICE_CAN: Array[Dictionary] = [
	{"s": "", "t": "你望着她发亮的眼睛，心底最先涌上来的其实是那句——「你能考上。」"},
	{"s": "", "t": "你知道她本就该去天高海阔的地方，可这话一出口，好像自己就亲手把面前这条路划成两截。话音全卡在喉咙口。"},
]

const DLG_C04_BEAT_B_ROAD_END: Array[Dictionary] = [
	{"s": "吴长庚（梦）", "t": "……天晚了，走快点吧。"},
	{"s": "", "t": "那一瞬间，她眼里的光暗了下去，轻抿了一下嘴唇，没有再等答案，转身沿着青灰土路独自走到了前头。"},
]

const DLG_C04_MONTAGE_AND_WAKE: Array[Dictionary] = [
	{"s": "", "t": "夜雨啪嗒啪嗒扑打着铁皮檐。收音机电流声里飘出一段微凉的祝福老歌——「祝你幸福」。台灯底下那封拆开又折回去的信纸边角已经磨毛。"},
	{"s": "", "t": "十年、二十年，雨停了又落。他在工作台前一圈一圈拆开坏掉的收音机、换新电容、点稳锡珠、再按顺序装回原壳，好像把手里能拆能装的东西都复原了，心里那块缺口就能跟着合上。"},
	{"s": "吴长庚（梦）", "t": "我当年，为什么没说出来呢？"},
	{"s": "", "t": "梦境在沙沙底噪里退成灰白晨色。你在老宅卧室醒来，仰头看见天花板上那道蜿蜒伸开的老裂纹——在清早天光里，像极了一条早年干涸的河。"},
]

const DLG_C05_SHOP_RETURN: Array[Dictionary] = [
	{"s": "", "t": "又是一个晴朗白天，你记着吴叔「烤一夜再来取」的话，再次推开街尾修理店的门。铜铃叮铃一声轻响。"},
	{"s": "", "t": "工作台擦得发亮，柜台最底下的抽屉合着，上面却摆着一台已经合盖的旧卡座，旁边放着一盘白胶布标签写得端正的备份磁带。"},
	{"s": "吴叔", "t": "想知道当年的事吗？磁带当年卡在机器里面，我悄悄复制了一份。"},
	{"s": "", "t": "他把磁带轻轻按进卡座槽里，抬手示意你凑近一些：「要听的话，自己把卷轴往回拨一拨吧。」"},
]

const DLG_C05_TAPE_PLAYBACK: Array[Dictionary] = [
	{"s": "", "t": "卷轴在指尖倒回，咔哒一声咬紧磁头。卡座转动起来，沙沙电流声里渐渐浮出一阵带着夏天风声和少年呼吸的轻语——"},
	{"s": "唐棠（磁带留言）", "t": "「明天下午三点，老桥底下等你。要是下雨，我就不去了。」"},
	{"s": "", "t": "磁带尾段只剩一段绵长的雨滴白噪。修理店里静了两秒，工作台后的吴叔低着头轻轻笑出声，极轻、极软，没有一点悔恨的刺。"},
	{"s": "吴叔", "t": "哈哈。"},
	{"s": "", "t": "三十多年前那个下午，雨下得很大。谁也没在后来提过那天到底是谁先到了桥头，又是谁看着雨把鞋裤全打湿。"},
]

const DLG_C05_EXT_SCOOTER: Array[Dictionary] = [
	{"s": "", "t": "走出修理店门，街尾路口停着吴叔那辆旧电动车。车筐里叠着一件洗发白的蓝雨衣，车把胶套磨出了深深的指印。"},
	{"s": "", "t": "这几十年里，这辆电车每天只绕着老街和菜市场打转——一辈子没驶出过老镇十里地。"},
]

const DLG_C05_EXT_PHONE_PHOTOS: Array[Dictionary] = [
	{"s": "", "t": "灰蓝色轿车停在稍远几步的路沿边。唐棠站在车门旁，屏幕上是今早海南家里刚发来的窗台海风短视频，海面被秋阳照得发亮。"},
	{"s": "", "t": "吴叔站在一步外的电动车旁远远看了一眼，目光又落回到她风衣肩头被秋风吹起的发梢。"},
	{"s": "唐棠", "t": "海南冬天不冷。长庚，等天凉了，别总守着电烙铁熬到半夜。"},
	{"s": "吴叔", "t": "海南好。海南暖和，去暖和地方享清福，挺好。"},
]

const DLG_C05_FAREWELL: Array[Dictionary] = [
	{"s": "", "t": "吴叔从衣兜里拿出那盘用蓝布袖擦净、悄悄复制出来的旧磁带，稳稳递到唐棠手里。唐棠低头看了一眼背脊字迹，指尖停顿半拍，收进了手提包夹层。"},
	{"s": "唐棠", "t": "以后常联系。"},
	{"s": "吴叔", "t": "一定。"},
	{"s": "", "t": "（唐棠拉开车门弯腰坐进副驾，指尖轻轻贴了一下包里的磁带盒——「这一回，我终于可以放心走了。」）"},
	{"s": "", "t": "（灰蓝色轿车缓缓拐出老街尽头，吴叔站在电动车旁没有招手，心里却静得像雨后的河面——「其实从把带子锁进抽屉那天起，我早知道你不会来。」）"},
]


# ==============================================================================
# 2C. 尾声 E01 ~ E02 · 电话、月光四思与狼城罐头厂
# ==============================================================================

const DLG_E01_MAMA_PHONE: Array[Dictionary] = [
	{"s": "", "t": "假期的最后一夜。换洗衣物、身份证、旧日记本和那块走慢的旧手表都收进了背包。起夜倒水时，经过妈妈虚掩着一条窄缝的房门——"},
	{"s": "妈妈（门内低声电话）", "t": "「……是，家里急着用钱。不敢跟他说。他在外头，也不容易。」"},
	{"s": "妈妈（门内低声电话）", "t": "「去那么老远，一年回不来一趟。生这么个孩子干啥呢……我说了，他也不听。」"},
	{"s": "", "t": "你停在暗影里没有推门。直到里头轻轻搁下听筒、木床板吱呀响了一声，才轻手轻脚走回西屋卧室。"},
]

const E01_MOONLIGHT_REFLECTIONS: Dictionary = {
	"A": [
		{"s": "", "t": "【月光思绪 · 陈家父女】月光铺在磨旧的书桌上。你想起二十岁的陈守业把复试通知折进旧木箱，又在女儿出门那天按页码理齐《出城记》——有些大人拦着你，是因为自己先在半路摔疼过。"},
	],
	"B": [
		{"s": "", "t": "【月光思绪 · 白昼提灯人】窗外的灯亮着。你想起老周把提灯挂到横梁边，又退回几步，站到孩子荡回来的地方抬头看。"},
	],
	"C": [
		{"s": "", "t": "【月光思绪 · 街尾修理店】旧手表指针在黑暗里微弱反光。你想起那句迟了三十多年的「明天下午三点，老桥底下等你」，和路口那声轻软的「哈哈」——哪怕没来得及说出口，各自安稳走完后半程，也算把话送到了。"},
	],
	"D": [
		{"s": "", "t": "【月光思绪 · 妈妈与自己】掌心里的旧手表走得还是比手机慢两分钟。想起第一晚那盘淡了一点的炒青菜和门缝里的低语电话，你头一回没有急着自责，也没有盘算返程的车次，只是决定明天早起好好看她一眼。"},
	],
}

const DLG_E01_WATCH_DECIDED: Array[Dictionary] = [
	{"s": "主角", "t": "「我是不是能改变点什么……要是能改，我会先改哪一件。」"},
	{"s": "", "t": "我想了很久。最后什么也没动。"},
	{"s": "", "t": "你把那块走得慢半拍的旧手表重新放回兜里，没有再试着去拨快分针。十月七日清晨就快到了，躺下来睡最后一个老镇的觉吧。"},
]

const DLG_E02_DAWN_LEAVE: Array[Dictionary] = [
	{"s": "", "t": "次日一早，你背起背包站在青石门槛前。妈妈系着围裙追了出来，往包侧袋硬塞进几只用布巾包着的滚烫煮鸡蛋。"},
	{"s": "妈妈", "t": "路上吃，别买车站那些又硬又冷的干面包。"},
	{"s": "我", "t": "妈，我走了。"},
	{"s": "妈妈", "t": "哎。到地方先吃口热饭，给家里报个平安。"},
	{"s": "", "t": "中巴在镇口发动时，晨光把门槛边挥手的她影子拉得很长。老镇青瓦一点点退成车窗外一片温和的灰影。"},
]

const DLG_E02_CANNERY_LINE: Array[Dictionary] = [
	{"s": "", "t": "回到狼城罐头厂四号流水线。四条滚筒传送带匀速滑动，亮闪闪的铁皮罐头排着队从贴标机械臂下经过，啪嗒贴上一圈圈鲜黄的凤梨罐头标签。"},
	{"s": "", "t": "上个月紧挨着你的工位还是个爱哼歌的小伙子，今天已经换了一名陌生的中年男人。塑料工牌换了「109」这个新号，流水线的位置一寸没变。"},
]

const DLG_E02_CANNERY_PINEAPPLE: Array[Dictionary] = [
	{"s": "", "t": "车间东南角的退货区堆满了歪斜瘪角的纸箱与退回来的过期凤梨罐头。工人一筐筐倒进铁皮回收桶里，哐当哗啦响了半天。"},
	{"s": "", "t": "我们以为大家最爱吃凤梨，就做得最多。现在剩得最多的也是凤梨。"},
]

const DLG_E02_WINDOW_AND_CLOSING: Array[Dictionary] = [
	{"s": "", "t": "冷青色的厂房高窗玻璃上，映出你自己站在日光灯下的半透明倒影，叠在远处老镇慢慢走着的旧手表影子上。"},
	{"s": "", "t": "肩膀没有像从前那样死死端着了。贴标机咔哒落下最后一枚黄标签，最后一声铁皮响落进安静里。"},
	{"s": "", "t": "明天，又有新罐头了。"},
	{"s": "主角（内心）", "t": "离开的下一步，是哪里呢？"},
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
			"label": "记下灯下秋千与小红鞋",
			"entry": "10月5日：老周试完灯，又站到秋千底下看了一次。从那里抬头，能看清每个链扣。",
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
				lines.append(_line("", "10月6日，清晨。客厅那口老挂钟把你震醒时，天还没亮透，后颈一层细汗——梦里灯影里倾斜的秋千和那只小红鞋还晃在眼前。"))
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
		lines.append(_line("", "陈叔坐在柜台后头听收音机、摇着磨边蒲扇，看见你先是一愣，随即眼睛笑成了两条缝。"))
		lines.append(_line("陈叔", "哎哟，这不是街坊家的小子吗？放假回来啦？长高了不少，就是瘦。在外头没吃好吧？"))
		lines.append(_line("陈叔", "（不由分说从冰柜掏出一瓶汽水塞进手里）拿着，冰镇橘子汽水，请你的，别客气。"))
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
	var c05_done: bool = _s_bool(state, "c05_exterior_done", false)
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

	if c05_done:
		lines.append(_line("", "街尾修理店里亮着一盏温和的工作台灯，水渍老照片静静挂在墙角，柜台最底下的抽屉紧锁着。"))
		lines.append(_line("吴叔", "那盘复制出来的磁带已经亲手交给她了。三十多年没说出口的话，换一声「哈哈」收场也挺稳当。"))
		lines.append(_line("吴叔", "「以后常联系」「一定」——人这辈子能好好说完这两句，也够了。"))
		if day >= 5:
			lines.append(_line("", "他低头瞥见你腕上那块走慢的旧表，轻轻点了点头。"))
			lines.append(_line("吴叔", "表走慢两分钟没坏处。省得人一天到晚被它赶着跑，连回头看一眼的工夫都没有。"))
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
	var c05_done: bool = _s_bool(state, "c05_exterior_done", false)
	var c05_rewound: bool = _s_bool(state, "c05_tape_rewound", false)
	var refl_arr: Array = _s_arr(state, "e01_reflections_viewed")
	var phone_heard: bool = _s_bool(state, "mama_phone_heard", false)
	var eggs_done: bool = _s_bool(state, "dawn_eggs_received", false)
	var obs_line: bool = _s_bool(state, "e02_obs_line", false)
	var obs_pine: bool = _s_bool(state, "e02_obs_pineapple", false)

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

	# 警示牌的选择和入梦是两件事，按实际经历回忆。
	var park_memory := ""
	if zhou_end in ["B_reveal", "branch_b"]:
		park_memory = "你把锈牌放到老周脚边。他把牌子扶正，借着刚修好的灯，看清了上面的日期。"
	elif zhou_end in ["A_silent", "branch_a"]:
		park_memory = "你把锈牌收回包里，陪老周把围挡上最后一颗螺丝拧紧。"
	elif zhou_lit:
		park_memory = "临走时你回了一次头。老街东头那几盏灯还亮着，秋千的影子落在地上。"
	if zhou_dream:
		park_memory += "你记得囡囡喊爷爷看她，也记得老周修好秋千后说的那句：「明天还有别家孩子来。」"
	if park_memory.is_empty():
		park_memory = "废品站门口的纸壳码得整整齐齐。天一黑，老周又拎着工具往公园去了。"
	lines.append("【白昼与提灯人】" + park_memory)

	# 3. 吴叔与唐棠线收束
	if c05_done:
		lines.append("【街尾修理店】你把在家试修失败的旧录音机送到街尾，看过吴叔拿袖子擦凳、涮两遍杯子，在梦里的青灰土路与风雨电台声里陪他走回未曾说出口的少年时代。后天之约时，复制出来的磁带放出那句「明天下午三点，老桥底下等你。要是下雨，我就不去了。」，吴叔只轻笑一声「哈哈」。修理店外电动车与灰蓝色轿车旁，一句「以后常联系」「一定」，把三十年的告别体面交完。")
	elif c05_rewound or wu_dream:
		lines.append("【街尾修理店】你替吴叔焊稳了旧录音机鼓包的滤波电容，在梦里的青灰土路上听见卡在喉咙口的「天晚了，走快点吧」，醒来凝视着像干涸河道般的天花板裂纹。那盘写着「给阿棠，明天九点，老地方。」的磁带被擦净锁进柜台底抽屉，没说出口的告别终于有了落处。")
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

	# 6. 妈妈与清晨离乡（含月光四思回响）
	if phone_heard and eggs_done:
		var refl_note: String = ""
		if refl_arr.size() > 0:
			refl_note = "那夜月光下你握着慢半拍的旧手表回想了 %d 段老镇心事，次日清晨妈妈绝口未提难处，" % refl_arr.size()
		else:
			refl_note = "次日清晨妈妈绝口未提，"
		lines.append("【老宅晨离】假期最后一夜你听见妈妈在虚掩的门后压低声音说家里急着用钱却不敢烦你；%s只往红蓝袋里塞进几个热乎乎的煮鸡蛋。中巴开动时，晨光把她系着围裙挥手的影子拉得很长。" % refl_note)
	elif eggs_done:
		lines.append("【老宅晨离】十月七日清晨，妈妈往你包里塞进几个还烫手的煮鸡蛋，站在门槛边反复叮嘱到地方报平安。车窗外，新描红漆的镇口牌子渐渐退成了灰影。")
	else:
		lines.append("【老宅晨离】假期走到尽头，厨房白瓷碗与客厅老挂钟留在身后，你重新背上行囊踏上了回往狼城的中巴。")

	# 7. 凤梨罐头、慢手表与「转变」主题收尾
	var cannery_note: String = "贴着鲜黄标签的凤梨罐头沿四号流水线滚过，退货区过期凤梨罐头堆成小山，身旁工位换了「109」的新人" if (obs_line or obs_pine) else "过期凤梨罐头依旧哐当落进铁皮垃圾桶，身旁工位换了新人的工牌"
	if tension < 45:
		lines.append("【离开的下一步】回到狼城罐头厂四号流水线，%s。玻璃窗上冷青灯光映着兜里那块走慢两分钟的旧手表——转变不是逃离流水线，也不是一夜修好所有遗憾；只是当你终于肯慢半拍停下来，才真正看见了身边的每一个人。明天，又有新罐头了。离开的下一步，是哪里呢？" % cannery_note)
	else:
		lines.append("【离开的下一步】回到狼城罐头厂四号流水线，%s，机器照旧转，人也照旧转。兜里那块旧手表走得还是比厂里的挂钟慢半拍——也许你还没能彻底松开这股惯性，但这一次再回头看，老镇不再只是急着逃离的起点。明天，又有新罐头了。离开的下一步，是哪里呢？" % cannery_note)

	var summary: Dictionary = {
		"title": title,
		"subtitle": subtitle,
		"lines": lines,
		"mood_badge": mood_badge,
	}
	return summary


# ==============================================================================
# 9. 第三幕 / 尾声分支与月光思绪辅助获取
# ==============================================================================

static func get_c01_cassette_branch_lines(branch: String) -> Array[Dictionary]:
	if branch == "quiet":
		return DLG_C01_CHOICE_QUIET.duplicate()
	return DLG_C01_CHOICE_ASK.duplicate()


static func get_c04_beat_a_lines(choice_key: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if choice_key == "can" or choice_key == "B":
		lines.append_array(DLG_C04_BEAT_A_CHOICE_CAN)
	else:
		lines.append_array(DLG_C04_BEAT_A_CHOICE_GO)
	lines.append_array(DLG_C04_BEAT_B_ROAD_END)
	return lines


static func get_e01_reflection_keys() -> Array[String]:
	var keys: Array[String] = ["A", "B", "C", "D"]
	return keys


static func get_e01_reflection(choice_key: String) -> Array[Dictionary]:
	var k: String = choice_key.strip_edges().to_upper()
	var raw: Variant = E01_MOONLIGHT_REFLECTIONS.get(k, [])
	var out: Array[Dictionary] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate())
	return out
