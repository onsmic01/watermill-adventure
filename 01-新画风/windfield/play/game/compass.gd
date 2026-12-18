extends Control

const R=78.
const Plots=preload("res://plots.gd")
const INK=Color("183830")
const GOLD=Color("f0d7a0")
const IVORY=Color("fff8df")
var chart:=ShaderMaterial.new()
var marks:=Control.new()
var player:=Vector2.ZERO
var heading:=Vector2.RIGHT
var sites:=-1
var radius:=32.

func bind(overview):
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_left=-R-25.
	offset_top=R+27.
	offset_right=offset_left
	offset_bottom=offset_top
	var disc:=ColorRect.new()
	disc.position=-Vector2.ONE*R
	disc.size=Vector2.ONE*2.*R
	disc.mouse_filter=MOUSE_FILTER_IGNORE
	chart.shader=preload("res://compass.gdshader")
	for key in overview.LAYERS:
		chart.set_shader_parameter(key,overview.terrain.get_shader_parameter(key))
	radius=R/overview.art.SCALE
	chart.set_shader_parameter("radius",radius)
	disc.material=chart
	add_child(disc)
	marks.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(marks)
	marks.draw.connect(draw_marks)

func track(p:Vector2,dir:Vector2):
	if player==p and heading==dir and sites==Plots.enabled: return
	if sites!=Plots.enabled:
		sites=Plots.enabled
		Plots.sync([chart])
	player=p
	heading=dir.normalized()
	chart.set_shader_parameter("center",p)
	marks.queue_redraw()

func _draw():
	draw_circle(Vector2(0,3),R+6.,Color(0,0,0,.21),true,-1.,true)
	draw_circle(Vector2.ZERO,R+4.,INK,true,-1.,true)

func draw_marks():
	for i in Plots.SITES.size():
		if not (Plots.AVAILABLE & (1<<i)): continue
		var site=Plots.SITES[i]
		var pt:Vector2=(Vector2(site.x,site.y)-player)*R/radius
		if pt.length()>R-6.: continue
		marks.draw_circle(pt,5,INK,true,-1.,true)
		marks.draw_circle(pt,3,Color("edab4a") if sites&(1<<i) else Color("fff5d7"),true,-1.,true)
	marks.draw_arc(Vector2.ZERO,R+1.,0,TAU,144,GOLD,1.6,true)
	marks.draw_arc(Vector2.ZERO,R-2.,0,TAU,144,Color(1,.96,.76,.48),1.,true)
	for i in 24:
		var axis:=Vector2.UP.rotated(i*TAU/24.)
		marks.draw_line(axis*(R-2.),axis*(R-(7. if i%6==0 else 3.8)),GOLD,1.6,true)
	marks.draw_circle(Vector2(0,-R+2),10.,INK,true,-1.,true)
	var north:=Vector2(0,-R+2)
	marks.draw_arc(north,10.,0,TAU,48,GOLD,1.,true)
	marks.draw_polyline(PackedVector2Array([north+Vector2(-3.4,4.5),north+Vector2(-3.4,-4.5),north+Vector2(3.4,4.5),north+Vector2(3.4,-4.5)]),IVORY,1.7,true)
	var arrow:=PackedVector2Array()
	for v:Vector2 in [Vector2(12,0),Vector2(-7,7),Vector2(-4,0),Vector2(-7,-7),Vector2(12,0)]:
		arrow.append(v.rotated(heading.angle()))
	marks.draw_circle(Vector2.ZERO,13.,Color(.06,.18,.13,.32),true,-1.,true)
	marks.draw_polyline(arrow,INK,4.,true)
	marks.draw_colored_polygon(arrow.slice(0,4),IVORY)
	marks.draw_colored_polygon(PackedVector2Array([arrow[0],arrow[1],arrow[2]]),GOLD)



