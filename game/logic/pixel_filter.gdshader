shader_type canvas_item;
// Preserve hard pixel interiors. At fractional zoom only the boundary is antialiased.
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 footprint=max(fwidth(p),vec2(.01));
	vec2 c=floor(p+.5);
	vec2 uv=c+clamp((p-c)/footprint,-.5,.5);
	COLOR=texture(TEXTURE,uv*TEXTURE_PIXEL_SIZE)*tint;
}
