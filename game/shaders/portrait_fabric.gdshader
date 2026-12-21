shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://game/shaders/seam.gdshaderinc"
varying vec3 local_p;
void vertex() {
	local_p = VERTEX;
}
void fragment() {
	vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	vec2 p = vec2(local_p.x+.57*local_p.z,local_p.y-.43*local_p.z);
	float fade = 1.-smoothstep(.001,.009,length(fwidth(p)));
	float grain = seam_noise(p*285.);
	float wash = seam_noise(p*23.);
	ALBEDO = tint*(.95+.095*(wash-.5)+fade*.075*(grain-.5));
	ROUGHNESS = .84;
	SPECULAR = .22;
}