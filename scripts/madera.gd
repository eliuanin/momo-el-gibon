class_name Madera
## Tablas de madera pixeladas para los carteles: vetas, nudos, cantos con luz y clavos.
## Cada tabla se pinta una sola vez y queda guardada (también al volver a jugar).

const CONTORNO := Color(0.13, 0.06, 0.02)
const TONOS: Array[Color] = [  # de la veta más oscura a la más clara
	Color(0.36, 0.19, 0.08), Color(0.47, 0.26, 0.11), Color(0.57, 0.33, 0.15),
	Color(0.65, 0.40, 0.19), Color(0.73, 0.47, 0.24)]
const LUZ := Color(0.87, 0.63, 0.35)
const SOMBRA := Color(0.27, 0.13, 0.05)
const HOJA := Color(0.36, 0.68, 0.22)
const HOJA_LUZ := Color(0.58, 0.85, 0.32)
const HOJA_OSCURA := Color(0.08, 0.24, 0.07)

static var _hechas := {}


## Cartel de `tablones` tablas apiladas. `desparejo`: cuánto entra cada punta.
static func tabla(ancho: int, alto: int, tablones := 1, desparejo := 0, clavos := true) -> ImageTexture:
	var clave := [ancho, alto, tablones, desparejo, clavos]
	if _hechas.has(clave):
		return _hechas[clave]
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = hash(clave)
	for k in tablones:
		var y0 := alto * k / tablones
		var y1 := alto * (k + 1) / tablones
		var x0 := r.randi_range(0, desparejo) if tablones > 1 else 0
		var x1 := ancho - (r.randi_range(0, desparejo) if tablones > 1 else 0)
		_tablon(img, Rect2i(x0, y0, x1 - x0, y1 - y0), r, clavos)
	_hechas[clave] = ImageTexture.create_from_image(img)
	return _hechas[clave]


static func _tablon(img: Image, caja: Rect2i, r: RandomNumberGenerator, clavos: bool) -> void:
	var w := caja.size.x
	var h := caja.size.y
	var fase := r.randf() * 50.0
	var tono := r.randf_range(-0.35, 0.35)
	var nudo := Vector2(r.randf_range(0.3, 0.8) * w, r.randf_range(0.35, 0.65) * h)
	for y in h:
		for x in w:
			# Esquinas apenas redondeadas.
			var ex := mini(x, w - 1 - x)
			var ey := mini(y, h - 1 - y)
			if ex + ey < 2:
				continue
			var color: Color
			if ex == 0 or ey == 0 or ex + ey == 2:
				color = CONTORNO
			elif y == 1:
				color = LUZ
			elif y == h - 2 or x == w - 2:
				color = SOMBRA
			else:
				# Vetas a lo largo, que ondean y se abren alrededor del nudo.
				var d := (Vector2(x, y) - nudo) * Vector2(0.32, 1.0)
				var abre := 3.2 * exp(-d.length_squared() / 14.0) * signf(d.y)
				var veta := y - abre + 1.3 * sin(x * 0.045 + fase) + 0.6 * sin(x * 0.13 + fase * 2.0)
				var v := 2.3 + tono + 1.1 * sin(veta * 1.45 + fase) + 0.7 * sin(veta * 0.6 + x * 0.02)
				color = TONOS[clampi(roundi(v), 0, 4)]
				if d.length() < 1.0:
					color = SOMBRA
				elif d.length() < 1.9:
					color = TONOS[1]
				if x == 1:
					color = LUZ.lerp(color, 0.4)
			img.set_pixel(caja.position.x + x, caja.position.y + y, color)
	if clavos and h >= 9:
		for x in [4, w - 6]:
			var p := caja.position + Vector2i(x, h / 2 - 1)
			img.fill_rect(Rect2i(p, Vector2i(3, 3)), SOMBRA)
			img.fill_rect(Rect2i(p, Vector2i(2, 2)), Color(0.55, 0.53, 0.5))
			img.set_pixelv(p, Color(0.92, 0.9, 0.84))


## Hojita con contorno y nervadura, que sale de `p` hacia `dir`.
static func hoja(ci: CanvasItem, p: Vector2, dir: Vector2, largo := 9.0) -> void:
	var n := dir.orthogonal()
	var punta := p + dir * largo
	var forma := func(g: float, extra: float) -> PackedVector2Array:
		return PackedVector2Array([p - dir * extra, p + dir * largo * 0.35 + n * g, p + dir * largo * 0.7 + n * g * 0.75,
			punta + dir * extra, p + dir * largo * 0.7 - n * g * 0.75, p + dir * largo * 0.35 - n * g])
	ci.draw_colored_polygon(forma.call(largo * 0.3 + 1.2, 1.2), HOJA_OSCURA)
	ci.draw_colored_polygon(forma.call(largo * 0.3, 0.0), HOJA)
	ci.draw_line(p, p + dir * largo * 0.8, HOJA_LUZ, 1.0)


## Soga que cuelga de arriba y sostiene un cartel.
static func soga(ci: CanvasItem, x: float, y0: float, y1: float) -> void:
	ci.draw_rect(Rect2(x - 1, y0, 4, y1 - y0), CONTORNO)
	ci.draw_rect(Rect2(x, y0, 2, y1 - y0), Color(0.72, 0.58, 0.34))
	var y := y0
	while y < y1 - 1:
		ci.draw_rect(Rect2(x + int(y) / 2 % 2, y, 1, 1), Color(0.48, 0.35, 0.17))
		y += 2.0
