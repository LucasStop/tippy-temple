shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

// Luz em 4 níveis, DESIGN.md 3.2.
uniform vec3 color : source_color = vec3(1.0);
// Modelos usam a textura com color branco; os blocos usam só color.
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_disable, hint_default_white;
uniform vec3 ambient : source_color = vec3(0.561, 0.663, 0.784);
uniform float ambient_energy = 0.55;
// Névoa por altura do mundo, só nas colunas do fundo: 0 desliga.
uniform float haze = 0.0;
uniform vec3 haze_color : source_color = vec3(0.561, 0.765, 0.812);
const float LEVELS = 4.0;
varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = color * texture(albedo_texture, UV).rgb;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * ambient * ambient_energy;
	float mist = haze * clamp((4.0 - height) / 20.0, 0.2, 1.0);
	ALBEDO *= 1.0 - mist;
	EMISSION = mix(EMISSION, haze_color, mist);
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += clamp(floor(lit * LEVELS + 0.5) / LEVELS, 0.0, 1.0) * LIGHT_COLOR / PI;
}
