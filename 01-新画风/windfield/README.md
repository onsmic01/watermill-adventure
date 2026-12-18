# 风吹原 · 小镇与天气独立试玩

**归档时间 2026-12-18 17:26:54 +08:00（北京时间）** · 基线 06c2385 · Godot 4.8 标准版

[制作标准与交接清单](STATUS.md) · [启动与按键](play/README.md) · [9 秒天气实机动图，含闪光](play/weather.webp)

![河湾降雨](play/rain.png)

## 最新工程

从仓库根目录进入 01-新画风/windfield/play。用 Godot 4.8 导入 game/project.godot 或运行 Play.cmd。启动脚本查找 01-新画风/tools/Godot_v4.8-stable_win64.exe 或 PATH 中的 godot.exe。无需 OpenBone。管理模式运行 Admin.cmd 后按 F8，可以指定传送地点、时分与天气。不要把本地管理入口当成账号鉴权。

| 时段和天气 | 实机记录 |
| --- | --- |
| 同机位日照 | [07 时](play/morning.png) · [正午](play/clear.png) · [17 时](play/afternoon.png) |
| 雾与夜雨 | [薄雾](play/mist.png) · [大雾](play/fog.png) · [夜间雷雨](play/storm_night.png) |
| 地面反馈 | [广场积水](play/wet_town.png) · [雨后](play/after_rain.png) |
| 工具 | [管理面板](play/weather_panel.png) |

## 规划、样件和阶段版本

- [小镇规划 A](planning/规划说明.md) 包含 [分布图](planning/Town.png)、SVG、离线 HTML、CSV 和生成脚本。广场扩建前的建议坐标需复核。
- [建筑尺寸校准](scale/Kit/README.md) 包含 [比例图](scale/Kit/Scale.png)、五件 GLB 和测量脚本。
- [公会试样](guild/) 保留 A 至 D 外观探索、[E 版画面与投影](guild/E/README.md)、[F 版石台](guild/F/README.md)。分别导入样件自己的 project.godot。正式镇区尚未摆放公会。
- [历史文件索引](stages/index.csv) 记录 18 个阶段版本，包含三期地基和铺装生成脚本、历次地图、时间、管理面板和旧天气版。只保存一次内容相同的文件。历史版按键、截图及说明仅反映当时状态。

在本目录用 PowerShell 7 执行下列命令。还原目标必须是新目录，脚本逐文件验证 SHA-256。GitHub 网页仅浏览单个文件时无法直接还原。

~~~powershell
./Restore-Stage.ps1
./Restore-Stage.ps1 -Stage TownGround03 -Destination ../../../../TownGround03-preview
~~~

历史文件以本次提交为基准。后续修改工程后如需还原，请在此归档提交的干净副本执行。参考项目和本次实测范围见 [交接清单](STATUS.md)。

