extends Node3D

# AnimStudio/RPG/fbx/3/great_sword_slash(3).fbx, direction retarget
# to Rowan-Quest, every other 30 Hz frame. Wrist midpoint relative to
# chest (metres) and forward component of the shoulder line.
const SLASH:=[
	Vector4(-.019,-.241,.281,.045),Vector4(-.021,-.206,.302,.071),
	Vector4(-.069,-.209,.295,.172),Vector4(-.220,-.222,.197,.546),
	Vector4(-.369,-.159,-.001,.890),Vector4(-.434,-.005,-.151,.954),
	Vector4(-.388,.204,-.171,.938),Vector4(-.323,.380,-.024,.980),
	Vector4(-.204,.414,.354,.695),Vector4(.087,.170,.579,-.049),
	Vector4(.242,-.141,.409,-.539),Vector4(.370,-.234,.124,-.896),
	Vector4(.371,-.190,-.093,-.955),Vector4(.365,-.196,-.077,-.910),
	Vector4(.307,-.213,.094,-.769),Vector4(.203,-.169,.274,-.526),
	Vector4(.091,-.119,.358,-.352),Vector4(.037,-.132,.372,-.282),
	Vector4(.007,-.190,.332,-.115),Vector4(-.019,-.241,.281,.045)]

func swing(t:float)->Vector4:
	var frame:=clampf(t,0.,1.)*(SLASH.size()-1)
	var i:=mini(floori(frame),SLASH.size()-2)
	var sample:Vector4=SLASH[i].cubic_interpolate(SLASH[i+1],SLASH[maxi(i-1,0)],SLASH[mini(i+2,SLASH.size()-1)],frame-i)
	return (sample-SLASH[0])*smoothstep(0.,.12,t)*(1.-smoothstep(.84,1.,t))

# Speed up only the drive. Lift, foot plant and recovery use clip time.
func strike_time(t:float)->float:
	return .365+(t-.365)*1.2

# Coil with the lift, then turn with the hands and dip the right shoulder.
func chest_lift(t:float)->float:
	return smoothstep(.01,.32,t)*(1.-smoothstep(.38,.608,strike_time(t)))

func chest_yaw(t:float)->float:
	var follow:=smoothstep(.38,.608,strike_time(t))*(1.-smoothstep(.715,1.,t))
	return deg_to_rad(25.2*chest_lift(t)-28.*follow)

func chest_dip(t:float)->float:
	return smoothstep(.425,.635,strike_time(t))*(1.-smoothstep(.69,.97,t))

# Short left lead step based on Cut. Apply before gait blending
# and terrain fitting so locomotion can replace the stance completely.
func stance(actor,t:float):
	var feet=actor.footing
	var rig:Skeleton3D=feet.rig
	var hips:int=feet.hips
	var size:float=feet.scale_factor
	var push:=smoothstep(0.,.11,t)*(1.-smoothstep(.11,.255,t))
	var land:=smoothstep(.055,.295,t)*(1.-smoothstep(.755,.975,t))
	var load_left:=smoothstep(.145,.375,t)*(1.-smoothstep(.395,.61,strike_time(t)))
	var press:=smoothstep(.395,.58,strike_time(t))*(1.-smoothstep(.675,.875,t))
	var recover:=smoothstep(.71,.84,t)*(1.-smoothstep(.84,1.,t))
	var rise:=sin(PI*land)
	var left:=rig.get_bone_global_pose(feet.legs[0][2])
	var right:=rig.get_bone_global_pose(feet.legs[1][2])
	var support:=rig.get_bone_global_pose(feet.legs[1][0]).origin
	left.origin+=Vector3(.195*land,.073*rise,.3015*land)*size
	var offset:=Vector3(-.031*push+.126*load_left-.032*press-.028*recover,
		-.014*push-.065*land-.058*load_left-.04*press-.023*recover,
		.9*(.083*land+.138*load_left+.061*press))
	var spine:=rig.get_bone_global_pose(2).basis.get_rotation_quaternion()
	var hip_turn:=deg_to_rad(10.*load_left-15.*press)
	feet.remember(hips)
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+offset*size)
	feet.rotate_to(hips,Quaternion(Vector3.UP,hip_turn)*rig.get_bone_global_pose(hips).basis.get_rotation_quaternion())
	feet.solve(feet.legs[0],[left.origin,left.basis.get_rotation_quaternion()])
	feet.solve(feet.legs[1],[right.origin,right.basis.get_rotation_quaternion()])
	# Body tuning scales both leg segments after IK. Match the support
	# hip's travel to that scale so the rear boot stays put.
	var leg_delta:float=actor.tuning.current().shape[11]*.01
	var travel:=rig.get_bone_global_pose(feet.legs[1][0]).origin-support
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+travel.slide(Vector3.UP)*leg_delta)
	# Let the trunk trail the hands slightly through impact and recovery.
	var follow:=chest_dip(t)
	var lean:=Quaternion(Vector3.RIGHT,deg_to_rad(9.*follow+6.*load_left))
	var roll:=Quaternion(Vector3.BACK,deg_to_rad(4.*follow-4.5*load_left))
	feet.rotate_to(2,roll*lean*spine)

func diagonal_cut(t:float)->Transform3D:
	var lift:=smoothstep(0.,.325,t)
	var drive:=smoothstep(.365,.554,strike_time(t))
	var blade:=smoothstep(.396,.5685,strike_time(t))
	var settle:=smoothstep(.635,1.,t)
	var active:=lift*(1.-settle)
	# Keep the grip forward of the face, then extend through the cut.
	var high:=Vector3(.24,.335,.317)
	var low:=Vector3(-.201,-.28,.344)
	var arc:=high.lerp(low,drive)
	arc.z+=.155*sin(PI*drive)
	var grip:=Vector3(-.045,-.10,.358).lerp(arc,active)
	# Return through the front of the stance without spinning around
	# a vertical blade. Keep the same edge leading throughout the cut.
	var yaw:=lerpf(.58,lerpf(1.49,-1.39,blade),active)
	var pitch:=lerpf(.78,PI*.5,active)
	var tilt:=lerpf(.4305,.46,blade)*active
	var frame:=Basis(Vector3.BACK,tilt)*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	return Transform3D(frame,grip)

func build(kit):
	name="Greatsword"
	var u:=Vector3.UP
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	kit.rod(self,-u*.34,u*.135,.026,"49302b")
	for i in 10:kit.rod(self,u*(-.32+i*.044),u*(-.31+i*.044),.028,kit.GOLD if i in [0,5,9] else "96533b")
	kit.gem(self,-u*.36,Vector3(.092,.128,.092),kit.GOLD)
	for side in [-1.,1.]:
		kit.rod(self,u*.134,u*.077+x*side*.19,.052,kit.BLUE,.032)
		kit.rod(self,u*.077+x*side*.19,u*.155+x*side*.242,.034,kit.GOLD,.006)
		kit.gem(self,u*.15+z*.048*side,Vector3(.114,.148,.053),kit.GOLD)
		kit.gem(self,u*.15+z*.072*side,Vector3(.070,.092,.038),"397e7c")
	# Diamond-section steel with two contrasting bevels and a long central fuller.
	var rings=[[.14,.076,.025],[.26,.112,.033],[.36,.088,.028],[1.19,.067,.018],[1.46,.001,.001]]
	for face in 4:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(1,rings.size()):
			for corner in [0,2,1,1,2,3]:
				var r=rings[j-1+corner/2]
				var a:float=(face+corner%2)*PI*.5
				surface.add_vertex(Vector3(cos(a)*r[1],r[0],sin(a)*r[2]))
		surface.generate_normals()
		kit.part(self,surface.commit(),"dfe8de" if face%2 else "87a3ad",Vector3.ZERO)
	for side in [-1.,1.]:
		kit.rod(self,u*.26+z*.032*side,u*1.14+z*.019*side,.014,kit.BLUE,.004)
		kit.rod(self,u*.24+z*.038*side,u*.43+z*.034*side,.010,kit.GOLD,.001)
