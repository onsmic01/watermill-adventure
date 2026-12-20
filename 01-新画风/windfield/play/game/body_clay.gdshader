shader_type spatial;
render_mode unshaded;
uniform bool show_grid=false;
#include "res://study_skin.gdshaderinc"
uniform bool skin_preview=false;
uniform bool luna=false;

// Matte study material with soft studio lighting in view space.
void fragment() {
	vec3 n = normalize(NORMAL);
	float key = dot(n,normalize(vec3(-0.48,0.74,0.48)));
	float fill = dot(n,normalize(vec3(0.84,0.42,-0.32)));
	float value = 0.33 + 0.49 * smoothstep(-0.65,1.0,key)
		+ 0.17 * max(fill,0.0) + 0.06 * n.y;
	ALBEDO = mix(vec3(0.31,0.29,0.37),vec3(0.91,0.89,0.87),value);
	if(skin_preview) {
		ALBEDO = study_tone(n,luna);
	} else if(show_grid) {
		vec2 slope = max(fwidth(UV),vec2(.0001));
		vec2 dist = UV/slope;
		float coverage = 1.0-smoothstep(.05,.68,min(dist.x,dist.y));
		ALBEDO *= 1.0-.105*coverage*(1.0-smoothstep(.22,.83,max(slope.x,slope.y)));
	}
}
