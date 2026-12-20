extends RefCounted

const NORTH=-448.
const EDGE=NORTH-32.
const LAKE=Rect2(144,-313,168,116)
const LAKE_LEVEL=11.6
const ISLAND=Vector2(236,-261)

# Signed distance in metres. The eastern inlet wraps around a grassy peninsula.
static func shore(p:Vector2)->float:
	var q:=p-Vector2(224,-255)
	q.y+=.22*q.x+4.2*sin(q.x*.103)
	var basin:=(Vector2(q.x*.59,q.y).length()-29.)
	var cove:=Vector2((q.x-39.)*.71,q.y-10.).length()-15.
	var tongue:=Vector2((q.x-20.)*.8,q.y-31.).length()-15.
	var island:=p-ISLAND
	island.y+=.30*island.x
	var d:=maxf(minf(basin,cove),-tongue)
	d=maxf(d,7.8-Vector2(island.x*.58,island.y).length())
	return d+.78*sin(p.x*.29+p.y*.17)+.35*sin(p.y*.64-p.x*.41)

static func lake_depth(p:Vector2,d:float)->float:
	# A submerged sandbar extends southwest from the island.
	var bar:=absf(p.x-ISLAND.x+.7*(p.y-ISLAND.y)+1.8*sin(p.y*.25))
	var shallows:=(1.-smoothstep(1.5,5.,bar))*smoothstep(-265.,-254.,p.y)
	return smoothstep(0.,5.,-d)*lerpf(.68,.12,shallows)

static func northern(z:float)->Vector4:
	var n:=-z-192.
	# The valley opens into a pool below a single narrow spillway.
	var x:=-12.+48.*smoothstep(4.,86.,n)-26.*smoothstep(83.,137.,n)
	x+=60.*smoothstep(142.,223.,n)-18.*smoothstep(224.,285.,n)
	x+=3.8*sin(n*.107)+1.1*cos(n*.223)
	var width:=4.4+1.1*sin(.125*n)+.48*sin(.37*n)+.22*sin(.87*n)
	width+=14.*exp(-pow((n-69.)/19.,2))+9.*exp(-pow((n-119.)/10.,2))
	width+=6.*exp(-pow((n-204.)/14.,2))
	width=lerpf(width,2.65,smoothstep(124.,134.,n)*(1.-smoothstep(139.,150.,n)))
	var level:=12.539+.009*n+6.4*smoothstep(132.,136.,n)+2.5*smoothstep(180.,229.,n)
	var ford:=minf(absf(n-38.),absf(n-177.))
	return Vector4(x,width,level,lerpf(.10,.68,smoothstep(2.,8.,ford)))

# The channel and water sheet share one profile, sampled from north to south.
# x = centre, y = half-width, z = water level, w = depth at the thalweg.
static func section(z:float)->Vector4:
	if z<=-218.: return northern(z)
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
	var profile:=Vector4(x,width,level,depth)
	if z< -192.: return profile.lerp(northern(z),smoothstep(192.,218.,-z))
	return profile

static func carve(x:float,original:float,profile:Vector4)->float:
	var bank:=absf(x-profile.x)-profile.y
	if bank>=4.8: return original
	if bank<0.:
		return profile.z-profile.w*smoothstep(0.,minf(2.5,profile.y),-bank)
	var lip:=profile.z+.39*smoothstep(0.,1.45,bank)+.08*bank
	return lerpf(lip,original,smoothstep(.95,4.8,bank))

static func immersion(p:Vector2)->float:
	if LAKE.has_point(p): return lake_depth(p,shore(p))
	var s:=section(p.y)
	return maxf(0.,s.z-carve(p.x,s.z,s)) if absf(p.x-s.x)<s.y else 0.

static func surface()->ArrayMesh:
	var vertices:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	# Match the off-map strip of land and its clamped relief texture.
	for i in range(-1,int((96.-EDGE)*8)+1):
		var z:=maxi(i,0)*.125+EDGE
		var s:=section(z)
		if i<0: z=EDGE-72.
		var k:=vertices.size()
		for side in [-1.,1.]:
			var offset:float=side*(s.y+.20)
			vertices.append(Vector3(s.x+offset,s.z+.012,z))
			coords.append(Vector2(offset,z))
		if i>=0: indices.append_array([k-2,k-1,k,k,k-1,k+1])
	# Lake surface uses the same world coordinates and shoreline as the bed.
	var first:=vertices.size()
	for corner in [LAKE.position,Vector2(LAKE.end.x,LAKE.position.y),Vector2(LAKE.position.x,LAKE.end.y),LAKE.end]:
		vertices.append(Vector3(corner.x,LAKE_LEVEL+.012,corner.y))
		coords.append(corner)
	indices.append_array([first,first+1,first+2,first+2,first+1,first+3])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

