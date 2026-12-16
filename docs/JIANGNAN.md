# 烟雨柳津 · 空景预览 03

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
- 全时段共用一张空景，禁止把玩家或 NPC 烘入建筑、窗户、船只或倒影。预览不生成角色、碰撞或导航。后续 NPC 单独分层，另行设计可通行范围。未连接主地图、存档或 OpenBone。
- `jiangnan.gd` 管理相机与音效，`jiangnan_climate.gd` 推进时辰、雨雾与日照，`jiangnan_art.gd` 生成灯光分布，`jiangnan.gdshader` 绘制冷暖、波光与分层雾，`jiangnan_wind.gd` 绘制雨丝、落叶、涟漪。替换底图时须重新标定灯芯、窗格、倒影与船只的避让范围。

## 检查与独立打包

在仓库根目录用 PowerShell 7 执行。按需传入 `-Godot` 指定控制台版路径，打包需要对应版本的 Windows 导出模板。

```powershell
pwsh -File qa/check-jiangnan.ps1 -Capture -Export
pwsh -File qa/check-jiangnan.ps1 -Sequence
```

默认无窗口检查。Capture 另存十九张图，Sequence 额外保存 120 帧加速画面，均在 `qa/local/town`。需目视检查街道、船舱、窗口及倒影中是否有人物，脚本检查不能判断底图内容。Export 在 tools 的独立副本打包，只带柳津底图、场景脚本、水声与雨声。验证 EXE 启动及 ZIP 解压哈希。本版输出到 `build/Liujin-03` 并附许可，02 版保存在 `build/Liujin-02`，首包保存在 `build/Liujin-01`，重导出保留原包，另加时间后缀。

## 复现交接动图

首版动图可直接在 [GitHub 交接附件](https://github.com/onsmic01/watermill-adventure/releases/tag/handoff-567ef14) 下载 `Liujin-day.gif`。如需重做，先按上文执行 `-Sequence`，再在仓库根目录用 Node.js 24 运行以下命令。无需安装人物插件。

```sh
npm install --prefix tools/ob --ignore-scripts --no-audit --no-fund pngjs@7.0.0 gifenc@1.0.3
node qa/jiangnan_preview.cjs
```

结果为 `qa/local/town/Liujin-day.gif`，120 帧、800×450、约 12 秒。画面取自加速采集的实机序列，预览程序中的完整一天仍为 240 秒。
