extends SceneTree

const Blade = preload("res://logic/ice_blade.gd")
const Original = preload("res://logic/traveler_art.gd")
const Equipped = preload("res://logic/equipped_art.gd")
const Traveler = preload("res://logic/traveler.gd")
const Lab = preload("res://weapon_lab.tscn")
var ok := true
var lab

func _init():
	run.call_deferred()

func expect(value:bool, description:String):
	if not value:
		print("FAIL ",description)
		ok = false

func parity():
	var old := Original.new()
	var current := Equipped.new()
	var frames := 0
	for body in 2:
		for d in 8:
			for art in [old,current]:
				art.model = body
				art.west = d > 4
				art.colors(d%5,(body+d)%5,15)
				art.boots = true
			for action in ["","slash","return","finish","cast"]:
				for t in [0.,.18,.38,.55,.95]:
					for art in [old,current]:
						art.sheathed = t == .55
						art.paint(mini(d,8-d),t,t*TAU,float(t>.2),float(t>.3),action,t,0)
					expect(old.img.get_data()==current.img.get_data(),"layer parity %d %d %s %.2f" % [body,d,action,t])
					frames += 1
	print("BLADE_PARITY ",frames," ",ok)

func timing():
	var traveler := Traveler.new()
	expect(Traveler.COMBO == Blade.COMBO,"combo order")
	for move in Blade.COMBO:
		traveler.play(move,2)
		traveler.burst = false
		traveler.tick(Blade.duration(move)*(Blade.IMPACT-.001),2)
		expect(not traveler.burst,"early "+move)
		traveler.tick(Blade.duration(move)*.002,2)
		expect(traveler.burst,"impact "+move)
	traveler.free()

func click(p:Vector2, button:=MOUSE_BUTTON_LEFT):
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = button
	e.pressed = true
	lab._input(e)
	e.pressed = false
	lab._input(e)

func capture(label:String):
	if "--capture" not in OS.get_cmdline_user_args(): return
	lab.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://../qa/local/weapon-"+label+".png"
	expect(root.get_texture().get_image().save_png(path)==OK,"save "+label)

func press(code:Key):
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	lab._input(e)

func run():
	parity()
	timing()
	lab = Lab.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	await process_frame
	await capture("display")
	click(lab.BUTTONS.left.get_center())
	click(lab.CENTER,MOUSE_BUTTON_WHEEL_DOWN)
	click(lab.BUTTONS.grip.get_center())
	expect(lab.angle!=lab.DEFAULT_ANGLE and lab.zoom==11 and lab.pivot,"rotate, zoom, grip")
	await capture("grip")
	click(lab.BUTTONS.reset.get_center())
	expect(lab.angle==lab.DEFAULT_ANGLE and lab.zoom==12 and not lab.pivot,"reset")
	click(lab.BUTTONS.play.get_center())
	expect(lab.testing and lab.playing,"start combo")
	lab.advance(Blade.duration("slash")*Blade.IMPACT)
	expect(lab.total==16,"first hit")
	await capture("hit")
	lab.advance(3.)
	lab.advance(3.)
	expect(lab.total==67 and lab.results.size()==3 and not lab.playing,"no double damage")
	await capture("combo")
	click(lab.CENTER+Vector2.LEFT*lab.scale_factor()*60)
	click(lab.BUTTONS.play.get_center())
	lab.advance(2.)
	expect(lab.total==32,"rear sweep only")
	click(lab.CENTER+Vector2.RIGHT*lab.scale_factor()*128)
	click(lab.row(2).get_center())
	lab.advance(1.)
	expect(lab.total==0 and lab.results=={2:false},"single miss")
	press(KEY_R)
	press(KEY_TAB)
	expect(not lab.testing and lab.results.is_empty(),"return to display")
	click(lab.BUTTONS.speed.get_center())
	press(KEY_2)
	lab._process(Blade.duration("return")*.4)
	expect(lab.speed==1. and lab.total==19 and lab.results.size()==1,"keyboard and speed")
	press(KEY_SPACE)
	lab.advance(3.)
	expect(lab.results.size()==3 and lab.total==67,"keyboard combo")
	for move in Blade.COMBO:
		var radius := Blade.radius(move)
		expect(Blade.covers(move,Vector2.RIGHT*radius,Vector2.RIGHT),"edge "+move)
		expect(not Blade.covers(move,Vector2.RIGHT*(radius+.01),Vector2.RIGHT),"outside "+move)
		expect(Blade.covers(move,Vector2.LEFT*24,Vector2.RIGHT),"close "+move)
		expect(Blade.covers(move,Vector2.UP*25,Vector2.RIGHT)==(move=="finish"),"side "+move)
	print("WEAPON_TEST ",ok)
	quit(0 if ok else 1)
