// Studio palette sampled from the reference forearms and collarbones.
vec3 study_tone(vec3 normal, bool luna) {
	vec3 n = normalize(normal);
	float key = dot(n,normalize(vec3(-.43,.62,.66)));
	float light = .66*smoothstep(-.68,1.,key)+.34*smoothstep(.06,1.,n.z);
	vec3 shade = luna ? vec3(.752,.625,.612) : vec3(.725,.599,.581);
	vec3 mid = luna ? vec3(.922,.843,.814) : vec3(.908,.822,.786);
	vec3 ivory = luna ? vec3(.967,.894,.866) : vec3(.959,.881,.847);
	return mix(mix(shade,mid,smoothstep(.0,.64,light)),ivory,smoothstep(.52,1.,light));
}
