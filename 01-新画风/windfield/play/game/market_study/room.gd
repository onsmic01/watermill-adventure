extends Node3D
# All positions stay in town space. Door coordinates are metres from the
# threshold, positive z towards the street, x along the painted sill.
const DIR="res://market_study/rooms_aligned/"
# Centre of door bottom, centre of final riser in each source painting.
const FLIGHTS=[Vector4(761,943,736,1004),Vector4(951,845,1005,958),
	Vector4(640,1079,704,1185),Vector4(711,982,778,1075)]
# Top, lip, bottom (measured down the slope-corrected painting), half width.
const COURSES=[
	[Vector4(0,21,38,46),Vector4(38,55,71,46)],
	[Vector4(0,28,50,85),Vector4(50,69,91,87),Vector4(91,110,131,90)],
	[Vector4(0,29,50,80),Vector4(50,72,93,81),Vector4(93,111,126,82)],
	[Vector4(0,27,46,79),Vector4(46,63,82,79),Vector4(82,99,115,78)]]
const ARCH=[Vector2(39,158),Vector2(63,185),Vector2(65,172),Vector2(57,172)]
const SCALE=[.86,.76,.91,.90]
var axes:=Transform2D.IDENTITY
var inverse_axes:=Transform2D.IDENTITY
var threshold:Vector2
var toe:Vector2
var run:float
var rise:float
var pitch:float
var half_width:float
var scale_m:float
var kind:int
var inside:=false
var reveal:=0.
var opening:=0.
var blocks:Array[Rect2]=[]
var ink=ShaderMaterial.new()
var shell_ink:ShaderMaterial
var proxies=[]
var floor_y:float
var loaded:=false
var panel:=MeshInstance3D.new()
var body:=StaticBody3D.new()
var treads:Array[Vector4]=[] # start, end, top, drop to the next level

func local_point(p:Vector2)->Vector2:
	return inverse_axes*(p-threshold)

func world(x:float,z:float)->Vector2:
	return threshold+axes*Vector2(x,z)

func install(shop):
	kind=shop.kind
	var layout=JSON.parse_string(FileAccess.get_file_as_string(DIR+"fixtures.json"))[kind]
	var u=layout.axes[0]
	var v=layout.axes[1]
	axes=Transform2D(Vector2(u[0],u[1]),Vector2(v[0],v[1]),Vector2.ZERO)
	inverse_axes=axes.affine_inverse()
	pitch=shop.S*axes.x.y/axes.x.x
	var flight=FLIGHTS[kind]
	var foot=Vector2(flight.z,flight.w)
	toe=shop.anchor+(foot-shop.origin)*Vector2(shop.unit,shop.unit/shop.S)
	run=(flight.z-flight.x)*shop.unit/axes.y.x
	rise=((flight.w-flight.y)*shop.unit-run*axes.y.y*shop.S)/shop.C
	threshold=toe-axes.y*run
	half_width=COURSES[kind][0].w*shop.unit/axes.x.x
	scale_m=SCALE[kind]
	floor_y=shop.position.y+rise
	shell_ink=shop.ink
	shell_ink.set_shader_parameter("flight",flight)
	shell_ink.set_shader_parameter("pitch",pitch)
	shell_ink.set_shader_parameter("arch",ARCH[kind])
	shell_ink.set_shader_parameter("paving",preload("res://town.png"))
	var courses=PackedVector4Array(COURSES[kind])
	shell_ink.set_shader_parameter("course_count",courses.size())
	var offset=axes.y*Vector2(5.,5.*shop.S)+Vector2(0.,1.78*shop.C)
	shell_ink.set_shader_parameter("door_view",Vector3(.5+offset.x/layout.span,.5+offset.y/layout.span,shop.unit/(scale_m*layout.span)))
	for child in shop.shell.get_children():
		if child is MeshInstance3D and child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			proxies.append(child)
	body.name="DoorSteps"
	add_child(body)
	# Rectify the measured tread lengths to the exact projected flight.
	# The remainder of each course is the vertical face.
	var total=0.
	for c in courses: total+=c.y-c.x
	var z=0.
	var h=rise
	var pixels=(axes.y.y*shop.S-axes.y.x*pitch)/shop.unit
	for j in courses.size():
		var c=courses[j]
		var depth=run*(c.y-c.x)/total
		c.y=c.x+depth*pixels
		if j==courses.size()-1: c.z=run*pixels+rise*shop.C/shop.unit
		var drop=(c.z-c.y)*shop.unit/shop.C
		treads.append(Vector4(z,z+depth,h,drop))
		var w=c.w*shop.unit/axes.x.x
		add_box(body,shop,Rect2(-w,z,2.*w,depth),0.,h)
		z+=depth
		h-=drop
		courses[j]=c
	courses.resize(3)
	shell_ink.set_shader_parameter("courses",courses)
	var furniture=StaticBody3D.new()
	furniture.name="Furniture"
	add_child(furniture)
	for r in layout.blocks:
		var size=Vector2(r[2],r[3])*scale_m
		var rect=Rect2(Vector2(r[0],r[1]-5.)*scale_m-size*.5,size)
		blocks.append(rect.grow(.32))
		add_box(furniture,shop,rect,rise,1.23*scale_m)
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE*layout.span*scale_m
	panel.mesh=quad
	panel.rotation_degrees.x=-42.
	var centre=world(0.,-5.*scale_m)-shop.anchor
	panel.position=Vector3(centre.x,rise+1.78*scale_m,centre.y)
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader=preload("res://market_study/room.gdshader")
	preload("res://architecture.gd").bind(ink)
	ink.set_shader_parameter("unit",scale_m)
	ink.set_shader_parameter("room_span",layout.span)
	ink.set_shader_parameter("board_slope",pitch)
	ink.set_shader_parameter("clouds",preload("res://wind.png"))
	panel.material_override=ink
	panel.hide()
	add_child(panel)

func add_box(target,shop,rect:Rect2,y:float,h:float):
	var pts=PackedVector3Array()
	for x in [rect.position.x,rect.end.x]:
		for z in [rect.position.y,rect.end.y]:
			var at=world(x,z)-shop.anchor
			for level in [y,y+h]: pts.append(Vector3(at.x,level,at.y))
	var hit=CollisionShape3D.new()
	var shape=ConvexPolygonShape3D.new()
	shape.points=pts
	hit.shape=shape
	target.add_child(hit)

func load_art():
	if loaded: return
	for suffix in ["","_z"]:
		var img=Image.load_from_file(ProjectSettings.globalize_path(DIR+str(kind)+suffix+".png"))
		if suffix=="":
			img.fix_alpha_edges()
			img.generate_mipmaps()
		var tex=ImageTexture.create_from_image(img)
		ink.set_shader_parameter("art" if suffix=="" else "depth_map",tex)
		if suffix=="": shell_ink.set_shader_parameter("interior",tex)
	loaded=true

func on_steps(q:Vector2)->bool:
	return absf(q.x)<half_width-.19 and q.y>=-.001 and q.y<=run+.02

func height(q:Vector2)->float:
	if q.y<0.: return rise+.08*scale_m*smoothstep(0.,.45,-q.y)
	for tread in treads:
		if q.y<=tread.y:
			return tread.z-tread.w*smoothstep(lerpf(tread.x,tread.y,.50),tread.y,q.y)
	return 0.

func free_at(q:Vector2)->bool:
	if q.y>=0.: return absf(q.x)<.89*scale_m
	if absf(q.x)>7.44*scale_m or q.y< -9.28*scale_m: return false
	if q.y>-.48*scale_m and absf(q.x)>.89*scale_m: return false
	for rect in blocks:
		if rect.has_point(q): return false
	return true

func walk(start:Vector2,dest:Vector2)->Vector2:
	var q=local_point(start)
	var goal=local_point(dest)
	var n=maxi(1,ceili(start.distance_to(dest)/.075))
	var step=(goal-q)/n
	for j in n:
		var next=q+step
		if not inside and next.y>run:
			q=next
			continue
		if not inside and next.y>=0.:
			next.x=clampf(next.x,-half_width+.21,half_width-.21)
			if next.y<.08 and absf(next.x)>.89*scale_m: next.y=.08
			q=next
		else:
			if free_at(q+Vector2(step.x,0)): q.x+=step.x
			if free_at(q+Vector2(0,step.y)): q.y+=step.y
		inside=q.y<0.
	return threshold+axes*q

func animate(hero,p:Vector2,dt:float):
	var q=local_point(p)
	if not loaded and q.length_squared()<25.: load_art()
	var near_door=absf(q.x)<1.03 and q.y> -1.55 and q.y<run+1.1
	opening=move_toward(opening,float(near_door),dt*4.)
	reveal=move_toward(reveal,float(inside),dt*3.8)
	shell_ink.set_shader_parameter("opening",opening)
	shell_ink.set_shader_parameter("reveal",reveal)
	panel.visible=reveal>0.
	for proxy in proxies: proxy.visible=reveal<.5
	if panel.visible:
		load_art()
		ink.set_shader_parameter("reveal",reveal)
		ink.set_shader_parameter("visitor",hero.position)
