extends ColorRect

# The actor already occupies layer 2 for its projected shadow. Frame that
# layer from the game camera, tightly enough to resolve the silhouette.
const SPAN:=6.8*preload("res://figure.gd").SIZE_FACTOR
const LABELS:=["关闭","轻柔","柔和"]
var mode:=2
var mask:=SubViewport.new()
var view:=Camera3D.new()
var world

func cycle():
	mode=(mode+1)%LABELS.size()
	if world.lab and world.lab.visible:
		world.lab.update_hint()
	else:
		world.message.text="F4  角色柔化  ·  "+LABELS[mode]
		world.message_time=1.6

func _ready():
	world=get_parent()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	process_priority=100
	mask.size=Vector2i(640,640)
	mask.transparent_bg=true
	mask.world_3d=get_viewport().world_3d
	mask.positional_shadow_atlas_size=0
	mask.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(mask)
	view.projection=Camera3D.PROJECTION_ORTHOGONAL
	view.size=SPAN
	view.cull_mask=2
	view.far=16.
	mask.add_child(view)
	view.current=true
	material=ShaderMaterial.new()
	material.shader=preload("res://soft_edges.gdshader")
	material.set_shader_parameter("actor",mask.get_texture())

func _process(_dt):
	var hero=world.hero
	var cam:Camera3D=world.camera
	visible=mode>0 and hero.is_visible_in_tree() and not world.map_open and cam.size<40. and not (world.lab and world.lab.face_editor.visible)
	if not visible:
		mask.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	mask.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var pivot:Vector3=hero.rig.global_transform*hero.rig.get_bone_global_pose(hero.footing.hips).origin
	view.global_transform=Transform3D(cam.global_basis,pivot+cam.global_basis.z*8.)
	var extent:=get_viewport_rect().size.y*SPAN/cam.size
	size=Vector2.ONE*extent
	position=cam.unproject_position(pivot)-size*.5
	material.set_shader_parameter("paint_mode",hero.paint_mode if not hero.body.visible else 0)
	var radius:=lerpf(1.85,1.15,smoothstep(4.,18.,cam.size))
	material.set_shader_parameter("radius",radius*(1.65 if mode==2 else 1.))
	material.set_shader_parameter("body_mix",.82 if mode==2 else .58)
