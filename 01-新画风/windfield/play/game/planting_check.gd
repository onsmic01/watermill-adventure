extends SceneTree

# Run with FIELD_REVIEW pointing to a local folder. No labels in ordinary play.
const SPOTS=preload("res://plantings.gd").SPOTS
var field
var ink:=Control.new()
var font:=SystemFont.new()
var notes:=[]
var output:=OS.get_environment("FIELD_REVIEW")
const GREEN=Color("122e29f5")
const GOLD=Color("ffda8d")

func _initialize():
	run.call_deferred()

func draw_notes():
	for note in notes:
		var at:Vector2=note[0]
		var box:Vector2=note[1]
		var title:String=note[2]
		var w:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+32.
		var panel:=StyleBoxFlat.new()
		panel.bg_color=GREEN
		panel.set_corner_radius_all(10)
		panel.set_border_width_all(1)
		panel.border_color=GOLD
		ink.draw_line(at,box,GREEN,4.,true)
		ink.draw_line(at,box,GOLD,1.6,true)
		ink.draw_circle(at,6.,GREEN,true,-1.,true)
		ink.draw_circle(at,4.,GOLD,true,-1.,true)
		ink.draw_style_box(panel,Rect2(box-Vector2(w*.5,20),Vector2(w,40)))
		ink.draw_string(font,box+Vector2(16-w*.5,6),title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff4d6"))

func photo(tag:String):
	ink.queue_redraw()
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image().save_png(output.path_join(tag+".png"))
	assert(result==OK)

func close_up(tag:String,centre:Vector2,ids:Array,boxes:Array):
	notes.clear()
	field.town_view=false
	field.relocate(centre)
	field.move_camera(1.)
	for tick in 8: await process_frame
	await photo(tag)
	for i in ids.size():
		var s=SPOTS[ids[i]-1]
		var p:Vector2=s[2] if s[3]!=null else (s[2]+s[6])*.5
		var height:=2.6 if s[5]>0. else .64
		var point:Vector2=field.camera.unproject_position(field.land.point(p)+Vector3.UP*height)
		# Point just below the flower heads, keeping the petals unobstructed.
		if s[3]==null: point+=Vector2(16,-18)
		notes.append([point,boxes[i],"%02d   %s"%[s[0],s[1]]])
		print(s[0]," ",s[1]," at ",p," screen ",point," surface ",field.foley.surface_at(p))
	await photo(tag+"_marked")

func run():
	assert(not output.is_empty())
	field=load("res://field.tscn").instantiate()
	root.add_child(field)
	field.cycle.frozen=true
	field.cycle.hour=12.
	field.weather.select_mode(1)
	field.message_time=0.
	var overlay:=CanvasLayer.new()
	overlay.layer=5
	root.add_child(overlay)
	overlay.add_child(ink)
	ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ink.draw.connect(draw_notes)
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	font.font_weight=600
	for tick in 8: await process_frame
	await photo("panorama")
	field.map_open=true
	while field.overview.progress<1.: await process_frame
	var atlas=field.overview
	for group in [[1,Vector2(635,335),"01–03   广场西南"],[4,Vector2(993,113),"04–05   广场东北"],[6,Vector2(525,531),"06–09   东岸岔路"]]:
		var pos:Vector2=atlas.position+atlas.size*atlas.art.xy(SPOTS[group[0]-1][2])/atlas.art.PAGE
		notes.append([pos,group[1],group[2]])
	await photo("locations")
	field.map_open=false
	notes.clear()
	ink.queue_redraw()
	while field.overview.progress>0.: await process_frame
	await close_up("birch",Vector2(233,-96),[1,2,3],[Vector2(265,134),Vector2(361,535),Vector2(936,518)])
	await close_up("gold",Vector2(284,-146),[4,5],[Vector2(982,430),Vector2(356,145)])
	await close_up("fork",Vector2(158,-13),[6,7,8,9],[Vector2(210,110),Vector2(484,565),Vector2(706,132),Vector2(1080,544)])
	notes.clear()
	for s in SPOTS:
		assert(field.foley.surface_at(s[2])==field.foley.Surface.GRASS)
		if s[3]==null: assert(field.foley.surface_at(s[6])==field.foley.Surface.GRASS)
		if s[5]>0.:
			assert(field.land.grove.slide(s[2]).distance_to(s[2])>.39)
			field.relocate(s[2]+Vector2(0,-1.35))
			for tick in 5: await process_frame
			await photo("canopy"+str(s[0]))
	field.verify_east()
	field.verify_steps()
	var path:=[Vector2(158,-13),Vector2(172,-21),Vector2(181,-38),Vector2(181,-55),Vector2(172,-79),Vector2(176,-96),Vector2(190,-113),Vector2(209,-118),Vector2(260,-120)]
	var pos:Vector2=path.front()
	for run_fast in [true,false]:
		for goal in path:
			for step in 900:
				if pos.distance_to(goal)<.14: break
				pos=field.travel(pos,pos.direction_to(goal),1./60.,run_fast)
			assert(pos.distance_to(goal)<.15)
		path.reverse()
	print("PLANTINGS OK paths both ways, tree cores and grass checked")
	quit()
