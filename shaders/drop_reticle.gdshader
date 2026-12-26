shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 ring_color : source_color = vec3(0.98, 0.80, 0.22);
uniform float inner_radius : hint_range(0.1, 0.49) = 0.36;
uniform float outer_radius : hint_range(0.2, 0.5) = 0.47;
uniform float ring_alpha : hint_range(0.0, 1.0) = 0.85;
uniform float pulse_speed : hint_range(0.0, 12.0) = 4.5;
uniform float timing_active : hint_range(0.0, 1.0) = 0.0;
uniform float timing_radius : hint_range(0.1, 0.5) = 0.48;
uniform float timing_in_window : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float circle_dist = length(centered);
	// Colorblind-safe shape cue: subtle diamond pulse during Perfect Drop window vs plain circle
	float diamond_dist = (abs(centered.x) + abs(centered.y)) * 0.74;
	float dist = mix(circle_dist, diamond_dist, clamp(timing_in_window, 0.0, 1.0));

	float outer_mask = 1.0 - smoothstep(outer_radius - 0.025, outer_radius + 0.015, dist);
	float inner_mask = smoothstep(inner_radius - 0.025, inner_radius + 0.015, dist);
	float ring = outer_mask * inner_mask;

	// Contracting golden Perfect Drop timing ring when locked on target
	float timing_ring = 0.0;
	if (timing_active > 0.5) {
		float t_out = 1.0 - smoothstep(timing_radius - 0.018, timing_radius + 0.018, dist);
		float t_in = smoothstep(timing_radius - 0.055, timing_radius - 0.018, dist);
		timing_ring = t_out * t_in;
	}

	float center_dot = (1.0 - smoothstep(0.04, 0.09, circle_dist)) * 0.55;
	float pulse = 0.85 + 0.15 * sin(TIME * pulse_speed);

	vec3 perfect_col = vec3(1.0, 0.90, 0.25);
	vec3 final_col = mix(ring_color, perfect_col, clamp(timing_ring + timing_in_window * 0.5, 0.0, 1.0));
	float final_alpha = clamp((ring + center_dot) * ring_alpha * pulse + timing_ring * 0.95, 0.0, 1.0);

	ALBEDO = final_col;
	ALPHA = final_alpha;
}
