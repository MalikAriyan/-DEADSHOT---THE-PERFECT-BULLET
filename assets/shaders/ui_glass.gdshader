shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec4 tint_color : source_color = vec4(0.03, 0.06, 0.11, 0.68);
uniform float blur_px = 3.5;
uniform float sheen_strength = 0.06;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_px;
	vec3 acc = texture(screen_tex, SCREEN_UV).rgb * 0.20;
	acc += texture(screen_tex, SCREEN_UV + vec2(-px.x, -px.y)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(0.0, -px.y)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(px.x, -px.y)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(-px.x, 0.0)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(-px.x, px.y)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.10;
	acc += texture(screen_tex, SCREEN_UV + vec2(px.x, px.y)).rgb * 0.10;

	vec3 col = mix(acc, tint_color.rgb, tint_color.a);
	float diag = smoothstep(0.32, 0.48, UV.x - UV.y * 0.55) * (1.0 - smoothstep(0.48, 0.66, UV.x - UV.y * 0.55));
	col += vec3(0.75, 0.90, 1.0) * (diag * sheen_strength);
	COLOR = vec4(col, 1.0);
}
