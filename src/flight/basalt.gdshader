shader_type spatial;
varying vec3 p;
void vertex(){p=VERTEX;}
float rock(vec3 q){
	vec3 i=floor(q);
	vec3 f=fract(q);
	float d=1.;
	for(int x=0;x<2;x++){
		for(int y=0;y<2;y++){
			for(int z=0;z<2;z++){
				vec3 a=vec3(float(x),float(y),float(z));
				vec3 b=fract((i+a)*vec3(.213,.419,.183));
				b+=dot(b,b.zxy+23.12);
				vec3 v=a-f+.65*(fract(b.xyz*b.yzx)-.5);
				d=min(d,dot(v,v));
			}
		}
	}
	return sqrt(d);
}
void fragment(){
	float a=rock(p*1.8);
	float b=rock(p*7.);
	float c=rock(p*26.);
	float shade=.42+.44*a+.36*b+.29*c;
	ALBEDO=vec3(.37,.338,.31)*shade;
	ROUGHNESS=.94;
	NORMAL=normalize(NORMAL+vec3(dFdx(shade),dFdy(shade),0.)*.94);
}
