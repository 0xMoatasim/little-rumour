shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 ribbon_color : source_color = vec3(0.96, 0.97, 1.0);
uniform float base_alpha : hint_range(0.0, 1.0) = 0.42;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float scroll_speed : hint_range(0.1, 4.0) = 0.75;
uniform float dash_repeat : hint_range(1.0, 10.0) = 3.5;

void fragment() {
	float end_fade = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);
	float edge_fade = sin(clamp(UV.y, 0.0, 1.0) * 3.14159265);
	float stream = smoothstep(0.18, 0.78, sin((UV.x * dash_repeat - TIME * scroll_speed) * 6.2831853) * 0.5 + 0.5);

	ALBEDO = ribbon_color;
	ALPHA = end_fade * edge_fade * (0.25 + 0.75 * stream) * base_alpha * fade_alpha;
}
