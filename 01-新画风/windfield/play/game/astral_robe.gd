extends RefCounted

# Independent skinned garment. Each ring carries a continuous sewing
# coordinate, a pattern id and the rest angle used by the moving hem.
var pos:=PackedVector3Array()
var normal:=PackedVector3Array()
var uv:=PackedVector2Array()
var pattern:=PackedVector2Array()
var joints:=PackedInt32Array()
var weights:=PackedFloat32Array()
var triangles:=PackedInt32Array()
var sx:=1.
var sy:=1.
var sz:=1.
var rig:Skeleton3D
var luna:bool

func point(p:Vector3,u:float,v:float,id:int,a:float,b:int,w:float):
	pos.append(p*.001)
	uv.append(Vector2(u,v))
	pattern.append(Vector2(id,a))
	joints.append_array(PackedInt32Array([b,b+1,0,0]))
	weights.append_array(PackedFloat32Array([1.-w,w,0.,0.]))

func stitch(start:int,n:int,closed:=true):
	var stride:=n+1
	var last:=pos.size()-stride
	for row in range(start,pos.size(),stride):
		for i in stride:
			var k:=row+i
			var l:=k-1 if i>0 else (k+n-1 if closed else k)
			var r:=k+1 if i<n else (k-n+1 if closed else k)
			var across:=pos[r]-pos[l]
			var down:=pos[mini(row+stride,last)+i]-pos[maxi(row-stride,start)+i]
			normal.append(down.cross(across).normalized())
			if row<last and i<n:
				triangles.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))

# Nested skirts. A turned-under return at the lower edge gives the borders
# thickness. The open outer panels sweep back from the knees.
func skirt(outer:bool):
	var start:=pos.size()
	var n:=128 if outer else 56
	for j in 36:
		var t:=minf(1.,j/33.)
		var lip:=maxi(0,j-33)
		for i in n+1:
			var u:=float(i)/n
			var slit:float=.12+.55*pow(t,1.25) if outer else 0.
			var a:=lerpf(slit,TAU-slit,u) if outer else lerpf(-1.31,1.31,u)
			var rear:float=.5-.5*cos(a)
			var scallop:=cos(8.*a)
			var drop:float=(668.+198.*rear+18.*scallop if outer else 747.+36.*rear)
			var y:float=1008.-drop*t+[0.,1.,13.][lip]
			var wave:=sin(14.*a+.55*t)+.36*cos(28.*a+.65*t)
			var flare:=pow(t,.87)
			var folds:float=wave*(3.+16.*t)
			var extra:float=(15.+36.*t if outer else 0.)-[0.,6.,8.][lip]-15.*(1.-smoothstep(.055,.17,t))
			var width:=111.+42.*smoothstep(0.,.32,t)+118.*flare+folds+extra
			width-=(15. if luna else 30.)*smoothstep(.12,.28,t)*(1.-smoothstep(.39,.66,t))
			var depth:=87.+43.*smoothstep(0.,.23,t)+78.*flare+folds+extra
			var p:=Vector3(sin(a)*width*sx,y*sy,cos(a)*depth*sz-8.-54.*t*t)
			point(p,u if outer else absf(a)/TAU,t,1 if outer else 0,a,1,smoothstep(870.,1040.,y))
	stitch(start,n,false)

# id 2 bodice, 3 mantle, 4 folded hood, 5 belt, 6 upper stole.
func lathe(id:int,rows:Array):
	var start:=pos.size()
	var n:=80
	for j in rows.size():
		var row:Array=rows[j]
		for i in n+1:
			var u:=float(i)/n
			var a:=u*TAU
			var front:=maxf(cos(a),0.)
			var back:=maxf(-cos(a),0.)
			var drop:float=row[4]*pow(front,4.)+row[5]*pow(back,3.)
			var y:float=row[0]-drop
			var ripple:float=sin(12.*a)*row[6]
			var p:=Vector3(sin(a)*(row[1]+ripple)*sx,y*sy,(row[2]+ripple)*cos(a)*sz+row[3])
			if id==4:p.z+=front*front*31.*smoothstep(2.,6.,j)
			var joint:=1 if y<1060 else (2 if y<1310 else 3)
			var w:=smoothstep(870.,1040.,y) if joint==1 else (smoothstep(1060.,1230.,y) if joint==2 else smoothstep(1330.,1420.,y))
			point(p,u,float(j)/(rows.size()-1),id,a,joint,w)
	stitch(start,n)

func bell(side:float):
	var start:=pos.size()
	var n:=48
	var bone:=rig.find_bone("UpperArm.L" if side>0 else "UpperArm.R")
	var a:=rig.get_bone_global_rest(bone).origin*1000.
	var b:=rig.get_bone_global_rest(bone+1).origin*1000.
	var c:=rig.get_bone_global_rest(bone+2).origin*1000.
	for row in [[-.19,17],[-.10,49],[0.,58],[.20,62],[.37,62],[.52,56],[.66,46],[.74,49],[.82,46],[.96,43],[1.07,47],[1.23,56],[1.36,65],[1.51,78],[1.61,89],[1.68,96],[1.70,97],[1.70,91],[1.63,86],[1.52,73]]:
		var t:float=row[0]
		var p:=a.lerp(b,maxf(t,0.)) if t<1. else b.lerp(c,t-1.)
		var wrist:=smoothstep(1.,2.,t)
		p.x-=side*(wrist*(12. if luna else 32.)+(18. if luna else 27.)*(1.-smoothstep(-.25,.18,t)))
		p.z-=wrist*(34. if luna else 17.)+28.*wrist
		p.y+=maxf(0.,-t)*(a.y-b.y)-(7. if luna else 12.)*(1.-smoothstep(-.25,.08,t))
		for i in n+1:
			var u:=float(i)/n
			var theta:=TAU*u
			var radius:float=(row[1]+sin(theta*8.)*(1.2+3.5*wrist))*(1.04 if luna else 1.27)
			var x:=sin(theta)*radius
			x*=1.-.44*wrist*maxf(0.,-side*sin(theta))
			var v:=p+Vector3(x,-wrist*64.*(1.-cos(theta)),cos(theta)*radius*1.1)
			var upper:=t<.12
			point(v,u,(t+.19)/1.89,7,theta,bone-1 if upper else bone,smoothstep(-.23,.12,t) if upper else smoothstep(.79,1.21,t))
	stitch(start,n)

func brooch(y:float,z:float,size:float,bone:int,w:float):
	var start:=pos.size()
	for row in [[1.,0.],[1.,8.],[.76,12.],[.67,12.],[.48,21.],[.04,26.]]:
		for i in 9:
			var a:=i*TAU/8.
			var r:float=row[0]*size*(1. if i%2==0 else .78)
			point(Vector3(sin(a)*r*sx,(y+cos(a)*r*1.34)*sy,z*sz+row[1]),i/8.,row[0],8,a,bone,w)
	stitch(start,8)

func accessories():pass

func make(skeleton:Skeleton3D,is_luna:bool)->ArrayMesh:
	rig=skeleton
	luna=is_luna
	if not luna:
		sx=1.25
		sy=1.079
		sz=1.21
	skirt(false)
	skirt(true)
	lathe(2,[[1364,60,60,-31,0,0,0],[1337,135,83,-28,0,0,2],[1300,152,94,-21,0,0,2],[1250,143,103,-17,0,0,2],[1210,136,108,-11,0,0,2],[1170,125,100,-10,0,0,3],[1100,118,92,-8,0,0,4],[1060,124,95,-8,0,0,5],[1030,110,87,-8,0,0,2],[985,113,84,-8,0,0,1]])
	for side in [-1.,1.]:bell(side)
	lathe(5,[[1067,115,91,-8,7,0,0],[1064,126,99,-8,7,0,0],[1054,127,99,-8,9,0,0],[1048,124,97,-8,10,0,0],[1024,126,98,-8,16,0,0],[999,137,108,-8,25,0,0],[994,139,110,-8,27,0,0],[983,139,110,-8,28,0,0],[981,127,99,-8,28,0,0]])
	lathe(3,[[1370,69,72,-33,0,0,0],[1356,125,93,-23,10,12,2],[1338,178,115,-18,26,44,3],[1312,208,126,-13,52,85,3],[1275,221,126,-12,79,122,4],[1258,226,126,-10,96,153,4],[1254,219,121,-10,96,153,4]])
	lathe(6,[[1374,70,70,-30,0,0,0],[1363,140,99,-19,20,25,1],[1342,183,120,-18,41,54,2],[1317,206,136,-14,62,84,3],[1297,222,137,-11,71,111,3],[1293,214,131,-11,71,111,3]])
	lathe(4,[[1385,49,49,-34,0,0,0],[1406,75,72,-42,21,0,2],[1401,95,85,-47,29,7,3],[1382,111,108,-42,43,23,3],[1368,116,111,-39,55,42,2],[1370,124,125,-42,66,56,3],[1350,133,132,-42,76,79,4],[1340,120,127,-41,81,98,3]])
	brooch(1250,128,35,2,1.)
	brooch(1015,105,33,1,.94)
	accessories()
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
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh
