extends Node3D
const GOLD="e5b756"
const PALE="ffe4a0"
const DARK="343447"
const BLUE="205568"
const WOOD="844633"
const SEA="57ecd6"
var actor
var hair_action:=false
var mats={}
var sword:=preload("res://weapons/sword.gd").new()
var great:=preload("res://weapons/greatsword.gd").new()
var shield:=preload("res://weapons/shield.gd").new()
var wand:=preload("res://weapons/wand.gd").new()
var bow:=preload("res://weapons/bow.gd").new()
var arrow:=preload("res://weapons/arrow.gd").new()
var orb:=Node3D.new()
var strings=[]
var axes={}
var gloves:MeshInstance3D:
	get:return actor.hands if actor and rig==actor.rig else null
const DRAW_SHIFT:=Vector3(-.104,.028,0.)
const NOCK_OFFSET:=Vector3(-.039,.056,0.)
var preview_origin:=Vector3.ZERO
var preview_axis:=Vector3.ZERO
var wrist_links:Array[MeshInstance3D]=[]
func close_hand(left:float,right:float,holding:=false):
	if gloves:
		gloves.set_blend_shape_value(0,0. if holding else left)
		gloves.set_blend_shape_value(1,0. if holding else right)
		gloves.set_blend_shape_value(2,left if holding else 0.)
		gloves.set_blend_shape_value(3,right if holding else 0.)
var rig:Skeleton3D

func material(col:String):
	if not mats.has(col):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://figure.gdshader")
		m.set_shader_parameter("sun_ray",actor.SUN)
		m.set_shader_parameter("pigment",Color(col))
		m.set_shader_parameter("clouds",preload("res://wind.png"))
		m.set_shader_parameter("shade_map",actor.shade_map)
		m.set_shader_parameter("relief",actor.relief)
		m.set_shader_parameter("trim",col in [PALE,GOLD,SEA])
		actor.surfaces.append(m)
		mats[col]=m
	return mats[col]

func part(parent,mesh,col,at:Vector3):
	var p:=MeshInstance3D.new()
	p.mesh=mesh
	p.material_override=material(col)
	p.layers=3
	parent.add_child(p)
	p.position=at
	return p

func rod(parent,a:Vector3,b:Vector3,r:float,col:String,top:float=-1.):
	var mesh:=CylinderMesh.new()
	mesh.height=a.distance_to(b)
	mesh.top_radius=r if top<0. else top
	mesh.bottom_radius=r
	mesh.radial_segments=8
	mesh.rings=0
	var p=part(parent,mesh,col,(a+b)*.5)
	p.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return p

func gem(parent,at,size,col):
	var s:=SphereMesh.new()
	s.radial_segments=8
	s.rings=4
	var p=part(parent,s,col,at)
	p.scale=size
	return p

func mount(h,data):
	actor=h
	if h.index==1:h.white_character.hair_contact.kit=self
	rig=h.rig
	release_from=Vector3(data.release.from[0],data.release.from[1],data.release.from[2])+DRAW_SHIFT
	release_axis=Vector3(data.release.forward[0],data.release.forward[1],data.release.forward[2])
	assert(gloves and gloves.get_blend_shape_count()>=4)
	visibility_changed.connect(func():
		if not visible:
			actor.two_handed=false
			actor.bow_draw=0.
			set_grip_mesh(false)
			close_hand(0.,0.))
	h.model.add_child(self)
	for side in ["L","R"]:
		axes[side]=[]
		for a in data.hand[side]: axes[side].append(Vector3(a[0],a[1],a[2]))
	for item in [sword,shield,wand,great,bow,arrow]:
		add_child(item)
		item.build(self)
	for side in 2:
		var mesh:=CapsuleMesh.new()
		mesh.radius=.5
		mesh.height=2.
		mesh.radial_segments=16
		mesh.rings=5
		var link:MeshInstance3D=part(self,mesh,"ffd3b1" if h.index else "f3bf93",Vector3.ZERO)
		link.hide()
		wrist_links.append(link)
	add_child(orb)
	gem(orb,Vector3.ZERO,Vector3.ONE*.157,SEA)
	for i in 3:
		var ring:=TorusMesh.new()
		ring.inner_radius=.126
		ring.outer_radius=.138
		ring.rings=20
		ring.ring_segments=5
		part(orb,ring,PALE,Vector3.ZERO).rotation.x=i*PI/3.
	spell_mesh()
	hide()

func set_grip_mesh(straight:bool):
	if is_instance_valid(gloves):actor.set_grip(straight)

# Fill the inside of the wrist between the two independently skinned cuts.
func fit_wrists():
	if actor.fixed_costume:return
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var joint:=9+4*i
		var skin:=rig.get_bone_global_pose(joint-1)*rig.get_bone_global_rest(joint-1).affine_inverse()
		var seam:=Vector3(side*(.012 if actor.index else .032),.028,-.034 if actor.index else -.017)
		var start:Vector3=global_transform.affine_inverse()*rig.global_transform*(skin*(rig.get_bone_global_rest(joint).origin+seam))
		var end:Vector3=actor.grip_l if i==0 else actor.grip_r
		var span:=end-start
		var link:=wrist_links[i]
		var width:=.048 if actor.index else .059
		link.position=start+span*.42
		link.quaternion=Quaternion(Vector3.UP,span.normalized())
		link.scale=Vector3(width,span.length()*.49,width)
		link.visible=not actor.body.visible

func bone(key:String)->Transform3D:
	return global_transform.affine_inverse()*rig.global_transform*rig.get_bone_global_pose(rig.find_bone(key))

# Drive both grips from one handle. Solve arms after the pose and before
# rendering so the existing clips and character-specific lengths stay intact.
const GRIP_HALF_SPAN:=.098
const GUARD_OFFSET:=.070

func palm_offset(a:Array)->Vector3:
	if actor.index==0 and actor.fixed_costume:return a[1]*.076-a[2]*.018+a[0]*.026
	return a[1]*(.069 if actor.index else .076)-a[2]*(.04 if actor.index else .08)-a[0]*(.023 if actor.index else .0)

func forward_edge(axis:Vector3,spin:Basis)->Vector3:
	var edge:=spin.z.slide(axis)
	if edge.length_squared()<.000001:edge=spin.x.slide(axis)
	return edge.normalized()

# Lab frame 004 (4/30 s), captured after the two-handed grip solve.
# Local joints and chest-relative blade travel together through the stride.
const GREAT_HOLD=preload("res://heroes/LunaGreatHold004.tres")
const ROWAN_HOLD=preload("res://heroes/RowanGreatHold004.tres")
func hold_great_run():
	var hold:Resource=ROWAN_HOLD if actor.index==0 else GREAT_HOLD
	for b in range(6,14):
		var key:="joint"+str(b) if actor.index==0 else rig.get_bone_name(b).replace(".","_")
		var local:Transform3D=hold.get_meta(key)
		actor.footing.remember(b)
		rig.set_bone_pose_position(b,local.origin)
		rig.set_bone_pose_rotation(b,local.basis.get_rotation_quaternion())
	great.transform=bone("Chest")*hold.get_meta("blade")
	# Keep both palms and the blade together in the captured chest frame.
	var offset:=Vector3(0.,-.012,-.087) if actor.index==0 else Vector3(0.,-.023,-.026)
	var shift:=rig.get_bone_global_pose(3).basis*offset
	for b in [7,11]:
		var hand:=rig.get_bone_global_pose(b+2)
		var elbow:=rig.get_bone_global_pose(b+1).origin
		var pole:=elbow-rig.get_bone_global_pose(b).origin
		actor.footing.solve([b,b+1,b+2],[hand.origin+shift,hand.basis.get_rotation_quaternion()],pole)
	great.position+=global_transform.basis.inverse()*rig.global_transform.basis*shift

func great_pose(t:float,id:String,spin:Basis):
	if actor.fixed_costume and actor.player.current_animation=="GreatRun" and id in ["GreatRun","Run"]:
		hold_great_run()
		return
	var striking:=id=="Chop"
	var cutting:=id in preload("res://weapon_bar.gd").GREAT_CHAIN
	var chest:=rig.get_bone_global_pose(3).origin
	var sweep:=great.swing(t) if striking else Vector4.ZERO
	var downstroke:=smoothstep(.37,.585,t)
	var wind:=smoothstep(.0,.37,t)*(1.-downstroke) if striking else 0.
	var strike:=downstroke*(1.-smoothstep(.65,.97,t)) if striking else 0.
	if striking:
		var twist:=Quaternion(Vector3.UP,-.20*sweep.w)
		actor.footing.rotate_to(3,twist*rig.get_bone_global_pose(3).basis.get_rotation_quaternion())
	var yaw:=.58-.42*wind-.72*strike-.29*sweep.w
	var pitch:=.78-1.53*wind+1.19*strike
	var frame:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	# Keep the greatsword's longer handle clear of the head on the upswing.
	var pivot:=chest+Vector3(-.045+.46*sweep.x,-.10+.645*sweep.y+.06*wind-.045*strike,.358+.29*sweep.z+.061*strike)
	# Keep the lower grip in front of the opposite shoulder during windup.
	pivot+=Vector3(.075,0.,.215)*wind
	# Keep the pommel and lower hand outside the coat on the follow-through.
	if striking:
		pivot.z=maxf(pivot.z,chest.z+.358+.157*strike+.088*wind)
		pivot.x=clampf(pivot.x,chest.x-.17,chest.x+.17)
	if cutting:
		# Source palm track supplies direction. Keep the retargeted pose
		# and fit the two palms to the character's actual hilt spacing.
		var handles:Array=actor.player.get_animation(id).get_meta("handles")
		var sample:=clampf(t,0.,1.)*(handles.size()-1)
		var k:=mini(floori(sample),handles.size()-2)
		frame=spin*Basis(handles[k].slerp(handles[k+1],sample-k))
		pivot=(rig.get_bone_global_pose(9)*palm_offset(axes.L)+rig.get_bone_global_pose(13)*palm_offset(axes.R))*.5
	if actor.player.current_animation=="GreatRun" and id in ["GreatRun","Run"]:
		var palms:Vector3=(rig.get_bone_global_pose(9).origin+rig.get_bone_global_pose(13).origin)*.5
		pivot=palms+Vector3(.115,-.035,.125)
		pivot.z=maxf(pivot.z,chest.z+.28)
		frame=Basis(Vector3.UP,-.74)*Basis(Vector3.RIGHT,.94+(palms.y-chest.y)*.6)
	if id=="Roll":
		var turn:=rig.get_bone_global_pose(1).basis*rig.get_bone_global_rest(1).basis.inverse()
		frame=turn*frame
		pivot=chest+turn*(pivot-chest)
	if actor.index==0 and id in ["Idle","Walk","Run","Guard"]:
		pivot.z-=.043
	if id in ["Run","GreatRun"]:pivot.z-=.034 if actor.index==0 else .024
	var axis:=frame.y
	var wrists:Array[Vector3]=[]
	var rotations:Array[Quaternion]=[]
	var centers:Array[Vector3]=[]
	var reaches:Array[float]=[]
	for side in [1.,-1.]:
		var b:=7 if side>0. else 11
		var a=axes.L if side>0. else axes.R
		var palm:=palm_offset(a)
		# Rotate the wrist around the grip as the blade passes horizontal.
		var wrist:Vector3=-frame.z+spin.x*side*(.95+.42*strike)
		wrist=wrist.slide(axis).normalized()
		var hand:=Basis(axis,-wrist,axis.cross(-wrist))*Basis(a[0],a[1],a[0].cross(a[1])).inverse()
		if cutting:
			hand=rig.get_bone_global_pose(b+2).basis.orthonormalized()
			# Keep the authored roll, but align the tunnel through the fist with the hilt.
			hand=Basis(Quaternion((hand*a[0]).normalized(),axis.normalized()))*hand
		var offset:=hand*palm*rig.get_bone_global_pose(b+2).basis.get_scale().x
		wrists.append(-axis*side*GRIP_HALF_SPAN-offset)
		rotations.append(hand.get_rotation_quaternion())
		var shoulder:=rig.get_bone_global_pose(b).origin
		var elbow:=rig.get_bone_global_pose(b+1).origin
		centers.append(shoulder-wrists.back())
		reaches.append(shoulder.distance_to(elbow)+elbow.distance_to(rig.get_bone_global_pose(b+2).origin)-.006)
	# Move the common handle into both arms' reach before bending either
	# elbow. Independently clamping the hands can flip the blade mid-swing.
	for iteration in 12:
		for i in 2:
			pivot=centers[i]+(pivot-centers[i]).limit_length(reaches[i])
	for i in 2:
		var b:=7+4*i
		var pole:=Vector3.ZERO
		if striking or id in ["Idle","Walk","Run","GreatRun"]:
			# The single-handed source clip folds the free elbow across the grip.
			pole=spin*Vector3(1. if i==0 else -1.,-.72+.46*wind,-.22)
		actor.footing.solve([b,b+1,b+2],[pivot+wrists[i],rotations[i]],pole)
	# Local +X is the cutting edge. Project character forward onto the
	# plane normal to the hilt, preserving both grips and the FBX tip path.
	var edge:=forward_edge(axis,spin) if cutting else frame.z
	var local:=global_transform.affine_inverse()*rig.global_transform
	great.transform=local*Transform3D(Basis(edge,axis,edge.cross(axis)),pivot+axis*GUARD_OFFSET)

# The unarmed sprint swings the fist across the chest. Use its rhythm
# for the grip, then solve the whole arm so the hilt stays in the palm.
func running_grip(wand_grip:bool):
	var wrist:=rig.find_bone("Hand.R")
	var elbow:=rig.get_bone_parent(wrist)
	var shoulder:=rig.get_bone_parent(elbow)
	var hand:=rig.get_bone_global_pose(wrist)
	var chest:=rig.get_bone_global_pose(rig.find_bone("Chest")).origin
	var swing:=clampf((hand.origin.z-chest.z)*2.,-.52,.62)
	var dedicated:bool=actor.player.current_animation in ["ShieldRun","WandRun"]
	var shaft:=Vector3(-.23,1.,.22+swing*.49).normalized()
	if dedicated:
		shaft=Vector3(-.36,1.,-.23+swing*.55).normalized()
	var fingers:=Vector3.BACK.slide(shaft).normalized()
	var frame:=Basis(shaft,fingers,shaft.cross(fingers))
	var local:=Basis(axes.R[0],axes.R[1],axes.R[0].cross(axes.R[1]))
	var rotation:Basis=frame*local.inverse()
	var grip:=chest+Vector3(-.374,-.173+.30*(hand.origin.y-chest.y),.183+.22*swing)
	if dedicated:
		grip=hand.origin+Vector3(0.,-.025,.06)
		grip.x-=.055
	grip.x=minf(grip.x,-.355)
	if wand_grip and not dedicated:grip.x+=.032
	if not wand_grip and actor.index==0:
		grip+=Vector3(.025,0.,-.04)
	if not wand_grip:
		grip.x=minf(grip.x+.046,-.285)
		grip.z=lerpf(grip.z,chest.z,.09)
	var target:=grip-rotation*palm_offset(axes.R)*hand.basis.get_scale().x
	actor.footing.solve([shoulder,elbow,wrist],[target,rotation.get_rotation_quaternion()],Vector3(-.64,-.66,-1.))

# Solve the grip and wrist together. The bow lies along the closed fingers'
# grip axis and the string passes outside the sleeve, away from the knees.
func running_bow()->Basis:
	var wrist:=rig.find_bone("Hand.L")
	var elbow:=rig.get_bone_parent(wrist)
	var hand:=rig.get_bone_global_pose(wrist)
	var swing:=clampf(hand.origin.z,-.24,.44)
	var shaft:=Vector3(0.,1.,.48+.52*swing).normalized()
	var forward:=Vector3.BACK.slide(shaft).normalized()
	var fingers:=(forward+Vector3.RIGHT*.15).normalized()
	var local:=Basis(axes.L[0],axes.L[1],axes.L[0].cross(axes.L[1]))
	var rotation:=Basis(shaft,fingers,shaft.cross(fingers))*local.inverse()
	var grip:=Vector3(.405+.24*(hand.origin.x-.22),hand.origin.y+.07,.215+.58*swing)
	var target:=grip-rotation*palm_offset(axes.L)*hand.basis.get_scale().x
	actor.footing.solve([rig.get_bone_parent(elbow),elbow,wrist],[target,rotation.get_rotation_quaternion()],Vector3(.34,-.36,-1.))
	# Keep the forearm roll continuous with the grip, including the attached cuff.
	var rest_axis:=rig.get_bone_global_rest(wrist).origin-rig.get_bone_global_rest(elbow).origin
	var hand_frame:=rotation*rig.get_bone_global_rest(wrist).basis.inverse()
	var reach:=rig.get_bone_global_pose(wrist).origin-rig.get_bone_global_pose(elbow).origin
	var bend:=Quaternion((hand_frame*rest_axis).normalized(),reach.normalized())
	actor.footing.rotate_to(elbow,bend*(hand_frame*rig.get_bone_global_rest(elbow).basis).get_rotation_quaternion())
	actor.footing.rotate_to(wrist,rotation.get_rotation_quaternion())
	var aim:=(forward-Vector3.RIGHT*.82).normalized()
	return Basis(shaft.cross(aim),shaft,aim)

func update(m,t:float,override_gear:="",spin:=Basis.IDENTITY):
	var id:String=m.id
	var gear:String=m.gear if override_gear=="" else override_gear
	hair_action=id in ["Cut","Reverse","Sweep","Rush","Combo","Bash","Raise","Hold","Deflect","Wand","Spark","Bolt","Surge","Storm","Nova","Channel","Nock","Aim","Pull","Shot","Loose","AimWalk"]
	visible=gear!=""
	actor.two_handed=gear=="great"
	if id not in ["Shot","Loose","Aim","Pull","AimWalk"]:preview_axis=Vector3.ZERO
	actor.bow_draw=0.
	set_grip_mesh(gear in ["great","bow"])
	for link in wrist_links:link.hide()
	if not visible and id in ["StandJump","WalkJumpL","WalkJumpR","LightJumpL","LightJumpR"]:
		# Finish closing by takeoff and release after contact.
		var curl:=smoothstep(.02,.18,t) if id=="StandJump" else smoothstep(.015,.13,t)
		var relax:=smoothstep(.76,.95,t)
		var grip:=curl*(1.-relax)*(.20 if actor.index==1 else 1.)
		if actor.index==0 and actor.fixed_costume:grip*=.56
		close_hand(grip,grip)
		return
	if not visible and id in ["RunStopL","RunStopR"]:
		var grip:float=actor.RUN_GRIP*(1.-smoothstep(.06,.74,t))
		close_hand(grip,grip)
		return
	if not visible and id=="Run":
		close_hand(actor.RUN_GRIP,actor.RUN_GRIP)
		return
	close_hand(1. if gear in ['shield','bow','great'] else 0.,1. if gear in ['shield','sword','wand','great','bow'] else 0.,true)
	if not visible:return
	great.visible=gear=="great"
	if great.visible:great_pose(t,id,spin)
	if id in ["Run","ShieldRun","WandRun","RunStopL","RunStopR"] and gear in ["shield","sword","wand"]:
		running_grip(gear=="wand")
	var bow_run:bool=gear=="bow" and actor.run_clip()=="BowRun" and id in ["Run","BowRun","RunStopL","RunStopR"]
	var carry_frame:=running_bow() if bow_run else Basis.IDENTITY
	if actor.index==0 and gear in ["shield","sword"] and id in ["Guard","Idle","Walk"]:
		var hand:=rig.get_bone_global_pose(13)
		actor.footing.solve([11,12,13],[hand.origin+Vector3(.018,0.,-.04),hand.basis.get_rotation_quaternion()],Vector3(-.6,-.7,-1.))
	var r:=bone("Hand.R")
	var l:=bone("Hand.L")
	var right:Vector3=r*palm_offset(axes.R)
	var left:Vector3=l*palm_offset(axes.L)
	if great.visible:
		actor.grip_l=left
		actor.grip_r=right
		fit_wrists()
	var blade:Vector3=(r.basis*(axes.R[0]+axes.R[1]*.37)).normalized()
	sword.visible=gear in ["shield","sword"]
	shield.visible=gear=="shield"
	wand.visible=gear=="wand"
	bow.visible=gear=="bow"
	arrow.visible=false
	orb.visible=gear in ["wand","magic"] and m.gear!="" and id!="Mage"
	if sword.visible or wand.visible:
		var item:Node3D=wand if wand.visible else sword
		item.position=right
		var edge:Vector3=(r.basis*axes.R[1]).slide(blade).normalized()
		if sword.visible and id in ["Cut","Reverse","Sweep","Chop","Rush","Combo"]:
			edge=forward_edge(blade,spin)
		item.basis=Basis(edge,blade,edge.cross(blade)).orthonormalized()
		if id in ["Draw","Sheathe"]:
			var amount:=smoothstep(.01,.35,t) if id=="Draw" else 1.-smoothstep(.54,.99,t)
			item.scale.y=maxf(.01,amount)
	if shield.visible:
		var elbow:=bone("Forearm.L").origin
		var center:=elbow.lerp(left,.63)
		var out:=center-bone("Chest").origin
		out.y*=.28
		out=out.normalized()
		if id in ["Bash","Hold","Raise","Low","Deflect"]: out=out.lerp(Vector3.BACK,.7).normalized()
		shield.position=center+out*.143
		shield.quaternion=Quaternion(Vector3.BACK,out)
		var grip:=shield.transform.affine_inverse()*left
		var across:=Vector3.UP
		var base:=Vector3(grip.x,grip.y,-.025)
		var anchors:=[base-across*.12,grip-across*.085,grip+across*.085,base+across*.12]
		for i in 3:
			var link:Vector3=anchors[i+1]-anchors[i]
			straps[i].position=anchors[i]+link*.5
			straps[i].quaternion=Quaternion(Vector3.UP,link.normalized())
			straps[i].scale.y=link.length()
	wisps.visible=orb.visible
	if orb.visible:cast(id,t,right+blade*.69 if wand.visible else left.lerp(right,.5)+Vector3.BACK*.135)
	if bow.visible:
		var progress:=t
		var release:=2.
		if id=="Shot":
			progress=t*74./31.
			release=(t*74.-53.)/21.
		elif id=="Loose": release=t
		var draw:=0. if id=="Archer" or m.gear=="" else 1.
		if id in ["Nock","Shot"]: draw=smoothstep(.52,.81,progress)
		if release<2.: draw*=1.-smoothstep(.015,.13,release)
		# Hold the aiming posture through the release, then relax the wrists.
		var reach_weight:=draw if release<0. or release>=2. else 1.-smoothstep(.12,.56,release)
		actor.bow_draw=reach_weight
		var side_step:=DRAW_SHIFT*reach_weight
		if reach_weight>0.:
			var pull_hand:=rig.get_bone_global_pose(13)
			var offset:Vector3=rig.global_basis.inverse()*global_basis*side_step
			actor.footing.solve([11,12,13],[pull_hand.origin+offset,pull_hand.basis.get_rotation_quaternion()])
			right=bone("Hand.R")*palm_offset(axes.R)
			left+=side_step*.68
		if release<2. and release>=0.:
			var open:=smoothstep(0.,.12,release)*(1.-smoothstep(.48,.94,release))
			close_hand(1.,1.-.76*open,true)
		var line:Vector3=(left-right).normalized()
		var aim:=Vector3.BACK.lerp(line,draw*.94).normalized()
		var up:Vector3=(l.basis*axes.L[0]).normalized()
		if up.y<0: up=-up
		up=up.lerp(Vector3.UP,.65).normalized()
		if bow_run:
			aim=carry_frame.z
			up=carry_frame.y
		elif id in ["Shot","Nock","Aim","Loose","Pull","AimWalk"]:
			# Rotate about the palm so the bow stays in the finger channel.
			var hand:=rig.get_bone_global_pose(9)
			var target_up:Vector3=rig.global_basis.inverse()*global_basis*up.slide(aim).normalized()
			var turn:=Quaternion((hand.basis*axes.L[0]).normalized(),target_up.normalized())
			var rotation:=Basis(turn)*hand.basis
			var wrist:Vector3=hand*palm_offset(axes.L)-rotation*palm_offset(axes.L)
			wrist+=rig.global_basis.inverse()*global_basis*side_step*.68
			actor.footing.solve([7,8,9],[wrist,rotation.orthonormalized().get_rotation_quaternion()])
			left=bone("Hand.L")*palm_offset(axes.L)
			aim=Vector3.BACK.lerp((left-right).normalized(),draw).normalized()
		var normal:=up.cross(aim).normalized()
		actor.grip_l=left
		actor.grip_r=right
		fit_wrists()
		bow.transform=Transform3D(Basis(normal,aim.cross(normal),aim),left)
		var notch:=bow.transform.affine_inverse()*right
		var pull:=Vector3(0,0,-.235).lerp(notch,draw)
		# Keep the arrow's hand clearance and bring the string to its nock.
		# Fade the offset as the string returns to the bow's centre plane.
		pull+=NOCK_OFFSET*smoothstep(0.,.05,draw)
		actor.nock=bow.transform*pull
		actor.shaft_dir=aim
		for i in 2:
			var start:=Vector3(0.,-.76 if i==0 else .76,-.235)
			var span:=pull-start
			strings[i].position=start+span*.5
			strings[i].quaternion=Quaternion(Vector3.UP,span.normalized())
			strings[i].scale.y=span.length()
		var flying:=release>=0. and release<.44
		if launched and id=="Shot":return
		arrow.visible=draw>.05 or flying
		if flying:
			var sec:=release*.7
			var axis:=release_axis if preview_axis==Vector3.ZERO else preview_axis
			var origin:=fallback_nock() if preview_axis==Vector3.ZERO else preview_origin
			arrow.position=origin+axis*sec*16.+Vector3.DOWN*4.9*sec*sec
			arrow.quaternion=Quaternion(Vector3.UP,(axis*16.+Vector3.DOWN*sec*9.8).normalized())
		elif arrow.visible:
			arrow.position=bow.transform*pull
			arrow.quaternion=Quaternion(Vector3.UP,aim)
			if draw>.99:
				preview_origin=arrow.position
				preview_axis=aim
var release_from:=Vector3.ZERO
var release_axis:=Vector3.BACK
var launched:=false
var launch_origin:=Vector3.ZERO
var launch_velocity:=Vector3.ZERO

func fallback_nock()->Vector3:
	return release_from+Vector3.UP.cross(release_axis).normalized()*NOCK_OFFSET.x+Vector3.UP*NOCK_OFFSET.y

func launch_arrow(direction:=Vector2.ZERO):
	# For a tap before nocking, use the authored release pose.
	launched=bow.is_visible_in_tree() and arrow.visible
	if launched:
		launch_origin=arrow.global_position
		launch_velocity=arrow.global_basis.y*16.
	else:
		launch_origin=global_transform*fallback_nock()
		launch_velocity=global_basis*release_axis*16.
		launched=true
	if direction!=Vector2.ZERO:
		var horizontal:=Vector2(launch_velocity.x,launch_velocity.z).length()
		launch_velocity=Vector3(direction.x*horizontal,launch_velocity.y,direction.y*horizontal)

var wisps:=Node3D.new()
var cast_ring:=MeshInstance3D.new()
var stars=[]
var straps=[]

func spell_mesh():
	add_child(wisps)
	var light=StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color("b4ffeb")
	light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring:=TorusMesh.new()
	ring.inner_radius=.972
	ring.outer_radius=1.
	ring.rings=60
	ring.ring_segments=6
	cast_ring.mesh=ring
	cast_ring.material_override=light
	wisps.add_child(cast_ring)
	for i in 14:
		var star=MeshInstance3D.new()
		var diamond=SphereMesh.new()
		diamond.radial_segments=4
		diamond.rings=1
		star.mesh=diamond
		star.material_override=light
		wisps.add_child(star)
		stars.append(star)
	for strand in orb.get_children():
		strand.layers=1
		if strand.mesh is TorusMesh:strand.material_override=light

func cast(id:String,t:float,tip:Vector3):
	var impact:float={"Wand":.47,"Spark":.41,"Bolt":.51,"Surge":.66,"Nova":.48,"Storm":.37,"Channel":.52,"Barrier":.8,"Heal":.54}.get(id,.5)
	var floor_spell:=id in ["Nova","Heal"]
	var steady:=id in ["Channel","Barrier","Storm"]
	var u:=clampf((t-impact)/.31,0.,1.)
	var power:=smoothstep(.0,impact,t)*(1.-smoothstep(.04,1.,u))
	if steady:power=.86+.11*sin(TAU*t*3.)
	var center:=tip
	var radius:=.13+.25*power
	if floor_spell:
		center=Vector3(.0,.035,.22)
		radius=.29+1.1*power+u*.57
	elif not steady:
		radius+=u*.47
		wisps.position=tip
	orb.position=tip
	orb.scale=Vector3.ONE*(.06+power*(.74 if wand.visible else 1.27))
	orb.rotation=Vector3(t*7.,t*10.,t*3.)
	wisps.position=center
	cast_ring.visible=power>.15
	cast_ring.scale=Vector3.ONE*radius
	cast_ring.rotation.x=0. if floor_spell else PI*.5
	wisps.visible=power>.015
	for i in stars.size():
		var phase:=TAU*i/stars.size()+t*4.
		var h:=fposmod(i*.618+t*2.,1.)
		var dist:=radius*(.62+.58*h)
		var p=Vector3(cos(phase),sin(phase),0)*dist
		if floor_spell:p=Vector3(p.x,h*.76,p.y)
		else:p.z=(h-.5)*radius
		stars[i].position=p
		stars[i].scale=Vector3(.034,.089,.034)*power*sin(h*PI)
		stars[i].rotation.z=phase
