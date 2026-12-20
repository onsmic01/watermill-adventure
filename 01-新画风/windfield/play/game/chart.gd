extends Node2D
const Plots=preload("res://plots.gd")
const ORIGIN=Vector2(214,571)
const SCALE=1.16
const PAGE=Vector2(1280,720)
var destinations:Dictionary={}
const INK=Color("263c33")
const PAPER=Color("fff5d7")
var player:Vector2
var heading:Vector2
var sites=0
var markers=true
var pen=SystemFont.new()
func _ready():
	ordered_trees.sort_custom(func(a,b): return a[1]<b[1])
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pen.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	pen.font_weight=600
var magnification:=1.
var pan:=Vector2.ZERO
var guild_art:Texture2D
var street
var extra_trees:Array=[]
var ruins:Array=[]
var ordered_trees:=Forest.active_roots()

func xy(p:Vector2)->Vector2: return (ORIGIN+p*SCALE)*magnification+pan
func world_at(page:Vector2)->Vector2: return ((page-pan)/magnification-ORIGIN)/SCALE

func label(p:Vector2,t:String,n:int,destination:Vector2):
	var extent:=pen.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n)
	destinations[Rect2(p-extent*.5,extent).grow(4.)]=destination
	var at=p+Vector2(-extent.x*.5,n*.32)
	draw_string_outline(pen,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,5,Color("1b382deb"))
	draw_string(pen,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,PAPER)
const Forest=preload("res://forest.gd")
const LABEL_OFFSET=Vector2(0,35)

# Draw the live planting plan from north to south. The map is flat, so use
# the projected pixel scale on both axes and anchor each sprite at its root.
func draw_grove():
	var unit:float=Forest.FIRST_EDITION_UNIT.x*SCALE*magnification
	for spot in ordered_trees:
		var foot:=xy(Forest.root_at(spot))
		var radius:float=Forest.ART[spot[2]-1][2].x*unit*spot[3]*.42
		draw_set_transform(foot,0.,Vector2(1.,.52))
		draw_circle(Vector2.ZERO,radius,Color("244e392d"),true,-1.,true)
	draw_set_transform(Vector2.ZERO)
	for spot in ordered_trees:
		var art:Array=Forest.ART[spot[2]-1]
		var scale_factor:float=unit*spot[3]
		var corner:Vector2=xy(Forest.root_at(spot))-art[1]*scale_factor
		draw_texture_rect(art[0],Rect2(corner,art[2]*scale_factor),false)

	for tree in extra_trees:
		var scale_factor:float=unit*tree[3]
		var corner:Vector2=xy(tree[0])-tree[2]*scale_factor
		draw_texture_rect(tree[1],Rect2(corner,tree[1].get_size()*scale_factor),false)

func _draw():
	destinations.clear()
	if markers: draw_grove()
	if street:
		street.homes.draw_on(self)
		street.East.draw_on(self,street.garden.art[street.garden.WELL])
		var rim=PackedVector2Array()
		for i in 9:
			rim.append(xy(street.garden.rim(Vector2(38.6,38.6*tan(PI/8.)).rotated(i*PI/4.))))
		draw_polyline(rim,Color("a9a79a"),6.5*SCALE*magnification,true)
		for lane in street.LANES:
			draw_line(xy(Vector2(lane.x,lane.y)),xy(Vector2(lane.z,lane.w)),Color("a9a79a"),4.*SCALE*magnification,true)
		for j in street.LAWNS.size():
			var bed=street.LAWNS[j]
			draw_line(xy(Vector2(bed.x,bed.y)),xy(Vector2(bed.z,bed.w)),Color("77994f"),2.*street.RADII[j]*SCALE*magnification,true)
		for lane in street.paths:
			draw_line(xy(Vector2(lane.x,lane.y)),xy(Vector2(lane.z,lane.w)),Color("d5c8ab"),2.*street.HALF_WIDTH*SCALE*magnification,true)
		for i in [1,2,3,0]:
			var shop=street.shops[i]
			var rect:Rect2i=shop.art_region
			var k:float=shop.unit*SCALE*magnification
			var corner:Vector2=xy(shop.anchor)+(Vector2(rect.position)-shop.origin)*k
			draw_texture_rect(shop.texture_for(i),Rect2(corner,Vector2(rect.size)*k),false)
	if guild_art:
		var unit:=SCALE*magnification*preload("res://guild.gd").M
		var origin:=xy(preload("res://guild.gd").CENTER)
		var size:=Vector2.ONE*26.*unit
		draw_texture_rect(guild_art,Rect2(origin-size*.5-Vector2(0,3.716*unit),size),false)
	for i in Plots.SITES.size():
		if not (Plots.AVAILABLE & (1<<i)): continue
		var q=xy(Vector2(Plots.SITES[i].x,Plots.SITES[i].y))
		var a:Vector2=q+[Vector2(-72,19),Vector2(40,36),Vector2(38,-39)][i]
		draw_line(q,a,INK,2.5,true)
		draw_line(q,a,PAPER,1.,true)
		draw_circle(q,5,INK)
		draw_circle(q,3,Color("edab4a") if sites&(1<<i) else PAPER)
		label(a+Vector2(0,14 if i==1 else -13),["西岸","草甸","高地"][i]+(" · 地基" if sites&(1<<i) else ""),16,Vector2(Plots.SITES[i].x,Plots.SITES[i].y))
	label(xy(Vector2(260,-120))+Vector2(0,68),"冒险者小镇",18,Vector2(260,-120))
	label(xy(Vector2(7,-320))+Vector2(60,0),"北部河谷",18,Vector2(7,-320))
	label(xy(Vector2(244,-370)),"东部高原",18,Vector2(244,-370))
	label(xy(Vector2(236,-261))+Vector2(4,40),"湖心洲",17,Vector2(236,-261))
	label(xy(Vector2(137,-351)),"曲谷",17,Vector2(137,-351))
	label(xy(Vector2(566,-255))+Vector2(12,-17),"望风崖",18,Vector2(566,-255))
	label(xy(Vector2(607,-196)),"长风原",18,Vector2(607,-196))
	label(xy(Vector2(619,-290)),"东缓坡",16,Vector2(619,-290))
	label(xy(Vector2(158,-13))+Vector2(-9,28),"东岸岔路",17,Vector2(158,-13))
	label(xy(Vector2(-6,11))+Vector2(-125,-111),"河湾",17,Vector2(-6,11))
	label(xy(Forest.GLADE)+LABEL_OFFSET,"古橡林",18,Forest.GLADE)
	for site in ruins:
		var pin:=xy(site[0])
		draw_circle(pin,6.,INK)
		draw_circle(pin,4.,Color("ffd277"))
		if markers:
			destinations[Rect2(pin-Vector2.ONE*9.,Vector2.ONE*18.)]=site[2]
			if magnification>=1.85: label(pin+Vector2(0,-17),site[1],15,site[2])
	if markers:
		draw_player(self,xy(player),heading)

static func draw_player(canvas:CanvasItem,p:Vector2,dir:Vector2):
	var d:=dir.normalized()
	canvas.draw_circle(p,13.,INK,true,-1.,true)
	canvas.draw_circle(p,11.3,PAPER,true,-1.,true)
	canvas.draw_circle(p,9.6,Color("b74629"),true,-1.,true)
	canvas.draw_colored_polygon(PackedVector2Array([p+d*18,p-d*6+d.orthogonal()*6,p-d*2,p-d*6-d.orthogonal()*6]),PAPER)

# This layer stays outside the rounded map clip and never pans or scales.
class Frame extends Node2D:
	var pen:SystemFont
	var magnification:=1.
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
		var center=Vector2(25,25)
		for i in 4:
			var a=Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
			var b=a.orthogonal()
			var loop=PackedVector2Array()
			for side in [-1.,1.]:
				for k in 33:
					var t=k/32. if side<0. else 1.-k/32.
					loop.append(center+.8*(a*6.+side*b*4.).bezier_interpolate(a*16.+side*b*10.,a*20.+side*b*3.,a*21.,t))
			draw_polyline(loop,INNER,1.3,true)
			draw_circle(center+a*12.8,1.2,PALE,true,-1.,true)
		for i in 4:
			var a=Vector2.RIGHT.rotated(i*PI*.5)
			var b=a.orthogonal()
			var path=PackedVector2Array()
			for k in 65:
				var t=k/64.
				path.append(center+.8*(b*-20.).bezier_interpolate(a*13.-b*11.,a*13.+b*11.,b*20.,t))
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

	func _draw():
		for x in [0,1280]:
			for y in [0,720]:
				var axis=Vector2(-1 if x else 1,-1 if y else 1)
				draw_set_transform(Vector2(x,y),0.,axis)
				corner()
				draw_set_transform(Vector2.ZERO)
		var tab=PackedVector2Array([Vector2(333,690),Vector2(355,669),Vector2(925,669),Vector2(947,690)])
		draw_colored_polygon(tab,BASE)
		draw_polyline(tab,INNER,1.2,true)
		var keys="%.2f×    滚轮缩放    左键拖动 / 点击传送    右键复位    M / Esc 收起"%magnification
		var width=pen.get_string_size(keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		draw_string(pen,Vector2(640-width*.5,688),keys,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("edd19b"))
