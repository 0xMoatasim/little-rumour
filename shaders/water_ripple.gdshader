shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 water_shallow : source_color = vec3(0.337, 0.620, 0.745); // #569EBE
uniform vec3 water_deep : source_color = vec3(0.231, 0.478, 0.588);    // #3B7A96
uniform vec3 water_foam : source_color = vec3(0.839, 0.933, 0.969);    // #D6EEF7
uniform float alpha_val : hint_range(0.3, 1.0) = 0.92;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float r = length(v_local_pos.xz);
	float ripple = sin(r * 10.0 - TIME * 4.0) * 0.5 + 0.5;
	float ripple2 = sin(r * 17.0 - TIME * 5.6 + 1.4) * 0.5 + 0.5;
	float foam_ring = smoothstep(0.82, 0.98, ripple * 0.65 + ripple2 * 0.35);
	float center_splash = smoothstep(1.20, 0.45, r) * 0.42;
	float rim_foam = smoothstep(2.70, 2.98, r) * 0.35;
	float foam = clamp(foam_ring * 0.28 + center_splash + rim_foam, 0.0, 1.0);

	vec3 water_col = mix(water_shallow, water_deep, clamp(r / 3.0, 0.0, 1.0) * 0.65);
	ALBEDO = mix(water_col, water_foam, foam);
	ROUGHNESS = mix(0.26, 0.45, foam);
	SPECULAR = 0.22;
	ALPHA = alpha_val;
}
