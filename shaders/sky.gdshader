shader_type sky;
// Gradient sky with a sun disc, warm halo and faint stars on dark skies.
// Written with simple math only, so it runs on the Compatibility (OpenGL) renderer.

uniform vec3 top_color : source_color = vec3(0.16, 0.46, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.70, 0.90, 1.00);
uniform vec3 ground_color : source_color = vec3(0.56, 0.82, 0.93);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.82);
uniform vec3 sun_dir = vec3(0.4, 0.8, 0.3);
uniform float sun_glow = 1.0;
uniform float star_strength = 0.0;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(y, 0.0, 1.0), 0.5));
	if (y < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-y * 3.0, 0.0, 1.0));
	}
	vec3 sd = normalize(sun_dir);
	float s = max(dot(dir, sd), 0.0);
	// Wide glow, tight glow, then the disc itself.
	col += sun_color * pow(s, 6.0) * 0.20 * sun_glow;
	col += sun_color * pow(s, 48.0) * 0.55 * sun_glow;
	col = mix(col, sun_color * 1.35, smoothstep(0.9990, 0.9996, s));
	if (star_strength > 0.001 && y > 0.02) {
		vec3 q = floor(dir * 420.0);
		float h = hash13(q);
		float star = smoothstep(0.9984, 1.0, h);
		float tw = 0.75 + 0.25 * sin(TIME * 2.2 + h * 500.0);
		col += vec3(1.0, 0.97, 0.9) * star * tw * star_strength * smoothstep(0.02, 0.22, y);
	}
	COLOR = col;
}
