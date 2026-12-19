shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float strength = 0.;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.), vec4(MODEL_MATRIX[1].xyz,0.), vec4(INV_VIEW_MATRIX[2].xyz,0.), MODEL_MATRIX[3]);
}
void fragment(){
	float h = 1.-UV.y;
	float x = UV.x-.5;
	float drift = sin(10.*h-TIME*3.)*.09*h + .08*sin(h*5.+TIME)*h;
	float w = .022 + .225*h;
	float stream = 1.-smoothstep(.0,w,abs(x-drift));
	float curl = 1.-smoothstep(.0,w*.55,abs(x-drift-.117*h*sin(h*14.-TIME*4.)));
	ALBEDO=vec3(1.,.93,.79);
	ALPHA = strength*(.36*stream+.31*curl)*smoothstep(.0,.045,h)*(1.-smoothstep(.14,.99,h))*(.79+.21*cos(h*25.-TIME*5.));
}
