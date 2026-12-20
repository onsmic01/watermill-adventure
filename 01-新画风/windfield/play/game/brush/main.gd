extends "res://brush/master.gd"
const COLORS=["79e5ff","ff9857","baa3ff","ebba82","62baff","ffe393","dc87ff","ff96bc"]
const ELEMENT_SCALE=[1.2,1.2,1.0,1.0,1.0,1.0,1.0,1.0]
const GOLD=Color("eac18a")
const INK=Color("0d1425")
const DIM=Color("96a8c0")
const WHITE=Color("eef6ff")
const HOME=Vector2(730,448)
var glow=GradientTexture2D.new()
func halo(p,r,c):
	if r>0.5:draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(c,0.56))
func dot(p,r,c):
	if r<=0.:return
	draw_line(p+Vector2(-.51,.64)*r,p+Vector2(.51,-.64)*r,c,maxf(.8,r*.96),true)
	if r>2.:draw_circle(p,r*.39,c.lightened(.28),true,-1,true)
func orb(p,r,c):
	if r<=0.:return
	draw_circle(p,r,c,true,-1,true)
	if r>6.:
		draw_arc(p,r*.92,.39,2.42,18,Color(c.darkened(.36),c.a*.64),r*.11,true)
		draw_arc(p,r*.76,3.74,4.46,9,Color(c.lightened(.48),c.a*.68),r*.074,true)
func glint(p,r,c):
	if r<=0.:return
	if r<1.5:
		draw_circle(p,.65,Color(c,c.a*r/1.5),true,-1,true)
		return
	halo(p,r*1.5,Color(c,c.a*.42))
	var pts=PackedVector2Array()
	for j in 8:
		var v=Vector2.RIGHT.rotated(j*PI/4.)
		pts.append(p+v*r*(.20 if j%2 else 1. if j%4 else .72))
	draw_colored_polygon(pts,c)
	draw_circle(p,r*.15,Color(WHITE,c.a),true,-1,true)
var tint=WHITE
var meta={}
var sheets={}
func _ready():
	glow.width=128
	glow.height=128
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1,0.5)
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	glow.gradient.add_point(0.45,Color(1,1,1,0.31))
	meta=JSON.parse_string(FileAccess.get_file_as_string("res://brush/spells.json"))
	for k in meta:sheets[k]={}
# Page the high resolution sheets, keeping logical pivots and gameplay units.
var recent_pages=[]
func page_texture(key,page):
	var id=[key,page]
	if sheets[key].has(page):
		recent_pages.erase(id)
	else:
		sheets[key][page]=load("res://brush/pages/%s_%d.res"%[key,page])
	recent_pages.append(id)
	if recent_pages.size()>6:
		var old=recent_pages.pop_front()
		sheets[old[0]].erase(old[1])
	return sheets[key][page]
func sheet(key,p,time,z,angle=0.0,alpha=1.0):
	var m=meta[key]
	var n=int(time*m.fps)%int(m.frames)
	var w=Vector2(m.frameSize[0],m.frameSize[1])
	var col=int(m.columns)
	draw_set_transform(p,angle,z)
	var tex=page_texture(key,int(n/int(m.perPage)))
	n%=int(m.perPage)
	var cell=w*m.scale
	draw_texture_rect_region(tex,Rect2(-Vector2(m.pivot[0],m.pivot[1]),w),Rect2(Vector2(n%col,n/col)*cell,cell),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func arc_line(a,b,c,amp):
	var pts=PackedVector2Array()
	for j in 19:
		pts.append(a.lerp(b,j/18.0)+Vector2(sin(j*17+floor(clock*17)),cos(j*33))*amp*sin(PI*j/18))
	for width in [19,10,5,2]:draw_polyline(pts,WHITE if width==2 else Color(c,0.14 if width==19 else 0.38 if width==10 else 0.9),width,true)
const CLIFF=preload("res://brush/fx/cliff.res")
const MAGMA=preload("res://brush/fx/magma-wall.res")

const GEM=preload("res://brush/fx/sunstone.res")
const ROUND=preload("res://brush/fx/round0.res")
func plume(source,d,time,cut=0.0):
	var idx=posmod(int(time*30),48)
	var tile=Vector2(idx%8,idx/8)*Vector2(184,100)
	var left=floori(cut*160)
	var sz=Vector2(184-left,100)
	var a=1-cut*cut
	var reach=minf(1,time*7)
	halo(source+d*360*reach,142*a*reach,Color("ff8721"))
	for j in 29:
		var k=fposmod(j*0.618+time*(0.95+0.29*sin(j)),1)
		if k<cut:continue
		var side=signf(cos(j))*(12+62*k)*(0.72+0.39*sin(j*17+time*5))
		var q=source+d*k*445*reach+d.orthogonal()*side-Vector2(0,24*k*k)
		var alpha=a*sin(k*PI)*reach
		dot(q,1+j%3,Color(1,0.32,0.05,alpha))
		dot(q-d*2,1.5,Color(1,0.84,0.32,alpha))
	draw_set_transform(source.round(),d.angle(),Vector2(3*minf(1,time*7),3))
	draw_texture_rect_region(ROUND,Rect2(Vector2(left-4,-50),sz),Rect2((tile+Vector2(left,0))*3,sz*3),Color(1,1,1,a))
	draw_set_transform(Vector2.ZERO)
	for j in 8:
		var k=fposmod(j*0.618+time*1.63,1)
		if k<cut:continue
		var q=source+d*392*reach*k+d.orthogonal()*(6+25*k)*sin(j*3.4+time*6)
		glint(q,3+j%4,Color(1,1,0.88,0.8*a*reach*sin(PI*k)))
func ground_sprite(o):
	var tex=MAGMA if o.lava else CLIFF
	var open=smoothstep(0,0.24,o.age)*smoothstep(0,0.29,o.life-o.age)
	var sz=tex.get_size()/3.0
	var z=3
	var p=o.p.round()
	var cut=roundi(sz.y*open)
	var w=sz.x*z
	draw_set_transform(p,0,Vector2(1,0.17))
	draw_circle(Vector2.ZERO,w*0.52*open,Color("120e23bf"))
	draw_set_transform(Vector2.ZERO)
	if cut>0:
		draw_texture_rect_region(tex,Rect2(p+Vector2(-w/2,10-cut*z),Vector2(w,cut*z)),Rect2(0,0,sz.x*3,cut*3))
	if o.age<0.5 or o.life-o.age<0.29:
		var k=o.age*2 if o.age<0.5 else 1-(o.life-o.age)/0.29
		for j in 23:
			var v=Vector2(sin(j*31.4+j)*w*(0.41+k*0.17),cos(j*45)*10-sin(PI*k)*(20+j%7*7))
			dot(p+v,ceili((1-k)*(3+j%4)),Color("bf865f") if j%2==0 else Color("77524b"))
func discharge(o):
	var start=o.p
	var path=o.q-start
	var side=path.normalized().orthogonal()
	var front=clampf(o.age/o.flight,0,1)
	var back=maxf(0,front-0.32) if o.power==0 else 0.0
	var strength=1.0 if o.power==0 else 1-smoothstep(o.flight+0.044,o.life,o.age)
	var phase=int(o.age*36)+int(o.power)*71
	var count=maxi(7,roundi(path.length()/8))
	var pts=PackedVector2Array()
	var branches=[]
	for j in range(count+1):
		var u=minf(front,maxf(back,j/float(count)))
		if j>0 and u==back:continue
		var zig=sin(j*33.6+phase)*6+sin(j*1.08+phase*3)*9+cos(j*0.57+phase)*7
		var p=(start+path*u+side*zig*sin(PI*u)).snapped(Vector2(2,2))
		pts.append(p)
		if j%7==3 and u<front and o.power>0:
			var fork=PackedVector2Array([p])
			for k in range(1,7):
				fork.append((p+path.normalized()*(k*5+7*sin(k*9+phase))+side*(k*7+cos(k*16)*5)*signf(zig)).snapped(Vector2(2,2)))
			branches.append(fork)
		if u>=front:break
	if pts.size()<2:return
	for fork in branches:
		draw_polyline(fork,Color(0.42,0.32,1,0.42*strength),5)
		draw_polyline(fork,Color(0.62,0.91,1,strength),2)
	for width in [24,12,7,3]:
		var color={24:Color("643dff32"),12:Color("765bff9f"),7:Color("91cfff"),3:WHITE}[width]
		draw_polyline(pts,Color(color,color.a*strength),width)
	var end=pts[pts.size()-1]
	halo(end,52*strength,Color("8179ff"))
	glint(end,20*strength,WHITE)
	if o.struck:
		sheet("zap-hit",end,0.07+2*(o.age-o.flight),Vector2.ONE*1.03,0,strength)
		for k in 8:
			var a=Vector2.from_angle(phase*0.1+k*TAU/8)
			draw_line(end+a*9,end+a*(12+strength*21),Color(0.75,0.9,1,strength),2)

func paint(o):
	var c=Color(COLORS[o.i]) if o.i>=0 else Color("ff5268")
	var p=o.p
	var f=o.age/o.life
	var d=p.direction_to(o.q)
	match o.k:
		"pool":
			var fade=smoothstep(0,0.16,o.age)*smoothstep(0,0.34,o.life-o.age)
			sheet("whirlpool",p,o.age,Vector2(3.34,3.45),0,fade)
			for j in 40:
				var progress=fposmod(o.age*1.1+j*0.618,1)
				var a=j*2.4-o.age*1.6-progress*0.65
				var r=(172+sin(j*48.8)*16)*(1-progress*0.28)
				var wave=p+Vector2(cos(a),sin(a)*0.64)*r
				wave.y-=sin(progress*PI)*(8+15*absf(sin(j)))
				var alpha=sin(PI*progress)*fade
				dot(wave,2.5,Color(0.38,0.91,1,alpha))
				dot(wave+Vector2(0,-3),1.5,Color(WHITE,alpha))
		"holy","stars":
			var alpha=smoothstep(0,0.25,o.age)*smoothstep(0,0.34,o.life-o.age)
			if o.k=="holy":
				halo(p-Vector2(0,120),175*alpha,c)
				sheet("holy-pillar",p,0.24+o.age*0.63,Vector2(2.15,1.65),0,alpha)
				sheet("feather-burst",p-Vector2(0,167),0.18+o.age*0.55,Vector2.ONE*2.1,0,alpha*0.72)
			for j in 52:
				var k=fposmod(j*0.618+clock*0.55,1)
				var pos=p+Vector2(142*sin(j*51+k*0.2),cos(j*8)*69-k*(185 if o.k=="holy" else 95))
				var size=(3+j%6)*sin(k*PI)*alpha
				glint(pos,size,WHITE if j%3==0 else c)
				if j%5==0:halo(pos,size*3,c)
		"shot":
			var q=p.lerp(o.q,f)
			halo(q,68,c)
			match o.i:
				0,1:
					var z=(1.75 if o.i==0 else 2.78)*(0.65+o.power*0.35)
					sheet("ice-lance" if o.i==0 else "fireball",q,o.age,Vector2.ONE*z,d.angle())
					for j in 18:
						var k=fposmod(j*0.618+o.age*1.7,1)
						var pt=q-d*k*175+d.orthogonal()*sin(j*6.8+k*4)*k*34
						glint(pt,6*(1-k),c if j%2 else WHITE)
				4:
					sheet("surge",q,o.age,Vector2.ONE*1.36,d.angle())
					sheet("water-orb",q+Vector2(0,78),o.age,Vector2.ONE*1.5)
				5:sheet("ray",q,o.age,Vector2.ONE*1.34,d.angle())
				6:
					sheet("shade",q,o.age,Vector2.ONE*1.4,d.angle())
					sheet("void-orb",q+Vector2(0,93),o.age,Vector2.ONE*1.5)
				_:orb(q,12,c)
		"gem":
			var g=hero+Vector2(0,-161+5*sin(clock*6))
			halo(g,85,c)
			sheet("feather-burst",g,o.age*0.84,Vector2.ONE*1.12,0,0.8)
			draw_texture_rect(GEM,Rect2(g.round()-Vector2(23,29),Vector2(46,58)),false)

			glint(g+Vector2(-8,-7),7+4*sin(clock*8),WHITE)
		"bolt":sheet("lightning-strike",p,0.77+0.24*f,Vector2.ONE*1.37,0,1-smoothstep(0.55,1,f))
		"arc":discharge(o)
		"contact":
			sheet("zap-hit",p,0.06+0.49*f,Vector2.ONE*1.35,0,1-f*f)
			glint(p,22*(1-f),WHITE)
		"smoke":
			var q=p+o.q*Vector2(1.0-pow(1.0-f,3.0),f)+Vector2(12*sin(o.age*7.0),-13*f*f)
			sheet("smoke",q,f,Vector2.ONE*o.power,0,0.97)
		"wall":
			ground_sprite(o)
			if o.age<1.1:sheet("ground-slam",p,0.12+o.age*2.2,Vector2(1.48,0.95),0,1-smoothstep(0.55,1.1,o.age))
		"rock":
			sheet("earth-spike",p,0.23+f*3.12,Vector2.ONE*1.08,0,1-smoothstep(0.85,1,f))
			if o.lava:halo(p-Vector2(0,28),68,Color("ff6326"))
		"tail":plume(p,d,o.power+o.age,f)
		"fall":
			var q=(p+Vector2(194,-370)).lerp(p,f*f)
			sheet("comet",q,o.age,Vector2.ONE*1.8*o.power,Vector2(-194,370).angle())
		"burst":
			var a=1-smoothstep(0.58,1,f)
			var z=Vector2.ONE*o.power
			halo(p,98*(1-f),c)
			match o.i:
				0:sheet("frost-nova",p+Vector2(0,18),0.45+2.62*f,z*0.92,0,a)
				1:sheet("small-explosion",p+Vector2(0,23),0.03+1.9*f,z*1.64,0,a)
				2:sheet("zap-hit",p,0.04+0.8*f,z*1.6,0,a)
				3:sheet("ground-slam",p,0.09+2.2*f,z,0,a)
				4:sheet("splash",p+Vector2(0,18),0.16+1.95*f,z*1.75,0,a)
				5:sheet("feather-burst",p,0.1+1.82*f,z*1.38,0,a)
				6:sheet("dark-explosion",p+Vector2(0,58),0.52+1.65*f,z*1.1,0,a)
				7:sheet("mana-burst",p+Vector2(0,30),0.21+1.48*f,z*1.3,0,a)
		"lava","embers","fog":
			var r=114 if o.k=="lava" else (55 if o.k=="embers" else 118)
			if o.k=="lava":halo(p,r,c)
			for j in 17:
				var q=p+Vector2(r*0.85*sin(j*7),cos(j*17)*r*0.45-fposmod(clock*69+j*11,39))
				if o.k=="fog":orb(q,29,Color(WHITE,0.16))
				else:
					var size=(1-f)*clampf(o.age*8,0,1)
					var phase=fposmod(o.age*2.6+j*0.382,1)
					var base=p+Vector2(r*0.74*sin(j*83),r*0.25*cos(j*25))
					if j%2==0:
						for k in 5:
							var pos=base+Vector2(sin(k*0.75+j+o.age*12)*k,-k*(4+3*sin(o.age*11+j)))*size
							dot(pos,ceilf((7-k)*size),Color("f24419") if k>=2 else Color("ffb935"))
					dot(base+Vector2(sin(j+o.age*7)*9,-phase*44),2,Color(c,size*(1-phase)))
const CUSTOM=["72ffdc","da97ff","61dbff","91f3cd","c6a0ff","ff90bd"]
func tone(i):
	if i<0:return DIM
	if i>=25:return Color(CUSTOM[i-25])
	return Color(COLORS[2 if i==16 else (i-17)%8 if i>=17 else i%8])
func _draw():
	tint=tone(skill)
	for o in effects:paint(o)
	if holding>=0:
		var d=staff().direction_to(aim-Vector2(0,18))
		if holding==9:plume(staff(),d,elapsed)
		if holding==8 or holding==14:cast_art(d)
func cast_art(_d):pass
