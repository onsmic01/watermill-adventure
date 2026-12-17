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
var south_cuts := 0
var short_cuts := 0
var reversed := 0
var previous_tip := 0.0
var casts := 0
var changed_wands := 0
var missed_gems := 0
var back_leaks := 0
var rear_frames := 0
var grip_frames := 0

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
	var side_changes = 0
	for body in 2:
		doll.set_body_type(body)
		for mode in 4:
			# Fit the downward flare above the lab's keyboard hints in scene2.
			lab.zoom = 4 if mode==2 else 6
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
						if mode==2 and doll.action=="cast":
							check_wand(lab,pic)
						if mode in [0,3] and v==0 and doll.action!="":
							check_south_cut(lab,pic)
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
						if mode==1 and v in [6,7]:
							var grip = center(lab,"off")
							grip_frames+=1
							for delta in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
								var skin = pic.get_pixelv(grip+delta)
								if skin.a<1 or skin.r<0.8 or skin.g<0.48 or skin.b<0.4:
									lost_grips+=1
						if mode==1 and v in [3,4,5] and doll.action=="draw":
							rear_frames+=1
							var origin = Vector2i(lab.ANCHOR+doll.sprite.get_bone_transform("body").origin)
							for y in range(-29,-21):
								for x in range(-6,5):
									if pic.get_pixelv(origin+Vector2i(x,y)).to_rgba32() in [0xbc7a47ff,0xfff1ceff]:
										back_leaks+=1
						sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(frame*128,v*112))
						if body==mode%2 and gait=="idle" and v==[2,1,0,6][mode] and frame==[9,12,13,10][mode]:
							save(root.get_texture().get_image(),folder+"scene%d.png"%mode)
						lab.step_pose()
				if gait=="idle" and mode in [0,3]:
					# Back edge of the east-facing tunic and the resting west sleeve.
					for region in [Rect2i(55,2*112+51,8,15),Rect2i(63,6*112+51,9,15)]:
						var rest = sheet.get_region(region).get_data()
						for k in range(8,21):
							var cut = Rect2i(region.position+Vector2i(128*k,0),region.size)
							if sheet.get_region(cut).get_data()!=rest:
								side_changes+=1
					if mode==0:
						# Mirror the west shoulder and sleeve, excluding the moving forearm.
						var west = sheet.get_region(Rect2i(62,6*112+52,6,10))
						west.flip_x()
						for k in range(8,21):
							var east = sheet.get_region(Rect2i(60+128*k,2*112+52,6,10))
							if east.get_data()!=west.get_data():
								side_changes+=1
				var name = "%d-%d-%s.png"%[body,mode,gait]
				save(sheet,folder+name)
	print("SIDE_CUT_TEST changed_regions=",side_changes)
	var cape_ok = await check_cape(lab,folder)
	var gear_ok = await check_gear(lab,folder)
	var robe_ok = await check_robes(lab,folder)
	print("REAR_DRAW_TEST frames=",rear_frames," leaks=",back_leaks," cape=",cape_ok)
	var ok = side_changes==0 and missing+drift+leaks+lost_grips==0 and captures==28 and pixels==2520 and arrows==96 and seams==192
	ok = ok and robe_ok and gear_ok and cape_ok and rear_frames==144 and back_leaks==0 and grip_frames==276
	print("BOW_GRIP_TEST west_sw=",grip_frames," covered=",lost_grips)
	ok = ok and south_cuts==156 and short_cuts==0 and reversed==0
	ok = ok and casts==384 and changed_wands==0 and missed_gems==0
	print("WAND_TEST casts=",casts," changed_models=",changed_wands," missing_south_gems=",missed_gems)
	print("SOUTH_CUT_TEST frames=",south_cuts," length_errors=",short_cuts," direction_errors=",reversed)
	print("DEPTH_TEST samples=",seams," leaks=",leaks," covered_bow_grips=",lost_grips)
	print("FRAME_TEST ",ok," samples=",2*4*3*8*23," palm_pixels=",pixels,
		" missing=",missing," diagonal_shots=",arrows," drift=",drift)
	quit(int(not ok))

func check_robes(lab,folder):
	var doll = lab.doll
	doll.equip_part("cape","none")
	doll.equip_part("hat","none")
	doll.equip_part("coat","robe")
	var ok = true
	var count = 0
	for body in 2:
		doll.set_body_type(body)
		for mode in 4:
			lab.select_mode(mode)
			var sheet = Image.create(128*9,112*16,false,Image.FORMAT_RGBA8)
			for v in 8:
				lab.face(v)
				doll.stop_action()
				doll.phase = 0
				doll.play_action("idle")
				for k in 9:
					if k==1: lab.command("guard" if mode==3 else "sequence")
					var before = doll.last_tracks[3]
					var main = doll.get_grip_transform()
					var off = doll.get_grip_transform("off")
					for variant in 2:
						await RenderingServer.frame_post_draw
						var pic = lab.canvas.get_texture().get_image()
						sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(k*128,(v*2+variant)*112))
						count+=1
						lab.command("robe")
						if main!=doll.get_grip_transform() or off!=doll.get_grip_transform("off") or before!=doll.last_tracks[3]: ok=false
					if k: lab.step_pose()
			if sheet.save_png(folder+"robe-%d-%d.png"%[body,mode])!=OK: ok=false
	print("ROBE_COMPARE frames=",count," stable=",ok)
	return ok and count==1152

func check_gear(lab,folder):
	var doll = lab.doll
	doll.equip_part("cape","none")
	var count = 0
	var ok = true
	for body in 2:
		doll.set_body_type(body)
		for mode in [1,3]:
			lab.select_mode(mode)
			var outfit = "ranger" if mode==1 else "steel"
			doll.equip_part("coat",outfit)
			doll.equip_part("hat",outfit)
			var sheet = Image.create(128*8,112*8,false,Image.FORMAT_RGBA8)
			for view in 8:
				lab.face(view)
				doll.phase = 0
				doll.play_action("idle")
				lab.command("guard")
				for k in 8:
					await RenderingServer.frame_post_draw
					var pic = lab.canvas.get_texture().get_image()
					if doll.tick!=k or doll.action!=("draw" if mode==1 else "brace"): ok=false
					sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(k*128,view*112))
					count+=1
					lab.step_pose()
			if sheet.save_png(folder+"gear-%d-%d.png"%[body,mode])!=OK: ok=false
	print("GEAR_CAPTURE frames=",count," ok=",ok)
	return ok and count==256

func check_cape(lab,folder):
	var sheet = Image.create(128*8,112*4,false,Image.FORMAT_RGBA8)
	var doll = lab.doll
	lab.select_mode(0)
	doll.equip_part("cape","ruby")
	var ok = true
	for row in 4:
		doll.set_body_type(row/2)
		lab.face(2 if row%2==0 else 6)
		doll.stop_action()
		doll.phase = 0
		doll.play_action("run")
		for k in 8:
			await RenderingServer.frame_post_draw
			var pic = lab.canvas.get_texture().get_image()
			sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(k*128,row*112))
			var visible = 0
			for y in range(50,77):
				var width = 0
				for x in range(40,88):
					if pic.get_pixel(x,y).to_rgba32() in [0x47273eff,0x8f3854ff,0xba4755ff]:
						width+=1
				if width>3: ok=false
				if width>0: visible+=1
			if visible<10: ok=false
			lab.step_pose()
	return sheet.save_png(folder+"cape.png")==OK and ok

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

func check_wand(lab,pic):
	casts+=1
	var tr: Transform2D = lab.doll.get_grip_transform()
	var gem := tr.origin+tr.x*21
	if lab.doll.last_tracks[5]!="main_wand" or not lab.doll.sprite.get_bone_transform("tip").origin.is_equal_approx(gem):
		changed_wands+=1
	# In the front view the gem stays visible even during the flash.
	if lab.doll.view!=0: return
	var point := Vector2i((lab.ANCHOR+gem).round())
	for y in range(point.y-2,point.y+3):
		for x in range(point.x-2,point.x+3):
			if pic.get_pixel(x,y).to_rgba32() in [0xd791feff,0x583f87ff]:
				return
	missed_gems+=1

func check_south_cut(lab,pic):
	var tr: Transform2D = lab.doll.get_grip_transform()
	var grip: Vector2 = lab.ANCHOR+tr.origin
	var reach := 0.0
	# Sample the actual blade colours along its axis, including the tip across the shield.
	for y in range(int(grip.y)-31,int(grip.y)+32):
		for x in range(int(grip.x)-31,int(grip.x)+32):
			var offset := Vector2(x+.5,y+.5)-grip
			if absf(offset.cross(tr.x))>3.0: continue
			if pic.get_pixel(x,y).to_rgba32() in [0xefffffff,0x84e3ffff,0x32577cff]:
				reach=maxf(reach,offset.dot(tr.x))
	south_cuts+=1
	if reach<27.5 or reach>30.5 or lab.doll.last_tracks[5]!="main_sword":
		short_cuts+=1
		if short_cuts<4: print("South projection ",reach," ",lab.doll.last_tracks)
	var tip_x := tr.origin.x+tr.x.x*reach
	var tick: int = lab.doll.tick
	if (tick==1 and tip_x<=0) or (tick>1 and tip_x>=previous_tip) or (tick==lab.doll.COUNTS[lab.doll.action]-1 and tip_x>=0):
		reversed+=1
	previous_tip=tip_x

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
