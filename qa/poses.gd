extends SceneTree
const Art=preload("res://logic/traveler_art.gd")
func _init():
	var art=Art.new()
	var sheet:=Image.create(6*100,9*88,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("699154"))
	var actions=["","walk","run","wave","brush","yawn","sit","slash","cast"]
	for row in actions.size():
		for col in 6:
			var t:=col/5.
			var act:String=actions[row]
			var dir:=mini(col,4) if row==0 else (2 if row in [1,2] else 1)
			art.paint(dir,t*1.2,t*TAU,1. if row in [1,2] else 0.,1. if row==2 else 0.,act,t,2 if row==0 and col==5 else 0)
			var p=Vector2i(col*100,row*88)
			if (col+row)%2==0: sheet.fill_rect(Rect2i(p,Vector2i(100,88)),Color("78a25a"))
			sheet.blend_rect(art.img,Rect2i(34,36,100,88),p)
	sheet.resize(sheet.get_width()*2,sheet.get_height()*2,Image.INTERPOLATE_NEAREST)
	var version=ProjectSettings.get_setting("application/config/version")
	sheet.save_png(ProjectSettings.globalize_path("res://../qa/v"+version+"/poses.png"))
	print("POSE SHEET ",version)
	quit()
