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
const TOWN_WAYS=[
	Rect2(0,1379,4991,65),Rect2(785,1340,100,455),Rect2(100,1790,4800,62),
	Rect2(796,862,72,532),Rect2(2148,852,69,550),Rect2(32,850,4950,52),
	Rect2(145,675,63,195),Rect2(2180,570,45,300),Rect2(4050,681,260,200)]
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

func allows(town:bool,p:Vector2)->bool:
	if town:
		for box in TOWN_WAYS:
			if box.has_point(p): return true
		return false
	if p.x<0. or p.x>finish.x: return false
	var dy:=p.y-sample(p.x).x
	if absf(p.x-stream)<158: return absf(dy)<35.
	return absf(dy)<90.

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
