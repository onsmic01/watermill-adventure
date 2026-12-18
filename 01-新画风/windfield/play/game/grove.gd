extends Node3D
const River=preload("res://river.gd")
const Flowers=preload("res://wildflowers.gd")
const SHADE_SCALE=8
var shade:=Image.create(2304,1536,false,Image.FORMAT_R8)
var trees:Array[Vector3]=[]
var flower_patches:Array=Flowers.PATCHES.duplicate(true)
const WIND_TREE=Vector2(73.,-31.5)
const ROCK=Vector2(130.,-11.3)
var terrain:Node3D
var stone_mat:ShaderMaterial
var mat:=ShaderMaterial.new()

func populate(land:Node3D,materials:Array):
	terrain=land
	mat.shader=preload("res://foliage.gdshader")
	mat.set_shader_parameter("windmap",preload("res://wind.png"))
	plant(preload("res://oak.glb"),Vector2(.6,11.8),1.1,5.5)
	plant(preload("res://fern.glb"),Vector2(-1.3,13.2),1.25)
	plant(preload("res://plumes.glb"),Vector2(-9.3,8.8),1.06)
	var bank:=River.section(10.)
	plant(preload("res://willow.glb"),Vector2(bank.x-bank.y-1.8,10.),1.15,5.4)
	var edge:=River.section(12.)
	plant(preload("res://cattail.glb"),Vector2(edge.x+edge.y+.14,12.),1.12)
	# Two independent landmarks. Leave the intervening slope open.
	plant(preload("res://windswept.glb"),WIND_TREE,.97,5.4,Vector2(2.1,-.4))
	plant(preload("res://outcrop.glb"),ROCK,1.38,0.,Vector2.ZERO,true)
	var texture:=ImageTexture.create_from_image(shade)
	for m in materials: m.set_shader_parameter("shade_map",texture)

func plant(scene:PackedScene,p:Vector2,s:float,width:=0.,shade_offset:=Vector2.ZERO,stone:=false):
	var obj:=scene.instantiate() as Node3D
	add_child(obj)
	obj.position=terrain.point(p)-Vector3.UP*.065
	obj.scale=Vector3.ONE*s
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=mat
		if stone:
			if not stone_mat:
				stone_mat=mat.duplicate()
				stone_mat.set_shader_parameter("breeze",0.)
			mesh.material_override=stone_mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if width>0:
		trees.append(Vector3(p.x,p.y,width))
		stamp(p+shade_offset+Vector2(1.35,.62),width*.61,width*.46,.84)
	stamp(p,.86,.65,.69)

func animate(p:Vector2,time:float,gust:float):
	mat.set_shader_parameter("clock",time)
	mat.set_shader_parameter("breeze",gust)
	var player:Vector3=terrain.point(p)+Vector3.UP*1.2
	mat.set_shader_parameter("player",player)
	stone_mat.set_shader_parameter("player",player)
	stone_mat.set_shader_parameter("clock",time)

func stamp(center:Vector2,rx:float,ry:float,strength:float):
	var c:=(center+Vector2(96,96))*SHADE_SCALE
	var sx:=rx*SHADE_SCALE
	var sy:=ry*SHADE_SCALE
	for j in range(maxi(0,int(c.y-sy)),mini(shade.get_height(),ceili(c.y+sy))):
		for i in range(maxi(0,int(c.x-sx)),mini(shade.get_width(),ceili(c.x+sx))):
			var d:=Vector2((i-c.x)/sx,(j-c.y)/sy).length_squared()
			var value:=strength*(1.-smoothstep(.39,1.,d))
			if value>shade.get_pixel(i,j).r: shade.set_pixel(i,j,Color(value,0,0))

func slide(p:Vector2)->Vector2:
	# Only the solid core of the outcrop blocks movement.
	var axes:=Vector2(1.04,.74)
	var d:=(p-ROCK)/axes
	if d.length_squared()<1.:
		return ROCK+axes*(d.normalized() if d!=Vector2.ZERO else Vector2.RIGHT)
	for tree in trees:
		var root:=Vector2(tree.x,tree.y)
		var radius:=tree.z*.05+.22
		if p.distance_squared_to(root)<radius*radius:
			return root+(p-root).normalized()*radius
	return p

