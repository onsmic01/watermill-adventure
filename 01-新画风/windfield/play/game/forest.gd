extends RefCounted
# A grove, bda66e6. Fixed world units per art pixel, independent of character scale.
const FIRST_EDITION_UNIT=Vector2(cos(deg_to_rad(42.)),1.)*(2.986/176.)
const HEIGHT_FACTOR=1.5
const ART=[
    [preload("res://forest/oak1.png"),Vector2(891,2030),Vector2(1864,2204)],
    [preload("res://forest/oak2.png"),Vector2(923,1989),Vector2(1923,2149)],
    [preload("res://forest/oak3.png"),Vector2(564,1954),Vector2(1997,2107)],
    [preload("res://forest/oak4.png"),Vector2(1016,1924),Vector2(2148,2109)],
    [preload("res://forest/oak5.png"),Vector2(1059,2045),Vector2(1826,2227)],
    [preload("res://forest/oak6.png"),Vector2(1053,2060),Vector2(2171,2245)],
    [preload("res://forest/oak7.png"),Vector2(743,2139),Vector2(1618,2286)],
    [preload("res://forest/oak8.png"),Vector2(1167,1949),Vector2(2066,2138)],
    [preload("res://forest/oak9.png"),Vector2(777,2077),Vector2(1954,2250)],
    [preload("res://forest/oak10.png"),Vector2(1044,2026),Vector2(2097,2214)],
]
# Hand placed west of the town approach. X, Z, art index (1–10 oak), scale.
const GLADE=Vector2(91,-102)
const SOUTH=Vector2(92,-73)
const ROOTS=[
	# Northern crest and two shoulders
	[73,-146,7,.95],[89,-142,2,1.0],[108,-145,9,.97],[120,-138,4,1.0],
	[56,-133,8,1.0],[66,-128,5,.91],[83,-130,4,.94],[96,-124,6,1.0],
	[112,-131,1,.93],[125,-122,8,.97],[78,-116,3,.9],
	# Western crescent
	[51,-117,10,1.0],[64,-112,7,.96],[56,-103,2,.9],[73,-99,9,.95],
	[55,-90,3,.91],[67,-84,1,.97],[61,-79,6,.96],[79,-81,2,1.0],
	# Eastern side, break at Z -99
	[107,-114,5,.95],[120,-111,9,.94],[112,-107,8,.9],
	[122,-88,4,.94],[108,-87,10,1.0],[131,-82,7,.91],[104,-74,5,1.0],
	# South-facing spur, open lane west of this group
	[115,-76,6,.92],[125,-70,9,1.0],[108,-67,3,.93],[118,-62,7,.94],
	[133,-72,1,.92],
	# Inner fringe
	[86,-122,10,.89],[68,-137,8,.92],[59,-96,4,.88],[117,-82,2,.88],
	# Outer edge in the same planting coordinates. Keep west and east gates clear.
	[43,-113,2,.92],[47,-125,5,.96],[77,-140,3,.87],[59,-146,9,.93],
	[70,-155,1,.89],[82,-153,6,.97],[97,-155,8,.94],[116,-153,3,.91],
	[128,-144,7,.96],[122,-129,10,.9],[135,-119,4,.98],[145,-111,2,.88],
	[142,-92,9,.92],[146,-79,6,.95],[141,-66,5,.89],[131,-58,10,.93],
	[118,-51,4,.89],[102,-55,1,.95],[97,-65,8,.88],
	[80,-68,5,.98],[70,-61,3,.91],[54,-69,9,.94],[46,-80,6,.92],
	[41,-95,1,.91],
	# Stagger the northern edge below the ford and the fork.
	[89,-135,6,.94],[105,-123,3,.91],
	# Two crowns in the open centre, north of the walking trail.
	[87,-106,7,.93],[99,-98,4,.96]
]
const VIEW=Vector2(93,-140)
# Retain the original planting plan as the fixed reference for both maps and the scene.
static func root_at(spot:Array)->Vector2:
	var offset:=(Vector2(spot[0],spot[1])-GLADE)*1.30
	# Preserve the previous northern stretch before scaling the entire grove.
	if offset.y<0.: offset.y*=1.30
	return GLADE+offset*1.50+Vector2.UP*38.

const NORTH_LIMIT=-240.
static func active_roots()->Array:
	return ROOTS.filter(func(spot): return root_at(spot).y>=NORTH_LIMIT)

# Position, texture, projected width, collision half-axes, horizontal mirror.
const DETAILS=[
	[Vector2(82,-106),preload("res://forest/fallen.png"),5.5,Vector2(2.45,.78),false],
	[Vector2(99,-97),preload("res://forest/stone.png"),3.6,Vector2(1.25,.98),false],
	[Vector2(114,-78),preload("res://forest/stone.png"),2.6,Vector2(.89,.71),true],
]
var materials:Array[ShaderMaterial]=[]
var trunks:Array[Vector3]=[]

func populate(grove):
	var meshes:Dictionary={}
	for spot in active_roots():
		var pos:=root_at(spot)
		var id:int=spot[2]
		var size:float=spot[3]
		var art:Array=ART[id-1]
		var pixels:Vector2=art[2]
		var anchor:Vector2=art[1]
		# Vertical sprite at the trunk. Compensate for orthographic foreshortening.
		var unit:=FIRST_EDITION_UNIT
		if not meshes.has(id):
			var quad:=QuadMesh.new()
			quad.size=pixels*unit
			quad.center_offset=Vector3((pixels.x*.5-anchor.x)*unit.x,(anchor.y-pixels.y*.5)*unit.y,0.)
			quad.subdivide_width=6
			quad.subdivide_depth=10
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://forest.gdshader")
			mat.set_shader_parameter("art",art[0])
			mat.set_shader_parameter("sprite_rect",Vector4(quad.center_offset.x,quad.center_offset.y,quad.size.x,quad.size.y))
			mat.set_shader_parameter("windmap",preload("res://wind.png"))
			materials.append(mat)
			quad.material=mat
			meshes[id]=quad
		var tree:=MeshInstance3D.new()
		tree.mesh=meshes[id]
		tree.position=grove.terrain.point(pos)
		tree.scale=Vector3(size,size*HEIGHT_FACTOR,size)
		tree.extra_cull_margin=2.
		tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grove.add_child(tree)
		var radius:=pixels.x*unit.x*size*.43
		var offset:=(pixels.x*.5-anchor.x)*unit.x*size
		grove.stamp(pos+Vector2(offset+2.,1.),radius,radius*.83,.81)
		grove.stamp(pos,2.15,1.65,.93)
		var core:=.95
		grove.tree_parts(tree,core)
		trunks.append(Vector3(pos.x,pos.y,core*size+.34))

	for detail in DETAILS:
		add_detail(grove,detail)

func add_detail(grove,detail:Array):
	var pos:Vector2=detail[0]
	var image:Texture2D=detail[1]
	var width:float=detail[2]
	var axes:Vector2=detail[3]
	var quad:=QuadMesh.new()
	quad.size=Vector2(width,width*image.get_height()/image.get_width())
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://forest.gdshader")
	mat.set_shader_parameter("art",image)
	mat.set_shader_parameter("sprite_rect",Vector4(0.,0.,quad.size.x,quad.size.y))
	materials.append(mat)
	mat.set_shader_parameter("windmap",preload("res://wind.png"))
	quad.material=mat
	var prop:=MeshInstance3D.new()
	prop.mesh=quad
	prop.rotation_degrees.x=-48.
	prop.position=grove.terrain.point(pos)+Vector3.UP*quad.size.y*.115
	if detail[4]: prop.scale.x=-1.
	prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grove.add_child(prop)
	grove.stamp(pos,axes.x*1.16,axes.y*1.32,.95)

func animate(player:Vector3,time:float,gust:float):
	for mat in materials:
		mat.set_shader_parameter("player",player)
		mat.set_shader_parameter("clock",time)
		mat.set_shader_parameter("breeze",gust)

func slide(p:Vector2)->Vector2:
	if not Rect2(-12,NORTH_LIMIT-3.,215,-25.-NORTH_LIMIT).has_point(p): return p
	for tree in trunks:
		var delta:=p-Vector2(tree.x,tree.y)
		if delta.length_squared()<tree.z*tree.z:
			return Vector2(tree.x,tree.y)+(delta.normalized() if delta!=Vector2.ZERO else Vector2.RIGHT)*tree.z
	for detail in DETAILS:
		var axes:Vector2=detail[3]
		var angle:=.41 if detail[1]==preload("res://forest/fallen.png") else 0.
		var delta:Vector2=(p-detail[0]).rotated(-angle)/axes
		if delta.length_squared()<1.:
			var edge:=delta.normalized() if delta!=Vector2.ZERO else Vector2.DOWN
			return detail[0]+(edge*axes).rotated(angle)
	return p
