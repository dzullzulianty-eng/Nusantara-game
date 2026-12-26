shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
varying float vary;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	vary = fract(sin(dot(w.xz, vec2(12.99, 78.23))) * 43758.5);
	float gust = 1.0 + 0.6 * sin(TIME * 0.35 + w.x * 0.05);
	VERTEX.x += sin(TIME * 1.4 + w.x * 0.3 + w.z * 0.2) * 0.025 * gust * VERTEX.y;
	VERTEX.z += cos(TIME * 1.1 + w.z * 0.3) * 0.012 * VERTEX.y;
}
void fragment() {
	vec4 t = texture(tex, UV);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * t.rgb * 1.5 * mix(vec3(0.82, 0.92, 0.8), vec3(1.2, 1.1, 0.85), vary);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.3;
}
