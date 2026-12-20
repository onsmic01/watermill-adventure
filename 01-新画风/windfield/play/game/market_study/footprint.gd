extends RefCounted
# Foot-contact contours in the approved paintings. Top edges close the
# hidden back wall. Door treads, ramp, gallery and terrace are recessed.
const OUTLINES=[
 [122,765,201,792,216,780,364,837,371,855,438,883,458,870,551,906,558,934,662,966,662,978,691,989,733,940,820,974,778,1023,805,1036,816,1018,1072,847,1164,883,908,1054,940,1081,1310,794,1310,744,598,458,122,732],
 [64,1069,75,1092,100,1121,150,1159,200,1183,264,1203,301,1239,361,1219,410,1134,463,1090,673,1011,735,1091,790,1076,790,995,825,987,867,1014,916,997,876,915,1048,857,1094,928,1146,910,1146,866,1176,836,1192,810,1192,693,1157,602,1080,547,930,504,755,498,596,548,488,652,450,793,286,810,147,865,72,952],
 [142,965,357,1154,357,1174,395,1205,412,1199,453,1234,555,1200,579,1221,623,1210,578,1134,735,1083,790,1156,837,1141,837,1091,907,1099,975,1093,1025,1082,1075,1061,1100,1044,1126,1016,1137,986,1137,925,1072,867,1072,758,774,556,142,916],
 [161,841,235,893,235,1071,278,1080,359,1138,367,1160,400,1170,416,1145,350,1080,290,1007,484,947,517,975,555,1003,624,1108,647,1085,659,1106,708,1097,647,1015,795,966,857,1049,887,1039,890,1006,970,991,1000,967,1158,923,1158,850,789,573,158,772]
]
var border:=PackedVector2Array()

func install(shop):
	var xy=OUTLINES[shop.kind]
	for i in range(0,xy.size(),2):
		var px=Vector2(xy[i],xy[i+1])
		border.append((px-shop.origin)*Vector2(shop.unit,shop.unit/shop.S))
	# Keep upper-level railings and furniture. Ground-level solid walls use
	# the identical polygon in physics and in the field walking controller.
	for node in shop.shell.get_children():
		if node is StaticBody3D and node.has_meta("wall"):
			shop.shell.remove_child(node)
			node.free()
	var pieces=Geometry2D.decompose_polygon_in_convex(border)
	assert(not pieces.is_empty())
	var body=StaticBody3D.new()
	body.name="Foundation"
	for poly in pieces:
		var points=PackedVector3Array()
		for v in poly:
			points.append(Vector3(v.x,0.,v.y))
			points.append(Vector3(v.x,3.1,v.y))
		var solid=ConvexPolygonShape3D.new()
		solid.points=points
		var hit=CollisionShape3D.new()
		hit.shape=solid
		body.add_child(hit)
	shop.shell.add_child(body)

func contains(delta:Vector2)->bool:
	return Geometry2D.is_point_in_polygon(delta,border)

