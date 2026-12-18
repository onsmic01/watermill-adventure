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
	for i in 3:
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

const BLACK=Color("090808")
const GOLD=Color("d4a352")
const INNER=Color("ad7e38")

func star(p:Vector2,r:float):
	var points:=PackedVector2Array()
	for i in 8:
		var v=Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2==0 else .35)
		points.append(p+Vector2(v.x*.73,v.y))
	draw_colored_polygon(points,GOLD)

func frame():
	var size=Vector2(1280,720)
	draw_rect(Rect2(Vector2(11,11),size-Vector2(22,22)),BLACK,false,22.)
	for x in [0,1280]:
		for y in [0,720]:
			draw_circle(Vector2(x,y),54.,BLACK,true,-1.,true)
			var axis=Vector2(-1 if x else 1,-1 if y else 1)
			draw_set_transform(Vector2(x,y),0.,axis)
			star(Vector2(14,14),8.)
			star(Vector2(28,10),3.6)
			star(Vector2(10,28),3.6)
			for i in 2:
				var r=40.+8.*i
				var inset=7.+8.*i
				var angle=asin(inset/r)
				var end=sqrt(r*r-inset*inset)
				var color=GOLD if i==0 else INNER
				draw_arc(Vector2.ZERO,r,angle,PI/2.-angle,40,color,1.25,true)
				draw_line(Vector2(end,inset),Vector2(640,inset),color,1.25,true)
				draw_line(Vector2(inset,end),Vector2(inset,360),color,1.25,true)
			draw_set_transform(Vector2.ZERO)
	var tab=PackedVector2Array([Vector2(450,698),Vector2(469,679),Vector2(811,679),Vector2(830,698)])
	draw_colored_polygon(tab,BLACK)
	draw_polyline(tab,INNER,1.2,true)
	var keys="M 收起      R 河湾      J 东岸      G 小镇"
	var width=pen.get_string_size(keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	draw_string(pen,Vector2(640-width*.5,697),keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("edd19b"))
