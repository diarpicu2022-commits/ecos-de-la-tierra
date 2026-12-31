shader_type canvas_item;
// Terreno en dos estados con agua de dos cuadros. La salud avanza en círculo desde el jefe.
uniform sampler2D sick_1 : filter_nearest;
uniform sampler2D well_0 : filter_nearest;
uniform sampler2D well_1 : filter_nearest;
uniform vec2 heal_center;
uniform float heal_radius = 0.0;
uniform float clock = 0.0;
uniform float calm = 0.0; // En el pueblo el borde se queda quieto a la vista: va ondulado y no picado.
varying vec2 world;
void vertex() { world = VERTEX; }
void fragment() {
	bool second = fract(clock * 0.8) > 0.5;
	vec4 sick = second ? texture(sick_1, UV) : texture(TEXTURE, UV);
	vec4 well = second ? texture(well_1, UV) : texture(well_0, UV);
	vec2 cell = floor(world / 4.0);
	float edge = distance(world, heal_center) + fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5) * 26.0;
	if (calm > 0.5) {
		vec2 p = floor(world / 2.0) * 2.0;
		edge = distance(p, heal_center) + 13.0 * sin(p.x / 21.0 + sin(p.y / 33.0) * 2.0) + 11.0 * sin(p.y / 17.0 + p.x / 47.0) + fract(sin(dot(floor(p / 2.0), vec2(12.9, 78.2))) * 43758.5) * 5.0;
	}
	COLOR = edge < heal_radius ? well : sick;
	if (calm < 0.5 && heal_radius > 1.0 && abs(edge - heal_radius) < 7.0) COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.95, 0.7), 0.75);
	// Destellos que recorren el agua.
	if (COLOR.b > COLOR.r + 0.18) {
		vec2 spot = floor(world / vec2(14.0, 6.0));
		float seed = fract(sin(dot(spot, vec2(27.1, 91.7))) * 43758.5);
		vec2 in_spot = mod(floor(world), vec2(14.0, 6.0));
		float shine = sin(clock * 1.4 + seed * 40.0);
		if (seed > 0.80 && shine > 0.35 && in_spot.y == floor(seed * 60.0) - 6.0 * floor(seed * 10.0) && abs(in_spot.x - 7.0) < shine * 5.0) COLOR.rgb += 0.22;
	}
}
