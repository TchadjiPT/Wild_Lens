shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_disable;
uniform bool use_normal_map = false;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 wind_dir = vec3(0.73, 0.0, 0.68);
uniform float wind_strength = 0.14;
uniform float wetness : hint_range(0.0, 1.0) = 0.08;
uniform float alpha_scissor = 0.42;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_pos = wp;
	float sway_w = COLOR.r;
	float phase = wp.x * 0.48 + wp.z * 0.43 + TIME * 2.15;
	float flutter = sin(phase * 1.7 + VERTEX.x * 3.0) * 0.35 + sin(phase) * 0.65;
	vec2 w_xz = normalize(wind_dir.xz + vec2(0.001));
	float disp = flutter * wind_strength * sway_w;
	VERTEX.x += w_xz.x * disp;
	VERTEX.z += w_xz.y * disp;
	VERTEX.y -= abs(disp) * 0.18;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;

	// Subtle per-world-instance hue/value variation
	float var_n = 0.90 + 0.20 * sin(v_world_pos.x * 0.71 + v_world_pos.z * 0.59);
	vec3 col = tex.rgb * tint_color * var_n * mix(0.62, 1.04, COLOR.g);
	col *= mix(1.0, 0.74, wetness);

	ALBEDO = col;
	BACKLIGHT = col * 0.16;
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.6;
		ROUGHNESS = mix(clamp(texture(roughness_tex, UV).r, 0.35, 0.85), 0.18, wetness);
	} else {
		ROUGHNESS = mix(0.62, 0.20, wetness);
	}
	SPECULAR = mix(0.45, 0.82, wetness);
}
