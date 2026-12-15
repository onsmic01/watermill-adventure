extends RefCounted
# Skeleton coordinates in 48 x 64 design pixels. Rasterization happens only after solving.
const UPPER_ARM:=6.0
const FOREARM:=5.5
const THIGH:=6.0
const SHIN:=5.75
const BOOT:=4.5
const HIP:=15.0
const ARM:=UPPER_ARM+FOREARM
const LEG:=THIGH+SHIN

class Chain:
	var root:=Vector2.ZERO
	var joint:=Vector2.ZERO
	var tip:=Vector2.ZERO
	var length_a:float
	var length_b:float

	func _init(a:float,b:float):
		length_a=a
		length_b=b

	# All target paths, including casts and interrupted strides, pass through this solve.
	func reach(start:Vector2,target:Vector2,bend:float):
		root=start
		var delta:=target-root
		var size:=delta.length()
		var axis:=delta/size if size>.0001 else Vector2.DOWN
		var dist:=clampf(size,absf(length_a-length_b)+.1,length_a+length_b-.001)
		var along:=(dist*dist+length_a*length_a-length_b*length_b)/(2.*dist)
		var rise:=sqrt(maxf(0.,length_a*length_a-along*along))
		joint=root+axis*along+Vector2(-axis.y,axis.x)*rise*bend
		tip=root+axis*dist

var sword_arm:=Chain.new(UPPER_ARM,FOREARM)
var free_arm:=Chain.new(UPPER_ARM,FOREARM)
var legs:=[Chain.new(THIGH,SHIN),Chain.new(THIGH,SHIN)]

# One cycle starts with the near heel contacting the ground. The stance duration
# follows travel per cycle, so the planted boot moves back with the ground.
func step_path(phase:float,run:float)->Vector2:
	var radius:=lerpf(5.8,7.15,run)
	var contact:=2.*radius*1.25/lerpf(65.,91.,run)
	if phase<contact: return Vector2(lerpf(radius,-radius,phase/contact),0.)
	var t:=(phase-contact)/(1.-contact)
	var push:=sin(PI*minf(1.,t/.37))
	var drive:=smoothstep(.30,.84,t)
	var x:=lerpf(-radius,radius,drive)-push*(.6+1.25*run)
	var lift:=smoothstep(0.,.26,t)*(1.-smoothstep(.32,1.,t))
	var knee:=smoothstep(.28,.64,t)*(1.-smoothstep(.69,1.,t))
	return Vector2(x,-lift*(2.4+3.6*run)-knee*(1.55+run*1.8))

func stance(body:Vector2,d:int,cycle:float,motion:float,run:float,sitting:float,height:float,dash:float)->Vector2:
	var side:=sin(d*PI*.25)
	var depth:=cos(d*PI*.25)
	var width:float=[5.,4.0,2.4,4.0,5.][d]
	var socket_height:=HIP+1.08*(1.-motion)*(1.-sitting)
	var sockets:=[Vector2.ZERO,Vector2.ZERO]
	var targets:=[Vector2.ZERO,Vector2.ZERO]
	var min_y:=-INF
	for i in 2:
		var sign_leg:=2.*i-1.
		var path:=step_path(fposmod(cycle/TAU+.5*i,1.),run)*motion
		var stance_x:=sign_leg*width
		var sole:=Vector2(stance_x+side*path.x+sign_leg*dash,depth*path.x*.25+path.y-height)
		sole=sole.lerp(Vector2(sign_leg*5.2+4.*side,1.),sitting)
		var ankle:=sole-Vector2(0,BOOT)
		var socket_x:=stance_x*.83+body.x*.38
		# Keep a support foot fixed by lowering the pelvis just enough, never stretching the shin.
		var gap:=ankle.x-socket_x
		var reach_y:=sqrt(maxf(0.,(LEG-.01)*(LEG-.01)-gap*gap))
		min_y=maxf(min_y,ankle.y+socket_height-reach_y)
		sockets[i]=Vector2(socket_x,-socket_height)
		targets[i]=ankle
	body.y=maxf(body.y,min_y)
	for i in 2:
		var socket:Vector2=sockets[i]+Vector2(0,body.y)
		var bend:float=-1. if d!=0 and d!=4 else (1. if i==0 else -1.)
		legs[i].reach(socket,targets[i],bend)
	return body

# Elbow flex increases with speed. The hand travels in an arc opposite the knee.
func running_arm(side:float,depth:float,swing:float,run:float,outer:float)->Vector2:
	var flex:=lerpf(.64,1.34,run)
	var pump:=swing*lerpf(.60,.96,run)
	var reach:=sqrt(UPPER_ARM*UPPER_ARM+FOREARM*FOREARM+2.*UPPER_ARM*FOREARM*cos(flex))
	var angle:=side*(pump+run*.23)+outer*(1.-side)*(.28-.47*swing*depth)
	var radial:=reach-1.65*depth*swing
	return Vector2(sin(angle),cos(angle))*minf(ARM-.12,radial)
