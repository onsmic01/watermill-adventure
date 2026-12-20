extends RefCounted

# Call after instantiating the GLB. Use a dedicated per-instance material.
static func apply(root: Node, width: float = 0.008) -> void:
 var shader := Shader.new()
 shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.008;
uniform vec3 ink : source_color = vec3(0.20,0.13,0.17);
void vertex() {
 VERTEX += NORMAL * width;
}
void fragment() { ALBEDO = ink; }
"""
 var line := ShaderMaterial.new()
 line.shader = shader
 line.set_shader_parameter("width",width)
 for obj in root.find_children("*","MeshInstance3D",true,false):
  var part := obj as MeshInstance3D
  part.material_overlay = line
