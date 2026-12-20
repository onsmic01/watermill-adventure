extends Node3D
const Land=preload("res://land.gd")
const DAY_SECONDS=1440.
# Seven equal parts from midnight: night, dawn, day x3, dusk, night.
const PART=24./7.
const HOURS=[1.5*PART,12.,5.5*PART,22.]

func lighting(at:float)->Vector4:
	var phase:=fposmod(at,24.)/PART
	var daylight:=smoothstep(1.,2.,phase)*(1.-smoothstep(5.,6.,phase))
	var sun:=clampf((phase-2.)/3.,0.,1.)
	var height:=sin(PI*sun)
	var amber:=1.-smoothstep(0.,.55,height)
	var direction:=lerpf(-.4,-cos(PI*sun),daylight)
	return Vector4(daylight,amber,direction,lerpf(.62,1.35,height))
# Two loose groups and four solitary lights. Scatter is sampled once per patch.
const OFFSETS=[Vector2(-.236,-.263),Vector2(-.19,-.23),Vector2(-.215,-.315),
	Vector2(.264,.19),Vector2(.312,.135),Vector2(.095,.32),
	Vector2(.176,-.145),Vector2(.38,-.32),Vector2(-.12,.065)]
var rng:=RandomNumberGenerator.new()
var hour:=16.0
var rainfall:=0.
var frozen:=false
var elapsed:=0.
var readout:=Label.new()
var lights:Array[MeshInstance3D]=[]
var anchors:Array[Vector2]=[]
var span:=Vector2.ZERO
class Flight:
	var offset:=Vector3.ZERO
	var velocity:=Vector3.ZERO
	var goal:=Vector3.ZERO
	var turn_in:=0.
	var age:=0.
	var lifetime:=0.
	var rest:=0.
	var pulse_rate:=0.

	func spawn(r:RandomNumberGenerator):
		age=0.
		lifetime=r.randf_range(3.2,8.4)
		pulse_rate=r.randf_range(2.1,4.6)
		turn_in=0.
		velocity=Vector3.ZERO
		offset=Vector3(r.randf_range(-.32,.32),0.,r.randf_range(-.32,.32))

	func drift(dt:float,r:RandomNumberGenerator)->float:
		if rest>0.:
			rest=maxf(0.,rest-dt)
			if rest==0.: spawn(r)
			return 0.
		age+=dt
		if age>=lifetime:
			rest=r.randf_range(.7,3.6)
			return 0.
		turn_in-=dt
		if turn_in<=0.:
			turn_in=r.randf_range(.45,1.6)
			var bearing:=Vector2.from_angle(r.randf()*TAU)*r.randf_range(.45,1.55)
			goal=Vector3(bearing.x,r.randf_range(-.27,.49),bearing.y)
		velocity=velocity.lerp((goal-offset).limit_length(.82),1.-exp(-3.4*dt))
		offset+=velocity*dt
		return smoothstep(0.,.55,age)*smoothstep(0.,.76,lifetime-age)

var flights:Array[Flight]=[]

func bind(land,ui):
	ui.add_child(readout)
	readout.position=Vector2(-44,ui.R+12.)
	readout.size=Vector2(88,28)
	readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	readout.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color("172e29e6")
	panel.border_color=Color("dbc191")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(13)
	readout.add_theme_stylebox_override("normal",panel)
	readout.add_theme_font_size_override("font_size",18)
	readout.add_theme_color_override("font_color",Color("fff3ce"))
	readout.add_theme_color_override("font_outline_color",Color("17232a"))
	readout.add_theme_constant_override("outline_size",5)
	for i in OFFSETS.size():
		var dot:=MeshInstance3D.new()
		dot.mesh=QuadMesh.new()
		var mat=land.material(preload("res://firefly.gdshader"))
		mat.set_shader_parameter("relief",land.water.get_shader_parameter("relief"))
		dot.material_override=mat
		dot.hide()
		add_child(dot)
		lights.append(dot)
		flights.append(Flight.new())
		anchors.append(Vector2.ZERO)
	Land.Plots.sync(land.mats)

func skip():
	for h in HOURS:
		if h>hour+.01:
			hour=h
			return
	hour=HOURS[0]

func advance(dt:float,cam:Camera3D,focus:Vector2,show_time:bool):
	if not frozen: hour=fposmod(hour+dt*24./DAY_SECONDS,24.)
	elapsed+=dt
	var minute:=int(hour*60.)
	readout.visible=show_time
	readout.text="%02d:%02d" % [minute/60,minute%60]
	var state:=lighting(hour)
	RenderingServer.global_shader_parameter_set("solar_state",state)
	var night:=(1.-smoothstep(.02,.45,state.x))*(1.-smoothstep(.1,.8,rainfall))
	if night<=0.:
		for dot in lights: dot.hide()
		span=Vector2.ZERO
		return
	var screen:=cam.get_viewport().get_visible_rect().size
	var area:=Vector2(screen.x/screen.y,1./sin(deg_to_rad(Land.ANGLE)))*cam.size
	var reset:=span==Vector2.ZERO or absf(span.y-area.y)>5.
	span=area
	for i in lights.size():
		var dot:=lights[i]
		var flight:=flights[i]
		if reset:
			flight.rest=0.
			flight.spawn(rng)
			flight.age=rng.randf_range(.3,flight.lifetime-.6)
			var offset:Vector2=OFFSETS[i]
			if cam.size>30. and i<3: offset+=Vector2(-.084,-.035)
			if cam.size>30. and i in [3,4]: offset+=Vector2(.055,.11)
			offset+=Vector2(rng.randf_range(-.012,.012),rng.randf_range(-.02,.02))
			anchors[i]=focus+area*offset
		var d:Vector2=(anchors[i]-focus)/area
		d=Vector2(wrapf(d.x,-.5,.5),wrapf(d.y,-.5,.5))
		anchors[i]=focus+d*area
		var fade:=flight.drift(minf(dt,.1),rng)
		var pos:=anchors[i]+Vector2(flight.offset.x,flight.offset.z)
		dot.position=Land.point(pos)+Vector3.UP*(.82+flight.offset.y)
		dot.mesh.size=Vector2.ONE*clampf(cam.size*.038,.39,1.42)
		var pulse:=smoothstep(-.91,.72,sin(flight.age*flight.pulse_rate+2.38*i))
		var power:=night*fade*(.32+.67*pulse)*(1.-smoothstep(.37,.49,maxf(absf(d.x),absf(d.y))))
		dot.material_override.set_shader_parameter("power",power)
		dot.visible=power>.025




