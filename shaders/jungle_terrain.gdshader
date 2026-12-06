shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D floor_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_roughness : filter_linear_mipmap, repeat_enable;

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;

uniform sampler2D mud_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_roughness : filter_linear_mipmap, repeat_enable;

uniform sampler2D moss_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_roughness : filter_linear_mipmap, repeat_enable;

uniform float wetness : hint_range(0.0, 1.0) = 0.08;
uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float water_level = -0.35;
uniform vec3 sky_reflect_color : source_color = vec3(0.45, 0.58, 0.56);

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv_main = UV * 2.2;
	float macro_n = 0.5 + 0.5 * sin(v_world_pos.x * 0.11 + 0.4) * cos(v_world_pos.z * 0.13 - 0.7);
	float micro_n = 0.5 + 0.5 * sin(v_world_pos.x * 0.47 - v_world_pos.z * 0.52);

	float w_mud = COLOR.r;
	float w_grass = COLOR.g * (0.85 + 0.15 * macro_n);
	float w_moss = COLOR.b * (0.7 + 0.3 * micro_n);
	float w_floor = max(0.02, 1.0 - max(w_mud, max(w_grass, w_moss)));

	float w_sum = w_floor + w_grass + w_mud + w_moss;
	w_floor /= w_sum;
	w_grass /= w_sum;
	w_mud /= w_sum;
	w_moss /= w_sum;

	vec3 albedo = vec3(0.0);
	vec3 n_blend = vec3(0.0);
	float rough = 0.0;

	if (w_floor > 0.05) {
		albedo += texture(floor_albedo, uv_main).rgb * w_floor;
		n_blend += texture(floor_normal, uv_main).rgb * w_floor;
		rough += texture(floor_roughness, uv_main).r * w_floor;
	}
	if (w_grass > 0.05) {
		vec2 uv_g = uv_main * 1.15;
		albedo += texture(grass_albedo, uv_g).rgb * w_grass;
		n_blend += texture(grass_normal, uv_g).rgb * w_grass;
		rough += texture(grass_roughness, uv_g).r * w_grass;
	}
	if (w_mud > 0.05) {
		vec2 uv_m = uv_main * 1.35;
		albedo += texture(mud_albedo, uv_m).rgb * w_mud;
		n_blend += texture(mud_normal, uv_m).rgb * w_mud;
		rough += texture(mud_roughness, uv_m).r * w_mud;
	}
	if (w_moss > 0.05) {
		vec2 uv_s = uv_main * 1.25;
		albedo += texture(moss_albedo, uv_s).rgb * w_moss;
		n_blend += texture(moss_normal, uv_s).rgb * w_moss;
		rough += texture(moss_roughness, uv_s).r * w_moss;
	}

	albedo *= mix(0.86, 1.08, macro_n * 0.65 + micro_n * 0.35);
	albedo *= mix(0.58, 1.02, COLOR.a);
	n_blend = normalize(max(n_blend, vec3(0.001)));
	rough = clamp(rough, 0.25, 0.96);

	float shore_wet = clamp((water_level + 0.36 - v_world_pos.y) / 0.42, 0.0, 1.0);
	float local_wet = clamp(max(shore_wet, wetness * (0.65 + 0.35 * micro_n)), 0.0, 1.0);

	albedo *= mix(1.0, 0.55, local_wet);
	rough = mix(rough, 0.16, local_wet * 0.84);

	float puddle = 0.0;
	if (wetness > 0.22) {
		// Natural rain puddles on flat/gentle ground depressions when wetness builds up
		float flat_mask = smoothstep(0.82, 0.96, v_world_nrm.y);
		float above_water = smoothstep(water_level + 0.05, water_level + 0.30, v_world_pos.y);
		float puddle_n = 0.5 + 0.5 * sin(v_world_pos.x * 0.42 + cos(v_world_pos.z * 0.37) * 1.4) * cos(v_world_pos.z * 0.48 - sin(v_world_pos.x * 0.31) * 1.2);
		float puddle_thresh = mix(0.98, 0.44, clamp((wetness - 0.24) / 0.65, 0.0, 1.0));
		puddle = smoothstep(puddle_thresh, puddle_thresh + 0.14, puddle_n) * flat_mask * above_water * smoothstep(0.22, 0.44, wetness);

		if (puddle > 0.01) {
			float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			float fresnel = pow(1.0 - ndotv, 3.8);
			albedo = mix(albedo, albedo * 0.52, puddle);
			albedo = mix(albedo, sky_reflect_color * 0.78, fresnel * 0.68 * puddle);

			vec3 puddle_nrm = vec3(0.5, 0.5, 1.0);
			if (rain_intensity > 0.05) {
				float r1 = sin(length(fract(v_world_pos.xz * 1.8) - 0.5) * 42.0 - TIME * 14.0);
				float r2 = cos(length(fract(v_world_pos.xz * 2.3 + vec2(0.37, 0.61)) - 0.5) * 38.0 - TIME * 12.0);
				float rip = (r1 + r2) * 0.04 * rain_intensity;
				puddle_nrm = normalize(vec3(0.5 + rip, 0.5 - rip, 1.0));
			}
			n_blend = normalize(mix(n_blend, puddle_nrm, puddle * 0.92));
			rough = mix(rough, 0.04, puddle);
		}
	}

	ALBEDO = albedo;
	NORMAL_MAP = n_blend;
	NORMAL_MAP_DEPTH = mix(0.85, 0.35, puddle);
	ROUGHNESS = rough;
	SPECULAR = clamp(mix(0.42, 0.85, local_wet) + puddle * 0.12, 0.0, 0.98);
}
