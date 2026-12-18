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
		if reset:
			var offset:Vector2=OFFSETS[i]
			if cam.size>30. and i<3: offset+=Vector2(-.084,-.035)
			if cam.size>30. and i in [3,4]: offset+=Vector2(.055,.11)
			offset+=Vector2(rng.randf_range(-.012,.012),rng.randf_range(-.02,.02))
			anchors[i]=focus+area*offset
		var d:Vector2=(anchors[i]-focus)/area
		d=Vector2(wrapf(d.x,-.5,.5),wrapf(d.y,-.5,.5))
		anchors[i]=focus+d*area
		var t:=elapsed*(.52+.057*(i*5%9))+2.38*i
		var pos:=anchors[i]+Vector2(.36*sin(t),.28*cos(1.31*t))
		dot.position=Land.point(pos)+Vector3.UP*(.69+.14*sin(1.68*t))
		dot.mesh.size=Vector2.ONE*clampf(cam.size*.038,.39,1.42)
		var pulse:=smoothstep(-.91,.72,sin(t*1.67))
		var power:=night*(.24+.67*pulse)*(1.-smoothstep(.37,.49,maxf(absf(d.x),absf(d.y))))
		dot.material_override.set_shader_parameter("power",power)
		dot.visible=power>.025




