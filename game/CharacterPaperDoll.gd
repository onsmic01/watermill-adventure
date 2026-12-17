extends Node2D
## Design pixels, local origin at (24,64) in the source cell.
const DURATIONS = {"jump":0.68, "slash":0.345, "return":0.348, "finish":0.49, "draw":0.8, "cast":0.8, "brace":0.72}
const COUNTS = {"jump":8, "slash":4, "return":4, "finish":5, "draw":8, "cast":8, "brace":8}
const COATS = ["linen","forest","ranger","steel","robe","robe_fit"]
const HATS = ["none","ranger","steel"]
const CHAIN = ["slash","return","finish"]
var sprite = OpenBoneSprite.new()
var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
var south: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://south.json"))
var parts := {"hair":"natural","coat":"linen","main":"sword","off":"none","cape":"none","hat":"none"}
var shown := {"hair":true,"coat":true,"main":true,"off":true,"cape":true,"hat":true}
var body := 0
var view := 0
var gait := "idle"
var action := ""
var elapsed := 0.0
var phase := 0.0
var queued := false
var full_chain := false
var tick := 0
var load_us := 0
var equip_us := 0
var pose_us := 0
var last_tracks := []
var last_tick := -1
var last_skin := ""

func _ready():
	var start := Time.get_ticks_usec()
	add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.playing = false
	if not sprite.load("res://traveler.obone"):
		push_error("OpenBone load failed")
		return
	apply_pose()
	load_us = Time.get_ticks_usec() - start

func set_direction(dir: Vector2):
	if dir.is_zero_approx():
		return
	var index := posmod(roundi(atan2(dir.x,dir.y) / (PI/4)),8)
	if index != view:
		view = index
		apply_pose()

func set_body_type(value: int):
	if value in [0,1]:
		body = value
		apply_pose()

func item(slot: String) -> String:
	return parts[slot] if shown[slot] else "none"

func kind(id: String) -> String:
	for category in catalog:
		if id in catalog[category]:
			return category
	return "none"

func equip_part(slot_type: String, item_id: String) -> bool:
	var choices = {"hair":["natural","lilac"],"coat":COATS,"hat":HATS,"cape":["ruby"],
		"main":catalog.sword + catalog.wand,"off":catalog.shield + catalog.bow}
	if not choices.has(slot_type) or (item_id != "none" and item_id not in choices[slot_type]):
		return false
	var start := Time.get_ticks_usec()
	parts[slot_type] = item_id
	shown[slot_type] = true
	if slot_type in ["main","off"]:
		if kind(item_id) == "bow":
			parts.main = "none"
		elif slot_type == "main" and item_id != "none" and kind(parts.off) == "bow":
			parts.off = "none"
		if slot_type == "main" and kind(item_id) == "wand":
			parts.off = "none"
		if kind(item_id) == "shield" and kind(parts.main)!="sword":
			parts.main = "sword"
		if action != "" and not compatible():
			stop_action()
	apply_pose()
	equip_us = Time.get_ticks_usec() - start
	return true

func compatible() -> bool:
	if action == "brace":
		return kind(parts.off) == "shield"
	if action == "jump":
		return true
	if action == "draw":
		return kind(parts.off) == "bow"
	if action == "cast":
		return kind(parts.main) == "wand"
	return kind(parts.main) == "sword"

func unequip_part(slot_type: String):
	return equip_part(slot_type,"none")

func set_part_visible(slot_type: String, enabled: bool):
	if shown.has(slot_type):
		shown[slot_type] = enabled
		apply_pose()

func set_dye(slot_type: String, dye: String):
	return slot_type in ["coat","hair"] and equip_part(slot_type,dye)

func get_grip_transform(hand: String = "main") -> Transform2D:
	return sprite.get_bone_transform("angle_" + hand)

func stop_action():
	full_chain = false
	action = ""
	elapsed = 0
	queued = false

func play_sequence():
	if action != "": return
	play_action("attack")
	full_chain = action == "slash"

func play_action(action_name: String):
	if action_name in ["idle","walk","run"]:
		gait = action_name
	elif action_name == "attack":
		if action in CHAIN:
			queued = true
			return
		if action != "":
			return
		if kind(parts.off) == "bow":
			action = "draw"
		elif kind(parts.main) == "wand":
			action = "cast"
		elif kind(parts.main) == "sword":
			action = "slash"
	elif action_name == "brace" and (action != "" or kind(item("off")) != "shield"):
		return
	elif action_name == "jump" and action != "":
		return
	elif DURATIONS.has(action_name):
		action = action_name
		elapsed = 0
		queued = false
	apply_pose()

func advance(delta: float, sustain := false):
	# Hold the current breathing frame through the entire standing cut.
	if gait != "idle" or (action not in CHAIN and action != "brace"):
		phase = fposmod(phase+delta*(0.5 if gait=="idle" else 1.2 if gait=="run" else 1.0),0.8)
	if action != "":
		elapsed += delta
		if sustain and action in ["draw","brace"] and tick<=4:
			elapsed = minf(elapsed,DURATIONS[action]*0.5)
		while action != "" and elapsed + 0.000001 >= DURATIONS[action]:
			elapsed -= DURATIONS[action]
			if (queued or (full_chain and action!="finish")) and action in CHAIN:
				action = CHAIN[(CHAIN.find(action)+1)%3]
				queued = false
			else:
				stop_action()
	apply_pose()

func apply_pose():
	if not sprite.is_loaded():
		return
	var start := Time.get_ticks_usec()
	var d := mini(view,8-view)
	var shield := kind(parts.off) == "shield"
	var bow := kind(parts.off) == "bow"
	var coat := item("coat")
	var wide := coat=="robe"
	var skin := "forest" if coat in ["forest","robe_fit"] else "default"
	var step := int((phase+0.000001)*10)%8
	var arms := "aim" if bow else "hold" if shield else gait
	tick = 0 if arms in ["idle","aim","hold"] else step
	if action != "":
		arms = action
		tick = clampi(int(elapsed*COUNTS[action]/DURATIONS[action]+0.000001),0,COUNTS[action]-1)
	var movement := gait
	if action == "jump":
		movement = "jump"
		step = tick
		if bow:
			arms = "aim"
	elif action=="brace":
		arms = "hold"
	elif gait=="run" and shield and action=="":
		arms = "run"
		tick = step
	var arm_frame := 0 if arms in ["aim","hold"] else tick
	var main := item("main")
	var off := item("off")
	if view == 0:
		if main in ["sword","wand"]:
			main += south[arms][arm_frame]
		if off in ["bow","shield"]:
			off += "_front"
	elif view == 1 and off == "bow":
		off = "bow_se"
	var base := "base_%d_%d" % [body,d]
	if movement in ["run","jump"]:
		base += "_%s_%d" % [movement,step]
	var male_pose := body == 1 and (arms in CHAIN or view == 3 or (view in [2,6] and arms in ["idle","hold","draw","aim"]))
	var support := "unmask"
	if shield and action in CHAIN:
		support = ("block_m_" if body and view in [2,3,6] else "block_")+str(view)
	elif shield and arms=="run":
		support = ("carry_m_" if body and view in [2,3,6] else "carry_")+str(view)
	elif action=="brace" and tick in range(1,7):
		support = "brace_%d_%d"%[view,tick]
	if wide and support!="unmask":
		support = "robe_"+support.replace("_m_","_")
	var prefix := "robe_pose_" if wide else "pose_m_" if male_pose else "pose_"
	var tracks := [
		"view_0_3" if view==0 and action in CHAIN else "view_%d_%d" % [view,2 if bow else int(shield)],
		base,
		"hair_%d_%d_%d" % [body,int(item("hair")=="lilac"),d] if item("hair")!="none" else "no_hair",
		"coat_%d_%d_%d" % [body,4 if coat=="robe_fit" else COATS.find(coat),d] if coat!="none" else "no_coat",
		"cape_%d"%d if item("cape")=="ruby" else "no_cape",
		"main_"+main, "off_"+off,
		"step_%d_%s_%d" % [view,movement,step],
		prefix + "%s_%d_%d" % [arms,view,arm_frame],
		support,
		"hat_%d_%s_%d"%[body,item("hat"),d] if item("hat")!="none" else "no_hat",
		"mask_bow" if bow and not shown.off else "mask_wand" if not shown.main else "unmask"]
	if tracks == last_tracks and last_tick == tick and last_skin == skin:
		return
	if last_skin != skin:
		sprite.set_skin(skin)
		last_skin = skin
		last_tracks.clear()
	# The controller owns time. Re-seek only the moving track, keep wardrobe tracks independent.
	for i in tracks.size():
		if i >= last_tracks.size() or tracks[i]!=last_tracks[i]:
			if not sprite.play(tracks[i],false,i):
				push_error("Missing clip "+tracks[i])
	sprite.playing = false
	sprite.advance(1.0) # Finish native mixing on constant poses, never advance the game clock.
	last_tracks = tracks
	last_tick = tick
	pose_us = Time.get_ticks_usec()-start
