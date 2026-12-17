extends "res://magic/library.gd"
# One world unit equals two arena pixels. Keep each target record stable for homing.
const UNIT=0.5
var world
var layer=CanvasLayer.new()
var targets={}
var held_key=0
var previous_zone=-1
var last_pos=Vector2.ZERO
var notice_age=0.0
var selected_slot=0
var arrows=[]
const WEAPONS=["单手剑","长弓","剑盾","魔杖"]

func shoot():
	arrows.append([world.hero.position-Vector2(0,31),world.sprite.aim,0.64])

func tick_arrows(dt):
	for a in arrows.duplicate():
		var old=a[0]
		a[0]+=a[1]*dt*540.0
		a[2]-=dt
		for e in enemies:
			var point=e.unit.position-Vector2(0,24)
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point,old,a[0]))<24:
				hurt(e,42,0)
				a[2]=0.0
				break
		if a[2]<=0:arrows.erase(a)

func _process(_dt):pass
func _input(_e):pass

func _ready():
	world=get_parent()
	super._ready()
	set_process_input(false)
	set_process(false)
	z_index=3070
	scale=Vector2.ONE*UNIT
	add_child(layer)
	layer.layer=6
	layer.follow_viewport_enabled=false
	overlay.reparent(layer,false)
	clear_field()

func book_path():
	if "--pixel-check" in OS.get_cmdline_user_args():return "user://qa-pixel-%d.cfg"%OS.get_process_id()
	return "user://pixel-spells.cfg"

func clear_field():
	stop(false)
	held_key=0
	locked=null
	effects.clear()
	arrows.clear()
	notes.clear()
	enemies.clear()
	targets.clear()
	book=false
	queue_redraw()

func tell(s):
	message=s
	notice_age=1.8

func bound(p):
	return p

func staff():
	return hero+Vector2(0,-71)+world.sprite.aim*34

func hurt(e,n,i):
	if e.dead>0 or not is_instance_valid(e.unit) or e.unit.hp<=0:return
	var f=e.unit
	var grid=world.room if world.inside else world.ground
	if not grid.clear_line(world.hero.position,f.position):return
	world.battle.damage(f,maxi(1,roundi(n*0.42)),false,world.hero.position.direction_to(f.position))
	e.hp=f.hp
	if f.hp<=0:e.dead=1

func heal(n):
	world.battle.health=mini(100,world.battle.health+roundi(n))
	hp=world.battle.health

func sync_targets():
	hero=world.hero.position/UNIT
	hp=world.battle.health
	mp=world.battle.mana
	ally=hero
	for id in targets.keys():
		var record=targets[id]
		record.dead=1
		if not is_instance_valid(record.unit) or record.unit.hp<=0:targets.erase(id)
	enemies.clear()
	if world.trip.active:return
	for f in world.battle.foes:
		if f.hp<=0 or f.position.distance_to(world.hero.position)>640:continue
		var id=f.get_instance_id()
		if not targets.has(id):
			targets[id]={"id":id,"unit":f,"status":{},"marks":{},"flash":0.0}
		var e=targets[id]
		e.dead=0
		e.hp=f.hp
		e.p=f.position/UNIT
		e.home=e.p
		enemies.append(e)

func mouse_aim():
	return hero+(get_local_mouse_position()-hero).limit_length(720.0)

func invoke(i,key):
	if i<0 or world.sprite.is_busy() or world.battle.down>0:return
	if world.inside and not world.mine.active:
		tell("室内无法施法")
		return
	sync_targets()
	aim=mouse_aim()
	if i==16 and world.trip.active:
		tell("驿道与柳津不支持奔雷闪")
		return
	var before=mp
	skill=i
	cast(i)
	if mp==before:return
	world.battle.mana=maxf(0,world.battle.mana-(before-mp))
	world.cancel_trip()
	world.face(aim-hero)
	world.sprite.play("cast",world.facing)
	world.sprite.library_cast=true
	held_key=key if holding>=0 else 0
	tell(NAMES[i])
	queue_redraw()

func handle(e):
	if e is InputEventKey and not e.pressed and e.keycode==held_key and held_key!=0:
		stop()
		held_key=0
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_Y and not book and not world.sprite.is_busy():
			world.sprite.weapon=(world.sprite.weapon+1)%4
			world.sprite.stowed=false
			tell("已装备   "+WEAPONS[world.sprite.weapon])
			return true
		if e.keycode==KEY_P or (book and e.keycode==KEY_ESCAPE):
			if not book:
				stop(false)
				pick=belt[selected_slot]
			book=not book
			overlay.queue_redraw()
			return true
		if e.keycode>=KEY_1 and e.keycode<=KEY_8:
			selected_slot=e.keycode-KEY_1
			if book:equip(selected_slot)
			else:invoke(belt[selected_slot],e.keycode)
			overlay.queue_redraw()
			return true
	if book and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for i in NAMES.size():
			if tile(i).has_point(e.position):pick=i
		for j in 8:
			if slot_rect_world(j).has_point(e.position):
				selected_slot=j
				equip(j)
		if Rect2(1022,58,132,44).has_point(e.position):book=false
		overlay.queue_redraw()
	return book

func step_world(dt):
	var zone=2 if world.trip.active else (1 if world.inside else 0)
	if zone!=previous_zone or world.hero.position.distance_to(last_pos)>500 or world.battle.down>0:
		clear_field()
	previous_zone=zone
	last_pos=world.hero.position
	clock+=dt
	notice_age-=dt
	for i in cooldown.size():cooldown[i]=maxf(0,cooldown[i]-dt)
	if world.trip.active:world.battle.mana=minf(60,world.battle.mana+4*dt)
	sync_targets()
	if holding>=0:
		aim=mouse_aim()
		var before=mp
		if not Input.is_key_pressed(held_key):stop()
		else:channel(dt)
		world.battle.mana=mp
	for e in enemies:
		if has(e,"灼烧") and int(clock*2)!=int((clock-dt)*2):hurt(e,4,1)
	tick_arrows(dt)
	var start=hero
	for o in effects.duplicate():
		update_fx(o,dt)
		if o.age>=o.life:effects.erase(o)
	var grid=world.room if world.inside else world.ground
	if hero!=start and not world.trip.active:
		world.hero.position=grid.slide(world.hero.position,(hero-start)*UNIT)
	for e in enemies:
		var f=e.unit
		if has(e,"迟缓") and int(clock*12)%2==0:f.freeze=maxf(f.freeze,dt*1.1)
		if has(e,"冻结") or has(e,"麻痹") or has(e,"沉睡") or wall_at(e.p)!=null:
			f.freeze=maxf(f.freeze,dt*2)
		if f.kind!=3 and e.p!=e.home:
			f.position=grid.slide(f.position,(e.p-e.home)*UNIT)
	notes.clear()
	queue_redraw()
	overlay.queue_redraw()

func _draw():
	tint=tone(skill)
	for a in arrows:
		var p=a[0]/UNIT
		draw_line(p-a[1]*43,p,Color("ffdb89"),4)
		draw_line(p-a[1]*11,p,Color.WHITE,7)
	for o in effects:paint(o)
	if holding>=0:
		var d=staff().direction_to(aim-Vector2(0,18))
		if holding==9:plume(staff(),d,elapsed)
		else:cast_art(d)

func tile(i):
	return Rect2(140+i%4*252,116+int(i/4)*53,244,48)

func slot_rect_world(j):
	return Rect2(284+j*89,606,84,40)

func ui():
	if world==null or world.paused or world.bag.visible or world.atlas.visible or world.doorway.active:return
	if book:
		overlay.draw_rect(Rect2(0,0,1280,720),Color("08121bc9"))
		panel(Rect2(115,46,1050,624),Color("102431"),Color("cfb582"))
		label("魔法手册     /     31",143,92,25,GOLD)
		label("先选技能，再按 1–8 或点击下方快捷位",400,91,18,WHITE)
		label("关闭   P",1045,90,18,GOLD)
		for i in NAMES.size():
			var r=tile(i)
			cell(r,pick==i)
			icon(i,r.position+Vector2(26,24),34)
			label(NAMES[i],r.position.x+55,r.position.y+31,17,WHITE)
			label(str(COST[i])+" MP",r.position.x+175,r.position.y+30,14,tone(i))
		if pick>=0:label(NAMES[pick]+"    ·    "+HINT[pick]+"    /    冷却 "+str(CD[pick])+" 秒",145,578,18,GOLD)
	else:
		panel(Rect2(300,561,680,36),Color("0c1c2ae5"),Color("907a50"))
		label(message if notice_age>0 else "P  魔法手册    ·    1–8 施法    ·    Y  %s    ·    法力 %d"%[WEAPONS[world.sprite.weapon],world.battle.mana],300,585,16,GOLD,680)
	for j in 8:
		var r=slot_rect_world(j)
		var i=belt[j]
		panel(r,Color("112637ef"),GOLD if selected_slot==j else Color("55737b"))
		label(str(j+1),r.position.x+6,631,14,GOLD)
		if i<0:continue
		icon(i,r.position+Vector2(44,20),32)
		if cooldown[i]>0:
			overlay.draw_rect(r,Color("071426bb"))
			label("%.1f"%cooldown[i],r.position.x,633,18,WHITE,84)
