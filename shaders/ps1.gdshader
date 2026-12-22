// Material estilo PS1 para todo el juego.
// - Vértices redondeados a la grilla de píxeles, 320×240 o más en el celular (temblor típico).
// - Texturas 16×16 sin filtrar con mapeo afín (se deforman con la perspectiva).
// - Sombreado plano por cara (una luz direccional + ambiente).
// - Sombra de las hojas y de Momo, proyectada desde el sol o la luna.
// - Niebla por distancia hacia fog_color.
// - Color cuantizado a 15 bits con dithering Bayer 4×4.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

global uniform vec4 fog_color;
global uniform float fog_near;
global uniform float fog_far;
global uniform vec3 light_dir;
global uniform vec4 light_color;
global uniform float ambient;
global uniform float luz_directa;  // 1 = despejado, 0 = nublado o a oscuras: sin sombras
global uniform vec3 momo_pos;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec2 uv_scale = vec2(1.0);
// true: la textura se pega al mundo (piso, río) en vez de al modelo.
uniform bool world_uv = false;
// true: no recibe luz (llamas, ojos, cosas que brillan).
uniform bool emissive = false;
uniform bool use_fog = true;
// true: multiplica por el color de vértice (piso con parches de colores).
uniform bool vertex_color = false;
// Menos de 1: transparencia con tramado (como en PS1), para rayos de luz.
uniform float alpha = 1.0;
// true: le cae encima la sombra de las hojas y la de Momo (la selva; Momo y los
// bichos no, para que se vean siempre claros).
uniform bool recibe_sombra = false;
uniform sampler2D hojas : filter_linear, repeat_enable, hint_default_black;
// Más de 0: las caras que miran a la luz destellan (oro, fruta lustrada).
uniform float brillo = 0.0;

varying vec3 uv_affine;
varying vec2 uv_persp;
varying vec3 mundo;

// Hacia el sol o la luna, para las sombras y los rayos (más alto que en el cielo,
// así las sombras no quedan larguísimas). Selva.HACIA_LUZ usa el mismo valor.
const vec3 HACIA_LUZ = vec3(0.45, 1.0, -0.35);

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = UV * uv_scale;
	if (world_uv) {
		uv = mundo.xz * uv_scale;
	}
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Snap a píxel entero.
	if (clip.w > 0.0) {
		vec2 half_res = max(VIEWPORT_SIZE, vec2(320.0, 240.0)) * 0.5;
		clip.xy = round(clip.xy / clip.w * half_res) / half_res * clip.w;
	}
	POSITION = clip;
	// Truco para mapeo afín: interpolar uv*w y w, y dividir en el fragment.
	uv_affine = vec3(uv * clip.w, clip.w);
	uv_persp = uv;
}

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec2 uv = uv_affine.xy / uv_affine.z;
	// Muy cerca de la cámara (al pasar al lado o detrás de un árbol) el mapeo
	// afín se rompe del todo: ahí se usa el mapeo correcto y se mezcla de a poco.
	uv = mix(uv_persp, uv, smoothstep(1.5, 5.0, -VERTEX.z));
	vec3 col = albedo.rgb * texture(tex, uv).rgb;
	if (vertex_color) col *= to_linear(COLOR.rgb);

	if (!emissive) {
		// Normal plana por cara, a partir de las derivadas de la posición.
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(n, -VERTEX) < 0.0) n = -n;
		vec3 l = normalize((VIEW_MATRIX * vec4(normalize(light_dir), 0.0)).xyz);
		float diff = max(dot(n, l), 0.0);
		col *= vec3(ambient) + to_linear(light_color.rgb) * diff * (1.0 - ambient);
		if (brillo > 0.0) {
			float destello = pow(max(dot(n, normalize(l - normalize(VERTEX))), 0.0), 12.0);
			col += (albedo.rgb * 0.5 + 0.3) * destello * brillo;
		}
	}

	if (recibe_sombra) {
		// Sombra de las hojas: manchas de luz y sombra que caen en diagonal sobre todo
		// lo que está debajo de las copas.
		vec2 suelo = mundo.xz - HACIA_LUZ.xz * mundo.y;
		float sombra = smoothstep(0.35, 0.65, texture(hojas, suelo * 0.07).r);
		float bajo_copa = 1.0 - smoothstep(5.0, 8.0, mundo.y);
		// Sombra redonda de Momo: más chica y marcada cuanto más cerca está del piso.
		float alto = momo_pos.y - mundo.y;
		float radio = 0.55 + 0.08 * alto;
		float de_momo = 1.0 - smoothstep(radio * 0.4, radio, distance(mundo.xz, momo_pos.xz - HACIA_LUZ.xz * alto * 0.15));
		de_momo *= step(0.8, alto) * 0.75;
		float luz_hojas = mix(1.0, mix(1.9, 0.85, sombra), bajo_copa * luz_directa);
		luz_hojas *= 1.0 - de_momo * mix(0.4, 1.0, luz_directa);
		col *= luz_hojas;
	}

	if (use_fog) {
		float f = clamp((length(VERTEX) - fog_near) / (fog_far - fog_near), 0.0, 1.0);
		// fog_color ya llega en lineal (Godot convierte los colores globales).
		col = mix(col, fog_color.rgb, f);
	}

	// 15 bits (5 por canal) con dithering ordenado.
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	if (alpha < 1.0 && BAYER[p.y * 4 + p.x] / 16.0 >= alpha) discard;
	float d = (BAYER[p.y * 4 + p.x] / 16.0 - 0.5) / 31.0;
	vec3 s = to_srgb(clamp(col, 0.0, 1.0));
	s = floor(clamp(s + d, 0.0, 1.0) * 31.0 + 0.5) / 31.0;
	ALBEDO = to_linear(s);
}
