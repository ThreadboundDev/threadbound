shader_type canvas_item;
uniform int region;
uniform sampler2D hall : source_color, filter_linear_mipmap;
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}
void fragment() {
	vec2 frame = SCREEN_UV-.5;
	vec2 center = region == 0 ? vec2(-5450.,-2050.) : (region == 1 ? vec2(-5450.,2150.) : vec2(5220.,3400.));
	vec2 uv = .5 + frame*vec2(.84,.81) + (world-center)*vec2(.000034,.000045);
	vec3 sky = texture(TEXTURE,clamp(uv,.001,.999)).rgb;
	float depth = smoothstep(-1800.,1900.,world.y-center.y);
	if(region == 0) {
		sky = mix(sky,vec3(.42,.18,.22),.15+depth*.15);
	} else if(region == 1) {
		sky = mix(sky,vec3(.32,.2,.14),.12+depth*.29);
	} else {
		sky = mix(sky,vec3(.39,.32,.46),.24);
	}
	sky *= 1.-.38*dot(frame,frame);
	float hub = region == 2 ? 1.-smoothstep(2170.,2570.,world.x) :
		smoothstep(region == 0 ? -3000. : -2850.,-2440.,world.x);
	if(region == 0) { hub *= smoothstep(-1590.,-1180.,world.y); }
	if(hub>0.) {
		vec2 h = .5+frame*vec2(.87,.72)+world*vec2(.000036,.000027);
		vec3 haze = texture(hall,clamp(h,.001,.999)).rgb;
		haze *= mix(vec3(1.,.99,.97),vec3(.57,.51,.58),smoothstep(-3050.,4460.,world.y));
		haze = mix(haze,vec3(.31,.17,.22),.08+.37*dot(frame,frame));
		haze = mix(haze,vec3(.22,.32,.47),smoothstep(1050.,2510.,world.x)*.64);
		sky = mix(sky,haze,hub);
	}
	COLOR = vec4(sky,1.);
}
