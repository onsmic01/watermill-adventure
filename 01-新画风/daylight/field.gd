extends Node3D
const Land=preload("res://land.gd")
var land:=Land.new()
var camera:=Camera3D.new()
var actor=preload("res://CharacterPaperDoll.gd").new()
var hero:=Sprite3D.new()
var p:=Vector2.ZERO
var facing:=Vector2.RIGHT
var follow:=Vector2.ZERO
var zoom:=17.
var clock:=0.
var step:=0
var prev_time:=0
var frames:Array[float]=[]
var testing:=false
var movie:=false
var report:=""
var wind_on:=true
var dust:=MultiMeshInstance3D.new()
var stats:=Label.new()
func _ready():
	testing="--review" in OS.get_cmdline_user_args()
	movie="--film" in OS.get_cmdline_user_args()
	if testing: report=OS.get_environment("FIELD_REVIEW")
	add_child(land)
	make_dust()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=zoom
	camera.rotation_degrees.x=-Land.ANGLE
	add_child(camera)
	camera.current=true
	var sv:=SubViewport.new()
	sv.size=Vector2i(128,112)
	sv.transparent_bg=true
	sv.snap_2d_transforms_to_pixel=true
	sv.snap_2d_vertices_to_pixel=true
	sv.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.add_child(actor)
	actor.position=Vector2(64,84)
	actor.equip_part("coat","forest")
	actor.equip_part("cape","ruby")
	actor.equip_part("off","bow")
	hero.texture=sv.get_texture()
	hero.pixel_size=.030
	hero.offset=Vector2(0,28)
	hero.rotation_degrees.x=Land.ANGLE-90.
	hero.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero.shaded=false
	add_child(hero)

	var ui:=CanvasLayer.new()
	add_child(ui)
	ui.add_child(stats)
	stats.position=Vector2(22,18)
	stats.add_theme_constant_override("outline_size",5)
	stats.hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	move_camera(1.)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_R:
				p=Vector2.ZERO
				follow=p
				land.trail.fill(p)
			KEY_G: land.tall=not land.tall
			KEY_F: wind_on=not wind_on
			KEY_H: hero.visible=not hero.visible
			KEY_F3: stats.visible=not stats.visible
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(10.,zoom-1.)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(22.,zoom+1.)

func move_camera(dt:float):
	follow=follow.lerp(p,1.-exp(-dt*8.))
	camera.size=lerpf(camera.size,zoom,1.-exp(-dt*8.))
	camera.position=Land.point(follow)+camera.basis.z*54.+Vector3.UP*.65

func _process(delta:float):
	var dt:=minf(.05,delta)
	var move:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if move==Vector2.ZERO:
		move=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var run:=Input.is_key_pressed(KEY_SHIFT)
	if testing:
		dt=1./60.
		step+=1
		var now:=Time.get_ticks_usec()
		if step>45: frames.append((now-prev_time)*.001)
		prev_time=now
		move=Vector2.ZERO
		if step>64 and step<=169: move=Vector2(.96,.28)
		if step>169 and step<=211: move=Vector2.UP
		run=step>105
		if step==310: land.tall=false
		if step==280: wind_on=false
		if step==350: wind_on=true
	land.gust=move_toward(land.gust,float(wind_on),dt*2.)
	clock+=dt*land.gust
	p=(p+move*dt*(7.3 if run else 4.65)).clamp(Vector2(-23,-29),Vector2(23,29))
	if move!=Vector2.ZERO: facing=move
	actor.set_direction(facing)
	actor.gait="idle" if move==Vector2.ZERO else "run" if run else "walk"
	actor.advance(dt*1.34)
	hero.position=Land.point(p)+Vector3.UP*.06
	move_camera(dt)
	land.update(p,dt,clock)
	drift()
	if stats.visible: stats.text="%d FPS    /    WIND %s"%[Engine.get_frames_per_second(),"ON" if wind_on else "OFF"]
	if movie and step%4==0 and step<=256: snap(step)
	if testing and "--capture" in OS.get_cmdline_user_args() and step in [35,105,167,265,345]: snap(step)
	if testing and step==390:
		frames.sort()
		print("MEADOW_TEST fps=",1000.*frames.size()/frames.reduce(func(a,b):return a+b,0.)," p95_ms=",frames[int(frames.size()*.95)]," gpu=",RenderingServer.get_video_adapter_name()," trail recovered=",land.trail[7].distance_to(p)<.01)
		get_tree().quit()

func snap(id:int):
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if movie and id%4==0:
		img.resize(768,432,Image.INTERPOLATE_BILINEAR)
		img.save_png(report+"/motion/%03d.png"%id)
	else: img.save_png(report+"/field%d.png"%id)


# Sparse airborne seeds, not fixed scene props.
func make_dust():
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.082,.033)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("fffbd9")
	mesh.material=mat
	dust.multimesh=MultiMesh.new()
	dust.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	dust.multimesh.mesh=mesh
	dust.multimesh.instance_count=76
	add_child(dust)

func drift():
	for i in dust.multimesh.instance_count:
		var t:=clock+i*47.6
		var x:=wrapf(i*37.71+clock*(1.25+.35*sin(i*22.))+sin(t)*.32-follow.x,-22.,22.)+follow.x
		var z:=wrapf(i*19.27-clock*.48+.24*cos(t)-follow.y,-21.,21.)+follow.y
		var scale_factor:=.12+.88*pow(.5+.5*sin(t*1.6),2.)
		var b:=camera.basis*Basis(Vector3.BACK,.55+.32*sin(t*3.))
		var pos:=Land.point(Vector2(x,z))+Vector3.UP*(1.65+.94*sin(t*.8))
		dust.multimesh.set_instance_transform(i,Transform3D(b.scaled(Vector3.ONE*scale_factor),pos))
