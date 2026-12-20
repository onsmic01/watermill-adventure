extends "res://astral_robe.gd"
# Dimensions in millimetres in the normalized Quest bind pose.
const SKIN=0
const KNIT=1
const SLEEVE=2
const DENIM=3
const CHINO=4
const BELT=5
const PEARL=6
const RIBBON=7
const COLLAR=8
const METAL=9
const SOCK=10
const SHOE=11
const SOLE=12
const LINING=13
const LOOP=14

func seam(p:Vector3,u:float,v:float,id:int,a:float):
	var y:=p.y
	var b:=1 if y<1060 else (2 if y<1310 else 3)
	var w:=smoothstep(929.,1050.,y) if b==1 else (smoothstep(1080.,1206.,y) if b==2 else smoothstep(1335.,1395.,y))
	point(p*sy,u,v,id,a,b,w)

func top():
	var start:=pos.size()
	var rows=[[1450,39,15,-72],[1384,39,10,-78],[1365,57,18,-84],[1346,97,28,-93],[1332,119,43,-101],[1315,125,55,-111],[1290,123,72,-116],[1260,119,100,-121],[1233,116,120,-121],[1212,114,118,-117],[1188,107,101,-111],[1150,100,78,-104],[1110,97,76,-97],[1071,97,77,-91],[1050,101,79,-90],[1036,105,80,-90],[1026,102,78,-87],[1012,96,71,-81],[991,95,68,-77]]
	for r in rows:
		var y:float=r[0]
		var width:float=r[1]*(1. if luna else lerpf(1.23,1.30,smoothstep(1110.,1290.,y)))
		var zf:float=r[2] if luna else r[2]*.83+13.
		var zb:float=r[3]*(1. if luna else 1.13)
		for i in 97:
			var a:float=(i/96.-.5)*TAU
			var c:=cos(a)
			var x:=width*sin(a)
			var z:=lerpf(zb,zf,.5+.5*c)
			var waist:=smoothstep(1012.,1044.,y)*(1.-smoothstep(1044.,1175.,y))
			z+=c*waist*(2.4*sin(13.*a+y*.04)+2.*cos(17.*a-y*.016))
			var drop:=smoothstep(1205.,1335.,y)*smoothstep(.55,1.,absf(sin(a)))*4.
			var p:=Vector3(x,y-drop+waist*4.*sin(a*5.+y*.045),z)
			seam(p,x*.001,p.y*.001,KNIT,a)
	stitch(start,96)
	if not luna:
		start=pos.size()
		for j in 9:
			var t:=j/8.
			for i in 65:
				var u:=i/64.
				var a:=lerpf(.14+.44*t,TAU-.14-.44*t,u)
				var tip:=pow(maxf(0.,cos(a)),3.)
				var p:=Vector3((62.+55.*t)*sin(a),1384.-39.*t-79.*t*tip-16.*cos(a),-32.+(72.+60.*t)*cos(a)+tip*50.*t)
				var back:=smoothstep(-.1,1.,-cos(a))
				p.y-=back*t*23.
				p.z+=back*(10.+38.*t)
				seam(p,u,t,COLLAR,a)
		stitch(start,64,false)
	var buttons=[[1280,92],[1230,124],[1185,104],[1140,83],[1094,81],[1049,84]] if luna else [[1324,57],[1293,74],[1261,99]]
	for row in buttons:bead(Vector3(0,row[0],row[1]),Vector3(7.5,7.5,6),PEARL)
	if luna:
		for s in [-1.,1.]:
			var loop=[]
			var tail=[]
			for j in 21:
				var t:=j/20.
				loop.append(Vector3(s*(3.+36.*sin(PI*t)),1295.+8.*sin(TAU*t),82.-6.*sin(TAU*t)))
				tail.append(Vector3(s*(3.+23.*t),1293.-41.*t,84.+29.*t))
			cord(loop,3.5,RIBBON)
			cord(tail,4.,RIBBON)
		bead(Vector3(0,1294,86),Vector3(7,7,6),RIBBON)

func bead(center:Vector3,size:Vector3,id:int):
	var start:=pos.size()
	for k in 9:
		var e:=PI*(k+.01)/8.02
		for i in 17:
			var a:=i*TAU/16.
			var p:=center+Vector3(sin(a)*sin(e),cos(e),cos(a)*sin(e))*size
			seam(p,i/16.,k/8.,id,a)
	stitch(start,16)

func cord(path:Array,r:float,id:int):
	var start:=pos.size()
	for j in path.size():
		var axis:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		var side:=axis.cross(Vector3.BACK).normalized()
		for k in 9:
			var a:=k*TAU/8.
			seam(path[j]+(side*sin(a)+axis.cross(side)*cos(a))*r,k/8.,j/float(path.size()-1),id,a)
	stitch(start,8)

func arm_piece(s:float):
	var bone:=7 if s>0. else 11
	for sleeve in [true,false]:
		var start:=pos.size()
		var rows=[[1334,111,10,16,-33],[1325,122,33,46,-33],[1304,134,44,60,-34],[1270,140,47,61,-35],[1223,149,46,55,-38],[1207,151,43,51,-39],[1202,152,44,52,-39],[1174,157,44,51,-41],[1172,157,39,46,-41],[1182,155,39,46,-41]] if sleeve else [[1215,148,35,39,-40],[1189,154,34,39,-42],[1143,161,27,31,-47],[1122,164,27,29,-48],[1100,169,30,32,-46],[1059,181,33,35,-41],[1012,194,28,30,-35],[956,204,22,25,-32],[925,209,21,24,-31],[899,214,22,25,-31],[878,217,21,25,-31],[861,218,16,19,-32]]
		for row in rows:
			var y:float=row[0]
			var x:float=row[1]+(0. if luna else lerpf(23.,43.,smoothstep(920.,1120.,y)))
			var b:=bone-1 if y>=1260 else (bone if y>1000 else bone+1)
			var w:=smoothstep(-1347.,-1233.,-y) if y>=1260 else (smoothstep(-1166.,-1078.,-y) if y>1000 else smoothstep(-939.,-885.,-y))
			for i in 49:
				var a:=i*TAU/48.
				var p:=Vector3(s*x+sin(a)*row[2]*(1. if luna else 1.21),y+s*sin(a)*8.,row[4]+cos(a)*row[3]*(1. if luna else 1.21))
				if not luna:p.z+=17.*(1.-smoothstep(903.,1110.,y))
				point(p*sy,i/48.,(y-1172.)*.001,SLEEVE if sleeve else SKIN,a,b,w)
		stitch(start,48)

func waist():
	var start:=pos.size()
	for row in [[1019,0],[1017,4],[1014,5],[990,6],[987,5],[986,0]]:
		for i in 97:
			var a:float=(i/96.-.5)*TAU
			var p:=Vector3(sin(a)*((111. if luna else 132.)+row[1]),row[0],cos(a)*((85. if luna else 97.)+row[1])-6.)
			seam(p,i/96.,(1019.-row[0])/33.,BELT,a)
	stitch(start,96)
	var z:=88. if luna else 100.
	cord([Vector3(-17,1014,z),Vector3(17,1014,z),Vector3(17,991,z),Vector3(-17,991,z),Vector3(-17,1014,z)],2.8,METAL)
	cord([Vector3(-18,1003,z+1),Vector3(2,1003,z+1)],1.9,METAL)
	for a in [-2.54,-1.48,-.62,.62,1.48,2.54]:
		var p:=Vector3(sin(a)*(118. if luna else 139.),1003,cos(a)*(93. if luna else 105.)-6.)
		cord([p+Vector3.UP*21.,p+Vector3.DOWN*25.],5.8,LOOP)

func denim():
	var start:=pos.size()
	for j in 35:
		var t:=minf(j/32.,1.)
		for i in 129:
			var a:float=(i/128.-.5)*TAU
			var pleat:=absf(absf(a)-.79)
			var fold:=smoothstep(.69,1.,t)*(1.-smoothstep(.012,.105,pleat))
			var inset:=fold*22.+(5. if j>32 else 0.)
			var w:=109.+107.*t+11.*sin(t*PI)+2.*sin(12.*a)*t-inset
			var d:=81.+55.*t+34.*sin(t*PI)-inset
			var p:=Vector3(sin(a)*w,1001.-352.*t+(13. if j==34 else 0.),cos(a)*d-7.)
			seam(p,i/128.,t,DENIM,a)
			var drape:=smoothstep(.09,.52,t)*(.95-.17*maxf(0.,cos(a)))
			var portion:=smoothstep(-.58,.58,sin(a))
			var k:=joints.size()-4
			joints[k+2]=14
			joints[k+3]=18
			weights[k]*=1.-drape
			weights[k+1]*=1.-drape
			weights[k+2]=drape*portion
			weights[k+3]=drape*(1.-portion)
	stitch(start,128)

func trousers(s:float):
	var cut=preload("res://base_wear.gd").new()
	cut.rig=rig
	cut.luna=false
	cut.undercoat=true
	cut.limb(s,false)
	var start:=pos.size()
	for k in cut.vertices.size():
		var p:Vector3=cut.vertices[k]/sy
		var h:=p.y
		var a:float=TAU*(k%24)/24.
		if h>.82:
			p.x*=.94
			p.y+=.041*smoothstep(.82,.959,h)
		var leg:=1.-smoothstep(.72,.825,h)
		var width:=.063+.016*smoothstep(.15,.81,h)
		var depth:=.066+.023*smoothstep(.15,.81,h)
		var center:=s*(.097-.016*smoothstep(.51,.82,h))
		var fold:=.002*cos(a*5.+h*4.)+.0014*sin(a*3.-h*9.)
		var profile:=Vector3(center+cos(a)*(width+fold),h,-.04+.038*smoothstep(.19,.76,h)+sin(a)*(depth+fold))
		p=p.lerp(profile,leg)
		if h<.24:p.y-=.054*(1.-smoothstep(.14,.24,h))
		p.x=s*maxf(s*p.x,.001)
		pos.append(p*sy)
		normal.append(cut.normals[k].lerp(Vector3(cos(a),0.,sin(a)),leg).normalized())
		uv.append(Vector2(p.x,p.y))
		pattern.append(Vector2(CHINO,a))
		for j in 4:
			joints.append(cut.bones[k*4+j])
			weights.append(cut.weights[k*4+j])
	for k in cut.indices:triangles.append(start+k)

func lower(s:float):
	var b:=14 if s>0. else 18
	if luna:
		for lining in [false,true]:
			var start:=pos.size()
			var rows=[[938,61,60,73,-10],[893,64,66,82,-10],[844,69,68,88,-8],[790,73,70,88,-4],[740,76,70,84,3],[724,76,71,83,3]] if lining else [[752,75,66,77,4],[733,76,66,77,5],[666,73,56,63,3],[603,68,46,53,0],[569,66,44,48,-2],[543,64,44,48,-3],[522,64,42,46,-6],[501,65,41,43,-9],[462,69,47,51,-20],[411,72,51,57,-30],[360,73,47,54,-34],[300,71,38,43,-37],[222,68,28,33,-39],[158,66,23,29,-39]]
			for row in rows:
				var y:float=row[0]
				for i in 41:
					var a:=TAU*i/40.
					var p:=Vector3(row[1]*s+sin(a)*row[2],y,row[4]+cos(a)*row[3])
					if y>730.:
						point(p,i/40.,y*.001,LINING if lining else SKIN,a,1,0.)
						joints[joints.size()-3]=b
						var blend:=1.-smoothstep(730.,929.,y)
						weights[weights.size()-4]=1.-blend
						weights[weights.size()-3]=blend
					else:point(p,i/40.,y*.001,SKIN,a,b,1.-smoothstep(474.,592.,y))
			stitch(start,40)
	else:trousers(s)
	var start:=pos.size()
	var x:=66. if luna else 97.
	for row in [[209,30,35,-39],[203,32,37,-39],[194,31,36,-39],[171,27,32,-39],[114,28,33,-40],[78,33,56,-24],[50,35,74,-12]]:
		for i in 33:
			var a:=TAU*i/32.
			var p:=Vector3(x*s+sin(a)*row[1],row[0],row[3]+cos(a)*row[2])
			point(p*sy,i/32.,row[0]*.001,SOCK,a,b+1,1.-smoothstep(75.,159.,row[0]))
	stitch(start,32)
	for sole in [false,true]:
		start=pos.size()
		var rows=[[23,46,111,23],[18,47,113,23],[6,47,113,23],[2,43,110,23],[2,1,1,22]] if sole else [[105,34,40,-38],[95,36,44,-36],[79,39,59,-22],[63,42,85,3],[54,44,104,18],[42,46,111,23],[23,46,111,23],[17,43,108,23]]
		for row in rows:
			for i in 49:
				var a:=i*TAU/48.
				var p:=Vector3(x*s+sin(a)*row[1]*(1. if luna else 1.11),row[0],row[3]+cos(a)*row[2])
				if p.y>65.:p.z-=4.
				p.x+=s*6.*smoothstep(0.,120.,p.z)
				point(p*sy,i/48.,p.y*.001,SOLE if sole else SHOE,a,b+2,smoothstep(54.,105.,p.z))
		stitch(start,48)

func build(skeleton:Skeleton3D,female:bool)->ArrayMesh:
	rig=skeleton
	luna=female
	sy=1. if luna else 1.079
	top()
	waist()
	if luna:denim()
	for s in [-1.,1.]:
		arm_piece(s)
		lower(s)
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
