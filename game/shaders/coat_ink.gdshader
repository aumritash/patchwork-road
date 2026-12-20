shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

varying vec3 coat_pos;
uniform bool enamel = false;

void vertex() {
	coat_pos = VERTEX;
}

// Layer short dry-brush marks over the model's cream, rust and umber patches.
// Object space keeps the marks attached to the animated ears and muzzle.
float daub(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv) - .5;
	float seed = fract(sin(dot(cell,vec2(12.41,47.83)))*4179.);
	f.x += (seed-.5)*(.44+f.y);
	return (seed-.48)*(1.-smoothstep(.05,.39,abs(f.x)+abs(f.y)*.6));
}

void fragment() {
	vec3 color = mix(COLOR.rgb, vec3(.32,.19,.105), .075);
	if (!enamel) {
		vec3 p = coat_pos;
		vec2 uv = vec2(p.x + p.z*.71, p.y - p.z*.43);
		uv.x += .26*abs(p.y) + .015*sin(18.*p.z);
		float marks = daub(uv*vec2(94.,26.)) + .68*daub(uv*vec2(154.,47.)+.37);
		float fur = smoothstep(.035,.21,color.r);
		color *= 1. + marks*.68*fur;
	}
	float rim = smoothstep(.015,.28,abs(dot(NORMAL,VIEW)));
	color *= mix(.36,1.,rim);
	ALBEDO = color*.78;
	EMISSION = color*.38;
	ROUGHNESS = 1.;
}
