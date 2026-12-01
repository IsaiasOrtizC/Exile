shader_type spatial;
varying vec2 paving;

void vertex() {
	paving = VERTEX.xz;
}

float stone_hash(vec2 p) {
	return fract(sin(dot(p,vec2(13.71,57.35))) * 4317.31);
}

void fragment() {
	vec2 p = paving / vec2(1.12,0.71);
	p.x += 0.5 * mod(floor(p.y),2.0);
	vec2 tile = floor(p);
	vec2 edge = 0.5 - abs(fract(p)-0.5);
	float seam = min(edge.x*1.12,edge.y*0.71);
	float grain = stone_hash(floor(paving*36.0));
	float face = smoothstep(0.004,0.027,seam + 0.005*(grain-0.5));
	vec3 stone = mix(vec3(0.115,0.122,0.132),vec3(0.176,0.179,0.180),stone_hash(tile));
	ALBEDO = mix(vec3(0.066,0.068,0.069),stone * (0.92+0.12*grain),face);
	ROUGHNESS = 0.94;
}
