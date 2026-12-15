extends "res://logic/traveler_art.gd"
## v0.8.3 兼容层。原渲染器在手部前后按朝向调用 frost，保留它的调色及遮挡顺序。
## 新模型可直接调用 IceBlade.paint，无需继承本类或提供旧骨架。
const IceBlade = preload("res://logic/ice_blade.gd")

func frost(at:Vector2, angle:float, pulse:float, length:=IceBlade.LENGTH):
	IceBlade.paint(self, at, angle, pulse, length)
