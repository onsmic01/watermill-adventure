extends Node2D
const MAP=preload("res://assets/environment/jiangnan.png")
const LAMPS=[Vector2(391,321),Vector2(466,242),Vector2(533,251),Vector2(871,318),Vector2(1118,186),Vector2(1616,324)]
const WINDOWS=[Vector2(300,351),Vector2(965,351),Vector2(1177,338),Vector2(1197,196),Vector2(1615,353)]
var surface:=ShaderMaterial.new()

func spot(img:Image,at:Vector2,radii:Vector2,channel:int,weight:float):
	var center:=at/4.0
	var radius:=radii/4.0
	var bounds:=Rect2i((center-radius).floor(),(radius*2+Vector2.ONE*2).ceil()).intersection(Rect2i(0,0,418,236))
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var d:=((Vector2(x+.5,y+.5)-center)/radius).length()
			if d>=1: continue
			var value:=img.get_pixel(x,y)
			value[channel]=minf(1.,value[channel]+weight*(1.-smoothstep(.0,1.,d)))
			img.set_pixel(x,y,value)

func lights()->ImageTexture:
	# RGB stores diffuse spill, lamp cores and their separate river reflections.
	var img:=Image.create(418,236,false,Image.FORMAT_RGB8)
	for p in LAMPS:
		spot(img,p,Vector2(101,100),0,.93)
		spot(img,p,Vector2(22,31),1,1.)
		spot(img,p+Vector2(0,110),Vector2(80,89),0,.45)
	for p in WINDOWS:
		spot(img,p,Vector2(113,115),0,.78)
		spot(img,p,Vector2(46,59),1,.38)
	for x in [280,866,1180,1610]:
		spot(img,Vector2(x,705),Vector2(49,110),2,.93)
		spot(img,Vector2(x,465),Vector2(55,63),2,.69)
	return ImageTexture.create_from_image(img)

func _ready():
	surface.shader=preload("res://logic/jiangnan.gdshader")
	surface.set_shader_parameter("lighting",lights())
	var backdrop:=Sprite2D.new()
	backdrop.texture=MAP
	backdrop.centered=false
	backdrop.material=surface
	backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.z_index=-10
	add_child(backdrop)
func tick(t:float,climate):
	surface.set_shader_parameter("phase",t)
	surface.set_shader_parameter("night",climate.night)
	surface.set_shader_parameter("gold",climate.gold)
	surface.set_shader_parameter("sky",climate.sky)
	surface.set_shader_parameter("morning",climate.hour<12.)
