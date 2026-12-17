# 水车村开发交接

## 每次任务必读与必做

用中文与项目负责人沟通。先完整阅读[第一阶段规划](docs/PHASE1.md)、[任务与验收](docs/PHASE1_TASKS.md)、[目标与进度](docs/GAME.md)、[开发接力日志](docs/HISTORY.md) 末尾和 [分支与回退流程](docs/WORKFLOW.md)。每项任务从最新 origin/main 独立开分支。每次修改完成后必须在 docs/HISTORY.md 末尾追加一条，包含已做、未做、测试、风险与下一步。实现或需求变化同步更新 docs/GAME.md。文档修订、修复和回退也要记录。不要直接推送 main。合并前运行 qa/check-handoff.ps1 和 qa/check.ps1，核实最新提交通过测试后经 PR 合并。发布新版本保留旧标签与归档。

新克隆先按流程设置仓库级 pre-push 检查。阅读 README.md 和本次具体需求，检查 git status，保留已有改动。工程入口为 game/project.godot，使用 Godot 4.8 标准版和 GDScript。默认面向 Windows x64。

## 当前基线 v0.8.5

单机原型可运行。固定河谷地图、水车村、北林矿井、三座星碑、两种角色、八向外观、战斗、饰品、遗物、天赋、公会、沿路疾行和本地存档已经接通。阅读代码确认具体边界。尚无完整大陆、大城市或联机。以 PHASE1.md 区分长期方向和首版范围。

## 设计约束

- 主游戏所有地区、室内和过门共用 village.gd 的 world_clock，每帧只推进一次。天气可因地而异。建筑和水岸按实物限制通行，花草、晒布帘、树木和路牌等装饰不得设空气墙。新增区域检查跨午夜、存读档与走入花地。
- 同一维度的场景必须自然衔接，同维度仅在玩家主动选点并点击地图传送按钮时允许传送，受世界模式限制。禁止用瞬移、黑屏或淡出换图替代步行。检查双向通行的实机画面、人物脚底和相机世界坐标。磨坊和矿井门槛见 doorway.gd 与同名着色器。

- 各场景统一固定 2D 斜俯视，以 game/assets/environment/village.png 的屋面、立面与地面关系为参照。保持真实像素，各地区可有不同画风与色调。底图一律留空，不画入玩家、NPC、剪影或人物倒影。人物后续作为独立节点添加。保留水车村早期画风与角色比例。角色基础图格 48×64，脚底锚点 (24,64)。换装、发色、男女模板和八向站姿要兼容。移动、背身挥击、施法都需检查关节连接，勿拉长四肢。
- 保留资源、数值配置、逻辑三层。美术音频放 game/assets，数值改 game/config/stats.json 并检查 rules.gd，逻辑在 game/logic。不要用编辑器缓存取代源文件。新增资源应提交对应 .import，新增脚本保留 .uid。
- 以 PHASE1.md 为第一阶段设计依据。弱剧情、强系统、高自由度的开放世界 2D RPG，单机与好友共同生活并存。保留冒险、魔法武技、制作、交易、房契家园和种植经营。未经负责人确认，不得取消核心玩法、改变定位或擅自定名。保留原装备联动、无固定职业、无年龄寿命、无宝石镶嵌和固定视角。常规天赋上限五个，可由特殊天赋突破。
- 优先完成水车村与柳津之间的局部世界。完整大陆、三座大城、种族与遗迹留作长期方向。世界依次随机抽合法地点和当地身份，好友共享出身，个人能力各自生成，重连、读档和死亡不重抽。目标含房主最多八人，每人每世界绑定一个角色。现有跨阵营组队限制保留，PvP 与联网细节待确认。先做双人原型。
- 功能是否完成以代码和实测为准，分支成果单独注明。保留旧档、资源与历史版本，示例数值和建议不得直接作为正式配置。

## 修改入口

| 工作 | game/logic 下的入口 |
|---|---|
| 传送塔与自由传送 | 传送塔设在各地外围，避开房屋、店面和主要通道，检查塔身与落点四周。waytowers.gd 管理塔位、绘制和落点校验。village.gd 创建世界，atlas.gd 选点，journal.gd 保留 free_travel。旧档默认仅传送塔 |
| 世界地图与建筑 | atlas.gd 使用世界坐标投影，terrain.gd 和 liujin_road.gd 负责外景。改占地时核对 village.gd 门位、liujin_path.gd 与 journal.gd 旧档迁移 |
| 柳津驿道与城内通行 | village.gd、atlas.gd、liujin_trip.gd、liujin_path.gd、liujin_road.gd 与同名着色器、journal.gd。图形回归运行 qa/liujin_trip_check.gd |
| [烟雨柳津空景](docs/JIANGNAN.md) | ../jiangnan.tscn、../assets/environment/jiangnan_wide.png、jiangnan.gd、jiangnan_art.gd、jiangnan_climate.gd、jiangnan_wind.gd 与 jiangnan.gdshader |
| 输入、场景调度、HUD | village.gd、vitals.gd |
| 地图、碰撞、星碑、矿井 | terrain.gd、ground.gd、atlas.gd、beacons.gd、mine.gd |
| 冰蓝剑与武器工坊 | ice_blade.gd、equipped_art.gd、weapon_lab.gd，先读 [武器与模型分工](docs/WEAPONS.md) |
| 动作、绘制与外观 | traveler.gd、traveler_rig.gd、motion_curve.gd、traveler_art.gd、../assets/people/swing.png（由 qa/bake_swing.gd 生成）、wardrobe.gd |
| 战斗、怪物、特效 | battle.gd、creature.gd、flourishes.gd |
| 遗物、公会、天赋 | relics.gd、talents.gd |
| 存档 | journal.gd 的 collect、valid、load_latest 以及 village.gd 的 restart |
| 回归测试 | village.gd 的 verify、motion_review.gd |

## 提交前

1. 从最新主分支开任务分支。先复现问题或记录验收目标。尽量一次只处理一个可独立验收的功能。
2. 新存档字段使用旧档可接受的默认值，校验数据类型与边界。Godot 解析 JSON 数字后可能得到浮点数。至少覆盖新档、旧档和读档后的实际效果。不要对玩家的真实存档做测试。
3. 从根目录运行 `pwsh -File qa/check.ps1 -Godot <Godot控制台程序路径>`。回归参数见 README。检查退出码、错误和 WATERMILL_TEST true。UI、像素和动作改动还要在有显示的环境验收。改动角色时另跑 `& $g --headless --path game --script ../qa/pose_check.gd -- poses`，检查轮廓连通、SWING_TEST 持剑图集和 JOINT_TEST 动态四肢内部连通、手臂宽度、骨长和原地脚部锚点。
4. 提交前看 git diff 与 git status，避免提交工具、缓存、存档、私密信息和构建物。发布时同步 project.godot 和 export_presets.cfg 的版本及输出路径。旧版包留在本地。
5. 给出改动、操作方法、测试结果和未验证项。在 PR 中附上接力记录与测试证据。

## 武器与人物分支

负责人要求武器和人物模型分开开发。武器任务先在 game/weapon_lab.tscn 验收，暂不改人物图集、骨架、动作或 traveler_art.gd。新模型通过握点和角度接入，保留原有收剑、分层与镜像行为。qa/check.ps1 已包含 qa/weapon_check.gd，检查 WEAPON_TEST true 及主游戏回归。模型变动后再单独联调。

溪光系列为独立外观样稿，保存在 art/creek。用 qa/creek_art.cjs 和 qa/creek_check.gd 生成与复核，具体命令见 [武器记录](docs/WEAPONS.md)。不自动进入游戏或试装间。

## 人物专项约束

优先读 [OpenBone 纸娃娃交接](docs/OPENBONE.md)。独立试装间 R5 待负责人复验。施法期间魔杖使用完整图，结束后恢复原外观。后续新增武器在整个使用动作中保持各自的模型，只有未使用时允许切换透视图。朝南单剑与剑盾出招时固定全长，由人物自身左侧挥向右侧（画面右到左），待机保持 R3。阶段 1–4 已实现，独立工程 lab/project.godot，动作关键帧在 qa/bone_motion.cjs，层级和南向切片表由 qa/bake_bone.cjs 生成。执行 qa/check-bone.ps1 -Capture -Export，详见交接页。负责人验收后再联调主游戏。

## 第一阶段接力

按[任务表](docs/PHASE1_TASKS.md)先核对进度，再选择一项独立验收。A 阶段验证标识、存档、通用室内和双人同步。B 阶段复用饰品、遗物和晶潮靴扩展道具交易，不以人物试装间接入为前置条件。

## 成长规则测试
合并前在 Windows 上使用 README 中的 qa/check.ps1 -WithGut 同时跑单元与场景回归。遗物、天赋、配置和存档变化要同步补 qa/test_progress.gd。若新增依赖，更新 qa/check-progress.ps1 的隔离复制清单。不要把测试插件放进 game。
