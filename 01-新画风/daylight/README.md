# 风吹原 · Daylight 自然光高草版

> [!IMPORTANT]
> **[生成或扩建场景前，先读《风吹原场景生成必读》](../docs/windfield/SCENE-FIRST.md)**
> **建筑场景先铺地形，交付无建筑的实机截图。与负责人对图讨论并获得明确布局确认后，才能生成、导入或摆放建筑。**
> 按确认的实机图制作植物。禁止大批量摆放植被，禁止连续重复相同的阶梯上下坡。

本工程是后续场景的画风基准。先看[实机截图、草浪预览与地形制作顺序](../docs/windfield/README.md)。本目录包含独立场景工程。

## Windows x64 试玩

在 01-新画风 目录用 PowerShell 7 运行以下命令。把引擎路径改为本机 Godot 4.8 标准版控制台程序的位置。

~~~powershell
pwsh -File daylight/start.ps1 -Godot ./tools/Godot_v4.8-stable_win64_console.exe
~~~

首次运行会通过 qa/setup-bone.ps1 下载并校验 OpenBone 0.4.20，再从 lab/ 复制角色资源并导入。离线时可先放入经过校验的 tools/ob/plugin.zip。只准备依赖可加 -PrepareOnly，随后用 Godot 打开 daylight/project.godot。脚本会刷新被忽略的角色和插件副本，勿在副本中改角色。

- WASD 或方向键移动，Shift 奔跑，滚轮缩放。按 G 切换高低草混生与全短草，按 F 开关风。
- H 隐藏角色，R 回到起点，F3 显示帧率，F11 全屏，Esc 退出。
- 地形和分块草网格见 land.gd，风、草高与踩踏见 grass.gdshader，共用光照见 light.gdshaderinc。field.gd 控制镜头、角色与预览。
- 工程已包含地表和风场贴图。仅在需要重新生成时使用 Node.js 和 pngjs 7 运行 daylight/bake.cjs，输出会覆盖本目录的 ground.png 和 wind.png。
- 导出时使用 Godot 4.8 Windows 模板，将生成的 DLL 和 OpenBone 许可随程序保留。试玩构建物不提交到 Git。
