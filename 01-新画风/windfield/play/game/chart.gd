extends Node2D
const Plots=preload("res://plots.gd")
const ORIGIN=Vector2(288,478)
const SCALE=2.44
const INK=Color("263c33")
const PAPER=Color("fff5d7")
var player:Vector2
var heading:Vector2
var sites=0
var markers=true
var pen=SystemFont.new()
func _ready():
	pen.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	pen.font_weight=600
func xy(p:Vector2)->Vector2: return ORIGIN+p*SCALE
func label(p:Vector2,t:String,n:int=18):
	var at=p+Vector2(-pen.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x*.5,n*.32)
	draw_string_outline(pen,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,5,Color("1b382deb"))
	draw_string(pen,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,PAPER)
func _draw():
	for i in Plots.SITES.size():
		if not (Plots.AVAILABLE & (1<<i)): continue
		var q=xy(Vector2(Plots.SITES[i].x,Plots.SITES[i].y))
		var a:Vector2=[Vector2(150,497),Vector2(362,544),Vector2(357,375)][i]
		draw_line(q,a,INK,2.5,true)
		draw_line(q,a,PAPER,1.,true)
		draw_circle(q,5,INK)
		draw_circle(q,3,Color("edab4a") if sites&(1<<i) else PAPER)
		label(a+Vector2(0,14 if i==1 else -13),["西岸","草甸","高地"][i]+(" · 地基" if sites&(1<<i) else ""),16)
	label(xy(Vector2(260,-120))+Vector2(0,136),"冒险者小镇",21)
	label(xy(Vector2(158,-13))+Vector2(-9,28),"东岸岔路",17)
	label(Vector2(166,326),"河湾",17)
	if markers:
		var p=xy(player)
		var d=heading.normalized()
		draw_circle(p,13.,INK,true,-1.,true)
		draw_circle(p,11.3,PAPER,true,-1.,true)
		draw_circle(p,9.6,Color("b74629"),true,-1.,true)
		draw_colored_polygon(PackedVector2Array([p+d*18,p-d*6+d.orthogonal()*6,p-d*2,p-d*6-d.orthogonal()*6]),PAPER)
	frame()

const BASE=Color("050302")
const GOLD=Color("f2c574")
const INNER=Color("ce9a48")

func star(p:Vector2,r:float):
	var points:=PackedVector2Array()
	for i in 8:
		var v=Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2==0 else .35)
		points.append(p+Vector2(v.x*.73,v.y))
	draw_colored_polygon(points,GOLD)

const PALE=Color("ffdf98")
const SHADE=Color("522d0e")
const TURN=104.
const RADIUS=89.5

# Lay both strands along the same rounded rail, alternating which goes over.
func rail(s:float,side:float)->Vector2:
	var arc=PI*.25*RADIUS
	var u=absf(s)
	var gap=(5.5+1.4*(1.-smoothstep(90.,132.,u)))*cos(PI*5.*minf(u/132.,1.))
	var r=RADIUS+side*gap
	var p=Vector2(TURN+maxf(0.,u-arc),TURN-r)
	if u<arc:
		p=Vector2(TURN,TURN)-Vector2.from_angle(PI*.25+u/RADIUS)*r
	return p if s>=0. else Vector2(p.y,p.x)

func thread(path:PackedVector2Array,color:Color,over:bool):
	if over: draw_polyline(path,SHADE,4.2,true)
	draw_polyline(path,color,1.45,true)

func corner():
	for side in [-1.,1.]:
		var path=PackedVector2Array()
		for k in range(-264,265): path.append(rail(k*.5,side))
		var color=GOLD if side<0. else INNER
		thread(path,color,false)
		draw_line(path[0],Vector2(path[0].x,360),color,1.25,true)
		draw_line(path[-1],Vector2(640,path[-1].y),color,1.25,true)
	for i in 10:
		var path=PackedVector2Array()
		var side=1. if i%2==0 else -1.
		for k in range(-9,10): path.append(rail(-118.8+26.4*i+k*.5,side))
		thread(path,GOLD if side<0. else INNER,true)
	# Tiny lozenges follow the tangent of each woven eye.
	for i in range(-4,5):
		if i==0: continue
		var s=i*26.4
		var p=rail(s,0.)
		var a=(rail(s+1.,0.)-p).normalized()
		var b=a.orthogonal()
		var r=6. if i%2==0 else 3.
		draw_polyline(PackedVector2Array([p-a*r,p-b*2.5,p+a*r,p+b*2.5,p-a*r]),PALE,1.,true)
		if i%2==0: draw_circle(p,1.,GOLD,true,-1.,true)
	# A second set of diagonally oriented loops wraps the original knot.
	var arcs=[]
	var center=Vector2(22,22)
	for i in 4:
		var a=Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
		var b=a.orthogonal()
		var loop=PackedVector2Array()
		for side in [-1.,1.]:
			for k in 33:
				var t=k/32. if side<0. else 1.-k/32.
				loop.append(center+(a*6.+side*b*4.).bezier_interpolate(a*16.+side*b*10.,a*20.+side*b*3.,a*21.,t))
		draw_polyline(loop,INNER,1.3,true)
		draw_circle(center+a*16.,1.2,PALE,true,-1.,true)
	for i in 4:
		var a=Vector2.RIGHT.rotated(i*PI*.5)
		var b=a.orthogonal()
		var path=PackedVector2Array()
		for k in 65:
			var t=k/64.
			path.append(center+(b*-20.).bezier_interpolate(a*13.-b*11.,a*13.+b*11.,b*20.,t))
		thread(path,PALE if i%2==0 else GOLD,false)
		# Redraw the upper strand once all strands are in place.
		arcs.append(path)
	for i in 4:
		thread(arcs[i].slice(12,22),PALE if i%2==0 else GOLD,true)
	star(center,6.)
	for i in 2:
		var p=Vector2(54,9)
		if i: p=Vector2(p.y,p.x)
		star(p,3.5)

func frame():
	for x in [0,1280]:
		for y in [0,720]:
			var axis=Vector2(-1 if x else 1,-1 if y else 1)
			draw_set_transform(Vector2(x,y),0.,axis)
			corner()
			draw_set_transform(Vector2.ZERO)
	var tab=PackedVector2Array([Vector2(450,690),Vector2(469,671),Vector2(811,671),Vector2(830,690)])
	draw_colored_polygon(tab,BASE)
	draw_polyline(tab,INNER,1.2,true)
	var keys="M  /  Esc     收起地图"
	var width=pen.get_string_size(keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	draw_string(pen,Vector2(640-width*.5,690),keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("edd19b"))






