# 风吹原 · 东岸小阶坡单人版

用 Godot 4.8 导入 [project.godot](project.godot)，按 F5 运行。工程自带两位角色和动画，无需外部插件。首次启动使用 Rowan，按 Tab 在 Rowan 和 Luna 之间原地切换，始终只显示一人。

| 操作 | 按键 |
| --- | --- |
| 移动、奔跑 | WASD 或方向键，按住 Shift 奔跑 |
| 换角色、隐藏或显示人物 | Tab、H |
| 缩放、全景、返回河湾 | 滚轮、M、R |
| 开关风场 | F |
| 帧率、全屏、退出 | F3、F11、Esc |

草坡保留自然混生的长草和短草。已移除 G 键和全场矮草模式。

## 当前人物方案

![Rowan 在东岸的默认视距](../docs/characters/cel/east-rowan.png)

- [Rowan 赤巾游侠](heroes/Rowan-Quest.glb) 和 [Luna 星辉法师](heroes/Luna-Quest.glb) 均使用远征装。各自带 22 骨绑定和 Idle、Walk、Run 三段动画，已修正手臂、腰侧与披风之间的错误权重。
- [角色控制](figure.gd) 在实例化时按原尺寸的 165% 等比缩放。切换保留站位、朝向与动作进度。步频和鞋底接触阴影随比例调整，正交镜头默认大小仍为 17。
- [角色材质](figure.gdshader) 关闭外描边。头发和衣料保留手绘笔触，拉远镜头时降低金边和衣物细节对比度。云影和树荫随地形变化。GLB 的 UV2.x 控制风场影响，纯色衣料用 UV 坐标固定笔触。
- [地表光照](light.gdshaderinc) 和 [草地](grass.gdshader) 读取双脚接触点，模拟落脚阴影和草叶压伏。披风和发梢使用场景风场，未做布料碰撞模拟。

![Luna 的近景](../docs/characters/cel/east-luna.png)

## 验证

用 Godot 4.8 在本目录执行 `godot --headless --import`，再执行 `godot -- --review` 检查地形、河流和地图。将 FIELD_REVIEW 环境变量设为可写截图目录的绝对路径，分别运行 `godot -- --solo-shots`、`godot -- --wind-shots` 和 `godot -- --paint-shots` 检查单人切换、风场与不同视距下的材质。
