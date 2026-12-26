shader_type spatial;
render_mode specular_disabled;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	float a = texture(detail, wp.xz * 0.21).r;
	float b = texture(detail, wp.xz * 0.047).r;
	float c = texture(detail, wp.xz * 0.011).r;
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	col *= mix(vec3(0.8, 0.85, 0.75), vec3(1.12, 1.1, 1.0), smoothstep(0.3, 0.7, c));
	float steep = smoothstep(0.12, 0.35, 1.0 - wn.y);
	float strata = texture(detail, vec2(wp.y * 0.3, (wp.x + wp.z) * 0.02)).r;
	col = mix(col, col * (0.4 + strata * 1.3), steep);
	ALBEDO = col * (0.8 + a * 0.45 + b * 0.3);
	ALBEDO *= 1.0 - (1.0 - smoothstep(0.05, 0.55, wp.y)) * 0.4;
	ALBEDO *= 1.0 + smoothstep(0.72, 0.8, texture(detail, wp.xz * 0.6).r) * 0.25 * (1.0 - steep);
	vec2 n = texture(bumps, wp.xz * 0.12).xy * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn + vec3(n.x, 0.0, n.y) * (0.5 + steep), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
