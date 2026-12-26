shader_type canvas_item;

// Compatibility-safe (OpenGL 3.3) radial anime edge speed-lines overlay.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float line_density : hint_range(16.0, 120.0) = 56.0;
uniform float speed : hint_range(1.0, 30.0) = 16.0;
uniform vec4 line_color : source_color = vec4(1.0, 0.96, 0.84, 0.78);

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 centered = UV - vec2(0.5);
		float dist = length(centered) * 1.4142135;
		float angle = atan(centered.y, centered.x);
		float ray_idx = floor((angle + 3.14159265) / 6.2831853 * line_density);
		float rnd = hash11(ray_idx);
		float anim_rnd = hash11(ray_idx + floor(TIME * speed) * 0.37);
		float streak_thresh = mix(0.62, 0.30, intensity);
		float streak = step(streak_thresh, fract(rnd * 7.13 + anim_rnd * 0.65));
		float radial_mask = smoothstep(0.46, 0.96, dist);
		float sub_angle = fract((angle + 3.14159265) / 6.2831853 * line_density);
		float thin = smoothstep(0.18, 0.45, sub_angle) * (1.0 - smoothstep(0.55, 0.82, sub_angle));
		float alpha = streak * radial_mask * thin * intensity * line_color.a;
		COLOR = vec4(line_color.rgb, alpha);
	}
}
