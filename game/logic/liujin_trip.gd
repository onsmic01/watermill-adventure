extends Node2D
# 与河谷共用角色、镜头、背包外观和存档。室外始终使用河谷世界坐标。
const Path=preload("res://logic/liujin_path.gd")
const Art=preload("res://logic/jiangnan_art.gd")
const ENTRY=Vector2(155,1412)
var path:=Path.new()
const Climate=preload("res://logic/jiangnan_climate.gd")
var climate:Climate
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
	climate=s.world_clock
	path.ground=s.ground
	road=preload("res://logic/liujin_road.gd").new()
	road.position=Path.GATE
	road.z_index=-400
	add_child(road)
	road.setup(path)
	town=Art.new()
	town.extend_west=true
	town.position=path.city_origin()
	town.z_index=-800
	add_child(town)
	wind=preload("res://logic/jiangnan_wind.gd").new()
	wind.z_index=250
	wind.position=town.position
	wind.hide()
	add_child(wind)
	banner=s.badge(s.get_node("Overlay"),Vector2(28,24),Vector2(344,47),18)
	s.get_node("Overlay").move_child(banner,0)
	banner.hide()

# 读档沿用 01 版局部坐标。正常出行从不重置镜头或角色。
func restore(s,city:bool,at:Vector2):
	s.hero.position=(town.position if city else road.position)+at
	enter(s)
	s.cam.position=s.hero.position
	tick(s,0.)

func enter(s):
	s.cancel_trip()
	s.has_pointer=false
	s.hover=-1
	s.cam.offset=Vector2.ZERO
	s.sprite.play("",s.facing)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	for node in [s.bird,s.flourishes,s.sky]:
		if node.visible:
			hidden_nodes.append(node)
			node.hide()
	for node in s.get_node("Overlay").get_children():
		if node!=s.hint and node!=banner and node!=s.menu and node.visible:
			hidden_nodes.append(node)
			node.hide()
	active=true
	banner.show()
	auto_dir=0
	in_town=path.city_at(s.hero.position)
	until=0
	s.weather.splashes.clear()
	climate.sky.x=s.weather.rain
	climate.sky.z=minf(climate.sky.z,1.-s.weather.rain)
	banner.text="北林岔路    ·    "+climate.clock_text()+"    烟雨柳津 ↗"
	s.hint.text="沿驿道向东北行走    ·    L 自动前进    H 返程"

func leave(s):
	if not active: return
	auto_dir=0
	active=false
	in_town=false
	wind.hide()
	banner.hide()
	s.weather.show()
	road.modulate=Color.WHITE
	road.country.lights.hide()
	s.weather.daylight.color=s.weather.light(s)
	for n in hidden_nodes: n.show()
	hidden_nodes.clear()
	s.hero.modulate=Color.WHITE
	s.hero.z_index=clampi(int(s.hero.position.y),-4096,4096)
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
		KEY_L:
			if not in_town: auto_dir=0 if auto_dir==1 else 1
		KEY_H:
			if not in_town or s.hero.position.distance_to(town.position+ENTRY)<215:
				auto_dir=0 if auto_dir==-1 else -1
		KEY_T: climate.next_weather()
		KEY_N: climate.next_light()
		KEY_SPACE: climate.resume()

func advance(s,dir:Vector2,dt:float):
	var pos:Vector2=s.hero.position
	if not dir.is_zero_approx(): auto_dir=0
	var speed:float=s.Rules.player.run if s.sprinting or auto_dir else s.Rules.player.walk
	var step:=speed*dt
	var rel:=pos-Path.GATE
	var next:=pos+dir*step
	if auto_dir and not in_town and (rel.x<0. or rel.x>path.finish.x or absf(rel.y-path.sample(rel.x).x)>780.):
		auto_dir=0
		tell("先回到东北驿道，再按 L 或 H 沿路疾行")
	if auto_dir:
		var target:Vector2
		if in_town:
			target=town.position+(ENTRY if auto_dir==1 else Vector2(-2,1412))
		else:
			var from:=path.sample(rel.x)
			var d:=clampf(from.y+auto_dir*step,0.,Path.LENGTH)
			target=Path.GATE+path.at(d)
			if absf(from.x-rel.y)>1.: target=Vector2(pos.x,Path.GATE.y+from.x)
			elif auto_dir==1 and path.finish.x-rel.x<step: target=town.position+ENTRY
			elif auto_dir==-1 and rel.x<step: target=Path.GATE
		next=pos.move_toward(target,step)
		if auto_dir==1 and next.distance_to(town.position+ENTRY)<.01: auto_dir=0
	var valley:=next-Path.GATE
	var off_branch:=valley.x<700. and absf(valley.y-path.sample(valley.x).x)>maxf(170.,valley.x*.60)
	var back:=path.wild.valley.grow(-55.).has_point(valley) and (off_branch or valley.x<0. or absf(valley.y-path.sample(valley.x).x)>480.)
	if s.ground.allows(next) and ((valley.x<=0. and auto_dir<0) or (not auto_dir and (back or (valley.x<=0. and dir.x<0. and valley.x> -100.)))):
		s.hero.position=next
		leave(s)
		return
	if path.traversable(next):
		s.hero.position=next
	elif path.traversable(Vector2(next.x,pos.y)): s.hero.position.x=next.x
	elif path.traversable(Vector2(pos.x,next.y)): s.hero.position.y=next.y
	if s.hero.position==pos and auto_dir!=0:
		auto_dir=0
		tell("请先绕过水岸或屋舍，再沿路前行")
	in_town=path.city_at(s.hero.position)
	var delta:Vector2=s.hero.position-pos
	s.walk=delta.length_squared()>.00001
	if s.walk:
		s.face(delta)
		var old:float=s.step
		s.step=fmod(s.step+delta.length()*TAU/s.sprite.art.rig.stride_length(s.sprite.run),TAU)
		if int(old/PI)!=int(s.step/PI):
			var wood:=Art.Grid.wooden(s.hero.position-town.position) if in_town else path.bridge_at(rel)
			s.sounds.foot("wet" if climate.sky.x>.4 else ("wood" if wood else "dirt"),s.sprinting)

func tick(s,dt:float):
	clock+=dt
	climate.tick_weather(dt)
	s.sprinting=Input.is_key_pressed(KEY_SHIFT) or auto_dir!=0
	if dt>0: advance(s,s.keyboard(),dt)
	if not active: return
	var pos:Vector2=s.hero.position
	var rel:=pos-Path.GATE
	var city:=pos-town.position
	var outskirts:=1.-smoothstep(0.,630.,pos.distance_to(pos.clamp(town.position,town.position+Art.SIZE)))
	var gap:=rel.distance_to(rel.clamp(path.wild.valley.position,path.wild.valley.end))
	var near_road:=1.-smoothstep(160.,480.,absf(rel.y-path.sample(rel.x).x))
	var forest:=maxf(smoothstep(0.,480.,rel.x)*near_road,smoothstep(0.,370.,gap))
	var view:=forest*(1.-outskirts)
	var z:float=s.zoom_level*lerpf(1.,.83,view)
	var center:=pos-Vector2(0,lerpf(34.,99.,view))
	var half:=Vector2(641,361)/z
	center=center.clamp(path.wild.bounds.position+Path.GATE+half,path.wild.bounds.end+Path.GATE-half)
	var blend:=1.-exp(-11.*dt) if dt>0. else 1.
	s.cam.zoom=s.cam.zoom.lerp(Vector2.ONE*z,blend)
	s.cam.position=s.cam.position.lerp(center,blend)
	s.cam.force_update_scroll()
	if gap<1400.: s.get_node("Village").tick(s.time,pos,s.cam.position,dt)
	s.hero.z_index=100
	var tint:=climate.outdoor_light()*Color.WHITE.lerp(Color("c1d1e2"),climate.sky.x*.55)
	s.sprite.raining=climate.sky.x>.45
	s.sprite.outdoors=not s.sprite.raining
	# 两侧在同一帧更新，雨丝共用世界空间，柳津只叠加局部水纹。
	s.weather.daylight.color=s.weather.light(s).lerp(Color.WHITE,forest)
	road.modulate=Color.WHITE.lerp(tint*Color.WHITE.lerp(Color("dce6de"),climate.sky.y*.32),forest)
	s.hero.modulate=Color.WHITE.lerp(tint,forest)
	town.tick(clock,climate)
	wind.visible=city.x> -1100.
	wind.time=clock
	wind.rain=climate.sky.x
	wind.night=climate.night
	wind.ripples_only=true
	wind.queue_redraw()
	road.country.lights.update(center-Path.GATE,clock,climate)
	road.shade.set_shader_parameter("clock",clock)
	road.shade.set_shader_parameter("sun",climate.sky.z*climate.sunlight().y)
	s.weather.center=center
	s.weather.player=pos
	s.weather.clock=s.time
	s.weather.rain=climate.sky.x
	s.weather.lee=0.
	s.weather.queue_redraw()
	if not s.sounds.muted:
		s.sounds.layers.rain.volume_db=linear_to_db(.0001+.31*climate.sky.x)
		var water:=.18*(1.-smoothstep(12.,450.,path.wild.shore(rel)))+.17*outskirts+.28*(1.-smoothstep(80.,560.,absf(rel.x-path.stream)))
		s.sounds.layers.brook.volume_db=linear_to_db(.0001+water)
	s.sprite.tick(dt,s.facing)
	s.stride=move_toward(s.stride,1. if s.walk else 0.,dt*9.)
	s.animate(s.stride>0.,dt)
	var d:=path.sample(rel.x).y
	var title:String="烟雨柳津" if in_town else road.region(d)+"   %d%%"%roundi(d/Path.LENGTH*100.)
	if in_town and Rect2(Vector2.ZERO,Art.SIZE).has_point(city):
		title=Art.Grid.BLOCKS[Art.Grid.index(city)].title
	var roaming:=not in_town and (rel.x<0. or rel.x>path.finish.x or absf(rel.y-path.sample(rel.x).x)>780.)
	if roaming: title=path.wild.title(rel)
	banner.text="%s   ·   %s   %s"%[title,climate.clock_text(),climate.NAMES[climate.weather]]
	var hint:="L 前往柳津    H 返回北林    WASD 接管    Shift 跑    T 天气    N 时辰"
	if in_town:
		hint="向西走回驿道    H 自动返程    向东至广场    石桥通南岸" if city.distance_to(ENTRY)<215 else "西口接驿道    南街石阶通郊野    T 天气    N 时辰    空格 自动"
	elif roaming: hint="Tab 查看山野道路    Shift 跑    N 时辰    T 天气    空格 自动"
	elif rel.x<106 and not auto_dir: hint="L 沿驿道前往烟雨柳津    向西走回北林    WASD 自由行走"
	s.hint.text=notice if clock<until else hint
	s.hint.size.x=s.hint.get_minimum_size().x+56
	s.hint.position.x=(1280-s.hint.size.x)*.5
