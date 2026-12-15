extends Node2D
const Rules=preload("res://logic/rules.gd")
const POINTS=[Vector2(-482,800),Vector2(345,1655),Vector2(2060,945),Vector2(773,508),Vector2(1680,-680)]
const TITLES=["西原风碑","南径花碑","东野潮碑","水车村桥","星落矿井"]
const TINT=[Color("a6ffdb"),Color("ffb4c8"),Color("85eaff")]
const TRACKS=[
	[Vector2(-135,-86),Vector2(98,-145),Vector2(166,12)],
	[Vector2(154,-75),Vector2(-115,-147),Vector2(-155,46),Vector2(84,118)],
	[Vector2(-140,110),Vector2(103,98),Vector2(-102,-101),Vector2(114,-144),Vector2(0,0)]]
var scene:Node
var cfg:Dictionary=Rules.data.beacons
var lit:=[false,false,false]
var tracks:Array=[]
var active:=-1
var step:=0
var left:=0.
var cooldown:=0.
var bloom:=0.

func setup(s):
	scene=s
	z_index=-2670
	for i in 3:
		var track:Array[Vector2]=[]
		for delta in TRACKS[i]:
			var spot:Vector2=POINTS[i]+delta
			if not s.ground.allows(spot):
				var cell:Vector2i=s.ground.nearest_cell(spot)
				if cell!=s.ground.INVALID: spot=Vector2(cell)*s.ground.CELL
			track.append(spot)
		tracks.append(track)

func reset():
	active=-1
	lit=[false,false,false]
	cooldown=0.
	bloom=0.
	show()

func valid(data:Variant)->bool:
	if not data is Array or data.size()!=3: return false
	for b in data:
		if not b is bool: return false
	return true

func ready_to_travel(i:int)->bool:
	return i==3 or (i>=0 and i<3 and lit[i])

func free_to_travel()->bool:
	return not scene.inside and active<0 and scene.battle.heat<=0. and scene.battle.down<=0. and not scene.sprite.is_busy()

func travel(i:int):
	if not ready_to_travel(i) or not free_to_travel(): return
	scene.cancel_trip()
	scene.flourishes.clear()
	scene.bird.reset()
	scene.battle.indoors(false)
	scene.battle.guard=1.5
	scene.hero.position=POINTS[i]
	scene.hero.z_index=int(POINTS[i].y)
	scene.cam.position=POINTS[i]-Vector2(0,34)
	scene.follow(0.)
	scene.cam.force_update_scroll()
	scene.marker_until=0.
	scene.has_pointer=false
	scene.hover=-1
	scene.sprite.play("cheer",scene.facing)
	scene.flourishes.shimmer(POINTS[i],32,Color("a3faff"))
	scene.battle.say("已抵达   ·   "+TITLES[i])
	scene.tone(784)

func start(i:int):
	if active>=0: return
	if lit[i]:
		scene.atlas.open(i)
		return
	active=i
	step=0
	left=cfg.seconds[i]
	scene.tone(391)
	scene.battle.say("按顺序跑过发光的星印   ·   按住 Shift 奔跑",2.)

func cast():
	var b=scene.battle
	if lit.count(true)<3:
		b.say("点亮三座星碑可领悟春潮   ·   Tab 查看地图")
		return
	if cooldown>0. or b.down>0. or (scene.inside and not scene.mine.active): return
	cooldown=cfg.cooldown
	bloom=.65
	var p:Vector2=scene.hero.position
	var heal:=mini(int(cfg.heal),int(Rules.player.hp)-b.health)
	b.health+=heal
	if heal>0: b.floating(p-Vector2(0,99),"+"+str(heal),Color("8dffce"))
	b.ring(p,cfg.radius,Color("7affcb"))
	scene.flourishes.shimmer(p-Vector2(0,34),23,Color("a2ffde"))
	for f in b.foes:
		if f.hp>0 and f.kind!=3 and f.position.distance_to(p)<=cfg.radius and (scene.room if scene.inside else scene.ground).clear_line(p,f.position):
			f.freeze=maxf(f.freeze,cfg.freeze)
	scene.sounds.play_fx("ice",.8,-8.)

func update(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	bloom=maxf(0.,bloom-dt)
	visible=not scene.inside or bloom>0.
	queue_redraw()
	if active<0: return
	left-=dt
	if left<=0. or scene.inside or scene.battle.down>0.:
		active=-1
		if not scene.inside: scene.battle.say("星印消散   ·   回到星碑按 G 重试")
		return
	var p:Vector2=tracks[active][step]
	if scene.hero.position.distance_to(p)>39.: return
	scene.flourishes.shimmer(p,12,TINT[active])
	step+=1
	scene.tone([525,600,656,675,784][step-1])
	if step<tracks[active].size(): return
	lit[active]=true
	active=-1
	scene.battle.coins+=int(cfg.coins)
	scene.relics.dust+=int(cfg.dust)
	scene.battle.say("三碑共鸣   ·   C 施放春潮！" if lit.count(true)==3 else "星碑点亮   ·   +%d 金币   +%d 星尘   ·   Tab 传送"%[cfg.coins,cfg.dust],3.4)

func gem(p:Vector2,w:float,h:float,c:Color):
	var a:=p+Vector2.UP*h
	var b:=p+Vector2.RIGHT*w
	var d:=p+Vector2.DOWN*h
	var e:=p+Vector2.LEFT*w
	draw_colored_polygon(PackedVector2Array([a,b,d,e]),c.darkened(.41))
	draw_colored_polygon(PackedVector2Array([a,p,d,e]),c)
	draw_colored_polygon(PackedVector2Array([a,p,e]),c.lightened(.52))
	draw_polyline(PackedVector2Array([a,b,d,e,a]),Color("fff5cc"),1.6,true)

func shrine(i:int):
	var p:Vector2=POINTS[i]-Vector2(0,88)
	var t:float=scene.time
	var c:Color=TINT[i] if lit[i] else TINT[i].darkened(.18)
	draw_set_transform(p,0.,Vector2(1,.46))
	draw_circle(Vector2.ZERO,70,Color("2d373955"))
	for r in [50,62]:
		draw_arc(Vector2.ZERO,r,0,TAU,40,Color(c,.8),3.,true)
	if lit[i]:
		for j in 3: draw_arc(Vector2.ZERO,75,t+j*TAU/3,t+j*TAU/3+1.3,24,c,4.,true)
	for j in 8:
		var v:=Vector2.from_angle(j*PI/4.)*56.
		draw_rect(Rect2(v-Vector2(5,5),Vector2(10,10)),c)
	draw_set_transform(p,0.,Vector2.ONE)
	for side in [-1,1]:
		var x:int=side*47
		draw_rect(Rect2(x-7,-30,14,33),Color("443543"))
		draw_rect(Rect2(x-5,-28,10,28),Color("87746f"))
		draw_rect(Rect2(x-9,-35,18,7),Color("553839"))
		draw_rect(Rect2(x-8,-34,16,3),Color("ffce81"))
		draw_rect(Rect2(x-3,-24,6,16),c)
		gem(Vector2(x,-43),5,8,c)
		for j in 3:
			var a:=Vector2(x+side*(7+j*5),-j*4)
			draw_rect(Rect2(a,Vector2(4,7+j*2)),Color("386953"))
			draw_rect(Rect2(a+Vector2(-2,-1),Vector2(5,4)),Color("b0c65b"))
	for layer in [[-41,-10,82,20],[-34,-19,68,16],[-22,-49,44,35],[-28,-55,56,11],[-19,-62,38,9]]:
		var box:=Rect2(layer[0],layer[1],layer[2],layer[3])
		draw_rect(box.grow(2),Color("39303a"))
		draw_rect(box,Color("635968"))
		draw_rect(Rect2(box.position,box.size*Vector2(.82,.75)),Color("a49a91"))
		draw_rect(Rect2(box.position,Vector2(box.size.x,3)),Color("f5d392"))
	for side in [-1,1]:
		draw_rect(Rect2(15*side-2,-44,4,25),Color("594955"))
		draw_rect(Rect2(15*side-2,-44,2,24),Color("e8c391"))
	gem(Vector2(0,-32),7,12,c)
	var at:=Vector2(0,-88+sin(t*2.)*4)
	for j in 4: draw_circle(at,24+j*6,Color(c,.07))
	match i:
		0:
			for side in [-1,1]:
				for j in 3:
					var q:=at+Vector2(side*(17+j*3),j*6-9)
					draw_line(q,q+Vector2(side*(18-j*4),-9),Color("564357"),6)
					draw_line(q,q+Vector2(side*(18-j*4),-9),c,3)
			gem(at,12,20,c)
		1:
			for j in 6:
				var q:=at+Vector2.from_angle(j*PI/3+t*.27)*16
				draw_circle(q,10,Color("5b3449"))
				draw_circle(q,8,c)
				draw_circle(q-Vector2(2,2),4,c.lightened(.4))
			gem(at,9,13,Color("ffcf66"))
		2:
			for j in 3:
				var q:=at+Vector2((j-1)*17,abs(j-1)*7)
				gem(q,8,23 if j==1 else 14,c)
			draw_arc(at,29,.28,PI-.28,20,c,3,true)
	for j in 7:
		var a:=Vector2(cos(t+j*2.4)*31,-50-fposmod(j*23+t*22,79))
		draw_rect(Rect2(a,Vector2(3,3)),c)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if bloom>0.:
		for j in 12:
			var p:Vector2=scene.hero.position+Vector2.from_angle(j*TAU/12.+bloom)*cfg.radius*(1.-bloom)
			gem(p,4,9,Color("94ffdf"))
	if scene.inside: return
	for i in 3:
		if POINTS[i].distance_to(scene.cam.position)<1150: shrine(i)
	if active<0: return
	var path:Array=tracks[active]
	var c:Color=TINT[active]
	for j in range(step,path.size()):
		var p:Vector2=path[j]
		var from:Vector2=scene.hero.position if j==step else path[j-1]
		draw_dashed_line(from,p,Color(c,.95 if j==step else .44),3.,10.)
		draw_circle(p,37,Color("22304188"))
		draw_arc(p,37,0,TAU,44,c if j==step else Color(c,.42),4.,true)
		if j==step:
			draw_circle(p,31+sin(scene.time*6)*3,Color(c,.29))
			gem(p-Vector2(0,54),10,17,c)
		draw_string(scene.font,p+Vector2(-20,9),str(j+1),HORIZONTAL_ALIGNMENT_CENTER,40,24,Color.WHITE)
