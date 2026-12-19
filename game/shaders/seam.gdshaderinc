// Shared definition of where one Patch ends and the next begins.
// The road runs toward -Z; the Seam sits near z = seam_z.
// seam_wobble() is mirrored in game/world/seam.gd so props can follow the border.

global uniform float seam_z;
// How soft the style edge is, in metres. Small = a crisp, torn-paper edge.
global uniform float seam_width;

float seam_hash(vec2 p) {
	// Avoid trigonometric precision loss in the distant terrain and cloud layers.
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}

float seam_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(seam_hash(i), seam_hash(i + vec2(1.0, 0.0)), u.x),
			mix(seam_hash(i + vec2(0.0, 1.0)), seam_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float seam_wobble(float x) {
	return sin(x * 0.037 + 1.7) * 7.0 + sin(x * 0.071 + 0.4) * 4.0 + sin(x * 0.11) * 2.5;
}

// Signed distance past the Seam in metres: negative in Sunbleach, positive in Frostwood.
// The ragged part stays within +-6 m of the smooth line (Seam.RAGGED in seam.gd).
float seam_d(vec3 wp) {
	float d = (seam_z + seam_wobble(wp.x)) - wp.z;
	d += (seam_noise(wp.xz * 0.07) - 0.5) * 9.0;
	d += (seam_noise(wp.xz * 0.3 + 11.0) - 0.5) * 2.5;
	return d;
}

// 0.0 = Sunbleach style, 1.0 = Frostwood style.
float seam_t(vec3 wp) {
	return smoothstep(-seam_width * 0.5, seam_width * 0.5, seam_d(wp));
}
