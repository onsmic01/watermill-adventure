extends Node2D
const Rules=preload("res://logic/rules.gd")
const IceBlade=preload("res://logic/ice_blade.gd")

const Ground=preload("res://logic/ground.gd")
const VillageEffects=preload("res://logic/effects.gd")
const PAGES=[Vector2(352,447),Vector2(425,735),Vector2(1225,607)]
const NAMES=["红屋台阶","货车旁","桥东小路"]
const MILL=Vector2(1097,383)
const DOORS=[MILL,Vector2(296,415),Vector2(2090,350),Vector2(1680,-680),Vector2(511,482),Vector2(291,769),Vector2(1692,54),Vector2(533,1076)]
const ACTIONS=["进入磨坊","敲红屋的门","询问药师","进入星落矿井","查看路牌","逛杂货车","查看路牌","查看路牌"]
const EXIT=Vector2(640,650)
var beacons=preload("res://logic/beacons.gd").new()
var towers=preload("res://logic/waytowers.gd").new()
var creator:=ColorRect.new()
var initial_choice:=false
var choice_note:Label
var choice_back:Button
var atlas=preload("res://logic/atlas.gd").new()
var talents=preload("res://logic/talents.gd").new()
var relics=preload("res://logic/relics.gd").new()
const Trip=preload("res://logic/liujin_trip.gd")
const ROAD=15
const Climate=preload("res://logic/jiangnan_climate.gd")
var world_clock:=Climate.new()
var trip:=Trip.new()
var doorway:=preload("res://logic/doorway.gd").new()
var express:=false
var mine=preload("res://logic/mine.gd").new()
var inside:=false
var room=Ground.new()
var interior:=Sprite2D.new()
var sprinting:=false
var journal=preload("res://logic/journal.gd").new()
var save_status:Label
var bag=preload("res://logic/wardrobe.gd").new()
var battle=preload("res://logic/battle.gd").new()
var minimap=preload("res://logic/minimap.gd").new()
var vitals=preload("res://logic/vitals.gd").new()
var weather=preload("res://logic/weather.gd").new()
var bird=preload("res://logic/finch.gd").new()
var sounds=preload("res://logic/soundscape.gd").new()
var flourishes=preload("res://logic/flourishes.gd").new()
var found_cave:=false
var stride:=0.0
const START=Vector2(773,508)
var ground=Ground.new()
@onready var hero=$Hero
@onready var sprite=$Hero/Sprite
@onready var cam=$Camera
var time:=0.0
var step:=0.0
var facing:=1
var taken:=[false,false,false]
var delivered:=false
var zoom_level:=1.2
var paused:=false
var sky
var hint:Label
var quest:Label
var status:Label
var menu:ColorRect
var font:=SystemFont.new()
var audio:AudioStreamPlayer
var walk:=false
var msg:=""
var expiry:=0.0
var route:Array[Vector2]=[]
var pending:=-1
var hover:=-1
var marker:=Vector2.ZERO
var marker_until:=0.0
var marker_color:=Color.WHITE
var pointer:Vector2
var has_pointer:=false

var spells=preload("res://magic/world.gd").new()

func _ready():
	# 仅在组装场景时接入武器，保持人物骨架、动作和原始图层独立。
	sprite.art=preload("res://logic/equipped_art.gd").new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	$Village.setup(ground,trip.path)
	add_child(trip)
	trip.prepare(self)
	trip.add_child(towers)
	towers.setup(self)
	add_child(doorway)
	room.bake(true)
	add_child(battle)
	battle.setup(self)
	add_child(beacons)
	beacons.setup(self)
	$Overlay.add_child(vitals)
	vitals.setup(self)
	interior.texture=preload("res://assets/environment/mill.png")
	interior.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	interior.position=Vector2(640,360)
	interior.scale=Vector2(1280,720)/interior.texture.get_size()
	interior.z_index=-3900
	add_child(interior)
	add_child(mine)
	mine.setup(self)
	add_child(weather)
	add_child(sounds)
	add_child(bird)
	add_child(flourishes)
	flourishes.z_index=3000
	sky=VillageEffects.new()
	sky.z_index=3500
	add_child(sky)
	audio=AudioStreamPlayer.new()
	add_child(audio)
	quest=badge($Overlay,Vector2(25,116),Vector2(282,63),17)
	status=badge($Overlay,Vector2(962,23),Vector2(180,46),16)
	action_button($Overlay,"地图 Tab",Vector2(719,23),Vector2(110,46),func(): atlas.open())
	$Overlay.get_child(-1).name="AtlasButton"
	action_button($Overlay,"行囊 B",Vector2(842,23),Vector2(111,46),open_bag)
	action_button($Overlay,"菜单",Vector2(1150,23),Vector2(105,46),toggle_menu)
	hint=badge($Overlay,Vector2(265,646),Vector2(750,48),19)
	$Overlay.add_child(minimap)
	minimap.setup(self)
	menu=ColorRect.new()
	menu.color=Color("101f32a8")
	menu.size=Vector2(1280,720)
	$Overlay.add_child(menu)
	var help=badge(menu,Vector2(350,88),Vector2(580,548),21)
	help.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	help.text="\n水车村  /  旅人图鉴     v1.0\n\nP 魔法手册   ·   1–8 施法   ·   鼠标瞄准\nWASD 移动   ·   Shift 奔跑   ·   空格 闪避\n右键行走   ·   左键交互或挥剑   ·   Q 冰晶\nL 柳津   ·   N 矿井   ·   E 晶潮靴   ·   G 交互   ·   Tab 地图\nB 行囊   ·   I 遗物   ·   J 公会   ·   K 天赋   ·   Y 换武器"
	save_status=badge(menu,Vector2(375,356),Vector2(530,54),17)
	action_button(menu,"保存    F5",Vector2(395,566),Vector2(238,48),save_journey.bind(false))
	action_button(menu,"读取    F9",Vector2(647,566),Vector2(238,48),save_journey.bind(true))
	if "--pixel-check" in OS.get_cmdline_user_args(): journal.folder="user://qa-pixel/"+str(OS.get_process_id())
	if "--check-village" in OS.get_cmdline_user_args(): journal.folder="user://qa-trips/"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	action_button(menu,"继续探索    Esc",Vector2(395,436),Vector2(490,52),toggle_menu)
	action_button(menu,"创建世界    R",Vector2(395,501),Vector2(238,52),choose_world)
	action_button(menu,"退出游戏    Q",Vector2(647,501),Vector2(238,52),get_tree().quit)
	menu.hide()
	$Overlay.add_child(bag)
	bag.setup(self)
	$Overlay.add_child(atlas)
	atlas.setup(self)
	creator.color=Color("0a1727aa")
	creator.size=Vector2(1280,720)
	$Overlay.add_child(creator)
	var title=badge(creator,Vector2(318,160),Vector2(644,400),26)
	title.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	title.text="\n水车村   ·   像素版 1.0"
	choice_note=badge(creator,Vector2(363,249),Vector2(554,58),17)
	action_button(creator,"仅传送塔",Vector2(365,337),Vector2(265,64),start_world.bind(false))
	action_button(creator,"自由传送",Vector2(650,337),Vector2(265,64),start_world.bind(true))
	action_button(creator,"返回",Vector2(365,447),Vector2(550,55),back_from_choice)
	choice_back=creator.get_child(-1)
	add_child(spells)
	restart()
	if "--check-village" in OS.get_cmdline_user_args():
		verify.call_deferred()
	elif "--pixel-check" in OS.get_cmdline_user_args():
		preload("res://logic/pixel_check.gd").run.call_deferred(self)
	elif "--liujin-road" in OS.get_cmdline_user_args():
		goto_point(Trip.Path.GATE,ROAD)
	else:
		choose_world(true)

func choose_world(first:=false):
	initial_choice=first
	paused=true
	sounds.freeze(true)
	menu.hide()
	creator.show()
	choice_note.text="仅传送塔可抵达七座塔    ·    自由传送可选地图上的可行走地面" if first else "创建后重新开始，未保存的进度会丢失。原存档保留。"
	choice_back.text="读取最近存档" if first else "返回菜单    Esc"

func back_from_choice():
	if initial_choice:
		journal.confirm_until=Time.get_ticks_msec()+4500
		var result:String=journal.load_latest(self)
		if creator.visible: choice_note.text=result
	else:
		creator.hide()
		menu.show()

func start_world(free:bool):
	restart()
	towers.free=free
	battle.say("自由传送  ·  Tab 选点后点击传送" if free else "仅传送塔  ·  Tab 选择青色塔标")

func action_button(parent:Node,caption:String,at:Vector2,box:Vector2,action:Callable):
	var b=Button.new()
	b.text=caption
	b.focus_mode=Control.FOCUS_NONE
	b.position=at
	b.size=box
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("26354b") if state=="normal" else Color("795336" if state=="hover" else "4d3522")
		style.set_border_width_all(2)
		style.border_color=Color("e2b66b")
		style.set_corner_radius_all(9)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("ffedbe"))
	parent.add_child(b)
	b.pressed.connect(action)

func open_bag():
	if not bag.visible: bag.open()

func save_journey(read:bool):
	var result:String=journal.load_latest(self) if read else journal.save(self)
	if paused: save_status.text=result
	elif trip.active: trip.tell(result)
	else: battle.say(result,3.9)

func toggle_menu():
	journal.confirm_until=0
	save_status.text="按 F5 保留新记录   ·   F9 读取最近一次记录"
	paused=not paused
	sounds.freeze(paused)
	audio.stream_paused=paused
	menu.visible=paused
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func badge(parent:Node,at:Vector2,box:Vector2,px:int)->Label:
	var label=Label.new()
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style=StyleBoxFlat.new()
	style.bg_color=Color("202332eb")
	style.set_border_width_all(2)
	style.border_color=Color("e2b66b")
	style.set_corner_radius_all(10)
	style.shadow_size=5
	style.shadow_color=Color("1a10114d")
	label.add_theme_stylebox_override("normal",style)
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",Color("ffedbe"))
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.position=at
	label.size=box
	parent.add_child(label)
	return label

func restart():
	spells.clear_field()
	spells.previous_zone=0
	spells.last_pos=START
	spells.cooldown.fill(0.0)
	creator.hide()
	towers.free=false
	trip.leave(self)
	trip.show()
	atlas.close()
	beacons.reset()
	mine.leave()
	position=Vector2.ZERO
	talents=preload("res://logic/talents.gd").new()
	relics=preload("res://logic/relics.gd").new()
	mine.stage=0
	mine.worn=false
	mine.was_dashing=false
	mine.cool=0.
	journal.confirm_until=0
	cam.offset=Vector2.ZERO
	cancel_trip()
	marker_until=0
	has_pointer=false
	hover=-1
	inside=false
	$Village.show()
	interior.hide()
	stride=0
	found_cave=false
	hero.position=START
	hero.z_index=int(START.y)
	cam.position=START-Vector2(0,34)
	walk=false
	cam.zoom=Vector2.ONE*1.2
	cam.force_update_scroll()
	zoom_level=1.2
	paused=false
	menu.hide()
	taken.fill(false)
	delivered=false
	facing=1
	sprite.reset()
	battle.reset()
	bag.reset()
	bird.reset()
	weather.reset()
	sounds.freeze(false)
	audio.stop()
	audio.stream_paused=false
	flourishes.clear()
	time=0
	world_clock=Climate.new()
	trip.climate=world_clock
	expiry=0
	step=0
	sprite.flip_h=false
	animate(false)
	refresh()

func _unhandled_input(e):
	if creator.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE and not initial_choice: back_from_choice()
			elif e.keycode==KEY_F9 and initial_choice: back_from_choice()
		return
	if doorway.active: return
	if atlas.visible:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_TAB,KEY_ESCAPE]: atlas.close()
		return
	if not paused and not bag.visible and battle.down<=0 and spells.handle(e): return
	if trip.active and not paused:
		if not (e is InputEventKey and e.keycode in [KEY_TAB,KEY_ESCAPE,KEY_F5,KEY_F9,KEY_M]):
			trip.input(self,e)
			return
	if bag.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_K or (bag.talent_open and e.keycode==KEY_ESCAPE): bag.choose(43)
			elif e.keycode==KEY_J or (bag.guild_open and e.keycode==KEY_ESCAPE): bag.choose(39)
			elif e.keycode==KEY_I or (bag.collection and e.keycode==KEY_ESCAPE): bag.choose(28)
			elif e.keycode==KEY_V or (bag.show_views and e.keycode==KEY_ESCAPE): bag.choose(21)
			elif e.keycode in [KEY_B,KEY_ESCAPE]: bag.close()
		return
	if battle.down>0. and not paused and not (e is InputEventKey and e.keycode==KEY_ESCAPE): return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_TAB:
				atlas.open()
			KEY_C:
				if not paused: beacons.cast()
			KEY_F5,KEY_F9:
				save_journey(e.keycode==KEY_F9)
			KEY_I,KEY_J,KEY_K:
				if not paused:
					open_bag()
					if bag.visible: bag.choose(28 if e.keycode==KEY_I else (39 if e.keycode==KEY_J else 43))
			KEY_B:
				open_bag()
			KEY_ESCAPE:
				toggle_menu()
			KEY_R:
				if paused: choose_world()
			KEY_M:
				sounds.toggle()
				audio.volume_db=-80 if sounds.muted else 0
				msg="音效已关闭" if sounds.muted else "音效已开启"
				expiry=time+1.6
			KEY_L:
				if not paused and not inside and not sprite.is_busy() and beacons.active<0:
					goto_point(Trip.Path.GATE,ROAD)
			KEY_N:
				if not paused and not inside and not sprite.is_busy():
					goto_point(DOORS[3],6)
			KEY_E:
				if not paused and relics.clears>0:
					mine.worn=not mine.worn
					bag.apply()
					battle.say("穿上晶潮靴   ·   闪避落地冻结周围敌人" if mine.worn else "已卸下晶潮靴")
			KEY_Z:
				if not paused and not sprite.is_busy():
					sprite.stowed=not sprite.stowed
					sounds.play_fx("swoosh",1.65,-15.)
					msg="收起了%s   ·   左键仍可挥击"%IceBlade.TITLE if sprite.stowed else "拔出了"+IceBlade.TITLE
					expiry=time+1.45
			KEY_T:
				if not paused:
					msg=weather.cycle()
					expiry=time+2.8
			KEY_SPACE:
				if not paused: start_dash()
			KEY_X,KEY_F:
				if not paused and not sprite.is_busy():
					cancel_trip()
					if e.keycode==KEY_X:
						sprite.play("" if sprite.state=="sit" else "sit",facing)
					else: sprite.play("wave",facing)
			KEY_Q:
				if paused: get_tree().quit()
				else: cast_ice(look_target())
			KEY_G,KEY_E,KEY_ENTER:
				if not paused and not sprite.is_busy():
					cancel_trip()
					interact()
	if paused: return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pointer=e.position
		has_pointer=true
		update_pointer()
		if e is InputEventMouseMotion and not walk and route.is_empty() and stride==0 and sprite.state=="" and vitals.hit_button(pointer)<0:
			face(get_global_transform_with_canvas().affine_inverse()*pointer-hero.position+Vector2(0,40))
	if e is InputEventMouseButton and e.pressed and not paused:
		if not inside and e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_level=minf(1.75,zoom_level+0.12)
		if not inside and e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_level=maxf(0.85,zoom_level-0.12)
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var hit:int=vitals.hit_button(pointer)
			if hit>=0:
				if hit==2: beacons.cast()
				elif hit==0: cast_ice(battle.nearest_aim())
				else: start_dash()
				return
			var world=get_global_transform_with_canvas().affine_inverse()*e.position
			if hover>=0:
				if sprite.is_busy(): return
				goto_point(target_for(hover),hover)
			elif e.button_index==MOUSE_BUTTON_RIGHT:
				goto_point(world,-1)
			else:
				cancel_trip()
				if not sprite.is_busy(): face(world-hero.position+Vector2(0,34))
				if sprite.weapon==3:cast_ice(sprite.aim)
				elif sprite.weapon==1:
					if not sprite.is_busy():sprite.play("finish",facing)
				else:sprite.attack(facing)

func mark(p:Vector2,tint:Color):
	marker=p
	marker_color=tint
	marker_until=time+0.4

func cancel_trip():
	express=false
	route.clear()
	pending=-1

func goto_point(goal:Vector2,action:int):
	cancel_trip()
	expiry=0
	if action>=0 and action not in [ROAD,3,6] and nearby()==action:
		interact()
		return
	route=(room if inside else ground).path(hero.position,goal)
	if route.is_empty():
		mark(goal,Color("ff7664"))
		msg="这里走不到，试试地毯或门口" if inside else "这里走不到，试试小路或桥面"
		expiry=time+1.4
		return
	pending=action
	mark(goal,Color("a6ffe9"))

func target_for(i:int)->Vector2:
	if i==ROAD: return Trip.Path.GATE
	if i>=12: return beacons.POINTS[i-12]
	if mine.active and i==11: return mine.CHEST
	if inside: return EXIT
	return PAGES[i] if i<3 else DOORS[i-3]

func update_pointer():
	if not has_pointer or paused: return
	var p:Vector2=get_global_transform_with_canvas().affine_inverse()*pointer
	hover=-1
	if inside:
		if mine.active and mine.stage==2 and p.distance_to(mine.CHEST-Vector2(0,24))<49: hover=11
		if Rect2(555,609,170,109).has_point(p): hover=3
	else:
		for i in 3:
			if beacons.active<0 and p.distance_to(beacons.POINTS[i]-Vector2(0,141))<68: hover=12+i
		for i in DOORS.size():
			var d:Vector2=p-DOORS[i]
			var size:Vector2=[Vector2(65,192),Vector2(68,153),Vector2(69,174),Vector2(108,234),Vector2(42,102),Vector2(92,154),Vector2(42,102),Vector2(42,102)][i]
			if absf(d.x)<size.x and d.y<2 and d.y> -size.y: hover=i+3
		for i in 3:
			if not taken[i] and p.distance_to(PAGES[i]-Vector2(0,18))<32: hover=i
		if beacons.active<0 and p.distance_to(Trip.Path.GATE-Vector2(0,69))<49: hover=ROAD
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover>=0 or vitals.hit_button(pointer)>=0 else Input.CURSOR_ARROW)

func face(d:Vector2):
	if d.length_squared()<.00001 or sprite.is_busy(): return
	sprite.aim=d.normalized()
	facing=clampi(roundi(atan2(absf(d.x),d.y)*4./PI),0,4)
	sprite.flip_h=d.x<0 and facing in [1,2,3]

func look_target()->Vector2:
	if not has_pointer: return sprite.aim
	return get_global_transform_with_canvas().affine_inverse()*pointer-hero.position+Vector2(0,34)

func ice_cost()->float:
	return maxf(0.,Rules.ice.cost-talents.cfg.discount) if 8 in talents.learned and battle.health*2<=Rules.player.hp else Rules.ice.cost

func cast_ice(direction:Vector2):
	if sprite.is_busy() or sprite.spell_cd>0.: return
	if battle.mana<ice_cost():
		battle.say("法力不足   ·   按 X 静坐恢复",1.2)
		return
	battle.mana-=ice_cost()
	cancel_trip()
	face(direction)
	sprite.spell_cd=Rules.ice.cooldown
	sprite.play("cast",facing)

func start_dash():
	if sprite.cooldown>0 or sprite.state=="dash": return
	cancel_trip()
	var d:=keyboard()
	if d.is_zero_approx(): d=sprite.aim
	sprite.play("",facing)
	face(d)
	sprite.dash_dir=d
	sprite.cooldown=Rules.player.dash_cooldown
	sprite.play("dash",facing)
	if bag.has(0):
		battle.mana=minf(Rules.player.mana,battle.mana+Rules.gear.badge)
		battle.ring(hero.position,44,Color("b9f2bb"))
	flourishes.puff(hero.position,d,9)
	sounds.play_fx("evade")

func keyboard()->Vector2:
	var x=int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y=int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x,y).normalized()

func control(delta:float):
	var input:=keyboard()
	sprinting=(express and input.is_zero_approx()) or Input.is_key_pressed(KEY_SHIFT)
	var speed:float=Rules.player.run if sprinting else Rules.player.walk
	if sprite.state=="dash":
		var u:float=sprite.ratio()
		var v:float=minf(1.,(sprite.age+delta)/sprite.LENGTH["dash"])
		var portion:float=(1.-u)*(1.-u)-(1.-v)*(1.-v)
		move_hero(sprite.dash_dir*Rules.player.dash_distance*portion)
		flourishes.trail(hero,sprite)
		return
	if sprite.is_busy(): speed*=.44
	if not input.is_zero_approx():
		cancel_trip()
	if route.is_empty():
		move_hero(input*speed*delta)
	elif not sprite.is_busy():
		advance_trip(speed*delta)

func advance_trip(distance:float):
	# Spend the whole frame's movement, including at corners.
	while distance>0 and not route.is_empty():
		var previous:Vector2=hero.position
		var offset:Vector2=route.front()-previous
		var travel:=minf(offset.length(),distance)
		move_hero(offset.limit_length(travel))
		distance-=travel
		if hero.position.distance_to(route[0])<.005:
			hero.position=route.pop_front()
			if route.is_empty():
				var action=pending
				cancel_trip()
				if action>=0 and nearby()==action: interact()
		elif hero.position.distance_to(previous)<.001 or travel==0:
			cancel_trip()
			msg="路被挡住了，请换一个落脚点"
			expiry=time+1.4

func move_hero(motion:Vector2):
	if motion.is_zero_approx(): return
	var was:Vector2=hero.position
	hero.position=(room if inside else ground).slide(was,motion)
	var d:Vector2=hero.position-was
	if d.length_squared()<.00001: return
	face(d)
	walk=true
	var old_step:=step
	if sprite.state!="dash":
		step=fmod(step+d.length()*TAU/sprite.art.rig.stride_length(sprite.run),TAU)
	if int(old_step/PI)!=int(step/PI) and sprite.state!="dash":
		var surface:String="wood" if inside else $Village.footing(hero.position)
		if weather.wet():
			weather.step_at(hero.position)
			surface="wet"
		elif surface!="wood": flourishes.puff(hero.position,d.normalized(),4 if sprinting else 2)
		sounds.foot(surface,sprinting)

func animate(moving:bool,delta:=0.):
	sprite.draw_pose(facing,step,smoothstep(0.,1.,stride) if moving else 0.,delta,sprinting,walk)

func follow(delta:float):
	hero.z_index=int(hero.position.y)
	if inside: return
	var z=lerpf(cam.zoom.x,zoom_level,1-exp(-10*delta))
	cam.zoom=Vector2.ONE*z
	var ext=Vector2(641,361)/z
	var low=trip.path.wild.bounds.position+Trip.Path.GATE+ext
	var high=trip.path.wild.bounds.end+Trip.Path.GATE-ext
	var target=(hero.position-Vector2(0,34)).clamp(low,high)
	cam.position=cam.position.lerp(target,1-exp(-11*delta)).clamp(low,high)
	cam.force_update_scroll()

func _process(elapsed:float):
	spells.layer.visible=not (paused or bag.visible or atlas.visible or doorway.active)
	if paused or bag.visible or atlas.visible or spells.book: return
	var delta:=minf(elapsed,.065)
	time+=delta
	# 所有地图和过门动画只在这里推进一次时辰。手动跳到目标时辰后继续流逝。
	world_clock.tick_time(delta)
	if world_clock.target<0.: world_clock.manual_time=false
	if doorway.active:
		doorway.tick(self,delta)
		return
	walk=false
	if trip.active:
		trip.tick(self,delta)
		spells.step_world(delta)
		return
	if battle.down<=0.: control(delta)
	if trip.active or doorway.active: return
	var leaving:bool=not inside and beacons.active<0 and route.is_empty() and battle.down<=0.
	var fork:float=hero.position.x-Trip.Path.GATE.x
	var on_branch:=fork>20. and absf(hero.position.y-Trip.Path.GATE.y-trip.path.sample(fork).x)<maxf(100.,fork*.52)
	var dir:=keyboard()
	var edge:bool=(hero.position.y<Ground.WORLD.position.y+47. and dir.y<0.) or (hero.position.x>Ground.WORLD.end.x-47. and dir.x>0.)
	if leaving and (edge or (on_branch and (fork>160. or dir.x>0.))) and not sprite.is_busy() and trip.path.traversable(hero.position):
		trip.enter(self)
		return
	weather.update(self,delta)
	sounds.update(self)
	sprite.outdoors=not inside and weather.rain<.22
	sprite.tick(delta,facing)
	flourishes.update(self,delta)
	battle.update(delta)
	spells.step_world(delta)
	mine.tick(delta)
	beacons.update(delta)
	vitals.queue_redraw()
	cam.offset=battle.offset
	stride=move_toward(stride,1. if walk else 0.,delta*(9. if walk else 8.))
	animate(stride>0.,delta)
	bird.update(self,delta)
	follow(delta)
	if not inside: $Village.tick(time,hero.position,cam.position,delta)
	update_pointer()
	sky.queue_redraw()
	refresh()

func nearby()->int:
	if mine.active and mine.stage==2 and hero.position.distance_to(mine.CHEST)<85: return 11
	if inside: return 3 if hero.position.distance_to(EXIT)<90 else -1
	if beacons.active<0 and hero.position.distance_to(Trip.Path.GATE)<82: return ROAD
	for i in 3:
		if hero.position.distance_to(beacons.POINTS[i]-Vector2(0,40))<105: return 12+i
	for i in 3:
		if not taken[i] and hero.position.distance_to(PAGES[i])<76: return i
	for i in DOORS.size():
		if hero.position.distance_to(DOORS[i])<76: return i+3
	return -1

func change_room(enter:bool,cave:=false):
	var gate:Vector2=DOORS[3] if cave else MILL
	if not enter: gate=position+EXIT
	position=gate-EXIT if enter else Vector2.ZERO
	trip.visible=not enter
	cancel_trip()
	inside=enter
	weather.indoors=enter
	weather.queue_redraw()
	sky.queue_redraw()
	battle.indoors(enter)
	beacons.active=-1
	beacons.bloom=0.
	beacons.visible=not enter
	bird.reset()
	interior.visible=enter
	$Village.visible=not enter
	hero.position=Vector2(640,566) if enter else gate
	hero.z_index=int(hero.position.y)
	cam.position=Vector2(640,360) if enter else hero.position-Vector2(0,34)
	cam.zoom=Vector2.ONE if enter else Vector2.ONE*zoom_level
	cam.force_update_scroll()
	facing=4 if enter else 1
	sprite.play("",facing)
	flourishes.clear()
	sprite.flip_h=false
	stride=0
	walk=false
	hover=-1
	marker_until=0
	animate(false)
	msg="磨坊里飘着麦香   ·   点击下方地垫出门" if enter else "回到水车村"
	tone(391)

func interact():
	var i=nearby()
	if i in [3,6]:
		var threshold:Vector2=EXIT if inside else (MILL if i==3 else DOORS[3])
		if hero.position.distance_to(threshold)>.1:
			goto_point(threshold,i)
			return
	if i==ROAD:
		if hero.position.distance_to(Trip.Path.GATE)>.1:
			goto_point(Trip.Path.GATE,ROAD)
			return
		trip.enter(self)
		trip.auto_dir=1
		return
	if i>=12:
		beacons.start(i-12)
		return
	if i==11: mine.claim()
	elif mine.active and i==3: doorway.begin(self,false,true)
	elif i>=0 and i<3:
		taken[i]=true
		sprite.play("pickup",facing)
		msg="找到了！  %s的订单    ·    %d / 3" % [NAMES[i],taken.count(true)]
		tone(525+75*i)
	elif i==3:
		if not inside and not delivered and not taken.has(false):
			delivered=true
			sprite.play("cheer",facing)
			bag.reward()
			msg="委托完成！   风车徽章和 12 金币   ·   按 B 查看行囊"
			tone(784)
		else: doorway.begin(self,not inside,false)
	elif i==4: msg="屋里传来织布声   ·   “刚刚有封信吹到台阶旁了！”" if not taken[0] else "屋里传来有节奏的织布声"
	elif i==5: msg="药师   ·   顺着门前的小路往北走，林子深处有座旧矿洞。"
	elif i==6:
		doorway.begin(self,true,true)
		if not found_cave: tone(656)
		found_cave=true
	elif i==7: msg="← 西草原     ↓ 南桥     → 磨坊、蓝顶药铺"
	elif i==8:
		bag.open(true)
		return
	elif i==9: msg="↑ 沿路向北，旧矿洞     ↓ 药铺、水车村"
	elif i==10: msg="↗ 水车村     ↘ 南桥、东草原     ← 西草原"
	else: msg="靠近门口的地垫再按 G 出门" if inside else "靠近信封、门或路牌，再按 G 交互"
	expiry=time+3.3

func action_name(i:int)->String:
	if i==ROAD: return "沿东北驿道前往烟雨柳津"
	if i>=12: return "打开旅行地图" if beacons.lit[i-12] else "挑战"+beacons.TITLES[i-12]
	if mine.active: return "开启宝箱" if i==11 else "返回北林"
	if inside: return "离开磨坊"
	if i<3: return "拾取订单"
	if i==3 and not delivered and not taken.has(false): return "交还订单"
	return ACTIONS[i-3]

func refresh():
	$Overlay/AtlasButton.visible=not inside
	var n=taken.count(true)
	var p:Vector2=hero.position
	var region:="水车村"
	if inside: region="水车磨坊"
	elif p.y< -147: region="北境森林"
	elif p.y>1050: region="南部小径"
	elif p.x<60: region="西草原"
	elif p.x>1690: region="东草原"
	quest.text="风里的订单     %d / 3\n%s" % [n,"已送达   ·   风车徽章" if delivered else ("送回磨坊的绿门" if n==3 else "寻找散落的订单")]
	status.text=region+"  ·  "+weather.sky_name()
	if beacons.active>=0:
		quest.text="%s   ·   %.1f 秒\n点亮星印    %d / %d"%[beacons.TITLES[beacons.active],beacons.left,beacons.step,beacons.tracks[beacons.active].size()]
	elif mine.active:
		quest.text=mine.objective()
		status.text="星落矿井  ·  第 %d 轮"%[relics.clears+1]
	elif delivered: quest.text="风里的订单   ·   已送达\n"+("N  重返矿井   ·   I  遗物" if relics.clears>0 else "N   沿北路前往矿井")
	var i=nearby()
	if has_pointer and vitals.hit_button(pointer)>=0 and battle.down<=0.:
		hint.text="春潮   ·   恢复生命并冻结周围敌人" if vitals.hit_button(pointer)==2 else "点击向最近目标释放冰晶   ·   消耗 %d 法力"%ice_cost() if vitals.hit_button(pointer)==0 else "点击朝当前方向闪避"
	elif battle.down>0.: hint.text="原地恢复中   ·   保留金币与委托进度"
	elif battle.message_time>0.: hint.text=battle.message
	elif beacons.active>=0: hint.text="按顺序穿过星印   ·   Shift 奔跑   ·   空格闪避"
	elif expiry>time: hint.text=msg
	elif bird.perched: hint.text="山雀在你掌心停了下来   ·   X 起身"
	elif sprite.state=="sit": hint.text="正在休息   ·   X 起身，或直接移动"
	elif not route.is_empty(): hint.text="正在前往目标    ·    按 WASD 接管移动"
	elif hover>=0: hint.text="左键    "+action_name(hover)
	elif i>=12: hint.text="G   "+action_name(i)
	elif i>=0: hint.text="点击或按 G    "+action_name(i)
	elif mine.active: hint.text="Q 冻结后挥击碎冰    ·    南侧台阶离开"
	elif inside: hint.text="右键或 WASD 移动    ·    点击下方地垫出门"
	elif delivered: hint.text="自由探索    ·    已发现北林旧矿洞" if found_cave else "向西出村挑战史莱姆   ·   沿药铺门前小路往北寻找旧矿洞"
	elif not inside and p.distance_to(battle.foes[0].position)<116: hint.text="稻草陪练   ·   左键三连击   ·   Q 冻结后挥剑可触发碎冰"
	elif battle.heat>.1: hint.text="左键连击   ·   Q 冻结   ·   空格闪避   ·   X 静坐恢复"
	elif time<9: hint.text="WASD 或右键移动   ·   左键交互或挥剑   ·   L 柳津   ·   N 矿井   ·   Tab 地图"
	elif n==3: hint.text="前往桥东侧的水车磨坊，交还订单"
	else:
		var remaining=[]
		for k in 3:
			if not taken[k]: remaining.append(NAMES[k])
		hint.text="线索    ·    "+"    /    ".join(remaining)+"       Esc   菜单"
	hint.size.x=hint.get_minimum_size().x+56
	hint.position.x=(1280-hint.size.x)/2

func tone(freq:int):
	audio.stream=load("res://assets/audio/note%d.res"%freq)
	audio.play()

func send_key(code:Key,down:=true):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code:Key):
	send_key(code)
	send_key(code,false)

func click(at:Vector2,button:=MOUSE_BUTTON_LEFT):
	var screen:=get_viewport().get_final_transform()*at
	var mouse=InputEventMouseMotion.new()
	mouse.position=screen
	Input.parse_input_event(mouse)
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=screen
		event.button_index=button
		event.pressed=down
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func finish_passage():
	for i in 65:
		if not doorway.active: break
		_process(1./60.)

func mouse_test()->bool:
	click(Vector2(1200,44))
	if not paused: return false
	click(Vector2(600,460))
	if paused: return false
	click(Vector2(430,220),MOUSE_BUTTON_WHEEL_UP)
	if zoom_level<=1.2: return false
	for j in 5: click(Vector2(430,220),MOUSE_BUTTON_WHEEL_DOWN)
	if zoom_level!=0.85: return false
	cam.zoom=Vector2.ONE*0.85
	cam.force_update_scroll()
	click(get_global_transform_with_canvas()*Vector2(692,510),MOUSE_BUTTON_RIGHT)
	if route.is_empty(): return false
	for j in 3: await get_tree().process_frame
	if hero.position.x>=START.x: return false
	send_key(KEY_D)
	await get_tree().process_frame
	await get_tree().process_frame
	send_key(KEY_D,false)
	if not route.is_empty(): return false
	for i in 4:
		var target:Vector2=MILL-Vector2(6,76) if i==3 else PAGES[i]-Vector2(0,18)
		click(get_global_transform_with_canvas()*target)
		for j in 800:
			if route.is_empty(): break
			advance_trip(2.57)
		if pending!=-1 or (i<3 and not taken[i]):
			print("Mouse route failed ",i," pos ",hero.position)
			return false
	if not delivered: return false
	follow(1.)
	click(get_global_transform_with_canvas()*(MILL-Vector2(0,72)))
	advance_trip(3.)
	finish_passage()
	if not inside: return false
	click(get_global_transform_with_canvas()*EXIT)
	for i in 80:
		if route.is_empty(): break
		advance_trip(2.57)
	finish_passage()
	if inside: return false
	click(Vector2(1200,44))
	click(Vector2(498,530))
	click(Vector2(490,369))
	return not paused and not delivered and taken.count(true)==0

func verify():
	# Test the same collision and interaction code in both editor and exported builds.
	for i in 18: await get_tree().process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://watermill-test.png")
	if "--check-land" in OS.get_cmdline_user_args():
		set_process(false)
		for point in [["valley",773,520],["orchard",1264,546],["forest",1510,-412],["south",973,1420],["prairie",-330,527]]:
			hero.position=Vector2(point[1],point[2])
			zoom_level=.85
			cam.zoom=Vector2.ONE*zoom_level
			follow(0.)
			await capture(point[0])
		restart()
		set_process(true)
	send_key(KEY_D)
	for i in 6: await get_tree().process_frame
	send_key(KEY_D,false)
	var good=hero.position.x>START.x
	tap(KEY_ESCAPE)
	var pos:Vector2=hero.position
	send_key(KEY_A)
	for i in 3: await get_tree().process_frame
	send_key(KEY_A,false)
	good=good and paused and menu.visible and pos==hero.position
	tap(KEY_R)
	good=good and creator.visible
	click(Vector2(490,369))
	good=good and not paused and hero.position==START
	print("MOVE_PAUSE_RESTART ",good)
	var mouse_ok=await mouse_test()
	print("MOUSE_TEST ",mouse_ok)
	good=good and mouse_ok
	restart()
	set_process(false)
	for p in [Vector2(750,410),Vector2(735,610),Vector2(264,341),Vector2(1159,324),Vector2(303,691)]:
		if ground.allows(p):
			print("Collision missing ",p)
			good=false
	for p in [Vector2(559,261),Vector2(449,402),Vector2(511,455)]:
		if not ground.allows(p):
			print("Decoration blocked ",p)
			good=false
	for rate in [30,60,144]:
		restart()
		var prev:Vector2=hero.position
		var worst:=0.
		for j in rate:
			move_hero(Vector2.RIGHT*Rules.player.walk/rate)
			follow(1./rate)
			worst=maxf(worst,absf(hero.position.distance_to(prev)-Rules.player.walk/rate))
			prev=hero.position
		print("WALK ",rate," fps: ",hero.position.x-START.x," max step error ",worst)
		good=good and absf(hero.position.x-START.x-Rules.player.walk)<.01 and worst<.001
	restart()
	for point in PAGES+[MILL,MILL,EXIT,DOORS[1],DOORS[7],Ground.BRIDGES[1],DOORS[2],DOORS[6],DOORS[3]]:
		goto_point(point,-1)
		for j in 3000:
			if route.is_empty(): break
			advance_trip(3.21)
		if hero.position.distance_to(point)>1:
			print("Route blocked ",point," from ",hero.position," allows ",ground.allows(point))
			good=false
			break
		if point==Ground.BRIDGES[1]: continue
		tap(KEY_G)
		finish_passage()
		print("VISIT ",point," ",msg)
		if mine.active:
			refresh()
			await capture("mine")
			good=good and battle.foes.size()==3
			for f in battle.foes: battle.damage(f,999,false,Vector2.ZERO)
			mine.tick(.01)
			good=good and mine.stage==1
			battle.update(.016)
			mine.tick(1.95)
			battle.queue_redraw()
			refresh()
			await capture("boss")
			var chief=battle.foes[0]
			good=good and battle.ice_hit(chief.position,Vector2.UP) and chief.freeze>0
			battle.damage(chief,999,false,Vector2.ZERO)
			mine.tick(.01)
			hero.position=mine.CHEST+Vector2(0,68)
			refresh()
			battle.queue_redraw()
			await capture("treasure")
			tap(KEY_G)
			good=good and mine.worn and mine.stage==3 and journal.valid(self,journal.collect(self))
			tap(KEY_E)
			good=good and not mine.worn
			tap(KEY_E)
			hero.position=EXIT
			tap(KEY_G)
			finish_passage()
			good=good and not mine.active and battle.foes.size()==battle.SPAWNS.size()
			var victim=battle.foes[1]
			hero.position=victim.position+Vector2(22,0)
			mine.was_dashing=true
			mine.tick(.01)
			good=good and victim.freeze>0.
			hero.position=point
			print("MINE_TEST ",good)
		elif inside:
			good=good and room.allows(hero.position) and not room.allows(Vector2(123,88))
			await capture("mill")
	good=good and delivered and taken.count(true)==3 and not inside and found_cave
	await capture("cave")
	restart()
	hero.position=Vector2(959,528)
	move_hero(Vector2.RIGHT*8)
	stride=1.
	animate(true)
	follow(.01)
	await capture("stride")
	if "--profile-walk" in OS.get_cmdline_user_args():
		good=await profile_walk() and good
	if "--check-actions" in OS.get_cmdline_user_args():
		set_process(false)
		var review=preload("res://logic/motion_review.gd").new(self)
		good=await review.check() and good
		if "--check-spring" in OS.get_cmdline_user_args(): good=await review.spring() and good
		if "--check-battle" in OS.get_cmdline_user_args(): good=await review.battle_test() and good
		if "--check-relics" in OS.get_cmdline_user_args(): good=await review.relics() and good
		if "--check-save" in OS.get_cmdline_user_args(): good=await review.saves() and good
		if "--check-views" in OS.get_cmdline_user_args(): good=await review.views() and good
		if "--film" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			await review.record()
	print("WATERMILL_TEST ",good)
	set_process(false)
	sounds.freeze(false)
	for player in sounds.get_children():
		player.stop()
		player.stream=null
	audio.stop()
	audio.stream=null
	await get_tree().create_timer(.18).timeout
	get_tree().quit(0 if good else 1)

func capture(label:String):
	vitals.queue_redraw()
	if DisplayServer.get_name()=="headless": return
	if not inside:
		cam.position=hero.position-Vector2(0,34)
		$Village.tick(time,hero.position,cam.position,.25)
	cam.force_update_scroll()
	sky.queue_redraw()
	refresh()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://watermill-"+label+".png")


func profile_walk()->bool:
	restart()
	cam.force_update_scroll()
	for j in 4:
		step=PI*.5*j
		facing=2
		stride=1.
		animate(true)
		zoom_level=1.75
		cam.zoom=Vector2.ONE*zoom_level
		await capture("leg"+str(j))
	restart()
	set_process(true)
	send_key(KEY_D)
	var readings:Array[float]=[]
	var last=Time.get_ticks_usec()
	for j in 420:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		if j>=20: readings.append((now-last)/1000.)
		last=now
	send_key(KEY_D,false)
	readings.sort()
	print("RENDER walk frames=",readings.size()," median_ms=",readings[200]," p95_ms=",readings[380]," max_ms=",readings[-1]," travel=",hero.position-START)
	return hero.position.x>START.x+30
