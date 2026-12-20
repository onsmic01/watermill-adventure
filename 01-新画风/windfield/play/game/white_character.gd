extends RefCounted
const BODY=preload("res://heroes/LunaDressOnly.res")
const LOCKS=preload("res://heroes/LunaHeadLocks.res")
var materials:Dictionary={}
var hair_contact=preload("res://hair_contact.gd").new()
var hair_mat:ShaderMaterial

func painted(mesh:ArrayMesh)->ShaderMaterial:
	if not materials.has(mesh):
		var image:=Image.new()
		var err:=image.load_jpg_from_buffer(mesh.get_meta("base_jpg"))
		if err!=OK:push_error("White model texture unavailable")
		image.generate_mipmaps()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://white_dress.gdshader")
		mat.set_shader_parameter("atlas",ImageTexture.create_from_image(image))
		materials[mesh]=mat
	return materials[mesh]

func install(hero):
	var body:MeshInstance3D=hero.hands
	# Only the animation skeleton and player are reused from the old scene.
	for part in hero.model.find_children("*","MeshInstance3D",true,false):
		if part!=body:
			part.hide()
			part.mesh=null
	body.name="WhiteDress"
	body.mesh=BODY
	var mat:=painted(BODY)
	mat.set_shader_parameter("clouds",preload("res://wind.png"))
	mat.set_shader_parameter("shade_map",hero.shade_map)
	mat.set_shader_parameter("relief",hero.relief)
	mat.set_shader_parameter("paint_mode",hero.paint_mode)
	hero.surfaces.append(mat)
	body.material_override=mat
	body.layers=3
	body.show()
	# The hair and face share only the Head bind. Never apply garment morphs.
	var locks:=MeshInstance3D.new()
	locks.name="LunaHeadLocks"
	body.get_parent().add_child(locks)
	locks.transform=body.transform
	locks.mesh=LOCKS
	locks.skin=body.skin
	locks.skeleton=locks.get_path_to(hero.rig)
	locks.layers=body.layers
	hair_mat=mat.duplicate()
	hair_contact.setup(LOCKS,hero.rig)
	hair_mat.set_shader_parameter("head_only",true)
	locks.material_override=hair_mat
	hero.surfaces.append(hair_mat)
	hero.footing=preload("res://footing.gd").new(hero.rig)
	hero.footing.sample_boots(BODY,true)
	for bone in ["Foot.L","Toe.L","Foot.R","Toe.R"]:
		hero.shoes.append(hero.rig.find_bone(bone))
	# The grey study mesh is not used for the fixed character.
	hero.body=MeshInstance3D.new()
	hero.body.hide()
	hero.model.add_child(hero.body)

# Head, spine, arms, legs, shoulder span, hem lift, skirt taper.
const FITS=[
	[1.,1.,.90,.92,1.,0.,0.],
	[1.14,.89,.80,.79,1.06,.034,.12],
	[1.25,.81,.74,.71,1.10,.055,.18]]
var leg_ratio:=.92

# Apply only to the current pose. Footing restores these positions before
# the next frame or transition, leaving the shared skeleton untouched.
func fit_proportions(hero):
	var rig:Skeleton3D=hero.rig
	var foot=hero.footing
	foot.tuning_start=foot.saved.size()
	var gap:float=foot.sole_gap()
	var fit=FITS[hero.tuning.luna_shape]
	leg_ratio=fit[3]
	if hero.tuning.luna_shape!=0:
		foot.saved_scales.append([5,rig.get_bone_pose_scale(5)])
		rig.set_bone_pose_scale(5,rig.get_bone_pose_scale(5)*fit[0])
		for joint in [2,3,4,6,10,7,11]:
			foot.remember(joint)
			rig.set_bone_pose_position(joint,rig.get_bone_pose_position(joint)*(fit[4] if joint in [7,11] else fit[1]))
	for b in [8,9,12,13,15,16,19,20]:
		foot.remember(b)
		rig.set_bone_pose_position(b,rig.get_bone_pose_position(b)*(fit[2] if b<14 else leg_ratio))
	if hero.tuning.luna_shape!=0 and hero.player.current_animation in ["Idle","Walk"]:
		# Leave room for the cuffs without changing two-handed grips.
		for arm in [7,11]:
			var roll:=deg_to_rad(6. if arm==7 else -6.)
			var q:=rig.get_bone_global_pose(arm).basis.get_rotation_quaternion()
			foot.rotate_to(arm,Quaternion(Vector3.BACK,roll)*q)
	foot.set_jump_gap(gap)

func drape(hero):
	hair_contact.update(hero,hair_mat)
	var mat:ShaderMaterial=materials[BODY]
	var rig:Skeleton3D=hero.rig
	var hips:Transform3D=hero.tuning.original_pose(1)
	var shins:=PackedVector3Array()
	for bone in [15,16,17,19,20,21]:
		shins.append(hero.tuning.original_pose(bone).origin)
	mat.set_shader_parameter("shins",shins)
	var front:=0.
	var rear:=0.
	var lift:=0.
	var lateral:=0.
	if hero.player.current_animation!="BodyStudy":
		for i in [15,16,19,20]:
			var v:Vector3=hips.affine_inverse()*hero.tuning.original_pose(i).origin
			front=maxf(front,v.z-.08)
			lateral=maxf(lateral,absf(v.x)-.19)
			rear=maxf(rear,-v.z-.15)
			if i==16 or i==20:lift=maxf(lift,v.y+.68-(.97-leg_ratio)*.74)
	var player:AnimationPlayer=hero.player
	var cloth:=Vector4.ZERO
	var phase:=player.current_animation_position/maxf(.001,player.current_animation_length)
	var stride:=TAU*phase
	var walking_or_running:bool=player.current_animation=="Walk" or player.current_animation in hero.RUN_IDS
	if walking_or_running:
		var run:=player.current_animation!="Walk"
		var amp:=1.0 if run else .48
		# Keep the trailing silhouette and knee clearance independent of the ripple.
		var ripple:=Vector4(.043*sin(stride-.86),.028*sin(2.*stride-.75),.018*cos(2.*stride-.8),.029*sin(stride-1.1))
		cloth=(Vector4(0.,.102,.031,0.)+ripple*.30)*amp
	elif player.current_animation=="Idle":
		cloth=Vector4(.005*sin(stride),.004,.002,.003*cos(stride))
	if player.current_animation in ["StandJump","WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"]:
		var t:=player.current_animation_position/player.current_animation_length
		var moving:=player.current_animation!="StandJump"
		var air:=smoothstep(.07,.35,t)*(1.-smoothstep(.68,.98,t))
		var sway:=sin(TAU*(t-.43))*air
		var side:float=-1. if player.current_animation.ends_with("R") else 1.
		var rise:=smoothstep(.16,.59,t)*(1.-smoothstep(.66,.88,t))
		var settle:=smoothstep(.76,.87,t)*(1.-smoothstep(.87,1.,t))
		cloth=Vector4(side*.045*sway,air*(.125 if moving else .045),.105*rise+.022*settle,side*(.045*rise-.018*settle))
	# Open the folded front only as the knees rise or the feet separate.
	var step:=absf((shins[1]-shins[4]).dot(hips.basis.z.normalized()))
	var spread:=absf((shins[1]-shins[4]).dot(hips.basis.x))
	var opening:=maxf(smoothstep(.24,.78,step),smoothstep(.32,.70,spread))
	opening=maxf(opening,smoothstep(.16,.42,lift))
	if player.current_animation=="Walk":opening*=.15
	var tuck:=0.
	if player.current_animation=="Roll":
		opening*=.32
		if player.get_animation("Roll").get_meta("source","").ends_with("sprinting_forward_roll.fbx"):
			tuck=smoothstep(.025,.22,phase)*(1.-smoothstep(.72,.97,phase))
			opening*=1.-tuck
	mat.set_shader_parameter("roll_tuck",tuck)
	if player.current_animation=="BodyStudy":opening=0.
	mat.set_shader_parameter("opening",opening)
	mat.set_shader_parameter("lateral",lateral)
	mat.set_shader_parameter("great_ripple",.30)
	mat.set_shader_parameter("great_phase",stride if player.current_animation=="GreatRun" else -1.)
	mat.set_shader_parameter("skirt",cloth)
	mat.set_shader_parameter("pelvis",hips.origin)
	var fit=FITS[hero.tuning.luna_shape]
	mat.set_shader_parameter("hem_offset",(1.-leg_ratio)*.74+fit[5])
	mat.set_shader_parameter("taper",fit[6])
	mat.set_shader_parameter("sweep",Vector3(front,rear,lift))
	mat.set_shader_parameter("forward",hips.basis.z.normalized())
	mat.set_shader_parameter("up",hips.basis.y.normalized())
