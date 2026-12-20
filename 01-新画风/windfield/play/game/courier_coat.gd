extends "res://astral_robe.gd"

# Each panel has a second skin and four closed edges. The inner copy
# keeps the same joints and sewing coordinates as the outer fabric.
func lined_panel(start:int,cols:int,rows:int,depth:float,wrapped:=false):
	var count:=cols*rows
	assert(pos.size()==start+count)
	var id:=int(pattern[start].x)
	for k in range(start,start+count):
		var a:=pattern[k].y
		var axis:=normal[k]
		if id<2:
			# Hem vertices are waist anchors. The shader offsets the lining
			# along the bent panel normal after it solves the fixed links.
			axis=Vector3.ZERO
		elif id==3 or id==6:
			# Offset both layers after bending so they cannot lift independently.
			axis=Vector3.ZERO
		pos.append(pos[k]-axis*depth)
		normal.append(-normal[k])
		pattern.append(Vector2(id+20,a))
		uv.append(uv[k])
		for b in 4:
			joints.append(joints[4*k+b])
			weights.append(weights[4*k+b])
	for j in rows:
		for i in cols:
			var k:=start+j*cols+i
			var q:=k+count
			if i<cols-1 and j<rows-1:
				triangles.append_array(PackedInt32Array([q,q+cols,q+1,q+1,q+cols,q+cols+1]))
			if i<cols-1:
				if j==0:bind_edge(k,k+1,count)
				if j==rows-1:bind_edge(k+1,k,count)
			if not wrapped and j<rows-1:
				if i==0:bind_edge(k+cols,k,count)
				if i==cols-1:bind_edge(k,k+cols,count)

func bind_edge(a:int,b:int,offset:int):
	triangles.append_array(PackedInt32Array([b,a,a+offset,b,a+offset,b+offset]))

# Follow the front seven columns of the jacket. Raised, rounded linen
# edges sit beneath the brass fastenings and tuck under the belt.
func placket(chest:int):
	var start:=pos.size()
	for j in range(1,13):
		for i in 7:
			var k:=chest+j*81+posmod(i-3,80)
			var rise:=.004 if i==0 or i==6 else .007
			var p:=pos[k]+Vector3.BACK*rise
			point(p*1000.,i/6.,(j-1)/11.,16,0.,joints[k*4],weights[k*4+1])
	stitch(start,6,false)
	lined_panel(start,7,12,.008)

# Anchored panels. Front plackets have a narrow gap, the two back
# tails part below the belt. Each hem column has sixteen equal links.
var arcane:=false

func skirt(outer:bool):
	for side in [-1.,1.]:
		var start:=pos.size()
		var n:=56
		for j in 17:
			for i in n+1:
				var u:=float(i)/n
				var a:=lerpf(1.04,PI-.012,u) if outer else lerpf(.014,1.77,u)
				if side<0.:a=TAU-a
				var p:=Vector3(126.*sx*sin(a),1009.*sy,98.*sz*cos(a)-8.)
				point(p,u,j/16.,1 if outer else 0,a,1,.91)
		stitch(start,n,false)
		for k in range(start,pos.size()):
			var a:=pattern[k].y
			normal[k]=Vector3(sin(a),.2,cos(a)).normalized()
		lined_panel(start,n+1,17,0.)

# Recalculate the shading along the new folds, including the wrapped seam.
func fold_normals(start:int,n:int,rows:int):
	var stride:=n+1
	for j in range(1,rows-1):
		var ring:=start+j*stride
		for i in n:
			var k:=ring+i
			var across:=pos[ring+(i+1)%n]-pos[ring+(i+n-1)%n]
			normal[k]=(pos[k+stride]-pos[k-stride]).cross(across).normalized()
		normal[ring+n]=normal[ring]

var cuff_centers:Dictionary={}

func bell(side:float):
	var first:=pos.size()
	super.bell(side)
	# Gather the sleeve fabric above a short, folded linen cuff.
	var radii:=[1.,1.,1.,.98,.93,.96,1.06,1.,1.06,1.18,1.22,1.19,1.17,1.03,.87,.64,.59,.58,.56,.55]
	if arcane and not luna:
		radii=[1.,1.,1.,.98,.93,.96,1.,.95,.94,.87,.84,.81,.79,.75,.73,.68,.59,.58,.56,.55]
	for j in 20:
		var row:=first+j*49
		var center:=Vector3.ZERO
		for i in 48:center+=pos[row+i]/48.
		for i in 49:
			var k:=row+i
			var a:=pattern[k].y
			var d:=pos[k]-center
			d.y*=.23
			# Taper Rowan's sleeve cap back into the full sleeve above the elbow.
			if not luna:d.x*=.90+.10*smoothstep(2.,7.,j)
			pos[k]=center+d*float(radii[j])*(1.+.05*sin(9.*a))
			if j in range(4,15):
				var ease:=smoothstep(3.,7.,j)*(1.-smoothstep(12.,15.,j))
				var tuck:=cos(j*2.45+side*1.85*sin(a)+.65*cos(3.*a))
				pos[k]+=Vector3(sin(a),0.,cos(a))*ease*(.004+.004*tuck)
				pos[k].y+=ease*.008*sin(a+side*.7)
			uv[k].y=j/19.
			pattern[k].x=7.+side*.1
			if j>=15:
				var cuff:=pos[first+15*49+i]
				pos[k]=cuff+Vector3(sin(a)*.006,-[0.,.011,.064,.069,.067][j-15],cos(a)*.006)
				if j==19:pos[k]-=Vector3(sin(a),0.,cos(a))*.012
	fold_normals(first,48,16)
	# Turn the rolled rim back up inside the sleeve.
	var rim:=Vector3.ZERO
	for i in 48:rim+=pos[first+18*49+i]/48.
	cuff_centers[".L" if side>0. else ".R"]=rim
	for i in 49:
		var k:=first+19*49+i
		var a:=pattern[k].y
		pos.append(pos[k]+Vector3.UP*.054)
		normal.append(Vector3(-sin(a),0.,-cos(a)))
		uv.append(Vector2(uv[k].x,.86))
		pattern.append(pattern[k])
		for b in 4:
			joints.append(joints[4*k+b])
			weights.append(weights[4*k+b])
		if i<48:triangles.append_array(PackedInt32Array([k,k+1,k+49,k+1,k+50,k+49]))

func cape(lining:bool):
	for side in [-1.,1.]:
		var start:=pos.size()
		for j in 21:
			var t:=j*.05
			for i in 49:
				var u:=i/48.
				var a:float=side*(lerpf(.04+.56*t*t,PI-.046-.21*t*t,u))
				var r:=sin(pow(t,.67)*1.4)
				var f:=maxf(0.,cos(a))
				var y:=1371.-t*(157.+64.*pow(-minf(cos(a),0.),2.)-33.*f+sin(6.*a)*5.)
				var x:=(75.+193.*r)*sin(a)
				if arcane:
					var shoulder:=pow(absf(sin(a)),4.)
					if luna:
						y-=t*t*(60.*pow(absf(cos(a)),4.)+18.*cos(a*8.))
					else:
						x*=1.+.12*shoulder*r
						y+=t*(50.-60.*shoulder)+42.*sin(t*PI)*shoulder
				# Take in both cape layers at the outer shoulder, keeping the neck fixed.
				if not luna:x*=1.-.08*smoothstep(85.,250.,absf(x))
				var z:=(76.+95.*r)*cos(a)-28.+t*14.
				# Keep the yoke above the shoulder socket through the arm swing.
				y+=sin(t*PI)*absf(sin(a))*22.
				var w:=smoothstep(1330.,1420.,y)
				point(Vector3(x*sx,y*sy,z*sz),u,t,6 if lining else 3,a,3,w)
		stitch(start,48,false)
		lined_panel(start,49,21,0.)

func ribbon(second:bool):
	var first:=pos.size()
	for j in 23:
		var t:=j/22.
		for i in 7:
			var u:=i/6.
			var v:=u-.5
			var p:=Vector3(76.+t*(214. if second else 270.),1341.-t*(141. if second else 70.)+sin(t*5.)*20.,118.-t*18.-t*t*127.)
			p+=Vector3(15.,54.+sin(8.*t)*9.,12.)*v*(1.-.99*pow(t,3.))
			p.z+=sin(t*10.+u*3.)*8.
			point(p*Vector3(sx,sy,sz),u,t,9,1. if second else 0.,3,.21)
	stitch(first,6,false)
	lined_panel(first,7,23,.004)

# Bevelled leatherwork, brass fittings and folded paper.
func fitting(center:Vector3,size:Vector3,id:int,b:int,w:float,yaw:=0.,tilt:=0.):
	var first:=pos.size()
	for ring in [[-.5,.83],[-.37,1.],[.34,1.],[.5,.85],[.51,.001]]:
		for i in 17:
			var a:=i*TAU/16.
			var x:=clampf(1.21*sin(a),-1.,1.)
			var y:=clampf(1.21*cos(a),-1.,1.)
			var local:=Vector3(x*ring[1],y*ring[1],ring[0]*2.)*size*.5
			var shift:=Vector3(-14.,0.,30.) if center.x< -95. else Vector3.ZERO
			var p:=center+shift+local.rotated(Vector3.BACK,tilt).rotated(Vector3.UP,yaw)
			point(p*Vector3(sx,sy,sz),x*ring[1]*.5+.5,.5-y*ring[1]*.5,id,a,b,w)
	stitch(first,16)

# A beveled kite with a raised spine, bound to the chest or belt.
func crest(center:Vector3,width:float,height:float,depth:float,id:int,b:int,w:float,turn:=0.):
	var first:=pos.size()
	for ring in [[1.,0.],[.86,.55],[.001,1.]]:
		for i in 5:
			var a:=i*PI*.5
			var d:Vector3=Vector3(sin(a)*width,cos(a)*height,0.)*ring[0]
			d.z=depth*ring[1]
			var p:=center+d.rotated(Vector3.BACK,turn)
			point(p*Vector3(sx,sy,sz),.5+.5*sin(a)*ring[0],.5-.5*cos(a)*ring[0],id,a,b,w)
	stitch(first,4,false)

func regalia():
	for side in [-1.,1.]:
		for j in 3:
			crest(Vector3(side*(48.-j*6.),1275.-j*23.,104.+j*3.),10.,58.-j*8.,10.,11,2,1.,-side*1.08)
		crest(Vector3(side*46.,1020.,90.),10.,44.,10.,11,1,.95,-side*1.27)
	crest(Vector3(0,1267,106),39,74,17,11,2,1.)
	crest(Vector3(0,1267,122),25,49,16,17,2,1.)
	crest(Vector3(0,1020,95),42,48,14,11,1,.95)
	crest(Vector3(0,1020,108),25,29,11,17,1,.95)
	if luna:
		for j in 4:
			crest(Vector3(0,1185.-j*25.,107.),6.,12.,7.,11,2,.92)
		crest(Vector3(0,1085,100),13,24,9,17,2,.68)
	else:
		lathe(18,[[1292,150,96,-14,0,0,0],[1234,160,125,-11,0,0,0],[1180,153,128,-9,0,0,0],[1122,139,116,-8,28,0,0],[1120,143,120,-8,28,0,0],[1100,137,115,-8,27,0,0],[1070,133,109,-8,18,0,0],[1042,127,104,-8,12,0,0]])

func accessories():
	# Chest fastenings.
	for j in 3:
		var y:=1261.-j*66.
		var z:float=[96.,110.,106.][j]
		var w:=smoothstep(1060.,1230.,y)
		fitting(Vector3(0,y,z+4.),Vector3(79,9,11),10,2,w)
		for side in [-1.,1.]:
			fitting(Vector3(side*30.,y,z+7.),Vector3(16,16,13),11,2,w)
	fitting(Vector3(0,1022,110),Vector3(70,43,14),11,1,.95)
	fitting(Vector3(0,1022,119),Vector3(50,28,6),12,1,.95)
	fitting(Vector3(14,1022,125),Vector3(27,5,5),11,1,.95)
	fitting(Vector3(-124,921,99),Vector3(100,140,39),12,1,.66,-.61,-.15)
	fitting(Vector3(-132,979,112),Vector3(87,79,14),13,1,.66,-.61,-.15)
	fitting(Vector3(-139,945,124),Vector3(109,46,18),14,1,.66,-.61,-.15)
	fitting(Vector3(-145,968,132),Vector3(19,136,13),12,1,.66,-.61,-.15)
	fitting(Vector3(-151,915,139),Vector3(16,16,9),11,1,.66,-.61)
	ribbon(false)
	ribbon(true)
	fitting(Vector3(74,1335,116),Vector3(54,48,38),4,3,.17)
	for side in [-1.,1.]:
		fitting(Vector3(74.+side*17.,1339,139),Vector3(49,12,9),11,3,.17,0.,side*.44)
	fitting(Vector3(74,1326,141),Vector3(13,37,10),11,3,.17,0.,.25)

func make(skeleton:Skeleton3D,is_luna:bool)->ArrayMesh:
	rig=skeleton
	luna=is_luna
	if not luna:
		sx=1.25
		sy=1.079
		sz=1.21
	skirt(false)
	skirt(true)
	var chest:=pos.size()
	lathe(2,[[1364,60,60,-31,0,0,0],[1337,135,83,-28,0,0,2],[1300,152,94,-21,0,0,2],
		[1250,147,108,-17,0,0,2],[1210,143,114,-11,0,0,2],[1170,135,109,-10,0,0,3],
		[1130,131,106,-9,0,0,3],[1112,134,107,-8,0,0,4],[1098,128,101,-8,0,0,3],
		[1081,134,105,-8,0,0,4],[1069,132,103,-8,0,0,4],[1056,119,93,-8,0,0,3],
		[1030,110,87,-8,0,0,2],[985,113,84,-8,0,0,1]])
	for k in range(chest,pos.size()):
		var a:=pattern[k].y
		var y:=pos[k].y/sy
		var ease:=smoothstep(1.054,1.084,y)*(1.-smoothstep(1.11,1.17,y))
		pos[k].y+=ease*(.012*sin(a)+.006*cos(3.*a))
	fold_normals(chest,80,14)
	lined_panel(chest,81,14,.006,true)
	placket(chest)
	for side in [-1.,1.]:bell(side)
	lathe(5,[[1053,115,91,-8,7,0,0],[1052,126,99,-8,7,0,0],[1046,127,99,-8,9,0,0],[1041,124,97,-8,10,0,0],[1024,126,98,-8,16,0,0],[999,137,108,-8,25,0,0],[994,139,110,-8,27,0,0],[983,139,110,-8,28,0,0],[981,127,99,-8,28,0,0]])
	cape(true)
	cape(false)
	lathe(15,[[1372,83,77,-28,0,0,0],[1402,88,84,-29,19,0,1],[1408,95,91,-29,22,0,1],[1390,96,94,-30,19,0,1],[1340,86,87,-26,18,0,1]])
	lathe(4,[[1399,83,79,-27,26,3,1],[1394,101,91,-25,30,3,2],[1382,109,97,-25,36,0,2],[1378,101,93,-22,43,2,1],[1369,110,105,-22,46,2,2],[1353,113,108,-21,55,3,2],[1349,109,102,-23,58,4,2],[1338,119,112,-21,57,5,2],[1329,109,103,-19,59,6,1]])
	if arcane:regalia()
	else:accessories()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=normal
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=pattern
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.set_meta(&"cuff_centers",cuff_centers)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh
