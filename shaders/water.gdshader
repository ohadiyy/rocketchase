shader_type spatial;
// Stylised sea: gentle rolling swell, a smooth fresnel sky sheen and a broad
// sun highlight. Low frequencies only, so it stays clean without MSAA and on
// the Compatibility (OpenGL) renderer.

render_mode blend_mix, cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.09, 0.42, 0.62);
uniform vec3 sky_color : source_color = vec3(0.55, 0.82, 0.95);
uniform float alpha_min = 0.90;
uniform float wave_height = 0.6;
uniform float wave_speed = 0.7;

varying vec3 wpos;

float wave(vec2 p, float t, out vec2 grad) {
	float h = 0.0;
	grad = vec2(0.0);
	vec2 d1 = normalize(vec2(1.0, 0.35));
	float p1 = dot(p, d1) * 0.016 + t * 0.6;
	h += sin(p1) * 0.5;
	grad += d1 * cos(p1) * 0.016 * 0.5;
	vec2 d2 = normalize(vec2(-0.4, 1.0));
	float p2 = dot(p, d2) * 0.021 - t * 0.5;
	h += sin(p2) * 0.35;
	grad += d2 * cos(p2) * 0.021 * 0.35;
	vec2 d3 = normalize(vec2(0.8, -0.6));
	float p3 = dot(p, d3) * 0.035 + t * 0.8;
	h += sin(p3) * 0.12;
	grad += d3 * cos(p3) * 0.035 * 0.12;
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
	wave(wpos.xz, TIME * wave_speed, g);
	// Swell tilt: small enough to give a soft sheen, not stripes.
	vec3 n = normalize(vec3(-g.x * 1.6, 1.0, -g.y * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 4.0);
	ALBEDO = mix(deep_color, sky_color, clamp(fres * 0.8, 0.0, 0.62));
	ALPHA = mix(alpha_min, 0.97, fres);
	ROUGHNESS = mix(0.24, 0.12, fres);
	SPECULAR = 0.3;
	METALLIC = 0.0;
}
