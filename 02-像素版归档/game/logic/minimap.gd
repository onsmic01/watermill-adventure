extends Control
# 全世界一次栅格化。小图始终裁同一张图，不随区域切换底图。
const G=preload("res://logic/ground.gd")
const Grid=preload("res://logic/jiangnan_grid.gd")
const STEP=16.
const SIZE=Vector2(106,68)
const INK=Color("192c37")
const GOLD=Color("ecc57e")
const WATER=Color("428e9d")
const PATH=Color("f2d396")
var scene:Node
var sheet:=SubViewport.new()
var origin:Vector2
var frame:=StyleBoxFlat.new()
var focus:=Vector2.ZERO

func setup(s):
	scene=s
	size=Vector2(224,176)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	frame.bg_color=Color("192431f5")
	frame.border_color=GOLD
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(8)
	frame.shadow_color=Color("10182066")
	frame.shadow_size=4
	var wild=s.trip.path.wild
	origin=s.trip.road.position+wild.bounds.position
	sheet.size=Vector2i((wild.bounds.size/STEP).ceil())
	sheet.disable_3d=true
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(sheet)
	var canvas:=Node2D.new()
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	sheet.add_child(canvas)
	canvas.draw.connect(bake.bind(canvas))
	hide()

func period()->String:
	var h:float=scene.world_clock.hour
	if h<5.: return "深夜"
	if h<8.: return "清晨"
	if h<11.: return "上午"
	if h<14.: return "正午"
	if h<17.: return "午后"
	if h<19.: return "黄昏"
	if h<23.: return "夜晚"
	return "深夜"

func _process(_dt):
	visible=not (scene.creator.visible or scene.atlas.visible or scene.bag.visible or scene.menu.visible)
	if not visible: return
	position=Vector2(1031,80)
	focus=(scene.hero.position-origin)/STEP
	queue_redraw()

func mark(c:Node2D,p:Vector2,w:float,roof:Color):
	var a:=Vector2(roundf(w*.44),roundf(w*.32))
	var box:=Rect2((p-a*Vector2(.5,1.)).round(),a)
	c.draw_rect(box.grow(1),Color("65523e"))
	c.draw_rect(box,Color("f3dca6"))
	c.draw_rect(Rect2(box.position,Vector2(a.x,ceilf(a.y*.66))),roof)
	c.draw_rect(Rect2(box.position+Vector2(1,-1),Vector2(a.x-2,2)),roof.lightened(.26))
	c.draw_rect(Rect2(floor(box.get_center().x),box.end.y-2,2,2),INK)

func grove(c:Node2D,p:Vector2,r:float):
	var at:=p.round()
	c.draw_circle(at,r,Color("245c4d99"))
	c.draw_circle(at-Vector2(0,1),r*.76,Color("599059a6"))
	c.draw_rect(Rect2(at-Vector2(1,r*.7),Vector2(2,1)),Color("c5d97082"))


func bake(c:Node2D):
	var t=scene.trip
	var wild=t.path.wild
	var country=scene.atlas.country
	if not country.terrain: country.build(t.path)
	c.draw_texture_rect(country.terrain,Rect2(Vector2.ZERO,Vector2(sheet.size)),false)
	var off:Vector2=(t.road.position-origin)/STEP
	var town:Vector2=(t.town.position-origin)/STEP
	# 城里也沿用林地底色，只叠加巷道、河道与屋面，消除矩形贴图边界。
	# 用同一套林带和植被脚点跨过河谷边界，路网最后落笔。
	for band in t.road.country.bands.values():
		for item in band:
			if item[0] in [6,7,12,13,14]:
				grove(c,off+item[1]/STEP,item[2]/54.)
	var land=scene.get_node("Village")
	for prop in land.things:
		if prop.texture==land.TREES: grove(c,(prop.position-origin)/STEP,3.)
	for node in t.road.get_children():
		if node is Sprite2D and node.texture==land.TREES:
			grove(c,off+node.position/STEP,3.)
	var stream:=PackedVector2Array()
	var river:=PackedVector2Array()
	for y in range(sheet.size.y):
		var local_y:float=y*STEP+wild.bounds.position.y
		var world_y:=y*STEP+origin.y
		stream.append(Vector2(off.x+(t.path.stream-sin(local_y*.019)*19.-sin(local_y*.007)*36.)/STEP,y))
		if world_y>=G.WORLD.position.y:
			river.append(Vector2((G.river(world_y)-origin.x)/STEP,y))
		elif local_y>=-3360.:
			river.append(Vector2(off.x+wild.channel(local_y).x/STEP,y))
	for line in [stream,river]:
		c.draw_polyline(line,Color("8acdbb"),16.)
		c.draw_polyline(line,WATER,12.)
	for line in wild.routes:
		var points:=PackedVector2Array()
		for p in line: points.append(off+p/STEP)
		c.draw_polyline(points,PATH,3.)
	var spine:=PackedVector2Array()
	for i in range(0,t.path.points.size(),7): spine.append(off+t.path.points[i]/STEP)
	c.draw_polyline(spine,Color("997955"),7.)
	c.draw_polyline(spine,PATH,5.)
	for line in land.TRAILS:
		var points:=PackedVector2Array()
		for p in line: points.append((Vector2(p[0],p[1])-origin)/STEP)
		c.draw_polyline(points,PATH,4.)
	for p in G.BRIDGES: c.draw_rect(Rect2((p-origin)/STEP-Vector2(10,3),Vector2(20,6)),Color("cd9659"))
	for prop in land.things:
		var foot:Vector2=(prop.position-origin)/STEP
		if prop.texture!=land.TREES: mark(c,foot,prop.region_rect.size.x*prop.scale.x/STEP,Color("b36043"))
	for y in [856,1412,1810,2650]:
		var a:=town+Vector2(0,y/STEP)
		c.draw_line(a,a+Vector2(Grid.SIZE.x/STEP,0),PATH,4.)
	c.draw_rect(Rect2(town+Vector2(0,1480./STEP),Vector2(Grid.SIZE.x,288)/STEP),WATER)
	for i in Grid.BLOCKS.size():
		var b=Grid.BLOCKS[i]
		var a:=town+Grid.origin(i)/STEP
		if b.bridge.y>0.:
			c.draw_rect(Rect2(a+Vector2(b.bridge.x,1480-941)/STEP,Vector2(b.bridge.y-b.bridge.x,288)/STEP),PATH)
		if i>=10:
			var lane:=a+Vector2(836./STEP,0)
			c.draw_line(lane,lane+Vector2(0,941./STEP),PATH,4.)
		if b.pond.size()>2:
			var pond:=PackedVector2Array()
			for p in b.pond: pond.append(a+p/STEP)
			c.draw_colored_polygon(pond,WATER)
		for rect in b.buildings:
			var r:=Rect2(a+rect.position/STEP,rect.size/STEP)
			if r.size.x<2. or r.size.y<2.: continue
			c.draw_rect(r,Color("d1b38c"))
			c.draw_rect(Rect2(r.position,r.size*Vector2(1,.75)),Color("53616a"))
			if r.size.y>5.:
				for x in range(2,int(r.size.x)-2,6):
					c.draw_rect(Rect2(r.position+Vector2(x,1),Vector2(1,r.size.y*.56)),Color("b4c5b45c"))
					c.draw_rect(Rect2(r.position+Vector2(x,r.size.y*.8),Vector2(2,1)),Color("97643d"))
		for tree in b.trees: grove(c,a+tree/STEP,4.)
	for site in wild.PLACES: mark(c,off+site[1]/STEP,site[3]/STEP,Color("ad5940"))
	for home in wild.homes: mark(c,off+home[1]/STEP,home[2]/STEP,Color("825b48"))

func _draw():
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var area:=Rect2(Vector2(6,6),SIZE*2)
	draw_rect(area,Color("233c42"))
	var pos:=area.get_center()
	if scene.inside:
		var room:=Rect2(0,0,1280,720)
		var floor_area:=area
		draw_texture_rect(scene.interior.texture,floor_area,false)
		draw_rect(Rect2(107,114,10,4),GOLD)
		pos=floor_area.position+((scene.hero.position-room.position)/room.size).clamp(Vector2.ZERO,Vector2.ONE)*floor_area.size
	else:
		var corner:Vector2=(focus-SIZE*.5).round().clamp(Vector2.ZERO,Vector2(sheet.size)-SIZE)
		draw_texture_rect_region(sheet.get_texture(),area,Rect2(corner,SIZE))
		for tower in scene.towers.points:
			var p:Vector2=area.position+((tower-origin)/STEP-corner)*2.
			if area.grow(-7).has_point(p):
				draw_circle(p,5.,INK)
				draw_circle(p,3.,Color("6bf6df"))
		pos=area.position+(focus-corner)*2.
	pos=pos.clamp(area.position+Vector2(7,7),area.end-Vector2(7,7))
	draw_circle(pos,7.,INK)
	draw_circle(pos,5.5,Color("fff5cd"))
	draw_circle(pos,3.5,Color("e34937"))
	var sun:bool=scene.world_clock.hour>=6. and scene.world_clock.hour<19.
	draw_circle(Vector2(20,158),6.,GOLD if sun else Color("cae5ff"))
	if not sun: draw_circle(Vector2(23,155),5.,INK)
	else:
		for i in 8:
			var ray:=Vector2.RIGHT.rotated(i*PI/4)
			draw_line(Vector2(20,158)+ray*8,Vector2(20,158)+ray*10,GOLD,1.5)
	draw_string(scene.font,Vector2(36,164),period(),HORIZONTAL_ALIGNMENT_LEFT,80,16,Color("ffe6b7"))
	draw_string(scene.font,Vector2(113,164),"↑ 北",HORIZONTAL_ALIGNMENT_RIGHT,96,15,Color("b1e3d6"))
