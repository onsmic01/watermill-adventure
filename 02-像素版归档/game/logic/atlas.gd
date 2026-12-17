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
const Art=preload("res://logic/jiangnan_art.gd")
const TOWN=Rect2(775,613,358,44)
const FULL=Rect2(452,43,86,40)
const LOCATE=Rect2(546,43,86,40)
const LESS=Rect2(642,43,40,40)
const MORE=Rect2(692,43,40,40)
const WARP=Rect2(775,484,358,52)
var destination:=Vector2.INF
var country:=preload("res://logic/country_map.gd").new()
var town_mini:Array[ImageTexture]=[]
var paper:=Control.new()
var center:=G.WORLD.get_center()
var scale_map:=1./6.
var bounds:Rect2
var anchor:=Vector2.ZERO
var start_center:=Vector2.ZERO
var holding:=false
var dragged:=false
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
	paper.position=BASE
	paper.size=MAP.size
	paper.clip_contents=true
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var ink:=Control.new()
	ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ink.position=-BASE
	ink.size=size
	paper.add_child(ink)
	ink.draw.connect(chart.bind(ink))
	draw.connect(ink.queue_redraw)
	bounds=G.WORLD.merge(Rect2(s.trip.town.position,Art.SIZE))
	hide()

func project(p:Vector2)->Vector2:
	return MAP.get_center()+(p-center)*scale_map

func fit_scale()->float:
	return minf((MAP.size.x-56.)/bounds.size.x,(MAP.size.y-60.)/bounds.size.y)

func fit():
	center=bounds.get_center()
	scale_map=fit_scale()
	queue_redraw()

func locate():
	scale_map=1./6.
	center=scene.hero.position
	queue_redraw()

func zoom_at(p:Vector2,factor:float):
	var offset:=p-MAP.get_center()
	var focus:=center+offset/scale_map
	scale_map=clampf(scale_map*factor,fit_scale(),.72)
	center=(focus-offset/scale_map).clamp(bounds.position,bounds.end)
	if scale_map<=fit_scale(): fit()
	queue_redraw()

func select(i:int):
	selected=i
	destination=beacons.POINTS[i]
	route.clear()
	if not scene.trip.active: route=scene.ground.path(scene.hero.position,beacons.POINTS[i])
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
	holding=false
	if scene.trip.active: locate()
	else:
		center=G.WORLD.get_center()
		scale_map=1./6.
	select(maxi(0,selected) if i<0 else i)
	destination=Vector2.INF
	show()

func close():
	if not visible: return
	hide()
	scene.audio.stream_paused=false
	scene.sounds.freeze(false)
	scene.hover=-1
	scene.has_pointer=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func row(i:int)->Rect2: return Rect2(775,140+i*49,358,44)

func hit(p:Vector2)->int:
	if BACK.has_point(p): return 7
	if TOWN.has_point(p): return 8
	if FULL.has_point(p): return 9
	if LOCATE.has_point(p): return 10
	if LESS.has_point(p): return 11
	if MORE.has_point(p): return 12
	if WARP.has_point(p): return 13
	if WALK.has_point(p): return 5
	if RUN_ROUTE.has_point(p): return 6
	for i in 5:
		if row(i).has_point(p): return i
	if MAP.has_point(p):
		for i in scene.towers.points.size():
			if project(scene.towers.points[i]).distance_to(p)<clampf(scale_map*110.,9.,15.): return 20+i
		var distance:=clampf(scale_map*218.,9.,17.)+2.
		var nearest:=-1
		for i in 5:
			var d:=project(beacons.POINTS[i]).distance_to(p)
			if d<distance:
				distance=d
				nearest=i
		return nearest
	return -1

func _gui_input(e):
	if not (e is InputEventMouseMotion or e is InputEventMouseButton): return
	var p:Vector2=e.position
	hover=hit(p)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover>=0 else (Control.CURSOR_DRAG if MAP.has_point(p) else Control.CURSOR_ARROW)
	queue_redraw()
	if e is InputEventMouseMotion:
		if holding and (dragged or p.distance_to(anchor)>4.):
			dragged=true
			center=(start_center-(p-anchor)/scale_map).clamp(bounds.position,bounds.end)
		return
	accept_event()
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and holding:
			holding=false
			if not dragged and MAP.has_point(p):
				if hover in range(5): select(hover)
				else:
					destination=scene.towers.points[hover-20] if hover>=20 else center+(p-MAP.get_center())/scale_map
					route.clear()
					length=0.
					selected=-1
				queue_redraw()
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and MAP.has_point(p):
		zoom_at(p,1.3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.3)
	elif hover==7 or e.button_index==MOUSE_BUTTON_RIGHT: close()
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if MAP.has_point(p):
			holding=true
			dragged=false
			anchor=p
			start_center=center
		elif hover==13: scene.towers.travel(destination)
		elif hover==9: fit()
		elif hover==10: locate()
		elif hover in [11,12]: zoom_at(MAP.get_center(),1.3 if hover==12 else 1./1.3)
		elif hover==8:
			if scene.trip.active:
				center=scene.trip.town.position+Art.SIZE*.5
				scale_map=minf((MAP.size.x-40.)/Art.SIZE.x,(MAP.size.y-40.)/Art.SIZE.y)
			else:
				close()
				scene.goto_point(scene.trip.path.GATE,scene.ROAD)
		elif hover in range(5):
			select(hover)
			if not MAP.has_point(project(beacons.POINTS[hover])) or scale_map<.09:
				center=beacons.POINTS[hover]
				scale_map=maxf(scale_map,.13)
		elif hover==5 and not route.is_empty():
			close()
			scene.goto_point(beacons.POINTS[selected],-1)
		elif hover==6 and selected>=0 and not scene.trip.active and beacons.ready_to_travel(selected) and beacons.free_to_travel():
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

func caption(c:Control,p:Vector2,title:String):
	var w:float=scene.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+22.
	if not MAP.grow(60.).has_point(p): return
	c.draw_rect(Rect2(p-Vector2(w*.5,16),Vector2(w,30)),Color("172f39ed"))
	c.draw_string(scene.font,p+Vector2(-w*.5,5),title,HORIZONTAL_ALIGNMENT_CENTER,w,16,CREAM)

func chart(c:Control):
	var land=scene.get_node("Village")
	var t=scene.trip
	var z:=scale_map
	var k:=z*6.
	var valley:=Rect2(project(G.WORLD.position),G.WORLD.size*z)
	var town:=Rect2(project(t.town.position),Art.SIZE*z)
	c.draw_rect(MAP,Color("233f43"))
	for x in range(0,616,44):
		c.draw_line(BASE+Vector2(x,0),BASE+Vector2(x,556),Color("91c4b215"))
	for y in range(0,556,44):
		c.draw_line(BASE+Vector2(0,y),BASE+Vector2(616,y),Color("91c4b215"))
	var spine:=PackedVector2Array()
	for i in range(0,t.path.points.size(),8): spine.append(project(t.road.position+t.path.points[i]))
	spine.append(project(t.town.position+Vector2(0,1412)))
	country.draw(c,self,t)

	c.draw_rect(valley,Color("93b378"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=572
	for i in 470:
		var r:=rng.randf_range(4,35)
		var p:=valley.position+Vector2(rng.randf_range(r,616-r),rng.randf_range(r,556-r))*k
		if MAP.grow(r*k).has_point(p): c.draw_circle(p,r*k,Color("cde08329") if i%2 else Color("44795a19"))
	for path in land.TRAILS:
		var trail:=PackedVector2Array()
		for point in path: trail.append(project(Vector2(point[0],point[1]).clamp(G.WORLD.position,G.WORLD.end)))
		c.draw_polyline(trail,Color("ab965c"),9*k,true)
		c.draw_polyline(trail,Color("ecd099"),6*k,true)
	var river:=PackedVector2Array()
	for y in range(-1152,2185,12): river.append(project(Vector2(G.river(y),y)))
	for pair in [[46,"577f69"],[42,"80c7bb"],[34,"5fa9b2"],[2,"9bd8ce"]]:
		c.draw_polyline(river,Color(pair[1]),pair[0]*k,true)
	for bridge in G.BRIDGES:
		var p:=project(bridge)
		c.draw_rect(Rect2(p-Vector2(29,8)*k,Vector2(58,16)*k),Color("714832"))
		for x in 14: c.draw_rect(Rect2(p+Vector2(-28+x*4,-6)*k,Vector2(3,12)*k),Color("e6ae6c"))
	for prop in land.things:
		if not prop.visible: continue
		var size2:Vector2=prop.region_rect.size*prop.scale*z
		if prop.texture==land.TREES: size2*=.82
		var rect:=Rect2(project(prop.position)-size2*Vector2(.5,1.),size2)
		if MAP.intersects(rect): c.draw_texture_rect_region(prop.texture,rect,prop.region_rect)
	var wheel:Sprite2D=land.wheel
	if wheel.texture:
		var wheel_size:=wheel.texture.get_size()*wheel.scale*z
		c.draw_texture_rect(wheel.texture,Rect2(project(wheel.position)+wheel.offset*wheel.scale*z-wheel_size*.5,wheel_size),false)
	c.draw_polyline(spine,Color("f3cc83"),maxf(2.,80*z),true)
	# 驿道沿用实景中木屋、亭台和林带的坐标。
	for node in t.road.get_children():
		if not node is Sprite2D or not node.region_enabled: continue
		var prop_size:Vector2=node.region_rect.size*node.scale*z
		if prop_size.x<3.: continue
		var at:Vector2=project(node.global_position)
		var rect:Rect2=Rect2(at+node.offset*node.scale*z-prop_size*.5,prop_size)
		if MAP.intersects(rect): c.draw_texture_rect_region(node.texture,rect,node.region_rect)
	country.landmarks(c,self,t)
	if MAP.intersects(town):
		for i in Art.Grid.BLOCKS.size():
			var area:=Rect2(Art.Grid.origin(i),Art.Grid.TILE)
			# 相邻块共用同一个取整后的边界，防止缩放时露出背景。
			var corner:Vector2=(town.position+area.position*z).round()
			var dest:=Rect2(corner,(town.position+area.end*z).round()-corner)
			var tex:Texture2D=Art.Grid.BLOCKS[i].texture
			if town_mini.size()<=i:
				var image:Image=tex.get_image()
				image.resize(roundi(area.size.x/3.),roundi(area.size.y/3.),Image.INTERPOLATE_LANCZOS)
				image.generate_mipmaps()
				town_mini.append(ImageTexture.create_from_image(image))
			if z>.33: c.draw_texture_rect(tex,dest,false)
			else: c.draw_texture_rect(town_mini[i],dest,false)
		if z>.06: caption(c,project(t.town.position+Art.PLAZA),Art.Grid.BLOCKS[Art.Grid.index(Art.PLAZA)].title)
	for i in t.road.STOPS.size():
		var p:=project(t.road.position+t.path.at(t.road.STOPS[i]))
		c.draw_circle(p,3.,CREAM)
		if z>.09 or (z>.044 and i in [1,4,7]):
			caption(c,p+Vector2(0,-25 if i%2 else 25),t.road.NAMES[i])
	if z<.045:
		var compass:=MAP.position+Vector2(39,54)
		c.draw_circle(compass,23,Color("162f38"))
		c.draw_arc(compass,22,0,TAU,48,GOLD,1.5,true)
		for sign_y in [-1,1]:
			c.draw_colored_polygon(PackedVector2Array([compass+Vector2(-6,0),compass+Vector2(0,19*sign_y),compass+Vector2(6,0),compass]),GOLD if sign_y<0 else MINT)
		c.draw_string(scene.font,compass+Vector2(-8,-27),"北",HORIZONTAL_ALIGNMENT_CENTER,16,15,GOLD)
	if z<.09:
		caption(c,valley.get_center()+Vector2(0,50),"水车河谷")
		caption(c,spine[spine.size()/2]+Vector2(0,-30),"东北驿道")
	caption(c,town.get_center()+Vector2(0,-town.size.y*.5-20),"烟雨柳津")
	var line:=PackedVector2Array([project(scene.hero.position)])
	for p in route: line.append(project(p))
	if line.size()>1:
		c.draw_polyline(line,Color("553331cc"),5,true)
		c.draw_polyline(line,Color("fff4b1"),2.5,true)
	for i in 5:
		var p:=project(beacons.POINTS[i])
		var tint:=MINT if beacons.ready_to_travel(i) else GOLD
		var r:=clampf(z*218.,8.,17.)
		if selected==i or hover==i: c.draw_circle(p,r+3,Color("fff7bc"))
		c.draw_circle(p,r,Color("24334b"))
		c.draw_arc(p,r-1,0,TAU,36,tint,1.5,true)
		c.draw_string(scene.font,p+Vector2(-15,r*.36),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,30,int(r+1),tint)
	var unit:=1000. if z<.1 else (500. if z<.32 else 100.)
	var key:=Vector2(MAP.end.x-22.,MAP.end.y-22.)
	var left:=key-Vector2(unit*z,0)
	c.draw_rect(Rect2(key-Vector2(maxf(100.,unit*z+16.),34),Vector2(maxf(100.,unit*z+16.)+9,44)),Color("172f39d9"))
	c.draw_line(left,key,CREAM,2.)
	for at in [left,key]: c.draw_line(at-Vector2(0,5),at+Vector2(0,2),CREAM,2.)
	c.draw_string(scene.font,key-Vector2(100,10),"%d 像素"%int(unit),HORIZONTAL_ALIGNMENT_RIGHT,100,14,CREAM)
	for i in scene.towers.points.size():
		var p:=project(scene.towers.points[i])
		var r:=clampf(z*110.,8.,13.)
		c.draw_circle(p,r+2,Color("0b2839"))
		c.draw_circle(p,r,Color("35f7d9"))
		c.draw_circle(p,r-2,Color("144557"))
		for j in 4:
			c.draw_rect(Rect2(p+Vector2(-j-1,j-6),Vector2(j*2+2,1.5)),MINT)
		c.draw_rect(Rect2(p+Vector2(-2,-2),Vector2(4,6)),CREAM)
		c.draw_rect(Rect2(p+Vector2(-4,4),Vector2(8,2)),MINT)
		if hover==20+i: caption(c,p-Vector2(0,34),scene.towers.NAMES[i])
	if destination.is_finite():
		var p:=project(destination)
		var color:=GOLD if scene.towers.reason(destination)=="" else Color("ff8579")
		c.draw_arc(p,18,0,TAU,32,color,3.,true)
		for dir in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
			c.draw_line(p+dir*13,p+dir*24,color,2.)
	var hero:=project(scene.hero.position)
	c.draw_circle(hero,8,Color("fff7e5"))
	c.draw_circle(hero,5,Color("e24a42"))

func _draw():
	if not visible: return
	draw_rect(Rect2(0,0,1280,720),Color("0d1521cc"))
	panel(Rect2(81,23,1091,666),Color("1b283a"),Color("ecc17c"),16)
	label(Vector2(113,75),"世界地图",28,CREAM)
	label(Vector2(273,72),"星碑   %d / 3"%beacons.lit.count(true),18,MINT)
	button(FULL,"全图",9)
	button(LOCATE,"定位",10)
	button(LESS,"−",11)
	button(MORE,"＋",12)
	label(Vector2(775,72),"滚轮缩放 · 按住拖动",17,CREAM)
	button(BACK,"返回   Tab",7)
	draw_rect(MAP.grow(4),Color("c4ac76"))
	label(Vector2(775,126),"旅行目的地",22,GOLD)
	label(Vector2(1064,125),scene.world_clock.clock_text(),18,CREAM)
	for i in 5:
		var r:=row(i)
		var c:=Color("304f53") if i==selected else Color("29394c")
		panel(r,c.lightened(.08) if hover==i else c,GOLD if selected==i else Color("45586c"))
		label(r.position+Vector2(19,29),"%02d     %s"%[i+1,beacons.TITLES[i]],19,CREAM)
		var ready:bool=beacons.ready_to_travel(i)
		label(r.position+Vector2(250,28),"已连接" if ready else ("地下城" if i==4 else "未点亮"),16,MINT if ready else GOLD)
	button(TOWN,"查看烟雨柳津" if scene.trip.active else "东北 · 前往烟雨柳津",8)
	var why:String=scene.towers.reason(destination)
	var tower:int=scene.towers.points.find(destination)
	var name_text:String=scene.towers.NAMES[tower] if tower>=0 else ("地图选点" if destination.is_finite() else "未选位置")
	var info:String="自由传送" if scene.towers.free else "仅传送塔"
	label(Vector2(777,410),info+"    ·    "+name_text,18,MINT)
	if why.is_empty(): why="目标  (%d, %d)"%[roundi(destination.x),roundi(destination.y)]
	label(Vector2(777,450),why,17,CREAM)
	button(WARP,"传送",13,scene.towers.reason(destination).is_empty())
	if scene.trip.active:
		label(Vector2(777,580),"青色塔标可传送    ·    红点为当前位置",17,CREAM)
		return
	var walk_title:="步行约 %d 秒"%ceili(length/scene.Rules.player.walk) if not route.is_empty() else "步行前往"
	button(WALK,walk_title,5,not route.is_empty())
	button(RUN_ROUTE,"沿路疾行",6,selected>=0 and beacons.ready_to_travel(selected) and beacons.free_to_travel())
