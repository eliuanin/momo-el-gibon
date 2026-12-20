// Rayos de luz de luna: luz suave que se suma (sin tramado de puntos), más fuerte
// arriba, entre las copas, y que se apaga hacia el piso y a lo lejos en la niebla.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.45, 0.62, 0.85, 1.0);
uniform float intensidad = 0.09;

varying float altura;

void vertex() {
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float arriba = smoothstep(0.0, 8.0, altura);  // más fuerte arriba
	float lejos = 1.0 - smoothstep(6.0, 22.0, length(VERTEX));  // se apaga en la niebla
	float cerca = smoothstep(2.0, 6.0, length(VERTEX));  // no tapa la cámara
	ALBEDO = color.rgb * intensidad * arriba * lejos * cerca;
}
