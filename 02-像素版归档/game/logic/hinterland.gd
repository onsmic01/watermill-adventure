extends RefCounted
# 野外坐标与驿道一致，以北林路牌为原点。道路、地图、地标、落脚点共用。
const Ground=preload("res://logic/ground.gd")
const STEP=16
const NORTH=-5440.
const SOUTH=1150.
const LAKES=[
	Vector4(1780,-4720,858,500), Vector4(9220,1020,1140,596),
	Vector4(16490,-1690,1720,980), Vector4(17800,-1910,1020,610),
	Vector4(19840,1130,744,480), Vector4(4110,-150,510,360),
	Vector4(8780,-5620,660,340)]
# 名称、路心、图集格、绘制宽度、建筑底部碰撞（宽、高、离底）。
const PLACES=[
	["霜杉台",Vector2(-1630,-5700),18,435,285,155,64],
	["朱枫里",Vector2(-1770,-2900),3,520,178,134,72],
	["浮晶遗庭",Vector2(3090,-5600),0,488,0,0,0],
	["听雪亭",Vector2(5130,-4480),19,365,0,0,0],
	["北辰塔",Vector2(7520,-5890),5,458,271,175,67],
	["溪东麦场",Vector2(7530,1160),20,448,328,174,58],
	["南瓜庄",Vector2(3120,1420),1,396,302,122,113],
	["野茶寮",Vector2(4750,510),21,335,0,0,0],
	["月见坡",Vector2(10000,-1120),22,406,0,0,0],
	["风车坪",Vector2(12200,1230),2,520,202,190,66],
	["金穗村",Vector2(14100,870),23,412,278,143,113],
	["芦花渡",Vector2(14390,-1800),24,411,0,0,0],
	["望潮阁",Vector2(18980,-1960),25,442,266,161,94],
	["流萤洲",Vector2(17400,630),26,492,172,128,70],
	["星海石门",Vector2(20640,380),27,510,0,0,0],
	["青瓷亭",Vector2(16100,-3410),4,364,0,0,0],
	["松风驿",Vector2(10930,-6050),31,420,260,139,79],
	["白桦坞",Vector2(810,-2760),28,350,263,108,76],
	["云草甸",Vector2(12450,-2600),30,382,0,0,0],
	["橘灯小筑",Vector2(19920,-2930),29,365,258,120,93]
]
var homes:Array=[]
var new_walls:Array[Rect2]=[]

# 大尺度林带与林间空地共用地图和场景的采样。
func woodland(noise:FastNoiseLite,p:Vector2)->float:
	return noise.get_noise_2dv(p)*1.42+.19*sin(p.x*.0011+p.y*.00063)

var routes:Array[PackedVector2Array]=[]
var bounds:Rect2
var blocks:Array[Rect2]=[]
var bridges:=PackedVector2Array()
var trails:Image
var valley:Rect2
var source:float
var gate:Vector2

func setup(path):
	valley=Rect2(Ground.WORLD.position-path.GATE,Ground.WORLD.size)
	bounds=Rect2(Vector2(valley.position.x,path.finish.y-1412.),Vector2.ZERO).expand(Vector2(path.finish.x+8360.,valley.end.y))
	gate=path.GATE
	source=Ground.river(Ground.WORLD.position.y)-path.GATE.x
	for y in [NORTH,SOUTH]:
		bridges.append(Vector2(path.stream-sin(y*.019)*19.-sin(y*.007)*36.,y))
	for item in PLACES:
		if item[4]>0:
			blocks.append(Rect2(item[1]-Vector2(item[4]*.5,item[5]+item[6]),Vector2(item[4],item[5])))
	# 数字引用地标索引。主环绕湖铺设，支路接入旧道路与城南。
	route([Vector2(-1812,-744),1,Vector2(-2110,-2930),Vector2(-2030,-4180),0,Vector2(-80,-5940),2,Vector2(4540,NORTH),bridges[0],4,Vector2(8800,-6290),16,Vector2(11780,-5790),path.at(14500)])
	route([1,Vector2(-1410,-2930),Vector2(-1450,-3850),Vector2(-270,-3900),Vector2(250,-2830),17,Vector2(1730,-2320),path.at(2920)])
	route([17,Vector2(250,-2830),Vector2(310,-4280),Vector2(-80,-5940)])
	route([2,Vector2(3570,-4870),3,Vector2(4490,-3340),path.at(5270)])
	route([4,Vector2(7020,-4640),path.at(8240)])
	route([Vector2(884,1109),Vector2(2040,1230),6,Vector2(4620,SOUTH),bridges[1],5,Vector2(8580,1840),Vector2(10200,1810),9,10,Vector2(15510,1140),13,Vector2(18990,90),14])
	route([6,Vector2(3550,1370),Vector2(3570,810),7,Vector2(4620,SOUTH)])
	route([path.at(3610),Vector2(2710,-490),Vector2(2690,1320),6])
	route([path.at(5360),Vector2(5080,-510),7])
	route([path.at(8750),Vector2(7790,-1970),Vector2(7170,-580),Vector2(7170,1110),5])
	route([5,Vector2(7860,1150),Vector2(7860,285),Vector2(8510,-250),8,Vector2(11410,-200),Vector2(11800,1190),9])
	route([path.at(11340),8,Vector2(11460,-1670),18,Vector2(13420,-2140),11,Vector2(13690,800),10])
	route([18,Vector2(12100,-3870),Vector2(12960,-4180)])
	route([11,Vector2(14170,-3150),15,Vector2(18210,-3180),19,Vector2(19400,-2010),12,Vector2(19050,-170),14])
	route([10,Vector2(15840,-130),Vector2(19050,-170)])
	route([12,Vector2(20400,-1300),14])
	for x in [836.,2508.,4180.,5844.,7524.]:
		var p:Vector2=path.finish+Vector2(x,1411)
		route([p,p+Vector2(0,275),Vector2(p.x,-3200.)])
	route([Vector2(13795,-3200),Vector2(14170,-3150),15,Vector2(18210,-3180),Vector2(20483,-3200)])
	preload("res://logic/hamlets.gd").populate(self,path.finish+Vector2(0,1411))
	bake_trails()

func route(items:Array):
	var line:=PackedVector2Array()
	for item in items:
		line.append(PLACES[item][1] if item is int else item)
	# 长段加入缓弯，过桥处留水平桥面。
	var curved:=PackedVector2Array([line[0]])
	for i in range(1,line.size()):
		var a:=line[i-1]
		var b:=line[i]
		var delta:=b-a
		var n:=ceili(delta.length()/130.)
		var bend:=minf(125.,maxf(0.,delta.length()-630.)*.084)
		if bridges.has(a) or bridges.has(b): bend=0.
		for j in range(1,n):
			var t:=float(j)/n
			var wave:=sin(PI*t)*sin(a.x*.01+t*5.)
			curved.append(a.lerp(b,t)+delta.orthogonal().normalized()*bend*wave)
		curved.append(b)
	routes.append(curved)

func bake_trails():
	var size:=Vector2i((bounds.size/STEP).ceil())
	trails=Image.create(size.x,size.y,false,Image.FORMAT_R8)
	for line in routes:
		for i in range(1,line.size()):
			var a:=(line[i-1]-bounds.position)/STEP
			var b:=(line[i]-bounds.position)/STEP
			var box:=Rect2i(Rect2(a,Vector2.ZERO).expand(b).grow(7.)).intersection(Rect2i(Vector2i.ZERO,size))
			for x in range(box.position.x,box.end.x):
				for y in range(box.position.y,box.end.y):
					var p:=Vector2(x+.5,y+.5)
					var dist:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))*STEP
					var v:=1.-smoothstep(21.,65.,dist)
					if v>trails.get_pixel(x,y).r: trails.set_pixel(x,y,Color(v,0,0))

	# 从每处前院接到附近的小径。窄路只用于地表绘制，不影响巡路和碰撞。
	for home in homes:
		var p:Vector2=home[1]
		var nearest:=p
		var best:=540.*540.
		for line in routes:
			for i in range(1,line.size()):
				if p.distance_squared_to(line[i])>720.*720.: continue
				var q:=Geometry2D.get_closest_point_to_segment(p,line[i-1],line[i])
				var d:=p.distance_squared_to(q)
				if d>=best: continue
				var safe:=true
				var count:=ceili(sqrt(d)/16.)
				for j in range(1,count):
					var point:=p.lerp(q,float(j)/count)
					if not clear(point) or shore(point)<45.:
						safe=false
						break
				if safe:
					nearest=q
					best=d
		if nearest==p: continue
		var count:=ceili(p.distance_to(nearest)/12.)
		for i in count:
			var center:=Vector2i((p.lerp(nearest,float(i)/count)-bounds.position)/STEP)
			for x in range(-2,3):
				for y in range(-2,3):
					var cell:=center+Vector2i(x,y)
					var v:=.83*(1.-smoothstep(.48,2.5,Vector2(x,y).length()))
					if v>trails.get_pixelv(cell).r: trails.set_pixelv(cell,Color(v,0,0))
	# 院前踏土只画在陆地，不改变主路和自动巡路。
	for home in homes:
		var foot:Vector2=home[1]
		var center:=Vector2i((foot-bounds.position)/STEP)
		for x in range(-11,12):
			for y in range(-5,6):
				var cell:=center+Vector2i(x,y)
				var strength:=.84*(1.-smoothstep(.38,1.,Vector2(x/11.,y/5.).length()))
				if strength>trails.get_pixelv(cell).r: trails.set_pixelv(cell,Color(strength,0,0))

func on_path(p:Vector2)->bool:
	var cell:=Vector2i((p-bounds.position)/STEP)
	return Rect2i(Vector2i.ZERO,trails.get_size()).has_point(cell) and trails.get_pixelv(cell).r>.08

func shore(p:Vector2)->float:
	var dist:=INF
	for lake in LAKES:
		var d:=p-Vector2(lake.x,lake.y)
		if absf(d.x)>lake.z+320 or absf(d.y)>lake.w+320: continue
		dist=minf(dist,(Vector2(d.x*lake.w/lake.z,d.y).length()-lake.w))
	return dist+sin(p.x*.009)*23.+sin(p.y*.014)*15.

# 近村段沿用河谷的弯道与河宽，向北渐变到山溪。所有下游使用同一截面。
func channel(y:float)->Vector2:
	var offset:=y-valley.position.y
	var blend:=smoothstep(-440.,-40.,offset)
	var x:=lerpf(source+sin(offset*.004)*84.,Ground.river(y+gate.y)-gate.x,blend)
	var half_width:=lerpf(116.,Ground.bank(y+gate.y),blend)*smoothstep(-3430.,-3040.,y)
	return Vector2(x,half_width)

func clear(p:Vector2)->bool:
	for rect in blocks:
		if rect.has_point(p): return false
	if p.y<valley.position.y+20. and p.y> -3430.:
		var section:=channel(p.y)
		if absf(p.x-section.x)<section.y+9.: return false
	return shore(p)>5.

func exit_at(x:float)->bool:
	return x>=0. and x<8360. and absf(fposmod(x,1672.)-836.)<=64.

func title(p:Vector2)->String:
	if p.y<bounds.position.y+3240. and p.x>=bounds.end.x-8360.: return "柳津南郊"
	var nearest:=INF
	var name:=""
	for place in PLACES:
		var d:=p.distance_squared_to(place[1])
		if d<nearest:
			nearest=d
			name=place[0]
	return name
