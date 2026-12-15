extends Node2D
# Low meadow plants sit below the actors. Each patch is culled independently.
const G=preload("res://logic/ground.gd")
const SHEET=preload("res://assets/environment/meadow.png")
const REGIONS=[
	Rect2(12,100,340,196),Rect2(374,78,339,222),Rect2(730,85,342,216),Rect2(1101,55,334,258),
	Rect2(22,412,316,265),Rect2(376,436,317,224),Rect2(744,439,310,224),Rect2(1123,390,279,296),
	Rect2(6,782,345,235),Rect2(361,823,353,158),Rect2(730,813,341,185),Rect2(1102,764,330,255)]
var scatter:=RandomNumberGenerator.new()
var sectors:Dictionary={}
var trails:Image

class Patch extends Node2D:
	var pieces:Array=[]
	func _draw():
		for item in pieces:
			var rect:Rect2=item[1]
			if item[2]:
				draw_set_transform(rect.get_center(),0.,Vector2(1.,.21))
				draw_circle(Vector2(0,rect.size.y*1.64),rect.size.x*.41,Color("33271844"))
				draw_circle(Vector2(0,rect.size.y*1.79),rect.size.x*.32,Color("27182936"))
				draw_set_transform(Vector2.ZERO)
			if item[0] in [4,5]:
				var foot:=rect.position+rect.size*Vector2(.5,1.)
				var dx:=foot.x-G.river(foot.y)
				if absf(dx)<G.bank(foot.y)+7.:
					var w:=rect.size.x
					var start:=.06 if absf(dx)<70. else (-1.16 if dx<0. else 1.43)
					draw_set_transform(foot-Vector2(0,w*.12),0,Vector2(1.,.37))
					draw_arc(Vector2.ZERO,w*.52,start,start+2.92,22,Color("cdfffee0"),2.8,true)
					draw_arc(Vector2.ZERO,w*.63,start+.3,start+1.31,12,Color("ceffffa0"),2.4,true)
					draw_arc(Vector2.ZERO,w*.63,start+1.51,start+1.85,6,Color("ceffffdc"),2.3,true)
					draw_set_transform(Vector2.ZERO)
			if item[3]:
				draw_set_transform(Vector2(rect.get_center().x,0),0,Vector2(-1.,1.))
				rect.position.x=-rect.size.x*.5
			draw_texture_rect_region(SHEET,rect,REGIONS[item[0]],Color(1.22,1.16,1.08,1.24) if item[0]<4 else Color.WHITE)
			if item[3]: draw_set_transform(Vector2.ZERO)

func detail(id:int,p:Vector2,width:float,shade:=true,flip:=false):
	var sector:=Vector2i((p/480.).floor())
	if not sectors.has(sector):
		var tile:=Patch.new()
		tile.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(tile)
		sectors[sector]=tile
	var size:Vector2=REGIONS[id].size*(width/REGIONS[id].size.x)
	sectors[sector].pieces.append([id,Rect2(p-size*Vector2(.5,1.),size),shade,flip])

func flowers(p:Vector2,id:int,width:float,count:int):
	for n in count:
		var offset:=Vector2(scatter.randf_range(-.63,.63),scatter.randf_range(-.22,.22))*width if n else Vector2.ZERO
		detail(id,p+offset,width*scatter.randf_range(.84,1.30),true,scatter.randf()<.5)

func creek():
	for side in [-1,1]:
		var y:=G.WORLD.position.y+5.
		while y<G.WORLD.end.y:
			var size:=scatter.randf_range(31.,65.)
			y+=size*scatter.randf_range(.39,.84)
			if y>415. and y<664. or absf(y-1443.)<79.: continue
			var p:=Vector2(G.river(y)+side*(G.bank(y)+scatter.randf_range(-14,7)),y)
			detail(4 if scatter.randf()<.58 else 5,p,size,true,scatter.randf()<.5)
			if scatter.randf()<.39:
				detail(7 if scatter.randf()<.21 else scatter.randi_range(0,3),p+Vector2(side*size*.6,6.),size*.76)
	# Submerged stones are separated from the banks and stay clear of both crossings.
	for y in range(-1050,2180,133):
		if y>375 and y<695 or abs(y-1445)<110: continue
		var pos:=Vector2(G.river(y)+scatter.randf_range(-61,58),y)
		detail(5,pos,scatter.randf_range(28.,62.),true,scatter.randf()<.5)

	detail(5,Vector2(752,338),45)
	detail(5,Vector2(783,353),36,true,true)

func village():
	detail(11,Vector2(430,342),119)
	detail(6,Vector2(334,494),87,false,true)
	detail(6,Vector2(1051,463),68,false)
	detail(6,Vector2(406,948),76,false,true)
	detail(10,Vector2(1169,440),109)
	detail(10,Vector2(1266,440),109)
	detail(10,Vector2(1363,440),109)
	for i in 3:
		var x:=1169.+i*89.
		detail(9 if i!=1 else 8,Vector2(x,467),88)
		detail(8 if i!=1 else 9,Vector2(x-5,506),91,true,true)
	for a in [[553,488,0,42],[494,478,2,41],[429,412,1,45],[520,377,0,39],[386,330,2,35],
		[569,698,2,51],[629,743,1,42],[515,751,0,46],[133,566,1,48],[214,586,2,50],
		[983,475,0,45],[996,422,1,36],[972,605,2,46],[1112,501,0,37],[1389,537,1,39],
		[1120,708,1,52],[1181,688,0,42],[1274,665,1,49],[1430,760,3,45],[390,781,0,33],
		[963,745,3,44],[1032,788,2,46],[428,940,1,42],[103,818,2,47],[208,414,0,34]]:
		flowers(Vector2(a[0],a[1]),a[2],a[3],3)
	detail(5,Vector2(475,486),58)
	detail(4,Vector2(964,697),49)

func setup(paths:Image):
	trails=paths
	scatter.seed=72105
	creek()
	for i in 1460:
		var p:=G.WORLD.position+G.WORLD.size*Vector2(scatter.randf(),scatter.randf())
		if absf(p.x-G.river(p.y))<G.bank(p.y)+38.: continue
		if Rect2(280,279,1125,530).has_point(p): continue
		if trails.get_pixelv(Vector2i((p-G.WORLD.position)/6.)).r>.12: continue
		var id:=scatter.randi_range(0,3)
		if id==3 and p.y>0: id=scatter.randi_range(0,2)
		flowers(p,id,scatter.randf_range(23,46),scatter.randi_range(1,3))
	village()
