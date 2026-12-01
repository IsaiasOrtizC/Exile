shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 slate : source_color = vec4(0.21, 0.26, 0.29, 1.0);
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_point;
varying float block_tone;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float weathering(vec2 point) {
	vec2 base = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash(base), hash(base + vec2(1, 0)), blend.x),
		mix(hash(base + vec2(0, 1)), hash(base + vec2(1, 1)), blend.x), blend.y);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	block_tone = hash(MODEL_MATRIX[3].xz);
}

void fragment() {
	vec2 ground = world_point.xz;
	vec3 mineral = texture(detail_map, ground * 0.36 + block_tone).rgb;
	float patina = weathering(ground * 0.34);
	vec2 edges = min(UV, 1.0 - UV);
	float edge = min(edges.x,edges.y);
	float joint = 1.0-smoothstep(0.002,0.016+0.019*mineral.r,edge);
	float damp = smoothstep(0.49,0.79,patina-0.09*mineral.r+joint*0.27);
	float h = 0.012*mineral.r-0.021*joint;
	vec3 u=cross(dFdy(VERTEX),NORMAL), v=cross(NORMAL,dFdx(VERTEX));
	float det=dot(dFdx(VERTEX),u);
	NORMAL=normalize(max(abs(det),0.000001)*NORMAL-sign(det)*(dFdx(h)*u+dFdy(h)*v));
	vec3 ochre=vec3(0.086,0.049,0.019)*smoothstep(0.56,0.79,mineral.g);
	ALBEDO=(slate.rgb*(0.68+0.20*block_tone+0.45*mineral.g)+ochre)*(1.0-0.30*damp-0.18*joint);
	ROUGHNESS=mix(0.86+0.09*mineral.b,0.46+0.15*mineral.g,damp);
	SPECULAR=0.44;
}
