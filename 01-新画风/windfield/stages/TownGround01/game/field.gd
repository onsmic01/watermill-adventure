extends Node3D
const Land=preload("res://land.gd")
var land=Land.new()
var camera=Camera3D.new()
var unit=CharacterBody3D.new()
var sun=DirectionalLight3D.new()
var passing=false
var clock=18.
var mode=0
var zoom=29.
var capture=false
func oval(pos,size):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.scale=Vector3(size.x,size.y*2.,size.z)
	m.position=pos
	m.material_override=StandardMaterial3D.new()
	m.material_override.emission_enabled=true
	m.material_override.emission=Color(.26,.28,.29)
	unit.add_child(m)
	return m


func _ready():
	capture="--capture" in OS.get_cmdline_user_args()
	add_child(land)
	add_child(sun)
	sun.rotation_degrees=Vector3(-55,-55,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=95.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur=2.5
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees.x=-42
	camera.current=true
	add_child(unit)
	unit.position=Vector3(-4,0,12.7)
	oval(Vector3(0,2.65,0),Vector3(.67,.35,.68))
	oval(Vector3(0,1.7,0),Vector3(.77,.71,.51))
	for s in [-1,1]:
		oval(Vector3(.17*s,.69,0),Vector3(.33,.68,.32))
		oval(Vector3(.17*s,.13,.09),Vector3(.33,.13,.56))
		var arm=oval(Vector3(.42*s,1.78,0),Vector3(.26,.54,.28))
		arm.rotation.z=.16*s
	if capture: shots()
func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_M: mode=1-mode
			KEY_R: unit.position=Vector3(-4,0,12.7)
			KEY_F: passing=not passing
			KEY_H: unit.visible=not unit.visible
			KEY_1: unit.position=Vector3(-8,0,10.5); mode=1
			KEY_2: unit.position=Vector3(.3,0,12); mode=1
			KEY_3: unit.position=Vector3(-11,0,16); mode=1
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(9.,zoom-1.);mode=0
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(37.,zoom+1.);mode=0
func _physics_process(dt):
	var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if not capture:
		unit.position+=Vector3(v.x,0,v.y).normalized()*(7.3 if Input.is_key_pressed(KEY_SHIFT) else 4.65)*dt
		if not passing: clock+=dt
	unit.position.x=clampf(unit.position.x,-25,25)
	unit.position.z=clampf(unit.position.z,-6,27)
	var p=Vector2(unit.position.x,unit.position.z)
	unit.position.y=Land.y_at(p)
	land.update(p,dt,clock)
	camera.size=zoom if mode==0 else 17.
	camera.position=(Vector3(0,.65,10) if mode==0 and zoom>24 else unit.position+Vector3.UP*.65)+camera.basis.z*54.
func shots():
	for n in ["all","street","square","edge"]:
		match n:
			"street": unit.position=Vector3(-7,0,10.5); zoom=14.
			"square": unit.position=Vector3(.75,0,12); zoom=17.
			"edge": unit.position=Vector3(-12.2,0,17.9); zoom=9.8
		for k in 5: await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://../"+n+".png"))
		print("SHOT ",n," ",unit.position)
	get_tree().quit()

