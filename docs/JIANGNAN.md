# 烟雨柳津 · 东北驿道与空景预览 08

> **2026-12-17 画风更新**　新场景与改造采用[《风吹原》Daylight 自然光高草版 2.5D 手绘风格与实机例图](windfield/README.md)。**先做基础地形。收到负责人方案后，再按方案放置树木、石头等物件。** 不自行散布，不烘焙进底图。 旧版像素画和布景记录仅供回溯。

## 主游戏驿道 11 · 全图步行

[地图、取景与验证](COUNTRYSIDE.md)。保留西口主路，南街每块中央增设一道下行石阶，接入湖区。主游戏西墙外用自然林带覆盖原重复纹理，独立空景不绘制外围。旧版交接和复查顺序留在下方。

## 第八版 · 银杏寺两端与桥头

以 b3fce7e 为基线。以下图片左旧右新，原尺寸复查。A02–A03 玉兰树下的水沟收进石拱，A03–A04 用斜砌驳岸连接书院墙脚，寺前台阶落到石板。A01–B01、A02–B02 两处巷口补阶，A05–B05 覆盖模糊屋瓦。B03–B05 广场两侧修岸墙，B 排到 C 排补两处桥头与巷口，C04–C05 竹枝越过窑墙。保留旧通行与灯位，独立空景包 build/Liujin-08。

[负责人标注的两处](preview/jiangnan/drains11.png) · [街巷和桥头](preview/jiangnan/streets11.png) · [台阶与花池](preview/jiangnan/quay11.png) · [八处交点](preview/jiangnan/corners11.png)

## 第七版交接记录

**负责人看过第 10 版后仍觉得衔接不自然，尚未验收。** 本轮目标是让玩家沿街移动时看不出画布边界。先复现，再针对具体断点动手。负责人没有指定某一条缝，下表是建议复查顺序。

- **起点**　取 GitHub 分支 `fix/liujin-continuity` 的最新提交，确认包含美术基线 `9b29bcc`（主游戏 10、空景 07）。交接时 main 还在 `02e75f2`，缺少十五块版本。若已合入主线，从包含上述改动的最新主线继续。
- **现状**　两轮修补已经处理树冠、屋面、倒影、河沿和南街铺地。先看[局部对比，左旧右新](preview/jiangnan/compare10.png)和[当前全景](preview/jiangnan/continuity-wide.png)。全景缩小后容易掩盖断点，须看原尺寸。
- **保留**　一块画布叫一个像素块。保持 5×3 独立可改，B04 是无荷花图案的木广场，A04 保留简洁假山庭院，南街保留茶亭和晒坯场的空地。保持桥位、通行、脚步声、灯光和遮挡一致。底图不画人物。

| 优先复查 | 观察重点 |
| --- | --- |
| A03–A04、A04–A05 及下方 B 排交点 | 水沟与街面收口、院墙透视、树冠与屋瓦清晰度 |
| B03–B04–B05，过桥到 C04 | 木框与石路高差、桥头、岸线、船和水面倒影是否连续 |
| C02–C05 和对应北侧河沿 | 石缝走向、砖块尺寸、反光明暗、重复花坛及裁切痕迹 |
| 西侧 A01–A03、B01–B03 | 跨块树冠、屋檐和店面有无重复或突变 |

**操作和验收**　按下文的坐标合看邻块，连同上次补画的外沿一起检查。若接缝只在缩放或天气变化时出现，先排查绘制和着色器。用 Godot 4.8 打开 game/jiangnan.tscn 按 F6 直接看源码效果，避免启动旧包。运行下方截图检查，逐张看 22 条公共边和 8 个四块交点，主游戏双向走过修改处，复核昼夜与缩放。上轮 199 项空景检查及主游戏十景通过，仍需人工判断。交付时附块号、同位置前后图、测试结果及残留问题，按 [AGENTS.md](../AGENTS.md) 追加开发日志。

## 柳津十五块

以左上角为原点，每个像素块占 1672×941 世界像素。保留西北六块，右侧增两列，南面补一排。每块按 1672×941 原尺寸加载。全图 8360×2823。

| 从西往东 | 一 | 二 | 三 | 四 | 五 |
| --- | --- | --- | --- | --- | --- |
| 北 | 荷园 | 染坊 | 银杏寺 | 假山书院 | 桂园 |
| 中 | 桥市 | 旧街 | 戏台瓷埠 | 柳津广场 | 茶市 |
| 南 | 绸市 | 会馆茶亭 | 药铺 | 晒坯场 | 竹院琴坊 |

![柳津十五块](preview/jiangnan/continuity-wide.png)

[第六版全景](preview/jiangnan/joins-wide.png) · [树冠、茶市与南街局部对照，左旧右新](preview/jiangnan/compare10.png)

主游戏沿北岸东行到戏台以东，广场正中可自由走动。广场南桥和桥市石桥均可过河。南岸五条巷道连通南街。商铺只开放外景。空景按 G 定位柳津广场，F 返回旧街，R 查看全景。

![柳津广场](preview/jiangnan/deck-bridge.png)


[修改前全景](preview/jiangnan/blocks-wide.png) · [原木地板](preview/jiangnan/timber.png) · [书院西墙](preview/jiangnan/west-wall.png) · [瓷铺与晒坯场](preview/jiangnan/kiln-edge.png)

## 单独修改一个像素块

局部重画时保留相邻边缘。需要改到边缘时，把左右或上下两块放在同一坐标系中跨缝补绘，再从原位置拆回。检查墙线和屋脊的延续、树冠轮廓、路缘高差、船体和水面反光。交点同时看四块。检查范围需包含补绘区域的外沿，尤其注意距边界数百像素处的清晰度差异。沿颜色相近的瓦缝、石缝和枝叶轮廓选取拼合路径，避免整片矩形覆盖。运行 qa/check-jiangnan.ps1 -Capture 后，qa/local/town/edges 生成 22 张以接缝居中的对照图，如 C03-C04.png。测试检查文件写入和数量，视觉连贯性需要看图确认。

编号从北到南为 A、B、C，从西到东为 01 至 05。以 B04 为例，修改 [B04.png](../game/assets/environment/liujin/B04.png) 即可更换底图。尺寸保持 1672×941，四边和邻块的路面、岸线、灯顶要对齐。保留同名 .import 及资源 UID。

[B04.tres](../game/assets/environment/liujin/B04.tres) 中的坐标以本块左上角为零点。title 为名称，buildings 为不可走的矩形，lamps、windows、trees 和 eaves 为灯、窗、树影和檐影。deck 为木地板范围，bridge 为跨河可走的横坐标区间。A01 的 pond、walkways 表示水池和通道。A04 的 foreground 让人物走到月门后方时被遮挡。

jiangnan_grid.gd 按行登记 15 个独立资源，主游戏、空景、世界地图、落点校验和存档共用同一坐标。全城仍一起预载。河流水位、船只避让、反光和雨雾由全图共用，若移动河岸或桥梁还要校对 jiangnan.gdshader、jiangnan_wind.gd 和 jiangnan_art.gd。原五张合图保留供历史对照，无需同步重绘。

[对比旧版](preview/jiangnan/plaza-wide.png) · [假山书院](../game/assets/environment/liujin/A04.png) · [茶亭院落](../game/assets/environment/liujin/C02.png) · [晒坯场](../game/assets/environment/liujin/C04.png)

## 主游戏驿道 10 记录 · 世界地图与自由探索

运行根目录的 [柳津驿道.cmd](../柳津驿道.cmd) 或在主游戏按 L，亦可在 Tab 右下选前往烟雨柳津。自动步行到北林岔路牌 (1668,-364)，在同一世界中沿路跑向东北。按中心线弧长计算，5016 × 3 = 15048 世界像素，不含村桥至路牌的距离。以现有跑速约 58 秒。柳津底图左上角由驿道终点减去西口局部坐标 (0,1412) 得出，路面和街巷同时绘制，人物与镜头连续移动。

按 Tab 打开地图，滚轮缩放，按住左键拖动。「全图」查看全部地区，「定位」回到玩家。沿途可选传送塔或在自由模式中选择可站立地面，点击传送后停止赶路。普通关闭地图会继续赶路。双击世界传送.cmd 可选择创建模式，柳津驿道.cmd 直接以仅传送塔模式出发。松林木屋和紫藤亭宽高均为最初的 1.5 倍，柳津西口牌楼保持原比例。

![北林路口地图](preview/atlas/outer/trail-map.png)

西塔移到牌楼外的草地，塔前按 L 可沿路入镇。戏台塔位于东侧北街，旅人落在塔前侧。

![柳津西塔](preview/atlas/outer/tower-5.png)

主游戏在水车村、磨坊、矿井、北林、驿道和柳津共用一个时钟。新游戏从 10:00 起步，每秒经过游戏内 6 分钟。N 调时完成后继续自动流逝，天气可分别变化。下方两张实机图固定在同一时刻以便对照。

![00:12 的花甸](preview/jiangnan/flowers.png)
![00:12 的柳津](preview/jiangnan/night-town.png)
![穿过染坊晒布架](preview/jiangnan/cloth.png)

![驿道 02 柳津西口连续步入街区，64 帧实机循环](preview/jiangnan/west.gif)

下图保留驿道 01 沿途景观供对照。

![从北林到柳津的十处实机画面，按行从左向右](preview/jiangnan/route.png)

- 驿道上 L 自动前进或停下，H 自动返程或停下，WASD 接管，Shift 跑，滚轮缩放。从北林路牌向东走入驿道，从柳津西口向西走出城。西口附近按 H 自动返程。沿河北街往东可到戏台，石桥通南岸，桥北和老街两条巷道通北街。
- N 切时辰、T 切天气、空格恢复自动、Esc 菜单。沿路停用战斗与背包面板。可走入驿道两侧花地和染坊晒布区，水岸、建筑占地和地图边缘仍限制通行。离开主路后如被水塘或房屋挡住，先手动绕开再疾行。底图无人，主游戏单独绘制原角色，OpenBone 仍未接入。
- F5 保存，F9 连按两次读取。journal.gd 仅在出行时写入可选 liujin 数组（是否在城内、局部横坐标、纵坐标），旧坐标保留北林路牌。旧档无此字段时走原逻辑。读档时将局部坐标转换为世界坐标，恢复落点。可选 hour 字段存世界时刻，缺少时根据 time 从上午十点推算。不恢复自动赶路或柳津天气进度。
- liujin_path.gd 负责线路与落点校验。liujin_road.gd 及着色器沿路心高度与里程布景。liujin_trip.gd 管理通行、旅行输入、镜头和气候。实机复核使用 `& $g --path game --script ../qa/liujin_trip_check.gd -- --capture`，截图在 qa/local/road。追加 --sequence 录制西口序列，再用 node qa/liujin_west.cjs 生成动图（依赖 tools/ob 下的 pngjs 和 gifenc）。check.ps1 包含无窗口往返和隔离存档检查。

## 独立空景

入口为 `game/jiangnan.tscn`。用 Godot 4.8 标准版导入 game，打开此场景并按 F6。F5 仍启动水车村。Windows 独立包可直接打开 Liujin.exe。未发布主游戏新版本。

![上午十点](preview/jiangnan/morning.png)

![阴天全景](preview/jiangnan/wide.png)
![入夜全景](preview/jiangnan/night.png)

沿河从西向东依次是桥市、旧街和戏台瓷埠。石桥北巷和旧街灯巷通往北街，沿街可看荷园、染坊和银杏寺。默认从旧街开始。

## 看景

| 操作 | 效果 |
|---|---|
| 滚轮、按住左键拖动或 WASD | 以光标为中心缩放，随时平移，保持相同俯角 |
| R | 回到全景，宽屏地图在 16:9 窗口上下留边 |
| F | 回到旧街和初始比例 |
| N | 逐次切换至黄昏、夜晚、黎明、白天，固定时辰 |
| T | 依次切换阴、雨、雾、晴，固定天气 |
| 空格 | 恢复两项自动变化 |
| M、H、Esc | 静音或恢复、显隐界面、退出 |

默认从晴天上午十点开始。按一次 T 等约两秒对照阴天，再按三次回到晴天。预览暂定 240 秒走完一天，天气每 48 秒换一种，平滑过渡。两项可分别锁定。计时与存档、系统时钟无关。

| 清晨薄雾 | 午后降雨 | 入夜掌灯 |
|---|---|---|
| ![雾](preview/jiangnan/mist.png) | ![雨](preview/jiangnan/rain.png) | ![夜](preview/jiangnan/lanterns.png) |

## 日照与开源来源

- 参考 [PixelLight 的 light.gdshader](https://github.com/SalvaPixel/PixelLight/blob/c67f7b470c1cf93999b85c16387b3ca801d4c10e/shaders/light.gdshader)，移植 4×4 Bayer 抖动和分级亮度。以底图像素为坐标，保留原图色彩。
- 参考 [godot-3d-pixel-art 的云影](https://github.com/Robert-K/godot-3d-pixel-art/blob/7dd89cff5e120334c481d5d2861d7fe10177fc1d/shaders/cloud_shadows.gdshaderinc)及[光束](https://github.com/Robert-K/godot-3d-pixel-art/blob/7dd89cff5e120334c481d5d2861d7fe10177fc1d/godrays/godray.gdshader)，将方向光投影、云层滚动和衰减改为二维计算。两个项目的 [MIT 许可](../game/jiangnan-LICENSE.txt) 随独立包分发。
- jiangnan_climate.gd 根据游戏时间计算方向与高度。jiangnan_art.gd 的 shade_map 按树冠、门面与石柱标注二维遮光位置，换图需重标。阴雨雾在天气过渡后无直射光，夜里关闭日照。没有逐物件三维深度或人物投影。
- 图形检查采样同一机位的晴阴对照，要求同时出现增亮与变暗区域，并逐像素核对同一时刻的夜间晴阴画面。重点复查上午、午后、园林和全图。

## 后续制作规范

- 以 `game/assets/environment/village.png` 的斜俯视关系为视觉基准，同时看到屋顶、正立面与街面。各场景可单独调色。首版 jiangnan.png 为 1672×941。第二版 jiangnan_wide.png 为 5016×1882，以原像素密度新增五片街区，旧街原点偏移 (1672,941)，交界补绘屋脊和树冠，建筑连续，南北两岸保留完整石板路。原画是二维素材，俯角靠画面比对，无三维相机角度数值。
- 全时段共用一张空景，禁止把玩家或 NPC 烘入建筑、窗户、船只或倒影。预览不生成角色、碰撞或导航。后续 NPC 单独分层，另行设计可通行范围。独立入口不读写主游戏存档，不接入 OpenBone。
- `jiangnan.gd` 管理相机与音效，`jiangnan_climate.gd` 推进时辰、雨雾与日照，`jiangnan_art.gd` 生成灯光分布，`jiangnan.gdshader` 绘制冷暖、波光与分层雾，`jiangnan_wind.gd` 绘制雨丝、落叶、涟漪。替换底图时须重新标定灯芯、窗格、倒影与船只的避让范围。

## 检查与独立打包

在仓库根目录用 PowerShell 7 执行。按需传入 `-Godot` 指定控制台版路径，打包需要对应版本的 Windows 导出模板。

```powershell
pwsh -File qa/check-jiangnan.ps1 -Capture -Export
pwsh -File qa/check-jiangnan.ps1 -Sequence
```

默认无窗口检查。Capture 另存三十二张图，另存 22 张相邻边对照图，Sequence 额外保存 120 帧加速画面，均在 `qa/local/town`。需目视检查街道、船舱、窗口及倒影中是否有人物，脚本检查不能判断底图内容。Export 在 tools 的独立副本打包，只带柳津分区底图、场景脚本、水声与雨声。验证 EXE 启动及 ZIP 解压哈希。本版输出到 `build/Liujin-08` 并附许可，02 版保存在 `build/Liujin-02`，首包保存在 `build/Liujin-01`，重导出保留原包，另加时间后缀。

## 复现交接动图

首版动图可直接在 [GitHub 交接附件](https://github.com/onsmic01/watermill-adventure/releases/tag/handoff-567ef14) 下载 `Liujin-day.gif`。如需重做，先按上文执行 `-Sequence`，再在仓库根目录用 Node.js 24 运行以下命令。无需安装人物插件。

```sh
npm install --prefix tools/ob --ignore-scripts --no-audit --no-fund pngjs@7.0.0 gifenc@1.0.3
node qa/jiangnan_preview.cjs
```

结果为 `qa/local/town/Liujin-day.gif`，120 帧、800×450、约 12 秒。画面取自加速采集的实机序列，预览程序中的完整一天仍为 240 秒。
