shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// Compatibility-safe (OpenGL 3.3) deceptive-depth stylized Koi Pond water shader.
// Assumes CylinderMesh top disk in local XZ where r=0 is pond center and r=1 is inner coping edge.
uniform vec3 shallow_color : source_color = vec3(0.416, 0.765, 0.863); // #6AC3DC
uniform vec3 mid_color : source_color = vec3(0.184, 0.525, 0.675);     // #2F86AC
uniform vec3 deep_color : source_color = vec3(0.067, 0.227, 0.341);    // #113A57
uniform vec3 foam_color : source_color = vec3(0.929, 0.973, 0.992);    // #EDF8FD
uniform float rim_alpha : hint_range(0.2, 1.0) = 0.50;
uniform float deep_alpha : hint_range(0.2, 1.0) = 0.68;

varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec2 p = v_local_pos.xz;
	float r = clamp(length(p), 0.0, 1.05);

	// Multi-band deceptive depth gradient: shallow cerulean rim -> mid turquoise -> deep teal-indigo core
	vec3 col = mix(deep_color, mid_color, smoothstep(0.18, 0.66, r));
	col = mix(col, shallow_color, smoothstep(0.60, 0.96, r));

	// Subtle animated concentric ripples expanding outward from the Mayor near center
	float ripple_a = sin(r * 26.0 - TIME * 4.2) * 0.5 + 0.5;
	float ripple_b = sin(r * 42.0 - TIME * 6.0 + 1.8) * 0.5 + 0.5;
	float center_mask = 1.0 - smoothstep(0.10, 0.78, r);
	float rings = smoothstep(0.84, 0.97, ripple_a * 0.68 + ripple_b * 0.32) * (0.28 + 0.72 * center_mask);

	// Tight frothy splash collar right around Mayor's chest (r ~ 0.14..0.24)
	float collar_wave = sin(atan(p.y, p.x) * 7.0 + TIME * 5.2) * 0.015;
	float mayor_collar = smoothstep(0.25, 0.17, abs(r - (0.16 + collar_wave))) * (1.0 - smoothstep(0.24, 0.36, r)) * 0.62;

	// Soft stone-edge meniscus foam line right along the coping rim
	float rim_foam = smoothstep(0.90, 0.98, r + sin(atan(p.y, p.x) * 14.0 + TIME * 1.1) * 0.018) * 0.42;

	// Crisp twinkling stylized specular glints across water
	vec2 cell = floor(p * 11.0);
	vec2 f = fract(p * 11.0) - 0.5;
	float h = hash21(cell);
	float twinkle = pow(max(0.0, sin(TIME * (2.6 + h * 3.0) + h * 40.0)), 14.0);
	float dot_mask = smoothstep(0.22, 0.05, length(f)) * step(0.58, h);
	float glints = dot_mask * twinkle * 0.85 * (1.0 - smoothstep(0.88, 1.0, r));

	float foam = clamp(rings * 0.55 + mayor_collar + rim_foam + glints, 0.0, 1.0);
	ALBEDO = mix(col, foam_color, foam);
	ROUGHNESS = mix(0.22, 0.48, foam);
	SPECULAR = mix(0.46, 0.15, foam);

	float base_alpha = mix(deep_alpha, rim_alpha, smoothstep(0.25, 0.92, r));
	ALPHA = clamp(max(base_alpha, foam * 0.88), 0.0, 0.94);
}
