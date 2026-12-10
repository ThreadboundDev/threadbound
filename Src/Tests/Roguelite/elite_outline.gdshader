shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.34, 0.75, 1.0, 1.0);
uniform float outline_width : hint_range(1.0, 14.0) = 9.0;
varying vec4 sprite_modulate;

void vertex() {
	sprite_modulate = COLOR;
}

void fragment() {
	vec4 sprite = texture(TEXTURE, UV);
	vec2 d = TEXTURE_PIXEL_SIZE * outline_width;
	float neighbor = texture(TEXTURE, UV + vec2(d.x, 0.0)).a;
	neighbor = max(neighbor, texture(TEXTURE, UV - vec2(d.x, 0.0)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(0.0, d.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV - vec2(0.0, d.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + d).a);
	neighbor = max(neighbor, texture(TEXTURE, UV - d).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(d.x, -d.y)).a);
	neighbor = max(neighbor, texture(TEXTURE, UV + vec2(-d.x, d.y)).a);
	float rim = max(neighbor - sprite.a, 0.0) * outline_color.a;
	float alpha = sprite.a + rim;
	vec3 color = mix(outline_color.rgb, sprite.rgb, sprite.a / max(alpha, 0.001));
	COLOR = vec4(color, alpha) * sprite_modulate;
}
