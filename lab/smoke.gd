extends Node2D
func _ready():
	var s = OpenBoneSprite.new()
	add_child(s)
	s.position = Vector2(640,360)
	s.scale = Vector2(10,10)
	s.playing = false
	var ok = ClassDB.class_exists("OpenBoneSprite") and s.load("res://smoke.obone")
	ok = ok and s.is_loaded() and "default" in s.get_skins() and s.use_state_machine("test")
	s.set_input("move",true)
	s.advance(.01)
	ok = ok and s.get_input("move") and s.get_active_state()=="idle"
	for i in 3:
		ok = ok and s.play(["flip","hair","coat"][i],true,i)
		s.advance(.01)
	var items = s.get_draw_items()
	ok = ok and items.size()==2 and items[0].texture=="blue" and items[1].texture=="green"
	ok = ok and s.get_bone_transform("root").x==Vector2.LEFT and s.get_texture_sampling_filter("blue")==1
	ok = ok and s.load("res://smoke.obonb") and s.play("flip",true,0) and s.play("hair",true,1) and s.play("coat",true,2)
	s.advance(1.0)
	ok = ok and s.get_draw_items().size()==2
	print("SMOKE_TEST ",ok)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://smoke.png")
	get_tree().quit(int(not ok))
