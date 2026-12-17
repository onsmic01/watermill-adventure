extends Node2D

# Weather follows game time. T cycles between forced rain, forced sun, and the spring cycle.
var mode:=0
var rain:=0.
var cloud:=0.
var wind:=0.
var lee:=0.
var indoors:=false
var player:=Vector2.ZERO
var daylight:=CanvasModulate.new()
var center:=Vector2.ZERO
var clock:=0.
var splashes:Array[Vector3]=[]

func _ready():
	z_index=3280
	add_child(daylight)

func reset():
	indoors=false
	mode=0
	rain=0.
	cloud=0.
	wind=0.
	lee=0.
	clock=0.
	daylight.color=Color.WHITE
	splashes.clear()
	queue_redraw()

func cycle()->String:
	mode=(mode+1)%3
	return ["自然天气   ·   春日晴雨交替","春雨   ·   走到树下避雨试试","晴天   ·   在草地按 X 静坐片刻"][mode]

func sky_name()->String:
	if indoors: return "屋内"
	if rain>.3: return "避雨" if lee>.6 else "春雨"
	return "薄云" if cloud>.45 else "春晴"

func wet()->bool:
	return not indoors and rain>.35 and lee<.66

func light(scene)->Color:
	if scene.inside: return Color.WHITE.lerp(Color("faf4ef"),cloud)
	return scene.world_clock.outdoor_light()*Color.WHITE.lerp(Color("bacde8"),cloud)

func update(scene,dt:float):
	clock=scene.time
	center=scene.cam.position
	player=scene.hero.position-Vector2(0,46)
	indoors=scene.inside
	var day:=fposmod(clock,201.)
	var storm:=smoothstep(75.,84.,day)*(1.-smoothstep(119.,128.,day))
	var forecast:=smoothstep(56.,79.,day)*(1.-smoothstep(123.,147.,day))
	if mode>0:
		storm=1. if mode==1 else 0.
		forecast=storm
	cloud=move_toward(cloud,forecast,dt*.54)
	rain=move_toward(rain,storm,dt*.43)
	var sheltered:bool=indoors or scene.get_node("Village").shelters(scene.hero.position)
	lee=move_toward(lee,1. if sheltered else 0.,dt*3.3)
	wind=(.46*sin(clock*1.67)+.35*sin(clock*2.22)+.2)*(.8+rain*1.3)*(1.-lee)
	daylight.color=light(scene)
	scene.sprite.art.breeze=wind*(-1. if scene.sprite.flip_h else 1.)
	scene.sprite.raining=wet()
	for i in range(splashes.size()-1,-1,-1):
		splashes[i].z+=dt
		if splashes[i].z>.29: splashes.remove_at(i)
	queue_redraw()

func step_at(p:Vector2):
	if wet(): splashes.append(Vector3(p.x,p.y,0.))

func _draw():
	if indoors: return
	if rain>.01:
		for i in int(146*rain):
			var vel:=575.+(i%11)*20.
			var p:=Vector2(fposmod(i*397.-clock*vel*.29-center.x,1630.)-815.,fposmod(i*529.+clock*vel-center.y,970.)-485.)
			p+=center
			var length:=8+(i%5)*4
			var alpha:=rain*(.22+(i%4)*.086)
			alpha*=smoothstep(17.,49.+lee*30.,p.distance_to(player))
			draw_line(p,p+Vector2(-length*.294,length),Color(.87,.94,1.,alpha),1.6)
		for i in 36:
			var t:=clock*.86+i*.381
			var f:=fposmod(t,1.)
			if f>.51: continue
			var p:=Vector2(fposmod(i*811.+floorf(t)*121.-center.x,1610.)-805.,fposmod(i*449.-floorf(t)*71.-center.y,950.)-475.)+center
			draw_set_transform(p,0,Vector2(1,.41))
			draw_arc(Vector2.ZERO,2.+f*12.,0.,TAU,8,Color(.8,.95,1.,rain*(.53-f)),1.8)
		draw_set_transform(Vector2.ZERO)
	for drop in splashes:
		var at:=Vector2(drop.x,drop.y)
		var f:=drop.z/.29
		for i in 5:
			var d:=(i-2)*9.
			var height:float=sin(f*PI)*(7+i%3*6)
			draw_rect(Rect2(at+Vector2(d*f,-height),Vector2(3,3)),Color(.67,.9,1.,1.-f))
		draw_set_transform(at,0,Vector2(1,.34))
		draw_arc(Vector2.ZERO,4.+f*10.,0.,TAU,12,Color(.88,1.,1.,.66*(1.-f)),2.)
	draw_set_transform(Vector2.ZERO)
