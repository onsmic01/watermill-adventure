extends RefCounted
# 低倍率时用静态地形图，路网、建筑和地名保留矢量定位。
var terrain:Texture2D

func build(path):
	var wild=path.wild
	var size:=Vector2i((wild.bounds.size/28.).ceil())
	var chart:=Image.create(size.x,size.y,false,Image.FORMAT_RGB8)
	var texture:=FastNoiseLite.new()
	texture.seed=6327
	texture.frequency=.00043
	# 柳堤长塘和西口河湾按旧驿道的横截面定位。
	var profiles:=PackedVector2Array()
	for x in size.x:
		profiles.append(path.sample(wild.bounds.position.x+(x+.5)*wild.bounds.size.x/size.x))
	for y in size.y:
		for x in size.x:
			var p:Vector2=wild.bounds.position+(Vector2(x,y)+Vector2(.5,.5))*wild.bounds.size/Vector2(size)
			var h:float=wild.woodland(texture,p)
			var green:=Color("86ad69").lerp(Color("c7ae64"),1.-smoothstep(-1500.,1000.,p.x))
			green=green.lerp(Color("b3d3cd"),1.-smoothstep(-5700.,-4000.,p.y+h*470.))
			green=green.lerp(Color("d7bd65"),smoothstep(-550.,1180.,p.y)*(1.-smoothstep(11900.,16300.,p.x)))
			green=green.lerp(Color("6fa984"),smoothstep(11900.,16500.,p.x))
			green=green.lerp(Color("275c53"),smoothstep(-.06,.48,h)*.63)
			var water:float=wild.shore(p)
			var profile:=profiles[x]
			var west:float=path.finish.x-p.x
			if west>=0. and west<390.:
				water=minf(water,absf(p.y-profile.x-212.)+maxf(west-40.,0.)*.31-116.+70.)
			if profile.y>12320. and profile.y<14280.:
				var pond:=smoothstep(12320.,12700.,profile.y)*(1.-smoothstep(13900.,14280.,profile.y))
				water=minf(water,absf(p.y-profile.x-276.-27.*sin(p.x*.012))-pond*135.+81.)
			if water<70.: green=Color("338a99").lerp(Color("8ad3bc"),smoothstep(-350.,25.,water))
			elif water<115.: green=Color("d9cc88")
			chart.set_pixel(x,y,green)
	chart.generate_mipmaps()
	terrain=ImageTexture.create_from_image(chart)

func draw(c:Control,atlas,t):
	var wild=t.path.wild
	if terrain==null: build(t.path)
	var z:float=atlas.scale_map
	var origin:Vector2=atlas.project(t.road.position)
	var frame:=Rect2(origin+wild.bounds.position*z,wild.bounds.size*z)
	c.draw_texture_rect(terrain,frame,false)
	var creek:=PackedVector2Array()
	var head:=PackedVector2Array()
	for y in range(ceili(wild.bounds.position.y),floori(wild.bounds.end.y),24):
		creek.append(origin+Vector2(t.path.stream-sin(y*.019)*19.-sin(y*.007)*36.,y)*z)
		if y>=-3380 and y<=wild.valley.position.y+24:
			head.append(origin+Vector2(wild.channel(y).x,y)*z)
	for line in [creek,head]:
		c.draw_polyline(line,Color("82cbb8"),244*z,true)
		c.draw_polyline(line,Color("418e9a"),185*z,true)
	for line in wild.routes:
		var points:=PackedVector2Array()
		for p in line: points.append(origin+p*z)
		c.draw_polyline(points,Color("775c35aa"),maxf(2.,86*z),true)
		c.draw_polyline(points,Color("f4d594"),maxf(1.,52*z),true)

func landmarks(c:Control,atlas,t):
	var wild=t.path.wild
	var z:float=atlas.scale_map
	for home in wild.homes:
		var point:Vector2=atlas.project(t.road.position+home[1])
		if not atlas.MAP.grow(120.).has_point(point): continue
		var w:=maxf(5.,home[2]*z)
		var id:int=home[0]
		var src:=Rect2(id%3*512,id%6/3*512,512,512)
		c.draw_texture_rect_region(t.road.country.SHEETS[id/6],Rect2(point-Vector2(w*.5,w),Vector2.ONE*w),src)
	for i in wild.PLACES.size():
		var place=wild.PLACES[i]
		var point:Vector2=atlas.project(t.road.position+place[1])
		if not atlas.MAP.grow(180.).has_point(point): continue
		var w:=maxf(13.,place[3]*z)
		var src:=Rect2(place[2]%3*512,place[2]%6/3*512,512,512)
		c.draw_texture_rect_region(t.road.country.SHEETS[place[2]/6],Rect2(point-Vector2(w*.5,w),Vector2.ONE*w),src)
		if z>.083 or (z>.043 and i in [0,1,2,5,6,8,9,11,12,13,16]) or (z<=.043 and i in [0,2,5,9,12]):
			var label_y:float=-w-16. if i==12 else 19.
			if z<=.043:
				if i in [0,2]: label_y=atlas.project(t.road.position+wild.bounds.position).y-point.y-21.
				if i in [5,9]: label_y=atlas.project(t.road.position+wild.bounds.end).y-point.y+21.
			atlas.caption(c,point+Vector2(0,label_y),place[0])
