shader_type canvas_item;
render_mode unshaded;
uniform float opened;
void fragment(){
	// 逐层打开门厅和两侧，保留脚下的地面比例。
	vec2 tile=floor(UV*vec2(320.,180.))/vec2(320.,180.);
	vec2 d=abs(tile-vec2(.5,650./720.))*vec2(2.,720./650.);
	float edge=max(d.x,d.y)*.66+length(d)*.34;
	float roof=1.-smoothstep(opened*1.22-.055,opened*1.22,edge);
	vec3 rgb=texture(TEXTURE,UV).rgb;
	COLOR=vec4(rgb*mix(.46,1.,roof),roof);
}
