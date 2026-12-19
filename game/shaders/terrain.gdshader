// Ground colour per Patch: banded sand in Sunbleach, snow in Frostwood.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform vec3 sand_a : source_color = vec3(0.66, 0.466, 0.31);
uniform vec3 sand_b : source_color = vec3(0.49, 0.303, 0.204);
uniform vec3 snow_a : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 snow_b : source_color = vec3(0.74, 0.82, 0.93);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = seam_t(wp);
	float n = seam_noise(wp.xz * 0.03) * 0.7 + seam_noise(wp.xz * 0.11) * 0.3;
	float ripples = sin(wp.z*1.9 + wp.x*.86 + n*17.0);
	float detail = 1.0 - smoothstep(12.0, 48.0, distance(CAMERA_POSITION_WORLD, wp));
	vec3 sand = mix(sand_a, sand_b, smoothstep(.38,.68,n));
	sand *= .86+.22*seam_noise(wp.xz*.93)+detail*.13*(seam_noise(wp.xz*17.)-.5);
	sand *= 1.0 - detail*.11*smoothstep(.76,.87,ripples);
	sand *= mix(.72,1.0,smoothstep(.52,.98,(INV_VIEW_MATRIX * vec4(NORMAL,0.0)).y));
	vec3 snow = mix(snow_a, snow_b, step(0.62, n));
	ALBEDO = mix(sand, snow, t);
}
