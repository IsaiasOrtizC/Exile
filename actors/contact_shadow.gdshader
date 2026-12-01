shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p=(UV-0.5)*2.0;
	float occlusion=exp(-3.2*dot(p,p));
	ALBEDO=vec3(0.043,0.035,0.031);
	ALPHA=0.35*occlusion*(1.0-smoothstep(0.72,1.0,length(p)));
}
