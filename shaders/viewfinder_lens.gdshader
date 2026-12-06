shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float focus_quality : hint_range(0.0, 1.0) = 0.75;
uniform float zoom_norm : hint_range(0.0, 1.0) = 0.25;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.38;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	vec2 aspect_c = vec2(centered.x * 1.7777, centered.y);
	float r = length(aspect_c);

	float global_defocus = clamp((0.88 - focus_quality) / 0.65, 0.0, 1.0);
	float periph_bokeh = smoothstep(0.28, 0.82, r) * (0.28 + 0.52 * zoom_norm);
	float blur_amt = max(global_defocus * 0.0045, periph_bokeh * 0.0028);

	vec3 col = texture(screen_tex, uv).rgb;
	if (blur_amt > 0.0003) {
		vec3 acc = col * 0.28;
		acc += texture(screen_tex, uv + vec2(blur_amt, 0.0)).rgb * 0.18;
		acc += texture(screen_tex, uv - vec2(blur_amt, 0.0)).rgb * 0.18;
		acc += texture(screen_tex, uv + vec2(0.0, blur_amt)).rgb * 0.18;
		acc += texture(screen_tex, uv - vec2(0.0, blur_amt)).rgb * 0.18;
		col = acc;
	}

	float vig = 1.0 - smoothstep(0.42, 0.96, r) * vignette_strength;
	COLOR = vec4(col * vig, 1.0);
}
