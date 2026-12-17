extends Node3D
const ANGLE=42.
const Plots=preload("res://plots.gd")
const River=preload("res://river.gd")
var current:=0.
var last_step:=Vector2(100.,100.)
var rings:=PackedVector4Array()
var grass_tiles:Array[MeshInstance3D]=[]
var water:ShaderMaterial
var mats:Array=[]
var rng:=RandomNumberGenerator.new()
var tall:=true
var gust:=1.
var trail:=PackedVector2Array()
var elapsed:=0.
const GRID=384
const CELL=96.0/GRID

# Two crossing points soften the banks where the road climbs.
static func y_at(p:Vector2)->float:
	return Plots.grade(p,base_height(p))

static func base_height(p:Vector2)->float:
	return River.carve(p.x,upland(p),River.section(p.y))

static func upland(p:Vector2)->float:
	var x:=p.x
	var z:=p.y
	var south:=8.0+3.1*sin(.18*x+1.6)+1.3*sin(.43*x+2.9)+.13*x+.35*sin(.91*x)
	var north:=-10.0+2.6*sin(.19*x-1.5)+1.0*sin(.51*x)-.12*x+.29*cos(.88*x)
	var apron:=2.3+4.7*exp(-pow((x-21.)/8.,2))+6.2*exp(-pow((x+7.5)/6.,2))
	var pass_width:=2.5+5.*exp(-pow((x+14.)/6.,2))+6.8*exp(-pow((x-10.5)/6.5,2))
	var h:=4.6*smoothstep(-apron,apron,south-z)
	h+=5.2*smoothstep(-pass_width,pass_width,north-z)
	h+=3.2*exp(-pow((x+18.)/9.,2)-pow((z+17.)/8.,2))
	h+=2.6*exp(-pow((x-19.)/8.,2)-pow((z-1.)/7.,2))
	h+=1.9*exp(-pow((x-8.)/9.,2)-pow((z-19.)/6.,2))
	return h+.34*sin(x*.22)*cos(z*.19)+.14*sin(.38*z+.14*x)

static func point(p:Vector2)->Vector3:
	return Vector3(p.x,y_at(p),p.y)

# Bake the mesh heights and gradients together so blades follow the same surface.
func relief_map()->ImageTexture:
	var img:=Image.create(GRID+1,GRID+1,false,Image.FORMAT_RGBAF)
	for j in GRID+1:
		for i in GRID+1:
			var p:=Vector2(i,j)*CELL-Vector2(48,48)
			img.set_pixel(i,j,Color(base_height(p),0,0))
	for j in GRID+1:
		var s:=River.section(j*CELL-48.)
		for i in GRID+1:
			var dx:=(img.get_pixel(mini(i+1,GRID),j).r-img.get_pixel(maxi(i-1,0),j).r)/(2.*CELL)
			var dz:=(img.get_pixel(i,mini(j+1,GRID)).r-img.get_pixel(i,maxi(j-1,0)).r)/(2.*CELL)
			img.set_pixel(i,j,Color(img.get_pixel(i,j).r,dx,dz,absf(i*CELL-48.-s.x)-s.y))
	return ImageTexture.create_from_image(img)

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
	mats.append(m)
	return m

func _ready():
	rng.seed=651
	var floor_mat:=material(preload("res://ground.gdshader"))
	floor_mat.set_shader_parameter("gravel",preload("res://gravel.png"))
	floor_mat.set_shader_parameter("paving",preload("res://paving.png"))
	var blades:=material(preload("res://grass.gdshader"))
	water=material(preload("res://river.gdshader"))
	water.set_shader_parameter("gravel",preload("res://gravel.png"))
	for surface in [floor_mat,water]:
		surface.set_shader_parameter("grain",preload("res://grain.png"))
	install(River.surface(),water)
	var relief:=relief_map()
	for mat in mats: mat.set_shader_parameter("relief",relief)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(96,96)
	plane.subdivide_width=GRID-1
	plane.subdivide_depth=GRID-1
	var arrays:=plane.get_mesh_arrays()
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i].y=base_height(Vector2(verts[i].x,verts[i].z))
	arrays[Mesh.ARRAY_VERTEX]=verts
	var soil:=ArrayMesh.new()
	soil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	install(soil,floor_mat)

	var tiles: Array[ArrayMesh]=[]
	for i in 3: tiles.append(make_grass())
	for x in range(-6,6):
		for z in range(-6,6):
			var tile:=install(tiles[rng.randi_range(0,2)],blades)
			grass_tiles.append(tile)
			tile.position=Vector3(x*8,0,z*8)
			tile.custom_aabb=AABB(Vector3(-2,-1,-2),Vector3(12,18,12))
	var blooms:=install(preload("res://wildflowers.gd").new().build(),blades)
	blooms.custom_aabb=AABB(Vector3(-36,-2,-34),Vector3(72,20,68))
	grass_tiles.append(blooms)
	rings.resize(4)
	rings.fill(Vector4(0,0,-10,0))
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

# Water rings start where a foot lands and drift downstream after it lifts.
func step_ripples(p:Vector2):
	if River.immersion(p)<.015:
		last_step=Vector2(100.,100.)
	elif last_step.distance_to(p)>.67:
		var direction:=p-last_step
		var splash:=p
		if direction.length()<1.:
			splash+=direction.normalized().orthogonal()*.13*signf(rings[0].w)
		for i in range(3,0,-1): rings[i]=rings[i-1]
		rings[0]=Vector4(splash.x,splash.y,current,-1. if rings[1].w>=0. else 1.)
		last_step=p
	water.set_shader_parameter("rings",rings)

func update(p:Vector2,dt:float,time:float):
	current+=dt
	step_ripples(p)
	water.set_shader_parameter("current",current)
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
