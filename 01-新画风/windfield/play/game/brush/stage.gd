extends "res://brush/library.gd"

var volume=preload("res://brush/volume.gd").new()
var tip_start:=Vector2.ZERO
var amount:=1.0
var size_control:HSlider
var size_label:Label
var actor_scale:=1.0
# Cast coordinates live in the original spell book's logical units.
var lab
var menu:Panel
var opener:Button
var choices:Array[Button]=[]
var caption:Label
var chosen:=-1
var pending:=false
var active:=false
var tip:=Vector2.ZERO
var anchor:=Vector3.ZERO
var target_screen:=Vector2.INF


func setup(owner_lab):
	lab=owner_lab
	lab.world.add_child(volume)
	volume.terrain=lab.world.land
	volume.setup(self)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	opener=lab.button(lab,"手绘技能   G",0,0,155,39,toggle,15)
	menu=lab.panel(lab,Rect2(0,0,306,668))
	menu.hide()
	menu.add_theme_stylebox_override("panel",lab.box(Color("132d2e"),15))
	menu.mouse_filter=Control.MOUSE_FILTER_STOP
	lab.label_at(menu,"手绘技能   /   31",16,12,194,34,21,lab.GOLD)
	lab.button(menu,"收起 G",213,12,78,34,toggle,14)
	lab.label_at(menu,"点击试放   ·   J 重播   ·   Tab 换人",16,49,276,28,14,lab.TEAL)
	var scroll=ScrollContainer.new()
	menu.add_child(scroll)
	scroll.position=Vector2(13,85)
	scroll.size=Vector2(281,423)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var grid=GridContainer.new()
	grid.columns=2
	scroll.add_child(grid)
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",6)
	for i in NAMES.size():
		var b=lab.button(grid,("写实火球" if i==1 else NAMES[i]),0,0,129,46,play_spell.bind(i),14)
		b.icon=load("res://brush/fx/icon%d.res"%i)
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",29)
		choices.append(b)
	size_label=lab.label_at(menu,"特效 100%",15,514,99,34,14,lab.TEAL)
	size_control=HSlider.new()
	menu.add_child(size_control)
	size_control.position=Vector2(114,521)
	size_control.size=Vector2(172,24)
	size_control.focus_mode=Control.FOCUS_NONE
	size_control.min_value=55
	size_control.max_value=150
	size_control.step=5
	size_control.value=100
	size_control.value_changed.connect(resize_effect)
	size_control.drag_ended.connect(func(changed):
		if changed and chosen>=0:replay()
	)
	caption=lab.label_at(menu,"选择技能后自动装备魔杖",16,554,275,47,14,lab.GOLD)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lab.button(menu,"恢复普攻",14,611,118,40,restore,15)
	lab.button(menu,"再次试放   J",140,611,150,40,replay,15)
	hide()

func resize_effect(percent):
	amount=percent*.01
	size_label.text="特效 %d%%"%int(percent)
	if active and chosen==1:
		lab.combat.fireball.scale_m=actor_scale*amount
	elif active:
		volume.unit=effect_unit()
		volume.length_scale=actor_scale*amount
		volume.place()

func effect_unit():
	var factor=.80
	if chosen==1:factor=1.03
	if chosen in [11,12,13,15,17,18,19,20,21,22,23,24,25,26,27,28,29,30]:factor=.68
	if chosen==18:factor=.88
	return actor_scale*amount*factor/192.

func arrange():
	menu.position=lab.rail.position
	opener.position=lab.back.position+Vector2(0,51)

func toggle():
	if lab.body_editor.visible or lab.face_editor.visible:return
	if lab.clean:lab.toggle_clean()
	menu.visible=not menu.visible
	if menu.visible:menu.move_to_front()

func handle(e):
	if not lab.visible or lab.face_editor.visible or lab.body_editor.visible:return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_G:
			toggle()
			return true
		if e.keycode==KEY_J:
			replay()
			return true
		if menu.visible and e.keycode==KEY_ESCAPE:
			menu.hide()
			return true
		if e.keycode in [KEY_H,KEY_T,KEY_V,KEY_B]:menu.hide()
	return false

func reset_effect():
	if lab.combat.fireball.preview:lab.combat.fireball.clear()
	volume.clear()
	pending=false
	active=false
	effects.clear()
	holding=-1
	locked=null
	hide()

func set_preview(enabled:bool):
	lab.world.land.mats[1].set_shader_parameter("lab_cast",enabled)
	lab.world.land.grove.mat.set_shader_parameter("lab_cast",enabled)

func leave():
	set_preview(false)
	reset_effect()
	menu.hide()
	for page in sheets.values():page.clear()
	recent_pages.clear()

func restore():
	set_preview(false)
	reset_effect()
	if chosen>=0:lab.paint(choices[chosen],false)
	chosen=-1
	caption.text="选择技能后自动装备魔杖"
	menu.hide()
	if lab.weapon==2:lab.preview_weapon(false)

func replay():
	play_spell(chosen if chosen>=0 else 1)

func play_spell(index:int):
	if not lab.visible or lab.face_editor.visible or lab.body_editor.visible:return
	lab.cancel_bow()
	lab.click_pending=false
	lab.dragging=false
	lab.equip(2)
	if lab.weapon!=2:return
	if chosen>=0:lab.paint(choices[chosen],false)
	chosen=index
	lab.paint(choices[index],true)
	caption.text=NAMES[index]+"   ·   "+HINT[index].split(" · ")[-1]
	# Aim into the unobstructed side of the existing frame, without changing the lens.
	lab.preview_weapon(true,"Wand")
	lab.lock_attack(Vector2.RIGHT)
	arm(Vector2.INF)

func arm(cursor:Vector2):
	reset_effect()
	pending=true
	set_preview(true)
	target_screen=cursor
	lab.title.text=("写实技能    /    " if chosen==1 else "手绘技能    /    ")+NAMES[chosen]+"    ·    J 重播"

func staff():
	return tip

func release():
	var cam:Camera3D=lab.world.camera
	anchor=lab.hero.global_position
	actor_scale=lab.hero.CHARACTER_SCALE/1.65
	volume.length_scale=actor_scale*amount
	volume.unit=effect_unit()
	volume.basis_view=cam.global_basis.orthonormalized()
	volume.origin=lab.armory.wand.to_global(Vector3.UP*.645)
	# Project the cursor into the stage. Side views retain the requested height.
	var facing=lab.hero.global_basis.z.normalized()
	var range_m=clampf(lab.zoom*(.61 if lab.clean else .51),1.96,3.65)*actor_scale
	var dest=anchor+facing*range_m
	if target_screen.is_finite():
		var ray=cam.project_ray_normal(target_screen)
		var eye=cam.project_ray_origin(target_screen)
		var hit=lab.combat.aim_point(cam,target_screen)
		if hit.is_finite():
			dest=hit
		elif ray.y<-.10:
			dest=eye+ray*((anchor.y-eye.y)/ray.y)
			if dest.distance_to(anchor)>5.*actor_scale:
				dest=eye+ray*ray.dot(anchor-eye)
		else:
			dest=eye+ray*ray.dot(anchor-eye)
		dest=anchor+(dest-anchor).limit_length(5.*actor_scale)
	volume.ground=lab.Land.point(Vector2(dest.x,dest.z))+Vector3.UP*.045*actor_scale
	volume.target=volume.ground
	if chosen in [0,1,4,6,8,10,14,25,28,29,30]:
		volume.target.y+=.72*actor_scale
		if target_screen.is_finite():volume.target.y=maxf(volume.ground.y,dest.y)
	if not target_screen.is_finite() and not lab.clean and absf(cam.global_basis.z.y)<.16:
		volume.target.y=maxf(volume.target.y,volume.ground.y+.20*actor_scale)
	if chosen==5:volume.target=anchor+Vector3.UP*.86*actor_scale
	if chosen==1:
		lab.combat.fireball.launch(volume.origin,volume.target,volume.length_scale,true)
		pending=false
		active=true
		return
	volume.impact_at=volume.ground
	if chosen in [0,1,4,6,8,14,25,28,29,30]:volume.impact_at=volume.target
	reset()
	infinite=true
	rapid=true
	skill=chosen
	hero=Vector2(640,445)
	tip_start=hero
	tip_start=volume.paper(volume.origin)-volume.paper(anchor)+hero
	tip=tip_start
	aim=volume.paper(volume.target)
	var span=aim-tip
	if span.length()>895.:
		volume.unit*=span.length()/895.
		tip_start=volume.paper(volume.origin)-volume.paper(anchor)+hero
		tip=tip_start
		aim=volume.paper(volume.target)
	if chosen==14 and aim.distance_to(hero)>602.:
		volume.unit*=aim.distance_to(hero)/602.
		tip_start=volume.paper(volume.origin)-volume.paper(anchor)+hero
		tip=tip_start
		aim=volume.paper(volume.target)
	volume.palette=tone(chosen)
	volume.place()
	for e in enemies:
		e.p=aim+(e.p-CENTER)*.46
		e.home=e.p
	cast(skill)
	pending=false
	active=true
	show()

func animate(dt:float):
	if pending:
		if lab.moves[lab.selected].id!="Wand":
			reset_effect()
			return
		if lab.clock<lab.length*.40 or not lab.playing or lab.scrubbing:return
		release()
	if not active:
		if lab.combat.fireball.preview and lab.combat.fireball.remaining>0. and lab.playing and not lab.scrubbing:
			lab.combat.fireball.advance(dt*lab.SPEED[lab.speed])
		return
	if chosen==1:
		if lab.playing and not lab.scrubbing:lab.combat.fireball.advance(dt*lab.SPEED[lab.speed])
		if not lab.combat.fireball.visible:active=false
		return
	if holding>=0:
		tip=volume.paper(lab.armory.wand.to_global(Vector3.UP*.645))
	if lab.playing and not lab.scrubbing:
		if holding>=0 and elapsed>=2.05:stop()
		advance(dt*lab.SPEED[lab.speed])
		if effects.is_empty() and holding<0:
			reset_effect()
			return
		volume.render_frame()
		queue_redraw()
