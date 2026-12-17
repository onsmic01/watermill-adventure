extends SceneTree
const Art=preload("res://logic/traveler_art.gd")
const Rules=preload("res://logic/rules.gd")
const DIR="res://../qa/v0.5.2/"
var art=Art.new()

func _init():
	var stream:=FileAccess.open(DIR+"motion.bin",FileAccess.WRITE)
	for frame in 60:
		var clock:=frame/40.0
		var sheet:=Image.create(432,240,false,Image.FORMAT_RGBA8)
		sheet.fill(Color("213348"))
		for row in 2:
			for col in 3:
				var origin:=Vector2i(col*144,row*120)
				sheet.fill_rect(Rect2i(origin+Vector2i.ONE,Vector2i(142,118)),Color("445f60" if (row+col)%2==0 else "3b555a"))
				for y in range(-3,4):
					var r:=roundi(sqrt(1.-y*y*.08)*17.)
					sheet.fill_rect(Rect2i(origin+Vector2i(72-r,82+y),Vector2i(r*2,1)),Color("293e45"))
				if col==0:
					for i in 12:
						var x:=posmod(i*31-roundi(clock*194.),140)
						sheet.fill_rect(Rect2i(origin+Vector2i(1+x,76+i*23%28),Vector2i(2,1)),Color("688779"))
				art.model=row
				art.west=false
				var action:=""
				var t:=clock
				if col>0:
					for move in ["slash","return","finish"]:
						if t<Rules.duration[move]:
							action=move
							t/=Rules.duration[move]
							break
						t-=Rules.duration[move]
				var dir:int=[[2,2,1],[1,0,3]][row][col]
				var moving:=1. if col==0 else 0.
				art.paint(dir,clock,TAU*frame/15.,moving,moving,action,t if action!="" else 0.,0)
				sheet.blend_rect(art.img,Rect2i(13,31,142,118),origin+Vector2i.ONE)
		sheet.resize(864,480,Image.INTERPOLATE_NEAREST)
		if frame==5: sheet.save_png(DIR+"preview.png")
		var data:=sheet.save_png_to_buffer()
		stream.store_32(data.size())
		stream.store_buffer(data)
	stream.close()
	quit()
