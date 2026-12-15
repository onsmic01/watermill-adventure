extends SceneTree
# Native game sprite importer. Sample the supplied JPEG into the 48x64 character grid.
func _init():
	var ref:=Image.load_from_file(ProjectSettings.globalize_path("res://../references/turnaround.jpg"))
	assert(ref.get_size()==Vector2i(2720,1530))
	var atlas:=Image.create(48*8,64*2,false,Image.FORMAT_RGBA8)
	var stacks:=Image.create(48*8,64*2*8,false,Image.FORMAT_RGBA8)
	for sex in 2:
		for d in 8:
			var c:float=[[235,565,878,1197,1519,1842,2168,2481],[232,562,879,1199,1518,1840,2165,2477]][sex][d]
			var y0:=174 if sex==0 else 902
			var h:=206. if sex==0 else 216.
			for y in 64:
				for x in 48:
					var sum:=Vector3.ZERO
					var count:=0
					var emphasis:=0
					for j in 4:
						for i in 4:
							var px:=floori(c+(x-24.+(i+.5)/4.)*h/64.)
							var py:=floori(y0+(y+(j+.5)/4.)*h/64.)
							var a:=ref.get_pixel(px,py)
							if a.b8>a.r8+3 and a.g8>=a.r8-3 and a.r8>123: continue
							if a.g8>a.r8+4 and a.r8>130: continue
							if a.r8<200 and a.r8>120 and a.b8>a.r8+15: continue
							if a.r8>=153 and a.b8>=a.r8-1 and a.g8>=a.r8-4 and a.b8>=a.g8+1: continue
							var bias:=7 if i in [1,2] and j in [1,2] else 1
							emphasis+=bias
							sum+=Vector3(a.r,a.g,a.b)*bias
							count+=1
					if count<9: continue
					var rgb:=sum/float(emphasis)
					var col:=Color(rgb.x,rgb.y,rgb.z)
					var pt:=Vector2i(d*48+x,sex*64+y)
					atlas.set_pixelv(pt,col)
					# Resolve isolated JPEG pinholes and pale grid pixels outside the silhouette.
			var cell:=atlas.get_region(Rect2i(d*48,sex*64,48,64))
			for y in 64:
				for x in 48:
					var pt:=Vector2i(d*48+x,sex*64+y)
					var col:=cell.get_pixel(x,y)
					var near:=0
					var sample:=Color(0,0,0,0)
					for vec in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
						var test:Vector2i=Vector2i(x,y)+vec
						if not Rect2i(0,0,48,64).has_point(test): continue
						var a:=cell.get_pixelv(test)
						if a.a>0.:
							near+=1
							sample+=a
					if col.a==0. and near==4: col=sample/4.
					elif col.a>0. and near>0:
						# Recover local contour contrast lost when sampling a compressed reference sheet.
						var mean:=sample/float(near)
						var gain:=.46 if near==4 else .52
						col=(col+(col-mean)*gain).clamp()
						if near<=3 and col.get_luminance()<.7: col=col.darkened(.16)
					if near==0 or near<4 and col.g>.73 and col.r-col.g<.055 and (y>36 or sex==1): col=Color.TRANSPARENT
					if col.a==0.: col=Color(0,0,0,0)
					atlas.set_pixelv(pt,col)
					if col.a==0.: continue
					var layer:=classify(sex,d,x,y,col)
					stacks.set_pixelv(pt+Vector2i(0,layer*128),col)
	assert(atlas.save_png("res://assets/people/turnaround.png")==OK)
	assert(stacks.save_png("res://assets/people/parts.png")==OK)
	var test:=atlas.duplicate()
	test.resize(1536,512,Image.INTERPOLATE_NEAREST)
	var board:=Image.create(1536,512,false,Image.FORMAT_RGBA8)
	board.fill(Color("557381"))
	board.blend_rect(test,Rect2i(0,0,1536,512),Vector2i.ZERO)
	board.save_png("res://../qa/v0.5.0/sampling.png")
	quit()
func classify(sex:int,d:int,x:int,y:int,col:Color)->int:
	# Part coordinates are expressed in the facing-right grid even for west source frames.
	if d>4:
		x=47-x
		d=8-d
	var female:=sex==0
	var face:bool=false
	if d==0:
		face=y>=13 and x>=14 and x<34 and (y>19 or abs(x-26)<(y-12)*.95)
		if not female: face=y>=14 and x>=13 and x<35 and (y>18 or abs(x-27)<(y-13)*1.3)
	elif d==1:
		face=x>=17 and x<=37 and y>=13 and (y>=19 or abs(x-31)<(y-12)*.92)
		if x in range(12,17) and y in range(20,25): face=true
	elif d==2:
		face=y>=12 and x>=29-(y-12)*.55
		if y>=19 and y<25 and x>17: face=true
	elif d==3:
		face=x>31 and y>18
	if y<30: return 2 if face else 1
	if y>=50 or (not female and y>=46 and x>=16 and x<32):
		return 6 if x<[24,23,27,24,24][d] else 7
	if female:
		if d==4 and y<=45-abs(x-24)*.52: return 1
		if d==3 and y<=44-abs(x-18)*.71: return 1
		if d==2 and x<20 and y<=44: return 0
		if d==1 and x<maxi(13,19-(y-30)) and y<=42: return 0
		if d==0 and (x<maxi(13,19-(y-30)) or x>=mini(35,29+(y-30))) and y<=41: return 0
	if y<35 and x>17 and x<31 and col.g8<col.r8-34 and col.r8>177: return 2
	if y>=36:
		if d==2:
			if x<26: return 4
		else:
			var left:int=[17,17,0,17,17][d]
			var right:int=[31,30,0,31,31][d]
			if x<left: return 4
			if x>=right: return 5
	return 3
