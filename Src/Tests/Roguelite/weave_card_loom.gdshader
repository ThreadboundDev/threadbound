shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_texture : source_color, filter_linear, repeat_disable;

uniform vec4 rarity_color : source_color = vec4(1.0, 0.86, 0.64, 1.0);
uniform vec2 card_size = vec2(340.0, 448.0);
uniform float glow_strength = 0.42;
uniform float highlight = 0.0;
uniform float focus_highlight = 0.0;

const float GLOW_PADDING = 22.0;

float silhouette(vec2 uv) {
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return 0.0;
	}
	return texture(frame_texture, uv).a;
}

void fragment() {
	vec2 point = UV * (card_size + 2.0 * GLOW_PADDING) - GLOW_PADDING;
	vec2 art_uv = point / card_size;
	vec4 art = texture(TEXTURE, clamp(art_uv, vec2(0.0), vec2(1.0)));
	art.a = silhouette(art_uv);

	float halo = 0.0;
	if (art.a < 0.995) {
		for (int i = 0; i < 16; i++) {
			float angle = float(i) * TAU / 16.0;
			vec2 direction = vec2(cos(angle), sin(angle)) / card_size;
			halo += silhouette(art_uv + direction * 4.0) * 0.070;
			halo += silhouette(art_uv + direction * 8.0) * 0.046;
			halo += silhouette(art_uv + direction * 13.0) * 0.026;
			halo += silhouette(art_uv + direction * 19.0) * 0.012;
		}
	}
	float pulse = 0.88 + 0.12 * sin(TIME * 2.5);
	float glow_alpha = min(1.0, halo * pulse * (glow_strength + highlight + focus_highlight));

	// The thread border follows the inside edge of the cloth.
	vec2 inset = vec2(0.118, 0.102) * card_size;
	vec2 inner = card_size - inset;
	float horizontal = min(abs(point.y - inset.y), abs(point.y - inner.y));
	float vertical = min(abs(point.x - inset.x), abs(point.x - inner.x));
	float x_dash = 1.0 - smoothstep(6.0, 7.4, mod(point.x - inset.x, 9.5));
	float y_dash = 1.0 - smoothstep(6.0, 7.4, mod(point.y - inset.y, 9.5));
	float stitch = 0.0;
	if (point.x >= inset.x && point.x <= inner.x) {
		stitch = max(stitch, (1.0 - smoothstep(0.4, 1.25, horizontal)) * x_dash);
	}
	if (point.y >= inset.y && point.y <= inner.y) {
		stitch = max(stitch, (1.0 - smoothstep(0.4, 1.25, vertical)) * y_dash);
	}
	art.rgb = mix(art.rgb, rarity_color.rgb, stitch * (0.76 + (highlight + focus_highlight) * 0.45));

	float alpha = art.a + glow_alpha * (1.0 - art.a);
	vec3 rgb = (art.rgb * art.a + rarity_color.rgb * glow_alpha * (1.0 - art.a)) / max(alpha, 0.0001);
	COLOR = vec4(rgb, alpha);
}
