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

func run():
	var sandbox:=OS.get_environment("VALLEY_QA_DATA")
	if sandbox.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(sandbox.replace("\\","/").to_lower()+"/"):
		push_error("Run in an isolated application data directory")
		quit(1)
		return
	field=load("res://field.tscn").instantiate()
	root.add_child(field)
	await process_frame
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
