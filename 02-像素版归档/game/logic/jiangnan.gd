extends Node2D
# Environment only. One fixed oblique view shared by every lighting and weather state.
const View=preload("res://logic/jiangnan_art.gd")
const SIZE=View.SIZE
const STREET=Vector2(2508,1411.5)
var climate:=preload("res://logic/jiangnan_climate.gd").new()
var view:=View.new()
var breeze:=preload("res://logic/jiangnan_wind.gd").new()
var brook:=AudioStreamPlayer.new()
var rain:=AudioStreamPlayer.new()
var muted:=false
var clock:=0.
var help_time:=9.
var guide_enabled:=true
var font:=SystemFont.new()
var message:=""
var message_until:=0.
@onready var cam:Camera2D=$Camera
@onready var guide:Control=$Overlay/Guide

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	add_child(view)
	add_child(breeze)
	brook.stream=preload("res://assets/audio/brook.res")
	rain.stream=preload("res://assets/audio/rain.res")
	for track in [brook,rain]:
		add_child(track)
		track.volume_db=-80.
		track.play()
	guide.draw.connect(draw_guide)
	get_viewport().size_changed.connect(resize_view)
	RenderingServer.set_default_clear_color(Color("102126"))
	street_view()
	advance(0.)
	print("LIUJIN_READY")

func fit()->float:
	var ratio:=get_viewport_rect().size/SIZE
	return minf(ratio.x,ratio.y)

func street_scale()->float:
	return get_viewport_rect().size.x / 1672.

func street_view():
	cam.zoom=Vector2.ONE*street_scale()
	pan(STREET)

func resize_view():
	cam.zoom=Vector2.ONE*clampf(cam.zoom.x,fit(),street_scale()*3.)
	pan(cam.position)

func pan(center:Vector2):
	var half:Vector2=(get_viewport_rect().size/(cam.zoom*2.)).min(SIZE*.5)
	cam.position=center.clamp(half,SIZE-half)
	cam.force_update_scroll()

func reset_view():
	cam.zoom=Vector2.ONE*fit()
	pan(SIZE*.5)

func magnify(factor:float,pixel:Vector2):
	var delta:=pixel-get_viewport_rect().size*.5
	var focus:=cam.position+delta/cam.zoom
	cam.zoom=Vector2.ONE*clampf(cam.zoom.x*factor,fit(),street_scale()*3.)
	pan(focus-delta/cam.zoom)

func tell(text:String):
	message=text
	message_until=clock+1.6

func _unhandled_input(e:InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_N: climate.next_light()
			KEY_T: climate.next_weather()
			KEY_SPACE:
				climate.resume()
				tell("时辰与天气已恢复自动变化")
			KEY_M:
				muted=not muted
				tell("已静音" if muted else "已开启环境音")
			KEY_H:
				guide_enabled=not guide_enabled
				help_time=clock+9.
			KEY_R: reset_view()
			KEY_F: street_view()
			KEY_G:
				cam.zoom=Vector2.ONE*street_scale()
				pan(View.PLAZA)
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: magnify(1.15,e.position)
			MOUSE_BUTTON_WHEEL_DOWN: magnify(1./1.15,e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pan(cam.position-e.relative/cam.zoom)

func advance(dt:float):
	clock+=dt
	climate.tick(dt)
	view.tick(clock,climate)
	breeze.time=clock
	breeze.night=climate.night
	breeze.rain=climate.sky.x
	breeze.queue_redraw()
	brook.volume_db=-80. if muted else linear_to_db(.17)
	rain.volume_db=-80. if muted else linear_to_db(.0001+.31*climate.sky.x)
	guide.queue_redraw()

func _process(delta:float):
	var dir:=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if not dir.is_zero_approx(): pan(cam.position+dir.normalized()*420.*delta/cam.zoom)
	advance(minf(delta,.1))

func label(p:Vector2,s:String,size:int,c:Color):
	guide.draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func cartouche(p:Vector2,w:float,h:float):
	var clip:=6.
	var path:=PackedVector2Array([Vector2(clip,0),Vector2(w-clip,0),Vector2(w,clip),Vector2(w,h-clip),Vector2(w-clip,h),Vector2(clip,h),Vector2(0,h-clip),Vector2(0,clip)])
	for i in path.size(): path[i]+=p
	guide.draw_colored_polygon(path,Color("122f32e8"))
	path.append(path[0])
	guide.draw_polyline(path,Color("efd5a6c7"),1.4,true)

func draw_guide():
	if guide_enabled:
		var gold:=Color("f8d499")
		var white:=Color("fff4dc")
		cartouche(Vector2(22,21),161,49)
		guide.draw_rect(Rect2(35,31,29,29),Color("a54835"))
		# A boat over two strips of water on a cinnabar seal.
		guide.draw_arc(Vector2(50,44),5,PI,TAU,9,white,2.)
		guide.draw_colored_polygon(PackedVector2Array([Vector2(39,44),Vector2(60,44),Vector2(56,49),Vector2(44,49)]),white)
		guide.draw_rect(Rect2(41,51,13,2),white)
		guide.draw_rect(Rect2(48,55,11,1),white)
		label(Vector2(76,53),"烟雨柳津",22,white)
		var right:=guide.size.x-221.
		cartouche(Vector2(right,21),198,49)
		var mode:="自动"
		if climate.manual_weather and climate.manual_time: mode="手动"
		elif climate.manual_weather: mode="定天"
		elif climate.manual_time: mode="定时"
		label(Vector2(right+17,53),climate.clock_text(),21,white)
		label(Vector2(right+96,53),climate.NAMES[climate.weather],21,gold)
		label(Vector2(right+138,52),mode,16,white)
		var hint:=""
		if clock<message_until and message!="": hint=message
		elif clock<help_time:
			hint="滚轮缩放    拖动或 WASD 平移    R 全景    F 老街    G 广场    N 时辰    T 天气    空格 自动    M 声音    H 隐藏"
		if not hint.is_empty():
			var width:=font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+42.
			var at:=Vector2((guide.size.x-width)*.5,guide.size.y-66.)
			cartouche(at,width,42.)
			label(at+Vector2(21,28),hint,17,white)
