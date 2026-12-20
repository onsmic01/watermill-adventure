extends SceneTree
func _initialize():call_deferred("open_editor")
func open_editor():
	var f=load("res://field.tscn").instantiate()
	root.add_child(f)
	f.lab.toggle_luna()
	f.lab.face_editor.enter()
	root.title="风吹原 · 露娜面部调整（高精度）"
	print("FACE EDITOR READY")
