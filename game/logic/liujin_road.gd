extends Node2D
const Land=preload("res://logic/terrain.gd")
const ART=preload("res://assets/environment/liujin_road.png")
const STOPS=[830.,2460.,4110.,5650.,7150.,8540.,9850.,11620.,13400.,14820.]
const NAMES=["松林木屋","古树湾","青岩坡","金盏花甸","青溪桥","杉林隘口","桃花谷","紫藤驿","垂柳堤","柳津西口"]
var shade:=ShaderMaterial.new()
var shadows:Array[Vector3]=[]
var country:=preload("res://logic/country_art.gd").new()
var town_edge:float
var rng:=RandomNumberGenerator.new()

func region(d:float)->String:
	for i in range(1,STOPS.size()):
		if d<(STOPS[i-1]+STOPS[i])*.5: return NAMES[i-1]
	return NAMES[-1]

func plant(id:int,p:Vector2,w:float):
	# 河谷与镇内已有布景，接壤处只保留一套植被。
	if p.x<350 or p.x>=town_edge-42: return
	var s:=Sprite2D.new()
	s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture=ART if id<6 else Land.TREES
	s.region_enabled=true
	s.region_filter_clip_enabled=true
	s.region_rect=Rect2(id%3*512,(id/3)*512,512,512) if id<6 else Land.PARTS[id]
	s.scale=Vector2.ONE*w/s.region_rect.size.x
	s.offset=Vector2(0,-s.region_rect.size.y*.5)
	s.position=p.round()
	s.flip_h=id>=6 and rng.randf()<.5
	add_child(s)
	shadows.append(Vector3(p.x,p.y-w*(.072 if id<6 else .045),w))

func setup(path):
	town_edge=path.finish.x
	rng.seed=64817
	var strip:=Image.create(4096,1,false,Image.FORMAT_RGF)
	for i in 4096:
		var v:Vector2=path.sample(path.finish.x*i/4095.)
		strip.set_pixel(i,0,Color(v.x,v.y,0.))
	shade.shader=preload("res://logic/liujin_road.gdshader")
	shade.set_shader_parameter("lawn",preload("res://assets/environment/grass.png"))
	shade.set_shader_parameter("profile",ImageTexture.create_from_image(strip))
	shade.set_shader_parameter("span",path.finish.x)
	shade.set_shader_parameter("brook",path.stream)
	var field:=Polygon2D.new()
	var wild=path.wild
	var rect:Rect2=wild.bounds.grow(1024.)
	field.polygon=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
	shade.set_shader_parameter("country_origin",wild.bounds.position)
	shade.set_shader_parameter("side_paths",ImageTexture.create_from_image(wild.trails))
	shade.set_shader_parameter("lakes",PackedVector4Array(wild.LAKES))
	var banks:=Image.create(1,1536,false,Image.FORMAT_RGF)
	for row in 1536:
		var section:Vector2=wild.channel(wild.valley.position.y+row*2.-2879.)
		banks.set_pixel(0,row,Color(section.x,section.y,0.))
	shade.set_shader_parameter("headwater",ImageTexture.create_from_image(banks))
	shade.set_shader_parameter("valley",Vector4(wild.valley.position.x,wild.valley.position.y,wild.valley.end.x,wild.valley.end.y))
	shade.set_shader_parameter("town_corner",path.finish+Vector2(0,1411))
	field.material=shade
	field.z_index=-3510
	add_child(field)
	y_sort_enabled=true
	# 远景成簇，路边留白。近景树冠下缘避开角色脚点。
	for row in range(-6,7):
		if row==0: continue
		var x:float=-900.
		while x<path.finish.x+930:
			x+=rng.randf_range(94.,174.)
			if absf(x-path.stream)<222: continue
			var v:Vector2=path.sample(x)
			var d:=v.y
			var density:=.79 if d<3250 or (d>7760 and d<9000) else .35
			if d>4700 and d<6500: density=.05
			if d>12200 and row>0 and row<=4: continue
			if d>12900: density=.17
			if rng.randf()>density: continue
			var p:=Vector2(x,v.x+row*117.+rng.randf_range(-36.,36.))
			if row<0 and row>=-3 and (absf(d-830)<350 or absf(d-2460)<360 or absf(d-4110)<390 or absf(d-11620)<370 or d>14400): continue
			var id:=7 if rng.randf()<.56 else 6
			if d>8900 and d<10700: id=8
			elif d>12500: id=4
			if row==1 or row==2 or row==-1:
				plant(10 if rng.randf()<.58 else 9,p,rng.randf_range(52,103))
			else:
				plant(id,p,rng.randf_range(142.,227.))
	for i in 310:
		var p:Vector2=path.at(rng.randf()*path.LENGTH)
		if absf(p.x-path.stream)<215: continue
		var side:=1. if i%2 and p.x<path.finish.x-2450 else -1.
		p.y+=side*rng.randf_range(104,310)
		plant(10 if rng.randf()<.5 else 9,p,rng.randf_range(27,64))
	for info in [[1,830,472.5],[0,2460,375],[2,4110,310],[3,11620,478.5],[5,14820,325]]:
		plant(info[0],path.at(info[1])-Vector2(125 if info[0]==3 else (55 if info[0]==2 else 0),118 if info[0] in [1,3] else 94),info[2])
	for i in 5:
		plant(4,path.at(12600+i*355)-Vector2(0,117+i%3*56),174+i%3*52)
	for item in [[4,24,-66,212],[6,48,-335,238],[7,61,-484,222],
			[4,279,429,292],[10,12,432,125],[9,169,100,90],[10,256,133,119]]:
		plant(item[0],path.finish+Vector2(-item[1]-42,item[2]),item[3])
	var bridge:=Sprite2D.new()
	bridge.texture=Land.HOUSES
	bridge.region_enabled=true
	bridge.region_rect=Land.PARTS[5]
	bridge.scale=Vector2.ONE*.81
	bridge.position=Vector2(path.stream,path.sample(path.stream).x+6.)
	bridge.z_index=1
	add_child(bridge)
	for crossing in wild.bridges:
		var span:=bridge.duplicate() as Sprite2D
		span.position=crossing+Vector2(0,6)
		add_child(span)
	add_child(country)
	country.setup(path)

func _draw():
	for s in shadows:
		draw_set_transform(Vector2(s.x+8,s.y),0,Vector2(1,.22))
		draw_circle(Vector2.ZERO,s.z*.41,Color("14252c45"))
		draw_circle(Vector2.ZERO,s.z*.28,Color("18253045"))
	draw_set_transform(Vector2.ZERO)
