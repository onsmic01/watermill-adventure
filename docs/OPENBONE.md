# 水车村 · OpenBone 人物系统交接

**阶段 1–4 已在独立工程实现，首轮试玩发现动作问题，待修复后复验。** 请先运行 [人物试装间](../人物试装间.cmd)，阅读 [接力日志](HISTORY.md) 末尾。主游戏仍用 v0.8.5。验收前不要联调。下文保留原方案、风险和验收清单。

[实机界面](preview/lab.png) · [骨骼与槽位](preview/inspect.png) · [四类动作八向图](preview/eight-large.png)

## 2026-12-16 首轮试玩反馈

**验收未通过，以下问题均待修复。** 反馈对应 [PR #9](https://github.com/onsmic01/watermill-adventure/pull/9) 的独立试装间，试玩包提交 `926cfbc`。本轮记录来自负责人试玩，尚未定位具体出错帧或代码根因。下次先修独立场景，保留原 48×64 男女造型、脚锚和升级版 2C。等负责人复验通过后再接入主游戏。

| 状态 | 武器与朝向 | 试玩发现与复验标准 |
|---|---|---|
| 待修 | 四类武器共性 | 手臂的弯曲方向应跟随挥动方向。以从上往下挥为例，当前弯向反了，应反过来。逐帧对照肩、肘、手和武器轨迹，分别检查起手、挥出与回收，换向后也要自然。 |
| 待修 | 单手剑 · 南 ↓ | 双臂向两侧张开。正面站立时应自然垂下，检查出招前和收势后的姿态。 |
| 待修 | 单手剑 · 东南 ↘、东 → | 手臂向身后弯。手应朝角色面向的前方弯曲。两个方向都要单独复查。 |
| 待修 | 单手剑 · 东 →、西 ← | 抬手时手部出现空白。用匹配原画的像素补全缺口，放大检查抬手全程，确认手掌、手腕和握柄处连续。 |
| 待修 | 弓箭 · 东南 ↘、西南 ↙ | 箭没有从弓中射出。对照拉满、松弦和离弦后的连续帧，确认箭杆穿过弓中央，箭从该处沿瞄准方向离开。负责人认为弓箭其他部分问题不大。 |
| 待逐项复核 | 魔杖、剑盾 | 负责人反馈与单手剑类似。按上列南、东南、东、西逐项对照，修复复现的问题。具体动作帧和朝向尚未逐一确认。 |

**复查方法**　打开 [人物试装间](../人物试装间.cmd)，按 1–4 选择原型，点底部原图切换朝向。按 Tab 慢放、空格暂停、句点逐帧，用滚轮放大。按 B 查看骨架和槽序，再关闭叠层检查手部像素。对照男女模板和镜像方向，保留修复前后的同帧截图与连续慢放。

**代码入口**　先查 [动作生成器](../qa/bake_bone.cjs) 的肩位、弯肘方向、握点与镜像，再查 [切片生成器](../qa/bone_art.cjs) 的 `arm` 和 `string`、[控制器](../lab/CharacterPaperDoll.gd) 的姿势与轨道选择。这些是排查入口。上一版的连通与骨长测试无法证明弯向、局部填色或箭的出射位置正确。修复时补对应回归，更新本表并追加接力记录。

## 独立工程与复测

- 入口为 [lab/project.godot](../lab/project.godot)。Windows x64、PowerShell 7、Godot 4.8 标准版。准备插件后可 F5。不依赖玩家存档或主场景。源码只提交切片、文档和测试夹具，官方扩展由脚本下载到被忽略的 lab/addons，校验固定 SHA256，随导出包保留 MIT 许可。
- [控制器](../lab/CharacterPaperDoll.gd) 用 GDScript 管理时间。官方多轨可独立换装。原生 play 切换后仅推进 1 ms 曾得到混合握点 -10.945，故交互版按 8–12 FPS 选定常量姿势，关闭自动播放，手动 advance(1.0) 结束插件过渡。它不会推进游戏时间。三段计时保留 0.345、0.348、0.49 秒，只有视觉和连击队列。CLI 的完整示例片段按 10 FPS，供离线查图。
- [构建器](../qa/bake_bone.cjs) 从原 parts.png 拆分五向男女，根骨单次镜像，侧身切换肩位和遮挡。共用素体和握点，普通动作整臂，弓箭用同一像素轮廓分成肩、肘和掌片，弦是离散切片。披风、弓、杖、盾和演示剑只在 lab 中，正式冰蓝剑仍归原工坊。发色和衣装轨独立，forest Skin 覆盖袖色。服装下方的底色与被头发遮住的头部为补绘。
- 主副手按 1–4 选择单剑、左手持弓右手拉弦、魔杖、剑盾。分别可显隐，切换原型时重设手持物。点击八向缩略图转身，B 查看主手金色和副手绿色骨架以及当前从后到前的槽序。先按住方向与 Shift，再暂停并逐帧可看跑动；暂停时点击出招并逐帧检查遮挡。双吸附为默认，可切换仅变换吸附作对照。缩放 2–6 倍。
- 同握法新增装备放在 lab/props，文件名如 sword_amber_right.png。类别可用 sword、wand、bow、shield，ID 用小写字母数字，朝右、64×64、中心 (32,32) 必须有像素。重烘焙后可用 equip_part("main","amber") 调用。内置检查器枚举本次四种原型，扩展物品需补 UI 和用例。变更握法、弓梢尺寸或杖端位置要另配动作或定位点。
- 导出用 Godot 4.8 Windows 模板。测试报告与 lab.png、inspect.png、single.png、transparent.png、eight-large.png、actions.gif 在 qa/local 下。负载数字取本机实测，绘制完成信号不包含鼠标硬件、显示扫描和系统输入排队。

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
