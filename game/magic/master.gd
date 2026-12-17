extends "res://magic/combat.gd"
func master_cast(_i):
	var o=fx("rush",hero,0.24,2)
	o.q=aim
	o.last=hero
func update_fx(o,dt):
	if o.k not in ["rush","storm"]:
		super.update_fx(o,dt)
		return
	o.age+=dt
	match o.k:
		"rush":
			hero=o.p.lerp(o.q,clampf(o.age/o.life,0,1))
			for e in enemies:
				if e.dead<=0 and e.id not in o.hits and Geometry2D.get_closest_point_to_segment(e.p,o.last,hero).distance_to(e.p)<75:
					o.hits.append(e.id)
					hit(e,2,68)
					fx("contact",e.p,0.2,2)
			o.last=hero
			if o.age>=o.life:
				fx("storm",hero,1.9,2)
				var trail=fx("trace",o.p,0.44,2)
				trail.q=hero
		"storm":
			if o.n==0 and o.age>=0.12:
				area(o.p,214,2,78)
				o.n=1
