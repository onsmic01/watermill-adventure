extends SceneTree

const Forest=preload("res://forest.gd")
var field
var output:=OS.get_environment("FIELD_REVIEW")

func _initialize():
	run.call_deferred()

func photo(tag:String):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var err:=root.get_texture().get_image().save_png(output.path_join(tag+".png"))
	assert(err==OK)
	print("FOREST ",tag)

func mouse_button(page:Vector2,button:int,down:=true):
	var atlas=field.overview
	var event:=InputEventMouseButton.new()
	event.position=atlas.get_global_transform_with_canvas()*(page/atlas.art.PAGE*atlas.size)
	event.button_index=button
	event.pressed=down
	field._input(event)

func drag(start:Vector2,finish:Vector2):
	var atlas=field.overview
	mouse_button(start,MOUSE_BUTTON_LEFT)
	var event:=InputEventMouseMotion.new()
	event.position=atlas.get_global_transform_with_canvas()*(finish/atlas.art.PAGE*atlas.size)
	event.button_mask=MOUSE_BUTTON_MASK_LEFT
	field._input(event)
	mouse_button(finish,MOUSE_BUTTON_LEFT,false)

func check_zoom():
	var atlas=field.overview
	var art=atlas.art
	var focus:Vector2=art.xy(Forest.GLADE)
	var before:Vector2=field.p
	var camera_zoom:float=field.zoom
	assert(art.ordered_trees.size()==59)
	mouse_button(Vector2(10,10),MOUSE_BUTTON_WHEEL_UP)
	assert(art.magnification==1.)
	for i in 4: mouse_button(focus,MOUSE_BUTTON_WHEEL_UP)
	assert(art.xy(Forest.GLADE).distance_to(focus)<.01)
	var shift:=Vector2(128,90)
	drag(focus,focus+shift)
	assert(field.map_open and field.p==before)
	assert(art.xy(Forest.GLADE).distance_to(focus+shift)<.01)
	await photo("zoom")
	for i in 6: mouse_button(focus+shift,MOUSE_BUTTON_WHEEL_UP)
	assert(art.magnification==4. and field.zoom==camera_zoom)
	await photo("detail")
	drag(focus+shift,Vector2(105,120))
	await photo("pan")
	mouse_button(Vector2(440,340),MOUSE_BUTTON_RIGHT)
	assert(art.magnification==1. and art.pan==Vector2.ZERO)
	for i in 2: mouse_button(focus,MOUSE_BUTTON_WHEEL_UP)
	mouse_button(focus,MOUSE_BUTTON_WHEEL_DOWN)
	assert(is_equal_approx(art.magnification,1.25))
	await process_frame
	await RenderingServer.frame_post_draw
	var target:=Vector2(104,-101)
	field.atlas_click(art.xy(target))
	assert(not field.map_open and field.p.distance_to(target)<.01)
	while atlas.progress>0.: await process_frame
	field.test_key(KEY_M)
	while atlas.progress<1.: await process_frame
	assert(art.magnification==1.)
	mouse_button(focus,MOUSE_BUTTON_WHEEL_UP)
	await RenderingServer.frame_post_draw
	field.atlas_click(art.xy(Forest.GLADE)+art.LABEL_OFFSET)
	assert(not field.map_open and field.p==Forest.GLADE)
	while atlas.progress>0.: await process_frame
	print("ATLAS OK 59 trees, zoom, pan, reset, ground and label travel")

func walk(route:Array):
	for fast in [false,true]:
		var p:Vector2=route[0]
		for goal in route:
			for tick in 1900:
				if p.distance_to(goal)<.14: break
				p=field.travel(p,p.direction_to(goal),1./60.,fast)
			assert(p.distance_to(goal)<.15,str(p," blocked before ",goal))
		route.reverse()

func run():
	assert(not output.is_empty())
	root.set_disable_input(true)
	field=load("res://field.tscn").instantiate()
	root.add_child(field)
	field.cycle.frozen=true
	field.admin_apply(6,720,1)
	field.message_time=0.
	var grove=field.land.grove
	var count:=0
	assert(Forest.ROOTS.size()==59)
	var index:=0
	var trees:Array=grove.get_children().filter(func(child): return child is MeshInstance3D and child.mesh is QuadMesh and child.mesh.material in grove.forest.materials)
	assert(trees.size()==Forest.ROOTS.size())
	for spot in Forest.ROOTS:
		var p:=Forest.root_at(spot)
		assert(p.is_equal_approx(Forest.GLADE.lerp(Vector2(spot[0],spot[1]),1.3)))
		assert(trees[index].position.is_equal_approx(field.land.point(p)))
		assert(grove.slide(p).distance_to(p)>.58)
		var tree=trees[index]
		var pixels:Vector2=Forest.ART[spot[2]-1][2]
		var expected:=pixels*Vector2(0.012608127550428975,0.01696590909090909)*float(spot[3])
		assert((tree.mesh.size*Vector2(tree.scale.x,tree.scale.y)).is_equal_approx(expected))
		index+=1
		if spot[2]<=10: count+=1
	assert(Forest.DETAILS.size()==3)
	for detail in Forest.DETAILS:
		assert(grove.slide(detail[0]).distance_to(detail[0])>.6)
	assert(count==59 and grove.forest.trunks.size()==count)
	var route: Array=[]
	for x in range(176,4,-1):
		var at:=Vector2(x,field.foley.trail_z(x))
		if x>=16: assert(field.foley.surface_at(at)==field.foley.Surface.STONE)
		for side in [-1.5,0.,1.5]:
			var sample:=at+Vector2(0,side)
			assert(sample.is_equal_approx(grove.slide(sample)),str("trail blocked ",sample))
		route.append(at)
	walk(route)
	print("TRAIL OK 176 to 5, both directions, stone and collision checks")
	for tick in 8: await process_frame
	field.test_key(KEY_O)
	await photo("panorama")
	field.test_key(KEY_O)
	for tick in 6: await process_frame
	field.test_key(KEY_M)
	while field.overview.progress<1.: await process_frame
	await photo("map")
	await check_zoom()
	for shot in [["glade",Forest.GLADE],["log",Vector2(85,-104)],["stone",Vector2(96,-96)],["south",Vector2(110,-76)],["east",Vector2(132,-96)],["shade",Vector2(96,-129)],["west",Vector2(45,-110)],["fork",Vector2(176,-96)],["exit",Vector2(15,-105)],["north",Vector2(91,-169)]]:
		field.relocate(shot[1])
		field.zoom=22.
		field.move_camera(1.)
		await photo(shot[0])
	var stone:Vector2=grove.WAYSTONE
	assert(grove.slide(stone).distance_to(stone)>1.3)
	assert(field.foley.surface_at(stone)==field.foley.Surface.GRASS)
	for patch in grove.Flowers.ACCENTS:
		for flower in patch:
			assert(field.foley.surface_at(flower)==field.foley.Surface.GRASS,str("Flower off grass ",flower))
			assert(grove.slide(flower)==flower,str("Flower inside obstacle ",flower))
	for spot in preload("res://plantings.gd").SPOTS:
		assert(field.foley.surface_at(spot[2])==field.foley.Surface.GRASS,str(spot))
	print("STONE OK collision and fork, flower patches ",grove.Flowers.ACCENTS.size())
	for shot in [["east_wide",Vector2(158,-13),25.],["east_fork",Vector2(158,-13),17.],
			["stele",Vector2(152.15,-14.55),15.5],["roadside",Vector2(165,-16.8),17.],
			["stone_back",stone+Vector2(0,-2.3),17.],["cone",stone+Vector2(-.24,-3.8),12.],
			["stone_side",stone+Vector2(3.4,-2.1),17.],["stone_front",stone+Vector2(0,2.6),17.]]:
		field.relocate(shot[1])
		field.zoom=shot[2]
		field.move_camera(1.)
		await photo(shot[0])
	var trunk:=Forest.root_at(Forest.ROOTS[13])
	for pose in [["beside",Vector2(2,-2)],["behind",Vector2(0,-2)],["front",Vector2(0,2)]]:
		field.relocate(trunk+pose[1])
		field.zoom=10.
		field.move_camera(1.)
		await photo(pose[0])
	field.hero.switch_character()
	field.relocate(trunk+Vector2(0,-2))
	field.zoom=10.
	field.move_camera(1.)
	await photo("luna_behind")
	field.verify_compass()
	field.relocate(Vector2(91,-94))
	await photo("luna")
	field.relocate(Forest.SOUTH)
	Input.action_press("ui_up")
	await create_timer(1.2).timeout
	Input.action_release("ui_up")
	assert(field.p.y<Forest.SOUTH.y-2.)
	await photo("entry")
	field.verify_east()
	field.verify_steps()
	walk([Vector2(95,-31),Forest.SOUTH,Forest.GLADE,Vector2(119,-99),Vector2(142,-99),Vector2(176,-96)])
	walk([Vector2(158,-13),Vector2(172,-21),Vector2(181,-38),Vector2(181,-55),Vector2(172,-79),Vector2(176,-96),Vector2(190,-113),Vector2(209,-118),field.Land.TOWN])
	print("FOREST OK ",count," oaks, ",Forest.ROOTS.size()," trees, both routes walk/run")
	quit()
