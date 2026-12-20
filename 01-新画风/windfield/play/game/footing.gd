extends RefCounted
const Land=preload("res://land.gd")
const Plots=preload("res://plots.gd")
var rig:Skeleton3D
var legs=[]
var hips:int
var saved=[]
var saved_scales=[]
var tuning_start:=-1
var shift:=0.
var previous:=Vector3.INF
var scale_factor:float

func _init(s:Skeleton3D):
	rig=s
	hips=rig.find_bone("Hips")
	for suffix in [".L",".R"]:
		var leg=[]
		for bone in ["Thigh","Shin","Foot","Toe"]:
			leg.append(rig.find_bone(bone+suffix))
		legs.append(leg)
	scale_factor=rig.get_bone_global_rest(legs[0][2]).origin.y/.1157

func restore_tuning():
	if tuning_start<0:return
	# Unwind model proportions and editor overrides in reverse order.
	saved_scales.reverse()
	for item in saved_scales:rig.set_bone_pose_scale(item[0],item[1])
	saved_scales.clear()
	while saved.size()>tuning_start:
		var item=saved.pop_back()
		rig.set_bone_pose_rotation(item[0],item[1])
		rig.set_bone_pose_position(item[0],item[2])
	tuning_start=-1

func restore():
	restore_tuning()
	saved.reverse()
	for item in saved:
		rig.set_bone_pose_rotation(item[0],item[1])
		rig.set_bone_pose_position(item[0],item[2])
	saved.clear()

func remember(i:int):
	saved.append([i,rig.get_bone_pose_rotation(i),rig.get_bone_pose_position(i)])

func rotate_to(i:int,q:Quaternion):
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.get_rotation_quaternion()
	remember(i)
	rig.set_bone_pose_rotation(i,(parent.inverse()*q).normalized())

func ground(at:Vector3)->float:
	var p:=rig.global_transform*at
	return (Land.y_at(Vector2(p.x,p.z))-rig.global_position.y)/rig.global_basis.get_scale().y

func foot_plan(leg:Array,walking:=false):
	var a:=rig.get_bone_global_pose(leg[0]).origin
	var b:=rig.get_bone_global_pose(leg[1]).origin
	var foot:=rig.get_bone_global_pose(leg[2])
	var c:=foot.origin
	var toe:=rig.get_bone_global_pose(leg[3]).origin
	var along:=toe-c
	along.y=0.
	along=along.normalized()
	if along.length_squared()<.01:along=Vector3.BACK
	var across:=Vector3.UP.cross(along)
	var heel:=c-along*.044*scale_factor
	var tip:=toe+along*.053*scale_factor
	var low:=minf(c.y-.1157*scale_factor,toe.y-.04272*scale_factor)
	var contact:=1.-smoothstep(.025,.18,low)
	var gh:=ground(heel)
	var gt:=ground(tip)
	var mid:=heel.lerp(tip,.5)
	var slope:=(gt-gh)/maxf(.08,heel.distance_to(tip))
	var lateral:=(ground(mid+across*.055)-ground(mid-across*.055))/.11
	var n:=(Vector3.UP-along*clampf(slope,-.78,.78)-across*clampf(lateral,-.48,.48)).normalized()
	var tilt:=Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,n),contact)
	var target:=c
	var lift:=-INF
	var sole_gap:=INF
	var toe_pose:=rig.get_bone_global_pose(leg[3])
	for support in soles[leg[2]]:
		var rest_point:Vector3=(toe_pose if support[0] else foot)*support[1]
		sole_gap=minf(sole_gap,rest_point.y)
		var p:=c+tilt*(rest_point-c)
		lift=maxf(lift,ground(p)-p.y)
	# Preserve the authored gap over the local slope until heel strike.
	if walking:
		lift+=maxf(0.,sole_gap)*smoothstep(.003,.023,low)
	var dh:=lerpf(ground(mid),lift,contact)
	target.y+=clampf(dh,-.39,.42)
	var reach:=a.distance_to(b)+b.distance_to(c)-.002
	var limit:=target.y+sqrt(maxf(0.,reach*reach-Vector2(a.x-target.x,a.z-target.z).length_squared()))-a.y
	return [target,tilt*foot.basis.get_rotation_quaternion(),contact,limit,dh]

func solve(leg:Array,plan:Array,pole:=Vector3.ZERO):
	var a:=rig.get_bone_global_pose(leg[0]).origin
	var b:=rig.get_bone_global_pose(leg[1]).origin
	var c:=rig.get_bone_global_pose(leg[2]).origin
	var target:Vector3=plan[0]
	var dir:=a.direction_to(target)
	var l1:=a.distance_to(b)
	var l2:=b.distance_to(c)
	var dist:=clampf(a.distance_to(target),absf(l1-l2)+.004,l1+l2-.0001)
	var parallel:=(dist*dist+l1*l1-l2*l2)/(2.*dist)
	var bend:=(b-a).slide(a.direction_to(c))
	if pole!=Vector3.ZERO:bend=pole
	if bend.length()<.012:bend=Vector3.BACK
	bend=bend.slide(dir).normalized()
	var knee:=a+dir*parallel+bend*sqrt(maxf(0.,l1*l1-parallel*parallel))
	var q:=Quaternion(a.direction_to(b),a.direction_to(knee))
	rotate_to(leg[0],q*rig.get_bone_global_pose(leg[0]).basis.get_rotation_quaternion())
	var shin:=rig.get_bone_global_pose(leg[1])
	var ankle:=rig.get_bone_global_pose(leg[2]).origin
	q=Quaternion(shin.origin.direction_to(ankle),knee.direction_to(a+dir*dist))
	rotate_to(leg[1],q*shin.basis.get_rotation_quaternion())
	rotate_to(leg[2],plan[1])

var run_stop:=false
var tap_mirror:=false
var tap_time:=-1.
var tap_weight:=0.

func pulse(start:float,peak:float,end:float)->float:
	return tap_weight*smoothstep(start,peak,tap_time)*(1.-smoothstep(peak,end,tap_time))

func pitch(bone:String,degrees:float):
	var i:=rig.find_bone(bone)
	var basis:=rig.get_bone_global_pose(i).basis
	rotate_to(i,Quaternion(Vector3.RIGHT,deg_to_rad(degrees))*basis.get_rotation_quaternion())

func anticipate(plans:Array)->Vector3:
	# A running stop settles at neutral. Only a stationary tap overshoots.
	var load:=pulse(0.,.19,.51)
	var rock:=pulse(.01,.23,.62)
	var heel:=pulse(.055,.24 if run_stop else .21,.46)
	var step:=pulse(.115,.295 if run_stop else .25,.46 if run_stop else .43)
	var arms:=pulse(.04,.26,.56)
	var counter:=0.
	var sway:=0.
	var bend:=0.
	var retreat:=0.
	var toes:=0.
	var sign_x:=-1 if tap_mirror else 1
	var front:Array=plans[1 if tap_mirror else 0]
	var support:Array=plans[0 if tap_mirror else 1]
	if run_stop:
		# Each foot lands once in its idle position, with a brief double support.
		var follow:=pulse(.505,.645,.815)
		var home:Vector3=front[0]
		var plant:=home+Vector3(.016*sign_x,0.,.092)*step*scale_factor
		plant.y+=ground(plant)-ground(home)+(.046*heel+.043*step)*scale_factor
		front[0]=plant
		front[1]=Quaternion(Vector3.RIGHT,.19*heel)*front[1]
		var base:Vector3=support[0]
		var next:=base+Vector3(-.019*sign_x,0.,.060)*follow*scale_factor
		next.y+=ground(next)-ground(base)+.064*follow*scale_factor
		support[0]=next
		support[1]=Quaternion(Vector3.RIGHT,.15*follow)*support[1]
		load=pulse(0.,.24,.535)
		sway=1.55*pulse(.39,.625,.87)
		bend=.032*pulse(.36,.465,.61)+.021*pulse(.705,.815,.96)
		rock=pulse(.01,.23,.90)
		counter=.28*pulse(.39,.635,.89)
	else:
		rock=tap_weight*(smoothstep(.01,.23,tap_time)-1.46*smoothstep(.23,.68,tap_time)+.46*smoothstep(.68,1.12,tap_time))
		counter=pulse(.43,.725,1.18)
		sway=pulse(.39,.545,.705)-.65*pulse(.615,.735,.885)+.52*pulse(.81,.975,1.135)
		bend=.026*pulse(.61,.725,.91)+.01*pulse(1.02,1.09,1.2)
		retreat=.036*pulse(.48,.69,1.04)
		toes=pulse(.645,.736,.875)
		# Catch the backward sway and plant until weight returns to the front foot.
		var back:=tap_weight*(smoothstep(.48,.65,tap_time)-smoothstep(.89,1.09,tap_time))
		var catch_lift:=pulse(.46,.555,.655)
		var return_lift:=pulse(.88,.98,1.10)
		var home:Vector3=support[0]
		var rear:=home+Vector3(0.,0.,-.108*back)*scale_factor
		rear.y+=ground(rear)-ground(home)+(.055*catch_lift+.036*return_lift)*scale_factor
		support[0]=rear
		support[1]=Quaternion(Vector3.RIGHT,.12*catch_lift+.085*return_lift)*support[1]
		front[0]+=Vector3(0.,.051*heel+.044*step+.009*toes,.081*step-.017*toes)*scale_factor
		front[1]=Quaternion(Vector3.RIGHT,.225*heel-.165*toes)*front[1]
	pitch("Spine",13.5*rock)
	pitch("Chest",5.*rock)
	pitch("Neck",-8.*rock)
	for side in [1,-1]:
		var i:=rig.find_bone("UpperArm.L" if side==1 else "UpperArm.R")
		var angle:=deg_to_rad((22. if side==sign_x else -28.)*arms-18.*counter)
		var open:=deg_to_rad(8.*counter*side-3.*sway*sign_x)
		var q:=Quaternion(Vector3.BACK,open)*Quaternion(Vector3.RIGHT,angle)
		rotate_to(i,q*rig.get_bone_global_pose(i).basis.get_rotation_quaternion())
	pitch("Forearm.R" if tap_mirror else "Forearm.L",-15.*arms-11.*counter)
	pitch("Forearm.L" if tap_mirror else "Forearm.R",-25.*arms-9.*counter)
	return Vector3(sign_x*(-.056*load+.026*sway),-.05*load-bend-.01*absf(sway),.062*rock-retreat)*scale_factor

# Apply after sampling the clip, both in the lab and during live play.
func jump_pose(clip:String,t:float,left_first:=true):
	if clip not in ["WalkJumpL","WalkJumpR","LightJumpL","LightJumpR","DoubleJump"]:return
	var high:=clip=="DoubleJump"
	var rise:=smoothstep(.16,.265,t)
	var fall:=smoothstep(1.18,1.49,t) if high else smoothstep(.485,.68,t)
	var amount:=rise*(1.-fall)
	if t< .09 or t>=(1.695 if high else 1.10):return
	# The second impulse already curls the torso as the knees tuck.
	var up:=rig.get_bone_global_pose(rig.find_bone("Neck")).origin-rig.get_bone_global_pose(hips).origin
	var lean:=clampf(7.5-rad_to_deg(atan2(up.z,up.y)),0.,11.)*amount
	pitch("Spine",.78*lean)
	pitch("Chest",.48*lean)
	pitch("Neck",-.56*lean)
	# Start from the resting pose and lift the bent arms outward together.
	var posture:=smoothstep(.09,.17,t)*(1.-smoothstep(1.485,1.695,t)) if high else smoothstep(.09,.17,t)*(1.-smoothstep(.925,1.10,t))
	# Opposite arm leads. Ease back to the symmetric tuck on the second impulse.
	var left_leads:=left_first if high else clip in ["LightJumpL","WalkJumpL"]
	var swing:=smoothstep(.155,.37,t)*(1.-smoothstep(.548,.78,t) if high else 1.-smoothstep(.54,.90,t))
	for arm in idle_arms:
		var upper:int=arm[0]
		var elbow:int=arm[1]
		var wrist:int=arm[2]
		var shoulder_q:=rig.get_bone_global_pose(upper).basis.get_rotation_quaternion()
		var spread:=Quaternion(Vector3.BACK,arm[7]*amount)
		var rear:bool=(arm[8]==".L")==left_leads
		var arc:=swing*(1. if high else 1.40)
		if clip in ["WalkJumpL","WalkJumpR"]:arc*=.8
		var drive:=Quaternion(Vector3.RIGHT,deg_to_rad(62. if rear else -34.)*arc)
		var run_reach:=swing if rear and clip in ["LightJumpL","LightJumpR"] else 0.
		drive=Quaternion(Vector3.RIGHT,deg_to_rad(3.)*run_reach)*drive
		rotate_to(upper,drive*spread*shoulder_q.slerp(arm[3],posture))
		# Keep both forearms pointing forward even as the trailing elbow sweeps back.
		var flex:=maxf(amount,swing)
		var curl:=Quaternion(Vector3.RIGHT,-deg_to_rad(31. if rear else 10.)*arc)
		# Open the trailing elbow slightly while keeping the fist ahead of it.
		curl=Quaternion(Vector3.RIGHT,deg_to_rad(8.)*run_reach)*curl
		var bend:=Quaternion(Vector3.RIGHT,-arm[5]*flex)
		var forearm_q:=rig.get_bone_global_pose(elbow).basis.get_rotation_quaternion()
		var target:Quaternion=curl*drive*spread*bend*forearm_q.slerp(arm[4],posture)
		if high:
			# Bring the fists toward the midline without moving the elbows.
			var tuck:=smoothstep(.548,.81,t)*(1.-smoothstep(1.19,1.50,t))
			var inward:=Vector3.LEFT if arm[8]==".L" else Vector3.RIGHT
			var axis:Vector3=(target*rig.get_bone_rest(wrist).origin).cross(inward)
			if axis.length_squared()>.000001:
				target=Quaternion(axis.normalized(),deg_to_rad(13.)*tuck)*target
			if tuck>0.:
				# Measure the existing tuck so both rigs gain the same relative bend and elbow span.
				var shoulder:=rig.get_bone_global_pose(upper)
				var joint:=rig.get_bone_global_pose(elbow).origin
				var humerus:=joint-shoulder.origin
				var forearm:=target*rig.get_bone_rest(wrist).origin
				var hinge:=humerus.cross(forearm)
				if hinge.length_squared()>.000001:
					target=Quaternion(hinge.normalized(),.30*tuck*humerus.angle_to(forearm))*target
				var radius:=maxf(.001,Vector2(humerus.x,humerus.y).length())
				var lateral:=joint.x-rig.get_bone_global_pose(hips).origin.x
				var reach:=clampf((humerus.x+.20*tuck*lateral)/radius,-1.,1.)
				var open:=Quaternion(Vector3.BACK,asin(reach)-atan2(humerus.x,-humerus.y))
				rotate_to(upper,open*shoulder.basis.get_rotation_quaternion())
				target=open*target
		rotate_to(elbow,target)
		remember(wrist)
		rig.set_bone_pose_rotation(wrist,rig.get_bone_pose_rotation(wrist).slerp(arm[6],posture))

var idle_arms:=[]
func capture_idle_arms():
	idle_arms.clear()
	for suffix in [".L",".R"]:
		var upper:=rig.find_bone("UpperArm"+suffix)
		var elbow:=rig.find_bone("Forearm"+suffix)
		var wrist:=rig.find_bone("Hand"+suffix)
		var forearm:=rig.get_bone_global_pose(elbow)
		var axis:=rig.get_bone_global_pose(wrist).origin-forearm.origin
		var flex:=deg_to_rad(63.)-atan2(axis.z,-axis.y)
		# Solve the shoulder angle for a 10% wider wrist span at peak flexion.
		var shoulder:=rig.get_bone_global_pose(upper).origin
		var bent:=forearm.origin-shoulder+Quaternion(Vector3.RIGHT,-flex)*axis
		var radius:=maxf(.001,Vector2(bent.x,bent.y).length())
		var rest_x:=rig.get_bone_global_pose(wrist).origin.x-rig.get_bone_global_pose(hips).origin.x
		var spread:=asin(clampf((bent.x+.10*rest_x)/radius,-1.,1.))-atan2(bent.x,-bent.y)
		idle_arms.append([upper,elbow,wrist,rig.get_bone_global_pose(upper).basis.get_rotation_quaternion(),
			forearm.basis.get_rotation_quaternion(),flex,rig.get_bone_pose_rotation(wrist),spread,suffix])

func sole_gap()->float:
	var gap:=INF
	for leg in legs:
		var foot:=rig.get_bone_global_pose(leg[2])
		var toe:=rig.get_bone_global_pose(leg[3])
		for sample in soles[leg[2]]:
			var p:Vector3=(toe if sample[0] else foot)*sample[1]
			gap=minf(gap,p.y)
	return gap

func set_jump_gap(height:float):
	var lift:=height-sole_gap()
	remember(hips)
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+Vector3.UP*lift)

func fit(dt:float,clip:String):
	if Plots.enabled==8 or clip in ["Roll","Down","Fall","Rise"]:
		previous=Vector3.INF
		return
	var keep_gap:=clip in ["Walk","GreatSlash","StandJump","WalkJumpL","WalkJumpR","LightJumpL","LightJumpR","DoubleJump"]
	var plans=[foot_plan(legs[0],keep_gap),foot_plan(legs[1],keep_gap)]
	var weight:=maxf(plans[0][2],plans[1][2])
	var desired:=0.
	for plan in plans:
		desired=minf(desired,plan[3]*plan[2])
	desired=maxf(desired,-.26)
	var at:=rig.global_position
	if dt<=0. or previous.distance_to(at)>1.3:shift=desired
	else:shift=lerpf(shift,desired,1.-exp(-dt*23.))
	previous=at
	if weight<.01:return
	if tap_weight<=0. and absf(plans[0][4])+absf(plans[1][4])<.002 and absf(shift)<.002:return
	var offset:=anticipate(plans) if tap_weight>0. else Vector3.ZERO
	if run_stop and tap_weight>0.:
		# On a downhill catch, lower the pelvis enough to reach the new
		# contact without dragging the planted boot toward the hip.
		var i:=1 if tap_mirror else 0
		var leg:Array=legs[i]
		var a:=rig.get_bone_global_pose(leg[0]).origin
		var b:=rig.get_bone_global_pose(leg[1]).origin
		var c:=rig.get_bone_global_pose(leg[2]).origin
		var reach:=a.distance_to(b)+b.distance_to(c)-.002
		var delta:Vector3=a+offset+Vector3.UP*shift-plans[i][0]
		var excess:=delta.y-sqrt(maxf(0.,reach*reach-delta.x*delta.x-delta.z*delta.z))
		offset.y-=maxf(0.,excess)*tap_weight*smoothstep(.29,.46,tap_time)*(1.-smoothstep(.815,.96,tap_time))
	remember(hips)
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+Vector3.UP*shift+offset)
	for i in 2:
		var plan=plans[i]
		var c:=rig.get_bone_global_pose(legs[i][2]).origin
		plan[0]=c.lerp(plan[0],minf(1.,plan[2]+.42*weight))
		solve(legs[i],plan)



# Reduce the boot sole to its support points. The toe flexes separately.
var soles={}
func sample_boots(mesh:Mesh,heels:=false):
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for side in 2:
		var leg=legs[side]
		var ankle:Transform3D=rig.get_bone_global_rest(leg[2])
		var toe:Transform3D=rig.get_bone_global_rest(leg[3])
		var cloud=[]
		for v in vertices:
			if heels and (absf(v.x)>.131 or v.z<-.097):continue
			if (v.x<0.)==(side==1) and v.y<.048:cloud.append(v)
		var support=[]
		for i in 16:
			var angle:=TAU*i/16.
			var axis:=Vector3(cos(angle)*.38,-1.,sin(angle)*.38)
			var best:=-INF
			var point:=Vector3.ZERO
			for v in cloud:
				var score:=axis.dot(v)
				if score>best:
					point=v
					best=score
			if not point in support:support.append(point)
		var local=[]
		for v in support:
			var front:bool=v.z>toe.origin.z
			local.append([front,(toe if front else ankle).affine_inverse()*v])
		soles[leg[2]]=local
