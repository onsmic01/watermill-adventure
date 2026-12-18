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

const JADE=Color("122e2c")
const EDGE=Color("081c1d")
const GOLD=Color("e5c180")
const BRASS=Color("987345")
const LIGHT=Color("ffe5a5")

func inlay(shape:PackedVector2Array,fill:Color,rim:Color,width:=1.4):
	draw_colored_polygon(shape,fill)
	shape.append(shape[0])
	draw_polyline(shape,rim,width,true)

func jewel(p:Vector2,r:float):
	inlay([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],JADE,GOLD)
	draw_circle(p,r*.46,Color("71c7ac"),true,-1.,true)
	draw_circle(p-Vector2.ONE*r*.14,r*.16,LIGHT,true,-1.,true)

func corner():
	inlay([Vector2(13,13),Vector2(138,13),Vector2(138,25),Vector2(90,30),Vector2(65,40),Vector2(40,65),Vector2(30,90),Vector2(25,138),Vector2(13,138)],JADE,BRASS)
	for flip in [false,true]:
		var a=Vector2.DOWN if flip else Vector2.RIGHT
		var b=Vector2.RIGHT if flip else Vector2.DOWN
		var line=PackedVector2Array()
		for k in 41:
			var t=k/40.
			line.append(a*(28+102*t)+b*(20+34*t*(1.-t)*(1.-t)))
		draw_polyline(line,GOLD,1.5,true)
		for i in 4:
			var root=a*(41+15*i)+b*(27-i)
			var tip=root+a*(13-i)+b*(9-i*2)
			draw_colored_polygon([root,root+a*7+b*(7-i),tip,root+a*8+b*(2-i)],LIGHT if i==0 else GOLD)
		draw_line(a*55+b*16,a*161+b*16,BRASS,1.,true)
		draw_circle(a*163+b*16,2.3,GOLD,true,-1.,true)
	draw_arc(Vector2(75,75),39,PI,1.5*PI,40,GOLD,1.6,true)
	jewel(Vector2(31,31),13.)
	draw_circle(Vector2(46,46),2.6,LIGHT,true,-1.,true)

func frame():
	for i in [13.,15.,18.,21.,24.,26.]:
		var c=EDGE if i==13. or i==26. else JADE
		draw_rect(Rect2(i,i,1280-2*i,720-2*i),c,false,26. if i==13. else 3.)
	for i in [5.,9.,22.,25.]:
		draw_rect(Rect2(i,i,1280-2*i,720-2*i),GOLD if i==5. or i==22. else BRASS,false,1.5,true)
	for x in [0,1280]:
		for y in [0,720]:
			draw_set_transform(Vector2(x,y),0.,Vector2(1 if x==0 else -1,1 if y==0 else -1))
			corner()
	draw_set_transform(Vector2.ZERO)
	for side in [16,1264]:
		for y in range(180,541,12):
			var w=5 if y%60==0 else 2
			draw_line(Vector2(side-w,y),Vector2(side+w,y),GOLD,1.,true)
		jewel(Vector2(side,360),13.)
	for x in range(196,1085,12):
		var h=5 if (x-640)%60==0 else 2
		draw_line(Vector2(x,16-h),Vector2(x,16+h),GOLD,1.,true)
	var p=Vector2(640,35)
	draw_circle(p,31,EDGE,true,-1.,true)
	draw_circle(p,28,JADE,true,-1.,true)
	draw_arc(p,28,0,TAU,72,GOLD,1.7,true)
	draw_arc(p,23,0,TAU,72,BRASS,1.,true)
	for i in 8:
		var a=Vector2.UP.rotated(i*PI/4.)
		var tip=p+a*(32 if i==0 else (26 if i%2==0 else 16))
		for signum in [-1,1]:
			draw_colored_polygon([p,tip,p+a*5+a.orthogonal()*signum*4],LIGHT if signum==1 else BRASS)
	jewel(p,5.)
	inlay([Vector2(414,693),Vector2(439,672),Vector2(841,672),Vector2(866,693),Vector2(844,711),Vector2(436,711)],JADE,GOLD,1.7)
	jewel(Vector2(442,692),7.)
	jewel(Vector2(838,692),7.)
	label(Vector2(640,692),"M 收起       R 河湾       J 东岸       G 小镇",16)


