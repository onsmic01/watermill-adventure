extends RefCounted
const Land=preload("res://land.gd")
const Plots=preload("res://plots.gd")
var rig:Skeleton3D
var legs=[]
var hips:int
var saved=[]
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

func restore():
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

func solve(leg:Array,plan:Array):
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

func fit(dt:float,clip:String):
	if Plots.enabled==8 or clip in ["Roll","Down","Fall","Rise"]:
		previous=Vector3.INF
		return
	var plans=[foot_plan(legs[0],clip=="Walk"),foot_plan(legs[1],clip=="Walk")]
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
	if absf(plans[0][4])+absf(plans[1][4])<.002 and absf(shift)<.002:return
	remember(hips)
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+Vector3.UP*shift)
	for i in 2:
		var plan=plans[i]
		var c:=rig.get_bone_global_pose(legs[i][2]).origin
		plan[0]=c.lerp(plan[0],minf(1.,plan[2]+.42*weight))
		solve(legs[i],plan)



# Reduce the boot sole to its support points. The toe flexes separately.
var soles={}
func sample_boots(mesh:Mesh):
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for side in 2:
		var leg=legs[side]
		var ankle:Transform3D=rig.get_bone_global_rest(leg[2])
		var toe:Transform3D=rig.get_bone_global_rest(leg[3])
		var cloud=[]
		for v in vertices:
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
