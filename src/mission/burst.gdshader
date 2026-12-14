shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform float age=0.;
uniform float salt=0.;
uniform bool frost=false;
void vertex(){
	vec4 centre=MODELVIEW_MATRIX[3];
	POSITION=PROJECTION_MATRIX*(centre+vec4(VERTEX.xy*length(MODEL_MATRIX[0].xyz),0.,0.));
}
float hash(vec2 x){
	vec3 p=fract(x.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.z)*p.y);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float a=age;
	float flash=exp2(-a*21.);
	float ring=exp2(-abs(d-(.08+.88*sqrt(a)))*81.);
	float scale=max(.051,pow(a,.467));
	vec2 u=p/scale*4.+vec2(1.13*a,salt);
	float turbulence=noise(u)+.52*noise(u*2.47-a*2.)+.253*noise(u*5.73+a*1.73)+.143*noise(u*11.7);
	float hot=clamp((.86+.27*sin(PI*a)-d*2.31/scale+.89*(turbulence-.93)-a*.74),0.,1.);
	vec3 c=mix(vec3(1.,.245,.03),vec3(1.,.816,.31),smoothstep(.29,.92,hot));
	c=mix(c,vec3(1.,.991,.976),smoothstep(.854,.986,hot));
	if(frost) c=mix(vec3(.17,.619,1.),vec3(.774,.981,1.),hot);
	float ray=exp2(-abs(p.y)*64.)*(1.-abs(p.x));
	float halo=exp2(-d*6.4)*1.83;
	vec3 warmth=frost?vec3(.163,.75,1.):vec3(1.,.269,.031);
	ALBEDO=c*smoothstep(.0,.24,hot)+warmth*(halo+ray*flash*5.+ring*(1.-a)*.62)+vec3(flash*exp2(-d*8.)*5.);
	ALPHA=.705*(1.-a)*(1.-smoothstep(.84,1.,d));
}
