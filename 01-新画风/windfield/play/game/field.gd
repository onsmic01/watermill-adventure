extends Node3D
const Plots=preload("res://plots.gd")
const Land=preload("res://land.gd")
var land:=Land.new()
var camera:=Camera3D.new()
var hero:=preload("res://figure.gd").new()
const Forest=preload("res://forest.gd")
const START=Vector2(-6,11)
var p:=START
var facing:=Vector2(.46,.89)
var follow:=START
var zoom:=17.
const Guild=preload("res://guild.gd")
var hall:Guild
const Mill=preload("res://wind_hall.gd")
var mill:Mill
var market
var street:=preload("res://market_study/street.gd").new()

var cycle:=preload("res://cycle.gd").new()
var clock:=0.
var step:=0
var prev_time:=0
var frames:Array[float]=[]
var bank_shots:=false
var east_shots:=false
var testing:=false
var movie:=false
var ford_film:=false
var report:=""
var wind_on:=true
var survey:=false
var check_grass:=false
var stats:=Label.new()
var show_fps=false
var overview:=preload("res://overview.gd").new()
var compass:=preload("res://compass.gd").new()
var weather:=preload("res://weather.gd").new()
var foley:=preload("res://foley.gd").new()
var admin:=preload("res://admin.gd").new()
var map_open:=false:
	set(value):
		map_open=value
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value or admin.visible else Input.MOUSE_MODE_HIDDEN
const WALK_MIN=Vector2(-70,Land.River.NORTH)
const WALK_MAX=Vector2(Land.EAST,Land.LIMIT.y)
var forest_view:=false
var landscape_view:=false
var town_view:=false
var message:=Label.new()
var message_time:=0.
var studio
var cursor_position:=Vector2.INF
const STUDIO_PATH="res://studio.gd"
var has_studio:=ResourceLoader.exists(STUDIO_PATH)
var lab
var soft_edges:=preload("res://soft_edges.gd").new()
const RUN_RATE:=1.10
const RUN_SPEED:=7.3*RUN_RATE*preload("res://figure.gd").SIZE_FACTOR
const WALK_RATE:=.8
const WALK_SPEED:=4.65*WALK_RATE*preload("res://figure.gd").SIZE_FACTOR
var stopping_balance:=false
var run_tap_pending:=false
var run_tap_time:=-1.
var run_tap_weight:=0.

func update_run_tap(dt:float, stationary:bool):
	# Consume the press even when released between two rendered frames.
	if run_tap_pending and stationary and run_tap_time<0. and hero.player.current_animation=="Idle":
		stopping_balance=false
		hero.footing.tap_mirror=false
		run_tap_time=0.
		run_tap_weight=1.
	run_tap_pending=false
	if run_tap_time>=0.:
		run_tap_time+=dt
		if not stationary or run_tap_weight<1.:
			run_tap_weight=move_toward(run_tap_weight,0.,dt/.12)
		if run_tap_time>=(.96 if stopping_balance else 1.20) or run_tap_weight<=0.:
			cancel_run_tap()
	hero.footing.run_stop=stopping_balance
	hero.footing.tap_time=run_tap_time
	hero.footing.tap_weight=run_tap_weight*smoothstep(.12,.222,run_tap_time) if stopping_balance else run_tap_weight

func cancel_run_tap():
	stopping_balance=false
	run_tap_pending=false
	run_tap_time=-1.
	run_tap_weight=0.
	hero.footing.tap_weight=0.


func finish_stride(dt:float)->bool:
	var player=hero.player
	var id:String=player.current_animation
	if id in hero.RUN_IDS:
		cancel_run_tap()
		# Choose the leading ankle, including during walk-to-run blends.
		var left:=hero.rig.get_bone_global_pose(hero.shoes[0]).origin
		var right:=hero.rig.get_bone_global_pose(hero.shoes[2]).origin
		id="RunStopL" if left.z>=right.z else "RunStopR"
		player.speed_scale=1.
		player.play(id,.105)
	elif id not in ["RunStopL","RunStopR"] or not player.is_playing():
		return false
	var before:float=player.current_animation_position
	var after:float=minf(before+dt,player.current_animation_length)
	var advance:float=hero.stop_distance(after)-hero.stop_distance(before)
	if advance>0.:
		p=travel(p,facing,advance/RUN_SPEED,true)
	hero.position=Land.point(p)
	hero.footing.restore()
	player.advance(after-before)
	for hand in 2:
		hero.hands.set_blend_shape_value(hand,hero.RUN_GRIP*(1.-smoothstep(.03,.37,after)))
	hero.footing.fit(dt,id)
	# Once forward travel ends, blend the planted stride into the same
	# balance motion as a stationary Shift press. Lift the trailing foot.
	if after>=10./60.-.0001:
		stopping_balance=true
		hero.footing.tap_mirror=id=="RunStopL"
		run_tap_time=.12
		run_tap_weight=1.
		player.play("Idle",.145)
		player.advance(0.)
	return true

func movement_input()->Vector2:
	var move:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if move==Vector2.ZERO:
		move=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	return move

func _ready():
	testing="--review" in OS.get_cmdline_user_args()
	movie="--film" in OS.get_cmdline_user_args()
	ford_film="--ford-film" in OS.get_cmdline_user_args()
	if ford_film:
		p=Vector2(-19.6,17.8)
		follow=p
		zoom=10.
		report=OS.get_environment("FIELD_REVIEW")
	if testing: report=OS.get_environment("FIELD_REVIEW")
	add_child(land)
	add_child(foley)
	land.footfall.connect(foley.contact)
	check_grass="--grass-check" in OS.get_cmdline_user_args()
	survey="--ridge-shots" in OS.get_cmdline_user_args()
	bank_shots="--bank-shots" in OS.get_cmdline_user_args()
	east_shots=bank_shots or "--east-shots" in OS.get_cmdline_user_args()
	if east_shots:
		report=OS.get_environment("FIELD_REVIEW")
	if not (testing or survey or check_grass or ford_film or east_shots):
		Plots.restore()
		p=Land.TOWN
		town_view=false
		follow=p
		facing=Vector2(.18,.98)
	Plots.sync(land.mats)
	land.trail.fill(p)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=zoom
	camera.rotation_degrees.x=-Land.ANGLE
	add_child(camera)
	camera.current=true
	hero.shade_map=land.mats[0].get_shader_parameter("shade_map")
	hero.relief=land.mats[0].get_shader_parameter("relief")
	add_child(hero)
	add_child(soft_edges)
	for i in 2:
		land.mats[i].set_shader_parameter("actor_scale",hero.CHARACTER_SCALE)

	var ui:=CanvasLayer.new()
	add_child(ui)
	add_child(cycle)
	cycle.bind(land,compass)
	add_child(weather)
	weather.bind(land)
	weather.bind_sunlight(land)
	ui.add_child(stats)
	ui.add_child(overview)
	hall=Guild.new()
	add_child(hall)
	hall.install(land)
	overview.art.guild_art=hall.ink.get_shader_parameter("exterior")
	add_child(street)

	street.install(land,overview.art)
	foley.street=street
	overview.bind(land)
	ui.add_child(compass)
	compass.bind(overview)
	ui.add_child(message)
	admin.enabled="--admin" in OS.get_cmdline_user_args()
	ui.add_child(admin)
	admin.applied.connect(admin_apply)
	if has_studio: admin.add_studio_entry(start_studio)
	message.add_theme_font_size_override("font_size",16)
	message.add_theme_stylebox_override("normal",overview.style)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	message.offset_left=-211
	message.offset_right=211
	message.offset_top=-58
	message.offset_bottom=-22
	if not (testing or survey or check_grass or ford_film):
		message.text="P 广场全景     M 地图     F8 管理模式"

		message_time=6.
	stats.position=Vector2(22,50)
	stats.add_theme_constant_override("outline_size",5)
	stats.hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	move_camera(1.)

	if has_studio and ("--studio" in OS.get_cmdline_user_args() or "--art-play" in OS.get_cmdline_user_args()):
		start_studio(true)
	if "--ruins" in OS.get_cmdline_user_args() or "--north-road" in OS.get_cmdline_user_args():
		admin_apply(10,780,1)
		zoom=22.
		camera.size=zoom
		message.text="北区石路    N 周边全景    M 地图"
		message_time=4.
	elif has_studio and "--water-studio" in OS.get_cmdline_user_args():
		admin_apply(8,780,1)
		relocate(Vector2(271,-370))
		start_studio()
		studio.span=40.
		studio.view(0.)
		studio.change_tab(studio.WATER)
	elif "--east-homes" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 东街石拱廊"
		admin_apply(0,660,1)
		relocate(Vector2(348,-117))
		zoom=38.
		facing=Vector2.UP
		move_camera(0.)
		message.text="沿门口向前走进屋　　M 地图"
		message_time=4.
	elif "--market-street" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 冒险小镇 · 西北商街"
		admin_apply(0,660,1)
		relocate(Vector2(234.5,-154.5))
		zoom=16.
		facing=Vector2.DOWN
		move_camera(0.)
		message.text="沿台阶走进店铺　　P 广场全景"
		message_time=5.
	elif "--market-shops" in OS.get_cmdline_user_args():
		admin_apply(0,660,1)
		market=load("res://market_study/shop.gd").new()
		add_child(market)
		visit_shop(0)
	elif Mill.enabled():
		get_window().title="风吹原 · 风车大厅样楼"
		admin_apply(0,630,1)
		mill=Mill.new()
		add_child(mill)
		mill.build(land)
		relocate(Mill.site_point(Vector2(0,15.7)))
		town_view=false
		zoom=48.
		move_camera(1.)
		message_time=0.
	elif Guild.active():
		get_window().title="风吹原 · 冒险者公会"
		admin_apply(0,630,1)
		relocate(Guild.world(Vector2(0,8.1)))
		zoom=31.
		camera.size=zoom
		move_camera(1.)
		message_time=0.
	elif "--brush-trial" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 东部草甸 · 原风格"
		admin_apply(0,630,1)
		relocate(Vector2(706,-48))
		zoom=20.
		camera.size=zoom
		move_camera(1.)
		message_time=0.
	elif "--rock-study" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 东境岩地试作"
		admin_apply(0,620,1)
		relocate(Land.Study.CENTER)
		zoom=22.
		camera.size=zoom
		move_camera(1.)
		message_time=0.
	elif "--east-cliffs" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 望风崖与长风原"
		admin_apply(11,635,1)
		facing=Vector2(.86,.51)
		landscape_view=true
		move_camera(1.)
		message.text="望风崖    移动或 N 返回近景    M 地图"
		message_time=5.
	elif "--island" in OS.get_cmdline_user_args():
		admin_apply(9,830,1)
		zoom=22.
		camera.size=zoom
		message.text="N 周边全景    M 地图    F8 切换地点"

		message_time=5.
	elif "--north-valley" in OS.get_cmdline_user_args():
		admin_apply(7,780,1)
		zoom=22.
		camera.size=zoom
		message_time=0.
	elif "--east-stone" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 地图缩放与石碑透视"
		admin_apply(3,720,1)
		message_time=0.
	elif "--oak-forest" in OS.get_cmdline_user_args():
		get_window().title="风吹原 · 古橡林 · 全林地图"
		admin_apply(6,720,1)
		zoom=22.
		camera.size=zoom
		message.text="O 古橡林全景     M 地图     Tab 切换角色"

		message_time=6.
	if OS.get_cmdline_user_args().is_empty() or "--market-street" in OS.get_cmdline_user_args() or "--heroes" in OS.get_cmdline_user_args():
		lab=preload("res://lab.gd").new()
		ui.add_child(lab)
		lab.bind(self)
		get_window().title="风吹原 · 写实商街 · 罗文与露娜"
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		message.offset_top=-164
		message.offset_bottom=-128
		message.text="Tab 换人　Shift 跑　Ctrl 翻滚　走进店门自动透视　F2 实验室"
		message_time=7.
	if "--weather-preview" in OS.get_cmdline_user_args(): weather_preview()
	if "--weather-check" in OS.get_cmdline_user_args(): check_weather()
	if "--admin-check" in OS.get_cmdline_user_args(): check_admin()
	if "--cycle-check" in OS.get_cmdline_user_args(): check_cycle()
	if "--atlas-check" in OS.get_cmdline_user_args(): check_atlas()
	if "--town-check" in OS.get_cmdline_user_args(): verify_town()
	if '--plants' in OS.get_cmdline_user_args(): capture_plants()

func admin_apply(index:int,minutes:int,weather_index:int):
	weather.select_mode(weather_index)
	if index==0 and minutes<0: return
	if minutes>=0: cycle.hour=minutes/60.+.0000001
	if index>0:
		relocate([p,Land.TOWN,START,Vector2(158,-13),Vector2(-28,15.4),Vector2(1,-19),Forest.GLADE,Land.VALLEY,Land.PLATEAU,Land.River.ISLAND,Land.GORGE,Land.CAPE,Land.PLAIN,Land.PASS][index])
	town_view=false
	map_open=false
	move_camera(1.)

func visit_shop(i:int):
	market.build(i,land)
	relocate(market.arrival)
	town_view=false
	map_open=false
	facing=Vector2.UP
	hero.pose(p,facing,0.,false,0.)
	market.track(hero,p,clock,land.gust)
	move_camera(0.)
	get_window().title="风吹原 · "+market.NAMES[i]+"  |  1–4 切换建筑"
	message.text="1 酒馆　 2 武器铺　 3 药剂店　 4 杂货铺　 ·　滚轮缩放"
	message_time=5.

func relocate(point:Vector2):
	street.reset_room()
	if mill: mill.inside=false
	landscape_view=false
	forest_view=false
	p=point
	land.trail.fill(p)
	land.previous_feet=p
	cycle.span=Vector2.ZERO
	follow=p

func map_travel(screen:Vector2):
	teleport(overview.destination(screen))

func surface_hit(screen:Vector2)->Vector2:
	var ray:=camera.project_ray_normal(screen)
	var origin:=camera.project_ray_origin(screen)
	# Clip the picking ray to the terrain extent, including peaks above the old baseline.
	var start:=maxf(0.,maxf((land.surface_top-origin.y)/ray.y,(96.-origin.z)/ray.z))
	var end:=minf((-22.-origin.y)/ray.y,(Land.River.EDGE-origin.z)/ray.z)
	var point:=origin+ray*start
	var stride:=ray*(-.42/ray.y)
	for i in maxi(0,ceili((end-start)/stride.length())+1):
		var at:=Vector2(point.x,point.z)
		if point.y<=Land.sample_height(land.heights,at)+land.depth_at(at):
			for j in 8:
				stride*=.5
				at=Vector2(point.x,point.z)
				point+=stride if point.y>Land.sample_height(land.heights,at)+land.depth_at(at) else -stride
			return Vector2(point.x,point.z)
		point+=stride
	return Vector2.INF

func cliff_face(at:Vector2)->bool:
	if at.x<400.: return false
	var uv:=Vector2i(((at+Land.OFFSET)/Land.CELL).round())
	var cell:=land.heights.get_pixelv(uv.clamp(Vector2i.ZERO,land.heights.get_size()-Vector2i.ONE))
	return Vector2(cell.g,cell.b).length_squared()>1.21 or land.inside_recess(at,cell.r)

func teleport(point:Vector2)->bool:
	if not point.is_finite() or point!=point.clamp(WALK_MIN,WALK_MAX): return false
	if cliff_face(point): return false
	if market and not market.allowed(point,0.): return false
	if not street.can_land(point): return false
	for i in 5:
		var safe:=land.grove.slide(point)
		if hall: safe=hall.slide(safe)
		if mill: safe=mill.slide(safe)
		if studio: safe=studio.slide(safe)
		if safe.is_equal_approx(point): break
		point=safe.clamp(WALK_MIN,WALK_MAX)
	if not land.grove.slide(point).is_equal_approx(point) or (studio and not studio.slide(point).is_equal_approx(point)): return false
	relocate(point)
	town_view=false
	map_open=false
	message_time=0.
	move_camera(1.)
	return true

func travel_to_cursor(screen:Vector2):
	if map_open:
		map_travel(screen)
		return
	if compass.visible and screen.distance_to(compass.global_position)<85.: return
	if not teleport(surface_hit(screen)):
		message.text="目标超出可行走区域或被阻挡"
		message_time=2.

func start_studio(autoload_slot:=false):
	if not has_studio: return
	if street.homes.room.household>=0: p=street.homes.room.leave()
	if not studio:
		studio=load(STUDIO_PATH).new()
		add_child(studio)
		studio.bind(self)
	if autoload_slot:
		studio.recall_slot()
		if not studio.load_slot(false):
			admin_apply(2,840,1)
			studio.env.lock=true
	if studio.visible:
		studio.preview()
		return
	if "--art-play" not in OS.get_cmdline_user_args() or not autoload_slot:
		studio.toggle()

func _input(e):
	if lab and not admin.visible and not map_open and not (studio and studio.visible):
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_F4 and not e.alt_pressed and not lab.face_editor.visible:
				soft_edges.cycle()
				return
			if e.keycode==KEY_SHIFT and hero.visible and not lab.visible and lab.quick<0:run_tap_pending=true
			if e.keycode in [KEY_F2,KEY_TAB,KEY_M]:cancel_run_tap()
		if lab.control(e):return
		if lab.visible and not (e is InputEventKey and e.keycode in [KEY_ESCAPE,KEY_F11]):return
	if e is InputEventMouse: cursor_position=e.position
	if not cursor_position.is_finite(): cursor_position=get_viewport().get_mouse_position()
	if has_studio and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F9 and not map_open:
		if admin.visible: admin.close()
		start_studio()
		get_viewport().set_input_as_handled()
		return
	if studio and studio.visible:
		if studio.handle(e): get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F8 or (admin.visible and e.keycode==KEY_ESCAPE):
			if admin.visible: admin.close()
			else: admin.open(cycle.hour,weather.mode)
			get_viewport().set_input_as_handled()
			return
	if admin.visible: return
	if market and e is InputEventKey and e.pressed and not e.echo and e.keycode>=KEY_1 and e.keycode<=KEY_4:
		visit_shop(e.keycode-KEY_1)
		return
	if e is InputEventMouseMotion and not map_open:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_T and not e.ctrl_pressed:
		travel_to_cursor(cursor_position)
		get_viewport().set_input_as_handled()
		return
	if map_open and e is InputEventMouse:
		if overview.pointer(e): map_travel(e.position)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if map_open: map_open=false
				elif street.homes.room.household>=0: p=street.homes.room.leave()
				elif studio: studio.request_close()
				else: get_tree().quit()

			KEY_TAB:
				if lab:lab.swap()
				else:hero.switch_character()
			KEY_M:
				map_open=not map_open
				if map_open: foley.unfold()
			KEY_N:
				landscape_view=not landscape_view
				forest_view=false
				town_view=false
				map_open=false
			KEY_O:
				landscape_view=false
				forest_view=not forest_view
				town_view=false
				map_open=false
			KEY_P:
				landscape_view=false
				forest_view=false
				town_view=not town_view
				map_open=false
			KEY_B,KEY_1,KEY_3:
				Plots.toggle(e.keycode)
				Plots.sync(land.mats)
				var visible_sites:=PackedStringArray()
				for i in Plots.SITES.size():
					if Plots.enabled&(1<<i): visible_sites.append(overview.TITLES[i])
				message.text="已恢复全部草地" if visible_sites.is_empty() else "地基预览    "+"  ·  ".join(visible_sites)
				message_time=2.6
			KEY_F: wind_on=not wind_on
			KEY_H:
				hero.visible=not hero.visible
				land.trail.fill(p if hero.visible else Vector2(100.,100.))
			KEY_F3: show_fps=not show_fps
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e is InputEventMouseButton and e.pressed and not map_open:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(10.,zoom-(2. if mill else 1.))
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(84. if mill else 40.,zoom+(2. if mill else 1.))

func frame_valley():
	camera.rotation_degrees.x=-61.
	camera.size=238.
	camera.position=Vector3(131.,7.,-48.)+camera.basis.z*360.

func move_camera(dt:float):
	if studio and studio.visible:
		studio.view(dt)
		return
	compass.visible=not map_open and not town_view and not forest_view and not landscape_view and hero.visible
	if compass.visible: compass.track(p,facing)
	overview.present(map_open,p,facing,hero.visible)
	stats.visible=show_fps and not map_open
	if map_open:

		return
	if landscape_view:
		camera.rotation_degrees.x=-Land.ANGLE
		camera.size=178. if p.distance_to(Land.CAPE)<18. else 94.
		var half_span:=camera.size*.5*get_viewport().get_visible_rect().size.aspect()
		var look:=p.clamp(Vector2(-95.+half_span,-448.),Vector2(Land.EDGE_X-1.-half_span,21.))
		var focus_at:=Land.point(look)
		if p.x>410.:
			focus_at.y=lerpf(focus_at.y,20.,smoothstep(410.,460.,p.x)*(1.-smoothstep(27.,54.,focus_at.y)))
			if p.distance_to(Land.CAPE)<18.:
				focus_at.x+=9.
				focus_at.y=45.
				focus_at.z+=20.
		camera.position=focus_at+camera.basis.z*camera_distance(focus_at.y,245.)
		return
	if forest_view:
		camera.rotation_degrees.x=-Land.ANGLE
		camera.size=190.
		camera.position=Land.point(Forest.VIEW)+camera.basis.y*13.7+camera.basis.z*185.
		return
	if town_view:
		camera.rotation_degrees.x=-Land.ANGLE
		camera.size=117.
		camera.position=Land.point(Land.TOWN)+Vector3(5.,0.,-31.)+camera.basis.z*155.
		return
	# Ordinary play follows the actor directly, including the floor offset on
	# stairs. Building reveal and distance must never change the lens.
	follow=p
	camera.rotation_degrees.x=-Land.ANGLE
	camera.size=zoom
	var feet:=hero.position
	# A teleport can request a camera update before the next pose.
	if not Vector2(feet.x,feet.z).is_equal_approx(p):
		feet=Land.point(p)
	var focus:=feet+Vector3.UP*1.47*hero.SIZE_FACTOR
	camera.position=focus+camera.basis.z*camera_distance(focus.y,110.)

func camera_distance(focus_y:float,base:float)->float:
	var distance:=base+maxf(0.,land.surface_top-46.-focus_y)/sin(deg_to_rad(Land.ANGLE))
	camera.far=maxf(4000.,distance+absf(focus_y)*2.+800.)
	return distance

func travel(origin:Vector2,move:Vector2,dt:float,run:bool)->Vector2:
	if street.homes.room.household>=0:
		return street.homes.room.walk(origin,move*dt*(5.2 if run else 3.45))
	if hall and move.x==0. and move.y!=0.:
		var q:=Guild.metres(origin)
		if absf(q.x)<.85 and q.y> -3.2 and q.y<(Guild.ROAD_END+Guild.OFFSET_TO_STEPS+1.)/Guild.M: move=move.rotated(Guild.ANGLE)
	if mill and move.x==0. and move.y!=0.:
		var entry:=Mill.local_point(origin)
		if (absf(entry.x)<1. and entry.y>8. and entry.y<19.) or (absf(entry.x+17.)<1. and entry.y>4. and entry.y<11.): move=move.rotated(Guild.ANGLE)
	if move.x==0. and move.y!=0. and not street.shops.is_empty():
		var inn=street.shops[0]
		if origin.distance_squared_to(inn.anchor)<196.:
			var foot=inn.local_floor(inn.plan(origin))
			if absf(foot.x)<37. and foot.y>=-75. and foot.y<=300.:
				move=move.rotated(PI/4.)
	move=street.guide(origin,move)
	var wading:=smoothstep(.025,.55,land.depth_at(origin))
	var stride:=move*dt*(RUN_SPEED if run else WALK_SPEED)*(1.-.48*wading)
	# Maintain travel speed along the surface, including steep grassy banks.
	var rise:=Land.y_at(origin+stride)-Land.y_at(origin)
	if stride.length_squared()>0.:
		stride*=stride.length()/sqrt(stride.length_squared()+rise*rise)
	if stride!=Vector2.ZERO and origin.x>=399. and cliff_face(origin+stride) and not cliff_face(origin):
		var right:=Vector2(.25,0)
		var down:=Vector2(0,.25)
		var normal:=Vector2(Land.y_at(origin+right)-Land.y_at(origin-right),Land.y_at(origin+down)-Land.y_at(origin-down)).normalized()
		stride=stride.slide(normal)
		if cliff_face(origin+stride): return origin
	return resolve_motion(origin,origin+stride)

func resolve_motion(origin:Vector2,goal:Vector2)->Vector2:
	var stride:=goal-origin
	if street.homes.room.household>=0:return street.homes.room.walk(origin,stride)
	if origin.x>308. and origin.x<422. and origin.y< -65. and origin.y> -157.:
		var room=street.homes.room
		var door=room.crossing(origin,stride)
		if door>=0: return room.enter(door,origin,stride)
	var dest:=land.grove.slide(origin+stride).clamp(WALK_MIN,WALK_MAX)
	if hall: dest=hall.slide(dest)
	if mill: dest=mill.slide(dest)
	if market: dest=market.slide(origin,dest)
	dest=street.slide(origin,dest)
	return studio.slide(dest) if studio else dest

func _process(delta:float):
	if admin.visible: return
	var dt:=1./24. if survey else minf(.05,delta)
	message_time=maxf(message_time-delta,0.)
	message.visible=message_time>0 and not map_open and hero.visible
	message.modulate.a=minf(1.,message_time*2.)
	var move:=movement_input()
	var run:=Input.is_key_pressed(KEY_SHIFT)
	if not map_open and move!=Vector2.ZERO:
		landscape_view=false
		forest_view=false
		town_view=false
	if map_open or survey or check_grass or (studio and studio.visible): move=Vector2.ZERO
	if ford_film:
		step+=1
		dt=1./24.
		move=Vector2(1.,-.065).normalized() if step>9 and step<71 else Vector2.ZERO
		run=false
	if east_shots:
		step+=1
		dt=1./60.
		message_time=0.
		move=Vector2.ZERO
		if step in [1,25,45,65,85,105,125]:
			p=[Vector2(68,-27.4),Vector2(75,-33.1),Vector2(127,-17.1),Vector2(154,-11.5),START,Vector2(.6,10.8),Vector2(-19.7,17.)][[1,25,45,65,85,105,125].find(step)]
			if bank_shots:
				var stops:=[Vector2(-10.8,16.),Vector2(-7.,9.),Vector2(-5.,.4),Vector2(11.,-8.),Vector2(.6,10.8),Vector2(6.,3.),Vector2(-19.7,17.)]
				p=stops[[1,25,45,65,85,105,125].find(step)]
			follow=p
			land.trail.fill(p)
			zoom=10. if step>=125 else 17.
			camera.size=zoom
			facing=Vector2.RIGHT if step<65 or step>=125 else Vector2(-.7,.7)
		if bank_shots and step<125:
			facing=Vector2(.45,-.89)
			if step>=105:
				hero.hide()
				zoom=41.
				camera.size=zoom
		if step==125: hero.show()
		if step>=126 and step<=187:
			move=Vector2.RIGHT
			run=true
		if step==235:
			map_open=true
			hero.hide()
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
		if step==280: wind_on=false
		if step==350: wind_on=true
	if "--wind-shots" in OS.get_cmdline_user_args():
		report=OS.get_environment("FIELD_REVIEW")
		message_time=0.
		step+=1
		dt=1./30.
		p=Vector2(-4.3,10.3)
		follow=p
		facing=Vector2.UP
		zoom=6.
		camera.size=zoom
		if step==1:
			land.trail.fill(p)
			clock=2.
		if step in [12,36]:
			var key:=InputEventKey.new()
			key.keycode=KEY_F
			key.pressed=true
			_input(key)
		if step in [10,31,57]: snap(1000+step)
		if step==31: assert(land.gust==0.)
		if step==57: assert(land.gust==1.)
		if step==60:
			print("WIND_TEST enabled -> still -> enabled")
			get_tree().quit()

	land.gust=move_toward(land.gust,float(wind_on)*minf(1.55,weather.wind_speed),dt*3.)
	clock+=dt*land.gust*maxf(1.,weather.wind_speed/1.55)
	if lab and not map_open:lab.combat.step(dt)
	if lab and lab.visible:
		lab.tick(dt)
		hero.apply_weather(clock,land.gust,land.mats)
		land.update(p,dt,clock,hero.phase,hero.rotation.y)
		return
	if lab and lab.quick>=0:
		cancel_run_tap()
		lab.perform(dt,move,run)
	else:
		var stopped:=move==Vector2.ZERO and not map_open and hero.visible and finish_stride(dt)
		if not stopped:
			update_run_tap(dt,move==Vector2.ZERO)
			var previous:=p
			p=travel(p,move,dt,run)
			if move!=Vector2.ZERO: facing=previous.direction_to(p) if previous!=p else move
			hero.pose(p,facing,previous.distance_to(p),run,0. if check_grass or survey else dt)
		if lab:lab.carry(dt)
	hero.position.y=Land.y_at(p)+maxf(0.,land.depth_at(p)-.68)
	if hall:
		hall.ink.set_shader_parameter("clock",clock)
		hall.ink.set_shader_parameter("wind_force",land.gust)
		hall.update_actor(hero,p,dt)
	if mill: mill.track(hero,p,dt,clock,land.gust)
	if market: market.track(hero,p,clock,land.gust,dt)
	street.track(hero,p,clock,land.gust,dt)
	var room=street.homes.room
	var hint=""
	if room.household>=0:
		if room.stairs: hint="W 上楼　　S 下楼"
		elif room.upper: hint="二楼　　走到右后方楼梯口，按 S 下楼"
		else: hint="一楼　　右前方楼梯按 W 上楼　　正门按 S 出屋"
	elif p.x>308. and p.x<422. and room.nearest(p)>=0:
		hint="对准门口，向前走进屋"
	if hint!="" and not map_open:
		message.text=hint
		message_time=.3
		message.visible=hero.visible
		message.modulate.a=1.
	move_camera(dt)
	cycle.rainfall=weather.state.z
	var focus:=Forest.VIEW if forest_view else (Land.TOWN if town_view else follow)
	if studio and studio.visible: focus=studio.center
	cycle.advance(delta,camera,focus,not map_open and hero.visible)
	weather.advance(delta,cycle.lighting(cycle.hour).x,focus,camera)

	weather.illuminate(cycle.hour,cycle.lighting(cycle.hour),maxf(street.reveal,maxf(hall.reveal if hall else 0.,mill.reveal if mill else 0.)))
	hero.apply_weather(clock,land.gust,land.mats)
	land.update(p if hero.visible else Vector2(100.,100.),dt,clock,hero.phase,hero.rotation.y)
	foley.immerse(land.depth_at(p) if hero.visible else 0.,dt)
	if bank_shots and step>235 and step<247:
		camera.rotation_degrees.x=-39.
		camera.size=51.
		camera.position=Vector3(1.,5.,1.)+camera.basis.z*115.
		if step==244: snap(step)
	if east_shots and step in [21,42,62,82,102,122,152,162,172,182,222,249]:
		snap(step)
	if east_shots and step==254: get_tree().quit()
	if "--solo-shots" in OS.get_cmdline_user_args():
		report=OS.get_environment("FIELD_REVIEW")
		message_time=0.
		step+=1
		if step==5:
			snap(10)
			zoom=10.
		if step==6: camera.size=zoom
		if step in [10,20,30]:
			snap(step+1)
			assert(hero.get_child_count()==1)
			assert(hero.model.global_basis.get_scale().is_equal_approx(Vector3.ONE*hero.CHARACTER_SCALE))
			assert(hero.index==(1 if step==20 else 0))
			for mesh in hero.find_children("*","MeshInstance3D",true,false):
				assert(mesh.material_overlay==null)
		if step in [12,22]:
			var key:=InputEventKey.new()
			key.keycode=KEY_TAB
			key.pressed=true
			var before:=hero.transform
			_input(key)
			assert(hero.transform==before)
		if step==32:
			print("SOLO_TEST Rowan -> Luna -> Rowan, single model, no overlay, same transform")
			get_tree().quit()

	if "--paint-shots" in OS.get_cmdline_user_args():
		report=OS.get_environment("FIELD_REVIEW")
		step+=1
		message.hide()
		hero.player.speed_scale=0.
		hero.player.seek(.32,true)
		clock=1.35
		camera.size=[17.,10.,4.5][int((step-1)/5.)%3]
		if step==16: hero.switch_character()
		if step%5==4: snap(500+step)
		if step==31: get_tree().quit()

	if ford_film: save_ford_frame()
	if survey: survey_frame()
	land.set_overview(camera.size>60.)
	if check_grass: check_coverage()
	if stats.visible: stats.text="%d FPS    /    HEIGHT %.2f    /    WIND %s"%[Engine.get_frames_per_second(),Land.y_at(p),"ON" if wind_on else "OFF"]
	if movie and step%4==0 and step<=256: snap(step)
	if testing and "--capture" in OS.get_cmdline_user_args() and step in [35,105,167,265,345]: snap(step)
	if testing and step==390:
		verify_route()
		verify_steps()
		verify_east()
		verify_compass()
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

func save_ford_frame():
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	img.save_png(report+"/water%03d.png"%step)
	if step==113: get_tree().quit()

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
		land.update(Vector2(100,100),0.,clock,0.,0.)
		land.trail.fill(Vector2(100,100))
	else:
		camera.rotation_degrees.x=-Land.ANGLE
		hero.show()
		if step<=24: p=START
		elif step<=36:
			p=Vector2(-16.7+(step-24)*.18,17.)
			facing=Vector2.RIGHT
		elif step<=48:
			p=Vector2(-54.,-44.)
			facing=Vector2(.52,.85)
		elif step<=60: p=Vector2(-4.8,12.5)
		elif step<=72:
			p=Vector2(0.,12.)
			facing=Vector2.UP
		else:
			p=Vector2(0.,.9)
			facing=Vector2(.46,.89)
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
	for i in 1537:
		var z:float=i*.125-96.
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
		if not (Plots.AVAILABLE & (1<<i)): continue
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

func capture_plants():
	message_time=0.
	for i in 3:
		if i==1:
			p=Vector2(-13.,12.)
			follow=p
		if i==2:
			map_open=true
			hero.hide()
		for j in 14: await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		print(img.save_png(OS.get_environment("FIELD_REVIEW")+"/"+["oak","river","overview"][i]+".png"))
	get_tree().quit()


func verify_east():
	var path:=[Vector2(63,-28),Vector2(74,-26.7),Vector2(93,-31),Vector2(103,-30),Vector2(118,-22),Vector2(130,-15),Vector2(144,-10),Vector2(166,-14)]
	var at:Vector2=path.front()
	var steep:=0.
	for run in [true,false]:
		for goal:Vector2 in path:
			for frame in 600:
				if at.distance_to(goal)<.13: break
				var next:=travel(at,at.direction_to(goal),1./60.,run)
				steep=maxf(steep,absf(Land.y_at(at)-Land.y_at(next))/maxf(.001,next.distance_to(at)))
				at=next
			if at.distance_to(goal)>.14 or steep>.55:
				push_error("East traversal failed: %s slope %s"%[at,steep])
				return
		path.reverse()
	print("EAST_TEST both directions OK, peak grade=",steep)

func verify_compass():
	if not compass.visible or compass.player!=p or compass.heading.distance_to(facing.normalized())>.001:
		push_error("Compass tracking failed")
		return
	map_open=true
	move_camera(1.)
	var clean:=not compass.visible
	map_open=false
	move_camera(1.)
	if not clean or not compass.visible or compass.sites!=Plots.enabled:
		push_error("Compass layer switch or landmark mismatch")
		return
	for root:Vector2 in [land.grove.ROCK,land.grove.WIND_TREE]:
		var side:=land.grove.slide(root+Vector2(.1,.1))
		if side.distance_to(root)<.4 or land.grove.slide(root+Vector2(1.6,0))!=root+Vector2(1.6,0):
			push_error("Landmark clearance failed")
			return
	print("COMPASS_TEST tracking, heading, overview, landmark clearance OK")

func verify_steps():
	# Walk the curved ford exit in both directions at the physical timestep.
	var route:=[Vector2(-15.,17.),Vector2(-10.8,16.),Vector2(-6.,11.),Vector2(-9.,4.),Vector2(-6.,1.),Vector2(6.,-2.)]
	var at:Vector2=route.front()
	var peak:=0.
	for run in [false,true]:
		for goal:Vector2 in route:
			for frame in 360:
				if at.distance_to(goal)<.13: break
				var next:=travel(at,at.direction_to(goal),1./60.,run)
				peak=maxf(peak,absf(Land.y_at(next)-Land.y_at(at)))
				at=next
			if at.distance_to(goal)>.14 or peak>.13:
				push_error("Blocked right bank or abrupt step")
				return
		route.reverse()
	for z in range(-32,36):
		var s:=Land.River.section(z)
		for x in range(-70,floori(s.x+s.y)+1):
			var pt:=Vector2(x,z)
			if Land.base_height(pt)!=Land.River.carve(x,Land.upland(pt),s):
				push_error("West bank or channel altered")
				return
	print("BANK_TEST west bank and river unchanged, two-way ford path OK, max vertical step=",peak)


func verify_town():
	message_time=0.
	var pos=Vector2(158,-13)
	var tested=0
	for next in [Vector2(172,-21),Vector2(181,-38),Vector2(181,-55),Vector2(172,-79),Vector2(176,-96),Vector2(190,-113),Vector2(203,-131),Vector2(210,-132),Land.TOWN]:
		while pos.distance_to(next)>.15 and tested<5000:
			pos=travel(pos,pos.direction_to(next),1./60.,true)
			tested+=1
		if tested>=5000: break
	print("EAST_TO_TOWN ",pos," steps=",tested," passed=",pos.distance_to(Land.TOWN)<.2)
	var back_steps=0
	var peak=0.
	for goal in [Vector2(210,-132),Vector2(203,-131),Vector2(190,-113),Vector2(176,-96),Vector2(172,-79),Vector2(181,-55),Vector2(181,-38),Vector2(172,-21),Vector2(158,-13)]:
		while pos.distance_to(goal)>.12 and back_steps<5000:
			var old=pos
			pos=travel(pos,pos.direction_to(goal),1./60.,false)
			peak=maxf(peak,absf(Land.y_at(old)-Land.y_at(pos))/maxf(.001,pos.distance_to(old)))
			back_steps+=1
	print("TOWN_TO_EAST ",pos," steps=",back_steps," max slope=",peak," passed=",pos.distance_to(Vector2(158,-13))<.2)
	verify_east()
	verify_steps()
	for n in ["plaza","world","street","court","route"]:
		map_open=n=="world"
		town_view=n=="plaza"
		hero.visible=n!="plaza"
		if n=="street": p=Land.TOWN+Vector2(-25,4)
		if n=="court": p=Land.TOWN+Vector2(-12,-10)
		if n=="route": p=Vector2(205,-117)
		follow=p
		land.trail.fill(p)
		for k in (70 if map_open or overview.visible else 5): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		print(n," ",img.save_png(ProjectSettings.globalize_path("res://../"+n+".png")))
	get_tree().quit()



func atlas_pic(tag:String):
	await RenderingServer.frame_post_draw
	var shot=get_viewport().get_texture().get_image()
	var folder:=OS.get_environment("FIELD_REVIEW")
	if folder.is_empty(): folder=ProjectSettings.globalize_path("res://../")
	print("ATLAS ",tag," ",shot.save_png(folder.path_join(tag+".png")))
func atlas_click(page:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=overview.get_global_transform_with_canvas()*(page/overview.art.PAGE*overview.size)
	_input(event)
	event.pressed=false
	_input(event)

func check_atlas():
	message_time=0.
	for k in 4: await get_tree().process_frame
	test_key(KEY_M)
	var origin:=p
	while overview.progress<.44: await get_tree().process_frame
	atlas_click(Vector2(500,300))
	assert(map_open and p==origin)
	await atlas_pic("roll")
	while overview.progress<1.: await get_tree().process_frame
	var screen:=get_viewport().get_visible_rect().size
	assert(overview.size.is_equal_approx(screen*.8))
	assert(overview.position.is_equal_approx(screen*.1))
	assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	for q in [Vector2(-20,300),Vector2(35,35),Vector2(640,685),Vector2(80,360)]:
		atlas_click(q)
		assert(map_open and p==origin)
	test_key(KEY_F8)
	atlas_click(Vector2(166,326))
	assert(admin.visible and map_open and p==origin)
	test_key(KEY_ESCAPE)
	assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	await atlas_pic("map")
	atlas_click(overview.art.xy(Vector2(158,-13)))
	assert(not map_open and p.distance_to(Vector2(158,-13))<.01)
	assert(Input.mouse_mode==Input.MOUSE_MODE_HIDDEN and not town_view)
	while overview.progress>0.: await get_tree().process_frame
	await atlas_pic("closed")
	relocate(Land.TOWN)
	town_view=false
	for k in 5: await get_tree().process_frame
	await atlas_pic("mini_town")
	p=START
	follow=p
	town_view=false
	for k in 6: await get_tree().process_frame
	await atlas_pic("mini_river")
	map_open=true
	while overview.progress<1.: await get_tree().process_frame
	await atlas_pic("river")
	atlas_click(overview.art.xy(Land.TOWN)+Vector2(0,68))
	assert(not map_open and p==Land.TOWN)
	test_key(KEY_M)
	while not overview.requested or overview.progress<1.: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	atlas_click(overview.art.xy(START)+Vector2(-125,-111))
	print("MAP river click ",p," open=",map_open)
	assert(not map_open and p==START)
	print("MAP 80% centred, edge rejection, admin, world and label travel OK")
	get_tree().quit()



func check_cycle():
	message_time=0.
	cycle.hour=23.99
	cycle.advance(1.,camera,p,false)
	assert(cycle.hour<.01)
	for h in cycle.HOURS:
		cycle.skip()
		assert(cycle.hour==h)
	var counts:=[0,0,0,0]
	for i in 10080:
		var at:float=(i+.5)/420.
		var light:=cycle.lighting(at).x
		var slot:=0 if light>=1. else (3 if light<=0. else (1 if at<12. else 2))
		counts[slot]+=1
	assert(counts==[4320,1440,1440,2880])
	for part in [0,1,2,5,6,7]:
		var edge:float=part*cycle.PART
		assert(cycle.lighting(edge-.0001).distance_to(cycle.lighting(edge+.0001))<.001)
	print("CLOCK rollover, presets, continuity, day/dawn/dusk/night ",counts)
	cycle.frozen=true
	for n in ["court_night","dawn","noon","dusk","night","late","nightmap"]:
		town_view=n=="court_night"
		if not town_view:
			p=START
			follow=p
		map_open=n=="nightmap"
		cycle.hour={"court_night":22.,"dawn":cycle.HOURS[0],"noon":12.,"dusk":cycle.HOURS[2],"night":22.,"late":23.,"nightmap":23.}[n]
		for k in (35 if n=="late" else 6): await get_tree().process_frame
		while map_open and overview.progress<1.: await get_tree().process_frame
		assert(cycle.lights.size()==9)
		if n=="noon": assert(not cycle.lights[0].visible)
		await atlas_pic(n)
	get_tree().quit()





func test_key(code:int):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	_input(key)

func check_admin():
	message_time=0.
	for i in 4: await get_tree().process_frame
	var old=p
	var before=cycle.hour
	for code in [KEY_R,KEY_J,KEY_G]: test_key(code)
	assert(old==p and before==cycle.hour)
	var saved=Plots.enabled
	Plots.enabled=7
	assert(Plots.enabled==5)
	Plots.enabled=saved
	test_key(KEY_F8)
	assert(admin.visible)
	assert(admin.enabled==("--admin" in OS.get_cmdline_user_args()))
	assert(admin.settings.visible==admin.enabled)
	admin.toggle.button_pressed=not admin.enabled
	test_key(KEY_ESCAPE)
	assert(not admin.visible and old==p)
	test_key(KEY_F8)
	assert(admin.toggle.button_pressed==admin.enabled)
	admin.toggle.button_pressed=true
	assert(admin.settings.visible)
	admin.destination.select(2)
	admin.set_time(19*60+25)
	await get_tree().process_frame
	await atlas_pic("admin")
	admin.confirm.pressed.emit()
	assert(not admin.visible and p==START and int(cycle.hour*60)==1165)
	for i in 10: await get_tree().process_frame
	await atlas_pic("bank")
	test_key(KEY_F8)
	admin.set_time(0)
	admin.confirm.pressed.emit()
	print("MIDNIGHT ",p," ",cycle.hour)
	assert(p==START and int(cycle.hour*60)==0)
	assert(admin.enabled)
	test_key(KEY_F8)
	admin.conditions.select(6)
	admin.confirm.pressed.emit()
	assert(weather.mode==6)
	test_key(KEY_F8)
	admin.destination.select(1)
	admin.set_time(720)
	admin.toggle.button_pressed=false
	assert(not admin.settings.visible)
	admin.confirm.pressed.emit()
	assert(not admin.enabled and weather.mode==0 and p==START and int(cycle.hour*60)==0)
	print("ADMIN toggle, cancel, river teleport, custom time, midnight, auto weather OK")
	get_tree().quit()


func check_weather():
	var sample:=weather
	var saved_rng:=sample.rng.state
	sample.rng.seed=20261218
	var times:=PackedFloat64Array()
	times.resize(sample.NAMES.size())
	for i in 100000:
		sample.remaining=0.
		sample.schedule_weather()
		assert(sample.remaining>=75. and sample.remaining<=155.)
		times[sample.target]+=sample.remaining
	var total:=0.
	for seconds in times: total+=seconds
	for i in range(1,times.size()):
		var expected:=.8 if i==1 else .2/7.
		assert(absf(times[i]/total-expected)<.005)
		print("AUTO ",sample.NAMES[i]," %.3f%%" % (100.*times[i]/total))
	sample.rng.state=saved_rng
	sample.change(sample.CLEAR,2.5)
	message_time=0.
	cycle.frozen=true
	cycle.hour=12.
	p=START
	follow=p
	town_view=false
	for k in 5: await get_tree().process_frame
	weather.remaining=0.
	await get_tree().process_frame
	await get_tree().process_frame
	assert(weather.remaining>0. and weather.target>=1 and weather.target<weather.NAMES.size())
	weather.select_mode(1)
	weather.advance(3.,1.,p,camera)
	for hr in [7.,17.]:
		cycle.hour=hr
		for k in 6: await get_tree().process_frame
		await atlas_pic("morning" if hr<12. else "afternoon")
	cycle.hour=12.
	for i in [8,1,2,3,4,5,6,7]:
		test_key(KEY_F8)
		admin.toggle.button_pressed=true
		admin.conditions.select(i)
		if i==6:
			await atlas_pic("weather_panel")
		admin.confirm.pressed.emit()
		assert(weather.mode==i)
		weather.advance(2.6,1.,p,camera)
		assert(weather.target==i)
		for k in 5: await get_tree().process_frame
		assert(weather.state.is_equal_approx(weather.SKY[i]))
		assert(weather.beams.visible==(i in [weather.CLEAR,weather.BRIGHT]))
		assert(weather.rain.playing==(i in [5,6,7]))
		await atlas_pic(["","clear","cloud","mist","fog","drizzle","rain","storm","sunny"][i])
	var timer=Time.get_ticks_msec()
	for k in 45: await RenderingServer.frame_post_draw
	print("STORM 45 rendered frames in ",Time.get_ticks_msec()-timer," ms")
	weather.strike=0.
	await get_tree().process_frame
	await get_tree().process_frame
	await atlas_pic("lightning")
	weather.advance(2.5,1.,p,camera)
	assert(weather.rain.playing and weather.rain.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(is_equal_approx(weather.rain.stream.get_length(),12.))
	for child in weather.get_children():
		if child is AudioStreamPlayer and child!=weather.rain: assert(not child.playing)
	cycle.hour=22.
	for k in 8: await get_tree().process_frame
	await atlas_pic("storm_night")
	map_open=true
	while overview.progress<1.: await get_tree().process_frame
	await atlas_pic("storm_map")
	weather.select_mode(0)
	weather.remaining=0.
	weather.advance(.1,0.,p,camera)
	assert(weather.mode==0 and weather.remaining>0.)
	map_open=false
	while overview.progress>0.: await get_tree().process_frame
	cycle.hour=12.
	weather.select_mode(1)
	weather.advance(3.,1.,p,camera)
	assert(not weather.rain.playing)
	var soaked=weather.wetness
	for k in 4: await get_tree().process_frame
	await atlas_pic("after_rain")
	weather.advance(60.,1.,p,camera)
	assert(soaked>0. and weather.wetness==0.)
	p=Land.TOWN
	follow=p
	weather.select_mode(6)
	weather.advance(16.,1.,p,camera)
	for k in 7: await get_tree().process_frame
	await atlas_pic("wet_town")
	print("WEATHER all modes, automatic transition, continuous rain, silent lightning, map OK")
	get_tree().quit()






func weather_preview():
	message_time=0.
	p=START
	town_view=false
	follow=p
	cycle.frozen=true
	cycle.hour=12.
	weather.select_mode(4)
	weather.advance(3.,1.,p,camera)
	for i in 8: await get_tree().process_frame
	var file=FileAccess.open(ProjectSettings.globalize_path("res://../capture.rgb"),FileAccess.WRITE)
	for i in 180:
		if i==43: weather.select_mode(7)
		if i==120: weather.strike=0.
		await RenderingServer.frame_post_draw
		var frame=get_viewport().get_texture().get_image()
		frame.resize(800,450,Image.INTERPOLATE_BILINEAR)
		frame.convert(Image.FORMAT_RGB8)
		file.store_buffer(frame.get_data())
	file.close()
	print("PREVIEW 180 frames")
	get_tree().quit()
