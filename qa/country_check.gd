extends SceneTree
var s
var failed:=false
var folder:=ProjectSettings.globalize_path("res://../qa/local/country/")
var capture:=false
var samples:=0

func _initialize():
	run.call_deferred()

func expect(ok:bool,label:String):
	if not ok:
		print("FAIL ",label)
		failed=true

func shot(label:String):
	if not capture: return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	expect(img.save_png(folder+label+".png")==OK,label)

func walk(at:Vector2,dir:Vector2,n:int):
	var t=s.trip
	t.restore(s,t.path.city_at(at),t.path.local_point(at))
	for j in n:
		var last:Vector2=s.hero.position
		var camera:Vector2=s.cam.position
		t.advance(s,dir,1./60.)
		t.tick(s,0.)
		var length:=last.distance_to(s.hero.position)
		expect(length>.1 and length<6. and camera.distance_to(s.cam.position)<10.,"walk %s %s"%[last,dir])
		if length<.1: return

func cross_edge(start:Vector2,outward:Key,inward:Key,label:String):
	var free:bool=s.towers.free
	s.restart()
	s.towers.free=free
	s.hero.position=start
	s.cam.position=start-Vector2(0,34)
	s.follow(1.)
	for code in [outward,inward]:
		s.send_key(code)
		for i in 70:
			var p:Vector2=s.hero.position
			var eye:Vector2=s.cam.position
			s._process(.025)
			var d:=p.distance_to(s.hero.position)
			expect(d>1. and d<4. and eye.distance_to(s.cam.position)<12.,"boundary "+label+" "+str(p))
			if d<1.: break
		s.send_key(code,false)
		expect(s.trip.active==(code==outward),"mode "+label)
		await shot(label+str(code==outward))
	expect(start.distance_to(s.hero.position)<1.,"return "+label)

func free_map(p:Vector2):
	s.atlas.open()
	s.atlas.fit()
	var old:Vector2=s.hero.position
	s.click(s.atlas.project(p))
	expect(s.hero.position==old,"selection must not move")
	expect(s.towers.reason(s.atlas.destination).is_empty(),"valid selection")
	s.click(s.atlas.WARP.get_center())
	expect(s.trip.active and not s.trip.in_town and p.distance_to(s.hero.position)<2.,"free travel "+str(p))

func run():
	capture="--capture" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(folder)
	s=load("res://village.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.journal.folder="user://qa-trips/country-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	s.click(Vector2(760,365))
	expect(s.towers.free and not s.paused,"create free world")
	await process_frame
	await process_frame
	expect(s.minimap.visible and s.minimap.mouse_filter==Control.MOUSE_FILTER_IGNORE,"valley minimap")
	var fixed:Vector2=s.minimap.position
	await shot("village13")
	s.change_room(true)
	s.refresh()
	await process_frame
	expect(s.minimap.visible and s.minimap.position==fixed,"mill minimap")
	await shot("mill13")
	s.change_room(false)
	s.mine.enter()
	s.refresh()
	await process_frame
	await process_frame
	expect(s.inside and s.mine.active and s.minimap.visible,"mine minimap")
	await shot("mine13")
	s.restart()
	s.towers.free=true
	await cross_edge(Vector2(-144,-1040),KEY_UP,KEY_DOWN,"north")
	await cross_edge(Vector2(2510,746),KEY_RIGHT,KEY_LEFT,"east")
	var t=s.trip
	var path=t.path
	var wild=path.wild
	print("BOUNDS ",wild.bounds," BRIDGES ",wild.bridges," BANDS ",t.road.country.bands.size())
	s.battle.heat=1.
	expect(not s.towers.reason(path.GATE+wild.PLACES[13][1]).is_empty(),"combat warp guard")
	s.restart()
	s.towers.free=true
	free_map(path.GATE+wild.PLACES[13][1])
	var legacy=s.journal.collect(s)
	legacy.countryside="true"
	expect(not s.journal.valid(s,legacy),"marker type")
	legacy.erase("countryside")
	legacy.liujin=[false,path.stream,-2000.]
	s.journal.adapt_layout(s,legacy)
	expect(not s.journal.valid(s,legacy),"original stream stays blocked")
	legacy.liujin=[false,4110,-150]
	s.journal.adapt_layout(s,legacy)
	expect(s.journal.valid(s,legacy) and legacy.liujin[2]!=-150,"lake migration")
	var corner:Vector2=path.finish+Vector2(0,1411)
	var hamlets=preload("res://logic/hamlets.gd")
	for i in hamlets.GROUPS:
		var cells:Dictionary={}
		var tile:=Vector2(1672,941)
		cells[((wild.PLACES[i][1]-corner)/tile).floor()]=true
		for row in hamlets.GROUPS[i]:
			cells[((Vector2(row[1],row[2])-corner)/tile).floor()]=true
		expect(cells.size()>=3,"hamlet extent "+str(i))
	# 检查整张图集的外接框，防止屋顶重叠但底部碰撞仍然通过。
	var occupied:Array[Rect2]=[]
	for site in wild.PLACES:
		occupied.append(Rect2(site[1]-Vector2(site[3]*.5,site[3]),Vector2.ONE*site[3]))
	for home in wild.homes:
		var area:=Rect2(home[1]-Vector2(home[2]*.5,home[2]),Vector2.ONE*home[2])
		for prior in occupied:
			expect(not prior.grow(24).intersects(area),"overlap "+str(home))
		occupied.append(area)
		expect(path.allows(false,home[1]),"courtyard "+str(home))
	for wall in wild.new_walls:
		var p:Vector2=wall.get_center()
		var data=s.journal.collect(s)
		data.liujin=[false,p.x,p.y]
		s.journal.adapt_layout(s,data)
		expect(not s.journal.valid(s,data),"current wall blocked")
		data.erase("hamlets")
		s.journal.adapt_layout(s,data)
		expect(s.journal.valid(s,data) and data.liujin[2]>wall.end.y,"legacy wall "+str(p))
	var save_folder:String=s.journal.folder
	s.journal.folder+="/migration"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(s.journal.folder))
	var fixture=s.journal.collect(s)
	fixture.erase("hamlets")
	var wall_center:Vector2=wild.new_walls[0].get_center()
	fixture.liujin=[false,wall_center.x,wall_center.y]
	var filename:String=s.journal.folder+"/trip-00001.json"
	var legacy_file:=FileAccess.open(filename,FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify(fixture))
	legacy_file.close()
	var digest:=FileAccess.get_sha256(filename)
	s.journal.load_latest(s)
	s.journal.load_latest(s)
	expect(t.active and s.hero.position.distance_to(path.GATE+Vector2(wall_center.x,wild.new_walls[0].end.y+16.))<.1,"disk migration")
	expect(FileAccess.get_sha256(filename)==digest and s.towers.free and s.battle.coins==fixture.coins,"unchanged legacy file and progress")
	s.journal.folder=save_folder
	print("HAMLETS groups=",hamlets.GROUPS.size()," exteriors=",wild.homes.size()," walls=",wild.new_walls.size())
	for i in wild.routes.size():
		var line:PackedVector2Array=wild.routes[i]
		for j in range(1,line.size()):
			var a:=line[j-1]
			var b:=line[j]
			var steps:=ceili(a.distance_to(b)/5.)
			for k in steps+1:
				var p:=a.lerp(b,float(k)/steps)
				samples+=1
				if not path.traversable(p+path.GATE):
					expect(false,"route %d segment %d at %s"%[i,j,p])
					break
	for y in range(-3040,int(wild.valley.position.y)+21,3):
		var section:Vector2=wild.channel(y)
		expect(not path.allows(false,Vector2(section.x,y)),"watercourse "+str(y))
	for lake in wild.LAKES:
		expect(not path.allows(false,Vector2(lake.x,lake.y)),"lake")
	for block in wild.blocks:
		expect(not path.allows(false,block.get_center()),"wall")
	for i in wild.PLACES.size():
		var p:Vector2=wild.PLACES[i][1]
		t.restore(s,false,p)
		expect(path.valid([false,p.x,p.y]),"site "+str(i))
		expect(s.towers.region(p+path.GATE)==s.towers.Region.ROAD,"map "+str(i))
		expect(s.journal.valid(s,s.journal.collect(s)),"save "+str(i))
		await shot("place%02d"%i)
	s.journal.save(s)
	var before:Vector2=s.hero.position
	s.restart()
	s.journal.load_latest(s)
	s.journal.load_latest(s)
	expect(s.hero.position.distance_to(before)<.1 and t.active and not t.in_town,"southeast restore")
	for i in 5:
		var door:Vector2=t.town.position+Vector2(836+1672*i,2823)
		walk(door-Vector2(0,130),Vector2.DOWN,100)
		await shot("exit%d"%i)
		walk(door+Vector2(0,130),Vector2.UP,100)
		# 走完整段由青砖收窄为土路的过渡带，实际步长取决于当前角色。
		walk(door+Vector2(0,20),Vector2.DOWN,345)
		if capture:
			s.zoom_level=.85
			t.restore(s,false,door-path.GATE+Vector2(0,310))
			await shot("approach%d"%i)
			s.zoom_level=1.
		await process_frame
		expect(s.minimap.visible and s.minimap.position==fixed,"south minimap "+str(i))
		expect(s.minimap.focus.distance_to((s.hero.position-s.minimap.origin)/s.minimap.STEP)<.01,"world projection")
		walk(door+Vector2(0,780),Vector2.UP,345)
	for p in wild.bridges:
		walk(p+path.GATE-Vector2(200,0),Vector2.RIGHT,190)
		await shot("bridge%d"%int(p.y))
		walk(p+path.GATE+Vector2(200,0),Vector2.LEFT,190)
	for x in [3344,5016,6688,1672]:
		for y in [859,1810,2650]:
			var at:Vector2=t.town.position+Vector2(x,y)
			walk(at-Vector2(90,0),Vector2.RIGHT,90)
			walk(at+Vector2(90,0),Vector2.LEFT,90)
			await shot("street%d-%d"%[x,y])
	s.world_clock.hour=23.999
	s._process(.05)
	expect(s.world_clock.hour<.01,"midnight")
	t.restore(s,false,wild.PLACES[0][1])
	await shot("night")
	if capture:
		for i in [1,2,7,12,13,15,19]:
			t.restore(s,false,wild.PLACES[i][1])
			await shot("night%02d"%i)
		t.climate.weather=1
		t.climate.manual_weather=true
		t.climate.tick_weather(5.)
		s.world_clock.hour=22.
		s.world_clock.tick_time(0.)
		s.zoom_level=.85
		t.restore(s,false,corner+Vector2(2508,375))
		await shot("rain-night")
		s.zoom_level=1.75
		t.restore(s,false,corner+Vector2(2508,90))
		await shot("rain-steps")
		for weather in [1,2,3]:
			t.climate.weather=weather
			t.climate.manual_weather=true
			t.climate.tick_weather(5.)
			s.world_clock.hour=8.
			s.world_clock.tick_time(0.)
			s.zoom_level=.85 if weather==1 else 1.75
			t.restore(s,true,Vector2(3344,850))
			await shot("rain%d"%weather)
		s.zoom_level=1.
		for pt in [Vector2(-1100,-850),Vector2(-1530,-1250),Vector2(12670,-4310),Vector2(12850,-6000),Vector2(16450,-2870),Vector2(15400,2260)]:
			t.restore(s,false,pt)
			await shot("field%d"%int(pt.x))
	s.atlas.open()
	s.atlas.fit()
	await process_frame
	await process_frame
	expect(not s.minimap.visible,"atlas covers minimap")
	await shot("map")
	print("COUNTRY_TEST ",not failed," samples=",samples)
	for player in s.find_children("*","AudioStreamPlayer",true,false): player.stop()
	s.queue_free()
	await process_frame
	await create_timer(.35).timeout
	quit(1 if failed else 0)
