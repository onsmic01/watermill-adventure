shader_type canvas_item;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float texels_per_dot=4.0;
uniform float outline=.76;
uniform float plant=0.;
varying vec4 tint;
void vertex(){ tint=COLOR; }

vec4 sample_tile(vec2 uv,float lod,vec2 cell){
	vec4 a=textureLod(atlas,uv,lod);
	vec3 rgb=a.rgb;
	float lum=dot(rgb,vec3(.29,.58,.13));
	vec3 warm=mix(vec3(lum),rgb,.81)*vec3(.977,.973,.962)+vec3(.016,.018,.026);
	vec3 leaves=mix(warm,warm*vec3(.75,.94,.92)+vec3(.008,.022,.058),plant*smoothstep(-.13,.08,rgb.g-rgb.r));
	// Keep a small palette of colors on roofs and leaves. Reserve white for the player.
	vec3 color=floor(leaves*13.+.53)/13.;
	float line=0.;
	if(a.a<.63 && outline>.0){
		line=max(max(textureLod(atlas,uv+vec2(cell.x,0),lod).a,textureLod(atlas,uv-vec2(cell.x,0),lod).a),
			max(textureLod(atlas,uv+vec2(0,cell.y),lod).a,textureLod(atlas,uv-vec2(0,cell.y),lod).a));
	}
	float stroke=step(.55,line)*outline;
	return vec4(mix(vec3(.13,.12,.16),color,smoothstep(.30,.86,a.a)),max(stroke,smoothstep(.16,.69,a.a)));
}
void fragment(){
	vec2 cell=texels_per_dot*TEXTURE_PIXEL_SIZE;
	vec2 p=UV/cell;
	vec2 c=floor(p+.5);
	vec2 uv=c+clamp((p-c)/max(fwidth(p),vec2(.03)),-.5,.5);
	vec2 base=floor(uv-.5)+.5;
	vec2 d=uv-base;
	float lod=log2(texels_per_dot)-.22;
	vec4 a=sample_tile(base*cell,lod,cell);
	vec4 b=sample_tile((base+vec2(1,0))*cell,lod,cell);
	vec4 f=sample_tile((base+vec2(0,1))*cell,lod,cell);
	vec4 g=sample_tile((base+vec2(1,1))*cell,lod,cell);
	COLOR=mix(mix(a,b,d.x),mix(f,g,d.x),d.y)*tint;
}
