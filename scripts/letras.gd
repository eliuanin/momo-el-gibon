class_name Letras
## Letra pixelada dibujada a mano (5×7, solo mayúsculas) para los carteles. A 320×240 se
## lee mucho mejor que la letra común de Godot, que a ese tamaño sale despareja.

const ALTO := 7
const _CELDA := Vector2i(9, 13)  # con lugar para el acento y el borde
const _ORIGEN := Vector2i(1, 4)  # dónde arranca la letra dentro de su celda
const _DIBUJOS := {
	"A": ".###. #...# #...# ##### #...# #...# #...#",
	"B": "####. #...# #...# ####. #...# #...# ####.",
	"C": ".###. #...# #.... #.... #.... #...# .###.",
	"D": "####. #...# #...# #...# #...# #...# ####.",
	"E": "##### #.... #.... ####. #.... #.... #####",
	"F": "##### #.... #.... ####. #.... #.... #....",
	"G": ".###. #...# #.... #.### #...# #...# .###.",
	"H": "#...# #...# #...# ##### #...# #...# #...#",
	"I": "### .#. .#. .#. .#. .#. ###",
	"J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
	"K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
	"L": "#.... #.... #.... #.... #.... #.... #####",
	"M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
	"N": "#...# ##..# ##..# #.#.# #..## #..## #...#",
	"O": ".###. #...# #...# #...# #...# #...# .###.",
	"P": "####. #...# #...# ####. #.... #.... #....",
	"Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
	"R": "####. #...# #...# ####. #.#.. #..#. #...#",
	"S": ".#### #.... #.... .###. ....# ....# ####.",
	"T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
	"U": "#...# #...# #...# #...# #...# #...# .###.",
	"V": "#...# #...# #...# #...# #...# .#.#. ..#..",
	"W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
	"X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
	"Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
	"Z": "##### ....# ...#. ..#.. .#... #.... #####",
	"0": ".###. #...# #...# #...# #...# #...# .###.",
	"1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
	"2": ".###. #...# ....# ...#. ..#.. .#... #####",
	"3": ".###. #...# ....# ..##. ....# #...# .###.",
	"4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
	"5": "##### #.... ####. ....# ....# #...# .###.",
	"6": ".###. #.... #.... ####. #...# #...# .###.",
	"7": "##### ....# ...#. ..#.. ..#.. ..#.. ..#..",
	"8": ".###. #...# #...# .###. #...# #...# .###.",
	"9": ".###. #...# #...# .#### ....# ....# .###.",
	"!": "# # # # # . #",
	"¡": "# . # # # # #",
	":": ". . # . # . .",
	"-": "... ... ... ### ... ... ...",
	" ": "... ... ... ... ... ... ...",
}
const _ACENTOS := {"Á": "A", "É": "E", "Í": "I", "Ó": "O", "Ú": "U", "Ñ": "N"}

static var _hoja: ImageTexture  # arriba las letras, abajo sus bordes
static var _lugar := {}  # letra -> [columna, ancho]


static func ancho(txt: String, escala := 1) -> int:
	_preparar()
	var w := 0
	for l in txt:
		w += _lugar.get(l, _lugar[" "])[1] + 1
	return maxi(w - 1, 0) * escala


## `pos` es la esquina de arriba a la izquierda. Devuelve la x donde termina.
static func dibujar(ci: CanvasItem, txt: String, pos: Vector2, color: Color, escala := 1, borde := Color(0.13, 0.06, 0.02)) -> float:
	_preparar()
	for capa in [1, 0]:  # primero todos los bordes, así no pisan la letra de al lado
		var x := pos.x
		for l in txt:
			var g: Array = _lugar.get(l, _lugar[" "])
			var de := Rect2(Vector2(g[0] * _CELDA.x, capa * _CELDA.y), _CELDA)
			var tinte := color if capa == 0 else Color(borde, borde.a * color.a)
			ci.draw_texture_rect_region(_hoja, Rect2(Vector2(x, pos.y) - Vector2(_ORIGEN * escala), _CELDA * escala), de, tinte)
			x += (g[1] + 1) * escala
	return pos.x + ancho(txt, escala)


static func centrado(ci: CanvasItem, txt: String, x: float, y: float, color: Color, escala := 1, borde := Color(0.13, 0.06, 0.02)) -> void:
	dibujar(ci, txt, Vector2(roundf(x - ancho(txt, escala) * 0.5), y), color, escala, borde)


static func _preparar() -> void:
	if _hoja != null:
		return
	var todas: Array = _DIBUJOS.keys() + _ACENTOS.keys()
	var img := Image.create(todas.size() * _CELDA.x, _CELDA.y * 2, false, Image.FORMAT_RGBA8)
	for i in todas.size():
		var filas: PackedStringArray = _DIBUJOS[_ACENTOS.get(todas[i], todas[i])].split(" ", false) if todas[i] != " " else PackedStringArray(["..."])
		_lugar[todas[i]] = [i, filas[0].length()]
		var puntos: Array[Vector2i] = []
		for y in filas.size():
			for x in filas[y].length():
				if filas[y][x] == "#":
					puntos.append(Vector2i(x, y))
		if todas[i] == "Ñ":
			puntos.append_array([Vector2i(1, -2), Vector2i(2, -2), Vector2i(3, -2)])
		elif _ACENTOS.has(todas[i]):
			var medio := filas[0].length() / 2
			puntos.append_array([Vector2i(medio, -2), Vector2i(medio + 1, -3)])
		var origen := Vector2i(i * _CELDA.x, 0) + _ORIGEN
		for p in puntos:
			img.set_pixelv(origen + p, Color.WHITE)
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					img.set_pixelv(origen + p + Vector2i(dx, dy + _CELDA.y), Color.WHITE)
	_hoja = ImageTexture.create_from_image(img)
