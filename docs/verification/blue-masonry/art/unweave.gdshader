shader_type canvas_item;
render_mode unshaded;

// The entrance starts at x=0. The lintel is roughly 725 units above the
// lower landing. Sample one embroidered bay, then repeat just the masonry.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 hero;
uniform vec2 threats[12];
uniform int threat_count = 0;
uniform bool masonry = false;
uniform float drop = 0.;
uniform vec3 silk_ink = vec3(.095,.24,.57);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

float seed(float n) {
	return fract(sin(n * 73.49 + .137) * 4371.135);
}

void fragment() {
	vec2 p = UV * vec2(1700., 1560.);
	float x = p.x;
	float h = 1560. - p.y;
	vec2 cloth = vec2(x / 674., (p.y - 549. + drop) / 1011.);
	float distance_to_door = clamp(x / 1220., 0., 1.);
	float t = max(0., progress * 1.31 - distance_to_door * .26);
	float pull = 1490.*t + 560.*pow(t,4.) - 35.;
	float tension = smoothstep(-35., 122., pull);
	// The lower hem parts into bundles, then individual curved warp ends.
	float sweep = 50.*sin(x*.014 - progress*6.) + 24.*sin(x*.033 + progress*7.);
	float hem = pull + sweep*tension;
	float loose = smoothstep(0., 260., hem - h);
	float strand = x + loose*(26.*sin(h*.017 + progress*12. + x*.011) + 11.*cos(h*.025 - progress*9.));
	float bundle = floor(strand / 15.);
	float thread = floor(strand / 3.);
	float fibre = seed(thread);
	float edge = hem - tension*(seed(bundle)*73. + fibre*100.);
	float tail = edge - h;
	float fray = smoothstep(-12., 60., tail);
	float gilt = step(.84, seed(thread + 12.));
	float tip = (24. + (166. + 98.*gilt)*seed(thread + 9.))*tension;
	float core = 1. - smoothstep(-3., 1., tail);
	float warp = 1. - smoothstep(.10, .46, abs(fract(strand / 3.) - .5) + .17*fray);
	float alpha = max(core, warp * (1. - smoothstep(tip - 8., tip, tail)));
	if (alpha < .005) { discard; }

	// A short tug at the loose edge before the cloth comes apart.
	cloth.y += .038 * tension * smoothstep(-96., 90., tail);
	if (cloth.x > 1.) {
		float bay = mod(x - 674., 326.);
		cloth.x = masonry ? .198 - abs(163. - bay)*.00086 : .225 - abs(163. - bay)*.00092;
	}
	if (cloth.y < 0.) {
		cloth.y = masonry ? .824 + mod(-cloth.y,.049) : .79 + mod(-cloth.y,.10);
	}
	if (cloth.y>1. && masonry) {
		cloth.y = .821 + mod(cloth.y-1.,.06);
	}
	vec3 dye = textureLod(TEXTURE, cloth, .7).rgb * vec3(.86,.86,.96);
	dye *= 1. - .34*smoothstep(615., 1110., x);
	vec3 silk = mix(silk_ink,vec3(1.,.76,.34),gilt);
	float glint = 1.-smoothstep(0., 9., abs(tail - tip + 9.));
	float yarn = smoothstep(-57., 34., tail);
	vec3 rgb = mix(dye, silk*(.63+.65*fibre), yarn);
	rgb += vec3(.56,.72,1.) * .25 * (1. - smoothstep(0., 53., abs(tail))) * tension;
	rgb += vec3(1.,.88,.52)*glint*(.45+.55*gilt);
	// Keep the runner visible even on a dash through the parting strands.
	alpha *= smoothstep(0., 320., p.y);
	alpha *= smoothstep(65., 142., length((world-hero)*vec2(1.,.78)));
	// Nearby attackers also part the cloth before the player crosses.
	for (int i=0; i<threat_count; i++) {
		alpha *= smoothstep(84.,168.,length(world-threats[i]));
	}
	COLOR = vec4(rgb, alpha);
}
