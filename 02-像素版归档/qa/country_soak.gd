extends SceneTree
# 无窗口长测，默认一轮。引擎参数 --max-fps 20 控制帧率，脚本参数 -- --seconds=... 控制时长。
var s
var start_ms:int
var seconds:=0
var frames:=0
var completed:=0
var distance:=0.
var saves:=0
var next_report:=60
var failed:=false
var laps:=0
var nights:=0
var seen:int=0
var initial_memory:=0

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="): seconds=maxi(0,int(arg.get_slice("=",1)))
	run.call_deferred()

func elapsed()->int:
	return (Time.get_ticks_msec()-start_ms)/1000

func report():
	print("PATROL t=",elapsed()," laps=",laps," legs=",completed," frames=",frames," px=",roundi(distance)," midnight=",nights," sky=",seen," saves=",saves," memory_delta=",OS.get_static_memory_usage()-initial_memory)

func end_now()->bool:
	return failed or (seconds>0 and elapsed()>=seconds)

func check(ok:bool,what:String):
	if not ok:
		print("FAIL ",what," position=",s.hero.position," frame=",frames)
		failed=true

func verify_save():
	var at:Vector2=s.hero.position
	var hour:float=s.world_clock.hour
	s.journal.save(s)
	var data=s.journal.read_latest(s)
	check(data.has("liujin") and s.journal.valid(s,data),"round trip")
	if failed: return
	var xy:=Vector2(data.liujin[1],data.liujin[2])
	check(xy.distance_to(s.trip.path.local_point(at))<.01 and absf(data.hour-hour)<.001,"coordinate or time")
	saves+=1

func patrol(line:PackedVector2Array):
	var t=s.trip
	var path=t.path
	var at:Vector2=path.GATE+line[0]
	t.restore(s,path.city_at(at),path.local_point(at))
	for k in range(1,line.size()):
		var target:Vector2=path.GATE+line[k]
		while s.hero.position.distance_to(target)>.05:
			if end_now(): return
			var old:Vector2=s.hero.position
			var before:Vector2=s.cam.position
			var hour:float=s.world_clock.hour
			var dt:float=[.025,.03333333,.05,.0625][(frames/181)%4]
			var speed:float=s.Rules.player.walk
			dt=minf(dt,old.distance_to(target)/speed)
			t.advance(s,old.direction_to(target),dt)
			s._process(dt)
			var moved:=old.distance_to(s.hero.position)
			check(t.active and path.traversable(s.hero.position),"collision")
			check(absf(moved-speed*dt)<.015,"stride")
			check(before.distance_to(s.cam.position)<23. and s.cam.position.is_finite(),"camera")
			check(absf(fposmod(hour+dt*.1,24.)-s.world_clock.hour)<.0001,"clock")
			if hour>s.world_clock.hour: nights+=1
			seen|=1<<s.world_clock.weather
			frames+=1
			distance+=moved
			if frames%1200==0: verify_save()
			if elapsed()>=next_report:
				report()
				next_report+=60
			if seconds>0 or frames%120==0: await process_frame
	completed+=1

func run():
	s=load("res://village.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.restart()
	s.journal.folder="user://qa-trips/patrol-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	var path=s.trip.path
	var lines:Array[PackedVector2Array]=[]
	# 村口交接另由 country_check 使用真实按键覆盖。
	for road in path.wild.routes:
		var line:=PackedVector2Array()
		for p in road:
			if not path.wild.valley.grow(5.).has_point(p): line.append(p)
		if line.size()>1: lines.append(line)
	var town:Vector2=s.trip.town.position-path.GATE
	for y in [858,1412,1810,2650]:
		lines.append(PackedVector2Array([town+Vector2(62,y),town+Vector2(8230,y)]))
	for x in [836,5844]:
		lines.append(PackedVector2Array([town+Vector2(x,1435),town+Vector2(x,1820)]))
	start_ms=Time.get_ticks_msec()
	initial_memory=OS.get_static_memory_usage()
	while not end_now():
		for line in lines:
			if end_now(): break
			s.zoom_level=[.85,1.,1.38,1.75][(completed+laps)%4]
			await patrol(line)
			line.reverse()
		if end_now(): break
		laps+=1
		report()
		if seconds==0: break
	report()
	print("COUNTRY_SOAK ",not failed)
	for player in s.find_children("*","AudioStreamPlayer",true,false): player.stop()
	s.queue_free()
	await process_frame
	await create_timer(.35).timeout
	quit(1 if failed else 0)
