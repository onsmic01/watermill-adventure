extends Node3D
const NAMES=["自动变化","晴天","阴天","薄雾","大雾","小雨","大雨","雷雨"]
const SKY=[Vector4.ZERO,Vector4.ZERO,Vector4(.68,.08,0,0),
	Vector4(.19,.36,0,0),Vector4(.46,.92,0,0),Vector4(.6,.14,.32,0),
	Vector4(.91,.18,.92,0),Vector4(1.,.17,1.,1.)]
# Short transition graph keeps abrupt changes out of automatic weather.
const NEXT=[[],[2,2,3],[1,1,3,5,5,6],[1,2,4],[3,5],[2,3,6],[5,7],[6,5]]
var mode:=0
var target:=1
var state:=Vector4.ZERO
var start:=Vector4.ZERO
var progress:=1.
var duration:=12.
var remaining:=65.
var elapsed:=0.
var strike:=5.
var delay:=-1.
var flash:=0.
var rng:=RandomNumberGenerator.new()
const Land=preload("res://land.gd")
var droplets:=MultiMeshInstance3D.new()
var spray:=ShaderMaterial.new()
var fog:Array[ShaderMaterial]=[]
var sun:=DirectionalLight3D.new()
var moon:=DirectionalLight3D.new()
var bolt:=DirectionalLight3D.new()
var wetness:=0.
var drift:=Vector2.ZERO
var rain:=AudioStreamPlayer.new()
var thunder:=AudioStreamPlayer.new()

func _ready():
	for lamp in [sun,moon,bolt]:
		add_child(lamp)
		lamp.light_energy=0.
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=170.
	sun.shadow_bias=.018
	sun.shadow_normal_bias=.19
	moon.light_color=Color("bbd6ff")
	bolt.light_color=Color("d8e5ff")
	bolt.rotation_degrees=Vector3(-57,34,0)
	add_child(rain)
	add_child(thunder)
	var loop:AudioStreamWAV=preload("res://rain.wav").duplicate()
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=loop.data.size()/2
	rain.stream=loop
	thunder.stream=preload("res://thunder.wav")
	thunder.volume_db=-9.

func change(index:int,seconds:float):
	start=state
	target=index
	progress=0.
	duration=seconds
	remaining=rng.randf_range(75.,155.) if index!=7 else rng.randf_range(42.,85.)
	strike=rng.randf_range(2.,4.)
	delay=-1.

func select_mode(index:int):
	if mode==index: return
	mode=index
	if mode==0:
		remaining=12.
	else:
		change(mode,2.5)

func advance(dt:float,daylight:float,focus:Vector2,cam:Camera3D):
	elapsed+=dt
	if mode==0:
		remaining-=dt
		if remaining<=0.:
			var choices=NEXT[target]
			change(choices[rng.randi_range(0,choices.size()-1)],rng.randf_range(10.,18.))
	progress=minf(1.,progress+dt/duration)
	state=start.lerp(SKY[target],smoothstep(0.,1.,progress))
	droplets.visible=state.z>.001
	RenderingServer.global_shader_parameter_set("precipitation",Vector2(state.z,elapsed))
	if state.z>.01:
		rain.volume_db=linear_to_db(.57*state.z)
		if not rain.playing: rain.play()
	elif rain.playing: rain.stop()
	flash*=exp(-dt*6.)
	if state.w>.8:
		strike-=dt
		if strike<=0.:
			strike=rng.randf_range(8.,19.)
			flash=rng.randf_range(.52,.88)
			delay=rng.randf_range(.65,2.25)
	if delay>0.:
		delay-=dt
		if delay<=0.:
			thunder.pitch_scale=rng.randf_range(.84,1.06)
			thunder.play()
	var cover=state.x
	var gust=state.z*.63+state.w*.37
	var wind=Vector2(-.09-.19*gust+.039*sin(elapsed*.63),.037*cos(elapsed*.37))
	drift-=wind*dt*4.2
	wetness=clampf(wetness+dt*(state.z*.069-(1.-state.z)*(.003+.019*daylight)),0.,1.)
	RenderingServer.global_shader_parameter_set("climate",Vector4(cover,wetness,gust,flash))
	var center=Land.y_at(focus)
	var wide=cam.size>35.
	if droplets.visible:
		spray.set_shader_parameter("focus",focus)
		spray.set_shader_parameter("spacing",1.55 if wide else .54)
		spray.set_shader_parameter("scale_factor",clampf(cam.size/17.,.76,2.65))
		spray.set_shader_parameter("wind",wind)
	for layer in fog:
		layer.set_shader_parameter("amount",state.y)
		layer.set_shader_parameter("offset",drift)
		layer.set_shader_parameter("focus",focus)
		layer.set_shader_parameter("base",center)
	cloud_bank.visible=state.y>.001

var cloud_bank:=Node3D.new()
func bind(land):
	var area=AABB(Vector3(-240,-40,-310),Vector3(760,150,550))
	add_child(droplets)
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.instance_count=112*98
	for i in batch.instance_count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(i%112-56,i/112-49,0.,1.))
	droplets.multimesh=batch
	droplets.custom_aabb=area
	spray=land.material(preload("res://weather.gdshader"))
	spray.set_shader_parameter("relief",land.water.get_shader_parameter("relief"))
	Land.Plots.sync([spray])
	spray.render_priority=12
	droplets.material_override=spray
	add_child(cloud_bank)
	var sheet=PlaneMesh.new()
	sheet.size=Vector2(164,144)
	sheet.subdivide_width=148
	sheet.subdivide_depth=130
	for i in 6:
		var node=MeshInstance3D.new()
		node.mesh=sheet
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb=area
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://mist.gdshader")
		mat.render_priority=4+i
		mat.set_shader_parameter("layer",float(i))
		for key in ["relief","clouds"]:
			mat.set_shader_parameter(key,land.water.get_shader_parameter(key))
		node.material_override=mat
		cloud_bank.add_child(node)
		fog.append(mat)

func illuminate(hour:float,sky:Vector4):
	# Use game time, not latitude or calendar time. Dawn and dusk bookend the sun arc.
	var phase=hour*7./24.
	var orbit=clampf((phase-1.5)/4.,0.,1.)*PI
	var altitude=.085+sin(orbit)*1.17
	var azimuth=(orbit-PI*.5)*1.21
	sun.rotation=Vector3(-altitude,azimuth,0.)
	moon.rotation=Vector3(-.46-.39*cos(hour*TAU/24.),sin(hour*TAU/24.)*1.35,0.)
	sun.light_color=Color("fff7e9").lerp(Color("ffc187"),sky.y)
	sun.light_energy=sky.x*(.31+.049*sin(orbit))*(1.-state.x*.85)
	sun.visible=sun.light_energy>.003
	moon.light_energy=(1.-sky.x)*.13*(1.-state.x*.7)
	moon.visible=moon.light_energy>.001
	bolt.light_energy=flash*1.45
	bolt.visible=flash>.003




