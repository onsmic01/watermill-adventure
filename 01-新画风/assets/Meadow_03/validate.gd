extends SceneTree
func _initialize():
 var count=0
 for f in DirAccess.get_files_at("."):
  if not f.ends_with(".glb"):continue
  var doc=GLTFDocument.new()
  var state=GLTFState.new()
  if doc.append_from_file(ProjectSettings.globalize_path("res://"+f),state)!=OK:quit(1);return
  var node=doc.generate_scene(state)
  var meshes=[node] if node is MeshInstance3D else node.find_children("*","MeshInstance3D",true,false)
  if meshes.is_empty() and node.get_child(0) is ImporterMeshInstance3D: meshes=[node.get_child(0)]
  var mesh=meshes[0].mesh
  if mesh is ImporterMesh: mesh=mesh.get_mesh()
  if meshes.size()!=1 or not mesh.get_aabb().has_volume():quit(2);return
  node.free()
  count+=1
 print("GLB OK ",count)
 quit(0 if count==24 else 3)
