shader_type spatial;
// Keep the doll and its layered clothing in the opaque depth pass.
// Even a constant ALPHA output sends the surfaces through transparent sorting.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = true;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 light_dir = vec3(-0.50, 0.70, 0.52);
uniform vec3 shadow_gain = vec3(0.50, 0.55, 0.69);
uniform vec3 light_gain = vec3(1.58, 1.54, 1.48);

void fragment() {
	vec3 base = tint.rgb;
	if (use_tex) {
		base *= texture(albedo_tex, UV).rgb;
	}
	// Broaden the band transitions on small folds at gameplay scale.
	float facing = dot(normalize(NORMAL), normalize(light_dir));
	float width = clamp(fwidth(facing) * 0.75, 0.055, 0.18);
	float mid = smoothstep(0.04 - width, 0.04 + width, facing);
	float sun = smoothstep(0.66 - width, 0.66 + width, facing);
	vec3 gain = mix(shadow_gain, vec3(1.14, 1.18, 1.23), mid);
	ALBEDO = base * mix(gain, light_gain, sun);
}
