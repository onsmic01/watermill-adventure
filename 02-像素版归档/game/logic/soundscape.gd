extends Node
# Short synthesized sounds. No downloads or audio device changes.

var bank:Dictionary={}
var layers:Dictionary={}
var channels:Array[AudioStreamPlayer]=[]
var channel:=0
var muted:=false
var quiet:=false
var rng:=RandomNumberGenerator.new()

func _ready():
	rng.seed=398340
	for key in ["wood","dirt","grass","wet","chirp","swoosh","evade","ice","rain","brook"]:
		bank[key]=load("res://assets/audio/"+key+".res")
	for i in 7: channels.append(player())
	for key in ["rain","brook"]:
		var loop:=player()
		layers[key]=loop
		loop.volume_db=-80
		loop.stream=bank[key]
		loop.play()

func player()->AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	add_child(p)
	return p

func toggle():
	muted=not muted
	if muted:
		for p in channels: p.stop()
		for p in layers.values(): p.volume_db=-80

func freeze(frozen:bool):
	quiet=frozen
	for p in channels: p.stream_paused=frozen
	for p in layers.values(): p.stream_paused=frozen

func play_fx(key:String,pitch:=1.,gain:=-11.):
	if muted or quiet or not bank.has(key): return
	var p:=channels[channel]
	channel=(channel+1)%channels.size()
	p.stream=bank[key]
	p.volume_db=gain
	p.pitch_scale=pitch
	p.play()

func foot(surface:String,sprinting:bool):
	play_fx(surface,rng.randf_range(.88,1.11),-12. if sprinting else -16.)

func update(scene):
	if muted or quiet: return
	var d:float=absf(scene.hero.position.x-scene.Ground.river(scene.hero.position.y))
	var brook:float=.37*(1.-smoothstep(90.,425.,d)) if not scene.inside else .11
	var rain:float=scene.weather.rain*(.36-.18*scene.weather.lee)
	layers.brook.volume_db=linear_to_db(maxf(.0001,brook))
	layers.rain.volume_db=linear_to_db(maxf(.0001,rain))
