extends Node3D
const Land=preload("res://land.gd")
var land=Land.new()
var foundation=preload("res://foundation.gd").new()
var hall=Sprite3D.new()
var camera=Camera3D.new()
var unit=CharacterBody3D.new()
var sun=DirectionalLight3D.new()
var frame=StaticBody3D.new()
var paint=ShaderMaterial.new()
var passing=false
var clock=62.
var mode=0
var zoom=28.
var fade=1.
var capture=false


func oval(pos,size):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.scale=Vector3(size.x,size.y*2.,size.z)
	m.position=pos
	m.material_override=StandardMaterial3D.new()
	m.material_override.emission_enabled=true
	m.material_override.emission=Color(.41,.45,.46)
	unit.add_child(m)
	return m

func block(id:String,x:float,z:float,w:float,d:float,h:float,kind=0,base=0.):
	var m=MeshInstance3D.new()
	m.name=id
	m.position=Vector3(x,base+h*.5,z)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var col=CollisionShape3D.new()
	if kind==0:
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(w,h,d)
		col.shape=BoxShape3D.new()
		col.shape.size=m.mesh.size
	else:
		m.mesh=CylinderMesh.new()
		m.mesh.top_radius=w/2 if kind==1 else .04
		m.mesh.bottom_radius=w/2
		m.mesh.height=h
		m.mesh.radial_segments=16
		col.shape=CylinderShape3D.new()
		col.shape.radius=w/2
		col.shape.height=h
	frame.add_child(m)
	if base==0.:
		col.position=m.position
		frame.add_child(col)
	else: col.free()

func _ready():
	capture="--capture" in OS.get_cmdline_user_args()
	add_child(land)
	add_child(foundation)
	frame.position.y=foundation.HEIGHT
	add_child(frame)
	frame.name="GuildFrame"
	block("Hall",0,-17.5,25.2,10.5,10.5)
	block("Nave",0,-15.75,7,10.55,13.8)
	block("Tower",-12.16,-14.7,6.03,6,15,1)
	block("Spire",-12.16,-14.7,6.6,6,7,2,15)
	block("Bay",12.12,-15.,7,7,6,1)
	block("BayRoof",12.12,-15.,7,7,3.7,2,6)
	block("Ridge",0,-20.,27.,3.,3.2,0,10.5)
	block("Chimney",12.,-20.,1.6,1.6,4.,0,13.)
	hall.texture=preload("res://Guild.png")
	hall.pixel_size=.0215
	hall.offset=Vector2(0,458)
	hall.rotation_degrees.x=-42
	hall.position=Vector3(0,.035+foundation.HEIGHT,-10)
	hall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader=preload("res://facade.gdshader")
	paint.set_shader_parameter("artwork",hall.texture)
	paint.set_shader_parameter("clouds",preload("res://wind.png"))
	hall.material_override=paint
	add_child(hall)
	add_child(sun)
	sun.rotation_degrees=Vector3(-55,-73,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=88.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur=2.8
	sun.shadow_normal_bias=.35
	sun.shadow_bias=.024
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees.x=-42
	camera.current=true
	add_child(unit)
	unit.position=Vector3(-3.05,0,-4.65)
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.49
	shape.shape.height=3.
	shape.position.y=1.5
	unit.add_child(shape)
	oval(Vector3(0,2.65,0),Vector3(.67,.35,.68))
	oval(Vector3(0,1.7,0),Vector3(.77,.71,.51))
	for s in [-1,1]:
		oval(Vector3(.17*s,.69,0),Vector3(.33,.68,.32))
		oval(Vector3(.17*s,.13,.09),Vector3(.33,.13,.56))
		oval(Vector3(.42*s,1.78,0),Vector3(.26,.54,.28)).rotation.z=.16*s
	if capture: shots()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_M: mode=1-mode
			KEY_R: unit.position=Vector3(-3.05,0,-4.65)
			KEY_T: frame.visible=not frame.visible and hall.visible
			KEY_B:
				hall.visible=not hall.visible
				frame.visible=hall.visible
				frame.collision_layer=1 if hall.visible else 0
			KEY_F: passing=not passing
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(13.,zoom-1.)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(34.,zoom+1.)

func _physics_process(dt):
	var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if not capture:
		unit.velocity=Vector3(v.x,0,v.y).normalized()*(7.3 if Input.is_key_pressed(KEY_SHIFT) else 4.65)
		unit.move_and_slide()
	unit.position.x=clampf(unit.position.x,-24,24)
	unit.position.z=clampf(unit.position.z,-32,17)
	var p=Vector2(unit.position.x,unit.position.z)
	unit.position.y=lerpf(unit.position.y,Land.y_at(p)+foundation.at(p),minf(1.,dt*22.))
	foundation.mat.set_shader_parameter("clock",clock)
	foundation.mat.set_shader_parameter("occupied",float(hall.visible))
	if not capture and not passing: clock+=dt
	land.update(p,dt,clock)
	paint.set_shader_parameter("clock",clock)
	fade=move_toward(fade,.26 if absf(p.x)<16. and p.y< -16 else 1.,dt*4.)
	paint.set_shader_parameter("opacity",fade)
	camera.size=zoom if mode==0 else 17.
	camera.position=(Vector3(0,5.2,-10) if zoom==20. and capture else Vector3(0,11.45,-10) if mode==0 else unit.position+Vector3.UP*.65)+camera.basis.z*54.

func shots():
	for n in ["day","base","detail","follow","cloud"]:
		frame.visible=n!="base"
		hall.visible=frame.visible
		zoom=20. if n=="detail" else 28.
		if n=="detail": mode=0
		mode=1 if n=="follow" else 0
		if n=="cloud": clock=1.5
		for k in 5: await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://../"+n+".png"))
		print("SHOT ",n)
	print("HEIGHTS ",foundation.at(Vector2(0,-8)), " ",foundation.at(Vector2(0,-7.1)), " ",foundation.at(Vector2(0,-6.65)), " ",foundation.at(Vector2(0,-6.05)))
	var hit=unit.move_and_collide(Vector3(0,0,-7),true)
	print("GATE_COLLISION ",hit!=null)
	for test in [[Vector3(-19,0,-14.7),Vector3(6,0,0)],[Vector3(19,0,-15),Vector3(-6,0,0)],[Vector3(0,0,-26),Vector3(0,0,6)],[Vector3(-19,0,-26),Vector3(38,0,0)],[Vector3(-19,0,-8),Vector3(38,0,0)]]:
		unit.position=test[0]
		print("PROBE ",test[0]," ",unit.move_and_collide(test[1],true)!=null)
	get_tree().quit()


