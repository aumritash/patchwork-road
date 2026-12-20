shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic;
uniform vec4 expression; // blink, gaze x, gaze y, brow lift
uniform float tension;
void fragment(){
	vec2 p = UV*1254.;
	float side = sign(p.x-627.);
	float x = abs(p.x-627.);
	float inner = clamp((315.-x)/201.,0.,1.);
	float lift = expression.w + tension*(.45-inner)*51.;
	p.y += lift*(1.-smoothstep(35.,88.,abs(p.y-423.)))*(1.-smoothstep(143.,204.,abs(x-214.)));
	// Keep the corners fixed as the lid comes down over the eye.
	float a = (x-205.)/97.;
	float lid = max(0.,1.-a*a);
	float top = 551.-40.*lid-11.*a;
	float bottom = 551.+16.*lid-11.*a;
	float closure = (bottom-top)*expression.x;
	float open_top = top+closure;
	float eye = smoothstep(open_top-1.,open_top+1.,p.y)*(1.-smoothstep(bottom-2.,bottom+1.,p.y))*smoothstep(.0,.18,lid);
	p.x -= expression.y*eye*(1.-smoothstep(.37,.88,abs(a)));
	p.y -= expression.z*eye;
	p.y -= closure*smoothstep(top-40.,open_top,p.y)*(1.-smoothstep(open_top,bottom+1.,p.y));
	vec3 color = texture(sheet,p/1254.).rgb;
	float f = UV2.x;
	if (f>.001 && f<.999) {
		color = mix(vec3(.048,.012,.016),vec3(.36,.106,.09),smoothstep(.48,.87,f));
		float teeth = smoothstep(.08,.16,f)*(1.-smoothstep(.29,.34,f))*smoothstep(.15,.5,UV2.y);
		color = mix(color,vec3(.84,.72,.55),teeth);
	}
	float rim = smoothstep(.015,.28,abs(dot(NORMAL,VIEW)));
	color *= mix(.36,1.,rim);
	ALBEDO = color*.78;
	EMISSION = color*.38;
	ROUGHNESS = 1.;
}
