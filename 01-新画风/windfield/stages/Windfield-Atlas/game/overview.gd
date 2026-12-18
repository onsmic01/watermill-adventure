extends TextureRect
const Plots=preload("res://plots.gd")
const TITLES=["西岸","草甸","高地"]
const INK=Color("192e2c",.9)
var face:=SystemFont.new()
var style:=StyleBoxFlat.new()
var art=preload("res://chart.gd").new()
var paper=SubViewport.new()
var effect=ShaderMaterial.new()
var progress=0.
var requested=false
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	paper.add_child(art)
	texture=paper.get_texture()
	effect.shader=preload("res://scroll.gdshader")
	material=effect
	hide()
func present(state:bool,pos:Vector2,dir:Vector2,markers:bool):
	requested=state
	if state and (not visible or art.player!=pos or art.sites!=Plots.enabled or art.markers!=markers or art.heading!=dir):
		art.player=pos
		art.heading=dir
		art.sites=Plots.enabled
		art.markers=markers
		art.queue_redraw()
		paper.render_target_update_mode=SubViewport.UPDATE_ONCE
		show()
func _process(dt):
	if not visible: return
	progress=move_toward(progress,1. if requested else 0.,dt/(.67 if requested else .34))
	effect.set_shader_parameter("opening",smoothstep(0.,1.,progress))
	if progress<=0. and not requested: hide()

