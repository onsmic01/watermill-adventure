extends RefCounted
var yrx_texture:ImageTexture
func get_yrx_texture():
	if yrx_texture==null:
		var image=Image.new()
		if image.load_jpg_from_buffer(preload("res://heroes/LunaYrx.res").get_meta(&"yrx_atlas"))!=OK:
			push_error("Luna YRX atlas unavailable")
			return null
		image.generate_mipmaps()
		yrx_texture=ImageTexture.create_from_image(image)
	return yrx_texture

var head:MeshInstance3D
var backdrop:MeshInstance3D
var old_aa:int
var old_mask:int
var old_mat:ShaderMaterial
var old_mesh:Mesh
var old_projection:Vector3
var active:=false
var toggle:Button
var ed
const ANGLES=[Vector2(-43.,-1.5),Vector2(3.,23.)]

func setup(editor):
	ed=editor
	var lab=ed.lab
	for i in 2:
		lab.button(ed,["图一 · 斜侧","图二 · 仰视"][i],24+i*126,67,116,35,preset.bind(i),15)
	toggle=lab.button(ed,"切换至复刻脸",276,67,136,35,switch_base,15)

func switch_base():
	active=not active
	if active:attach()
	else:detach()
	toggle.text="切换至白毛4" if active else "切换至复刻脸"
	ed.data.apply(ed.original)
	ed.refresh()
	ed.lab.draw_pose()

func preset(i):
	ed.lab.angle=deg_to_rad(ANGLES[i].x)
	ed.lab.tilt=ANGLES[i].y
	ed.size_y=[.74,.65][i]
	for b in ed.views:ed.lab.paint(b,false)

func frame(cam,pivot,area):
	var dist=3.1
	# Shift the image off-axis so the eye line stays centered in the free area.
	var span=ed.size_y*.1/(dist-.11)
	var shift=Vector2(234./area.y,.042)*span
	cam.set_frustum(span,shift,.1,100.)
	cam.position=pivot+Vector3.UP*.08+cam.basis.z*dist


func enter():
	var cam=ed.lab.world.camera
	old_projection=Vector3(cam.size,cam.near,cam.far)
	old_aa=ed.get_viewport().msaa_3d
	ed.get_viewport().msaa_3d=Viewport.MSAA_4X
	old_mask=cam.cull_mask
	cam.cull_mask=2 | (1 << 9)
	backdrop=MeshInstance3D.new()
	backdrop.layers=1 << 9
	backdrop.mesh=QuadMesh.new()
	backdrop.mesh.size=Vector2(32.,10.)
	var bg=ShaderMaterial.new()
	bg.shader=Shader.new()
	bg.shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
    ALBEDO=mix(vec3(.105,.108,.119),vec3(.22,.221,.232),smoothstep(.25,.89,SCREEN_UV.y));
}"""
	backdrop.material_override=bg
	cam.add_child(backdrop)
	backdrop.position.z=-4.1
	if active:attach()

func leave():
	if active:detach()
	ed.get_viewport().msaa_3d=old_aa
	ed.lab.world.camera.cull_mask=old_mask
	ed.lab.world.camera.frustum_offset=Vector2.ZERO
	ed.lab.world.camera.set_orthogonal(old_projection.x,old_projection.y,old_projection.z)
	backdrop.hide()
	backdrop.queue_free()

func attach(on_stage:=false):
	if head!=null:return
	var hero=ed.lab.hero
	head=hero.model.find_child("LunaHead",true,false)
	old_mat=ed.data.material
	old_mesh=head.mesh
	var atlas=get_yrx_texture()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://yrx.gdshader")
	mat.set_shader_parameter("atlas",atlas)
	mat.set_shader_parameter("paint_mode",hero.paint_mode)
	head.mesh=preload("res://heroes/LunaYrx.res")
	head.set_surface_override_material(0,mat)
	ed.data.material=mat
	ed.data.apply()
	if on_stage:hero.portrait_cloth=mat
	for surface in range(1,head.mesh.get_surface_count()):head.set_surface_override_material(surface,mat)
	hero.dress()

func detach():
	if head==null:return
	ed.lab.hero.portrait_cloth=null
	head.mesh=old_mesh
	head.set_surface_override_material(0,old_mat)
	ed.data.material=old_mat
	ed.data.apply()
	old_mat=null
	head=null
