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
const Chart=preload("res://chart.gd")
const RADIUS=R/Chart.SCALE
var layer:=SubViewport.new()
var art:=Chart.new()
var source:Node2D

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
	# Cache the unzoomed atlas artwork. Movement only changes the sampled region.
	source=overview.art
	art.street=source.street
	layer.size=Vector2i(Chart.PAGE)
	layer.transparent_bg=true
	layer.disable_3d=true
	layer.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(layer)
	art.markers=false
	layer.add_child(art)
	chart.set_shader_parameter("overlay",layer.get_texture())
	chart.set_shader_parameter("page_size",Chart.PAGE)
	chart.set_shader_parameter("radius",RADIUS)
	chart.set_shader_parameter("pixel_radius",R)
	disc.material=chart
	add_child(disc)
	marks.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(marks)
	marks.draw.connect(draw_marks)

func track(p:Vector2,dir:Vector2):
	if sites!=Plots.enabled or not is_same(art.extra_trees,source.extra_trees) or not is_same(art.ruins,source.ruins):
		art.ruins=source.ruins
		art.extra_trees=source.extra_trees
		art.sites=Plots.enabled
		art.queue_redraw()
		layer.render_target_update_mode=SubViewport.UPDATE_ONCE
		sites=Plots.enabled
		Plots.sync([chart])
	elif player==p and heading==dir: return
	player=p
	heading=dir.normalized()
	chart.set_shader_parameter("center",p)
	chart.set_shader_parameter("page_center",art.xy(p))
	marks.queue_redraw()

func _draw():
	draw_circle(Vector2(0,3),R+6.,Color(0,0,0,.21),true,-1.,true)
	draw_circle(Vector2.ZERO,R+4.,INK,true,-1.,true)

func draw_marks():
	marks.draw_arc(Vector2.ZERO,R+1.,0,TAU,144,GOLD,1.6,true)
	marks.draw_arc(Vector2.ZERO,R-2.,0,TAU,144,Color(1,.96,.76,.48),1.,true)
	for i in 24:
		var axis:=Vector2.UP.rotated(i*TAU/24.)
		marks.draw_line(axis*(R-2.),axis*(R-(7. if i%6==0 else 3.8)),GOLD,1.6,true)
	marks.draw_circle(Vector2(0,-R+2),10.,INK,true,-1.,true)
	var north:=Vector2(0,-R+2)
	marks.draw_arc(north,10.,0,TAU,48,GOLD,1.,true)
	marks.draw_polyline(PackedVector2Array([north+Vector2(-3.4,4.5),north+Vector2(-3.4,-4.5),north+Vector2(3.4,4.5),north+Vector2(3.4,-4.5)]),IVORY,1.7,true)
	Chart.draw_player(marks,Vector2.ZERO,heading)
