# 水车村 · 跨电脑交接

> **女性角色比例**　后续所有女性人物统一以[提灯法师三视图](characters/README.md)为准，约 6.1 头身。服装与装备按角色独立设计。

> **2026-12-17 画风更新**　新场景与改造采用[《风吹原》Daylight 自然光高草版 2.5D 手绘风格与实机例图](windfield/README.md)。**先做基础地形。收到负责人方案后，再按方案放置树木、石头等物件。** 不自行散布，不烘焙进底图。 旧版像素画和布景记录仅供回溯。

当前分支 fix/liujin-continuity 的[世界试玩 11](COUNTRYSIDE.md) 包含主游戏郊野与柳津空景 08，尚待验收。继续该任务前先核对最新分支和日志。

## 场景开发交接提示词

> 请用中文接手 https://github.com/onsmic01/watermill-adventure ，从最新 origin/main 新开任务分支，保留本地改动。女性人物比例以 docs/characters/README.md 为准。先读 docs/windfield/README.md，按《风吹原》Daylight 自然光高草版 2.5D 手绘风格先做基础地形，树木和石头等物件按负责人方案放置。再读 AGENTS.md、README.md、docs/SCENE_LOG.md 和仓库交接规范。用 Godot 4.8 实走水车村到烟雨柳津，重点复查银杏寺两端、村北河道和南街五处石阶。保留十五块独立画布、连续步行与旧档兼容。按我的最新要求继续，完成后跑回归，追加场景日志和 HISTORY.md。

[场景开发日志](SCENE_LOG.md) · [试走路线](COUNTRYSIDE.md)

## 通用项目交接提示词

> 用中文接手《水车村·异世界冒险》。克隆或同步 https://github.com/onsmic01/watermill-adventure ，保留本地修改，从最新 origin/main 开分支。女性人物比例以 docs/characters/README.md 为准。先读 docs/windfield/README.md，按《风吹原》Daylight 自然光高草版 2.5D 手绘风格先做基础地形，树木和石头等物件按负责人方案放置。再读 AGENTS.md、README.md 和 docs 下的 HANDOFF、GAME、HISTORY、WORKFLOW、JIANGNAN、OPENBONE、WEAPONS。用 Godot 4.8 标准版打开 game/project.godot，选 game/jiangnan.tscn 按 F6，实看昼夜和天气，再按我的最新要求继续。同一维度的场景必须自然衔接，同维度仅在玩家主动选点并点击地图传送按钮时允许传送，受世界模式限制。共用世界时间，允许各地天气不同，花草和晒布帘等装饰不阻挡。场景固定斜俯视，底图无人。柳津保留横河、连排街屋和垂柳。暂不加 NPC，人物试装间待我验收，不接主游戏。每次修改追加交接日志，实机自查并跑回归，核对最新提交后经 PR 合并。

## 完成情况

| 模块 | 可运行内容 | 边界 |
|---|---|---|
| [主游戏 v0.8.5](https://github.com/onsmic01/watermill-adventure/tree/v0.8.5) | 水车村、河谷、矿井、任务、战斗、装备和存读档，打开 game 工程后按 F5 | 双击世界传送.cmd 创建世界，选择仅传送塔或自由传送。Tab 选点后点传送，地图保留缩放和拖动。七塔移至外围，河谷与驿道建筑宽高为最初的 1.5 倍，柳津维持原比例 |
| [东北驿道](JIANGNAN.md) | 主游戏 L 或 Tab 右下入口，[世界试玩 11](COUNTRYSIDE.md) 已贯通村北、村东、柳津西口与南街，花甸、染坊可自由走动。存读档保留全图时间。磨坊和矿井跟随过门，星碑改为疾行 | 驿道与柳津供观景，沿用主游戏旅人，无 NPC 或战斗 |
| [烟雨柳津 08](JIANGNAN.md) · [首版 PR #16](https://github.com/onsmic01/watermill-adventure/pull/16) | 晴天日照、树影与云隙光，8360×2823，十五块独立画布，G 广场、R 全景、F 老街。空景、昼夜、晴阴雨雾、灯影、波纹和环境音。N 切时辰，T 切天气，空格恢复自动，H 隐藏界面 | F6 空景无人，主游戏复用其底图与环境层 |
| [独立试装间 R5](OPENBONE.md) · [PR #15](https://github.com/onsmic01/watermill-adventure/pull/15) | 48×64 男女、八向动作、四套原型与换装。R2 至 R5 依次处理弯肘与握点、斜向遮挡、南向挥剑和施法 | 等待负责人复验，保留升级版 2C 和脚底锚点 (24,64) |
| [溪光样稿](WEAPONS.md) · [PR #12](https://github.com/onsmic01/watermill-adventure/pull/12) | 四组 PNG、SVG 和独立检查图 | 仍是美术候选，未装备给人物 |

## 换电脑

- **只试玩**　使用有仓库访问权的账号打开 [GitHub 交接包](https://github.com/onsmic01/watermill-adventure/releases/tag/handoff-567ef14)。历史附件含柳津 01，日照版请用最新源码或本地 build/Liujin-03。Windows x64 下按需下载并完整解压。运行 Liujin.exe、Watermill.exe 或 BoneLab.exe，试装间须保留同目录 DLL 和许可。R2 仅作历史对照。按 [SHA-256 清单](handoff-567ef14.sha256) 核对文件，电脑间不传玩家存档。
- **继续开发**　可在任意有写权限的目录运行下列命令。已有仓库则跳过前两行，先检查本地工作区与远端地址。交接标签固定在 `567ef14`，开发始终从最新主线开始。若只需离线浏览，选 GitHub 的 Source code (zip) 并按 UTF-8 解压，避免旧版 tar 误读中文文件名。新克隆按 [分支流程](WORKFLOW.md) 检查仓库钩子。

```sh
git clone https://github.com/onsmic01/watermill-adventure.git
cd watermill-adventure
git status -sb
git remote -v
git fetch origin --tags
git log -1 --oneline origin/main
```

安装 Godot 4.8 标准版。仅运行主游戏或柳津无需 OpenBone。人物工程另用 `lab/project.godot`，先按 [OpenBone 安装步骤](OPENBONE.md) 准备 0.4.20 插件。自动化脚本使用 PowerShell 7，导出需要对应的 Windows 模板。项目不依赖原机盘符。

在 Windows 仓库根目录运行以下检查。若控制台引擎不在 tools 下，按实际位置修改第一行。

```powershell
$g = './tools/Godot_v4.8-stable_win64_console.exe'
pwsh -File qa/check-jiangnan.ps1 -Godot $g -Capture
pwsh -File qa/check.ps1 -WithGut -Godot $g
```

任务改动后运行 `pwsh -File qa/check-handoff.ps1` 核对暂存区，提交后用 `-Revision HEAD` 再核对。人物修改另跑 `qa/check-bone.ps1` 并实看慢放和逐帧。保留各独立入口，未经明确验收不得把 OpenBone 接入主游戏。
