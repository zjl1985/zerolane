shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;

uniform vec3 tint : source_color = vec3(.28,.59,1.);
uniform float energy = 1.;
uniform float streak = 0.;
uniform float nucleus = 1.;
uniform float ring = 0.;

void vertex(){
	vec4 centre = MODELVIEW_MATRIX[3];
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	POSITION = PROJECTION_MATRIX*(centre+vec4(VERTEX.xy*size,0.,0.));
}

void fragment(){
	vec2 p = UV*2.-1.;
	vec2 q = p*vec2(1.+streak*1.3,1.);
	float d = length(q);
	float halo = exp2(-5.47*d)*(1.-smoothstep(.7,1.,d));
	float star = exp2(-38.*dot(q,q));
	float ray = exp2(-abs(p.y)*90.)*pow(max(0.,1.-abs(p.x)),2.);
	float core=exp2(-dot(q,q)*142.);
	float edge = exp2(-abs(d-.74)*65.);
	ALBEDO = (tint*(halo*.93+star*.75+ray*streak+edge*ring)+vec3(1.,.96,.86)*core*nucleus);
	ALPHA = energy;
}
