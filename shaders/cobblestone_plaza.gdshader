shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 stone_a : source_color = vec3(0.651, 0.616, 0.557);      // #A69D8E
uniform vec3 stone_b : source_color = vec3(0.576, 0.541, 0.490);      // #938A7D
uniform vec3 ring_stone : source_color = vec3(0.710, 0.675, 0.612);   // warm limestone trim
uniform vec3 accent_mosaic : source_color = vec3(0.710, 0.365, 0.255);// #B55D41 muted terracotta
uniform vec3 curb_slate : source_color = vec3(0.494, 0.475, 0.439);   // #7E7970
uniform vec3 mortar_color : source_color = vec3(0.349, 0.322, 0.282); // #595248
uniform vec2 plaza_center_xz = vec2(0.0, -1.0);
uniform float roughness_val : hint_range(0.5, 1.0) = 0.90;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 rel = v_world_pos.xz - plaza_center_xz;
	float dist = length(rel);
	float angle = atan(rel.y, rel.x);

	// Staggered cobblestone pattern in world meters
	vec2 grid_uv = v_world_pos.xz * 1.35;
	float row = floor(grid_uv.y);
	grid_uv.x += mod(row, 2.0) * 0.5;
	vec2 id = floor(grid_uv);
	vec2 f = fract(grid_uv);

	float rnd = hash21(id);
	vec3 cobble_col = mix(stone_a, stone_b, rnd);

	float bx = smoothstep(0.0, 0.08, f.x) * (1.0 - smoothstep(0.92, 1.0, f.x));
	float by = smoothstep(0.0, 0.09, f.y) * (1.0 - smoothstep(0.91, 1.0, f.y));
	float cobble_mask = bx * by;

	// Radial mosaic rings & cross-avenues around central fountain
	float ring_inner = smoothstep(3.55, 3.72, dist) * (1.0 - smoothstep(5.15, 5.32, dist));
	float ring_mosaic = smoothstep(5.35, 5.45, dist) * (1.0 - smoothstep(5.78, 5.88, dist));
	float ring_outer = smoothstep(8.25, 8.42, dist) * (1.0 - smoothstep(9.45, 9.62, dist));
	float ring_slate = smoothstep(9.64, 9.76, dist) * (1.0 - smoothstep(10.12, 10.24, dist));

	float cross_path = clamp(
		(1.0 - smoothstep(2.1, 2.55, abs(rel.x))) + (1.0 - smoothstep(2.1, 2.55, abs(rel.y))),
		0.0, 1.0
	);

	float radial_seg = fract(angle * 24.0 / 6.2831853);
	float radial_mask = smoothstep(0.0, 0.09, radial_seg) * (1.0 - smoothstep(0.91, 1.0, radial_seg));

	vec3 stone_col = mix(mortar_color, cobble_col, cobble_mask);
	stone_col = mix(stone_col, mix(mortar_color, ring_stone, cobble_mask), cross_path * 0.45);

	float ring_stone_mask = clamp(ring_inner + ring_outer, 0.0, 1.0);
	vec3 radial_col = mix(mortar_color, ring_stone, radial_mask);
	stone_col = mix(stone_col, radial_col, ring_stone_mask * 0.90);
	stone_col = mix(stone_col, accent_mosaic, ring_mosaic * 0.85);
	stone_col = mix(stone_col, curb_slate, ring_slate * 0.85);

	// Subtle linear grain modulation (multiplicative so sRGB->linear stays calibrated)
	float grain = 0.96 + hash21(floor(v_world_pos.xz * 7.0)) * 0.08;
	ALBEDO = stone_col * grain;
	ROUGHNESS = mix(0.95, roughness_val, cobble_mask);
	SPECULAR = 0.12;
}
