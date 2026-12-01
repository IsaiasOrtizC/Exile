shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

varying float phase;
void vertex() {
	phase=MODEL_MATRIX[3].x*1.73;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec4 q=dot(i,vec2(27.1,91.7))+vec4(0.0,27.1,91.7,118.8);
	vec4 h=fract(sin(q)*15347.8);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void fragment() {
	float y=1.0-UV.y;
	float t=TIME+phase;
	float flow=noise2(vec2(UV.x*4.6,y*6.0-t*2.6));
	float fine=noise2(vec2(UV.x*12.0,y*13.0-t*5.3));
	float x=abs(UV.x-0.5-0.11*y*sin(t*3.1+y*13.0));
	float body=1.0-length(vec2(x/(0.30-0.18*min(y,0.75)),(y-0.135)/0.34));
	float fire=smoothstep(-0.26,0.12,body+(flow-0.50)*0.85+(fine-0.5)*0.15);
	float heat=clamp(body*1.32+0.25*flow,0.0,1.0);
	float haze=noise2(vec2(UV.x*6.0,y*7.5-t*0.82));
	float smoke=smoothstep(0.25,0.61,y)*(1.0-smoothstep(0.58,0.99,y))*
		(1.0-smoothstep(0.035,0.26,x))*smoothstep(0.25,0.73,haze)*0.22;
	ALBEDO=mix(vec3(0.28,0.285,0.28),mix(vec3(1.0,0.28,0.035),vec3(1.0,0.94,0.63),heat*heat),fire);
	EMISSION=fire*heat*vec3(1.9,0.96,0.31);
	ALPHA=max(smoke,fire*smoothstep(0.0,0.07,y));
}
