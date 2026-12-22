shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

// Luz em 4 níveis, DESIGN.md 3.2.
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 ambient : source_color = vec3(0.561, 0.663, 0.784);
uniform float ambient_energy = 0.55;
const float LEVELS = 4.0;

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 1.0;
	EMISSION = color * ambient * ambient_energy;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += clamp(floor(lit * LEVELS + 0.5) / LEVELS, 0.0, 1.0) * LIGHT_COLOR / PI;
}
