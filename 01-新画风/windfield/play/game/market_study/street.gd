extends Node3D
const Shop=preload("res://market_study/shop.gd")
# Door sills in town space, in the original four-shop sheet order.
const Inn=preload("res://market_study/tavern.gd")
const RowShop=preload("res://market_study/southeast.gd")
# One straight NE-SW axis. All three entrance anchors satisfy x+z=72.
const DOORS=[Vector2(300,-144),Vector2(255.5,-183.5),Vector2(230.5,-158.5),Vector2(214,-142)]
const LANES=[
	Vector4(210,-132,218,-138),Vector4(218,-138,259.5,-179.5),
	Vector4(259.5,-179.5,264,-179.5),Vector4(264,-179.5,273,-179.5),
	Vector4(218,-138,214,-142),Vector4(234.5,-154.5,230.5,-158.5),
	Vector4(259.5,-179.5,255.5,-183.5),Vector4(253.14,-173.14,249.14,-177.14),
	Vector4(213.65,-133.65,209.65,-137.65),
	Vector4(289,-133,300,-144),Vector4(297,-141,302.3,-142.7)]
# Centre lines in metres, shared by the ground, grass, map and footsteps.
const PATHS=[
	Vector4(214,-142,218,-138),Vector4(218,-138,226,-149),
	Vector4(226,-149,234.5,-154.5),Vector4(234.5,-154.5,230.5,-158.5),
	Vector4(234.5,-154.5,246,-161),Vector4(246,-161,257,-160),
	Vector4(257,-160,268,-159),Vector4(246,-161,247,-172),
	Vector4(247,-172,249.14,-177.14),Vector4(247,-172,255.5,-183.5),
	Vector4(251,-177.4,261,-178),Vector4(261,-178,271,-176),
	Vector4(240,-157.6,236,-148),Vector4(218,-138,210,-132),
	Vector4(258,-160,258,-166.6)]
const HALF_WIDTH=1.68
const LAWNS=[
	Vector4(252,-169,262,-170),Vector4(239,-163,242,-166),
	Vector4(227,-141,231,-145),Vector4(242,-152,248,-155),
	Vector4(256,-156.8,261,-156.45)]
const RADII=[4.45,2.12,1.42,1.58,1.18]

func near_line(p:Vector2,line:Vector4)->float:
	return Geometry2D.get_closest_point_to_segment(p,Vector2(line.x,line.y),Vector2(line.z,line.w)).distance_to(p)

var shops:Array[Shop]=[]
var garden=preload("res://market_study/garden.gd").new()

func install(land,chart):
	var yards=PackedVector4Array()
	for i in DOORS.size():
		var shop:Shop=Inn.new() if i==0 else RowShop.new()
		shop.anchor=DOORS[i]
		add_child(shop)
		shop.build(i,land)
		shops.append(shop)
		yards.append(shop.bounds)
	for j in 2:
		var mat=land.mats[j]
		mat.set_shader_parameter("shop_yards",yards)
		mat.set_shader_parameter("shop_lanes",PackedVector4Array(LANES))
		mat.set_shader_parameter("street_open",true)
		mat.set_shader_parameter("market_paths",PackedVector4Array(PATHS))
		mat.set_shader_parameter("path_half_width",HALF_WIDTH)
		mat.set_shader_parameter("lawns",PackedVector4Array(LAWNS))
		mat.set_shader_parameter("lawn_radius",PackedFloat32Array(RADII))
	land.mats[0].set_shader_parameter("shop_sills",PackedVector2Array(DOORS))
	add_child(garden)
	garden.install(land)
	chart.street=self
	chart.queue_redraw()

func slide(start:Vector2,dest:Vector2)->Vector2:
	if start==dest: return dest
	for shop in shops:
		if start.distance_squared_to(shop.anchor)<620.:
			dest=shop.slide(start,dest)
	return garden.slide(dest)

# Footstep surface follows the road mask, ignoring only the feathered verge.
func paved(p:Vector2)->bool:
	if not Rect2(186,-217,141,157).has_point(p): return false
	if Rect2(207,-187,68,58).has_point(p):
		for line in PATHS:
			if near_line(p,line)<HALF_WIDTH: return true
		for i in LAWNS.size():
			if near_line(p,LAWNS[i])<RADII[i]-.32: return false
	var q=(p-Vector2(260,-120)).rotated(-.23)
	var a=q.abs()
	var radius=maxf(maxf(a.x,a.y),(a.x+a.y)*sqrt(.5))
	if radius>=31. and radius<=42.: return true
	if absf(q.x+1.55)<8.4 and q.y< -36. and q.y> -65.: return true
	if absf(q.x)<16. and absf(q.y+70.5)<13.: return true
	var row=Vector2(p.x-p.y-397.,p.x+p.y-72.)*sqrt(.5)
	if absf(row.x)<35.5 and absf(row.y-1.)<12.5: return true
	if Geometry2D.get_closest_point_to_segment(p,Vector2(261,-175),Vector2(265,-156)).distance_to(p)<7.8: return true
	for shop in shops:
		var b=shop.bounds
		var d=p-Vector2(b.x,b.y)
		if shop.kind==0:
			var u=(d.x+d.y)/1.5933
			if absf(u)<11.5 and absf(d.x-u)<7.15: return true
		else:
			var v=d.rotated(PI/4.).abs()
			if v.x<b.z+3.5 and v.y<b.w+3.5: return true
	for l in LANES:
		if Geometry2D.get_closest_point_to_segment(p,Vector2(l.x,l.y),Vector2(l.z,l.w)).distance_to(p)<4.45: return true
	return false

func can_land(point:Vector2)->bool:
	for shop in shops:
		if point.distance_squared_to(shop.anchor)<620. and not shop.allowed(point,0.): return false
	return garden.slide(point).is_equal_approx(point)

func track(hero,p:Vector2,clock:float,wind:float,dt:float):
	for shop in shops: shop.track(hero,p,clock,wind,dt)
	garden.track(hero,p,clock,wind)

# Blend just the four buildable pads into the existing meadow. No grading
# reaches the plaza, guild foundation or existing roads.
static func level(img:Image,offset:Vector2,cell:float):
	for pad in [Vector4(300,-150,13,10),Vector4(247,-184,13,13),Vector4(228,-164,10,10),Vector4(210,-146,11,11)]:
		var center=Vector2(pad.x,pad.y)
		var half=Vector2(pad.z,pad.w)
		var first=Vector2i((center-half-Vector2.ONE*6.+offset)/cell)
		var last=Vector2i((center+half+Vector2.ONE*6.+offset)/cell)
		for j in range(first.y,last.y):
			for i in range(first.x,last.x):
				var at=Vector2(i,j)*cell-offset
				var edge=((at-center).abs()-half).max(Vector2.ZERO).length()
				if edge>=6.: continue
				var c=img.get_pixel(i,j)
				c.r=lerpf(7.8,c.r,smoothstep(0.,6.,edge))
				img.set_pixel(i,j,c)





