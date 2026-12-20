extends RefCounted
# Build once for the lab tunic and once for the portrait's second surface.
# Do not mutate the imported meshes, which are shared by other scenes.
static var cache={}
static func repair(src:Mesh,slot:int)->Mesh:
	if cache.has(src):return cache[src]
	var dst=ArrayMesh.new()
	for s in src.get_surface_count():
		var a=src.surface_get_arrays(s)
		if s==slot:reshape(a)
		if s==1 and slot==1:free_hair(a)
		dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		dst.surface_set_material(s,src.surface_get_material(s))
	cache[src]=dst
	return dst

# The portrait atlas places the back locks and sleeves on one surface.
# Keep head weights, but transfer stray arm influence behind the sleeves to the chest.
static func free_hair(a):
	var verts=a[Mesh.ARRAY_VERTEX]
	var bones=a[Mesh.ARRAY_BONES]
	var flow=PackedVector2Array()
	flow.resize(verts.size())
	for i in verts.size():
		var p=verts[i]
		if p.y<1.07 or p.z>-.115:continue
		var depth=-p.z+.016*smoothstep(.16,.19,absf(p.x))
		if depth>.134:
			for j in 4:
				var k=4*i+j
				if bones[k] in [7,8,11,12]:bones[k]=3
		var loose=smoothstep(.121,.191,depth)*(1.-smoothstep(1.18,1.47,p.y))
		flow[i]=Vector2(loose,0.)
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_TEX_UV2]=flow

static func reshape(a):
	var verts=a[0]
	var bones=a[10]
	var weights=a[11]
	var mask=PackedColorArray()
	mask.resize(verts.size())
	mask.fill(Color.WHITE)
	var affected={}
	for i in verts.size():
		var v=verts[i]*1000.
		var x=absf(v.x)
		var y=v.y
		if y<1070 or y>1325 or x<58:continue
		# Exclude the loose hair behind the shoulder from the sleeve correction.
		var local=smoothstep(-125.,-102.,v.z)*(1.-smoothstep(157.,181.,x))
		if local<=0.:continue
		var arm=7 if v.x>0 else 11
		var w=0.
		for j in 4:
			if bones[4*i+j] in [arm,arm+1]:w+=weights[4*i+j]
		# The old seam ran down to the elbow. Mixed arm/chest weights
		# locate it on both sides of the atlas, including duplicated UVs.
		if w<.002 or w>=.999:continue
		var lift=local*smoothstep(1070.,1110.,y)*(1.-smoothstep(1210.,1260.,y))
		var front=1.-smoothstep(38.,78.,absf(v.z+48.))
		var t=smoothstep(.045,.29,w)*(1.-smoothstep(.57,.82,w))
		var top=1240.-.002*(v.z+50.)*(v.z+50.)
		v.y+=maxf(0.,top-y)*t*lift
		var side=signf(v.x)
		var torso=lerpf(72.,90.,smoothstep(1100.,1230.,v.y))
		var inside=lerpf(132.,104.,smoothstep(1090.,1230.,v.y))
		var target=lerpf(torso,inside,smoothstep(.37,.67,w))
		var strength=smoothstep(.015,.12,w)*(1.-smoothstep(.78,.99,w))
		v.x=side*lerpf(x,target,strength*lift*(.6+.4*front))
		var pull=lift*(1.-smoothstep(.24,.52,w))*smoothstep(.015,.115,w)
		v.z=lerpf(v.z,-31.,pull*.5)
		var shade=lift*(1.-smoothstep(.43,.69,w))*smoothstep(.002,.055,w)
		mask[i]=Color(1.-shade,smoothstep(1100.,1230.,v.y),1.,1.)
		if lift*strength>0.:affected[i]=lift*strength
		verts[i]=v*.001
		# Keep shoulder rotation gradual but give the cuff to the arm.
		var fac=smoothstep(1080.,1120.,y)*(1.-smoothstep(1240.,1320.,y))
		if fac<=0.:continue
		var new_w=lerpf(w,smoothstep(.36,.64,w),fac)
		new_w=lerpf(new_w,smoothstep(99.,145.,x),smoothstep(1245.,1290.,y)*(1.-smoothstep(1300.,1320.,y))*.85)
		new_w=lerpf(w,new_w,local)
		var sum=0.
		for j in 4:
			var k=4*i+j
			if bones[k] in [arm,arm+1]:weights[k]*=new_w/w
			else:weights[k]*=(1.-new_w)/(1.-w)
			sum+=weights[k]
		for j in 4:weights[4*i+j]/=sum
	# Relax the inset across the UV splits using shared bind positions.
	var keys={}
	var links={}
	var idx=a[Mesh.ARRAY_INDEX]
	for i in affected:
		keys[i]=(verts[i]*100000.).round()
		links[keys[i]]=[]
	for k in idx.size():
		var i=idx[k]
		if not affected.has(i):continue
		var start=k-k%3
		links[keys[i]].append(idx[start+(k+1)%3])
		links[keys[i]].append(idx[start+(k+2)%3])
	for step in 2:
		var prev=verts.duplicate()
		for i in affected:
			var center=Vector3.ZERO
			var ring=links[keys[i]]
			if ring.is_empty():continue
			for j in ring:center+=prev[j]
			verts[i]=prev[i].lerp(center/ring.size(),.42*affected[i])
	a[Mesh.ARRAY_COLOR]=mask
	a[0]=verts
	a[11]=weights
