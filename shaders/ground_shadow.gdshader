shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 shadow_color : source_color = vec3(0.114, 0.145, 0.200); // #1D2533
uniform float shadow_opacity : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	float falloff = 1.0 - smoothstep(0.20, 0.94, dist);

	ALBEDO = shadow_color;
	ALPHA = falloff * shadow_opacity;
}
