extends TextureRect
const Plots=preload("res://plots.gd")
const LAYERS=["meadow","clouds","town_mask","town_art","gravel","paving","grain","relief","north_roads"]
const TITLES=["西岸","草甸","高地"]
const INK=Color("192e2c",.9)
var face:=SystemFont.new()
var style:=StyleBoxFlat.new()
var art=preload("res://chart.gd").new()
var frame=preload("res://chart.gd").Frame.new()
var press:=Vector2.INF
var drag_origin:=Vector2.ZERO
var dragging:=false
var paper=SubViewport.new()
var terrain=ShaderMaterial.new()
func bind(land):
	terrain.shader=preload("res://terrain_chart.gdshader")
	for key in LAYERS:
		terrain.set_shader_parameter(key,land.mats[0].get_shader_parameter(key))
	terrain.set_shader_parameter("origin",art.ORIGIN)
	terrain.set_shader_parameter("map_scale",art.SCALE)
	Plots.sync([terrain])
var effect=ShaderMaterial.new()
var progress=0.
var requested=false
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	anchor_left=.1
	anchor_top=.1
	anchor_right=.9
	anchor_bottom=.9
	offset_left=0
	offset_top=0
	offset_right=0
	offset_bottom=0
	mouse_filter=MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	style.bg_color=INK
	style.set_corner_radius_all(7)
	paper.size=Vector2i(1920,1080)
	paper.transparent_bg=true
	art.scale=Vector2(1.5,1.5)
	paper.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(paper)
	var base=ColorRect.new()
	base.size=Vector2(1920,1080)
	base.material=terrain
	paper.add_child(base)
	# Clip the moving content to the same rounded aperture as the terrain.
	var window:=Panel.new()
	window.position=Vector2(45,45)
	window.size=base.size-2.*window.position
	var shape:=StyleBoxFlat.new()
	shape.bg_color=Color.WHITE
	shape.set_corner_radius_all(111)
	window.add_theme_stylebox_override("panel",shape)
	window.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	paper.add_child(window)
	art.position=-window.position
	window.add_child(art)
	frame.pen=art.pen
	frame.scale=art.scale
	paper.add_child(frame)
	texture=paper.get_texture()
	effect.shader=preload("res://scroll.gdshader")
	material=effect
	hide()

func page_at(screen:Vector2)->Vector2:
	var local:=get_global_transform_with_canvas().affine_inverse()*screen
	return local/size*art.PAGE

func inside(page:Vector2)->bool:
	if not visible or not requested or progress<1.: return false
	var edge:Vector2=page.min(art.PAGE-page)
	if (Vector2(104,104)-edge).max(Vector2.ZERO).length()>74.: return false
	return page.y<669. or absf(page.x-640.)>307.

func destination(screen:Vector2)->Vector2:
	var page:=page_at(screen)
	if not inside(page): return Vector2.INF
	for site in art.ruins:
		if art.xy(site[0]).distance_to(page)<9.: return site[2]
	for rect in art.destinations:
		if rect.has_point(page): return art.destinations[rect]
	return art.world_at(page)

func set_view(factor:float,offset:Vector2):
	var inset:=Vector2(30,30)
	art.pan=offset.clamp((art.PAGE-inset)*(1.-factor),inset*(1.-factor))
	art.magnification=factor
	terrain.set_shader_parameter("origin",art.xy(Vector2.ZERO))
	terrain.set_shader_parameter("map_scale",art.SCALE*factor)
	art.queue_redraw()
	if frame.magnification!=factor:
		frame.magnification=factor
		frame.queue_redraw()
	paper.render_target_update_mode=SubViewport.UPDATE_ONCE

# A short left click travels on release. A drag can never trigger travel.
func pointer(event:InputEventMouse)->bool:
	var page:=page_at(event.position)
	if event is InputEventMouseMotion:
		if press.is_finite():
			var shift:=page-press
			dragging=dragging or shift.length()>5.
			if dragging: set_view(art.magnification,drag_origin+shift)
		return false
	if not event is InputEventMouseButton: return false
	if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		var clicked:=not dragging and page.distance_to(press)<=5. and inside(page)
		press=Vector2.INF
		dragging=false
		return clicked
	if not event.pressed or not inside(page): return false
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			press=page
			drag_origin=art.pan
			dragging=false
		MOUSE_BUTTON_RIGHT:
			press=Vector2.INF
			set_view(1.,Vector2.ZERO)
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			press=Vector2.INF
			var steps:float=event.factor if event.factor>0. else 1.
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: steps=-steps
			var factor:=clampf(art.magnification*pow(1.25,steps),1.,4.)
			set_view(factor,page-(page-art.pan)*(factor/art.magnification))
	return false

func present(state:bool,pos:Vector2,dir:Vector2,markers:bool):
	var opening:bool=state and not requested
	requested=state
	if not state:
		press=Vector2.INF
		return
	if opening or art.player!=pos or art.sites!=Plots.enabled or art.markers!=markers or art.heading!=dir:
		Plots.sync([terrain])
		art.player=pos
		art.heading=dir
		art.sites=Plots.enabled
		art.markers=markers
		if opening: set_view(1.,Vector2.ZERO)
		else: set_view(art.magnification,art.pan)
		show()

func _process(dt):
	if not visible: return
	progress=move_toward(progress,1. if requested else 0.,dt/(.67 if requested else .34))
	effect.set_shader_parameter("opening",smoothstep(0.,1.,progress))
	if progress<=0. and not requested: hide()



