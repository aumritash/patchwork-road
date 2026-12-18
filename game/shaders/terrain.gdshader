// Ground colour per Patch: banded sand in Sunbleach, snow in Frostwood.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform vec3 sand_a : source_color = vec3(0.93, 0.72, 0.5);
uniform vec3 sand_b : source_color = vec3(0.86, 0.6, 0.4);
uniform vec3 snow_a : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 snow_b : source_color = vec3(0.74, 0.82, 0.93);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = seam_t(wp);
	float n = seam_noise(wp.xz * 0.03) * 0.7 + seam_noise(wp.xz * 0.11) * 0.3;
	vec3 sand = mix(sand_a, sand_b, step(0.56, n));
	vec3 snow = mix(snow_a, snow_b, step(0.62, n));
	ALBEDO = mix(sand, snow, t);
}
