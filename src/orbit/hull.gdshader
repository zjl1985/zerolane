shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D lacquer : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(-.84,.55,.24);
uniform vec3 sun_tint = vec3(1.06,.965,.83);
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D interior : source_color,filter_linear_mipmap;
uniform float surface_scale = 1.;
uniform float hot = 0.;
uniform float exposure = 1.;
uniform float dock_light = 0.;
uniform float warning = 0.;
varying vec3 hull;
varying vec3 local_n;
varying vec3 normal_w;
varying vec3 sight;
varying float across;

void vertex(){
	hull = VERTEX*surface_scale;
	local_n = NORMAL;
	normal_w = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 wp = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sight = CAMERA_POSITION_WORLD-wp;
	across = length(sight);
}
float hash(vec2 x){
	vec3 p=fract(x.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.z)*p.y);
}
vec3 palette(int type){
	if(type==0) return vec3(.111,.129,.166);
	if(type==1) return vec3(.318,.337,.374);
	if(type==2) return vec3(.506,.518,.517);
	if(type==3) return vec3(.797,.789,.751);
	if(type==4) return vec3(.941,.922,.897);
	if(type==5) return vec3(.758,.187,.092);
	if(type==6) return vec3(.898,.427,.109);
	if(type==7) return vec3(.04,.116,.17);
	if(type==8) return vec3(.32,.869,1.);
	if(type==9) return vec3(1.,.938,.781);
	if(type==10) return vec3(1.,.557,.149);
	if(type==11) return vec3(1.,.116,.072);
	if(type==12) return vec3(.957,.697,.264);
	if(type==13) return vec3(.416,.286,.192);
	if(type==14) return vec3(.062,.108,.21);
	return vec3(.155,.363,.491);
}
void fragment(){
	int type = int(floor(UV.x*16.));
	vec3 base = palette(type);
	vec3 n=normalize(normal_w);
	vec3 an=abs(local_n);
	vec2 p=an.y>.62?hull.xz:(an.x>an.z?hull.zy:hull.xy);
	vec2 q = p*vec2(1.62,1.25);
	q.x += floor(q.y)*.317;
	float variance = hash(floor(q));
	vec2 border = .5-abs(fract(q)-.5);
	float gap = min(border.x,border.y);
	float pixel = max(.0015,max(length(dFdx(p)),length(dFdy(p))));
	float strength = 1.-smoothstep(.012,.086,pixel);
	float joint = smoothstep(.001,.007+pixel*.56,gap);
	float rivet = smoothstep(.004,.012+pixel*.38,length(border-.034));
	float seam = mix(1.,(.65+.35*joint)*(.48+.52*rivet),strength);
	vec3 decal = texture(lacquer,p*.32).rgb;
	float surface = clamp(.62+decal.r*2.25,.68,1.24);
	float metal = .52;
	if(type==7) {
		metal = 1.24;
		surface = .985;
	} else if(type==14) {
		vec2 cells = abs(fract(p*vec2(4.,2.))-.5);
		base+=step(.458,max(cells.x,cells.y))*.18*strength;
	} else if(type>=2 && type<=6){
		base*=seam*(.92+.13*variance);
		base=mix(base,vec3(.525,.398,.269),smoothstep(.244,.39,decal.r)*.83);
		metal = type==2?.69:.31+variance*.143;
	}
	base*=surface;
	vec2 bump=texture(grain,p*.32).rg*2.-1.;
	vec3 axis = an.y>.62?vec3(1.,0.,0.):(an.x>an.z?vec3(0.,0.,1.):vec3(1.,0.,0.));
	vec3 tang = normalize(mat3(MODEL_MATRIX)*axis);
	vec3 sun = normalize(sun_dir);
	vec3 v=normalize(sight);
	if(type!=7) n=normalize(n+(tang*bump.x+cross(n,tang)*bump.y)*.61);
	vec3 refl=reflect(-v,n);
	float ndv = max(0.,dot(n,v));
	float rim = pow(1.-ndv,3.);
	float shade = max(0.,dot(n,sun));
	float glint = max(0.,dot(refl,sun));
	float top = max(n.y,0.);
	vec3 earth_axis=normalize(vec3(.74,-1.22,.62));
	float earth = max(0.,dot(n,earth_axis));
	float occ = clamp(UV.y,.135,1.);
	vec3 bounce = vec3(.164,.225,.313)*(.55+.41*top)+vec3(.127,.26,.427)*earth;
	bounce+=vec3(.171,.131,.092)*dock_light*(.55+.45*abs(n.x));
	vec3 key = sun_tint*pow(shade,.69)*(.96-.21*dock_light);
	vec3 coated = base*(key+bounce);
	vec3 specular = (pow(glint,24.)*.58+pow(glint,151.)*1.84)*metal*sun_tint*surface;
	float planet = smoothstep(.477,.59,dot(refl,earth_axis));
	vec3 mirror = mix(vec3(.055,.076,.106),vec3(.275,.531,.851),planet);
	if(dock_light>.01){
		vec2 uv = vec2(.5-atan(refl.x,refl.z)/TAU,.5-asin(clamp(refl.y,-1.,1.))/PI);
		vec3 panel = textureLod(interior,uv,type==7?1.2:3.5).rgb;
		float strip = smoothstep(.2,.28,refl.y)*(1.-smoothstep(.35,.42,refl.y));
		mirror+=panel*.81+strip*vec3(.61,.47,.32);
		specular+=vec3(1.,.69,.412)*metal*.68*pow(max(0.,dot(refl,normalize(vec3(.918,.366,-.031)))),42.);
	}
	specular+=mirror*(rim*.695+.135)*(metal+.17);
	if(type==7) specular+=mirror*(.496+.28*rim);
	coated=(coated+specular)*(.15+.85*occ);
	coated += rim*vec3(.107,.178,.265)*occ;
	coated *= exposure;
	coated += vec3(.835,.169,.049)*warning*(rim+.17);
	if(type>=8 && type<=11){
		coated = base;
		if(type==9 && hot>.5) coated=vec3(.874,.995,1.);
	}
	ALBEDO = mix(coated,vec3(.085,.116,.172),smoothstep(66.,870.,across)*.62);
}
