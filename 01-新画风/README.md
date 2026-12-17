# 风吹原 · Daylight 自然光高草版

![河谷全景](docs/windfield/valley.png)

[白花近景](docs/windfield/flowers.png) · [浅滩](docs/windfield/ford.png) · [可撤销地基](docs/windfield/valley-map.png)

按 M 查看全景，H 隐藏人物与标记。地基默认关闭，按 B 全开或清空，数字 1、2、3 分别切换西岸、草甸和高地。会在本机记住选择，关闭时恢复草和地形。

沿石子路向画面上方走，经过中段草甸后向右上方继续爬坡。可自由穿过草坡，按 F3 查看高度，R 回到下段坡口。

本目录可以单独复制。下列路径均以本目录为起点。

## Windows x64

1. 安装 PowerShell 7。把 Godot 4.8 标准版的主程序和控制台程序一起解压到 tools，保留原文件名。
2. 双击「启动新画风.cmd」。角色为纯白 3D 小人，无需另装角色插件。
3. WASD 移动，Shift 奔跑，滚轮缩放。G 切换草高，F 切换风，Esc 退出。

使用其他引擎位置时在 PowerShell 7 运行以下命令。

```powershell
pwsh -File ./daylight/start.ps1 -Godot 'C:/Godot/Godot_v4.8-stable_win64_console.exe'
```

[场景工程](daylight/README.md) 首次导入前需运行启动脚本。角色与动作由 daylight/figure.gd 生成。旧版人物素材只作归档。地面及风场贴图随工程保存。

[地形与美术参考](docs/windfield/README.md) · [人物三视图](docs/characters/README.md) · [开发进度](docs/GAME.md) · [日志](docs/HISTORY.md)
