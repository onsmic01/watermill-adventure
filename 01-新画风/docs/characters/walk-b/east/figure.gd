extends Node3D
const Land=preload("res://land.gd")
const CHARACTER_SCALE:=1.65
const LUNA_HEAD_SCALE:=.9025
const LUNA_HAND_SCALE:=.90
const MODELS=[preload("res://heroes/Rowan-Quest.glb"),preload("res://heroes/Luna-Quest.glb")]
var index:=0
var phase:=0.
var oriented:=false
var player:AnimationPlayer

var model:Node3D
var footing
var fabrics=[]
var face_material:ShaderMaterial
var head_bone:int
var hands:MeshInstance3D
const RUN_GRIP:=.54

func _ready():
	setup_shadow()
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
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.speed_scale=rate
	player.play(clip)
	player.seek(progress*player.current_animation_length,true)
	if index==1:
		# Head is a leaf bone. Keep the neck and the rest of the rig at bind scale.
		rig.set_bone_pose_scale(rig.find_bone("Head"), Vector3.ONE*LUNA_HEAD_SCALE)
		# Grip offsets in armory.gd already follow the scaled hand basis.
		for hand in ["Hand.L", "Hand.R"]:
			rig.set_bone_pose_scale(rig.find_bone(hand), Vector3.ONE*LUNA_HAND_SCALE)

func pose(at:Vector2,direction:Vector2,distance:float,running:bool,dt:float):
	footing.restore()
	position=Land.point(at)
	var yaw:=atan2(direction.x,direction.y)
	rotation.y=lerp_angle(rotation.y,yaw,1.-exp(-dt*18.)) if oriented and dt>0. else yaw
	oriented=true
	var speed:=distance/maxf(dt,.001)
	var clip:="Idle" if speed<.08 else ("Run" if running else "Walk")
	# Match the AnimStudio stride to distance travelled. Carry the planted
	# side through Walk/Run changes, including when crossing shallow water.
	var moving:=clip!="Idle"
	var changing_gait:=moving and player.current_animation in ["Run","Walk"]
	if player.current_animation!=clip:
		var cycle:=player.current_animation_position/maxf(.001,player.current_animation_length)
		player.play(clip,.16 if changing_gait else (.145 if moving else .22))
		if changing_gait:
			player.seek(cycle*player.current_animation_length,true)
	var stride:=(2.48 if running else 1.72)*CHARACTER_SCALE
	if index==1: stride*=1.65/1.78
	player.speed_scale=speed*player.current_animation_length/stride if moving else 1.
	player.advance(dt)
	# Relax the fingers progressively as the runner slows down.
	for i in 2:
		var target:=RUN_GRIP if clip=="Run" else 0.
		var amount:=lerpf(hands.get_blend_shape_value(i),target,1.-exp(-dt*20.)) if dt>0. else target
		hands.set_blend_shape_value(i,amount)
	footing.fit(dt,clip)
	if moving:
		phase=TAU*player.current_animation_position/maxf(player.current_animation_length,.001)

var relief:Texture2D
var shade_map:Texture2D
var surfaces:Array[ShaderMaterial]=[]
var rig:Skeleton3D
var shoes:Array[int]=[]

func setup_materials():
	surfaces.clear()
	last_neck=Vector3.INF
	rig=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	head_bone=rig.find_bone("Head")
	hands=model.find_child("QuestLinen",true,false)
	face_material=null
	shoes.clear()
	fabrics.clear()
	footing=preload('res://footing.gd').new(rig)
	footing.sample_boots(model.find_child('QuestBoots',true,false).mesh)
	for bone in ["Foot.L","Toe.L","Foot.R","Toe.R"]:
		var id:=rig.find_bone(bone)
		assert(id>=0,bone)
		shoes.append(id)
	var shared:Dictionary={}
	for part in model.find_children("*","MeshInstance3D",true,false):
		part.layers=3
		for i in part.mesh.get_surface_count():
			var original:=part.mesh.surface_get_material(i) as StandardMaterial3D
			var kind:=1 if part.name=='Armour' else (2 if part.name=='Tabard' else (3 if part.name=='Crown' and index==1 else 0))
			if kind==2 and index==1:kind=4
			if kind==1 and index==1:kind=5
			var key=[original,kind]
			if not shared.has(key):
				var mat:=ShaderMaterial.new()
				mat.shader=preload("res://figure.gdshader")
				mat.set_shader_parameter("sun_ray",SUN)
				mat.set_shader_parameter("pigment",original.albedo_color)
				mat.set_shader_parameter("fabric",original.albedo_texture)
				mat.set_shader_parameter("clouds",preload("res://wind.png"))
				mat.set_shader_parameter("shade_map",shade_map)
				mat.set_shader_parameter("relief",relief)
				var tex:=original.albedo_texture
				var head:=tex!=null and "_Cel" in tex.resource_path
				mat.set_shader_parameter("textured",tex!=null)
				mat.set_shader_parameter("portrait",head)
				if head and part.name=="Crown":face_material=mat
				var gold:=original.resource_name in ["FFE29A","F5BF59"]
				mat.set_shader_parameter("trim",tex==null and gold)

				if kind:
					mat.set_shader_parameter('garment',kind)
					fabrics.append(mat)
				shared[key]=mat
				surfaces.append(mat)
			part.set_surface_override_material(i,shared[key])

func shoe_contact(i:int)->Vector3:
	if not visible: return Vector3.ZERO
	var heel:=rig.global_transform*rig.get_bone_global_pose(shoes[i]).origin
	var toe:=rig.global_transform*rig.get_bone_global_pose(shoes[i+1]).origin
	var center:=heel.lerp(toe,.52)
	var at:=Vector2(center.x,center.z)
	var clearance:=minf(heel.y-.112*CHARACTER_SCALE,toe.y-.041*CHARACTER_SCALE)-Land.y_at(at)
	return Vector3(at.x,at.y,1.-smoothstep(.02,.20,clearance))

func apply_weather(time:float,strength:float,terrain:Array):
	dress()
	project_shadow(terrain)
	for mat in surfaces:
		mat.set_shader_parameter("base_y",global_position.y)
		mat.set_shader_parameter("clock",time)
		mat.set_shader_parameter("wind",strength)
	var left:=shoe_contact(0)
	var right:=shoe_contact(2)
	for i in 2:
		terrain[i].set_shader_parameter("shoe_l",left)
		terrain[i].set_shader_parameter("shoe_r",right)

# Share the animated mesh between the gameplay and sun cameras.
# Project along the direction of the grove's (1.35, .62) shadow offset.
const SUN:=Vector3(-.675,1.,-.31)
const SPAN:=5.8
var silhouette:=SubViewport.new()
var light_camera:=Camera3D.new()
var light_bound:=false

func setup_shadow():
	silhouette.size=Vector2i(256,256)
	silhouette.transparent_bg=true
	silhouette.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	silhouette.world_3d=get_viewport().world_3d
	silhouette.positional_shadow_atlas_size=0
	add_child(silhouette,false,Node.INTERNAL_MODE_BACK)
	light_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	light_camera.size=SPAN
	light_camera.cull_mask=2
	light_camera.near=.1
	light_camera.far=16.
	silhouette.add_child(light_camera)
	light_camera.current=true

func project_shadow(terrain:Array):
	var focus:=global_position+Vector3.UP*(.85*CHARACTER_SCALE)
	light_camera.look_at_from_position(focus+SUN.normalized()*8.,focus,Vector3.UP)
	for mat in terrain:
		if not light_bound:
			mat.set_shader_parameter("actor_mask",silhouette.get_texture())
			mat.set_shader_parameter("mask_u",light_camera.basis.x/SPAN)
			mat.set_shader_parameter("mask_v",-light_camera.basis.y/SPAN)
			mat.set_shader_parameter("sun_ray",SUN)
		mat.set_shader_parameter("shadow_origin",focus)
		mat.set_shader_parameter("shadow_on",visible)
	light_bound=true




var hair_follow:=Vector3.ZERO
var last_neck:=Vector3.INF
var last_back:=Vector3.ZERO
var hair_tip:=Vector3.ZERO
var tip_velocity:=Vector3.ZERO

func update_hair(neck:Vector3,back:Vector3):
	var dt:=get_process_delta_time()
	var shift:=last_neck-neck
	var turn:=last_back-back
	last_neck=neck
	last_back=back
	if dt<=0. or dt>.12 or shift.length()>.6 or turn.length()>.55:
		hair_follow=Vector3.ZERO
		hair_tip=Vector3.ZERO
		tip_velocity=Vector3.ZERO
		return
	shift.y*=.26
	# Track the upper length first. The free ends settle a little later.
	var target:=(shift*.020/dt).limit_length(.095)+(turn*.030/dt).limit_length(.085)
	var steps:=ceili(dt*120.)
	var h:=dt/steps
	for i in steps:
		hair_follow=hair_follow.lerp(target,1.-exp(-h*18.))
		tip_velocity+=((hair_follow-hair_tip)*225.-tip_velocity*19.)*h
		hair_tip+=tip_velocity*h

func dress():
	if face_material:
		var head_world:=rig.global_transform*rig.get_bone_global_pose(head_bone)
		face_material.set_shader_parameter("world_to_head",head_world.affine_inverse())
	var neck:Vector3=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Neck")).origin
	var l:=rig.global_transform*rig.get_bone_global_pose(footing.legs[0][0]).origin
	var r:=rig.global_transform*rig.get_bone_global_pose(footing.legs[1][0]).origin
	var root:=(l+r)*.5
	var up:=(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Chest")).origin-root).normalized()
	var back:=up.cross(l-r).normalized()
	if index==1:update_hair(neck,back)
	for m in fabrics:
		if m.get_shader_parameter("garment")==4:
			m.set_shader_parameter("hem_drag",hair_tip.limit_length(.11))
		if m.get_shader_parameter("garment")==3:
			m.set_shader_parameter("hair_follow",hair_follow)
			m.set_shader_parameter("hair_tip",hair_tip)
		m.set_shader_parameter('nape',neck)
		m.set_shader_parameter("flat_stage",Land.Plots.enabled==8)
		m.set_shader_parameter("body_size",CHARACTER_SCALE*footing.scale_factor)
		m.set_shader_parameter("body_up",up)
		m.set_shader_parameter("back_dir",back)
		m.set_shader_parameter("hip_l",l)
		m.set_shader_parameter("hip_r",r)
		for i in 2:
			var leg=footing.legs[i]
			m.set_shader_parameter("knee_l" if i==0 else "knee_r",rig.global_transform*rig.get_bone_global_pose(leg[1]).origin)
			m.set_shader_parameter("ankle_l" if i==0 else "ankle_r",rig.global_transform*rig.get_bone_global_pose(leg[2]).origin)









func stop_distance(seconds:float)->float:
	# Match the planted boot travel baked by qa/jumps.cjs, at 60 samples/s.
	var frame:=clampf(seconds*60.,0.,10.)
	var a:=floorf(frame)
	var u:=maxf(0.,1.-a/9.5)
	var v:=maxf(0.,1.-(a+1.)/9.5)
	return CHARACTER_SCALE*(.3731965 if index==1 else .4026)*(1.-lerpf(u*u,v*v,frame-a))
