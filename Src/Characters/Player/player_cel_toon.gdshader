shader_type spatial;
// Cel look for the live 3D player: flat 3-tone shading driven by one view-space
// light, with a warm rim band on right-facing edges. Keeps the source albedo.
// The light is fixed to the view so the look does not change between scenes.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_tex = true;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
// View space: +x right, +y up, +z toward the camera.
uniform vec3 light_dir = vec3(-0.50, 0.62, 0.60);
uniform float shadow_cut = 0.10;
uniform float highlight_cut = 0.68;
uniform float softness = 0.015;
uniform vec3 shadow_tint : source_color = vec3(0.58, 0.62, 0.80);
uniform vec3 light_tint : source_color = vec3(1.07, 1.02, 0.93);
uniform float highlight_lift = 0.10;
uniform float rim_strength = 0.40;
uniform vec3 rim_tint : source_color = vec3(1.0, 0.80, 0.46);

void fragment() {
	vec3 base = use_tex ? texture(albedo_tex, UV).rgb : vec3(1.0);
	base *= tint;
	vec3 n = normalize(NORMAL);
	float ndl = dot(n, normalize(light_dir));
	float shadow_mask = 1.0 - smoothstep(shadow_cut - softness, shadow_cut + softness, ndl);
	float highlight_mask = smoothstep(highlight_cut - softness, highlight_cut + softness, ndl);
	vec3 lit = mix(base, base * shadow_tint, shadow_mask);
	vec3 high = base * light_tint + vec3(highlight_lift) * smoothstep(highlight_cut, 1.0, ndl);
	lit = mix(lit, high, highlight_mask);
	// Warm rim on right-facing edges, as the key light sits to the upper left.
	float rim = smoothstep(0.30, 0.90, n.x) * (1.0 - smoothstep(0.20, 0.75, n.z));
	lit = mix(lit, rim_tint, rim * rim_strength);
	ALBEDO = lit;
	ALPHA = 1.0;
}
