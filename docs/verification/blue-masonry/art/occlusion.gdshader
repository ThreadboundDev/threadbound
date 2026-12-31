shader_type canvas_item;
render_mode unshaded;

// The actor and occluder keep their own transforms and atlas crops.
// No screen copy, second animation or readback of the doll viewport.
uniform sampler2D cover : filter_linear, repeat_disable;
uniform vec4 bounds;
uniform vec4 crop;
uniform vec4 ink : source_color;
uniform vec2 step_uv;
uniform float strength = 1.;
varying vec2 local;

void vertex() {
	vec2 world = (MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
	local = (world-bounds.xy)/bounds.zw;
}

void fragment() {
	if (any(lessThan(local,vec2(0.))) || any(greaterThan(local,vec2(1.)))) discard;
	float occlusion = texture(cover,crop.xy + local*crop.zw).a * strength;
	float center = COLOR.a;
	if (occlusion < .08 || center < .05) discard;
	float interior = 1.;
	for (int i = 0; i < 8; i++) {
		float a = float(i)*.785398;
		interior = min(interior, texture(TEXTURE,UV+step_uv*vec2(cos(a),sin(a))).a);
	}
	COLOR = vec4(ink.rgb,occlusion*center*mix(.98,.27,smoothstep(.1,.9,interior)));
}
