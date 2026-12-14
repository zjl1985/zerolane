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
float turbulence(vec2 q){
	float f=0.,a=.52;
	for(int i=0;i<7;i++){
		f+=a*noise(q);
		q=mat2(vec2(1.71,1.14),vec2(-1.14,1.71))*q+3.4;
		a*=.51;
	}
	return f;
}
void fragment(){
	vec3 r=normalize(ray);
	vec2 p=vec2(atan(r.x,r.z),asin(r.y));
	vec3 center=normalize(vec3(.68,-1.15,1.));
	float h=dot(r,center);
	float d=h-.542;
	vec3 col;
	if(d>0.){
		vec3 normal=normalize(r*(h-sqrt(max(0.,h*h-.542*.542)))-center);
		vec2 q=vec2(atan(normal.z,normal.x),asin(normal.y))*vec2(7.,10.);
		float warp=turbulence(q*.55);
		float clouds=turbulence(q*3.+warp*6.);
		float continent=smoothstep(.52,.62,turbulence(q*.47+.65*clouds));
		vec3 surface=mix(vec3(.012,.097,.225),vec3(.21,.255,.235),continent);
		float coverage=smoothstep(.44,.77,clouds+.35*(warp-.52));
		vec3 day=mix(surface,vec3(.86,.91,.97),coverage);
		float light=dot(normal,normalize(vec3(-.93,.16,.22)));
		float lit=smoothstep(-.27,.45,light);
		float city=step(.955,noise(floor(q*125.)))*continent*(1.-coverage);
		col=mix(vec3(.012,.028,.065)+vec3(1.,.66,.28)*city,day,lit);
		col+=vec3(.035,.18,.37)*exp(-d*6.)+vec3(.24,.46,.71)*exp(-d*52.);
	}else{
		float n=turbulence(p*6.);
		float band=exp(-5.*abs(p.y-.36*p.x-.17+.39*(n-.5)));
		vec3 dust=mix(vec3(.13,.24,.42),vec3(.52,.24,.15),smoothstep(.37,.78,n));
		col=vec3(.005,.011,.029)+dust*band*pow(n,2.)*1.47;
		for(int i=0;i<2;i++){
			vec2 s=p*(235.+float(i)*290.);
			float k=rand2(floor(s));
			float star=step(.991-.017*band,k)*(.28+rand2(floor(s)+12.))*(1.-smoothstep(.0,.47,length(fract(s)-.5)));
			col+=star*mix(vec3(.58,.75,1.),vec3(1.,.87,.65),rand2(floor(s)+1.));
		}
		col+=vec3(.13,.45,.94)*exp(d*61.);
		float sun=length(r-normalize(vec3(-.59,.23,1.)));
		col+=vec3(1.,.78,.51)*(.003/(sun*sun+.001)+.63*exp(-sun*6.));
	}
	ALBEDO=col+vec3(.64,.84,1.)*exp(-abs(d)*450.);
}
