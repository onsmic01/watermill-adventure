extends Node2D
# 与河谷共用角色、镜头、背包外观和存档。分区切换时冻结河谷战斗。
const Path=preload("res://logic/liujin_path.gd")
const Art=preload("res://logic/jiangnan_art.gd")
const ENTRY=Vector2(155,1412)
var path:=Path.new()
var climate:=preload("res://logic/jiangnan_climate.gd").new()
var road:Node2D
var town:Node2D
var wind:Node2D
var active:=false
var in_town:=false
var auto_dir:=0
var hidden_nodes:Array[Node]=[]
var banner:Label
var clock:=0.
var notice:=""
var until:=0.

func prepare(s):
	road=preload("res://logic/liujin_road.gd").new()
	add_child(road)
	road.setup(path)
	town=Art.new()
	add_child(town)
	wind=preload("res://logic/jiangnan_wind.gd").new()
	wind.z_index=250
	add_child(wind)
	banner=s.badge(s.get_node("Overlay"),Vector2(28,24),Vector2(344,47),18)
	s.get_node("Overlay").move_child(banner,0)

func enter(s,city:=false,at:=Vector2.ZERO):
	if not road: prepare(s)
	s.cancel_trip()
	s.has_pointer=false
	s.hover=-1
	s.cam.offset=Vector2.ZERO
	s.sprite.play("",s.facing)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	for node in [s.get_node("Village"),s.battle,s.beacons,s.bird,s.flourishes,s.sky]:
		if node.visible:
			hidden_nodes.append(node)
			node.hide()
	for node in s.get_node("Overlay").get_children():
		if node!=s.hint and node!=banner and node!=s.menu and node.visible:
			hidden_nodes.append(node)
			node.hide()
	active=true
	show()
	banner.show()
	until=0
	place(s,city,at)

func place(s,city:bool,at:Vector2):
	auto_dir=0
	in_town=city
	road.visible=not city
	town.visible=city
	wind.visible=city
	s.weather.visible=not city
	s.weather.splashes.clear()
	s.hero.position=at
	s.hero.z_index=100
	s.walk=false
	s.hero.modulate=Color.WHITE
	s.cam.position=at
	tick(s,0.)

func leave(s):
	if not active: return
	auto_dir=0
	active=false
	hide()
	banner.hide()
	s.weather.show()
	s.weather.daylight.color=Color.WHITE
	for n in hidden_nodes: n.show()
	hidden_nodes.clear()
	s.hero.modulate=Color.WHITE
	s.hero.position=Path.GATE
	s.cam.position=Path.GATE
	s.cam.zoom=Vector2.ONE*s.zoom_level
	s.follow(0.)
	s.refresh()

func tell(text:String):
	notice=text
	until=clock+3.

func input(s,e:InputEvent):
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: s.zoom_level=minf(1.75,s.zoom_level+.12)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: s.zoom_level=maxf(.85,s.zoom_level-.12)
	if not (e is InputEventKey and e.pressed and not e.echo): return
	match e.keycode:
		KEY_G,KEY_ENTER:
			if in_town and s.hero.position.distance_to(ENTRY)<105: place(s,false,path.finish-Vector2(5,0))
			elif not in_town and s.hero.position.x<106: leave(s)
			elif not in_town and s.hero.position.x>path.finish.x-108: place(s,true,ENTRY)
		KEY_L:
			if not in_town: auto_dir=0 if auto_dir==1 else 1
		KEY_H:
			if not in_town: auto_dir=0 if auto_dir==-1 else -1
			elif s.hero.position.distance_to(ENTRY)<105:
				place(s,false,path.finish)
				auto_dir=-1
		KEY_T: climate.next_weather()
		KEY_N: climate.next_light()
		KEY_SPACE: climate.resume()

func advance(s,dir:Vector2,dt:float):
	var pos:Vector2=s.hero.position
	var speed:float=s.Rules.player.run if s.sprinting or auto_dir else s.Rules.player.walk
	var step:=speed*dt
	if not dir.is_zero_approx(): auto_dir=0
	if auto_dir:
		var from:=path.sample(pos.x)
		var d:=clampf(from.y+auto_dir*step,0.,Path.LENGTH)
		var target:=path.at(d)
		if absf(from.x-pos.y)>1.: target=Vector2(pos.x,from.x)
		s.hero.position=pos.move_toward(target,step)
		if s.hero.position.distance_to(path.finish)<.1 and auto_dir==1:
			place(s,true,ENTRY)
			return
		if s.hero.position.length()<.1 and auto_dir==-1:
			leave(s)
			return
	else:
		var next:=pos+dir*step
		if path.allows(in_town,next):
			s.hero.position=next
		elif not in_town and dir.x!=0.:
			# 在狭窄弯道按左右键也能顺坡走，过桥前先收向路心。
			var x:=clampf(next.x,0.,path.finish.x)
			var target:=Vector2(x,path.sample(x).x)
			var p:=pos.move_toward(target,step)
			if path.allows(false,p): s.hero.position=p
			else: s.hero.position.y=move_toward(pos.y,path.sample(pos.x).x,step)
		elif path.allows(in_town,Vector2(next.x,pos.y)): s.hero.position.x=next.x
		elif path.allows(in_town,Vector2(pos.x,next.y)): s.hero.position.y=next.y
	var delta:Vector2=s.hero.position-pos
	s.walk=delta.length_squared()>.00001
	if s.walk:
		s.face(delta)
		var old:float=s.step
		s.step=fmod(s.step+delta.length()*TAU/s.sprite.art.rig.stride_length(s.sprite.run),TAU)
		if int(old/PI)!=int(s.step/PI):
			s.sounds.foot("wet" if climate.sky.x>.4 else ("wood" if not in_town and absf(pos.x-path.stream)<160 else "dirt"),s.sprinting)

func tick(s,dt:float):
	clock+=dt
	climate.tick(dt)
	s.sprinting=Input.is_key_pressed(KEY_SHIFT) or auto_dir!=0
	if dt>0: advance(s,s.keyboard(),dt)
	if not active: return
	var pos:Vector2=s.hero.position
	var z:float=s.zoom_level if in_town else s.zoom_level*.83
	var center:=pos-Vector2(0,32 if in_town else 99)
	if in_town:
		var half:=Vector2(641,361)/z
		center=center.clamp(half,Art.SIZE-half)
	s.cam.zoom=Vector2.ONE*z
	s.cam.position=center
	s.cam.force_update_scroll()
	var tint:=Color.WHITE.lerp(Color("798cb6"),climate.night).lerp(Color("c1d1e2"),climate.sky.x*.55)
	s.sprite.raining=climate.sky.x>.45
	s.sprite.outdoors=not s.sprite.raining
	if in_town:
		s.weather.daylight.color=Color.WHITE
		s.hero.modulate=tint
		town.tick(clock,climate)
		wind.time=clock
		wind.rain=climate.sky.x
		wind.night=climate.night
		wind.queue_redraw()
	else:
		road.shade.set_shader_parameter("clock",clock)
		s.weather.daylight.color=tint.lerp(Color("dce6de"),climate.sky.y*.32)
		road.shade.set_shader_parameter("sun",climate.sky.z*climate.sunlight().y)
		s.weather.center=center
		s.weather.player=pos
		s.weather.clock=clock
		s.weather.rain=climate.sky.x
		s.weather.lee=0.
		s.weather.queue_redraw()
	if not s.sounds.muted:
		s.sounds.layers.rain.volume_db=linear_to_db(.0001+.31*climate.sky.x)
		var water:=.17 if in_town else .28*(1.-smoothstep(80.,560.,absf(pos.x-path.stream)))
		s.sounds.layers.brook.volume_db=linear_to_db(.0001+water)
	s.sprite.tick(dt,s.facing)
	s.stride=move_toward(s.stride,1. if s.walk else 0.,dt*9.)
	s.animate(s.stride>0.,dt)
	var d:=path.sample(pos.x).y
	var title:String="烟雨柳津" if in_town else road.region(d)+"   %d%%"%roundi(d/Path.LENGTH*100.)
	banner.text="%s   ·   %s   %s"%[title,climate.clock_text(),climate.NAMES[climate.weather]]
	var hint:="L 前往柳津    H 返回北林    WASD 接管    Shift 跑    T 天气    N 时辰"
	if in_town:
		hint="G 返回来路    H 自动回村    向东沿河游览    石桥通南岸" if pos.distance_to(ENTRY)<105 else "西口返回北林    WASD 行走    T 天气    N 时辰    空格 自动"
	elif pos.x<106 and not auto_dir: hint="L 沿驿道前往烟雨柳津    G 返回北林    WASD 自由行走"
	elif pos.x>path.finish.x-108 and not auto_dir: hint="G 进入烟雨柳津    H 沿原路返回"
	s.hint.text=notice if clock<until else hint
	s.hint.size.x=s.hint.get_minimum_size().x+56
	s.hint.position.x=(1280-s.hint.size.x)*.5
