extends "res://logic/pixel_ink.gd"
# Head pivot at the throat. The center of the boot soles is (0,0).
const Rig=preload("res://logic/traveler_rig.gd")
var rig:=Rig.new()
const COLORS={
	"fold":"48455b",
	"pants":"363449","seam":"221c2d","boot":"935033","toe":"bd7343","skin":"ffdbc3","blush":"e6a38d","hem":"bb8f78","linen":"fae6c5","edge":"512e39",
	"#":"211923","k":"171821","y":"483039","m":"725767","u":"8b7b8c",
	"v":"afa4b4","a":"cfc9d0","b":"e7e4e1","c":"f7f5ec","w":"fffefa",
	"s":"ffe0d6","p":"ebc0b9","r":"f9bcb6","j":"cf7585","l":"9d5068",
	"E":"4c2e2e","L":"b47c61","d":"cee7b1",
	"D":"2a2f55","B":"415883","x":"5679b4","h":"749fda","t":"9ec7f7",
	"i":"c1ecff","f":"edfaff","g":"e4a565","o":"ffe7a2","n":"9e5e45",
	"q":"47629a","C":"39c6ee","A":"a4f6ff","W":"efffff","F":"61dcf999",
	"G":"8dfaff44","U":"c9ffff60","z":"aca3c5","e":"6382a4","J":"3f3458",
	"1":"34466b","2":"556897","3":"89aac6","4":"eed3a6","5":"b48462"
}


var palm:=Vector2.ZERO
var neck:=Vector2.ZERO
var finery:=0
var hair_color:=0
var cloth_color:=0
var hit:=false
const HAIRS=[
	["ad979e","cbbfc5","e5dcdc","faf6f3","fffffc"],
	["6f3349","ac5462","d67474","f29a85","ffdab2"],
	["42324c","685277","957fa3","c0b3db","ede1fb"],
	["21313e","344a60","4b6775","74969a","a9c9c2"],
	["a0674d","c98c5a","eeb86f","ffde8e","fff1bf"]]
const FABRICS=[
	["633c33","ad806a","f0d9b9","ffe1c8","fff5dc"],
	["633344","a44052","cf6063","ff9a76","ffe1ad"],
	["1e5056","296d63","41a37a","87d88e","d6f5ad"],
	["423775","604a99","9677cb","caa8e4","f8d9f5"],
	["2f476d","4069ac","56b4bd","b9f6de","efffff"]]

func colors(hair_id:int,cloth_id:int,shown:int):
	hair_color=hair_id
	cloth_color=cloth_id
	finery=shown
	for i in 5:
		ink["vabcw"[i]]=Color(HAIRS[hair_id][i])
		ink["Bxhti"[i]]=Color(FABRICS[cloth_id][i])

var breeze:=0.
var sheathed:=false
var recovery_bob:=0.
var drift:=0.
var bird_welcome:=0.

# All 16 source cells are independent, including west views.
const PARTS=preload("res://assets/people/parts.png")
const CELL=Vector2i(48,64)
const FEET=Vector2i(24,64)
const BODY=Rect2i(0,0,48,64)
static var sheet:Image
static var cache:Dictionary={}
var boots:=false
var model:=0
var west:=false
var elbow_projection:=1.
var body_only:=false # For isolated body renders and silhouette checks.
var layers:Array=[]


func _init():
	super(Vector2i(168,160),Vector2i(84,112),COLORS)
	if not sheet: sheet=PARTS.get_image()
	if not swing_sheet: swing_sheet=SWINGS.get_image()

func prepare(direction:int,clock:float):
	var flipped:=west and direction in [1,2,3]
	var index:=8-direction if flipped else direction
	var phase:=roundi(4.+4.*sin(clock*3.)) if cloth_color==4 else 0
	var key:=Vector4i((16 if boots else 0)+model*8+index,hair_color,cloth_color,phase)
	if cache.has(key):
		layers=cache[key]
		return
	layers=[]
	for n in 8:
		var part:=sheet.get_region(Rect2i(index*48,(model+n*2)*64,48,64))
		if flipped: part.flip_x()
		if boots and n>=6:
			for y in range(57,64):
				for x in 48:
					var pixel:=part.get_pixel(x,y)
					if pixel.a>0 and pixel.r>.34: part.set_pixel(x,y,Color("24648b").lerp(Color("99fff1"),pixel.r*.9))
		var is_hair:=n<2
		var dye:=hair_color if is_hair else cloth_color
		if dye>0 and n!=2 and n<6:
			var palette:Array=HAIRS[dye] if is_hair else FABRICS[dye]
			var extent:=part.get_used_rect()
			for y in range(extent.position.y,extent.end.y):
				for x in range(extent.position.x,extent.end.x):
					var c:=part.get_pixel(x,y)
					if c.a==0. or (n in [4,5] and y>=41): continue
					if n==3 and y in range(41,45) and c.g<.6: continue
					var l:=c.get_luminance()
					if l<.23: continue
					var v:=clampf((l-.28)*5.5,0.,3.99)
					if is_hair and model==1: v=clampf((l-.17)*7.2,0.,3.99)
					var color:=Color(palette[int(v)]).lerp(Color(palette[int(v)+1]),v-int(v))
					if not is_hair and dye==4: color=color.lerp(Color(FABRICS[3][int(v)]),.105*phase)
					part.set_pixel(x,y,color)
		layers.append(part)
	if cache.size()>=96: cache.clear()
	cache[key]=layers

func layer(id:int,offset:Vector2,section:=BODY):
	var at:=origin-FEET+Vector2i(offset.round())+section.position
	img.blit_rect_mask(layers[id],layers[id],section,at)

func head(at:Vector2,direction:int,blink:int,mood:String,_look:int):
	layer(2,at)
	layer(1,at)
	if direction>2 or (blink<2 and mood!="joy"): return
	var centers:Array=[[19,30],[22,33],[32]][direction]
	for x in centers:
		var eye:=at+Vector2(x-24,-43)
		box(eye-Vector2(2,1),5,4,"skin")
		line(eye+Vector2(-2,1),eye+Vector2(2,1),"edge")
		dot(eye+Vector2(-2,0),"edge")
		dot(eye+Vector2(2,0),"edge")
	if mood=="yawn": box(at+Vector2(-1+direction*3,-38),3,2,"l")

# Measure width perpendicular to each bone, even at 45 degrees.
# Paint the outline first so the elbow never has a doubled seam.
func band(a:Vector2,b:Vector2,r:float,core:String):
	var lo:Vector2i=Vector2i((a.min(b)-Vector2.ONE*r).floor())
	var hi:Vector2i=Vector2i((a.max(b)+Vector2.ONE*r).ceil())
	var delta:=b-a
	var inv:=1./maxf(.001,delta.length_squared())
	var inside:Color=ink[core]
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var v:=Vector2(x,y)-a
			var dist:float=(v-delta*clampf(v.dot(delta)*inv,0.,1.)).length_squared()
			if dist<=r*r:
				img.set_pixel(x+origin.x,y+origin.y,inside)

func limb(chain:Rig.Chain,far:bool):
	var shoulder:=chain.root
	var elbow:=chain.root.lerp(chain.tip,.52).lerp(chain.joint,elbow_projection)
	var hand:=chain.tip
	var cuff:=shoulder.lerp(elbow,.51)
	var skin:="blush" if far else "skin"
	var radius:=2.16 if model==0 else 2.35
	var sleeve:=2.85 if model==0 else 3.05
	# First draw the union of all outlines. Never stamp a closed wrist or
	# sleeve over a finished arm: its end cap would cut across the skin.
	band(shoulder,elbow,radius,"edge")
	band(elbow,hand,radius,"edge")
	band(shoulder,cuff,sleeve,"edge")
	var palm_center:=hand.round()
	band(palm_center,palm_center,2.24,"edge")
	band(shoulder,elbow,radius-.86,skin)
	band(elbow,hand,radius-.86,skin)
	band(hand,palm_center,1.48,skin)
	var axis:=(elbow-shoulder).normalized()
	band(shoulder,cuff,sleeve-.90,"linen")
	var rim:=cuff+axis*1.30
	line(rim-axis.orthogonal()*1.18,rim+axis.orthogonal()*1.18,"hem")
	dot(palm_center+Vector2.DOWN,"p")

func stride_leg(i:int,side:float,depth:float):
	var far:=i==1
	var leg:Rig.Chain=rig.legs[i]
	var socket:=leg.root
	var knee:=leg.root.lerp(leg.tip,.51).lerp(leg.joint,.18+.82*side)
	# Align the ankle and the boot opening to the same snapped texel.
	var foot:=(leg.tip+Vector2(0,Rig.BOOT)).round()
	var ankle:=foot-Vector2(0,5)
	# Foreshorten the raised knee in the screen plane, never the rig bones.
	knee.y=minf(knee.y,ankle.y-.9)
	band(socket,knee,3.95,"seam")
	band(knee,ankle,3.5,"seam")
	band(socket,knee,3.02,"pants")
	band(knee,ankle,2.58,"pants")
	if not far: band(socket+Vector2.RIGHT,knee,1.18,"fold")
	# The side-view heel occupies x=19..26 and the toe x=27..32.
	var col:=2 if side>.85 else (4 if depth<0 else 0)
	var region:=Rect2i(19,57,14,7) if col==2 else Rect2i(24 if far else 12,57,12,7)
	region.position+=Vector2i(48*col,64*model)
	var dst:=origin+Vector2i(foot)-Vector2i(4 if col==2 else (5 if far else 7),7)
	for id in [6,7]:
		var src:=region
		src.position.y+=128*id
		img.blit_rect_mask(sheet,sheet,src,dst)
	# Let the trouser leg overlap the top edge of the leather.
	band(knee.lerp(ankle,.68),ankle-Vector2.DOWN*1.8,1.58,"pants")
	if boots:
		var heel:=foot-Vector2(0,6)
		box(heel-Vector2(3,0),6,2,"C")
		box(heel-Vector2(1,1),2,3,"A")

func frost(at:Vector2,angle:float,pulse:float,length:=25.)->Vector2:
	var along:=Vector2.from_angle(angle)
	var across:=along.orthogonal()
	var start:=at+along*3
	var tip:=start+along*length
	line(start,tip,"A",2)
	line(start,tip,"W",1)
	line(start-across,tip-across,"A")
	dot(tip+along,"W")
	line(at-along*3,at+along*2,"D",2)
	line(start-across*2,start+across*2,"x",2)
	line(start-across*2,start+across*2,"i")
	dot(start,"C")
	dot(at-along*3,"D")
	if pulse<.26:
		glint(start.lerp(tip,pulse*3.7),1,"W","W")
	return tip

# Coordinates are in local pixels, facing the right half-plane. The renderer mirrors west.
# Cycle is driven by distance traveled, so a blocked actor never runs in place.
func paint(direction:int,clock:float,cycle:float,motion:float,run:float,act:String,u:float,blink:int):
	img.fill(Color(0,0,0,0))
	prepare(direction,clock)
	if cloth_color==4:
		var k:=.5+.5*sin(clock*3.)
		ink["h"]=Color("52d7be").lerp(Color("ab77ff"),k)
		ink["t"]=Color("a3f1da").lerp(Color("efb8fa"),k)
	var side:=sin(direction*PI/4.)
	var depth:=cos(direction*PI/4.)
	elbow_projection=.42+.58*side
	var sway:=sin(cycle-.38)
	var inhale:=sin(clock*2.75)
	var attack:=act in ["slash","return","finish"]
	var breath:=0. if attack else inhale*(1.-motion)
	var weight:=motion*cos(2.*cycle-lerpf(2.62,1.58,run))
	var bob:=weight*(.46+run*.37)+motion*(.53-run*.52)+breath*.36
	var lean:=motion*(.28+run*.63)*side
	var wind:float=breeze*1.8+drift-side*(1.3+motion*(2.8+run*2.1))
	var flutter:float=sin(clock*2.4)+.62*sin(clock*4.3)+motion*1.7*sin(cycle*2.-.8)
	var hip:=Vector2(-depth*sway*.66*motion,-14.55+bob+recovery_bob)
	var spine:=Vector2(lean,bob*.23)
	var neck_offset:=Vector2(0,0)
	var mood:=""
	var look:=0
	var grip:=Vector2([-6,-4,1,7,7][direction],9.6)
	var free:=Vector2([6,8,6,-5,-7][direction],8)
	var blade:float=[.34,.34,.31,-.59,-.31][direction]
	blade+=sin(clock*2.75-.6)*.046
	var armed:=not sheathed or attack
	var arm_front:=false
	var height:=0.
	var sitting:=0.
	var swing:=sway*motion*(2.8+run*1.9)
	grip+=Vector2(side*swing,-absf(swing)*.32+depth*swing*.47)
	if not armed: grip+=Vector2(-depth*.7,-.8+depth*swing*.36)
	free+=Vector2(-side*swing,depth*-swing*.63-absf(swing)*.35)
	blade+=motion*(.09*sin(cycle-.6)-.31*run)
	var strength:=smoothstep(0.,.22,u)*(1.-smoothstep(.76,1.,u))
	var arc:=sin(u*PI)
	var sparks:=false
	var strike:=swing_frame(u) if attack else 0
	var turn:=0.
	match act:
		"listen":
			look=1 if direction==0 and u<.5 else 0
			neck_offset=Vector2(1,-1)*strength
			wind-=1.3*strength
			free+=Vector2(1,-1)*strength
		"hurt":
			blink=2
			neck_offset=Vector2(-2,1)*arc
			spine.x-=arc*2.
			blade-=arc*.7
			grip.y-=arc*3.
			free.x+=arc*2.
		"fall":
			blink=2
			armed=false
			hip.y+=7.*smoothstep(0.,.26,u)
			sitting=smoothstep(0.,.21,u)
			neck_offset=Vector2(-2,1)*sitting
			free=Vector2(5,7)
			grip=Vector2(-5,7)
		"breathe":
			armed=false
			grip=grip.lerp(Vector2(-4,9),strength)
			free=free.lerp(Vector2(5,9),strength)
			var pant:=strength*(1.+.55*sin(u*PI*5.))
			hip.y+=1.6*pant
			neck_offset=Vector2(2*side,1)*pant
			if u>.19 and u<.42 or u>.63 and u<.77: blink=2
			if u>.4 and u<.69: mood="yawn"
		"rain":
			arm_front=true
			var cover:=Vector2(10,-9)+Vector2(.6*sin(u*TAU),0)
			free=free.lerp(cover,strength)
			neck_offset=Vector2(-1,1)*strength
			hip.y+=strength
			if u>.36 and u<.52: blink=2
		"catch":
			arm_front=true
			free=free.lerp(Vector2(12,2+cos(u*PI*2)),strength)
			neck_offset=Vector2(1,-1)*strength
			if u>.5 and u<.7: mood="joy"
		"brush":
			free=free.lerp(Vector2(9.,-4+sin(u*PI*2)*2),strength)
			arm_front=true
			neck_offset=Vector2(-1,1)*strength
			if u>.25 and u<.54: blink=2
			flutter+=2.*sin(u*TAU)*strength
		"yawn":
			armed=false
			arm_front=true
			grip=grip.lerp(Vector2(-10,-6),strength)
			free=free.lerp(Vector2([1,3,6,7,3][direction],-1),strength)
			if u>.16 and u<.85:
				blink=2
				mood="yawn"
			hip.y-=1.25*strength
			neck_offset.y-=strength
		"wave":
			free=free.lerp(Vector2(12+2.3*sin(u*PI*6),-3+cos(u*PI*6)),strength)
			arm_front=true
			if u>.18 and u<.78: mood="joy"
			hip.x-=strength
			neck_offset.y=-absf(sin(u*PI*3))*strength
		"sit":
			sitting=smoothstep(0.,.6,u)
			armed=false
			hip.y+=4.5*sitting
			grip=grip.lerp(Vector2(-3,8),sitting)
			free=free.lerp(Vector2(4,8),sitting)
			neck_offset=Vector2(0,breath*.75)
			if u>=1. and fposmod(clock,7.)>4.8: blink=2
			if bird_welcome>0:
				arm_front=true
				free=free.lerp(Vector2(12,3),bird_welcome)
				grip=grip.lerp(Vector2(-4,8),bird_welcome)
				if bird_welcome>.72:
					if fposmod(clock,5.)>4.: mood="joy"
		"pickup":
			armed=false
			hip.y+=4*arc
			spine.x+=side*2.*arc
			grip=grip.lerp(Vector2(3,11),arc)
			free=free.lerp(Vector2(6,10),arc)
			neck_offset=Vector2(1,1)*arc
		"cheer":
			armed=false
			height=absf(sin(PI*u*1.85))*strength*6.
			hip.y-=height
			grip=grip.lerp(Vector2(-11,-5),strength)
			free=free.lerp(Vector2(11,-5),strength)
			arm_front=true
			if strength>.5: mood="joy"
			sparks=true
		"dash":
			hip.y+=2.*arc
			spine.x+=side*3.7*arc
			neck_offset.y+=.8*arc
			wind-=6.*arc
			grip+=Vector2(-8,0)*arc
			free+=Vector2(3,-4)*arc
			blade=lerpf(blade,PI-.2,arc)
			if u<.22: blink=2
		"slash","return","finish":
			# Body anticipation and follow-through use the same exposure as the drawing.
			turn=[0.,0.,0.,.12,.55,1.,.97,.64,.33,.17,.06,0.][strike]
			var weight_x:float=[0.,-.45,-.8,-.58,.38,1.35,1.6,1.18,.75,.4,.13,0.][strike]
			spine.x+=side*weight_x+depth*(turn-.25)*(.74 if act!="return" else -.74)
			hip.y+=.38*turn
			flutter-=turn*1.8
		"cast":
			armed=false
			arm_front=true
			spine.x+=side*.68*strength
			neck_offset.y-=strength
			hip.y-=strength
			wind-=strength*2.4
			if u<.32: blink=2
			sparks=true
	# One snapped shoulder frame drives the entire bust, including the lower hair and neckline.
	# The source cells are already aligned. Do not translate separate pieces at their cut edges.
	var rear:=direction>=3
	var moving:=motion>.03 and act!="dash"
	var active:=attack or act in ["wave","rain","catch","brush","cast","cheer","yawn","pickup","dash","hurt"] or sitting>.1
	var assembled:=active or moving
	var pivot:=hip+spine
	var throat:=pivot+neck_offset+Vector2(lean*.43,.45+breath*.15)
	var pos:=(pivot+Vector2(0,14.55))*2.+neck_offset*.55
	if assembled:
		pos=rig.stance(pos,direction,cycle,motion if moving else 0.,run,sitting,height*2.,4.5*arc if act=="dash" else 0.)
	pos=pos.round()
	var crown:=pos
	neck=crown
	var shade:=Color(FABRICS[cloth_color][2])
	if cloth_color==4: shade=shade.lerp(Color(FABRICS[3][2]),.42*(1.+sin(clock*3.)))
	ink["linen"]=shade
	ink["hem"]=shade.darkened(.28)
	var pulse:=fposmod(clock*.48,1.)
	var rs:=pos+Vector2([-8,-8,-3,8,8][direction],-28)
	var ls:=pos+Vector2([8,8,4,-8,-8][direction],-28)
	# A small rotation of the shoulder line provides the follow-through.
	rs+=Vector2(side*turn*2.1,-turn*.9)
	ls+=Vector2(-side*turn,turn*.55)
	var hand:=pos+Vector2([-11,-12,-3,13,12][direction],-18 if model else -17)
	var other:=pos+Vector2([11,11,6,-10,-12][direction],-18 if model else -17)
	if moving and not attack:
		var swing_phase:=-cos(cycle+lerpf(-.08,.38,run))*(1. if direction<3 else -1.)
		var outer:=1. if rear else -1.
		var twist:=side*motion*swing_phase*(.55+.35*run)
		rs.x+=twist
		ls.x-=twist
		hand=hand.lerp(rs+rig.running_arm(side,depth,swing_phase,run,outer),motion)
		other=other.lerp(ls+rig.running_arm(side,depth,-swing_phase,run,-outer),motion)
		blade+=motion*(.13*swing_phase+.24)
	if attack:
		other=ls+Vector2(side*(1.8-7.3*turn)+depth*3.2,9.4-1.9*turn)
	elif active:
		if act!="cast":
			hand=pos+grip*2.-Vector2(0,29)
			other=pos+free*2.-Vector2(0,29)
		if act=="cast":
			var aim:=Vector2(side,depth)
			if direction==4: aim=Vector2(-.68,-.74)
			if direction==2: aim=Vector2(.99,-.12)
			other=other.lerp(ls+Vector2(2.*depth,0)+aim*11.,strength)
			var brace:=Vector2(.68,-.74) if direction==4 else (Vector2(.24,.94) if direction==2 else aim)
			hand=hand.lerp(rs+Vector2(-4.*depth,3.)+brace*8.,strength)
	if assembled:
		if not attack:
			rig.sword_arm.reach(rs,hand,-1. if rear else 1.)
			hand=rig.sword_arm.tip
		rig.free_arm.reach(ls,other,-1. if direction<2 else 1.)
		other=rig.free_arm.tip
	var left:=other*.5
	palm=left+Vector2(2,-1)
	if finery&2:
		for k in 24:
			var joint:=pos+Vector2(-9+roundf((wind+flutter)*k/13.),k-33)
			box(joint,18,1,"y")
			box(joint+Vector2.RIGHT,16,1,"l" if k<21 else "o")
			box(joint+Vector2(3,0),5,1,"j" if k<21 else "g")
	# The far arm passes behind the coat. When facing away both arms pass behind the hair.
	var near_free:=arm_front and not rear
	if assembled:
		if not near_free: limb(rig.free_arm,true)
	if rear:
		if attack: draw_swing(rs,direction,act,strike,pulse)
		else:
			if armed and not body_only: frost(hand,blade,pulse)
			if assembled: limb(rig.sword_arm,true)
	layer(0,pos)
	if assembled:
		# Underpaint the fabric normally hidden by the resting sleeves.
		var width:=10 if direction==2 else 14
		var at:=pos+Vector2(-width*.5,-32)
		box(at,width,15,"hem")
		box(at+Vector2.ONE,width-2,12,"linen")
		box(pos+Vector2(-width*.5,-19),width,5,"pants" if model else "hem")
		box(pos+Vector2(-5,-16),11,4,"pants")
	for i in [1,0]:
		if assembled: stride_leg(i,side,depth)
		else: layer(6+i,pos)
	layer(3,pos)
	if not assembled:
		layer(4,pos)
		layer(5,pos)
	if finery&2:
		line(pos+Vector2(-9,-32),pos+Vector2(9,-32),"l",5)
		line(pos+Vector2(-9,-34),pos+Vector2(9,-34),"j",2)
	if finery&1 and not rear: stamp(pos+Vector2(-3,-29),["..nnn..",".ngogn.","ngowogn","ngooogn",".ngggn.","..nnn.."])
	if direction==2: head(crown,direction,blink,mood,look)
	if not rear:
		if attack: draw_swing(rs,direction,act,strike,pulse)
		else:
			if armed and not body_only: frost(hand,blade,pulse)
			if assembled: limb(rig.sword_arm,false)
			elif armed and not body_only: box(hand-Vector2(1,1),3,3,"skin")
	if direction!=2: head(crown,direction,blink,mood,look)
	if finery&4: stamp(crown+Vector2(-16,-53),["...#...","..#o#..",".#ooo#.","#ooWoog",".#gog#.","..#g#..","...#..."])
	if finery&8: stamp(crown+Vector2(-9,-66),["..D......D......D","..Bi....BiB....iB","...BA..BAiAB..AB.","...BAABAAWABAAB..","....BBBAAABBBB...","....xDBABABBD...."])
	if hit: glint(crown+Vector2(-21,-49),4,"w","r")
	if near_free: limb(rig.free_arm,false)
	if act=="pickup" and u>.5:
		var page:=hip+Vector2(-3,9-18*smoothstep(.5,1.,u))
		stamp(page*2.,["#########","#4ooooo4#","#o4ooo4o#","#ooojooo#","#########"])
	if body_only: return
	if sparks:
		for i in 6:
			var ring:=Vector2.from_angle(i*TAU/6.+clock*2.)
			var p:=left+Vector2(0,-4)+ring*(4.+u*11.) if act=="cast" else throat+ring*(12.+u*8.)
			glint(p*2.,2 if i%2==0 else 1,"W","A" if act=="cast" else "o")
	if act=="breathe" and u>.21 and u<.69:
		stamp(crown+Vector2(-17,-49+(u-.2)*22),[".C.","CWC","CAC",".C."])
	if act=="cast" and u>.05 and u<.92:
		glint((left-Vector2(0,5))*2.,6,"W","A")

# One resident atlas shared by the player, wardrobe and afterimages.
const SWINGS=preload("res://assets/people/swing.png")
const CELL_PX=32
static var grips:Array=JSON.parse_string(FileAccess.get_file_as_string("res://config/swing_grips.json"))
const SLEEVE=[0xffe1c8ff,0xf0d9b9ff,0xad806aff]
const EXPOSURES=[0.,.065,.14,.22,.30,.38,.445,.51,.585,.69,.80,.91]
static var swing_sheet:Image
static var swing_bodies:Dictionary={}

static func swing_frame(u:float)->int:
	for i in range(EXPOSURES.size()-1,0,-1):
		if u>=EXPOSURES[i]: return i
	return 0

func draw_swing(shoulder:Vector2,d:int,act:String,index:int,pulse:=.5):
	var row:=d*3+["slash","return","finish"].find(act)
	var source:=Rect2i(index*CELL_PX,row*CELL_PX,CELL_PX,CELL_PX)
	var target:=origin+Vector2i(shoulder.round())-Vector2i(16,16)
	var key:=row*12+index
	if not body_only:
		var data:Array=grips[key]
		var grip:=shoulder.round()+Vector2(data[0],data[1])
		var angle:float=data[2]
		var trail:float=[0.,0.,0.,.17,.54,1.,.92,.54,.19,0.,0.,0.][index]
		var axis:=Vector2.from_angle(angle)
		var end:=frost(grip,angle,pulse)
		if trail>0.:
			var tip:=end-shoulder.round()
			for j in 22:
				var t:=j/21.
				var at:=shoulder.round()+tip.rotated(-float(data[3])*t*trail*1.14)*(1.-.10*t)
				# Composite the trail behind the blade, preserving opaque tip pixels.
				var pt:=origin+Vector2i(at.round())
				for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
					if img.get_pixelv(pt+offset).a==0.:
						img.set_pixelv(pt+offset,ink["G" if t>.55 else "F"])
		# The last highlight can round to a diagonal-only neighbor.
		var last:=(end+axis).round()
		if last.x!=roundf(end.x) and last.y!=roundf(end.y):
			dot(Vector2(last.x,roundf(end.y)),"A")
	img.blit_rect_mask(swing_sheet,swing_sheet,source,target)
	if cloth_color==0: return
	if not swing_bodies.has(key):
		var pixels:Dictionary={}
		for y in range(1,32):
			for x in range(1,32):
				var pt:=Vector2i(x,y)
				var c:=swing_sheet.get_pixelv(source.position+pt)
				var tint:=SLEEVE.find(c.to_rgba32())
				if tint>=0: pixels[pt]=tint
		swing_bodies[key]=pixels
	var pixels:Dictionary=swing_bodies[key]
	var palette:=[ink.linen.lightened(.22),ink.linen,ink.hem]
	for pt in pixels:
		img.set_pixelv(target+pt,palette[pixels[pt]])
