extends SceneTree

# Run against either checkout. No change to the lab scene is needed to capture a baseline.
# Each row: eight locomotion poses, then one whole action (including queued cuts), then recovery.
var pixels := 0
var missing := 0
var arrows := 0
var drift := 0
var captures := 0
var seams := 0
var leaks := 0
var lost_grips := 0

func _initialize():
	run.call_deferred()

func run():
	var lab = load("res://lab.tscn").instantiate()
	lab.capture = true
	root.add_child(lab)
	var doll = lab.doll
	var args = OS.get_cmdline_user_args()
	var dest = "review" if args.is_empty() else args[0].validate_filename()
	var folder = ProjectSettings.globalize_path("res://../qa/local/"+dest+"/")
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	lab.command("slow")
	lab.command("pause")
	lab.command("plus")
	for body in 2:
		doll.set_body_type(body)
		for mode in 4:
			lab.select_mode(mode)
			for gait in ["idle","walk","run"]:
				var sheet = Image.create(128*23,112*8,false,Image.FORMAT_RGBA8)
				for v in 8:
					lab.face(v)
					doll.stop_action()
					doll.phase = 0
					doll.play_action(gait)
					for frame in 23:
						if frame==8: lab.attack()
						if frame in [9,13] and mode in [0,3]: lab.attack()
						await RenderingServer.frame_post_draw
						var pic = lab.canvas.get_texture().get_image()
						if mode in [0,2] and v in [1,7] and frame<8:
							# Column 17, row 37 stays clear of the near sword guard during running.
							var origin = lab.ANCHOR + doll.sprite.get_bone_transform("body").origin
							var seam = Vector2i(origin) + Vector2i(6 if v==1 else -7,-27)
							seams+=1
							if pic.get_pixelv(seam).to_rgba32()!=0xf4dec4ff:
								leaks+=1
								if leaks<4: print("Seam mismatch ",seam," ",doll.last_tracks)
						if mode in [0,2] and v in [1,2,6,7] and doll.action!="":
							check_palm(lab,pic)
						if mode==1 and v in [1,7] and doll.action=="draw":
							check_arrow(lab,pic)
						sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(frame*128,v*112))
						if body==mode%2 and gait=="idle" and v==[2,1,7,6][mode] and frame==[9,12,13,10][mode]:
							save(root.get_texture().get_image(),folder+"scene%d.png"%mode)
						lab.step_pose()
				var name = "%d-%d-%s.png"%[body,mode,gait]
				save(sheet,folder+name)
	var ok = missing+drift+leaks+lost_grips==0 and captures==28 and pixels==2520 and arrows==96 and seams==192
	print("DEPTH_TEST samples=",seams," leaks=",leaks," covered_bow_grips=",lost_grips)
	print("FRAME_TEST ",ok," samples=",2*4*3*8*23," palm_pixels=",pixels,
		" missing=",missing," diagonal_shots=",arrows," drift=",drift)
	quit(int(not ok))

func save(image,path):
	if image.save_png(path)==OK:
		captures+=1
	else:
		push_error("Capture failed: "+path)

# A flipped texel at x covers [-x-1,-x). Sample the visible palm, not the isolated PNG.
func center(lab,hand):
	var p = lab.ANCHOR + lab.doll.get_grip_transform(hand).origin
	if lab.doll.view in [1,2,3]:
		p.x-=1
	return Vector2i(p.round())

func check_palm(lab,pic):
	var p = center(lab,"main")
	for v in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		pixels+=1
		var c = pic.get_pixelv(p+v)
		if c.a<1 or c.r<.8 or c.g<.48 or c.b<.4:
			if missing<8: print("Missing palm ",lab.doll.last_tracks," ",v," ",c)
			missing+=1

func check_arrow(lab,pic):
	var p = center(lab,"off")
	if lab.doll.view==1:
		var fingers := 0
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if pic.get_pixelv(p+offset).to_rgba32() in [0xffdbc3ff,0xfff0d8ff,0xde927cff,0xe6a38dff]:
				fingers+=1
		if fingers<2: lost_grips+=1
	var dir = Vector2i(1 if lab.doll.view==1 else -1,1)
	var found := false
	var bad := false
	for y in range(pic.get_height()):
		for x in range(pic.get_width()):
			var c = pic.get_pixel(x,y)
			if c.to_rgba32()!=0xbc7a47ff: continue
			found=true
			var d = Vector2i(x,y)-p
			if d.x!=dir.x*d.y or (lab.doll.tick==6 and d.y<6):
				bad=true
	arrows+=1
	if bad or found!=(lab.doll.tick!=7):
		if drift<5: print("Arrow drift ",lab.doll.last_tracks)
		drift+=1
