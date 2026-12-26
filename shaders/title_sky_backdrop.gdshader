shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

// Compatibility-safe (OpenGL 3.3) vibrant sunlit sky dome for TitleStage.
// Smooth gradient: royal-cerulean zenith (#1E508A) -> crisp sky blue (#4B93D4)
// -> soft warm apricot-cream horizon glow (#F9D8AE) concentrated behind the right-side globe.

uniform vec3 zenith_color : source_color = vec3(0.118, 0.314, 0.541);       // #1E508A
uniform vec3 mid_sky_color : source_color = vec3(0.294, 0.576, 0.831);      // #4B93D4
uniform vec3 horizon_glow_color : source_color = vec3(0.976, 0.847, 0.682); // #F9D8AE
uniform vec3 lower_sky_color : source_color = vec3(0.220, 0.467, 0.725);    // crisp airy lower blue
uniform vec3 sun_dir = vec3(0.42, 0.14, -0.89);

varying vec3 v_world_dir;

void vertex() {
	v_world_dir = normalize(VERTEX);
}

void fragment() {
	vec3 dir = normalize(v_world_dir);
	float y = dir.y;

	// Crisp sky blue rising smoothly into royal cerulean zenith
	float up_t = clamp(y * 1.45, 0.0, 1.0);
	vec3 sky = mix(mid_sky_color, zenith_color, smoothstep(0.06, 0.78, up_t));

	// Warm sunlit apricot-cream glow hugging the horizon directly behind the right-side globe
	float horizon_band = exp(-pow((y - 0.02) * 3.4, 2.0));
	float right_align = clamp(dot(dir, normalize(sun_dir)) * 0.5 + 0.5, 0.0, 1.0);
	float sun_bloom = pow(max(0.0, dot(dir, normalize(sun_dir))), 6.0);
	float glow_mix = clamp(horizon_band * (0.28 + 0.72 * pow(right_align, 2.0)) + sun_bloom * 0.42, 0.0, 0.90);
	sky = mix(sky, horizon_glow_color, glow_mix);

	// Clean airy blue below horizon (zero muddy beige or dark grey slab!)
	float down_t = clamp(-y * 1.85, 0.0, 1.0);
	sky = mix(sky, lower_sky_color, smoothstep(0.02, 0.85, down_t));

	ALBEDO = sky;
}
