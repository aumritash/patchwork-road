// Two-lane road: cracked asphalt with painted lines in Sunbleach,
// packed snow with tyre tracks in Frostwood.
// UV.x runs across the road (0..1), UV.y along it in metres.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "res://game/shaders/seam.gdshaderinc"

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = seam_t(wp);
	float across = abs(UV.x - 0.5);

	vec3 asphalt = vec3(0.46, 0.41, 0.43);
	float patch = step(0.7, seam_noise(UV * vec2(6.0, 0.25)));
	asphalt = mix(asphalt, vec3(0.38, 0.34, 0.37), patch);
	float ruts = abs(abs(across-.23)-.102);
	asphalt *= 1.0 - .17*(1.0-smoothstep(.014,.058,ruts));
	asphalt = mix(asphalt,vec3(.68,.48,.34),smoothstep(.449,.51,across+.033*(seam_noise(wp.xz*.66)-.5)));
	float centre = step(across, 0.014) * step(fract(UV.y / 9.0), 0.5);
	float edge = step(0.445, across) * step(across, 0.468);
	asphalt = mix(asphalt, vec3(0.98, 0.78, 0.2), centre);
	asphalt = mix(asphalt, vec3(0.93, 0.9, 0.84), edge);

	vec3 snow = vec3(0.88, 0.91, 0.98);
	float track = step(abs(across - 0.2), 0.055);
	vec3 frost = mix(snow, vec3(0.56, 0.62, 0.74), track * 0.75);

	ALBEDO = mix(asphalt, frost, t);
}
