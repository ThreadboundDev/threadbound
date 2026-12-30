shader_type canvas_item;
render_mode unshaded, blend_add;

// Local +X points from the mount into the room, including floor and ceiling.
uniform bool garden = false;
uniform float power = 0.;
uniform float phase = 0.;
uniform float radius = 135.;

void fragment() {
	vec2 p = UV * vec2(480.,520.) - vec2(130.,260.);
	float beat = .5 + .5 * sin(TIME * 3.25 + phase);
	float x = max(0.,p.x);
	float across = p.y / radius;
	float fade = 1. - smoothstep(180.,325.,x);
	float haze = exp(-abs(p.x)*.013 - 1.6*across*across);
	float shine;
	vec3 dye;
	if (garden) {
		float lens = length((p-vec2(40.,0.))/vec2(55.,74.));
		shine = exp(-lens*lens) * (.08+.12*beat+power*.60) + haze*(.04+power*.25);
		dye = vec3(.10,.67,1.);
	} else {
		float r = across / (1.+x*.0024);
		float cast = exp(-x / (68.+beat*46.) - r*r*1.6);
		float rays = .63+.13*sin(18.*r+TIME)+.07*sin(42.*r-TIME*.75)+.04*cos(83.*r+TIME);
		float wave = fract(TIME*.49 + phase);
		float dist = x - 25. - wave*175. + 48.*across*across;
		float front = exp(-dist*dist*.004-2.8*across*across)*sin(wave*3.14159);
		shine = .22*haze + smoothstep(-18.,25.,p.x)*(cast*rays*(.56+.53*beat)+.15*front);
		// Fine flecks of light peel away from the aperture.
		for (int j=0; j<9; j++) {
			float k = float(j);
			float t = fract(TIME*(.31+.06*cos(k*22.))+k*.361+phase);
			vec2 q = p-vec2(25.+t*(110.+80.*sin(k*7.)),radius*.8*sin(k*2.7)+12.*sin(6.*t+k));
			shine += (1.-smoothstep(0.,3.3,abs(q.x)*.52+abs(q.y)))*sin(3.14159*t)*.87;
		}
		dye = mix(vec3(1.,.52,.095),vec3(1.,.90,.47),.5*beat);
	}
	COLOR = vec4(dye,shine*fade*smoothstep(-130.,-50.,p.x)*(1.-smoothstep(192.,259.,abs(p.y))));
}
