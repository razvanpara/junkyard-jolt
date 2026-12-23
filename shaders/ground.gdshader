shader_type canvas_item;
// Tiles the sand texture and mixes in soft-edged patches of rust, grime and coolant.

uniform sampler2D tile : repeat_enable, filter_linear;
uniform vec2 size_px = vec2(1360.0, 800.0);
uniform vec3 base_tint : source_color = vec3(0.62, 0.53, 0.62);
uniform vec3 rust_tint : source_color = vec3(0.72, 0.47, 0.42);
uniform vec3 grime_tint : source_color = vec3(0.45, 0.42, 0.56);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.3 + 7.0) * 0.28 + noise(p * 5.1 + 3.0) * 0.12; }

void fragment() {
	vec2 px = UV * size_px;
	vec3 ground = texture(tile, px / 128.0).rgb;
	vec3 tint = base_tint;
	tint = mix(tint, rust_tint, smoothstep(0.55, 0.575, fbm(px / 190.0)));
	tint = mix(tint, grime_tint, smoothstep(0.58, 0.605, fbm(px / 150.0 + 31.0)));
	float vignette = smoothstep(0.45, 0.85, length((UV - 0.5) * vec2(1.15, 1.25)));
	COLOR = vec4(ground * tint * (1.0 - vignette * 0.35), 1.0);
}
