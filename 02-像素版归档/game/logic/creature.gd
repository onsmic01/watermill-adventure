extends Node2D
const Rules=preload("res://logic/rules.gd")
const Ink=preload("res://logic/pixel_ink.gd")
const NAMES=["嫩芽史莱姆","余烬史莱姆","晶簇史莱姆","稻草陪练"]
var MAX_HP:Array=Rules.monsters.hp
var WALK_SPEED:Array=Rules.monsters.speed
const THEME=[
	["132f32","185546","22845a","54bb60","95e66b","d5ff95"],
	["411e35","823740","bf4833","ed7341","ffae51","ffe397"],
	["1c244b","324784","3978be","48bee6","88edff","c4fffc"],
	["3d2834","77422c","ac6943","de984d","f5ba68","ffe0a2"]]
static var frames:Dictionary={}
var doll:=Sprite2D.new()
var kind:=0
var sovereign:=false
var home:=Vector2.ZERO
var hp:=0
var max_hp:=0
var mode:="rest"
var age:=0.
var local_time:=0.
var wait:=0.
var alert:=false
var freeze:=0.
var flash:=0.
var shown:=0.
var respawn:=0.
var knock:=Vector2.ZERO
var goal:=Vector2.ZERO
var origin:=Vector2.ZERO
var jump:=0.
var last_frame:=-1
var last_think:=0.
var waypoint:=Vector2.ZERO
var seed_index:=0

func setup(species:int,at:Vector2,serial:int):
	kind=species
	home=at
	max_hp=MAX_HP[kind]
	seed_index=serial
	add_child(doll)
	doll.scale=Vector2.ONE*2.5
	doll.offset=Vector2(0,-14)
	doll.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var sharp=ShaderMaterial.new()
	sharp.shader=preload("res://logic/pixel_filter.gdshader")
	doll.material=sharp
	z_as_relative=false
	reset()

func reset():
	position=home
	mode="rest"
	age=0.
	wait=.71+fposmod(seed_index*.437,1.7)
	hp=max_hp
	alert=false
	flash=0.
	shown=0.
	respawn=0.
	freeze=0.
	jump=0.
	knock=Vector2.ZERO
	goal=home
	local_time=fposmod(seed_index*7.12,6.3)
	last_think=0.
	waypoint=home
	visible=true
	pose()

static func art(kind_id:int,bob:int,eyes:int)->ImageTexture:
	var key:=Vector3i(kind_id,bob,eyes)
	if frames.has(key): return frames[key]
	var palette={"#":"242036","w":"fffbea","i":"f0ffff","p":"ffb4a5","r":"df6462","d":"993750","f":"fce982","o":"e58f4e","n":"714354","g":"35673b","t":"8ecf54","l":"caef76","a":"79dcff","b":"4576ac","j":"32435c"}
	for n in 6: palette[str(n)]=THEME[kind_id][n]
	var ink=Ink.new(Vector2i(40,40),Vector2i(20,34),palette)
	if kind_id==3:
		ink.stamp(Vector2(-13,-31),[
			"...........rr#............",
			"........###34###..........",
			".......#45554543#.........",
			"......#4543345453#........",
			"......#4533343543#........",
			".....#222222222221#.......",
			"....#dddrrrrrrrddd#.......",
			"..##445555555555443##.....",
			".#3444344344444344443#....",
			"..#111234444444332111#....",
			".....#244444434443#.......",
			".....#34##4444##43#.......",
			".....#34##4ro4##43#.......",
			".....#24344rr44432#.......",
			"......#2342112342#........",
			"..#....#123443211#...#....",
			".#43####ddrrrrrrrd###44#..",
			"#555432rrddrdrddd2245554#.",
			".#552213344r34332112255#..",
			"#43####2434334442####344#.",
			"...#..#353dhhh353#...#....".replace("hhh","rrr"),
			"......#342rowor53#........",
			".....#4352rowor534#.......",
			".....#3344drrr4334#.......",
			".....#134434334432#.......",
			".....#33##2112##34#.......",
			"......##..#32#..##........",
			"..........#32#............",
			".........##31##...........",
			"........#322122#..........",
			"........########.........."])
	else:
		var w:=10.6-bob*.51
		var h:=14+bob
		for y in h:
			var f:float=(y+.5)/h
			var half:=roundi(w*sqrt(maxf(0.,1.-pow((f-.64)/.646,2.))))
			if y==0: half=3
			if y==h-1: half=7
			for x in range(-half,half+1):
				var shade:=4
				if x>half*.35 or f>.63: shade=3
				if x>half*.74 or f>.79: shade=2
				if x>half*.88 or f>.92: shade=1
				if f<.43 and x<0: shade=5
				if absi(x)>=half-1: shade=1
				if absi(x)==half or y in [0,h-1]: shade=0
				ink.dot(Vector2(x,y-h),str(shade))
		var center:=Vector2(0,-floorf(h*.46))
		ink.stamp(Vector2(-7,-h+3),["..ww.",".wii.","wi..."])
		for x in [-4,3]:
			var eye:=center+Vector2(x,-1)
			if eyes==1: ink.stamp(eye,["...","##."])
			elif eyes==2: ink.stamp(eye,["#.#",".#.","#.#"])
			else: ink.stamp(eye,["##","w#","##"])
		ink.box(center+Vector2(-6,2),2,1,"p")
		ink.box(center+Vector2(5,2),2,1,"p")
		ink.stamp(center+Vector2(-1,1),["#.#",".#."] if eyes!=2 else ["###","#r#"])
		match kind_id:
			0:
				ink.stamp(Vector2(-6,-h-5),[".###....####.","#ltgg#.#lttg#","#gttgg#gttgg#",".###ggg###...",".....#g#.....",".....#g#....."])
			1:
				ink.stamp(Vector2(-4,-h-6),[".....#...","....#3#..","...#34#..",".##3543#.",".#345542#","#3455542#",".#44442#."])
			2:
				ink.stamp(Vector2(-6,-h-6),["......#......",".....#i#.....",".##.#ia4#.##.",".#i#ia44##i#.",".#4ai44ba44#.","..#4abbb4b#..","...#bbb###..."])
	var tex=ImageTexture.create_from_image(ink.img)
	frames[key]=tex
	return tex

func pose():
	z_index=int(position.y)
	var bob:=roundi(sin(local_time*4.2))
	if mode=="wind": bob=-3
	if mode=="jump": bob=3
	if mode=="land": bob=-2
	if freeze>0.: bob=0
	var eyes:=1 if fposmod(local_time,3.5)<.12 else 0
	if flash>.038: eyes=2
	if kind==3: bob=0
	var frame:=bob*4+eyes+20
	if frame!=last_frame:
		doll.texture=art(kind,bob,eyes)
		last_frame=frame
	doll.position=Vector2(0,-jump)
	doll.modulate=Color("a8f4ff") if freeze>0 else Color.WHITE
	doll.rotation=0.
	if flash>0:
		doll.rotation=sin(flash*36.)*.17
		doll.modulate=Color(1.8,1.4,1.4)
	queue_redraw()

func _draw():
	var size:=1.-clampf(jump/155.,0.,.48)
	draw_set_transform(Vector2.ZERO,0.,Vector2(size,size*.28))
	draw_circle(Vector2.ZERO,26.,Color("20362b68"))
	draw_circle(Vector2.ZERO,19.,Color("1a263a45"))
	draw_set_transform(Vector2.ZERO)
	if freeze>0:
		for i in 3:
			var p:=Vector2(-18+i*19,-41-i%2*6)
			draw_rect(Rect2(p-Vector2(5,1),Vector2(10,2)),Color("b0f9ff"))
			draw_rect(Rect2(p-Vector2(1,5),Vector2(2,10)),Color("e4ffff"))
	if sovereign:
		corona()
		return
	if kind==3 or not (shown>0 or alert): return
	var at:=Vector2(-24,-64-jump)
	draw_rect(Rect2(at-Vector2(2,2),Vector2(52,9)),Color("29263c"))
	draw_rect(Rect2(at,Vector2(48.*hp/max_hp,5)),Color("7cefff" if freeze>0 else "ff8276"))


func corona():
	var core:=Vector2(0,-31)
	for radius in [34,38]:
		draw_arc(core,radius,0,TAU,64,Color("e9ba557a"),1.,true)
	for j in 9:
		var angle:=TAU*j/9.+local_time*.4
		var p:=core+Vector2.from_angle(angle)*36.
		draw_circle(p,2.2,Color("ffdf8a"))
	for j in 5:
		var angle:=PI*(1.02+.24*j)
		var p:=core+Vector2.from_angle(angle)*(43.+2.*sin(local_time*3.+j))
		var h:=10. if j==2 else 7.
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*h,p+Vector2.RIGHT*5,p+Vector2.DOWN*h,p+Vector2.LEFT*5]),Color("35ede4"))
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*h,p+Vector2.LEFT*5,p+Vector2.DOWN*h]),Color("2662ad"))
		draw_line(p+Vector2.UP*h,p+Vector2.LEFT*5,Color("fffcd9"),1.6)
