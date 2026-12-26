shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 beam_color : source_color = vec3(1.0, 0.88, 0.52);
uniform float beam_alpha : hint_range(0.0, 1.0) = 0.20;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float v_fade = pow(1.0 - clamp(UV.y, 0.0, 1.0), 1.85);
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	float pulse = 0.88 + 0.12 * sin(TIME * 2.6);

	ALBEDO = beam_color;
	ALPHA = v_fade * fres * beam_alpha * pulse * fade_alpha;
}
