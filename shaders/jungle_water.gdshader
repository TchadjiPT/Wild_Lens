shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D water_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.14, 0.20, 0.13);
uniform vec3 deep_color : source_color = vec3(0.02, 0.08, 0.07);
uniform vec3 sky_reflect_color : source_color = vec3(0.42, 0.56, 0.54);
uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float depth = clamp(COLOR.r, 0.0, 1.0);
	vec2 flow = (COLOR.gb * 2.0 - 1.0) * 0.045;

	vec2 uv1 = UV * 3.4 + TIME * (flow + vec2(0.015, 0.025));
	vec2 uv2 = UV * 5.2 - TIME * (flow * 0.7 - vec2(0.020, -0.016));

	vec3 n1 = texture(water_normal, uv1).rgb;
	vec3 n2 = texture(water_normal, uv2).rgb;
	vec3 n_mix = normalize(n1 * 0.55 + n2 * 0.45);

	if (rain_intensity > 0.02) {
		vec2 uv_rain = UV * 10.5 + vec2(floor(TIME * 6.0) * 0.37, floor(TIME * 5.0) * 0.29);
		vec3 n_rain = texture(water_normal, uv_rain).rgb;
		n_mix = normalize(mix(n_mix, n_rain, rain_intensity * 0.48));
	}

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 4.5);

	vec3 water_tint = mix(shallow_color, deep_color, smoothstep(0.05, 0.52, depth));
	vec3 col = mix(water_tint, sky_reflect_color, fresnel * 0.48);

	float foam_band = smoothstep(0.08, 0.012, depth) * (0.35 + 0.25 * sin(TIME * 2.4 + UV.x * 42.0 + UV.y * 38.0));
	col = mix(col, vec3(0.72, 0.78, 0.72), clamp(foam_band * 0.42, 0.0, 0.45));

	ALBEDO = col;
	NORMAL_MAP = n_mix;
	NORMAL_MAP_DEPTH = mix(0.85, 1.15, rain_intensity);
	ROUGHNESS = mix(0.04, 0.11, rain_intensity * 0.5);
	SPECULAR = 0.94;
	METALLIC = 0.08;
	ALPHA = clamp(smoothstep(0.0, 0.16, depth) * 0.52 + depth * 0.40 + fresnel * 0.18, 0.10, 0.92);
}
