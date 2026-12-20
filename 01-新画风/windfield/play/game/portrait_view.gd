extends SceneTree

func _initialize():
	call_deferred("open_editor")

func open_editor():
	var field=load("res://field.tscn").instantiate()
	root.add_child(field)
	var ed=field.lab.face_editor
	ed.portrait.active=true
	ed.enter()
	ed.portrait.preset(0)
	root.title="风吹原 · 露娜面部调整（参考图复刻）"
	print("PORTRAIT READY ",field.hero.index," ",ed.preview_head.mesh.resource_path," ",ed.data.current)
