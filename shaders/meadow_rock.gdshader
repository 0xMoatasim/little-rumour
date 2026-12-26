shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 meadow_light : source_color = vec3(0.365, 0.561, 0.267); // #5D8F44
uniform vec3 meadow_dark : source_color = vec3(0.243, 0.412, 0.196);  // #3E6932
uniform vec3 rock_light : source_color = vec3(0.471, 0.439, 0.400);   // #787066
uniform vec3 rock_dark : source_color = vec3(0.329, 0.302, 0.271);    // #544D45
uniform vec3 snow_color : source_color = vec3(0.839, 0.878, 0.922);   // #D6E0EB
uniform float snow_start_height = 40.0;
uniform float roughness_val : hint_range(0.6, 1.0) = 0.90;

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
	float n1 = noise2d(v_world_pos.xz * 0.08);
	float n2 = noise2d(v_world_pos.xz * 0.28);
	float patch = n1 * 0.65 + n2 * 0.35;

	vec3 grass = mix(meadow_dark, meadow_light, patch);
	vec3 rock = mix(rock_dark, rock_light, patch);

	// Blend meadow onto flatter tops and rugged rock onto steeper slopes
	float slope = clamp(v_world_normal.y, 0.0, 1.0);
	float grass_mask = smoothstep(0.64, 0.86, slope + (patch - 0.5) * 0.08);
	vec3 col = mix(rock, grass, grass_mask);

	// Optional snow line for tall alpine ridges
	if (snow_start_height < 900.0) {
		float snow_h = smoothstep(snow_start_height - 5.0, snow_start_height + 6.0, v_world_pos.y + patch * 4.0);
		float snow_slope = smoothstep(0.42, 0.72, slope);
		col = mix(col, snow_color, snow_h * snow_slope);
	}

	ALBEDO = col;
	ROUGHNESS = roughness_val;
	SPECULAR = 0.10;
}
