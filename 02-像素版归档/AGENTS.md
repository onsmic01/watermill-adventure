> [!IMPORTANT]
> **开发方向公告（2026-12-17）｜像素版已停止开发，后续只开发新画风游戏。**
>
> 所有开发者和 AI 接手时，请先确认任务面向新画风游戏。不要继续为像素版新增功能、修复问题、扩展地图或发布更新。旧版的待办、交接提示词和像素美术规范仅供查阅，与本公告冲突时以本公告为准。
>
> **可以借用像素版素材。** 请按新画风需要选用或改绘，保留适用的许可与署名。若找不到新画风工程或无法确定目标分支，请先向项目负责人确认，不要默认在像素版上开工。

# 水车村开发交接

## 每次任务必读与必做

用中文与项目负责人沟通。先读 [目标与进度](docs/GAME.md)、[开发接力日志](docs/HISTORY.md) 末尾和 [分支与回退流程](docs/WORKFLOW.md)。每项任务从最新 origin/main 独立开分支。每次修改完成后必须在 docs/HISTORY.md 末尾追加一条，包含已做、未做、测试、风险与下一步。实现或需求变化同步更新 docs/GAME.md。文档修订、修复和回退也要记录。不要直接推送 main。合并前运行 qa/check-handoff.ps1 和 qa/check.ps1，核实最新提交通过测试后经 PR 合并。发布新版本保留旧标签与归档。

新克隆先按流程设置仓库级 pre-push 检查。阅读 README.md 和本次具体需求，检查 git status，保留已有改动。像素版归档工程入口为 game/project.godot，使用 Godot 4.8 标准版和 GDScript。默认面向 Windows x64。

## 像素版历史基线 v0.8.5

单机原型可运行。固定河谷地图、水车村、北林矿井、三座星碑、两种角色、八向外观、战斗、饰品、遗物、天赋、公会、沿路疾行和本地存档已经接通。阅读代码确认具体边界。尚无完整大陆、大城市或联机。技术选型.md 中的未来方案仅供参考。

## 像素版原设计约束（不适用于新画风）

- 主游戏所有地区、室内和过门共用 village.gd 的 world_clock，每帧只推进一次。天气可因地而异。建筑和水岸按实物限制通行，花草、晒布帘、树木和路牌等装饰不得设空气墙。新增区域检查跨午夜、存读档与走入花地。
- 同一维度的场景必须自然衔接，同维度仅在玩家主动选点并点击地图传送按钮时允许传送，受世界模式限制。禁止用瞬移、黑屏或淡出换图替代步行。检查双向通行的实机画面、人物脚底和相机世界坐标。磨坊和矿井门槛见 doorway.gd 与同名着色器。

- 柳津单块修改须保留邻边连续。跨边改动合看邻块再拆回，用 qa/check-jiangnan.ps1 -Capture 检查 qa/local/town/edges 中的接缝和相关四块交点。
- 各场景统一固定 2D 斜俯视，以 game/assets/environment/village.png 的屋面、立面与地面关系为参照。保持真实像素，各地区可有不同画风与色调。底图一律留空，不画入玩家、NPC、剪影或人物倒影。人物后续作为独立节点添加。保留水车村早期画风与角色比例。角色基础图格 48×64，脚底锚点 (24,64)。换装、发色、男女模板和八向站姿要兼容。移动、背身挥击、施法都需检查关节连接，勿拉长四肢。
- 保留资源、数值配置、逻辑三层。美术音频放 game/assets，数值改 game/config/stats.json 并检查 rules.gd，逻辑在 game/logic。不要用编辑器缓存取代源文件。新增资源应提交对应 .import，新增脚本保留 .uid。
- 游戏以冒险、装备特效和搭配为主，职业由玩法组合形成。无年龄寿命、宝石镶嵌或旋转视角。常规天赋上限五个，可由特殊天赋突破。
- 长期方向是固定大陆、三座大城、魔法与上古遗迹，正反阵营和出生身份可选择或随机。计划最多八人同世界，每人一个绑定角色，支持后加入、可调 PvP、禁止跨阵营组队。剧情从简。家园仍待定。不要把这些规划写成已完成功能。

## 修改入口

| 工作 | game/logic 下的入口 |
|---|---|
| 传送塔与自由传送 | 传送塔设在各地外围，避开房屋、店面和主要通道，检查塔身与落点四周。waytowers.gd 管理塔位、绘制和落点校验。village.gd 创建世界，atlas.gd 选点，journal.gd 保留 free_travel。旧档默认仅传送塔 |
| 世界地图与建筑 | atlas.gd 使用世界坐标投影，terrain.gd 和 liujin_road.gd 负责外景。改占地时核对 village.gd 门位、liujin_path.gd 与 journal.gd 旧档迁移 |
| 郊野路网、景物、夜灯与地图 | hamlets.gd 管理预置聚落与墙体。hinterland.gd、country_art.gd、country_lights.gd、country_map.gd。见[世界试玩 13](docs/COUNTRYSIDE.md)，验证用 qa/country_check.gd、qa/country_reach.gd 和 qa/country_soak.gd |
| 柳津驿道与城内通行 | village.gd、atlas.gd、liujin_trip.gd、liujin_path.gd、liujin_road.gd 与同名着色器、journal.gd。图形回归运行 qa/liujin_trip_check.gd |
| [烟雨柳津空景](docs/JIANGNAN.md) | ../jiangnan.tscn、../assets/environment/liujin/ 下 A01–C05 的同名 PNG 与 tres、jiangnan_grid.gd、jiangnan_block.gd、jiangnan.gd、jiangnan_art.gd、jiangnan_climate.gd、jiangnan_wind.gd 与 jiangnan.gdshader |
| 输入、场景调度、HUD | village.gd、vitals.gd、minimap.gd（右上角静态底图与动态定位） |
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

## 已停止的像素版任务

优先读 [OpenBone 纸娃娃交接](docs/OPENBONE.md)。独立试装间 R5 待负责人复验。施法期间魔杖使用完整图，结束后恢复原外观。后续新增武器在整个使用动作中保持各自的模型，只有未使用时允许切换透视图。朝南单剑与剑盾出招时固定全长，由人物自身左侧挥向右侧（画面右到左），待机保持 R3。阶段 1–4 已实现，独立工程 lab/project.godot，动作关键帧在 qa/bone_motion.cjs，层级和南向切片表由 qa/bake_bone.cjs 生成。执行 qa/check-bone.ps1 -Capture -Export，详见交接页。负责人验收后再联调主游戏。

## 像素版旧提案（已停止）

若用户没有指定优先级，可提议先完成基础装备背包。现有饰品位、遗物位和晶潮靴分别在不同模块。建议先统一显示已拥有物品和穿戴状态，再做可替换武器与时装显示。保留现有快捷键与旧存档，不要重复发放奖励。此项尚未立项。

## 成长规则测试
合并前在 Windows 上使用 README 中的 qa/check.ps1 -WithGut 同时跑单元与场景回归。遗物、天赋、配置和存档变化要同步补 qa/test_progress.gd。若新增依赖，更新 qa/check-progress.ps1 的隔离复制清单。不要把测试插件放进 game。
