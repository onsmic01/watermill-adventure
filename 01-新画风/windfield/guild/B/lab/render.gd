extends SceneTree
func _initialize():
	run.call_deferred()
func oval(parent,pos,size):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.scale=Vector3(size.x,size.y*2.,size.z)
	m.position=pos
	parent.add_child(m)
	return m
func run():
	var vp=SubViewport.new()
	vp.size=Vector2i(2560,1440)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("d5e8ff")
	cam.environment.ambient_light_energy=.56
	var sun=DirectionalLight3D.new()
	vp.add_child(sun)
	sun.rotation_degrees=Vector3(-46,-34,0)
	sun.light_color=Color("fff0d9")
	sun.light_energy=.39
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=95
	sun.shadow_bias=.027
	sun.shadow_normal_bias=.48
	var hall=load("res://Guild.glb").instantiate()
	vp.add_child(hall)
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(64,64)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=load("res://Meadow.png")
	mat.roughness=1.
	mat.albedo_color=Color('dce5df')
	floor_mesh.material_override=mat
	vp.add_child(floor_mesh)
	var unit=Node3D.new()
	vp.add_child(unit)
	unit.position=Vector3(-1.44,0,8.38)
	oval(unit,Vector3(0,2.65,0),Vector3(.67,.35,.68))
	oval(unit,Vector3(0,1.7,0),Vector3(.77,.71,.51))
	for s in [-1,1]:
		oval(unit,Vector3(.17*s,.69,0),Vector3(.33,.68,.32))
		oval(unit,Vector3(.17*s,.13,.09),Vector3(.33,.13,.56))
		var arm=oval(unit,Vector3(.42*s,1.78,0),Vector3(.26,.54,.28))
		arm.rotation.z=.16*s
	for shot in ["day","play","follow","front","clear","shade"]:
		var center=Vector3(0,6.42,0)
		cam.size=23.6
		cam.rotation_degrees=Vector3(-42,0,0)
		if shot=="play":
			cam.size=17.
			center=Vector3(0,3.7,2.9)
		if shot=="follow":
			cam.size=17.
			center=unit.position+Vector3.UP*.65
		if shot=="front":
			cam.rotation_degrees=Vector3(-10,-17,0)
			cam.size=24.
			floor_mesh.visible=false
			center=Vector3(0,9.36,0)
		if shot=="clear":
			floor_mesh.visible=false
			unit.visible=false
		if shot=="shade":
			floor_mesh.visible=true
			unit.visible=true
			sun.light_energy=.10
			cam.environment.ambient_light_color=Color("bfdbf1")
			cam.environment.ambient_light_energy=.61
		cam.position=center+cam.basis.z*46
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		print(shot," ",img.get_used_rect())
		img.save_png(ProjectSettings.globalize_path("res://../release/"+shot+".png"))
	quit()




