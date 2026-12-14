shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
void fragment(){
	float v=UV.y;
	float fade=pow(1.-v,2.);
	ALBEDO=mix(vec3(.09,.37,1.),vec3(.9,1.,1.),fade);
	ALPHA=fade*.85;
}
