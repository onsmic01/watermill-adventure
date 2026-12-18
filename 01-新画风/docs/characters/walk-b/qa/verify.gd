extends SceneTree
var f
var lab
var h
var checks:=0
func _initialize():
	call_deferred("run")
func check(ok:bool,info:String):
	checks+=1
	if not ok:
		print("FAILED ",info)
		quit(1)
func key(k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	f._input(event)
func press(k,on):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=on
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func simulate(n:int):
	for step in n:f._process(.0333333)
func run():
	f=load("res://field.tscn").instantiate()
	root.add_child(f)
	f.set_process(false)
	lab=f.lab
	h=f.hero
	await process_frame
	for who in 2:
		if who:lab.swap()
		check(h.player.get_animation_list().size()==52,"count")
		for i in lab.moves.size():
			var m=lab.moves[i]
			lab.start(i)
			lab.angle=0.
			var total:=roundi(lab.length*30.)
			var collision=0
			var lowest=10.
			var step_max=0.
			var last=null
			var slide=0.
			var prevfeet=[]
			var frames=[]
			for k in range(total+1):
				lab.clock=minf(k/30.,lab.length)
				lab.draw_pose()
				var hips:Vector3=lab.armory.bone("Hips").origin
				check(hips.is_finite() and h.position.is_finite(),"hips "+m.id)
				var feet=[]
				for j in 4:
					var p:Vector3=h.rig.global_transform*h.rig.get_bone_global_pose(h.shoes[j]).origin
					p.y-=h.position.y+[.112,.041][j%2]*1.65*(.928 if who else 1.)
					feet.append(p)
					if prevfeet and maxf(p.y,prevfeet[j].y)<.023:slide=maxf(slide,p.distance_to(prevfeet[j]))
				prevfeet=feet
				if last!=null:step_max=maxf(step_max,absf(hips.y-last))
				last=hips.y
				var a=lab.armory
				if a.sword.is_visible_in_tree() or a.wand.is_visible_in_tree():
					var item=a.sword if a.sword.visible else a.wand
					var start=item.position
					var end=item.transform*(Vector3.UP*(1.06 if a.sword.visible else .73))
					lowest=minf(lowest,end.y)
					var hit=false
					for key in ["Chest","Head","Hips","Neck","Spine"]:
						var center=a.bone(key).origin
						if key=="Head":center.y+=.055
						var radius={"Chest":.139,"Head":.133,"Hips":.127,"Neck":.083,"Spine":.126}[key]
						var depth=radius-center.distance_to(Geometry3D.get_closest_point_to_segment(center,start,end))
						if depth>.01:
							hit=true
							frames.append(str(k)+key+str(roundi(depth*100)))
					if hit:collision+=1
			if collision or lowest<-.01 or step_max>.16 or slide>.1: print(who," ",m.id," contacts ",collision," low %.2f jump %.2f slip %.2f "%[lowest,step_max,slide],frames.slice(0,5))
		lab.choose(1)
		lab.step(1)
		lab.playing=false
		for k in 6:key(KEY_PERIOD)
		var clock=lab.clock
		key(KEY_TAB)
		check(is_equal_approx(clock,lab.clock),"tab")
		key(KEY_TAB)
		key(KEY_F2)
		check(not lab.visible,"exit")
		for held in [0, 400, 990, 1000, 1400]:
			press(KEY_SPACE,true)
			check(h.player.current_animation=="LightJump","immediate anticipation")
			if held>0:
				simulate(16)
				check(lab.clock<=lab.CHARGE_LOW and lab.quick>=0,"hold on ground")
			lab.space_since=Time.get_ticks_msec()-held
			press(KEY_SPACE,false)
			check(h.player.current_animation==("Jump" if held>=1000 else "LightJump"),"release "+str(held))
			simulate(8)
			press(KEY_SPACE,true)
			press(KEY_SPACE,false)
			check(lab.space_since<0,"no double jump")
			simulate(72)
			check(lab.quick==-1 and h.player.current_animation=="Idle","jump recovery")
		press(KEY_SPACE,true)
		simulate(10)
		key(KEY_TAB)
		key(KEY_TAB)
		key(KEY_M)
		press(KEY_SPACE,false)
		check(lab.quick==-1 and lab.space_since<0,"map cancels")
		key(KEY_M)
		for k in [KEY_J,KEY_K,KEY_L,KEY_U,KEY_I,KEY_O]:
			key(k)
			check(lab.quick>=0,'quick start')

			for i in 190:
				f._process(.033)
				if i==4 or i==20:key(KEY_TAB)
			check(lab.quick==-1 and h.player.current_animation=="Idle" and not lab.armory.visible,"finish")
		key(KEY_F2)
		check(lab.visible,"return")
		key(KEY_F2)
		press(KEY_K,true)
		simulate(25)
		check(h.player.current_animation=="Hold","sustain guard")
		key(KEY_J)
		simulate(5)
		check(h.player.current_animation=="Bash","bash")
		press(KEY_K,false)
		simulate(65)
		press(KEY_L,true)
		simulate(55)
		check(h.player.current_animation=="Aim","sustain bow")
		key(KEY_TAB)
		press(KEY_L,false)
		simulate(4)
		check(h.player.current_animation=="Loose","release bow")
		simulate(33)
		key(KEY_J)
		simulate(16)
		key(KEY_J)
		simulate(26)
		check(h.player.current_animation=="Sweep","chain sweep")
		key(KEY_J)
		simulate(36)
		check(h.player.current_animation=="Rush","chain rush")
		simulate(82)
		key(KEY_TAB)
		key(KEY_F2)
	print("COMPLETE ",checks)
	quit()
