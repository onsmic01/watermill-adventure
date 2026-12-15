extends RefCounted
# One design pixel is one texel, independent of window size.
var img:Image
var ink:Dictionary
var origin:Vector2i
var bounds:Rect2i
func _init(size:Vector2i,anchor:Vector2i,swatches:Dictionary):
	origin=anchor
	bounds=Rect2i(Vector2i.ZERO,size)
	img=Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	for key in swatches:
		ink[key]=Color(swatches[key])

func clear():
	img.fill(Color.TRANSPARENT)

func dot(p:Vector2,key:String):
	var pt:=Vector2i(p.round())+origin
	if bounds.has_point(pt): img.set_pixelv(pt,ink[key])

func box(p:Vector2,w:int,h:int,key:String):
	var rect:=Rect2i(Vector2i(p.round())+origin,Vector2i(w,h)).intersection(bounds)
	if rect.has_area(): img.fill_rect(rect,ink[key])

func stamp(p:Vector2,rows:Array,mirror:=false):
	var pt:=Vector2i(p.round())+origin
	for y in rows.size():
		var row:String=rows[y]
		for i in row.length():
			var key:=row[i]
			if key=="." or key==" ": continue
			var dst:=pt+Vector2i(row.length()-i-1 if mirror else i,y)
			if bounds.has_point(dst): img.set_pixelv(dst,ink[key])

func line(a:Vector2,b:Vector2,key:String,width:=1):
	var d:=b-a
	var n:=maxi(1,ceili(maxf(absf(d.x),absf(d.y))))
	var off:=Vector2.ONE*floorf(width*.5)
	for i in n+1:
		var v:=a.lerp(b,float(i)/n)
		if width==1: dot(v,key)
		else: box(v-off,width,width,key)

func glint(p:Vector2,size:int,core:String,light:String):
	box(p-Vector2(size,0),size*2+1,1,light)
	box(p-Vector2(0,size),1,size*2+1,light)
	dot(p,core)
