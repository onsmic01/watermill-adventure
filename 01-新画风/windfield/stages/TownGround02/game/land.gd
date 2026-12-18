extends Node3D
const ANGLE=42.
var mats:Array=[]
var rng:=RandomNumberGenerator.new()
var tall:=true
var gust:=1.
var trail:=PackedVector2Array()
var elapsed:=0.
static var coverage:Image
static func amount(p:Vector2)->float:
	if coverage==null:
		coverage=preload("res://coverage.png").get_image()
		if coverage.is_compressed(): coverage.decompress()
	var uv=(p/Vector2(120,96)+Vector2(.5,.5))*Vector2(coverage.get_size())-Vector2(.5,.5)
	var i=Vector2i(uv.floor())
	if i.x<0 or i.y<0 or i.x>=coverage.get_width()-1 or i.y>=coverage.get_height()-1: return 0.
	return lerpf(lerpf(coverage.get_pixel(i.x,i.y).g,coverage.get_pixel(i.x+1,i.y).g,uv.x-i.x),lerpf(coverage.get_pixel(i.x,i.y+1).g,coverage.get_pixel(i.x+1,i.y+1).g,uv.x-i.x),uv.y-i.y)
static func y_at(p:Vector2)->float:
	var t=amount(p)
	return lerpf(.49*sin(p.x*.22)*cos(p.y*.19)+.20*sin(.38*p.y+.14*p.x),.57,t)
static func point(p:Vector2)->Vector3:
	return Vector3(p.x,y_at(p),p.y)
static func road(x:float)->float:
	return -6.+2.4*sin(x*.24)+1.4*sin(x*.11+.4)

func install(mesh:Mesh,mat:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func material(sh:Shader)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=sh
	m.set_shader_parameter("meadow",preload("res://ground.png"))
	m.set_shader_parameter("clouds",preload("res://wind.png"))
	m.set_shader_parameter("coverage",preload("res://coverage.png"))
	m.set_shader_parameter("paving",preload("res://paving.png"))
	mats.append(m)
	return m

func _ready():
	rng.seed=651
	var floor_mat:=material(preload("res://ground.gdshader"))
	var blades:=material(preload("res://grass.gdshader"))
	var plane:=PlaneMesh.new()
	plane.size=Vector2(160,144)
	plane.subdivide_width=639
	plane.subdivide_depth=575
	var arrays:=plane.get_mesh_arrays()
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i].y=y_at(Vector2(verts[i].x,verts[i].z))
	arrays[Mesh.ARRAY_VERTEX]=verts
	var soil:=ArrayMesh.new()
	soil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	install(soil,floor_mat)

	var tiles: Array[ArrayMesh]=[]
	for i in 3: tiles.append(make_grass())
	for x in range(-10,10):
		for z in range(-9,9):
			if Vector2(absf(x*8.+4.)+4.,absf(z*8.+4.)+4.).length()<33.: continue
			var tile:=install(tiles[rng.randi_range(0,2)],blades)
			tile.position=Vector3(x*8,0,z*8)
			tile.extra_cull_margin=2.4
	trail.resize(8)
	trail.fill(Vector2.ZERO)

# A strip has a fixed root, a flexible middle and a pointed tip.
func make_grass()->ArrayMesh:
	var verts:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for i in 8200:
		var c:=Vector3(rng.randf()*8.,rng.randf_range(.24,.57),rng.randf()*8.)
		var w:=rng.randf_range(.03,.058)
		var color:=Color(rng.randf(),rng.randf(),rng.randf())
		var k:=verts.size()
		for j in 5:
			verts.append(c)
			colors.append(color)
		uv.append_array([Vector2(-w,0),Vector2(w,0),Vector2(-w*.64,.55),Vector2(w*.64,.55),Vector2(0,1)])
		indices.append_array([k,k+1,k+2,k+1,k+3,k+2,k+2,k+3,k+4])
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

func update(p:Vector2,dt:float,time:float):
	elapsed+=dt
	if elapsed>=.078:
		elapsed-=.078
		for i in range(7,0,-1): trail[i]=trail[i-1]
	trail[0]=p
	for mat in mats:
		mat.set_shader_parameter("clock",time)
		mat.set_shader_parameter("feet",p)
	mats[1].set_shader_parameter("trail",trail)
	mats[1].set_shader_parameter("wind",gust)


	mats[1].set_shader_parameter("high_grass",tall)




