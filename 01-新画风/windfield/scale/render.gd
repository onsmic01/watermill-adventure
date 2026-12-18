extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var vp=SubViewport.new()
	vp.size=Vector2i(1920,1080)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("fff4e2")
	cam.environment.ambient_light_energy=.41
	var sun=DirectionalLight3D.new()
	vp.add_child(sun)
	sun.rotation_degrees=Vector3(-43,-32,0)
	sun.light_energy=0.61
	sun.shadow_enabled=true
	var people=[]
	for who in ["Luna","Rowan"]:
		var model=load("res://heroes/"+who+"-Quest.glb").instantiate()
		vp.add_child(model)
		model.scale=Vector3.ONE*1.65
		var anim=model.find_children("*","AnimationPlayer")[0]
		anim.play("Idle")
		anim.advance(0)
		anim.pause()
		var rig=model.find_children("*","Skeleton3D")[0]
		if who=="Luna":
			for bone in ["Head","Hand.L","Hand.R"]:
				rig.set_bone_pose_scale(rig.find_bone(bone),Vector3.ONE*(0.9025 if bone=="Head" else 0.9))
		people.append(model)
	for view in range(6):
		var center=Vector3(0,5,0)
		cam.size=13.8
		cam.rotation_degrees=Vector3.ZERO
		var props=[]
		for i in range(5):
			var file=["01_Cottage","02_Inn","03_Gate","04_Fence","05_Steps"][i]
			var obj=load("res://Kit/"+file+".glb").instantiate()
			vp.add_child(obj)
			props.append(obj)
			obj.visible=(view==i or (view==5 and i==0))
			if view==0: cam.size=9.6; center.y=3.75
			if view==1: cam.size=14.6; center.y=6.17
			if view==2: cam.size=8.2; center.y=3.3
			if view==3 or view==4: cam.size=5.36; center.y=1.8
			if view==4: cam.rotation_degrees=Vector3(-24,-30,0)
			if view==5: cam.rotation_degrees=Vector3(-42,0,0);cam.size=17;center.y=2.2
		people[0].position=Vector3([-1.65,-1.9,-.95,-3.31,-2.92,-1.8][view],0,[5.42,7.42,1.4,.1,0,5.7][view])
		people[1].position=Vector3([.0,0,.95,3.31,2.92,0][view],0,[5.42,7.42,1.4,.1,0,5.7][view])
		cam.position=center+cam.basis.z*48
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		print(view," ",img.get_used_rect())
		img.save_png(ProjectSettings.globalize_path("res://view%d.png"%view))
		for p in props: p.queue_free()
	quit()

