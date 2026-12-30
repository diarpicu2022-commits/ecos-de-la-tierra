shader_type canvas_item;
render_mode blend_mix;
// Sombras de nubes que cruzan el suelo, haces de sol y viñeta.
uniform float clock = 0.0;
uniform float health = 0.0;
uniform vec2 cam;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 screen = floor(UV * vec2(640.0, 360.0));
	vec2 w = floor((screen + cam) / 2.0) * 2.0;
	float cloud = n(w / 190.0 + vec2(clock * 0.05, clock * 0.02)) * 0.7 + n(w / 70.0 + vec2(clock * 0.06, 0.0)) * 0.3;
	vec4 c = vec4(0.07, 0.05, 0.2, smoothstep(0.54, 0.60, cloud) * 0.20);
	float ray = n(vec2((w.x + w.y * 0.55) / 46.0, clock * 0.08)) * n(vec2((w.x + w.y * 0.55) / 17.0, 3.0));
	float beam = smoothstep(0.36, 0.5, ray) * health * (1.0 - UV.y * 0.75) * 0.26;
	if (beam > c.a * 0.6) c = vec4(1.0, 0.95, 0.68, beam);
	vec2 q = UV - 0.5;
	float v = smoothstep(0.42, 0.78, length(q * vec2(1.0, 0.92))) * mix(0.62, 0.30, health);
	c = mix(c, vec4(0.05, 0.03, 0.12, max(c.a, v)), v);
	COLOR = c;
}
