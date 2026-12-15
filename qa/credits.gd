extends SceneTree
func _init():
	var f=FileAccess.open(ProjectSettings.globalize_path("res://../build/Watermill-"+ProjectSettings.get_setting("application/config/version")+"/Godot-LICENSE.txt"),FileAccess.WRITE)
	f.store_string(Engine.get_license_text()+"\n")
	for group in Engine.get_copyright_info():
		f.store_line(group.name)
		for part in group.parts:
			f.store_line("\n".join(part.copyright))
			f.store_line(part.license)
	var licenses=Engine.get_license_info()
	for k in licenses:
		f.store_line(k+"\n"+licenses[k])
	f.close()
	quit()



