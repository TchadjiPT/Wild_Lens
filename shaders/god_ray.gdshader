shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec3 ray_color : source_color = vec3(1.0, 0.88, 0.62);
uniform float ray_intensity : hint_range(0.0, 1.0) = 0.14;

void fragment() {
	float v_fade = sin(UV.y * 3.14159265);
	v_fade = pow(clamp(v_fade, 0.0, 1.0), 1.3);
	float edge_fade = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.6);
	float shimmer = 0.75 + 0.25 * sin(UV.x * 12.0 + TIME * 0.45) * cos(UV.y * 5.0 - TIME * 0.3);
	float alpha = v_fade * edge_fade * shimmer * ray_intensity;
	ALBEDO = ray_color * alpha;
	ALPHA = alpha;
}
