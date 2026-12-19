// Upward-falling snow, drawn after the ink pass so flakes stay clean dots.
// Flakes only exist on the Frostwood side of the Seam, so the snow stops dead
// at the border.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform vec3 flake_colour : source_color = vec3(1.0);
uniform vec3 rim_colour : source_color = vec3(0.62, 0.7, 0.86);
// Old Marge's cabin (as in ink_post): no flakes inside it.
uniform mat4 home_inv = mat4(1.0);
uniform vec3 home_min = vec3(-1.3, 1.25, -4.85);
uniform vec3 home_max = vec3(1.3, 4.15, 6.65);
uniform float home_on = 0.0;
// Flakes fade out closer than this to the lens (metres).
uniform bool sand = false;
uniform float near_fade = 4.0;

varying float side;
varying float view_dist;
varying float indoors;

void vertex() {
	// Face the camera, keep the particle's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	side = seam_t(MODEL_MATRIX[3].xyz);
	vec3 hp = (home_inv * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 hq = max(home_min - hp, hp - home_max);
	indoors = home_on * (1.0 - step(0.0, max(max(hq.x, hq.y), hq.z)));
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if ((sand ? side >= .5 : side < .5) || indoors > 0.5 || r > 1.0) {
		discard;
	}
	ALBEDO = mix(flake_colour, rim_colour, smoothstep(0.7, 0.95, r));
	// Fade flakes right in front of the lens and far away.
	ALPHA = smoothstep(near_fade, near_fade * 2.0, view_dist) * (1.0 - smoothstep(45.0, 70.0, view_dist));
}
