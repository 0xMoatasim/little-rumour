shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fill_color : source_color = vec3(0.22, 0.78, 1.0);
uniform vec3 warn_color : source_color = vec3(1.0, 0.38, 0.28);

void fragment() {
	vec2 c = UV - vec2(0.5);
	float dist = length(c);
	float ring_mask = (1.0 - smoothstep(0.45, 0.49, dist)) * smoothstep(0.32, 0.36, dist);
	float raw_ang = atan(c.y, c.x) + 3.14159265;
	float ang = raw_ang / 6.2831853;
	float arc = step(ang, progress);
	// Colorblind-safe shape cue: dashed/striped border when alerted vs smooth rim when calm
	float alerted = step(0.25, progress);
	float dash = step(0.0, sin(raw_ang * 14.0 + TIME * 6.0));
	float pattern = mix(1.0, 0.35 + dash * 0.65, alerted);
	vec3 col = mix(fill_color, warn_color, clamp(progress * 1.15 - 0.15, 0.0, 1.0));
	float alpha = ring_mask * pattern * (0.24 + arc * 0.72);
	ALBEDO = col;
	ALPHA = alpha;
}
