extends "res://magic/arena.gd"
const JIAN=preload("res://magic/fx/jian.png")
const HEAD=preload("res://magic/fx/tide-head.png")
const TIDE=preload("res://magic/fx/tide.png")
const REAPER=preload("res://magic/fx/reaper.png")
const DREAM=preload("res://magic/fx/dream.png")
const KEYS=["frost-nova","big-explosion","lightning-strike","earth-spike","geyser","smite","black-hole","star-fall"]
const ZOOM=[2.6,1.45,1.85,2.3,2.4,2.5,2.75,2.35]
const SPANS=[3.4,4.25,3.0,3.4,5.0,2.8,4.0,2.5,2.5,3.35,2.1,1.85,2.65,1.5]
const HUES=[0,1,2,3,4,5,6,7,0,6,4,5,2,7]
func master_cast(i):
	if i==16:
		super.master_cast(i)
		return
	var o=fx("spell",aim,SPANS[i-17],HUES[i-17])
	o.id=i
	o.src=staff()
	o.dir=o.src.direction_to(aim-Vector2(0,18))
	if o.dir==Vector2.ZERO:o.dir=Vector2.RIGHT
	o.side=1 if o.dir.x>=0 else -1
	o.next=[0.54,0.59,0.76,0.36,1.0,0.54,0.32,0.42,0.64,0.24,0.0,0.51,0.0,0.12][i-17]
	if i==28:o.p=hero+o.dir*179
	if i in [25,29]:
		var targets=enemies.filter(func(e):return e.dead<=0)
		targets.sort_custom(func(x,y):return x.p.distance_to(aim)<y.p.distance_to(aim))
		for j in 12:
			var dart=fx("blade" if i==25 else "moth",o.src,3.0,o.i)
			dart.n=j
			dart.target=null if targets.is_empty() else targets[j%targets.size()]
			dart.side=o.side
			dart.q=o.p
			dart.delay=0.74+j*0.079 if i==25 else j*0.047
			dart.path=[]
			dart.dir=o.dir
			if i==25:dart.p+=Vector2((-161+31*j)*o.side,-36-132*sin(j*PI/11)-24*(j%2))
			dart.pos=dart.p
func update_fx(o,dt):
	if o.k not in ["spell","blade","moth","dust"]:
		super.update_fx(o,dt)
		return
	o.age+=dt
	if o.k=="dust":return
	if o.k in ["blade","moth"]:
		var age=o.age-o.delay
		if o.target==null or o.target.dead>0:o.target=nearest(o.pos,1500)
		if o.target!=null and (o.k=="moth" or o.path.is_empty()):o.q=o.target.p-Vector2(0,18)
		if o.path.is_empty():o.dir=o.p.direction_to(o.q)
		if age<0:return
		var prev=o.pos
		o.path.push_front(prev)
		if o.path.size()>15:o.path.pop_back()
		if o.k=="blade":
			o.pos+=o.dir*dt*1190
			for e in enemies:
				if e.dead<=0 and e.id not in o.hits and Geometry2D.get_closest_point_to_segment(e.p-Vector2(0,18),prev,o.pos).distance_to(e.p-Vector2(0,18))<30:
					o.hits.append(e.id)
					hurt(e,21,0)
					fx("dust",o.pos,0.27,0)
			if age>1.17:o.life=0
		else:
			var k=clampf(age/(1.02+o.n%4*0.19),0,1)
			var v=o.p.direction_to(o.q)
			o.pos=o.p.lerp(o.q,k*k*(3-2*k))+sin(k*PI)*(v.orthogonal()*(114*sin(4*k+o.n*2.4)+46)+v*64*cos(o.n+k*6))
			o.dir=prev.direction_to(o.pos)
			if k>=1:
				if o.target!=null:
					hurt(o.target,18,2)
					status(o.target,"沉睡",2.3)
				fx("dust",o.pos,0.42,2)
				o.life=0
		return
	var t=o.age
	if o.id in [23,26] and t<(2.65 if o.id==26 else 3.8):
		for e in enemies:
			if e.dead<=0 and dist(e.p,o.p)<(300 if o.id==26 else 230):
				e.p=e.p.move_toward(o.p,dt*(112 if o.id==26 else 54))
				status(e,"牵引",0.45)
	if o.id==27:
		var head=dragon(o,t,0)
		for e in enemies:
			if e.dead<=0 and e.id not in o.hits and head.distance_to(e.p-Vector2(0,18))<83 and t<=1.09:
				o.hits.append(e.id)
				hit(e,4,62)
				e.p=bound(e.p+o.dir*68)
				fx("dust",head,0.34,4)
		if t>=1.07 and o.n==0:
			o.n=1
			area(o.p,159,4,68,35)
		return
	if t<o.next:return
	o.next=100
	match o.id:
		17:
			area(o.p,245,0,66)
			for e in enemies:
				if dist(e.p,o.p)<245:status(e,"冻结",2.1)
		18:area(o.p,186,1,85,39)
		19:
			area(o.p,104,2,34)
			if o.n<2:o.next=[1.04,1.26][o.n]
		20:area(o.p,144,3,72,43)
		21:
			area(o.p,132,4,17)
			if o.n<7:o.next=t+0.37
		22:area(o.p,168,5,82,52)
		23,24:
			area(o.p,205,o.i,15)
			if o.n<7:o.next=t+(0.46 if o.id==23 else 0.16)
		26:
			if t<2.58:
				area(o.p,248,6,9)
				o.next=minf(2.64,t+0.4)
			else:area(o.p,216,6,108,58)
		28:
			for e in enemies:
				if e.dead<=0 and dist(e.p,o.p)<244:
					hurt(e,155 if e.hp<160 else 85,6)
					fx("dust",e.p,0.52,5)
		30:
			area(o.p,177,7,68 if o.n==5 else 16)
			if o.n<5:o.next=t+(0.29 if o.n==4 else 0.127)
	o.n+=1
func dragon(o,t,j):
	var k=clampf((t-0.024*j)/1.07,0,1)
	return o.src.lerp(o.p-Vector2(0,18),k)+Vector2(0,-sin(k*PI)*(83+61*sin(k*TAU*1.4)))
func sprite_at(tex,p,z,angle,alpha=1.0,pivot=Vector2.ZERO):
	draw_set_transform(p.round(),angle,z)
	draw_texture(tex,-tex.get_size()/2 if pivot==Vector2.ZERO else -pivot,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func paint(o):
	if o.k not in ["spell","blade","moth","dust"]:
		super.paint(o)
		return
	var p=o.p
	var t=o.age
	var c=Color(COLORS[o.i])
	var a=1-smoothstep(o.life-0.23,o.life,t)
	if o.k=="dust":
		var k=t/o.life
		halo(p,67*(1-k),c)
		for j in 16:
			var q=p+Vector2.from_angle(j*2.4)*sqrt(k)*(21+j*3)+Vector2.DOWN*32*k*k
			glint(q,9*(1-k),c if j%3 else WHITE)
		return
	if o.k in ["blade","moth"]:
		var k=t-o.delay
		var q=o.pos
		if o.k=="blade":
			a*=smoothstep(0,0.24,t-o.n*0.023)
			if k<0:q.y+=sin(t*6+o.n)*6
			else:sheet("surge",q,k,Vector2(1.8,0.58),o.dir.angle(),0.75*a)
			halo(q,41*a,Color("57ffc6"))
			sprite_at(JIAN,q,Vector2.ONE*1.8,o.dir.angle(),a,Vector2(46,9))
			glint(q+o.dir*18,9*a,WHITE)
		elif k>=0:
			for j in o.path.size():
				var r=1-j/15.0
				halo(o.path[j],14*r,c)
				if j%3==0:glint(o.path[j]+Vector2(0,6*sin(t*7+j)),4*r,Color("f4a7ff"))
			halo(q,45,c)
			sprite_at(DREAM,q,Vector2(0.42+1.15*absf(sin(16*t+o.n)),1.33),o.dir.angle()+PI/2)
		return
	if o.id<25:
		var i=o.id-17
		if i==1 and t<0.59:
			sheet("fireball",o.src.lerp(p,t/0.59),t,Vector2.ONE*2.6,o.src.direction_to(p).angle())
		else:sheet(KEYS[i],p,t-0.59 if i==1 else t,Vector2.ONE*ZOOM[i],0,a)
		return
	match o.id:
		26:
			var z=smoothstep(0,0.42,t)*(1-smoothstep(2.31,2.68,t))
			if z>0.01:
				var q=p-Vector2(0,59)
				sheet("shadow-tendrils",p,t*1.13,Vector2.ONE*2.65,0,z)
				sheet("void-orb",q+Vector2(0,62)*z*2.69,t*1.4,Vector2.ONE*2.69*z,0,z)
				for j in 85:
					var k=fposmod(t*0.77+j*0.618,1)
					var v=Vector2.from_angle(j*2.4-k*k*5)
					var pt=q+v*Vector2(305,136)*(1-k)*z
					glint(pt,7*sin(PI*k)*z,Color("db83ff") if j%3 else WHITE)
			if t>2.59:sheet("dark-explosion",p+Vector2(0,43),0.49+(t-2.59)*2.6,Vector2.ONE*2.05,0,a)
		27:
			var flip=o.side
			if t>0.84:sheet("wave-crash",p,0.47+(t-0.84)*2.13,Vector2(2*flip,2),0,a*smoothstep(0.84,1.05,t))
			var frame_id=int(t*30)%32
			var last=Vector2.ZERO
			var prev=Vector2.ZERO
			var length=clampf(o.src.distance_to(o.p)/520,0.4,1.0)
			var start=maxf(0,(t-1.07)/0.68)
			var end=minf(1,t/0.68)
			if start<end:
				for idx in 81:
					var k=lerpf(start,end,idx/80.0)
					var j=k*0.68/0.024
					var q=dragon(o,t,j)
					var v=dragon(o,t-0.018,j).direction_to(dragon(o,t+0.018,j))
					var width=(35-32*k)*(1+0.068*sin(k*26+t*13))*length
					var n=v.orthogonal()*width
					var u=(frame_id%8+0.004+k*0.992)/8
					var y=(frame_id/8)/4.0
					if idx>0:
						var lu=(frame_id%8+0.004+lerpf(start,end,(idx-1)/80.0)*0.992)/8
						var pts=PackedVector2Array([last,prev,q-n,q+n])
						var uv=PackedVector2Array([Vector2(lu,y+0.004),Vector2(lu,y+0.246),Vector2(u,y+0.246),Vector2(u,y+0.004)])
						# Tight curves fold a quad across itself. Draw its two triangles independently.
						for tri in [[0,1,2],[0,2,3]]:
							var ia=tri[0]
							var ib=tri[1]
							var cidx=tri[2]
							if absf((pts[ib]-pts[ia]).cross(pts[cidx]-pts[ia]))>0.01:
								draw_polygon(PackedVector2Array([pts[ia],pts[ib],pts[cidx]]),PackedColorArray([Color.WHITE]),PackedVector2Array([uv[ia],uv[ib],uv[cidx]]),TIDE)
					last=q+n
					prev=q-n
					if idx%4==0:halo(q,width*1.9,Color("048ed1"))
				for i in 101:
					var k=fposmod(i*0.618+t*0.9,1)
					if k<start or k>end:continue
					var j=k*0.68/0.024
					var q=dragon(o,t,j)
					var v=dragon(o,t-0.02,j).direction_to(dragon(o,t+0.02,j))
					var f=fposmod(t*2+i*0.734,1)
					q+=v.orthogonal()*(1 if i%2 else -1)*(22-19*k+f*33)*length+Vector2(0,50*f*f)
					dot(q,3.8*(1-f),Color("53dcff"))
					dot(q-Vector2(1,1),2.1*(1-f),WHITE)
				if t<1.07:
					var dir=dragon(o,t-0.02,0).direction_to(dragon(o,t+0.02,0))
					var angle=Vector2(dir.x*flip,dir.y).angle()*flip
					var tile=Vector2(frame_id%4,(frame_id%16)/4)*Vector2(84,60)
					draw_set_transform(dragon(o,t,0),angle*0.65,Vector2(flip,1)*2.12*sqrt(length))
					draw_texture_rect_region(HEAD,Rect2(-46,-29,84,60),Rect2(tile,Vector2(84,60)))
					draw_set_transform(Vector2.ZERO)
			if t>1.04:sheet("splash",p,0.14+2*(t-1.04),Vector2.ONE*2.6,0,a)
		28:
			var s=o.side
			var base=p-o.dir*179
			var k=smoothstep(0.24,0.81,t)
			var rot=Vector2(o.dir.x*s,o.dir.y).angle()*s
			var h=rot+s*lerpf(-1.26,0.47,k)
			var fade=smoothstep(0,0.19,t)*(1-smoothstep(0.77,1.18,t))
			if t>0.21:sheet("scythe-reap",base+o.dir*77,(t-0.21)*1.24,Vector2(3.35*s,3.1),rot,a)
			sprite_at(REAPER,base-Vector2(0,108),Vector2(3.06*s,3.06),h,fade,Vector2(10,13))
			for j in 27:
				var u=clampf(t-0.39-j*0.014,0,1)
				var q=base+o.dir*(60+j*12)+Vector2(38*sin(u*4+j),-sin(u*PI)*(67+j%5*26)-28)
				var r=sin(PI*u)*11
				if r>0.3:
					draw_set_transform(q,u*5+j,Vector2(r*0.5,r))
					draw_colored_polygon(PackedVector2Array([Vector2(-1,0),Vector2(0,-1.4),Vector2(0.4,-0.3),Vector2(1,0),Vector2(0,1)]),Color("271443"))
					draw_line(Vector2(0,-1),Vector2(0,1),Color("a690eb"),0.18)
					draw_set_transform(Vector2.ZERO)
		30:
			for j in 5:
				var u=t-j*0.127
				if u<0:continue
				var h=j*2.21
				var q=p+Vector2(cos(h)*74,sin(h)*48-29)
				if u<0.79:sheet("double-slash",q-Vector2(44,-42).rotated(h)*1.64,u,Vector2.ONE*1.64,h,a)
				if t<1.1:
					var size=smoothstep(0,0.11,u)*(1-smoothstep(0.93,1.1,t))
					if size<0.001:continue
					halo(q,78*size,Color("b043bc"))
					draw_set_transform(q,h,Vector2(size,size))
					draw_colored_polygon(PackedVector2Array([Vector2(-133,0),Vector2(-15,-9),Vector2(128,0),Vector2(5,10)]),Color("ff72c1"))
					draw_colored_polygon(PackedVector2Array([Vector2(-119,0),Vector2(-15,-8),Vector2(121,0),Vector2(5,9)]),WHITE)
					draw_colored_polygon(PackedVector2Array([Vector2(-122,0),Vector2(-19,-6),Vector2(2,-4),Vector2(111,0),Vector2(5,7)]),Color("190e39"))
					draw_set_transform(Vector2.ZERO)
			if t>0.94:
				sheet("mana-burst",p+Vector2(0,47),0.22+2.2*(t-0.94),Vector2.ONE*2.3,0,a)
				for j in 43:
					var v=Vector2.from_angle(j*2.4)
					chip(p+v*(t-0.94)*(135+j*8),v.rotated(t*7),a*(4+j%12))
