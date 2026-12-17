extends Node2D
const Grid=preload("res://logic/jiangnan_grid.gd")
const SIZE=Grid.SIZE
const LIGHT_SIZE=Vector2i(2090,706)
const PLAZA=Vector2(5836,1180)

func points(field:StringName)->PackedVector2Array:
	var result:=PackedVector2Array()
	for i in Grid.BLOCKS.size():
		for point in Grid.BLOCKS[i].get(field):
			result.append(Grid.origin(i)+point)
	return result

var extend_west:=false
var surfaces:Array[ShaderMaterial]=[]

func spot(img:Image,at:Vector2,radii:Vector2,channel:int,weight:float):
	var center:=at/4.0
	var radius:=radii/4.0
	var bounds:=Rect2i((center-radius).floor(),(radius*2+Vector2.ONE*2).ceil()).intersection(Rect2i(Vector2i.ZERO,LIGHT_SIZE))
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var d:=((Vector2(x+.5,y+.5)-center)/radius).length()
			if d>=1: continue
			var value:=img.get_pixel(x,y)
			value[channel]=minf(1.,value[channel]+weight*(1.-smoothstep(.0,1.,d)))
			img.set_pixel(x,y,value)

func lights()->ImageTexture:
	# RGB stores diffuse spill, lamp cores and their separate river reflections.
	var img:=Image.create(LIGHT_SIZE.x,LIGHT_SIZE.y,false,Image.FORMAT_RGB8)
	for p in points("lamps"):
		spot(img,p,Vector2(101,100),0,.93)
		spot(img,p,Vector2(22,31),1,1.)
		spot(img,p+Vector2(0,110),Vector2(80,89),0,.45)
	for p in points("windows"):
		spot(img,p,Vector2(113,115),0,.78)
		spot(img,p,Vector2(46,59),1,.38)
	for x in [125,293,495,603,1147,1285,1952,2538,2852,3282,3457,3685,3855,4135,4235,4320,4430,4920,5140,5460,6186,6610,6870,7110,7420,7700,8010,8210]:
		spot(img,Vector2(x,1646),Vector2(49,110),2,.93)
		spot(img,Vector2(x,1406),Vector2(55,63),2,.69)
	return ImageTexture.create_from_image(img)

# 以街道地面为基准。红通道为树冠投影，绿通道为檐下，蓝通道为石柱。
func shade_map()->ImageTexture:
	var img:=Image.create(LIGHT_SIZE.x,LIGHT_SIZE.y,false,Image.FORMAT_RGB8)
	for p in points("trees"):
		spot(img,p,Vector2(224,96),0,1.4)
		spot(img,p+Vector2(80,-23),Vector2(140,90),0,.95)
	# 用独立门面定位檐下阴影，避开柳枝、月门与巷口。
	for p in points("eaves"):
		spot(img,p,Vector2(162,101),1,1.16)
	for x in [215,445,699,990,1220,2120,2662,3460,3796,3982,4277,4634,4951]:
		img.fill_rect(Rect2i((x-14)/4,444,7,5),Color.BLUE)
	return ImageTexture.create_from_image(img)

func _ready():
	var light:=lights()
	var shade:=shade_map()
	for i in Grid.BLOCKS.size():
		var area:=Rect2(Grid.origin(i),Grid.TILE)
		var surface:=ShaderMaterial.new()
		surface.shader=preload("res://logic/jiangnan.gdshader")
		surface.set_shader_parameter("lighting",light)
		surface.set_shader_parameter("shade_map",shade)
		surface.set_shader_parameter("origin",area.position)
		surface.set_shader_parameter("map_size",SIZE)
		var backdrop:=Sprite2D.new()
		backdrop.texture=Grid.BLOCKS[i].texture
		backdrop.name=backdrop.texture.resource_path.get_file().get_basename()
		backdrop.region_enabled=true
		backdrop.region_rect=Rect2(Vector2.ZERO,Grid.TILE)
		backdrop.position=area.position
		backdrop.scale=area.size/backdrop.region_rect.size
		surface.set_shader_parameter("units",backdrop.scale)
		if extend_west and i%Grid.COLS==0 and i<Grid.COLS*2:
			backdrop.region_rect=Rect2(-480,0,area.size.x+480,area.size.y)
			backdrop.position.x=-480
			surface.set_shader_parameter("extend_west",true)
		backdrop.centered=false
		backdrop.material=surface
		backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		backdrop.z_index=-10
		add_child(backdrop)
		surfaces.append(surface)
		# 主游戏用同一张纹理与光照遮住穿门人物，保留微弱轮廓便于定位。
		var outline:PackedVector2Array=Grid.BLOCKS[i].foreground
		if extend_west and not outline.is_empty():
			var front:=Polygon2D.new()
			front.texture=backdrop.texture
			front.polygon=outline
			front.uv=outline
			front.position=area.position
			front.material=surface
			front.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			front.color.a=.83
			front.z_as_relative=false
			front.z_index=101
			add_child(front)

func tick(t:float,climate):
	for surface in surfaces:
		surface.set_shader_parameter("phase",t)
		surface.set_shader_parameter("solar",climate.sunlight())
		surface.set_shader_parameter("night",climate.night)
		surface.set_shader_parameter("gold",climate.gold)
		surface.set_shader_parameter("sky",climate.sky)
		surface.set_shader_parameter("morning",climate.hour<12.)
