extends SceneTree
func _initialize():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://spells.json"))
	var names="ice-lance fireball lightning-strike spire water-orb sunstone void-orb comet ice-crest flamethrower zap-hit cliff whirlpool holy-pillar drain star-fall thunderclap frost-nova big-explosion lightning-strike earth-spike geyser smite black-hole star-fall jian shadow-tendrils long reaper dream double-slash".split(" ")
	var times=[5,8,19,0,3,0,0,7,0,10,3,0,8,22,4,13,5,28,6,25,15,41,14,23,23,0,34,0,0,0,6]
	for i in names.size():
		var n=names[i]
		var im=Image.load_from_file("res://fx/"+n+".png")
		if i==9:
			im=Image.load_from_file("res://fx/round0.png").get_region(Rect2i(184,0,184,100))
		elif data.has(n):
			var m=data[n]
			var w=int(m.frameSize[0])
			var h=int(m.frameSize[1])
			var c=int(m.columns)
			im=im.get_region(Rect2i(times[i]%c*w,times[i]/c*h,w,h))
		for y in im.get_height():
			for x in im.get_width():
				var px=im.get_pixel(x,y)
				if px.a<0.29:im.set_pixel(x,y,Color.TRANSPARENT)
				else:im.set_pixel(x,y,Color(px,minf(1,px.a*2)))
		im=im.get_region(im.get_used_rect())
		if i in [0,1,7,8,14,25]:
			var out=Image.create(180,180,false,Image.FORMAT_RGBA8)
			for x in 180:
				for y in 180:
					var q=Vector2i((Vector2(x-90,y-90).rotated(0.72)*im.get_width()/174)+Vector2(im.get_size())/2)
					if Rect2i(Vector2i.ZERO,im.get_size()).has_point(q):out.set_pixel(x,y,im.get_pixelv(q))
			im=out.get_region(out.get_used_rect())
		im.save_png("res://fx/icon%d.png"%i)
	quit()
