extends Node2D
const MAP=preload("res://assets/environment/jiangnan_wide.png")
const SIZE=Vector2(8360,2823)
const LIGHT_SIZE=Vector2i(2090,706)
const PLAZA=Vector2(5836,1180)
# 分区共用世界坐标与光照图，单张纹理宽度不超过 5016。
const AREAS=[
	Rect2(0,0,5016,1882),Rect2(5016,0,3344,1882),
	Rect2(0,1882,3344,941),Rect2(3344,1882,3344,941),Rect2(6688,1882,1672,941)]
const TEXTURES=[MAP,preload("res://assets/environment/jiangnan_east.png"),
	preload("res://assets/environment/jiangnan_silk.png"),
	preload("res://assets/environment/jiangnan_kiln.png"),
	preload("res://assets/environment/jiangnan_music.png")]
# 旧画布底边的两处半截屋脊在扩图后落到了路中央，沿同一岸线续铺。
var textures:=TEXTURES.duplicate()
func connect_quay():
	var bank:Image=MAP.get_image()
	for span in [Vector2i(1390,1950),Vector2i(3040,3540)]:
		var width:int=span.y-span.x
		bank.blit_rect(bank.get_region(Rect2i(span.y+12,1660,width,222)),Rect2i(0,0,width,222),Vector2i(span.x,1660))
	textures[0]=ImageTexture.create_from_image(bank)

# 东区截到南岸路面，桥头与旧街共用同一水位。
func texture_area(i:int)->Rect2:
	var size:Vector2=TEXTURES[i].get_size()
	if i==1: size.y=896
	return Rect2(Vector2.ZERO,size)

const LAMPS=[
	Vector2(5490,980),Vector2(6186,980),Vector2(5490,1296),Vector2(6186,1296),
	Vector2(5790,237),Vector2(6256,237),Vector2(7585,380),Vector2(7860,380),
	Vector2(6620,1203),Vector2(6865,1203),Vector2(7130,1182),Vector2(7370,1182),
	Vector2(7510,1182),Vector2(7705,1182),Vector2(8000,1182),Vector2(8200,1182),
	Vector2(780,2354),Vector2(892,2354),Vector2(1858,2378),Vector2(2040,2378),
	Vector2(2194,2378),Vector2(2330,2378),Vector2(2580,2354),Vector2(4168,2364),
	Vector2(4288,2364),Vector2(4837,2350),Vector2(5100,2350),Vector2(5392,2350),
	Vector2(5802,2350),Vector2(5920,2364),Vector2(6332,2414),Vector2(7494,2280),
	Vector2(7558,2280),Vector2(7867,2416),Vector2(8106,2416),
	Vector2(98,575), Vector2(254,575), Vector2(393,257), Vector2(611,344),
	Vector2(727,455), Vector2(865,455), Vector2(1040,567), Vector2(1235,567),
	Vector2(1215,201), Vector2(1453,201), Vector2(1786,332), Vector2(1779,586),
	Vector2(2135,178), Vector2(2334,310), Vector2(2445,188), Vector2(2806,188),
	Vector2(2877,336), Vector2(3480,460), Vector2(3586,400), Vector2(3893,318),
	Vector2(4050,263), Vector2(4314,263), Vector2(4470,318), Vector2(4779,400),
	Vector2(4870,460), Vector2(255,1281), Vector2(434,1263), Vector2(604,1281),
	Vector2(756,1261), Vector2(790,1182), Vector2(881,1182), Vector2(910,1261),
	Vector2(993,1266), Vector2(1216,1266), Vector2(2063,1262), Vector2(2138,1183),
	Vector2(2205,1192), Vector2(2543,1259), Vector2(2790,1127), Vector2(3288,1265),
	Vector2(3437,1268), Vector2(3785,1268), Vector2(3922,1144), Vector2(4135,1106),
	Vector2(4222,1106), Vector2(4414,1106), Vector2(4502,1106), Vector2(4137,1239),
	Vector2(4498,1239), Vector2(4740,1268), Vector2(5004,1268),
]
const WINDOWS=[
	Vector2(1340,240), Vector2(2545,208), Vector2(2700,201), Vector2(2980,365),
	Vector2(3972,310), Vector2(4180,300), Vector2(4384,310), Vector2(354,1151),
	Vector2(1113,1289), Vector2(1340,1152), Vector2(1972,1292), Vector2(2637,1292),
	Vector2(2849,1279), Vector2(2869,1137), Vector2(3287,1294), Vector2(3838,1299),
	Vector2(4316,1121), Vector2(4316,1286), Vector2(4834,1163), Vector2(4890,1285),
]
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
	for p in LAMPS:
		spot(img,p,Vector2(101,100),0,.93)
		spot(img,p,Vector2(22,31),1,1.)
		spot(img,p+Vector2(0,110),Vector2(80,89),0,.45)
	for p in WINDOWS:
		spot(img,p,Vector2(113,115),0,.78)
		spot(img,p,Vector2(46,59),1,.38)
	for x in [125,293,495,603,1147,1285,1952,2538,2852,3282,3457,3685,3855,4135,4235,4320,4430,4920,5140,5460,6186,6610,6870,7110,7420,7700,8010,8210]:
		spot(img,Vector2(x,1646),Vector2(49,110),2,.93)
		spot(img,Vector2(x,1406),Vector2(55,63),2,.69)
	return ImageTexture.create_from_image(img)

# 以街道地面为基准。红通道为树冠投影，绿通道为檐下，蓝通道为石柱。
func shade_map()->ImageTexture:
	var img:=Image.create(LIGHT_SIZE.x,LIGHT_SIZE.y,false,Image.FORMAT_RGB8)
	for p in [Vector2(5170,1130),Vector2(6450,1130),Vector2(7290,712),Vector2(8140,716),Vector2(68,1410),Vector2(1540,1420),Vector2(1725,1410),
			Vector2(3016,1420),Vector2(3580,1415),Vector2(170,737),
			Vector2(1550,748),Vector2(2090,500),Vector2(3690,533),Vector2(4660,533)]:
		spot(img,p,Vector2(224,96),0,1.4)
		spot(img,p+Vector2(80,-23),Vector2(140,90),0,.95)
	# 用独立门面定位檐下阴影，避开柳枝、月门与巷口。
	for p in [Vector2(270,1294),Vector2(480,1294),Vector2(666,1294),
			Vector2(1010,1290),Vector2(1190,1290),Vector2(1340,1290),
			Vector2(1900,1295),Vector2(2020,1295),Vector2(2590,1290),
			Vector2(2680,1290),Vector2(2840,1290),Vector2(3280,1290),
			Vector2(3800,1290),Vector2(3920,1290),Vector2(4320,1260),
			Vector2(4810,1290),Vector2(4940,1290),Vector2(1850,320),
			Vector2(2430,323),Vector2(2670,323),Vector2(3030,328),
			Vector2(4020,264),Vector2(4180,264),Vector2(4340,264),
			Vector2(3510,470),Vector2(4850,470),Vector2(1340,216)]:
		spot(img,p,Vector2(162,101),1,1.16)
	for x in [215,445,699,990,1220,2120,2662,3460,3796,3982,4277,4634,4951]:
		img.fill_rect(Rect2i((x-14)/4,444,7,5),Color.BLUE)
	return ImageTexture.create_from_image(img)

func _ready():
	connect_quay()
	var light:=lights()
	var shade:=shade_map()
	for i in AREAS.size():
		var area:Rect2=AREAS[i]
		var surface:=ShaderMaterial.new()
		surface.shader=preload("res://logic/jiangnan.gdshader")
		surface.set_shader_parameter("lighting",light)
		surface.set_shader_parameter("shade_map",shade)
		surface.set_shader_parameter("origin",area.position)
		surface.set_shader_parameter("map_size",SIZE)
		var backdrop:=Sprite2D.new()
		backdrop.texture=textures[i]
		backdrop.region_enabled=true
		backdrop.region_rect=texture_area(i)
		backdrop.position=area.position
		backdrop.scale=area.size/backdrop.region_rect.size
		surface.set_shader_parameter("units",backdrop.scale)
		if extend_west and i==0:
			backdrop.region_rect=Rect2(-480,0,area.size.x+480,area.size.y)
			backdrop.position.x=-480
			surface.set_shader_parameter("extend_west",true)
		backdrop.centered=false
		backdrop.material=surface
		backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		backdrop.z_index=-10
		add_child(backdrop)
		surfaces.append(surface)

func tick(t:float,climate):
	for surface in surfaces:
		surface.set_shader_parameter("phase",t)
		surface.set_shader_parameter("solar",climate.sunlight())
		surface.set_shader_parameter("night",climate.night)
		surface.set_shader_parameter("gold",climate.gold)
		surface.set_shader_parameter("sky",climate.sky)
		surface.set_shader_parameter("morning",climate.hour<12.)
