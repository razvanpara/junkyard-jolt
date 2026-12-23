shader_type canvas_item;
// Expanding magnetic ring: bends the picture behind it and adds a crackling electric rim.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Fades by time, not by size: the front should still be bright when it reaches the rim.
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec3 core_color : source_color = vec3(0.85, 1.0, 1.0);
uniform vec3 rim_color : source_color = vec3(0.2, 0.85, 1.0);
uniform float refraction = 0.03;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float dist = length(centered);
	float angle = atan(centered.y, centered.x);
	float crackle = sin(angle * 9.0 + progress * 24.0) * 0.012 + sin(angle * 23.0 - progress * 41.0) * 0.01;
	float radius = progress * 0.88 + crackle;
	float width = mix(0.26, 0.12, progress);
	float ring = smoothstep(width, 0.0, abs(dist - radius));
	float core = smoothstep(width * 0.42, width * 0.2, abs(dist - radius));
	float inside = step(dist, radius);
	float trail = smoothstep(radius - 0.65, radius, dist) * inside * 0.55;

	vec2 direction = dist > 0.001 ? centered / dist : vec2(0.0);
	vec3 bent = texture(screen, SCREEN_UV - direction * vec2(1.0, -1.0) * ring * refraction * fade).rgb;
	float glow = clamp((ring + trail + inside * 0.1) * fade, 0.0, 1.0);
	vec3 color = mix(bent, rim_color, glow);
	color = mix(color, core_color, core * fade);
	COLOR = vec4(color, step(dist, 1.0) * clamp(ring * 3.0 + inside, 0.0, 1.0));
}
