extends MeshInstance3D

# One skinned body per outfit. The head and Skeleton3D stay on the actor.
# Both grip variants include the whole silhouette, including the hand morphs.
var relaxed:ArrayMesh
var straight:ArrayMesh

func assemble(body_mesh:ArrayMesh,hand_mesh:ArrayMesh)->ArrayMesh:
	var result:=ArrayMesh.new()
	result.blend_shape_mode=hand_mesh.blend_shape_mode
	var fixed_shapes:=[]
	for i in hand_mesh.get_blend_shape_count():
		result.add_blend_shape(hand_mesh.get_blend_shape_name(i))
	for surface in body_mesh.get_surface_count():
		var data:=body_mesh.surface_get_arrays(surface)
		var unmoved:=[]
		unmoved.resize(Mesh.ARRAY_MAX)
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
			if data[channel]==null:continue
			unmoved[channel]=data[channel].duplicate()
			if result.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE:
				unmoved[channel].fill(0. if channel==Mesh.ARRAY_TANGENT else Vector3.ZERO)
		fixed_shapes.clear()
		for i in result.get_blend_shape_count():fixed_shapes.append(unmoved)
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,fixed_shapes)
	# Compact the original hand cut. The source index buffer skips the old
	# shirt, but its unused vertices would otherwise inflate both body meshes.
	var source:=hand_mesh.surface_get_arrays(0)
	var shapes:=hand_mesh.surface_get_blend_shape_arrays(0)
	var used:={}
	var indices:=PackedInt32Array()
	for vertex in source[Mesh.ARRAY_INDEX]:
		if not used.has(vertex):used[vertex]=used.size()
		indices.append(used[vertex])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_INDEX]=indices
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		data[channel]=compact(source[channel],used,source[Mesh.ARRAY_VERTEX].size())
	var skin_uv:=PackedVector2Array()
	skin_uv.resize(used.size())
	data[Mesh.ARRAY_TEX_UV]=skin_uv
	data[Mesh.ARRAY_TEX_UV2]=skin_uv
	for shape in shapes:
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			shape[channel]=compact(shape[channel],used,source[Mesh.ARRAY_VERTEX].size())
		shape[Mesh.ARRAY_TANGENT]=null
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,shapes)
	return result

func compact(values,used:Dictionary,count:int):
	var width:int=values.size()/count
	var out=values.slice(0,0)
	out.resize(used.size()*width)
	for vertex in used:
		for j in width:out[used[vertex]*width+j]=values[vertex*width+j]
	return out

func setup(actor,body_mesh:ArrayMesh,material:ShaderMaterial):
	var original:MeshInstance3D=actor.original_hands
	skin=original.skin
	skeleton=original.skeleton
	transform=original.transform
	layers=original.layers
	var cuts:Array=actor.base_wear.cache[actor.index==1]
	relaxed=assemble(body_mesh,cuts[1])
	straight=assemble(body_mesh,cuts[3])
	mesh=relaxed
	material_override=material
	original.get_parent().add_child(self)
	actor.fabrics.append(material)
	actor.surfaces.append(material)
