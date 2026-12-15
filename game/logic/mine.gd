extends Node2D
const Creature=preload("res://logic/creature.gd")
const Rules=preload("res://logic/rules.gd")
const CENTER=Vector2(640,375)
const CHEST=Vector2(640,237)
var scene
var outside:Array=[]
var active:=false
var stage:=0
var worn:=false
var pattern:=0
var cycle:=0
var timer:=0.
var target:=Vector2.ZERO
var cool:=0.
var was_dashing:=false
var moss=preload("res://assets/environment/mine.png")
var stats:Dictionary=Rules.data.mine

func setup(s):
	scene=s
	outside=s.battle.foes
	z_index=-3100
	hide()

func clear_wave():
	for f in scene.battle.foes:
		f.hide()
		f.queue_free()
	scene.battle.foes=[]
	scene.battle.embers.clear()

func leave():
	if not active: return
	clear_wave()
	scene.battle.foes=outside
	for f in outside: f.visible=f.hp>0
	active=false
	hide()
	scene.room.mine=false
	scene.room.bake(true)
	scene.interior.texture=preload("res://assets/environment/mill.png")
	scene.interior.scale=Vector2(1280,720)/scene.interior.texture.get_size()
	scene.interior.material=scene.get_node("Village").pixel_material(scene.interior.texture,scene.interior.scale.x,false,0.)
	scene.change_room(false)
	scene.battle.message_time=0.
	scene.hero.position=scene.DOORS[3]+Vector2(0,16)
	scene.cam.position=scene.hero.position-Vector2(0,34)
	scene.cam.force_update_scroll()
	scene.msg="重返水晶矿口   ·   沿路向南返回水车村"

func enter():
	if stage==3: stage=0
	scene.change_room(true)
	scene.room.mine=true
	scene.room.bake(true)
	active=true
	scene.interior.texture=moss
	scene.interior.scale=Vector2(1280,720)/moss.get_size()
	scene.interior.material=null
	scene.battle.show()
	for f in outside: f.hide()
	scene.battle.foes=[]
	scene.battle.guard=1.
	scene.msg="星落矿井   ·   击败守卫，唤醒封印" if stage==0 else objective()
	show()
	spawn()

func spawn():
	timer=2.7
	cycle=0
	pattern=0
	if stage>=2: return
	var group:Array=[[0,395,317],[1,840,255],[0,960,443]] if stage==0 else [[2,640,339]]
	for data in group:
		var f:=Creature.new()
		scene.battle.add_child(f)
		f.setup(data[0],Vector2(data[1],data[2]),scene.battle.foes.size())
		if stage==1:
			f.sovereign=true
			f.max_hp=int(stats.hp+mini(scene.relics.clears,5)*scene.relics.cfg.boss_growth)
			f.hp=f.max_hp
			f.scale=Vector2.ONE*1.85
			f.modulate=Color("a3ffde")
		scene.battle.foes.append(f)
	queue_redraw()

func objective()->String:
	match stage:
		0:
			var count:=0
			for f in scene.battle.foes:
				if f.hp>0: count+=1
			return "第一道封印   ·   守卫 %d / 3\n清除矿井守卫"%(3-count)
		1: return "第二道封印   ·   晶核之主\n"+["躲开脚下的金色印记","十字裂隙   ·   斜向闪避","星环   ·   留在内圈或远离"][pattern]
		2: return "封印已解开\n靠近北侧宝箱，按 G 开启"
	return "I  查看遗物   ·   已通关 %d 次\n南侧离开，重进可再战"%scene.relics.clears

func claim():
	if stage!=2: return
	stage=3
	var reward:String=scene.relics.chest()
	if scene.relics.clears==1: worn=true
	scene.bag.apply()
	scene.tone(784)
	scene.sprite.play("cheer",scene.facing)
	scene.flourishes.shimmer(CHEST,28,Color("8cfff0"))
	scene.battle.say(("晶潮靴到手！ E 穿脱   ·   " if scene.relics.clears==1 else "")+reward+"   ·   I 查看",4.5)

func tick(dt:float):
	var b=scene.battle
	var p:Vector2=scene.hero.position
	cool=maxf(0.,cool-dt)
	var dash:bool=scene.sprite.state=="dash"
	if dash and not was_dashing and scene.relics.value(4)>0. and (active or not scene.inside):
		b.echo(p,scene.sprite,int(scene.relics.value(4)))
	if was_dashing and not dash and worn and cool<=0. and b.down<=0. and (active or not scene.inside):
		cool=stats.cooldown
		b.ring(p,stats.radius,Color("93ffed"))
		scene.sounds.play_fx("ice",1.32,-13.)
		for f in b.foes:
			if f.kind!=3 and f.hp>0 and f.position.distance_to(p)<stats.radius and (scene.room if active else scene.ground).clear_line(p,f.position):
				f.freeze=maxf(f.freeze,stats.freeze)
				scene.flourishes.shimmer(f.position,8)
	was_dashing=dash
	if not active: return
	queue_redraw()
	if stage>=2 or b.down>0: return
	for f in b.foes:
		if f.hp<=0: continue
		if stage==1:
			var prev:=timer
			timer-=dt
			if prev>.96 and timer<=.96:
				target=p
				pattern=(cycle+mini(scene.relics.clears,2))%(1+mini(scene.relics.clears,2))
				if pattern==2: target=f.position
				cycle+=1
				scene.sounds.play_fx("chirp",.57,-11.)
			if timer<=0.:
				b.ring(target,stats.radius,Color("ffd576"))
				scene.flourishes.shimmer(target,19,Color("ffc46e"))
				if threatened(p): b.hurt(int(stats.damage),target)
				pattern=0
				timer=2.1 if f.hp<f.max_hp*.5 else 3.1
		return
	clear_wave()
	stage+=1
	b.words.clear()
	b.rings.clear()
	scene.tone(656)
	b.say("晶核之主苏醒   ·   留意地面的光纹！" if stage==1 else "石门的封印消散了   ·   宝箱在北侧",2.4)
	spawn()

func threatened(p:Vector2)->bool:
	var d:Vector2=(p-target).abs()
	if pattern==1: return minf(d.x,d.y)<stats.radius*.46
	if pattern==2: return d.length()>stats.radius*.72 and d.length()<stats.radius*2.1
	return d.length()<stats.radius

func warning():
	var r:float=stats.radius
	var t:=timer/.96
	var tint:=Color("ff806348")
	if pattern==1:
		var w:=r*.46
		draw_rect(Rect2(0,target.y-w,1280,w*2),tint)
		draw_rect(Rect2(target.x-w,0,w*2,720),tint)
		for side in [-1,1]:
			for offset in [w,w*t]:
				var c:=Color("ffdb96") if offset==w else Color("fff1d1")
				var x:float=target.x+side*offset
				var y:float=target.y+side*offset
				draw_line(Vector2(x,0),Vector2(x,720),c,2)
				draw_line(Vector2(0,y),Vector2(1280,y),c,2)
	elif pattern==2:
		var a:=r*.72
		var b:=r*2.1
		draw_arc(target,(a+b)/2,0,TAU,100,Color("bb79ff55"),b-a,true)
		for radius in [a,b,lerpf(a,b,t)]:
			draw_arc(target,radius,0,TAU,100,Color("f8cdff"),3,true)
	else:
		draw_circle(target,r,tint)
		draw_arc(target,r,0,TAU,80,Color("ffd16c"),3,true)
		draw_arc(target,r*t,0,TAU,80,Color("fff2c0"),4,true)

func _draw():
	var t:float=scene.time
	for i in 46:
		var pos:=Vector2(90+fposmod(i*717.,1100.),165+fposmod(i*139.-t*13.,460.))
		draw_circle(pos,1.45,Color(.5,1.,.94,.32+.27*sin(i+t*2.)))
	for i in 3:
		draw_arc(CENTER,98+i*9,t*.45+i*2.,t*.45+i*2.+1.64,38,Color("72fff46a"),2,true)
	if stage==1 and timer<=.96:
		warning()
	if stage>=2:
		var p:=CHEST-Vector2(0,22)
		draw_circle(p,42+sin(3*t)*4,Color("ffe97637"))
		draw_rect(Rect2(p-Vector2(31,18),Vector2(62,40)),Color("2a1722"))
		draw_rect(Rect2(p-Vector2(28,15),Vector2(56,34)),Color("984324"))
		for x in [-23,18]: draw_rect(Rect2(p+Vector2(x,-15),Vector2(6,34)),Color("ffc954"))
		draw_rect(Rect2(p-Vector2(29,3),Vector2(58,5)),Color("ffe68b"))
		draw_rect(Rect2(p-Vector2(7,6),Vector2(14,14)),Color("583323"))
		draw_circle(p,4,Color("88ffe4"))
		if stage==3: draw_rect(Rect2(p-Vector2(28,15),Vector2(56,13)),Color("21172a"))
		else:
			var q:=p-Vector2(0,38+sin(4*t)*4)
			draw_colored_polygon(PackedVector2Array([q+Vector2.UP*13,q+Vector2.RIGHT*8,q+Vector2.DOWN*13,q+Vector2.LEFT*8]),Color("8dfff6"))
