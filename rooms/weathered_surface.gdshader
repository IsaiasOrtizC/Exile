shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 base_tint : source_color = vec4(0.38,0.4,0.41,1.0);
uniform int kind = 0;
varying vec3 place;
varying vec3 face;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n = abs(face);
	vec2 p = n.y > max(n.x,n.z) ? place.xz : (n.z > n.x ? place.xy : place.zy);
	vec3 tex = texture(detail_map,p * 0.37).rgb;
	float value = 0.68+0.56*tex.g;
	float h = tex.r*0.012;
	float rough = 0.78+0.18*tex.b;
	if (kind == 1) {
		vec3 grain = texture(detail_map,p*vec2(1.65,0.065)).rgb;
		float rings = sin(84.0*p.x + 11.0*grain.g);
		value = 0.65+0.46*grain.g+0.14*tex.r+0.065*rings;
		h = (grain.r+0.12*rings)*0.006;
		rough = 0.68+0.20*grain.b;
	} else if (kind == 2) {
		float weave = sin(p.x*210.0)*sin(p.y*220.0);
		float fade = 1.0-smoothstep(0.003,0.018,length(fwidth(p)));
		value = 0.85 + 0.24*tex.g + 0.045*weave*fade;
		h = tex.r*0.004;
		rough = 0.92;
	} else if (kind == 3) {
		value = 0.70+0.63*tex.g;
		h = tex.r*0.006;
		rough = 0.31+0.45*tex.g;
		METALLIC = 0.64;
	}
	vec3 u = cross(dFdy(VERTEX),NORMAL), v = cross(NORMAL,dFdx(VERTEX));
	float det = dot(dFdx(VERTEX),u);
	NORMAL = normalize(max(abs(det),0.000001)*NORMAL-sign(det)*(dFdx(h)*u+dFdy(h)*v));
	ALBEDO = base_tint.rgb * value;
	ROUGHNESS = rough;
}
