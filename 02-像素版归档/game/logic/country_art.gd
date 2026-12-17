extends Node2D
# 按足点纵坐标分带缓存绘制命令。相机外的带由 Godot 剔除。
const Land=preload("res://logic/terrain.gd")
const Sites=preload("res://assets/environment/landmarks.png")
const Plants=preload("res://assets/environment/biomes.png")
const Outposts=preload("res://assets/environment/outposts.png")
const Lakeside=preload("res://assets/environment/lakeside.png")
const RoadArt=preload("res://assets/environment/liujin_road.png")
const Wayside=preload("res://assets/environment/wayside.png")
var lights:=preload("res://logic/country_lights.gd").new()
const SHEETS=[Sites,Plants,Land.TREES,Outposts,Lakeside,RoadArt,Wayside]
const Stair=preload("res://assets/environment/liujin/A03.png")
var bands:Dictionary={}
var rng:=RandomNumberGenerator.new()
var foots:Array[Vector2]=[]

func place(id:int,p:Vector2,width:float):
	var key:=Vector2i(floori(p.x/1024.),floori(p.y/192.))
	if not bands.has(key): bands[key]=[]
	var flip:=id>=6 and id<18 and rng.randf()>.5
	bands[key].append([id,p.round(),roundf(width),flip])
	if id in [36,37,40]:
		var anchor:=Vector2(.13,-.37) if id==36 else (Vector2(.21,-.66) if id==37 else Vector2(0,-.53))
		var lamp:=p+anchor*width
		lights.lights.append(Vector3(lamp.x,lamp.y,id))

func accents(wild):
	for i in wild.PLACES.size():
		var site=wild.PLACES[i]
		var p:Vector2=site[1]
		var side:float=site[3]*.55
		var pair:Array
		match i:
			0,16,17: pair=[36,37]
			2,8,14: pair=[39,39]
			5,6,9,10: pair=[41,38]
			7,11,18: pair=[37,36]
			_: pair=[40,40]
		for j in 2:
			var at:=p+Vector2((-1 if j==0 else 1)*side,45 if i%2==0 else -26)
			var id:int=pair[j]
			if wild.on_path(at): at.y-=108.
			if wild.on_path(at) or not wild.clear(at) or wild.shore(at)<34.: continue
			place(id,at,[142,108,161,166,93,180][id-36])
		if site[2] in [0,22,27]:
			lights.lights.append(Vector3(p.x,p.y-site[3]*.55,-1))
	# 路旁的营火和石灯按弧长间隔，在交叉路和水边让路。
	for line in wild.routes:
		var distance:=0.
		for k in range(1,line.size()):
			distance+=line[k].distance_to(line[k-1])
			if distance<910.: continue
			var spot:Vector2=line[k]+(line[k]-line[k-1]).normalized().orthogonal()*117.
			if wild.on_path(spot) or not wild.clear(spot) or absf(spot.x-wild.bridges[0].x)<220.: continue
			if near_site(spot,wild): continue
			place(40 if spot.y<0 else 37,spot,96.)
			distance=0.

func near_site(p:Vector2,wild)->bool:
	for home in wild.homes:
		if p.distance_squared_to(home[1])<260.*260.: return true
	for site in wild.PLACES:
		var offset:Vector2=p-site[1]
		if absf(offset.x)<site[3]*.7 and offset.y> -site[3] and offset.y<170.: return true
	return false

func setup(path):
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var wild=path.wild
	rng.seed=72681
	for site in wild.PLACES:
		place(site[2],site[1],site[3])
		foots.append(site[1])
	for home in wild.homes:
		place(home[0],home[1],home[2])
		foots.append(home[1])
	# 第二巷东有青瓷亭，西侧只留指路灯牌及通行空地。
	var signpost:Vector2=path.finish+Vector2(2228,1827)
	place(37,signpost,129.)
	foots.append(signpost)
	# 在林带内形成疏密变化，给驿道、桥头和庭院留出视线。
	var forest:=FastNoiseLite.new()
	forest.seed=6327
	forest.frequency=.00043
	for y in range(int(wild.bounds.position.y),int(wild.bounds.end.y),112):
		for x in range(int(wild.bounds.position.x),int(wild.bounds.end.x),128):
			var p:=Vector2(x+rng.randf_range(0,125),y+rng.randf_range(0,110))
			if wild.valley.grow(35.).has_point(p): continue
			if p.x>path.finish.x-40. and p.y<path.finish.y+1790.: continue
			if p.x>0. and p.x<path.finish.x and absf(p.y-path.sample(p.x).x)<695.: continue
			if absf(p.x-path.stream)<202. or wild.on_path(p): continue
			if not path.allows(false,p): continue
			var open:=false
			for at in foots:
				if absf(at.x-p.x)<260. and absf(at.y-p.y)<322.:
					open=true
					break
			if open: continue
			var density:float=wild.woodland(forest,p)
			var shore:float=wild.shore(p)
			if shore<150.:
				place(11 if p.y> -3800. else 9,p,rng.randf_range(66,134))
				continue
			if rng.randf()>clampf(.37+density*1.12,.035,.97): continue
			var tree:=rng.randf()<.51+density*.66
			var id:=12 if tree else 10
			if p.y< -4500.+density*670. and p.x<11370.: id=7 if tree else 9
			elif p.x<0. or p.x>15300. and p.y> -300.: id=6 if tree else 10
			elif p.y>360. and p.x<15500.: id=8 if density>.02 else 13
			elif p.x>12000.: id=14 if tree else 11
			elif p.x>8500.: id=13 if tree else 10
			var width:=rng.randf_range(160,280) if id in [6,7,12,13,14] else rng.randf_range(55,110)
			if p.x>=path.finish.x and p.y<path.finish.y+2400.:
				var lane:=absf(fposmod(p.x-path.finish.x,1672.)-836.)
				if lane<width*.5+75.: continue
			place(id,p,width)
	# 西墙以林带收边，南街五处石阶与花池对齐。
	for j in range(35,1360,79):
		for sign_x in [-1,1]:
			if j<510 and sign_x>0: continue
			var kind:=14 if j<1250 and rng.randf()<.32 else (12 if j<1200 else 15)
			place(kind,path.finish+Vector2(sign_x*rng.randf_range(10,89),j+rng.randf_range(34,81)),rng.randf_range(140,259))
	for i in 5:
		var base:Vector2=path.finish+Vector2(836.+1672.*i,1411.)
		for x in range(-811,835,63):
			if abs(x)<132: continue
			place(11 if rng.randf()>.64 else 15,base+Vector2(x,rng.randf_range(35,86)),rng.randf_range(95,145))
		# 石灯、矮草、柳树沿逐渐收窄的路肩错落，中心保留脚下视线。
		for side in [-1,1]:
			place(40,base+Vector2(side*176,146),110)
			for j in 12:
				var depth:=185.+j*49.+rng.randf_range(-16,16)
				var offset:=lerpf(185.,105.,smoothstep(185.,720.,depth))+rng.randf_range(0,70)
				var p:=base+Vector2(side*offset,depth)
				if not wild.clear(p) or wild.on_path(p): continue
				if j in [2,9] and not near_site(p,wild):
					place(14,p,174.)
				else: place(11 if j%3 else 15,p,rng.randf_range(62,104))
		var steps:=Sprite2D.new()
		steps.texture=Stair
		steps.position=(base+Vector2(0,-12)).round()
		steps.region_enabled=true
		steps.region_rect=Rect2(632,707,405,132)
		steps.scale=Vector2(.46,.77)
		add_child(steps)
	for j in range(-1360,-69,92):
		var at:Vector2=path.finish+Vector2(rng.randf_range(-67.,-10.),j+rng.randf_range(-20.,30.))
		place(14 if rng.randf()<.35 else 12,at,rng.randf_range(141.,235.))
	accents(wild)
	add_child(lights)
	var ordered:=bands.keys()
	ordered.sort_custom(func(a,b):return a.y<b.y)
	for key in ordered:
		var batch:=Node2D.new()
		batch.position=Vector2(key)*Vector2(1024,192)
		bands[key].sort_custom(func(a,b):return a[1].y<b[1].y)
		batch.draw.connect(paint.bind(batch,bands[key]))
		add_child(batch)

# 图集下沿透明留白不同，阴影对齐可见底边，不移动素材与碰撞。
const PADDING={0:41,1:32,2:29,3:18,4:30,5:21,6:15,7:14,8:22,9:36,10:51,11:51,
	18:10,19:15,20:20,21:48,22:44,23:43,24:37,25:23,26:19,27:43,28:62,29:60,
	36:57,37:34,38:70,39:30,40:49,41:102}

func paint(c:Node2D,items:Array):
	for item in items:
		var id:int=item[0]
		var p:Vector2=item[1]-c.position
		var w:float=item[2]
		var rect:=Rect2(id%3*512,id%6/3*512,512,512)
		var tex:Texture2D=SHEETS[id/6]
		if id>=12 and id<18: rect=Land.PARTS[id-6]
		var h:=w*rect.size.y/rect.size.x
		c.draw_set_transform(p-Vector2(0,h*(.044+float(PADDING.get(id,5))/512.)),0,Vector2(1,.23))
		c.draw_circle(Vector2.ZERO,w*.34,Color("152c3838"))
		c.draw_circle(Vector2.ZERO,w*.26,Color("102e304a"))
		c.draw_set_transform(p,0,Vector2(-1 if item[3] else 1,1))
		c.draw_texture_rect_region(tex,Rect2(-w*.5,-h,w,h),rect)
	c.draw_set_transform(Vector2.ZERO)
