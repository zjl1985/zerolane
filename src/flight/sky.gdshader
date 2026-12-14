shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_opaque;

uniform sampler2D continents : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cirrus : filter_linear_mipmap, repeat_enable;
uniform sampler2D cities : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lunar_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lunar_relief : filter_linear_mipmap, repeat_enable;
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

vec3 star_chart(vec2 p){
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

// A second chart faces away from Earth. Cross-fade at the meridian
// and rotate the chart at the poles so a full loop has no pinched star seam.
vec3 canopy(vec3 r){
	vec2 p = vec2(atan(r.x,r.z), asin(clamp(r.y,-1.,1.)));
	vec3 col=vec3(0.);
	if (r.z>-.24) col=star_chart(p);
	if (r.z<-.08) {
		vec2 q=vec2(atan(-r.x,-r.z)+.427,p.y-.133);
		col=mix(col,star_chart(q),smoothstep(.08,.24,-r.z));
	}
	if (abs(r.y)>.83) {
		col=mix(col,star_chart(r.xz+sign(r.y)*1.78),smoothstep(.83,.974,abs(r.y)));
	}
	return col;
}

vec3 moon(vec3 ray,vec3 axis,float h,float radius){
	float depth=sqrt(max(0.,h*h-1.+radius*radius));
	vec3 n=normalize(ray*(h-depth)-axis);
	vec2 uv=vec2(atan(n.x,n.z)/TAU+.5,.5-asin(clamp(n.y,-1.,1.))/PI);
	float lod=clamp(-log2(max(.01,-dot(n,ray)))-1.2,0.,3.);
	vec3 base=textureLod(lunar_albedo,uv,lod).rgb;
	vec3 normal=n;
	if(!economy){
		vec2 dx=vec2(1./1024.,0.);
		vec2 dy=vec2(0.,1./512.);
		float east=textureLod(lunar_relief,uv+dx,lod).r-textureLod(lunar_relief,uv-dx,lod).r;
		float south=textureLod(lunar_relief,uv+dy,lod).r-textureLod(lunar_relief,uv-dy,lod).r;
		vec3 t=normalize(cross(vec3(0.,1.,0.),n));
		normal=normalize(n-1.76*(t*east+cross(t,n)*south));
	}
	float phase=dot(normal,normalize(sunlight));
	float direct=pow(max(0.,phase),.73);
	float earthshine=.053+.12*max(0.,dot(normal,normalize(earth_axis)));
	vec3 bounce=vec3(.31,.52,.88)*earthshine;
	return (base*.96+.012)*(bounce+vec3(1.13,1.04,.94)*direct)+vec3(.011,.018,.031);
}

// Dust and gas extending toward the Rift. Project into a local tangent chart
// so the filaments stay fixed in the sky through pitch, yaw and barrel rolls.
vec3 rift(vec3 ray){
	vec3 axis=normalize(vec3(-.90,.017,1.));
	float facing=dot(axis,ray);
	if (facing<.43) return vec3(0.);
	vec3 tangent=normalize(cross(vec3(0.,1.,0.),axis));
	vec2 uv=vec2(dot(ray,tangent),dot(ray,cross(axis,tangent)))/facing;
	vec2 p=mat2(vec2(.917,-.397),vec2(.397,.917))*uv;
	float falloff=smoothstep(.43,.86,facing);
	float fog=strata(p*3.76+vec2(12.7,5.3));
	float lane=p.y+.049+(fog-.51)*.61;
	float width=.142+smoothstep(-.18,.7,p.x)*.175;
	float near_band=exp(-abs(lane)/width)*falloff;
	vec3 tone=mix(vec3(.17,.426,.643),vec3(.7,.375,.243),smoothstep(-.3,.3,p.x+fog*.45));
	if(economy)return near_band*tone*fog*.51;
	float detail=strata(p*13.2-fog*2.36);
	float ridge=strata(p*41.95+vec2(detail*1.31,fog*.36));
	float drift=lane+detail*.167-.071;
	float cloud=pow(clamp(fog*.72+detail*.7+ridge*.46-.348,0.,1.),2.4);
	float dust_lane=smoothstep(.011,.16,abs(drift-.019)+.14*(ridge-.53));
	float haze=near_band*(.16+1.12*cloud)*(.19+.81*dust_lane);
	vec3 core=vec3(.74,.852,1.)*exp(-abs(drift+.039)*18.)*pow(detail,.75)*.27;
	vec3 streak=vec3(.992,.731,.427)*smoothstep(.57,.96,ridge)*.28;
	return tone*haze+near_band*dust_lane*(core+streak+stars(uv,198.,.061));
}

vec3 sky_lights(vec3 ray){
	vec3 axis=normalize(vec3(.317,.028,-1.));
	float h=dot(ray,axis);
	float radius=.142;
	float cutoff=sqrt(1.-radius*radius);
	vec3 col=canopy(ray)+rift(ray)*.82;
	if(h>cutoff-.00015){
		col=mix(col,moon(ray,axis,h,radius),smoothstep(-.00015,.00015,h-cutoff));
	}
	vec3 source=normalize(sunlight);
	float dist=length(ray-source);
	vec3 tint=vec3(1.,.789,.536);
	float disc=1.-smoothstep(.009,.0107,dist);
	float glow=.54*exp(-dist*18.)+1.1*exp(-dist*69.)+.084*exp(-dist*2.93);
	float spike=exp(-abs(dot(ray,normalize(cross(source,vec3(0.,0.,1.)))))*420.)*exp(-dist*8.76);
	return col+vec3(disc)+tint*(glow+.31*spike);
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
		col = sky_lights(ray);
		float bright = smoothstep(-.28,.48,dot(-center+ray*h,normalize(sunlight)));
		col += (.25+.75*bright)*(vec3(.43,.73,1.)*exp(d*300.)+vec3(.054,.15,.32)*exp(d*36.));
	}
	ALBEDO = col;
}
