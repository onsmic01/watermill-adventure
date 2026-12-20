extends RefCounted

# Snapshot the pose at mouse-down. Every event solves from this same pose,
# so rounding the saved angles never accumulates during a drag.
var joint:=-1
var initial:Vector2
var changed:=false
var pose:Array[Transform3D]=[]
var offsets:Dictionary
var baseline:Dictionary
var editor
var rig:Skeleton3D
var camera:Camera3D
var plane:Plane
var grab:Vector3
var edited:int
var independent:=false
var original_offset:=Vector3.ZERO

func start(ui,hit:int,pos:Vector2):
	editor=ui
	rig=ui.lab.hero.rig
	camera=ui.lab.world.camera
	joint=hit
	initial=pos
	changed=false
	pose.clear()
	offsets.clear()
	baseline.clear()
	ui.lab.playing=false
	ui.lab.entry.clear()
	if ui.page<2:ui.set_page(2)
	ui.choose_bone(hit)
	independent=ui.independent
	original_offset=ui.tune.current().get("pivots",{}).get(hit,Vector3.ZERO)
	ui.lab.draw_pose()
	for i in rig.get_bone_count():
		pose.append(rig.get_bone_global_pose(i))
		var keys=ui.tune.track(ui.clip(),i)
		var full=keys.get(-1,ui.tune.ZERO)
		var frame=ui.tune.sample(keys,ui.at())
		offsets[i]=(frame if ui.page==3 else full).duplicate()
		baseline[i]=frame if ui.page==2 else full
	var world=rig.to_global(pose[hit].origin)
	plane=Plane(camera.global_basis.z,world)
	grab=world-plane.intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))

func write_rotation(b:int,delta:Quaternion):
	var v=offsets[b].duplicate()
	var other=baseline[b]
	var angles=Vector3.ZERO
	for k in 3:angles[k]=deg_to_rad(v[k]+other[k])
	var axis=pose[b].basis.orthonormalized().get_rotation_quaternion()
	var result=(Quaternion.from_euler(angles)*axis.inverse()*delta*axis).normalized().get_euler()
	for k in 3:v[k]=roundi(wrapf(rad_to_deg(result[k])-other[k],-180.,180.))
	write(b,v)

func write(b:int,v:Array):
	for k in 6:v[k]=roundi(v[k])
	editor.bone=b
	editor.write_pose(v)
	editor.bone=joint
	edited=b

func solve_limb(target:Vector3):
	var a=pose[joint-2].origin
	var b=pose[joint-1].origin
	var c=pose[joint].origin
	var upper=a.distance_to(b)
	var lower=b.distance_to(c)
	var direction=a.direction_to(target)
	if direction.is_zero_approx():return
	var reach=clampf(a.distance_to(target),absf(upper-lower)+.001,upper+lower)
	var along=(upper*upper-lower*lower+reach*reach)/(2.*reach)
	var old_axis=a.direction_to(c)
	var bend=(b-a).slide(old_axis)
	if bend.length()<.0005:
		bend=Vector3.BACK.slide(old_axis)*(1. if joint>=16 else -1.)
	if bend.is_zero_approx():bend=Vector3.UP.slide(old_axis)
	var pole=Quaternion(old_axis,direction)*bend.normalized()
	var mid=a+direction*along+pole*sqrt(maxf(0.,upper*upper-along*along))
	var tip=a+direction*reach
	var first=Quaternion(a.direction_to(b),a.direction_to(mid))
	var second=Quaternion(b.direction_to(c),first.inverse()*mid.direction_to(tip))
	write_rotation(joint-2,first)
	write_rotation(joint-1,second)

func move(pos:Vector2):
	if not changed:
		if initial.distance_to(pos)<3.:return
		editor.start_drag()
		editor.begin()
		changed=true
		edited=joint
	var target=rig.to_local(plane.intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))+grab)
	var parent=rig.get_bone_parent(joint)
	if independent:
		var data=editor.tune.current()
		if not data.has("pivots"):data.pivots={}
		data.pivots[joint]=original_offset+pose[joint].basis.inverse()*(target-pose[joint].origin)
	elif joint in [9,13,16,20]:
		solve_limb(target)
	elif joint in [8,12,15,19,17,21]:
		var pivot=pose[parent].origin
		var original=pose[joint].origin-pivot
		var normal=(rig.global_basis.inverse()*plane.normal).normalized()
		var flat=(target-pivot).slide(normal)
		var z=sqrt(maxf(0.,original.length_squared()-flat.length_squared()))
		var goal=flat+normal*z*(-1. if original.dot(normal)<0. else 1.)
		if not goal.is_zero_approx():write_rotation(parent,Quaternion(original.normalized(),goal.normalized()))
	else:
		var shift=pose[parent].basis.inverse()*(target-pose[joint].origin)
		var v=offsets[joint].duplicate()
		for k in 3:v[k+3]=clampi(roundi(v[k+3]+shift[k]*1000.),-150,150)
		write(joint,v)
	editor.lab.draw_pose()
	editor.refresh()

func finish(cancel:=false):
	if changed:
		editor.end_drag(true)
		if cancel:editor.undo(false)
		else:
			editor.choose_bone(edited)
			editor.note.text="已调骨 · 模型锁定 · Ctrl+Z 撤销" if independent else "已调整 · Ctrl+Z 撤销 · 保存后生效"
	joint=-1
	editor=null
	changed=false
