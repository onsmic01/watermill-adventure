extends Node3D
# Isolate the cutaway above the map. The field keeps its outdoor position
# and the same animated character, including the selected party member.
const DIR="res://market_study/rooms_aligned/"
const CENTER=Vector3(250,250,-160)
var floor_to_world:=Transform2D.IDENTITY
var world_to_floor:=Transform2D.IDENTITY
var kind=-1
var at=Vector2.ZERO
var facing=Vector2.UP
var ink=ShaderMaterial.new()
var blocks:Array[Rect2]=[]
var saved_far:float
var saved_size:float
var cache={}

func _ready():
	hide()
	var panel=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(100,100)
	panel.mesh=quad
	panel.rotation_degrees.x=-42.
	panel.position=CENTER+Vector3.UP*1.78
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader=preload("res://market_study/room.gdshader")
	panel.material_override=ink
	add_child(panel)

func nearby(field):
	if field.map_open or field.town_view or field.landscape_view or field.forest_view or field.market: return -1
	for shop in field.street.shops:
		if field.p.distance_to(shop.anchor)>4.: continue
		if shop.kind==0:
			var q=shop.local_floor(shop.plan(field.p))
			if absf(q.x+128.)<60. and q.y>=-98. and q.y<42.: return 0
		else:
			var q=shop.footprint_delta(field.p)
			if absf(q.x)<1.95 and q.y>=-2.25 and q.y<2.55: return shop.kind
	return -1

func enter(field,index):
	var tiles=[]
	for suffix in ["","_z"]:
		var path=DIR+str(index)+suffix+".png"
		if not cache.has(path):
			var img=Image.load_from_file(ProjectSettings.globalize_path(path))
			if img==null: return
			if suffix=="":
				img.fix_alpha_edges()
				img.generate_mipmaps()
			cache[path]=ImageTexture.create_from_image(img)
		tiles.append(cache[path])
	ink.set_shader_parameter("art",tiles[0])
	ink.set_shader_parameter("depth_map",tiles[1])
	blocks.clear()
	var data=JSON.parse_string(FileAccess.get_file_as_string(DIR+"fixtures.json"))
	var layout=data[index]
	var u=layout.axes[0]
	var v=layout.axes[1]
	floor_to_world=Transform2D(Vector2(u[0],u[1]),Vector2(v[0],v[1]),Vector2.ZERO)
	world_to_floor=floor_to_world.affine_inverse()
	ink.set_shader_parameter("span",float(layout.span))
	for r in layout.blocks:
		var size=Vector2(r[2],r[3])
		blocks.append(Rect2(Vector2(r[0],r[1])-size*.5,size).grow(.36))
	kind=index
	at=Vector2(0,3.65)
	facing=-floor_to_world.y
	saved_far=field.camera.far
	saved_size=field.camera.size
	field.camera.far=76.
	field.camera.size=maxf(16.4,layout.span/field.get_viewport().get_visible_rect().size.aspect())
	field.camera.position=CENTER+Vector3.UP*1.78+field.camera.basis.z*44.
	field.compass.hide()
	field.weather.beams.hide()
	field.weather.droplets.hide()
	field.weather.cloud_bank.hide()
	field.weather.motes.hide()
	show()
	update_room(field,Vector2.ZERO,false,0.)

func leave(field):
	hide()
	kind=-1
	field.camera.far=saved_far
	field.camera.size=saved_size
	field.weather.motes.show()
	field.hero.pose(field.p,field.facing,0.,false,0.)
	field.move_camera(0.)
	field.message_time=0.

func free_at(q):
	if absf(q.x)>7.44 or q.y< -4.28 or q.y>4.46: return false
	for rect in blocks:
		if rect.has_point(q): return false
	return true

func update_room(field,move,run,dt):
	var old=at
	var stride=(world_to_floor*move)*dt*(7.3 if run else 4.65)
	if free_at(at+Vector2(stride.x,0)): at.x+=stride.x
	if free_at(at+Vector2(0,stride.y)): at.y+=stride.y
	if move!=Vector2.ZERO: facing=move
	var offset=floor_to_world*at
	var travelled=(floor_to_world*(at-old)).length()
	field.hero.pose(field.p,facing,travelled,run,dt)
	field.hero.position=CENTER+Vector3(offset.x,.08,offset.y)
	for mat in field.hero.surfaces: mat.set_shader_parameter("wind",0.)
	ink.set_shader_parameter("feet",Vector2(offset.x,offset.y*.66913+1.7*.743145))
	field.message.text=field.street.shops[kind].NAMES[kind]+"　　E 返回街道　　Tab 切换角色"
	field.message_time=1.
	field.message.show()
	field.message.modulate.a=1.
