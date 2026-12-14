shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying vec3 ray;
void vertex(){ray=VERTEX;}
float rand2(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
	vec2 q=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rand2(q),rand2(q+vec2(1,0)),f.x),mix(rand2(q+vec2(0,1)),rand2(q+1.),f.x),f.y);
}
void fragment(){
	vec3 r=normalize(ray);
	vec2 p=vec2(atan(r.x,r.z),asin(r.y));
	vec2 s=p*330.;
	float k=rand2(floor(s));
	float star=step(.994,k)*(.42+rand2(floor(s)+12.))*(1.-smoothstep(.0,.48,length(fract(s)-.5)));
	vec3 col=vec3(.009,.016,.036)+vec3(.048,.085,.14)*noise(p*6.)+star;
	vec3 center=normalize(vec3(.63,-.73,1.));
	float h=dot(r,center);
	float d=h-.722;
	col+=vec3(.13,.45,.94)*exp(-abs(d)*48.);
	if(d>0.){
		vec3 normal=normalize(r*(h-sqrt(max(0.,h*h-.722*.722)))-center);
		vec2 q=normal.xy*vec2(8.,14.)+normal.z*4.;
		float a=.53, f=0.;
		for(int i=0;i<7;i++){
			f+=a*noise(q);
			q=mat2(vec2(1.8,1.1),vec2(-1.1,1.8))*q+f*1.5;
			a*=.55;
		}
		float lit=smoothstep(-.42,.75,dot(normal,normalize(vec3(-.72,.68,-.26))));
		col=mix(vec3(.013,.042,.091),mix(vec3(.04,.23,.47),vec3(.95,.96,1.),smoothstep(.42,.84,f)),lit);
		col+=vec3(.2,.44,.71)*exp(-d*28.);
	}
	col+=vec3(.68,.89,1.)*exp(-abs(d)*380.);
	ALBEDO=col;
}
