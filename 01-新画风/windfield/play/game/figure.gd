extends Node3D
const Land=preload("res://land.gd")
const CHARACTER_SCALE:=1.65
const MODELS=[preload("res://heroes/Rowan-Quest.glb"),preload("res://heroes/Luna-Quest.glb")]
var index:=0
var phase:=0.
var oriented:=false
var player:AnimationPlayer

var model:Node3D

func _ready():
	load_character("Idle",0.,1.)

func switch_character():
	var clip:=player.current_animation
	var progress:=player.current_animation_position/maxf(player.current_animation_length,.001)
	var rate:=player.speed_scale
	remove_child(model)
	model.queue_free()
	index=1-index
	load_character(clip,progress,rate)

func load_character(clip:String,progress:float,rate:float):
	model=MODELS[index].instantiate() as Node3D
	model.scale=Vector3.ONE*CHARACTER_SCALE
	add_child(model)
	setup_materials()
	player=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for action in ["Idle","Walk","Run"]:
		player.get_animation(action).loop_mode=Animation.LOOP_LINEAR
	player.speed_scale=rate
	player.play(clip)
	player.seek(progress*player.current_animation_length,true)

func pose(at:Vector2,direction:Vector2,distance:float,running:bool,dt:float):
	position=Land.point(at)
	var yaw:=atan2(direction.x,direction.y)
	rotation.y=lerp_angle(rotation.y,yaw,1.-exp(-dt*18.)) if oriented and dt>0. else yaw
	oriented=true
	var speed:=distance/maxf(dt,.001)
	var clip:="Idle" if speed<.08 else ("Run" if running else "Walk")
	if player.current_animation!=clip:
		player.play(clip,.14)
	player.speed_scale=1. if clip=="Idle" else clampf(speed/(CHARACTER_SCALE*(5.4 if running else 3.45)),.68,1.6)
	if clip!="Idle":
		phase=TAU*player.current_animation_position/maxf(player.current_animation_length,.001)


var shade_map:Texture2D
var surfaces:Array[ShaderMaterial]=[]
var rig:Skeleton3D
var shoes:Array[int]=[]

func setup_materials():
	surfaces.clear()
	rig=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	shoes.clear()
	for bone in ["Foot.L","Toe.L","Foot.R","Toe.R"]:
		var id:=rig.find_bone(bone)
		assert(id>=0,bone)
		shoes.append(id)
	var shared:Dictionary={}
	for part in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var original:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if not shared.has(original):
				var mat:=ShaderMaterial.new()
				mat.shader=preload("res://figure.gdshader")
				mat.set_shader_parameter("pigment",original.albedo_color)
				mat.set_shader_parameter("fabric",original.albedo_texture)
				mat.set_shader_parameter("clouds",preload("res://wind.png"))
				mat.set_shader_parameter("shade_map",shade_map)
				var tex:=original.albedo_texture
				var head:=tex!=null and "_Cel" in tex.resource_path
				mat.set_shader_parameter("textured",tex!=null)
				mat.set_shader_parameter("portrait",head)
				var gold:=original.resource_name in ["FFE29A","F5BF59"]
				mat.set_shader_parameter("trim",tex==null and gold)

				shared[original]=mat
				surfaces.append(mat)
			part.set_surface_override_material(i,shared[original])

func shoe_contact(i:int)->Vector3:
	if not visible: return Vector3.ZERO
	var heel:=rig.global_transform*rig.get_bone_global_pose(shoes[i]).origin
	var toe:=rig.global_transform*rig.get_bone_global_pose(shoes[i+1]).origin
	var center:=heel.lerp(toe,.52)
	var at:=Vector2(center.x,center.z)
	var clearance:=minf(heel.y-.112*CHARACTER_SCALE,toe.y-.041*CHARACTER_SCALE)-Land.y_at(at)
	return Vector3(at.x,at.y,1.-smoothstep(.02,.20,clearance))

func apply_weather(time:float,strength:float,terrain:Array):
	for mat in surfaces:
		mat.set_shader_parameter("clock",time)
		mat.set_shader_parameter("wind",strength)
	var left:=shoe_contact(0)
	var right:=shoe_contact(2)
	for i in 2:
		terrain[i].set_shader_parameter("shoe_l",left)
		terrain[i].set_shader_parameter("shoe_r",right)
