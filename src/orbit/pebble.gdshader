shader_type spatial;
render_mode unshaded;
varying vec3 color;
void vertex(){
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float lit = max(0.,dot(n,normalize(vec3(-.84,.55,.24))));
	float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	color = mix(vec3(.062,.082,.112)+lit*vec3(.412,.372,.313),vec3(.096,.13,.19),smoothstep(175.,970.,d)*.81);
}
void fragment(){ALBEDO=color;}
