extends Node3D
const River=preload("res://river.gd")
const Flowers=preload("res://wildflowers.gd")
const ACTOR_CENTER:=Vector3.UP*1.47
const SHADE_SCALE=8
const SHADE_ORIGIN=Vector2(96,256)
var shade:=Image.create(480*SHADE_SCALE,int(SHADE_ORIGIN.y+96)*SHADE_SCALE,false,Image.FORMAT_R8)
var trees:Array[Vector3]=[]
var flower_patches:Array=Flowers.PATCHES.duplicate(true)
const WIND_TREE=Vector2(73.,-31.5)
const ROCK=Vector2(130.,-11.3)
const WAYSTONE=Vector2(149.1,-14.55)
const STONE_AXES=Vector2(2.59,1.43)
var monument:=ShaderMaterial.new()
var tree_mat:ShaderMaterial
var forest:=preload("res://forest.gd").new()
var terrain:Node3D
var study_cores:Array[Vector3]=[]
var stone_mat:ShaderMaterial
var mat:=ShaderMaterial.new()

func populate(land:Node3D,materials:Array,blades:ShaderMaterial):
	terrain=land
	mat.shader=preload("res://foliage.gdshader")
	mat.set_shader_parameter("windmap",preload("res://wind.png"))
	tree_mat=mat.duplicate()
	tree_mat.set_shader_parameter("is_tree",true)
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
	if "--rock-study" in OS.get_cmdline_user_args():
		var study=preload("res://rock_study.gd")
		for r in study.ROCKS:
			var center:Vector2=study.CENTER+Vector2(r[0],r[1])
			plant(preload("res://outcrop.glb"),center,r[2],0.,Vector2.ZERO,true)
			var node:=get_child(-1) as Node3D
			node.rotation.y=r[3]
			node.position.y-=.13*r[2]
			study_cores.append(Vector3(center.x,center.y,.59*r[2]+.15))
	var herbs:=PackedVector2Array()
	for spot in preload("res://plantings.gd").SPOTS:
		if spot[3]==null:
			flower_patches.append([spot[2],spot[6]])
		else:
			plant(spot[3],spot[2],spot[4],spot[5])
			if spot[5]==0.: herbs.append(spot[2])
	blades.set_shader_parameter("herbs",herbs)
	forest.populate(self)
	blades.set_shader_parameter("waystone_root",WAYSTONE)
	add_waystone()
	flower_patches.append_array(Flowers.ACCENTS)
	var texture:=ImageTexture.create_from_image(shade)
	for m in materials: m.set_shader_parameter("shade_map",texture)

func add_waystone():
	var sprite:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	var image:=preload("res://waystone.png")
	var unit:=Vector2(1.,1./cos(deg_to_rad(terrain.ANGLE)))/160.
	quad.size=image.get_size()*unit
	quad.center_offset.y=(1120.-image.get_height()*.5)*unit.y
	quad.subdivide_depth=37
	monument.shader=preload("res://forest.gdshader")
	monument.set_shader_parameter("waystone",true)
	monument.set_shader_parameter("art",image)
	monument.set_shader_parameter("sprite_rect",Vector4(0.,quad.center_offset.y,quad.size.x,quad.size.y))
	monument.set_shader_parameter("windmap",preload("res://wind.png"))
	quad.material=monument
	sprite.mesh=quad
	sprite.position=terrain.point(WAYSTONE)+Vector3.UP*.28
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	stamp(WAYSTONE,3.1,1.86,.97)
	stamp(WAYSTONE+Vector2(1.35,.62),3.65,1.93,.85)

func plant(scene:PackedScene,p:Vector2,s:float,width:=0.,shade_offset:=Vector2.ZERO,stone:=false):
	var obj:=scene.instantiate() as Node3D
	add_child(obj)
	obj.position=terrain.point(p)-Vector3.UP*.065
	obj.scale=Vector3.ONE*s
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=tree_mat if width>0. else mat
		if stone:
			if not stone_mat:
				stone_mat=mat.duplicate()
				stone_mat.set_shader_parameter("breeze",0.)
			mesh.material_override=stone_mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if width>0:
		trees.append(Vector3(p.x,p.y,width))
		trunk_body(obj,width*.05/s,2.8)
		stamp(p+shade_offset+Vector2(1.35,.62),width*.61,width*.46,.84)
	stamp(p,.86,.65,.69)

var fade_center:=Vector3.INF
var clearance_target:=Vector3.ZERO

func animate(p:Vector2,time:float,gust:float,dt:float):
	# Ease the soft mask independently of wind. Snap after a map jump.
	var target:Vector3=terrain.point(p)+ACTOR_CENTER
	if not fade_center.is_finite() or target.distance_squared_to(fade_center)>4.:
		fade_center=target
	else:
		fade_center=fade_center.lerp(target,1.-exp(-dt*15.))
	clearance_target=target+(fade_center-target).limit_length(.36)*.42
	mat.set_shader_parameter("clock",time)
	mat.set_shader_parameter("breeze",gust)
	var player:=clearance_target
	forest.animate(player,time,gust)
	monument.set_shader_parameter("player",player)
	monument.set_shader_parameter("clock",time)
	tree_mat.set_shader_parameter("player",player)
	tree_mat.set_shader_parameter("clock",time)
	tree_mat.set_shader_parameter("breeze",gust)
	mat.set_shader_parameter("player",player)
	stone_mat.set_shader_parameter("player",player)
	stone_mat.set_shader_parameter("clock",time)

func stamp(center:Vector2,rx:float,ry:float,strength:float):
	var c:=(center+SHADE_ORIGIN)*SHADE_SCALE
	var sx:=rx*SHADE_SCALE
	var sy:=ry*SHADE_SCALE
	for j in range(maxi(0,int(c.y-sy)),mini(shade.get_height(),ceili(c.y+sy))):
		for i in range(maxi(0,int(c.x-sx)),mini(shade.get_width(),ceili(c.x+sx))):
			var d:=Vector2((i-c.x)/sx,(j-c.y)/sy).length_squared()
			var value:=strength*(1.-smoothstep(.39,1.,d))
			if value>shade.get_pixel(i,j).r: shade.set_pixel(i,j,Color(value,0,0))

func slide(p:Vector2)->Vector2:
	var local:=(p-WAYSTONE).rotated(-.28)/STONE_AXES
	if local.length_squared()<1.:
		var edge:=local.normalized() if local!=Vector2.ZERO else Vector2.DOWN
		return WAYSTONE+(edge*STONE_AXES).rotated(.28)
	# Only the solid core of the outcrop blocks movement.
	var axes:=Vector2(1.04,.74)
	var d:=(p-ROCK)/axes
	if d.length_squared()<1.:
		return ROCK+axes*(d.normalized() if d!=Vector2.ZERO else Vector2.RIGHT)
	for core in study_cores:
		var base:=Vector2(core.x,core.y)
		if p.distance_to(base)<core.z:
			return base+(base.direction_to(p) if p!=base else Vector2.RIGHT)*core.z
	for tree in trees:
		var root:=Vector2(tree.x,tree.y)
		var radius:=tree.z*.05+.22
		if p.distance_squared_to(root)<radius*radius:
			return root+((p-root).normalized() if p!=root else Vector2.RIGHT)*radius
	return forest.slide(p)


# Physical trunks share dimensions with the XZ movement solver. No visible surface.
func trunk_body(obj:Node3D,radius:float,height:float):
	var body:=StaticBody3D.new()
	body.name="Trunk"
	var hit:=CollisionShape3D.new()
	var shape:=CylinderShape3D.new()
	shape.radius=radius
	shape.height=height
	hit.shape=shape
	hit.position.y=height*.5
	body.add_child(hit)
	obj.add_child(body)

func shadow_part(obj:Node3D,shape:Mesh,center:Vector3,dimensions:Vector3)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.scale=dimensions
	node.position=center
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	obj.add_child(node)
	return node

func tree_parts(tree:MeshInstance3D,radius:float):
	var quad:=tree.mesh as QuadMesh
	var h:=quad.size.y*.5+quad.center_offset.y
	var w:=quad.size.x
	trunk_body(tree,radius,h*.47)
	var stem:=CylinderMesh.new()
	stem.radial_segments=8
	stem.top_radius=.31
	stem.height=1.
	shadow_part(tree,stem,Vector3.UP*h*.28,Vector3(radius*2.,h*.57,radius*2.))
	# Overlapping crown lobes keep depth even when sunlight runs along the card.
	var leaf:=SphereMesh.new()
	leaf.radial_segments=12
	leaf.rings=6
	var c:=Vector3(quad.center_offset.x,h*.69,0.)
	shadow_part(tree,leaf,c,Vector3(w*.67,h*.52,w*.59))
	shadow_part(tree,leaf,c+Vector3(w*.21,-h*.04,w*.06),Vector3(w*.46,h*.36,w*.45))
	shadow_part(tree,leaf,c-Vector3(w*.23,h*.06,w*.09),Vector3(w*.42,h*.31,w*.39))
