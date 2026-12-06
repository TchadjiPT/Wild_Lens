shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_roughness : filter_linear_mipmap, repeat_enable;

uniform sampler2D moss_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_roughness : filter_linear_mipmap, repeat_enable;

uniform float moss_amount : hint_range(0.0, 1.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.08;

varying vec3 v_world_nrm;
varying vec3 v_world_pos;

void vertex() {
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 r_alb = texture(rock_albedo, UV).rgb;
	vec3 r_nrm = texture(rock_normal, UV).rgb;
	float r_rgh = texture(rock_roughness, UV).r;

	vec3 m_alb = texture(moss_albedo, UV * 1.4).rgb;
	vec3 m_nrm = texture(moss_normal, UV * 1.4).rgb;
	float m_rgh = texture(moss_roughness, UV * 1.4).r;

	float edge_n = 0.5 + 0.5 * sin(v_world_pos.x * 2.4 + v_world_pos.z * 2.1);
	float top_mask = smoothstep(0.32, 0.72, v_world_nrm.y + (edge_n - 0.5) * 0.25) * moss_amount;

	vec3 col = mix(r_alb, m_alb, top_mask) * mix(1.0, 0.62, wetness);
	float rough = mix(mix(r_rgh, m_rgh, top_mask), 0.16, wetness * 0.85);

	ALBEDO = col;
	NORMAL_MAP = normalize(mix(r_nrm, m_nrm, top_mask));
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = clamp(rough, 0.14, 0.95);
	SPECULAR = mix(0.45, 0.84, wetness);
}
