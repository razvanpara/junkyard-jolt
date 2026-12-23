shader_type canvas_item;
// Iris wipe used between screens. openness 1 = fully open, 0 = fully covered.

uniform float openness : hint_range(0.0, 1.0) = 1.0;
uniform vec2 center = vec2(0.5);
uniform float aspect = 1.7778;

void fragment() {
	float dist = length((UV - center) * vec2(aspect, 1.0));
	COLOR.a = smoothstep(openness * 2.1 - 0.012, openness * 2.1, dist + 0.001);
}
