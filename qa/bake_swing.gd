extends SceneTree
# Three continuous pixel silhouettes, reflected and quarter-turned on an
# integer grid. The grip is inside the fist, never a separately rotated hand.
const Ink=preload("res://logic/pixel_ink.gd")
const STRAIGHT=[
	".eeee...........",
	"eLLLLhe...eeee..",
	"eLLllheeeesssse.",
	"eLlllhssssssspe.",
	"ellllhpssspppe..",
	".ehhheppppeee...",
	"..eeeeeeee......"]
const TILT=[
	".eeee..........",
	"eLLLLhe........",
	"eLLllhhee......",
	"eLlllhssseee...",
	"elllhsssssssee.",
	".ehhhppsssssse.",
	"..eeeeeppsssse.",
	".......eeeppe..",
	"..........ee..."]
const DIAGONAL=[
	".eeee........",
	"eLLLLe.......",
	"eLLllhe......",
	"eLllhhse.....",
	"ellhhssse....",
	".ehhssssse...",
	"..eepisssse..",
	"....epssssse.",
	".....epsssse.",
	"......epsspe.",
	".......eeee.."]
# Angles are specified in sixteenths of a turn. Index 5 is contact.
const ARM=[-.1,-.6,-1.,-.89,-.49,0.,.51,.88,1.,.90,.52,.16]
const BLADE=[-.06,-.58,-1.,-.92,-.5,0.,.51,.86,1.,.90,.51,.12]
const POWER=[.18,.68,1.,1.,1.,1.,1.,1.,1.,.91,.56,.17]
const PALETTE={"e":"512e39","L":"ffe1c8","l":"f0d9b9","h":"ad806a","s":"ffdbc3","p":"e6a38d","i":"ffdbc3","a":"a4f6ff","w":"ffffff","b":"2a2f55","g":"d7ae70","t":"61dcf999","u":"8dfaff44","v":"ffffffbb"}
const SIZE=88
var pen=Ink.new(Vector2i(SIZE,SIZE),Vector2i(44,44),PALETTE)

func rotate_pixel(p:Vector2i,q:int)->Vector2i:
	match q:
		1: return Vector2i(-p.y,p.x)
		2: return -p
		3: return Vector2i(p.y,-p.x)
	return p

func frame(d:int,combo:int,f:int):
	pen.clear()
	var sign_dir:float=-1. if combo==1 else 1.
	if d>=3 and combo!=2: sign_dir*=-1.
	var facing:=PI*.5-d*PI*.25
	var guard:float=[.34,.34,.31,-.59,-.31][d]
	var rest:float=[1.85,1.90,1.57,1.10,1.22][d]
	var angle:=lerp_angle(rest,facing+sign_dir*ARM[f]*(1.13 if combo==2 else .83),POWER[f])
	var blade:=lerp_angle(guard,facing+sign_dir*BLADE[f]*(2.27 if combo==2 else 1.43),POWER[f])
	var slot:=posmod(roundi(angle*8./PI),16)
	var q:=int((slot+1)/4.)%4
	var offset:=posmod(slot+1,4)-1
	var index:=absi(offset)
	var rows:Array=[STRAIGHT,TILT,DIAGONAL][index]
	var flip:= -1 if offset<0 else 1
	var grip:Vector2i=[Vector2i(10,0),Vector2i(9,4),Vector2i(7,7)][index]
	grip.y*=flip
	var hand:=Vector2(rotate_pixel(grip,q))
	var axis:=Vector2.from_angle(blade)
	var cross:=axis.orthogonal()
	var tip:=hand+axis*28.
	var trail:float=[0.,0.,0.,.17,.54,1.,.92,.54,.19,0.,0.,0.][f]
	if trail>0.:
		for j in 22:
			var t:=j/21.
			var at:=tip.rotated(-sign_dir*t*trail*1.14)*(1.-.10*t)
			pen.box(at,2,2,"u" if t>.55 else "t")
			if t<.31: pen.dot(at,"v")
	pen.line(hand-axis*3,hand+axis*3,"b",2)
	pen.line(hand+axis*3,tip,"a",2)
	pen.line(hand+axis*3,tip,"w")
	pen.line(hand+axis*3-cross*3,hand+axis*3+cross*3,"b",2)
	pen.line(hand+axis*3-cross*2,hand+axis*3+cross*2,"g")
	for y in rows.size():
		for x in rows[y].length():
			var key:String=rows[y][x]
			if key==".": continue
			var p:=rotate_pixel(Vector2i(x-2,(y-3)*flip),q)
			pen.dot(Vector2(p),key)

func _init():
	var sheet=Image.create(12*SIZE,15*SIZE,false,Image.FORMAT_RGBA8)
	for d in 5:
		for combo in 3:
			for f in 12:
				frame(d,combo,f)
				sheet.blit_rect(pen.img,pen.bounds,Vector2i(f,d*3+combo)*SIZE)
	var result=sheet.save_png("res://assets/people/swing.png")
	print("SWING_SHEET ",result)
	quit(result)
