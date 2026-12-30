shader_type canvas_item;
render_mode unshaded;
// Da vida a un sprite quieto: respira y las llamas ondulan hacia arriba.
uniform float clock = 0.0;
uniform float flicker = 1.0;
uniform float flash = 0.0;
uniform float fade = 0.0;
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * size);
	float top = 1.0 - UV.y;
	float wave = sin(px.y * 0.55 + clock * 9.0) * top * top * 2.2 * flicker;
	vec4 c = texture(TEXTURE, (px + vec2(floor(wave + 0.5), 0.0) + 0.5) / size);
	if (UV.x < 0.02 || UV.x > 0.98) c.a = 0.0;
	float hot = step(0.55, c.r) * step(c.b, 0.45);
	c.rgb += hot * 0.10 * sin(clock * 13.0 + px.y * 0.3) * flicker;
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	float grain = fract(sin(dot(px, vec2(12.9, 78.2))) * 43758.5);
	if (grain < fade) c.a = 0.0;
	COLOR = c;
}
