shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D hangar : source_color;
void fragment(){
	vec3 plate = texture(hangar, SCREEN_UV).rgb;
	float edge = smoothstep(.32,.78,length(SCREEN_UV-.5));
	float mask=1.-smoothstep(.05,.34,SCREEN_UV.x);
	plate *= 1.-mask*.72*(1.-smoothstep(.18,.4,SCREEN_UV.y));
	ALBEDO = plate * (.91-.45*edge);
}
