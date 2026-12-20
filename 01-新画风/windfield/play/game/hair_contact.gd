extends RefCounted
# Each guide represents a patch of hair, independent of atlas seams.
# Sample the inner and outer layers so a sleeve cannot slip between them.
const WIDTH=13
const HEIGHT=11
const COUNT=WIDTH*HEIGHT
var kit
# Endpoints are transformed from the rendered weapon into skeleton space.
func weapon_contacts(hero,parts:Array):
	var local:Transform3D=hero.rig.global_transform.affine_inverse()*kit.global_transform
	if kit.sword.visible:
		var s:Transform3D=local*kit.sword.transform
		parts.append([s*Vector3.DOWN*.19,s*Vector3.UP*1.06,.079])
		parts.append([s*Vector3(-.15,.15,0.),s*Vector3(.15,.15,0.),.055])
	if kit.shield.visible:
		var shield:Transform3D=local*kit.shield.transform
		# Parallel chords follow the round shield without filling its corners.
		for j in range(-3,4):
			var y:=j*.099
			var x:=sqrt(.32*.32-y*y)
			parts.append([shield*Vector3(-x,y,.021),shield*Vector3(x,y,.021),.079])
	if kit.wand.visible:
		var wand:Transform3D=local*kit.wand.transform
		parts.append([wand*Vector3.DOWN*.21,wand*Vector3.UP*.57,.059])
		parts.append([wand*Vector3.UP*.56,wand*Vector3.UP*.71,.132])
	if kit.bow.visible:
		var bow:Transform3D=local*kit.bow.transform
		for sign_y in [-1.,1.]:
			var mid:Vector3=bow*Vector3(0.,sign_y*.45,-.066)
			var tip:Vector3=bow*Vector3(0.,sign_y*.76,-.235)
			parts.append([bow.origin,mid,.079])
			parts.append([mid,tip,.053])
			parts.append([tip,local*hero.nock,.039])
		if kit.arrow.visible and not kit.launched:
			var arrow:Transform3D=local*kit.arrow.transform
			parts.append([arrow.origin,arrow*Vector3.UP*.955,.041])

var samples=[]
var rest=[]
var offsets:=PackedVector3Array()
var bend:=0.
var release:=0.
var last_frame:=-1
var last_time:=0.
var last_clip:=""

func setup(mesh:ArrayMesh,rig:Skeleton3D):
	offsets.resize(COUNT)
	offsets.fill(Vector3.ZERO)
	bend=0.
	release=0.
	last_frame=-1
	last_clip=""
	if not samples.is_empty():return
	var a=mesh.surface_get_arrays(0)
	for b in rig.get_bone_count():rest.append(rig.get_bone_global_rest(b).affine_inverse())
	var cells={}
	for i in a[0].size():
		var col:Color=a[3][i]
		if col.a<.28 and col.b<.23:continue
		var cell=roundi(col.g*12.)+WIDTH*roundi(col.b*10.)
		if not cells.has(cell):cells[cell]=[i,i]
		var pair=cells[cell]
		if a[0][i].z>a[0][pair[0]].z:pair[0]=i
		if a[0][i].z<a[0][pair[1]].z:pair[1]=i
	for cell in cells:
		for i in cells[cell]:
			samples.append([cell,a[0][i],a[3][i].b,a[3][i].a])
			if cells[cell][0]==cells[cell][1]:break

func update(hero,mat:ShaderMaterial):
	var clip:String=hero.player.current_animation
	var time:float=hero.player.current_animation_position
	var frame=Engine.get_process_frames()
	var reset=last_frame<0 or (clip==last_clip and absf(time-last_time)>.22)
	var dt=clampf(hero.get_process_delta_time(),.001,.08) if frame!=last_frame else 0.
	last_frame=frame
	last_time=time
	last_clip=clip
	if clip=="BodyStudy":
		bend=0.
		release=0.
		offsets.fill(Vector3.ZERO)
		mat.set_shader_parameter("hair_push",Vector3.ZERO)
		mat.set_shader_parameter("hair_offset",offsets)
		return
	var head:Transform3D=hero.tuning.original_pose(hero.head_bone)*rest[hero.head_bone]
	var back:Vector3=-head.basis.z.normalized()
	var combat:bool=is_instance_valid(kit) and kit.rig==hero.rig and kit.visible and kit.hair_action
	var arms=[]
	for b in [7,11]:
		var elbow:Vector3=hero.tuning.original_pose(b+1).origin
		var wrist:Vector3=hero.tuning.original_pose(b+2).origin
		var palm:Vector3=hero.tuning.original_pose(b+2)*rest[b+2]*(hero.rig.get_bone_global_rest(b+2).origin+Vector3(0.,-.052,-.012))
		arms.append([hero.tuning.original_pose(b).origin,elbow,.111 if combat else .087])
		arms.append([elbow,wrist,.117 if combat else .094])
		arms.append([wrist,palm,.102 if combat else .084])
	var turn:=0.
	var pivot:Vector3=hero.tuning.original_pose(4).origin
	var direction=(back.slide(Vector3.UP).normalized()+Vector3.UP*1.04).normalized()
	if combat:
		weapon_contacts(hero,arms)
		# At full draw the shoulders turn almost 90 degrees under the head.
		# Deflect across the sleeve, not along the length of the drawing arm.
		var chest:Transform3D=hero.tuning.original_pose(3)*rest[3]
		var away:Vector3=-chest.basis.z.slide(Vector3.UP).normalized()
		turn=clampf(back.slide(Vector3.UP).normalized().signed_angle_to(away,Vector3.UP),-1.48,1.48)*.77
		direction=(back*.35+away+Vector3.UP*.32).normalized()
	# Release the bend gradually after switching back to a locomotion clip.
	release=1. if combat else (0. if reset else move_toward(release,0.,dt*6.))
	bend=turn if reset else lerpf(bend,turn,1.-exp(-dt*(54. if combat else 21.)))
	mat.set_shader_parameter("hair_combat",release)
	mat.set_shader_parameter("hair_turn",Vector4(pivot.x,pivot.y,pivot.z,bend))
	var segments=PackedVector4Array()
	for arm in arms:
		for end in [arm[0],arm[1]]:
			segments.append(Vector4(end.x,end.y,end.z,arm[2]))
	segments.resize(32)
	mat.set_shader_parameter("hair_count",arms.size())
	mat.set_shader_parameter("hair_segments",segments)
	mat.set_shader_parameter("hair_push",direction)
	# Reject distant equipment before evaluating individual guide contacts.
	var points:=PackedVector3Array()
	var cells:=PackedInt32Array()
	var bounds:=AABB(pivot,Vector3.ZERO)
	var wanted:=PackedVector3Array()
	wanted.resize(COUNT)
	for sample in samples:
		if not combat and sample[3]<.28:continue
		var point:Vector3=head*sample[1]
		if release>0.:point=pivot+(point-pivot).rotated(Vector3.UP,bend*smoothstep(.0,.44,sample[2]))
		points.append(point)
		cells.append(sample[0])
		bounds=bounds.expand(point)
	for arm in arms:
		var a:Vector3=arm[0]
		var b:Vector3=arm[1]
		var radius:float=arm[2]+(.012 if combat else 0.)
		var box:=AABB(a,Vector3.ZERO).expand(b).grow(radius)
		if not bounds.intersects(box):continue
		for i in points.size():
			var point:=points[i]
			if not box.has_point(point):continue
			var delta:=point-Geometry3D.get_closest_point_to_segment(point,a,b)
			if delta.length_squared()>radius*radius:continue
			var cell:=cells[i]
			# Guide the hair over the sleeve, never toward the face.
			var along=delta.dot(direction)
			var depth=sqrt(maxf(0.,radius*radius-delta.length_squared()+along*along))-along
			depth*=smoothstep(0.,.035,radius-delta.length())
			if depth>wanted[cell].length():wanted[cell]=direction*minf(depth,.137 if combat else .145)
	# Spread contact locally. Support falls off down each lock; the tips
	# inherit the sideways bend but very little of the vertical lift.
	var target=wanted.duplicate()
	for i in COUNT:
		if wanted[i].is_zero_approx():continue
		var x=i%WIDTH
		var y=floori(float(i)/WIDTH)
		for row in range(maxi(0,y-2),mini(HEIGHT,y+6)):
			for col in range(maxi(0,x-2),mini(WIDTH,x+3)):
				var d=row-y
				var v=wanted[i]*exp(-.43*(col-x)*(col-x)-(.34*d*d if d<0 else .30*d))
				if d>0:v.y*=exp(-.48*d)
				var k=row*WIDTH+col
				if v.length_squared()>target[k].length_squared():target[k]=v
	for i in COUNT:
		var goal=target[i]
		var x=i%WIDTH
		var blur=(goal*4.+target[maxi(i-1,i-x)]+target[mini(i+1,i-x+WIDTH-1)]+target[maxi(i-WIDTH,x)]+target[mini(i+WIDTH,COUNT-WIDTH+x)])*.125
		var rate=75. if blur.length_squared()>offsets[i].length_squared() else 10.
		offsets[i]=blur if reset or (combat and rate>10.) else offsets[i].lerp(blur,1.-exp(-rate*dt))
	mat.set_shader_parameter("hair_offset",offsets)
