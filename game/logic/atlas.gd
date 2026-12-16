extends Control
const G=preload("res://logic/ground.gd")
const BASE=Vector2(116,99)
const MAP=Rect2(BASE,Vector2(616,556))
const GOLD=Color("ffcf85")
const CREAM=Color("fff2d4")
const MINT=Color("9deaca")
const WALK=Rect2(775,552,171,52)
const RUN_ROUTE=Rect2(962,552,171,52)
const BACK=Rect2(992,43,146,43)
var scene:Node
var beacons:Node
var selected:=0
var hover:=-1
var route:Array[Vector2]=[]
var length:=0.
var box:=StyleBoxFlat.new()

func setup(s):
	scene=s
	beacons=s.beacons
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func project(p:Vector2)->Vector2:
	return BASE+(p-G.WORLD.position)/6.

func select(i:int):
	selected=i
	route=scene.ground.path(scene.hero.position,beacons.POINTS[i])
	var start:Vector2=scene.hero.position
	length=0.
	for point in route:
		length+=point.distance_to(start)
		start=point
	queue_redraw()

func open(i:=-1):
	if scene.paused or scene.bag.visible or scene.battle.down>0.: return
	if scene.inside or beacons.active>=0:
		scene.battle.say("离开室内或结束试炼后可展开地图")
		return
	scene.cancel_trip()
	scene.sounds.freeze(true)
	scene.audio.stream_paused=true
	hover=-1
	select(selected if i<0 else i)
	show()

func close():
	if not visible: return
	hide()
	scene.audio.stream_paused=false
	scene.sounds.freeze(false)
	scene.hover=-1
	scene.has_pointer=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func row(i:int)->Rect2: return Rect2(775,148+i*59,358,51)

func hit(p:Vector2)->int:
	if BACK.has_point(p): return 7
	if Rect2(552,222,154,44).has_point(p): return 8
	if WALK.has_point(p): return 5
	if RUN_ROUTE.has_point(p): return 6
	for i in 5:
		if row(i).has_point(p) or project(beacons.POINTS[i]).distance_to(p)<24: return i
	return -1

func _gui_input(e):
	if not (e is InputEventMouseMotion or e is InputEventMouseButton): return
	hover=hit(e.position)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover>=0 else Control.CURSOR_ARROW
	queue_redraw()
	if not (e is InputEventMouseButton and e.pressed): return
	accept_event()
	if hover==7 or e.button_index==MOUSE_BUTTON_RIGHT:
		close()
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if hover==8:
			close()
			scene.goto_point(scene.trip.path.GATE,scene.ROAD)
		elif hover>=0 and hover<5: select(hover)
		elif hover==5 and not route.is_empty():
			close()
			scene.goto_point(beacons.POINTS[selected],-1)
		elif hover==6 and beacons.ready_to_travel(selected) and beacons.free_to_travel():
			close()
			beacons.travel(selected)

func panel(r:Rect2,bg:Color,edge:Color,radius:=8):
	box.bg_color=bg
	box.border_color=edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	draw_style_box(box,r)

func label(p:Vector2,s:String,px:int,c:Color,w:=360,center:=false):
	draw_string(scene.font,p,s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func button(r:Rect2,title:String,id:int,enabled:=true):
	var c:=Color("36685e") if enabled else Color("2a3547")
	panel(r,c.lightened(.12) if hover==id and enabled else c,MINT if enabled else Color("49586d"))
	label(r.position+Vector2(0,r.size.y*.5+7),title,18,CREAM if enabled else Color("8b9bb4"),r.size.x,true)

func chart():
	var land=scene.get_node("Village")
	draw_rect(MAP.grow(4),Color("c4ac76"))
	draw_rect(MAP,Color("93b378"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=572
	for i in 470:
		var r:=rng.randf_range(4,35)
		var p:=BASE+Vector2(rng.randf_range(r,616-r),rng.randf_range(r,556-r))
		draw_circle(p,r,Color("cde08329") if i%2 else Color("44795a19"))
	for path in land.TRAILS:
		var line:=PackedVector2Array()
		for point in path:
			var p:=project(Vector2(point[0],point[1]))
			line.append(p.clamp(MAP.position+Vector2.ONE*5,MAP.end-Vector2.ONE*5))
		draw_polyline(line,Color("ab965c"),9,true)
		draw_polyline(line,Color("ecd099"),6,true)
	var river:=PackedVector2Array()
	for y in range(-1152,2185,12): river.append(project(Vector2(G.river(y),y)))
	for pair in [[46,"577f69"],[42,"80c7bb"],[34,"5fa9b2"],[2,"9bd8ce"]]:
		draw_polyline(river,Color(pair[1]),pair[0],true)
	draw_rect(Rect2(BASE-Vector2(0,17),Vector2(616,13)),Color("1b283a"))
	draw_rect(Rect2(BASE-Vector2(0,4),Vector2(616,4)),Color("c4ac76"))
	draw_rect(Rect2(Vector2(BASE.x,MAP.end.y),Vector2(616,4)),Color("c4ac76"))
	draw_rect(Rect2(Vector2(BASE.x,MAP.end.y+4),Vector2(616,10)),Color("1b283a"))
	for bridge in G.BRIDGES:
		var p:=project(bridge)
		draw_rect(Rect2(p-Vector2(29,8),Vector2(58,16)),Color("714832"))
		for x in 14: draw_rect(Rect2(p+Vector2(-28+x*4,-6),Vector2(3,12)),Color("e6ae6c"))
	for prop in land.things:
		var p:=project(prop.position)
		var size2:Vector2=prop.region_rect.size*prop.scale/6.
		if prop.texture==land.TREES: size2*=.82
		var rect:=Rect2(p-size2*Vector2(.5,1.),size2)
		rect.position=rect.position.clamp(MAP.position,MAP.end-rect.size)
		draw_texture_rect_region(prop.texture,rect,prop.region_rect)
	var line:=PackedVector2Array([project(scene.hero.position)])
	for p in route: line.append(project(p))
	if line.size()>1:
		draw_polyline(line,Color("553331cc"),5,true)
		draw_polyline(line,Color("fff4b1"),2.5,true)
	for i in 5:
		var p:=project(beacons.POINTS[i])
		var c:=MINT if beacons.ready_to_travel(i) else GOLD
		if selected==i or hover==i: draw_circle(p,21,Color("fff7bc"))
		draw_circle(p,17,Color("24334b"))
		draw_arc(p,15,0,TAU,36,c,2.,true)
		label(p+Vector2(-15,6),str(i+1),17,c,30,true)
	draw_line(project(scene.trip.path.GATE),Vector2(552,244),GOLD,3.)
	button(Rect2(552,222,154,44),"东北 · 烟雨柳津",8)
	var hero:=project(scene.hero.position)
	draw_circle(hero,9,Color("fff7e5"))
	draw_circle(hero,6,Color("e24a42"))

func _draw():
	if not visible: return
	draw_rect(Rect2(0,0,1280,720),Color("0d1521cc"))
	panel(Rect2(81,23,1091,666),Color("1b283a"),Color("ecc17c"),16)
	label(Vector2(113,75),"水车河谷",28,CREAM)
	label(Vector2(273,72),"星碑   %d / 3"%beacons.lit.count(true),18,MINT)
	label(Vector2(501,72),"红点  当前位置      金线  路线",16,CREAM)
	button(BACK,"返回   Tab",7)
	chart()
	label(Vector2(775,126),"旅行目的地",22,GOLD)
	for i in 5:
		var r:=row(i)
		var c:=Color("304f53") if i==selected else Color("29394c")
		panel(r,c.lightened(.08) if hover==i else c,GOLD if selected==i else Color("45586c"))
		label(r.position+Vector2(19,33),"%02d     %s"%[i+1,beacons.TITLES[i]],19,CREAM)
		var ready:bool=beacons.ready_to_travel(i)
		label(r.position+Vector2(250,32),"已连接" if ready else ("地下城" if i==4 else "未点亮"),16,MINT if ready else GOLD)
	label(Vector2(777,477),"步行约 %d 秒    ·    遇袭会停下"%ceili(length/scene.Rules.player.walk),17,CREAM)
	var note:="抵达后按 G 开始试炼，依次跑过星印。"
	if selected==4: note="抵达洞口按 G 进入矿井。"
	elif beacons.ready_to_travel(selected): note="可沿路疾行，移动键随时接管。" if beacons.free_to_travel() else "战斗或动作结束后可疾行。"
	label(Vector2(777,514),note,17,MINT)
	button(WALK,"步行前往",5,not route.is_empty())
	button(RUN_ROUTE,"沿路疾行",6,beacons.ready_to_travel(selected) and beacons.free_to_travel())
	label(Vector2(776,645),"集齐三碑   ·   C 春潮   /   治疗与冻结",17,GOLD)
