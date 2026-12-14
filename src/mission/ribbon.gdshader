shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;

void fragment(){
	vec2 p=UV;
	float d=abs(p.y-.5)*2.;
	float end=smoothstep(0.,.11,p.x)*(1.-smoothstep(.63,1.,p.x));
	float corona=exp2(-d*d*8.);
	float core=exp2(-d*d*98.);
	ALBEDO=COLOR.rgb*(corona*1.21+.25*(1.-d))+vec3(.996,.91,.794)*core;
	ALPHA=end*COLOR.a;
}
