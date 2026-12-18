# 冒险者小镇 · 广场试样 02

中心为 (0,0)，外圈石边半径 34.5，直径 69，原直径 13.8。中心直径 27.5 区域暂时铺素石，图案待定。已经确认木石混铺、磨损差异和碎石草地过渡。地面图范围 120 × 96，材质仅覆盖局部试样。西侧暂放原酒馆木铺面作尺度对照，正式镇区布局未定。

本机双击 Play.cmd 或使用 Godot 4.8 打开 game/project.godot。M 切换俯瞰与人物视距。1 西侧铺面，2 广场中心，3 广场边缘。WASD 移动，Shift 跑，H 隐藏白模，F 暂停风云，Esc 退出。

pave.cjs 为生成源文件，依赖 Node.js、@napi-rs/canvas 和 sharp，在副本中运行 node pave.cjs 可重建铺面和地形遮罩。素石区域从 Neutral, replaceable stone infill 注释开始，后续替换图案时保留内外石圈。
