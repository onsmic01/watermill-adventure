extends Node2D
const Rules=preload("res://logic/rules.gd")
# All effect lifetimes use game time. Escape freezes even fading trails.
var motes:Array=[]
var bolts:Array=[]
var echoes:Array=[]
var ghosts:Array=[]
var interval:=0.
var random:=RandomNumberGenerator.new()

func clear():
	motes.clear()
	bolts.clear()
	echoes.clear()
	ghosts.clear()
	interval=0.
	random.seed=60137
	queue_redraw()

func puff(p:Vector2,d:Vector2,count:int):
	for i in count:
		var v:=(-d*random.randf_range(8,31)+Vector2(random.randf_range(-15,15),-26))
		var at:=p+Vector2(random.randf_range(-9,9),-2)
		motes.append([at,v,.31,.31,Color("efe5b396"),random.randf_range(2.,5.)])

func shimmer(p:Vector2,count:int,color:=Color("a2ebff")):
	for i in count:
		var v:=Vector2.from_angle(TAU*i/count+.26)*random.randf_range(33,91)
		var life:=random.randf_range(.21,.49)
		motes.append([p,v,life,life,color,random.randf_range(2.,5.)])

func trail(hero:Node2D,sprite:Sprite2D):
	if interval>0.: return
	interval=.042
	ghosts.append([hero.position,ImageTexture.create_from_image(sprite.art.img),sprite.flip_h,.17])

func update(scene,dt:float):
	interval=maxf(0.,interval-dt)
	var s=scene.sprite
	var center:Vector2=scene.hero.position-Vector2(0,24)
	if s.burst:
		s.burst=false
		if s.weapon==1:scene.spells.shoot()
		else:scene.battle.strike(s)
		shimmer(center+s.aim*53,6)
		scene.sounds.play_fx("swoosh",.83 if s.state=="finish" else 1.07,-6.)
	if s.cast_ready:
		s.cast_ready=false
		bolts.append([center,s.aim*Rules.ice.speed,Rules.ice.lifetime])
		if 3 in scene.talents.learned:
			for signum in [-1,1]:
				bolts.append([center,s.aim.rotated(signum*scene.talents.cfg.angle)*Rules.ice.speed,Rules.ice.lifetime])
		echoes.append([center,.34])
		scene.sounds.play_fx("ice")
	for ghost in ghosts:
		ghost[3]-=dt
	for b in bolts:
		b[2]-=dt
		b[0]+=b[1]*dt
		if b[2]<=0 or scene.battle.ice_hit(b[0]+Vector2(0,24),b[1]) or not (scene.room if scene.inside else scene.ground).allows(b[0]+Vector2(0,24)):
			b[2]=0
			shimmer(b[0],14)
			echoes.append([b[0],.34])
	for mote in motes:
		mote[0]+=mote[1]*dt
		mote[1].y+=67*dt
		mote[2]-=dt
	for echo in echoes: echo[1]-=dt
	ghosts=ghosts.filter(func(x): return x[3]>0)
	bolts=bolts.filter(func(x): return x[2]>0)
	motes=motes.filter(func(x): return x[2]>0)
	echoes=echoes.filter(func(x): return x[1]>0)
	queue_redraw()

func _draw():
	for g in ghosts:
		draw_set_transform(g[0],0,Vector2(-1.25 if g[2] else 1.25,1.25))
		draw_texture(g[1],Vector2(-84,-112),Color(.48,.93,1.,g[3]*1.75))
	draw_set_transform(Vector2.ZERO)
	for mote in motes:
		var c:Color=mote[4]
		c.a*=minf(1.,mote[2]*2/mote[3])
		draw_rect(Rect2(mote[0],Vector2.ONE*mote[5]),c)
	for b in bolts:
		var dir:Vector2=b[1].normalized()
		var p:Vector2=b[0]
		for i in 13:
			var w:=9.-i*.48
			draw_rect(Rect2(p-i*3*dir-Vector2.ONE*w/2,Vector2.ONE*w),Color(.24,.78,1.,1.-i/13.))
		draw_circle(p,16.,Color("87f4ff4b"))
		draw_rect(Rect2(p-Vector2(3,9),Vector2(6,18)),Color("beffff"))
		draw_rect(Rect2(p-Vector2(9,3),Vector2(18,6)),Color("beffff"))
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color.WHITE)
	for pulse in echoes:
		var u:float=pulse[1]/.34
		draw_arc(pulse[0],36.-25*u,0.,TAU,24,Color(.7,1.,1.,u),2)
