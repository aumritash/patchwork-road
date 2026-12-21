shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic;
uniform vec4 expression; // blink, gaze x, gaze y, brow lift
uniform float tension;
uniform vec3 mood;
void vertex() {
	// Displace both lip rims together, including the speech blend shapes.
	float across = abs(UV.x-.5);
	float corner = smoothstep(.025,.126,across)*(1.-smoothstep(.14,.21,across));
	float lips = 1.-smoothstep(.009,.095,abs(UV.y-.744));
	float cheek = smoothstep(.074,.163,across)*(1.-smoothstep(.17,.272,across));
	float lower = 1.-smoothstep(.02,.12,abs(UV.y-.545));
	VERTEX.y += corner*lips*(.0052*mood.x-.0025*mood.y+.0019*mood.z*sign(UV.x-.5));
	VERTEX.y += .0022*cheek*lower*mood.x;
}
uniform float center;
uniform vec4 eye_shape;
uniform vec3 lid_shape;
void fragment(){
	vec2 p = UV*1254.;
	float x = abs(p.x-center);
	float inner = clamp((315.-x)/201.,0.,1.);
	float lift = expression.w + tension*(.45-inner)*51. + mood.y*inner*12. + mood.z*sign(p.x-center)*8.;
	p.y += lift*(1.-smoothstep(35.,88.,abs(p.y-eye_shape.w)))*(1.-smoothstep(143.,204.,abs(x-214.)));
	// Keep the corners fixed as the lid comes down over the eye.
	float a = (x-eye_shape.x)/eye_shape.y;
	float lid = max(0.,1.-a*a);
	float top = eye_shape.z-lid_shape.x*lid+lid_shape.z*a;
	float bottom = eye_shape.z+lid_shape.y*lid+lid_shape.z*a;
	float closure = (bottom-top)*max(expression.x,mood.x*.12);
	float open_top = top+closure;
	float eye = smoothstep(open_top-1.,open_top+1.,p.y)*(1.-smoothstep(bottom-2.,bottom+1.,p.y))*smoothstep(.0,.18,lid);
	p.x -= expression.y*eye*(1.-smoothstep(.37,.88,abs(a)));
	p.y -= expression.z*eye;
	p.y -= closure*smoothstep(top-40.,open_top,p.y)*(1.-smoothstep(open_top,bottom+1.,p.y));
	vec3 color = texture(sheet,p/1254.).rgb;
	float f = UV2.x;
	if (UV2.y>.003 && f>.001 && f<.999) {
		color = mix(vec3(.048,.012,.016),vec3(.36,.106,.09),smoothstep(.48,.87,f));
		float teeth = smoothstep(.08,.16,f)*(1.-smoothstep(.29,.34,f))*smoothstep(.15,.5,UV2.y);
		color = mix(color,vec3(.84,.72,.55),teeth);
	}
	float rim = smoothstep(.015,.28,abs(dot(NORMAL,VIEW)));
	color *= mix(.55,1.,rim);
	// Keep ink readable in the cab but let the sun and neck share a shadow.
	float daylight = clamp(dot(color,vec3(.24,.62,.14)),0.,1.);
	ALBEDO = color*.86;
	EMISSION = color*mix(.24,.13,daylight);
	SPECULAR = .16 + .33*eye;
	ROUGHNESS = 1.;
}
