class_name Hojas
## Corona de hojas que se cierra sobre el punto donde hay que tocar (ramas y bichos).
## La punta de cada hoja marca el borde: cuando toca el círculo blanco, ese es el momento.

const CANTIDAD := 8
const INCLINADAS := 0.3  # cuánto se tuercen las hojas hacia el lado de giro
const GIRO := 1.5  # cuánto gira la corona mientras se cierra (radianes)

const BORDE := Color(0.04, 0.03, 0.07)
const TALLO := Color(0.38, 0.75, 0.24)
# Color claro y oscuro de cada corona.
const CELESTE: Array[Color] = [Color(0.51, 0.83, 1.0), Color(0.19, 0.5, 0.84)]
const NARANJA: Array[Color] = [Color(1.0, 0.67, 0.27), Color(0.84, 0.36, 0.09)]
const ROJO: Array[Color] = [Color(1.0, 0.38, 0.31), Color(0.71, 0.12, 0.14)]

# Media hoja: x va del tallo (0) a la punta (1), y es el ancho (0 a 1).
const FORMA: Array[Vector2] = [
	Vector2(0, 0), Vector2(0.08, 0.55), Vector2(0.25, 0.95), Vector2(0.42, 1.0),
	Vector2(0.6, 0.8), Vector2(0.8, 0.4), Vector2(1, 0)]

static var _mallas := {}  # cada hoja se arma una sola vez por color y tamaño


## `radio`: distancia del centro a las puntas. `r`: cuánto se cerró (0 a 1).
## `lado`: -1 o 1, para qué lado gira.
static func dibujar(ci: CanvasItem, centro: Vector2, radio: float, r: float, lado: int, colores: Array[Color], medida: Vector2) -> void:
	var malla := _malla(colores, medida)
	for k in CANTIDAD:
		var a := lado * r * GIRO + TAU * k / CANTIDAD
		var tallo := centro + Vector2.from_angle(a) * (radio + medida.x - 1.0)
		ci.draw_mesh(malla, null, Transform2D(a + PI + INCLINADAS * lado, tallo))


static func _malla(colores: Array[Color], medida: Vector2) -> ArrayMesh:
	var clave := [colores[0], medida]
	if _mallas.has(clave):
		return _mallas[clave]
	var arriba := PackedVector2Array()
	var abajo := PackedVector2Array()
	for p in FORMA:
		arriba.append(Vector2(p.x * medida.x, p.y * medida.y * 0.5))
		abajo.append(Vector2(p.x * medida.x, -p.y * medida.y * 0.5))
	var entera := arriba.duplicate()
	for i in range(abajo.size() - 2, 0, -1):
		entera.append(abajo[i])
	var puntos := PackedVector2Array()
	var tintas := PackedColorArray()
	var nervio := colores[1].darkened(0.45)
	# De atrás para adelante: contorno, las dos mitades, tallo y nervaduras.
	_linea(puntos, tintas, Vector2(-6, 1.4), Vector2.ZERO, 3.6, BORDE)
	_poligono(puntos, tintas, Geometry2D.offset_polygon(entera, 1.0)[0], BORDE)
	_poligono(puntos, tintas, arriba, colores[0])
	_poligono(puntos, tintas, abajo, colores[0].lerp(colores[1], 0.55))
	_linea(puntos, tintas, Vector2(-5, 1.2), Vector2.ZERO, 1.7, TALLO)
	_linea(puntos, tintas, Vector2.ZERO, Vector2(medida.x * 0.86, 0), 1.1, nervio)
	for x: float in [0.2, 0.42, 0.62]:
		for s: float in [-1.0, 1.0]:
			_linea(puntos, tintas, Vector2(x * medida.x, 0),
				Vector2((x + 0.14) * medida.x, s * medida.y * (0.36 - 0.18 * x)), 0.9, nervio)
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_COLOR] = tintas
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	_mallas[clave] = malla
	return malla


static func _poligono(puntos: PackedVector2Array, tintas: PackedColorArray, forma: PackedVector2Array, color: Color) -> void:
	for i in Geometry2D.triangulate_polygon(forma):
		puntos.append(forma[i])
		tintas.append(color)


static func _linea(puntos: PackedVector2Array, tintas: PackedColorArray, a: Vector2, b: Vector2, ancho: float, color: Color) -> void:
	var n := (b - a).normalized().orthogonal() * ancho * 0.5
	_poligono(puntos, tintas, PackedVector2Array([a + n, b + n, b - n, a - n]), color)
