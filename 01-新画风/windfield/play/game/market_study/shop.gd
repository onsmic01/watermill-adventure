extends Node3D
# The default anchor is the isolated preview. Pixel y on the plan is
# projected ground depth. Subtract cos(42) * height / scale to find painted y.
const SITE=Vector2(706,-48)
var anchor:=SITE
var bounds:Vector4
const S=.6691306
const C=.7431448
const NAMES=["露台酒馆","圆堡武器铺","药剂店","杂货铺"]
const REGIONS=[Rect2i(0,0,737,524),Rect2i(0,0,1536,1024),Rect2i(1040,0,734,887),Rect2i(706,560,696,562)]
# Door centre, toe, clear arch height, approach x
const DOORS=[[466,491,83,591],[1016,902,184,490],[1274,792,137,1274],[1008,1030,96,1008]]
const LAMPS=[Vector4(414,400,514,400),Vector4(884,637,1151,637),Vector4(1174,633,1362,633),Vector4(951,903,1067,903)]
var art_region:Rect2i
var kind:int
var unit:float
var origin:Vector2
var ink:=ShaderMaterial.new()
var cover:=preload("res://object_cover.gd").new()
var outline:=preload("res://market_study/footprint.gd").new()
var blocks:Array[Dictionary]=[]
var textures:Dictionary={}
var shell:Node3D
var room
var ramps:Array[Vector4]=[]
var rises:Array[float]=[]
var deck_height:float
var arrival:Vector2
var yard:Vector4

func world(q:Vector2)->Vector2:
	return anchor+(q-origin)*Vector2(unit,unit/S)

func footprint_delta(p:Vector2)->Vector2:
	return p-anchor

func plan(p:Vector2)->Vector2:
	return origin+footprint_delta(p)*Vector2(1.,S)/unit

func texture_for(i:int)->Texture2D:
	if textures.has(i): return textures[i]
	# Key only the ivory backdrop connected to the border. Keep bright stone
	# and glass inside the silhouette. The original sheets remain untouched.
	var image=Image.load_from_file(ProjectSettings.globalize_path("res://market_study/%d.png"%i)).get_region(REGIONS[i])
	image.convert(Image.FORMAT_RGBA8)
	var w:int=image.get_width()
	var pixels:PackedByteArray=image.get_data()
	var queue=PackedInt32Array([0])
	var j:=0
	while j<queue.size():
		var a:int=queue[j]
		j+=1
		for n:int in [a-4,a+4,a-w*4,a+w*4]:
			if n<0 or n>=pixels.size() or pixels[n+3]==0: continue
			if pixels[n]>=244 and pixels[n+1]>=228 and pixels[n+2]>=204:
				pixels[n+3]=0
				queue.append(n)
	# Clear the open spaces between the trellis posts and hoist ropes.
	if i==0 or i==3:
		for y in range(0,192 if i==0 else 240):
			for x in w:
				if i==3 and (x>170 or y>200): continue
				var a:int=(w*y+x)*4
				if pixels[a]>248 and pixels[a+1]>236 and pixels[a+2]>216: pixels[a+3]=0
	image.set_data(w,image.get_height(),false,Image.FORMAT_RGBA8,pixels)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	textures[i]=ImageTexture.create_from_image(image)
	return textures[i]

func door_spec(i:int): return DOORS[i]
func region_for(i:int): return REGIONS[i]
func lamp_spec(i:int): return LAMPS[i]

func build(i:int,land):
	if shell:
		remove_child(shell)
		shell.queue_free()
	shell=Node3D.new()
	add_child(shell)
	blocks.clear()
	ramps.clear()
	rises.clear()
	kind=i
	var d=door_spec(i)
	unit=3.2/d[2]
	origin=Vector2(d[0],d[1])
	position=land.point(anchor)
	arrival=world(Vector2(d[3] if d.size()>3 else d[0],d[1]))+Vector2(0,1.7)
	art_region=region_for(i)
	var rect=art_region
	var panel=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(rect.size)*unit
	panel.mesh=quad
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.rotation_degrees.x=-42.
	var shift:Vector2=Vector2(rect.get_center())-origin
	panel.position=panel.basis*Vector3(shift.x,-shift.y,0)*unit
	ink.shader=preload("res://market_study/shop.gdshader")
	preload("res://architecture.gd").bind(ink)
	ink.set_shader_parameter("painting",texture_for(i))
	cover.bind(texture_for(i).get_image())
	ink.set_shader_parameter("object_fade",0.)
	ink.set_shader_parameter("clouds",preload("res://wind.png"))
	ink.set_shader_parameter("sheet",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	ink.set_shader_parameter("door",Vector3(origin.x,origin.y,unit))
	ink.set_shader_parameter("lamps",lamp_spec(i))
	ink.set_shader_parameter("kind",i)
	panel.material_override=ink
	shell.add_child(panel)
	match i:
		0: tavern()
		1: armory()
		2: pharmacy()
		3: storehouse()
	var center=world(Vector2(yard.x,yard.y))
	bounds=Vector4(center.x,center.y,yard.z*unit,yard.w*unit/S)
	if anchor==SITE:
		for j in 2: land.mats[j].set_shader_parameter("market_yard",bounds)

# Both the field controller and the invisible physics bodies use these same
# footprints. Only separate shadow-only meshes participate in the light pass.
func solid(x:float,z:float,w:float,d:float,h:float,base:=0.,round_wall:=false,barrier:=true,shade:=true):
	var q=world(Vector2(x,z))-anchor
	var size=Vector3(w*unit,h,d*unit/S)
	var at=Vector3(q.x,base+h*.5,q.y)
	var body=StaticBody3D.new()
	var hit=CollisionShape3D.new()
	var proxy=MeshInstance3D.new()
	if round_wall:
		var cyl=CylinderMesh.new()
		cyl.radial_segments=24
		cyl.top_radius=size.x*.5
		cyl.bottom_radius=size.x*.5
		cyl.height=h
		proxy.mesh=cyl
		hit.shape=cyl.create_convex_shape()
	else:
		var box=BoxShape3D.new()
		box.size=size
		hit.shape=box
		var mesh=BoxMesh.new()
		mesh.size=size
		proxy.mesh=mesh
	body.add_child(hit)
	if barrier and base<2.92: body.set_meta("wall",true)
	body.position=at
	shell.add_child(body)
	if shade:
		proxy.position=at
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shell.add_child(proxy)
	else: proxy.free()
	if barrier:
		blocks.append({"center":q,"half":Vector2(size.x,size.z)*.5,"low":base,"high":base+h,"circle":round_wall})

func steps(x:float,w:float,front:float,back:float,h:float,count:int):
	rises.append(h)
	ramps.append(Vector4(x,w,front,back))
	var dz=(front-back)/count
	for n in count:
		solid(x,front-(n+.5)*dz,w,dz,h*(n+1)/count,0.,false,false,false)

func tavern():
	yard=Vector4(366,370,343,122)
	deck_height=5.45
	var lift=deck_height*C/unit
	var top=260.+lift
	solid(295,371,510,202,deck_height)
	solid(602,(top+270)*.5,120,top-270,deck_height)
	solid(655,364,31,145,4.6)
	solid(380,470,55,30,1.3)
	steps(595,84,495,top,deck_height,15)
	steps(466,79,491,472,.48,3)
	# Parapets, open landing and the three occupied tables.
	for b in [[355,163,625,9],[57,216,12,113],[660,211,12,104],[297,265,508,11],[648,265,28,11]]:
		solid(b[0],b[1]+lift,b[2],b[3],.92,deck_height)
	for q in [Vector2(147,247),Vector2(215,205),Vector2(425,200)]:
		solid(q.x,q.y+lift,63,42,1.05,deck_height,true)
	for x in [545,645]:
		for n in 8:
			solid(x,495-(n+.5)*(495-top)/8.,14,(495-top)/8.,.85+deck_height*(n+1)/8.)
	# Keep the deck continuously supported to the left of the stairs.
	solid(548,317,24,94,deck_height)
	for x in [83,188,314,461,604]:
		solid(x,174+lift,8,8,2.5,deck_height)
	solid(346,178+lift,559,32,.17,deck_height+2.48)

func armory():
	yard=Vector4(761,679,659,222)
	solid(1028,672,575,385,9.2,0.,true)
	# The lower bastion is round above the open gallery. Its lower rear
	# wall is shortened toward both flanks instead of sealing the arch.
	solid(428,676,609,407,2.05,4.1,true)
	solid(428,650,450,280,4.1)
	for x in [159,697]: solid(x,685,90,207,4.1)
	for ring in [[1028,672,275,9.2,14],[428,676,284,6.15,13]]:
		for j in ring[4]:
			var a=TAU*j/ring[4]
			var x=ring[0]+ring[2]*cos(a)
			var z=ring[1]+ring[2]*S*sin(a)
			if ring[0]==428 and x>678: continue
			solid(x,z,55,36,.65,ring[3])
	solid(175,830,133,111,5.8)
	solid(705,827,94,118,5.8)
	for x in [260,624]: solid(x,821,64,82,.76,3.35)
	solid(282,796,71,58,1.6)
	solid(1350,783,125,119,2.3)
	steps(1016,229,902,864,.62,4)
	for x in [857,1172]: solid(x,866,72,68,1.55)

func pharmacy():
	yard=Vector4(1403,657,313,150)
	solid(1405,635,581,253,9.8)
	solid(1569,688,329,220,5.4,0.,true)
	solid(1156,760,100,47,1.25)
	solid(1374,765,54,52,1.)
	solid(1410,624,450,172,1.55,9.8)
	steps(1274,134,792,762,.56,3)

func storehouse():
	yard=Vector4(1050,922,297,120)
	solid(1040,858,264,190,9.8)
	solid(1200,900,173,140,7.6)
	solid(1222,957,254,124,4.9)
	solid(1006,957,167,66,4.5)
	solid(834,913,170,66,1.55)
	solid(899,976,70,74,1.)
	solid(733,977,22,72,1.)
	solid(801,901,16,18,6.85)
	solid(868,902,145,14,.25,6.75)
	solid(829,905,65,39,1.6,2.65)
	steps(1008,130,1030,990,.64,3)
	steps(800,107,1043,967,.94,6)
	solid(800,956,118,22,.94,0.,false,false,false)


func elevation(q:Vector2)->float:
	if kind==0 and q.x>=48 and q.x<=668 and q.y>=264 and q.y<=260.+deck_height*C/unit:
		return deck_height
	if kind==3 and q.x>743 and q.x<860 and q.y>=944 and q.y<967: return .94
	for i in ramps.size():
		var r=ramps[i]
		if absf(q.x-r.x)<=r.y*.5 and q.y>=r.w-.02 and q.y<=r.z:
			return rises[i]*clampf((r.z-q.y)/(r.z-r.w),0.,1.)
	return 0.

func allowed(p:Vector2,old:float)->bool:
	var q=plan(p)
	var h=elevation(q)
	if absf(h-old)>.31: return false
	for b in blocks:
		if b.high<=h+.31 or b.low>=h+2.92: continue
		var d:Vector2=(footprint_delta(p)-b.center).abs()
		var pad:=.27
		if b.circle:
			if d.length()<b.half.x+pad: return false
		elif d.x<b.half.x+pad and d.y<b.half.y+pad:
			return false
	return true

func slide(start:Vector2,end:Vector2)->Vector2:
	if start.distance_squared_to(anchor)>1100. or start==end: return end
	var p=start
	var count=maxi(1,ceili(start.distance_to(end)/.094))
	var stride=(end-start)/count
	for n in count:
		var h=elevation(plan(p))
		if allowed(p+Vector2(stride.x,0),h): p.x+=stride.x
		if allowed(p+Vector2(0,stride.y),h): p.y+=stride.y
	return p

func behind_front(p:Vector2)->bool:
	var q=plan(p)
	if kind==1 and q.x<710. and q.y>785.: return false
	return q.y<origin.y-1.5*S/unit

func track(hero,p:Vector2,t:float,wind:float,dt:=.016):
	var h=elevation(plan(p))
	var entering=false
	if room:
		var at=room.local_point(p)
		entering=room.inside or room.on_steps(at)
		if entering:
			h=room.height(at)
			hero.position.y=position.y+h
		room.animate(hero,p,dt)
	if not entering: hero.position.y+=h
	var q=origin+(p-anchor)*Vector2(1.,S)/unit
	q.y-=(hero.position.y-position.y)*C/unit
	var pixel=q-Vector2(art_region.position)-Vector2(0.,1.47*hero.SIZE_FACTOR*C/unit)
	var blocked=hero.visible and not entering and h<=0. and behind_front(p) and cover.intersects(pixel,Vector2.ONE*unit)
	cover.update(ink,blocked,dt)
	ink.set_shader_parameter("actor",Vector3(q.x,q.y,float(hero.visible)))
	ink.set_shader_parameter("floor_height",h)
	ink.set_shader_parameter("clock",t)
	ink.set_shader_parameter("breeze",wind)


