shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.06, 0.19, 0.29);
uniform vec3 shallow_color : source_color = vec3(0.11, 0.34, 0.44);
uniform vec3 reflection_gold : source_color = vec3(0.98, 0.68, 0.28);
uniform vec3 moon_tint : source_color = vec3(0.64, 0.78, 0.96);
uniform float wave_speed = 1.1;

void vertex() {
	float w1 = sin(VERTEX.x * 0.12 + TIME * wave_speed) * 0.08;
	float w2 = cos(VERTEX.z * 0.15 + TIME * wave_speed * 0.85) * 0.07;
	VERTEX.y += w1 + w2;
}

void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d_harbor = length(world_pos.xz - vec2(0.0, 2.0));
	float shallow_mask = clamp(1.0 - d_harbor / 95.0, 0.0, 1.0);

	float r1 = sin(world_pos.x * 0.55 + world_pos.z * 0.22 + TIME * 1.45);
	float r2 = cos(world_pos.z * 0.68 - world_pos.x * 0.18 + TIME * 1.18);
	float shimmer = smoothstep(0.62, 0.96, 0.5 + 0.5 * (r1 * r2));

	// Golden sunset reflection band toward the north horizon (-Z)
	float sun_path = exp(-pow(world_pos.x * 0.025, 2.0)) * smoothstep(20.0, -140.0, world_pos.z);
	// Warm lantern glow near the promenade piers
	float pier_glow = exp(-pow(length(world_pos.xz - vec2(0.0, 12.0)) * 0.028, 2.0));

	vec3 base_col = mix(deep_color, shallow_color, shallow_mask * 0.85);
	base_col += reflection_gold * shimmer * (sun_path * 0.58 + pier_glow * 0.34);
	base_col += moon_tint * shimmer * 0.09;

	ALBEDO = base_col;
	ROUGHNESS = 0.24;
	METALLIC = 0.18;
}
