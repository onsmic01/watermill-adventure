extends Sprite2D
const Ink=preload("res://logic/pixel_ink.gd")
const WOOD={"#":"382432","p":"5c3630","d":"834732","m":"ae5e36","w":"cf8246",
	"t":"e6a65b","s":"f8c985","g":"ffe0a4","x":"855947","k":"513639","l":"ac7860"}
var pixels:=Ink.new(Vector2i(94,68),Vector2i(40,34),WOOD)
var spin:=0.
var last:=-1
var edge:Array=[]
var hub:Array=[]

func _ready():
	offset=Vector2(7,0)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://logic/pixel_filter.gdshader")
	material=mat
	for x in range(-30,31):
		for y in range(-30,31):
			var v:=Vector2(x,y)
			var dist:=v.length()
			if dist>=22.5 and dist<=30.:
				var palette:="stwm" if dist<28 else "gstm"
				var light:=int(clampf(2.+(x*.032+y*.038),0.,3.))
				var tint:=palette[light]
				if dist<24. or dist>28.95: tint="#"
				elif dist<25.5: tint="d"
				edge.append([v,tint])
			if dist<=7.5:
				var tint:="#"
				if dist<6.5: tint="w" if y<0 else "d"
				if dist<5: tint="s" if y<0 else "m"
				if dist<4.: tint="p"
				if dist<3.: tint="l" if y<0 else "x"
				hub.append([v,tint])
	paint()
	texture=ImageTexture.create_from_image(pixels.img)

func turn(t:float):
	var frame:=int(t*20.)
	if last==frame: return
	spin=frame*.0195
	last=frame
	paint()
	texture.update(pixels.img)

func paint():
	pixels.clear()
	var back:=Vector2(12,-2)
	for point in edge:
		pixels.dot(back+point[0],"p" if point[1]=="#" else "d")
	for i in 12:
		var v:=Vector2.from_angle(i*PI/6+spin)
		pixels.line(back,back+v*25.,"p",4)
		var tip:=v*27.
		pixels.line(tip,tip+back,"#",6)
		pixels.line(tip,tip+back,"m",4)
		pixels.line(tip+Vector2.UP,tip+back+Vector2.UP,"s")
	for i in 12:
		var v:=Vector2.from_angle(i*PI/6+spin)
		pixels.line(v*5,v*25,"#",5)
		pixels.line(v*5,v*25,"d",3)
		pixels.line(v*6-Vector2.ONE,v*24-Vector2.ONE,"w")
	for point in edge: pixels.dot(point[0],point[1])
	for i in 12:
		var v:=Vector2.from_angle((i+.5)*PI/6+spin)
		pixels.line(v*23,v*29,"p")
		pixels.line(v*24+v.orthogonal(),v*28+v.orthogonal(),"w")
		pixels.stamp(Vector2.from_angle(i*PI/6+spin)*26.-Vector2.ONE,["sk","kp"])
	for point in hub: pixels.dot(point[0],point[1])
	pixels.line(Vector2(-3,-1),Vector2(1,-2),"s")
