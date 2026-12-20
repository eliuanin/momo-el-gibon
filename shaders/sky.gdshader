// Cielo de noche: degradé, estrellas y luna grande. Va en una esfera que sigue a la cámara.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

global uniform vec4 fog_color;

uniform vec4 top_color : source_color = vec4(0.02, 0.03, 0.10, 1.0);
uniform vec3 moon_dir = vec3(0.35, 0.45, -1.0);
uniform vec4 moon_color : source_color = vec4(0.92, 0.94, 0.85, 1.0);
// Eventos: brillo general (apagón y relámpagos) y nubes que tapan luna y estrellas (tormenta).
uniform float brillo = 1.0;
uniform float nubes = 0.0;
// Ciclo de día y noche: 0 = noche (luna y estrellas), 1 = día (sol, sin estrellas).
uniform float dia = 0.0;
uniform vec4 sun_color : source_color = vec4(1.0, 0.93, 0.6, 1.0);

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
}

void fragment() {
	vec3 d = normalize(dir);
	float h = clamp(d.y * 2.2, 0.0, 1.0);
	vec3 col = mix(to_linear(fog_color.rgb), top_color.rgb, h);
	// Estrellas en una grilla de direcciones.
	vec3 cell = floor(d * 140.0);
	if (hash(cell) > 0.993 && d.y > 0.12) col = mix(col, vec3(0.9), 0.8 * (1.0 - nubes) * (1.0 - dia));
	// Luna.
	float m = dot(d, normalize(moon_dir));
	vec3 astro = mix(moon_color.rgb * (0.85 + 0.15 * hash(floor(d * 300.0))), sun_color.rgb, dia);
	if (m > 0.9965) col = mix(astro, col, nubes);
	else if (m > 0.990) col += mix(vec3(0.05, 0.06, 0.09), vec3(0.35, 0.3, 0.15), dia) * (m - 0.990) / 0.0065 * (1.0 - nubes);
	col *= brillo;
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float dd = (BAYER[p.y * 4 + p.x] / 16.0 - 0.5) / 31.0;
	vec3 s = to_srgb(clamp(col, 0.0, 1.0));
	s = floor(clamp(s + dd, 0.0, 1.0) * 31.0 + 0.5) / 31.0;
	ALBEDO = to_linear(s);
}
