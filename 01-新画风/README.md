# 风吹原 · 场景开发

> [!IMPORTANT]
> **[生成素材前必读 · 场景规则与参考原图](docs/windfield/SCENE-FIRST.md)**　|　[新版场景与启动入口](windfield/)　|　[素材库总览](assets/Meadow_03/总览.png)<br>
> 每次新制、重做、重试或制作变体前，先打开总览、同类原图和绘制代码，简述画风后再动手。<br>
> **建筑场景先铺地形，交付无建筑的实机截图。与负责人对图讨论并获得明确布局确认后，才能生成、导入或摆放建筑。**
> 按确认的实机图制作植物。禁止大批量摆放植被，禁止连续重复相同的阶梯上下坡。

**[当前场景 · 风吹原](windfield/)**　穿林小径、东部岔路石碑与整片古橡林已接入。按 M 打开大地图，滚轮缩放，左键拖动，右键复位。

[模型开发 · 人物赛璐璐动画风格与实机参考](docs/characters/MODELING.md)

[装饰素材 03 · 24 款模型与预览](assets/Meadow_03/README.md) 可查看同类原图和绘制方法。

![已确认的植被试放实机参考](docs/windfield/flora-oak.png)

![晴草坡](docs/windfield/daylight.png)

本目录可以单独复制。下列路径均以本目录为起点。

## Windows x64

1. 安装 PowerShell 7。把 Godot 4.8 标准版的主程序和控制台程序一起解压到 tools，保留原文件名。
2. 双击「启动新画风.cmd」。首次启动会下载并校验 OpenBone 0.4.20。离线时将[原始插件压缩包](https://github.com/UXCentury/open-bone/releases/download/v0.4.20/openbone-godot-0.4.20.zip) 放在 tools/ob/plugin.zip。
3. WASD 移动，Shift 奔跑，滚轮缩放。G 切换草高，F 切换风，Esc 退出。

使用其他引擎位置时在 PowerShell 7 运行以下命令。

```powershell
pwsh -File ./daylight/start.ps1 -Godot 'C:/Godot/Godot_v4.8-stable_win64_console.exe'
```

[场景工程](daylight/README.md) 首次导入前需运行启动脚本。角色源文件在 lab，插件安装和测试在 qa。daylight 中由脚本生成的角色副本会被刷新。地面及风场贴图随工程保存。

[地形与美术参考](docs/windfield/README.md) · [人物三视图](docs/characters/README.md) · [开发进度](docs/GAME.md) · [日志](docs/HISTORY.md)
