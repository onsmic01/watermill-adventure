extends "res://magic/master.gd"
const COLORS=["79e5ff","ff9857","baa3ff","ebba82","62baff","ffe393","dc87ff","ff96bc"]
const ELEMENT_SCALE=[1.2,1.2,1.0,1.0,1.0,1.0,1.0,1.0]
const GOLD=Color("eac18a")
const INK=Color("0d1425")
const DIM=Color("96a8c0")
const WHITE=Color("eef6ff")
const HOME=Vector2(730,448)
const SPEEDS=[0.25,0.5,1.0,1.5,2.0]
const SIZES=[0.6,0.8,1.0,1.2,1.4]
const GARDEN=preload("res://magic/garden.png")
var font=SystemFont.new()
var glow=GradientTexture2D.new()
func halo(p,r,c):
	if r>0.5:draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(c,0.56))
func mage():
	var origin=hero

	draw_set_transform(origin,0,Vector2(1,0.25))
	draw_circle(Vector2.ZERO,47,Color("080e23"))
	draw_set_transform(Vector2.ZERO)
	var grid=[
	"       gggg       ",
	"      gpwwpg      ",
	"     gpppppgg     ",
	"    gpppbppppg    ",
	"    gppbbkkkpg    ",
	"   gppbbkkkkkpg   ",
	"   gppbkkckkckg   ",
	"   gppbkkckkckg   ",
	"    gppbkkkkkg    ",
	"    bbggggggg     ",
	"   bppppgcgbbb   g",
	"   bpwppggbppgggss",
	"  bppppggbbbpgggg ",
	"  bpppggbkkbb     ",
	" bpppggbbgggg     ",
	" bppggbbppbbbg    ",
	"bppggbbpppbbbg    ",
	"bpggbbpppbbkbbg   ",
	"ggbbggggggggggg   ",
	"   kkkk   kkkk    "]
	var pal={"g":GOLD,"w":Color("dcd1ff"),"p":Color("8865d5"),"b":Color("453b83"),"k":Color("151534"),"c":Color("9afffd"),"s":Color("ffe4be")}
	var lift=round(sin(clock*4))*2
	for y in grid.size():
		for x in grid[y].length():
			var k=grid[y][x]
			if pal.has(k):draw_rect(Rect2(origin+Vector2((x-8)*5,(y-20)*5+lift),Vector2(5,5)),pal[k])
	draw_line(hero+Vector2(40,-12),staff(),Color("ac744a"),6)
	halo(staff(),40,tint)
	for i in range(-5,6):
		var dx=3*(6-abs(i))
		draw_rect(Rect2(staff().x-dx,staff().y+i*4,dx*2,4),tint if i<2 else tint.darkened(0.3))
	draw_rect(Rect2(333,354,6,13),WHITE)
func label(s,x,y,n,c=WHITE,width=-1):
	overlay.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,n,c)
func panel(rect,c,edge):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.border_color=edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	overlay.draw_style_box(style,rect)
func glyph(i,p,c):
	var symbols=[
	["    x    "," x  x  x ","  x x x  ","   xxx   ","xxxxxxxxx","   xxx   ","  x x x  "," x  x  x ","    x    "],
	["     x   ","    xx   ","  x xxx  ","  xxxxx  "," xxxxxxx "," xxxwxxx "," xxwwwxx ","  xwwwx  ","   xxx   "],
	["     xxx ","    xxx  ","   xxx   ","  xxx    "," xxxxxxx ","    xxx  ","   xxx   ","  xxx    "," xx      "],
	["    x    ","   xxx   ","   xwx  x"," x xwx xx"," x xwxxx ","xxxxwxxx "," xxxwxx  "," xxxxxx  ","xxxxxxxxx"],
	["    x    ","    x    ","   xxx   ","   xxx   ","  xxxxx  "," xxxxxxx "," xwxxxxx ","  xwwxx  ","   xxx   "],
	["    x    "," x  x  x ","   xxx   ","  xxwxx  ","xxxwwwxxx","  xxwxx  ","   xxx   "," x  x  x ","    x    "],
	["  xxxxx  "," xx   xx ","xx xxx xx","x x   x x","x x x x x","x x   x x","xx xxx xx"," xx   xx ","  xxxxx  "],
	["      x x","    x  x "," x    x  "," x   x  x","xxx x  x "," xxxxx   ","  xxx  x ","   x     ","   x     "]]
	for y in 9:
		for x in 9:
			var k=symbols[i][y][x]
			if k!=" ":overlay.draw_rect(Rect2(p+Vector2(x-4,y-4)*5,Vector2(5,5)),WHITE if k=="w" else c)
func dot(p,r,c):
	draw_rect(Rect2(p.round()-Vector2.ONE*r,Vector2.ONE*r*2),c)
func orb(p,r,c):
	for j in range(-6,7):
		var half=round(sqrt(40-j*j))*r/6
		draw_rect(Rect2(p.x-half,p.y+j*r/6,half*2,r/6+1),c)
func glint(p,r,c):
	for j in range(-7,8):
		var d=r*(1-abs(j)/8.0)**3
		draw_rect(Rect2(p.x-d,p.y+j*r/7,2*d,r/7+1),c)
var tint=WHITE
var overlay=Node2D.new()
var meta={}
var sheets={}
var show_numbers=true
var paused=false
var speed=1
var help=false
var hover=Vector2.ZERO
var next_demo=0
var focus=false
var preview=false

var verify_pack=false
var catalog=false
var reel=false
var frame=0
var accumulator=0.0
const RATES=[0.25,1.0,1.5]
func _ready():
	glow.width=128
	glow.height=128
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1,0.5)
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	glow.gradient.add_point(0.45,Color(1,1,1,0.31))
	font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
	font.font_weight=600
	meta=JSON.parse_string(FileAccess.get_file_as_string("res://magic/spells.json"))
	for k in meta:sheets[k]=load("res://magic/fx/"+k+".png")
	add_child(overlay)
	overlay.draw.connect(ui)
	reset()
	verify_pack="--verify-pack" in OS.get_cmdline_user_args()
	focus="--focus" in OS.get_cmdline_user_args()

	catalog="--show" in OS.get_cmdline_user_args()
	reel=catalog or verify_pack or focus or "--reel" in OS.get_cmdline_user_args()
	tour="--tour" in OS.get_cmdline_user_args()
	study="--study" in OS.get_cmdline_user_args()
	reel=reel or tour or study
	load_book()
	for i in NAMES.size():
		var path="res://magic/fx/icon%d.png"%i
		if ResourceLoader.exists(path):icons[i]=load(path)
	print("ARENA_READY ",sheets.size())
func select(i):
	preview=false
	stop(false)
	script_id=-1
	skill=i
func demo(i):
	preview=false
	mode=1
	reset()
	paused=false
	help=false
	script_id=i
	stage=0
	skill=PAIRS[i][0]
func showcase(i):
	mode=1
	reset()
	skill=i
	paused=false
	help=false
	preview=true
	aim=Vector2(876,385)
	cast(i)
func tick(dt,move):
	if preview and audition and holding>=0 and elapsed>=2.05:stop()
	if preview and clock>=(3.4 if audition else 1.95):preview=false
	if script_id>=0:
		aim=CENTER
		var next=PAIRS[script_id][1]
		if stage==0:
			cast(skill)
			stage=1
		if stage==1 and clock>0.85 and skill!=8:
			skill=next
			cast(next)
			stage=2
		elif stage==1 and skill==8 and clock>2.05:
			stop()
			stage=3
		elif stage==3 and clock>2.58:
			skill=next
			cast(next)
			stage=2
		if stage==2 and holding==8 and elapsed>0.9:stop()
		if stage==2 and holding in [9,14] and elapsed>1.65:stop()
		if clock>5:script_id=-1
	advance(dt,move)
const CLIPS=[72,72,72,72,72,96,72,72,96,72,72,72,72,72,72,108,72]
func record_step():
	if study:study_step();return
	if tour:tour_step();return
	if catalog:
		var scene=0
		var local=frame
		while local>=CLIPS[scene]:
			local-=CLIPS[scene]
			scene+=1
		if local==0:
			mode=0 if scene<8 else 1
			reset()
			show_numbers=false
			infinite=true
			rapid=true
			skill=scene
			if skill==9:hero.x=332
			if skill==8:aim=Vector2(925,398)
			if skill==16:aim=Vector2(884,380)
			if skill==14:aim=Vector2(593,380)
		if local==(0 if scene in [5,8,15] else 6):cast(scene)
		if (scene<8 and scene!=5 or scene==10) and local==39:cast(scene)
		if scene==8 and local==49:stop()
		if scene in [9,14] and local==57:stop()
		for j in 3:tick(1.0/72,Vector2.ZERO)
		return
	if focus or verify_pack:
		var scene=frame/144
		var local=frame%144
		if local==0:
			mode=1
			reset()
			infinite=true
			rapid=true
			show_numbers=false
			skill=[9,9,8,14,16][scene]
			if scene<2:
				if scene==1:hero.x=330
				aim=Vector2(688,380)
			if scene==2:aim=Vector2(925,398)
			if scene==4:aim=Vector2(884,380)
			if scene!=4:cast(skill)
		if scene<2 and local==110:stop()
		if scene==2 and local==74:stop()
		if scene==3 and local==111:stop()
		if scene==4 and local==24:cast(16)
		for j in 2:tick(1.0/72,Vector2.ZERO)
		return
	var idx=frame/96 if frame<768 else 8+(frame-768)/120
	var f=frame%96 if frame<768 else (frame-768)%120
	if f==0:
		reset()
		infinite=true
		if idx>=8:demo(idx-8)
		else:
			skill=8+idx
			if idx==5:aim=Vector2(608,441)
			if idx==1:hero.x=332
			if idx==6:hp=28
			cast(skill)
	if idx==0 and f==50:stop()
	if idx in [1,6] and f==65:stop()
	for j in 3:tick(1.0/72,Vector2.ZERO)
func _process(dt):
	hover=get_local_mouse_position()
	if reel:
		hover=Vector2.ZERO
		record_step()
	elif !paused and !help and !book:
		var move=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
		if preview:move=Vector2.ZERO
		if holding>=0 and !preview and script_id<0 and hover.y>=74 and hover.y<527:aim=bound(hover)
		accumulator+=minf(dt,0.1)*RATES[speed]
		while accumulator>=1.0/72:
			tick(1.0/72,move)
			accumulator-=1.0/72
	queue_redraw()
	overlay.queue_redraw()
	if verify_pack:
		frame+=1
		if frame%144==0:print("PACK_SCENE ",skill)
		if frame==720:
			set_process(false)
			print("PACK_OK 720")
			get_tree().quit()
	elif reel:
		await RenderingServer.frame_post_draw
		var im=get_viewport().get_texture().get_image()
		var path=ProjectSettings.globalize_path("res://magic/..") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
		var folder="after61" if study else "reel6" if tour else "show" if catalog else "focus" if focus else "captures"
		var file=path.path_join(folder).path_join("f%04d.jpg"%frame)
		if im.save_jpg(file,0.96)!=OK:
			push_error("Frame export failed")
			get_tree().quit(1)
		frame+=1
		if frame==((336 if study else 1512 if tour else 1308 if catalog else 720 if focus else 1608)):
			set_process(false)
			print("REEL_OK ",frame)
			get_tree().quit()
func button(i):
	if i==0:return Rect2(678,17,130,40)
	if i==1:return Rect2(816,17,87,40)
	if i in [12,13]:return Rect2(-200,-200,0,0)
	if i==2:return Rect2(911,17,222,40)
	if i==3:return Rect2(1141,17,112,40)

	return Rect2(32+(i-4)*155,733,143,42)
func card(i):return Rect2(32+i*153,598,143,116)
func action(i):
	match i:
		0:open_book()
		1:perform()
		2:stop(false);help=!help
		3:preview=false;reset();paused=false
		4:preview=false;mode=(mode+1)%3;reset();paused=false
		5:infinite=!infinite
		6:rapid=!rapid
		7:speed=(speed+1)%3
		8:paused=!paused
		9:
			paused=true
			for j in 3:tick(1.0/72,Vector2.ZERO)
		10:show_numbers=!show_numbers
		11:demo(next_demo);next_demo=(next_demo+1)%7
func _input(e):
	if reel:return
	if book:
		if e is InputEventKey and e.pressed and !e.echo:
			if e.keycode in [KEY_TAB,KEY_ESCAPE]:book=false
			if e.keycode>=KEY_1 and e.keycode<=KEY_8:equip(e.keycode-KEY_1)
			if e.keycode==KEY_F and pick>=0 and marks[pick]!=3:
				book=false
				select(pick)
				perform()
		if e is InputEventMouseButton and e.pressed and e.button_index==1:library_click(e.position)
		return
	if e is InputEventMouseButton and e.button_index==1 and !e.pressed:
		if script_id<0 and !help and !preview:
			if holding==8 and e.position.y>=74 and e.position.y<528:aim=bound(e.position)
			stop()
		return
	if e is InputEventKey and e.pressed and !e.echo:
		if e.keycode==KEY_H or e.keycode==KEY_ESCAPE:
			stop(false)
			help=false if e.keycode==KEY_ESCAPE else !help
			return
		if help:return
		if e.keycode>=KEY_1 and e.keycode<=KEY_8 and belt[e.keycode-KEY_1]>=0:select(belt[e.keycode-KEY_1])
		match e.keycode:
			KEY_TAB:open_book()
			KEY_F:perform()
			KEY_SPACE:action(8)
			KEY_PERIOD:action(9)
			KEY_R:action(3)
			KEY_F11:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e is InputEventMouseButton and e.button_index==1 and e.pressed:
		var p=e.position
		if help:
			for i in 7:
				if Rect2(218,164+i*72,844,62).has_point(p):demo(i);return
			help=false
			return
		for i in 12:
			if button(i).has_point(p):action(i);return
		for i in 8:
			if card(i).has_point(p):
				if belt[i]>=0:select(belt[i])
				else:open_book()
				return
		if skill<0:return
		if p.y>=74 and p.y<528 and !paused:
			if preview:reset()
			preview=false
			script_id=-1
			aim=bound(p)
			cast(skill)
func sheet(key,p,time,z,angle=0.0,alpha=1.0):
	var m=meta[key]
	var n=int(time*m.fps)%int(m.frames)
	var w=Vector2(m.frameSize[0],m.frameSize[1])
	var col=int(m.columns)
	draw_set_transform(p,angle,z)
	draw_texture_rect_region(sheets[key],Rect2(-Vector2(m.pivot[0],m.pivot[1]),w),Rect2(Vector2(n%col,n/col)*w,w),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
func arc_line(a,b,c,amp):
	var pts=PackedVector2Array()
	for j in 19:
		pts.append(a.lerp(b,j/18.0)+Vector2(sin(j*17+floor(clock*17)),cos(j*33))*amp*sin(PI*j/18))
	for width in [16,7,3]:draw_polyline(pts,WHITE if width==3 else Color(c,0.28 if width==16 else 0.9),width)
const CLIFF=preload("res://magic/fx/cliff.png")
const MAGMA=preload("res://magic/fx/magma-wall.png")

const GEM=preload("res://magic/fx/sunstone.png")
const ROUND=preload("res://magic/fx/round0.png")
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
	draw_texture_rect_region(ROUND,Rect2(Vector2(left-4,-50),sz),Rect2(tile+Vector2(left,0),sz),Color(1,1,1,a))
	draw_set_transform(Vector2.ZERO)
	for j in 8:
		var k=fposmod(j*0.618+time*1.63,1)
		if k<cut:continue
		var q=source+d*392*reach*k+d.orthogonal()*(6+25*k)*sin(j*3.4+time*6)
		glint(q,3+j%4,Color(1,1,0.88,0.8*a*reach*sin(PI*k)))
func ground_sprite(o):
	var tex=MAGMA if o.lava else CLIFF
	var open=smoothstep(0,0.24,o.age)*smoothstep(0,0.29,o.life-o.age)
	var sz=tex.get_size()
	var z=3
	var p=o.p.round()
	var cut=roundi(sz.y*open)
	var w=sz.x*z
	draw_set_transform(p,0,Vector2(1,0.17))
	draw_circle(Vector2.ZERO,w*0.52*open,Color("120e23bf"))
	draw_set_transform(Vector2.ZERO)
	if cut>0:
		draw_texture_rect_region(tex,Rect2(p+Vector2(-w/2,10-cut*z),Vector2(w,cut*z)),Rect2(0,0,sz.x,cut))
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
					var z=(1.63 if o.i==0 else 1.98)*(0.65+o.power*0.35)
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
				1:sheet("small-explosion",p+Vector2(0,23),0.03+1.9*f,z*1.13,0,a)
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
func _draw():
	tint=tone(skill)
	draw_texture_rect(GARDEN,Rect2(0,74,1280,500),false)
	for j in 48:
		dot(Vector2(fposmod(clock*9+j*71,1280),300+sin(clock+j*31)*130),1.6,Color(GOLD,0.55))
	var under=["pool","holy","stars","embers","lava","smoke"]
	for o in effects:
		if o.k in under:paint(o)
	for e in enemies:
		if e.dead>0:continue
		var q=e.p-Vector2(0,18+3*sin(clock*4+e.id))

		orb(q,23,Color("231c45"))
		orb(q-Vector2(0,3),20,WHITE if e.flash>0 else Color("82edff") if has(e,"冻结") else Color("9a63c4") if e.id%2==0 else Color("df736a"))
		for j in [-1,1]:dot(q+Vector2(8*j,0),3,WHITE)
		if has(e,"灼烧"):glint(q+Vector2(11,-16),12,Color("ff912b"))
		if has(e,"潮湿"):
			for j in 3:
				var drop=e.p+Vector2(23+j*4,-33+fposmod(j*14+clock*42,38))
				dot(drop,2,Color("50dfff"))
	orb(ally-Vector2(0,20),18,Color("48aa98"))
	glint(ally-Vector2(0,20),12,WHITE)
	mage()
	for o in effects:
		if o.k not in under:paint(o)
	if holding>=0:
		var d=staff().direction_to(aim-Vector2(0,18))
		if holding==9:plume(staff(),d,elapsed)
		if holding==8 or holding==14:cast_art(d)
func cast_art(_d):pass
func bar(p,w,ratio,c,h=6):
	overlay.draw_rect(Rect2(p,Vector2(w,h)),Color("0b1122"))
	overlay.draw_rect(Rect2(p,Vector2(w*clampf(ratio,0,1),h)),c)
func ui():
	if book:draw_book();return
	for e in enemies:
		if e.dead>0:continue
		bar(e.p-Vector2(32,60),64,e.hp/400.0,Color("ff8782"))
		for key in ["沉睡","冻结","麻痹","雾隐","迟缓","潮湿","灼烧"]:
			if has(e,key):
				label(key,e.p.x-28,e.p.y-66,14,WHITE,56)
				break
	bar(ally-Vector2(28,52),56,friend_hp/100,Color("71edba"))
	label("友方",ally.x-22,ally.y-60,13,WHITE,44)
	if show_numbers:
		var slots=[]
		for n in notes:
			var p=n.p-Vector2(0,86*n.age+27)
			for used in slots:
				if absf(p.x-used.x)<38 and absf(p.y-used.y)<21:p.y=used.y-21
			if p.y<95:continue
			slots.append(p)
			label(n.s,p.x-29,p.y+2,17,INK,60)
			label(n.s,p.x-30,p.y,17,Color(COLORS[n.i]),60)
	overlay.draw_rect(Rect2(0,0,1280,74),INK)
	overlay.draw_rect(Rect2(0,528,1280,272),INK)
	glyph(5,Vector2(48,35),GOLD)
	label("魔法实验室",90,46,26)
	label("HP   %d"%ceili(hp),275,32,15,WHITE)
	label("MP   %d"%ceili(mp),275,56,15,WHITE)
	bar(Vector2(362,22),193,hp/100,Color("f48784"),9)
	bar(Vector2(362,46),193,mp/100,Color("72c8ff"),9)
	label("中毒  /  灼烧" if poison>0 else "WASD  移动",567,44,15,GOLD)
	var captions=["技能库  Tab","试放 F","技能联动   H","重置  R",["单靶","群靶","移动反击"][mode]+"  ⇄","无限魔力","无冷却","速度  "+str(RATES[speed])+"×","继续" if paused else "暂停","下一帧","伤害数字","演示联动"]
	for i in 12:
		var b=button(i)
		var active=(i==10 and show_numbers) or i==0 or (i==1 and preview) or (i==5 and infinite) or (i==6 and rapid) or (i==8 and paused)
		panel(b,Color("383345") if active else Color("152238"),GOLD if active or b.has_point(hover) else Color("374860"))
		label(captions[i],b.position.x,b.position.y+27,17,GOLD if active else WHITE,b.size.x)
	label(NAMES[skill] if skill>=0 else "空位",34,568,22,tint)
	label(HINT[skill] if skill>=0 else "请打开技能库恢复技能",155,567,17,WHITE)
	if preview:label("技能试放    ·    Tab 返回技能库",764,568,17,GOLD,484)
	elif ttl>0:label(message,764,568,18,GOLD,484)
	else:label("鼠标左键施法    /    Tab 技能库    /    数字选技能",770,567,16,DIM,470)
	if holding==8:bar(Vector2(34,579),1212,elapsed/2,tint)
	for i in 8:
		var a=card(i)
		var idx=belt[i]
		if idx<0:
			label("＋",a.position.x,664,27,DIM,143)
			continue
		var c=tone(idx)
		var on=idx==skill
		if on or a.has_point(hover):
			overlay.draw_rect(a,INK.lerp(c,0.14 if on else 0.07))
		icon(idx,a.position+Vector2(71,31),50)
		label(str(i+1),a.position.x+11,620,14,c)
		label(NAMES[idx],a.position.x,676,18,c if on else WHITE,143)
		var cd=cooldown[idx]
		var info="%.1f s"%cd if cd>0 and !rapid else "%d MP%s"%[COST[idx],"/s" if idx in [9,14] else ""]
		var kind={5:"gem",11:"wall",12:"pool",13:"holy",15:"stars"}.get(idx,"")
		for o in effects:
			if o.k==kind or (o.k=="spell" and o.id==idx and idx in [21,23,24,26]):
				info="%.1f s"%(o.life-o.age)
				if kind=="wall":info+="  ·  耐久 %d%%"%roundi(o.hp*0.8)
		label(info,a.position.x,701,14,DIM,143)
	if help:
		overlay.draw_rect(Rect2(0,0,1280,800),Color("060917cc"))
		panel(Rect2(182,78,916,660),INK,Color("52637e"))
		label("技能联动",220,135,27,GOLD)
		label("点击任意组合重置训练场并实战演示     /     Esc 关闭",585,132,16,DIM)
		for i in 7:
			var b=Rect2(218,164+i*72,844,62)
			panel(b,Color("19283d"),GOLD if b.has_point(hover) else Color("34455c"))
			label(COMBO[i],237,b.position.y+38,18,GOLD)
			label(NAMES[PAIRS[i][0]]+"  +  "+NAMES[PAIRS[i][1]],370,b.position.y+38,16,WHITE)
			label(DESC[i],628,b.position.y+38,16,DIM)
		label("先放左侧技能，再放右侧技能。",220,704,16,DIM)



const ORDER=[17,18,19,20,21,22,23,24,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,25,26,27,28,29,30]
const DEFAULT_BAR=[25,26,27,28,29,30,17,18]
const FILTERS=["全部","收藏","待修改","淘汰"]
const CUSTOM=["72ffdc","da97ff","61dbff","91f3cd","c6a0ff","ff90bd"]
var belt=DEFAULT_BAR.duplicate()
var marks=[]
var book=false
var tab=0
var pick=25
var audition=false
var tour=false
var icons={}
func tone(i):
	if i<0:return DIM
	if i>=25:return Color(CUSTOM[i-25])
	return Color(COLORS[2 if i==16 else (i-17)%8 if i>=17 else i%8])
func load_book():
	marks.resize(NAMES.size())
	marks.fill(0)
	if reel:return
	var cfg=ConfigFile.new()
	if cfg.load(book_path())!=OK:return
	var list=cfg.get_value("library","marks",[])
	if list is Array and list.size()==marks.size() and list.all(func(x):return x is int and x>=0 and x<=3):marks=list
	var slots=cfg.get_value("library","belt",[])
	if slots is Array and slots.size()==8 and slots.all(func(x):return x is int and x>=-1 and x<NAMES.size()):belt=slots
	skill=belt[0] if belt[0]>=0 else (listing()[0] if !listing().is_empty() else -1)
func store_book():
	if reel:return
	var cfg=ConfigFile.new()
	cfg.set_value("library","marks",marks)
	cfg.set_value("library","belt",belt)
	if cfg.save(book_path())!=OK:tell("本次更改未能保存")
func listing():
	return ORDER.filter(func(i):return marks[i]!=3 if tab==0 else marks[i]==tab)
func open_book():
	stop(false)
	help=false
	book=true
	tab=0
	pick=skill if skill in listing() else -1
func equip(slot):
	if pick<0 or marks[pick]==3:return
	var prev=belt.find(pick)
	if prev>=0:belt[prev]=belt[slot]
	belt[slot]=pick
	store_book()
func flag(kind):
	if pick<0:return
	marks[pick]=0 if marks[pick]==kind else kind
	if marks[pick]==3:
		var j=belt.find(pick)
		if j>=0:belt[j]=-1
		if skill==pick:select(ORDER.filter(func(i):return marks[i]!=3).front() if marks.count(3)<marks.size() else -1)
	elif skill<0:select(pick)
	store_book()
	if pick not in listing():pick=-1
func library_rect(j):
	return Rect2(43+(j%4)*207,151+(j/4)*65,199,58)
func slot_rect(j):
	return Rect2(895+j%4*83,526+j/4*75,77,68)
func library_click(p):
	if Rect2(1170,23,86,56).has_point(p):book=false;return
	for j in 4:
		if Rect2(42+j*156,88,149,44).has_point(p):
			tab=j
			pick=-1
			return
	var ids=listing()
	for j in ids.size():
		if library_rect(j).has_point(p):pick=ids[j];return
	if pick<0:return
	for j in 3:
		if Rect2(895+111*j,358,105,42).has_point(p):flag(j+1);return
	if marks[pick]==3:return
	for j in 8:
		if slot_rect(j).has_point(p):equip(j);return
	if Rect2(895,420,329,53).has_point(p):
		book=false
		select(pick)
		perform()
func icon(i,pos,z):
	if i<0:return
	if icons.has(i):
		var tex=icons[i]
		var size=tex.get_size()
		size*=z/maxf(size.x,size.y)
		overlay.draw_texture_rect(tex,Rect2(pos-size*0.5,size),false)
		return
	overlay.draw_set_transform(pos,0,Vector2.ONE*z/50)
	glyph([0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7,2,0,1,2,3,4,5,6,7,0,6,4,5,2,7][i],Vector2.ZERO,tone(i))
	overlay.draw_set_transform(Vector2.ZERO)
func cell(r,active=false):
	overlay.draw_rect(r,Color("344666") if active else Color("263752") if r.has_point(hover) else Color("18273e"))
func draw_book():
	overlay.draw_rect(Rect2(0,0,1280,800),Color("091224fa"))
	label("魔法技能库",43,59,29,WHITE)
	label("按制作顺序排列     /     "+str(NAMES.size())+" 个技能",242,57,16,DIM)
	label("返回  Esc",1161,56,17,GOLD)
	var ids=listing()
	for j in 4:
		var rect=Rect2(42+j*156,88,149,44)
		cell(rect,tab==j)
		label(FILTERS[j]+"   "+str(marks.size()-marks.count(3) if j==0 else marks.count(j)),rect.position.x,117,17,GOLD if tab==j else WHITE,149)
	for j in ids.size():
		var i=ids[j]
		var r=library_rect(j)
		cell(r,i==pick)
		icon(i,r.position+Vector2(29,29),38)
		label(NAMES[i],r.position.x+57,r.position.y+36,18,tone(i) if i==pick else WHITE)
		if marks[i] in [1,2]:label("★" if marks[i]==1 else "改",r.end.x-28,r.position.y+23,14,GOLD)
	if ids.is_empty():label("这一栏还没有技能",43,273,20,DIM,813)
	overlay.draw_rect(Rect2(878,88,365,616),Color("132138"))
	if pick>=0:
		icon(pick,Vector2(1058,162),108)
		label(NAMES[pick],887,251,26,tone(pick),344)
		label(HINT[pick].substr(0,19),885,287,16,WHITE,348)
		label(HINT[pick].substr(19),885,308,16,WHITE,348)
		label("%d MP%s    /    冷却 %.2f 秒"%[COST[pick],"/秒" if pick in [9,14] else "",CD[pick]],887,337,15,DIM,344)
		for j in 3:
			var rect=Rect2(895+111*j,358,105,42)
			var on=marks[pick]==j+1
			cell(rect,on)
			label(("恢复" if j==2 else "取消") if on else FILTERS[j+1],rect.position.x,385,16,GOLD if on else WHITE,105)
		if marks[pick]!=3:
			overlay.draw_rect(Rect2(895,420,329,53),tone(pick))
			label("立即试放    F",895,454,19,INK,329)
	else:label("点击左侧技能查看效果",888,261,18,DIM,342)
	label("自由搭配    /    点击位置或按 1–8 装入",895,509,15,GOLD)
	for j in 8:
		var rect=slot_rect(j)
		cell(rect,belt[j]==pick and pick>=0)
		label(str(j+1),rect.position.x+5,rect.position.y+17,12,DIM)
		icon(belt[j],rect.position+Vector2(40,23),32)
		label(NAMES[belt[j]] if belt[j]>=0 else "空位",rect.position.x,rect.end.y-7,13,WHITE,77)
	label("更改自动保存在本机",897,688,14,DIM)
	label("点击技能查看说明与试放    ·    已装备的技能可互换位置    ·    淘汰后可在淘汰栏恢复",43,748,16,DIM)
func perform():
	if skill<0:return
	mode=1
	reset()
	paused=false
	preview=true
	audition=true
	if skill==25:hero.x=310
	if skill in [9,28]:hero.x=420 if skill==28 else 332
	if skill in [8,16]:aim=Vector2(915,398)
	if skill==14:aim=Vector2(593,380)
	if skill==27:aim=Vector2(982,426)
	cast(skill)
func tour_step():
	var j=frame/108
	var f=frame%108
	if f==0:
		show_numbers=false
		skill=[25,26,27,28,29,30,17,18,19,20,21,22,23,24][j]
		perform()
		if j==0:open_book()
	if j==0 and f==32:
		book=false
		perform()
	if !book:
		for n in 3:tick(1.0/72,Vector2.ZERO)


func book_path():
	return "res://magic/../test-library.cfg" if "--test-library" in OS.get_cmdline_user_args() else "user://spellbook.cfg"

var study=false
func study_step():
	var scene=frame/84
	var local=frame%84
	if local==0:
		show_numbers=false
		skill=[2,27,28,9][scene]
		perform()
	if scene==0 and local in [27,54]:cast(2)
	if scene in [1,2] and local==42:perform()
	for j in 3:tick(1.0/72,Vector2.ZERO)
