shader_type spatial;
render_mode blend_mix;
uniform sampler2D ground : filter_linear, repeat_disable;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec2 speed;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float depth = wp.y - texture(ground, (wp.xz + 113.5) / 227.0).r;
	vec2 n = texture(ripples, wp.xz * 0.07 - speed * TIME * 0.07).xy
		+ texture(ripples, wp.xz * 0.13 + speed.yx * TIME * 0.05).xy - 1.0;
	vec3 shallow = vec3(0.10, 0.30, 0.25);
	float foam = (1.0 - smoothstep(0.02, 0.3, depth)) * smoothstep(-0.2, 0.3, n.x + sin(TIME * 1.5 - depth * 25.0) * 0.3);
	ALBEDO = mix(mix(shallow, tint, smoothstep(0.1, 2.2, depth)), vec3(0.65), foam);
	float surf = 1.0 - smoothstep(0.0, 0.09, abs(depth - 0.4 - sin(TIME * 0.9 + wp.x * 0.3) * 0.14));
	ALBEDO += vec3(surf * 0.18 + smoothstep(0.35, 0.7, n.x - n.y) * 0.08);
	ALPHA = mix(0.45, 1.0, smoothstep(0.0, 2.8, depth));
	NORMAL = normalize((VIEW_MATRIX * vec4(n.x * 0.35, 1.0, n.y * 0.35, 0.0)).xyz);
	ROUGHNESS = 0.18;
}
