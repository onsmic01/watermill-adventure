extends RefCounted
## 冰蓝剑只依赖像素画布和原数值表。世界距离与画布像素是两种单位。
const Ink = preload("res://logic/pixel_ink.gd")
const Rules = preload("res://logic/rules.gd")
const ID = "ice_blade"
const TITLE = "冰蓝剑"
const COMBO = ["slash", "return", "finish"]
const PALETTE = {
	"A":"a4f6ff", "W":"efffff", "D":"2a2f55", "x":"5679b4", "i":"c1ecff", "C":"39c6ee"
}
const LENGTH = 25.0
const IMPACT = 0.38
const CLOSE_RADIUS = 24.0
const MIN_DOT = 0.24

static func damage(move:String) -> int:
	return int(Rules.sword[move])

static func duration(move:String) -> float:
	return Rules.duration[move]

static func radius(move:String) -> float:
	return Rules.sword.sweep if move == "finish" else Rules.sword.reach

# 地形遮挡、敌人状态和附加效果仍由所在场景处理。
static func covers(move:String, offset:Vector2, aim:Vector2) -> bool:
	var distance := offset.length()
	if distance > radius(move):
		return false
	return move == "finish" or distance <= CLOSE_RADIUS or offset.normalized().dot(aim) >= MIN_DOT

# 以握点为原点，角度从画布正右方顺时针计，pulse 是 [0, 1) 的闪光相位。
# 调用方决定绘制层序、镜像、收起和遮挡。返回剑尖坐标供外部特效使用。
static func paint(canvas:Ink, grip:Vector2, angle:float, pulse:float, length_px:=LENGTH) -> Vector2:
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var start := grip + along * 3
	var tip := start + along * length_px
	canvas.line(start, tip, "A", 2)
	canvas.line(start, tip, "W")
	canvas.line(start-across, tip-across, "A")
	canvas.dot(tip+along, "W")
	canvas.line(grip-along*3, grip+along*2, "D", 2)
	canvas.line(start-across*2, start+across*2, "x", 2)
	canvas.line(start-across*2, start+across*2, "i")
	canvas.dot(start, "C")
	canvas.dot(grip-along*3, "D")
	if pulse < .26:
		canvas.glint(start.lerp(tip, pulse*3.7), 1, "W", "W")
	return tip
