// Brillo suave alrededor de los bichos: luz que se suma, más fuerte en el centro
// y que se desvanece en los bordes (sin el tramado de puntitos).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.92, 0.6, 1.0);
uniform float intensidad = 0.35;

void fragment() {
	float centro = pow(max(dot(NORMAL, VIEW), 0.0), 2.5);
	ALBEDO = color.rgb * intensidad * centro;
}
