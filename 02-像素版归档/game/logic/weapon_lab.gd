extends Control
## 独立试招台，无玩家节点、关卡或存档依赖。
const Blade = preload("res://logic/ice_blade.gd")
const Ink = preload("res://logic/pixel_ink.gd")
const Timing = preload("res://logic/motion_curve.gd")
const GOLD = Color("efd099")
const WHITE = Color("edf6fc")
const ICE = Color("86ebe6")
const MUTED = Color("a0b6c8")
const EDGE = Color("354c63")
const CENTER = Vector2(416, 334)
const STAGE = Rect2(44, 94, 744, 534)
const FIELD = Rect2(58, 144, 716, 401)
const MOVES = ["起手", "回锋", "收招"]
const DEFAULT_ANGLE = -PI / 3
const BUTTONS = {
	"view":Rect2(926, 28, 150, 44), "test":Rect2(1086, 28, 150, 44),
	"grip":Rect2(68, 560, 122, 44), "left":Rect2(210, 560, 72, 44),
	"right":Rect2(290, 560, 72, 44), "minus":Rect2(382, 560, 46, 44),
	"plus":Rect2(518, 560, 46, 44), "reset":Rect2(642, 560, 122, 44),
	"speed":Rect2(840, 544, 110, 56), "play":Rect2(962, 544, 246, 56),
	"quit":Rect2(1098, 650, 138, 42)
}
var canvas := Ink.new(Vector2i(72,72), Vector2i(36,36), Blade.PALETTE)
var blade_texture := ImageTexture.create_from_image(canvas.img)
var font := SystemFont.new()
var box := StyleBoxFlat.new()
var clock := 0.0
var angle := DEFAULT_ANGLE
var zoom := 12
var pivot := false
var testing := false
var speed := 0.5
var dragging := false
var drag_angle := 0.0
var target := Vector2(76,0)
var selected := 0
var playing := false
var last_move := 0
var elapsed := 0.0
var results := {}
var total := 0
var flash := 0.0
var hover := ""

func _ready():
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func scale_factor() -> float:
	return 167.0 / maxf(Blade.radius("slash"), Blade.radius("finish"))

func row(i:int) -> Rect2:
	return Rect2(840, 263+i*68, 368, 58)

func pick(p:Vector2) -> String:
	for key in BUTTONS:
		if testing and key in ["grip","left","right","minus","plus"]:
			continue
		if BUTTONS[key].has_point(p):
			return key
	for i in 3:
		if row(i).has_point(p):
			return str(i)
	return "stage" if FIELD.has_point(p) else ""

func stop():
	playing = false
	elapsed = 0.
	total = 0
	flash = 0.
	results.clear()

func play(index:int, combo:=false):
	stop()
	testing = true
	selected = index
	last_move = 2 if combo else index
	playing = true

func advance(dt:float):
	# 即使单帧跨过判定点或多段结束，也只为每段结算一次。
	while playing:
		var move:String = Blade.COMBO[selected]
		var duration := Blade.duration(move)
		elapsed += dt
		if elapsed >= duration * Blade.IMPACT and not results.has(selected):
			var hit := Blade.covers(move, target, Vector2.RIGHT)
			results[selected] = hit
			if hit:
				total += Blade.damage(move)
				flash = .24
		if elapsed < duration:
			break
		dt = elapsed-duration
		elapsed = 0.
		if selected == last_move:
			playing = false
		else:
			selected += 1

func _process(dt:float):
	clock += dt
	flash = maxf(0.,flash-dt)
	advance(dt*speed)
	queue_redraw()

func activate(key:String):
	match key:
		"view","test":
			stop()
			testing = key == "test"
		"reset":
			stop()
			selected = 0
			angle = DEFAULT_ANGLE
			zoom = 12
			target = Vector2(76,0)
			pivot = false
		"left","right":
			if not testing:
				angle += PI/12 * (-1 if key=="left" else 1)
		"minus","plus":
			if not testing:
				zoom = clampi(zoom + (-1 if key=="minus" else 1), 4, 12)
		"grip": pivot = not pivot
		"play": play(0,true)
		"speed": speed = 1. if speed == .5 else .5
		"0","1","2": play(int(key))
		"quit": get_tree().quit()

func _input(event:InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: activate("quit")
			KEY_TAB: activate("view" if testing else "test")
			KEY_SPACE: activate("play")
			KEY_1,KEY_2,KEY_3: play(event.keycode - KEY_1)
			KEY_R: activate("reset")
			KEY_LEFT: activate("left")
			KEY_RIGHT: activate("right")
	if not event is InputEventMouse:
		return
	var p:Vector2 = event.position
	hover = pick(p)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover else CURSOR_ARROW
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			if event.pressed and hover == "stage" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				activate("plus" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "minus")
			return
		dragging = event.pressed and hover == "stage"
		if not dragging:
			if event.pressed:
				activate(hover)
				hover = pick(p)
			return
		drag_angle = angle - (p-CENTER).angle()
	if dragging:
		if testing:
			target = (p.clamp(FIELD.position+Vector2.ONE*18,FIELD.end-Vector2.ONE*18)-CENTER)/scale_factor()
		else:
			angle = (p-CENTER).angle() + drag_angle

func panel(rect:Rect2, fill:Color, line:Color, radius:=8):
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1)
	box.bg_color = fill
	box.border_color = line
	draw_style_box(box,rect)

func label(x:float,y:float,value:String,pt:=17,col:=WHITE,width:=0.):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width if width>0 else -1.,pt,col)

func button(key:String, caption:String, active:=false):
	var rect:Rect2 = BUTTONS[key]
	var fill := Color("214c53") if active else Color("1c3044")
	if key == hover: fill = fill.lightened(.14)
	if key == "play":
		panel(rect,GOLD.lightened(.12) if hover==key else GOLD,GOLD)
		label(rect.position.x,rect.get_center().y+7,caption,19,Color("233346"),rect.size.x)
	else:
		panel(rect,fill,ICE if active else EDGE)
		label(rect.position.x,rect.get_center().y+6,caption,17,ICE if active else WHITE,rect.size.x)

func star(p:Vector2, r:float, color:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.25,-r*.22),
		p+Vector2(r*.74,0),p+Vector2(r*.25,r*.22),p+Vector2(0,r),p+Vector2(-r*.25,r*.22),
		p+Vector2(-r*.74,0),p+Vector2(-r*.25,-r*.22)]),color)

func backdrop():
	draw_rect(Rect2(Vector2.ZERO,size),Color("101b2b"))
	panel(STAGE, Color("142a41"), Color("496782"), 14)
	for i in 20:
		draw_circle(CENTER, 210-i*9, Color("40dbf507"))
	for i in 93:
		var p := Vector2(70+posmod(i*233,690),130+posmod(i*103+i*i,403))
		var brightness := .30+.18*sin(clock*1.5+i)
		if i%9 == 0: star(p, 4+i%5, Color(ICE,brightness+.18))
		else: draw_rect(Rect2(p,Vector2.ONE*2),Color(ICE,brightness))
	if not testing:
		for r in [145,174,183]:
			draw_arc(CENTER,r,0,TAU,128,Color("407488"),1,true)
		for i in 60:
			var v := Vector2.from_angle(TAU*i/60.)
			if i%15 == 0: star(CENTER+v*183,10,GOLD)
			else: draw_line(CENTER+v*174,CENTER+v*(182 if i%5==0 else 177),Color("68929d"),1,true)
		for i in 6:
			var a := i*TAU/6. + clock*.035
			draw_line(CENTER+Vector2.from_angle(a)*145,CENTER+Vector2.from_angle(a+TAU/3)*145,Color("75e6f322"),1,true)
	draw_line(Vector2(68,541),Vector2(764,541),EDGE)

func draw_blade(grip:Vector2, rotation_angle:float, magnification:float):
	canvas.clear()
	var tip := Blade.paint(canvas,Vector2.ZERO,rotation_angle,fposmod(clock*.48,1.))
	var dst := Rect2((grip-Vector2(canvas.origin)*magnification).round(),Vector2(canvas.img.get_size())*magnification)
	blade_texture.update(canvas.img)
	for i in 5:
		draw_line(grip+Vector2.from_angle(rotation_angle)*3*magnification,grip+tip*magnification,Color("40e7ff0b"),magnification*(3+i),true)
	draw_texture_rect(blade_texture,dst,false)

func display():
	label(70,135,"外观预览",18,ICE)
	label(618,135,"%d°" % posmod(roundi(rad_to_deg(angle)),360),18,MUTED,146)
	var grip := CENTER - Vector2.from_angle(angle)*12.5*zoom
	draw_blade(grip,angle,zoom)
	if pivot:
		draw_circle(grip,11,GOLD,false,2,true)
		draw_line(grip-Vector2(16,0),grip+Vector2(16,0),GOLD,1)
		draw_line(grip-Vector2(0,16),grip+Vector2(0,16),GOLD,1)
	button("grip","隐藏握点" if pivot else "显示握点",pivot)
	button("left","左转")
	button("right","右转")
	button("minus","−")
	label(428,588,"%d ×" % zoom,18,WHITE,90)
	button("plus","+")

func draw_test():
	var move:String = Blade.COMBO[selected]
	var radius := Blade.radius(move)*scale_factor()
	var half := PI if selected==2 else acos(Blade.MIN_DOT)
	var zone := PackedVector2Array([CENTER])
	for i in 97:
		zone.append(CENTER+Vector2.from_angle(lerpf(-half,half,i/96.))*radius)
	draw_colored_polygon(zone,Color("58d9d525"))
	draw_arc(CENTER,radius,-half,half,96,ICE,1.5,true)
	if selected!=2:
		var close := minf(radius,Blade.CLOSE_RADIUS*scale_factor())
		draw_circle(CENTER,close,Color("58d9d525"))
		draw_arc(CENTER,close,half,TAU-half,60,ICE,1.5,true)
		for a in [-half,half]:
			var dir := Vector2.from_angle(a)
			draw_line(CENTER+dir*close,CENTER+dir*radius,ICE,1.5,true)
	draw_dashed_line(CENTER,CENTER+Vector2.RIGHT*radius,Color("96e2e88c"),1,6)
	var u := elapsed/Blade.duration(move) if playing else 0.
	var sweep := Timing.ease_at((u-.16)/.44,.49,.51)
	var span := 2.35 if selected==2 else 1.46
	var side := -1. if selected==1 else 1.
	var turn := side * lerpf(-span,span,sweep)
	if playing and u>.16 and u<.60:
		for i in 12:
			var a := turn-side*i*.048
			draw_line(CENTER+Vector2.from_angle(a)*36,CENTER+Vector2.from_angle(a)*112,Color(ICE,.32-i*.026),4,true)
	draw_blade(CENTER,turn,4)
	draw_circle(CENTER,5,GOLD)
	var pos := CENTER+target*scale_factor()
	var in_range := Blade.covers(move,target,Vector2.RIGHT)
	var tint := ICE if in_range else Color("f4a585")
	draw_circle(pos,17,Color("182538"))
	draw_circle(pos,15,tint,false,3,true)
	draw_circle(pos,8,tint,false,2,true)
	draw_circle(pos,3,tint)
	if flash>0.:
		draw_circle(pos,16+(.24-flash)*100,Color(GOLD,flash/.24),false,3,true)
	label(70,135,"靶距  %.1f" % target.length(),18,WHITE)
	label(70,163,"范围内" if in_range else "范围外",16,tint)
	label(594,135,"累计伤害   %d" % total,19,GOLD,170)
	label(68,589,"朝向固定向右    ·    点击或拖动靶心改变距离与方位",16,MUTED)

func details():
	panel(Rect2(812,94,424,534),Color("19293c"),EDGE,14)
	label(842,157,Blade.TITLE,34,WHITE)
	label(842,193,"三段连击     /     基础数值",17,MUTED)
	star(Vector2(1181,151),18,ICE)
	star(Vector2(1159,168),7,GOLD)
	draw_line(Vector2(840,213),Vector2(1208,213),EDGE)
	for i in 4:
		label(842+i*92,247,["招式","伤害","范围","时长"][i],16,MUTED,88)
	for i in 3:
		var move:String = Blade.COMBO[i]
		var rect := row(i)
		var current := testing and selected==i
		var mark := ICE if current else EDGE
		if str(i)==hover: mark = GOLD
		panel(rect,Color("21434d") if current else Color("203449"),mark)
		var y := rect.position.y+36
		label(842,y,"%d  %s" % [i+1,MOVES[i]],17,WHITE,88)
		label(934,y,str(Blade.damage(move)),20,GOLD,88)
		label(1026,y,String.num(Blade.radius(move),2).trim_suffix(".0"),18,WHITE,88)
		label(1118,y,"%.3f s" % Blade.duration(move),16,MUTED,88)
		if current and playing:
			draw_rect(Rect2(rect.position+Vector2(3,54),Vector2(362*elapsed/Blade.duration(move),3)),ICE)
		if results.has(i):
			draw_circle(rect.position+Vector2(9,10),4,ICE if results[i] else Color("f4a585"))
	if testing and not results.is_empty():
		for i in 3:
			var verdict := "命中" if results.get(i,false) else "未中"
			label(840+i*122,508,MOVES[i]+" · "+(verdict if results.has(i) else "—"),15,ICE if results.get(i,false) else MUTED,122)
	else:
		label(840,508,"点击任一招式单独试放，或连放三段。",16,MUTED)
	button("speed","%.1f ×" % speed)
	button("play","重放三连击" if playing else "试放三连击")

func _draw():
	backdrop()
	star(Vector2(60,51),18,GOLD)
	label(90,61,"武器工坊",28,GOLD)
	label(242,58,"水车村   /   风里的订单",17,MUTED)
	button("view","外观展示",not testing)
	button("test","试招测试",testing)
	if testing: draw_test()
	else: display()
	button("reset","重置    R")
	details()
	var hints := "1 / 2 / 3   单招      空格   三连击      仅计算基础伤害，不含地形和加成" if testing else "拖动旋转    ·    滚轮缩放        Tab   切换模式        空格   三连击"
	label(46,678,hints,17,MUTED)
	button("quit","退出   Esc")
