# Turn／归乡

《Turn／归乡》——Godot **4.7.2** 俯视视角叙事解谜游戏，960×600。入口为标题页 `title/title.tscn`，主线依次为序章、第一幕（A01–A06）、第二幕「白昼与提灯人」（B01–B05）。

## 特点

- **全程序化美术**：场景、角色、UI、手记卡片、物证查看器均由 GDScript 实时绘制，不依赖旧 `res://art/*.png`。
- **完整可玩章节**：序章五段探索、第一幕四件材料与铁盒/吉他/报名表解谜、第二幕电路接线、镜面折光与昼夜双色板。
- **真实输入验收**：测试通过真实键盘与鼠标事件走路、对话、交互、解谜和读档，不靠直接改状态跳过流程。
- **程序化音效**：序章、第一幕、第二幕共三组 22050Hz 单声道 WAV，已随仓库提供。
- **存档与章节入口**：标题页支持「继续上次」「新游戏」「直接进入第一幕/第二幕」，存档损坏有中文提示。

## 运行

用 Godot 4.7.2 打开本目录，等待首次导入后运行 `title/title.tscn`。首次导入生成的 `.godot/` 已被忽略。

## 验收

```powershell
$env:TURN_PROLOGUE_QA="1"
godot --headless --fixed-fps 60 --path . res://tests/prologue_authoritative.tscn
godot --headless --fixed-fps 60 --path . res://tests/verify_act1_exhaustive.tscn
godot --headless --fixed-fps 60 --quit-after 10800 --path . res://tests/verify_act2_exhaustive.tscn
```

当前结果：序章 `159 passed / 0 failed`，第一幕 `121 passed / 0 failed`，第二幕 `81 passed / 0 failed`。

## 目录

```text
title/      标题页与章节入口
prologue.gd 序章流程与探索
world/      序章程序化场景、角色与美术
act1/       第一幕数据、场景、解谜与查看器
act2/       第二幕数据、场景、电路与镜面谜题
ui/         主题、手记与通用界面
audio/      程序化音效
data/       剧情、手记与存档数据
docs/       序章/第一幕/第二幕制作与验收记录
tests/      真实输入验收套件
```
