shader_type canvas_item;
render_mode unshaded;
uniform sampler2D view : hint_screen_texture,repeat_disable,filter_linear_mipmap;
uniform float impact = 0.;
uniform float recovery = 0.;
uniform float berth = 0.;
uniform float dim = 0.;
uniform float blur = 0.;
uniform float shutter = 0.;

float noise(vec2 x){
	vec3 p=fract(x.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.z)*p.y);
}

void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 screen=uv*2.-1.;
	float v=dot(screen,screen);
	float edge=smoothstep(.17,1.84,v);
	vec3 image=textureLod(view,uv,blur).rgb;
	vec3 near=textureLod(view,uv,2.35).rgb;
	vec3 far=textureLod(view,uv,4.72).rgb;
	vec3 halo=pow(near,vec3(3.))*.24+pow(far,vec3(2.25))*.26;
	float contrast=dot(image,vec3(.229,.699,.072));
	vec3 film=mix(image,vec3(contrast),.081);
	film+=halo*(1.-film*.78);
	film=mix(film,film*film*(3.-2.*film),.17);
	film=film*vec3(.99,.995,1.01)+vec3(.011,.024,.036)*(1.-contrast);
	film+=vec3(.064,.026,.0)*smoothstep(.41,.86,contrast);
	film*=(1.-.54*edge);
	film+=.009*(noise(FRAGCOORD.xy)-.5);
	film+=edge*(impact*vec3(1.,.114,.014)+recovery*vec3(.019,.38,.319));
	// Use the camera plate as a backdrop for hangar controls, keeping the ship lit.
	float left=1.-smoothstep(.0,.337,uv.x);
	float right=smoothstep(.596,.815,uv.x);
	float border=1.-smoothstep(.04,.23,min(uv.y,1.-uv.y));
	film*=1.-berth*(.694*max(left,right)+border*.289);
	film=mix(film,vec3(.014,.044,.067),dim);
	film*=1.-shutter;
	COLOR=vec4(film,1.);
}
