extends SceneTree
func _initialize():
 for path in ["brush/ember","ground","grass"]:
  var shader=load("res://"+path+".gdshader")
  print(path,shader.get_shader_uniform_list().map(func(x):return x.name).slice(0,9))
 quit()
