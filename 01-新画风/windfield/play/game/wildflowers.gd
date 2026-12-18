extends RefCounted

# Each entry is a whole patch. Keep the intervening grass empty.
const PATCHES=[
	[Vector2(-3.6,12.5),Vector2(-2.9,12.14)],
	[Vector2(-13.4,-2.8)],
	[Vector2(11.3,1.8)],
	[Vector2(-5.8,-16.4),Vector2(-5.37,-15.92)],
	[Vector2(8.4,-27.6)],
	[Vector2(23.3,-14.3)],
	[Vector2(29.6,5.8),Vector2(30.2,5.55)],
	[Vector2(24.2,25.2)],
	[Vector2(5.8,26.6)],
	[Vector2(-25.6,26.3),Vector2(-26.3,26.1)],
	[Vector2(-31.4,6.2)],
	[Vector2(-29.5,-16.5)]
]
var roots:=PackedVector3Array()
var stems:=PackedVector2Array()
var offsets:=PackedVector2Array()
var colors:=PackedColorArray()
var triangles:=PackedInt32Array()
var root:Vector3
var seed_color:Color

# Every vertex uses the same grass root, so stem and petals bend as one.
func add_vertex(offset:Vector2,t:float,paint:float):
	roots.append(root)
	stems.append(Vector2(0,t))
	offsets.append(offset)
	colors.append(Color(seed_color.r,seed_color.g,seed_color.b,paint))

func blossom(radius:float,phase:float):
	var k:=roots.size()
	for t in [0.,.55,1.]:
		add_vertex(Vector2(-.014,0),t,.85)
		add_vertex(Vector2(.014,0),t,.85)
	for i in [k,k+2]:
		triangles.append_array([i,i+1,i+2,i+1,i+3,i+2])
	for petal in 5:
		var axis:=Vector2.from_angle(phase+petal*TAU/5.)
		k=roots.size()
		add_vertex(axis*radius*.18,1.,.51)
		for j in 7:
			var angle:float=lerpf(-2.05,2.05,j/6.)
			var point:=axis*(.59+.45*cos(angle))+axis.orthogonal()*.36*sin(angle)
			add_vertex(point*radius,1.,.64+.09*cos(angle))
			if j>0: triangles.append_array([k,k+j,k+j+1])
	k=roots.size()
	add_vertex(Vector2.ZERO,1.,.15)
	for j in 9:
		add_vertex(Vector2.from_angle(j*TAU/8.)*radius*.28,1.,.15)
		if j>0: triangles.append_array([k,k+j,k+j+1])

func build(patches:Array)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=734
	for patch in patches:
		for p in patch:
			root=Vector3(p.x,rng.randf_range(.69,.8),p.y)
			seed_color=Color(rng.randf(),rng.randf_range(.14,.46),rng.randf())
			blossom(rng.randf_range(.121,.158),rng.randf()*TAU)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=roots
	data[Mesh.ARRAY_TEX_UV]=stems
	data[Mesh.ARRAY_TEX_UV2]=offsets
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
