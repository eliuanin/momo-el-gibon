class_name Fondo
extends Node3D
## Selva lejana en capas, detrás de los árboles de verdad. Sigue a la cámara y se corre
## de costado cuando el camino "dobla": la capa de cerca se mueve más y la lejana casi nada.

# [distancia, lejanía (0 niebla, 1 cielo), alto de los árboles, cuánto se corre]
const CAPAS := [
	[60.0, 0.22, 21.0, 9.0],
	[71.0, 0.48, 29.0, 5.0],
	[82.0, 0.72, 37.0, 2.0],
]
const CURVA := 0.022  # qué tan seguido dobla el camino (radianes por metro)

var _capas: Array[Node3D] = []
var _mats: Array[ShaderMaterial] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for c: Array in CAPAS:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fondo.gdshader")
		mat.set_shader_parameter("lejania", c[1])
		var capa := Node3D.new()
		capa.position.z = -c[0]
		add_child(capa)
		Selva.capa_lejana(capa, c[0] * 1.25 + c[3], c[2], mat, rng)
		_capas.append(capa)
		_mats.append(mat)


func seguir(z: float) -> void:
	position.z = z
	for i in _capas.size():
		_capas[i].position.x = sin(z * CURVA) * CAPAS[i][3]


func pintar(cielo: Color, brillo: float) -> void:
	for m in _mats:
		m.set_shader_parameter("top_color", cielo)
		m.set_shader_parameter("brillo", brillo)
