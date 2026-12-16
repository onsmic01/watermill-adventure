extends Node2D
# World-space rain, gentle concentric ripples and drifting leaves.
var ripples_only:=false
var time:=0.
var night:=0.
var rain:=0.
var seeds:=PackedVector3Array()

func _ready():
	var rng:=RandomNumberGenerator.new()
	rng.seed=1672941
	for i in 17000:
		seeds.append(Vector3(rng.randf(),rng.randf(),rng.randf()))

func _draw():
	var light:=Color("def0f3").lerp(Color("91b4d4"),night)
	for i in 36+int(516*rain):
		var s:=seeds[i]
		var life:=fposmod(s.z+time*1.2,1.)
		var p:=Vector2(40.+s.x*8280.,1566.+s.y*190.).floor()
		if p.x>600 and p.x<1060: continue # 石桥
		if p.x>5650 and p.x<6030: continue
		if p.y<1640 and ((p.x>6500 and p.x<6870) or (p.x>7850 and p.x<8280)): continue
		if p.x>2000 and p.x<2410 and p.y<1631: continue
		if p.x>4480 and p.x<4920 and p.y<1620: continue
		if p.y>1659 and (absf(p.x-1672)<285 or absf(p.x-3344)<170): continue
		if p.x>3092 and p.x<3192 and p.y<1628: continue
		var rx:=roundf(1.+life*(8.+s.x*10.))
		var ry:=roundf(rx*.24)
		var c:=light
		c.a=(.53-.48*life)*(.52+.48*rain)
		for sign_y in [-1,1]:
			draw_rect(Rect2(p+Vector2(-floorf(rx*.52),sign_y*ry),Vector2(rx,1)),c)
			for sign_x in [-1,1]:
				draw_rect(Rect2(p+Vector2(sign_x*floorf(rx*.76),sign_y*floorf(ry*.6)),Vector2(2,1)),c)
	if ripples_only and rain>.001: return
	if rain>.001:
		for i in int(16950*rain):
			var s:=seeds[i]
			var velocity:=392.+s.z*425.
			var p:=Vector2(fposmod(s.x*8360.-time*velocity*.15,8360.),fposmod(s.y*2823.+time*velocity,2823.)-16.).floor()
			var c:=light
			c.a=(.14+.35*s.z)*rain
			draw_line(p,p+Vector2(-1.-roundf(s.z),5.+roundf(10.*s.z)),c,1. if s.z<.89 else 2.)
		for i in int(282*rain):
			var s:=seeds[i+120]
			var f:=fposmod(s.z+time*3.6,1.)
			var p:=Vector2(355.+s.x*1000.+(i%5)*1672.,1797.+s.y*80.).floor()
			var c:=light
			c.a=.67*(1.-f)*rain
			draw_rect(Rect2(p,Vector2(1.+floorf(f*8.),1)),c)
			if f<.35: draw_rect(Rect2(p+Vector2(-1,-2),Vector2(1,2)),c)
	else:
		for i in 9:
			var s:=seeds[i+180]
			var f:=fposmod(time*.082+s.z,1.)
			var p:=Vector2((120. if i%2 else 1340.)+1672.+s.x*134.+f*81.+sin(13.*f)*14.,1127.+f*410.)
			var c:=Color("a5b267").lerp(Color("526075"),night)
			c.a=sin(f*PI)*.84
			draw_rect(Rect2(p.floor(),Vector2(3,2)),c)
