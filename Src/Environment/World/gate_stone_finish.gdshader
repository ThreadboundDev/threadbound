shader_type canvas_item;

uniform float hub_stone_edge : hint_range(0.0, 1.0) = 0.48;
uniform float hub_stone_strength : hint_range(0.0, 1.0) = 0.93;

void fragment() {
	// Tone the slate at the hub edge and keep the warm metal continuous.
	float stone = smoothstep(0.01, 0.085, COLOR.b - COLOR.r);
	float hub = 1.0 - smoothstep(hub_stone_edge - 0.08, hub_stone_edge + 0.08, UV.x);
	float value = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 neutral_stone = value * vec3(1.06, 1.035, 1.0);
	COLOR.rgb = mix(COLOR.rgb, neutral_stone, stone * hub * hub_stone_strength);
}
