shader_type spatial;
// Stylised sea: rolling vertex waves, fresnel sky blend, moving ripples and
// a hint of foam on the crests. Runs on the Compatibility (OpenGL) renderer.

render_mode blend_mix, cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.09, 0.42, 0.62);
uniform vec3 sky_color : source_color = vec3(0.62, 0.88, 1.0);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);
uniform float alpha_min = 0.86;
uniform float wave_height = 0.6;
uniform float wave_speed = 0.85;

varying vec3 wpos;

float wave(vec2 p, float t, out vec2 grad) {
	float h = 0.0;
	grad = vec2(0.0);
	vec2 d1 = normalize(vec2(1.0, 0.35));
	float p1 = dot(p, d1) * 0.055 + t * 0.9;
	h += sin(p1) * 0.5;
	grad += d1 * cos(p1) * 0.055 * 0.5;
	vec2 d2 = normalize(vec2(-0.4, 1.0));
	float p2 = dot(p, d2) * 0.041 - t * 0.7;
	h += sin(p2) * 0.35;
	grad += d2 * cos(p2) * 0.041 * 0.35;
	vec2 d3 = normalize(vec2(0.8, -0.6));
	float p3 = dot(p, d3) * 0.09 + t * 1.3;
	h += sin(p3) * 0.18;
	grad += d3 * cos(p3) * 0.09 * 0.18;
	return h;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 g;
	float h = wave(VERTEX.xz, TIME * wave_speed, g);
	VERTEX.y += h * wave_height;
}

void fragment() {
	vec2 g;
	float t = TIME * wave_speed;
	wave(wpos.xz, t, g);
	// Fine ripples on top of the big swell.
	float r1 = cos(wpos.x * 0.33 + wpos.z * 0.21 + t * 2.4);
	float r2 = cos(wpos.x * -0.17 + wpos.z * 0.41 - t * 1.9);
	g += vec2(r1 * 0.33, r1 * 0.21) * 0.10 + vec2(r2 * -0.17, r2 * 0.41) * 0.10;
	vec3 n = normalize(vec3(-g.x * 3.2, 1.0, -g.y * 3.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	float crest = smoothstep(0.55, 0.95, r1 * 0.5 + r2 * 0.5 + 0.5);
	vec3 col = mix(deep_color, sky_color, fres);
	col = mix(col, foam_color, crest * 0.12);
	ALBEDO = col;
	ALPHA = mix(alpha_min, 0.97, fres);
	ROUGHNESS = mix(0.35, 0.07, fres);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
