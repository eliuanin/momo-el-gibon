class_name Menu
## Pantalla de inicio (v1.14): el título, un cartel con las teclas dibujadas y los botones
## de la tienda y el ranking. Se dibuja sobre el HUD, en un cuadro de 320×240 centrado.

const CREMA := Color(1.0, 0.95, 0.82)
const AMARILLO := Color(1.0, 0.86, 0.3)
const CELESTE := Color(0.45, 0.8, 1.0)  # izquierda, igual que en el juego
const NARANJA := Color(1.0, 0.6, 0.2)  # derecha
const ROJO := Color(1.0, 0.45, 0.35)  # bichos

const LETRA := Vector2i(34, 38)  # cada letra de MOMO, con su borde
const CARTEL := Rect2(56, 84, 208, 54)

static var _letras_momo := {}


static func dibujar(ci: CanvasItem, tactil: bool, con_ranking: bool) -> void:
	var seg := Time.get_ticks_msec() / 1000.0
	_titulo(ci, seg)
	_controles(ci, tactil)
	_para_jugar(ci, tactil, seg)
	_boton(ci, Tactil.BOTON_TIENDA, "TIENDA", "" if tactil else "T")
	if con_ranking:
		_boton(ci, Tactil.BOTON_RANKING, "RANKING", "" if tactil else "R")


# ---------------------------------------------------------------- Título

static func _titulo(ci: CanvasItem, seg: float) -> void:
	for i in 4:
		var y := 8.0 + (2.0 if i % 2 == 1 else 0.0) + roundf(1.2 * sin(seg * 2.2 - i * 0.8))
		ci.draw_texture(_letra("MOMO"[i]), Vector2(95 + 32 * i, y))
	Madera.hoja(ci, Vector2(121, 60), Vector2(-0.95, -0.3), 12.0)
	Madera.hoja(ci, Vector2(121, 63), Vector2(-0.9, 0.42), 9.0)
	Madera.hoja(ci, Vector2(199, 60), Vector2(0.95, -0.3), 12.0)
	Madera.hoja(ci, Vector2(199, 63), Vector2(0.9, 0.42), 9.0)
	ci.draw_texture(Madera.tabla(84, 17, 1, 0, false), Vector2(118, 52))
	Letras.centrado(ci, "EL GIBÓN", 160, 57, CREMA)


## Letra gorda y redondeada, color banana, con luz arriba, sombra abajo y borde.
static func _letra(l: String) -> ImageTexture:
	if _letras_momo.has(l):
		return _letras_momo[l]
	var img := Image.create(LETRA.x, LETRA.y, false, Image.FORMAT_RGBA8)
	for y in LETRA.y:
		for x in LETRA.x:
			var p := Vector2(x + 0.5, y + 0.5) - Vector2(17, 17.5)
			var d := _distancia(l, p)
			var color := Color.TRANSPARENT
			if d < 0.0:
				var k := clampf((p.y + 15.0) / 30.0 + (0.06 if (x + y) % 2 == 0 else -0.06), 0.0, 1.0)
				color = Color(1.0, 0.9, 0.3).lerp(Color(0.96, 0.55, 0.12), floorf(k * 5.0) / 5.0)
				if _distancia(l, p - Vector2(0, 2)) > 0.0:
					color = Color(1.0, 0.98, 0.75)
				elif _distancia(l, p + Vector2(0, 2)) > 0.0:
					color = Color(0.72, 0.33, 0.07)
			elif d < 2.0 or _distancia(l, p - Vector2(0, 3)) < 2.0:
				color = Madera.CONTORNO
			img.set_pixel(x, y, color)
	_letras_momo[l] = ImageTexture.create_from_image(img)
	return _letras_momo[l]


## Distancia al borde de la letra (negativa adentro).
static func _distancia(l: String, p: Vector2) -> float:
	if l == "O":
		var q := p.abs() - Vector2(10.5, 11.0) + Vector2(9.0, 9.0)
		var caja := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - 9.0
		return absf(caja) - 4.2
	p.x = absf(p.x)
	var pata := Geometry2D.get_closest_point_to_segment(p, Vector2(10.5, -10.5), Vector2(10.5, 11.0))
	var medio := Geometry2D.get_closest_point_to_segment(p, Vector2(10.0, -10.5), Vector2(0, 2.0))
	return minf(p.distance_to(pata) - 4.2, p.distance_to(medio) - 3.8)


# ---------------------------------------------------------------- Controles

static func _controles(ci: CanvasItem, tactil: bool) -> void:
	for x in [CARTEL.position.x + 20, CARTEL.end.x - 22]:
		Madera.soga(ci, x, CARTEL.position.y - 9, CARTEL.position.y + 4)
	ci.draw_texture(Madera.tabla(int(CARTEL.size.x), int(CARTEL.size.y), 3, 4), CARTEL.position)
	var y := CARTEL.position.y
	for col in 2:
		var x := CARTEL.position.x + CARTEL.size.x * (0.27 if col == 0 else 0.73)
		x = roundf(x)
		if tactil:
			_mitad_pantalla(ci, Vector2(x, y + 21), col == 1)
		else:
			for lado in [-1, 1]:
				var color := ROJO if col == 1 else (CELESTE if lado < 0 else NARANJA)
				var tecla := Rect2(x - 23 if lado < 0 else x + 3, y + 9, 20, 20)
				_tecla(ci, tecla, color)
				if col == 0:
					_flecha(ci, tecla.get_center() + Vector2(0, -1), lado)
				else:
					Letras.centrado(ci, "A" if lado < 0 else "D", tecla.get_center().x + 0.5, tecla.position.y + 6, CREMA)
		Letras.centrado(ci, "AGARRAR" if col == 0 else "CACHETAZO", x, y + 40, CREMA)


static func _tecla(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_rect(r.grow_individual(0, 1, 0, 1), Madera.CONTORNO)
	ci.draw_rect(r.grow_individual(1, 0, 1, 0), Madera.CONTORNO)
	ci.draw_rect(r, color.darkened(0.62))  # el costado de la tecla
	var cara := r.grow_individual(0, 0, 0, -3)
	ci.draw_rect(cara, color.darkened(0.3))
	ci.draw_rect(Rect2(cara.position, Vector2(cara.size.x, 1)), color.lightened(0.35))


## Flecha pixelada de 11×9 centrada en `c`.
static func _flecha(ci: CanvasItem, c: Vector2, lado: int) -> void:
	c = c.floor()
	for capa in [1, 0]:
		var color := CREMA if capa == 0 else Madera.CONTORNO
		for i in 5:  # la punta
			ci.draw_rect(Rect2(c.x + (5 - i if lado > 0 else i - 5), c.y - i, 1, i * 2 + 1).grow(capa), color)
		ci.draw_rect(Rect2(c.x - 5 if lado > 0 else c.x, c.y - 1, 6, 3).grow(capa), color)


## Un celular acostado con la mitad de arriba o la de abajo prendida.
static func _mitad_pantalla(ci: CanvasItem, c: Vector2, abajo: bool) -> void:
	var r := Rect2(c - Vector2(24, 14), Vector2(48, 28))
	ci.draw_rect(r.grow(2), Madera.CONTORNO)
	ci.draw_rect(r, Color(0.1, 0.16, 0.2))
	for lado in [-1, 1]:
		var color := ROJO if abajo else (CELESTE if lado < 0 else NARANJA)
		var zona := Rect2(r.position + Vector2(0 if lado < 0 else 25, 15 if abajo else 0), Vector2(23, 13))
		ci.draw_rect(zona, color.darkened(0.3))
		_flecha(ci, zona.get_center(), lado)


static func _para_jugar(ci: CanvasItem, tactil: bool, seg: float) -> void:
	var y := 150.0
	var color := AMARILLO.lerp(Color.WHITE, 0.5 + 0.5 * sin(seg * 4.0))
	if tactil:
		Letras.centrado(ci, "TOCÁ LA PANTALLA PARA JUGAR", 160, y, color)
		return
	var antes := "TOCÁ"
	var despues := "PARA JUGAR"
	var x := roundf(160 - (Letras.ancho(antes) + Letras.ancho(despues) + 58) * 0.5)
	x = Letras.dibujar(ci, antes, Vector2(x, y), color) + 8
	for lado in [-1, 1]:
		var hundida := 1.0 if fposmod(seg, 1.4) < 0.7 == (lado < 0) else 0.0
		var tecla := Rect2(x, y - 5 + hundida, 18, 17)
		_tecla(ci, tecla, CELESTE if lado < 0 else NARANJA)
		_flecha(ci, tecla.get_center() + Vector2(0, -1), lado)
		x += 24
	Letras.dibujar(ci, despues, Vector2(x + 2, y), color)
	Letras.centrado(ci, "ESC: PAUSA", 160, y + 17, Color(CREMA, 0.75))


static func _boton(ci: CanvasItem, r: Rect2, texto: String, tecla: String) -> void:
	ci.draw_texture(Madera.tabla(int(r.size.x), int(r.size.y), 1, 0, false), r.position)
	var ancho := Letras.ancho(texto) + (20 if tecla != "" else 0)
	var x := roundf(r.get_center().x - ancho * 0.5)
	var y := roundf(r.get_center().y - 3.5)
	if tecla != "":
		_tecla(ci, Rect2(x, y - 4, 14, 15), Color(0.5, 0.85, 0.4))
		Letras.centrado(ci, tecla, x + 7, y - 1, CREMA)
		x += 20
	Letras.dibujar(ci, texto, Vector2(x, y), CREMA)
