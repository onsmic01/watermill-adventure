extends SceneTree

# Run only against an isolated data folder to avoid touching player preferences.
const Plots=preload("res://plots.gd")
var field
var broken:=false

func _initialize():
	call_deferred("run")

func verify(ok:bool,label:String):
	if not ok:
		push_error(label)
		broken=true

func key(code:Key):
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	field._input(event)
	await process_frame

func verify_meadow():
	var base=preload("res://ground.png").get_image()
	var paving=preload("res://paving.png").get_image()
	for z in base.get_height():
		for x in base.get_width():
			if absf(base.get_pixel(x,z).a-paving.get_pixel(x,z).r)>.005:
				verify(false,"Extra track outside the gravel road")
				return
	var centers:Array[Vector2]=[]
	for patch in preload("res://wildflowers.gd").PATCHES:
		verify(patch.size() in [1,2],"Too many flowers")
		for previous in centers:
			verify(previous.distance_to(patch[0])>=13.,"Flower patches too close")
		centers.append(patch[0])
		for p in patch:
			var uv:Vector2=(p/96.+Vector2(.5,.5))*base.get_width()
			verify(base.get_pixel(int(uv.x),int(uv.y)).a==0.,"Flower on the path")
			var profile:=preload("res://river.gd").section(p.y)
			verify(absf(p.x-profile.x)>profile.y+1.22,"Flower in river")
	if not broken: print("MEADOW_LAYOUT_OK one gravel track, ",centers.size()," flower patches")

func run():
	var sandbox:=OS.get_environment("VALLEY_QA_DATA")
	if sandbox.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(sandbox.replace("\\","/").to_lower()+"/"):
		push_error("Run in an isolated application data directory")
		quit(1)
		return
	verify_meadow()
	field=load("res://field.tscn").instantiate()
	root.add_child(field)
	await process_frame
	verify(field.hero is Node3D and field.hero.head is MeshInstance3D,"Expected a 3D player")
	verify(field.hero.find_children("*","Sprite3D").is_empty(),"Legacy player sprite loaded")
	var foot:Vector3=field.hero.legs[2].position
	for i in 8:
		field.hero.pose(field.p,Vector2.RIGHT,.075,true,1./60.)
	verify(foot.distance_to(field.hero.legs[2].position)>.05,"Running animation missing")
	Plots.enabled=0
	await key(KEY_M)
	verify(field.map_open and field.overview.visible,"Map failed to open")
	await key(KEY_B)
	verify(Plots.enabled==7,"All sites did not appear")
	for i in 3:
		await key(KEY_1+i)
		verify(Plots.enabled==(7 & ~((1<<(i+1))-1)),"Site removal failed")
	await key(KEY_2)
	Plots.enabled=0
	Plots.restore()
	verify(Plots.enabled==2,"Saved plot mask failed to restore")
	await key(KEY_B)
	verify(Plots.enabled==0,"Global removal failed")
	await key(KEY_H)
	verify(not field.hero.visible and not field.overview.visible,"Hidden player still labelled")
	await key(KEY_H)
	await key(KEY_M)
	verify(not field.map_open and not field.overview.visible,"Map failed to close")
	await key(KEY_R)
	verify(field.p==field.START,"Spawn reset failed")
	if not broken: print("VALLEY_KEYS_OK map, sites, persistence, hide, reset")
	quit(int(broken))
