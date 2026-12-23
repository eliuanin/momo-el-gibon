class_name Menu
extends Node
## Pantalla de inicio (v1.14): el título, un cartel con las teclas y los botones de la
## tienda y el ranking. Los carteles son modelos 3D con el look PS1 y la luz de la selva
## (madera.gd); encima van solo los textos. Todo en un cuadro de 320×240 centrado.

const CREMA := Color(0.95, 0.92, 0.80)
const AMARILLO := Color(0.98, 0.82, 0.20)
const CELESTE := Color(0.30, 0.62, 0.95)  # izquierda, igual que en el juego
const NARANJA := Color(0.95, 0.48, 0.12)  # derecha
const ROJO := Color(0.88, 0.26, 0.20)  # bichos
const VERDE := Color(0.27, 0.62, 0.30)
const BORDE := Color(0.03, 0.03, 0.06)

const CARTEL := Rect2(56, 84, 208, 54)
const COLUMNAS := [112.0, 208.0]  # agarrar y cachetazo

var _vista: SubViewport
var _letras: Array[Node3D] = []
var _teclado: Node3D  # lo que solo se ve con teclado
var _dedos: Node3D  # lo que solo se ve en el celular
var _para_arrancar: Array[Node3D] = []


func _init() -> void:
	_vista = Madera.vista(Vector2i(320, 240))
	add_child(_vista)
	var p := Madera.piezas(_vista)
	_teclado = Node3D.new()
	_dedos = Node3D.new()
	p.add_child(_teclado)
	p.add_child(_dedos)

	for i in 4:
		_letras.append(Madera.letra(p, "MOMO"[i], Vector2(112 + 32 * i, 28 + (i % 2) * 2)))
	Madera.tabla(p, Rect2(116, 51, 88, 18), 6, 0.0)
	Madera.hojas(p, Vector2(118, 60), [160, 205, 120], 14.0)
	Madera.hojas(p, Vector2(202, 60), [20, -25, 60], 14.0)

	for x in [76, 243]:
		Madera.liana(p, Vector2(x, 62), Vector2(x, 134))
	var alto := CARTEL.size.y / 3.0
	for k in 3:
		var caja := Rect2(CARTEL.position + Vector2([0, 3, -2][k], alto * k), Vector2([206, 204, 210][k], alto - 0.5))
		Madera.tabla(p, caja, 10 + k, [0.3, -0.3, 0.2][k])
	Madera.hojas(p, Vector2(262, 88), [-20, 35, 85], 13.0)
	Madera.hojas(p, Vector2(57, 134), [150, 100, 200], 12.0)

	for lado in 2:
		var color := CELESTE if lado == 0 else NARANJA
		Madera.tecla(_teclado, _caja_tecla(0, lado), color)
		Madera.tecla(_teclado, _caja_tecla(1, lado), ROJO)
		_para_arrancar.append(Madera.tecla(_teclado, _caja_arrancar(lado), color))
		for abajo in 2:
			var zona := _caja_zona(abajo, lado)
			Madera.tecla(_dedos, zona, ROJO if abajo else color)
			zona.position.y += -14 if abajo else 14
			Madera.tecla(_dedos, zona, Color(0.16, 0.18, 0.22))  # la otra mitad, apagada

	Madera.tabla(p, Tactil.BOTON_TIENDA, 21, 0.6)
	Madera.tecla(_teclado, _caja_letra(Tactil.BOTON_TIENDA), VERDE)


## El ranking puede estar apagado: su botón se arma aparte.
func con_ranking() -> void:
	Madera.tabla(Madera.piezas(_vista), Tactil.BOTON_RANKING, 25, -0.6)
	Madera.tecla(_teclado, _caja_letra(Tactil.BOTON_RANKING), VERDE)


static func _caja_tecla(col: int, lado: int) -> Rect2:
	return Rect2(COLUMNAS[col] + (-24 if lado == 0 else 3), CARTEL.position.y + 7, 21, 21)


static func _caja_zona(col: int, lado: int) -> Rect2:
	return Rect2(COLUMNAS[col] + (-24 if lado == 0 else 1), CARTEL.position.y + (18 if col == 1 else 4), 23, 13)


static func _caja_arrancar(lado: int) -> Rect2:
	return Rect2(121 + 23 * lado, 144, 20, 19)


static func _caja_letra(boton: Rect2) -> Rect2:
	return Rect2(boton.position + Vector2(14, 4), Vector2(16, 16))


## `se_ve` es falso con la tienda, el ranking o el sonido abiertos, y durante la partida.
func animar(se_ve: bool, tactil: bool) -> void:
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if se_ve else SubViewport.UPDATE_DISABLED
	if not se_ve:
		return
	_teclado.visible = not tactil
	_dedos.visible = tactil
	var seg := Time.get_ticks_msec() / 1000.0
	for i in _letras.size():  # se hamacan apenas, una atrás de la otra
		_letras[i].rotation = Vector3(0.12 * sin(seg * 1.7 - i * 0.7), 0.35 * sin(seg * 1.3 - i * 0.6), 0.05 * sin(seg * 1.9 - i))
	for lado in 2:
		_para_arrancar[lado].position.z = -4.0 if _hundida(lado, seg) else 0.0


static func _hundida(lado: int, seg: float) -> bool:
	return (fposmod(seg, 1.4) < 0.7) == (lado == 0)


func dibujar(ci: CanvasItem, tactil: bool, ranking: bool) -> void:
	ci.draw_texture(_vista.get_texture(), Vector2.ZERO)
	Letras.centrado(ci, "EL GIBÓN", 160, 57, CREMA, 1, BORDE)
	for col in 2:
		Letras.centrado(ci, ["AGARRAR", "CACHETAZO"][col], COLUMNAS[col], CARTEL.position.y + 42, CREMA, 1, BORDE)
		for lado in 2:
			var caja := _caja_zona(col, lado) if tactil else _caja_tecla(col, lado)
			if tactil or col == 0:
				_flecha(ci, caja.get_center(), lado)
			else:
				Letras.centrado(ci, "AD"[lado], caja.get_center().x + 0.5, caja.position.y + 7, CREMA, 1, BORDE)

	var seg := Time.get_ticks_msec() / 1000.0
	var color := AMARILLO.lerp(CREMA, 0.5 + 0.5 * sin(seg * 4.0))
	if tactil:
		Letras.centrado(ci, "TOCÁ LA PANTALLA PARA JUGAR", 160, 150, color, 1, BORDE)
	else:
		Letras.dibujar(ci, "TOCÁ", Vector2(91, 150), color, 1, BORDE)
		for lado in 2:
			_flecha(ci, _caja_arrancar(lado).get_center(), lado)
		Letras.dibujar(ci, "PARA JUGAR", Vector2(172, 150), color, 1, BORDE)
		Letras.centrado(ci, "ESC: PAUSA", 160, 168, Color(CREMA, 0.75), 1, BORDE)

	_texto_boton(ci, Tactil.BOTON_TIENDA, "TIENDA", "" if tactil else "T")
	if ranking:
		_texto_boton(ci, Tactil.BOTON_RANKING, "RANKING", "" if tactil else "R")


func _texto_boton(ci: CanvasItem, r: Rect2, texto: String, letra: String) -> void:
	var y := r.position.y + 9
	if letra == "":
		Letras.centrado(ci, texto, r.get_center().x, y, CREMA, 1, BORDE)
		return
	Letras.centrado(ci, letra, _caja_letra(r).get_center().x + 0.5, y, CREMA, 1, BORDE)
	Letras.dibujar(ci, texto, Vector2(r.position.x + 36, y), CREMA, 1, BORDE)


## Flecha pixelada de 11×9 centrada en `c`.
static func _flecha(ci: CanvasItem, c: Vector2, lado: int) -> void:
	c = c.floor()
	for capa in [1, 0]:
		var color := CREMA if capa == 0 else BORDE
		for i in 5:  # la punta
			ci.draw_rect(Rect2(c.x + (5 - i if lado == 1 else i - 5), c.y - i, 1, i * 2 + 1).grow(capa), color)
		ci.draw_rect(Rect2(c.x - 5 if lado == 1 else c.x, c.y - 1, 6, 3).grow(capa), color)
