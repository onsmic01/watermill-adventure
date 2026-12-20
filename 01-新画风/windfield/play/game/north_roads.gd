extends RefCounted

const ROUTES=[
	# 林东路口经曲谷到北境
	[Vector2(190,-113),Vector2(187,-117),Vector2(185,-121),Vector2(187,-146),Vector2(186,-151),
	 Vector2(183,-156),Vector2(176,-163),Vector2(173,-168),Vector2(171,-178),Vector2(168,-187),
	 Vector2(168,-198),Vector2(166,-203),Vector2(166,-227),Vector2(165,-233),Vector2(160,-239),
	 Vector2(139,-260),Vector2(133,-265),Vector2(124,-268),Vector2(122,-270),Vector2(122,-275),
	 Vector2(128,-286),Vector2(129,-298),Vector2(124,-308),Vector2(123,-324),Vector2(121,-331),
	 Vector2(123,-339),Vector2(128,-345),Vector2(138,-350),Vector2(153,-366),Vector2(154,-371),
	 Vector2(154,-380),Vector2(154,-387),Vector2(152,-392),Vector2(140,-405),Vector2(146,-414),
	 Vector2(159,-427),Vector2(164,-431),Vector2(170,-432)],
	# 西行至北浅滩
	[Vector2(139,-260),Vector2(130,-249),Vector2(124,-238),Vector2(118,-232),Vector2(110,-231),
	 Vector2(99,-237),Vector2(91,-247),Vector2(87,-253),Vector2(82,-254),Vector2(66,-254),
	 Vector2(66,-278),Vector2(65,-284),Vector2(60,-294),Vector2(51,-304),Vector2(51,-327),
	 Vector2(47,-339),Vector2(47,-361),Vector2(43,-369),Vector2(33,-370),Vector2(27,-369)],
	# 跌水上游
	[Vector2(51,-327),Vector2(45,-325),Vector2(35,-325)],
	# 浅滩至山脊
	[Vector2(27,-369),Vector2(35,-373),Vector2(37,-376),Vector2(38,-380),Vector2(40,-385),
	 Vector2(39,-389),Vector2(38,-392),Vector2(34,-395),Vector2(34,-399),Vector2(32,-403),
	 Vector2(28,-407),Vector2(23,-410),Vector2(16,-410),Vector2(10,-407)],
	# 山脊至西坡
	[Vector2(23,-410),Vector2(12,-398),Vector2(9,-385),Vector2(6,-380),Vector2(-2,-373),
	 Vector2(-9,-372),Vector2(-6,-366),Vector2(-6,-360),Vector2(-21,-344),Vector2(-28,-334),
	 Vector2(-33,-323),Vector2(-33,-303)],
	# 湖岸至高原
	[Vector2(166,-203),Vector2(174,-208),Vector2(191,-213),Vector2(206,-215),Vector2(212,-219),
	 Vector2(222,-223),Vector2(263,-227),Vector2(283,-250),Vector2(299,-266),Vector2(302,-270),
	 Vector2(304,-278),Vector2(307,-285),Vector2(306,-289),Vector2(301,-291),Vector2(289,-290),
	 Vector2(278,-295),Vector2(269,-297),Vector2(264,-301),Vector2(259,-304),Vector2(254,-308),
	 Vector2(248,-320),Vector2(240,-329),Vector2(256,-345),Vector2(258,-349),Vector2(259,-354),
	 Vector2(270,-363)],
	# 湖背山口
	[Vector2(129,-298),Vector2(135,-297),Vector2(145,-297),Vector2(156,-304),Vector2(162,-305),
	 Vector2(168,-304),Vector2(174,-299),Vector2(176,-294),Vector2(180,-290),Vector2(185,-289),
	 Vector2(192,-290),Vector2(198,-293),Vector2(217,-312),Vector2(224,-315),Vector2(240,-329)],
	# 湖心洲沙脊
	[Vector2(206,-215),Vector2(205,-219),Vector2(207,-222),Vector2(210,-225),Vector2(214,-228),
	 Vector2(217,-231),Vector2(219,-234),Vector2(220,-237),Vector2(221,-240),Vector2(222,-243),
	 Vector2(224,-246),Vector2(227,-249),Vector2(230,-252),Vector2(233,-255),Vector2(236,-258)],
]
const WIDTHS=[2.05,1.7,1.35,1.45,1.38,1.8,1.57,1.13]
const ORIGIN=Vector2(-64,-448)
const DENSITY=4.
static var mask:Image

# One distance field for terrain, blades, both maps and footsteps.
static func bake()->ImageTexture:
	mask=Image.create(1664,1408,false,Image.FORMAT_R8)
	for i in ROUTES.size():
		var route:Array=ROUTES[i]
		for j in range(1,route.size()):
			var a:Vector2=(route[j-1]-ORIGIN)*DENSITY
			var b:Vector2=(route[j]-ORIGIN)*DENSITY
			var half_width:float=WIDTHS[i]
			var margin:=Vector2.ONE*(half_width+1.)*DENSITY
			var lo:=(a.min(b)-margin).floor().max(Vector2.ZERO)
			var hi:=(a.max(b)+margin).ceil().min(Vector2(mask.get_size()))
			for y in range(int(lo.y),int(hi.y)):
				for x in range(int(lo.x),int(hi.x)):
					var p:=Vector2(x+.5,y+.5)
					var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))/DENSITY
					var value:=clampf(.5+(half_width-d)*.5,0.,1.)
					if value>mask.get_pixel(x,y).r: mask.set_pixel(x,y,Color(value,0,0))
	return ImageTexture.create_from_image(mask)

static func paved(at:Vector2)->bool:
	var p:=Vector2i(((at-ORIGIN)*DENSITY).floor())
	return mask!=null and Rect2i(Vector2i.ZERO,mask.get_size()).has_point(p) and mask.get_pixelv(p).r>.54
