extends Node3D
const PLAZA=Vector2(260,-120)
# Calibrate the clear arch against the current character, independently of model scale.
const M=1.22
var building_unit:=M
const ANGLE=.23
const GATE=4.72
const ROAD_END=46.+15.
const OFFSET_TO_STEPS=6.46*M
const AXIS=Vector2(sin(ANGLE),-cos(ANGLE))
const CENTER=PLAZA+AXIS*(ROAD_END+OFFSET_TO_STEPS)
var ink:=ShaderMaterial.new()
var cover:=preload("res://object_cover.gd").new()
var blocks:Array[Rect2]=[]
var shadows:Array[MeshInstance3D]=[]
var opening:=0.
var reveal:=0.
var inside:=false

static func active()->bool: return "--guild-hall" in OS.get_cmdline_user_args()
static func world(q:Vector2)->Vector2: return CENTER+q.rotated(ANGLE)*M
static func metres(p:Vector2)->Vector2: return (p-CENTER).rotated(-ANGLE)/M

static func level(img:Image,offset:Vector2,cell:float):
	# One level approach from the plaza. Feather only the outer shoulders.
	var origin:=Vector2i((PLAZA+offset)/cell)
	var base:=img.get_pixelv(origin).r
	for j in range(-416,-92):
		for i in range(-116,223):
			var q:=Vector2(i,j).rotated(-ANGLE)*cell
			var lane:=maxf(absf(q.x)-6.,absf(q.y+51.)-16.)
			var house:=maxf(absf(q.x)-16.5,absf(q.y+72.)-13.)
			var gap:=minf(lane,house)
			if gap>=14.: continue
			var at:=origin+Vector2i(i,j)
			var c:=img.get_pixelv(at)
			c.r=lerpf(base,c.r,smoothstep(0.,14.,gap))
			img.set_pixelv(at,c)

func obstacle(x:float,z:float,w:float,d:float,h:float,bottom:=0.):
	var size:=Vector2(w,d)
	blocks.append(Rect2(Vector2(x,z)-size*.5,size).grow(.29))
	var body:=StaticBody3D.new()
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,d)*building_unit
	collider.shape=shape
	body.position=Vector3(x,bottom+h*.5,z)*building_unit
	body.add_child(collider)
	add_child(body)

func shadow(x:float,y:float,z:float,w:float,h:float,d:float):
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,h,d)*building_unit
	var proxy:=MeshInstance3D.new()
	proxy.mesh=mesh
	proxy.position=Vector3(x,y,z)*building_unit
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(proxy)
	shadows.append(proxy)

func bind_daylight():
	preload("res://architecture.gd").bind(ink)
	ink.set_shader_parameter("building_unit",building_unit)
	ink.set_shader_parameter("clouds",preload("res://wind.png"))

func install(land):
	position=land.point(CENTER)
	rotation.y=-ANGLE
	ink.shader=preload("res://guild.gdshader")
	bind_daylight()
	const Atlas=preload("res://guild_facade.gd")
	var meadow:=SubViewport.new()
	meadow.size=Vector2i(1536,1536)
	meadow.transparent_bg=true
	meadow.disable_3d=true
	meadow.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(meadow)
	var art:=Image.load_from_file(ProjectSettings.globalize_path(preload("res://architecture.gd").SOURCE))
	art.fix_alpha_edges()
	cover.bind(art)
	var sprite:=Sprite2D.new()
	sprite.texture=ImageTexture.create_from_image(art)
	sprite.centered=false
	# Align the new door sill to the original threshold in the depth atlas.
	var factor:=float(meadow.size.x)/Atlas.SPAN
	sprite.scale=Vector2(.77,.715)*factor
	sprite.position=Vector2(meadow.size)*.5+(Vector2(787,782)-Atlas.ORIGIN)*factor-Vector2(565,1055)*sprite.scale
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://guild_material.gdshader")
	finish.set_shader_parameter("paving",preload("res://town.png"))
	sprite.material=finish
	meadow.add_child(sprite)
	ink.set_shader_parameter("exterior",meadow.get_texture())
	for pair in [["outer_depth","outside_z"],["interior","inside"],["inner_depth","inside_z"]]:
		var file:=ProjectSettings.globalize_path("res://").path_join("guild_art/medieval/"+pair[1]+".png").simplify_path()
		var img:=Image.load_from_file(file)
		if not pair[1].ends_with("_z"):
			img.fix_alpha_edges()
			img.generate_mipmaps()
		ink.set_shader_parameter(pair[0],ImageTexture.create_from_image(img))
	var panel:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*26.*M
	quad.material=ink
	panel.mesh=quad
	panel.position.y=5.*M
	panel.basis=Basis(Vector3.UP,ANGLE)*Basis(Vector3.RIGHT,deg_to_rad(-42.))
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	for i in 2: land.mats[i].set_shader_parameter("guild_unit",M)
	land.mats[1].set_shader_parameter("guild_origin",CENTER)
	land.mats[0].set_shader_parameter("guild_origin",CENTER)
	obstacle(0,-6.9,18,.24,5)
	for s in [-1.,1.]:
		obstacle(s*8.91,-2,.23,10,5)
		obstacle(s*5.65,3.,6.7,.23,5)
		obstacle(s*2.25,3.84,.22,1.75,5)
		obstacle(s*1.68,4.71,1.26,.28,4.)
		obstacle(s*1.78,5.25,.48,.98,1.08)
		obstacle(s*5.77,.04,3.7,2.78,.8,.9)
		obstacle(s*7.4,-6.32,2.85,.88,3.1,.9)
		obstacle(s*8.,-4.29,1.54,1.55,1.,.9)
	obstacle(0,-3.75,6.5,1.2,1.14,.9)
	obstacle(-6.5,4.27,4.4,1.68,1.2)
	obstacle(6.38,4.54,3.88,.96,2.4)
	shadow(0,2.48,-2,18,4.96,10)
	shadow(0,6.8,-2,18,3.55,5.75)
	shadow(0,3.22,3.85,4.64,6.44,1.69)
	shadow(0,7.8,1.6,2.65,3.36,7.1)
	shadow(-6.81,5.72,-3.09,4.13,11.44,4.13)
	shadow(-6.81,12.62,-3.09,2.15,2.36,2.15)

func slide(p:Vector2)->Vector2:
	if p.distance_squared_to(CENTER)>490.: return p
	var q:=metres(p)
	for box in blocks:
		if q.x<=box.position.x+.0001 or q.y<=box.position.y+.0001 or q.x>=box.end.x-.0001 or q.y>=box.end.y-.0001: continue
		var v:=q-box.get_center()
		var gap:=box.size*.5-v.abs()
		if gap.x<gap.y: q.x=box.end.x if v.x>0 else box.position.x
		else: q.y=box.end.y if v.y>0 else box.position.y
	return world(q) if q.distance_squared_to(metres(p))>.0000001 else p

func floor_height(q:Vector2)->float:
	if absf(q.x)<9. and q.y>=-7. and q.y<3.: return .92*M
	if absf(q.x)<2.32 and q.y>=3. and q.y<=GATE: return .94*M
	if absf(q.x)<1.89 and q.y>GATE and q.y<6.48: return M*.9*clampf((6.48-q.y)/1.6,0.,1.)
	return 0.

func update_actor(hero,p:Vector2,dt:float):
	var q:=metres(p)
	hero.position.y+=floor_height(q)
	inside=(absf(q.x)<9. and q.y> -7. and q.y<3.) or (absf(q.x)<2.32 and q.y>=3. and q.y<GATE)
	reveal=move_toward(reveal,float(inside),dt*3.8)
	var near_door:=absf(q.x)<1.16 and q.y>3.4 and q.y<5.83
	opening=move_toward(opening,float(near_door),dt*4.)
	ink.set_shader_parameter("opening",opening)
	ink.set_shader_parameter("visitor",hero.position+Vector3.UP*1.47*hero.SIZE_FACTOR)
	var behind=not inside and q.y<3. and q.y> -26.
	ink.set_shader_parameter("behind",float(behind))
	var metres_per_pixel=Vector2(.77,.715)*26.*M/1144.
	var diff=hero.position+Vector3.UP*1.47*hero.SIZE_FACTOR-position
	var px=Vector2(565.,1055.)+Vector2(49.,-269.)/Vector2(.77,.715)
	px+=Vector2(diff.x,(5.*M-diff.y)*.743145+diff.z*.669131)/metres_per_pixel
	cover.update(ink,hero.visible and behind and cover.intersects(px,metres_per_pixel),dt)
	ink.set_shader_parameter("reveal",reveal)
	for proxy in shadows: proxy.visible=reveal<.5
