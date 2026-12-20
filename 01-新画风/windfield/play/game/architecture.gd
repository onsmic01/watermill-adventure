extends RefCounted
# Shared source for the visible guild and the physical material samples.
const SOURCE="res://guild_art/realistic/hall.png"
static var atlas:ImageTexture
static func bind(ink:ShaderMaterial):
	if atlas==null:
		var source=Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
		source.fix_alpha_edges()
		source.generate_mipmaps()
		atlas=ImageTexture.create_from_image(source)
	ink.set_shader_parameter("guild_surface",atlas)