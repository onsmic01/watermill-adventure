extends Node2D
const G=preload("res://logic/ground.gd")
const Wheel=preload("res://logic/wheel.gd")
const HOUSES=preload("res://assets/environment/houses.png")
const TREES=preload("res://assets/environment/trees.png")
const PARTS=[
	Rect2(27,47,350,447),Rect2(422,81,642,377),Rect2(1080,67,442,385),
	Rect2(20,608,406,315),Rect2(493,547,446,385),Rect2(1014,630,494,266),
	Rect2(24,31,470,446),Rect2(591,23,350,456),Rect2(1053,59,458,411),
	Rect2(82,619,330,272),Rect2(560,660,414,222),Rect2(1158,589,244,314)]
const TRAILS=[
	[[-1110,392],[-743,399],[-418,531],[-61,503],[131,551],[442,539],[609,539]],
	[[295,345],[318,462],[381,540]],
	[[425,533],[480,649],[434,805],[465,1032],[342,1299],[403,1538],[290,1841],[304,2200]],
	[[437,804],[196,889],[90,1026],[-235,1083],[-667,938]],
	[[445,1024],[632,1164],[693,1352],[809,1449]],
	[[942,539],[1075,523],[1350,599],[1550,529],[1910,573],[2070,736],[2378,706],[2630,752]],
	[[1100,530],[1097,363]],[[2070,736],[2090,345]],[[1348,599],[1377,772],[1526,899],[1764,900],[1955,1089]],
	[[1524,892],[1422,1188],[1272,1423],[1138,1449]],
	[[1650,542],[1763,413],[1768,86],[1666,-138],[1668,-364],[1681,-729]],
	[[1440,-11],[1124,-41],[1034,-285],[1152,-601]],
	[[138,542],[87,326],[-155,135],[-137,-145],[-256,-392],[-144,-777]],
	[[1140,1449],[1322,1649],[1695,1640],[2055,1871]]]
var rng:=RandomNumberGenerator.new()
var ground
var shade:ShaderMaterial
var wheel:Node2D
var things:Array[Sprite2D]=[]
var shadows:Array=[]
var paths:Image

func trail_mask(routes:Array)->Image:
	var mask:=Image.create(616,556,false,Image.FORMAT_R8)
	var soften:=routes!=TRAILS
	for line in routes:
		var strip:=Image.create(616,556,false,Image.FORMAT_R8) if soften else mask
		var bounds:=Rect2i()
		for k in range(1,line.size()):
			var a:Vector2=(Vector2(line[k-1][0],line[k-1][1])-G.WORLD.position)/6
			var b:Vector2=(Vector2(line[k][0],line[k][1])-G.WORLD.position)/6
			var box:=Rect2(a,Vector2.ZERO).expand(b).grow(12)
			if soften: bounds=bounds.merge(Rect2i(box.grow(1))) if bounds.has_area() else Rect2i(box.grow(1))
			for x in range(maxi(0,int(box.position.x)),mini(616,ceili(box.end.x))):
				for y in range(maxi(0,int(box.position.y)),mini(556,ceili(box.end.y))):
					var p:=Vector2(x+.5,y+.5)
					var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
					var weight:=1.0-smoothstep(2,11,d)
					if weight>strip.get_pixel(x,y).r: strip.set_pixel(x,y,Color(weight,0,0))
		if soften:
			# Union the full strips, so the junctions curve towards each other.
			var area:=bounds.intersection(Rect2i(Vector2i.ZERO,mask.get_size()))
			for x in range(area.position.x,area.end.x):
				for y in range(area.position.y,area.end.y):
					var add:=strip.get_pixel(x,y).r
					if add<=0.: continue
					var old:=mask.get_pixel(x,y).r
					mask.set_pixel(x,y,Color(old+add*(1.-old),0,0))
	return mask

func paint_paths():
	paths=trail_mask(TRAILS)
	var banks=Image.create(1,1668,false,Image.FORMAT_RGF)
	for row in 1668:
		var y=G.WORLD.position.y+row*2+1
		banks.set_pixel(0,row,Color(G.river(y),G.bank(y),0))
	shade=ShaderMaterial.new()
	shade.shader=preload("res://logic/land.gdshader")
	shade.set_shader_parameter("banks",ImageTexture.create_from_image(banks))
	shade.set_shader_parameter("village",preload("res://assets/environment/village.png"))
	shade.set_shader_parameter("lawn",preload("res://assets/environment/grass.png"))
	var land=Polygon2D.new()
	var box=G.WORLD
	land.polygon=PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
	land.material=shade
	land.z_as_relative=false
	land.z_index=-4000
	add_child(land)

var materials:Dictionary={}
func pixel_material(tex:Texture2D,factor:float,leaves:bool,rim:=.8)->ShaderMaterial:
	var size:=snappedf(2.5/factor,.25)
	var key=[tex,size,leaves,rim]
	if materials.has(key): return materials[key]
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://logic/scenery.gdshader")
	mat.set_shader_parameter("atlas",tex)
	mat.set_shader_parameter("texels_per_dot",size)
	mat.set_shader_parameter("plant",float(leaves))
	mat.set_shader_parameter("outline",rim)
	materials[key]=mat
	return mat

func prop(id:int,p:Vector2,width:float,foot:=Vector2.ZERO)->Sprite2D:
	var s=Sprite2D.new()
	s.texture=HOUSES if id<6 else TREES
	s.region_enabled=true
	s.region_rect=PARTS[id]
	s.region_filter_clip_enabled=true
	s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered=false
	s.offset=-s.region_rect.size*Vector2(.5,1)
	s.scale=Vector2.ONE*width/s.region_rect.size.x
	s.position=p

	s.z_as_relative=false
	s.z_index=int(p.y)
	if id>=6 and id<=10: s.flip_h=rng.randf()<.5
	add_child(s)
	if id not in [5,10]: shadows.append([p,width])
	if id<5 and foot.x>0:
		ground.block(Rect2(p-Vector2(foot.x*.5,foot.y-2),foot))
	if id in [0,1,2,3,4,6,7,8,9]: things.append(s)
	return s

func bridge(p:Vector2):
	var base=prop(5,p+Vector2(0,122),370)
	base.z_index=-3100
	var rail=Polygon2D.new()
	var uv=PackedVector2Array([Vector2(1068,780),Vector2(1076,766),Vector2(1094,767),Vector2(1098,779),Vector2(1177,755),Vector2(1178,739),Vector2(1201,736),Vector2(1205,747),Vector2(1318,747),Vector2(1320,736),Vector2(1345,739),Vector2(1346,756),Vector2(1423,779),Vector2(1428,767),Vector2(1446,767),Vector2(1455,784),Vector2(1455,833),Vector2(1068,835)])
	rail.polygon=uv
	rail.uv=uv
	rail.position=base.position-Vector2(1261,896)*base.scale
	rail.scale=base.scale
	rail.texture=HOUSES
	rail.material=base.material
	rail.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rail.z_as_relative=false
	rail.z_index=int(p.y+64)
	add_child(rail)

func village_rail():
	# Draw the near handrail above the actor just as on the southern bridge.
	var rail:=Polygon2D.new()
	var uv:=PackedVector2Array([Vector2(624,548),Vector2(629,541),Vector2(641,541),Vector2(646,550),
		Vector2(670,538),Vector2(701,530),Vector2(704,519),Vector2(719,518),Vector2(724,525),
		Vector2(747,523),Vector2(787,523),Vector2(825,527),Vector2(829,519),Vector2(842,519),
		Vector2(846,531),Vector2(894,550),Vector2(897,540),Vector2(910,540),Vector2(916,548),
		Vector2(918,589),Vector2(620,589)])
	rail.polygon=uv
	rail.uv=uv
	rail.position=Vector2(5,0)
	rail.texture=preload("res://assets/environment/village.png")
	rail.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rail.z_as_relative=false
	rail.z_index=572
	add_child(rail)

func setup(g,road_path):
	z_index=-3700
	ground=g
	rng.seed=9793
	paint_paths()
	bridge(G.BRIDGES[1])
	village_rail()
	prop(0,Vector2(296,389),324,Vector2(291,156))
	prop(1,Vector2(1205,360),697.5,Vector2(663,172.5))
	prop(3,Vector2(291,743),194,Vector2(185,69))
	prop(4,Vector2(2090,319),400.5,Vector2(369,156))
	prop(2,Vector2(1680,-711),513,Vector2(481.5,214.5))
	prop(11,Vector2(511,460),75,Vector2(38,24))
	prop(11,Vector2(1692,30),72,Vector2(36,24))
	prop(11,Vector2(533,1050),72,Vector2(36,24))
	ground.block(Rect2(770,143.5,183,172.5))
	wheel=Wheel.new()
	wheel.position=Vector2(860,240)
	wheel.z_as_relative=false
	wheel.z_index=363
	wheel.scale=Vector2(3.0375,3.75)
	add_child(wheel)
	for item in [[8,50,420,241],[6,559,267,211],[7,1965,55,183],[6,1363,829,233],[8,168,961,215],[6,1600,724,189],[8,19,680,176],[7,-40,113,170],[6,28,68,234],[7,2038,-599,192],[6,1360,-540,235]]:
		prop(item[0],Vector2(item[1],item[2]),item[3],Vector2(52,33))
	for item in [[449,407,84],[621,383,68],[548,697,97],[132,762,115],[1173,463,72],[1340,487,106],[1015,747,108],[1419,319,83],[1278,729,75],[103,249,94],[1750,350,96],[190,492,83]]:
		# 菜地已有底图植被，隐藏重复的灌木。
		var shrub=prop(9,Vector2(item[0],item[1]),item[2],Vector2(item[2]*.63,24))
		if item[0] in [1173,1340]:
			shrub.hide()
			shadows.pop_back()
	# Cluster forest trees. Keep the central village and the connecting trails open.
	for row in 29:
		for col in 25:
			var p:=G.WORLD.position+Vector2(70+col*149+rng.randf_range(-49,49),60+row*116+rng.randf_range(-34,34))
			if not G.WORLD.grow(-16).has_point(p): continue
			if Rect2(-42,0,1820,1105).has_point(p) or Rect2(1410,-970,510,395).has_point(p): continue
			if absf(p.x-G.river(p.y))<183: continue
			var forest:=p.y< -147 or p.x< -690 or p.x>2220 or p.y>1950
			var sample:=Vector2i((p-G.WORLD.position)/6)
			if paths.get_pixelv(sample).r>.01 or paths.get_pixelv(sample-Vector2i(0,2)).r>.01: continue
			var rel:Vector2=p-road_path.GATE
			var on_branch:bool=rel.x> -55. and absf(rel.y-road_path.sample(rel.x).x)<maxf(170.,rel.x*.52)
			var roll:=rng.randf()
			if roll<(.79 if forest else .075):
				var id:=7 if rng.randf()<.58 else (8 if rng.randf()<.13 else 6)
				var width:=rng.randf_range(135,203) if id==7 else rng.randf_range(169,250)
				if on_branch or Rect2(1860,90,460,396).has_point(p):
					rng.randf()
					continue
				prop(id,p,width,Vector2(49,32))
			elif roll<(.97 if forest else .21):
				var id:=9 if rng.randf()<.58 else 10
				var width:=rng.randf_range(63,112)
				if on_branch:
					rng.randf()
					continue
				prop(id,p,width,Vector2(53,22))
	# Keep forest placement tied to the original mask and round only the visible footpaths.
	var curves:Array=[]
	for points in TRAILS:
		var curve:Array=[]
		for step in points: curve.append(Vector2(step[0],step[1]))
		for pass_index in 2:
			var dense:Array=[curve.front()]
			for k in range(1,curve.size()):
				dense.append(curve[k-1].lerp(curve[k],.20))
				dense.append(curve[k-1].lerp(curve[k],.80))
			dense.append(curve.back())
			curve=dense
		curves.append(curve)
	paths=trail_mask(curves)
	shade.set_shader_parameter("trails",ImageTexture.create_from_image(paths))
	var meadow=preload("res://logic/meadow.gd").new()
	meadow.z_as_relative=false
	meadow.z_index=-3600
	add_child(meadow)
	meadow.setup(paths)
	prop(11,Vector2(1668,-389),83)
	ground.bake()

func tick(t:float,hero:Vector2,cam:Vector2,delta:float):
	shade.set_shader_parameter("clock",t)
	if absf(wheel.position.x-cam.x)<937 and absf(wheel.position.y-cam.y)<540: wheel.turn(t)
	for s in things:
		var d:=s.position-hero
		if absf(s.position.x-cam.x)>968 or absf(s.position.y-cam.y)>810: continue
		var size=s.region_rect.size*s.scale
		var hide_hero=d.y>0 and d.y<size.y-12 and absf(d.x)<size.x*.43+12
		s.modulate.a=move_toward(s.modulate.a,.35 if hide_hero else 1.,delta*4.6)
		if s.texture==TREES: s.skew=.011*sin(t*1.62+s.position.x*.015)

func shelters(p:Vector2)->bool:
	for prop_node in things:
		var d:=prop_node.position-p
		if absf(d.x)>110 or d.y< -2 or d.y>211: continue
		if prop_node.texture!=TREES or prop_node.region_rect.size.y<330: continue
		var size=prop_node.region_rect.size*prop_node.scale
		if absf(d.x)<size.x*.35 and d.y<size.y*.72: return true
	return false

func _draw():
	if not paths: return
	for sh in shadows:
		draw_set_transform(sh[0]+Vector2(6,-sh[1]*.033),0,Vector2(1,.21))
		draw_circle(Vector2.ZERO,sh[1]*.42,Color("40331b32"))
		draw_circle(Vector2.ZERO,sh[1]*.29,Color("291f2534"))
		draw_circle(Vector2.ZERO,sh[1]*.19,Color("34261b38"))
	draw_set_transform(Vector2.ZERO)

func footing(p:Vector2)->String:
	for b in G.BRIDGES:
		if absf(b.y-p.y)<74 and absf(b.x-p.x)<169: return "wood"
	var sample:=Vector2i((p-G.WORLD.position)/6)
	return "dirt" if paths.get_pixelv(sample).r>.5 else "grass"
