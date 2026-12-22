class_name Tienda
extends Control
## Tienda de skins y sombreros (boceto: pestañas, grilla y "así queda" a la izquierda).
## Lo comprado y lo puesto se guarda en user://save.cfg, junto con las esmeraldas.

## Lo que se vende, en el orden de la grilla (hasta 6 por pestaña). Los precios son en
## esmeraldas; lo que sale 0 ya viene con el juego.
const CATALOGO := {
	"skin": [
		{"id": "clasico", "nombre": "CLÁSICO", "precio": 0},
		{"id": "pelado", "nombre": "PELADO", "precio": 200},
		{"id": "dorado", "nombre": "DORADO", "precio": 200},
		{"id": "calzones", "nombre": "CALZONES", "precio": 200},
	],
	"sombrero": [
		{"id": "banana", "nombre": "BANANA", "precio": 0},
		{"id": "manzana", "nombre": "MANZANA", "precio": 200},
		{"id": "sandia", "nombre": "SANDÍA", "precio": 200},
		{"id": "uvas", "nombre": "UVAS", "precio": 200},
		{"id": "mandarinas", "nombre": "MANDARINAS", "precio": 200},
		{"id": "pirata", "nombre": "PIRATA", "precio": 200},
	],
}
const PESTANAS := ["skin", "sombrero"]
const TITULOS := {"skin": "SKINS", "sombrero": "SOMBREROS"}
const COLUMNAS := 3

const AMARILLO := Color(1.0, 0.86, 0.3)
const VERDE := Color(0.5, 1.0, 0.55)
const ROJO := Color(1.0, 0.45, 0.35)
const MADERA := Color(0.42, 0.25, 0.12)
const MADERA_OSCURA := Color(0.2, 0.11, 0.05)
const BORDE := Color(0.08, 0.04, 0.02)
# Zonas de la pantalla; las que se tocan también funcionan con el mouse o el dedo.
const VISTA := Rect2(9, 46, 92, 130)  # donde se ve a Momo girando
const BOTON := Rect2(9, 196, 92, 18)
const CERRAR := Rect2(297, 4, 19, 19)
const ICONO := Vector2(58, 48)

var skin := "clasico"  # lo que lleva puesto
var sombrero := "banana"

var _juego: Node
var _comprados := {"skin": [], "sombrero": []}
var _pestana := 0
var _elegido := {"skin": 0, "sombrero": 0}
var _mensaje := ""
var _mensaje_color := Color.WHITE
var _mensaje_t := 0.0
var _vista: SubViewport
var _modelo: Momo
var _iconos := {"skin": [], "sombrero": []}


func _init(juego: Node) -> void:
	_juego = juego
	visible = false
	size = Vector2(320, 240)  # main.gd la centra si la pantalla es más grande
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cargar()


func abrir(si: bool) -> void:
	visible = si
	if si:
		if _vista == null:
			_crear_vistas()
		for tipo in PESTANAS:  # arranca parado en lo que llevás puesto
			_elegido[tipo] = _indice(tipo, get(tipo))
		_mensaje_t = 0.0
		_probar()
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED


## Flechas: elegir. Q / E: pestaña. Enter: comprar o poner. (T y Esc los maneja main.gd.)
## Con el mouse o el dedo (tactil.gd) se tocan las tarjetas, las pestañas, el botón y la cruz.
func entrada(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tocar(event.position)
		return
	var accion := ""
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: accion = "izq"
			KEY_RIGHT: accion = "der"
			KEY_UP: accion = "arriba"
			KEY_DOWN: accion = "abajo"
			KEY_Q, KEY_E, KEY_TAB: accion = "pestana"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: accion = "comprar"
		if event.echo and accion in ["pestana", "comprar"]:
			return
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: accion = "izq"
			JOY_BUTTON_DPAD_RIGHT: accion = "der"
			JOY_BUTTON_DPAD_UP: accion = "arriba"
			JOY_BUTTON_DPAD_DOWN: accion = "abajo"
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER: accion = "pestana"
			JOY_BUTTON_A: accion = "comprar"
	if accion == "":
		return
	if accion == "comprar":
		_comprar_o_poner()
		return
	if accion == "pestana":
		_elegir(1 - _pestana, _elegido[PESTANAS[1 - _pestana]])
	else:
		_elegir(_pestana, _elegido[_tipo()] + {"izq": -1, "der": 1, "arriba": -COLUMNAS, "abajo": COLUMNAS}[accion])


func tocar(p: Vector2) -> void:
	if CERRAR.grow(3.0).has_point(p):
		_juego._abrir_tienda(false)
	elif BOTON.has_point(p):
		_comprar_o_poner()
	else:
		for i in PESTANAS.size():
			if _caja_pestana(i).has_point(p) and i != _pestana:
				_elegir(i, _elegido[PESTANAS[i]])
				return
		for i in CATALOGO[_tipo()].size():
			if _caja_tarjeta(i).has_point(p):
				_elegir(_pestana, i)
				return


func _elegir(pestana: int, i: int) -> void:
	if i < 0 or i >= CATALOGO[PESTANAS[pestana]].size():
		return
	_pestana = pestana
	_elegido[_tipo()] = i
	_juego.sfx.play("conga", 2.0, -6.0)
	_mensaje_t = 0.0
	_probar()


func _caja_pestana(i: int) -> Rect2:
	return Rect2(112 + 64 * i, 32, 60 if i == 0 else 74, 17)


func _caja_tarjeta(i: int) -> Rect2:
	return Rect2(114 + 67 * (i % COLUMNAS), 52 + 83 * (i / COLUMNAS), 64, 80)


func _comprar_o_poner() -> void:
	var tipo := _tipo()
	var cosa := _cosa()
	if not _es_mio(tipo, cosa):
		var falta: int = cosa.precio - _juego.esmeraldas
		if falta > 0:
			_avisar("Te faltan %d" % falta, ROJO)
			_juego.sfx.play("conga", 0.7)
			return
		_juego.esmeraldas -= cosa.precio
		_comprados[tipo].append(cosa.id)
		_avisar("¡Es tuyo!", VERDE)
		_juego.sfx.play("grito_brillo", 1.0, -4.0)
	elif get(tipo) == cosa.id:
		return  # ya lo lleva puesto
	else:
		_avisar("¡Puesto!", VERDE)
		_juego.sfx.play("plop")
	set(tipo, cosa.id)
	_guardar()
	_juego.momo.vestir(skin, sombrero)


func _tipo() -> String:
	return PESTANAS[_pestana]


func _cosa() -> Dictionary:
	return CATALOGO[_tipo()][_elegido[_tipo()]]


func _es_mio(tipo: String, cosa: Dictionary) -> bool:
	return cosa.precio == 0 or _comprados[tipo].has(cosa.id)


func _indice(tipo: String, id: String) -> int:
	for i in CATALOGO[tipo].size():
		if CATALOGO[tipo][i].id == id:
			return i
	return -1


func _avisar(texto: String, color: Color) -> void:
	_mensaje = texto
	_mensaje_color = color
	_mensaje_t = 2.0


# ---------------------------------------------------------------- Guardado

func _cargar() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") != OK:
		return
	for tipo in PESTANAS:
		_comprados[tipo] = Array(cf.get_value("tienda", "comprados_" + tipo, []))
		var id: String = cf.get_value("tienda", tipo, get(tipo))
		var i := _indice(tipo, id)
		if i >= 0 and _es_mio(tipo, CATALOGO[tipo][i]):
			set(tipo, id)


func _guardar() -> void:
	var cf := ConfigFile.new()
	cf.load("user://save.cfg")  # conserva lo que haya
	for tipo in PESTANAS:
		cf.set_value("tienda", "comprados_" + tipo, _comprados[tipo])
		cf.set_value("tienda", tipo, get(tipo))
	cf.save("user://save.cfg")
	_juego._guardar_esmeraldas()


# ---------------------------------------------------------------- Modelos 3D

## Momo girando a la izquierda y una foto de cada cosa para las tarjetas.
func _crear_vistas() -> void:
	_vista = _crear_vista(VISTA.size, Vector3(0, 0.08, 3.1), 31.0)
	PS1.add_mesh(_vista, PS1.cylinder(0.5, 0.08, 10), PS1.mat(Color(0.5, 0.32, 0.16), "corteza", Vector2(3, 1)), Vector3(0, -0.53, 0))
	_modelo = _crear_momo(_vista, "clasico", "banana")
	for cosa in CATALOGO.skin:
		var v := _crear_vista(ICONO, Vector3(0, 0.13, 2.6), 27.0)
		_crear_momo(v, cosa.id, "banana").rotation.y = PI + 0.45
		_iconos.skin.append(v)
	for cosa in CATALOGO.sombrero:
		var v := _crear_vista(ICONO, Vector3(0, 0.58, 2.6), 19.0)
		_crear_momo(v, "clasico", cosa.id).rotation.y = PI + 0.45
		_iconos.sombrero.append(v)


func _crear_vista(tam: Vector2, camara: Vector3, fov: float) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(tam)
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(v)
	var c := Camera3D.new()
	c.position = camara
	c.fov = fov
	v.add_child(c)
	return v


## Momo parado, con los nudillos cerca del piso y mirando a la cámara.
func _crear_momo(donde: Node, que_skin: String, que_sombrero: String) -> Momo:
	var m := Momo.new()
	m.vestir(que_skin, que_sombrero)
	donde.add_child(m)
	m.rotation.y = PI
	_posar(m)
	return m


func _posar(m: Momo) -> void:
	m.set_hands(m.to_global(Vector3(-0.40, -0.40, -0.05)), m.to_global(Vector3(0.40, -0.40, -0.05)))


## Le pone al Momo de la vista lo elegido, más lo que ya lleva de la otra pestaña.
func _probar() -> void:
	var puesto := {"skin": skin, "sombrero": sombrero}
	puesto[_tipo()] = _cosa().id
	_modelo.vestir(puesto.skin, puesto.sombrero)
	_posar(_modelo)


func _process(delta: float) -> void:
	if not visible:
		return
	_modelo.rotation.y += delta * 1.1
	_posar(_modelo)
	_mensaje_t = maxf(_mensaje_t - delta, 0.0)
	queue_redraw()


# ---------------------------------------------------------------- Dibujo

func _draw() -> void:
	draw_rect(Rect2(-_juego.margen, _juego.pant), Color(0.03, 0.09, 0.07, 0.9))
	# Cartel de arriba, con las esmeraldas que tenés.
	_tablon(Rect2(0, 0, 320, 27))
	_letras("TIENDA DE MOMO", 10, 19, 14, AMARILLO)
	var total := str(_juego.esmeraldas)
	var ancho := _ancho(total, 13)
	_letras(total, 289 - ancho, 19, 13, Color.WHITE)
	_juego._dibujar_gema(self, Vector2(277 - ancho, 13), 8.0)
	draw_rect(CERRAR.grow(1.0), BORDE)
	draw_rect(CERRAR, Color(0.6, 0.16, 0.1))
	var x := CERRAR.get_center()
	for d in [Vector2(4, 4), Vector2(4, -4)]:
		draw_line(x - d, x + d, Color.WHITE, 2.0)

	# Así queda.
	_tablon(Rect2(5, 32, 100, 186))
	_centrado("ASÍ QUEDA", 55, 44, 9, Color.WHITE)
	draw_texture_rect(_vista.get_texture(), VISTA, false)
	var tipo := _tipo()
	var cosa := _cosa()
	_centrado(cosa.nombre, 55, 190, 11, AMARILLO)
	var boton := "COMPRAR"
	var color := Color.WHITE
	if _mensaje_t > 0.0:
		boton = _mensaje
		color = _mensaje_color
	elif get(tipo) == cosa.id:
		boton = "PUESTO"
		color = VERDE
	elif _es_mio(tipo, cosa):
		boton = "PONER"
	draw_rect(BOTON.grow(1.0), BORDE)
	draw_rect(BOTON, MADERA_OSCURA if _mensaje_t > 0.0 or get(tipo) == cosa.id else Color(0.16, 0.45, 0.2))
	_centrado(boton, 55, 209, 8 if boton.length() > 12 else 10, color)

	# Pestañas y grilla.
	for i in PESTANAS.size():
		var activa := i == _pestana
		var caja := _caja_pestana(i)
		if not activa:
			caja.position.y += 3.0
		draw_rect(caja.grow(1.0), BORDE)
		draw_rect(caja, MADERA if activa else MADERA_OSCURA)
		_centrado(TITULOS[PESTANAS[i]], caja.get_center().x, 44 if activa else 46, 9, AMARILLO if activa else Color(1, 1, 1, 0.5))
	if not _juego.tactil.activo:
		_letras("Q / E", 285, 45, 8, Color(1, 1, 1, 0.7))
	_tablon(Rect2(111, 49, 204, 169))
	for i in CATALOGO[tipo].size():
		_dibujar_tarjeta(tipo, i, _caja_tarjeta(i))

	_tablon(Rect2(0, 223, 320, 17))
	var pie := "Flechas: elegir     Enter: comprar o poner     T: salir"
	if _juego.tactil.activo:
		pie = "Tocá una tarjeta para elegir     Cruz roja: salir"
	_centrado(pie, 160, 235, 8, Color.WHITE)


func _dibujar_tarjeta(tipo: String, i: int, caja: Rect2) -> void:
	var cosa: Dictionary = CATALOGO[tipo][i]
	var elegida: bool = i == _elegido[tipo]
	draw_rect(caja, Color(0.3, 0.17, 0.08) if elegida else MADERA_OSCURA)
	draw_rect(caja.grow(-0.5), AMARILLO if elegida else BORDE, false, 1.0)
	draw_texture_rect(_iconos[tipo][i].get_texture(), Rect2(caja.position + Vector2(3, 3), ICONO), false)
	var cx := caja.get_center().x
	_centrado(cosa.nombre, cx, caja.position.y + 62, 8, Color.WHITE)
	var y := caja.position.y + 75
	if get(tipo) == cosa.id:
		_centrado("PUESTO", cx, y, 8, VERDE)
	elif _es_mio(tipo, cosa):
		_centrado("TUYO", cx, y, 8, Color(1, 1, 1, 0.65))
	else:
		var alcanza: bool = _juego.esmeraldas >= cosa.precio
		_centrado(str(cosa.precio), cx + 6, y, 9, AMARILLO if alcanza else ROJO)
		_juego._dibujar_gema(self, Vector2(cx - 12, y - 4), 4.5)


func _tablon(r: Rect2) -> void:
	draw_rect(r.grow(1.0), BORDE)
	draw_rect(r, MADERA)
	var y := r.position.y + 14.0
	while y < r.end.y:
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.34, 0.2, 0.09), 1.0)
		y += 14.0


func _ancho(txt: String, tam: int) -> float:
	return ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


func _centrado(txt: String, x: float, y: float, tam: int, color: Color) -> void:
	_letras(txt, roundf(x - _ancho(txt, tam) * 0.5), y, tam, color)


func _letras(txt: String, x: float, y: float, tam: int, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	draw_string_outline(fuente, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.05, 0.02, 0.0, color.a))
	draw_string(fuente, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
