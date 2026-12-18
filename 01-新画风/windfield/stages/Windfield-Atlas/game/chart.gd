extends Node2D
const Plots=preload("res://plots.gd")
const River=preload("res://river.gd")
const PAPER=preload("res://vellum.png")
const TOWN=preload("res://hamlet.png")
const SEPIA=Color("422810")
const IVORY=Color("ffedbc")
const RED=Color("943923")
const GREEN=Color("34544c")
const ORIGIN=Vector2(387,444)
const SCALE=1.87
var player:Vector2
var heading:Vector2
var sites=0
var markers=true
var pen=SystemFont.new()
var rng=RandomNumberGenerator.new()
func _ready():
	pen.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun","Microsoft YaHei"])
	pen.font_weight=600
func xy(p:Vector2)->Vector2: return ORIGIN+p*SCALE
func label(p:Vector2,t:String,n:int=19,ink:Color=SEPIA):
	var baseline=p+Vector2(-pen.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x*.5,n*.32)
	draw_string_outline(pen,baseline,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,4,Color("f6daa4ca"))
	draw_string_outline(pen,baseline,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,1,ink)
	draw_string(pen,baseline,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,ink)
func circle(p,r,c,w):
	draw_arc(p,r,0,TAU,90,c,w,true)
func polygon(points,col):
	draw_colored_polygon(PackedVector2Array(points),col)
func compass(p:Vector2):
	for r in [29.,33.,43.,45.]: circle(p,r,SEPIA,.97)
	for i in 64:
		var d=Vector2.UP.rotated(TAU*i/64.)
		draw_line(p+d*34,p+d*(42 if i%4==0 else 37),SEPIA,.9,true)
	for j in [1,0]:
		for i in range(j,8,2):
			var d=Vector2.UP.rotated(i*PI/4)
			var tip=p+d*(55 if j==0 else 35)
			for s in [-1,1]:
				var side=p+d*8+d.orthogonal()*s*(7 if j==0 else 4)
				polygon([p,side,tip],(RED if i==0 else GREEN) if s==1 else IVORY)
				draw_polyline(PackedVector2Array([p,side,tip,p]),SEPIA,.94,true)
	draw_circle(p,6,SEPIA)
	draw_circle(p,3.6,IVORY)
	label(p+Vector2(0,-64),"北",17)
func water():
	var trace=PackedVector2Array()
	var left=PackedVector2Array()
	var right=PackedVector2Array()
	for j in range(-224,145):
		var v=River.section(j)
		var q=xy(Vector2(v.x,j))
		trace.append(q)
		var w=v.y*SCALE+1.7+rng.randf_range(-.55,.55)
		left.append(q-Vector2(w,0))
		right.append(q+Vector2(w,0))
	draw_polyline(trace,Color("4b877d3f"),24,true)
	var strip=left.duplicate()
	var reverse=right.duplicate()
	reverse.reverse()
	strip.append_array(reverse)
	polygon(strip,Color("589393"))
	for side in [left,right]:
		draw_polyline(side,Color("eddeb4"),3.6,true)
		draw_polyline(side,Color("3e5c50"),1.32,true)
	for j in range(2,trace.size()-5,3):
		var dx=Vector2(rng.randf_range(-3.,3.),0.)
		draw_line(trace[j]+dx,trace[j+2]+dx,Color("d4efdbad"),rng.randf_range(.65,1.36),true)
func road(points:Array,width:float=5.8):
	var pts=PackedVector2Array()
	for i in range(1,points.size()):
		var a=Vector2(points[i-1][0],points[i-1][1])
		var b=Vector2(points[i][0],points[i][1])
		var n=ceili(a.distance_to(b)/1.65)
		for k in n: pts.append(xy(a.lerp(b,float(k)/n))+Vector2(rng.randf_range(-.36,.36),rng.randf_range(-.41,.41)))
	pts.append(xy(Vector2(points[-1][0],points[-1][1])))
	draw_polyline(pts,Color("b88e4970"),width+6.,true)
	draw_polyline(pts,Color("875c36"),width+1.6,true)
	draw_polyline(pts,Color("f8d89a"),width,true)
	for j in range(1,pts.size()-2,3):
		draw_line(pts[j],pts[j+1],Color("b87342"),1.,true)
func pine(p:Vector2,h:float):
	draw_line(p,p-Vector2(0,h),SEPIA,1.35,true)
	for j in range(4):
		var a=p-Vector2(0,h*(.16+.16*j))
		var w=h*(.27-.039*j)
		polygon([a-Vector2(w,0),a-Vector2(.09*h,h*.34),a+Vector2(w,0),a+Vector2(0,1)],Color("485b3a"))
		draw_line(a-Vector2(.09*h,h*.31),a-Vector2(.8*w,0),Color("9e9b58"),1.45,true)
func cluster(p:Vector2,count:int):
	for j in count:
		var a=p+Vector2(rng.randf_range(-31,31),rng.randf_range(-11,11))
		var h=rng.randf_range(9,23)
		draw_line(a-Vector2(6,0),a+Vector2(8,0),Color("60452c9c"),.83,true)
		pine(a,h)
func _draw():
	rng.seed=9814
	draw_texture_rect(PAPER,Rect2(0,0,1280,720),false)
	for a in [Vector2(274,285),Vector2(447,252),Vector2(548,324),Vector2(601,495),Vector2(786,372),Vector2(546,519),Vector2(1003,301),Vector2(310,552)]:
		cluster(a,rng.randi_range(7,15))
	water()
	road([[-96,38],[-78,25],[-55,27],[-37,22],[-16,17],[-6,12],[-9,4],[8,-1],[12,-5],[9,-13],[27,-16],[47,-27],[60,-29],[70,-27],[84,-28],[101,-31],[115,-25],[130,-16],[144,-10],[158,-13],[172,-21],[181,-38],[181,-55],[172,-79],[176,-96],[190,-113],[209,-118],[224,-118],[260,-120],[313,-119]])
	road([[261,-164],[260,-120],[260,-77]],4.)
	for i in 3:
		var q=xy(Vector2(Plots.SITES[i].x,Plots.SITES[i].y))
		var a=[Vector2(273,466),Vector2(475,487),Vector2(445,358)][i]
		draw_line(q,a,SEPIA,1.2,true)
		draw_circle(q,5,SEPIA)
		draw_circle(q,3.15,RED if sites&(1<<i) else IVORY)
		label(a+Vector2(0,-14),["西岸","草甸","高地"][i]+(" · 地基" if sites&(1<<i) else ""),20)
	var gate=xy(Vector2(260,-120))
	draw_texture_rect(TOWN,Rect2(gate-Vector2(81,92),Vector2(162,108)),false)
	label(gate+Vector2(76,39),"冒险者小镇",23,Color("582412"))
	var fork=xy(Vector2(158,-13))
	draw_circle(fork,5,SEPIA)
	draw_circle(fork,3,IVORY)
	label(fork+Vector2(-10,28),"东岸岔路",19)
	label(Vector2(284,345),"河 湾",21,GREEN)
	compass(Vector2(939,449))
	label(Vector2(615,181),"风 吹 原",38,Color("482c1b"))
	for s in [-1,1]:
		var p=Vector2(615+s*91,181)
		draw_line(p,p+Vector2(59*s,0),SEPIA,1.25,true)
		polygon([p+Vector2(-5,0),p+Vector2(0,-4),p+Vector2(5,0),p+Vector2(0,4)],RED)
	if markers:
		var p=xy(player)
		var d=heading.normalized()
		circle(p,13,IVORY,4.)
		circle(p,13,RED,2.2)
		draw_circle(p,9.4,Color("9c311e"))
		polygon([p+d*18,p-d*6+d.orthogonal()*6,p-d*2,p-d*6-d.orthogonal()*6],Color("fff4d4"))
	label(Vector2(665,558),"M 收起   ·   R 河湾   ·   J 东岸   ·   G 小镇",18)

