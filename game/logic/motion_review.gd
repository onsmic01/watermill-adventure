extends RefCounted
# Uses the same input, timing, collision and rendering path as the playable scene.
var scene:Node
var ok:=true
var seen:Dictionary={}
var poses:Dictionary={}

func _init(root:Node):
	scene=root

func expect(test:bool,label:String):
	if not test:
		print("FAIL ",label," at ",scene.time," ",scene.sprite.state," ",scene.hero.position)
		ok=false

func frames(n:int):
	for i in n:
		scene._process(1./60.)
		var key:String=scene.sprite.state
		if key=="": key="move" if scene.walk else "idle"
		seen[key]=true
		if not poses.has(key): poses[key]={}
		if i%3==0: poses[key][hash(scene.sprite.art.img.get_data())]=true

func check()->bool:
	scene.restart()
	scene.set_process(false)
	var s=scene.sprite
	frames(1310)
	for k in ["listen","brush","yawn","idle"]:
		expect(seen.has(k) and poses[k].size()>=4,"idle variety "+k)
	expect(scene.hero.position==scene.START,"idle fixed feet")
	scene.tap(KEY_X)
	frames(70)
	expect(s.state=="sit","sit held")
	var clock:float=s.clock
	scene.tap(KEY_ESCAPE)
	frames(40)
	expect(clock==s.clock,"pause animation")
	scene.tap(KEY_ESCAPE)
	scene.send_key(KEY_D)
	frames(15)
	expect(s.state=="" and scene.walk,"break sit")
	scene.send_key(KEY_SHIFT)
	frames(10)
	expect(s.run>.98,"run")
	await scene.capture("running")
	scene.send_key(KEY_SHIFT,false)
	scene.send_key(KEY_D,false)
	frames(12)
	expect(is_zero_approx(scene.stride),"settle")
	scene.tap(KEY_F)
	frames(33)
	expect(s.state=="wave","wave")
	scene.tap(KEY_SPACE)
	var from:Vector2=scene.hero.position
	frames(16)
	expect(absf(from.distance_to(scene.hero.position)-112)<.02,"dash distance")
	expect(scene.flourishes.ghosts.size()>0,"afterimage")
	scene.tap(KEY_SPACE)
	expect(s.state!="dash","dash cooldown")
	frames(25)
	for k in ["slash","return","finish"]:
		scene.click(Vector2(828,369))
		frames(8)
		await scene.capture("motion-"+k)
		frames(13 if k!="finish" else 23)
		expect(seen.has(k),"input "+k)
	scene.tap(KEY_Q)
	frames(23)
	expect(s.state=="cast" and scene.flourishes.bolts.size()==1,"cast launches")
	await scene.capture("casting")
	frames(71)
	expect(scene.flourishes.bolts.is_empty(),"projectile lifetime")
	scene.restart()
	scene.face(Vector2.UP)
	scene.tap(KEY_SPACE)
	frames(18)
	expect(scene.ground.allows(scene.hero.position) and scene.hero.position.y>477.,"dash stops at river")
	scene.hero.position=scene.PAGES[0]
	scene.tap(KEY_G)
	frames(20)
	expect(s.state=="pickup" and scene.taken[0],"pickup")
	scene.taken.fill(true)
	scene.hero.position=scene.MILL
	scene.tap(KEY_G)
	frames(25)
	expect(s.state=="cheer" and scene.delivered,"celebrate")
	for act in ["wave","slash","return","finish","dash","cast","cheer","pickup","move"]:
		expect(poses.has(act) and poses[act].size()>=3,"poses "+act)
	var counts:Dictionary={}
	for k in poses: counts[k]=poses[k].size()
	print("MOTION_POSES ",counts)
	print("MOTION_TEST ",ok)
	scene.restart()
	return ok

func record():
	scene.set_process(false)
	scene.restart()
	scene.hero.position=Vector2(452,533)
	scene.cam.position=scene.hero.position-Vector2(0,32)
	scene.cam.zoom=Vector2.ONE*1.65
	scene.zoom_level=1.65
	scene.cam.force_update_scroll()
	scene.get_node("Overlay").hide()
	var file:=FileAccess.open("user://motion.bin",FileAccess.WRITE)
	var dt:=.05
	var combat:bool="--battle-film" in OS.get_cmdline_user_args()
	var turning:bool="--turn-film" in OS.get_cmdline_user_args()
	var count:=180 if turning else 224 if combat else 318
	for j in count:
		if turning:
			if j==0: focus_on(scene.START)
			var side:int=[0,-1,1][floori(j/60.)]
			var state:=j%60
			if state==0:
				scene.face(Vector2(side,-1))
			if state in [12,24,36]:
				scene.click(Vector2(640+side*134,226))
			dt=.025 if state>=10 and state<59 else .05
		elif combat:
			battle_demo(j)
		elif "--spring-film" in OS.get_cmdline_user_args():
			match j:
				7: scene.tap(KEY_X)
				122: scene.tap(KEY_X)
				136: scene.tap(KEY_T)
				140: scene.tap(KEY_Z)
				258: scene.send_key(KEY_D)
				305: scene.send_key(KEY_D,false)
		else:
			act_demo(j)
		scene._process(dt)
		await scene.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var frame:Image=scene.get_viewport().get_texture().get_image()
		var half:=Vector2i(192,132)
		var clip:=frame.get_region(Rect2i(frame.get_size()/2-half,half*2))
		var png:=clip.save_png_to_buffer()
		file.store_32(png.size())
		file.store_buffer(png)
	file.close()
	print("MOTION_CAPTURE ",count)

func act_demo(j:int):
	match j:
		7: scene.tap(KEY_F)
		36: scene.send_key(KEY_D)
		68: scene.send_key(KEY_SHIFT)
		86:
			scene.send_key(KEY_D,false)
			scene.send_key(KEY_SHIFT,false)
			scene.face(Vector2(1,.8))
		98,104,112: scene.click(Vector2(791,410))
		129: scene.tap(KEY_Q)
		151: scene.tap(KEY_SPACE)
		165: scene.face(Vector2(1,1))
		261: scene.tap(KEY_X)
		301: scene.tap(KEY_X)

func spring()->bool:
	scene.restart()
	scene.set_process(false)
	scene.hero.position=Vector2(473,570)
	scene.cam.position=scene.hero.position-Vector2(0,34)
	scene.zoom_level=1.65
	scene.cam.zoom=Vector2.ONE*1.65
	scene.face(Vector2(1,1))
	scene.tap(KEY_X)
	frames(200)
	expect(scene.bird.perched and scene.bird.visible,"finch arrived")
	expect(scene.bird.position.distance_to(scene.hero.position+scene.sprite.art.palm*2.5)<1.,"finch follows hand")
	await scene.capture("perch")
	scene.send_key(KEY_D)
	frames(8)
	scene.send_key(KEY_D,false)
	expect(scene.bird.mode=="leave","bird leaves on move")
	scene.tap(KEY_T)
	frames(275)
	expect(scene.weather.wet() and scene.weather.rain>.9,"full rain")
	expect(scene.sprite.state=="rain","arm covers eyes")
	await scene.capture("rain")
	frames(445)
	expect(seen.has("catch"),"catch a drop")
	scene.send_key(KEY_D)
	frames(25)
	scene.send_key(KEY_D,false)
	expect(scene.weather.splashes.size()>0,"rain splashes")
	await scene.capture("splash")
	scene.hero.position=Vector2(559,201)
	frames(40)
	expect(scene.weather.lee>.9 and not scene.weather.wet(),"tree cover")
	await scene.capture("shelter")
	scene.change_room(true)
	frames(60)
	expect(scene.weather.indoors and not scene.bird.visible,"indoor cover")
	scene.change_room(false)
	scene.tap(KEY_T)
	frames(150)
	expect(scene.weather.rain==0 and scene.weather.mode==2,"forced sun")
	scene.tap(KEY_T)
	scene.time=97.
	frames(170)
	expect(scene.weather.rain>.98 and scene.weather.mode==0,"spring cycle starts")
	scene.time=163.
	frames(180)
	expect(scene.weather.rain<.01,"spring cycle ends")
	for key in scene.sounds.bank:
		var clip:AudioStreamWAV=scene.sounds.bank[key]
		var data:=clip.data
		var peak:=0
		for j in range(0,data.size(),10):
			peak=maxi(peak,absi(data.decode_s16(j)))
		expect(peak>100 and peak<32500,"sound peak "+key)
	scene.tap(KEY_M)
	expect(scene.sounds.muted and scene.sounds.layers.brook.volume_db<=-79,"mute all layers")
	scene.tap(KEY_M)
	scene.restart()
	scene.tap(KEY_Z)
	frames(2)
	expect(scene.sprite.stowed and scene.sprite.art.sheathed,"sheath")
	scene.send_key(KEY_D)
	scene.send_key(KEY_SHIFT)
	frames(181)
	scene.send_key(KEY_D,false)
	scene.send_key(KEY_SHIFT,false)
	frames(38)
	expect(scene.sprite.state=="breathe","catch breath after sprint")
	await scene.capture("breathe")
	scene.tap(KEY_Z)
	frames(2)
	expect(not scene.sprite.art.sheathed,"draw")
	scene.restart()
	print("SPRING_TEST ",ok)
	return ok

func focus_on(point:Vector2):
	scene.hero.position=point
	scene.cam.position=point-Vector2(0,34)
	scene.zoom_level=1.45
	scene.cam.zoom=Vector2.ONE*1.45
	scene.cam.force_update_scroll()

func battle_test()->bool:
	scene.set_process(false)
	scene.restart()
	var b=scene.battle
	expect(b.foes.size()==b.SPAWNS.size(),"all spawns available")
	for foe in b.foes:
		expect(scene.ground.allows(foe.position),"legal spawn")
		expect(b.safe(foe.position)==(foe.kind==3),"safe zone")
	var dummy=b.foes[0]
	focus_on(dummy.position+Vector2.RIGHT*72)
	frames(1)
	scene.click(scene.get_global_transform_with_canvas()*(dummy.position-Vector2(0,36)))
	frames(12)
	expect(b.landed==1 and dummy.hp==dummy.max_hp,"dummy harmless")
	await scene.capture("dummy")
	scene.restart()
	var sprout=b.foes[1]
	focus_on(sprout.position+Vector2(69,0))
	frames(1)
	expect(scene.ground.allows(scene.hero.position),"test grass")
	scene.pointer=scene.get_global_transform_with_canvas()*(sprout.position-Vector2(0,34))
	scene.has_pointer=true
	scene.tap(KEY_Q)
	frames(33)
	expect(sprout.freeze>0. and b.landed==1 and sprout.hp==27,"ice contact")
	await scene.capture("freeze")
	frames(13)
	scene.click(scene.get_global_transform_with_canvas()*(sprout.position-Vector2(0,29)))
	frames(11)
	expect(b.last_damage==34 and b.killed==1 and b.coins==4,"shatter and reward")
	await scene.capture("shatter")
	frames(50)
	expect(not sprout.visible and sprout.respawn>1,"death hides foe")
	sprout.respawn=.01
	frames(2)
	expect(not sprout.visible,"delay spawn near player")
	focus_on(scene.START)
	frames(200)
	expect(sprout.visible and sprout.hp==sprout.max_hp,"respawn after leaving")
	scene.restart()
	focus_on(sprout.home+Vector2.RIGHT*87)
	for i in 180:
		frames(1)
		if sprout.mode=="wind": break
	expect(sprout.mode=="wind","sprout warning")
	frames(23)
	await scene.capture("warning")
	frames(18)
	expect(sprout.mode=="jump" and sprout.jump>10,"sprout jumps")
	await scene.capture("jump")
	frames(16)
	expect(b.health==87,"sprout impact")
	scene.tap(KEY_ESCAPE)
	var hp:int=b.health
	var elapsed:float=sprout.age
	frames(40)
	expect(hp==b.health and sprout.age==elapsed,"pause foes")
	scene.tap(KEY_ESCAPE)
	scene.restart()
	var ember=b.foes[3]
	focus_on(ember.home+Vector2.RIGHT*124.)
	for i in 240:
		frames(1)
		if not b.embers.is_empty(): break
	expect(not b.embers.is_empty(),"ember thrown")
	frames(12)
	await scene.capture("ember")
	frames(25)
	expect(b.health<100,"ember contact")
	scene.restart()
	var crystal=b.foes[5]
	focus_on(crystal.home+Vector2.RIGHT*81)
	for i in 235:
		frames(1)
		if crystal.mode=="wind": break
	expect(crystal.mode=="wind","crystal warning")
	frames(33)
	await scene.capture("crystal")
	frames(20)
	scene.face(Vector2.LEFT)
	scene.tap(KEY_SPACE)
	frames(11)
	expect(b.health==100 and b.guard>0.,"dodge through blast")
	frames(35)
	scene.taken[1]=true
	b.coins=11
	var fallen:Vector2=scene.hero.position
	b.hurt(120,crystal.position)
	frames(36)
	expect(b.down>0. and b.health==0,"down")
	await scene.capture("fall")
	frames(81)
	expect(scene.hero.position==fallen and b.health==100 and b.coins==11 and scene.taken[1],"revive keeps progress")
	b.mana=6
	scene.tap(KEY_Q)
	expect(scene.sprite.state!="cast","low mana")
	b.health=56
	scene.tap(KEY_X)
	frames(90)
	expect(b.health>=68 and b.mana>=27,"rest restores stats")
	scene.restart()
	focus_on(dummy.position+Vector2.RIGHT*83.)
	scene.click(Vector2(1086,671))
	frames(36)
	expect(dummy.freeze>0 and b.mana<60,"click ice button")
	frames(10)
	scene.click(Vector2(1200,672))
	expect(scene.sprite.state=="dash","click dodge button")
	scene.restart()
	print("BATTLE_TEST ",ok)
	return ok


func battle_demo(j:int):
	var primary=scene.battle.foes[1]
	var ember=scene.battle.foes[3]
	var frost=scene.battle.foes[5]
	match j:
		0:
			focus_on(primary.home+Vector2.RIGHT*66)
			scene.face(Vector2.LEFT)
		13,131,179:
			var target=primary if j==13 else ember if j==131 else frost
			scene.pointer=scene.get_global_transform_with_canvas()*(target.position-Vector2(0,26))
			scene.has_pointer=true
			scene.tap(KEY_Q)
		34: scene.click(scene.get_global_transform_with_canvas()*(primary.position-Vector2(0,24)))
		61:
			focus_on(ember.home+Vector2.RIGHT*89.)
			scene.face(Vector2.LEFT)
		108:
			scene.face(Vector2.DOWN)
			scene.tap(KEY_SPACE)
		118: scene.send_key(KEY_W)
		128: scene.send_key(KEY_W,false)
		147,154: scene.click(scene.get_global_transform_with_canvas()*(ember.position-Vector2(0,29)))
		169:
			focus_on(frost.home+Vector2.RIGHT*71.)
			scene.face(Vector2.LEFT)
		197,204,211: scene.click(scene.get_global_transform_with_canvas()*(frost.position-Vector2(0,29)))

func relics()->bool:
	scene.restart()
	scene.set_process(false)
	var bag=scene.bag
	var b=scene.battle
	scene.click(Vector2(885,47))
	expect(bag.visible and not bag.shop,"open wardrobe button")
	scene.click(Vector2(990,280))
	expect(bag.owned==0 and b.coins==0,"outside store")
	scene.tap(KEY_B)
	expect(not bag.visible,"close bag")
	scene.taken.fill(true)
	focus_on(scene.MILL)
	scene.tap(KEY_G)
	frames(72)
	expect(bag.has(0) and b.coins==12,"badge reward")
	b.mana=30.
	scene.tap(KEY_SPACE)
	expect(b.mana==38.,"wind restores mana")
	frames(22)
	focus_on(scene.DOORS[5])
	scene.tap(KEY_G)
	expect(bag.visible and bag.shop,"merchant")
	scene.click(Vector2(995,277))
	expect(b.coins==2 and bag.has(1),"purchase and wear")
	scene.click(Vector2(994,379))
	expect(b.coins==2 and not bag.has(2),"price check")
	scene.click(Vector2(1102,281))
	expect(bag.has(1) and scene.sprite.art.finery==1,"hidden effect retained")
	scene.click(Vector2(1102,281))
	scene.click(Vector2(445,559))
	scene.click(Vector2(326,476))
	expect(bag.hair==2 and bag.cloth==4,"hair and special fabric")
	scene.click(Vector2(445,474))
	var stopped:float=scene.time
	frames(80)
	expect(scene.time==stopped,"menu pauses game")
	await scene.capture("market")
	scene.click(Vector2(1075,622))
	expect(not bag.visible,"close button")
	var dummy=b.foes[0]
	focus_on(dummy.position+Vector2.RIGHT*64.)
	frames(2)
	for j in 3:
		scene.click(scene.get_global_transform_with_canvas()*(dummy.position-Vector2(0,33)))
		frames(21 if j<2 else 23)
	await scene.capture("echo")
	frames(26)
	expect(b.echoes_hit==1,"afterimage hits")
	focus_on(scene.DOORS[5])
	b.coins=29
	scene.tap(KEY_B)
	scene.click(Vector2(991,378))
	expect(bag.count()==2 and not bag.has(2) and bag.owned==7,"slot limit")
	scene.click(Vector2(991,180))
	scene.click(Vector2(991,378))
	scene.click(Vector2(991,480))
	scene.click(Vector2(206,477))
	scene.click(Vector2(1099,375))
	expect(bag.has(2) and bag.has(1) and b.coins==9 and bag.owned==15,"swap gear")
	await scene.capture("wardrobe")
	scene.tap(KEY_ESCAPE)
	var sprout=b.foes[1]
	focus_on(sprout.position+Vector2.RIGHT*96)
	b.message_time=0.
	b.hurt(10,sprout.position)
	expect(b.stars.size()==3,"hidden pin creates three stars")
	frames(9)
	await scene.capture("stars")
	frames(55)
	expect(b.stars_hit==3 and sprout.hp==15,"star homing")
	scene.tap(KEY_B)
	scene.click(Vector2(991,380))
	scene.click(Vector2(991,478))
	scene.tap(KEY_B)
	frames(2)
	expect(bag.has(3) and scene.sprite.art.finery==10,"crown and scarf")
	await scene.capture("crown")
	var neighbor=b.foes[2]
	neighbor.position=sprout.position+Vector2.LEFT*37
	sprout.freeze=1.
	b.damage(sprout,16,false,Vector2.LEFT)
	expect(b.chain_hit==1 and neighbor.freeze>1. and neighbor.hp==36,"ice chain")
	scene.restart()
	expect(bag.owned==0 and bag.equipped==0 and bag.cloth==0,"reset equipment")
	print("RELICS_TEST ",ok)
	return ok

func saves()->bool:
	scene.restart()
	scene.set_process(false)
	var logbook=scene.journal
	expect(logbook.folder.begins_with("user://qa-trips/"),"use test save only")
	scene.tap(KEY_F9)
	expect(logbook.confirm_until==0,"no record")
	scene.hero.position=scene.PAGES[0]
	scene.tap(KEY_G)
	frames(50)
	scene.tap(KEY_F5)
	var first:String=logbook.last_path
	expect(first!="" and FileAccess.file_exists(first),"first save")
	scene.taken.fill(true)
	scene.hero.position=scene.MILL
	scene.tap(KEY_G)
	frames(65)
	scene.tap(KEY_G)
	scene.finish_passage()
	frames(9)
	scene.bag.owned=15
	scene.bag.equipped=10
	scene.bag.concealed=2
	scene.bag.model=1
	scene.bag.hair=1
	scene.bag.cloth=3
	scene.bag.apply()
	scene.battle.coins=23
	scene.battle.health=91
	scene.battle.foes[2].hp=0
	scene.battle.foes[2].respawn=7.3
	scene.tap(KEY_ESCAPE)
	scene.click(Vector2(500,591))
	var second:String=logbook.last_path
	expect(second!=first and FileAccess.file_exists(first) and FileAccess.file_exists(second),"two saves kept")
	await scene.capture("save")
	scene.restart()
	scene.tap(KEY_F9)
	expect(not scene.inside and not scene.delivered and logbook.confirm_until>0,"confirm before load")
	scene.tap(KEY_F9)
	expect(scene.inside and scene.delivered and scene.taken.count(true)==3,"indoor reload")
	expect(scene.bag.owned==15 and scene.bag.equipped==10 and scene.bag.concealed==2 and scene.bag.cloth==3 and scene.bag.hair==1 and scene.bag.model==1,"gear reload")
	expect(scene.battle.coins==23 and scene.battle.health==91 and scene.battle.foes[2].respawn>7.,"world reload")
	frames(2)
	await scene.capture("restored")
	var raw=logbook.read_latest(scene)
	raw.hair=999
	expect(not logbook.valid(scene,raw),"invalid palette")
	scene.restart()
	scene.hero.position=Vector2(699,510)
	scene.tap(KEY_F5)
	scene.restart()
	scene.tap(KEY_ESCAPE)
	scene.click(Vector2(766,592))
	scene.click(Vector2(766,592))
	expect(not scene.paused and not scene.inside and scene.hero.position==Vector2(699,510),"mouse reload")
	var newest:String=logbook.last_path
	var broken=FileAccess.open(logbook.folder+"/trip-999999999999999.json",FileAccess.WRITE)
	if broken:
		broken.store_string("{")
		broken.close()
		var recovered=logbook.read_latest(scene)
		expect(not recovered.is_empty() and logbook.last_path==newest and recovered.x==699,"skip incomplete record")
	else:
		expect(false,"cannot prepare partial save test")
	scene.restart()
	scene.tap(KEY_N)
	expect(not scene.route.is_empty(),"mine route from bridge")
	for j in 1600:
		if scene.route.is_empty(): break
		scene.advance_trip(3.2)
	scene.finish_passage()
	expect(scene.mine.active,"N arrives at mine")
	if scene.mine.active:
		scene.mine.clear_wave()
		scene.mine.stage=2
		scene.mine.claim()
		logbook.save(scene)
		scene.restart()
		logbook.load_latest(scene)
		logbook.load_latest(scene)
		expect(scene.mine.stage==3 and scene.mine.worn and scene.sprite.art.boots and not scene.inside and scene.hero.position==scene.DOORS[3],"mine checkpoint boots reload")
		expect(scene.relics.clears==1 and scene.relics.slots.size()==1,"first chest")
		var legacy=logbook.collect(scene)
		legacy.erase("relics")
		legacy.erase("talents")
		expect(logbook.valid(scene,legacy),"0.6 save accepted")
		scene.mine.enter()
		expect(scene.mine.stage==0 and scene.mine.worn,"mine replay")
		for f in scene.battle.foes: scene.battle.damage(f,999,false,Vector2.ZERO)
		scene.mine.tick(.02)
		var b=scene.battle
		var boss=b.foes[0]
		expect(boss.sovereign and boss.max_hp>scene.mine.stats.hp,"boss scales")
		scene.hero.position=boss.position+Vector2(0,86)
		var r=scene.relics
		r.chest()
		r.chest()
		expect(r.rank.slice(3)==[1,1,1],"unique chest pool")
		for k in 3:
			r.dry=int(r.cfg.pity)-1
			expect(r.field_drop(k)!="","field pity")
		r.slots=[0,3]
		b.health=60
		scene.sprite.spell_cd=1.
		scene.mine.cool=3.
		boss.freeze=1.
		b.damage(boss,1,false,Vector2.ZERO)
		expect(b.health>60 and scene.mine.cool<3. and scene.sprite.spell_cd<1.,"shatter heal and cooldown")
		r.slots=[2,4]
		b.guard=0.
		var hp:int=boss.hp
		b.hurt(3,boss.position)
		expect(boss.hp<hp,"fire retaliation")
		scene.sprite.play("dash",1)
		scene.mine.tick(.01)
		expect(not b.memories.is_empty(),"dash echo")
		b.update_relics(.31)
		expect(b.echoes_hit>0,"dash echo hits")
		b.words.clear()
		b.rings.clear()
		b.memories.clear()
		scene.sprite.reset()
		scene.hero.position=boss.position+Vector2(70,148)
		r.slots=[1,5]
		r.dust=5
		r.selected=1
		b.coins=84
		scene.tap(KEY_I)
		expect(scene.bag.collection and scene.bag.visible,"I opens collection")
		scene.click(Vector2(940,531))
		expect(r.rank[1]==2 and r.dust==3 and b.coins==72,"upgrade")
		scene.click(Vector2(940,531))
		expect(r.rank[1]==2 and r.dust==3 and b.coins==72,"no partial spend")
		scene.click(Vector2(632,430))
		expect(r.selected==5,"select item")
		scene.click(Vector2(913,474))
		expect(not r.slots.has(5),"unequip")
		scene.click(Vector2(913,474))
		expect(r.slots.has(5),"equip")
		await scene.capture("collection")
		scene.tap(KEY_B)
		boss.freeze=1.
		b.damage(boss,1,false,Vector2.ZERO)
		expect(b.stars.size()==2,"two sparks")
		b.update_relics(.15)
		b.queue_redraw()
		scene.animate(false)
		await scene.capture("duo")
		for i in 28: b.update_relics(.03)
		expect(boss.freeze>0. and b.stars_hit>=2,"star freeze")
		var invalid=r.pack()
		invalid.slots=[1,1]
		expect(not r.valid(invalid),"duplicate invalid")
		logbook.save(scene)
		scene.restart()
		logbook.load_latest(scene)
		logbook.load_latest(scene)
		expect(scene.relics.slots==[1,5] and scene.relics.rank[1]==2 and scene.relics.dust==3 and scene.mine.worn and scene.mine.stage==1,"replay checkpoint")
		var guild=scene.relics
		scene.tap(KEY_J)
		expect(scene.bag.guild_open and scene.bag.visible,"J opens guild")
		var wallet:int=scene.battle.coins
		scene.click(Vector2(1000,495))
		scene.click(Vector2(1000,495))
		expect(guild.total()==2 and guild.grade()==1 and scene.battle.coins==wallet+40,"guild rank and payment")
		await scene.capture("vault")
		scene.click(Vector2(1000,495))
		scene.click(Vector2(1000,495))
		expect(guild.total()==3 and guild.jobs[2]==0,"no double collection")
		scene.tap(KEY_ESCAPE)
		expect(not scene.bag.guild_open and scene.bag.visible,"return to bag")
		scene.tap(KEY_B)
		scene.mine.enter()
		var m=scene.mine
		var at:Vector2=m.CENTER
		scene.hero.position=at+Vector2(125,82)
		m.tick(1.94)
		expect(m.pattern==2 and not m.threatened(m.target) and m.threatened(m.target+Vector2(103,0)) and not m.threatened(m.target+Vector2(260,0)),"annulus")
		scene.animate(false)
		await scene.capture("loop")
		m.tick(.8)
		m.tick(2.25)
		m.tick(.9)
		m.tick(2.25)
		expect(m.pattern==1 and m.threatened(m.target+Vector2(300,0)) and not m.threatened(m.target+Vector2(65,65)),"cross")
		await scene.capture("cross")
		logbook.save(scene)
		scene.restart()
		logbook.load_latest(scene)
		logbook.load_latest(scene)
		expect(scene.relics.total()==3 and scene.relics.jobs[2]==0,"guild reload")
		var t=scene.talents
		expect(t.learned.size()==1 and t.learned[0] in [0,1,2],"innate")
		scene.battle.killed=4
		scene.tap(KEY_K)
		expect(scene.bag.talent_open,"open talents")
		await scene.capture("talent")
		var pick:int=t.deck[1]
		scene.click(Vector2(640,488))
		expect(t.learned.size()==2 and t.learned[1]==pick,"choose middle")
		scene.click(Vector2(640,488))
		expect(t.learned.size()==2,"no unpaid pick")
		scene.tap(KEY_B)
		logbook.save(scene)
		var snapshot=t.pack()
		scene.restart()
		logbook.load_latest(scene)
		logbook.load_latest(scene)
		expect(snapshot==scene.talents.pack(),"talent reload")
		t=scene.talents
		t.learned=[0]
		t.deck=[6,1,2,3,4,5,7,8,9]
		for j in 7: t.take(0,50)
		expect(t.learned.size()==6 and t.valid(t.pack()),"bonus talent slot")
		t.learned=[0,3,4,5,8]
		t.deck=[1,2,6,7,9]
		t.take(2,50)
		expect(t.learned.size()==5,"standard cap")
		scene.battle.health=39
		expect(scene.ice_cost()<scene.Rules.ice.cost,"low health cast")
		scene.sprite.cast_ready=true
		scene.flourishes.update(scene,.001)
		expect(scene.flourishes.bolts.size()==3,"fan cast")
		print("TALENT_TEST ",ok)
		for innate in 3: await clear_mine(innate)
		await check_beacons()
		print("GUILD_TEST ",ok)
		print("COLLECTION_TEST ",ok)
	print("SAVE_TEST ",ok)
	scene.restart()
	return ok

func views()->bool:
	scene.set_process(false)
	scene.restart()
	scene.tap(KEY_B)
	var bag=scene.bag
	const EquippedArt = preload("res://logic/equipped_art.gd")
	expect(scene.sprite.art is EquippedArt and bag.art is EquippedArt,"weapon integration")
	scene.click(Vector2(914,620))
	expect(bag.visible and bag.show_views and bag.view_mode==0,"three views by mouse")
	await scene.capture("views")
	var reference:Image=preload("res://assets/people/turnaround.png").get_image()
	var sprite=bag.art
	for model in 2:
		sprite.model=model
		for d in 8:
			sprite.west=d>4
			sprite.paint(mini(d,8-d),0.,0.,0.,0.,"",0.,0)
			var cell:Image=sprite.img.get_region(Rect2i(60,48,48,64))
			if d>4: cell.flip_x()
			var original:=reference.get_region(Rect2i(d*48,model*64,48,64))
			expect(cell.get_data()==original.get_data(),"48x64 source match %s %s"%[model,d])
	sprite.west=false
	sprite.model=0
	print("ATLAS_TEST ",ok," 16 direction cells")
	scene.click(Vector2(277,615))
	expect(bag.view_mode==1,"draw blade in views")
	await scene.capture("drawn")
	scene.click(Vector2(465,615))
	expect(bag.view_mode==2,"play swing in views")
	scene.tap(KEY_ESCAPE)
	expect(bag.visible and not bag.show_views,"back to wardrobe")
	scene.click(Vector2(454,89))
	expect(bag.model==1 and scene.sprite.art.model==1,"choose male")
	await scene.capture("male")
	scene.tap(KEY_V)
	await scene.capture("maleviews")
	expect(bag.show_views,"views by key")
	scene.click(Vector2(1110,620))
	scene.tap(KEY_B)
	expect(not bag.visible and not bag.show_views,"back to village")
	var sample_count:=0
	var s=scene.sprite
	for side in [0,-1,1]:
		scene.restart()
		focus_on(scene.START)
		var mouse:=Vector2(640+side*134,226)
		var expected_dir:=4 if side==0 else 3
		for attack in ["slash","return","finish"]:
			scene.click(mouse)
			expect(s.state==attack,"attack registered "+attack)
			var count:=0
			while s.state==attack and count<38:
				frames(1)
				count+=1
				if s.state!=attack: break
				expect(s.facing_now==expected_dir and s.flip_h==(side<0),"rear facing and mirror")
				# An opaque hair silhouette must be unchanged when redrawn over the result.
				var mask:Image=s.art.img
				var original=mask.get_data()
				var anchor:Vector2=s.art.neck
				s.art.head(anchor,expected_dir,0,"",0)
				expect(original==mask.get_data(),"hand or blade crossing rear hair")
				sample_count+=1
				if count==8 and attack=="slash" and side<=0:
					await scene.capture("rear" if side==0 else "northwest")
	expect(sample_count>180,"all three swings observed")
	print("VIEWS_TEST ",ok," rear samples=",sample_count)
	scene.restart()
	return ok


# Play from the entrance with normal cooldowns and collision, without injecting damage.
func clear_mine(innate:int):
	scene.restart()
	var t=scene.talents
	if t.learned[0]!=innate:
		t.deck[t.deck.find(innate)]=t.learned[0]
		t.learned[0]=innate
	scene.mine.enter()
	var b=scene.battle
	var s=scene.sprite
	var elapsed:=0
	var recorded:=false
	for i in 1800:
		if not scene.mine.active or b.down>0 or scene.mine.stage>=2: break
		var f=b.closest(scene.hero.position,1300.)
		if f and not s.is_busy():
			var delta:Vector2=f.position-scene.hero.position
			if scene.mine.stage==1 and scene.mine.timer<.24 and s.cooldown<=0.:
				scene.face(Vector2.RIGHT)
				scene.start_dash()
			elif delta.length()<350. and f.freeze<=0. and s.spell_cd<=0. and b.mana>=scene.ice_cost():
				scene.cast_ice(delta)
			elif delta.length()<89.:
				scene.click(scene.get_global_transform_with_canvas()*(f.position-Vector2(0,34)))
			elif i%6==0:
				scene.goto_point(f.position,-1)
		frames(1)
		elapsed+=1
		if scene.mine.stage==1 and not recorded and b.foes[0].hp<b.foes[0].max_hp and s.state in s.COMBO and s.ratio()>.42:
			recorded=true
			await scene.capture("real")
	print("CLEAR_TEST ",scene.mine.stage==2," frames=",elapsed," hp=",b.health," kills=",b.killed," innate=",scene.talents.learned)
	expect(scene.mine.stage==2 and b.killed==4 and b.health>0,"natural mine clear")


func check_beacons():
	scene.restart()
	var m=scene.atlas
	var a=scene.beacons
	var b=scene.battle
	scene.click(Vector2(755,45))
	expect(m.visible,"map button")
	if m.visible: scene.tap(KEY_TAB)
	scene.tap(KEY_TAB)
	expect(m.visible,"open atlas")
	if not m.visible: return
	for i in 5:
		scene.click(m.row(i).get_center())
		expect(m.selected==i and not m.route.is_empty(),"map route %d"%i)
	scene.click(m.project(a.POINTS[0]))
	expect(m.selected==0,"marker select")
	scene.click(m.RUN_ROUTE.get_center())
	expect(m.visible,"locked travel blocked")
	await scene.capture("map")
	for i in 3:
		scene.click(m.row(i).get_center())
		scene.click(m.WALK.get_center())
		expect(not m.visible,"walk closes atlas")
		for j in 1500:
			if scene.route.is_empty(): break
			scene.advance_trip(4.)
		expect(scene.hero.position.distance_to(a.POINTS[i])<5,"reach altar %d"%i)
		scene.animate(false)
		b.message_time=0.
		await scene.capture("altar"+str(i))
		if i==0:
			await scene.capture("altar")
			scene.tap(KEY_G)
			a.update(15.)
			expect(a.active<0 and not a.lit[i],"trial expiry")
		if i==1: scene.click(scene.get_global_transform_with_canvas()*(a.POINTS[i]-Vector2(0,155)))
		else: scene.tap(KEY_G)
		expect(a.active==i,"start trial %d"%i)
		if i==0: await scene.capture("trial")
		for p in a.tracks[i]:
			scene.goto_point(p,-1)
			for j in 200:
				if scene.route.is_empty(): break
				scene.advance_trip(scene.Rules.player.walk/60.)
				a.update(1./60.)
		expect(a.active<0 and a.lit[i],"trial done %d"%i)
		if i==0:
			b.heat=1.
			scene.tap(KEY_TAB)
			scene.click(m.row(3).get_center())
			scene.click(m.RUN_ROUTE.get_center())
			expect(m.visible,"blocked by combat")
			b.heat=0.
		else: scene.tap(KEY_TAB)
		scene.click(m.row(3).get_center())
		scene.click(m.RUN_ROUTE.get_center())
		expect(not m.visible and scene.hero.position!=scene.START and scene.express,"start running")
		for j in 1500:
			if scene.route.is_empty(): break
			scene.advance_trip(4.)
		expect(scene.hero.position==scene.START,"run to bridge")
		scene.sprite.reset()
		scene.tap(KEY_TAB)
	expect(b.coins==54 and scene.relics.dust==6,"all shrine rewards")
	scene.click(m.row(2).get_center())
	await scene.capture("complete")
	scene.click(m.RUN_ROUTE.get_center())
	expect(scene.hero.position==scene.START and scene.express,"no instant travel")
	for j in 1500:
		if scene.route.is_empty(): break
		scene.advance_trip(4.)
	expect(scene.hero.position==a.POINTS[2],"travel unlocked")
	scene.sprite.reset()
	scene.tap(KEY_G)
	expect(m.visible and b.coins==54,"cannot farm altar")
	scene.tap(KEY_ESCAPE)
	scene.hero.position=b.foes[1].position+Vector2(64,0)
	b.health=40
	b.message_time=0.
	scene.tap(KEY_C)
	expect(b.health==65 and b.foes[1].freeze>0,"spring heal and freeze")
	scene.click(Vector2(1100,615))
	expect(b.health==65,"spring cooldown")
	a.update(.41)
	scene.animate(false)
	b.queue_redraw()
	b.marks.queue_redraw()
	await scene.capture("bloom")
	scene.journal.save(scene)
	scene.restart()
	scene.journal.load_latest(scene)
	scene.journal.load_latest(scene)
	expect(a.lit.count(true)==3 and a.cooldown>0. and b.coins==54,"shrine reload")
	var old=scene.journal.collect(scene)
	old.erase("beacons")
	old.erase("spring_cd")
	expect(scene.journal.valid(scene,old),"0.7 compatibility")
	for i in 3:
		scene.restart()
		scene.hero.position=a.POINTS[i]
		scene.follow(0.)
		scene.tap(KEY_G)
		for tick in 750:
			if a.active<0: break
			if scene.route.is_empty(): scene.goto_point(a.tracks[i][a.step],-1)
			frames(1)
		print("TRIAL_TEST ",i," lit=",a.lit[i]," hp=",b.health," seconds_left=",a.left)
		expect(a.lit[i],"timed trial with live foes")
	print("BEACON_TEST ",ok)
	scene.restart()
