shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://game/shaders/seam.gdshaderinc"
// Painted steel and enamel use a harder finish than canvas and timber.
uniform float enamel : hint_range(0.,1.) = 0.;
varying vec3 local_p;
varying vec3 local_n;
void vertex(){
	local_p = VERTEX;
	local_n = NORMAL;
}
void fragment(){
	// Use local metres so scuffs stay attached through steering and suspension travel.
	vec3 axis = abs(local_n);
	vec2 p = axis.y > max(axis.x,axis.z) ? local_p.xz :
		vec2(axis.x > axis.z ? local_p.z : local_p.x,local_p.y);
	float fade = 1.0-smoothstep(.005,.04,length(fwidth(p)));
	float dust = seam_noise(p*2.6);
	float streak = seam_noise(p*vec2(39.,3.));
	float fleck = seam_noise(p*156.);
	float chips = smoothstep(.68,.8,.37*dust+.32*streak+.31*fleck)*fade;
	vec3 tint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) tint = pow(tint,vec3(2.2));
	float wear = .79+.25*dust+.22*(streak-.5)*fade+.18*(fleck-.5)*fade;
	vec3 base = mix(tint*wear,tint*.44+vec3(.14,.077,.036),chips);
	float bare = 0.;
	if(enamel>.0 && fade>.0){
		float grain = seam_noise(p*vec2(12.,113.));
		float scrape = smoothstep(.77,.93,grain)*fade;
		float rust = smoothstep(.63,.8,streak*.35+dust*.65)*fade;
		bare = clamp(chips+.71*scrape,0.,1.);
		base = mix(base,vec3(.34,.135,.051),rust*.76);
		base = mix(base,vec3(.53,.48,.38),bare*.82);
		base *= 1.-.15*fade*(1.-smoothstep(.0,.14,local_p.y));
	}
	ALBEDO = base;
	ROUGHNESS = mix(.82-.21*chips,.42+.21*dust-.24*bare,enamel);
	METALLIC = enamel*(.13+bare*.69);
	SPECULAR = .23+.27*enamel;
}
