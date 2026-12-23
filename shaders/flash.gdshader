shader_type canvas_item;
// Tints a sprite toward a flat colour. Used for hit flashes and stun.

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Turns the colour wheel, for paint jobs. Greys stay grey.
uniform float hue = 0.0;

void fragment() {
	if (hue != 0.0) {
		vec3 axis = vec3(0.57735);
		float angle = hue * 6.28318;
		COLOR.rgb = clamp(COLOR.rgb * cos(angle) + cross(axis, COLOR.rgb) * sin(angle) + axis * dot(axis, COLOR.rgb) * (1.0 - cos(angle)), 0.0, 1.0);
	}
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, amount);
}
