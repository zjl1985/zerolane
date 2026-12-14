shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque;

uniform sampler2D continents : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cirrus : filter_linear_mipmap, repeat_enable;
uniform sampler2D cities : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sunlight = vec3(-0.84, 0.55, 0.24);
uniform vec3 earth_axis = vec3(0.74,-1.22,0.62);
uniform float horizon = .523;
uniform float longitude = .06;
uniform float tilt = 1.78;
uniform float spin = 0.;
uniform bool economy = false;
varying vec3 direction;

void vertex(){
	direction = VERTEX;
}

float hash(vec2 p){
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float dust(vec2 p){
	vec2 v = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(v),hash(v+vec2(1,0)),f.x),
		mix(hash(v+vec2(0,1)),hash(v+1.),f.x),f.y);
}

float strata(vec2 q){
	float density = 0.;
	float amp = .50;
	for(int i=0;i<6;i++){
		density += amp*dust(q);
		q = mat2(vec2(1.62,1.29),vec2(-1.29,1.62))*q+3.7;
		amp *= .53;
	}
	return density;
}

vec3 stars(vec2 uv,float scale,float density){
	vec2 p = uv * scale;
	vec2 cell = floor(p);
	float value = hash(cell);
	vec2 offset = fract(p)-.23-.54*vec2(hash(cell-7.6),hash(cell+5.4));
	float dist = length(offset)*930./scale;
	float power = hash(cell+13.);
	float size = .49+.46*pow(power,6.);
	float disc = exp2(-dist*dist/(size*size));
	float glow = exp2(-dist*.87)*.11*power;
	return mix(vec3(.50,.70,1.),vec3(1.,.80,.57),hash(cell-18.))
		*step(1.-density,value)*(disc+glow)*(.22+.78*power);
}

vec3 canopy(vec3 r){
	vec2 p = vec2(atan(r.x,r.z), asin(clamp(r.y,-1.,1.)));
	if(economy){
		float veil=dust(p*4.3)*exp(-5.*abs(p.y+.34*p.x-.066));
		return vec3(.008,.017,.028)+veil*vec3(.112,.074,.046)+stars(p,109.,.022)*1.36;
	}
	float haze = strata(p*3.+vec2(7.,12.8));
	float band = exp(-6.4*abs(p.y+.34*p.x-.066+.38*(haze-.5)));
	float veil = strata(p*vec2(11.,17.)+haze*2.);
	float gas = pow(max(0.,veil*.73+haze*.57-.16),2.)*band;
	vec3 tint = mix(vec3(.16,.30,.5),vec3(.45,.26,.15),smoothstep(.27,.73,haze));
	vec3 base = vec3(.005,.012,.023)+gas*tint*.68+tint*haze*.08;
	base += stars(p,120.,.012+band*.021)+stars(p,276.,.008+band*.009)*.63;
	base += stars(p,38.,.02)*1.42;
	return base;
}

vec2 geodetic(vec3 v){
	v.yz = mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)))*v.yz;
	return vec2(atan(v.x,-v.z)/TAU+longitude,.5-asin(clamp(v.y,-1.,1.))/PI);
}

// Trace both shells so clouds have their own horizon and cast slightly displaced shadows.
vec3 globe(vec3 r,vec3 center,float h,float limb){
	float radius = sqrt(1.-limb*limb);
	float thickness = sqrt(max(0.,h*h-limb*limb));
	vec3 n = (r*(h-thickness)-center)/radius;
	vec3 light = normalize(sunlight);
	float mu = dot(n,light);
	float facing = max(0.,-dot(n,r));
	vec2 uv = geodetic(n);
	float lod = clamp(-log2(max(.01,facing))-1.35,0.,3.);
	vec3 ground = textureLod(continents,uv,lod).rgb;
	float sea = smoothstep(.001,.058,ground.b-ground.r);
	ground = mix(ground*vec3(.67,.72,.69),vec3(.007,.049,.116)+ground*vec3(.13,.24,.35),sea);
	vec3 cloud_n = normalize(r*(h-sqrt(thickness*thickness+.0015))-center);
	vec2 weather = geodetic(cloud_n)+vec2(spin,0.);
	vec3 weather_map = textureLod(cirrus,weather,lod).rgb;
	float vapor = min(weather_map.b,weather_map.r);
	float wisps = textureLod(cirrus,vec2(weather.x*5.,.16+.64*weather.y),lod).b;
	float cloud = smoothstep(.08,.96,vapor)*.94;
	float lit = smoothstep(-.12,.56,mu);
	vec3 sun = mix(vec3(.86,.32,.09),vec3(1.,.993,.98),smoothstep(-.18,.23,mu));
	float glint = pow(max(0.,dot(reflect(r,n),light)),110.)*sea;
	vec3 earth = ground*.79+glint*vec3(.56,.46,.39);
	earth = mix(earth,vec3(.80,.84,.86)*(.79+.15*wisps+.15*cloud),cloud);
	vec3 night = textureLod(cities,uv,lod).rgb;
	float city = smoothstep(.13,.76,night.r)*(1.-cloud*.98);
	vec3 dark = vec3(.008,.018,.032)+earth*.059+vec3(1.,.63,.22)*city;
	vec3 surface = mix(dark,earth*sun,lit);
	float air = pow(1.-facing,2.4);
	float light_side = smoothstep(-.25,.58,dot(center*-1.+r*h,light));
	surface += (vec3(.013,.052,.138)+vec3(.093,.223,.405)*air)*(.16+.84*lit);
	surface = mix(surface,vec3(.33,.61,.85)*(.21+.79*light_side),air*.80);
	surface += vec3(.68,.84,1.)*exp(-thickness*19.)*(.19+.68*light_side);
	return surface;
}

void fragment(){
	vec3 ray = normalize(direction);
	vec3 center = normalize(earth_axis);
	float h = dot(ray,center);
	float d = h-horizon;
	vec3 col;
	if(d>0.){
		col = globe(ray,center,h,horizon);
	}else{
		col = canopy(ray);
		float bright = smoothstep(-.28,.48,dot(-center+ray*h,normalize(sunlight)));
		col += (.25+.75*bright)*(vec3(.43,.73,1.)*exp(d*300.)+vec3(.054,.15,.32)*exp(d*36.));
	}
	ALBEDO = col;
}
