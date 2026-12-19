extends RefCounted

# The channel and water sheet share one profile, sampled from north to south.
# x = centre, y = half-width, z = water level, w = depth at the thalweg.
static func section(z:float)->Vector4:
	var x:=-20.+4.3*sin(.21*z-1.)+2.1*sin(.111*z+.5)+.52*sin(.57*z+.7)
	x+=20.*smoothstep(12.,39.,z)
	x+=smoothstep(36.,66.,absf(z))*10.*sin(z*.094)
	var width:=2.38+.33*sin(.58*z)+.21*cos(1.22*z)+.1*sin(3.16*z)
	width+=1.6*exp(-pow((z-8.)/3.7,2))+2.65*exp(-pow((z-26.)/5.,2))
	width+=1.2*exp(-pow((z+14.)/4.,2))+.7*smoothstep(28.,32.,z)
	width+=2.6*exp(-pow((z+51.)/7.,2))+1.7*exp(-pow((z-57.)/6.,2))
	var level:=9.29-.019*(z+21.)-5.05*smoothstep(-13.,-6.,z)-4.12*smoothstep(1.,7.,z)
	var ford:=minf(absf(z-17.),minf(absf(z+2.),absf(z+23.)))
	var depth:=lerpf(.11,.58,smoothstep(.8,3.8,ford))
	return Vector4(x,width,level,depth)

static func carve(x:float,original:float,profile:Vector4)->float:
	var bank:=absf(x-profile.x)-profile.y
	if bank>=4.8: return original
	if bank<0.:
		return profile.z-profile.w*smoothstep(0.,minf(2.5,profile.y),-bank)
	var lip:=profile.z+.39*smoothstep(0.,1.45,bank)+.08*bank
	return lerpf(lip,original,smoothstep(.95,4.8,bank))

static func immersion(p:Vector2)->float:
	var s:=section(p.y)
	return maxf(0.,s.z-carve(p.x,s.z,s)) if absf(p.x-s.x)<s.y else 0.

static func surface()->ArrayMesh:
	var vertices:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	# Match the off-map strip of land and its clamped relief texture.
	for i in range(-1,2305):
		var z:=maxi(i,0)*.125-192.
		var s:=section(z)
		if i<0: z=-232.
		var k:=vertices.size()
		for side in [-1.,1.]:
			var offset:float=side*(s.y+.20)
			vertices.append(Vector3(s.x+offset,s.z+.012,z))
			coords.append(Vector2(offset,z))
		if i>=0: indices.append_array([k-2,k-1,k,k,k-1,k+1])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

