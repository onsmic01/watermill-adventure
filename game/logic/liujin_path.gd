extends RefCounted
# 道路按弧长计量。控制点只描述形状，统一归一到三倍柳津宽度。
const LENGTH=15048.
const GATE=Vector2(1668,-364)
const SHAPE=[
	Vector2(0,0),Vector2(590,-390),Vector2(1320,-495),Vector2(1850,-1000),
	Vector2(2590,-1240),Vector2(3170,-1120),Vector2(4020,-1630),
	Vector2(4700,-2460),Vector2(5390,-2540),Vector2(5950,-2870),
	Vector2(6360,-2870),Vector2(6740,-2870),Vector2(7350,-3060),
	Vector2(8070,-3750),Vector2(8650,-3860),Vector2(9100,-3600),
	Vector2(9890,-3940),Vector2(10480,-4680),Vector2(11250,-4720),
	Vector2(11880,-5150),Vector2(12560,-5530),Vector2(13450,-5600)]
# 仅登记实体建筑的落地范围。染坊晒布、庭院花木和路边小物不参与碰撞。
const BUILDINGS=[
	# 东区书院月门、桂园池岸和茶市
	Rect2(5016,0,920,707),Rect2(6090,0,938,707),Rect2(5936,0,154,343),
	Rect2(7050,0,1296,380),Rect2(7330,381,966,338),
	Rect2(6556,877,1790,460),
	# 南街五条巷道对齐石板路
	Rect2(0,2032,792,507),Rect2(878,2032,1600,507),
	Rect2(2564,2032,780,507),Rect2(3344,2025,835,508),
	Rect2(4266,2025,1550,508),Rect2(5898,2025,790,508),
	Rect2(6688,2035,802,450),Rect2(7563,2035,783,262),
	Rect2(7563,2297,270,167),Rect2(8140,2297,206,167),
	Rect2(252,150,230,210),Rect2(469,270,250,162),Rect2(700,382,299,156),
	Rect2(992,483,261,149),Rect2(1231,100,205,228),Rect2(1845,0,235,426),
	Rect2(1750,463,325,214),Rect2(2290,0,535,420),Rect2(2840,126,353,316),
	Rect2(3110,525,169,193),Rect2(3420,236,186,314),Rect2(3880,0,658,383),
	Rect2(4770,236,193,314),
	Rect2(0,930,762,431),Rect2(920,932,405,430),Rect2(1330,995,250,366),
	Rect2(1650,930,472,432),Rect2(2452,940,520,422),Rect2(3082,962,466,400),
	Rect2(3665,945,362,418),Rect2(4060,966,480,397),Rect2(4708,936,308,426)]
const POND=[Vector2(372,390),Vector2(688,318),Vector2(1040,291),
	Vector2(1440,338),Vector2(1510,522),Vector2(1320,691),Vector2(905,751),
	Vector2(655,660),Vector2(405,684)]
var garden_water:=PackedVector2Array(POND)
var points:=PackedVector2Array()
var miles:=PackedFloat32Array()
var finish:Vector2
var stream:float

func _init():
	var curve:=Curve2D.new()
	curve.bake_interval=6
	for i in SHAPE.size():
		var d:Vector2=(SHAPE[mini(i+1,SHAPE.size()-1)]-SHAPE[maxi(i-1,0)])*.15
		curve.add_point(SHAPE[i],-d,d)
	var scale:=LENGTH/curve.get_baked_length()
	points=curve.get_baked_points()
	var total:=0.
	for i in points.size():
		points[i]*=scale
		if i: total+=points[i].distance_to(points[i-1])
		miles.append(total)
	finish=points[-1]
	stream=6360*scale

func at(distance:float)->Vector2:
	var i:=clampi(miles.bsearch(distance),1,points.size()-1)
	return points[i-1].lerp(points[i],inverse_lerp(miles[i-1],miles[i],clampf(distance,0.,miles[-1])))

func sample(x:float)->Vector2:
	# 单调的横坐标允许用二分法查出路心高度和累计里程。
	var a:=0
	var b:=points.size()-1
	while b>a+1:
		var mid:=(a+b)>>1
		if points[mid].x<x: a=mid
		else: b=mid
	var t:=inverse_lerp(points[a].x,points[b].x,clampf(x,0.,finish.x))
	return Vector2(lerpf(points[a].y,points[b].y,t),lerpf(miles[a],miles[b],t))

func town_floor(p:Vector2)->bool:
	if not Rect2(0,18,8346,2789).has_point(p): return false
	if p.y>1480 and p.y<1768:
		return (p.x>=784 and p.x<=887) or (p.x>=5780 and p.x<=5900)
	for footprint in BUILDINGS:
		if footprint.has_point(p): return false
	if p.x<1520 and Geometry2D.is_point_in_polygon(p,garden_water):
		# 荷园廊桥与东西两座亭台之间的走廊。
		return Rect2(466,398,240,61).has_point(p) or Rect2(704,496,325,65).has_point(p) or Rect2(1030,573,204,77).has_point(p) or Rect2(1290,300,94,246).has_point(p)
	return true

func building_at(p:Vector2)->bool:
	# 北林矿口与河谷共用门前边界。木屋按底边固定，向上缩短占地。
	return Rect2(0,-559.5,252.75,214.5).has_point(p) or Rect2(at(830.)-Vector2(193.5,335.5),Vector2(385.5,193.5)).has_point(p)

func allows(town:bool,p:Vector2)->bool:
	if town: return town_floor(p)
	if p.x<0. or p.x>finish.x: return false
	var line:=sample(p.x)
	var dy:=p.y-line.x
	# 沿两侧林地自由探索，水体依照地表着色器的溪流、长塘和西口河湾判断。
	# 仅在底图外沿收边，路心到花地之间没有距离限制。
	if p.y<finish.y-1394. or p.y>930.: return false
	if Rect2(0,570,35,111).has_point(p): return false
	var stream_x:=p.x-stream+sin(p.y*.019)*19.+sin(p.y*.007)*36.
	if absf(stream_x)<104. and absf(dy)>35.: return false
	var pond:=smoothstep(12320.,12700.,line.y)*(1.-smoothstep(13900.,14280.,line.y))
	if absf(dy-276.-27.*sin(p.x*.012))+11.<pond*135.: return false
	var west:=finish.x-p.x
	if west<390. and absf(dy-212.)+maxf(west-40.,0.)*.31<116.: return false
	if west<950. and p.y>finish.y+456.: return false
	return not building_at(p)

func city_origin()->Vector2:
	return GATE+finish-Vector2(0,1412)

func local_point(world:Vector2)->Vector2:
	return world-(city_origin() if world.x>=city_origin().x else GATE)

func traversable(world:Vector2)->bool:
	return allows(world.x>=city_origin().x,local_point(world))

func valid(data:Variant)->bool:
	if not data is Array or data.size()!=3 or not data[0] is bool: return false
	for n in [data[1],data[2]]:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return false
	return allows(data[0],Vector2(data[1],data[2]))
