shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// pattern_mode:
// 0 = warm plaster stucco
// 1 = pitched terracotta shingle roofs
// 2 = warm wood grain planks
// 3 = rich grounded foliage canopy
// 4 = carved limestone ashlar blocks
// 5 = warm terracotta square tiles with dark grout
uniform int pattern_mode = 0;
uniform vec3 base_color : source_color = vec3(0.875, 0.784, 0.635);
uniform vec3 accent_color : source_color = vec3(0.745, 0.655, 0.525);
uniform vec2 detail_scale = vec2(6.0, 6.0);
uniform float roughness_val : hint_range(0.5, 1.0) = 0.90;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.34;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 tri_uv = abs(v_world_normal.y) > 0.65
		? v_world_pos.xz
		: (abs(v_world_normal.x) > 0.65 ? v_world_pos.zy : v_world_pos.xy);
	vec2 p = tri_uv * detail_scale * 0.28;

	vec3 col = base_color;
	float rgh = roughness_val;

	if (pattern_mode == 0) {
		float n1 = noise2d(p * 1.4);
		float n2 = noise2d(p * 4.8);
		float blend = (n1 * 0.65 + n2 * 0.35 - 0.5) * pattern_strength;
		col = mix(base_color, accent_color, clamp(0.32 + blend, 0.0, 1.0));
	} else if (pattern_mode == 1) {
		vec2 tuv = p * vec2(1.4, 2.2);
		float row = floor(tuv.y);
		tuv.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(tuv);
		vec2 f = fract(tuv);
		float rnd = hash21(id);
		float scallop = smoothstep(0.08, 0.24, f.y) * smoothstep(0.0, 0.09, f.x) * (1.0 - smoothstep(0.91, 1.0, f.x));
		vec3 tile = mix(base_color, accent_color, rnd * 0.65);
		col = mix(accent_color * 0.68, tile, scallop);
		rgh = mix(0.94, roughness_val, scallop);
	} else if (pattern_mode == 2) {
		vec2 wuv = vec2(p.x * 0.6, p.y * 2.4);
		float plank = floor(wuv.y);
		float seam = smoothstep(0.0, 0.09, fract(wuv.y)) * (1.0 - smoothstep(0.91, 1.0, fract(wuv.y)));
		float grain = sin(wuv.y * 12.0 + noise2d(wuv * 2.5) * 4.5) * 0.5 + 0.5;
		vec3 wood = mix(base_color, accent_color, (grain * 0.55 + hash21(vec2(plank, 3.0)) * 0.35) * pattern_strength);
		col = mix(accent_color * 0.65, wood, seam);
	} else if (pattern_mode == 3) {
		float leaf_noise = noise2d(p * 2.4) * 0.6 + noise2d(p * 6.0) * 0.4;
		float sun_top = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
		col = mix(accent_color, base_color, clamp(sun_top * 0.65 + leaf_noise * 0.40, 0.0, 1.0));
	} else if (pattern_mode == 4) {
		vec2 suv = p * vec2(0.85, 1.35);
		float row = floor(suv.y);
		suv.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(suv);
		vec2 f = fract(suv);
		float mortar = smoothstep(0.0, 0.07, f.x) * (1.0 - smoothstep(0.93, 1.0, f.x))
			* smoothstep(0.0, 0.09, f.y) * (1.0 - smoothstep(0.91, 1.0, f.y));
		vec3 block = mix(base_color, accent_color, hash21(id) * pattern_strength);
		col = mix(accent_color * 0.72, block, mortar);
	} else {
		// Square terracotta / balcony tiles with crisp grout lines
		vec2 b_uv = tri_uv * 1.65;
		vec2 id = floor(b_uv);
		vec2 f = fract(b_uv);
		float grout = smoothstep(0.0, 0.08, f.x) * (1.0 - smoothstep(0.92, 1.0, f.x))
			* smoothstep(0.0, 0.08, f.y) * (1.0 - smoothstep(0.92, 1.0, f.y));
		float vary = 0.92 + hash21(id) * 0.14;
		col = mix(accent_color, base_color * vary, grout);
		rgh = mix(0.95, roughness_val, grout);
	}

	ALBEDO = col;
	ROUGHNESS = rgh;
	SPECULAR = 0.12;
}
