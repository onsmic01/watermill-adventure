extends Control

const Plots=preload("res://plots.gd")
const TITLES=["西岸","草甸","高地"]
const INK=Color("192e2c",.9)
const PAPER=Color("fff7d7")
const GOLD=Color("ffdb87")
var face:=SystemFont.new()
var style:=StyleBoxFlat.new()
var pins:=PackedVector2Array()
var player:=Vector2.ZERO
var town_pin:=Vector2.ZERO

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	style.bg_color=INK
	style.set_corner_radius_all(7)
	hide()

func locate(camera:Camera3D,feet:Vector3):
	pins.clear()
	town_pin=camera.unproject_position(Vector3(260,7.8,-120))
	for s in Plots.SITES:
		var point:=Vector2(s.x,s.y)
		var ground:=preload("res://land.gd").point(point)
		pins.append(camera.unproject_position(ground))
	player=camera.unproject_position(feet)
	queue_redraw()

func legend(at:Vector2,words:String,color:Color):
	var w:=face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var pos:=(at-Vector2(w*.5,0.)).round()
	draw_style_box(style,Rect2(pos-Vector2(11,23),Vector2(w+22,33)))
	draw_string(face,pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)

func _draw():
	if pins.is_empty(): return
	legend(town_pin-Vector2(0,78),"冒险者小镇",GOLD)
	for i in pins.size():
		var pin:=pins[i]
		var active:bool=(Plots.enabled&(1<<i))!=0
		var color:=GOLD if active else PAPER
		var label:Vector2=pin+[Vector2(-54,15),Vector2(65,24),Vector2(29,-47)][i]
		if label.distance_to(player)<60.: label+=Vector2(0,42)
		draw_line(pin,label,INK,4.,true)
		draw_line(pin,label,color,1.4,true)
		draw_circle(pin,5.,INK)
		draw_circle(pin,3.,color)
		legend(label,"%d   %s · %s"%[i+1,TITLES[i],"地基" if active else "空地"],color)
	draw_arc(player,19,0,TAU,48,INK,4.,true)
	draw_arc(player,19,0,TAU,48,GOLD,2.,true)
	legend(Vector2(size.x*.5,size.y-25),"M  返回    /    G  小镇    /    J  东岸岔路    /    R  河湾",PAPER)



