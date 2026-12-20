extends RefCounted

# Millimetres in the two Quest rigs' bind space. All clothing shares the
# character skin, so equipment never needs a second animation player.
const N=24
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var uv:=PackedVector2Array()
var bones:=PackedInt32Array()
var weights:=PackedFloat32Array()
var indices:=PackedInt32Array()
var rig:Skeleton3D
var luna:bool
var cache:Dictionary={}
var undercoat:=false
var short_lining:=false

# Subdivide after the outfit has placed its trim. Keep the original row
# coordinate for the sleeve bands and interpolate only within one joint pair.
func gather(rows:Array,sleeve:bool):
	for j in range(rows.size()-1,-1,-1):
		var r:Array=rows[j]
		r.append(float(j))
		if j not in ([5,6,7,8,9,10,11] if sleeve else [9,10,11,12,13]):continue
		var next:Array=rows[j+1]
		var steps:=maxi(1,roundi((r[0]-next[0])/11.))
		for step in range(steps-1,0,-1):
			var u:=float(step)/steps
			var mid:=r.duplicate()
			for field in [0,1,2,3,4,8]:mid[field]=lerpf(r[field],next[field],u)
			if r[5]==next[5]:mid[7]=lerpf(r[7],next[7],u)
			else:mid[7]=lerpf(r[7],0.,u)
			rows.insert(j+1,mid)

func blouse(p:Vector3,a:float,row:float,side:float,sleeve:bool)->Vector3:
	var y:=p.y/(1. if luna else 1.079)
	var radial:=Vector3(cos(a),0.,sin(a))
	if sleeve:
		var ease:=smoothstep(2.,5.,row)*(1.-smoothstep(11.45,12.,row))
		var elbow:=exp(-pow((row-8.)/1.75,2.))
		var wrist:=smoothstep(10.,11.4,row)
		var crease:=sin(.134*y+side*2.4*cos(a)+sin(a)+.86*sin(.046*y+2.*a))
		var flutes:=sin(a*5.+y*.016+side)
		var puff:=7.+4.*wrist+2.6*flutes+(elbow+.7*wrist)*(3.+sin(a))*crease
		return p+radial*ease*puff
	var ease:=smoothstep(977.,1050.,y)*(1.-smoothstep(1180.,1300.,y))
	var waist:=exp(-pow((y-1086.)/53.,2.))
	var diagonal:=.127*(y-1054.)+2.3*cos(a)+1.1*sin(3.*a)
	var folds:=sin(diagonal)+.38*sin(1.7*diagonal+2.*a)
	var drape:=2.9*sin(7.*a+y*.009)+1.7*cos(4.*a-y*.015)
	return p+radial*ease*(10.+drape+waist*(5.+5.3*folds))

# Each cross section gives height, half width, depth, centre Z and X,
# followed by the two joints and the second joint's influence.
func tube(rows:Array,side:=1.):
	var start:=vertices.size()
	var sleeve:bool=rows[0][5] in [6,10]
	var loose:=not undercoat and (start==0 or sleeve)
	if loose:gather(rows,sleeve)
	for j in rows.size():
		var row:Array=rows[j]
		var top:Array=rows[maxi(0,j-1)]
		var bottom:Array=rows[mini(rows.size()-1,j+1)]
		for i in N:
			var theta:=TAU*i/N
			var x:=cos(theta)
			var z:=sin(theta)
			var p:=Vector3(side*row[4]+row[1]*x,row[0],row[3]+row[2]*z)
			if loose:p=blouse(p,theta,row[8],side,sleeve)
			var tangent:=Vector3(-row[1]*z,0,row[2]*x)
			var down:=Vector3(side*(bottom[4]-top[4])+x*(bottom[1]-top[1]),bottom[0]-top[0],bottom[3]-top[3]+z*(bottom[2]-top[2]))
			vertices.append(p*.001)
			normals.append(tangent.cross(down).normalized())
			uv.append(Vector2((p.x+p.z)*.001,p.y*.001/(1. if luna else 1.079)))
			bones.append_array(PackedInt32Array([row[5],row[6],0,0]))
			weights.append_array(PackedFloat32Array([1.-row[7],row[7],0.,0.]))
			if j==0:continue
			var a:=start+(j-1)*N+i
			var b:=start+(j-1)*N+(i+1)%N
			indices.append_array(PackedInt32Array([a,a+N,b,b,a+N,b+N]))
	if loose:
		for j in range(1,rows.size()-1):
			var ring:=start+j*N
			for i in N:
				var k:=ring+i
				var across:=vertices[ring+(i+1)%N]-vertices[ring+(i+N-1)%N]
				normals[k]=across.cross(vertices[k+N]-vertices[k-N]).normalized()

func torso():
	var sy:=1. if luna else 1.079
	var sx:=1. if luna else 1.31
	var sz:=1. if luna else 1.23
	var rows=[]
	# Neck insert, bound crew collar, shoulder, waist, turned hem and hips.
	for r in [[1440,43,44,-31],[1370,44,45,-34],[1368,53,52,-34],[1353,55,54,-34],
			[1350,54,53,-34],[1342,101,62,-32],[1325,137,71,-30],[1300,145,80,-26],[1260,133,88,-19],
			[1215,126,94,-11],[1170,113,87,-10],[1110,103,77,-10],[1040,98,72,-8],
			[994,104,76,-8],[976,108,79,-8],[973,111,81,-8],[955,114,83,-8],[952,108,78,-8],
			[945,105,75,-8]]:
		var y:float=r[0]
		var joint:=1 if y<1060 else (2 if y<1310 else 3)
		var w:=smoothstep(870.,1040.,y) if joint==1 else (smoothstep(1060.,1230.,y) if joint==2 else smoothstep(1330.,1420.,y))
		rows.append([y*sy,r[1]*sx,r[2]*sz,r[3],0,joint,joint+1,w])
	tube(rows)

func limb(side:float,arm:bool):
	var first:=rig.find_bone(("UpperArm" if arm else "Thigh")+(".L" if side>0 else ".R"))
	var a:=rig.get_bone_global_rest(first).origin*1000.
	var b:=rig.get_bone_global_rest(first+1).origin*1000.
	var c:=rig.get_bone_global_rest(first+2).origin*1000.
	var rows=[]
	# Position along the limb, radius and depth. Rounded caps overlap the
	# torso at the shoulder and hip even during a full overhead reach.
	var profile:=[[ -.26,4,5],[-.21,27,32],[-.12,41,46],[0.,46,51],[.22,44,47],[.51,40,42],[.82,32,35],[.94,31,33],[1.,32,34],[1.07,34,36],[1.26,35,36],[1.54,29,31],[1.84,25,27],[1.87,28,30],[2.03,29,31],[2.06,25,27],[2.09,3,3]]
	if not arm:
		# Leave room through the knee, then gather the fabric above the boot.
		profile=[[.33,70,84],[.46,71,82],[.66,68,78],[.83,65,73],
			[.92,63,71],[.98,65,71],[1.02,62,68],[1.08,64,70],
			[1.19,63,69],[1.32,61,66],[1.41,59,64],[1.46,61,65],
			[1.49,56,60],[1.51,49,53],[1.54,40,43],[1.59,35,39],
			[1.66,34,38],[1.82,30,34],[1.92,25,28]]
	for r in profile:
		var t:float=r[0]
		# End the lining inside the rolled cuff, before the wrist pivots.
		if arm and short_lining and t>1.68:
			t=1.68+(t-1.68)*.35
		var p:=a.lerp(b,maxf(0.,t)) if t<1. else b.lerp(c,t-1.)
		if t<0.:p.y+=-t*(a.y-b.y)
		var width:=(1.05 if luna else 1.34) if arm else (1. if luna else 1.16)
		if arm and short_lining:width*=1.-.22*smoothstep(1.68,1.82,t)
		var x:=absf(p.x)
		if arm:
			var wrist:=smoothstep(1.,2.,t)
			x-=wrist*(12. if luna else 32.)
			p.z-=wrist*(34. if luna else 17.)
			x-=(18. if luna else 27.)*(1.-smoothstep(-.25,.18,t))
			p.y-=(7. if luna else 12.)*(1.-smoothstep(-.25,.08,t))
		else:
			x+=(13. if luna else -6.)*(1.-smoothstep(.2,.94,t))
			p.z-=9.*sin(clampf(t-1.,0.,1.)*PI)
		var joint:=first
		var w:=smoothstep(.79,1.21,t)
		if t<.12:
			joint=first-1 if arm else 1
			w=smoothstep(-.23,.12,t)
			rows.append([p.y,r[1]*width,r[2]*width,p.z,x,joint,first,w])
		else:
			rows.append([p.y,r[1]*width,r[2]*width,p.z,x,joint,joint+1,w])
	var start:=vertices.size()
	if not arm:
		for i in 4:rows.push_front(rows.front())
	tube(rows,side)
	if not arm:
		trouser_folds(start,side,profile)
		join_waist(start,side,first)

func trouser_folds(start:int,side:float,profile:Array):
	var sy:=1. if luna else 1.079
	for j in profile.size():
		var t:float=profile[j][0]
		var ease:=smoothstep(.31,.67,t)*(1.-smoothstep(1.45,1.57,t))
		var gather:=exp(-pow((t-1.46)*13.,2.))
		var knee:=exp(-pow((t-.99)*12.,2.))
		for i in N:
			var k:=start+(j+4)*N+i
			var a:=TAU*i/N
			var out:=side*cos(a)
			var v:=vertices[k]
			# Put the extra width on the outside, leaving the inseams apart.
			var fullness:=.5+.5*out
			var pleat:=.004*sin(5.*a+side*t*2.)+.0025*cos(7.*a-3.*t)
			v+=Vector3(cos(a),0.,sin(a))*pleat*ease
			v.x+=side*ease*(.009+.004*fullness)
			v.x=side*maxf(side*v.x,.002+.002*ease)
			v.y+=sy*(.009*out*(knee-gather)+.004*sin(3.*a+t)*gather)
			vertices[k]=v
			uv[k]=Vector2(v.x+v.z,v.y/sy)
	for j in range(4,profile.size()+3):
		var row:=start+j*N
		for i in N:
			var k:=row+i
			var tangent:=vertices[row+(i+1)%N]-vertices[row+(i+N-1)%N]
			var down:=vertices[k+N]-vertices[k-N] if j>4 else vertices[k+N]-vertices[k]
			normals[k]=tangent.cross(down).normalized()

# Both legs start at a shared curved inseam. Identical weights along the
# centre keep the seam closed through wide strides and knee lifts.
func join_waist(start:int,side:float,thigh:int):
	var sy:=1. if luna else 1.079
	var sx:=1. if luna else 1.31
	var sz:=1. if luna else 1.23
	for i in N:
		var theta:=TAU*i/N
		var angle:=acos(clampf(cos(theta)*side,-1.,1.))
		var front:=1. if sin(theta)>0. else -1.
		var arc:=minf(PI*.5,angle*.75)
		var inner:=maxf(0.,angle*3.-TAU)
		var edge:=Vector3(side*104.*sx*cos(arc),(959.-168.*sin(inner))*sy,76.*sz*front*sin(arc)*cos(inner)-8.)
		if angle>=TAU/3.-.0001:edge.x=0.
		var outer:=1.-smoothstep(PI*.5,TAU/3.,angle)
		var end:=vertices[start+4*N+i]
		for j in 4:
			var k:=start+j*N+i
			var t:=j*.25
			var v:=edge.lerp(end*1000.,t)
			v.x+=side*outer*sin(PI*t)*(21. if luna else 25.)
			v.z+=front*sin(arc)*cos(inner)*sin(t*PI)*18.
			vertices[k]=v*.001
			uv[k]=Vector2((v.x+v.z)*.001,v.y*.001/sy)
			var w:=smoothstep(0.,1.,t)
			bones[4*k]=1
			bones[4*k+1]=thigh
			weights[4*k]=1.-w
			weights[4*k+1]=w
	for j in 4:
		for i in N:
			var k:=start+j*N+i
			var tangent:=vertices[start+j*N+(i+1)%N]-vertices[start+j*N+(i+N-1)%N]
			var down:=vertices[k+N]-vertices[maxi(k-N,start+i)]
			var n:=tangent.cross(down).normalized()
			if j==0 and absf(vertices[k].x)<.0001:
				n.x=0.
				n=n.normalized()
			normals[k]=n

func cloth():
	torso()
	for side in [1.,-1.]:
		limb(side,true)
		limb(side,false)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("f4f5f6")
	mesh.surface_set_material(0,mat)
	return mesh

# Use the sculpted knuckles on both closed targets. The old grip rolls
# extended fingers around a cylinder, leaving their tips beyond the handle.
func fit_knuckles(points:PackedVector3Array,shapes:Array,relative:bool,straight:=false):
	for side in 2:
		var mirror:=1. if side==0 else -1.
		var size:=1. if luna else 1.16
		var center:=Vector3(227.,837.,-29. if side==0 else -16.) if luna else Vector3(259.,903.,10.)
		center.x*=mirror
		center*=.001
		var wrist:=rig.get_bone_global_rest(rig.find_bone("Hand.L" if side==0 else "Hand.R")).origin
		var handle:=wrist+(Vector3(-mirror*.04,-.069,-.023) if luna else Vector3(-mirror*.08,-.076,0.))
		var fist:PackedVector3Array=shapes[side][Mesh.ARRAY_VERTEX]
		var grip:=fist.duplicate()
		for i in points.size():
			var base:=points[i] if relative else Vector3.ZERO
			var p:=base+fist[i]
			if p.is_equal_approx(points[i]):continue
			var q:=(p-center)/size
			# Ease in below the wrist and shorten the folded fingers.
			var weight:=smoothstep(.012,.042,-q.y)
			q.y+=.007*weight
			q.x-=.005*mirror*weight*smoothstep(.012,.029,mirror*q.x)
			q.x+=.004*mirror*smoothstep(.025,.05,-mirror*q.x)
			fist[i]=center+q*size-base
			# Keep the wrist seam fixed while bringing the folded fingers
			# around the handle. The sword and wand tilt toward the knuckles.
			var blend:=1.-smoothstep(-.006,.024,q.y)
			var local:=q-Vector3(-mirror*.013,-.016,0.)
			local.x*=(1.42 if luna else 1.14)
			local.y*=(1.36 if luna else 1.12)
			if side==1 and not straight:local.y-=local.z*.35
			var target:Vector3=(center+q*size).lerp(handle+local*size,blend)
			if straight:
				# Preserve the wrist and open hand. Fit the closed fingers to a
				# cylindrical grip in bind space (+Z runs along the knuckles).
				var radial:=Vector2(target.x-handle.x,target.y-handle.y)
				var radius:=radial.length()
				if radius<.032 and radius>.00001:
					var delta:=radial.normalized()*(.029+.003*radius/.032-radius)
					target+=Vector3(delta.x,delta.y,0.)
			grip[i]=target-base
		shapes[side][Mesh.ARRAY_VERTEX]=fist
		shapes[side+2][Mesh.ARRAY_VERTEX]=grip
		shapes[side+2][Mesh.ARRAY_NORMAL]=shapes[side][Mesh.ARRAY_NORMAL]

# Keep the original UVs and four morphs for fingers and weapon grips.
func hands_only(source:ArrayMesh,straight:=false):
	var mesh:=ArrayMesh.new()
	for i in source.get_blend_shape_count():mesh.add_blend_shape(source.get_blend_shape_name(i))
	mesh.blend_shape_mode=source.blend_shape_mode
	var a:=source.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var src:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	for k in range(0,src.size(),3):
		var centre:Vector3=(points[src[k]]+points[src[k+1]]+points[src[k+2]])/3.
		if centre.y<(.91 if luna else .982) and absf(centre.x)>.15:
			keep.append_array(src.slice(k,k+3))
	a[Mesh.ARRAY_INDEX]=keep
	var shapes:=source.surface_get_blend_shape_arrays(0)
	fit_knuckles(points,shapes,source.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE,straight)
	if straight:
		# Carry the cut edge of the glove inside the forearm. A seam fixed to
		# the hand fans out through the cuff when the wrist is flexed.
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights_in:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=ids.size()/points.size()
		var ends:Array=[]
		for shape in shapes:ends.append(shape[Mesh.ARRAY_VERTEX])
		for i in points.size():
			var p:=points[i]
			if absf(p.x)<.15:continue
			var w:=smoothstep(.863,.899,p.y/(1. if luna else 1.079))
			if w<=0.:continue
			var forearm:=8 if p.x>0. else 12
			var seam:=Vector3(signf(p.x)*(.217 if luna else .258),p.y,-.026 if luna else -.008)
			var taper:=.38*w
			points[i]=p.lerp(seam,taper)
			for end_points in ends:
				if source.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE:
					end_points[i]*=1.-taper
				else:
					end_points[i]=end_points[i].lerp(seam,taper)
			ids[i*stride]=forearm
			ids[i*stride+1]=forearm+1
			weights_in[i*stride]=w
			weights_in[i*stride+1]=1.-w
			for j in range(2,stride):weights_in[i*stride+j]=0.
		a[Mesh.ARRAY_VERTEX]=points
		a[Mesh.ARRAY_BONES]=ids
		a[Mesh.ARRAY_WEIGHTS]=weights_in
		for j in shapes.size():shapes[j][Mesh.ARRAY_VERTEX]=ends[j]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes)
	mesh.surface_set_material(0,source.surface_get_material(0))
	return mesh

var bare_hands:Dictionary={}

# Tuck the cut ends of the glove mesh inside the narrower forearms.
# Keep the original fingers and all four grip targets.
func study_hands()->ArrayMesh:
	if bare_hands.has(luna):return bare_hands[luna]
	var source:ArrayMesh=cache[luna][1]
	var mesh:=ArrayMesh.new()
	for i in source.get_blend_shape_count():mesh.add_blend_shape(source.get_blend_shape_name(i))
	mesh.blend_shape_mode=source.blend_shape_mode
	var a:=source.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var scale:=1. if luna else 1.079
	for i in points.size():
		var p:=points[i]/scale
		if p.y<.862 or absf(p.x)<.15:continue
		var center:=Vector3(signf(p.x)*(.215 if luna else .24),p.y,-.031 if luna else -.014)
		points[i]=p.lerp(center,.78*smoothstep(.862,.924,p.y))*scale
	a[Mesh.ARRAY_VERTEX]=points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,source.surface_get_blend_shape_arrays(0))
	mesh.surface_set_material(0,source.surface_get_material(0))
	bare_hands[luna]=mesh
	return mesh

func install(hands:MeshInstance3D,skeleton:Skeleton3D,is_luna:bool):
	rig=skeleton
	luna=is_luna
	if not cache.has(luna):
		vertices.clear()
		normals.clear()
		uv.clear()
		bones.clear()
		weights.clear()
		indices.clear()
		var inner=get_script().new()
		inner.rig=rig
		inner.luna=luna
		inner.undercoat=true
		var fitted=get_script().new()
		fitted.rig=rig
		fitted.luna=luna
		fitted.undercoat=true
		fitted.short_lining=true
		cache[luna]=[cloth(),hands_only(hands.mesh),inner.cloth(),hands_only(hands.mesh,true),fitted.cloth()]
	hands.mesh=cache[luna][1]
	var base:=MeshInstance3D.new()
	base.name="BaseWear"
	base.mesh=cache[luna][0]
	base.skin=hands.skin
	base.skeleton=hands.skeleton
	base.transform=hands.transform
	hands.get_parent().add_child(base)
