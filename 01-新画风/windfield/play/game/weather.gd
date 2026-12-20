extends Node3D
const NAMES=["自动变化","晴天","阴天","薄雾","大雾","小雨","大雨","雷雨","大晴天"]
const BRIGHT=8
const SKY=[Vector4.ZERO,Vector4.ZERO,Vector4(.68,.08,0,0),
	Vector4(.19,.36,0,0),Vector4(.46,.92,0,0),Vector4(.6,.14,.32,0),
	Vector4(.91,.18,.92,0),Vector4(1.,.17,1.,1.),Vector4.ZERO]
const CLEAR=1
const CLEAR_CHANCE=.8
const OVERCAST=2
var beams:=MultiMeshInstance3D.new()
var sunlight:=ShaderMaterial.new()
var bright_from:=0.
var brightness:=0.

func bind_sunlight(land):
	sunlight=land.material(preload("res://sunbeams.gdshader"))
	sunlight.set_shader_parameter("relief",land.relief)
	Land.Plots.sync([sunlight])
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.mesh.material=sunlight
	var seeds:=RandomNumberGenerator.new()
	seeds.seed=17261
	var feet:Array[Vector2]=[]
	# A hand-placed break in the clouds beside the north road.
	feet.append(Vector2(262,-155))
	for x in range(-94,800,26):
		for z in range(-448,65,24):
			var foot:=Vector2(x+seeds.randf_range(2.,24.),z+seeds.randf_range(2.,22.))
			if foot.distance_to(feet[0])>17.:
				feet.append(foot)
	batch.instance_count=feet.size()
	for i in feet.size():
		var p:=feet[i]
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(p.x,0.,p.y)))
		batch.set_instance_custom_data(i,Color(seeds.randf(),seeds.randf(),seeds.randf(),1. if i==0 else seeds.randf()))
	beams.multimesh=batch
	beams.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.custom_aabb=AABB(Vector3(-155,-44,-510),Vector3(1024,Land.BASE_TOP+120,650))
	beams.hide()
	add_child(beams)
var wind_angle:=0.
var wind_speed:=1.
var sun_offset:=0.
var mode:=0
var target:=1
var state:=Vector4.ZERO
var start:=Vector4.ZERO
var progress:=1.
var duration:=12.
var remaining:=65.
var elapsed:=0.
var strike:=5.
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

func _ready():
	for lamp in [sun,moon,bolt]:
		add_child(lamp)
		lamp.light_energy=0.
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=310. # Workshop camera sits 275 m away.
	sun.shadow_bias=.018
	sun.shadow_normal_bias=.19
	moon.light_color=Color("bbd6ff")
	bolt.light_color=Color("d8e5ff")
	bolt.rotation_degrees=Vector3(-57,34,0)
	add_child(rain)
	rain.stream=preload("res://rain.wav")

func change(index:int,seconds:float):
	bright_from=brightness
	start=state
	target=index
	progress=0.
	duration=seconds
	strike=rng.randf_range(2.,4.)

func schedule_weather():
	# Equal duration distributions keep the time share aligned with the draw.
	var next:=CLEAR if rng.randf()<CLEAR_CHANCE else rng.randi_range(2,NAMES.size()-1)
	remaining+=rng.randf_range(75.,155.)
	if next!=target:
		change(next,rng.randf_range(10.,18.))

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
			schedule_weather()
	progress=minf(1.,progress+dt/duration)
	var blend:=smoothstep(0.,1.,progress)
	state=start.lerp(SKY[target],blend)
	brightness=lerpf(bright_from,float(target==BRIGHT),blend)
	RenderingServer.global_shader_parameter_set("original_palette",1.-brightness)
	droplets.visible=state.z>.001
	RenderingServer.global_shader_parameter_set("precipitation",Vector2(state.z,elapsed))
	if state.z>.001:
		rain.volume_db=linear_to_db(.26*state.z)
		if not rain.playing: rain.play()
	elif rain.playing: rain.stop()
	flash*=exp(-dt*6.)
	if state.w>.8:
		strike-=dt
		if strike<=0.:
			strike=rng.randf_range(8.,19.)
			flash=rng.randf_range(.52,.88)
	var cover=state.x
	var gust=state.z*.63+state.w*.37
	var wind=Vector2(-.09-.19*gust+.039*sin(elapsed*.63),.037*cos(elapsed*.37))
	wind=wind.rotated(wind_angle)*wind_speed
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

# World-space patches share one material. Only the visible patches draw.
var motes:=Node3D.new()
func bind_motes(land):
	add_child(motes)
	var ink:ShaderMaterial=land.material(preload("res://motes.gdshader"))
	ink.set_shader_parameter("relief",land.relief)
	Land.Plots.sync([ink])
	var quad:=QuadMesh.new()
	quad.size=Vector2(.36,.36)
	quad.material=ink
	var seeds:=RandomNumberGenerator.new()
	seeds.seed=70648
	const PATCH=64
	for x in range(-int(Land.OFFSET.x),Land.EDGE_X,PATCH):
		for z in range(int(Land.River.EDGE),96,PATCH):
			var width:=mini(PATCH,Land.EDGE_X-x)
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.use_custom_data=true
			batch.mesh=quad
			batch.instance_count=roundi(width*PATCH*.0746)
			for i in batch.instance_count:
				var pos:=Vector3(seeds.randf()*width,0,seeds.randf()*PATCH)
				batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
				batch.set_instance_custom_data(i,Color(seeds.randf(),seeds.randf(),seeds.randf(),seeds.randf()))
			var tile:=MultiMeshInstance3D.new()
			tile.multimesh=batch
			tile.position=Vector3(x,0,z)
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tile.custom_aabb=AABB(Vector3(-5,-24,-5),Vector3(width+10,Land.BASE_TOP+32,PATCH+10))
			motes.add_child(tile)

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
	bind_motes(land)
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

func illuminate(hour:float,sky:Vector4,interior:=0.):
	# Use game time, not latitude or calendar time. Dawn and dusk bookend the sun arc.
	var phase=hour*7./24.
	var orbit=clampf((phase-1.5)/4.,0.,1.)*PI
	var altitude=.085+sin(orbit)*1.17
	var azimuth=(orbit-PI*.5)*1.21
	sun.rotation=Vector3(-altitude,azimuth+sun_offset,0.)
	moon.rotation=Vector3(-.46-.39*cos(hour*TAU/24.),sin(hour*TAU/24.)*1.35+sun_offset,0.)
	sun.light_color=Color("fff7e9").lerp(Color("ffc187"),sky.y).lerp(Color("ffebc9").lerp(Color("ffb778"),sky.y),brightness)
	sun.light_energy=sky.x*(.31+.049*sin(orbit))*(1.-state.x*.85)
	var clear:=1.-smoothstep(0.,.18,state.x)
	var strength:=lerpf(.72,1.,brightness)*clear*smoothstep(.32,1.,sky.x)*(1.-interior)
	sun.light_energy*=1.+.10*brightness
	beams.visible=strength>.001
	if beams.visible:
		sunlight.set_shader_parameter("strength",strength)
		sunlight.set_shader_parameter("slant",sin(azimuth+sun_offset)*.77)
		sunlight.set_shader_parameter("seconds",elapsed)
	sun.visible=sun.light_energy>.003
	moon.light_energy=(1.-sky.x)*.13*(1.-state.x*.7)
	moon.visible=moon.light_energy>.001
	bolt.light_energy=flash*1.45
	bolt.visible=flash>.003




