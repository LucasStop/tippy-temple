shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Céu, névoa e um horizonte sempre reto na tela: a referência para ler a
// inclinação. Fica no fundo de tudo (na Godot 4, profundidade 0 é o longe).
uniform vec3 sky : source_color;
uniform vec3 haze : source_color;
uniform vec3 deep : source_color;
uniform float horizon = 0.36;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	float below = SCREEN_UV.y - horizon;
	if (below < 0.0) {
		// Três faixas de céu clareando até a linha.
		ALBEDO = mix(sky, haze, clamp(floor((below + 0.12) / 0.04 + 1.0) / 4.0, 0.0, 0.75));
	} else {
		ALBEDO = mix(haze, deep, clamp(floor(below / 0.09) / 5.0, 0.0, 1.0));
	}
}
