extends "res://guild.gd"
# Independent windmill study. No placements or height edits are saved to a workshop plan.
const SITE=Vector2(706,-48)
const MILL_UNIT=1.00
const WIDTH=1254./34.
static func enabled()->bool: return "--wind-hall" in OS.get_cmdline_user_args()
static func site_point(q:Vector2)->Vector2: return SITE+q.rotated(ANGLE)*MILL_UNIT
static func local_point(p:Vector2)->Vector2: return (p-SITE).rotated(-ANGLE)/MILL_UNIT

static func prepare(img:Image,offset:Vector2,cell:float):
	var origin:=Vector2i((SITE+offset)/cell)
	var height:=img.get_pixelv(origin).r
	var r:=ceili(59./cell)
	for j in range(-r,r+1):
		for i in range(-r,r+1):
			var q:=Vector2(i,j).rotated(-ANGLE)*cell
			var weight:=1.-smoothstep(0.,15.,(q.abs()-Vector2(36.,26.)).max(Vector2.ZERO).length())
			if weight<=0.: continue
			var at:=origin+Vector2i(i,j)
			var c:=img.get_pixelv(at)
			c.r=lerpf(c.r,height,weight)
			img.set_pixelv(at,c)

var rotation_phase:=0.
var speed:=0.
var elapsed:=0.
var outside_bodies:Array[StaticBody3D]=[]
var room_bodies:Array[StaticBody3D]=[]
var collision_inside:=false
const MAIN=Vector2(0,10)
const SIDE=Vector2(-17,6.5)
const ROOM_SCALE=Vector2(34./.81,34.*.66913/.72)
# Floor contact points in the cutaway painting. Leave clearance at bins and millstones.
const RIM=[Vector2(92,624),Vector2(226,540),Vector2(418,495),Vector2(558,460),
	Vector2(975,470),Vector2(1240,504),Vector2(1410,560),Vector2(1440,670),
	Vector2(1320,757),Vector2(1120,855),Vector2(906,911),Vector2(840,913),
	Vector2(830,958),Vector2(699,958),Vector2(690,913),Vector2(460,867),
	Vector2(250,790),Vector2(174,738),Vector2(110,733)]

func texture_asset(file:String)->Texture2D:
	var art:=Image.load_from_file(ProjectSettings.globalize_path("res://guild_art/wind_hall/"+file+".png"))
	art.fix_alpha_edges()
	art.generate_mipmaps()
	return ImageTexture.create_from_image(art)

func build(land):
	position=land.point(SITE)
	rotation.y=-ANGLE
	ink.shader=preload("res://wind_hall.gdshader")
	building_unit=MILL_UNIT
	bind_daylight()
	for i in 2: land.mats[i].set_shader_parameter("mill_unit",MILL_UNIT)
	var facade=texture_asset("meadow/tower")
	ink.set_shader_parameter("painting",facade)
	cover.bind(facade.get_image())
	ink.set_shader_parameter("room",texture_asset("meadow/room"))
	var panel:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*WIDTH*MILL_UNIT
	quad.material=ink
	panel.mesh=quad
	panel.basis=Basis(Vector3.UP,ANGLE)*Basis(Vector3.RIGHT,deg_to_rad(-42.))
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.extra_cull_margin=26.
	add_child(panel)
	# Reuse the guild's separate hidden static bodies and shadow-only boxes.
	for b in [[-3.,-5.,21.,23.,9.],[-16.,-3.,8.,15.,6.4],[9.,-6.,5.,13.,5.7],
			[11.,-3.,4.,4.,10.],[-17.,5.,5.,3.,6.],[-12.,7.,6.,6.,6.],[-7.,8.,5.,6.,6.],[0.,8.2,9.2,3.6,9.],[6.,4.,4.,5.,6.]]:
		if b[0]==0. or b[0]==-17.:
			var span:float=b[2]*.5-1.42
			for side in [-1.,1.]:
				obstacle(b[0]+side*(1.42+span*.5),b[1],span,b[3],b[4])
		else:
			obstacle(b[0],b[1],b[2],b[3],b[4])
		shadow(b[0],b[4]*.5,b[1],b[2],b[4],b[3])
	# Concentric roof, tower and cap cast separate rounded silhouettes.
	for ring in [[12.,7.,8.,15.],[4.,3.,15.,25.],[3.,.1,25.,30.]]:
		var shell:=CylinderMesh.new()
		shell.bottom_radius=ring[0]*MILL_UNIT
		shell.top_radius=ring[1]*MILL_UNIT
		shell.height=(ring[3]-ring[2])*MILL_UNIT
		var proxy:=MeshInstance3D.new()
		proxy.mesh=shell
		proxy.position=Vector3(-4.,(ring[2]+ring[3])*.5,-2.)*MILL_UNIT
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(proxy)
		shadows.append(proxy)
	for child in get_children():
		if child is StaticBody3D: outside_bodies.append(child)
	# The same floor contour drives the walk solver and hidden physics walls.
	for i in RIM.size():
		if i==13 or i==18: continue
		var a:=floor_point(RIM[i-1])
		var b:=floor_point(RIM[i])
		var wall:=StaticBody3D.new()
		var collider:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(a.distance_to(b),3.,.12)*MILL_UNIT
		collider.shape=shape
		wall.add_child(collider)
		wall.position=Vector3((a.x+b.x)*.5,3.5,(a.y+b.y)*.5)*MILL_UNIT
		wall.rotation.y=-(b-a).angle()
		wall.collision_layer=0
		room_bodies.append(wall)
		add_child(wall)
	for i in 2: land.mats[i].set_shader_parameter("mill_site",SITE)

func floor_pixel(q:Vector2)->Vector2:
	return Vector2(768,975)+(q-MAIN).rotated(ANGLE)*ROOM_SCALE

func floor_point(pixel:Vector2)->Vector2:
	return MAIN+((pixel-Vector2(768,975))/ROOM_SCALE).rotated(-ANGLE)

func slide(p:Vector2)->Vector2:
	if p.distance_squared_to(SITE)>1800.:
		inside=false
		return p
	var q:=local_point(p)
	for gate:Vector2 in [MAIN,SIDE]:
		var delta:=q-gate
		if absf(delta.x)<1.1 and absf(delta.y)<1.05:
			if delta.y<-.04: inside=true
			if delta.y>.04: inside=false
			return p
	if inside:
		var pixel:=floor_pixel(q)
		var rim:=PackedVector2Array(RIM)
		if Geometry2D.is_point_in_polygon(pixel,rim): return p
		var best:=Vector2.INF
		for i in rim.size():
			var near:=Geometry2D.get_closest_point_to_segment(pixel,rim[i-1],rim[i])
			if pixel.distance_squared_to(near)<pixel.distance_squared_to(best): best=near
		return site_point(floor_point(best))
	for box in blocks:
		if not box.has_point(q): continue
		var v:=q-box.get_center()
		var gap:=box.size*.5-v.abs()
		if gap.x<gap.y: q.x=box.end.x if v.x>0 else box.position.x
		else: q.y=box.end.y if v.y>0 else box.position.y
	return site_point(q)

func track(hero,p:Vector2,dt:float,wind:float,force:float):
	var q:=local_point(p)
	if inside:
		hero.position.y+=MILL_UNIT*2.
	elif absf(q.x)<4.35 and q.y>9.8 and q.y<13.65:
		hero.position.y+=MILL_UNIT*2.*clampf((13.65-q.y)/3.65,0.,1.)
	elif absf(q.x+17.)<1.95 and q.y>6.4 and q.y<10.5:
		hero.position.y+=MILL_UNIT*2.*clampf((10.5-q.y)/4.,0.,1.)
	if collision_inside!=inside:
		collision_inside=inside
		for body in outside_bodies: body.collision_layer=int(not inside)
		for body in room_bodies: body.collision_layer=int(inside)
	reveal=move_toward(reveal,float(inside),dt*2.65)
	elapsed+=dt
	speed=move_toward(speed,.235*force*(1.+.12*sin(wind*.83)),dt*.14)
	rotation_phase=fposmod(rotation_phase+dt*speed,TAU)
	ink.set_shader_parameter("clock",wind)
	ink.set_shader_parameter("motion",Vector4(rotation_phase,wind,force,elapsed))
	ink.set_shader_parameter("reveal",reveal)
	ink.set_shader_parameter("visitor",hero.position+Vector3.UP*1.47)
	var diff=hero.position+Vector3.UP*1.47-position
	var down=diff.z*.669131-diff.y*.743145
	var px=Vector2(704.,1100.)+(Vector2(diff.x,down)/MILL_UNIT+Vector2(2.28,-5.03))*34.
	var tile=px*Vector2(1.012,1.021)+Vector2(1.,-.16*maxf(0.,px.y-1100.))
	var hit=cover.intersects(tile,Vector2.ONE*MILL_UNIT/34.)
	var wing=(px-Vector2(624.,375.))/Vector2(1.,.845)
	var angle=snappedf(wing.angle()-rotation_phase,TAU/6.)+rotation_phase
	var blade=wing.rotated(-angle)
	var reach=34.*cover.RADIUS/MILL_UNIT
	hit=hit or (blade.x>0. and blade.x<430.+reach and absf(blade.y)<reach+24.)
	cover.update(ink,hero.visible and not inside and q.y<6. and hit,dt)
	for proxy in shadows: proxy.visible=reveal<.5
