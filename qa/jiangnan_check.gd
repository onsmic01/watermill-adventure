extends SceneTree
var town
var failures:=0
var checks:=0
var captures:=0
var folder:=""
func _initialize():
	run.call_deferred()

func expect(ok:bool,note:String):
	checks+=1
	if not ok:
		print("FAIL ",note)
		failures+=1

func press(code:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	town._unhandled_input(e)

func test_camera():
	for node in town.get_children():
		expect(not (node is Sprite2D or node is CharacterBody2D),"no character sprite")
	expect(town.SIZE==Vector2(8360,2823),"world dimensions")
	var grid=town.view.Grid
	expect(grid.BLOCKS.size()==15,"15 blocks")
	for i in grid.BLOCKS.size():
		var block=grid.BLOCKS[i]
		var id="ABC"[i/5]+"%02d"%(1+i%5)
		expect(block.texture.get_size()==grid.TILE,"native "+id)
		expect(block.texture.resource_path.ends_with("/"+id+".png"),"texture "+id)
		expect(block.resource_path.ends_with("/"+id+".tres"),"data "+id)
		expect(town.view.get_node(id).position==grid.origin(i),"placement "+id)
		expect(grid.index(grid.origin(i)+grid.TILE-Vector2.ONE)==i,"corner "+id)
		expect(not block.buildings.is_empty(),"footprints "+id)
	expect(town.view.points("lamps").size()>75,"lamp migration")
	expect(grid.wooden(town.view.PLAZA) and not grid.wooden(town.STREET),"deck")
	expect(town.cam.position.is_equal_approx(town.STREET),"old street")
	var center:=root.get_visible_rect().size*.5
	town.magnify(2.,center)
	var from:Vector2=town.cam.position
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.relative=Vector2(40,60)
	town._unhandled_input(drag)
	expect(town.cam.position.x<from.x and town.cam.position.y<from.y,"drag")
	for dir in [Vector2.ONE,Vector2(-1,1),Vector2(1,-1),-Vector2.ONE]:
		town.pan(dir*10000.)
		var half:Vector2=center/town.cam.zoom
		var low:Vector2=town.cam.position-half
		var high:Vector2=town.cam.position+half
		expect(low.x>=-.01 and low.y>=-.01 and high.x<=8360.01 and high.y<=2823.01,"pan limits")
	press(KEY_R)
	expect(town.cam.position.is_equal_approx(town.SIZE*.5),"reset")
	expect(is_equal_approx(town.cam.zoom.x,town.fit()),"fit")
	expect(town.SIZE.x*town.fit() <= center.x*2.+.01 and town.SIZE.y*town.fit() <= center.y*2.+.01,"full width")
	press(KEY_G)
	expect(town.cam.position.is_equal_approx(town.view.PLAZA),"plaza shortcut")
	press(KEY_F)
	expect(town.cam.position.is_equal_approx(town.STREET),"return to street")
	press(KEY_H)
	expect(not town.guide_enabled,"clean view")
	press(KEY_H)

# 使用两侧实际纹理拼出全部公共边。每张图正中是唯一待检查接缝。
func capture_edges():
	var grid=town.view.Grid
	var images:Array[Image]=[]
	var dir:=folder+"edges/"
	DirAccess.make_dir_recursive_absolute(dir)
	for block in grid.BLOCKS:
		var img:Image=block.texture.get_image()
		img.convert(Image.FORMAT_RGB8)
		images.append(img)
	var count:=0
	for i in images.size():
		for step in [1,grid.COLS]:
			if step==1 and (i+1)%grid.COLS==0: continue
			var j:int=i+step
			if j>=images.size(): continue
			var offset:=Vector2i(418,0) if step==1 else Vector2i(0,224)
			var size:=Vector2i(418,941) if step==1 else Vector2i(1672,224)
			var sheet:=Image.create(size.x+offset.x,size.y+offset.y,false,Image.FORMAT_RGB8)
			sheet.blit_rect(images[i],Rect2i(images[i].get_size()-size,size),Vector2i.ZERO)
			sheet.blit_rect(images[j],Rect2i(Vector2i.ZERO,size),offset)
			var name:String=grid.BLOCKS[i].resource_path.get_file().get_basename()+"-"+grid.BLOCKS[j].resource_path.get_file().get_basename()
			expect(sheet.save_png(dir+name+".png")==OK,name)
			count+=1
	expect(count==22,"all shared edges")

func test_climate():
	var c=town.climate
	expect(c.sky==Vector3.BACK and c.weather==3,"sun at launch")
	c.hour=9.
	var east:Vector2=c.sunlight()
	c.hour=15.
	expect(east.x>0. and c.sunlight().x<0. and is_equal_approx(east.y,c.sunlight().y),"sun direction")
	c.hour=22.
	expect(c.sunlight().y==0.,"no sunlight at night")
	c.resume()
	c.hour=10.
	c.weather=0
	for i in 2400:
		c.tick(.1)
		if i in [100,500,1000,1500,2000]: expect(c.weather==int((i+1)/480)%4,"weather "+str(i))
		if i==1199: expect(c.night>.99,"night")
		if i==1799: expect(c.night>.99,"night after midnight")
	expect(absf(c.hour-10.)<.01,"24h loop")
	for hour in [17.75,22.,5.75,10.]:
		press(KEY_N)
		for i in 160: c.tick(.033)
		expect(c.hour==hour and c.manual_time,"manual time "+str(hour))
	c.weather=0
	for sky in [Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.ZERO]:
		press(KEY_T)
		for i in 80: town.advance(.033)
		expect(c.sky==sky and c.manual_weather,"manual weather "+str(sky))
		expect(town.breeze.rain==sky.x,"rain intensity")
		expect(town.rain.volume_db<=-79.,"muted rain")
	press(KEY_M)
	press(KEY_T)
	for i in 60: town.advance(.033)
	expect(town.rain.volume_db>-16.,"rain audio")
	press(KEY_M)
	press(KEY_SPACE)
	expect(not c.manual_time and not c.manual_weather,"auto")
	c.hour=23.999
	c.tick(.03)
	expect(c.clock_text()=="00:00","midnight")

func picture(label:String,hour:float,w:int,point:Vector2,zoom:float,ui:=false):
	var c=town.climate
	c.manual_time=true
	c.manual_weather=true
	c.hour=hour
	c.weather=w
	c.tick(2.)
	town.clock=12.3
	town.cam.zoom=Vector2.ONE*maxf(zoom,town.fit())
	town.guide_enabled=ui
	town.pan(point)
	for i in 4:
		town.advance(.033)
		await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	expect(pic.save_png(folder+label+".png")==OK,"capture "+label)
	captures+=1
	return pic

func timelapse():
	# Capture actual engine frames. Only weather and sun are accelerated.
	root.size=Vector2i(800,450)
	root.content_scale_size=Vector2i(1280,720)
	var path:=folder+"sequence/"
	DirAccess.make_dir_recursive_absolute(path)
	var c=town.climate
	town.guide_enabled=false
	town.reset_view()
	c.sky=Vector3.ZERO
	for i in 120:
		c.hour=fposmod(10.+i*.2,24.)
		c.weather=0 if i<9 else (1 if i<30 else (3 if i<55 else (1 if i<83 else (2 if i<111 else 0))))
		c.tick(.12)
		town.advance(.05)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		expect(frame.save_png(path+"%03d.png"%i)==OK,"frame "+str(i))

func run():
	var record:bool="--capture" in OS.get_cmdline_user_args()
	folder=ProjectSettings.globalize_path("res://../qa/local/town/")
	DirAccess.make_dir_recursive_absolute(folder)
	if record: root.size=Vector2i(1280,720)
	town=load("res://jiangnan.tscn").instantiate()
	if not town.has_method('advance'):
		quit(1)
		return
	root.add_child(town)
	town.set_process(false)
	press(KEY_M)
	test_camera()
	test_climate()
	if record:
		capture_edges()
		var cloudy:Image=await picture("overcast",10.,0,town.STREET,.76)
		var sunny:Image=await picture("morning",10.,3,town.STREET,.76)
		var bright:=0
		var shade:=0
		for y in range(0,sunny.get_height(),4):
			for x in range(0,sunny.get_width(),4):
				var diff:=sunny.get_pixel(x,y).get_luminance()-cloudy.get_pixel(x,y).get_luminance()
				if diff>.08: bright+=1
				if diff<-.04: shade+=1
		expect(bright>2000 and shade>1000,"direct light and shadow")
		print("SUN_TEST bright=",bright," shade=",shade)
		await picture("afternoon",15.,3,town.STREET,.76)
		await picture("garden-sun",9.,3,Vector2(836,470),.77)
		await picture("sun-wide",10.,3,town.SIZE*.5,0.)
		await picture("rain",13.,1,town.STREET,.76)
		await picture("mist",6.,2,town.STREET,.76)
		await picture("sun",11.5,3,town.STREET,.76)
		await picture("dusk",17.75,3,town.STREET,.76)
		var night_cloud:Image=await picture("lanterns",22.,0,town.STREET,.76)
		var night_clear:Image=await picture("clear-night",22.,3,town.STREET,.76)
		expect(night_clear.get_data()==night_cloud.get_data(),"sun off after dark")
		await picture("landing",21.5,1,Vector2(4630,1570),1.12)
		await picture("steps",14.,0,Vector2(830,1460),1.42,true)
		root.size=Vector2i(1672,941)
		root.content_scale_size=Vector2i(1672,941)
		await picture("liujin",10.,0,town.STREET,1.,false)
		await picture("plaza",10.,0,town.view.PLAZA,1.)
		await picture("plaza-night",22.,1,town.view.PLAZA,1.)
		await picture("rockery",10.,0,Vector2(5852,470),1.)
		await picture("pavilion",10.,0,Vector2(2508,2353),1.)
		await picture("pottery",10.,0,Vector2(5852,2353),1.)
		await picture("academy-west",10.,0,Vector2(5016,600),1.)
		await picture("academy-east",10.,0,Vector2(6688,620),1.)
		await picture("kiln-west",10.,0,Vector2(5016,2353),1.)
		await picture("kiln-east",10.,0,Vector2(6688,2353),1.)
		await picture("tea-east",10.,0,Vector2(3344,2353),1.)
		await picture("deck-bridge",10.,0,Vector2(5836,1411),1.)
		await picture("quay",10.,0,Vector2(2508,1850),.66)
		await picture("southern",10.,3,Vector2(5850,2352),1.)
		await picture("wide",10.,0,town.SIZE*.5,0.)
		await picture("night",22.,0,town.SIZE*.5,0.)
		for i in 3:
			await picture("north"+str(i),13.,1,Vector2(836+i*1672,470.5),1.)
	if record and "--sequence" in OS.get_cmdline_user_args(): await timelapse()
	print("JIANGNAN_TEST ",failures==0," checks=",checks," captures=",captures," failures=",failures)
	quit(int(failures>0))
