shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float frost = 0.0;
uniform float blade = 0.0;
uniform float since_sweep = 0.0;
uniform float dirt = 0.0;

float grit(vec2 p) {
	return fract(sin(dot(p,vec2(73.29,173.81)))*43758.54);
}
void fragment(){
	vec2 p = vec2(UV.x,1.-UV.y);
	float n = grit(floor(p*210.));
	float edge = min(min(p.x,1.-p.x),min(p.y,1.-p.y));
	float crust = 1.-smoothstep(.01,.114,edge+.041*n);
	vec2 r = vec2((p.x-.5)*1.1,p.y);
	float a = atan(r.x,r.y);
	float swept = (1.-smoothstep(.69,.74,length(r)))*(1.-smoothstep(.96,1.04,abs(a)));
	float fresh = smoothstep(.02,.16,abs(a-blade));
	float powder = frost * mix(1.,min(1.,since_sweep*.32)*fresh,swept);
	float speck = smoothstep(.963,1.,n);
	ALBEDO = mix(vec3(.65,.43,.26),vec3(.84,.92,1.),frost);
	// Dashboard reflection moves across each pane with the viewer's angle.
	vec2 reflected = p + VIEW.xy*vec2(.28,.18);
	float band = abs(reflected.y-.145-.038*sin(reflected.x*6.));
	float sheen = (1.-smoothstep(.0,.055,band))*.065 + .018*pow(1.-abs(dot(VIEW,NORMAL)),2.);
	ALPHA = clamp(sheen+crust*(.11+dirt*.28+frost*.54) + powder*(.026+.34*speck) + dirt*.14*speck,0.,.82);
}
