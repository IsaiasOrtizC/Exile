shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
float line_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab=b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
void fragment() {
	vec2 p=(UV-0.5)*6.0;
	float r=length(p);
	float d=min(abs(r-2.72),abs(r-2.59));
	vec2 a=vec2(abs(p.x),p.y);
	float crown=min(line_distance(a,vec2(0,-1.15),vec2(0.68,-0.22)),line_distance(a,vec2(0.68,-0.22),vec2(1.36,-0.90)));
	crown=min(crown,line_distance(a,vec2(1.36,-0.90),vec2(1.01,0.7)));
	crown=min(crown,line_distance(a,vec2(1.01,0.7),vec2(0.0,0.7)));
	crown=min(crown,line_distance(a,vec2(0.94,0.89),vec2(0.0,0.89)));
	float pattern=min(d-0.022,crown-0.040);
	float grain=texture(detail_map,UV*3.1).r;
	ALPHA=(1.0-smoothstep(-0.012,0.012,pattern))*smoothstep(0.12,0.42,grain)*0.83;
	ALBEDO=mix(vec3(0.22,0.18,0.10),vec3(0.57,0.42,0.22),grain);
	METALLIC=0.48; ROUGHNESS=0.54;
}
