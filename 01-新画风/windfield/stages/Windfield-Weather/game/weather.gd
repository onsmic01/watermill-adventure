extends ColorRect
const NAMES=["自动变化","晴天","阴天","薄雾","大雾","小雨","大雨","雷雨"]
const SKY=[Vector4.ZERO,Vector4.ZERO,Vector4(.68,.08,0,0),
	Vector4(.19,.36,0,0),Vector4(.46,.92,0,0),Vector4(.6,.14,.32,0),
	Vector4(.91,.26,.92,0),Vector4(1.,.26,1.,1.)]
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
var fx:=ShaderMaterial.new()
var rain:=AudioStreamPlayer.new()
var thunder:=AudioStreamPlayer.new()

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.shader=preload("res://weather.gdshader")
	fx.set_shader_parameter("wind",preload("res://wind.png"))
	material=fx
	hide()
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
	visible=state!=Vector4.ZERO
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
	if not visible: return
	var size_px=cam.get_viewport().get_visible_rect().size
	fx.set_shader_parameter("extent",cam.size*Vector2(size_px.x/size_px.y,1./sin(deg_to_rad(42.))))
	fx.set_shader_parameter("focus",focus)
	fx.set_shader_parameter("daylight",daylight)
	fx.set_shader_parameter("flash",flash)
	fx.set_shader_parameter("sky",state)
	fx.set_shader_parameter("seconds",elapsed)
