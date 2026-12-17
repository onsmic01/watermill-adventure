# 水车村 · OpenBone 人物系统交接

## 2026-12-17 · R19 西南持弓臂

西南向左肘稍向外弯，握点和肩位沿用 R18。[同帧慢放](preview/r19/bow.gif)和[骨骼日志](OPENBONE_BUGS.md)。

## 2026-12-17 · R18 弓姿手臂分层

袖布只保留在可换色的上臂切片，拉弦前臂回折时盖在袖口前。见[四向同帧慢放](preview/r18/bow.gif)和[骨骼日志](OPENBONE_BUGS.md)。

## 2026-12-17 · R17 射箭肩袖

保留剑姿领肩线，弓姿短袖沿上臂过渡到肘部。西南方向单独绘制连续的斜袖。见[逐帧对照](preview/r17/bow.png)与[骨骼日志](OPENBONE_BUGS.md)。

## 2026-12-17 · R16 法袍 A/B 与射箭肩袖

动作实验室按 V 穿上法袍，再按 V 在宽袖遮臂与原骨骼随动之间切换。空格暂停、句点逐帧。西向弓姿隐藏右臂与右手，弦仍由右手骨骼驱动。详见[专属日志](OPENBONE_BUGS.md)和[同帧对比](preview/r16/robe.gif)。独立验收，未修改主游戏。

## 2026-12-17 · R15 三向持弓与女版侧身

女版东西侧衣身上身宽 13 像素、腰宽 11 像素，胸前沿保留 R14 的位置。西、西南、东北三个方向调整持弓手和射箭遮挡。原操作、其他动作时长及主游戏不变。详见[逐帧复验与对比](OPENBONE_BUGS.md)。

## 2026-12-17 · R14 蓄力、格挡与换装

独立动作实验室按 2 选弓、4 选剑盾，按住 G 蓄力或格挡，松开后完成动作。C 切换衣装，H 切换头饰，右侧可切换整套搭配。详见[骨骼动画日志与逐帧图](OPENBONE_BUGS.md)。仅演示外观，未接入主游戏。

## 2026-12-17 · R13 骨骼动画复验

独立动作实验室更新男版侧肩、东北左手、八向裤腿、举弓收势、斜背向射箭遮挡和东西向披风。详见[五项问题与逐帧对照](OPENBONE_BUGS.md)。运行根目录“人物试装间.cmd”验收，主游戏维持原版。

## 2026-12-17 · R12 固定东向肩袖

东向待机和三连挥共用西向待机袖型，由根骨镜像。手腕和肘部仍沿原轨迹移动。侧面渲染测试增加西向肩袖镜像对照，逐帧覆盖男女单剑三连挥。


## 2026-12-17 · R11 东西侧面肩袖

东向待机与挥刀共用肩背轮廓，袖口随肘部移动。西向肩头内收，保留下缘外凸的短袖。按 F 连挥，Tab 慢放。qa/bone_frames.gd 对男女角色的单剑、持盾三连挥逐帧比对东向后腰和西向近侧衣袖。


## 2026-12-17 · R10 正面衣身和斜向肩袖

正面衣身和腰带按固定位置补绘，抬手时保持底色稳定。东南和西南共用近侧手臂的连肩画法，远侧保持原有遮挡。东向保留 R9，西、北、西北和东北沿用 R6 手臂。按 F 看完整动作，Tab 慢放，底部缩略图切换朝向。


## 2026-12-17 · R9 正面肩袖

正面待机和挥刀的袖子共用浅色布褶，遮住原衣身与手臂叠在一起的深色侧缝。左手在出招前后使用同一张静止切片。收细持刀侧的袖山，保留外轮廓和 R8 骨骼。按底部“南”再按 F 复验，Tab 切慢放。


## 2026-12-16 · R8 仅修挥刀肩袖

原地出招时保留起手前的待机帧，收势后恢复呼吸。单剑空手侧和盾牌沿用各自的静止姿势。走跑仍播放原有步态。沿用 R6 肩点、骨长、挥刀轨迹和节奏，qa/sleeves.cjs 仅处理三段挥刀的主手切片。先前 R7 的全局袖型和副手联动已取消。按 F 看完整动作，Tab 慢放，空格暂停，句点逐帧。男女和八向均可切换。


## 2026-12-16 · R7 动作实验室

从“人物试装间.cmd”进入，默认女角色、东南、单手剑。F 或右侧动作按钮播放完整动作，舞台左键单段出招，可连续点击。1–4 切换单剑、弓、杖、剑盾。底部缩略图转向，WASD 移动，Shift 跑，J 跳。空格暂停、句点逐帧、Tab 慢放，B 显示骨架。

男女两套袖型覆盖八向和两种衣色。qa/sleeves.cjs 保留东南方向的手绘袖型及副手动作，其余角度由上臂方向生成衣褶。左右手与身体的遮挡按方向保留。R7 只更新独立工程，R6 试玩包仍可单独启动。


## 2026-12-16 · R6 袖口、跑步和跳跃

运行根目录的“人物试装间.cmd”。WASD 移动，按住 Shift 跑步，J 或“跳跃”按钮播放 0.68 秒的八帧跳跃。空格暂停，句点逐帧，Tab 慢放。跳跃与出招互斥，空中可转向，重复按 J 不会重新起跳。落地恢复当前步态。仅用于独立动作预览，不改变游戏碰撞或通行。

衣身切片按五个基础朝向清除静止袖口，袖子由上臂绘制。跑跳按帧生成裤腿切片，髋部贴住衣摆，膝盖前屈，靴子保持刚性。运行 node qa/bake_bone.cjs 后执行 qa/check-bone.ps1 -Capture -Export。qa/local/motion.gif 上排为跑步，下排为跳跃。


**动作实验室 R16 待负责人复验。** 请先运行 [人物试装间](../人物试装间.cmd)，阅读 [接力日志](HISTORY.md) 末尾。主游戏仍用 v0.8.5。验收前不要联调。

## 2026-12-16 · R5 魔杖施法

[四倍逐帧对比](preview/r5/compare-wand.png) · [男女四分之一速对比](preview/r5/cast.gif) · [释放时的试装间](preview/r5/scene2.png)

- R4 南向施法第 6、7 帧换成正面短杖，第 8 帧又换成斜持图。宝石中心距握点从 21 像素变为 10、16 像素，闪光也跟着跳。R5 的 8 帧均使用原完整杖图，宝石中心距握点保持 21 像素。动作结束才恢复原站立或移动外观。未改人物、动作时间和其他装备。
- [动作生成器](../qa/bake_bone.cjs) 只允许非出招姿势使用透视后缀。新增武器和动作默认沿用各自完整图，挥动中不按角度换图。同步检查 lab/south.json、完整动画和运行时轨道。新增装备时补上对应的图和定位点检查。
- 选“南”，按 3、Tab，再点击出招。用空格暂停、句点逐帧看释放、余光、收势和回位。4 倍可以看清整个闪光，6 倍时闪光会与底部快捷键提示重叠。真实慢放连续帧在 qa/local/playback/slow6.png。
- WAND_TEST 核对男女、八向、三种步态共 384 帧的杖图和定位点，并检查南向宝石像素。R4 有 18 帧模型或定位点不符、12 帧预期位置未见宝石，R5 两项均为 0。与 R4 比较，只有南向施法最后三帧的 18 个样本变化，其余 4398 帧像素一致。

## 2026-12-16 · R4 南向挥刀

[单手剑逐帧对比](preview/r4/compare-sword.png) · [剑盾逐帧对比](preview/r4/compare-shield.png) · [四分之一速对比](preview/r4/south.gif)

- 负责人确认人物自身左到右，即画面右到左。R3 按角度在三种剑图间切换，挥动时轮廓忽长忽短。R4 保留 R3 待机、走跑与结束姿势。南向 slash、return、finish 从蓄势到最后一帧均使用其他方位的 prop_sword_right，握点到剑尖为 29 个设计像素。出招结束后恢复原姿势。魔杖、弓和盾面保留原切片。
- qa/bone_motion.cjs 的 front 表分别编排三次蓄势和挥出。三段时长和队列不变。qa/bake_bone.cjs 生成 lab/south.json，挥刀帧使用空后缀。CharacterPaperDoll.gd 在南向出招期间选 view_0_3，主手和剑在副手与盾前通过。待机及转向恢复对应视图。
- 点击“南”，按 1、4 分别检查，Tab 慢放，左键连点三次。观察低位蓄势、画面右侧起刀、经过身前、画面左侧落刀。空格暂停后按句点逐帧确认握点和盾前遮挡。四分之一速同帧对比保存在 qa/local/review/gallery/south.gif，真实慢放连续帧为 qa/local/playback/slow4.png 和 slow5.png。
- SOUTH_CUT_TEST 在男女、单剑与剑盾、三种步态下检查 156 帧。沿剑轴测量实际合成图的可见长度，允许像素旋转取整，同时核对全长轨道。第一帧为蓄势，从第二帧起检查剑尖从画面右向左。提供 R3 帧表时，qa/bone_gallery.cjs 逐像素核对其余 4260 帧。

## 2026-12-16 · R2 复验与 R3 修正

[东南和西南遮挡对比](preview/r3/compare-depth.png) · [南向透视对比](preview/r3/compare-south.png) · [R3 待机](preview/r3/lab.png) · [东南握点放大](preview/r3/scene1.png)

- 东南的副手和西南的主手是远手。R2 在衣层之后绘制远臂，拉弓又将双掌都提到最前。R3 在 qa/bake_bone.cjs 中把远臂、分段手掌和远侧盾放到躯干后。弓与弦保持同层相邻，东南弓心给手指留出窗口。qa/bone_art.cjs 补齐旧袖下的衣缝和腰带。身体轮廓外仍能看到手指，轮廓内应被遮住。
- 南向道具过去仅旋转侧视图。新切片保留 64×64 画布与原握点。单剑和剑盾共用剑形，朝镜头、斜向、侧展三档从握点向前分别为 12、20、29 像素。魔杖宝石中心分别为 10、16、21 像素，特效跟随。南向弓梢与弦端保持原位置，箭杆投影从 24 缩到 16 像素，盾面补亮边和中心。qa/bake_bone.cjs 从南向帧角生成 lab/south.json，控制器只给内置道具换图，换向、隐藏、收势时按当前轨道重选。无骨骼缩放或新增战斗判定。
- 复验时用 Shift 加 S+D 或 S+A 跑步，再停下切换四种原型。按 B 核对远臂次序，关闭骨架观察腰带。朝南按 Tab 慢放三连击与施法，空格暂停、句点逐帧，检查侧挥展开、回锋缩短和杖光中心。双吸附与单吸附的旋转像素仍有差异，保留双吸附。
- 新增 DEPTH_TEST 在默认衣色的单剑与魔杖下检查男女两向三步态共 192 个衣缝像素，另查东南拉弓指节。运行时另查全套组合的远近层级。R2 在该衣缝处为袖色，R3 全部为衣色。此采样不能覆盖整条轮廓，需结合截图复核。

### R2 历史画面

[站姿与抬手对比](preview/r2/compare-arms.png) · [弓箭对比](preview/r2/compare-bow.png) · [肩肘与瞄准线](preview/r2/paths.svg) · [女八向](preview/r2/female-eight.png) · [男八向](preview/r2/male-eight.png) · [实机](preview/r2/lab.png) · [骨骼与槽位](preview/r2/inspect.png)

旧版仍可查看[原实机](preview/lab.png)、[原骨架](preview/inspect.png)与[原八向](preview/eight-large.png)。

## 2026-12-16 首轮试玩反馈

**首轮验收未通过。下表保留当时的问题，状态为本轮开发自测结果。** 反馈对应 [PR #9](https://github.com/onsmic01/watermill-adventure/pull/9) 的独立试装间，试玩包提交 `926cfbc`。R2 保留原 48×64 男女造型、脚锚和升级版 2C。等负责人复验通过后再接入主游戏。

| 状态 | 武器与朝向 | 试玩发现与复验标准 |
|---|---|---|
| 已修，待复验 | 四类武器共性 | 手臂的弯曲方向应跟随挥动方向。以从上往下挥为例，当前弯向反了，应反过来。逐帧对照肩、肘、手和武器轨迹，分别检查起手、挥出与回收，换向后也要自然。 |
| 已修，待复验 | 单手剑 · 南 ↓ | 双臂向两侧张开。正面站立时应自然垂下，检查出招前和收势后的姿态。 |
| 已修，待复验 | 单手剑 · 东南 ↘、东 → | 手臂向身后弯。手应朝角色面向的前方弯曲。两个方向都要单独复查。 |
| 已修，待复验 | 单手剑 · 东 →、西 ← | 抬手时手部出现空白。用匹配原画的像素补全缺口，放大检查抬手全程，确认手掌、手腕和握柄处连续。 |
| 已修，待复验 | 弓箭 · 东南 ↘、西南 ↙ | 箭没有从弓中射出。对照拉满、松弦和离弦后的连续帧，确认箭杆穿过弓中央，箭从该处沿瞄准方向离开。负责人认为弓箭其他部分问题不大。 |
| 已复核修正，待复验 | 魔杖、剑盾 | 负责人反馈与单手剑类似。按上列南、东南、东、西逐项对照，修复复现的问题。检查举杖引导和杖端释放、格挡前后的持盾位置与层级。 |

### R2 定位与修复

| 复现与原因 | 实装与证据 |
|---|---|
| 南向原来按肩位向外偏转，再将肘、腕向相反方向各折一次，手腕比肩外移 3 像素。侧向用肩膀所在侧决定弯向，镜像并交换前后手时会把前臂折回身后。 | [角度与关键帧](../qa/bone_motion.cjs) 分正面、侧斜和背面计算。南向待机腕肩水平差为 0，向下 11 像素。东、东南抬腕在肘前，下挥展开，再回落。西向远手越过衣服前缘。保留 6 和 5.5 像素骨段取整及原三段时钟。 |
| 旧手掌只是前臂线段的末端。侧衣又只画到第 21 列，移臂后露出没有腰带的矩形底色，西向衣层还会遮住握点。 | [切片源](../qa/bone_art.cjs) 增加共用外轮廓的拳面、指节高光和腕部交叠，补侧衣、腰带和下摆后再染色。未改原图集。逐像素测试在实际合成帧检查掌心及四邻点。 |
| 原弓弦从双手的自由位移差连到固定箭尖，斜向箭尾偏轴。只在第 6 帧切到出射，下一帧就重新搭箭。 | 每向给定弓心和刚性肘位，沿瞄准线确定拉弦手。第 4–5 帧蓄力，第 6 帧松弦，第 7 帧箭尾离弓，第 8 帧空弦，回到待机再搭箭。前斜向弦与箭置于衣层前、手掌下，避免遮眼。 |
| 旧杖臂共用单一抬手角再向目标插值。盾轨始终覆盖左臂，同一位置易遮脸或挡住整只远手。 | 第 6 帧施法朝向等于角色朝向，特效在第 4–7 帧随原杖端。待机及出招分别用 hold、guard 副手，左手盾随镜像切换前后层。背向长发、近侧盾仍会遮住部分远手。 |

**自测范围**　[帧采集](../qa/bone_frames.gd) 逐一走试装间的逐帧按钮路径，男女 × 四种原型 × 三种步态 × 八向 × 23 帧，共 4416 帧。各行前 8 格为待机或走跑周期，第 9 格开始单次施法、拉弓或完整三连击，其余为回位。采集覆盖整套动作，数值检查另见 [静态切片](../qa/check-bone.cjs) 与 [运行时检查](../lab/verify.gd)。旧基线 441c652 复现 165 个掌心异常采样点及 84 帧箭杆偏轴或时序错误，R2 两项均为 0。掌心采样仅查单剑、魔杖四个朝向，箭杆合成检查只查东南、西南，八向另测弓弦键与箭杆图。它们不能代替视觉验收。

**复查方法**　打开 [人物试装间](../人物试装间.cmd)，按 1–4 选择原型，点底部原图切换朝向。按 Tab 慢放、空格暂停、句点逐帧，用滚轮放大。按 B 查看骨架和槽序，再关闭叠层检查手部像素。对照男女模板和镜像方向，保留修复前后的同帧截图与连续慢放。

**代码入口**　先查 [动作生成器](../qa/bake_bone.cjs) 的肩位、弯肘方向、握点与镜像，再查 [切片生成器](../qa/bone_art.cjs) 的 `arm` 和 `string`、[控制器](../lab/CharacterPaperDoll.gd) 的姿势与轨道选择。这些是排查入口。上一版的连通与骨长测试无法证明弯向、局部填色或箭的出射位置正确。新增 [连续慢放](../qa/bone_playback.gd) 检查出招、排队与回位顺序。

## 独立工程与复测

- 入口为 [lab/project.godot](../lab/project.godot)。Windows x64、PowerShell 7、Godot 4.8 标准版。准备插件后可 F5。不依赖玩家存档或主场景。源码只提交切片、文档和测试夹具，官方扩展由脚本下载到被忽略的 lab/addons，校验固定 SHA256，随导出包保留 MIT 许可。
- [控制器](../lab/CharacterPaperDoll.gd) 用 GDScript 管理时间。官方多轨可独立换装。原生 play 切换后仅推进 1 ms 曾得到混合握点 -10.945，故交互版按 8–12 FPS 选定常量姿势，关闭自动播放，手动 advance(1.0) 结束插件过渡。它不会推进游戏时间。三段计时保留 0.345、0.348、0.49 秒，只有视觉和连击队列。CLI 的完整示例片段按 10 FPS，供离线查图。
- [构建器](../qa/bake_bone.cjs) 从原 parts.png 拆分五向男女，根骨单次镜像，侧身切换肩位和遮挡。共用素体和握点，普通动作整臂，弓箭用同一像素轮廓分成肩、肘和掌片，弦是离散切片。披风、弓、杖、盾和演示剑只在 lab 中，正式冰蓝剑仍归原工坊。发色和衣装轨独立，forest Skin 覆盖袖色。服装下方的底色与被头发遮住的头部为补绘。
- 主副手按 1–4 选择单剑、左手持弓右手拉弦、魔杖、剑盾。分别可显隐，切换原型时重设手持物。点击八向缩略图转身，B 查看主手金色和副手绿色骨架以及当前从后到前的槽序。先按住方向与 Shift，再暂停并逐帧可看跑动；暂停时点击出招并逐帧检查遮挡。双吸附为默认，可切换仅变换吸附作对照。缩放 2–6 倍。
- 人物修复由 [PR #11](https://github.com/onsmic01/watermill-adventure/pull/11) 合并到 `4bdb23f`。后续 [溪光系列样稿](WEAPONS.md) 单独放在 art/creek，未进入 lab/props，R2 继续展示原四套动作和道具。不提前联调。
- 同握法新增装备放在 lab/props，文件名如 sword_amber_right.png。类别可用 sword、wand、bow、shield，ID 用小写字母数字，朝右、64×64、中心 (32,32) 必须有像素。重烘焙后可用 equip_part("main","amber") 调用。内置检查器枚举本次四种原型，扩展物品需补 UI 和用例。变更握法、弓梢尺寸或杖端位置要另配动作或定位点。
- 导出用 Godot 4.8 Windows x64 模板。新包为 build/BoneLab-R5/BoneLab.exe，与同目录 DLL 和许可一起分发。R4 及更早的目录保留。测试报告与 lab.png、inspect.png、single.png、transparent.png、eight-large.png、actions.gif 在 qa/local 下。负载数字取本机实测，绘制完成信号不包含鼠标硬件、显示扫描和系统输入排队。

- `-Capture` 另存 qa/local/review 下的 24 张原始帧表、4 张场景截图，gallery 内有男女八向图、轨迹 SVG、四种 ¼ 速 GIF。GIF 按原各段时长乘四并取整到百分之一秒，回位处留停顿，使用逐帧采集图。qa/local/playback 则是按实际经过时间播放的记录。与 `-Export` 联用还比较 EXE 和源码的八向图、连续动作和透明帧哈希。
- R5 的对照基线为 f72d503。用 git archive 将该提交的 lab 提取至单独目录，准备插件并导入。用新脚本绝对路径运行 `& $g --path <旧lab> --script (Resolve-Path qa/bone_frames.gd) -- before`，R4 应报 FRAME_TEST false，确认 WAND_TEST 的 changed_models 为 18。将旧工程同级的 qa/local/before 帧表复制到本工程 build/Review-R4-3af6b6f/review，再运行 `node qa/bone_gallery.cjs`。也可用两个参数分别指定新旧帧表目录。重建 R4 对 R3 的比较请使用 f72d503 的脚本。重建 R3 对 R2 的比较请使用 7b60277 的脚本。新切片随 .import 提交，重烘焙不会自动删除旧资源。

```powershell
pwsh -File qa/setup-bone.ps1
$g='./tools/Godot_v4.8-stable_win64_console.exe'
& $g --headless --path lab --import
& $g --path lab

# 仅重烘焙、CLI 验证与采集预览需要 Node 24 和 npm
npm install --prefix tools/ob --ignore-scripts --no-audit --no-fund openbone@0.4.20 pngjs@7.0.0 gifenc@1.0.3
node qa/bone_smoke.cjs
node tools/ob/node_modules/openbone/bin.js export lab/smoke.obone --format obonb --out lab
node qa/bake_bone.cjs
pwsh -File qa/check-bone.ps1 -Godot $g -Capture -Export
node tools/ob/node_modules/openbone/bin.js render lab/traveler.obone --animation attack_down --time 0.1 --scale 4 --out qa/local/slash.png
node tools/ob/node_modules/openbone/bin.js gif lab/traveler.obone --animation draw_left --fps 10 --scale 4 --out qa/local/bow.gif
```

## 已完成的基础与这次要解决的问题

- [原游戏基线 v0.8.5](https://github.com/onsmic01/watermill-adventure/tree/v0.8.5) 对应 c4e5805，Godot 4.8 标准版、GDScript、Windows x64。游戏玩法和长期规划以 [GAME](GAME.md) 为准。当前任务优先于装备总览。
- 负责人曾反复指出跑步、挥刀、施法时手脚分段、变粗或拉长。整人轮廓检查曾漏掉腕部内描边。即使数值通过也要放大检查合成图、移动时的时序与遮挡。当前方案尚未得到最终视觉验收。
- v0.8.5 挥刀仅持剑臂使用预绘，每击 12 格，共 180 格。其他肢体仍用原动作系统。冰蓝剑独立按握点绘制，三连击在每段 38% 时触发，时长 0.345、0.348、0.49 秒。保留旧模型、图集、动作、游戏入口和存档作对照。不要把动画帧率当作输入或伤害时钟。
- 上次主线基准通过 GUT 7/7、武器绘制 400 组、握剑 180 格、轮廓 5376 帧、背向 207 帧。旧版预热后的单次角色绘制约 0.46 ms，仅供本机对照，未测 OpenBone 或端到端延迟。
- 关键资料为[原稿](../references/turnaround.jpg)、[八向图](../game/assets/people/turnaround.png)、[旧分层](../game/assets/people/parts.png)、[挥刀图](../game/assets/people/swing.png)、[握点表](../game/config/swing_grips.json)。旧实现见 game/logic 下的 traveler.gd、traveler_art.gd、traveler_rig.gd、wardrobe.gd、equipped_art.gd、ice_blade.gd。武器继续依照[独立工坊分工](WEAPONS.md)开发。

## 已确认的设计

| 决定 | 具体执行 |
|---|---|
| 1A 原角色 | 沿用白色长发女性和棕色短发男性，保留脸、身材差别、服装配色、二头身比例、48×64 基准和脚底 (24,64)。允许补画被遮挡处。色块只作调试，必须展示原人物。 |
| 升级版 2C | 男女共用一套光头素体骨架规范。左右肩→上臂→前臂→手掌→握点独立。待机、走跑、普通挥击优先用整臂刚性切片切换弯曲姿势；拉弓等复杂动作允许分段刚性骨骼。整臂和分段互斥显示。关节重叠 1–2 px，内部避免闭合深描边。 |
| 3A 官方优先 | 先验官方插件、Skin 和多轨附件。若不能独立换装，报告实测限制与替代方案，再评估最小 C++ 扩展。尚未决定修改插件。 |
| 4A 独立验收 | 阶段 1–4 在隔离工程或独立场景完成，建议先用隔离工程测试全局设置。验收前不替换水车村角色、不改变主场景、战斗、镜头和存档。 |

### 硬性约束

- 仅普通 Region。禁止 Mesh、权重蒙皮、FFD、路径弯曲。全部骨骼缩放 (1,1)，shearX、shearY 为 0。仅根骨可用 scaleX = -1 镜像。禁止通过父节点间接拉伸或转动头身。
- 头、发型、躯干固定 0°，呼吸和颠簸仅 Y 轴 1–2 整像素。腿裤禁止旋转，用站立、迈左、迈右三切片或 1–2 px 刚性平移。手臂、武器、披风可刚性旋转和平移。用阶梯关键帧和 Draw Order 控制前后遮挡，视觉节奏 8–12 FPS。
- 五个实绘方向 down、down_left、left、up_left、up。右下、右、右上由对应左向根骨翻转一次。右手武器、左手盾必须校正主副手握点与层级。原八向保留作对照，镜像允许出现左右原图的细微差异。
- 原工程默认 Nearest，人物导入关闭 Mipmap，但 traveler.gd 主动设线性过滤、1.25 倍缩放和像素 Shader。新场景使用 Nearest、关闭 Mipmap 与线性过滤，文档 textureFilter 设 nearest，整数倍率。按要求将 rendering/2d/snap/ 下的 snap_2d_transforms_to_pixel 和 snap_2d_vertices_to_pixel 同时设 true。Godot [提示](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-rendering-2d-snap-snap-2d-transforms-to-pixel)双开可能影响平滑度，保留双开基线并另测单开作对照。

### 插槽与四种动作原型

基础槽按朝下默认顺序排列，朝向变化时再调整 Draw Order。

```text
slot_cape → slot_hair_back → slot_weapon_off → slot_legs
→ slot_torso → slot_outfit → slot_head → slot_face → slot_hair_front
→ slot_arm_back → slot_arm_front → slot_weapon_main
```

预留 slot_pants、slot_boots、slot_hat、slot_hair_accessory、slot_gloves、slot_effect。保留未来时装与装备分栏、眼睛显隐和可拆染料。切片按 `{分类}_{ID}_{朝向}.png` 命名，统一锚点，由扫描工具生成附件注册和文档，新增同握法装备无需重做动作。缺图、重复 ID 或锚点错误给出明确诊断。

| 原型 | 验收重点 |
|---|---|
| 单手剑 | 挥击、收势、移动连击、手掌盖住剑柄、背向武器位于头发后 |
| 弓箭 | 持弓手与拉弦手独立，预留弦控制点，弓弦用离散刚性姿势，禁止形变拉伸 |
| 魔杖 | 举杖、引导、释放，施法特效跟随杖端定位点 |
| 剑盾 | 一手挥剑一手格挡，镜像后盾牌与武器仍属于正确的手 |

四类均为动作验证范围。预留双手辅助握点、特效定位点，按握法复用动作。正式装备掉落、数值与新战斗逻辑留待后续。

## 选型时记录的官方接口

本次核查 [OpenBone v0.4.20](https://github.com/UXCentury/open-bone/releases/tag/v0.4.20)，MIT，官方 Godot 4.4+ GDExtension。下载包 openbone-godot-0.4.20.zip，SHA256 为 `cfed3b0e421f85288cc1d942cf568db68b4f8a2de2970677b1379092a6de545f`。仅适用于此文件。官方路径 res://addons/openbone/openbone.gdextension。原机已见 Node v24.22.3，未在 PATH 找到 npx 或 openbone。优先使用同版本 @openbone/mcp 或 openbone CLI，要求 Node ≥20。先核对实际环境和发行物，换版本需重查绑定。

[官方说明](https://github.com/UXCentury/open-bone/blob/v0.4.20/runtimes/cpp/engines/godot/addon/README.md) · [绑定源码](https://github.com/UXCentury/open-bone/blob/v0.4.20/runtimes/cpp/engines/godot/src/openbone_node.cpp) · [头文件](https://github.com/UXCentury/open-bone/blob/v0.4.20/runtimes/cpp/engines/godot/src/openbone_node.hpp) · [无窗口测试示例](https://github.com/UXCentury/open-bone/blob/v0.4.20/runtimes/cpp/engines/godot/demo/test_headless.gd) · [文件格式](https://github.com/UXCentury/open-bone/blob/v0.4.20/docs/format.md) · [CLI](https://github.com/UXCentury/open-bone/blob/v0.4.20/packages/cli/README.md) · [MCP](https://github.com/UXCentury/open-bone/blob/v0.4.20/packages/mcp/README.md)

| OpenBoneSprite 继承 Node2D | 已核对的 GDScript 接口 |
|---|---|
| 加载与播放 | `load(path) -> bool`、`is_loaded()`、`play(name, loop=true, track=0) -> bool`、`queue(name, loop=true, track=0, delay=0.0)`、`advance(delta)` |
| 状态机 | `use_state_machine(name)`、`set_input(name,value)`、`get_input(name)`、`fire(name)`、`get_active_state(layer=0)` |
| 皮肤与检查 | `set_skin(name)`、`get_skin()`、`get_skins()`、`get_animations()`、`get_state_machines()`、`get_bone_transform(bone)`、`get_draw_items()`、`get_bounds()`、`get_texture_sampling_filter(texture)` |
| 属性与信号 | document、animation、state_machine、skin、looping、playing、speed、scripts_enabled、handle_input，信号 animation_event、state_changed、audio_command |

**关键风险**　Godot 绑定没有公开 set_slot_attachment、set_attachment、replace_texture、set_bone_rotation、set_bone_scale。set_skin 切换单个皮肤。文档支持 slot.attachment、drawOrder.order、stepped 和骨骼 scaleX 关键帧。先试同一 Skin 内将基础动作、换发、换装、主副手分轨，仅写各自属性，腿部切片不要被下装轨道覆盖。play 会清除节点保存的状态机名称，不能假定与 use_state_machine 同时工作。实测换装中途是否打断攻击、改变其他槽、丢失镜像或重置状态。必要时以 GDScript 管理动作状态和多轨播放。避免枚举所有服装组合。手动 advance 时避免 playing 自动重复推进。

## 原验收清单

1. **环境与插件**　从最新 origin/main 开分支，建议 feat/openbone-smoke。检查本地插件和绑定，核验压缩包后在独立工程接入。用最小 Region 场景检查 ClassDB 注册、load、play、状态机输入、两条独立附件轨道、镜像、Draw Order、最近邻和 Windows 导出。导出包含 *.obone、*.obonb 及相对路径图片。记录版本、命令、退出码、失败案例与截图。
2. **原人物与动作**　先用色块查锚点，再拆原男女素材。两种发色、两种职业装配色、四类动作原型。五向 idle、walk、attack，测试跑步、施法与移动攻击衔接。用 CLI validate、render、gif 或 MCP 验证，交付原图对照、透明帧、八向放大图、GIF 和实际 Godot 截图。
3. **控制器**　挂载 CharacterPaperDoll.gd，提供 set_direction(dir: Vector2)、play_action(action_name: String)、equip_part(slot_type: String, item_id: String)。预留 unequip_part、set_part_visible、set_dye、set_body_type、get_grip_transform。这些是项目封装，不属于插件原生方法。
4. **交互与验收**　WASD 八向、左键攻击、换装 UI，支持男女、发色、服装、主副手及披风。提供暂停、逐帧、重置、整数倍率放大、骨骼与槽位检查。枚举测试资源的全部组合与八向动作，检查变换约束、握点、左右手、遮挡、关节与帧间跳变。展示统计及实机证据。测量首次加载、换装、帧耗时和响应，不沿用旧版耗时作新结果。

**停在独立场景验收。** 负责人验收后才另开主游戏联调分支。每项变更更新 [接力日志](HISTORY.md) 和相应进度，遵循 [工作流](WORKFLOW.md) 运行交接检查、完整回归及本次新增测试，提交 PR。保留旧版本，不提交本地工具、缓存、真实存档或试玩包。
