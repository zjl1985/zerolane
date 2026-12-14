shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform float flow = .5;
uniform vec3 tint : source_color = vec3(.16,.53,1.);
varying float along;
void vertex(){
	along=VERTEX.y+.5;
	VERTEX.xz*=1.-.71*along;
}
void fragment(){
	float u=along;
	float ripples = sin(u*16.-TIME*21.+sin(UV.x*TAU*6.))*.071;
	float shock = .165*sin(23.*u);
	float face = abs(dot(VIEW,NORMAL));
	float fade = pow(1.-u,1.65)*(.26+.67*face);
	ALBEDO=mix(tint,vec3(.76,.94,1.),pow(1.-u,4.));
	ALPHA=fade*(1.+ripples+shock)*(.33+.64*flow);
}
