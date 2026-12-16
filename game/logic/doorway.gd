extends Node2D
# 室内地垫和室外门槛共用一个世界锚点。进门时从门槛逐渐揭开屋顶。
const DURATION=.95
var active:=false
var entering:=false
var cave:=false
var progress:=0.
var outdoor_eye:Vector2
var outdoor_zoom:Vector2
var floor_image:=Sprite2D.new()
var shadow:=Polygon2D.new()
var reveal:=ShaderMaterial.new()

func _ready():
	hide()
	z_index=3600
	shadow.polygon=PackedVector2Array([Vector2(-1600,-1500),Vector2(1600,-1500),
		Vector2(1600,950),Vector2(-1600,950)])
	add_child(shadow)
	reveal.shader=preload("res://logic/doorway.gdshader")
	floor_image.material=reveal
	floor_image.position=Vector2(0,-290)
	floor_image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(floor_image)

func begin(s,going_in:bool,mine:bool):
	entering=going_in
	cave=mine
	position=s.DOORS[3] if cave else s.MILL
	progress=0.
	active=true
	floor_image.texture=s.mine.moss if cave else preload("res://assets/environment/mill.png")
	floor_image.scale=Vector2(1280,720)/floor_image.texture.get_size()
	if entering:
		outdoor_eye=s.cam.position
		outdoor_zoom=s.cam.zoom
	else:
		# 已沿室内路线走到地垫。切回外景坐标系，保留人物和相机的世界位置。
		if cave: s.mine.leave()
		else: s.change_room(false)
		outdoor_zoom=Vector2.ONE*s.zoom_level
		var ext:=Vector2(641,361)/outdoor_zoom
		outdoor_eye=(position-Vector2(0,10)).clamp(s.Ground.WORLD.position+ext,s.Ground.WORLD.end-ext)
	s.cancel_trip()
	s.cam.offset=Vector2.ZERO
	s.hero.z_index=3700
	s.sprite.play("",s.facing)
	s.sprinting=false
	s.menu.get_parent().hide()
	show()
	tick(s,0.)

func tick(s,dt:float):
	progress=minf(1.,progress+dt/DURATION)
	var t:=smoothstep(0.,1.,progress)
	var opened:=t if entering else 1.-t
	reveal.set_shader_parameter("opened",opened)
	shadow.color=Color(.04,.045,.07,.80*sin(PI*opened))
	var before:Vector2=s.hero.position
	s.hero.position=position+Vector2(0,(-84. if entering else 24.)*t)
	s.cam.position=outdoor_eye.lerp(position+floor_image.position,opened)
	s.cam.zoom=outdoor_zoom.lerp(Vector2.ONE,opened)
	s.cam.force_update_scroll()
	s.face(Vector2.UP if entering else Vector2.DOWN)
	s.walk=true
	s.step=fmod(s.step+s.hero.position.distance_to(before)*TAU/s.sprite.art.rig.stride_length(0.),TAU)
	s.stride=sin(PI*t)
	s.sprite.tick(dt,s.facing)
	s.animate(true,dt)
	if progress<1.: return
	active=false
	hide()
	s.menu.get_parent().show()
	if entering:
		if cave: s.mine.enter()
		else: s.change_room(true)
	else:
		s.hero.z_index=int(s.hero.position.y)
		s.walk=false
		s.animate(false)
	s.refresh()
