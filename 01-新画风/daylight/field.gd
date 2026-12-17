extends Node3D
const Plots=preload("res://plots.gd")
const Land=preload("res://land.gd")
var land:=Land.new()
var camera:=Camera3D.new()
var actor=preload("res://CharacterPaperDoll.gd").new()
var hero:=Sprite3D.new()
const START=Vector2(-6,11)
var p:=START
var facing:=Vector2.RIGHT
var follow:=START
var zoom:=17.
var clock:=0.
var step:=0
var prev_time:=0
var frames:Array[float]=[]
var testing:=false
var movie:=false
var report:=""
var wind_on:=true
var survey:=false
var check_grass:=false
var stats:=Label.new()
var overview:=preload("res://overview.gd").new()
var map_open:=false
var message:=Label.new()
var message_time:=0.
func _ready():
	testing="--review" in OS.get_cmdline_user_args()
	movie="--film" in OS.get_cmdline_user_args()
	if testing: report=OS.get_environment("FIELD_REVIEW")
	add_child(land)
	check_grass="--grass-check" in OS.get_cmdline_user_args()
	survey="--ridge-shots" in OS.get_cmdline_user_args()
	if not (testing or survey or check_grass): Plots.restore()
	Plots.sync(land.mats)
	land.trail.fill(p)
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
	hero.rotation_degrees.x=Land.ANGLE-90.
	hero.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hero.shaded=false
	# Keep the lower 10 pixels at the feet depth-tested. The uphill bank
	# must not intersect the head of this camera-facing paper doll.
	const CUT=74
	var boots:=Sprite3D.new()
	boots.texture=hero.texture
	boots.pixel_size=hero.pixel_size
	boots.texture_filter=hero.texture_filter
	boots.region_enabled=true
	boots.region_rect=Rect2(0,CUT,128,112-CUT)
	boots.offset=Vector2(0,28-CUT*.5)
	hero.region_enabled=true
	hero.region_rect=Rect2(0,0,128,CUT)
	hero.offset=Vector2(0,84-CUT*.5)
	hero.no_depth_test=true
	hero.add_child(boots)
	add_child(hero)

	var ui:=CanvasLayer.new()
	add_child(ui)
	ui.add_child(stats)
	ui.add_child(overview)
	ui.add_child(message)
	message.add_theme_font_override("font",overview.face)
	message.add_theme_font_size_override("font_size",16)
	message.add_theme_stylebox_override("normal",overview.style)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	message.offset_left=-177
	message.offset_right=177
	message.offset_top=-58
	message.offset_bottom=-22
	if not (testing or survey or check_grass):
		message.text="M  查看河谷全景      /      B  切换地基"
		message_time=6.
	stats.position=Vector2(22,18)
	stats.add_theme_constant_override("outline_size",5)
	stats.hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	move_camera(1.)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_M: map_open=not map_open
			KEY_R:
				p=START
				follow=p
				land.trail.fill(p)
			KEY_B,KEY_1,KEY_2,KEY_3:
				Plots.toggle(e.keycode)
				Plots.sync(land.mats)
				var visible_sites:=PackedStringArray()
				for i in Plots.SITES.size():
					if Plots.enabled&(1<<i): visible_sites.append(overview.TITLES[i])
				message.text="已恢复全部草地" if visible_sites.is_empty() else "地基预览    "+"  ·  ".join(visible_sites)
				message_time=2.6
			KEY_G: land.tall=not land.tall
			KEY_F: wind_on=not wind_on
			KEY_H:
				hero.visible=not hero.visible
				land.trail.fill(p if hero.visible else Vector2(100.,100.))
			KEY_F3: stats.visible=not stats.visible
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(10.,zoom-1.)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(22.,zoom+1.)

func frame_valley():
	camera.rotation_degrees.x=-36.
	camera.size=53.4
	camera.position=Vector3(0,5.,0)+camera.basis.z*70.

func move_camera(dt:float):
	overview.visible=map_open and hero.visible
	if map_open:
		frame_valley()
		overview.locate(camera,Land.point(p))
		return
	if camera.rotation_degrees.x > -40.:
		camera.rotation_degrees.x=-Land.ANGLE
		camera.size=zoom
		follow=p
	follow=follow.lerp(p,1.-exp(-dt*8.))
	camera.size=lerpf(camera.size,zoom,1.-exp(-dt*8.))
	var extents:=get_viewport().get_visible_rect().size
	var half_width:=camera.size*.5*extents.x/extents.y
	var target:=follow.clamp(Vector2(half_width-47.,-29.),Vector2(47.-half_width,29.))
	camera.position=Vector3(target.x,Land.y_at(follow)+.65,target.y)+camera.basis.z*54.

func travel(origin:Vector2,move:Vector2,dt:float,run:bool)->Vector2:
	var wading:=smoothstep(.025,.55,Land.River.immersion(origin))
	var stride:=move*dt*(7.3 if run else 4.65)*(1.-.48*wading)
	# Maintain travel speed along the surface, including steep grassy banks.
	var rise:=Land.y_at(origin+stride)-Land.y_at(origin)
	if stride.length_squared()>0.:
		stride*=stride.length()/sqrt(stride.length_squared()+rise*rise)
	return (origin+stride).clamp(Vector2(-35,-32),Vector2(35,32))

func _process(delta:float):
	var dt:=minf(.05,delta)
	message_time=maxf(message_time-delta,0.)
	message.visible=message_time>0 and not map_open and hero.visible
	message.modulate.a=minf(1.,message_time*2.)
	var move:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if move==Vector2.ZERO:
		move=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var run:=Input.is_key_pressed(KEY_SHIFT)
	if map_open or survey or check_grass: move=Vector2.ZERO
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
	p=travel(p,move,dt,run)
	if move!=Vector2.ZERO: facing=move
	actor.set_direction(facing)
	actor.gait="idle" if move==Vector2.ZERO else "run" if run else "walk"
	actor.advance(0. if check_grass else dt*1.34)
	hero.position=Land.point(p)+Vector3.UP*.06
	move_camera(dt)
	land.update(p if hero.visible else Vector2(100.,100.),dt,clock)
	if survey: survey_frame()
	if check_grass: check_coverage()
	if stats.visible: stats.text="%d FPS    /    HEIGHT %.2f    /    WIND %s"%[Engine.get_frames_per_second(),Land.y_at(p),"ON" if wind_on else "OFF"]
	if movie and step%4==0 and step<=256: snap(step)
	if testing and "--capture" in OS.get_cmdline_user_args() and step in [35,105,167,265,345]: snap(step)
	if testing and step==390:
		verify_route()
		verify_river()
		frames.sort()
		print("MEADOW_TEST fps=",1000.*frames.size()/frames.reduce(func(a,b):return a+b,0.)," p95_ms=",frames[int(frames.size()*.95)]," gpu=",RenderingServer.get_video_adapter_name()," trail recovered=",land.trail[7].distance_to(p)<.01)
		get_tree().quit()

# Compare identical uphill poses with and without foreground vegetation.
func check_coverage():
	step+=1
	var sample:=int((step-1)/4.0)
	var phase:=(step-1)%4
	if phase==0:
		camera.size=10.
		p=Vector2(1.5,3.0-sample*.4) if sample<12 else Vector2(0,13.-(sample-12)*.4)
		facing=Vector2.UP
		follow=p
		zoom=10.
		land.trail.fill(p)
	clock=1.1
	if phase>=2:
		for tile in land.grass_tiles: tile.visible=phase==2
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		img.get_region(Rect2(img.get_width()/2-70,img.get_height()/2-110,140,180)).save_png(OS.get_environment("FIELD_REVIEW")+"/test%d-%d.png"%[sample,phase])
		if sample==23 and phase==3: get_tree().quit()

func snap(id:int):
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if movie and id%4==0:
		img.resize(768,432,Image.INTERPOLATE_BILINEAR)
		img.save_png(report+"/motion/%03d.png"%id)
	else: img.save_png(report+"/field%d.png"%id)

# River, paths, uphill occlusion, and removable foundation previews.
func survey_frame():
	step+=1
	if step==1:
		report=OS.get_environment("FIELD_REVIEW")
		clock=2.2
	if step==73:
		Plots.enabled=7
		Plots.sync(land.mats)
	if step>96:
		map_open=true
		hero.show()
		move_camera(1.)
	elif step<=12 or step>84:
		hero.hide()
		land.update(Vector2(100,100),0.,clock)
		land.trail.fill(Vector2(100,100))
		frame_valley()
	else:
		camera.rotation_degrees.x=-Land.ANGLE
		hero.show()
		if step<=24: p=START
		elif step<=36: p=Vector2(-15.,17.)
		elif step<=48: p=Vector2(-18.5,-2.)
		elif step<=60: p=Vector2(-4.8,12.5)
		elif step<=72:
			p=Vector2(0.,12.)
			facing=Vector2.UP
		else:
			p=Vector2(0.,.9)
			facing=Vector2.RIGHT
		zoom=10. if step>48 and step<=60 else 12. if step>24 and step<=36 else 17.
		follow=p
		land.trail.fill(p)
		move_camera(1.)
	if step in [12,24,36,48,60,72,84,96,108]:
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		var err:=img.save_png(report+"/ridge%d.png"%step)
		print("RIDGE ",step," ",img.get_size()," ",error_string(err))
		if step==108: get_tree().quit()


# Exercise the same movement used by keyboard input in both directions.
func verify_route():
	var route:=[Vector2(-24,20),Vector2(-11,16),START,Vector2(-9,5),Vector2(-6,1),
		Vector2(6,-2),Vector2(12,-7),Vector2(9,-14),Vector2(14,-19),Vector2(24,-20)]
	var cursor:Vector2=route.front()
	var low:=Land.y_at(cursor)
	var summit:=low
	for downhill in [false,true]:
		for target:Vector2 in route:
			var count:=0
			while cursor.distance_to(target)>.13:
				var next:=travel(cursor,cursor.direction_to(target),1./60.,downhill)
				if count>1000 or Land.point(next).distance_to(Land.point(cursor))>.14:
					push_error("Blocked route or height jump at %s"%cursor)
					return
				cursor=next
				count+=1
		if not downhill: summit=Land.y_at(cursor)
		route.reverse()
	if summit-low<9. or cursor.distance_to(route.front())>.14:
		push_error("Incomplete hill crossing")
		return
	print("RIDGE_TEST walk up and run down OK, elevation gain=",summit-low)

func verify_river():
	var last:=INF
	for i in 769:
		var z:float=i*.125-48.
		var s:=Land.River.section(z)
		if s.z>last+.0001 or s.y<1. or Land.y_at(Vector2(s.x,z))>=s.z:
			push_error("Invalid channel profile at z=%f"%z)
			return
		last=s.z
	for z in [-23.,-2.,17.]:
		var s:=Land.River.section(z)
		var origin:=Vector2(s.x,z)
		if Land.River.immersion(origin)>.15:
			push_error("Ford too deep")
			return
		for dir in [Vector2.LEFT,Vector2.RIGHT]:
			var walker:Vector2=origin-dir*(s.y+2.)
			for i in 300:
				walker=travel(walker,dir,1./60.,false)
				if (walker-origin).dot(dir)>s.y+1.: break
			if (walker-origin).dot(dir)<=s.y:
				push_error("Crossing failed")
				return
	var test_point:=Vector2(-14.,10.)
	if travel(test_point,Vector2.RIGHT,.05,false).distance_to(test_point)>.15:
		push_error("Deep water speed unchanged")
		return
	for i in Plots.SITES.size():
		var s:=Plots.SITES[i]
		var tile:=Vector2(s.x+s.z*.8,s.y-s.w*.8)
		var before:=Land.y_at(tile)
		Plots.enabled=1<<i
		var top:=Land.y_at(tile)
		Plots.enabled=0
		if absf(top-Plots.LEVELS[i])>.001 or Land.y_at(tile)!=before:
			push_error("Foundation grade or removal failed")
			return
	print("RIVER_TEST downstream, 3 fords both ways, wading and 3 reversible sites OK")
