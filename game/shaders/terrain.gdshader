// Ground colour per Patch: banded sand in Sunbleach, snow in Frostwood.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform vec3 sand_a : source_color = vec3(0.66, 0.466, 0.31);
uniform vec3 sand_b : source_color = vec3(0.49, 0.303, 0.204);
uniform vec3 snow_a : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 snow_b : source_color = vec3(0.74, 0.82, 0.93);

varying vec3 wp;
varying float scour;

void vertex() {
	scour = UV2.y;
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
	// Layers of iron-rich silt under the dried lake bed.
	float strata = .5+.5*sin(wp.y*3.4+n*5.+wp.x*.068);
	float bank = smoothstep(.21,.8,wp.y);
	sand *= mix(vec3(1.),mix(vec3(.83,.66,.57),vec3(1.12,1.02,.91),strata),bank*.48);
	float salt = smoothstep(.54,.78,n)*smoothstep(3300.,3940.,wp.z)*(1.-smoothstep(4150.,4520.,wp.z));
	sand = mix(sand,vec3(.88,.79,.67),.62*salt);
	vec3 snow = mix(snow_a, snow_b, step(0.62, n));
	ALBEDO = mix(sand, snow, t);
	ALBEDO = mix(ALBEDO,vec3(.32,.234,.173)*(.71+.58*seam_noise(wp.xz*13.)),clamp(scour,0.,.86));
}
