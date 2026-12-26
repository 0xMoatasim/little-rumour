shader_type canvas_item;

// Stylized brass-and-shadow camera-iris / keyhole reveal (original espionage homage — NO gun barrel).
uniform float iris_open : hint_range(0.0, 1.5) = 0.0;
uniform vec2 iris_center = vec2(0.70, 0.50);
uniform float aspect_ratio = 1.7777;
uniform vec3 shadow_color : source_color = vec3(0.05, 0.10, 0.15);
uniform vec3 brass_color : source_color = vec3(0.89, 0.70, 0.30);

void fragment() {
	if (iris_open >= 1.38) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec2 p = UV - iris_center;
		p.x *= aspect_ratio;
		float r = length(p);
		float ang = atan(p.y, p.x);

		// Subtle rotating 6-blade camera shutter scalloping
		float blade_wave = sin(ang * 6.0 + iris_open * 3.8) * 0.012 * clamp(1.0 - iris_open * 0.7, 0.0, 1.0);
		float radius = iris_open * 1.18 + blade_wave;

		// Soft dark midnight-teal shutter outside aperture
		float mask = smoothstep(radius - 0.012, radius + 0.012, r);
		// Concentric stylized brass collar lines right along the iris lip
		float ring1 = smoothstep(0.014, 0.002, abs(r - (radius + 0.008)));
		float ring2 = smoothstep(0.008, 0.001, abs(r - (radius + 0.044))) * 0.65;
		// Subtle tick notches around outer brass dial ring
		float ticks = step(0.86, cos(ang * 24.0)) * smoothstep(0.018, 0.002, abs(r - (radius + 0.072))) * 0.45;

		float fade_out = 1.0 - smoothstep(1.12, 1.38, iris_open);
		vec3 col = mix(shadow_color, brass_color, clamp(ring1 + ring2 + ticks, 0.0, 1.0));
		float alpha = clamp(max(mask, ring1 * 0.95 + ring2 * 0.7 + ticks), 0.0, 1.0) * fade_out;
		COLOR = vec4(col, alpha);
	}
}
