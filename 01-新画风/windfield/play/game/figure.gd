extends Node3D
const Land=preload("res://land.gd")
const SIZE_FACTOR:=1.2
const CHARACTER_SCALE:=1.65*SIZE_FACTOR
const LUNA_HEAD_SCALE:=1.0
const LUNA_HAND_SCALE:=.90
const LUNA_FOREARM_SCALE:=.95
const ACTIONS=[preload("res://heroes/RowanActions.res"),preload("res://heroes/LunaActions.res")]
const GREAT_CHAINS=[preload("res://heroes/RowanGreatChain.res"),preload("res://heroes/LunaGreatChain.res")]
const MOTIONS=[preload("res://heroes/RowanMotion.res"),preload("res://heroes/LunaMotion.res")]
const MODELS=[preload("res://heroes/Rowan-Quest.glb"),preload("res://heroes/Luna-Quest.glb")]
var index:=0
const PAINT_NAMES:=["原版","手绘一","手绘二"]
# Keep F6 choices independent when switching between Rowan and Luna.
var paint_modes:=[2,2]
var paint_mode:int:
	get:return paint_modes[index]
	set(value):paint_modes[index]=value
const RUN_LIBS=[preload("res://heroes/RowanWeaponRuns.res"),preload("res://heroes/LunaWeaponRuns.res")]
const RUN_IDS:=["Run","ShieldRun","WandRun","GreatRun","BowRun"]
var run_slot:=0
# Slot order follows the equipment bar. F7 only changes the equipped weapon.
var run_modes:Array[bool]=[false,true,false,true,true]
var dedicated_run:bool:
	get:return run_modes[run_slot]
	set(value):run_modes[run_slot]=value

func run_clip()->String:
	return RUN_IDS[run_slot] if dedicated_run else "Run"

var weapon_idle:="Idle"
var two_handed:=false
var bow_draw:=0.
var nock:=Vector3.ZERO
var shaft_dir:=Vector3.BACK
var grip_l:=Vector3.ZERO
var grip_r:=Vector3.ZERO
var phase:=0.
const RUN_LEG_RATE:=.8
var run_lead:=0.
var run_blend:=0.

# The player drives the pelvis, feet and fabric. Resample only the upper
# tracks at the old cadence, cancelling the slower hip rotation at the spine.
func run_upper(cycle:float,weight:=1.):
	var gait:=player.get_animation(player.current_animation)
	var time:=fposmod(cycle,1.)*gait.length
	var spine:=rig.find_bone("Spine")
	var hips:int=footing.hips
	var hip_delta:=Quaternion.IDENTITY
	var spine_rotation:=rig.get_bone_pose_rotation(spine)
	for track in gait.get_track_count():
		if gait.track_get_type(track)!=Animation.TYPE_ROTATION_3D:continue
		var path:=gait.track_get_path(track)
		if not path.get_subname_count():continue
		var b:=rig.find_bone(path.get_subname(0))
		if b==hips:
			hip_delta=rig.get_bone_pose_rotation(hips).inverse()*gait.rotation_track_interpolate(track,time)
		elif b==spine:
			spine_rotation=gait.rotation_track_interpolate(track,time)
		elif b>=0:
			var parent:=rig.get_bone_parent(b)
			while parent>=0 and parent!=spine:parent=rig.get_bone_parent(parent)
			if parent!=spine:continue
			footing.remember(b)
			rig.set_bone_pose_rotation(b,rig.get_bone_pose_rotation(b).slerp(gait.rotation_track_interpolate(track,time),weight))
	footing.remember(spine)
	rig.set_bone_pose_rotation(spine,rig.get_bone_pose_rotation(spine).slerp((hip_delta*spine_rotation).normalized(),weight))

var oriented:=false
var player:AnimationPlayer

var model:Node3D
var footing
var fabrics=[]
var face_material:ShaderMaterial
var portrait_cloth:ShaderMaterial
var sculpt=preload("res://face_settings.gd").new()
var head_bone:int
const ROWAN_BLACK_ROBE:=true
var black_robe=preload("res://black_robe.gd").new()
var fixed_costume:bool:
	get:return index==1 or ROWAN_BLACK_ROBE
var white_character=preload("res://white_character.gd").new()
var hands:MeshInstance3D
var original_hands:MeshInstance3D
var outfit_body:MeshInstance3D
var straight_grip:=false
var body:MeshInstance3D
const BODY_MESHES=[preload("res://heroes/RowanBody.res"),preload("res://heroes/LunaBody.res")]
var clay:=ShaderMaterial.new()
var grid_clay:=ShaderMaterial.new()
var base_wear=preload("res://base_wear.gd").new()
var equipment:Dictionary={}
var equipped:=[{},{}]
var outer_meshes:=[{},{}]
var tuning

func wear_robe(on:bool,frost:=false,courier:=false,arcane:=false):
	set_equipped(&"AstralRobe",false)
	set_equipped(&"FrostRobe",false)
	set_equipped(&"CourierCoat",false)
	if not (on or frost or courier):return
	var SLOT:=&"CourierCoat" if courier else &"FrostRobe" if frost else &"AstralRobe"
	if not equipment.has(SLOT):
		var maker=preload("res://courier_coat.gd").new() if courier else preload("res://frost_robe.gd").new() if frost else preload("res://astral_robe.gd").new()
		mount_equipment(SLOT,maker.make(rig,index==1))
	var robe:MeshInstance3D=equipment[SLOT]
	if courier:
		if not robe.has_meta("traveller"):robe.set_meta("traveller",robe.mesh)
		if arcane and not robe.has_meta("fantasy"):
			var tailor=preload("res://courier_coat.gd").new()
			tailor.arcane=true
			robe.set_meta("fantasy",tailor.make(rig,index==1))
		robe.mesh=robe.get_meta("fantasy" if arcane else "traveller")
	if not robe.material_override:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://courier_coat.gdshader") if courier else preload("res://frost_robe.gdshader") if frost else preload("res://astral_robe.gdshader")
		mat.set_shader_parameter("clouds",preload("res://wind.png"))
		mat.set_shader_parameter("shade_map",shade_map)
		mat.set_shader_parameter("relief",relief)
		if courier:mat.set_shader_parameter("stitch_map",preload("res://heroes/CourierThread.res"))
		robe.material_override=mat
		robe.extra_cull_margin=1.
		fabrics.append(mat)
		surfaces.append(mat)
	set_equipped(SLOT,true)
	dress()

# Extra meshes use the current hero's Quest bind pose, joint order and
# their own materials. A slot can be replaced without touching BaseWear.
func mount_equipment(slot:StringName,mesh:Mesh)->bool:
	if slot==&"" or mesh==null or mesh.get_surface_count()==0:return false
	var layer:MeshInstance3D=equipment.get(slot)
	if not layer:
		layer=MeshInstance3D.new()
		layer.name="Equipment_"+String(slot)
		layer.transform=hands.transform
		layer.skeleton=hands.skeleton
		layer.skin=hands.skin
		layer.layers=3
		hands.get_parent().add_child(layer)
		equipment[slot]=layer
	for i in layer.get_surface_override_material_count():
		layer.set_surface_override_material(i,null)
	layer.mesh=mesh
	outer_meshes[index][slot]=mesh
	return set_equipped(slot,true)


func set_equipped(slot:StringName,on:bool):
	if not equipment.has(slot):return false
	equipped[index][slot]=on
	equipment[slot].visible=on
	return true

const RUN_GRIP:=1.

func _ready():
	clay.shader=preload("res://body_clay.gdshader")
	grid_clay.shader=clay.shader
	grid_clay.set_shader_parameter("show_grid",true)
	tuning=preload("res://body_tuning.gd").new(self)
	setup_shadow()
	load_character("Idle",0.,1.)

func switch_character():
	var clip:=player.current_animation
	var progress:=player.current_animation_position/maxf(player.current_animation_length,.001)
	var rate:=player.speed_scale
	# Detach study overrides before the renderer reuses the shared hand mesh.
	if body.visible:
		body.hide()
		hands.material_override=null
		if index==0:model.find_child("Crown",true,false).material_override=null
	remove_child(model)
	model.queue_free()
	index=1-index
	load_character(clip,progress,rate)

func load_character(clip:String,progress:float,rate:float):
	model=MODELS[index].instantiate() as Node3D
	model.scale=Vector3.ONE*CHARACTER_SCALE
	add_child(model)
	setup_materials()
	tuning.reset_skin()
	player=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	# Keep imported clips shared, but install overrides on this player only.
	var original:=player.get_animation_library("")
	var library:=AnimationLibrary.new()
	var pack:AnimationLibrary=MOTIONS[index]
	for id in original.get_animation_list():
		if id!="DoubleJump" and not pack.has_animation(id):library.add_animation(id,original.get_animation(id))
	for id in pack.get_animation_list():library.add_animation(id,pack.get_animation(id))
	var runs:AnimationLibrary=RUN_LIBS[index]
	for id in runs.get_animation_list():library.add_animation(id,runs.get_animation(id))
	var combo:AnimationLibrary=GREAT_CHAINS[index]
	for id in combo.get_animation_list():library.add_animation(id,combo.get_animation(id))
	var actions:AnimationLibrary=ACTIONS[index]
	for id in actions.get_animation_list():
		if library.has_animation(id):library.remove_animation(id)
		library.add_animation(id,actions.get_animation(id))
	if index==1:
		var jumps:AnimationLibrary=preload("res://heroes/LunaJumpArms.res")
		for id in jumps.get_animation_list():
			library.remove_animation(id)
			library.add_animation(id,jumps.get_animation(id))
	if library.has_animation("RunFlip"):library.remove_animation("RunFlip")
	library.add_animation("BodyStudy",study_pose())
	player.remove_animation_library("")
	player.add_animation_library("",library)
	for action in ["Idle","Walk","Run","Guard","Archer","Mage"]:
		player.get_animation(action).loop_mode=Animation.LOOP_LINEAR
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.speed_scale=rate
	player.play('Idle')
	player.seek(0.,true)
	footing.capture_idle_arms()
	player.play(clip,0.)
	player.seek(progress*player.current_animation_length,true)
	if index==1:
		# Head is a leaf bone. Keep the neck and the rest of the rig at bind scale.
		rig.set_bone_pose_scale(rig.find_bone("Head"), Vector3.ONE*LUNA_HEAD_SCALE)

# A separate rest-pose clip keeps the imported actions intact.
func study_pose()->Animation:
	var clip:=Animation.new()
	clip.loop_mode=Animation.LOOP_LINEAR
	var path:=player.get_node(player.root_node).get_path_to(rig)
	for i in rig.get_bone_count():
		var rest:=rig.get_bone_rest(i)
		if index==0 and (i==7 or i==11):
			var parent:=rig.get_bone_global_rest(rig.get_bone_parent(i)).basis
			rest.basis=parent.inverse()*Basis(Vector3.BACK,deg_to_rad(13 if i==7 else -13))*parent*rest.basis
		var bone:=NodePath(str(path)+":"+rig.get_bone_name(i))
		var rot:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rot,bone)
		clip.rotation_track_insert_key(rot,0.,rest.basis.get_rotation_quaternion())
		var pos:=clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(pos,bone)
		clip.position_track_insert_key(pos,0.,rest.origin)
	return clip

# A slower cycle travels farther. Extend the support arc without stretching
# the bones, and fade out the correction as the recovering foot rises.
func extend_run_step(weight:=1.):
	for leg in footing.legs:
		var hip:=rig.get_bone_global_pose(leg[0]).origin
		var ankle:=rig.get_bone_global_pose(leg[2])
		var toe:=rig.get_bone_global_pose(leg[3]).origin
		var low:=minf(ankle.origin.y-.116,toe.y-.043)
		var stance:=1.-smoothstep(.04,.24,low)
		var delta:=(ankle.origin.z-hip.z)*(1./RUN_LEG_RATE-1.)
		var advance:=weight*stance*.105*tanh(delta/.105)
		if absf(advance)<.0001:continue
		var target:=ankle.origin+Vector3.BACK*advance
		footing.solve(leg,[target,ankle.basis.get_rotation_quaternion()])

# Root travel per full source cycle, after retargeting to each skeleton.
func stride_length(running:bool)->float:
	if running and run_clip()!="Run":return float(player.get_animation(run_clip()).get_meta("stride"))*model.scale.y
	if running:return (3.09 if index==0 else 2.33)*model.scale.y
	return 1.72*model.scale.y*(1. if index==0 else 1.65/1.78)

func pose(at:Vector2,direction:Vector2,distance:float,running:bool,dt:float):
	footing.restore()
	position=Land.point(at)
	var yaw:=atan2(direction.x,direction.y)
	rotation.y=lerp_angle(rotation.y,yaw,1.-exp(-dt*18.)) if oriented and dt>0. else yaw
	oriented=true
	var speed:=distance/maxf(dt,.001)
	var clip:=weapon_idle if speed<.08 else (run_clip() if running else "Walk")
	# Match the AnimStudio stride to distance travelled. Carry the planted
	# side through Walk/Run changes, including when crossing shallow water.
	var moving:=clip!=weapon_idle
	var changing_gait:=moving and (player.current_animation in RUN_IDS or player.current_animation=="Walk")
	if player.current_animation!=clip:
		if player.current_animation not in RUN_IDS or clip not in RUN_IDS:
			run_lead=0.
			run_blend=0.
		var cycle:=player.current_animation_position/maxf(.001,player.current_animation_length)
		player.play(clip,.16 if changing_gait else (.145 if moving else .22))
		if changing_gait:
			player.seek(cycle*player.current_animation_length,true)
	var stride:=stride_length(running)
	player.speed_scale=speed*player.current_animation_length/stride if moving else 1.
	if clip in RUN_IDS:player.speed_scale*=RUN_LEG_RATE
	player.advance(dt)
	if clip in RUN_IDS:
		run_lead=fposmod(run_lead+distance/stride*(1.-RUN_LEG_RATE),1.)
		run_blend=minf(1.,run_blend+dt/.16)
		run_upper(player.current_animation_position/player.current_animation_length+run_lead,run_blend)
		apply_run_lean()
		extend_run_step(run_blend)
	# Relax the fingers progressively as the runner slows down.
	for i in 2:
		var target:=RUN_GRIP if clip in RUN_IDS else 0.
		var amount:=lerpf(hands.get_blend_shape_value(i),target,1.-exp(-dt*20.)) if dt>0. else target
		hands.set_blend_shape_value(i,amount)
	var pose_id:="Run" if clip in RUN_IDS else clip
	footing.fit(dt,pose_id)
	tuning.apply(pose_id,player.current_animation_position/maxf(player.current_animation_length,.001))
	if moving:
		phase=TAU*player.current_animation_position/maxf(player.current_animation_length,.001)

# Reduce pelvis pitch in rig space. Preserve the sampled spine and thigh
# transforms so the feet, stride and upper-body lean keep their own tracks.
func level_great_run_hips():
	var hip:int=footing.hips
	var pose:=rig.get_bone_global_pose(hip)
	var axis:Vector3=(pose.basis*rig.get_bone_global_rest(hip).basis.inverse()).y
	var pitch:=atan2(axis.z,axis.y)
	if pitch<=0.:return
	var children:=rig.get_bone_children(hip)
	var poses:Array[Transform3D]=[]
	for child in children:poses.append(rig.get_bone_global_pose(child))
	footing.rotate_to(hip,Quaternion(Vector3.RIGHT,-.20*pitch)*pose.basis.get_rotation_quaternion())
	var inverse:=rig.get_bone_global_pose(hip).affine_inverse()
	for i in children.size():
		var child:=children[i]
		var local:=inverse*poses[i]
		footing.remember(child)
		rig.set_bone_pose_position(child,local.origin)
		rig.set_bone_pose_rotation(child,local.basis.get_rotation_quaternion())

func ease_weapon_run_torso(retained:float):
	# Measure the final fitted pose. Rotate the whole upper body about the
	# hips and restore both femurs in rig space to preserve planted feet.
	var hip:int=footing.hips
	var pelvis:=rig.get_bone_global_pose(hip)
	var axis:=rig.get_bone_global_pose(rig.find_bone("Neck")).origin-pelvis.origin
	var angle:=atan2(axis.z,axis.y)
	if angle<=0.:return
	var thighs:=[rig.find_bone("Thigh.L"),rig.find_bone("Thigh.R")]
	var poses:Array[Transform3D]=[]
	for b in thighs:poses.append(rig.get_bone_global_pose(b))
	footing.rotate_to(hip,Quaternion(Vector3.RIGHT,(retained-1.)*angle)*pelvis.basis.get_rotation_quaternion())
	var inverse:=rig.get_bone_global_pose(hip).affine_inverse()
	for i in thighs.size():
		var local:=inverse*poses[i]
		footing.remember(thighs[i])
		rig.set_bone_pose_position(thighs[i],local.origin)
		rig.set_bone_pose_rotation(thighs[i],local.basis.get_rotation_quaternion())

func steady_run_waist():
	# Centres sampled from the five run clips. Retain the carrying stance.
	var slot:=RUN_IDS.find(player.current_animation)
	if slot<0:return
	var centre:Vector2=[Vector2(0,0),Vector2(0,-1),Vector2(-39,-3),Vector2(-44,-8),Vector2(-23,-9)][slot]
	var hip:=rig.get_bone_global_pose(1).origin
	var spine:=rig.get_bone_global_pose(2)
	var neck:=rig.get_bone_global_pose(4).origin
	var axis:=neck-hip
	var roll:=atan2(axis.x,axis.y)
	var target_roll:=lerp_angle(roll,deg_to_rad(centre.y),.4)
	var direction:=Vector3(tan(target_roll),1.,axis.z/maxf(.001,axis.y)).normalized()
	var base:=spine.origin-hip
	var along:=base.dot(direction)
	var target:=direction*(along+sqrt(maxf(0.,(neck-spine.origin).length_squared()-base.length_squared()+along*along)))
	# Correct lateral lean on the spine, leaving the root and foot contacts alone.
	var q:=Quaternion((neck-spine.origin).normalized(),(target+hip-spine.origin).normalized())
	footing.rotate_to(2,q*spine.basis.get_rotation_quaternion())
	var chest:=rig.get_bone_global_pose(3)
	var right:Vector3=(chest.basis*rig.get_bone_global_rest(3).basis.inverse()).x
	var yaw:=atan2(-right.z,right.x)
	var turn:=wrapf(yaw-deg_to_rad(centre.x),-PI,PI)
	var vertical:Vector3=(rig.get_bone_global_pose(4).origin-chest.origin).normalized()
	var twist:=Quaternion(vertical,-.42*turn)
	footing.rotate_to(3,twist*chest.basis.get_rotation_quaternion())

func apply_run_lean():
	if index!=1:return
	# Preserve the existing generic gait, then reduce the selected weapon lean.
	var ratio:=.9 if player.current_animation=="Run" else 1.
	if run_slot in [1,3]:ratio*=.70
	if player.current_animation=="GreatRun":level_great_run_hips()
	if ratio==1.:return
	# Pivot at the
	# spine so the pelvis, stride and foot contacts remain untouched.
	var hip:=rig.get_bone_global_pose(footing.hips).origin
	var spine:=rig.get_bone_global_pose(rig.find_bone("Spine")).origin
	var neck:=rig.get_bone_global_pose(rig.find_bone("Neck")).origin
	var lean:=atan2(neck.z-hip.z,neck.y-hip.y)
	if lean<=0.:return
	var target:=ratio*lean
	var base:=(spine-hip).rotated(Vector3.RIGHT,-target)
	var axis:=(neck-spine).rotated(Vector3.RIGHT,-target)
	var radius:=Vector2(axis.y,axis.z).length()
	var correction:=asin(clampf(-base.z/radius,-1.,1.))-atan2(axis.z,axis.y)
	footing.pitch("Spine",rad_to_deg(correction))
	footing.pitch("Neck",-rad_to_deg(correction))

var relief:Texture2D
var shade_map:Texture2D
var surfaces:Array[ShaderMaterial]=[]
var rig:Skeleton3D
var shoes:Array[int]=[]

func select_body(next:MeshInstance3D,study:bool):
	var pose:=[]
	for i in 4:pose.append(hands.get_blend_shape_value(i))
	if outfit_body and outfit_body!=next:outfit_body.hide()
	outfit_body=next
	original_hands.visible=next==null
	hands=next if next else original_hands
	hands.show()
	body.visible=study
	if study:hands.mesh=base_wear.study_hands()
	else:set_grip(straight_grip)
	for i in 4:hands.set_blend_shape_value(i,pose[i])

func set_grip(straight:bool):
	straight_grip=straight
	if fixed_costume or body.visible:return
	var target:ArrayMesh
	if outfit_body:
		target=outfit_body.straight if straight else outfit_body.relaxed
	else:
		target=base_wear.cache[index==1][3 if straight else 1]
	if hands.mesh!=target:hands.mesh=target

func setup_materials():
	surfaces.clear()
	last_neck=Vector3.INF
	rig=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	head_bone=rig.find_bone("Head")
	hands=model.find_child("QuestLinen",true,false)
	original_hands=hands
	outfit_body=null
	straight_grip=false
	if fixed_costume:
		equipment.clear()
		shoes.clear()
		fabrics.clear()
		face_material=null
		portrait_cloth=null
		if index==1:white_character.install(self)
		else:black_robe.install(self)
		return
	base_wear.install(hands,rig,false)
	if index==0:
		# Keep the original Crown node, skin, body and animation tracks.
		model.find_child("Crown",true,false).mesh=preload("res://heroes/RowanYouthHead.res")
	equipment.clear()
	for slot in [&"Armour",&"Tabard",&"Greaves"]:
		var item=model.find_child(slot,true,false)
		equipment[slot]=item
		item.visible=equipped[index].get(slot,false)
	for old in ["QuestSkirt","QuestBelt","QuestYoke"]:
		var part=model.find_child(old,true,false)
		if part:part.hide()
	face_material=null
	sculpt.material=null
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
		if part.name=="LunaHead":
			sculpt.material=part.get_surface_override_material(0)
			continue
		if index==0 and part.name=="Crown":
			continue
		for i in part.mesh.get_surface_count():
			var original:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if part.name=="QuestBoots":
				original=StandardMaterial3D.new()
				original.albedo_color=Color("e3e6e9")
			var kind:=1 if part.name=='Armour' else (2 if part.name=='Tabard' else (3 if part.name=='Crown' and index==1 else 0))
			if kind==2 and index==1:kind=4
			if kind==1 and index==1:kind=5
			var key=[original,kind]
			if not shared.has(key):
				var mat:=ShaderMaterial.new()
				mat.shader=preload("res://figure.gdshader")
				mat.set_shader_parameter("sun_ray",SUN)
				var tint:=Color(1.,.91,.86) if index==1 and part==hands else Color.WHITE
				mat.set_shader_parameter("pigment",original.albedo_color*tint)
				mat.set_shader_parameter("base_cloth",part.name=="QuestBase" or (part.name=="BaseWear" and index==0))
				mat.set_shader_parameter("fabric",original.albedo_texture)
				mat.set_shader_parameter("clouds",preload("res://wind.png"))
				mat.set_shader_parameter("shade_map",shade_map)
				mat.set_shader_parameter("relief",relief)
				var tex:=original.albedo_texture
				var head:=tex!=null and "_Cel" in tex.resource_path
				mat.set_shader_parameter("textured",tex!=null)
				mat.set_shader_parameter("custom_atlas",index==1 and part.name in ["BaseWear","QuestLinen"])
				if original.normal_enabled:
					mat.set_shader_parameter("relief_map",original.normal_texture)
					mat.set_shader_parameter("luna_part",2)
					fabrics.append(mat)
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

	body=MeshInstance3D.new()
	body.name="Body"
	body.mesh=BODY_MESHES[index]
	body.skin=hands.skin
	body.skeleton=hands.skeleton
	body.transform=hands.transform
	body.layers=hands.layers
	body.material_override=grid_clay
	body.hide()
	hands.get_parent().add_child(body)
	for slot in outer_meshes[index].keys():
		var active:bool=equipped[index].get(slot,false)
		mount_equipment(slot,outer_meshes[index][slot])
		set_equipped(slot,active)

func shoe_contact(i:int)->Vector3:
	if not visible: return Vector3.ZERO
	var heel:=rig.global_transform*rig.get_bone_global_pose(shoes[i]).origin
	var toe:=rig.global_transform*rig.get_bone_global_pose(shoes[i+1]).origin
	var center:=heel.lerp(toe,.52)
	var at:=Vector2(center.x,center.z)
	var clearance:=minf(heel.y-.112*model.scale.y,toe.y-.041*model.scale.y)-Land.y_at(at)
	return Vector3(at.x,at.y,1.-smoothstep(.02,.20,clearance))

var robe_last:=Vector3.INF
var robe_wake:=0.
var robe_time:=0.

func update_outerwear():
	var robe:MeshInstance3D=equipment.get(&"CourierCoat")
	if not robe or not robe.visible:robe=equipment.get(&"FrostRobe")
	if not robe or not robe.visible or not robe.material_override:
		robe_last=Vector3.INF
		robe_wake=0.
		return
	var dt:=clampf(get_process_delta_time(),.001,.08)
	var shift:=global_position-robe_last
	robe_last=global_position
	var speed:=0.
	if shift.is_finite() and shift.length()<1.1:
		speed=Vector2(shift.x,shift.z).length()/dt
	var target:=smoothstep(.65,6.8,speed)
	if player.current_animation in RUN_IDS:target=maxf(target,.84)
	if player.current_animation=="Walk":target=maxf(target,.23)
	robe_wake=lerpf(robe_wake,target,1.-exp(-dt*(10. if target>robe_wake else 5.8)))
	robe_time=fmod(robe_time+dt,TAU*10.)
	robe.material_override.set_shader_parameter("flow_time",robe_time)
	robe.material_override.set_shader_parameter("wake",robe_wake)

func apply_weather(time:float,strength:float,terrain:Array):
	dress()
	project_shadow(terrain)
	update_outerwear()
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
const SPAN:=5.8*SIZE_FACTOR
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
	var focus:=global_position+Vector3.UP*(.85*model.scale.y)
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
	if index==0 and fixed_costume:
		black_robe.drape(self)
		return
	if index==1:
		hands.set_blend_shape_value(4,1. if player.current_animation=="BodyStudy" else 0.)
		white_character.drape(self)
		return
	var coat:MeshInstance3D=equipment.get(&"CourierCoat")
	if coat and coat.visible and coat.material_override:
		# Read the final pose, including two-handed grips and body tuning.
		var cloth:ShaderMaterial=coat.material_override
		var lining:MeshInstance3D=model.find_child("QuestBase" if index else "BaseWear",true,false)
		if lining and lining.visible:
			var variants:Array=base_wear.cache[index==1]
			var fitted:ArrayMesh=variants[4 if hands.mesh==variants[3] else 2]
			if lining.mesh!=fitted:lining.mesh=fitted
		cloth.set_shader_parameter("draw_weight",bow_draw)
		cloth.set_shader_parameter("grip_weight",1. if two_handed else bow_draw)
		if two_handed or bow_draw>0.:
			cloth.set_shader_parameter("palm_l",model.global_transform*grip_l)
			cloth.set_shader_parameter("palm_r",model.global_transform*grip_r)
		if bow_draw>0.:
			cloth.set_shader_parameter("nock",model.global_transform*nock)
			cloth.set_shader_parameter("shaft",model.global_basis*shaft_dir)
		var chest:=rig.get_bone_global_pose(3)*rig.get_bone_global_rest(3).affine_inverse()
		var axes:=(rig.global_basis*chest.basis).orthonormalized()
		cloth.set_shader_parameter("chest_up",axes.y)
		cloth.set_shader_parameter("chest_left",axes.x)
		cloth.set_shader_parameter("collar",rig.global_transform*rig.get_bone_global_pose(4).origin)
		for side in [".L",".R"]:
			var arm:=rig.find_bone("UpperArm"+side)
			var shoulder:=rig.global_transform*rig.get_bone_global_pose(arm).origin
			var elbow:=rig.global_transform*rig.get_bone_global_pose(arm+1).origin
			cloth.set_shader_parameter("shoulder_l" if side==".L" else "shoulder_r",shoulder)
			cloth.set_shader_parameter("elbow_l" if side==".L" else "elbow_r",elbow)
			var wrist:=rig.global_transform*rig.get_bone_global_pose(arm+2).origin
			cloth.set_shader_parameter("wrist_l" if side==".L" else "wrist_r",wrist)
			var gather:=Vector3.ZERO
			if two_handed or bow_draw>0.:
				var rim:Vector3=coat.mesh.get_meta(&"cuff_centers")[side]
				var skin:=rig.get_bone_global_pose(arm+1)*rig.get_bone_global_rest(arm+1).affine_inverse()
				# Cover the inner sleeve up to the wrist crease without hiding the fingers.
				# Match the fitted wrist seam in BaseWear.limb, in forearm space.
				var inward:float=-1. if side==".L" else 1.
				var seam:=Vector3(inward*(.012 if index==1 else .032),0.,-.034 if index==1 else -.017)
				# Centre the rim between the forearm seam and the rotating glove.
				var glove:=rig.get_bone_global_pose(arm+2)*rig.get_bone_global_rest(arm+2).affine_inverse()
				var joint:=rig.get_bone_global_rest(arm+2).origin
				var cuff:=rig.global_transform*(skin*(joint+seam))
				var hand_seam:=rig.global_transform*(glove*(joint+seam+Vector3.DOWN*.023))
				gather=cuff.lerp(hand_seam,.66)-rig.global_transform*(skin*rim)
				if not two_handed:gather*=bow_draw
			cloth.set_shader_parameter("gather_l" if side==".L" else "gather_r",gather)
	if sculpt.material:
		var axes=rig.global_basis*rig.get_bone_global_pose(head_bone).basis*rig.get_bone_global_rest(head_bone).basis.inverse()
		sculpt.material.set_shader_parameter("sculpt_axes",axes)
		if index==1:
			sculpt.material.set_shader_parameter("jaw_origin",rig.global_transform*rig.get_bone_global_pose(head_bone).origin-axes*rig.get_bone_global_rest(head_bone).origin)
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
	if portrait_cloth:
		var chest_id:=rig.find_bone("Chest")
		var chest_axes:=rig.global_basis*rig.get_bone_global_pose(chest_id).basis*rig.get_bone_global_rest(chest_id).basis.inverse()
		portrait_cloth.set_shader_parameter("chest_forward",chest_axes.z)
		portrait_cloth.set_shader_parameter("hair_follow",hair_follow)
		portrait_cloth.set_shader_parameter("hair_tip",hair_tip)
	for m in fabrics:
		if m.get_shader_parameter("garment")==4:
			m.set_shader_parameter("hem_drag",hair_tip.limit_length(.11))
		if m.get_shader_parameter("garment")==3 or m.get_shader_parameter("luna_part")==2:
			m.set_shader_parameter("hair_follow",hair_follow)
			m.set_shader_parameter("hair_tip",hair_tip)
		m.set_shader_parameter('nape',neck)
		m.set_shader_parameter("flat_stage",Land.Plots.enabled==8)
		m.set_shader_parameter("body_size",model.scale.y*footing.scale_factor)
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
	return model.scale.y*(.3731965 if index==1 else .4026)*(1.-lerpf(u*u,v*v,frame-a))
