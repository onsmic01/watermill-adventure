extends RefCounted
const OUT = "res://../qa/local/"
var lab
var doll
var times := []

func shot(name):
	await RenderingServer.frame_post_draw
	var screen = lab.get_viewport().get_texture().get_image()
	screen.save_png(ProjectSettings.globalize_path(OUT+name+".png"))

func sample():
	await RenderingServer.frame_post_draw
	return lab.canvas.get_texture().get_image()

func run(scene):
	lab = scene
	doll = lab.doll
	await RenderingServer.frame_post_draw
	await shot("lab")
	var sheet = Image.create(128*8,112*4,false,Image.FORMAT_RGBA8)
	var frames = Image.create(128*4,112*16,false,Image.FORMAT_RGBA8)
	var start = Time.get_ticks_usec()
	for m in 2:
		doll.set_body_type(m)
		for row in 2:
			lab.select_mode([0,1,2,3][2*m+row])
			for v in 8:
				lab.face(v)
				doll.stop_action()
				lab.attack()
				doll.advance(.3 if row==1 and m==0 else .52 if m==1 and row==0 else .12)
				var pic = await sample()
				times.append(lab.response)
				sheet.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(v*128,(2*m+row)*112))
				if v==0 and m==0 and row==0: pic.save_png(ProjectSettings.globalize_path(OUT+"transparent.png"))
	for mode in 4:
		doll.set_body_type(mode%2)
		lab.select_mode(mode)
		lab.face([7,6,1,0][mode])
		doll.equip_part("coat","forest" if mode==2 else "linen")
		doll.equip_part("cape","ruby" if mode==3 else "none")
		doll.stop_action()
		doll.play_action("run" if mode%3==0 else "idle")
		doll.phase = 0
		lab.attack()
		for k in 16:
			if mode%3==0 and k in [1,5]: lab.attack()
			var pic = await sample()
			frames.blit_rect(pic,Rect2i(0,0,128,112),Vector2i(mode*128,k*112))
			doll.advance(.1)
	var motion = Image.create(128*8,112*4,false,Image.FORMAT_RGBA8)
	lab.select_mode(0)
	doll.equip_part("cape","none")
	for row in 4:
		doll.set_body_type(row%2)
		doll.equip_part("coat","forest" if row%2 else "linen")
		lab.face([2,0,1,6][row])
		doll.stop_action()
		doll.phase = 0
		doll.play_action("run" if row<2 else "idle")
		if row>=2: doll.play_action("jump")
		for k in 8:
			motion.blit_rect(await sample(),Rect2i(0,0,128,112),Vector2i(k*128,row*112))
			doll.advance(1.0/12 if row<2 else doll.DURATIONS.jump/8)
	motion.save_png(ProjectSettings.globalize_path(OUT+"motion.png"))
	times.sort()
	print("RENDER samples=96 mean_ms=", (Time.get_ticks_usec()-start)/96000.0,
		" input_to_post_draw_us_median=",times[16]," max=",times.back())
	sheet.save_png(ProjectSettings.globalize_path(OUT+"eight.png"))
	frames.save_png(ProjectSettings.globalize_path(OUT+"poses.png"))
	doll.play_action("idle")
	lab.face(3)
	lab.command("debug")
	lab.command("slow")
	lab.attack()
	doll.advance(.12)
	await shot("inspect")
	var a = await sample()
	lab.command("snap")
	await shot("single")
	var b = await sample()
	print("SNAP_COMPARE identical=",a.get_data()==b.get_data())
