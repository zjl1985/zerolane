shader_type spatial;
render_mode unshaded,blend_add,cull_back,depth_draw_never,fog_disabled;

uniform vec3 hue : source_color=vec3(.18,.75,1.);
uniform float energy = 1.;
uniform float flash = 0.;
varying vec3 p;
void vertex(){ p=normalize(VERTEX); }
void fragment(){
	float edge=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.5);
	vec3 sections = abs(fract(p*5.-.5)-.5);
	float lattice=1.-smoothstep(.007,.042,min(min(sections.x,sections.y),sections.z));
	float scan=exp2(-abs(p.y-.824*sin(TIME*2.51))*39.);
	ALBEDO=hue*(.064+edge*(.72+lattice*.55)+lattice*.067+.33*scan)+vec3(.917,.967,1.)*flash*.48;
	ALPHA=energy;
}
