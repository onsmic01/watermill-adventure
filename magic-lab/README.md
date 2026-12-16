# 魔法技能库 v0.6.1

独立 Godot 4.8 工程。含最初的 8 个特效、17 个训练场技能与 6 个新技能。全部可以直接试放，不按等级或属性分组。未接入主游戏，使用独立的本地设置文件，无音效。画面包含快速闪光。

![落雷术、苍龙出海、死神之镰、烈焰喷射](Four.jpg)

## 试玩

在 Godot 4.8 标准版导入本目录下的 `project/project.godot`，按 F5 运行。已有贴图和帧数据，正常运行不需要安装 Node 或 PixelFX。

按 Tab 打开技能库，点选后按 F 自动试放，按 1–8 装到快捷栏。返回场地后，数字键选技能，左键施放，WASD 移动。H 打开联动图鉴。详细操作见 [试玩说明](试玩说明.txt)。

![技能库布局](Library-v060.jpg)

## 验证与导出

在本目录使用 PowerShell 7，令 `$g` 指向 Godot 4.8 控制台程序。安装匹配的导出模板后可执行最后两行，将试玩说明和授权文件一起分发。

```powershell
& $g --headless --path project --import
foreach ($test in 'library_test','controls','fx_test','check','mastery_test') {
    & $g --headless --path project --script "../$test.gd" --quit-after 10 -- --test-library
    if ($LASTEXITCODE) { throw "测试未通过 $test" }
}
New-Item -ItemType Directory -Force dist-061
& $g --headless --path project --export-release Windows
```

测试使用临时文件 `test-library.cfg`。运行时收藏、待修改、淘汰和快捷栏写入 `user://spellbook.cfg`。

## 维护素材

可选的生成工具使用 [PixelFX](https://github.com/patch-gg/pixelfx/tree/5294518ce7c72e48b6100a744596e0acf57f2826)，放在本目录的 `../../pixelfx`。在本目录依次运行 Node 脚本 bake.mjs、extra.mjs、garden.mjs、pixel.mjs、ice.mjs、sprites.mjs、fluid.mjs。最后运行 `& $g --headless --path project --script ../icons.gd` 并重新导入。生成脚本会覆盖相应素材。

[PixelFX 授权](PixelFX-LICENSE.txt) · [第三方声明](PixelFX-NOTICE.md) · [Godot 授权](Godot-LICENSE.txt)
