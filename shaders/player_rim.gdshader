shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 albedo_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float rim_power : hint_range(1.0, 8.0) = 2.8;
uniform float rim_intensity : hint_range(0.0, 2.5) = 0.55;
uniform float roughness_amount : hint_range(0.0, 1.0) = 0.55;
uniform float specular_amount : hint_range(0.0, 1.0) = 0.35;

// Optional subtle vertex sway (used on crimson courier scarf tails without per-frame scripts)
uniform float wind_sway_strength : hint_range(0.0, 0.25) = 0.0;
uniform float wind_speed : hint_range(0.0, 20.0) = 8.5;

void vertex() {
	if (wind_sway_strength > 0.0001) {
		float tail_weight = clamp(VERTEX.z * 2.5 + 0.5, 0.0, 1.0);
		float wave = sin(TIME * wind_speed + VERTEX.z * 9.0 + VERTEX.x * 4.0);
		VERTEX.x += wave * wind_sway_strength * tail_weight;
		VERTEX.y += cos(TIME * wind_speed * 1.3 + VERTEX.z * 7.0) * (wind_sway_strength * 0.45) * tail_weight;
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), rim_power);
	vec3 rim = rim_color * fresnel * rim_intensity;

	ALBEDO = clamp(albedo_color + rim * 0.35, vec3(0.0), vec3(1.0));
	ROUGHNESS = roughness_amount;
	SPECULAR = specular_amount;
	EMISSION = rim * 0.65;
}
