shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 fill_color : source_color = vec4(1.0, 0.984, 0.941, 1.0);
uniform vec4 border_color : source_color = vec4(0.078, 0.118, 0.180, 1.0);
uniform float box_aspect : hint_range(0.5, 6.0) = 2.2;
uniform float corner_radius : hint_range(0.02, 0.35) = 0.16;
uniform float border_thickness : hint_range(0.005, 0.10) = 0.045;

void vertex() {
	vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), 0.0, 0.0);
	vec3 sy = vec3(0.0, length(MODEL_MATRIX[1].xyz), 0.0);
	vec3 sz = vec3(0.0, 0.0, length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(sx, 0.0), vec4(sy, 0.0), vec4(sz, 0.0), MODEL_MATRIX[3]);
}

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_triangle_down(vec2 p, float half_w, float height) {
	// Top base at y = 0, pointing down to (0, height)
	p.x = abs(p.x);
	vec2 a = vec2(half_w, 0.0);
	vec2 b = vec2(0.0, height);
	vec2 ba = b - a;
	vec2 pa = p - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	float dist_edge = length(pa - ba * h);
	if (p.y < 0.0 && p.x <= half_w) {
		return p.y;
	}
	float cross_val = ba.x * pa.y - ba.y * pa.x;
	return (p.y >= 0.0 && cross_val <= 0.0) ? -dist_edge : dist_edge;
}

void fragment() {
	// Map UV.x in [0,1] -> [-aspect*0.5, aspect*0.5], UV.y in [0,1] (top=0, bottom=1)
	// Box occupies y in [0.06, 0.78], center y = 0.42, half_h = 0.36
	vec2 p = vec2((UV.x - 0.5) * box_aspect, UV.y - 0.42);
	vec2 box_half = vec2(box_aspect * 0.5 - border_thickness * 1.6, 0.36 - border_thickness * 1.2);
	float r = min(corner_radius, min(box_half.x, box_half.y) * 0.9);
	float d_box = sd_round_box(p, box_half, r);
	vec2 tp = vec2(p.x, p.y - (box_half.y - border_thickness * 0.5));
	float d_tail = sd_triangle_down(tp, 0.14, 0.21);
	float d = min(d_box, d_tail);

	float aa = 0.015;
	float alpha_outer = 1.0 - smoothstep(border_thickness - aa, border_thickness + aa, d);
	if (alpha_outer <= 0.01) {
		discard;
	}
	float fill_mask = 1.0 - smoothstep(-aa, aa, d);
	vec3 col = mix(border_color.rgb, fill_color.rgb, fill_mask);
	ALBEDO = col;
	ALPHA = alpha_outer;
}
