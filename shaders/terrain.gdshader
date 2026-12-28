shader_type spatial;
// Low-poly terrain: vertex colours from World._surface_color plus procedural
// grain and soft valley shading from world position. No textures, no triplanar.

uniform float grain = 0.13;
uniform float shade = 0.10;

varying vec3 wpos;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float n1 = vnoise(wpos.xz * 0.045) - 0.5;
	float n2 = vnoise(wpos.xz * 0.19 + 13.0) - 0.5;
	float n3 = vnoise(wpos.xz * 0.011) - 0.5;
	base *= 1.0 + n1 * grain * 1.6 + n2 * grain * 0.8;
	// Gentle darkening in the low spots gives the hills more depth.
	base *= 1.0 - shade * (0.5 - n3) * 2.0;
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	METALLIC = 0.0;
}
