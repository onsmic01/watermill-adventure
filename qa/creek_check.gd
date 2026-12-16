extends SceneTree
# Art proof only. Inherit the workshop's canvas and type without touching game files.
const Workshop = preload("res://weapon_lab.tscn")
const IDS = ["sword","bow","wand","shield"]
const NAMES = ["涟光","翠羽","望潮","水轮"]
const TYPES = ["单手剑","弓","魔杖","盾"]
const ANGLES = [-45,0,-45,0]
const ORIGINS = [Vector2(11,0),Vector2.ZERO,Vector2(10,0),Vector2.ZERO]
var folder := ProjectSettings.globalize_path("res://../qa/local/creek/")
var previews := []
var problems := 0
var scans := 0
var pngs := []

class Proof extends "res://logic/weapon_lab.gd":
	var selected_art := 0
	var props := []
	func icon(where:Vector2,index:int,mag:int):
		var dst := Rect2((where-Vector2(40,40)*mag).round(),Vector2(80,80)*mag)
		draw_texture_rect(props[index],dst,false)

	func collection():
		draw_rect(Rect2(Vector2.ZERO,size),Color("101b2b"))
		star(Vector2(61,59),18,GOLD)
		label(92,70,"水车村",28,GOLD)
		label(211,69,"溪光系列",25,WHITE)
		label(918,67,"武器工坊    /    独立外观样稿",18,MUTED,310)
		draw_line(Vector2(44,105),Vector2(1236,105),EDGE)
		for i in 4:
			var x := 44+302*i
			var hue:Color = [Color("7adbc9"),Color("b4dc8c"),Color("f5ad96"),GOLD][i]
			panel(Rect2(x,136,286,478),Color("172d43"),EDGE,12)
			label(x+23,179,"0%d"%(i+1),18,hue)
			star(Vector2(x+250,172),9,hue)
			var centre := Vector2(x+143,341)
			for j in 14:
				draw_circle(centre,125-j*8,Color(hue,0.014))
			draw_arc(centre,118,0,TAU,128,Color(hue,0.27),1,true)
			icon(centre,i,[8,7,8,10][i])
			label(x,530,NAMES[i],29,WHITE,286)
			label(x,575,TYPES[i],18,hue,286)
		label(44,674,"原尺寸",16,MUTED)
		for i in 4: icon(Vector2(168+i*76,669),i,1)
		label(945,674,"64 × 64 px     /     PNG + SVG",17,MUTED,292)

	func _draw():
		if selected_art<0:
			collection()
			return
		backdrop()
		star(Vector2(60,51),18,GOLD)
		label(90,61,"武器工坊",28,GOLD)
		label(242,58,"水车村   /   溪光系列",17,MUTED)
		label(938,58,"独立外观样稿     /     0%d    —    04"%(selected_art+1),18,ICE,298)
		label(70,135,"像素预览",18,ICE)
		var mag = [12,10,12,14][selected_art]
		label(618,135,"%d ×"%mag,18,MUTED,146)
		icon(CENTER,selected_art,mag)
		label(72,594,NAMES[selected_art],27,WHITE)
		label(152,592,TYPES[selected_art],18,MUTED)
		label(524,592,"原图    64 × 64 px",16,MUTED,250)
		for i in 4:
			var top = 94+i*136
			var active = i==selected_art
			panel(Rect2(812,top,424,126),Color("204351") if active else Color("19293c"),ICE if active else EDGE,12)
			icon(Vector2(906,top+62),i,2 if i==1 else 3)
			label(1004,top+57,NAMES[i],24,WHITE)
			label(1004,top+88,TYPES[i],16,MUTED)
			label(1174,top+71,"0%d"%(i+1),17,GOLD if active else MUTED)
		label(46,678,"原尺寸",16,MUTED)
		for i in 4: icon(Vector2(166+i*76,673),i,1)
		label(944,678,"水车村    ·    旅人工坊",17,MUTED,292)

func _initialize():
	run.call_deferred()

func fail(message):
	problems+=1
	if problems<9: print("FAIL ",message)

func run():
	if DisplayServer.get_name()=="headless":
		push_error("Run creek_check.gd with a display")
		quit(1)
		return
	root.size=Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(folder)
	var lab=Workshop.instantiate()
	lab.set_script(Proof)
	root.add_child(lab)
	lab.set_process(false)
	lab.set_process_input(false)
	for id in IDS:
		var base = "res://../art/creek/%s_creek%s_right"%[id,id]
		var pic := Image.load_from_file(ProjectSettings.globalize_path(base+".png"))
		if pic==null or pic.get_size()!=Vector2i(64,64):
			push_error("Missing prop "+id)
			quit(1)
			return
		var vector := Image.new()
		if vector.load_svg_from_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(base+".svg")))!=OK:
			fail("SVG "+id)
		else:
			vector.convert(Image.FORMAT_RGBA8)
			if pic.get_data()!=vector.get_data(): fail("SVG parity "+id)
		pngs.append(ImageTexture.create_from_image(pic))
	lab.hide()
	var target := SubViewport.new()
	target.size=Vector2i(80,80)
	target.transparent_bg=true
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	var flip := Node2D.new()
	flip.position=Vector2(40,40)
	target.add_child(flip)
	var prop := Sprite2D.new()
	prop.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	flip.add_child(prop)
	for i in 4:
		prop.texture=pngs[i]
		prop.position=-ORIGINS[i].rotated(deg_to_rad(ANGLES[i])).round()
		prop.rotation=deg_to_rad(ANGLES[i])
		flip.scale=Vector2.ONE
		await RenderingServer.frame_post_draw
		previews.append(ImageTexture.create_from_image(target.get_texture().get_image()))
		prop.position=Vector2.ZERO
		var sheet := Image.create(8*80,6*80,false,Image.FORMAT_RGBA8)
		for side in 2:
			flip.scale.x=1 if side==0 else -1
			for a in 360:
				prop.rotation=deg_to_rad(a)
				await RenderingServer.frame_post_draw
				var rendered := target.get_texture().get_image()
				if a%15==0:
					var cell = a/15
					sheet.blit_rect(rendered,Rect2i(0,0,80,80),Vector2i(cell%8,cell/8+3*side)*80)
				check(rendered,IDS[i]+" %d° flip=%d"%[a,side])
		if sheet.save_png(folder+IDS[i]+"-angles.png")!=OK: fail("sheet")
	lab.props=previews
	lab.show()
	for i in range(-1,4):
		lab.selected_art=i
		lab.queue_redraw()
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		if picture.get_size()!=Vector2i(1280,720): fail("window size")
		var name = "collection" if i<0 else IDS[i]
		if picture.save_png(folder+name+".png")!=OK: fail("save "+name)
	print("CREEK_TEST ",problems==0 and scans==2880," scans=",scans," problems=",problems)
	quit(int(problems!=0 or scans!=2880))

func check(pic:Image,where:String):
	scans+=1
	var bounds=pic.get_used_rect()
	if not Rect2i(1,1,78,78).encloses(bounds): fail(where+" clipped")
	var start:=Vector2i(40,40)
	if pic.get_pixelv(start).a!=1:
		fail(where+" centre")
		return
	var todo=[start]
	while not todo.is_empty():
		var pos=todo.pop_back()
		if pic.get_pixelv(pos).a==0: continue
		pic.set_pixelv(pos,Color.TRANSPARENT)
		for x in range(-1,2):
			for y in range(-1,2):
				var pt=pos+Vector2i(x,y)
				if bounds.has_point(pt) and pic.get_pixelv(pt).a>0: todo.append(pt)
	if pic.get_used_rect().has_area(): fail(where+" detached pixels "+str(pic.get_used_rect()))
