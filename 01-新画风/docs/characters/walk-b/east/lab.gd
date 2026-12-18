extends Control
const Land=preload("res://land.gd")
const Armory=preload("res://armory.gd")
const GROUPS=["剑盾","长弓","魔法","战斗","日常"]
const INK=Color("132d2e",.95)
const IVORY=Color("fff4d8")
const TEAL=Color("a7cdc0")
const GOLD=Color("f6cc79")
const GREEN=Color("2e5550")
const STAGE=Vector2(0.,4.)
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
var length:=1.
var angle:=.72
var tilt:=-17.
var zoom:=5.35
var playing:=true
var repeat:=true
var dragging:=false
var scrubbing:=false
var buttons=[]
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
var queued:=''
var interactive:=false
var aim_correction:=0.
var last:=Vector2.ZERO
var saved:=Vector2.ZERO
var saved_face:=Vector2.ZERO
var clean:=false
var dock:=Control.new()
var rail:=Control.new()
var back:Button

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

func bind(f):
	get_window().title='风吹原 · 骨骼动画实验室 · B 版 · 教程步态'
	world=f
	hero=f.hero
	if OS.get_cmdline_user_args().is_empty():

		group=4
		selected=43
		angle=PI/2.
		tilt=-10.
		zoom=3.95
	mouse_filter=MOUSE_FILTER_IGNORE
	theme=Theme.new()
	theme.default_font=f.overview.face
	load_set()
	add_child(rail)
	add_child(dock)
	var pane=panel(rail,Rect2(0,0,306,668))
	label_at(pane,"风 吹 原     /     东 岸    0.1.7",20,14,270,25,13,GOLD)
	label_at(pane,"骨骼动画实验室",18,41,262,45,27)
	for i in 5:
		buttons.append(button(pane,GROUPS[i],16+i*55,99,51,36,choose.bind(i),14))
	pane.add_child(scroll)
	scroll.position=Vector2(16,151)
	scroll.size=Vector2(275,448)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.add_theme_constant_override("separation",5)
	person=button(pane,"",16,615,274,38,swap)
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
	hint=label_at(self,"拖动旋转    /    滚轮缩放    /    空格暂停    /    H 隐藏面板",0,0,520,30,15)
	hint.add_theme_constant_override("outline_size",5)
	bones_button=button(self,"骨架    B",0,0,105,43,show_bones)
	frame_buttons=[button(self,"− 1 帧",0,0,83,36,frame_step.bind(-1)),button(self,"+ 1 帧",0,0,83,36,frame_step.bind(1))]
	get_viewport().size_changed.connect(layout)
	layout()
	hide()
	flip()

func layout():
	var area:=get_viewport_rect().size
	scale=Vector2.ONE*minf(area.x/1280.,area.y/720.)
	area/=scale
	rail.position=Vector2(26,(area.y-668.)*.5)
	dock.position=Vector2((area.x+306.-712.)*.5,area.y-155.)
	back.position=Vector2(area.x-181.,26.)
	hint.position=Vector2(365,29.)
	bones_button.position=back.position-Vector2(117,0)
	for i in 2:frame_buttons[i].position=dock.position+Vector2(732,18+44*i)

func load_set():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://"+["Rowan","Luna"][hero.index]+".json"))
	moves=data.moves
	armory=Armory.new()
	armory.mount(hero,data)

func swap():
	hero.switch_character()
	load_set()
	if visible:
		var t=clock/length
		var was=playing
		start(selected)
		entry.clear()
		clock=t*length
		playing=was
		draw_pose()
	elif quick>=0:armory.update(moves[quick],clock/length)

func flip():
	cancel_charge()
	entry.clear()
	queued=''
	interactive=false
	aim_correction=0.
	quick=-1
	visible=not visible
	world.map_open=false
	world.message_time=0.
	world.message.hide()
	world.overview.hide()
	hero.show()
	world.compass.visible=not visible
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_HIDDEN
	if visible:
		enabled_before=Plots.enabled
		Plots.enabled=8
		Plots.sync(world.land.mats)
		saved=world.p
		saved_face=world.facing
		world.p=STAGE
		world.land.trail.fill(STAGE)
		choose(group,true)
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
		world.message.text="F2 实验室   J 连斩   K 防守   L 拉弓   U 施法   I 翻滚   空格轻跳   按满 1 秒松开蓄力跳   O 选中动作"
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
	begin_blend(moves[i].id)
	selected=i
	clock=0.
	playing=true
	var m=moves[i]
	hero.player.speed_scale=1.
	hero.player.play(m.id)
	length=hero.player.current_animation_length
	title.text=GROUPS[group]+"    /    "+m.name
	person.text=["罗文   ·   男","露娜   ·   女"][hero.index]+"       切换角色    Tab"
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
	angle=.72
	tilt=-17.
	zoom=5.35
func toggle_clean():
	clean=not clean
	for n in [rail,dock,back,hint,bones_button]+frame_buttons:n.visible=not clean

const CHARGE_MS:=1000
const LIGHT_LOW:=6./60.
const CHARGE_LOW:=12./42.
var space_since:=-1
var charge_ready:=false

func cancel_charge():
	if space_since<0:return
	space_since=-1
	charge_ready=false
	quick=-1
	interactive=false
	armory.hide()
	hero.player.play("Idle",.14)
	world.message_time=0.

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel_charge()

func space_input(e:InputEventKey):
	if e.echo:return true
	if e.pressed:
		if space_since<0 and quick<0 and not world.map_open and hero.visible:
			space_since=Time.get_ticks_msec()
			charge_ready=false
			interactive=true
			queued=""
			trigger("LightJump")
	elif space_since>=0:
		var high:=Time.get_ticks_msec()-space_since>=CHARGE_MS
		space_since=-1
		if charge_ready:world.message_time=0.
		charge_ready=false
		# Short taps continue from the pose already started on key down.
		if high and moves[quick].id!="Jump":
			trigger("Jump",CHARGE_LOW)
		elif not high and moves[quick].id=="Jump":
			trigger("LightJump",LIGHT_LOW)
	return true

func hold_jump(dt:float)->float:
	# Only play grounded anticipation while held. Crossfade at matching hip heights.
	if moves[quick].id=="LightJump" and clock>=LIGHT_LOW:
		trigger("Jump",.115)
	var cap:=LIGHT_LOW if moves[quick].id=="LightJump" else CHARGE_LOW
	if not charge_ready and Time.get_ticks_msec()-space_since>=CHARGE_MS:
		charge_ready=true
		world.message.text="蓄力完成    松开空格起跳"
		world.message_time=3600.
	return minf(dt,maxf(0.,cap-clock))

func control(e):
	if not visible and e is InputEventKey:
		if e.keycode==KEY_SPACE:return space_input(e)
		if e.pressed and e.keycode in [KEY_M,KEY_R]:cancel_charge()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F2:flip();return true
		if e.keycode==KEY_TAB:swap();return true
		if visible:
			match e.keycode:
				KEY_SPACE:toggle_play()
				KEY_B:show_bones()
				KEY_LEFT,KEY_UP:step(-1)
				KEY_RIGHT,KEY_DOWN:step(1)
				KEY_H:toggle_clean()
				KEY_COMMA,KEY_PERIOD:
					playing=false
					clock=clampf(clock+(-1. if e.keycode==KEY_COMMA else 1.)/30.,0.,length)
				KEY_ESCAPE,KEY_F11,KEY_F:return false
			return true
		elif not world.map_open and hero.visible:
			var shortcut={KEY_J:"Cut",KEY_K:"Raise",KEY_L:"Nock",KEY_U:"Spark",KEY_I:"Roll",KEY_O:moves[selected].id}
			if e.keycode in shortcut:
				if quick<0:
					interactive=e.keycode!=KEY_O
					queued=""
					trigger(shortcut[e.keycode])
				elif interactive and e.keycode==KEY_J:
					match moves[quick].id:
						"Cut":queued="Sweep"
						"Sweep":queued="Rush"
						"Raise","Hold":queued="Bash"
				return true
	if visible and e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed: dragging=false
		if get_viewport().gui_get_hovered_control()==null and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT: dragging=true
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(2.4,zoom-.32)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(12.,zoom+.32)
	if visible and e is InputEventMouseMotion and dragging:
		angle+=e.relative.x*.009
		tilt=clampf(tilt-e.relative.y*.15,-65.,-7.)
	return visible

func offset(m,t:float)->Vector2:
	if m.id in ['Walk','Run']:
		var stride:float=(2.48 if m.id=='Run' else 1.72)*hero.CHARACTER_SCALE
		return Vector2.DOWN*t*stride*(1. if hero.index==0 else 1.65/1.78)
	var path:Array=m.travel
	var u:=clampf(t,0.,1.)*(path.size()-1)
	var a=path[int(u)]
	var b=path[mini(int(u)+1,path.size()-1)]
	return Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),fmod(u,1.))*hero.CHARACTER_SCALE

func draw_pose(realtime:bool=false):
	if not realtime or not playing or scrubbing:entry.clear()
	var u:=1. if entry.is_empty() else smoothstep(0.,duration,entry_time)
	if skeleton_on:queue_redraw()
	var m=moves[selected]
	var t:=minf(clock/length,1.)
	var delta:=(offset(m,t)-offset(m,1.)*.5).rotated(-angle)
	world.p=origin.lerp(STAGE+delta,u)
	hero.position=Land.point(world.p)
	hero.rotation.y=angle
	hero.footing.restore()
	hero.player.seek(minf(clock,length-.0001),true)
	if u<1.:soften(u)
	armory.update(m,t)
	var cam=world.camera
	cam.rotation_degrees=Vector3(tilt,0,0)
	var view_size:=zoom*(1.75 if m.id=="Jump" else 1.33 if m.id in ["Rush","Reverse"] else 1.34 if m.id=="LightJump" else (1.15 if m.id in ["Wand","Spark","Cut","Combo","Roll","Draw","Chop","Bolt","Shot","Aim","Nock","Pull","Loose","AimWalk"] else 1.))
	var focus_height:=1.44+(view_size-zoom)*.33
	if m.id in ["Jump","LightJump"]:
		focus_height=2.52 if m.id=="Jump" else 1.97
		if not clean:focus_height+=view_size*.087
	current_height=lerpf(old_height,focus_height,u)
	view_size=lerpf(old_size,view_size,u)
	cam.size=view_size
	var focus:=Land.point(STAGE).lerp(hero.position,.89)+Vector3.UP*current_height
	cam.position=focus+cam.basis.z*54.
	if not clean:cam.position+=cam.basis.y*(-view_size*.087)-cam.basis.x*view_size*.22
	timer.text="%.2f  /  %.2f 秒     ·     %03d 帧"%[clock,length,roundi(clock*30.)]
	if not scrubbing:bar.set_value_no_signal(t)
	play_button.text="暂停" if playing else ("重播" if clock>=length else "播放")

func tick(dt:float):
	entry_time+=dt
	if entry_time>=duration:entry.clear()
	if playing and not scrubbing:
		clock+=dt*SPEED[speed]*(world.WALK_RATE if moves[selected].id=="Walk" else world.RUN_RATE if moves[selected].id=="Run" else 1.)
		if clock>=length:
			if repeat:
				if not moves[selected].id in ['Walk','Run']:begin_blend(moves[selected].id)
				clock=fmod(clock,length)
			else:clock=length;playing=false
	draw_pose(true)

func trigger(id,from_time:=0.):
	for i in moves.size():
		if moves[i].id==id:
			if quick<0:
				aim_correction=-atan2(armory.release_axis.x,armory.release_axis.z) if moves[i].gear=="bow" else 0.
			quick=i
			clock=0.
			last=Vector2.ZERO
			hero.player.speed_scale=1.
			var blend:=.065 if id=="LightJump" else .16
			if id in ["Hold","Deflect","Aim","Loose"]:blend=.065
			elif id in ["Sweep","Rush","Bash"]:blend=.115
			elif id=="Rise":blend=.27
			hero.player.play(id,blend if from_time==0. else .08)
			if from_time>0.:
				clock=from_time
				hero.player.seek(clock,false)
			length=hero.player.current_animation_length
			return

func perform(dt:float):
	var target:float=atan2(world.facing.x,world.facing.y)+aim_correction
	hero.rotation.y=lerp_angle(hero.rotation.y,target,1.-exp(-dt*19.))
	var playback:=hold_jump(dt) if space_since>=0 else dt
	if moves[quick].id=="Walk":playback*=world.WALK_RATE
	elif moves[quick].id=="Run":playback*=world.RUN_RATE
	clock=minf(clock+playback,length)
	var m=moves[quick]
	var pos=offset(m,clock/length).rotated(-hero.rotation.y)
	world.p=world.land.grove.slide(world.p+pos-last).clamp(-Land.LIMIT,Vector2(Land.EAST,Land.LIMIT.y))
	last=pos
	hero.position=Land.point(world.p)
	hero.footing.restore()
	hero.player.advance(minf(playback,maxf(0.,length-hero.player.current_animation_position-.0001)))
	hero.footing.fit(dt,m.id)
	armory.update(m,clock/length)
	if interactive:
		if m.id=="Hold" and not Input.is_key_pressed(KEY_K) and queued=="":trigger("Deflect");return
		if m.id=="Aim" and not Input.is_key_pressed(KEY_L):trigger("Loose");return
		if queued!="" and (clock>=length*.78 or m.id=="Hold"):
			var next:=queued
			queued=""
			trigger(next)
			return
	if clock>=length:
		if m.id in ["Fall","Down"]:trigger("Rise")
		elif interactive and m.id in ["Raise","Hold","Bash"] and Input.is_key_pressed(KEY_K):trigger("Hold")
		elif interactive and m.id=="Raise":trigger("Deflect")
		elif interactive and m.id in ["Nock","Aim"]:trigger("Aim" if Input.is_key_pressed(KEY_L) else "Loose")
		else:
			quick=-1
			interactive=false
			armory.hide()
			hero.player.play("Idle",.23)
var skeleton_on:=false
var bones_button:Button
var frame_buttons=[]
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




# A lab seek is normally exact. Only realtime preview uses this transition.
var entry:Array=[]
var entry_time:=0.
var duration:=0.
var origin:=Vector2.ZERO
var old_size:=0.
var old_height:=0.
var current_height:=1.44

func begin_blend(id:String):
	entry.clear()
	if not visible or hero.player.current_animation=="" or not hero.oriented and world.camera.size>12.:return
	if hero.player.current_animation==id and id in ["Idle","Walk","Run","Aim","Hold","Guard","Channel","Mage","Archer"]:return
	var old:=String(hero.player.current_animation)
	duration=.17
	if id=='LightJump':duration=.065
	elif old in ["Down","Fall","Rise","Roll"] or id in ["Down","Fall","Rise","Roll"]:duration=.31
	elif id in ["Loose","Hold","Deflect","Bash"]:duration=.085
	elif old in ["Run","Walk"] or id in ["Run","Walk"]:duration=.205
	elif id==old:duration=.13
	entry_time=0.
	old_size=world.camera.size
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
