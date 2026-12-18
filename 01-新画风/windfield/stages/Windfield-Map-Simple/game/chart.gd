extends Node2D
const Plots=preload("res://plots.gd")
const ORIGIN=Vector2(360,455)
const SCALE=2.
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
		var a:Vector2=[Vector2(249,465),Vector2(432,504),Vector2(411,359)][i]
		draw_line(q,a,INK,2.5,true)
		draw_line(q,a,PAPER,1.,true)
		draw_circle(q,5,INK)
		draw_circle(q,3,Color("edab4a") if sites&(1<<i) else PAPER)
		label(a+Vector2(0,-13),["西岸","草甸","高地"][i]+(" · 地基" if sites&(1<<i) else ""),16)
	label(xy(Vector2(260,-120))+Vector2(0,111),"冒险者小镇",21)
	label(xy(Vector2(158,-13))+Vector2(-9,28),"东岸岔路",17)
	label(Vector2(256,333),"河湾",17)
	if markers:
		var p=xy(player)
		var d=heading.normalized()
		draw_circle(p,13.,INK,true,-1.,true)
		draw_circle(p,11.3,PAPER,true,-1.,true)
		draw_circle(p,9.6,Color("b74629"),true,-1.,true)
		draw_colored_polygon(PackedVector2Array([p+d*18,p-d*6+d.orthogonal()*6,p-d*2,p-d*6-d.orthogonal()*6]),PAPER)
	label(Vector2(652,572),"M 收起     R 河湾     J 东岸     G 小镇",16)
