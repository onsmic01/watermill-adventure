extends Sprite2D
const Rules=preload("res://logic/rules.gd")
const Art=preload("res://logic/traveler_art.gd")
const SCALE=1.25
var LENGTH:Dictionary=Rules.duration
const COMBO=["slash","return","finish"]
const IDLES=["listen","brush","yawn","listen","brush"]
const GAPS=[4.1,5.8,7.3,5.2,6.7]
var art:=Art.new()
var state:=""
var age:=0.
var clock:=0.
var still:=0.
var variation:=0
var raining:=false
var outdoors:=true
var run:=0.
var running_time:=0.
var sprint_rest:=0.
var since_stop:=5.
var last_motion:=0.
var stowed:=false
var blink_in:=2.2
var ordinal:=0
var combo_index:=0
var combo_window:=0.
var next_hit:=false
var locked_dir:=1
var locked_flip:=false
var cooldown:=0.
var spell_cd:=0.
var dash_dir:=Vector2.RIGHT
var aim:=Vector2.RIGHT
var burst:=false
var cast_ready:=false
var last_pose:=0
var facing_now:=1
var state_seq:=0

var weapon=0
var library_cast=false
@onready var doll=preload("res://CharacterPaperDoll.gd").new()

func _ready():
	add_child(doll)
	texture=ImageTexture.create_from_image(art.img)
	centered=true
	offset=Vector2(0,-32)
	scale=Vector2.ONE*SCALE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var sharp=ShaderMaterial.new()
	sharp.shader=preload("res://logic/pixel_filter.gdshader")
	material=sharp

func reset():
	weapon=0
	library_cast=false
	state=""
	age=0.
	clock=0.
	still=0.
	variation=0
	run=0.
	raining=false
	art.breeze=0.
	art.hit=false
	art.drift=0.
	art.recovery_bob=0.
	last_motion=0.
	running_time=0.
	sprint_rest=0.
	since_stop=5.
	stowed=false
	art.sheathed=false
	art.bird_welcome=0.
	blink_in=2.2
	ordinal=0
	combo_index=0
	combo_window=0.
	next_hit=false
	cooldown=0.
	spell_cd=0.
	cast_ready=false
	burst=false
	facing_now=1
	flip_h=false
	aim=Vector2(1,1).normalized()
	last_pose=-1
	state_seq=0

func is_busy()->bool:
	return state in COMBO or state=="dash" or state=="cast"

func play(action:String,dir:int):
	library_cast=false
	state=action
	state_seq+=1
	age=0.
	still=0.
	locked_dir=dir
	locked_flip=flip_h
	next_hit=false
	if action in COMBO:
		combo_window=LENGTH[action]+.32
		combo_index=(COMBO.find(action)+1)%3

func attack(dir:int):
	if state in COMBO:
		next_hit=true
	elif not is_busy():
		play(COMBO[combo_index],dir)

func ratio()->float:
	if state=="": return 0.
	return minf(1.,age/LENGTH[state])

func tick(dt:float,dir:int):
	clock+=dt
	age+=dt
	blink_in-=dt
	if blink_in<=0:
		ordinal=(ordinal+1)%6
		blink_in=[2.5,3.7,.31,3.2,4.16,2.87][ordinal]
	cooldown=maxf(0.,cooldown-dt)
	spell_cd=maxf(0.,spell_cd-dt)
	combo_window=maxf(0.,combo_window-dt)
	if combo_window==0: combo_index=0
	if state=="" or state=="sit": return
	if state in COMBO and age>=LENGTH[state]*.38 and age-dt<LENGTH[state]*.38: burst=true
	if not library_cast and state=="cast" and age>=.34 and age-dt<.34: cast_ready=true
	if age<LENGTH[state]: return
	if next_hit and state in COMBO: play(COMBO[combo_index],dir)
	else: play("",dir)

func draw_pose(dir:int,cycle:float,motion:float,dt:=0.,sprint:=false,walking:=false):
	if walking:
		still=0.
		if sprint: running_time+=dt
		else: running_time=maxf(0.,running_time-2.*dt)
		since_stop=0.
		last_motion=run+.62
		if state in IDLES or state in ["wave","sit","rain","catch","breathe"]: play("",dir)
	elif state=="":
		still+=dt
		if running_time>2.8 and still>.29 and sprint_rest<=0.:
			play("breathe",dir)
			running_time=0.
			sprint_rest=8.
		if still>=GAPS[variation]:
			var action:String=["rain","catch","brush","rain","catch"][variation] if raining else IDLES[variation]
			play(action,dir)
			variation=(variation+1)%IDLES.size()
	if not walking:
		since_stop+=dt
		if since_stop>.6: running_time=0.
	sprint_rest=maxf(0.,sprint_rest-dt)
	var settling:=last_motion*exp(-since_stop*7.6)*sin(19.*since_stop)
	art.recovery_bob=settling*.55
	art.drift=3.1*settling
	art.sheathed=stowed
	art.bird_welcome=move_toward(art.bird_welcome,1. if state=="sit" and age>1.36 and outdoors and not raining else 0.,dt*2.2)
	run=move_toward(run,1. if sprint and walking else 0.,dt*8.)
	# Keep attack direction through recovery. Only the pixel grid is quantized,
	# while subpixel character and camera positions update every render frame.
	facing_now=locked_dir if is_busy() else dir
	if is_busy(): flip_h=locked_flip
	var blink:=0 if blink_in>.18 else (2 if blink_in<.142 and blink_in>.046 else 1)
	art.west=flip_h
	# R19 owns locomotion and weapon poses. Preserve custom dye and accessory layers.
	doll.visible=(state=="" or state in COMBO or state in ["cast","dash"]) and (not stowed or state!="") and not art.hit and (weapon!=0 or (art.finery==0 and art.hair_color in [0,2] and art.cloth_color in [0,2]))
	self_modulate.a=0.0 if doll.visible else 1.0
	if doll.visible:
		doll.body=art.model
		doll.view=posmod(-facing_now,8) if flip_h else facing_now
		doll.parts.hair="lilac" if art.hair_color==2 else "natural"
		doll.parts.coat="forest" if art.cloth_color==2 else "linen"
		var bow=weapon==1 and state!="cast"
		doll.parts.main="wand" if state=="cast" or weapon==3 else ("none" if bow else "sword")
		doll.parts.off="bow" if bow else ("shield" if weapon==2 and state!="cast" else "none")
		doll.gait=("run" if sprint else "walk") if walking else "idle"
		doll.phase=fposmod(doll.phase+dt*(1.25 if sprint else 1.0),0.8)
		doll.action="jump" if state=="dash" else state
		if bow and state in COMBO:doll.action="draw"
		doll.elapsed=ratio()*doll.DURATIONS.get(doll.action,0.)
		doll.apply_pose()
	var frame:=hash([facing_now,flip_h,art.model,int(clock*24.),int(cycle*10.),snappedf(motion,.05),snappedf(run,.05),state,art.swing_frame(ratio()) if state in COMBO else int(ratio()*23.),blink,stowed,art.hit,art.hair_color,art.cloth_color,art.finery])
	if frame==last_pose: return
	last_pose=frame
	art.paint(facing_now,clock,cycle,motion,run,state,ratio(),blink)
	texture.update(art.img)
