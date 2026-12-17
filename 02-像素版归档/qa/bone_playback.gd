extends SceneTree

# Drive the lab's real quarter-speed clock and combo queue. No artificial frame advance.
# Pass -- --matrix [repetitions] to rotate through bodies, directions and gaits.
var lab
var doll
var failures := 0
var cycles := 0
var exposures := 0
var elapsed_ms := 0
var max_gap := 0
var folder := ""

func _initialize():
	run.call_deferred()

func run():
	lab = load("res://lab.tscn").instantiate()
	root.add_child(lab)
	doll = lab.doll
	var args = OS.get_cmdline_user_args()
	var matrix = "--matrix" in args
	var repetitions = maxi(1,int(args[1])) if matrix and args.size()>1 else 1
	folder = ProjectSettings.globalize_path("res://../qa/local/playback/")
	DirAccess.make_dir_recursive_absolute(folder)
	lab.command("slow")
	# Isolate playback from desktop input while retaining the same update and redraw path.
	lab.capture=true
	lab.set_process_input(false)
	await RenderingServer.frame_post_draw
	var start = Time.get_ticks_msec()
	for batch in repetitions:
		var cases = [[0,2],[1,1],[2,7],[3,6],[0,0],[3,0],[2,0]]
		for i in (192 if matrix else cases.size()):
			var mode = i%4 if matrix else cases[i][0]
			var v = (i/4)%8 if matrix else cases[i][1]
			var body = (i/32)%2 if matrix else mode%2
			var gait = ["idle","walk","run"][i/64] if matrix else "idle"
			doll.set_body_type(body)
			doll.set_dye("coat","forest" if batch%2 else "linen")
			doll.set_dye("hair","lilac" if (batch/2)%2 else "natural")
			doll.equip_part("cape","ruby" if (batch/4)%2 else "none")
			lab.select_mode(mode)
			lab.face(v)
			doll.play_action(gait)
			await play(mode,not matrix,i)
			cycles+=1
			elapsed_ms = Time.get_ticks_msec()-start
			if cycles%32==0:
				print("PLAYBACK_PROGRESS cycles=",cycles," seconds=",elapsed_ms/1000," failures=",failures,
					" memory=",OS.get_static_memory_usage()," max_gap_ms=",max_gap)
	print("PLAYBACK_TEST ",failures==0," cycles=",cycles," exposures=",exposures,
		" duration_ms=",elapsed_ms," max_gap_ms=",max_gap," failures=",failures)
	quit(int(failures>0))

func play(mode,record,index):
	var keys := []
	var expected := []
	for action in [["slash","return","finish"],["draw"],["cast"],["slash","return","finish"]][mode]:
		for k in doll.COUNTS[action]:
			expected.append(action+str(k))
	var strip = Image.create(128*(expected.size()+2),112,false,Image.FORMAT_RGBA8) if record else null
	await RenderingServer.frame_post_draw
	if record: put(strip,0)
	lab.attack()
	var last = Time.get_ticks_usec()
	while doll.action!="":
		await RenderingServer.frame_post_draw
		var id = doll.action+str(doll.tick)
		if keys.is_empty() or keys.back()!=id:
			keys.append(id)
			if record and keys.size()<=expected.size(): put(strip,keys.size())
			if not record and keys.size()==3:
				var pic = lab.canvas.get_texture().get_image()
				if pic.get_used_rect().size.y<50:
					failures+=1
					print("EMPTY_FRAME ",cycles," ",doll.last_tracks)
			if doll.action in ["slash","return"] and doll.tick==1: lab.attack()
		var now = Time.get_ticks_usec()
		var dt = (now-last)*.000001
		last = now
		max_gap=maxi(max_gap,int(dt*1000))
		lab.advance_motion(dt,Vector2.ZERO,doll.gait=="run")
	await RenderingServer.frame_post_draw
	if record:
		put(strip,expected.size()+1)
		strip.save_png(folder+"slow%d.png"%index)
	exposures+=keys.size()
	if keys!=expected or doll.queued or doll.elapsed!=0 or not lab.slow:
		failures+=1
		print("PLAYBACK_GAP ",cycles," ",keys," ",doll.last_tracks)

func put(strip,frame):
	var pic = lab.canvas.get_texture().get_image()
	strip.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(frame*128,0))
