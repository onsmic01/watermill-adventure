extends Node2D
# 夜间的石灯、营火和小片流萤。只更新镜头附近的光。
var lights:Array[Vector3]=[]
var center:Vector2
var clock:=0.
var power:=0.
var rain:=0.

func _ready():
	var glow:=CanvasItemMaterial.new()
	glow.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material=glow
	z_index=5

func update(p:Vector2,time:float,weather):
	center=p
	clock=time
	power=weather.night
	rain=weather.sky.x
	visible=power>.02
	if visible: queue_redraw()

func _draw():
	for point in lights:
		var p:=Vector2(point.x,point.y)
		if absf(p.x-center.x)>1200 or absf(p.y-center.y)>840: continue
		var flame:=point.z==36.
		var tint:=Color("ffad48")
		var pulse:=.94+.06*sin(clock*(9. if flame else 1.7)+p.x)
		var strength:=pulse*power*(1.-rain*.47)
		if point.z<0: tint=Color("68e6f9")
		for j in 9:
			tint.a=strength*(.012+.015*j)
			draw_circle(p,roundf((11-j)*(11-j)*.72),tint)
		tint.a=strength*.68
		draw_circle(p,4,tint)
		if point.z==40. and rain<.6:
			for i in 8:
				var angle:=p.x+i*21.32
				var offset:=Vector2(sin(clock*.34+angle)*151.,cos(clock*.54+angle)*75.)
				tint=Color("ebff74")
				tint.a=power*(.52+.48*cos(angle+clock*1.7))*(1.-rain)
				draw_rect(Rect2((p+offset).round(),Vector2(3,3)),tint)
				tint.a*=.16
				draw_circle((p+offset).round(),8,tint)
