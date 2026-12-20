extends RefCounted
const BODY=preload("res://heroes/RowanBlackRobe.res")
var mat:ShaderMaterial
func install(hero):
 var body:MeshInstance3D=hero.hands
 for part in hero.model.find_children("*","MeshInstance3D",true,false):
  if part!=body:
   part.hide()
   part.mesh=null
 body.name="BlackRobe"
 body.mesh=BODY
 if not mat:
  mat=ShaderMaterial.new()
  mat.shader=preload("res://black_robe.gdshader")
  var image=Image.new()
  var err=image.load_jpg_from_buffer(BODY.get_meta("base_jpg"))
  if err!=OK:push_error("Rowan atlas unavailable")
  image.generate_mipmaps()
  mat.set_shader_parameter("atlas",ImageTexture.create_from_image(image))
  mat.set_shader_parameter("clouds",preload("res://wind.png"))
 mat.set_shader_parameter("shade_map",hero.shade_map)
 mat.set_shader_parameter("relief",hero.relief)
 mat.set_shader_parameter("paint_mode",hero.paint_mode)
 hero.surfaces.append(mat)
 body.material_override=mat
 body.layers=3
 body.show()
 hero.footing=preload("res://footing.gd").new(hero.rig)
 hero.footing.sample_boots(BODY)
 for bone in ["Foot.L","Toe.L","Foot.R","Toe.R"]:
  hero.shoes.append(hero.rig.find_bone(bone))
 hero.body=MeshInstance3D.new()
 hero.body.hide()
 hero.model.add_child(hero.body)

func drape(hero):
 var hips:Transform3D=hero.tuning.original_pose(1)
 var basis=hips.basis.orthonormalized()
 mat.set_shader_parameter("waist",hips.origin)
 mat.set_shader_parameter("hem_lift",.82*(1.-LEG_SCALE))
 mat.set_shader_parameter("axes",basis)
 var motion=Vector4.ZERO
 var legs=PackedVector3Array()
 var pose=hero.player.current_animation
 var jumping=pose in ["WalkJumpL","WalkJumpR","LightJumpL","LightJumpR","StandJump"]
 var active=pose in hero.RUN_IDS or jumping
 var drift:=0.
 if jumping:
  var standing=pose=="StandJump"
  var air:=inverse_lerp(.25 if standing else 10./60.,.90 if standing else 56./60.,hero.player.current_animation_position)
  # The lower panels lag takeoff slightly and settle just after contact.
  drift=deg_to_rad(3.5)*smoothstep(.04,.55,air)*(1.-smoothstep(.60,1.06,air))
 mat.set_shader_parameter("jump_drift",drift)
 mat.set_shader_parameter("moving",active)
 for b in [15,19]:
  var knee:Vector3=basis.transposed()*(hero.tuning.original_pose(b).origin-hips.origin)
  var ankle:Vector3=basis.transposed()*(hero.tuning.original_pose(b+1).origin-hips.origin)
  legs.append(knee)
  legs.append(ankle)
  motion[0 if b==15 else 1]=maxf(0.,maxf(knee.z-.095,ankle.z-.17))
  motion.z=maxf(motion.z,-ankle.z-.22)
  motion.w=maxf(motion.w,absf(ankle.x)-.19)
 var player=hero.player
 var phase=TAU*player.current_animation_position/maxf(.001,player.current_animation_length)
 var run=player.current_animation in hero.RUN_IDS
 var speed=1. if run else (.43 if player.current_animation=="Walk" else 0.)
 mat.set_shader_parameter("great_phase",phase if pose=="GreatRun" else -1.)
 mat.set_shader_parameter("legs",legs)
 mat.set_shader_parameter("reach",motion)
 mat.set_shader_parameter("sway",Vector2(speed*sin(phase-.84),speed*(1.+.16*cos(2.*phase))))

# Aim in rig space without changing segment lengths or the source animation.
func aim(hero,bone:int,direction:Vector3,weight:float):
 var rig=hero.rig
 var pose:Transform3D=rig.get_bone_global_pose(bone)
 var axis:Vector3=rig.get_bone_global_pose(bone+1).origin-pose.origin
 var turn=Quaternion(axis.normalized(),direction.normalized())
 hero.footing.rotate_to(bone,Quaternion.IDENTITY.slerp(turn,weight)*pose.basis.get_rotation_quaternion())

func gait(hero,clip,phase):
 var run=clip=="Run"
 var jump=clip in ["StandJump","WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"]
 if not run and not jump:return
 var rig=hero.rig
 var air=1. if run else smoothstep(.055,.23,phase)*(1.-smoothstep(.68,.94,phase))
 if air<=0.:return
 var free=hero.run_slot==0 and hero.player.current_animation not in ["GreatRun","ShieldRun","WandRun","BowRun"]
 var hips:Vector3=rig.get_bone_global_pose(1).origin
 var spine:Vector3=rig.get_bone_global_pose(4).origin-hips
 if free:
  var tilt=clampf(atan2(spine.z,spine.y)-(.24 if run else .15),-.09,.35)*air
  hero.footing.pitch("Spine",-rad_to_deg(tilt)*.78)
  hero.footing.pitch("Neck",rad_to_deg(tilt)*.38-5.*air)
 var delta:Vector3=rig.get_bone_global_pose(15).origin-rig.get_bone_global_pose(19).origin
 var drive=clampf(-delta.z/.48,-1.,1.) if run else (-.84 if clip.ends_with("L") else .84)
 for side in [1,-1]:
  var b=7 if side==1 else 11
  var lead=drive*side
  if jump:lead*=1.-.61*smoothstep(.33,.73,phase)
  var leg=14 if side==1 else 18
  if run:
   # Limit heel recovery only during the flight phase, preserving foot plants.
   var heel:Vector3=rig.get_bone_global_pose(leg+2).origin-hips
   var recovery=smoothstep(-.67,-.23,heel.y)*smoothstep(.08,.39,-heel.z)
   if recovery>0.:aim(hero,leg+1,Vector3(.026*side,-.89,-.62),.78*recovery)
  if jump:
   var knee:Vector3=rig.get_bone_global_pose(leg+1).origin

   var stride=clampf((knee.z-hips.z)/.36,0.,1.)
   var tuck=Vector3(.065*side,-1.+.49*stride,.93*stride)
   aim(hero,leg,tuck,.72*air)
   aim(hero,leg+1,Vector3(.035*side,-1.,-.34-.48*(1.-stride)),.64*air)
  if not free:continue
  if clip=="StandJump":lead=.36-.87*smoothstep(.28,.72,phase)
  var arc=.72*lead-.14
  var spread=.20 if run else .48
  aim(hero,b,Vector3(side*spread,-cos(arc),sin(arc)),air)
  var bend=arc+(1.54 if run else 1.36)
  aim(hero,b+1,Vector3(-side*(.13 if run else .04),-cos(bend),sin(bend)),air)
  hero.footing.remember(b+2)
  var neutral=rig.get_bone_rest(b+2).basis.get_rotation_quaternion()
  rig.set_bone_pose_rotation(b+2,rig.get_bone_pose_rotation(b+2).slerp(neutral,.88*air))

# Match Luna's base limb proportions, retaining Rowan's original reach controls.
const LEG_SCALE=.878
func fit_proportions(hero):
 var rig:Skeleton3D=hero.rig
 var foot=hero.footing
 var clearance:float=foot.sole_gap()
 foot.saved_scales.append([5,rig.get_bone_pose_scale(5)])
 rig.set_bone_pose_scale(5,rig.get_bone_pose_scale(5)*1.135)
 for wrist in [9,13]:
  foot.saved_scales.append([wrist,rig.get_bone_pose_scale(wrist)])
  rig.set_bone_pose_scale(wrist,rig.get_bone_pose_scale(wrist)*.96)
 for b in [2,3,4,7,11,8,9,12,13,15,16,19,20]:
  foot.remember(b)
  var ratio=.979
  if b in [7,11]:ratio=.815
  elif b>=14:ratio=LEG_SCALE
  elif b>=8:ratio=.878
  rig.set_bone_pose_position(b,rig.get_bone_pose_position(b)*ratio)
 foot.set_jump_gap(clearance)

# A leather boot has a continuous sole. Remove the imported barefoot toe curl
# and keep the heel swing bounded after the shin recovery correction.
func fit_run_boots(hero):
 var rig:Skeleton3D=hero.rig
 var foot=hero.footing
 var gap:float=foot.sole_gap()
 for ankle in [16,20]:
  var toe=ankle+1
  foot.remember(toe)
  rig.set_bone_pose_rotation(toe,rig.get_bone_rest(toe).basis.get_rotation_quaternion())
  var rest=rig.get_bone_global_rest(ankle).basis.orthonormalized()
  var basis=rig.get_bone_global_pose(ankle).basis.orthonormalized()*rest.inverse()
  var pitch=atan2(-basis.z.y,basis.z.z)
  var yaw=atan2(-basis.x.z,basis.x.x)
  var roll=asin(clampf(basis.x.y,-1.,1.))
  var flex=clampf((pitch-deg_to_rad(12.))*.83,-.25,1.24)
  var target=Basis(Vector3.UP,yaw*.48)*Basis(Vector3.BACK,roll*.32)*Basis(Vector3.RIGHT,flex)
  foot.rotate_to(ankle,(target*rest).get_rotation_quaternion())
 foot.set_jump_gap(gap)
