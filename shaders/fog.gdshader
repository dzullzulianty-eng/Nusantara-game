shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
// Selubung layar penuh: posisi dunia dibaca dari depth, jadi pohon dan bangunan ikut tertutup
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D fow : filter_linear, repeat_disable;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec4 world = INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0);
	ALBEDO = vec3(0.006, 0.01, 0.018);
	ALPHA = texture(fow, (world.xz + 112.0) / 224.0).a;
}
