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
const Grid=preload("res://logic/jiangnan_grid.gd")
var points:=PackedVector2Array()
var miles:=PackedFloat32Array()
var finish:Vector2
var stream:float
var wild:=preload("res://logic/hinterland.gd").new()
var ground:RefCounted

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
	wild.setup(self)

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
	return Grid.allows(p)

func building_at(p:Vector2)->bool:
	# 北林矿口与河谷共用门前边界。木屋按底边固定，向上缩短占地。
	return Rect2(0,-559.5,252.75,214.5).has_point(p) or Rect2(at(830.)-Vector2(193.5,335.5),Vector2(385.5,193.5)).has_point(p)

func city_at(world:Vector2)->bool:
	return Rect2(city_origin(),Grid.SIZE).has_point(world)

func bridge_at(p:Vector2)->bool:
	for bridge in wild.bridges:
		if absf(p.y-bridge.y)<35. and absf(p.x-bridge.x)<160.: return true
	return absf(p.y-sample(p.x).x)<35. and absf(p.x-stream)<160.

func allows(town:bool,p:Vector2)->bool:
	if town:
		if p.y>=Grid.SIZE.y-16. and p.y<Grid.SIZE.y: return wild.exit_at(p.x)
		return town_floor(p)
	if not wild.bounds.grow(-18.).has_point(p) or city_at(p+GATE): return false
	if p.x>=finish.x and p.y<finish.y+1490. and not wild.exit_at(p.x-finish.x): return false
	# 村内深处使用原河谷系统，边缘留给步行交接。
	if wild.valley.grow(-80.).has_point(p) and (p.x< -120. or p.y>930.): return false
	if not wild.clear(p): return false
	if ground and wild.valley.grow(-20.).has_point(p) and not ground.allows(p+GATE): return false
	return dry_land(p)

# 旧版不能通过新增的两座桥，迁移时仍按当时的水域和建筑判断。
func legacy_land(p:Vector2)->bool:
	if p.x<0. or p.x>finish.x or p.y<finish.y-1394. or p.y>930.: return false
	if Rect2(0,570,35,111).has_point(p): return false
	if finish.x-p.x<950. and p.y>finish.y+456.: return false
	return dry_land(p,true)

func dry_land(p:Vector2,legacy:=false)->bool:
	var line:=sample(p.x)
	var dy:=p.y-line.x
	var stream_x:=p.x-stream+sin(p.y*.019)*19.+sin(p.y*.007)*36.
	if absf(stream_x)<104.:
		if legacy and absf(dy)>35.: return false
		if not legacy and not bridge_at(p): return false
	var pond:=smoothstep(12320.,12700.,line.y)*(1.-smoothstep(13900.,14280.,line.y))
	if absf(dy-276.-27.*sin(p.x*.012))+11.<pond*135.: return false
	var west:=finish.x-p.x
	if west>=0. and west<390. and absf(dy-212.)+maxf(west-40.,0.)*.31<116.: return false
	return not building_at(p)

func city_origin()->Vector2:
	return GATE+finish-Vector2(0,1412)

func local_point(world:Vector2)->Vector2:
	return world-(city_origin() if city_at(world) else GATE)

func traversable(world:Vector2)->bool:
	return allows(city_at(world),local_point(world))

func valid(data:Variant)->bool:
	if not data is Array or data.size()!=3 or not data[0] is bool: return false
	for n in [data[1],data[2]]:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return false
	return allows(data[0],Vector2(data[1],data[2]))
