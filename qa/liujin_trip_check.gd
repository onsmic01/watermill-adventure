extends SceneTree
var s
var failed:=false
var folder:String
var capture:=false
var sequence:=false
var frame:=0
var sheet:=Image.create(1448,2057,false,Image.FORMAT_RGB8)

func _initialize():
	run.call_deferred()

func expect(ok:bool,message:String):
	if not ok:
		failed=true
		print("FAIL ",message)

func key(code:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	s._unhandled_input(e)

func snap(label:String):
	if not capture: return
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	expect(image.save_png(folder+label+".png")==OK,label)
	if label.begins_with("road"):
		var i:=int(label.right(2))
		image.resize(720,405,Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(image,Rect2i(0,0,720,405),Vector2i((i%2)*728,(i/2)*413))

func record_west():
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.resize(720,405,Image.INTERPOLATE_LANCZOS)
	expect(pic.save_png(folder+"west-%03d.png"%frame)==OK,"west capture")
	frame+=1

func round_trip():
	var before:Vector2=s.hero.position
	var city:bool=s.trip.in_town
	var hour:float=s.world_clock.hour
	key(KEY_F5)
	expect(s.journal.last_path!="","saved")
	s.restart()
	key(KEY_F9)
	key(KEY_F9)
	expect(s.trip.active and s.trip.in_town==city and before.distance_to(s.hero.position)<.1,"restore")
	expect(absf(s.world_clock.hour-hour)<.00001,"restore hour")

func through_door(cave:bool):
	s.restart()
	var gate:Vector2=s.DOORS[3] if cave else s.MILL
	var label:="mine" if cave else "mill"
	s.hero.position=gate
	s.cam.position=gate-Vector2(0,34)
	s.follow(1.)
	for entering in [true,false]:
		if not entering:
			s.goto_point(s.EXIT,-1)
			for i in 90:
				if s.route.is_empty(): break
				s.advance_trip(2.)
		var before:Vector2=s.hero.global_position
		var eye:Vector2=s.cam.global_position
		expect(before.distance_to(gate)<.1,label+" threshold anchor")
		key(KEY_G)
		expect(s.doorway.active,label+" opens")
		for i in 65:
			if not s.doorway.active: break
			s._process(1./60.)
			expect(before.distance_to(s.hero.global_position)<3.,label+" foot continuity")
			expect(eye.distance_to(s.cam.global_position)<10.,label+" camera continuity")
			before=s.hero.global_position
			eye=s.cam.global_position
			if entering and i in [12,28,45]: await snap(label+str(i))
		expect(not s.doorway.active and s.inside==entering,label+" passage")
		expect(s.mine.active==(cave and entering),label+" room state")
		expect(absf(s.world_clock.hour-10.-s.time*.1)<.0001,label+" shared clock")
		if entering: await snap(label+"-in")
	print("PASSAGE ",label," ",not failed)

func walk(code:Key,steps:int):
	s.send_key(code)
	for i in steps:
		var before:Vector2=s.hero.global_position
		var eye:Vector2=s.cam.global_position
		s._process(.05)
		expect(before.distance_to(s.hero.global_position)<8.,"manual movement")
		expect(eye.distance_to(s.cam.global_position)<26.,"manual camera")
	s.send_key(code,false)

func check_warps():
	var m=s.atlas
	var towers=s.towers
	var land=s.get_node("Village")
	var widths:=[216.,465.,194.,267.,342.]
	for i in widths.size():
		var prop:Sprite2D=land.things[i]
		var ratio:=1. if i==2 else 1.5
		expect(is_equal_approx(prop.region_rect.size.x*prop.scale.x,widths[i]*ratio) and prop.scale.is_equal_approx(Vector2.ONE*prop.scale.x),"building scale %d"%i)
	expect(land.wheel.scale.is_equal_approx(Vector2(2.025,2.5)*1.5),"wheel scale")
	expect(s.creator.visible,"creation screen")
	await snap("creation")
	s.click(Vector2(485,365))
	expect(not s.paused and not towers.free,"tower only")
	var old=s.journal.collect(s)
	old.erase("free_travel")
	expect(s.journal.valid(s,old),"legacy travel")
	old.free_travel=1
	expect(not s.journal.valid(s,old),"invalid mode")
	key(KEY_TAB)
	s.click(m.project(Vector2(350,1000)))
	s.click(m.WARP.get_center())
	expect(m.visible and s.hero.position==s.START,"no free teleport")
	for i in [3,4,5,6,2,1,0]:
		if not m.visible: key(KEY_TAB)
		s.click(m.FULL.get_center())
		var target:Vector2=towers.points[i]
		var hour:float=s.world_clock.hour
		s.click(m.project(target))
		expect(m.visible and m.destination==target,"tower chosen %d"%i)
		if i==3: await snap("tower-world")
		s.click(m.WARP.get_center())
		expect(not m.visible and s.hero.position.distance_to(target)<.1,"tower arrival %d"%i)
		expect(s.world_clock.hour==hour and not s.trip.auto_dir and s.route.is_empty(),"warp clock")
		var gate:Node2D=towers.get_child(i)
		for x in [-40.,0.,40.]:
			for y in [-156.,-80.,0.]:
				expect(towers.region(gate.global_position+Vector2(x,y))!=towers.Region.BLOCKED,"tower clearance %d"%i)
		await snap("tower-%d"%i)
		for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			expect(towers.region(target+dir*18.)!=towers.Region.BLOCKED,"tower exit %d"%i)
		if i==5:
			expect(not s.trip.in_town,"west tower outside town")
			key(KEY_L)
			for j in 120:
				s._process(.05)
				if s.trip.in_town and not s.trip.auto_dir: break
			expect(s.trip.in_town and not s.trip.auto_dir,"walk in from west tower")
	key(KEY_ESCAPE)
	key(KEY_R)
	s.click(Vector2(760,365))
	expect(towers.free and not s.paused,"free world")
	key(KEY_TAB)
	s.click(m.project(Vector2(296,264)))
	s.click(m.WARP.get_center())
	expect(m.visible and s.hero.position==s.START,"reject building")
	s.click(m.project(Vector2(773,740)))
	s.click(m.WARP.get_center())
	expect(m.visible and s.hero.position==s.START,"reject water")
	s.click(m.project(Vector2(340,1010)))
	s.battle.heat=1.
	s.click(m.WARP.get_center())
	expect(m.visible and s.hero.position==s.START,"reject battle")
	s.battle.heat=0.
	m.queue_redraw()
	var dest:Vector2=m.destination
	await snap("free-map")
	s.click(m.WARP.get_center())
	expect(not m.visible and dest.distance_to(s.hero.position)<.1,"free valley")
	key(KEY_TAB)
	s.click(m.FULL.get_center())
	s.click(m.project(towers.points[5]))
	s.click(m.WARP.get_center())
	key(KEY_TAB)
	s.click(m.TOWN.get_center())
	for corner in [Vector2.ZERO,Vector2(8359,2822)]:
		expect(m.MAP.has_point(m.project(s.trip.town.position+corner)),"town overview")
	s.click(m.project(s.trip.town.position+Vector2(610,1412)))
	dest=m.destination
	s.click(m.WARP.get_center())
	expect(not m.visible and s.trip.in_town and dest.distance_to(s.hero.position)<.1,"free town")
	round_trip()
	expect(towers.free,"mode saved")
	s.restart()
	s.choose_world(true)
	s.click(Vector2(640,470))
	expect(towers.free and s.trip.in_town and not s.paused,"read on creation screen")
	print("WAYTOWER_TEST ",not failed)

func check_day():
	s.restart()
	var t=s.trip
	var path=t.path
	var data=s.journal.collect(s)
	data.erase("hour")
	data.erase("layout")
	expect(s.journal.valid(s,data),"legacy clock")
	data.x=1920.
	data.y=230.
	expect(not s.journal.valid(s,data),"old location now inside pharmacy")
	data.time=185.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(s.journal.folder))
	var old_file:=FileAccess.open(s.journal.folder+"/trip-000000000000001.json",FileAccess.WRITE)
	old_file.store_string(JSON.stringify(data))
	old_file.close()
	key(KEY_F9)
	key(KEY_F9)
	expect(absf(s.world_clock.hour-4.5)<.00001,"read legacy clock")
	expect(s.ground.allows(s.hero.position) and s.hero.position.distance_to(Vector2(1920,230))<165.,"legacy enlarged wall")
	data.x=s.hero.position.x
	data.y=s.hero.position.y
	var cabin:Vector2=path.at(830.)
	var old_road:Dictionary=data.duplicate()
	old_road.liujin=[false,cabin.x,cabin.y-320.]
	s.journal.adapt_layout(s,old_road)
	expect(path.valid(old_road.liujin) and absf(old_road.liujin[2]-cabin.y)<1.,"legacy cabin")
	data.hour=24.
	expect(not s.journal.valid(s,data),"invalid clock")
	s.world_clock.hour=23.999
	s._process(.05)
	expect(absf(s.world_clock.hour-.004)<.00001 and s.world_clock.clock_text()=="00:00" and s.minimap.period()=="深夜","midnight")
	await snap("midnight")
	expect(s.ground.allows(Vector2(449,400)) and s.ground.allows(Vector2(1173,457)),"village shrubs")
	expect(not path.allows(true,Vector2(450,1240)) and not path.allows(true,Vector2(450,1600)),"building and river")
	t.restore(s,false,path.at(5650.))
	key(KEY_T)
	walk(KEY_W,41)
	expect(absf(s.world_clock.hour-.209)<.00001,"weather independent clock")
	expect(s.hero.position.y<t.road.position.y+path.at(5650.).y-300.,"flower field")
	await snap("flowers")
	t.restore(s,true,Vector2(250,1412))
	await snap("night-town")
	key(KEY_N)
	for i in 35: s._process(.05)
	expect(s.world_clock.hour>5.75 and s.world_clock.hour<6.,"resume clock")
	round_trip()
	t.restore(s,true,Vector2(2178,866))
	walk(KEY_W,32)
	walk(KEY_D,99)
	expect(s.hero.position.x>t.town.position.x+2900.,"cross dye racks")
	await snap("cloth")
	round_trip()
	for x in [836,2520,4220,5850,7525]:
		for y in range(1800,2680,5): expect(path.town_floor(Vector2(x,y)),"south alley")
	for x in range(155,8330,5):
		expect(path.town_floor(Vector2(x,1412)) and path.town_floor(Vector2(x,2640)),"east-west streets")
	for p in [Vector2(6150,1600),Vector2(7020,1190),Vector2(6300,2250),Vector2(8361,1900),Vector2(500,2824)]:
		expect(not path.town_floor(p),"water, building or edge")
	for p in [Vector2(6016,630),Vector2(5800,495),Vector2(2920,2400),Vector2(5490,2370)]:
		expect(path.town_floor(p),"open courts")
	for p in [Vector2(5400,410),Vector2(3100,2210),Vector2(5500,2110),Vector2(1000,625)]:
		expect(not path.town_floor(p),"rocks, pavilion, wall and pond")
	for visit in [[Vector2(6016,790),KEY_W,38,"academy"],[Vector2(2920,2640),KEY_W,32,"tea"],[Vector2(5490,2640),KEY_W,32,"yard"]]:
		t.restore(s,true,visit[0])
		walk(visit[1],visit[2])
		expect(s.hero.position.y<t.town.position.y+visit[0].y-230,"enter "+visit[3])
		await snap(visit[3])
		if visit[3]=="academy":
			walk(KEY_W,10)
			await snap("rock-garden")
		round_trip()
	t.restore(s,true,Vector2(5840,1180))
	await snap("plaza")
	round_trip()
	walk(KEY_S,190)
	expect(s.hero.position.y-t.town.position.y>2600,"plaza bridge to kiln")
	await snap("kiln")
	round_trip()
	print("WORLD_CLOCK_AND_WALKS ",not failed)

func run():
	capture="--capture" in OS.get_cmdline_user_args()
	sequence=capture and "--sequence" in OS.get_cmdline_user_args()
	folder=ProjectSettings.globalize_path("res://../qa/local/road/")
	DirAccess.make_dir_recursive_absolute(folder)
	s=load("res://village.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.journal.folder="user://qa-trips/road-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	await check_warps()
	s.journal.folder+="-day"
	await check_day()
	await through_door(false)
	await through_door(true)
	s.restart()
	s.zoom_level=.85
	s.cam.zoom=Vector2.ONE*.85
	for point in [["village",773,305],["apothecary",1820,220],["mine-large",1680,-703]]:
		s.cam.position=Vector2(point[1],point[2])
		s.cam.force_update_scroll()
		await snap(point[0])
	s.restart()
	var trip=s.trip
	var path=trip.path
	print("ROAD length=",path.miles[-1]," end=",path.finish," brook=",path.sample(path.stream))
	expect(absf(path.miles[-1]-15048.)<.05 and path.finish.y<0.,"arc length")
	expect(s.journal.valid(s,s.journal.collect(s)),"old save")
	key(KEY_TAB)
	await snap("map")
	var m=s.atlas
	var mouse:=Vector2(335,328)
	var target:Vector2=m.center+(mouse-m.MAP.get_center())/m.scale_map
	s.click(mouse,MOUSE_BUTTON_WHEEL_UP)
	expect(m.scale_map>1./6. and m.project(target).distance_to(mouse)<.1,"zoom on cursor")
	var press:=InputEventMouseButton.new()
	press.position=mouse
	press.pressed=true
	press.button_index=MOUSE_BUTTON_LEFT
	m._gui_input(press)
	var drag:=InputEventMouseMotion.new()
	drag.position=mouse+Vector2(93,44)
	m._gui_input(drag)
	press.position=drag.position
	press.pressed=false
	m._gui_input(press)
	expect(m.project(target).distance_to(drag.position)<.1,"pan")
	expect(not m.destination.is_finite(),"drag without selection")
	await snap("pan")
	s.click(mouse,MOUSE_BUTTON_WHEEL_DOWN)
	expect(absf(m.scale_map-1./6.)<.0001,"wheel down")
	s.click(m.LOCATE.get_center())
	expect(m.center==s.hero.position,"locate")
	print("ATLAS_ZOOM_PAN ",not failed)
	s.click(s.atlas.FULL.get_center())
	await snap("world")
	expect(s.atlas.MAP.has_point(s.atlas.project(trip.town.position+Vector2(8360,2823))),"full atlas")
	s.click(s.atlas.TOWN.get_center())
	expect(not s.atlas.visible and s.pending==s.ROAD,"atlas route")
	s.cancel_trip()
	key(KEY_L)
	for i in 1200:
		s._process(.05)
		if trip.active: break
	expect(trip.active,"walk from spawn to fork")
	if not trip.active:
		print("route failure at ",s.hero.position)
		quit(1)
		return
	expect(absf(s.world_clock.hour-10.-s.time*.1)<.0001,"village to fork")
	await snap("fork")
	key(KEY_TAB)
	expect(s.atlas.visible,"road map")
	await snap("trail-map")
	key(KEY_TAB)
	var shots:=0
	var seam:=false
	var approach:=false
	var old:Vector2=s.hero.global_position
	var eye:Vector2=s.cam.global_position
	for i in 1600:
		s._process(.05)
		expect(s.hero.global_position.distance_to(old)<13.1,"forward continuous")
		expect(s.cam.global_position.distance_to(eye)<26.,"follow continuous")
		old=s.hero.global_position
		eye=s.cam.global_position
		if sequence and old.x>=trip.town.position.x-665.: await record_west()
		if trip.in_town and not trip.auto_dir: break
		if not approach and old.x>trip.town.position.x-360:
			await snap("approach")
			approach=true
		if not seam and old.x>trip.town.position.x-90:
			await snap("join")
			seam=true
		expect(path.traversable(s.hero.position),"road")
		if shots<trip.road.STOPS.size() and path.sample(s.hero.position.x-path.GATE.x).y>=trip.road.STOPS[shots]:
			await snap("road%02d"%shots)
			if shots==3:
				round_trip()
				eye=s.cam.global_position
				key(KEY_L)
			shots+=1
	expect(trip.in_town and shots==10,"arrive at west gate")
	s._process(.05)
	expect(absf(s.world_clock.hour-10.-s.time*.1)<.0001,"same town clock")
	await snap("entry")
	key(KEY_TAB)
	expect(s.atlas.visible,"open on trip")
	s.click(s.atlas.TOWN.get_center())
	await snap("town-map")
	key(KEY_TAB)
	expect(not s.atlas.visible,"close on trip")
	walk(KEY_D,88)
	expect(absf(s.hero.position.x-(trip.town.position.x+trip.ENTRY.x+4.4*s.Rules.player.walk))<1.,"town movement")
	expect(path.traversable(s.hero.position),"walk to bridge")
	walk(KEY_S,55)
	expect(s.hero.position.y-trip.town.position.y>1790 and path.traversable(s.hero.position),"bridge")
	round_trip()
	await snap("bridge")
	walk(KEY_W,55)
	walk(KEY_A,88)
	expect(s.hero.position.distance_to(trip.town.position+trip.ENTRY)<1,"return to gate")
	# 先从城内手动向西走过接缝，再用 H 跑完整段返程。
	walk(KEY_A,24)
	old=s.hero.global_position
	expect(not trip.in_town and trip.active,"manual west crossing")
	walk(KEY_D,24)
	expect(trip.in_town and old.distance_to(s.hero.global_position)>150.,"manual east crossing")
	old=s.hero.global_position
	eye=s.cam.global_position
	key(KEY_H)
	for i in 1600:
		s._process(.05)
		expect(s.hero.global_position.distance_to(old)<13.1,"return continuous")
		old=s.hero.global_position
		expect(eye.distance_to(s.cam.global_position)<26.,"camera return")
		eye=s.cam.global_position
		if not trip.active: break
	expect(not trip.active and s.hero.position.distance_to(path.GATE)<1,"return")
	expect(absf(s.world_clock.hour-fposmod(10.+s.time*.1,24.))<.0001,"return clock")
	await snap("night-fork")
	s.send_key(KEY_D)
	for i in 10: s._process(.04)
	s.send_key(KEY_D,false)
	expect(trip.active,"walk into road without interaction")
	s.send_key(KEY_A)
	for i in 12: s._process(.04)
	s.send_key(KEY_A,false)
	expect(not trip.active,"walk out of road without interaction")
	if sequence: print("WEST_FRAMES ",frame)
	if capture: expect(sheet.save_png(folder+"route.png")==OK,"route sheet")
	print("LIUJIN_ROAD_TEST ",not failed," stops=",shots)
	s.queue_free()
	await process_frame
	quit(int(failed))
