extends Node2D
const NAMES=["冰锥术","火球术","落雷术","岩刺术","水弹术","光晶召唤","暗影弹","星落术","霜华冰戟","烈焰喷射","连锁闪电","岩壁召唤","涡流领域","圣光之柱","暗影汲取","星轨轰击","奔雷闪","冰霜新星","烈焰火球","雷霆裁决","岩脊突刺","涌泉爆发","圣光审判","虚空漩涡","群星坠落","万剑归宗","虚空吞噬","苍龙出海","死神之镰","蝶影幻梦","空间斩"]
const HINT=["点击直射 · 减速","点击直射 · 灼烧","点击落雷 · 麻痹","点击破土 · 碎冰","点击水弹 · 潮湿","点击召唤 · 自动攻击三次","点击直射 · 暗影印记","点击落星 · 延迟命中","蓄力后松开 · 1 秒穿透，2 秒冻结，终点冰晶爆裂","按住喷火 · 移动鼠标转向，地面持续燃烧","快速传导 · 最多 5 个目标，潮湿时跳得更远","点击筑墙 · 阻挡敌人与飞弹，持续 6 秒","点击聚怪 · 施加潮湿，持续 5 秒","点击降下圣光 · 伤敌、治疗与净化，持续 5 秒","瞄准敌人按住 · 减速吸血，超出距离中断","点击标记 · 延迟 0.8 秒后落下 6 颗流星","闪至落点 · 沿途穿击，落地震雷","三重冰晶向外绽放，冻结周围目标","飞至指定位置爆炸，击退并灼烧","短暂蓄电后连续三次落雷","巨型岩脊破土，击退并碎冰","喷泉持续冲击，淋湿目标","光矛落地，震开敌人","持续牵引并施加暗影印记","密集星雨连续轰炸选定区域","召唤十二把飞剑，依次索敌穿透","持续吸附敌人，最终坍缩爆炸","水龙沿指定方向穿透击退，落点爆浪","向瞄准方向横扫，低血量敌人受到额外伤害","放出十二只追踪幻蝶，命中令敌人沉睡","远程撕开多道裂隙，最后同时破碎"]
const COST=[7,7,9,8,6,14,6,9,20,14,22,23,24,26,12,30,32,20,18,19,16,22,18,24,23,24,26,22,18,20,22]
const CD=[0.35,0.35,0.55,0.6,0.4,3.5,0.4,0.7,1.5,0.5,2.2,5,5,6,0.6,5,5,3,2,2,2,4,2,4,2,2.4,3.4,2,1.5,2.5,1.8]
const COMBO=["导电","凝结","蒸汽","碎冰","熔岩","星陨涡流","光暗冲突"]
const PAIRS=[[12,10],[12,8],[12,9],[8,11],[11,9],[12,15],[13,14]]
const DESC=["潮湿目标传导更远，最多 5 个目标","潮湿后遇冰，延长冻结时间","蒸汽爆开，遮蔽并阻止敌人射击","岩土击碎冻结目标，追加伤害","火焰点燃岩壁或岩刺，持续灼烧","星落在涡流中心汇聚，追加伤害","光暗印记相遇，产生范围爆炸"]
const BASE=Vector2(240,445)
const CENTER=Vector2(708,409)
var hero=BASE
var aim=CENTER
var hp=65.0
var mp=100.0
var ally=Vector2(533,475)
var friend_hp=45.0
var poison=0.0
var burn=0.0
var clock=0.0
var mode=1
var skill=25
var infinite=false
var rapid=false
var cooldown=[]
var enemies=[]
var effects=[]
var notes=[]
var holding=-1
var locked=null
var elapsed=0.0
var pulse=0.0
var message=""
var ttl=0.0
var reactions={}
var script_id=-1
var stage=0
var fired=0
func reset():
	hero=BASE
	aim=CENTER
	hp=65
	mp=100
	friend_hp=45
	poison=0
	burn=0
	clock=0
	holding=-1
	locked=null
	script_id=-1
	ttl=0
	fired=0
	reactions.clear()
	enemies.clear()
	effects.clear()
	notes.clear()
	cooldown.resize(NAMES.size())
	cooldown.fill(0.0)
	var places=[CENTER,Vector2(593,380),Vector2(781,337),Vector2(825,454),Vector2(917,388),Vector2(1006,458),Vector2(1082,350)]
	for i in (1 if mode==0 else 7):
		enemies.append({"p":places[i],"home":places[i],"hp":400.0,"dead":0.0,"status":{},"marks":{},"flash":0.0,"shot":2.0+i*0.55,"id":i})
func tell(s):
	message=s
	ttl=1.6
func bound(p):
	return p.clamp(Vector2(92,265),Vector2(1188,500))
func dist(a,b):
	return ((a-b)*Vector2(1,1.45)).length()
func nearest(p,r,skip=[]):
	var pick=null
	for e in enemies:
		if e.dead>0 or e.id in skip:continue
		var d=p.distance_to(e.p)
		if d<=r:
			r=d
			pick=e
	return pick
func staff():
	return hero+Vector2(58,-88)
func fx(k,p,life,i):
	var o={"k":k,"p":p,"life":life,"age":0.0,"i":i,"n":0,"next":0.0,"q":p,"power":1.0,"hp":125.0,"hits":[],"lava":false}
	effects.append(o)
	return o
func text_at(p,s,i):
	notes.append({"p":p,"s":s,"i":i,"age":0.0})
func status(e,k,d):
	e.status[k]=maxf(e.status.get(k,0),clock+d)
func has(e,k):
	return e.status.get(k,-1)>clock
func hurt(e,n,i):
	if e.dead>0:return
	e.hp-=n
	e.flash=0.09
	text_at(e.p+Vector2((notes.size()%3-1)*16,-53),str(roundi(n)),i)
	if e.hp<=0:e.dead=2.5
func react(i,p):
	reactions[i]=true
	tell("技能联动   ·   "+COMBO[i])
	fx("burst",p,0.42,[2,0,4,3,1,7,5][i])
	if i==2:fx("fog",p,1.8,4)
	if i in [2,6]:
		for e in enemies:
			if dist(e.p,p)<118:
				hurt(e,25 if i==2 else 46,5 if i==6 else 4)
				if i==2:status(e,"雾隐",1.8)
func hit(e,i,n):
	if e.dead>0:return
	var wet=has(e,"潮湿")
	var bonus=0
	match i:
		0:
			status(e,"迟缓",1.8)
			if wet:
				status(e,"冻结",3.6)
				react(1,e.p)
		1:
			if wet and !has(e,"蒸汽间隔"):
				react(2,e.p)
				status(e,"蒸汽间隔",1.6)
				e.status.erase("潮湿")
			status(e,"灼烧",2.0)
		2:
			status(e,"麻痹",0.65)
			if wet:
				bonus=10
				react(0,e.p)
		3:
			if has(e,"冻结"):
				e.status.erase("冻结")
				bonus=62
				react(3,e.p)
		4:status(e,"潮湿",3)
		5,6:
			if e.marks.get(11-i,-1)>clock and !has(e,"冲突间隔"):
				react(6,e.p)
				status(e,"冲突间隔",1.2)
			if i==5 and e.id%2==0:bonus=6
		7:
			if has(e,"牵引"):
				react(5,e.p)
				bonus=18
	e.marks[i]=clock+2.0
	hurt(e,n+bonus,i)
func area(p,r,i,n,push=0.0):
	for e in enemies:
		if e.dead<=0 and dist(e.p,p)<r:
			hit(e,i,n)
			e.p=bound(e.p+p.direction_to(e.p)*push)
func heal(n):
	var gain=minf(100-hp,n)
	hp+=gain
	if gain>=1:text_at(hero+Vector2(0,-112),"+"+str(roundi(gain)),5)
func ignite(o):
	if !o.lava:
		o.lava=true
		react(4,o.p)
		fx("lava",o.p,3.2,1)
func launch_arc(start,e,used):
	var flight=0.32 if used.is_empty() else 0.046
	var a=fx("arc",start,flight+0.255,2)
	a.flight=flight
	if used.is_empty():a.life=flight
	a.struck=false
	a.enemy=e
	a.hits=used.duplicate()
	a.power=used.size()
	a.q=e.p-Vector2(0,22)
func chain():
	var first=nearest(aim,195)
	if first!=null:launch_arc(staff(),first,[])
func propagate(o):
	if o.struck:return
	var e=o.enemy
	o.q=e.p-Vector2(0,22)
	if o.age<o.flight:return
	o.struck=true
	if o.power==0:fx("contact",o.q,0.12,2)
	o.hits.append(e.id)
	var wet=has(e,"潮湿")
	hit(e,2,roundi(62*pow(0.88,o.power)))
	if o.hits.size()>=5:return
	var next=nearest(e.p,340 if wet else 185,o.hits)
	if next!=null:launch_arc(o.q,next,o.hits)

func missile(i,start,end,power=1.0):
	var o=fx("shot",start,maxf(0.16,start.distance_to(end)/820.0),i)
	o.q=end
	o.power=power
	return o
func stop(release=true):
	if holding==9 and elapsed>0:
		var tail=fx("tail",staff(),0.26,1)
		tail.q=aim-Vector2(0,18)
		tail.power=elapsed
	if holding==14 and locked!=null and elapsed>0.05:
		fx("soul_end",locked.p-Vector2(0,22),0.36,6)
	if holding==8 and release:
		var lv=3 if elapsed>=2 else (2 if elapsed>=1 else 1)
		var dart=missile(0,staff(),aim-Vector2(0,18),lv+1)
		dart.z=1.33+0.9*clampf(elapsed/2,0,1)
		dart.head=staff().move_toward(dart.q,116*dart.z)
		dart.life=maxf(0.10,dart.head.distance_to(dart.q)/800.0)
		dart.prev=staff()
	if holding>=0:cooldown[holding]=CD[holding]
	holding=-1
	locked=null
func cast(i):
	if holding>=0:stop(false)
	if !rapid and cooldown[i]>0:
		tell("技能冷却中")
		return
	var drain=i in [9,14]
	var price=2 if drain else COST[i]
	if !infinite and mp<price:
		tell("魔力不足")
		return
	if i in [10,14]:
		locked=nearest(aim,195)
		if locked==null or (i==14 and locked.p.distance_to(hero)>660):
			tell("请靠近并瞄准目标")
			return
	if !infinite:mp-=price
	cooldown[i]=CD[i]
	if i>=16:
		master_cast(i)
		return
	if i in [8,9,14]:
		holding=i
		elapsed=0
		pulse=0
		return
	match i:
		0,1,4,6:missile(i,staff(),aim-Vector2(0,18))
		2:
			fx("bolt",aim,0.35,2)
			area(aim,82,2,45)
		3:
			fx("rock",aim,1.55,3)
			area(aim,85,3,42)
		5:fx("gem",hero,3.5,5).next=0.78
		7:fx("fall",aim,0.58,7)
		10:chain()
		11:
			fx("wall",aim,6,3)
			for e in enemies:
				if abs(e.p.x-aim.x)<127 and abs(e.p.y-aim.y)<61:
					hit(e,3,38)
					e.p.y=clampf(aim.y+(48 if e.p.y>=aim.y else -48),260,505)
		12:fx("pool",aim,5,4)
		13:fx("holy",aim,5,5)
		15:fx("stars",aim,3.85,7).next=0.8
func master_cast(_i):pass
func channel(dt):
	if holding<0:return
	elapsed+=dt
	if holding==8:return
	if !infinite:mp=maxf(0,mp-dt*COST[holding])
	if mp<=0 and !infinite:
		stop()
		return
	if holding==14 and (locked.dead>0 or locked.p.distance_to(hero)>660):
		stop()
		return
	pulse-=dt
	if holding==9 and elapsed>=0.15 and int(elapsed*19)!=int((elapsed-dt)*19):
		var axis=staff().direction_to(aim-Vector2(0,18))
		var a=clock*31
		var puff=fx("smoke",staff()+axis*(382+sin(a)*23)+axis.orthogonal()*cos(a*1.7)*30,0.83+0.15*sin(a),1)
		puff.q=axis*82+Vector2(19*sin(a*2.8),-132)
		puff.power=2.15+0.53*cos(a)
	if pulse>0:return
	pulse=0.24
	if holding==14:
		var soul=fx("soul",locked.p-Vector2(0,22),0.44,6)
		soul.power=sin(clock*11)*22
		hit(locked,6,18)
		status(locked,"迟缓",0.45)
		heal(8)
	else:
		var d=staff().direction_to(aim-Vector2(0,18))
		for e in enemies:
			var v=e.p-Vector2(0,18)-staff()
			if v.length()<455 and v.normalized().dot(d)>0.982:hit(e,1,16)
		var end=staff()+d*405+Vector2(0,18)
		fx("embers",bound(end+Vector2(sin(clock*8)*18,4)),0.93,1)
		for o in effects.duplicate():
			if o.k in ["wall","rock"] and Geometry2D.get_closest_point_to_segment(o.p,staff(),end).distance_to(o.p)<80:ignite(o)
func wall_at(p):
	for a in effects:
		if a.k=="wall" and abs(a.p.x-p.x)<114 and abs(a.p.y-p.y)<25:return a
	return null
func fly_ice(o):
	var pos=o.head.lerp(o.q,clampf(o.age/o.life,0,1))
	var steps=maxi(1,ceili(o.prev.distance_to(pos)/10))
	for j in range(1,steps+1):
		var at=o.prev.lerp(pos,float(j)/steps)
		if wall_at(at+Vector2(0,18))!=null:
			shatter(at,o.power)
			o.life=0
			return
		for e in enemies:
			if e.dead>0 or e.id in o.hits or (e.p-Vector2(0,18)).distance_to(at)>=34:continue
			o.hits.append(e.id)
			hit(e,0,roundi(29*o.power))
			if o.power>=4:status(e,"冻结",2.2)
			if o.power<3:
				shatter(at,o.power)
				o.life=0
				return
			fx("burst",at,0.23,0).power=0.47
	if o.age>=o.next:
		var loc=pos-o.p.direction_to(o.q)*55
		fx("snow",loc,0.8,0).power=o.age*18
		o.next=o.age+0.074
	o.prev=pos
	if o.age>=o.life:shatter(o.q,o.power)

func update_shot(o,dt):
	if o.has("head"):
		fly_ice(o)
		return
	var end=o.p.lerp(o.q,minf(1,o.age/o.life))
	var w=wall_at(end+Vector2(0,18))
	if w!=null:
		if o.i==1:ignite(w)
		if o.i==-1:w.hp-=32
		o.life=0
		fx("burst",end,0.3,maxi(o.i,3))
		return
	if o.i==-1:
		if hero.distance_to(end)<35:
			hp=maxf(0,hp-8)
			poison=3
			burn=2
			o.life=0
		return
	var piercing=o.i==0 and o.power>=3
	for e in enemies:
		if e.dead>0 or e.id in o.hits:continue
		if (e.p-Vector2(0,18)).distance_to(end)<34:
			o.hits.append(e.id)
			hit(e,o.i,roundi(29*o.power))
			if o.i==0 and o.power>=4:status(e,"冻结",2.2)
			if !piercing:o.life=0
			fx("burst",end,0.78,o.i)
			if !piercing:break
	if o.life<=o.age:
		if o.i==1:
			for a in effects.duplicate():
				if a.k=="rock" and a.p.distance_to(end)<88:ignite(a)
		if o.life>0:fx("burst",end,0.78,o.i)
func shatter(p,power):
	fx("shards",p,1.35,0).power=power
	area(p+Vector2(0,18),82+power*17,0,10+power*4)
func update_fx(o,dt):
	o.age+=dt
	if o.k=="arc":propagate(o);return
	if o.k=="shot":
		update_shot(o,dt)
		return
	if o.k=="fall" and o.age>=o.life:
		area(o.p,96*o.power,7,33*o.power,32 if o.power>1 else 0)
		fx("burst",o.p,0.74,7).power=o.power
		fired+=1
	if o.k=="wall" and o.hp<=0:
		area(o.p,142,3,42)
		fx("burst",o.p,0.4,3)
		o.life=0
	if o.k=="pool":
		for e in enemies:
			if e.dead<=0 and dist(e.p,o.p)<185:
				e.p=e.p.move_toward(o.p,dt*55)
				status(e,"牵引",0.5)
	if o.age<o.next:return
	o.next=o.age+0.49
	match o.k:
		"pool":area(o.p,185,4,7)
		"holy":
			area(o.p,156,5,13)
			if dist(hero,o.p)<156:
				heal(9)
				poison=0
				burn=0
			if dist(ally,o.p)<156:friend_hp=minf(100,friend_hp+8)
		"gem":
			if o.n<3:
				var e=nearest(hero,1000)
				if e!=null:
					missile(5,hero+Vector2(0,-161),e.p-Vector2(0,18))
					o.n+=1
				o.next=o.age+0.75
		"stars":
			if o.n<6:
				var p=o.p+Vector2.from_angle(o.n*2.4)*62
				var e=nearest(o.p,164)
				if e!=null and o.n%2==0:p=e.p
				for a in effects:
					if a.k=="pool" and dist(a.p,o.p)<180:p=a.p
				fx("fall",p,0.42,7).power=1.55 if o.n==5 else 1.0
				o.n+=1
				o.next=o.age+0.5
		"lava","embers":area(o.p,114 if o.k=="lava" else 55,1,9 if o.k=="lava" else 3)
func advance(dt,move=Vector2.ZERO):
	clock+=dt
	ttl-=dt
	for i in NAMES.size():cooldown[i]=maxf(0,cooldown[i]-dt)
	hero=bound(hero+move*dt*(114 if holding==9 else 238))
	if infinite:mp=100
	elif holding<0:mp=minf(100,mp+dt*7)
	for e in enemies:
		e.flash-=dt
		if e.dead>0:
			e.dead-=dt
			if e.dead<=0:
				e.hp=400
				e.p=e.home
				e.status.clear()
				e.marks.clear()
			continue
		if has(e,"灼烧") and int(clock*2)!=int((clock-dt)*2):hurt(e,4,1)
		if mode!=2 or has(e,"冻结") or has(e,"麻痹") or has(e,"沉睡"):continue
		var next=e.home+Vector2(72*sin(clock*1.4+e.id),47*sin(clock+e.id*3))
		var step=e.p.move_toward(next,dt*(22 if has(e,"迟缓") else 90))
		if wall_at(step)==null:e.p=bound(step)
		if clock>=e.shot and !has(e,"雾隐"):
			e.shot=clock+5
			missile(-1,e.p-Vector2(0,20),hero)
	if poison>0 or burn>0:
		hp=maxf(0,hp-2*dt)
		poison-=dt
		burn-=dt
	if hp<=0:
		hp=100
		hero=BASE
		tell("已在训练场复活")
	channel(dt)
	for o in effects.duplicate():
		update_fx(o,dt)
		if o.age>=o.life:effects.erase(o)
	for n in notes.duplicate():
		n.age+=dt
		if n.age>0.65:notes.erase(n)
