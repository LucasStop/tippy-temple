shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Contorno externo de 1 pixel onde a profundidade dá um salto.
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 ink : source_color;
const float STEP = 0.45;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, texture(depth_texture, uv).r, 1.0);
	return -view.z / view.w;
}

void fragment() {
	vec2 pixel = 1.0 / VIEWPORT_SIZE;
	float here = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float jump = 0.0;
	vec2 around[4] = {vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1)};
	for (int i = 0; i < 4; i++) {
		jump = max(jump, distance_at(SCREEN_UV + around[i] * pixel, INV_PROJECTION_MATRIX) - here);
	}
	ALBEDO = ink;
	ALPHA = jump > STEP ? 1.0 : 0.0;
}
