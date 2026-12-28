shader_type canvas_item;
// Receive the level's 2D lighting on top of the viewport's 3D surface shading.

uniform float exposure = 1.05;
uniform float contrast = 1.0;
uniform float saturation = 1.06;

uniform bool clip_ground_ink = false;
uniform bool clip_swim_ink = false;
uniform bool clip_swim_terrain = false;
uniform sampler2D terrain_ink : filter_linear, repeat_disable;
uniform vec2 ink_uv_x;
uniform vec2 ink_uv_y;
uniform vec2 ink_uv_origin;
uniform sampler2D terrain_fill : filter_linear, repeat_disable;
uniform vec2 fill_uv_x;
uniform vec2 fill_uv_y;
uniform vec2 fill_uv_origin;

varying vec2 ink_uv;
varying vec2 fill_uv;
varying float ground_offset;

void vertex() {
	if (clip_ground_ink || clip_swim_ink || clip_swim_terrain) {
		vec2 world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		ink_uv = mat2(ink_uv_x, ink_uv_y) * world_position + ink_uv_origin;
		fill_uv = mat2(fill_uv_x, fill_uv_y) * world_position + fill_uv_origin;
		// The composite's land pose registers its origin at the collision sole.
		ground_offset = world_position.y - MODEL_MATRIX[3].y;
	}
}

bool inside_mask(vec2 uv) {
	return all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
}

// Review settings are inert unless enabled by the editor debug controls.
instance uniform float review_width = 0.0;
uniform sampler2D review_atlas : source_color, filter_linear, repeat_disable;
instance uniform vec2 review_origin = vec2(0.0);
instance uniform int review_frame = -1;
instance uniform bool review_pen = false;
instance uniform bool review_thread = false;
uniform vec2 review_hip;
uniform bool review_running = false;

vec4 sample_player(sampler2D live_image, vec2 uv, vec2 size) {
	// The Cycles preview stores trimmed BC7 frames in native camera pixels.
	if (review_frame == -2) {
		vec2 tile = (uv * vec2(1600., 1800.) - review_origin) / size;
		return inside_mask(tile) ? texture(review_atlas, tile) : vec4(0.);
	}
	if (review_frame < 0) {
		return texture(live_image, uv);
	}
	// The baked sheets crop a 400 x 450 quarter-size render at (40, 80).
	vec2 cell = uv * vec2(400., 450.) - vec2(40., 80.);
	if (!inside_mask(cell / vec2(320., 300.))) {
		return vec4(0.);
	}
	vec2 origin = vec2(float(review_frame % 12) * 320., float(review_frame / 12) * 300.);
	return texture(review_atlas, (origin + cell) / size);
}

void fragment() {
	vec2 atlas_size = vec2(textureSize(review_atlas, 0));
	vec4 base = sample_player(TEXTURE, UV, atlas_size);
	vec3 graded = pow(max(base.rgb, vec3(0.0)), vec3(contrast)) * exposure;
	float luminance = dot(graded, vec3(0.2126, 0.7152, 0.0722));
	graded = mix(vec3(luminance), graded, saturation);
	graded = clamp(graded, vec3(0.0), vec3(1.0));
	COLOR = vec4(graded, base.a);
	// Expand the outer alpha contour only. Keep fine interior mesh lines intact.
	vec2 screen_step = fwidth(UV);
	if (review_width > 0.0 && base.a < 0.99) {
		// At close zoom let the line grow with the figure, up to twice its base width.
		float zoom = clamp(4.8 * TEXTURE_PIXEL_SIZE.y / screen_step.y, 1.0, 2.0);
		vec2 radius = screen_step * review_width * zoom;
		float edge = 0.0;
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 0.52359878;
			vec2 delta = vec2(cos(a), sin(a)) * radius;
			// Review pen pressure follows the edge direction. Keep the light
			// side fine and let ink pool on the underside of the figure.
			if (review_pen) {
				float pressure = dot(vec2(cos(a),sin(a)),vec2(.54,-.84));
				delta *= .76+.36*pressure;
			}
			edge = max(edge, sample_player(TEXTURE, UV + delta, atlas_size).a);
		}
		float alpha = base.a + (1.0 - base.a) * edge;
		COLOR = vec4(mix(vec3(.07, .044, .063), graded, base.a / max(alpha, .0001)), alpha);
	}
	if (review_thread && COLOR.a < 0.5) {
		vec2 p = (UV - review_hip) * vec2(400., 450.);
		float u = -p.x / (review_running ? 128. : 88.);
		float wave = u * (review_running ? -12. : 49.) + 9. * u * sin(TIME * 10. - 8. * u);
		if (u > 0. && u < 1. && abs(p.y - wave) < 2.5) {
			COLOR = vec4(1., .46, .16, 1.);
		}
	}
	if ((clip_swim_ink || (clip_ground_ink && ground_offset > -22.0)) && inside_mask(ink_uv)) {
		// Ease the mask in across the boot so overlapping walls leave the body visible.
		float ink_weight = clip_swim_ink ? 1.0 : smoothstep(-22.0, -12.0, ground_offset);
		COLOR.a *= 1.0 - ink_weight * texture(terrain_ink, ink_uv).a;
	}
	if (clip_swim_terrain && inside_mask(fill_uv)) {
		COLOR.a *= 1.0 - texture(terrain_fill, fill_uv).a;
	}
}
