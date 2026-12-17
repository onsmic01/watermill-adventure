extends SceneTree
const Art=preload("res://logic/traveler_art.gd")
func _init():
	var art=Art.new()
	var board:=Image.create(1584,528,false,Image.FORMAT_RGBA8)
	board.fill(Color("e9f1f6"))
	var ref:=Image.load_from_file(ProjectSettings.globalize_path("res://../references/turnaround.jpg"))
	ref.convert(Image.FORMAT_RGBA8)
	art.sheathed=true
	var check:=preload("res://assets/people/turnaround.png").get_image()
	for i in 8:
		var male:=i/4
		var dir:int=[0,1,2,4][i%4]
		var x:int=[[235,565,878,1519],[232,562,879,1518]][male][dir if dir<4 else 3]
		var anchor:=Vector2i(396*(i%4),264*male)
		board.blit_rect(ref,Rect2i(x-94,168 if not male else 895,188,220),anchor+Vector2i(0,17))
		art.model=male
		art.paint(dir,0.,0.,0.,0.,"",0.,0)
		var cell=art.img.get_region(Rect2i(60,48,48,64))
		var expected:=check.get_region(Rect2i(dir*48,male*64,48,64))
		var miss:=0
		var hidden:=0
		for y in 64:
			for p in 48:
				var a:Color=cell.get_pixel(p,y)
				var b:Color=expected.get_pixel(p,y)
				if a!=b:
					if b.a==0. and a.a==0.: hidden+=1
					else: miss+=1
		print(i," visible diff ",miss," invisible ",hidden)
		cell.resize(168,224,Image.INTERPOLATE_NEAREST)
		board.blend_rect(cell,Rect2i(0,0,168,224),anchor+Vector2i(198,14))
		board.fill_rect(Rect2i(anchor+Vector2i(380,10),Vector2i(1,240)),Color("b6cbd7"))
	board.save_png("res://../qa/v0.5.0/compare.png")
	quit()
