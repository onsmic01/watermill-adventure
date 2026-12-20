extends Node3D
const Land=preload("res://land.gd")
var orb=MeshInstance3D.new()
var flame=ShaderMaterial.new()
var sparks=ImmediateMesh.new()
var lamp=OmniLight3D.new()
var combat
var land
var age:=0.
var burst:=-1.
var scale_m:=1.
var source:=Vector3.ZERO
var pos:=Vector3.ZERO
var goal:=Vector3.ZERO
var axis:=Vector3.FORWARD
var mark:=Vector4.ZERO
var remaining:=0.
var preview:=false

func setup(owner_combat):
	combat=owner_combat
	land=combat.get_parent().land
	var rng=RandomNumberGenerator.new()
	rng.seed=925
	var data=PackedByteArray()
	data.resize(128*128*2)
	for i in 16384:data[2*i]=rng.randi()&255
	for i in 16384:data[2*i+1]=data[2*((i+37)%128+128*((i/128+17)%128))]
	flame.shader=preload("res://brush/ember.gdshader")
	flame.set_shader_parameter("turbulence",ImageTexture.create_from_image(Image.create_from_data(128,128,false,Image.FORMAT_RG8,data)))
	orb.mesh=QuadMesh.new()
	orb.material_override=flame
	var motes=MeshInstance3D.new()
	motes.mesh=sparks
	var paint=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	paint.vertex_color_use_as_albedo=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.render_priority=2
	motes.material_override=paint
	for node in [orb,motes]:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	add_child(lamp)
	lamp.light_color=Color("ff9c40")
	lamp.shadow_enabled=false
	hide()

func broadcast(key:String,value:Vector4):
	for i in 2:land.mats[i].set_shader_parameter(key,value)

func clear():
	hide()
	broadcast("ember_light",Vector4.ZERO)
	if preview:
		remaining=0.
		broadcast("ember_mark",Vector4.ZERO)
	preview=false

func launch(start:Vector3,end:Vector3,size:float,in_lab:bool):
	preview=in_lab
	source=start
	pos=start
	goal=end
	axis=start.direction_to(end)
	scale_m=size
	age=0.
	burst=-1.
	show()
	draw_fire()

func advance(dt:float):
	if remaining>0.:
		remaining=maxf(0.,remaining-dt)
		mark.w=smoothstep(0.,2.5,remaining)
		broadcast("ember_mark",mark)
	if not visible:return
	age+=dt
	if burst>=0.:
		burst+=dt
		if burst>=1.22:
			hide()
			broadcast("ember_light",Vector4.ZERO)
			return
	else:
		var next=pos.move_toward(goal,dt*12.)
		var first=1. if next.is_equal_approx(goal) else 2.
		var victim=null
		var steps=maxi(1,ceili(pos.distance_to(next)/.08))
		for j in range(1,steps+1):
			var u=float(j)/steps
			var p=pos.lerp(next,u)
			if p.y<=Land.y_at(Vector2(p.x,p.z))+.045:
				first=u
				break
		for enemy in get_tree().get_nodes_in_group("combat_targets"):
			if enemy.is_queued_for_deletion():continue
			var at=combat.entry(pos,next,enemy.global_position,enemy.half_height,enemy.radius+.13*scale_m)
			if at<=1. and at<=first:
				first=at
				victim=enemy
		pos=pos.lerp(next,minf(1.,first))
		if first<=1.:
			burst=0.
			if victim:combat.contact(victim,"Fireball",pos,axis)
			if absf(pos.y-Land.y_at(Vector2(pos.x,pos.z)))<.32*scale_m:
				mark=Vector4(pos.x,pos.z,1.08*scale_m,1.)
				remaining=8.
				broadcast("ember_mark",mark)
	draw_fire()

func draw_fire():
	var cam=combat.get_parent().camera
	var hit=burst>=0.
	var power=4.1*exp(-7.*burst) if hit else .86+.09*sin(49.*age)
	var radius=scale_m*(1.24 if hit else .54)
	orb.global_position=pos+Vector3.UP*(maxf(burst,0.)*.46*scale_m)
	orb.global_basis=cam.global_basis.orthonormalized().scaled(Vector3.ONE*radius*(2. if hit else 3.7))
	flame.set_shader_parameter("direction",axis)
	flame.set_shader_parameter("trail",minf(1.24,source.distance_to(pos)/radius))
	flame.set_shader_parameter("age",age)
	flame.set_shader_parameter("burst",burst)
	lamp.global_position=pos+Vector3.UP*.16
	lamp.omni_range=scale_m*(3. if hit else 1.75)
	lamp.light_energy=power
	broadcast("ember_light",Vector4(pos.x,pos.z,pos.y-Land.y_at(Vector2(pos.x,pos.z)),power))
	sparks.clear_surfaces()
	sparks.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (46 if hit else 19):
		var seed_f=float(i)*2.39996
		var v=Vector3(cos(seed_f),.26+.72*absf(sin(i*7.2)),sin(seed_f))
		var t=burst if hit else fmod(age+i*.017,.17)
		var vel=v*(1.2+1.34*absf(cos(i*4.1))) if hit else (v*.95-axis*5.)
		var a=pos+scale_m*(vel*t-Vector3.UP*2.6*t*t)
		var b=a-(vel-Vector3.UP*5.2*t)*scale_m*.023
		var side=(a-b).cross(cam.global_basis.z).normalized()*.009*scale_m
		var fade=1.-smoothstep(.09,.45+.29*absf(sin(seed_f)) if hit else .17,t)
		if not hit:fade*=smoothstep(0.,.04,age-t)
		sparks.surface_set_color(Color(1.,.39+.37*absf(sin(seed_f)),.105,fade))
		for x in [a-side,a+side,b]:sparks.surface_add_vertex(x)
	sparks.surface_end()
