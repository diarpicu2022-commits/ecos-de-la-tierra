shader_type canvas_item;
render_mode unshaded;
// Criatura de fuego con cuadros propios: solo late el brasero y destella al recibir un golpe.
uniform float clock = 0.0;
uniform float flicker = 1.0;
uniform float flash = 0.0;
uniform float fade = 0.0;
void fragment() {
	// COLOR ya trae la textura con su tinte: no se vuelve a multiplicar.
	vec4 c = COLOR;
	float hot = step(0.55, c.r) * step(c.b, 0.45);
	c.rgb += hot * 0.09 * sin(clock * 13.0 + UV.y * 400.0) * flicker;
	c.rgb = mix(c.rgb, vec3(1.0, 0.95, 0.86), min(flash, 0.6));
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	if (fract(sin(dot(px, vec2(12.9, 78.2))) * 43758.5) < fade) c.a = 0.0;
	COLOR = c;
}
