# Turn／归乡

《Turn／归乡》——Godot **4.7.2** 俯视视角叙事解谜游戏，960×600。100% 程序化 2D 矢量与几何光影绘制，零外部位图依赖。

主模式为**国庆七日自由探索老镇**（`res://town/hometown_life.tscn`，标题页「新游戏」进入）；同时保留序章回放与第一/二/三幕单幕入口，便于测试与回看。

## 主要玩法

- **无缝七日老镇**：镇口车站、老街、老宅客厅厨房、卧室、小卖部前店与内宅、镇东旧桥、旧游乐场、吴叔修理店等 8 处区域脚下连通，自由往返，不再剧情后瞬移。
- **四时段与假期倒计时**：清晨 / 午后 / 傍晚 / 深夜，顶栏实时显示日期、天数、时段与距 10 月 7 日返程的天数；小游戏会自然推进时段，但有护栏不推入深夜、不覆盖当期剧情。
- **五款日常小游戏**：河边打水漂、帮妈妈炒菜、替老周捆纸壳、帮陈叔理货、调老收音机、陪孩子转风车等；完成会松弛「转变」心境刻度，并影响次日独白与终章卡片。
- **动态 NPC 日程**：妈妈、老陈、陈小满、老周、吴叔、街心孩子随日期、时段与主线进展在地图上移动，按 `M` 查看实时去向。
- **日程手账与日记**：随时「歇一会儿」推进时段，或回卧室睡觉跨天；睡前写日记进入七日记忆。
- **三幕主线嵌入**：序章、A01–A06、B01–B05、C01–C04 与尾声 E01–E03 都在老镇里自然衔接。

## 运行

用 Godot 4.7.2 打开本目录，等待首次导入后运行 `title/title.tscn`。首次导入生成的 `.godot/` 已被忽略。

## 验收

9 套自动化测试，全部为真实键盘鼠标输入与端到端流程：

```powershell
$env:TURN_PROLOGUE_QA="1"
godot --headless --fixed-fps 60 --path . res://tests/verify_title_and_save.tscn
godot --headless --fixed-fps 60 --path . res://tests/verify_prologue_step1.tscn
godot --headless --fixed-fps 60 --path . res://tests/verify_prologue_opening.tscn
godot --headless --fixed-fps 60 --path . res://tests/verify_prologue_world.tscn
godot --headless --fixed-fps 60 --path . res://tests/prologue_authoritative.tscn
godot --headless --fixed-fps 60 --path . res://tests/verify_act1_exhaustive.tscn
godot --headless --fixed-fps 60 --quit-after 10800 --path . res://tests/verify_act2_exhaustive.tscn
godot --headless --fixed-fps 60 --quit-after 14400 --path . res://tests/verify_act3_exhaustive.tscn
godot --headless --fixed-fps 60 --quit-after 21600 --path . res://tests/verify_hometown_7days.tscn
```

当前结果：标题与存档 17/0、序章规范 119/0、开场 128/0、序章世界 135/0、序章权威 159/0、第一幕 121/0、第二幕 81/0、第三幕与尾声 70/0、七日老镇 104/0。

详细设计与验收见 [`交付文档.md`](交付文档.md)。

## 目录

```text
town/       国庆七日自由老镇：状态、日程、日常小游戏与场景
title/      标题页与章节入口
prologue.gd 序章流程与探索
world/      序章程序化场景、角色与美术
act1/ act2/ act3/   三幕主线与尾声
ui/         主题、统一 UI 装饰、手记与通用界面
audio/      程序化音效
data/       剧情、手记与存档数据
docs/       各章制作与验收记录
tests/      九套真实输入验收套件
```
