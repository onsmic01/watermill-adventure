# 风吹原 · Daylight 自然光高草版

本工程是后续场景的画风基准。先看[实机截图、草浪预览与地形制作顺序](../docs/windfield/README.md)。本目录包含独立场景工程。

## Windows x64 试玩

在 01-新画风 目录用 PowerShell 7 运行以下命令。把引擎路径改为本机 Godot 4.8 标准版控制台程序的位置。

~~~powershell
pwsh -File daylight/start.ps1 -Godot ./tools/Godot_v4.8-stable_win64_console.exe
~~~

首次运行会通过 qa/setup-bone.ps1 下载并校验 OpenBone 0.4.20，再从 lab/ 复制角色资源并导入。离线时可先放入经过校验的 tools/ob/plugin.zip。只准备依赖可加 -PrepareOnly，随后用 Godot 打开 daylight/project.godot。脚本会刷新被忽略的角色和插件副本，勿在副本中改角色。

- WASD 或方向键移动，Shift 奔跑，滚轮缩放。按 G 切换高低草混生与全短草，按 F 开关风。
- M 进出全景。B 全开或清空地基，1/2/3 分别切换西岸、草甸、高地。仅保存地基选择，位置与地形不写入存档。首次进入为空地。
- H 隐藏角色，R 回到起点，F3 显示高度与帧率，F11 全屏，Esc 退出。
- 白花的位置和网格见 wildflowers.gd，地形和分块草网格见 land.gd，风、草高与踩踏见 grass.gdshader，共用光照见 light.gdshaderinc。field.gd 控制镜头、角色与预览。
- 工程已包含地表和风场贴图。仅在需要重新生成时使用 Node.js 和 pngjs 7 运行 daylight/bake.cjs，输出会覆盖本目录的 ground.png、gravel.png、paving.png、grain.png 和 wind.png。
- 导出时使用 Godot 4.8 Windows 模板，将生成的 DLL 和 OpenBone 许可随程序保留。试玩构建物不提交到 Git。

## 复查地形

在 01-新画风 下准备好依赖后执行。依次输出全景、坡口、涉水、河岸、白花近景、上坡、地基近景、地基全景和地图。qa/check.ps1 验证往返、过河、地基与按键。遮挡测试需要 Node.js 和 pngjs 7。

~~~powershell
$env:FIELD_REVIEW=(Resolve-Path tools).Path
& ./tools/Godot_v4.8-stable_win64_console.exe --path daylight --resolution 1920x1080 -- --ridge-shots
& ./tools/Godot_v4.8-stable_win64_console.exe --path daylight --resolution 1280x720 -- --grass-check
node qa/check-cover.cjs
~~~
