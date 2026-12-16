extends SceneTree
var s
var failed:=false
var folder:String
var capture:=false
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

func round_trip():
	var before:Vector2=s.hero.position
	var city:bool=s.trip.in_town
	key(KEY_F5)
	expect(s.journal.last_path!="","saved")
	s.restart()
	key(KEY_F9)
	key(KEY_F9)
	expect(s.trip.active and s.trip.in_town==city and before.distance_to(s.hero.position)<.1,"restore")

func run():
	capture="--capture" in OS.get_cmdline_user_args()
	folder=ProjectSettings.globalize_path("res://../qa/local/road/")
	DirAccess.make_dir_recursive_absolute(folder)
	s=load("res://village.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.journal.folder="user://qa-trips/road-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	var trip=s.trip
	var path=trip.path
	print("ROAD length=",path.miles[-1]," end=",path.finish," brook=",path.sample(path.stream))
	expect(absf(path.miles[-1]-15048.)<.05 and path.finish.y<0.,"arc length")
	expect(s.journal.valid(s,s.journal.collect(s)),"old save")
	key(KEY_TAB)
	await snap("map")
	s.click(Vector2(618,246))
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
	var shots:=0
	for i in 1600:
		s._process(.05)
		if trip.in_town: break
		expect(path.allows(false,s.hero.position),"road")
		if shots<trip.road.STOPS.size() and path.sample(s.hero.position.x).y>=trip.road.STOPS[shots]:
			await snap("road%02d"%shots)
			if shots==3:
				round_trip()
				key(KEY_L)
			shots+=1
	expect(trip.in_town and shots==10,"arrive at west gate")
	await snap("entry")
	for i in 88: trip.advance(s,Vector2.RIGHT,.05)
	expect(absf(s.hero.position.x-(trip.ENTRY.x+4.4*s.Rules.player.walk))<1.,"town movement")
	expect(path.allows(true,s.hero.position),"walk to bridge")
	for i in 55: trip.advance(s,Vector2.DOWN,.05)
	expect(s.hero.position.y>1790 and path.allows(true,s.hero.position),"bridge")
	round_trip()
	await snap("bridge")
	for i in 55: trip.advance(s,Vector2.UP,.05)
	for i in 88: trip.advance(s,Vector2.LEFT,.05)
	expect(s.hero.position.distance_to(trip.ENTRY)<1,"return to gate")
	key(KEY_G)
	key(KEY_H)
	for i in 1600:
		s._process(.05)
		if not trip.active: break
	expect(not trip.active and s.hero.position.distance_to(path.GATE)<1,"return")
	if capture: expect(sheet.save_png(folder+"route.png")==OK,"route sheet")
	print("LIUJIN_ROAD_TEST ",not failed," stops=",shots)
	s.queue_free()
	await process_frame
	quit(int(failed))
