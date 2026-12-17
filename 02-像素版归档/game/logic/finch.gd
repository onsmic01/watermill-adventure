extends Sprite2D
const Ink=preload("res://logic/pixel_ink.gd")
const COLORS={"#":"292435","b":"3e647a","c":"689baf","w":"fff6d6","y":"d59e5e","r":"bd6047","o":"ffb457","l":"6d4150","p":"ff9a94","d":"a73b59","s":"eed6a7"}
const BIRD=[
"......###...",
".....#ccb#..",
"....#wbc##o.",
"##..#bcooo#.",
"#cb#bbcyys#.",
".#cccswws#..",
"..##bssy#...",
"....####....",
".....l.l...."]
const WINGS=[
	[".##...",".#c#..",".#wc#.","..#wc#","..#cb#","...#b#"],
	["......","......","......","##....","#c##..",".#cb#."],
	["......","......","......","......","..#b#.",".#cc#.",".#wb#.",".#b#..","..#..."],
	["......","......","......","......",".#cc#.","..#wb#","...##."]]
const HEART=[".dd.dd.","dpwdppd","dpppppd",".dpppd.","..dpd..","...d..."]
var art:=Ink.new(Vector2i(28,28),Vector2i(14,21),COLORS)
var mode:="away"
var age:=0.
var start:=Vector2.ZERO
var target:=Vector2.ZERO
var last:=-1
var perched:=false

func _ready():
	texture=ImageTexture.create_from_image(art.img)
	offset=Vector2(0,-7)
	scale=Vector2.ONE*2.5
	z_index=3050
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://logic/pixel_filter.gdshader")
	material=mat
	hide()

func reset():
	mode="away"
	age=0.
	perched=false
	last=-1
	hide()

func update(scene,dt:float):
	age+=dt
	var s=scene.sprite
	var sign_dir:float=-1. if s.flip_h else 1.
	var want:bool=not scene.inside and s.state=="sit" and s.age>1.38 and scene.weather.rain<.22
	var to_hand:Vector2=Vector2(sign_dir,1.)*s.art.palm*2.5
	if scene.inside:
		reset()
		return
	if want and mode=="away":
		mode="fly"
		var hand:Vector2=scene.hero.position+to_hand
		start=hand+Vector2(sign_dir*255,-152)
		position=start
		flip_h=sign_dir>0
		age=0.
		show()
	if not want and mode in ["fly","perch"]:
		mode="leave"
		start=position
		flip_h=not flip_h
		target=start+Vector2(-1 if flip_h else 1,-.56)*449
		age=0.
		perched=false
	if mode=="away": return
	var t:float=scene.time
	var joy:=0
	match mode:
		"fly":
			target=scene.hero.position+to_hand
			var u:=clampf(age/1.45,0.,1.)
			var path:=1.-pow(1.-u,1.65)
			position=start.lerp(target,path)+Vector2(0,-27*sin(PI*u)+sin(u*TAU*3)*8*sin(PI*u))
			if u>=1.:
				mode="perch"
				age=0.
				perched=true
				scene.sounds.play_fx("chirp",.95)
		"perch":
			position=scene.hero.position+to_hand
			var loop:=fposmod(age,6.)
			if loop>.22 and loop<1.42:
				joy=1+int((loop-.22)*3.4)
		"leave":
			var u:=clampf(age/1.6,0.,1.)
			position=start.lerp(target,u)+Vector2(0,-39*sin(PI*u)+sin(u*PI*8)*8)
			if u>=1.:
				reset()
				return
	var frame:=3 if perched else int(t*19.)%3
	var peck:=perched and fposmod(age,3.7)>3.27
	var key:=hash([frame,joy,peck])
	if last==key: return
	last=key
	art.clear()
	art.stamp(Vector2(-6,-9),BIRD)
	if peck:
		art.line(Vector2(2,-7),Vector2(3,-7),"b")
		art.line(Vector2(2,-6),Vector2(3,-6),"#")
	art.stamp(Vector2(-6,-10),WINGS[frame])
	if joy: art.stamp(Vector2(-2,-15-joy),HEART)
	texture.update(art.img)
