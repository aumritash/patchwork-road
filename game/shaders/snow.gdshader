// Upward-falling snow, drawn after the ink pass so flakes stay clean dots.
// Flakes only exist on the Frostwood side of the Seam, so the snow stops dead
// at the border.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/shaders/seam.gdshaderinc"

uniform vec3 flake_colour : source_color = vec3(1.0);
uniform vec3 rim_colour : source_color = vec3(0.16, 0.26, 0.55);

varying float side;
varying float view_dist;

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
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (side < 0.5 || r > 1.0) {
		discard;
	}
	ALBEDO = mix(flake_colour, rim_colour, smoothstep(0.55, 0.75, r));
	// Fade flakes right in front of the lens and far away.
	ALPHA = smoothstep(7.0, 13.0, view_dist) * (1.0 - smoothstep(45.0, 70.0, view_dist));
}
