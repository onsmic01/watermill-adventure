extends RefCounted
static func frame(s,id):
	await RenderingServer.frame_post_draw
	if "--pixel-shots" in OS.get_cmdline_user_args():
		var file=ProjectSettings.globalize_path("res://../qa/local/pixel-"+id+".png")
		s.get_viewport().get_texture().get_image().save_png(file)

static func run(s):
	s.start_world(true)
	s.set_process(false)
	var m=s.spells
	s.animate(false)
	m.step_world(.016)
	await frame(s,"start")
	var ok=s.sprite.doll.visible and s.sprite.doll.sprite.is_loaded()
	s.tap(KEY_P)
	ok=ok and m.book
	await frame(s,"book")
	m.pick=2
	s.tap(KEY_4)
	ok=ok and m.belt[3]==2
	m.belt=m.DEFAULT_BAR.duplicate()
	s.tap(KEY_ESCAPE)
	ok=ok and not m.book
	var dummy=s.battle.foes[0]
	s.hero.position=dummy.position+Vector2(-180,0)
	s.hero.z_index=int(s.hero.position.y)
	s.cam.position=s.hero.position
	s.cam.force_update_scroll()
	var count=0
	for i in m.NAMES.size():
		s.hero.position=dummy.position+Vector2(-180,0)
		m.clear_field()
		s.sprite.play("",0)
		s.battle.mana=60
		m.cooldown.fill(0.0)
		m.sync_targets()
		m.aim=dummy.position/m.UNIT
		m.skill=i
		m.cast(i)
		if m.mp<60:count+=1
		s.battle.mana=m.mp
		s.face(Vector2.RIGHT)
		s.sprite.play("cast",s.facing)
		s.sprite.library_cast=true
		if m.holding>=0:
			m.channel(.22)
			m.stop()
		for j in 80:
			m.step_world(.05)
			s.sprite.tick(.05,2)
			s.animate(false,.05)
			if j in [3,11,22,45]:
				if i==27 and j==11:await frame(s,"dragon")
				else:await RenderingServer.frame_post_draw
	ok=ok and count==31 and s.battle.landed>0
	m.clear_field()
	s.battle.mana=60
	s.sprite.play("",0)
	m.cooldown.fill(0.0)
	m.belt[0]=1
	s.tap(KEY_1)
	ok=ok and s.battle.mana==53 and s.sprite.library_cast
	s.sprite.play("",0)
	for w in [1,2,3,0]:
		s.tap(KEY_Y)
		s.animate(false)
		ok=ok and s.sprite.weapon==w and s.sprite.doll.visible
		await frame(s,"weapon"+str(w))
	m.clear_field()
	var enemy=s.battle.foes[1]
	s.hero.position=enemy.position
	enemy.hp=1
	var coins=s.battle.coins
	var kills=s.battle.killed
	m.sync_targets()
	m.aim=enemy.position/m.UNIT
	m.cooldown.fill(0.0)
	m.cast(2)
	ok=ok and s.battle.killed==kills+1 and s.battle.coins>coins
	print("PIXEL_INTEGRATION ",ok," spells=",count," hits=",s.battle.landed)
	s.get_tree().quit(0 if ok else 1)
