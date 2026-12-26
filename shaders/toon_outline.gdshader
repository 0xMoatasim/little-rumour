shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.106, 0.133, 0.220, 1.0);
uniform float outline_width : hint_range(0.002, 0.08) = 0.022;
uniform float wind_sway_strength : hint_range(0.0, 0.25) = 0.0;
uniform float wind_speed : hint_range(0.0, 20.0) = 8.5;

void vertex() {
	if (wind_sway_strength > 0.0001) {
		float tail_weight = clamp(VERTEX.z * 2.5 + 0.5, 0.0, 1.0);
		float wave = sin(TIME * wind_speed + VERTEX.z * 9.0 + VERTEX.x * 4.0);
		VERTEX.x += wave * wind_sway_strength * tail_weight;
		VERTEX.y += cos(TIME * wind_speed * 1.3 + VERTEX.z * 7.0) * (wind_sway_strength * 0.45) * tail_weight;
	}
	vec3 dir = normalize(mix(NORMAL, normalize(VERTEX + vec3(0.0001)), 0.18));
	VERTEX += dir * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
