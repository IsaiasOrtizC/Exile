shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float metallicity = 0.0;
uniform float surface_roughness = 0.7;
uniform int finish = 0; // 1 fibers, 2 steel, 3 leather, 4 skin, 5 fabric
varying vec3 local_point;

float grain(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 q = dot(i,vec3(17.0,59.0,113.0)) + vec4(0.0,17.0,59.0,76.0);
	vec4 a = fract(sin(q) * 43758.55);
	vec4 b = fract(sin(q + 113.0) * 43758.55);
	vec4 ab = mix(a,b,f.z);
	return mix(mix(ab.x,ab.y,f.x),mix(ab.z,ab.w,f.x),f.y);
}

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		base = 1.055 * pow(max(vec3(0.0001),base),vec3(1.0/2.4)) - 0.055;
	}
	float variance = 1.0;
	float rough = surface_roughness;
	if (finish == 1) {
		// Diffuse root-to-tip color is baked for each individual strand.
		// A grazing sheen catches the sun on the fine outer hairs.
		RIM = 0.11;
		RIM_TINT = 0.68;
		SPECULAR = 0.25;
	} else {
		float broad = grain(local_point * 15.0);
		float fine = grain(local_point * 120.0);
		if (finish == 2) {
			float scoring = grain(local_point * vec3(85.0, 12.0, 43.0));
			variance = 0.74 + 0.23*broad + 0.18*scoring;
			rough += 0.12 + 0.12*(scoring - 0.40);
		} else if (finish == 3 || finish == 5) {
			variance = 0.78 + 0.29*broad + 0.13*fine;
			rough += 0.11*(fine-0.5);
		} else if (finish == 4) {
			variance = 0.91 + 0.12*broad + 0.06*fine;
		} else if (finish == 6) {
			float nap = grain(local_point * vec3(185.0, 120.0, 25.0));
			variance = 0.52 + 0.35*nap + 0.16*broad;
			rough = 0.76 + 0.12*fine;
			SPECULAR = 0.17;
		}
	}
	ALBEDO = max(vec3(0.0),base * variance);
	ROUGHNESS = clamp(rough,0.12,0.98);
	METALLIC = metallicity;
}
