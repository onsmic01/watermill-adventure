extends Node3D
const HEIGHT=.78
var rim=PackedVector2Array()
var steps=[]
var mat=ShaderMaterial.new()
var st=SurfaceTool.new()
func _init():
	name="Limestone"
	var half=[Vector2(0,-25.45),Vector2(12.4,-25.45),Vector2(14.2,-24.85),Vector2(15.55,-23.5),Vector2(16.1,-21.85),Vector2(16.1,-19.15)]
	for i in range(-4,9):
		var a=i*PI/16.
		half.append(Vector2(12.05+6.08*cos(a),-15.04+6.08*sin(a)))
	half.append_array([Vector2(10.6,-9.03),Vector2(8.8,-9.48),Vector2(5.94,-9.48),Vector2(5.16,-9.21),Vector2(4.54,-8.23),Vector2(3.82,-7.54),Vector2(0,-7.54)])
	for v in half: rim.append(v)
	for i in range(half.size()-2,0,-1): rim.append(Vector2(-half[i].x,half[i].y))
	for j in range(3):
		var poly=PackedVector2Array()
		var w=3.5+.31*j
		var z=-7.05+j*.55
		poly.append_array([Vector2(-w,-7.66),Vector2(w,-7.66),Vector2(w,z-.15),Vector2(w-.24,z),Vector2(.0,z+.13),Vector2(-w+.24,z),Vector2(-w,z-.15)])
		steps.append(poly)
func at(p:Vector2):
	if Geometry2D.is_point_in_polygon(p,rim): return HEIGHT
	for i in 3:
		if Geometry2D.is_point_in_polygon(p,steps[i]): return HEIGHT-.195*(i+1)
	return 0.
func put(p:Vector2,y:float,uv:Vector2,t:float):
	st.set_uv(uv)
	st.set_uv2(Vector2(t,0))
	st.add_vertex(Vector3(p.x,y,p.y))
func slab(poly:PackedVector2Array,y:float,step:bool):
	var ix=Geometry2D.triangulate_polygon(poly)
	assert(ix.size()>0)
	for i in ix: put(poly[i],y,poly[i],0. if not step else 4.)
	var inner=Geometry2D.offset_polygon(poly,-.56,Geometry2D.JOIN_MITER) if not step else []
	var u=0.
	for j in poly.size():
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		var l=a.distance_to(b)
		var last=u+l
		if step and j==steps[0].size()-1: continue
		for v in [[a,y,u],[b,y,last],[a,-.36,u],[a,-.36,u],[b,y,last],[b,-.36,last]]:
			put(v[0],v[1],Vector2(v[2],y-v[1]),1.)
		u=last
	if step: return
	var edge=inner[0]
	var d=0.
	for j in poly.size():
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		var ai=nearest(a,edge)
		var bi=nearest(b,edge)
		var end=d+a.distance_to(b)
		for v in [[a,d,0],[b,end,0],[ai,d,1],[ai,d,1],[b,end,0],[bi,end,1]]:
			put(v[0],y+.022,Vector2(v[1],v[2]),2.)
		d=end
func nearest(p:Vector2,edge):
	var a=edge[0]
	for v in edge:
		if p.distance_squared_to(v)<p.distance_squared_to(a): a=v
	return a
func _ready():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	slab(rim,HEIGHT,false)
	for i in 3: slab(steps[i],HEIGHT-.195*(i+1),true)
	st.generate_normals()
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	mat.shader=preload("res://stone.gdshader")
	mat.set_shader_parameter("clouds",preload("res://wind.png"))
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(m)

