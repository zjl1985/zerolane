shader_type spatial;
render_mode unshaded, cull_disabled;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=SCREEN_UV*vec2(1440.,810.);
	float d=length(p-vec2(-280,1220))-968.;
	vec3 col=vec3(.018,.034,.068)+vec3(.05,.10,.16)*noise(p*.003);
	col+=step(.998,hash(floor(p)))*.73;
	col+=vec3(.14,.45,.86)*exp(-abs(d)*.018);
	if(d<0.){
		vec2 q=vec2(p.x*.009,p.y*.038+p.x*.01);
		float n=0.;
		for(int i=0;i<6;i++){
			n+=noise(q)*pow(.61,float(i));
			q=q*2.17+n;
		}
		col=vec3(.025,.117,.245)+vec3(.19,.28,.32)*smoothstep(.93,1.92,n)+vec3(.12,.36,.6)*exp(d*.017);
	}
	col+=vec3(.56,.98,1.)*exp(-abs(d)*.35);
	col*=1.-.83*smoothstep(250.,650.,p.y);
	col*=.55+.45*smoothstep(45.,230.,p.y);
	ALBEDO=col;
}
