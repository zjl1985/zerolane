shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint : source_color;
uniform bool armor;
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=VERTEX;
	norm=NORMAL;
}
float grain(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec3 n=abs(norm);
	vec2 uv=n.y>.54?pos.xz:(n.x>n.z?pos.zy:pos.xy);
	vec2 p=uv*vec2(2.2,1.6);
	p.x+=floor(p.y)*.37;
	vec2 cell=floor(p);
	vec2 edge=.5-abs(fract(p)-.5);
	float d=min(edge.x,edge.y);
	float dust=grain(floor(uv*105.));
	float dirt=grain(floor(uv*22.));
	vec3 color=paint;
	float rough=.51;
	if(armor){
		float tone=grain(cell);
		float joint=smoothstep(.003,.026,d);
		float bolt=smoothstep(.011,.024,length(edge-.068));
		float chipped=step(.93,dust)*step(d,.06);
		color*= (.83+.25*tone)*(.4+.6*joint)*(.49+.51*bolt);
		color+=.14*chipped;
		rough=.32+.26*tone;
	}
	ALBEDO=color*(.88+.13*dust+.10*dirt);
	ROUGHNESS=rough+.15*(dust-.5);
	METALLIC=.19;
	// Soft reflected skylight along grazing surfaces.
	EMISSION=vec3(.15,.18,.22)*pow(1.-abs(dot(NORMAL,VIEW)),4.)*max(0.,norm.y+.28);
}
