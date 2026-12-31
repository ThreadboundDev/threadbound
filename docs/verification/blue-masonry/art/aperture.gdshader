shader_type canvas_item;
render_mode unshaded;

// A shallow, edge-on aperture set into a stepped bronze collar. Keep the
// original engraving and knotwork from the first cell of the portal sheet.
uniform sampler2D carving : source_color, filter_linear_mipmap;
uniform sampler2D trim : source_color, filter_linear_mipmap;
uniform float phase = 0.;
uniform float radius = 135.;

void fragment() {
	vec2 p = UV * vec2(180.,400.) - vec2(90.,200.);
	float beat = .5 + .5*sin(TIME*3.25+phase);
	float y = p.y/radius;
	float end = abs(p.y)-radius;
	float lip = 1.-min(y*y,1.);
	float span = 23.+11.*lip;
	float d = max(abs(p.x+6.)-span,end-4.);
	d = max(d,abs(p.x+6.)+end-11.);
	float aa = clamp(fwidth(d),.5,2.);
	float alpha = 1.-smoothstep(-aa,aa,d);
	vec3 ink = vec3(.075,.041,.036);
	vec3 metal = vec3(.36,.19,.075);
	vec3 bright = vec3(.96,.69,.31);
	float light = .5+.5*sin(p.y*.029+1.);
	vec3 col = ink;
	if (d < -2.) col = mix(metal,bright,.18+.65*light);
	if (d < -5.) col = mix(ink,metal,.55+.34*cos(p.y*.07));
	// Match the stone rail on each side of the socket. Two inset ribs
	// and the fluted shadow between them give the aperture depth.
	float rim = p.x + 6. + span;
	vec3 rail = texture(trim,vec2(.5+.45*y,clamp((rim-4.)/16.,.0,1.))).rgb;
	if (rim>4. && rim<18. && d < -4.) col = rail*vec3(.95,.87,.76);
	if (rim>18. && d < -9.) col = ink;
	if (rim>20. && rim<23. && d < -10.) col = mix(metal,bright,light*.6);
	if (abs(abs(p.y)-radius*.49)<4. && rim<33. && d < -1.) {
		col = abs(abs(p.y)-radius*.49)>2. ? ink : bright*.76;
	}
	// Compress the original face to a quarter-view. The dark recess and
	// outer bevel stay steady while the light moves out into the library.
	vec2 uv = (p-vec2(8.,0.))/vec2(114.,radius*2.93)+vec2(.496,.496);
	float frame = mod(TIME*8. + phase,12.);
	float next = mod(floor(frame)+1.,12.);
	vec2 tile = vec2(mod(floor(frame),6.),floor(frame/6.));
	vec2 other = vec2(mod(next,6.),floor(next/6.));
	uv = clamp(uv,.005,.995);
	vec4 gem = mix(texture(carving,(tile+uv)/vec2(6.,2.)),
		texture(carving,(other+uv)/vec2(6.,2.)),smoothstep(.1,.9,fract(frame)));
	float cut = smoothstep(-19.,-12.,p.x)*(1.-smoothstep(28.,33.,p.x))*(1.-smoothstep(.97,1.05,abs(y)));
	float enamel = gem.a * cut;
	col = mix(col,gem.rgb*vec3(.95,.77,.66),enamel);
	alpha = max(alpha,enamel);
	float lens = length(vec2((p.x-8.)/17.,y/.76));
	col = mix(col,vec3(1.,.96,.65),(.36+beat*.48)*(1.-smoothstep(.08,1.,lens)));
	// Riveted end caps key the rim into the brass line at both ends.
	vec2 q = vec2(p.x+5.,abs(p.y)-radius+3.);
	float cap = max(abs(q.x)-23.,abs(q.y)-11.);
	cap = max(cap,abs(q.x)+abs(q.y)-28.);
	if (cap<0.) {
		alpha = 1.;
		col = cap > -2. ? ink : mix(metal,bright,.48-.044*q.y);
		if (cap < -5.) col *= (.50+.34*light);
		float rivet = length(q);
		if (rivet<6.5) col = ink;
		if (rivet<4.6) col = mix(metal,bright,.64-.093*q.y);
	}
	COLOR = vec4(col,alpha);
}
