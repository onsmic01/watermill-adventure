extends Node2D
const Rules=preload("res://logic/rules.gd")
const Creature=preload("res://logic/creature.gd")
const SAFE=Rect2(-45,0,1810,1065)
const SPAWNS=[
	[3,534,620],[0,-193,468],[0,-387,610],[1,-657,415],[0,-723,907],[2,-396,1094],
	[0,1889,623],[1,2140,672],[2,2362,898],[0,1772,1149],[1,2003,1325],
	[0,445,1248],[0,210,1510],[1,618,1523],[2,510,1822],[0,1395,1352],[1,1600,1630],
	[2,1423,-273],[0,1533,-430],[1,1844,-261],[0,1131,-518],[2,-217,-393],[1,59,-651]]
var WIND:Array=Rules.monsters.wind
var scene:Node
var foes:Array=[]
var embers:Array=[]
var words:Array=[]
var rings:Array=[]
var health:int=Rules.player.hp
var mana:float=Rules.player.mana
var coins:=0
var killed:=0
var guard:=0.
var shake:=0.
var rest:=0.
var down:=0.
var heat:=0.
var landed:=0
var last_damage:=0
var message:=""
var message_time:=0.
var offset:=Vector2.ZERO
var marks:=Node2D.new()
var memories:Array=[]
var stars:Array=[]
var echoes_hit:=0
var stars_hit:=0
var chain_hit:=0

func setup(root:Node):
	scene=root
	z_index=3020
	marks.z_as_relative=false
	marks.z_index=-2900
	add_child(marks)
	marks.draw.connect(draw_marks)
	for item in SPAWNS:
		var point:=Vector2(item[1],item[2])
		var id:Vector2i=(scene.room if scene.inside else scene.ground).nearest_cell(point)
		for r in [42,75,105,136]:
			if id!=(scene.room if scene.inside else scene.ground).INVALID: break
			for i in 12:
				id=(scene.room if scene.inside else scene.ground).nearest_cell(point+Vector2.from_angle(TAU*i/12)*r)
				if id!=(scene.room if scene.inside else scene.ground).INVALID: break
		if id==(scene.room if scene.inside else scene.ground).INVALID:
			push_error("No valid enemy spawn at "+str(point))
			continue
		var foe=Creature.new()
		add_child(foe)
		foe.setup(item[0],Vector2(id)*(scene.room if scene.inside else scene.ground).CELL,foes.size())
		foes.append(foe)

func reset():
	health=int(Rules.player.hp)
	mana=Rules.player.mana
	killed=0
	coins=0
	landed=0
	rest=0.
	heat=0.
	last_damage=0
	echoes_hit=0
	stars_hit=0
	chain_hit=0
	guard=0.
	shake=0.
	down=0.
	offset=Vector2.ZERO
	message_time=0.
	embers.clear()
	stars.clear()
	memories.clear()
	words.clear()
	rings.clear()
	visible=true
	for foe in foes: foe.reset()
	marks.queue_redraw()
	queue_redraw()

func indoors(enter:bool):
	visible=not enter
	embers.clear()
	stars.clear()
	memories.clear()
	words.clear()
	rings.clear()
	heat=0.
	shake=0.
	offset=Vector2.ZERO

func safe(at:Vector2)->bool:
	if scene.mine.active: return false
	return scene.inside or SAFE.has_point(at)

func say(text:String,duration:=1.7):
	message=text
	message_time=duration

func floating(p:Vector2,text:String,color:Color):
	for j in 5:
		var overlap:=false
		for w in words:
			if absf(w[0].x-p.x)<62 and absf(w[0].y-p.y)<22:
				overlap=true
				break
		if not overlap: break
		p.y-=23
	words.append([p,text,color,.82])

func ring(p:Vector2,r:float,c:Color):
	rings.append([p,r,c,.39])

func hurt(amount:int,source:Vector2)->bool:
	if guard>0. or down>0. or safe(scene.hero.position): return false
	if scene.sprite.state=="dash" and scene.sprite.age<.205:
		if 1 in scene.talents.learned: mana=minf(Rules.player.mana,mana+scene.talents.cfg.refund)
		say("闪避成功",.82)
		guard=.23
		return false
	scene.cancel_trip()
	health=maxi(0,health-amount)
	rest=0.
	guard=.85
	heat=4.8
	shake=.125
	floating(scene.hero.position-Vector2(0,86),"−"+str(amount),Color("ffb7a5"))
	scene.flourishes.shimmer(scene.hero.position-Vector2(0,28),7,Color("ff9780"))
	scene.sounds.play_fx("wood",.72,-6.)
	if scene.bag.has(2) and health>0:
		for i in 3: stars.append([scene.hero.position-Vector2(0,27),0.,i])
	if health>0 and scene.relics.value(2)>0:
		ring(scene.hero.position,142,Color("ff8055"))
		for f in foes:
			if f.hp>0 and f.kind!=3 and f.position.distance_to(scene.hero.position)<142 and (scene.room if scene.inside else scene.ground).clear_line(scene.hero.position,f.position):
				damage(f,int(scene.relics.value(2)),false,Vector2.ZERO,false)
	if health==0:
		memories.clear()
		stars.clear()
		scene.sprite.play("fall",scene.facing)
		down=1.7
		scene.flourishes.clear()
		embers.clear()
		scene.bird.reset()
	else:
		if not scene.sprite.is_busy(): scene.sprite.play("hurt",scene.facing)
		var push:Vector2=scene.hero.position-source
		if not push.is_zero_approx(): scene.hero.position=(scene.room if scene.inside else scene.ground).slide(scene.hero.position,push.normalized()*14.)
	return true

func revive():
	if scene.mine.active: scene.mine.leave()
	scene.hero.position=scene.START
	scene.cam.position=scene.START-Vector2(0,34)
	scene.cam.force_update_scroll()
	scene.step=0.
	scene.stride=0.
	scene.facing=1
	var stowed:bool=scene.sprite.stowed
	scene.sprite.reset()
	scene.sprite.stowed=stowed
	scene.expiry=0.
	scene.marker_until=0.
	health=int(Rules.player.hp)
	mana=Rules.player.mana
	rest=0.
	heat=0.
	guard=1.
	words.clear()
	rings.clear()
	say("已在村桥醒来   ·   订单与金币已保留",3.)
	scene.sounds.play_fx("ice")

func damage(foe,amount:int,ice:bool,dir:Vector2,proc:=true):
	if foe.hp<=0: return
	landed+=1
	var shatter:bool=proc and not ice and foe.freeze>0.
	if shatter:
		amount+=int(Rules.ice.shatter)
		if foe.kind!=3:
			var r=scene.relics
			r.jobs[1]+=1
			if 2 in scene.talents.learned: scene.sprite.cooldown=0.
			if 9 in scene.talents.learned: guard=maxf(guard,scene.talents.cfg.grace)
			var heal:=mini(int(r.value(0)),int(Rules.player.hp)-health)
			if heal>0:
				health+=heal
				floating(scene.hero.position-Vector2(0,98),"+"+str(heal),Color("99ffad"))
			for i in int(r.value(1)): stars.append([foe.position-Vector2(0,24),0.,i])
			scene.sprite.spell_cd=maxf(0.,scene.sprite.spell_cd-r.value(3))
			scene.mine.cool=maxf(0.,scene.mine.cool-r.value(3))
		if scene.bag.has(3) and foe.kind!=3:
			var other=closest(foe.position,211.,foe)
			if other:
				chain_hit+=1
				damage(other,int(Rules.gear.frost),true,(other.position-foe.position).normalized(),false)
				ring(other.position,39,Color("abffff"))
		foe.freeze=0.
		ring(foe.position,45,Color("c8fcff"))
		scene.flourishes.shimmer(foe.position-Vector2(0,20),13)
	last_damage=amount
	foe.shown=3.
	foe.flash=.15
	var color:=Color("cff9ff") if ice or shatter else Color("ffed9e")
	var label:=("碎冰 " if shatter else "")+str(amount)
	floating(foe.position-Vector2(0,73+foe.jump),label,color)
	scene.flourishes.shimmer(foe.position-Vector2(0,20+foe.jump),6,color)
	scene.sounds.play_fx("wood",1.44 if shatter else 1.13,-9.)
	if ice: foe.freeze=Rules.ice.freeze
	if foe.kind==3:
		say("稻草陪练    ·    %s  点伤害    ·    Q 冻结后挥剑可碎冰"%label,1.5)
		return
	heat=4.
	foe.alert=true
	foe.hp=maxi(0,foe.hp-amount)
	if foe.hp==0:
		foe.respawn=57.+foe.kind*7
		foe.hide()
		foe.alert=false
		killed+=1
		if 0 in scene.talents.learned: health=mini(int(Rules.player.hp),health+int(scene.talents.cfg.siphon))
		if 5 in scene.talents.learned: scene.sprite.spell_cd=0.
		var reward:int=[4,7,10][foe.kind]
		coins+=reward
		mana=minf(Rules.player.mana,mana+7.)
		scene.flourishes.shimmer(foe.position-Vector2(0,24),14,Color("ffe38a"))
		ring(foe.position,40,Color("ffe38a"))
		say("%s   ·   金币 +%d    法力 +7"%[foe.NAMES[foe.kind],reward])
		if not scene.mine.active:
			var loot:String=scene.relics.field_drop(foe.kind)
			if loot!="":
				say(loot+"   ·   I 查看遗物",3.2)
				ring(foe.position,72,Color("c893ff"))
		return
	if ice or shatter or scene.sprite.state=="finish":
		foe.mode="rest"
		foe.age=0.
		foe.wait=.45
		foe.jump=0.
	if foe.mode=="rest":
		foe.knock=dir*(192. if shatter else 89.)

func echo(at:Vector2,s,amount:int):
	memories.append([at,0.,s.facing_now,s.flip_h,false,preload("res://logic/traveler_art.gd").new(),null,amount])

func strike(s):
	if (scene.inside and not scene.mine.active) or down>0.: return
	var at:Vector2=scene.hero.position
	var sweep:bool=s.state=="finish"
	var base:int=int(Rules.sword[s.state])
	if sweep and 4 in scene.talents.learned: stars.append([at-Vector2(0,27),0.,0])
	if sweep and scene.bag.has(1): echo(at,s,int(Rules.gear.echo))
	for foe in foes:
		if foe.hp<=0.: continue
		var diff:Vector2=foe.position-at
		if diff.length()>(Rules.sword.sweep if sweep else Rules.sword.reach): continue
		if not sweep and diff.length()>24. and diff.normalized().dot(s.aim)<.24: continue
		if not (scene.room if scene.inside else scene.ground).clear_line(at,foe.position): continue
		damage(foe,base,false,diff.normalized())
		if sweep and 7 in scene.talents.learned and foe.hp>0: foe.freeze=Rules.ice.freeze

func ice_hit(p:Vector2,dir:Vector2)->bool:
	if (scene.inside and not scene.mine.active) or down>0.: return false
	for foe in foes:
		if foe.hp>0 and foe.position.distance_squared_to(p)<34.*34. and (scene.room if scene.inside else scene.ground).clear_line(p,foe.position):
			damage(foe,int(Rules.ice.damage),true,dir.normalized())
			return true
	return false

func launch(foe):
	var p:Vector2=foe.position
	var dir:Vector2=(foe.goal-p).normalized()
	ring(p,36,Color("ffbe83"))
	embers.append([p,dir*Rules.monsters.shot_speed,1.82])
	scene.sounds.play_fx("swoosh",.84,-16.)

func step_foe(foe,dt:float,p:Vector2):
	if scene.mine.active and foe.hp<=0: return
	if foe.respawn>0:
		foe.respawn=maxf(0.,foe.respawn-dt)
		if foe.respawn<=0.:
			if foe.home.distance_to(p)<380.: foe.respawn=3.
			else: foe.reset()
		return
	var distance:float=p.distance_to(foe.position)
	if distance>1100. and not foe.alert: return
	foe.shown=maxf(0.,foe.shown-dt)
	foe.flash=maxf(0.,foe.flash-dt)
	foe.freeze=maxf(0.,foe.freeze-dt)
	foe.local_time+=dt
	if foe.kind==3 or foe.freeze>0.:
		foe.pose()
		return
	if foe.knock.length()>2.:
		var next:Vector2=(scene.room if scene.inside else scene.ground).slide(foe.position,foe.knock*dt)
		if not safe(next): foe.position=next
		foe.knock=foe.knock.lerp(Vector2.ZERO,1.-exp(-11.*dt))
	var k:int=foe.kind
	var close:bool=distance<(345 if foe.alert else 240)
	if safe(p) or down>0 or foe.home.distance_to(p)>459.: close=false
	if scene.mine.active and down<=0.: close=true
	if not close:
		foe.alert=false
		foe.mode="rest"
		foe.jump=0.
		foe.age=0.
		if foe.home.distance_to(foe.position)>2.:
			walk_to(foe,foe.home,dt,78.)
		else:
			foe.position=foe.home
			foe.jump=maxf(0.,sin(foe.local_time*2.5))*3.
		foe.pose()
		return
	foe.alert=true
	foe.age+=dt
	foe.wait=maxf(0.,foe.wait-dt)
	heat=maxf(heat,.45)
	match foe.mode:
		"rest":
			var radius:float=[112.,213.,110.][k]
			if distance<radius and foe.wait<=0 and (scene.room if scene.inside else scene.ground).clear_line(foe.position,p):
				foe.mode="wind"
				foe.origin=foe.position
				foe.age=0.
				foe.jump=0.
				foe.goal=p
			elif distance>radius*.56:
				walk_to(foe,p,dt,foe.WALK_SPEED[k])
				foe.jump=maxf(0.,sin(foe.local_time*7.))*7.
		"wind":
			if foe.age>=WIND[k]:
				foe.age=0.
				if k==0: foe.mode="jump"
				else:
					if k==1: launch(foe)
					else:
						ring(foe.position,128,Color("a4eaff"))
						if distance<=128 and (scene.room if scene.inside else scene.ground).clear_line(foe.position,p): hurt(int(Rules.monsters.damage[2]),foe.position)
					foe.mode="land"
		"jump":
			var t:float=clampf(foe.age/.33,0.,1.)
			foe.position=foe.origin.lerp(foe.goal,t)
			foe.jump=sin(PI*t)*50.
			if t>=1.:
				foe.mode="land"
				foe.age=0.
				foe.jump=0.
				ring(foe.position,43,Color("cee878"))
				if foe.position.distance_to(p)<43: hurt(int(Rules.monsters.damage[0]),foe.origin)
		"land":
			if foe.age>=.24:
				foe.mode="rest"
				foe.age=0.
				foe.wait=Rules.monsters.delay[k]
	foe.pose()

func walk_to(foe,p:Vector2,dt:float,speed:float):
	foe.last_think-=dt
	if foe.last_think<=0. or foe.waypoint.distance_to(foe.position)<3:
		foe.last_think=.55
		foe.waypoint=p
		if not (scene.room if scene.inside else scene.ground).clear_line(foe.position,p):
			var path:Array[Vector2]=(scene.room if scene.inside else scene.ground).path(foe.position,p)
			if not path.is_empty(): foe.waypoint=path.front()
	var next:Vector2=(scene.room if scene.inside else scene.ground).slide(foe.position,(foe.waypoint-foe.position).limit_length(speed*dt))
	if not safe(next): foe.position=next

func update(dt:float):
	heat=maxf(0.,heat-dt)
	message_time=maxf(0.,message_time-dt)
	guard=maxf(0.,guard-dt)
	shake=maxf(0.,shake-dt)
	offset=Vector2(sin(scene.time*100.),cos(scene.time*184.))*shake*20.
	if down>0:
		down=maxf(0.,down-dt)
		if down==0: revive()
	elif scene.sprite.state!="cast":
		var seated:bool=scene.sprite.state=="sit"
		mana=minf(Rules.player.mana,mana+(15. if seated else 4.)*dt)
		if seated or safe(scene.hero.position):
			rest+=dt
			if rest>.48:
				health=mini(Rules.player.hp,health+(6 if seated else 2))
				rest=0.
		else: rest=0.
	scene.sprite.art.hit=guard>.59 and down<=0.
	if scene.inside and not scene.mine.active: return
	var p:Vector2=scene.hero.position
	for f in foes: step_foe(f,dt,p)
	update_relics(dt)
	for i in range(embers.size()-1,-1,-1):
		var b=embers[i]
		b[0]+=b[1]*dt
		b[2]-=dt
		var contact:bool=b[0].distance_to(p)<29.
		if contact and not safe(b[0]): hurt(int(Rules.monsters.damage[1]),b[0]-b[1]*.05)
		if down>0: break
		if contact or b[2]<=0 or safe(b[0]) or not (scene.room if scene.inside else scene.ground).allows(b[0]):
			scene.flourishes.shimmer(b[0]-Vector2(0,22),6,Color("ffac70"))
			embers.remove_at(i)
	for i in range(words.size()-1,-1,-1):
		words[i][3]-=dt
		words[i][0].y-=dt*37.
		if words[i][3]<=0.: words.remove_at(i)
	for i in range(rings.size()-1,-1,-1):
		rings[i][3]-=dt
		if rings[i][3]<=0.: rings.remove_at(i)
	marks.queue_redraw()
	queue_redraw()

func draw_marks():
	for foe in foes:
		if foe.hp<=0 or foe.freeze>0. or foe.mode not in ["wind","jump"]: continue
		var t:float=clampf(foe.age/WIND[foe.kind],0.,1.) if foe.mode=="wind" else 1.
		var c:=Color("ff9562") if foe.kind!=2 else Color("94ddff")
		if foe.kind==1:
			var path:Vector2=(foe.goal-foe.position).normalized()*326
			marks.draw_line(foe.position,foe.position+path,Color(c,.38),14)
			marks.draw_line(foe.position,foe.position+path*t,Color("ffb673"),3)
		else:
			var at:Vector2=foe.goal if foe.kind==0 else foe.position
			var r:=43. if foe.kind==0 else 128.
			marks.draw_circle(at,r,Color(c,.15+t*.18))
			marks.draw_arc(at,r,0,TAU,48,Color("492439ab"),5.)
			marks.draw_arc(at,r,-PI*.5,TAU*t-PI*.5,48,c,3.)
	for ring_fx in rings:
		var t:float=ring_fx[3]/.39
		marks.draw_arc(ring_fx[0],ring_fx[1]*(1.-t*.6),0,TAU,44,Color(ring_fx[2],t),4)

func _draw():
	for star in stars:
		var p:Vector2=star[0]
		draw_circle(p,13,Color("f1c65548"))
		draw_rect(Rect2(p-Vector2(7,2),Vector2(14,4)),Color("ffcf61"))
		draw_rect(Rect2(p-Vector2(2,7),Vector2(4,14)),Color("ffffbe"))
	for m in memories:
		if m[6]==null: continue
		draw_set_transform(m[0]+Vector2(-14,-8),0,Vector2(-1.25 if m[3] else 1.25,1.25))
		draw_texture(m[6],Vector2(-84,-112),Color(.64,.89,1.,.66*(1.-smoothstep(.41,.63,m[1]))))
	draw_set_transform(Vector2.ZERO)
	for b in embers:
		var at:Vector2=b[0]-Vector2(0,21)
		draw_circle(at,17,Color("ff75374a"))
		for i in 6:
			var pos:=at-Vector2(b[1]).normalized()*i*4.
			draw_rect(Rect2(pos-Vector2(6,6),Vector2.ONE*(13-i)),Color(1.,.33,.19,1.-i/7.))
		draw_circle(at,6,Color("ffbe50"))
		draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),Color("fffcaf"))
	for word in words:
		var opacity:=minf(1.,word[3]*4)
		var at:Vector2=word[0]-Vector2(55,0)
		draw_string_outline(scene.font,at,word[1],HORIZONTAL_ALIGNMENT_CENTER,110,20,5,Color(Color("281c30"),opacity))
		draw_string(scene.font,at,word[1],HORIZONTAL_ALIGNMENT_CENTER,110,20,Color(word[2],opacity))


func nearest_aim()->Vector2:
	var target:Vector2=scene.sprite.aim
	var distance:=408.
	for foe in foes:
		if foe.hp<=0: continue
		var diff:Vector2=foe.position-scene.hero.position
		if diff.length()<distance and (scene.room if scene.inside else scene.ground).clear_line(scene.hero.position,foe.position):
			distance=diff.length()
			target=diff
	return target.normalized()


func closest(p:Vector2,r:float,exclude=null):
	var found=null
	for f in foes:
		if f==exclude or f.kind==3 or f.hp<=0.: continue
		var distance:=p.distance_to(f.position)
		if distance<r and (scene.room if scene.inside else scene.ground).clear_line(p,f.position):
			found=f
			r=distance
	return found

func update_relics(dt:float):
	for i in range(memories.size()-1,-1,-1):
		var m=memories[i]
		m[1]+=dt
		if m[1]>=.64:
			memories.remove_at(i)
			continue
		var pose=clampf((m[1]-.04)/.49,0.,1.)
		m[5].boots=scene.mine.worn
		m[5].model=scene.bag.model
		m[5].west=m[3]
		m[5].colors(scene.bag.hair,scene.bag.cloth,scene.sprite.art.finery)
		m[5].paint(m[2],scene.time,0.,0.,0.,"finish",pose,0)
		if m[6]==null: m[6]=ImageTexture.create_from_image(m[5].img)
		else: m[6].update(m[5].img)
		if m[1]>=.28 and not m[4]:
			m[4]=true
			ring(m[0],118,Color("a3cdff"))
			for f in foes:
				if f.hp>0 and f.position.distance_to(m[0])<118 and (scene.room if scene.inside else scene.ground).clear_line(m[0],f.position):
					damage(f,m[7],false,(f.position-m[0]).normalized(),false)
					echoes_hit+=1
	for i in range(stars.size()-1,-1,-1):
		var star=stars[i]
		star[1]+=dt
		var t:float=star[1]
		if t>2.3:
			stars.remove_at(i)
			continue
		var f=closest(star[0]+Vector2(0,20),380.)
		if t<.21+star[2]*.12 or not f:
			star[0]=scene.hero.position-Vector2(0,31)+Vector2.from_angle(t*4.+star[2]*TAU/3.)*42.
			continue
		var target:Vector2=f.position-Vector2(0,19)
		star[0]=star[0].move_toward(target,dt*413.)
		if star[0].distance_to(target)<12:
			damage(f,int(Rules.gear.star),false,Vector2.ZERO,false)
			if f.hp>0: f.freeze=maxf(f.freeze,scene.relics.value(5))
			stars_hit+=1
			stars.remove_at(i)
