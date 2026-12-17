extends Node2D
const Doll = preload("res://CharacterPaperDoll.gd")
const SOURCE = preload("res://reference.png")
const DIRS = ["南","东南","东","东北","北","西北","西","西南"]
const MODES = ["单手剑","弓箭","魔杖","剑盾"]
const NAMES = {"idle":"待机","walk":"行走","run":"奔跑","jump":"跳跃","slash":"挥击","return":"回锋","finish":"收势","draw":"拉弓","cast":"施法","brace":"举盾格挡"}
const COAT_NAMES = ["旅人","林卫","游侠皮甲","银鳞甲","宽袖 A","随动 B"]
const HAT_NAMES = ["无","翠羽带","翼冠"]
const PAPER = Color("f6eed6")
const TEAL = Color("86e1c1")
const GOLD = Color("f9ca79")
const DIM = Color("a4bfba")
const INK = Color("12232a")
const STAGE = Rect2(30,90,838,462)
const ANCHOR = Vector2(64,84)
var doll = Doll.new()
var canvas := SubViewport.new()
var font := SystemFont.new()
var zoom := 5
var offset := Vector2.ZERO
var paused := false
var slow := false
var debug := false
var mode := 0
var buttons := {}
var pointer := Vector2.ZERO
var capture := false
var holding_guard := false
var response := 0
var request_time := 0
var frame_ms := 0.0

var double_snap := true

func _ready():
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.size = Vector2i(128,112)
	canvas.transparent_bg = true
	canvas.snap_2d_transforms_to_pixel = true
	canvas.snap_2d_vertices_to_pixel = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	canvas.add_child(doll)
	doll.position = ANCHOR
	face(1)
	RenderingServer.frame_post_draw.connect(after_draw)
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		visible = false
		add_child(preload("res://smoke.gd").new())
	elif "--test" in args:
		preload("res://verify.gd").new().run(self)
	elif "--capture" in args:
		capture = true
		record.call_deferred()

func after_draw():
	if request_time:
		response = Time.get_ticks_usec()-request_time
		request_time = 0

func select_mode(index: int):
	if mode != index and doll.action != "jump": doll.stop_action()
	mode = index
	doll.equip_part("off","none")
	doll.equip_part("main",["sword","none","wand","sword"][index])
	doll.equip_part("off",["none","bow","none","shield"][index])

func face(index: int):
	doll.set_direction(Vector2.DOWN.rotated(-index*PI/4))

func attack():
	request_time = Time.get_ticks_usec()
	doll.play_action("attack")

func step_pose():
	paused = true
	var dt := (0.2 if doll.gait=="idle" else 0.1 if doll.gait=="walk" else 1.0/12)
	if doll.action!="":
		dt = doll.DURATIONS[doll.action]*(doll.tick+1)/doll.COUNTS[doll.action]-doll.elapsed+0.00001
	doll.advance(dt)

func command(id: String):
	match id:
		"body": doll.set_body_type(1-doll.body)
		"hair": doll.set_dye("hair","lilac" if doll.parts.hair=="natural" else "natural")
		"coat": doll.equip_part("coat",Doll.COATS[(Doll.COATS.find(doll.parts.coat)+1)%Doll.COATS.size()])
		"robe": doll.equip_part("coat","robe_fit" if doll.parts.coat=="robe" else "robe")
		"hat": doll.equip_part("hat",Doll.HATS[(Doll.HATS.find(doll.parts.hat)+1)%Doll.HATS.size()])
		"set":
			var next := (Doll.HATS.find(doll.parts.coat)+1)%3 if doll.parts.coat in ["ranger","steel"] else 1
			doll.equip_part("coat",["linen","ranger","steel"][next])
			doll.equip_part("hat",Doll.HATS[next])
		"guard":
			if mode==3: doll.play_action("brace")
			elif mode==1: doll.play_sequence()
		"cape": doll.equip_part("cape","ruby" if doll.parts.cape=="none" else "none")
		"main","off": doll.set_part_visible(id,not doll.shown[id])
		"pause": paused = not paused
		"step": step_pose()
		"slow": slow = not slow
		"debug": debug = not debug
		"snap":
			double_snap = not double_snap
			canvas.snap_2d_vertices_to_pixel = double_snap
		"minus": zoom = maxi(2,zoom-1)
		"plus": zoom = mini(6,zoom+1)
		"jump": doll.play_action("jump")
		"sequence": doll.play_sequence()
		"attack": attack()
		"reset": get_tree().reload_current_scene()
		_:
			if id.begins_with("mode"): select_mode(int(id.right(1)))
			if id.begins_with("face"): face(int(id.right(1)))
	queue_redraw()

func _input(event):
	if capture: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		holding_guard = event.pressed and buttons.has("guard") and buttons.guard.has_point(event.position)
	if event is InputEventMouseMotion:
		pointer = event.position
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: command("plus")
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: command("minus")
		if event.button_index == MOUSE_BUTTON_LEFT:
			for id in buttons:
				if buttons[id].has_point(event.position):
					command(id)
					return
			if STAGE.has_point(event.position): attack()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F: command("sequence")
			KEY_G: command("guard")
			KEY_H: command("hat")
			KEY_C: command("coat")
			KEY_V: command("robe")
			KEY_J: command("jump")
			KEY_SPACE: command("pause")
			KEY_PERIOD: command("step")
			KEY_R: command("reset")
			KEY_B: command("debug")
			KEY_TAB: command("slow")
			KEY_1,KEY_2,KEY_3,KEY_4: select_mode(event.keycode-KEY_1)
			KEY_ESCAPE: get_tree().quit()

func _process(delta):
	frame_ms = lerpf(frame_ms,delta*1000,0.08)
	if not capture:
		var dir = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
			int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
		var running = Input.is_key_pressed(KEY_SHIFT)
		doll.set_direction(dir)
		if not paused or not dir.is_zero_approx():
			doll.play_action("idle" if dir.is_zero_approx() else "run" if running else "walk")
		if not paused:
			advance_motion(delta,dir,running)

	queue_redraw()

func advance_motion(delta: float,dir: Vector2,running: bool):
	var dt := delta*(0.25 if slow else 1.0)
	offset += dir*dt*(185 if running else 100)
	doll.advance(dt,(Input.is_key_pressed(KEY_G) or holding_guard) and not capture)

func foot() -> Vector2:
	var room = Vector2(410-zoom*54,maxi(0,214-zoom*39))
	offset = offset.clamp(-room,room)
	return (STAGE.get_center()+Vector2(0,zoom*29)+offset).round()

func label(x: float,y: float,value: String,size:=16,color:=PAPER,width:=-1.0):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

func button(id: String,x: int,y: int,w: int,title: String,on:=false,h:=40):
	var box := Rect2(x,y,w,h)
	buttons[id] = box
	var hover := box.has_point(pointer)
	draw_rect(box,TEAL if on else Color("355259") if hover else Color("233d45"))
	draw_rect(box,GOLD if hover else TEAL if on else Color("3c5960"),false,1)
	label(x,y+h/2+6,title,16,INK if on else PAPER,w)

func _draw():
	buttons.clear()
	draw_rect(Rect2(0,0,1280,720),INK)
	draw_rect(Rect2(30,29,5,33),GOLD)
	label(51,55,"水车村   /   动作实验室   R16",26)
	label(565,53,"OPENBONE    ·    48 × 64    /    "+DIRS[doll.view]+"    /    "+str(zoom)+"×",16,TEAL)
	draw_rect(STAGE,Color("1b3339"))
	for i in range(40,868,24):
		for j in range(100,552,24): draw_rect(Rect2(i,j,2,2),Color("284449"))
	var pos = foot()
	draw_set_transform(pos+Vector2(0,2),0,Vector2(1,.19))
	draw_circle(Vector2.ZERO,zoom*18,Color("10282d"))
	draw_arc(Vector2.ZERO,zoom*29,0,TAU,64,Color("476567"),5)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(canvas.get_texture(),Rect2(pos-ANCHOR*zoom,Vector2(canvas.size)*zoom),false)
	if debug: draw_bones(pos)
	label(50,124,MODES[mode]+"     /     "+NAMES[doll.gait]+("  ·  "+NAMES[doll.action] if doll.action else ""),17,GOLD)
	var robe_label = {"robe":"A  宽袖遮臂","robe_fit":"B  骨骼随动"}.get(doll.parts.coat,"法袍对比")
	button("robe",668,103,180,"V    "+robe_label,doll.parts.coat in ["robe","robe_fit"],36)
	label(50,534,"WASD  移动      Shift  跑步      J  跳跃      左键  单段     F  完整动作      空格  暂停      .  逐帧      Tab  慢放",15,DIM)
	label(32,587,"原图对照    /    点击切换朝向",17,PAPER)
	label(502,587,"加载 %d ms    换装 %d μs    更新 %d μs" % [doll.load_us/1000,doll.equip_us,doll.pose_us],14,DIM)
	for i in 8:
		var x := 31+105*i
		var r := Rect2(x,602,100,92)
		buttons["face"+str(i)] = r
		draw_rect(r,Color("315154") if i==doll.view else Color("1b3339"))
		if i==doll.view or r.has_point(pointer): draw_rect(r,TEAL,false,2)
		draw_texture_rect_region(SOURCE,Rect2(x+26,606,48,64),Rect2(i*48,doll.body*64,48,64))
		label(x,687,DIRS[i],14,TEAL if i==doll.view else DIM,100)
	draw_rect(Rect2(897,25,1,669),Color("355058"))
	label(926,52,"01    角色与衣装",19,GOLD)
	button("body",926,72,152,"模板   "+("男" if doll.body else "女"))
	button("hair",1088,72,161,"发色   "+("原色" if doll.parts.hair=="natural" else "丁香"))
	button("coat",926,122,152,"C  衣装  "+COAT_NAMES[Doll.COATS.find(doll.parts.coat)])
	button("cape",1088,122,161,"披风   "+("无" if doll.parts.cape=="none" else "绯红"))
	button("hat",926,172,152,"H  头饰   "+HAT_NAMES[Doll.HATS.find(doll.parts.hat)])
	button("set",1088,172,161,"切换套装")
	for i in 4: button("mode"+str(i),926+(i%2)*162,228+(i/2)*50,152 if i%2==0 else 161,str(i+1)+"   "+MODES[i],mode==i)
	button("main",926,328,152,"主手   "+("显示" if doll.shown.main else "隐藏"))
	button("off",1088,328,161,"副手   "+("显示" if doll.shown.off else "隐藏"))
	button("jump",1160,378,89,"跳跃 J",doll.action=="jump",46)
	button("sequence",926,378,224,["三连挥","拉弓与释放","引导与释放","持盾三连挥"][mode]+"    F",true,46)
	if mode in [1,3]:
		button("guard",926,433,323,"按住 G 蓄力，松开放箭" if mode==1 else "举盾格挡    /    按住 G 保持",doll.action in ["brace","draw"])
	else:
		label(926,465,"02    动作检查",19,GOLD)
	button("pause",926,485,100,"继续" if paused else "暂停",paused)
	button("step",1036,485,100,"下一帧")
	button("slow",1146,485,103,"¼  慢放",slow)
	button("debug",926,535,152,"骨骼与槽位",debug)
	button("snap",1088,535,161,"双吸附" if double_snap else "仅变换吸附")
	button("minus",926,585,52,"−")
	label(979,611,str(zoom)+"×",18,TEAL,48)
	button("plus",1027,585,52,"+")
	button("reset",1088,585,161,"重置    R")
	label(926,659,"姿势 %02d     帧间隔 %.1f ms" % [doll.tick+1,frame_ms],15,DIM)
	label(926,686,"输入至绘制完成   %.2f ms" % (response/1000.0),15,DIM)

func draw_bones(pos):
	for hand in ["main","off"]:
		var color := GOLD if hand=="main" else TEAL
		var prev = pos
		for key in ["shoulder_","fore_","grip_"]:
			var pt = pos+doll.sprite.get_bone_transform(key+hand).origin*zoom
			if key!="shoulder_": draw_line(prev,pt,color,2)
			draw_circle(pt,4,color)
			prev = pt
	var y = 155
	for item in doll.sprite.get_draw_items():
		label(49,y,item.slot.trim_prefix("slot_"),13,TEAL)
		y+=18

func record():
	await preload("res://capture.gd").new().run(self)
	get_tree().quit()
