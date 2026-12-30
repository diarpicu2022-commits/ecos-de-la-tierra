shader_type canvas_item;
// Planta que se mece, se aparta al paso y se vuelve translúcida si tapa a quien juega.
uniform sampler2D well : filter_nearest;
uniform vec2 heal_center;
uniform float heal_radius = 0.0;
uniform float clock = 0.0;
uniform vec2 hero;
uniform float sway = 1.0;
uniform float bend = 0.0;
uniform float tall = 0.0;
varying vec2 world;
varying flat vec2 foot;
void vertex() {
	foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float top = 1.0 - UV.y;
	float gust = sin(clock * 1.6 - foot.x * 0.012 + foot.y * 0.006) + 0.45 * sin(clock * 4.1 + foot.x * 0.09);
	float push = gust * sway * top;
	vec2 d = foot - hero;
	float near = length(d);
	if (bend > 0.0 && near < 24.0) push += (d.x < 0.0 ? -1.0 : 1.0) * bend * top * (1.0 - near / 24.0);
	VERTEX.x += push;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	COLOR = distance(foot, heal_center) < heal_radius ? texture(well, UV) : texture(TEXTURE, UV);
	if (tall > 0.5 && foot.y > hero.y + 2.0 && distance(world, hero - vec2(0.0, 20.0)) < 34.0) COLOR.a *= 0.38;
}
