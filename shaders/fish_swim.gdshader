shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float swim_speed : hint_range(1.0, 18.0) = 8.5;
uniform float swim_amp : hint_range(0.0, 0.12) = 0.045;

void vertex() {
	// Gentle sinuous fish tail wave along -Z/+Z body axis anchored near the nose
	float tail_factor = clamp((VERTEX.z + 0.18) * 1.8, 0.0, 1.0);
	VERTEX.x += sin(TIME * swim_speed + VERTEX.z * 11.0) * swim_amp * tail_factor;
}
