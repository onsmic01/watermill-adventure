# 世界试玩 13 · 从水车河谷到烟雨柳津

> **2026-12-17 画风更新**　新场景与改造采用[《风吹原》Daylight 自然光高草版 2.5D 手绘风格与实机例图](windfield/README.md)。**先做基础地形。收到负责人方案后，再按方案放置树木、石头等物件。** 不自行散布，不烘焙进底图。 旧版像素画和布景记录仅供回溯。

[世界传送.cmd](../世界传送.cmd) 可选择世界模式。Tab → 全图，滚轮放大，按住左键拖动。自由传送模式先点空地，再点「传送」。塔模式仍可徒步走遍野外。F5 保存，F9 按提示读取。测试包目录为 build/LiujinRoad-13，正式版本号保持 v0.8.5。

![全图](preview/country/map-13.png)

第 13 版将重复的街外民房调整为路边歇脚处。沿第三处石阶向南走，西侧为原有民居，东侧为茶摊。点位沿用原地标。小地图红点定位玩家，青点标出塔。室外按 Tab 查看精确时分和旅行选项。[水车村](preview/country/village-13.png) · [南街](preview/country/south-13.png) · [雨夜](preview/country/rain-13.png)

### 第 12 版对照

第 12 版沿地标扩展 16 处聚落。可从南街中段向南走，经过青砖小径和两侧的宅院，再沿湖边小路向东。[晴天](preview/country/approach2-12.png) · [雨夜](preview/country/rain-night-12.png) · [金穗村扩大取景](preview/country/hamlet-12.png)。

## 三条试走路线

- 从村北原小路往北走，沿红枫经过朱枫里，在霜杉台转东。顺雪线走过浮晶遗庭，过北溪桥到北辰塔，经松风驿接回东北驿道。
- 从村东出发，顺麦田小路到南瓜庄。朝东过南溪桥，经溪东麦场，绕湖到风车坪与金穗村。继续东行，入夜后去流萤洲看古树和石灯。
- 从柳津的南街沿任一石阶下行。沿东西向小路到青瓷亭，向东到橘灯小筑，顺湖岸去望潮阁和星海石门。走西岸则经芦花渡回云草甸。

按 WASD 行走、Shift 奔跑。离开村庄后 N 调时辰，T 切天气，空格恢复自动。L、H 用于东北驿道的来回疾行。远离驿道须先徒步回到附近。野外新增的是观景与探索路线，房屋未做室内，沿用无 NPC 的设计。

[村北河道过渡实机图](preview/country/river.png) · 河宽与河弯用 channel() 对齐河谷，地图与通行模型同步采样。

![南街中段石阶](preview/country/exit-12.png)

## 第 11 版实机取景（保留对照）

每行从左到右，顺序与 hinterland.gd 的 PLACES 一致。末行为夜景。

![二十处日景和四处夜景](preview/country/tour.png)

| 第一列 | 第二列 | 第三列 | 第四列 |
|---|---|---|---|
| 霜杉台 | 朱枫里 | 浮晶遗庭 | 听雪亭 |
| 北辰塔 | 溪东麦场 | 南瓜庄 | 野茶寮 |
| 月见坡 | 风车坪 | 金穗村 | 芦花渡 |
| 望潮阁 | 流萤洲 | 星海石门 | 青瓷亭 |
| 松风驿 | 白桦坞 | 云草甸 | 橘灯小筑 |
| 朱枫里 | 浮晶遗庭 | 望潮阁 | 流萤洲 |

## 接手位置

- [hinterland.gd](../game/logic/hinterland.gd) 从原河谷和柳津边界求出约 24067 × 9356 的矩形。北林路牌为局部原点，世界坐标 (1668, -364)。七个椭圆组成六片湖面，青溪在原木桥南北各增一座桥。支路点列生成每格 16 像素的灰度路面遮罩，转弯时避开桥头。
- [liujin_path.gd](../game/logic/liujin_path.gd) 按城镇实际矩形识别区域。南街五处通道以每块中点为中心，两侧各 64 像素。房屋只挡基座，草花、树冠和亭子可穿行。旧存档缺少 countryside 标志时，原可走而被地形改动挡住的野外坐标，在读取副本中按原横坐标退回驿道，不改原文件。
- [country_art.gd](../game/logic/country_art.gd) 固定随机种子，按 1024 × 192 分区缓存。新素材与原树木、驿道图集共用绘制逻辑。[美术与提示记录](ART11.md)。[country_lights.gd](../game/logic/country_lights.gd) 绘制镜头周边的灯光与流萤。[country_map.gd](../game/logic/country_map.gd) 负责地形图、河流、地标和名称。地图为缩略示意，落点由实际通行判定决定。
- 在 [liujin_road.gdshader](../game/logic/liujin_road.gdshader) 修改湖泊数量、遮罩步长、河道波形时同步核对野外模型、地图和碰撞。柳津空景仍独立使用十五块原尺寸资源，见[柳津交接](JIANGNAN.md)。

## 本地验证

在仓库根目录使用 Godot 4.8 标准版。qa/check.ps1 已包含主游戏、驿道、野外逐段采样和网格连通检查。后者以 32 像素为步长，只判断格点连通，须配合逐段和实机走动。截图写入 qa/local/country，长测默认一轮，指定时长后每轮换向。脚本存档在独立的 user://qa-trips 子目录。

```powershell
$engine = './tools/Godot_v4.8-stable_win64_console.exe'
pwsh -File qa/check.ps1 -WithGut -Godot $engine
& $engine --path game --script ../qa/country_check.gd -- --capture
& $engine --path game --script ../qa/liujin_trip_check.gd -- --capture
& $engine --headless --path game --script ../qa/country_soak.gd
& $engine --headless --max-fps 20 --path game --script ../qa/country_soak.gd -- --seconds=3600
```
