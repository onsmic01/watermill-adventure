# 水车村 · 像素版归档

此目录可以完整复制并独立运行。Windows x64 下把 Godot 4.8 标准版解压到本目录 tools，保留原文件名，或将 godot 加入 PATH。双击「世界传送.cmd」，首次启动会先导入 game/project.godot。主游戏无需 OpenBone。

[像素版 1.0 Windows 试玩包](https://github.com/onsmic01/watermill-adventure/releases/tag/pixel-v1.0.0) · [历史版本](https://github.com/onsmic01/watermill-adventure/releases)

以下为历史资料，其中的仓库根目录指本归档目录。新开发请从仓库首页进入 01-新画风。

---
> [!IMPORTANT]
> **开发方向公告（2026-12-17）｜像素版已停止开发，后续只开发新画风游戏。**
>
> 所有开发者和 AI 接手时，请先确认任务面向新画风游戏。不要继续为像素版新增功能、修复问题、扩展地图或发布更新。旧版的待办、交接提示词和像素美术规范仅供查阅，与本公告冲突时以本公告为准。
>
> **可以借用像素版素材。** 请按新画风需要选用或改绘，保留适用的许可与署名。若找不到新画风工程或无法确定目标分支，请先向项目负责人确认，不要默认在像素版上开工。

# 水车村 · 新画风游戏

[新画风开发交接](docs/HANDOFF.md) · [AI 工作约定](AGENTS.md)

---

# 水车村 · 风里的订单

## 像素版归档与素材参考

[场景开发日志](docs/SCENE_LOG.md) · [简短交接提示词](docs/HANDOFF.md#场景开发交接提示词)

**[跨电脑交接与下一位 AI 提示词](docs/HANDOFF.md)** · [Windows 试玩包、动图和对照资料](https://github.com/onsmic01/watermill-adventure/releases/tag/handoff-567ef14)

[烟雨柳津](docs/JIANGNAN.md)现为 5 列 × 3 排，共 15 个可独立替换的像素块。每块在 [柳津目录](game/assets/environment/liujin) 有同名 PNG 和配置文件。空景按 G 看柳津广场、R 看全景、F 看旧街。主游戏沿北岸向东经过戏台即可到广场，过桥可走到瓷窑。[OpenBone 人物系统](docs/OPENBONE.md)的独立试装间 R5 已修正南向魔杖施法，等待负责人复验，主游戏仍为 v0.8.5。

[游戏目标与进度表](docs/GAME.md) · [接力日志](docs/HISTORY.md) · [分支、验收及回退](docs/WORKFLOW.md) · [AI 工作约定](AGENTS.md)

每个任务单独开分支。每次改完在接力日志末尾追加记录，更新进度表，测试通过后再经 PR 合并。当前可回退版本为 [v0.8.3](https://github.com/onsmic01/watermill-adventure/tree/v0.8.3)。

## 创建世界与传送

双击 [世界传送.cmd](世界传送.cmd)，或启动第 13 版 Windows 试玩包的 Start.cmd。选择「仅传送塔」或「自由传送」，也可以直接读取最近的存档。游戏中按 Esc → 创建世界可重新选择，开始新世界前请先 F5 保存当前进度。

行走时右上角显示[随行小地图](docs/preview/country/south-13.png)。红点是本人，青点是塔，北向朝上。太阳或月亮旁显示时段。按 Tab 打开大地图查看时分，点「全图」，左键选位置，确认金色落点后点「传送」。按住左键可拖动地图。七塔均在各地外围。柳津西塔在牌楼外，抵达后可按 L 入镇。戏台塔在东侧北街，避开了店面。两种模式都能从室外直接传到塔前。自由模式还可选择地图内可站立的地面。水面、建筑内部、地图外和战斗中不可传送。传送停止自动赶路，时间不变。F5 保存世界模式，旧档按仅传送塔读取。

[世界试玩 13](docs/COUNTRYSIDE.md) 已填满水车河谷与烟雨柳津围出的区域。从村北进枫林，或向东到麦田。柳津南街的五处石阶都能走到湖区。查看[二十处日景与四处夜景](docs/preview/country/tour.png)。

![世界试玩 13 全图](docs/preview/country/map-13.png)

## 北林至柳津 · 驿道试玩

双击 [柳津驿道.cmd](柳津驿道.cmd) 以仅传送塔模式从村桥自动出发。正常主游戏中按 L，或在 Tab 地图点击右下方的「东北 · 前往烟雨柳津」。到北林路牌后沿 15048 像素的驿道自动跑向柳津。WASD 接管，Shift 跑，滚轮缩放，L 继续或停下，H 返程。北林路口和柳津西口都能直接走过，无需按键切区。西口附近按 H 沿路返回北林。磨坊和矿井仍需交互，人物走过门槛时镜头跟随进入室内。驿道与城内按 N 调整全地图时间，调完继续流逝。T 切当地天气，空格恢复自动。全图每 4 分钟过一天，存档保留时刻。花甸、染坊晒布架和庭院可自由穿行，靠近房屋和水岸需要绕行。详见 [十处实机画面和通行范围](docs/JIANGNAN.md)。

## 烟雨柳津 · 独立空景预览

双击根目录的 `烟雨柳津.cmd`，或在 Godot 4.8 打开 `game/jiangnan.tscn` 按 F6。脚本优先启动本地独立包，未打包时使用 tools 下的引擎或 PATH 中的 godot。WASD 或拖动平移，滚轮缩放，R 全景，F 老街，默认晴天上午十点，N 切换时辰，T 切换天气，空格恢复自动，H 显隐界面。详见[实机图和导出步骤](docs/JIANGNAN.md)。不载入玩家或 NPC，不读写存档。

## 从源码开始

用 Godot 4.8 标准版导入 `game/project.godot`，等待资源导入完成后按 F5 运行。仓库包含游戏源码、运行素材、配置表与测试工具。引擎、历史包、试玩 EXE 和本地存档不随源码分发。AI 接手请先读 [AGENTS.md](AGENTS.md)。

[溪光系列外观样稿](docs/preview/creek.png) 仅作 [独立工坊美术检查](docs/WEAPONS.md)，未加入游戏或试装间。

## 旅人试装间（独立验收）

双击 [人物试装间.cmd](人物试装间.cmd)。优先打开 `build/BoneLab-R5/BoneLab.exe`，请保留同目录 DLL 和许可。R4 及更早版本留作对照。新克隆需在 tools 下准备 Godot 4.8 标准版，首次启动用 PowerShell 7 下载并校验官方 OpenBone 0.4.20。详见[准备、重烘焙和验证](docs/OPENBONE.md)。

复验 R5 时选“南”，按 3 选择魔杖，按 Tab 慢放后出招。观察[释放到收势的杖身和宝石](docs/preview/r5/cast.gif)，回到待机时才恢复原来的斜持外观。

复验 R4 时点击下方“南”，按 1 或 4，按 Tab 慢放后连续出招。每一击从画面右侧挥到左侧，剑在动作期间保持全长。待机沿用 R3 的斜持姿势。

WASD 移动，Shift 跑，1–4 切换单手剑、弓箭、魔杖、剑盾，左键出招，剑可连点。空格暂停，句点逐帧，Tab 四分之一速，B 检查骨架，滚轮缩放，R 重置。点击底部原图切换朝向，右侧换装。当前只演示动作，不接入水车村战斗和存档。

## 独立武器工坊（开发中）

在 Windows 上将官方 Godot 4.8 标准版解压到仓库的 `tools`，首次按上文导入工程后双击 [武器工坊.cmd](武器工坊.cmd)。也可以在 Godot 中打开 [weapon_lab.tscn](game/weapon_lab.tscn) 按 F6，或在仓库根目录运行以下命令。F5 仍启动水车村。

```powershell
& ./tools/Godot_v4.8-stable_win64_console.exe --path game res://weapon_lab.tscn
```

- 外观展示中拖动旋转，滚轮缩放，可切换握点标记。Tab 切换模式，R 重置，Esc 退出。
- 点击招式或按 1、2、3 单独试放，空格触发三连击。点击倍率可切换半速与原速。试招时点击或拖动靶心，观察高亮范围、分段命中及累计基础伤害。
- 当前只提供冰蓝剑。测试不读写玩家存档。朝向固定向右，范围单位为世界像素，未计地形、天赋或装备附加效果。详见[开发分工与验收](docs/WEAPONS.md)。

## 试玩操作

单人可玩原型 v0.8.5。启动 build/Watermill-0.8.5/Watermill.exe 或解压同版本 ZIP。按 WASD 行走，Shift 奔跑，空格闪避，右键点地面移动。按 F 挥手、X 坐下、T 切换天气、Z 收剑，左键点空地挥剑，Q 释放冰晶。左键点击订单、建筑门口和路牌可自动靠近，按 G 就近交互。滚轮缩放，Esc 暂停。按 B 打开行囊，点女或男切换人物，点左右箭头查看八个朝向。再按 V 查看正面、侧面、背面和半速三连击。F5 手动保存，4.5 秒内按两次 F9 确认读档。退出前请先保存。

交齐三张订单可领风车徽章和 12 枚金币，桥西南的货车出售三件饰品。最多佩戴两件，点眼睛只切换外观。当前可免费换发色和衣色。沿村路往西可以挑战史莱姆。

每次手动存档在 `user://journeys/white-traveler-v1` 增加一份记录，读取时跳过损坏的文件。室内外位置、角色状态、物品与任务都会保留。读档后怪物回到原本的出没位置，攻击动作与冷却重置。

红屋、磨坊与水车、药铺、矿井入口、松林木屋及紫藤亭的外观宽高均为最初的 1.5 倍。烟雨柳津和西口牌楼保持原尺寸。旧存档落在扩建墙体内时，读取时调整到可站立位置，原文件保留。

起始河谷分区为 3696 × 3336，含村庄、北林、两侧草地与两处过河点。磨坊有独立室内，药铺和红屋提供门口对话，旧矿洞可进入星落矿井。水车村桥和石岸使用 0.1 版底图的局部，其余地形根据现有道路、河床和森林范围重新绘制。菜园、晾衣绳和花草仅作装饰。原村庄底图位于 `game/assets/environment/village.png`。

## 版本保留

本地发布目录 build、history 及 qa 下的截图不纳入 Git。新版本使用独立目录。

## 开发命令

在此目录使用 PowerShell 7 执行。把 `$g` 改为 Godot 可执行文件的实际位置，Windows 使用控制台版。也可以执行 `pwsh -File qa/check.ps1 -Godot <引擎路径>` 完成导入与回归。

```powershell
$g = './tools/Godot_v4.8-stable_win64_console.exe'
& $g --editor --path game
& $g --headless --path game --import
& $g --headless --path game --quit-after 1800 -- --check-village --check-actions --check-spring --check-battle --check-relics --check-save --check-views --check-land
```

## 工程约定

- 资源层在 `game/assets`。people 收录男女角色站姿与分件图集，environment 存放场景纹理，audio 存放 16 段已生成的声音。这里仅保存资源。
- 配置表层在 [game/config/stats.json](game/config/stats.json)。player 管理生命、法力、移动和闪避，sword 管理三段伤害和范围，ice 管理魔法消耗、弹速、伤害和冷却，monsters 管理怪物血量、移速、出招时间和伤害，gear 管理饰品价格和效果数值，duration 管理动作时长。时间单位为秒，移动速度单位为地图像素每秒，生命和伤害使用整数。
- 逻辑代码层在 `game/logic`。rules.gd 统一读表，traveler.gd 处理动作状态，traveler_art.gd 合成人物，wardrobe.gd 管理换装和预览，journal.gd 处理存读档，battle.gd 处理战斗，ground.gd 处理碰撞和寻路，village.gd 调度输入与场景。渲染着色器也在此目录。
- 导出时同时复制数值表到 Watermill.exe 旁的 config 目录。修改外置表后重启生效。没有外置表时使用打包的表。动作表中的 slash、return 和 finish 控制连击时长，sword 中对应字段控制基础伤害。

### 人物基准

角色每帧固定 **48 × 64**，脚底锚点 (24,64)，上排女，下排男。朝向从正面依次为南、东南、东、东北、北、西北、西、西南。以后制作人物和对应配件均按此尺寸与顺序对齐。角色特效和动作使用额外的透明绘制空间，保持原像素尺寸。默认发色和米白衣装对应参考稿。

[参考原件](references/turnaround.jpg) 由用户提供。使用 qa/import_people.gd 将第一、三排的八方向图导入 [人物图集](game/assets/people/turnaround.png)。[部件图集](game/assets/people/parts.png) 每两行一组，按后发、头发、脸、衣装、两臂、两腿排列。手臂和腿部的动作会补绘被遮挡区域。图中没有逐帧动作素材。站姿测试逐字节比较 16 个 48 × 64 图格。对照图由 qa/turntable.gd 输出，每组左边为 JPG，右边为游戏合成帧。qa/bake_sound.gd 用于重新生成音效。

运行 `-- --check-village --check-actions --check-spring --check-battle --check-relics --check-save --check-views` 会验证动作、天气、战斗、装备、读档和背身挥击，存档测试使用独立的 `user://qa-trips/` 目录。加入 `--film --turn-film` 可录制背向三连击。加入 `--film` 可以录制无界面动作片段，用 qa/encode-motion.ps1 把生成的 motion.bin 编码为 GIF。

自动化检查覆盖鼠标、键盘、暂停、订单、室内切换、南桥、药铺、矿洞与多种时间步长的位移。导出后在 EXE 后加 `-- --check-village --profile-walk` 可记录实机帧间隔，使用 `--log-file test.log` 时放在独立的 `--` 之前。正常游玩无需启动参数。

## 动作回归检查

在项目根目录用 Godot 无窗口运行 `& $g --headless --path game --script ../qa/pose_check.gd -- poses`。该脚本使用游戏内的同一组人物图层和动作函数。隐藏刀光与施法粒子后，检查男女各八个方向的身体轮廓是否保持连通。走路与跑步各取一个周期，三段挥击和施法分别检查原地、过渡和移动三种状态，每组取 24 帧，共 5,376 帧。同时逐帧比较上臂、前臂、大腿和小腿的关节距离，并对原地挥击全程检查左右脚踝的落点。检查结果只覆盖这些采样，姿势还需看动态预览。运行 `qa/preview_moves.gd` 生成预览帧，再用 `qa/encode-motion.ps1 -Folder qa/v0.6.0 -Delay 5` 导出慢动作 GIF。



人物比例由 `game/logic/traveler_rig.gd` 管理，使用 48 × 64 设计像素坐标计算。挥刀持剑臂用预绘像素，其余动态四肢长度在骨架中定义，绘制时才取整到像素网格。动作调整通过关节转动、重心和握点完成。三段原地挥击共享同一对固定的脚踝位置。


## v0.6.0 星落矿井

按 N 自动前往北林的星落矿井。击败三只守卫后迎战晶核之主，注意闪避脚下的金圈。
靠近北侧宝箱按 G 领取晶潮靴。按 E 穿脱，穿戴时按空格闪避，落地可释放冰环。沿南侧台阶离开。
在矿井内按 F5 存档，读档后回到洞口。已通过的阶段和装备会保留，未完成的战斗重新开始。


## v0.7.0 星辉旅团

I 遗物收藏。野外每只史莱姆有 24% 概率掉落遗物，连续三次落空后下一只必掉。嫩芽、余烬、晶簇分别掉落春泉之心、流萤灯、赤焰纹章。
矿井开箱后从南侧离开，重进可再次挑战。前三次新开箱会依次随机给出不重复的风隼羽、镜月铃、极光星砂。重复遗物变为星尘，配合金币强化到稀有或史诗。两个遗物位独立于两个饰品位。
首领每次通关后增加 32 生命，最多增加五次。第二轮起十字裂隙需要斜向避开，第三轮起还会出现紫色星环，内圈和外侧安全。
J 冒险公会。击败野外怪物、对怪物碎冰、开启矿井宝箱会自动累计委托进度，点击领取金币和星尘。交付 2、5、9、15 份分别晋升青铜、白银、黄金和星辉。
K 天赋。开局随机获得一种先天天赋。每击败 2 只怪物升 1 级，3、5、7、9 级各有一次三选一。六芒星让你能在 11 级再选一次。选择后无法撤回。
推荐搭配流萤灯和极光星砂。Q 冻结后近身挥击，碎冰产生追踪星，再次冻结目标。
读取 0.6.0 旧档时保留晶潮靴和击败数，补发随机先天天赋。公会任务从本版开始统计。按 F5 保存后再退出。


## v0.8.0 河谷星碑

按 Tab 或点击上方的地图按钮打开世界地图。滚轮以指针为中心缩放，按住左键拖动，也可点击加减按钮。「全图」同时查看河谷、东北驿道和柳津，「定位」回到玩家位置。驿道和柳津内按 Tab 可浏览地图，关闭后接着走。

![世界地图](docs/preview/atlas/outer/world.png)

河谷内选择图上标记或右侧目的地，查看路线和预计步行时间。红点代表当前位置。右键、Esc 或 Tab 收起地图。步行中遇袭会停下，WASD 可随时接管。
建议先前往西原风碑，抵达后按 G 或点击碑身。按住 Shift 奔跑，依次穿过发光的编号圆圈。西、南、东三座星碑分别限时 12、10、9 秒，超时可以免费重试。附近有怪物，建议先清理。
首次点亮每座星碑获得 18 金币和 2 星尘。室外地图可选村桥和已点亮的星碑沿路疾行。手动移动可接管，战斗中、试炼中或正在施展动作时不能发起疾行。仅传送塔模式下矿井入口需步行抵达。
点亮全部三座星碑后按 C 或点击右下角的春潮，恢复最多 25 点生命并冻结附近敌人 1.5 秒，冷却 18 秒。矿井内也可使用。
F5 记录已点亮的星碑、奖励和春潮剩余冷却。未完成的限时试炼在读档后需重新开始。旧存档的星碑默认未点亮。


## v0.8.1 轻步与挥击

动态手臂改为按骨段垂直距离描边，收窄袖口与手掌。调整走路、跑步、急停和侧身施法。移动速度、攻击判定与存档未改。按 Z 对比持剑与收剑，方向键配合 Shift 走跑切换，B 后 V 可观察慢速挥击。

使用 Godot 控制台程序运行 `& $g --headless --path game --script ../qa/pose_check.gd -- after --preview`。会生成动作图、轮廓和骨长检查结果，以及慢放样本帧；在 Windows 下执行 `./qa/encode-motion.ps1 -Folder qa/v0.8.1 -OutputName movement.gif -Delay 5` 可生成预览。预览在统一背景展示渲染器采样，不用于测量战斗时长。

## 装备与成长单元测试

在 Windows 上用 PowerShell 7 和系统 tar 运行。单跑成长规则用第一行，合并前用第二行。将 $g 设为 Godot 4.8 控制台程序路径。

```powershell
pwsh -File qa/check-progress.ps1 -Godot $g
pwsh -File qa/check.ps1 -WithGut -Godot $g
```

首次从 [GUT 9.6.1](https://github.com/bitwes/Gut/tree/v9.6.1) 下载源码并校验 SHA256，后续复用 qa/local/gut.zip。MIT 许可随插件保留在 addons/gut/LICENSE.md。仅在 qa/local/progress 中加载插件、当前遗物和天赋脚本、配置及测试，使用独立的 WatermillProgressQA 用户目录。不会打包到游戏。原有不带 -WithGut 的命令仍可单跑场景回归。

参考 [GameDev Skills 的 Godot 无界面测试指南](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/b673603e9cbb12c02bf8efe8f21881bbfeeae2e5/skills/godot/godot-gdscript-headless-testing/SKILL.md) 的导入、超时、错误扫描与故障验证方法。无需安装全局技能。若失败先查 qa/local/gut-import.log 与 gut-tests.log。每个用例用独立的顶层 func test_ 函数，脚本会核对执行数。切换框架版本时重新核验来源、哈希与结果格式。

## v0.8.2 踏步与回锋

按住 A 或 D，用 Shift 切换走跑，Z 对比持剑与收剑。站定和移动时分别连续点击空地，观察蓄力、挥击和收刀。保留原伤害判定、移动速度、外观图层与存档。

动作曲线使用 [gre/bezier-easing](https://github.com/gre/bezier-easing/tree/7f221d9cc4f0cce9b07916f569dcd8c2ba5116a9) 的代数求解器，移植到 GDScript 并固定纵向控制点。分发时保留 [MIT 许可](game/bezier-easing-LICENSE.txt)。参考 [Godot Animation](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/b673603e9cbb12c02bf8efe8f21881bbfeeae2e5/skills/godot/godot-animation/SKILL.md) 检查状态过渡。项目继续用距离驱动的分层骨架。

运行 `& $g --headless --path game --script ../qa/pose_check.gd -- new --preview`，再执行 `pwsh -File qa/encode-motion.ps1 -Folder qa/v0.8.2 -OutputName movement.gif -Delay 5`。STRIDE_TEST 在侧视五档走跑混合下检查支撑中段水平偏移、躯干最低点与挥击曲线对称性。

## v0.8.3 四肢衔接

收剑和持剑跑步时，腕部与前臂共用外轮廓。裤腿覆盖靴口上沿，鞋跟对齐脚踝。按 Z 切换持剑，Shift 跑步，点击空地挥击，Q 施法。

运行 qa/pose_check.gd 时检查 JOINT_TEST。逐条隔离四肢，排除透明和深色描边，验证从肩到掌心、从胯到靴内存在上下左右相连的像素。覆盖男女五个基础方向及七类动作。镜像和合成遮挡另由八向轮廓及实机检查覆盖。使用上节预览命令时文件夹换成 qa/v0.8.3。

## v0.8.5 逐帧挥击

按左键连续挥击，按 B 再按 V 查看半速动作。男女共用一张挥刀图集，每段 12 格，五个基础方向加镜像。第六格对应动作进度 38% 的命中时刻。图集仅含袖口至掌心，剑由独立武器模块根据每格握点与角度绘制。其他图层仍能单独换色、移动和遮挡。相同握法可共用动作，改变握法时另做图集。

在 qa/bake_swing.gd 调整像素轮廓与各阶段角度。手臂每格 32×32，人物仍用 48×64 基准。握点与角度随图集一起生成在 game/config/swing_grips.json。改袖色时同步更新 traveler_art.gd 的 SLEEVE。以下命令依次生成、导入并验证资源。

```powershell
& $g --headless --path game --script ../qa/bake_swing.gd
& $g --headless --path game --import
& $g --headless --path game --script ../qa/pose_check.gd -- new --preview
```

SWING_TEST 检查图集的 180 格不透明轮廓及手腕内填。JOINT_TEST 和 BONE_TEST 只统计仍由骨架绘制的部位。分帧图输出在 qa/v0.8.5。
