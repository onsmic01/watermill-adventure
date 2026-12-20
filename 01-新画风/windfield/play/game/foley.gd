extends Node

const Land=preload("res://land.gd")
enum Surface { GRASS, WOOD, STONE, WATER }
const GRASS=[preload("res://grass0.wav"),preload("res://grass1.wav"),preload("res://grass2.wav")]
const WOOD=[preload("res://wood0.wav"),preload("res://wood1.wav"),preload("res://wood2.wav")]
const STONE=[preload("res://step0.wav"),preload("res://step1.wav"),preload("res://step2.wav")]
const SPLASHES=[preload("res://splash0.wav"),preload("res://splash1.wav"),preload("res://splash2.wav")]
var page:=AudioStreamPlayer.new()
var water:=AudioStreamPlayer.new()
var feet:Array[AudioStreamPlayer]=[]
var rng:=RandomNumberGenerator.new()
var street
var voice:=0
var take:=0
var level:=0.
const BANKS=[GRASS,WOOD,STONE,SPLASHES]
const GAINS=[-24.,-27.,-23.,-16.]
const LINK=[Vector2(158,-13),Vector2(172,-21),Vector2(181,-38),Vector2(181,-55),
	Vector2(172,-79),Vector2(176,-96),Vector2(190,-113),Vector2(203,-131),Vector2(210,-132)]
var town:=preload("res://coverage.png").get_image()
var paths:=preload("res://paving.png").get_image()
var edges:=preload("res://wind.png").get_image()

func _ready():
	for mask in [town,paths,edges]:
		if mask.is_compressed(): mask.decompress()
	add_child(page)
	page.stream=preload("res://page.wav")
	page.volume_db=-7.
	add_child(water)
	var loop:AudioStreamWAV=preload("res://submerged.wav").duplicate()
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	water.stream=loop
	for i in 3:
		var foot:=AudioStreamPlayer.new()
		add_child(foot)
		feet.append(foot)

func unfold():
	page.pitch_scale=rng.randf_range(.97,1.03)
	page.play()

func pixel(mask:Image,uv:Vector2)->Color:
	var size:=mask.get_size()
	return mask.get_pixelv(Vector2i(uv*Vector2(size)).clamp(Vector2i.ZERO,size-Vector2i.ONE))

# Mirror the forest branch of meadow_at, including its irregular stone edges.
static func trail_z(x:float)->float:
	return -105.-5.*smoothstep(18.,45.,x)+9.*smoothstep(52.,89.,x) \
		-1.5*smoothstep(90.,109.,x)+5.*smoothstep(112.,141.,x) \
		-3.5*smoothstep(141.,157.,x)+5.*smoothstep(157.,176.,x)

func surface_at(p:Vector2)->Surface:
	if street and street.homes.room.household>=0: return Surface.WOOD
	if street and street.active_room and street.active_room.local_point(p).y<0.: return Surface.WOOD
	if p.y< -105. and Land.Roads.paved(p): return Surface.STONE
	const Guild=preload("res://guild.gd")
	var q:=Guild.metres(p)
	if (absf(q.x)<9. and q.y>=-7. and q.y<3.) or (absf(q.x)<2.32 and q.y>=3. and q.y<4.72): return Surface.WOOD
	if absf(q.x)<1.97 and q.y>=4.72 and q.y<=6.46: return Surface.STONE
	if p.y< -217.: return Surface.GRASS
	var local:=(p-Land.TOWN).rotated(-Guild.ANGLE)
	if street and local.x>44. and absf(local.y)<10.:
		return Surface.STONE if street.paved(p) else Surface.GRASS
	if local.x< -35.8 and local.y<0.: local.y=-local.y
	if local.y< -36. and local.y>=-62. and absf(local.x)<9.:
		var north:=-local.y
		local.x+=1.55*smoothstep(36.,40.,north)
		local.y=-36.-absf(fposmod(north-36.+6.,12.)-6.)
	var a:=local.abs()
	# TownGround03/pave.cjs: inset decks, stone edging and the central octagon.
	if a.x<60. and a.y<48. and pixel(town,local/Vector2(120,96)+Vector2(.5,.5)).b>.5:
		var deck:=minf(a.x,a.y)>6.71 and maxf(a.x,a.y)<31.29 and a.x+a.y<44.-.71*sqrt(2.)
		var centre:=maxf(a.x,a.y)<=15.65 and a.x+a.y<=22.9
		if deck and not centre:
			return Surface.WOOD
		return Surface.STONE
	if street and street.paved(p): return Surface.STONE
	for i in Land.Plots.SITES.size():
		if Land.Plots.enabled & (1<<i):
			var site:Vector4=Land.Plots.SITES[i]
			var d:=(p-Vector2(site.x,site.y)).abs()-Vector2(site.z,site.w)
			if maxf(d.x,d.y)<.05: return Surface.STONE
	if p.x>3. and p.x<=176. and p.y> -115. and p.y< -92.:
		var noise:=pixel(edges,(p*.16).posmod(1.)).r-.5
		var half_width:=.2+1.35*smoothstep(4.,20.,p.x)+.13*sin(.15*p.x)+.14*smoothstep(150.,176.,p.x)
		var gap:=absf(p.y-trail_z(p.x))+noise*.8+.08*sin(p.x*4.8+p.y)
		if (1.-smoothstep(half_width-.38,half_width+.46,gap))*smoothstep(3.,16.,p.x+4.*noise)>.575:
			return Surface.STONE
	if p.x<=70.:
		return Surface.STONE if pixel(paths,p/192.+Vector2(.5,.5)).r>.575 else Surface.GRASS
	# East meadow and connecting road use the same curves as map_source.gdshaderinc.
	var x:=p.x
	var edge:=pixel(edges,(p*.16).posmod(1.)).r-.5
	var z:=-26.85-4.2*smoothstep(75.,101.,x)+21.5*smoothstep(96.,147.,x)-4.7*smoothstep(144.,176.,x)+.65*sin(.205*(x-71.))
	var width:=1.63+.19*sin(x*.117)+.32*smoothstep(103.,121.,x)*(1.-smoothstep(124.,141.,x))
	var road:=(1.-smoothstep(width-.36,width+.43,absf(p.y-z)+.72*edge+.09*sin(x*5.9+p.y)))*(1.-smoothstep(165.,172.,x))
	if x>153. and x<214.:
		for i in LINK.size()-1:
			var gap:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,LINK[i],LINK[i+1]))
			road=maxf(road,1.-smoothstep(1.35,2.24,gap+edge*.68))
	return Surface.STONE if road>.575 else Surface.GRASS

func contact(depth:float,speed:float,entry:bool,at:Vector2):
	var foot:=feet[voice]
	voice=(voice+1)%feet.size()
	take=(take+rng.randi_range(1,2))%3
	var wet:=depth>.016
	var surface:=Surface.WATER if wet else surface_at(at)
	foot.stream=BANKS[surface][take]
	foot.pitch_scale=rng.randf_range(.93,1.04)*(1.-.29*smoothstep(.02,.55,depth))
	foot.volume_db=GAINS[surface]+clampf((speed-4.)*.85,-3.,1. if not wet else 2.)+(2. if entry else 0.)
	foot.play()

func immerse(depth:float,dt:float):
	level=move_toward(level,smoothstep(.045,.52,depth),dt*3.5)
	if level<=.001:
		if water.playing: water.stop()
		return
	water.volume_db=linear_to_db(.24*level)
	if not water.playing: water.play()
