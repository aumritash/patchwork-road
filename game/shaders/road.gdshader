// Two-lane road: cracked asphalt with painted lines in Sunbleach,
// packed snow with tyre tracks in Frostwood.
// UV.x runs across the road (0..1), UV.y along it in metres.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform float road_width = 11.6;
varying vec3 wp;
varying float scour;

void vertex() {
	scour = UV2.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = seam_t(wp);
	float across = abs(UV.x - 0.5);

	vec3 asphalt = vec3(0.31, 0.31, 0.32);
	float patch = step(0.7, seam_noise(UV * vec2(6.0, 0.25)));
	asphalt = mix(asphalt, vec3(0.265, 0.25, 0.24), patch);
	// Two wheel paths per lane. Keep tyre spacing and paint widths in metres.
	float ruts = abs(abs(across-.23)*road_width-1.144) / 10.0;
	asphalt *= 1.0 - .17*(1.0-smoothstep(.014,.058,ruts));
	asphalt = mix(asphalt,vec3(.68,.48,.34),smoothstep(.449,.51,across+.033*(seam_noise(wp.xz*.66)-.5)));
	float grit = seam_noise(wp.xz*33.);
	float fade = 1.-smoothstep(8.,42.,distance(wp,CAMERA_POSITION_WORLD));
	float split = abs(seam_noise(wp.xz*1.4+.12*grit)-.52);
	asphalt *= .93+.15*seam_noise(wp.xz*2.)+fade*(.36*(grit-.5)-.32*(1.-smoothstep(.0,.021,split)));
	// Faded tar repairs and broken edges in the wheel lanes.
	float seam = abs(fract(UV.y*.041+.07*seam_noise(wp.xz*1.72))-.5);
	float tar = (1.-smoothstep(.003,.008,seam))*fade;
	asphalt *= 1.-.39*tar;
	float shoulder_gravel = smoothstep(.42,.495,across)*fade;
	asphalt = mix(asphalt,vec3(.49,.335,.22),shoulder_gravel*smoothstep(.37,.74,grit));
	float paint = .78-.52*fade*smoothstep(.48,.71,grit);
	float centre = step(across * road_width, 0.14) * step(fract(UV.y / 9.0), 0.5);
	float edge = step(abs(across - 0.4565) * road_width, 0.115);
	asphalt = mix(asphalt, vec3(0.98, 0.78, 0.2), centre*paint);
	asphalt = mix(asphalt, vec3(0.93, 0.9, 0.84), edge*paint);

	// Four compressed grooves and a salt-stained verge stay visible under headlights.
	float groove = 1.0-smoothstep(.016,.052,ruts+.011*(grit-.5)*fade);
	float shoulder = smoothstep(.402,.475,across+.019*(seam_noise(wp.xz)-.5));
	vec3 frost = mix(vec3(.62,.683,.763),vec3(.315,.39,.485),groove);
	frost = mix(frost, vec3(.84,.87,.92),shoulder);
	frost *= .94 + .09*seam_noise(wp.xz*1.7) + .1*fade*(grit-.5);
	frost = mix(frost,vec3(.79,.58,.28),centre*paint*.53);

	ALBEDO = mix(asphalt, frost, t);
	ALBEDO = mix(ALBEDO,vec3(.32,.234,.173)*(.71+.58*seam_noise(wp.xz*13.)),clamp(scour,0.,.86));
}
