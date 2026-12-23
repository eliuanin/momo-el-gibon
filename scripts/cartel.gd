class_name Cartel
extends Control
## Cartel de arriba a la izquierda: dos tablas de corteza colgadas de lianas. Jugando
## muestra los puntos y los metros; en el menú, el récord.

const TAM := Vector2i(104, 52)
const REPINTAR := 0.5  # segundos: la luz de la selva cambia despacio

var _juego  # main.gd (sin tipo para no hacer una referencia circular)
var _vista: SubViewport
var _falta := 0.0


func _init(juego) -> void:
	_juego = juego
	size = Vector2(TAM)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista = Madera.vista(TAM)
	add_child(_vista)
	var p := Madera.piezas(_vista)
	Madera.liana(p, Vector2(15, -4), Vector2(16, 46))
	Madera.liana(p, Vector2(76, -4), Vector2(74, 44))
	Madera.tabla(p, Rect2(4, 5, 88, 21), 3, 0.8)
	Madera.tabla(p, Rect2(6, 28, 74, 15), 7, -1.2)
	Madera.hojas(p, Vector2(88, 27), [20, 75, 130], 11.0)
	Madera.hojas(p, Vector2(6, 8), [100, 60], 9.0)


func _process(delta: float) -> void:
	_falta -= delta
	if _falta <= 0.0:
		_falta = REPINTAR
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _draw() -> void:
	draw_texture(_vista.get_texture(), Vector2.ZERO)
	var en_menu: bool = _juego.estado == _juego.Estado.INICIO
	var puntos := str(int(_juego.mejor if en_menu else _juego.puntaje))
	var x := Letras.dibujar(self, puntos, Vector2(13, 9), Color.WHITE, 2)
	if x < 68.0:
		Letras.dibujar(self, "PTS", Vector2(x + 4, 16), Menu.AMARILLO)
	Letras.dibujar(self, "TU RÉCORD" if en_menu else "%d M" % int(_juego.distancia), Vector2(13, 32), Menu.CREMA)
