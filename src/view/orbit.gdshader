shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool outpost;
uniform sampler2D hangar : source_color;
void fragment(){
	vec2 uv = SCREEN_UV;
	if(outpost){uv.x=1.-uv.x;}
	vec3 plate = texture(hangar, uv).rgb;
	if(outpost){plate=mix(plate,plate.bgr,.72)*vec3(1.14,.93,.79);}
	float edge = smoothstep(.32,.78,length(SCREEN_UV-.5));
	float mask=1.-smoothstep(.05,.34,SCREEN_UV.x);
	plate *= 1.-mask*.72*(1.-smoothstep(.18,.4,SCREEN_UV.y));
	ALBEDO = plate * (.91-.45*edge);
}
