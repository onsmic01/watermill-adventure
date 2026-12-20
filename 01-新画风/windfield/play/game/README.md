# 风吹原 · Godot 工程

> [!IMPORTANT]
> **[生成素材前必读 · 规则与参考图](../../../docs/windfield/SCENE-FIRST.md)**<br>
> 每次生成前先看[素材总览](../../../assets/Meadow_03/总览.png)、[同类原图](../../../assets/Meadow_03/)和[绘制代码](../../../assets/Meadow_03/generate.py)。树木另看[第二版定稿](../../../assets/TallTrees/总览.png)。重试和变体同样执行。

用 Godot 4.8 导入 [project.godot](project.godot)，按 F5 运行。[启动脚本和操作表](../README.md) · [场景全景](../../README.md)

## 场景验证

将环境变量 FIELD_REVIEW 设为可写的截图目录绝对路径，在本目录执行以下命令。

```sh
godot --headless --import
godot --script res://forest_check.gd -- --admin
```
