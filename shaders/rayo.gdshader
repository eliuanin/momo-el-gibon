// Rayos de luna o de sol que bajan entre las copas: luz suave que se suma (sin tramado
// de puntos), con el color de la luz del momento. Bordes difusos; se apagan hacia el
// piso y a lo lejos en la niebla.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

global uniform vec4 light_color;
global uniform float luz_directa;

uniform float intensidad = 0.38;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float borde = smoothstep(0.0, 0.5, 0.5 - abs(UV.x - 0.5));
	float largo = smoothstep(0.0, 0.7, UV.y) * smoothstep(1.0, 0.85, UV.y);
	float d = length(VERTEX);
	float lejos = 1.0 - smoothstep(14.0, 34.0, d);
	float cerca = smoothstep(2.5, 7.0, d);  // no tapa la cámara
	float hojas = 0.8 + 0.2 * sin(TIME * 0.7 + mundo.z * 1.3);  // las hojas se mueven
	ALBEDO = light_color.rgb * intensidad * luz_directa * borde * largo * lejos * cerca * hojas;
}
