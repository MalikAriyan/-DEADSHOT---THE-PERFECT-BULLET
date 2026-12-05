shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 screen_size = vec2(720.0, 1080.0);
uniform float scope_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float lens_radius_px = 295.0;

void fragment() {
	vec2 center = screen_size * 0.5;
	vec2 px = SCREEN_UV * screen_size;
	float dist_px = length(px - center);

	if (scope_alpha < 0.05 || dist_px > lens_radius_px) {
		COLOR = vec4(0.0);
	} else {
		vec4 src = texture(screen_tex, SCREEN_UV);
		float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));
		float warm = max(0.0, src.r - src.b);
		float bright_rg = smoothstep(0.75, 1.0, max(src.r, src.g));
		float white_hot = smoothstep(0.84, 0.99, min(src.r, min(src.g, src.b)));
		float heat = clamp(lum * 0.52 + warm * 0.42 + bright_rg * 0.18 + white_hot * 0.35, 0.0, 1.0);

		float scan = 0.96 + 0.04 * sin(px.y * 1.8);
		float vig = 1.0 - smoothstep(lens_radius_px * 0.76, lens_radius_px, dist_px) * 0.25;

		vec3 cold_deep = vec3(0.06, 0.09, 0.34);
		vec3 cold_mid = vec3(0.14, 0.34, 0.78);
		vec3 cold_hi = vec3(0.24, 0.56, 0.92);
		vec3 hot_org = vec3(0.98, 0.36, 0.04);
		vec3 hot_yel = vec3(1.0, 0.86, 0.14);
		vec3 hot_wht = vec3(1.0, 0.99, 0.95);

		vec3 therm = cold_deep;
		if (heat < 0.30) {
			therm = mix(cold_deep, cold_mid, heat / 0.30);
		} else if (heat < 0.56) {
			therm = mix(cold_mid, cold_hi, (heat - 0.30) / 0.26);
		} else if (heat < 0.74) {
			therm = mix(cold_hi, hot_org, (heat - 0.56) / 0.18);
		} else if (heat < 0.90) {
			therm = mix(hot_org, hot_yel, (heat - 0.74) / 0.16);
		} else {
			therm = mix(hot_yel, hot_wht, (heat - 0.90) / 0.10);
		}

		therm *= scan * vig;
		COLOR = vec4(mix(src.rgb, therm, scope_alpha), scope_alpha);
	}
}
