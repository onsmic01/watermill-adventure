shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength;
uniform float slant;
uniform float seconds;

float band(float x, float width) {
	return exp(-x*x/(width*width));
}

void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 base=textureLod(scene,uv,0.).rgb;
	// Project a fan of shafts from above the upper left corner.
	float aspect=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	float x=(uv.x*aspect-uv.y*slant)/(1.+.36*uv.y);
	float t=seconds*.16;
	x+=.034*sin(t)+.012*sin(t*1.9+3.*x);
	float light=.65*band(x-.09,.10)+.56*band(x-.24,.033)
		+.25*band(x-.31,.016)+.42*band(x-.57,.084)
		+.35*band(x-.68,.026)+.19*band(x-1.08,.13);
	light+=.42*band(x-.195,.012)+.18*band(x-.52,.009);
	float veil=light*(.88+.12*sin(27.*x+t))*(1.-smoothstep(.08,1.15,uv.y));
	float luma=dot(base,vec3(.27,.61,.12));
	vec3 color=mix(vec3(luma),base,1.11);
	color+=color*(1.-color)*vec3(.27,.21,.095);
	color+=(1.-color)*vec3(1.,.90,.61)*(.53*veil+.045*band(length(uv),.58));
	COLOR=vec4(mix(base,color,strength),1.);
}
