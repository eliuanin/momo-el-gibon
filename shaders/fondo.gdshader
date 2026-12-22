// Selva lejana: siluetas detrás de los árboles de verdad, una capa por profundidad.
// Cada capa va del color de la niebla (la de más cerca) al del cielo (la de más lejos).
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;

global uniform vec4 fog_color;

uniform vec4 top_color : source_color = vec4(0.02, 0.03, 0.10, 1.0);
uniform float brillo = 1.0;
// 0 = pegada a la niebla, 1 = se pierde en el cielo.
uniform float lejania = 0.5;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	// El mismo degradé que sky.gdshader en esta dirección.
	float h = clamp(normalize(mundo - CAMERA_POSITION_WORLD).y * 2.2, 0.0, 1.0);
	vec3 cielo = mix(fog_color.rgb, top_color.rgb, h) * brillo;
	// Arriba se despega de la niebla; abajo los pies quedan hundidos en ella.
	float alto = smoothstep(0.0, 14.0, mundo.y);
	vec3 col = mix(fog_color.rgb, cielo, lejania) * mix(vec3(1.0), COLOR.rgb, alto);
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float d = (BAYER[p.y * 4 + p.x] / 16.0 - 0.5) / 31.0;
	vec3 s = to_srgb(clamp(col, 0.0, 1.0));
	s = floor(clamp(s + d, 0.0, 1.0) * 31.0 + 0.5) / 31.0;
	ALBEDO = to_linear(s);
}
