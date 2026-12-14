shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D cavities : filter_linear_mipmap;
uniform vec3 solar = vec3(-.84,.55,.24);
uniform float contrast = 1.;
uniform sampler2D fissures : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float detail_scale=6.;
uniform bool economy=false;
varying vec3 local_sun;
varying vec3 sky_axis;
varying vec3 world_n;
varying float range_m;

void vertex(){
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 t = normalize((MODEL_MATRIX*vec4(TANGENT,0.)).xyz);
	vec3 b = normalize((MODEL_MATRIX*vec4(BINORMAL,0.)).xyz);
	mat3 tangent_basis = mat3(t,b,world_n);
	local_sun = normalize(solar)*tangent_basis;
	sky_axis = normalize(vec3(.74,-1.22,.62))*tangent_basis;
	range_m = length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}
void fragment(){
	vec3 rock = texture(pigment,UV).rgb;
	vec2 normal_xy = texture(mineral,UV).rg*2.-1.;
	float relief = 0.;
	if(!economy && range_m<240.){
		float detail = 1.-smoothstep(67.,240.,range_m);
		vec2 fine = (texture(fissures,UV*detail_scale).rg*2.-1.)*detail;
		normal_xy+=.49*fine;
		relief=dot(fine,fine);
	}
	vec3 n = normalize(vec3(normal_xy,sqrt(max(.04,1.-dot(normal_xy,normal_xy)))));
	float cavity = texture(cavities,UV).r;
	float albedo = dot(rock,vec3(.3,.56,.14));
	rock = mix(rock,vec3(albedo),.58);
	float direct = max(0.,dot(local_sun,n));
	float edge = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 bounced = vec3(.201,.292,.429)*(.36+.67*max(0.,dot(sky_axis,n)));
	vec3 sun = vec3(1.24,1.12,.94)*pow(direct,.74);
	vec3 col = (sun+bounced)*rock*cavity*contrast;
	col += vec3(.039,.061,.105)*(.63+.6*edge)*cavity;
	col *= 1.-.22*relief;
	col += .09*direct*direct*vec3(.968,.938,.861)*cavity;
	col += .19*edge*direct*vec3(1.,.86,.65);
	ALBEDO = mix(col,vec3(.095,.13,.165),smoothstep(48.,579.,range_m)*.76);
}
