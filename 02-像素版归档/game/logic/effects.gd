extends Node2D

func star(p:Vector2, r:float, c:Color):
	draw_rect(Rect2(p-Vector2(1,r),Vector2(2,r*2)),c)
	draw_rect(Rect2(p-Vector2(r,1),Vector2(r*2,2)),c)

func _draw():
	var scene=get_parent()
	var t:float=scene.time
	if scene.hover>=0:
		var at:Vector2=scene.target_for(scene.hover)-Vector2(0,0 if scene.inside else (18 if scene.hover<3 else 68))
		draw_arc(at,28+2*sin(t*6),0,TAU,36,Color("fffaad"),3,true)
	if not scene.route.is_empty():
		draw_arc(scene.route.back(),11+2*sin(7*t),0,TAU,32,Color("afffff"),3,true)
	if scene.marker_until>t:
		var k:float=(scene.marker_until-t)/0.4
		draw_arc(scene.marker,32-23*k,0,TAU,32,Color(scene.marker_color,k),3,true)
	if scene.inside:
		for i in 3:
			var exit_pos=Vector2(640,642+i*7+sin(t*3)*4)
			draw_polyline(PackedVector2Array([exit_pos+Vector2(-12,0),exit_pos+Vector2(0,6),exit_pos+Vector2(12,0)]),Color("fff6b2"),3)
		return
	var cam:Vector2=scene.cam.position
	for i in 106:
		var y=cam.y+fposmod(i*79.+t*26.-cam.y,940)-470
		var p=Vector2(scene.Ground.river(y)+sin(i*55.1)*98,y)
		if absf(y-530)<82 or absf(y-1440)<82: continue
		var f=maxf(0.,sin(t*3.2+i*1.73))
		if f>.24:
			draw_line(p-Vector2(6,0),p+Vector2(7,0),Color(.73,1,1,f*.73),2)
			if i%2==0: star(p,7*f,Color(.85,1,1,f))
	# Water pours from the axle and fans out at the foot of the mill.
	for j in 12:
		var stream:=PackedVector2Array()
		for n in 13:
			var a:=n/12.
			var x:=888.-41.*sqrt(a)+(j-5.5)*(1.26+a*.83)
			stream.append(Vector2(x+1.5*sin(a*10.-t*8.+j),289.+a*87.))
		draw_polyline(stream,Color("c6ffffc9" if j%4==0 else "55d3debb"),2.4,true)
	for i in 24:
		var u=fposmod(t*1.48+i*.171,1.)
		var p=Vector2(888-41*sqrt(u)+sin(i*41)*9,289+u*87)
		draw_line(p,p+Vector2(-3,8),Color(.92,1,1,.92),2)
		draw_arc(Vector2(847,376)+Vector2(sin(i)*11,cos(i)*6),u*23,0,TAU,16,Color(.91,1,1,.84*(1-u)),2.6)
	for i in 9:
		var u=fposmod(t*.29+i/9.,1.)
		var p=Vector2(1208+u*40+sin(i+t)*6,103-u*96)
		draw_circle(p,6+u*16,Color(1,.96,.86,.36*(1-u)))
	for i in 34:
		var p=cam+Vector2(fposmod(i*311+t*23-cam.x,1580)-790,fposmod(i*117+t*33-cam.y,920)-460)
		p.x+=sin(i+t*2)*14
		if i%3==0: draw_line(p,p+Vector2(4,sin(i+t)*3),Color(1,.76,.72,.85),3)
		else: draw_circle(p,1.8,Color(1,1,.6,.6+.4*sin(t*2+i)))
	for i in (0 if scene.weather.rain>.24 else 5):
		var p:Vector2=[Vector2(447,368),Vector2(1100,653),Vector2(1352,392),Vector2(1460,73),Vector2(127,595)][i]
		p+=Vector2(46*sin(t*1.1+i*3),21*cos(t*1.76+i)+7*sin(t*4))
		var wing:=Vector2(2.+absf(sin(t*14+i))*5,-5)
		for dir in [-1,1]:
			draw_line(p,p+wing*Vector2(dir,1),Color("62333c"),6)
			draw_line(p,p+wing*Vector2(dir,1),Color("ffe682" if i%2==0 else "abf9ff"),4)
	for i in 3:
		if scene.taken[i]: continue
		var p:Vector2=scene.PAGES[i]+Vector2(0,-18+sin(t*3+i)*4)
		draw_circle(p,23.0,Color("48ffcb36"))
		draw_circle(p,18.0,Color("70ffd536"))
		draw_rect(Rect2(p-Vector2(14,10),Vector2(28,20)),Color("683527"))
		draw_rect(Rect2(p-Vector2(12,8),Vector2(24,16)),Color("fff1ba"))
		draw_polyline(PackedVector2Array([p+Vector2(-12,-8),p+Vector2(0,2),p+Vector2(12,-8)]),Color("bb7639"),2)
		draw_circle(p+Vector2(0,2),3,Color("cc412c"))
		star(p+Vector2(15,-12),6,Color.WHITE)
	if not scene.taken.has(false):
		var p:Vector2=scene.MILL+Vector2(0,-85+sin(t*3)*5)
		draw_circle(p,15,Color("573221"))
		draw_circle(p,12,Color("ffcf5c"))
		star(p,9,Color.WHITE)
	if scene.delivered:
		for i in 8:
			var a=t*1.2+i*PI/4
			star(scene.hero.position+Vector2(cos(a)*37,sin(a)*14-20),3,Color("ffef83"))
