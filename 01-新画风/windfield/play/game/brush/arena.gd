extends "res://brush/main.gd"
const ICE=preload("res://brush/fx/ice-crest.res")
func paint(o):
	var p=o.p
	var u=o.age
	var c=Color(COLORS[2])
	var fade=clampf((o.life-u)*3,0,1)
	match o.k:
		"rush","trace":
			var q=hero if o.k=="rush" else o.q
			for j in 4:
				var pos=o.p.lerp(q,j*0.23)+Vector2(0,-45)
				glint(pos,18*fade,c)
			if o.p.distance_to(q)>2:
				var path=q-o.p
				sheet("surge",q-Vector2(0,40),u,Vector2(path.length()/104,2.4),path.angle(),fade)
				arc_line(o.p-Vector2(0,40),q-Vector2(0,40),c,14*fade)
		"storm":sheet("thunderclap",p,u,Vector2(2.2,2.05))
		"shot":
			if o.i==0 and o.power>1:
				var dir=p.direction_to(o.q)
				var head=o.head.lerp(o.q,u/o.life)
				ice_art(head,dir,o.z)
				for j in 4:
					var q0=head-dir*(104+33*j)*o.z
					glint(q0,6-j,Color("95dcff"))
			else:super.paint(o)
		"snow":
			var k=u/o.life
			var pos=p+Vector2(15*sin(4*k+o.power),k*75)
			snowprint(pos,7+3*sin(o.power),k*2+o.power,1-smoothstep(0.5,1,k))
		"shards":ice_burst(p,u/o.life,o.power)
		"soul":
			var f=u/o.life
			var q=p.lerp(staff(),f)+Vector2(0,(o.power-25)*sin(PI*f))
			halo(q,38,Color("fc3a96"))
			orb(q,7,Color("b71a65"))
			glint(q,8,Color("ffbcdb"))
			if f>0.7:halo(staff(),45*sin(PI*(f-0.7)/0.3),Color("60e9b7"))
		"soul_end":seal(p,1.0-u/o.life,clock*4)
		_:super.paint(o)

func ice_art(head,d,z):
	var core=head-d*39*z
	halo(core,39*z,Color("2ccfff"))
	draw_set_transform(head.round(),d.angle(),Vector2.ONE*z)
	draw_texture_rect(ICE,Rect2(Vector2(-116,-25),ICE.get_size()/3.0),false)
	draw_set_transform(Vector2.ZERO)
	for j in 22:
		var f=fposmod(clock*0.92+j*0.618,1)
		var q=head-d*(27+105*f)*z+d.orthogonal()*sin(0.63*j+clock*7)*(12+18*f)*z
		glint(q,5*(1-f),Color("c9faff"))
	glint(core,4+2*sin(clock*13),WHITE)
func snowprint(p,r,phase,a):
	var c=Color(0.77,0.96,1,a)
	for j in 6:
		var v=Vector2.from_angle(phase+j*PI/3)
		draw_line(p,(p+v*r).round(),c,2)
		for k in [-1,1]:
			draw_line((p+v*r*0.48).round(),(p+v.rotated(k*0.34)*r*0.82).round(),c,1.6)
	dot(p,2,Color(1,1,1,a))
func chip(p,d,r):
	var n=d.orthogonal()
	var top=p+d*r
	var rear=p-d*r*0.58
	var l=p-n*r*0.32
	var h=p+n*r*0.32
	draw_colored_polygon(PackedVector2Array([top,l,rear,h]),Color("3374c9"))
	draw_colored_polygon(PackedVector2Array([top,l,rear]),Color("80e8ff"))
	draw_line(l,top,WHITE,maxf(1,r*0.13))
	draw_line(top,p,Color("c3faff"),maxf(1,r*0.1))
func ice_burst(p,f,power):
	sheet("frost-nova",p+Vector2(0,18),0.42+2.92*f,Vector2.ONE*(1.32+0.19*power),0,1-smoothstep(0.8,1,f))
	f=minf(1,f*1.55)
	var radius=115+power*21
	var k=1-pow(1-f,3)
	halo(p,180*(1-f),Color("7fffff"))
	if f<0.28:glint(p,96*(1-f/0.28),WHITE)
	for j in 26:
		var dir=Vector2.from_angle(TAU*j/26+0.09*sin(j*13))
		var q=p+dir*radius*k*(0.63+0.43*absf(cos(j*16)))+Vector2.DOWN*47*f*f
		var r=(8+(j%5)*4)*(1-smoothstep(0.35,1,f))
		if r>1:

			chip(q,dir.rotated(f*2*sin(j)),r)
		if j%6==0:snowprint(p+dir*radius*k+Vector2(0,42*f*f),10,k*1.7,1-f)
		else:glint(p+dir*(radius*1.21*k),7*(1-f),WHITE)
func seal(p,k,phase):
	if k<0.01:return
	halo(p,98*k,Color("7a2faa"))
	sheet("void-orb",p+Vector2(0,77.5*k),clock,Vector2.ONE*1.25*k,0,0.82*k)
	for i in 13:
		var a=phase+i*2.4
		var q=p+Vector2.from_angle(a)*(35+13*sin(a+i))*k
		glint(q,(4+i%5)*k,Color("ff99e3"))
func cast_art(d):
	if holding==8:
		var k=clampf(elapsed/2,0,1)
		var z=1.33+0.9*k
		var q=staff().move_toward(aim-Vector2(0,18),116*z)
		ice_art(q,d,z)
		if k>=1:glint(q,16+5*sin(clock*10),WHITE)
		return
	if locked==null:return
	var p=locked.p-Vector2(0,22)
	var end=staff()
	var n=p.direction_to(end).orthogonal()
	var k=smoothstep(0,0.16,elapsed)
	seal(p,k,-clock*2.6)
	sheet("drain",p,elapsed,p.distance_to(end)*Vector2(1.0/256,0)+Vector2(0,1.55*k),p.direction_to(end).angle(),k)
	for j in 34:
		var u=fposmod(elapsed*0.88+j*0.618,1)
		var q=p.lerp(end,u)+n*sin(11*u+j*5+elapsed*5)*sin(PI*u)*30
		dot(q,2+sin(u*PI),Color("e375cf") if j%2 else Color("8f66dd"))
	halo(end,49,Color("fd5ccc"))
	glint(end,14,WHITE)
