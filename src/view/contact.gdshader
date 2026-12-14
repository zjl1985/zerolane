shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec2 coord;
void vertex(){coord=VERTEX.xz;}
void fragment(){
	vec2 p=coord;
	float hull=length(p/vec2(2.6,5.4));
	float wing=length((p+vec2(0.,1.6))/vec2(5.,2.2));
	float rear=length(vec2(abs(p.x)-1.646,p.y+2.49));
	float front=length(p-vec2(0,3.21));
	float contact=1.-smoothstep(.13,.57,min(rear,front));
	ALBEDO=vec3(.01,.008,.006);
	ALPHA=max(.94*contact,.87*(1.-smoothstep(.31,1.18,min(hull,wing))));
}
