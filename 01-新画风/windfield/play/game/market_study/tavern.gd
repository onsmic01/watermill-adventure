extends "res://market_study/shop.gd"
# Art-space basis at the stair foot. Increasing b is true northeast in XZ.
const TOE=Vector2(862,1036)
const RUN=250.
const LIFT=344.
const PITCH=.397
var barriers:Array=[]
func door_spec(_i:int): return [744,993,165,862]
func lamp_spec(_i:int): return Vector4(694,770,816,823)
func region_for(_i:int): return Rect2i(0,0,1448,1086)
func texture_for(i:int)->Texture2D:
	if not textures.has(i):
		var im=Image.load_from_file(ProjectSettings.globalize_path("res://market_study/tavern_sw.png"))
		im.fix_alpha_edges()
		im.generate_mipmaps()
		textures[i]=ImageTexture.create_from_image(im)
	return textures[i]

func projected(a:float,b:float)->Vector2:
	return TOE+Vector2(a+b,PITCH*a-S*b)

func local_floor(q:Vector2)->Vector2:
	var delta=q-TOE
	var a=(delta.y+S*delta.x)/(PITCH+S)
	return Vector2(a,delta.x-a)

# Extrude the same footprint for the physics body and shadow-only hull.
func volume(a:float,b:float,w:float,d:float,base:float,h:float,block:=true):
	var shape=ConvexPolygonShape3D.new()
	var points=PackedVector3Array()
	for x in [a,a+w]:
		for z in [b,b+d]:
			var q=world(projected(x,z))-anchor
			for y in [base,base+h]: points.append(Vector3(q.x,y,q.y))
	shape.points=points
	var hit=CollisionShape3D.new()
	hit.shape=shape
	var body=StaticBody3D.new()
	if block and base==0.: body.set_meta("wall",true)
	body.add_child(hit)
	shell.add_child(body)
	var proxy=MeshInstance3D.new()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_INDEX]=PackedInt32Array([0,2,6,0,6,4,1,5,7,1,7,3,
		0,1,3,0,3,2,4,6,7,4,7,5,0,4,5,0,5,1,2,3,7,2,7,6])
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	proxy.mesh=mesh
	var matte=StandardMaterial3D.new()
	matte.cull_mode=BaseMaterial3D.CULL_DISABLED
	proxy.material_override=matte
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shell.add_child(proxy)
	if block: barriers.append([Rect2(a,b,w,d).grow(9.),base,base+h])

func tavern():
	ink.set_shader_parameter("southwest",true)
	arrival=world(projected(0,-65))
	yard=Vector4(716,798,576,235)
	deck_height=LIFT*unit/C
	barriers.clear()
	volume(-753,42,697,312,0,deck_height)
	volume(-56,RUN,118,354-RUN,0,deck_height)
	for j in 17:
		var h=deck_height*(j+1)/17.
		var z=RUN*j/17.
		volume(-46,z,92,RUN/17.,0,h,false)
		for edge in [-66,46]: volume(edge,z,20,RUN/17.,0,h+.84)
	volume(-280,6,94,37,0,1.58)
	for edge in [[-747,43,685,12],[-753,42,16,312],[-752,339,814,15],[46,250,16,104]]:
		volume(edge[0],edge[1],edge[2],edge[3],deck_height,1.)
	for table in [Vector2(-598,104),Vector2(-605,273),Vector2(-317,300)]:
		volume(table.x-49,table.y-33,98,66,deck_height,1.04)
	for x in [-738,-490,-218,36]: volume(x,327,16,18,deck_height,2.6)
	volume(-739,311,797,44,deck_height+2.57,.21)
	outline.install(self)

func elevation(q:Vector2)->float:
	var uv=local_floor(q)
	if room and (room.inside or room.on_steps(room.local_point(world(q)))):
		return room.height(room.local_point(world(q)))
	if uv.x>=-753 and uv.x<=62 and uv.y<=354:
		if uv.y>=RUN or (uv.x<=-56 and uv.y>=42): return deck_height
		if absf(uv.x)<46 and uv.y>=0: return deck_height*uv.y/RUN
	return 0.

func allowed(p:Vector2,old:float)->bool:
	if room and old<deck_height-.32 and room.on_steps(room.local_point(p)):
		return absf(room.height(room.local_point(p))-old)<.32
	var q=plan(p)
	var uv=local_floor(q)
	var h=elevation(q)
	if absf(h-old)>.32: return false
	if h<deck_height-.32: return not outline.contains(p-anchor)
	for b in barriers:
		if b[2]<=h+.34 or b[1]>=h+2.91: continue
		if b[0].has_point(uv): return false
	return true

func behind_front(p:Vector2)->bool:
	var uv=local_floor(plan(p))
	return uv.y>42.
