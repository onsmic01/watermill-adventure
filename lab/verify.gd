extends RefCounted
var fails := 0
var frames := 0
var swaps := []
var costs := []
var jump := 0.0
var direction_tests := 0
var doll
var sprite

func check(ok: bool, message: String):
	if not ok:
		fails += 1
		if fails <= 10:
			print("FAIL ",message," ",doll.last_tracks)

func measure():
	frames += 1
	costs.append(doll.pose_us)
	var mirrored = doll.view in [1,2,3]
	var slots := []
	for entry in sprite.get_draw_items():
		slots.append(entry.slot)
		check(entry.type=="region","non-region")
	var bow = doll.parts.off=="bow"
	var wide = doll.item("coat")=="robe"
	if doll.action=="cast":
		check(doll.last_tracks[5]=="main_wand","wand model during cast")
	if doll.view==0 and doll.action in doll.CHAIN:
		check(doll.last_tracks[5]=="main_sword","south cut length")
		var behind = "slot_weapon_off" if doll.parts.off=="shield" else "slot_arm_back"
		check(slots.find("slot_weapon_main")>slots.find(behind),"south cut occlusion")
	if doll.view in [1,7]:
		var far = "off" if doll.view==1 else "main"
		var near = "main" if doll.view==1 else "off"
		var torso = slots.find("slot_torso")
		if bow:
			check(slots.find("slot_weapon_off")>slots.find("slot_outfit") and slots.find("slot_string")>slots.find("slot_weapon_off"),"bow plane")
		for hand in [far,near]:
			var whole = "slot_arm_front" if hand=="main" else "slot_arm_back"
			var pieces = [whole,"slot_palm_"+hand] if wide else ["slot_upper_"+hand,"slot_fore_"+hand,"slot_palm_"+hand] if bow else [whole]
			for piece in pieces:
				check(slots.has(piece) and (slots.find(piece)<torso)==(hand==far),"diagonal depth "+piece)
	check(slots.has("slot_string")==bow,"string")
	check(slots.has("slot_cape")==(doll.parts.cape=="ruby"),"cape")
	check(slots.has("slot_hat")==(doll.item("hat")!="none"),"headwear")
	check(slots.has("slot_weapon_main")==not bow,"main")
	check(slots.has("slot_weapon_off")==(doll.parts.off!="none"),"off")
	check(slots.has("slot_effect")==(doll.action=="cast" and doll.tick in [3,4,5,6]),"wand tip")
	check(sprite.get_skin()==("forest" if doll.parts.coat in ["forest","robe_fit"] else "default"),"skin")
	if doll.view in [3,4,5] and not bow:
		check(slots.find("slot_weapon_main")<slots.find("slot_hair_front"),"rear")
	if doll.parts.off=="shield":
		check(slots.find("slot_weapon_off")>slots.find("slot_arm_back"),"shield cover")
		check(slots.find("slot_weapon_main")<slots.find("slot_arm_front"),"hand over hilt")
		if doll.view in [2,6]:
			check((slots.find("slot_weapon_off")>slots.find("slot_outfit"))==(doll.view==6),"shield depth")
	if bow or (doll.action=="cast" and doll.tick==5):
		var aim = Vector2.DOWN.rotated(-doll.view*PI/4)
		var actual = doll.get_grip_transform("off" if bow else "main").x
		check(aim.is_equal_approx(actual),"aim after mirror")
		if bow and doll.action=="draw" and doll.tick<=4:
			var line = doll.get_grip_transform("off").origin-sprite.get_bone_transform("nock").origin
			check(line.dot(aim)>0 and absf(line.cross(aim))<.001,"nock")
	for name in ["body","head","leg_a","leg_b"]:
		var tr = sprite.get_bone_transform(name)
		check(tr.x.is_equal_approx(Vector2.LEFT if mirrored else Vector2.RIGHT) and tr.y.is_equal_approx(Vector2.DOWN),"fixed "+name)
		var jumping = doll.action=="jump"
		var running_leg = doll.gait=="run" and name.begins_with("leg")
		var bound = 16 if jumping else 4 if running_leg else 2
		check(tr.origin.is_equal_approx(tr.origin.round()) and absf(tr.origin.y)<=bound and absf(tr.origin.x)<=(3 if running_leg else 2),"offset")
		if jumping and name=="body":
			check(tr.origin.y==[2,-4,-9,-12,-11,-7,1,0][doll.tick],"jump arc")
		if name.begins_with("leg") and doll.gait=="idle" and not jumping:
			check(tr.origin==Vector2.ZERO,"foot drift")
	for hand in ["main","off"]:
		var whole = "slot_arm_front" if hand=="main" else "slot_arm_back"
		var hidden = hand=="main" and bow and doll.view==6
		check(slots.has(whole)==(not hidden and (wide or not bow)),"whole arm")
		for part in ["upper","fore","palm"]:
			var visible = (part=="palm" if wide else bow) and not hidden
			check(slots.has("slot_"+part+"_"+hand)==visible,"split arm")
		var a = sprite.get_bone_transform("shoulder_"+hand).origin
		var b = sprite.get_bone_transform("fore_"+hand).origin
		var c = sprite.get_bone_transform("palm_"+hand).origin
		var tr = doll.get_grip_transform(hand)
		check(c.is_equal_approx(tr.origin) and c.is_equal_approx(c.round()),"grip")
		check(absf(a.distance_to(b)-6)<=0.71 and absf(b.distance_to(c)-5.5)<=0.71,"length")
		check(is_equal_approx(absf(tr.determinant()),1.0),"scale")
		if doll.view==0 and doll.action=="" and doll.gait=="idle" and not bow and (hand=="main" or doll.parts.off!="shield"):
			check(absf(c.x-a.x)<=1 and c.y-a.y>=10,"rest")
		if hand=="main" and doll.view in [1,2,3,5,6,7] and not bow:
			var facing = 1 if mirrored else -1
			check((b-a).cross(c-b)*facing<0,"elbow")
			if doll.action!="" or doll.gait=="idle":
				check((c.x-b.x)*facing>0,"forearm")
			direction_tests+=1
		if hand=="main":
			check((a.x<0)==(doll.view in [0,1,6,7]),"hand")
			var reach = {"main_wand_front":10,"main_wand_oblique":16}.get(doll.last_tracks[5],21)
			check(sprite.get_bone_transform("tip").origin.distance_to(c+tr.x*reach)<.001,"tip")

# These bones cannot move between a standing rest pose and a cut.
func resting_bones():
	var sample := []
	for bone in ["body","head","leg_a","leg_b","shoulder_main","shoulder_off","fore_off","palm_off","angle_off"]:
		sample.append(sprite.get_bone_transform(bone))
	return sample

func check_standing_cuts(scene):
	var count := 0
	for template in 2:
		doll.set_body_type(template)
		for mode in [0,3]:
			scene.select_mode(mode)
			for direction in 8:
				scene.face(direction)
				for start in [0.39,0.79]:
					doll.phase = start
					doll.play_action("idle")
					var rest = resting_bones()
					scene.command("sequence")
					# R6 raises the rear-facing shield once, then holds it still.
					var active = rest.duplicate()
					if mode==3 and direction in [3,4,5]:
						active = rest.slice(0,6) + resting_bones().slice(6)
					for part in doll.CHAIN:
						for i in doll.COUNTS[part]:
							check(doll.action==part and doll.tick==i,"sequence pose")
							check(resting_bones()==active,"body or off-hand drift")
							count += 1
							doll.advance(doll.DURATIONS[part]/doll.COUNTS[part])
					check(resting_bones()==rest and doll.action=="","recovery drift")
	print("STANDING_CUT_TEST frames=",count)
	scene.select_mode(0)
	doll.set_body_type(0)

func check_gear(scene):
	var count := 0
	var key := InputEventKey.new()
	key.keycode = KEY_G
	key.pressed = true
	for template in 2:
		doll.set_body_type(template)
		for mode in [1,3]:
			scene.select_mode(mode)
			for v in 8:
				scene.face(v)
				doll.play_action("idle")
				var start = doll.get_grip_transform("off")
				scene._input(key)
				var move = "draw" if mode==1 else "brace"
				var dt = doll.DURATIONS[move]/8
				for k in 8:
					check(doll.action==move and doll.tick==k,"guard timeline")
					var hand = doll.get_grip_transform("off")
					if k==4:
						doll.advance(1.6,true)
						check(doll.tick==4 and doll.action==move,"sustain")
						check(hand.origin!=start.origin,"lift")
						for coat in doll.COATS:
							for hat in doll.HATS:
								doll.equip_part("coat",coat)
								doll.equip_part("hat",hat)
								check(doll.action==move and doll.tick==4 and doll.get_grip_transform("off")==hand,"gear interruption")
								count+=1
							measure()
					measure()
					doll.advance(dt)
				check(doll.action=="","release")
				if mode==3:
					check(doll.get_grip_transform("off")==start,"brace recovery")
					doll.play_action("run")
					var local = sprite.get_bone_transform("palm_off").origin-sprite.get_bone_transform("body").origin
					for k in 8:
						doll.advance(1.0/12)
						check(sprite.get_bone_transform("palm_off").origin-sprite.get_bone_transform("body").origin==local,"shield carry")
	doll.equip_part("hat","none")
	doll.equip_part("coat","linen")
	doll.play_action("idle")
	print("GEAR_TEST changes=",count)

func run(scene):
	doll = scene.doll
	sprite = doll.sprite
	check(sprite.is_loaded() and not sprite.playing,"load")
	check(FileAccess.file_exists("res://smoke.obonb"),"binary fixture")
	check(not doll.equip_part("main","missing"),"unknown item")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = scene.STAGE.get_center()
	scene._input(click)
	check(doll.action=="slash","left click")
	var key := InputEventKey.new()
	key.pressed = true
	for code in [KEY_SPACE,KEY_PERIOD,KEY_TAB,KEY_B]:
		key.keycode = code
		scene._input(key)
	check(scene.paused and scene.slow and scene.debug and doll.tick==1,"step controls")
	doll.stop_action()
	scene.command("pause")
	scene.command("slow")
	scene.command("debug")
	for code in [KEY_2,KEY_3,KEY_4,KEY_1]:
		key.keycode = code
		scene._input(key)
		check(scene.mode==code-KEY_1,"prototype key")
	for index in 4:
		scene.select_mode(index)
		key.keycode = KEY_F
		scene._input(key)
		for part in [["slash","return","finish"],["draw"],["cast"],["slash","return","finish"]][index]:
			check(doll.action==part,"full sequence")
			doll.advance(doll.DURATIONS[part])
		check(doll.action=="" and not doll.full_chain,"sequence completion")
	scene.select_mode(0)
	check(sprite.get_texture_sampling_filter("prop_sword_right")==1,"nearest")
	scene.face(0)
	check(doll.last_tracks[5]=="main_sword_oblique","idle silhouette")
	scene.attack()
	check(doll.last_tracks[5]=="main_sword","start silhouette")
	doll.advance(.18)
	check(doll.last_tracks[5]=="main_sword","mid-swing silhouette")
	scene.face(1)
	check(doll.last_tracks[5]=="main_sword","turn reset")
	doll.stop_action()
	scene.face(2)
	scene.attack()
	doll.advance(.14)
	var grip = doll.get_grip_transform()
	doll.set_dye("hair","lilac")
	doll.set_dye("coat","forest")
	check(doll.tick==1 and doll.action=="slash" and doll.get_grip_transform().is_equal_approx(grip),"interrupted")
	scene.attack()
	doll.advance(.21)
	check(doll.action=="return","chain")
	scene.attack()
	doll.advance(.35)
	check(doll.action=="finish","finish")
	doll.advance(.5)
	check(doll.action=="","recover")
	scene.select_mode(2)
	scene.face(0)
	check(doll.last_tracks[5]=="main_wand_oblique","wand at rest")
	scene.attack()
	doll.advance(.52)
	for v in [1,0,7,0]:
		scene.face(v)
		check(doll.tick==5 and doll.last_tracks[5]=="main_wand","turn while casting")
	doll.set_part_visible("main",false)
	check(doll.last_tracks[5]=="main_none" and doll.last_tracks.back()=="mask_wand","hidden wand")
	doll.set_part_visible("main",true)
	check(doll.last_tracks[5]=="main_wand","restored wand")
	doll.advance(.28)
	check(doll.action=="" and doll.last_tracks[5]=="main_wand_oblique","wand recovery")
	check_standing_cuts(scene)
	check_gear(scene)
	for m in 2:
		doll.set_body_type(m)
		for hair in ["natural","lilac"]:
			doll.equip_part("hair",hair)
			for coat in doll.COATS:
				doll.equip_part("coat",coat)
				swaps.append(doll.equip_us)
				for cape in ["none","ruby"]:
					doll.equip_part("cape",cape)
					for mode in 4:
						scene.select_mode(mode)
						for v in 8:
							scene.face(v)
							check(doll.view==v,"direction")
							for gait in ["idle","walk","run"]:
								doll.stop_action()
								doll.play_action(gait)
								for k in 8:
									doll.advance(.1 if gait=="walk" else .2 if gait=="idle" else 1.0/12)
									measure()
								for attack in [["slash","return","finish"],["draw"],["cast"],["slash","return","finish"]][mode]:
									doll.play_action(attack)
									var prev = doll.get_grip_transform().origin
									for k in doll.COUNTS[attack]:
										check(doll.tick==k,"skipped exposure")
										measure()
										var pt = doll.get_grip_transform().origin
										jump = maxf(jump,prev.distance_to(pt))
										prev = pt
										doll.advance(doll.DURATIONS[attack]/doll.COUNTS[attack])
									check(doll.action=="","duration")
							doll.play_action("jump")
							for k in 8:
								doll.play_action("idle" if k>4 else "run")
								doll.play_action("jump")
								check(doll.tick==k and doll.action=="jump","jump interrupted")
								measure()
								doll.advance(doll.DURATIONS.jump/8)
							check(doll.action=="" and doll.gait=="idle","landing")
							for hand in ["main","off"]:
								doll.set_part_visible(hand,false)
								for entry in sprite.get_draw_items():
									check(entry.slot!="slot_weapon_"+hand and (hand!="off" or entry.slot!="slot_string"),"hidden")
								doll.set_part_visible(hand,true)
	check(jump<=14 and direction_tests>0,"jump or missing coverage")
	costs.sort()
	swaps.sort()
	print("DIRECTION_TEST samples=",direction_tests)
	print("LAB_TEST ",fails==0," errors=",fails," outfits=",256*doll.COATS.size()," frames=",frames," max_step=",jump,
		" load_us=",doll.load_us," coat_us_med=",swaps[swaps.size()/2]," pose_us_med=",costs[costs.size()/2]," p95=",costs[int(costs.size()*.95)])
	scene.get_tree().quit(int(fails>0))
