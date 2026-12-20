extends Control
const Land=preload("res://land.gd")
const Armory=preload("res://armory.gd")
const WeaponBar=preload("res://weapon_bar.gd")
var weapon:=0
var rack:=WeaponBar.new()
var hotbar:=WeaponBar.new()
var weapon_preview:=false
var preview_attack:=false
var click_origin:=Vector2.ZERO
var drag_angle:=0.
var click_pending:=false
const GROUPS=["剑盾","长弓","魔法","战斗","日常"]
const INK=Color("132d2e",.95)
const IVORY=Color("fff4d8")
const TEAL=Color("a7cdc0")
const GOLD=Color("f6cc79")
const GREEN=Color("2e5550")
const STAGE=Vector2(0.,4.)
const DODGES:=["Roll","Side","Backstep"]
const JUMPS:=["StandJump","WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"]
const FULL_BODY:=["Kick","Down","Fall","Rise","Stagger","RunStopL","RunStopR","Walk","Run"]
var stage_offset:=Vector2.ZERO
var stage_control:=0.
const Plots=preload('res://plots.gd')
var enabled_before:=0
const SPEED=[.25,.5,.75,1.,1.25,1.5]
var world
var hero
var armory
var moves:Array
var selected:=0
var group:=0
var speed:=3
var clock:=0.
var run_loop_lead:=0.
var length:=1.
var angle:=.72
var tilt:=-17.
var zoom:=5.35
var playing:=true
var repeat:=true
var dragging:=false
var scrubbing:=false
var buttons=[]
var outfit_buttons:Dictionary={}
var fixed_views:Array=[]
var outfits:=[8,8]
var skin_preview:=true
var rows=[]
var list:=VBoxContainer.new()
var scroll:=ScrollContainer.new()
var bar:=HSlider.new()
var play_button:Button
var cycle:Button
var rate:Button
var person:Button
var title:Label
var timer:Label
var hint:Label
var quick:=-1
# The jump owns the player, pelvis, root motion and both legs. The weapon
# clip has its own time so touchdown does not restart it.
var upper:=-1
var upper_clock:=0.
var bow_held:=false
# Shot contains the draw, aim and recoil. Frame 53 starts arrow flight.
const BOW_HOLD:=52.99/74.
const BOW_RELEASE:=53./74.
const GUARD_ACTIONS:=["Raise","Hold","Deflect"]
const ATTACK_RATE:=1.2
const ATTACKS:=["GreatSlash","GreatStep","GreatSweep","Cut","Reverse","Sweep","Chop","Rush","Combo","Pierce","Bash","Kick","Nock","Pull","Loose","Shot","Wand","Spark","Bolt","Surge","Nova","Storm","Channel"]
var stride_weight:=0.
var great_run_weight:=0.
var stride_run:=false
var interactive:=false
var aim_correction:=0.
var last:=Vector2.ZERO
var saved:=Vector2.ZERO
var saved_face:=Vector2.ZERO
var clean:=false
var dock:=Control.new()
var rail:=Control.new()
var back:Button
var face_button:Button
var face_editor
var luna_style:Button
var body_editor
var body_button:Button

func box(color:Color,r:int=9):
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.content_margin_top=2.
	style.content_margin_bottom=2.
	style.set_corner_radius_all(r)
	return style

func panel(parent,rect:Rect2):
	var node:=Panel.new()
	parent.add_child(node)
	node.position=rect.position
	node.size=rect.size
	var s=box(INK,15)
	s.shadow_size=8
	s.shadow_color=Color(0.,0.,0.,.13)
	node.add_theme_stylebox_override("panel",s)
	return node

func label_at(parent,text:String,x,y,w,h,pt:int,col:Color=IVORY):
	var l:=Label.new()
	l.text=text
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",col)
	parent.add_child(l)
	return l

func paint(b:Button,chosen:bool):
	b.add_theme_stylebox_override("normal",box(GOLD if chosen else GREEN,7))
	b.add_theme_color_override("font_color",INK if chosen else IVORY)

func button(parent,text:String,x,y,w,h,callback:Callable,pt:int=15):
	var b:=Button.new()
	parent.add_child(b)
	b.text=text
	b.position=Vector2(x,y)
	b.custom_minimum_size=Vector2(w,h)
	b.size=b.custom_minimum_size
	b.focus_mode=FOCUS_NONE
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",pt)
	b.add_theme_stylebox_override("hover",box(Color("47776b"),7))
	b.add_theme_stylebox_override("pressed",box(Color("98623b"),7))
	b.add_theme_color_override("font_hover_color",IVORY)
	paint(b,false)
	b.pressed.connect(callback)
	return b

var brush=preload("res://brush/stage.gd").new()
var combat=preload("res://combat.gd").new()

var fps_label:Label
var foreground_limit:=-1

func update_frame_budget(focused:bool):
	if foreground_limit<0:return
	var limit:=foreground_limit
	var hz:=DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	if hz>0. and (limit==0 or limit>hz):limit=ceili(hz)
	if not focused:limit=mini(limit,12) if limit>0 else 12
	Engine.max_fps=limit

func _exit_tree():
	if foreground_limit>=0:Engine.max_fps=foreground_limit

func bind(f):
	if DisplayServer.get_name()!="headless":
		foreground_limit=Engine.max_fps
		update_frame_budget(get_window().has_focus())
	get_window().title='风吹原 · 骨骼动画实验室 · B 版 · 教程步态'
	world=f
	world.add_child(combat)
	hero=f.hero
	if OS.get_cmdline_user_args().is_empty():

		group=4
		angle=0.
		tilt=0.
		zoom=3.95
	mouse_filter=MOUSE_FILTER_IGNORE
	theme=Theme.new()
	theme.default_font=f.overview.face
	fps_label=label_at(self,"",0,0,132,28,16)
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position=Vector2(size.x-152.,12.)
	fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.mouse_filter=MOUSE_FILTER_IGNORE
	fps_label.add_theme_constant_override("outline_size",5)
	fps_label.z_index=30
	fps_label.hide()
	load_set()
	if OS.get_cmdline_user_args().is_empty() and hero.index==1:
		selected=moves.find_custom(func(m):return m.id=="BodyStudy")
	add_child(rail)
	add_child(dock)
	var pane=panel(rail,Rect2(0,0,306,668))
	label_at(pane,"风 吹 原     /     东 岸    0.1.7",20,14,270,25,13,GOLD)
	label_at(pane,"骨骼动画实验室",18,41,262,45,27)
	luna_style=button(pane,"白裙",214,46,76,34,show_body,14)
	luna_style.tooltip_text="露娜 · 白裙女孩 · 查看原姿"
	for i in 5:
		buttons.append(button(pane,GROUPS[i],16+i*55,99,51,36,choose.bind(i),14))
	pane.add_child(scroll)
	outfit_buttons[8]=button(pane,"星辉",13,142,45,32,wear_outfit.bind(8),14)
	outfit_buttons[9]=button(pane,"曙光",61,142,45,32,wear_outfit.bind(9),14)
	outfit_buttons[8].tooltip_text="剑与魔法 · 星辉"
	outfit_buttons[9].tooltip_text="剑与魔法 · 曙光"
	outfit_buttons[6]=button(pane,"旅人",109,142,46,32,wear_outfit.bind(6),14)
	outfit_buttons[6].tooltip_text="风渡旅人 · 飞燕与麦穗"
	outfit_buttons[0]=button(pane,"内搭",158,142,58,32,wear_outfit.bind(0),14)
	outfit_buttons[0].tooltip_text="方领针织衫与牛仔裙 / 翻领衫与米色长裤"
	outfit_buttons[7]=button(pane,"基础体",222,142,68,32,show_body,14)
	outfit_buttons[7].tooltip_text="正面展示基础网格，可继续选择动作"
	for k in 4:
		fixed_views.append(button(pane,["原姿","正面","侧面","背面"][k],13+70*k,142,66,32,[show_body,view.bind(0.),view.bind(PI*.5),view.bind(PI)][k],14))
	pane.add_child(rack)
	rack.position=Vector2(16,181)
	rack.setup(self,false)
	get_parent().add_child(hotbar)
	hotbar.setup(self,true)
	scroll.position=Vector2(16,272)
	scroll.size=Vector2(275,327)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.add_theme_constant_override("separation",5)
	person=button(pane,"",16,615,169,38,swap,13)
	face_editor=preload("res://face_editor.gd").new()
	face_button=button(pane,"调脸   V",192,615,98,38,face_editor.enter,14)
	var foot=panel(dock,Rect2(0,0,712,130))
	title=label_at(foot,"",20,8,400,36,19,GOLD)
	timer=label_at(foot,"",482,11,208,28,14,TEAL)
	timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(bar)
	bar.position=Vector2(19,43)
	bar.size=Vector2(674,22)
	bar.focus_mode=FOCUS_NONE
	bar.max_value=1.
	bar.step=.0001
	bar.add_theme_constant_override('center_grabber',0)
	bar.add_theme_stylebox_override("slider",box(GREEN,3))
	bar.add_theme_stylebox_override("grabber_area",box(GOLD,3))
	bar.add_theme_stylebox_override("grabber_area_highlight",box(IVORY,3))
	bar.drag_started.connect(func(): scrubbing=true)
	bar.drag_ended.connect(func(_changed): scrubbing=false)
	bar.value_changed.connect(func(value): clock=value*length; playing=false)
	button(foot,"上一个",18,76,81,36,step.bind(-1))
	play_button=button(foot,"暂停",106,76,87,36,toggle_play)
	paint(play_button,true)
	button(foot,"下一个",200,76,81,36,step.bind(1))
	rate=button(foot,"1.0 ×",299,76,79,36,speed_change)
	cycle=button(foot,"循环",385,76,75,36,loop_change)
	button(foot,"正面",480,76,65,36,view.bind(0.))
	button(foot,"侧面",552,76,65,36,view.bind(PI*.5))
	button(foot,"复位",624,76,68,36,reset_view)
	back=button(self,"进入原野    F2",0,0,155,43,flip)
	hint=label_at(self,"",0,0,515,30,15)
	update_hint()
	body_editor=preload("res://body_editor.gd").new()
	add_child(body_editor)
	body_editor.setup(self)
	body_button=button(self,"体型与动作  T",0,0,135,43,body_editor.toggle)
	hint.add_theme_constant_override("outline_size",5)
	bones_button=button(self,"骨架    B",0,0,105,43,show_bones)
	frame_buttons=[button(self,"− 1 帧",0,0,83,36,frame_step.bind(-1)),button(self,"+ 1 帧",0,0,83,36,frame_step.bind(1))]
	add_child(face_editor)
	face_editor.setup(self)
	face_editor.portrait=preload("res://portrait.gd").new()
	face_editor.portrait.setup(face_editor)
	brush.setup(self)
	get_viewport().size_changed.connect(layout)
	layout()
	hide()
	sync_luna()
	carry()

func update_hint():
	var edges=world.soft_edges
	hint.text="F5 靶 / WASD / 拖转 / 滚轮 / 空格 / H / F4·"+edges.LABELS[edges.mode]
	if not hero.body.visible:
		hint.text+=" / F6·"+hero.PAINT_NAMES[hero.paint_mode]
	else:
		hint.text+=" / F6·"+("肤色" if skin_preview else "灰模")

func layout():
	var area:=get_viewport_rect().size
	scale=Vector2.ONE*minf(area.x/1280.,area.y/720.)
	area/=scale
	hotbar.scale=scale
	hotbar.position=Vector2((area.x-hotbar.size.x)*.5,area.y-hotbar.size.y-18.)*scale
	face_editor.arrange()
	rail.position=Vector2(26,(area.y-668.)*.5)
	body_editor.position=rail.position
	dock.position=Vector2((area.x+306.-712.)*.5,area.y-155.)
	back.position=Vector2(area.x-181.,26.)
	hint.position=Vector2(365,29.)
	brush.arrange()
	bones_button.position=back.position-Vector2(117,0)
	body_button.position=bones_button.position-Vector2(147,0)
	for i in 2:frame_buttons[i].position=dock.position+Vector2(732,18+44*i)

func load_set():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://"+["Rowan","Luna"][hero.index]+".json"))
	moves=data.moves.filter(func(m):return m.id!="RunFlip")
	for m in moves:
		if m.id=="Roll":
			m.name="快滚接跑"
			m.travel=hero.player.get_animation("Roll").get_meta("travel")
	for stage in WeaponBar.GREAT_CHAIN.size():
		moves.append({"id":WeaponBar.GREAT_CHAIN[stage],"name":["大剑一 · 斜劈","大剑二 · 跨步挥砍","大剑三 · 双手横扫"][stage],"g":0,"gear":"great","travel":[[0.,0.]]})
	moves.append({"id":"BodyStudy","name":"白裙 · 原姿" if hero.index==1 else "体型展示 · A 姿势","g":4,"gear":"","travel":[[0.,0.]]})
	armory=Armory.new()
	armory.mount(hero,data)
	hero.weapon_idle=WeaponBar.STANCES[weapon]
	hero.run_slot=weapon

func equip(slot:int):
	if bow_held:
		if slot==weapon or (quick>=0 and moves[quick].id in JUMPS):return
		cancel_bow()
	if quick>=0 or world.map_open or not hero.visible or face_editor.visible:return
	upper=-1
	reset_great_chain()
	if visible:
		brush.reset_effect()
		if slot!=2:brush.set_preview(false)
	weapon=slot
	hero.run_slot=slot
	hero.weapon_idle=WeaponBar.STANCES[slot]
	rack.refresh()
	hotbar.refresh()
	if visible:
		if moves[selected].id=="Run":refresh_run()
		else:preview_weapon(false)
	else:
		world.cancel_run_tap()
		carry()

func refresh_run():
	var phase:=clock/maxf(length,.001)
	hero.footing.restore()
	hero.player.play(hero.run_clip(),0.)
	length=hero.player.current_animation_length
	clock=phase*length
	entry.clear()
	update_run_title()
	draw_pose()

func update_run_title():
	title.text=WeaponBar.NAMES[weapon]+"    /    "+("专用跑步" if weapon and hero.dedicated_run else "通用跑步")

func toggle_run():
	if bow_held or world.map_open or not weapon:return
	if visible and moves[selected].id!="Run":
		selected=moves.find_custom(func(m):return m.id=="Run")
		choose(4,true)
	else:
		hero.dedicated_run=not hero.dedicated_run
		if visible:refresh_run()
	rack.refresh()
	hotbar.refresh()

var great_next:=0
var queued_aim:Array[Vector2]=[]
var attack_aim:=Vector2.ZERO

func lock_attack(direction:Vector2):
	attack_aim=direction
	if direction==Vector2.ZERO:return
	hero.rotation.y=atan2(direction.x,direction.y)
	if visible:angle=hero.rotation.y
	else:world.facing=direction

# Keep the next strike between clicks and buffer one complete extra cycle.
func reset_great_chain():
	great_next=0
	attack_aim=Vector2.ZERO
	queued_aim.clear()

func next_great()->String:
	var id:String=WeaponBar.GREAT_CHAIN[great_next]
	great_next=(great_next+1)%WeaponBar.GREAT_CHAIN.size()
	return id

func preview_weapon(attack:bool,stage:=""):
	var id:String=WeaponBar.ATTACKS[weapon] if attack else WeaponBar.STANCES[weapon]
	if stage!="":id=stage
	selected=moves.find_custom(func(m):return m.id==id)
	if group!=moves[selected].g:choose(moves[selected].g,true)
	else:start(selected)
	weapon_preview=true
	preview_attack=attack
	title.text=WeaponBar.NAMES[weapon]+"    /    "+("持剑待机" if weapon==3 and not attack else moves[selected].name)

func set_upper(id:String,at:=0.):
	attack_aim=Vector2.ZERO
	combat.reset_swing()
	great_run_weight=0.
	armory.launched=false
	upper=moves.find_custom(func(m):return m.id==id)
	upper_clock=at

var bow_cursor:=Vector2.ZERO

func cursor_direction()->Vector2:
	# Project the cursor onto a horizontal plane through the character.
	# This also accounts for camera tilt, follow lag and off-centre framing.
	var cam:Camera3D=world.camera
	var pivot:Vector3=hero.global_position
	pivot.y=(hero.rig.global_transform*hero.rig.get_bone_global_pose(hero.footing.hips).origin).y
	var ray:=cam.project_ray_normal(bow_cursor)
	var aim:Vector3=combat.aim_point(cam,bow_cursor)
	if not aim.is_finite():
		var screen:=bow_cursor-cam.unproject_position(pivot)
		if screen.length()<5.:return Vector2.ZERO
		# A level preview camera has no intersection with the horizontal plane.
		if absf(ray.y)<.001:
			var flat:=cam.global_basis.x*screen.x+cam.global_basis.z*screen.y
			return Vector2(flat.x,flat.z).normalized()
	var origin:=cam.project_ray_origin(bow_cursor)
	var offset:=aim-pivot if aim.is_finite() else origin+ray*((pivot.y-origin.y)/ray.y)-pivot
	return Vector2(offset.x,offset.z).normalized()

func follow_bow()->Vector2:
	var direction:=cursor_direction()
	if direction==Vector2.ZERO:return direction
	var axis:Vector3=armory.global_basis*armory.release_axis
	if armory.arrow.visible and not armory.launched and armory.bow.visible:
		axis=armory.arrow.global_basis.y
	var yaw:=atan2(direction.x,direction.y)-atan2(axis.x,axis.z)
	hero.rotation.y=wrapf(hero.rotation.y+yaw,-PI,PI)
	if visible:angle=hero.rotation.y
	elif hero.player.current_animation not in hero.RUN_IDS and hero.player.current_animation not in ["RunStopL","RunStopR"]:world.facing=direction
	return direction

func release_bow():
	if not bow_held:return
	var direction:=follow_bow()
	bow_held=false
	attack_aim=Vector2.ZERO
	armory.launch_arrow(direction)
	combat.fire(armory,combat.aim_point(world.camera,bow_cursor))
	if upper>=0 and moves[upper].id=="Shot":
		upper_clock=hero.player.get_animation("Shot").length*BOW_RELEASE
	elif visible and preview_attack and moves[selected].id=="Shot":
		clock=length*BOW_RELEASE
		playing=true
	elif quick>=0 and moves[quick].id=="Shot":
		clock=length*BOW_RELEASE
		hero.player.seek(clock,false)

func cancel_bow():
	if not bow_held:return
	attack_aim=Vector2.ZERO
	bow_held=false
	if upper>=0 and moves[upper].id=="Shot":upper=-1
	if visible and preview_attack:preview_weapon(false)
	elif quick>=0 and moves[quick].id=="Shot":
		quick=-1
		interactive=false
		hero.player.play(hero.weapon_idle,.12)
		carry()

func attack_selected(cast_spell:=false,direction:=Vector2.ZERO):
	if cast_spell and weapon!=2:return
	if bow_held or not weapon or world.map_open or not hero.visible:return
	if weapon==3:
		if visible and body_editor.visible:return
		var running:=upper if upper>=0 else (selected if visible and preview_attack else (-1 if visible else quick))
		if running>=0 and moves[running].id in WeaponBar.GREAT_CHAIN:
			if queued_aim.size()<WeaponBar.GREAT_CHAIN.size():queued_aim.append(direction)
			return
	var id:String="Spark" if cast_spell else WeaponBar.ATTACKS[weapon]
	var base:=selected if visible else quick
	var jumping:bool=base>=0 and moves[base].id in JUMPS
	if visible and not jumping:
		if not body_editor.visible:
			preview_weapon(true,next_great() if weapon==3 else id)
			bow_held=weapon==4
			lock_attack(direction)
			if weapon==2 and not cast_spell:
				if brush.chosen<0:brush.chosen=1
				brush.arm(bow_cursor)
			duration=.04
		return
	if visible and body_editor.visible:return
	var active:=upper if upper>=0 else quick
	if active>=0:
		var current:String=moves[active].id
		if not jumping and (current not in ATTACKS and current not in GUARD_ACTIONS):return
		if weapon==1:
			id={"Cut":"Sweep","Sweep":"Rush","Raise":"Bash","Hold":"Bash"}.get(current,id)
	if weapon==3:id=next_great()
	bow_held=id=="Shot"
	if jumping:
		set_upper(id)
		lock_attack(direction)
		if visible:
			if clock>=length:clock=0.
			playing=true
		return
	upper=-1
	world.cancel_run_tap()
	interactive=true
	trigger(id)
	lock_attack(direction)

const ROLL_RATE:=2.0
func action_rate(id:String)->float:
	if id=="Roll":return ROLL_RATE
	if id not in ATTACKS:return 1.
	if id in ["Nock","Pull","Loose","Shot"]:return ATTACK_RATE
	var base:=1. if id=="GreatSlash" else ATTACK_RATE
	return base*1.2

func advance_upper(dt:float):
	if upper<0:return
	var id:String=moves[upper].id
	upper_clock+=dt*action_rate(id)
	var clip_length:float=hero.player.get_animation(id).length
	if bow_held and id=="Shot":upper_clock=minf(upper_clock,clip_length*BOW_HOLD)
	if id=="Hold" and not Input.is_key_pressed(KEY_K):
		set_upper("Deflect")
	elif upper_clock>=clip_length:
		if id in WeaponBar.GREAT_CHAIN and not queued_aim.is_empty():
			set_upper(next_great())
			lock_attack(queued_aim.pop_front())
		elif id in ["Raise","Hold","Bash"] and Input.is_key_pressed(KEY_K):set_upper("Hold")
		elif id=="Raise":set_upper("Deflect")
		else:
			upper=-1
			attack_aim=Vector2.ZERO

func pose_upper():
	var clip:Animation=hero.player.get_animation(moves[upper].id)
	var rig:Skeleton3D=hero.rig
	var hips:=rig.find_bone("Hips")
	var spine:=rig.find_bone("Spine")
	var source_hips:=Quaternion.IDENTITY
	var weight:=smoothstep(0.,.045,upper_clock)
	if moves[upper].id in ATTACKS:weight*=smoothstep(0.,.095,clip.length-upper_clock)
	# Capture the source pelvis rotation without writing to the jump pelvis.
	for k in clip.get_track_count():
		if clip.track_get_type(k)!=Animation.TYPE_ROTATION_3D:continue
		var b:=rig.find_bone(clip.track_get_path(k).get_subname(0))
		if b==hips:
			source_hips=clip.rotation_track_interpolate(k,upper_clock)
			break
	for k in clip.get_track_count():
		if clip.track_get_type(k)!=Animation.TYPE_ROTATION_3D:continue
		var b:=rig.find_bone(clip.track_get_path(k).get_subname(0))
		var ancestor:=b
		while ancestor>=0 and ancestor!=spine:ancestor=rig.get_bone_parent(ancestor)
		if ancestor!=spine:continue
		var q:=clip.rotation_track_interpolate(k,upper_clock)
		if b==spine:
			var pelvis:=rig.get_bone_global_pose(hips).basis.get_rotation_quaternion()
			q=pelvis.inverse()*source_hips*q
		hero.footing.remember(b)
		rig.set_bone_pose_rotation(b,rig.get_bone_pose_rotation(b).slerp(q.normalized(),weight).normalized())

func upper_weapon():
	if attack_aim!=Vector2.ZERO and not bow_held:hero.rotation.y=atan2(attack_aim.x,attack_aim.y)
	var m=moves[upper]
	var clip_length:float=hero.player.get_animation(m.id).length
	var amount:=smoothstep(0.,.045,upper_clock)*smoothstep(0.,.095,clip_length-upper_clock)
	armory.update(m,upper_clock/clip_length,WeaponBar.GEAR[weapon],great_attack_frame(m.id,amount))
	if not visible or (playing and not scrubbing):combat.sample(armory,m.id,upper_clock/clip_length)

func carry(dt:=0.):
	advance_upper(dt)
	if upper>=0:
		pose_upper()
		upper_weapon()
	elif weapon:
		armory.update({"id":hero.player.current_animation,"gear":""},0.,WeaponBar.GEAR[weapon])
	else:armory.hide()
	if bow_held:follow_bow()

func _process(_delta):
	if visible and fps_label.visible:
		fps_label.position.x=get_viewport_rect().size.x-152.
		fps_label.text="%d FPS"%Engine.get_frames_per_second()
	hotbar.visible=not visible and not world.map_open and hero.visible and not world.admin.visible

func toggle_luna():
	if hero.index==1:show_body()

func show_body():
	if face_editor.visible:return
	if hero.index==1:
		if weapon:equip(0)
	else:wear_outfit(7)
	selected=moves.find_custom(func(m):return m.id=="BodyStudy")
	angle=0.
	tilt=0.
	zoom=4.25
	choose(4,true)
	entry.clear()
	draw_pose()

func wear_outfit(id:int):
	if hero.fixed_costume:return
	if face_editor.visible or not outfit_buttons.has(id):return
	outfits[hero.index]=id
	sync_luna()

func campus_body()->MeshInstance3D:
	var layer:MeshInstance3D=hero.model.find_child("Campus",true,false)
	if not layer:
		layer=preload("res://outfit_body.gd").new()
		layer.name="Campus"
		var model=preload("res://campus.gd").new().build(hero.rig,hero.index==1)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://campus.gdshader")
		mat.set_shader_parameter("luna",hero.index==1)
		mat.set_shader_parameter("clouds",preload("res://wind.png"))
		mat.set_shader_parameter("shade_map",hero.shade_map)
		layer.setup(hero,model,mat)
	layer.material_override.set_shader_parameter("white_head",hero.index==1 and not face_editor.portrait.active)
	return layer

func apply_outfit():
	if hero.fixed_costume:
		for mat in hero.surfaces:mat.set_shader_parameter("paint_mode",hero.paint_mode)
		update_hint()
		return
	var luna:bool=hero.index==1
	var id:int=outfits[hero.index]
	var base:MeshInstance3D=hero.model.find_child("QuestBase" if luna else "BaseWear",true,false)
	var boots:MeshInstance3D=hero.model.find_child("QuestBoots",true,false)
	var study:=id==7
	var casual:bool=id==0 and not face_editor.visible
	var flesh:bool=(study and skin_preview) or casual
	hero.select_body(campus_body() if casual else null,study)
	if luna:
		hero.model.find_child("BaseWear",true,false).hide()
	for mat in [hero.clay,hero.grid_clay]:
		mat.set_shader_parameter("skin_preview",flesh)
		mat.set_shader_parameter("luna",luna)
	var head:MeshInstance3D=hero.model.find_child("LunaHead" if luna else "Crown",true,false)
	if luna and not face_editor.portrait.active:
		head.material_override=null
	elif luna and face_editor.portrait.head!=null:
		head.get_surface_override_material(0).set_shader_parameter("study",study)
		head.get_surface_override_material(0).set_shader_parameter("skin_preview",flesh)
		head.get_surface_override_material(0).set_shader_parameter("mantle",id in [6,8,9])
	else:
		head.material_override=hero.clay if study and not flesh else null
		if not luna:
			for i in head.mesh.get_surface_count():
				head.mesh.surface_get_material(i).set_shader_parameter("skin_preview",flesh)
	hero.original_hands.material_override=hero.clay if study else null
	base.visible=not study and not casual
	boots.visible=base.visible
	base.mesh=hero.base_wear.cache[luna][2 if id in [6,8,9] else 0]
	base.get_surface_override_material(0).set_shader_parameter("outfit",6 if id>=8 else id)
	var shoe_mat=boots.get_surface_override_material(0)
	shoe_mat.set_shader_parameter("outfit",6 if id>=8 else id)
	shoe_mat.set_shader_parameter("outfit_boot",true)
	for slot in [&"Armour",&"Tabard",&"Greaves"]:
		hero.equipment[slot].visible=not study and not casual and hero.equipped[hero.index].get(slot,false)
	hero.wear_robe(false,false,id in [6,8,9],id>=8)
	var painted:int=0 if study else hero.paint_mode
	for mat in hero.surfaces:
		mat.set_shader_parameter("paint_mode",painted)
		mat.set_shader_parameter("arcane",id>=8)
		mat.set_shader_parameter("mage",luna)
		mat.set_shader_parameter("dawn",id==9)
	if not study:
		for i in head.mesh.get_surface_count():
			var face=head.get_active_material(i)
			if face is ShaderMaterial:face.set_shader_parameter("paint_mode",painted)
	update_hint()
	hero.tuning.dirty=true
	for i in outfit_buttons:paint(outfit_buttons[i],i==id)

func sync_luna():
	var style=face_editor.portrait
	luna_style.visible=hero.index==1
	for control in outfit_buttons.values():control.visible=not hero.fixed_costume
	for control in fixed_views:control.visible=hero.index==1
	body_button.visible=not clean
	body_button.text="骨骼调整  T" if hero.index==1 else "体型与动作  T"
	face_button.hide()
	style.detach()
	apply_outfit()

func swap():
	brush.reset_effect()
	reset_great_chain()
	cancel_bow()
	face_editor.portrait.detach()
	hero.footing.restore()
	takeoff_pose.clear()
	hero.switch_character()
	load_set()
	sync_luna()
	if visible:
		var t=clock/length
		var was=playing
		var was_weapon:=weapon_preview
		var was_attack:=preview_attack
		if was_weapon:
			var stage:String=moves[selected].id if was_attack and weapon==3 else ""
			if stage in WeaponBar.GREAT_CHAIN:great_next=(WeaponBar.GREAT_CHAIN.find(stage)+1)%WeaponBar.GREAT_CHAIN.size()
			preview_weapon(was_attack,stage)
		else:start(selected)
		entry.clear()
		clock=t*length
		playing=was
		draw_pose()
	elif quick>=0:armory.update(moves[quick],clock/length,WeaponBar.GEAR[weapon],great_attack_frame(moves[quick].id))
	else:carry()

func flip():
	brush.leave()
	combat.clear_stage()
	reset_great_chain()
	hero.tuning.leave_calibration()
	update_hint()
	cancel_jump()
	entry.clear()
	interactive=false
	aim_correction=0.
	quick=-1
	click_pending=false
	dragging=false
	visible=not visible
	hotbar.visible=not visible
	sync_luna()
	world.map_open=false
	world.town_view=false
	world.forest_view=false
	world.landscape_view=false
	world.message_time=0.
	world.message.hide()
	world.overview.hide()
	hero.show()
	world.compass.visible=not visible
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if visible:
		enabled_before=Plots.enabled
		Plots.enabled=8
		Plots.sync(world.land.mats)
		saved=world.p
		saved_face=world.facing
		stage_offset=Vector2.ZERO
		stage_control=0.
		stride_weight=0.
		world.p=STAGE
		world.land.trail.fill(STAGE)
		if weapon:preview_weapon(false)
		else:choose(group,true)
		entry.clear()
		draw_pose()
	else:
		armory.hide()
		Plots.enabled=enabled_before
		Plots.sync(world.land.mats)
		world.p=saved
		world.follow=saved
		world.facing=saved_face
		world.land.trail.fill(saved)
		world.camera.rotation_degrees=Vector3(-Land.ANGLE,0,0)
		world.camera.size=world.zoom
		hero.player.play("Idle")
		hero.pose(saved,saved_face,0.,false,0.)
		world.move_camera(1.)
		carry()
		world.message.text="F2 实验室   左键攻击   K 举盾   Ctrl 翻滚   空格跳跃   F5 练习靶"
		world.message.offset_top=-170
		world.message.offset_bottom=-128
		world.message.offset_left=-400
		world.message.offset_right=400
		world.message_time=8.

func choose(i:int,keep:bool=false):
	group=i
	for k in 5:paint(buttons[k],k==i)
	for b in rows:
		list.remove_child(b)
		b.queue_free()
	rows.clear()
	var first:=-1
	for k in moves.size():
		if moves[k].g!=group:continue
		if first<0:first=k
		var b=button(list,"    %02d     %s"%[rows.size()+1,moves[k].name],0,0,256,40,start.bind(k))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("idx",k)
		rows.append(b)
	scroll.scroll_vertical=0
	start(selected if keep else first)

func start(i:int):
	attack_aim=Vector2.ZERO
	run_loop_lead=0.
	combat.reset_swing()
	great_run_weight=0.
	armory.launched=false
	if moves[i].id not in WeaponBar.GREAT_CHAIN:queued_aim.clear()
	bow_held=false
	upper=-1
	weapon_preview=false
	preview_attack=false
	# Never capture an inverted hip as the next clip's entry pose.
	begin_blend(moves[i].id)
	selected=i
	clock=0.
	playing=true
	var m=moves[i]
	hero.player.speed_scale=1.
	hero.player.play(hero.run_clip() if m.id=="Run" else m.id)
	length=hero.player.current_animation_length
	title.text=GROUPS[group]+"    /    "+m.name
	if m.id=="Run":update_run_title()
	person.text=["罗文","露娜"][hero.index]+"    ·    切换角色   Tab"
	for b in rows:
		var active=b.get_meta("idx")==i
		paint(b,active)
		if active:reveal.call_deferred(b)

func reveal(b):
	if is_instance_valid(b) and b in rows:scroll.ensure_control_visible(b)

func step(direction:int):
	for i in rows.size():
		if rows[i].get_meta("idx")==selected:
			start(rows[posmod(i+direction,rows.size())].get_meta("idx"))
			return

func toggle_play():
	if clock>=length:clock=0.
	playing=not playing
func loop_change():
	repeat=not repeat
	cycle.text="循环" if repeat else "单次"
func speed_change():
	speed=(speed+1)%SPEED.size()
	rate.text=str(SPEED[speed])+" ×"
func view(a:float):angle=a
func reset_view():
	stage_offset=Vector2.ZERO
	stage_control=0.
	angle=.72
	tilt=-17.
	zoom=5.35
func toggle_clean():
	clean=not clean
	brush.opener.visible=not clean
	brush.menu.hide()
	for n in [rail,dock,back,hint,bones_button,body_button]+frame_buttons:n.visible=not clean

	if body_editor.visible:
		body_editor.pane.visible=not clean
		rail.hide()

const STAND_PUSH:=.25
const STAND_LAND:=.90
const LIGHT_PUSH:=10./60.
const LIGHT_LAND:=56./60.

func landing_time(id:String)->float:
	return STAND_LAND if id=="StandJump" else LIGHT_LAND

var takeoff_pose:Array[Quaternion]=[]
var takeoff_time:=0.
var takeoff_duration:=.17
var takeoff_hips:=Vector3.ZERO

func capture_takeoff():
	hero.footing.restore_tuning()
	takeoff_time=0.
	takeoff_hips=hero.rig.get_bone_pose_position(hero.footing.hips)
	takeoff_pose.clear()
	for i in hero.rig.get_bone_count():
		takeoff_pose.append(hero.rig.get_bone_pose_rotation(i))

func blend_takeoff(dt:float):
	if takeoff_pose.is_empty():return
	takeoff_time+=dt
	var u:=smoothstep(0.,takeoff_duration,takeoff_time)
	if u>=1.:
		takeoff_pose.clear()
		return
	var hips:int=hero.footing.hips
	hero.footing.remember(hips)
	hero.rig.set_bone_pose_position(hips,takeoff_hips.lerp(hero.rig.get_bone_pose_position(hips),u))
	for i in takeoff_pose.size():
		hero.footing.remember(i)
		var target:Quaternion=hero.rig.get_bone_pose_rotation(i)
		hero.rig.set_bone_pose_rotation(i,takeoff_pose[i].slerp(target,u).normalized())

const FIRST_TIME:=.64
const RUN_JUMP_SCALE:=1.20
var air_velocity:=Vector2.ZERO
var jump_down:=false
var lead_left:=false

func cancel_jump():
	cancel_bow()
	upper=-1
	hero.footing.restore()
	takeoff_pose.clear()
	jump_down=false
	if quick<0 or not interactive or moves[quick].id not in JUMPS:return
	quick=-1
	interactive=false
	armory.hide()
	hero.player.play("Idle",.14)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:update_frame_budget(true)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		update_frame_budget(false)
		cancel_bow()
		dragging=false
		click_pending=false
		jump_down=false
		if face_editor and face_editor.visible:
			face_editor.turning=false
			face_editor.compare_to(false)

func first_height()->float:
	# Local-space sole clearance of the reduced jump, measured on each rig.
	return .480 if hero.index==1 else .5181

func jump_scale(id:String)->float:
	return RUN_JUMP_SCALE if id in ["LightJumpL","LightJumpR"] else 1.

func space_input(e:InputEventKey):
	if e.echo:return true
	if not e.pressed:
		jump_down=false
		return true
	if jump_down or world.map_open or not hero.visible:return true
	jump_down=true
	if quick>=0 and interactive and (moves[quick].id in ATTACKS or moves[quick].id in GUARD_ACTIONS):
		set_upper(moves[quick].id,clock)
		quick=-1
	if quick>=0:
		if not interactive or moves[quick].id not in JUMPS:return true
		if clock<landing_time(moves[quick].id):return true
		# Ground contact re-arms the jump even during the landing recovery.
		quick=-1
	interactive=true
	air_velocity=Vector2.ZERO
	var move:Vector2=world.movement_input()
	var gait:String=hero.player.current_animation
	if gait=="Walk" or gait in hero.RUN_IDS:
		air_velocity=world.facing.normalized()*(world.RUN_SPEED if gait in hero.RUN_IDS else world.WALK_SPEED)
	elif move!=Vector2.ZERO:
		air_velocity=move*(world.RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else world.WALK_SPEED)
	if move==Vector2.ZERO and gait!="Walk" and gait not in hero.RUN_IDS:
		hero.player.stop(true)
		trigger("StandJump")
		return true
	# Sample before stopping the gait. Local +Z points forward in either facing.
	var left:Vector3=hero.rig.get_bone_global_pose(hero.shoes[0]).origin
	var right:Vector3=hero.rig.get_bone_global_pose(hero.shoes[2]).origin
	lead_left=left.z>right.z if absf(left.z-right.z)>.001 else not lead_left
	hero.player.stop(true)
	start_moving_jump()
	return true

var joint_drag=preload("res://joint_drag.gd").new()

func control(e):
	if brush.handle(e):return true
	if visible and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3:
		fps_label.visible=not fps_label.visible
		return true
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F5 and not world.map_open and hero.visible:
		combat.toggle_target(hero,5. if weapon==4 else 2.15)
		return true
	if joint_drag.joint>=0:
		if e is InputEventMouseMotion:
			if e.button_mask & MOUSE_BUTTON_MASK_LEFT:joint_drag.move(e.position)
			else:joint_drag.finish()
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			joint_drag.finish()
		elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			joint_drag.finish(true)
		return true
	if visible and body_editor.visible and e is InputEventKey and e.pressed and e.ctrl_pressed and e.keycode in [KEY_Z,KEY_Y]:
		if not e.echo:body_editor.undo(e.keycode==KEY_Y or e.shift_pressed)
		return true
	if e is InputEventMouse:bow_cursor=e.position
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		release_bow()
	if visible and face_editor.visible:return face_editor.handle(e)
	if e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and e.keycode in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4]:
		if not visible or not body_editor.visible:
			equip(e.keycode-KEY_0)
			return true
	if weapon==2 and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed and not dragging and not body_editor.visible:
			if (visible and get_viewport().gui_get_hovered_control()==null) or (not visible and not hotbar.get_global_rect().has_point(e.position)):
				attack_selected(true)
		return true
	if not visible and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and not hotbar.get_global_rect().has_point(e.position):
			attack_selected(false,cursor_direction())
		return true
	if visible and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_V:
		if hero.index==1:show_body()
		return true
	if not visible and e is InputEventKey:
		if e.keycode==KEY_SPACE:return space_input(e)
		if e.pressed and e.keycode in [KEY_M,KEY_R]:cancel_jump()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F7 and not body_editor.visible:
			toggle_run()
			return true
		if e.keycode==KEY_F6 and hero.body.visible:
			skin_preview=not skin_preview
			apply_outfit()
			return true
		if e.keycode==KEY_F6 and not hero.body.visible:
			hero.paint_mode=(hero.paint_mode+1)%hero.PAINT_NAMES.size()
			if not visible:
				world.message.text=("露娜 · " if hero.index==1 else "罗文 · ")+hero.PAINT_NAMES[hero.paint_mode]
				world.message_time=1.4
				world.message.show()
			apply_outfit()
			return true
		if e.keycode==KEY_F2:flip();return true
		if e.keycode==KEY_TAB:swap();return true
		if visible:
			match e.keycode:
				KEY_SPACE:toggle_play()
				KEY_B:show_bones()
				KEY_T:body_editor.toggle()
				KEY_LEFT,KEY_UP:step(-1)
				KEY_RIGHT,KEY_DOWN:step(1)
				KEY_H:toggle_clean()
				KEY_COMMA,KEY_PERIOD:
					playing=false
					clock=clampf(clock+(-1. if e.keycode==KEY_COMMA else 1.)/30.,0.,length)
				KEY_ESCAPE,KEY_F11,KEY_F:return false
			return true
		elif not world.map_open and hero.visible:
			var shortcut={KEY_CTRL:"Roll"}
			if weapon==1:shortcut[KEY_K]="Raise"
			if e.keycode in shortcut:
				if e.keycode==KEY_K and quick>=0 and moves[quick].id in JUMPS:
					set_upper("Raise")
				elif quick<0:
					cancel_bow()
					upper=-1
					interactive=true
					if e.keycode==KEY_CTRL:
						var direction:Vector2=world.movement_input()
						if direction!=Vector2.ZERO:
							world.facing=world.street.guide(world.p,direction)
							hero.rotation.y=atan2(world.facing.x,world.facing.y)
					trigger(shortcut[e.keycode])
				return true
	if visible and e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			dragging=false
			click_pending=false
		if get_viewport().gui_get_hovered_control()==null and e.pressed:
			if skeleton_on and body_editor.visible and e.button_index==MOUSE_BUTTON_LEFT:
				var hit=joint_at(e.position)
				if hit>=0:
					dragging=false
					click_pending=false
					joint_drag.start(body_editor,hit,e.position)
					queue_redraw()
					return true
			if e.button_index==MOUSE_BUTTON_LEFT:
				dragging=true
				click_pending=weapon!=4 and not preview_attack and upper<0
				drag_angle=angle
				attack_selected(false,cursor_direction())
				click_origin=e.position
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(2.4,zoom-.32)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(12.,zoom+.32)
	if visible and e is InputEventMouseMotion and dragging:
		if bow_held or (attack_aim!=Vector2.ZERO and not click_pending):return true
		if click_pending and click_origin.distance_to(e.position)<5.:return true
		if click_pending and click_origin.distance_to(e.position)>=5.:
			if brush.pending:brush.reset_effect()
			click_pending=false
			bow_held=false
			if weapon==3:
				great_next=posmod(great_next-1,WeaponBar.GREAT_CHAIN.size())
				queued_aim.clear()
			if preview_attack:preview_weapon(false)
			elif moves[selected].id in JUMPS:upper=-1
			attack_aim=Vector2.ZERO
			angle=drag_angle
		angle+=e.relative.x*.009
		tilt=clampf(tilt-e.relative.y*.15,-65.,-7.)
	return visible

func offset(m,t:float)->Vector2:
	if m.id in ['Walk','Run']:
		return Vector2.DOWN*t*hero.stride_length(m.id=="Run")/(hero.RUN_LEG_RATE if m.id=="Run" else 1.)
	var path:Array=m.travel
	var u:=clampf(t,0.,1.)*(path.size()-1)
	var a=path[int(u)]
	var b=path[mini(int(u)+1,path.size()-1)]
	return Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),fmod(u,1.))*hero.model.scale.y

func draw_pose(realtime:bool=false,dt:=0.,move:=Vector2.ZERO,run:=false):
	if not realtime or not playing or scrubbing:entry.clear()
	var u:=1. if entry.is_empty() else smoothstep(0.,duration,entry_time)
	if skeleton_on:queue_redraw()
	var m=moves[selected]
	var t:=minf(clock/length,1.)
	var delta:=(offset(m,t)-offset(m,1.)*.5).rotated(-angle)
	var distance:=0.
	var walking:bool=dt>0. and playing and not scrubbing and not face_editor.visible and not body_editor.visible
	if walking and move!=Vector2.ZERO:
		if attack_aim==Vector2.ZERO:angle=lerp_angle(angle,atan2(move.x,move.y),1.-exp(-dt*19.))
		var previous:=stage_offset
		# Keep the preview on the level area of the circular platform.
		stage_offset=(stage_offset+move*dt*(world.RUN_SPEED if run else world.WALK_SPEED)).limit_length(3.9)
		distance=previous.distance_to(stage_offset)
		origin+=stage_offset-previous
	if walking:stage_control=move_toward(stage_control,float(move!=Vector2.ZERO),dt*9.)
	delta*=1.-stage_control
	if stage_offset!=Vector2.ZERO:delta=delta.limit_length(4.55-stage_offset.length())
	world.p=origin.lerp(STAGE+stage_offset+delta,u)
	hero.position=Land.point(world.p)
	hero.rotation.y=angle
	hero.footing.restore()
	hero.player.seek(minf(clock,length-.0001),true)
	if m.id=="Run" and hero.player.current_animation in hero.RUN_IDS:
		hero.run_upper(clock/length/hero.RUN_LEG_RATE+run_loop_lead)
		hero.apply_run_lean()
		hero.extend_run_step()
	if u<1.:soften(u)
	if walking and m.id not in JUMPS and m.id not in DODGES and m.id not in FULL_BODY:
		action_stride(distance,run,dt,move!=Vector2.ZERO)
	if upper>=0:pose_upper()
	if not face_editor.visible:hero.tuning.apply(m.id,t)
	if upper>=0:upper_weapon()
	else:armory.update(m,t,WeaponBar.GEAR[weapon] if weapon_preview or m.gear=="" else "",great_attack_frame(m.id))
	if upper<0 and realtime and playing and not scrubbing and not (m.id=="Wand" and (brush.pending or brush.active)):
		combat.sample(armory,m.id,t)
	hero.tuning.calibrate()
	var cam=world.camera
	cam.rotation_degrees=Vector3(tilt,0,0)
	var view_size:=zoom
	var focus_height:=1.44
	if m.id in WeaponBar.GREAT_CHAIN:focus_height=1.57
	elif weapon_preview and weapon==3:focus_height=1.96
	elif m.id=="Run" and weapon:focus_height=1.69
	if m.id in JUMPS:
		focus_height=1.82
		if not clean:focus_height+=view_size*.087
	current_height=lerpf(old_height,focus_height,u)
	cam.size=view_size*hero.SIZE_FACTOR
	var focus:Vector3=Land.point(STAGE+stage_offset).lerp(hero.position,.89)+Vector3.UP*current_height*hero.SIZE_FACTOR
	cam.position=focus+cam.basis.z*54.
	if not clean:cam.position+=cam.basis.y*(-cam.size*.087)-cam.basis.x*cam.size*.22
	if face_editor.visible:face_editor.camera(cam)
	if bow_held:follow_bow()
	timer.text="%.2f  /  %.2f 秒     ·     %03d 帧"%[clock,length,roundi(clock*30.)]
	if not scrubbing:bar.set_value_no_signal(t)
	play_button.text="暂停" if playing else ("重播" if clock>=length else "播放")

func tick(dt:float):
	entry_time+=dt
	if entry_time>=duration:entry.clear()
	if playing and not scrubbing:
		advance_upper(dt*SPEED[speed])
		clock+=dt*SPEED[speed]*(world.WALK_RATE if moves[selected].id=="Walk" else world.RUN_RATE*hero.RUN_LEG_RATE if moves[selected].id=="Run" else action_rate(moves[selected].id))
		if bow_held and moves[selected].id=="Shot":clock=minf(clock,length*BOW_HOLD)
		if clock>=length:
			if preview_attack and moves[selected].id in WeaponBar.GREAT_CHAIN and not queued_aim.is_empty():
				preview_weapon(true,next_great())
				lock_attack(queued_aim.pop_front())
			elif preview_attack:preview_weapon(false)
			elif repeat or weapon_preview:
				if not moves[selected].id in ['Walk','Run']:begin_blend(moves[selected].id)
				if moves[selected].id=="Run":
					run_loop_lead=fposmod(run_loop_lead+floor(clock/length)*(1./hero.RUN_LEG_RATE-1.),1.)
				clock=fmod(clock,length)
			else:clock=length;playing=false
	var move:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	draw_pose(true,dt,move,Input.is_key_pressed(KEY_SHIFT))
	brush.animate(dt)

func trigger(id,from_time:=0.,seek_blend:=.08):
	attack_aim=Vector2.ZERO
	combat.reset_swing()
	great_run_weight=0.
	armory.launched=false
	for i in moves.size():
		if moves[i].id==id:
			if quick<0:
				stride_weight=1. if hero.player.current_animation=="Walk" or hero.player.current_animation in hero.RUN_IDS else 0.
				stride_run=hero.player.current_animation in hero.RUN_IDS
				aim_correction=-atan2(armory.release_axis.x,armory.release_axis.z) if moves[i].gear=="bow" else 0.
			quick=i
			clock=0.
			last=Vector2.ZERO
			hero.player.speed_scale=1.
			var blend:=.065 if id in ["WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"] else .16
			if id in ["Hold","Deflect","Aim","Loose"]:blend=.065
			elif id in ["Sweep","Rush","Bash"]:blend=.115
			elif id=="Rise":blend=.27
			if id in ATTACKS:
				blend=.04
				if hero.player.current_animation==id:hero.player.stop(true)
			hero.player.play(id,blend if from_time==0. else seek_blend)
			if from_time>0.:
				clock=from_time
				hero.player.seek(clock,false)
			length=hero.player.current_animation_length
			return

func move_jump(dt:float,move:Vector2,run:bool):
	var target:Vector2=move*(world.RUN_SPEED if run else world.WALK_SPEED)
	air_velocity=air_velocity.move_toward(target,dt*(38. if move!=Vector2.ZERO else 24.))
	world.p=world.travel(world.p,air_velocity/world.RUN_SPEED,dt,true)
	if move!=Vector2.ZERO:world.facing=move

func start_moving_jump():
	takeoff_duration=.105
	capture_takeoff()
	trigger("WalkJump"+("L" if lead_left else "R"),LIGHT_PUSH,0.)

# Sample only the walking lower body. Preserve the attack's spine orientation
# so aiming, the two-hand solve and attack timing stay independent of gait.
func action_stride(distance:float,run:bool,dt:float,steering:bool):
	var moving:=distance>.001
	if hero.player.current_animation=="GreatSweep":
		great_run_weight=move_toward(great_run_weight,float(steering and run),dt*8.)
	stride_weight=move_toward(stride_weight,float(moving),dt*10.)
	if stride_weight<=0.:return
	if moving:stride_run=run
	var gait:Animation=hero.player.get_animation(hero.run_clip() if stride_run else "Walk")
	var stride:float=hero.stride_length(stride_run)
	hero.phase=fposmod(hero.phase+TAU*distance/stride*(hero.RUN_LEG_RATE if stride_run else 1.),TAU)
	var time:float=gait.length*hero.phase/TAU
	var rig:Skeleton3D=hero.rig
	var hips:int=hero.footing.hips
	var spine:=rig.find_bone("Spine")
	var torso:=rig.get_bone_global_pose(spine).basis.get_rotation_quaternion()
	for track in gait.get_track_count():
		var path:=gait.track_get_path(track)
		if path.get_subname_count()==0:continue
		var b:=rig.find_bone(path.get_subname(0))
		if b!=hips and b not in hero.footing.legs[0] and b not in hero.footing.legs[1]:continue
		hero.footing.remember(b)
		if gait.track_get_type(track)==Animation.TYPE_ROTATION_3D:
			rig.set_bone_pose_rotation(b,rig.get_bone_pose_rotation(b).slerp(gait.rotation_track_interpolate(track,time),stride_weight))
		elif gait.track_get_type(track)==Animation.TYPE_POSITION_3D:
			rig.set_bone_pose_position(b,rig.get_bone_pose_position(b).lerp(gait.position_track_interpolate(track,time),stride_weight))
	hero.footing.rotate_to(spine,torso)
	if stride_run and hero.player.current_animation not in hero.RUN_IDS:hero.extend_run_step(stride_weight)

# Narrow the running counter-swing around a slightly open stance.
# Rotate the hilt track with the spine before solving the two wrists.
func great_attack_frame(id:String,overlay:=1.)->Basis:
	if id!="GreatStep" and (id!="GreatSweep" or great_run_weight<=0.):return Basis.IDENTITY
	var rig:Skeleton3D=hero.rig
	var chest:=rig.get_bone_global_pose(3).basis*rig.get_bone_global_rest(3).basis.inverse()
	var yaw:=atan2(-chest.x.z,chest.x.x)
	var weight:=overlay if id=="GreatStep" else smoothstep(0.,1.,great_run_weight)
	if id=="GreatStep":
		# B2 leans sideways before the shoulder dips. Measure the whole trunk.
		var axis:=rig.get_bone_global_pose(4).origin-rig.get_bone_global_pose(hero.footing.hips).origin
		var roll:=atan2(axis.x,axis.y)
		var lift_angle:=roll*.52*smoothstep(0.,deg_to_rad(21.),roll)*weight
		var lift_frame:=Basis(Vector3.BACK,lift_angle)
		# Reduce the remaining hip-to-neck tilt by 30% around the spine joint.
		var spine:=rig.get_bone_global_pose(2)
		var base:=spine.origin-rig.get_bone_global_pose(hero.footing.hips).origin
		var upper:=lift_frame*(axis-base)
		var direction:=(base+upper).normalized().slerp(Vector3.UP,.30*weight)
		var along:=base.dot(direction)
		var reach:=along+sqrt(maxf(0.,upper.length_squared()-base.length_squared()+along*along))
		var straighten:=Quaternion(upper.normalized(),(direction*reach-base).normalized())
		lift_frame=Basis(straighten)*lift_frame
		# The original step turns its hips with the strike. Running legs stay
		# forward, so limit the turn relative to the actual pelvis instead.
		var hips:=rig.get_bone_global_pose(1).basis*rig.get_bone_global_rest(1).basis.inverse()
		var pelvis_yaw:=atan2(-hips.x.z,hips.x.x)
		var raised:=lift_frame*chest
		var twist:=wrapf(atan2(-raised.x.z,raised.x.x)-pelvis_yaw,-PI,PI)
		var limit:=deg_to_rad(53.)
		var bounded:=limit*tanh(twist/limit)
		# On a planted step the pelvis itself turns almost sideways. Keep
		# the wind-up facing forward without exceeding the same twist limit.
		var excess:=maxf(0.,pelvis_yaw+bounded-deg_to_rad(43.))
		bounded=maxf(-limit,bounded-excess*.92)
		var unwind:=(bounded-twist)*weight
		var chest_pose:=rig.get_bone_global_pose(3).basis
		var neck_pose:=rig.get_bone_global_pose(4).basis
		var head_pose:=rig.get_bone_global_pose(5).basis
		var frame:=Basis(Vector3.UP,unwind)*lift_frame
		var waist:=Basis(Vector3.UP,unwind*.98)*lift_frame
		hero.footing.rotate_to(2,(waist*spine.basis).get_rotation_quaternion())
		hero.footing.rotate_to(3,(frame*chest_pose).get_rotation_quaternion())
		# Keep the gaze forward instead of dragging the head past the shoulder.
		hero.footing.rotate_to(4,(Basis(Vector3.UP,unwind*.82)*lift_frame*neck_pose).get_rotation_quaternion())
		hero.footing.rotate_to(5,(Basis(Vector3.UP,unwind*.52)*lift_frame*head_pose).get_rotation_quaternion())
		return frame
	var correction:=lerp_angle(yaw,deg_to_rad(-12.),.48*weight)-yaw
	var turn:=Basis(Vector3.UP,correction)
	# Lift the dipped shoulder during the low arc, keeping the horizontal facing.
	var right:=turn*chest.x.normalized()
	var dip:=asin(clampf(-right.y,-1.,1.))
	var lift:=smoothstep(deg_to_rad(8.),deg_to_rad(44.),dip)*weight
	var facing:=Basis(Vector3.UP,yaw+correction)
	turn=facing*Basis(Vector3.BACK,deg_to_rad(12.)*lift)*facing.inverse()*turn
	var lean:=Basis(Vector3.RIGHT,deg_to_rad(-6.)*lift)
	var tilted:=lean*turn*chest.x
	turn=Basis(Vector3.UP,yaw+correction-atan2(-tilted.z,tilted.x))*lean*turn
	hero.footing.rotate_to(2,turn.get_rotation_quaternion()*rig.get_bone_global_pose(2).basis.get_rotation_quaternion())
	return turn

func perform(dt:float,move:=Vector2.ZERO,run:=false):
	var jumping:bool=interactive and moves[quick].id in JUMPS
	var standing:bool=jumping and moves[quick].id=="StandJump"
	if standing and clock==0. and move!=Vector2.ZERO:
		# Simultaneous direction and jump presses must not incur a crouch.
		air_velocity=move*(world.RUN_SPEED if run else world.WALK_SPEED)
		lead_left=not lead_left
		hero.player.stop(true)
		start_moving_jump()
		standing=false
	if jumping and (not standing or clock>=STAND_PUSH):move_jump(dt,move,run)
	var action:String=moves[quick].id
	# Dodges steer their own authored displacement. Never add a second walk
	# displacement or replace a roll, kick or jump with walking legs.
	var dodge:=action in DODGES
	var ground_action:=not jumping and not dodge
	var stride:=ground_action and action not in FULL_BODY
	var before:Vector2=world.p
	if not jumping and move!=Vector2.ZERO:
		if ground_action:world.p=world.travel(world.p,move,dt,run)
		world.facing=move
	var target:float=atan2(world.facing.x,world.facing.y)+aim_correction
	# Keep WASD travel independent of the direction chosen for this strike.
	if attack_aim!=Vector2.ZERO and not bow_held:
		hero.rotation.y=atan2(attack_aim.x,attack_aim.y)
	else:hero.rotation.y=lerp_angle(hero.rotation.y,target,1.-exp(-dt*19.))
	var playback:=dt*action_rate(action)
	if bow_held and action=="Shot":
		playback=minf(playback,maxf(0.,length*BOW_HOLD-clock))
	var landing:=landing_time(action)
	if jumping and not standing:
		playback*=((landing-LIGHT_PUSH)/FIRST_TIME if clock<landing else 1.35)
	if moves[quick].id=="Walk":playback*=world.WALK_RATE
	elif moves[quick].id=="Run":playback*=world.RUN_RATE*hero.RUN_LEG_RATE
	clock=minf(clock+playback,length)
	var m=moves[quick]
	var pos:=offset(m,clock/length)
	if jumping:pos=pos.rotated(-hero.rotation.y)
	if not ground_action or move==Vector2.ZERO:
		var delta:=pos-last
		if not jumping:delta=delta.rotated(-hero.rotation.y)
		world.p=world.resolve_motion(world.p,world.p+delta)
	last=pos
	hero.position=Land.point(world.p)
	hero.footing.restore()
	hero.player.advance(minf(playback,maxf(0.,length-hero.player.current_animation_position-.0001)))
	if stride:action_stride(before.distance_to(world.p) if move!=Vector2.ZERO else 0.,run,dt,move!=Vector2.ZERO)
	if m.id=="Run" and hero.player.current_animation in hero.RUN_IDS:
		hero.run_upper(clock/length/hero.RUN_LEG_RATE)
		hero.apply_run_lean()
		hero.extend_run_step()
	if jumping and not standing and clock<landing and not takeoff_pose.is_empty():
		var clearance:float=hero.footing.sole_gap()
		blend_takeoff(dt)
		hero.footing.set_jump_gap(clearance)
	hero.footing.fit(dt,("Run" if stride_run else "Walk") if stride and stride_weight>.5 else m.id)
	advance_upper(dt)
	if upper>=0:pose_upper()
	hero.tuning.apply(m.id,clock/length)
	if upper>=0:upper_weapon()
	else:armory.update(m,clock/length,WeaponBar.GEAR[weapon],great_attack_frame(m.id))
	if upper<0:combat.sample(armory,m.id,clock/length)
	if bow_held:follow_bow()
	if interactive:
		if m.id=="Hold" and not Input.is_key_pressed(KEY_K):trigger("Deflect");return
		if m.id=="Aim" and not Input.is_key_pressed(KEY_L):trigger("Loose");return
	if jumping and clock>=landing and move!=Vector2.ZERO:
		quick=-1
		interactive=false
		if upper<0:carry()
		var left_forward:bool=hero.rig.get_bone_global_pose(16).origin.z>hero.rig.get_bone_global_pose(20).origin.z
		hero.player.play(hero.run_clip() if run else "Walk",.12)
		if run:
			hero.phase=TAU*(.32 if left_forward else .82)
			hero.player.seek(hero.phase/TAU*hero.player.current_animation_length,false)
		return
	if clock>=length:
		if m.id in WeaponBar.GREAT_CHAIN and not queued_aim.is_empty():
			trigger(next_great())
			lock_attack(queued_aim.pop_front())
		elif m.id in ["Fall","Down"]:trigger("Rise")
		elif interactive and m.id in ["Raise","Hold","Bash"] and Input.is_key_pressed(KEY_K):trigger("Hold")
		elif interactive and m.id=="Raise":trigger("Deflect")
		elif interactive and m.id in ["Nock","Aim"]:trigger("Aim" if Input.is_key_pressed(KEY_L) else "Loose")
		else:
			quick=-1
			interactive=false
			if upper<0:attack_aim=Vector2.ZERO
			if not jumping and move!=Vector2.ZERO:
				hero.player.play(hero.run_clip() if run else "Walk",.12)
				hero.player.seek(hero.phase/TAU*hero.player.current_animation_length,false)
			else:hero.player.play(hero.weapon_idle,.23)
			if upper<0:carry()
var skeleton_on:=false
var bones_button:Button
var frame_buttons=[]
func joint_at(screen:Vector2)->int:
	var closest=-1
	var threshold=16.*scale.x
	for i in range(1,hero.rig.get_bone_count()):
		var pos=hero.rig.global_transform*hero.rig.get_bone_global_pose(i).origin
		var distance=screen.distance_to(world.camera.unproject_position(pos))
		if distance<threshold:
			closest=i
			threshold=distance
	return closest

func show_bones():
	skeleton_on=not skeleton_on
	paint(bones_button,skeleton_on)
	queue_redraw()
func frame_step(signum:int):
	playing=false
	clock=clampf((roundf(clock*30.)+signum)/30.,0.,length)
func _draw():
	if not skeleton_on or not hero:return
	var rig:Skeleton3D=hero.rig
	var points=[]
	for i in rig.get_bone_count():
		var p:=rig.global_transform*rig.get_bone_global_pose(i).origin
		points.append(world.camera.unproject_position(p)/scale)
	for pass_id in 2:
		for i in rig.get_bone_count():
			var parent=rig.get_bone_parent(i)
			if parent<0 or rig.get_bone_name(parent)=="Root":continue
			var bone_name=rig.get_bone_name(i)
			var col:=Color("88ffdb") if bone_name.ends_with(".L") else (Color("ffb670") if bone_name.ends_with(".R") else IVORY)
			draw_line(points[parent],points[i],INK if pass_id==0 else col,5.4 if pass_id==0 else 2.65,true)
			draw_circle(points[i],5.4 if pass_id==0 else 3.5,INK if pass_id==0 else col,true,-1.,true)
	draw_circle(points[1],4.,IVORY)
	if body_editor.visible and body_editor.page>=2:
		var selected_joint=body_editor.bone
		draw_arc(points[selected_joint],10.,0.,TAU,36,INK,5.,true)
		draw_arc(points[selected_joint],10.,0.,TAU,36,GOLD,3.,true)
		draw_circle(points[selected_joint],4.,GOLD)




# A lab seek is normally exact. Only realtime preview uses this transition.
var entry:Array=[]
var entry_time:=0.
var duration:=0.
var origin:=Vector2.ZERO
var old_height:=0.
var current_height:=1.44

func begin_blend(id:String):
	hero.footing.restore_tuning()
	entry.clear()
	if not visible or hero.player.current_animation=="" or not hero.oriented and world.camera.size>12.:return
	if hero.player.current_animation==id and id in ["Idle","Walk","Run","Aim","Hold","Guard","Channel","Mage","Archer"]:return
	var old:=String(hero.player.current_animation)
	duration=.17
	if id in ["WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"]:duration=.065
	elif id=="Roll":duration=.31/ROLL_RATE
	elif old in ["Down","Fall","Rise","Roll"] or id in ["Down","Fall","Rise"]:duration=.31
	elif id in ["Loose","Hold","Deflect","Bash"]:duration=.085
	elif old in ["Run","Walk"] or id in ["Run","Walk"]:duration=.205
	elif id==old:duration=.13
	entry_time=0.
	old_height=current_height
	origin=world.p
	for i in hero.rig.get_bone_count():
		entry.append([hero.rig.get_bone_pose_rotation(i),hero.rig.get_bone_pose_position(i)])

func soften(u:float):
	var rig:Skeleton3D=hero.rig
	for i in entry.size():
		var q:Quaternion=entry[i][0]
		var p:Vector3=entry[i][1]
		rig.set_bone_pose_rotation(i,q.slerp(rig.get_bone_pose_rotation(i),u).normalized())
		rig.set_bone_pose_position(i,p.lerp(rig.get_bone_pose_position(i),u))
