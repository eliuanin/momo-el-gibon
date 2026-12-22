class_name Tactil
extends Node
## Controles para celular (v1.12): los mismos del teclado, pero con los dedos.
## Jugando, la pantalla se parte en cuatro: arriba izquierda / derecha agarra la rama,
## abajo izquierda / derecha cachetea. Los toques se convierten en las mismas acciones
## que las teclas (mano_izq, cachete_der, etc.), así el juego es uno solo.
## Se prende solo en un celular o con el primer toque, y se apaga al usar una tecla.

# Los botones de los menús van en un cuadro de 320×240 centrado (main.gd: margen).
const PAUSA_TAM := Vector2(18, 16)
const BOTON_TIENDA := Rect2(66, 206, 90, 24)
const BOTON_RANKING := Rect2(164, 206, 90, 24)
const BOTON_RANKING_FIN := Rect2(115, 206, 90, 24)
const BOTON_CERRAR := Rect2(115, 206, 90, 16)
const BOTON_CERRAR_FIN := Rect2(56, 206, 90, 16)
const BOTON_OTRA := Rect2(154, 206, 110, 16)
const BOTON_GUARDAR := Rect2(66, 208, 90, 22)
const BOTON_NO_GUARDAR := Rect2(164, 208, 90, 22)
const GUIA_AGARRES := 5  # cuántas ramas se muestra la ayuda de las cuatro zonas
const REPETIR_ESPERA := 0.4  # dejar apoyado el dedo en una flechita del tag la repite
const REPETIR_CADA := 0.1

static var activo := false  # estático: sigue igual al volver a jugar
static var _detectado := false

var juego  # main.gd (sin tipo para no hacer una referencia circular)
var _acciones := {}  # dedo -> acción que apretó
var _ultimo_dedo := {}  # acción -> último dedo que la apretó (el que vale al soltar)
var _menu := {}  # dedo -> estado del juego cuando se apoyó en un menú
var _dedo_flecha := -1
var _accion_flecha := ""
var _t_flecha := 0.0


func _init(p_juego) -> void:
	juego = p_juego
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _detectado:
		_detectado = true
		activo = es_celular()


## Celular o tablet, instalado o en el navegador (el iPad se hace pasar por una Mac).
static func es_celular() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return OS.has_feature("web_macos") and int(JavaScriptBridge.eval("navigator.maxTouchPoints || 0", true)) > 1


func _notification(what: int) -> void:
	# Al salir del juego los dedos no avisan que se levantaron.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		for accion in _ultimo_dedo:
			Input.action_release(accion)
		_acciones.clear()
		_ultimo_dedo.clear()
		_menu.clear()
		_dedo_flecha = -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_activar(false)
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		_activar(true)
		if event.pressed:
			_apoyar(event.index, event.position)
		else:
			_levantar(event.index, event.position, event.canceled)


func _activar(si: bool) -> void:
	if activo != si:
		activo = si
		juego.cambio_de_controles()


func _apoyar(dedo: int, p: Vector2) -> void:
	if juego.pausa.pausado:
		_tocar_en_pausa(dedo, p)
	elif juego.se_puede_pausar():  # jugando
		if _boton_pausa().grow(8.0).has_point(p):
			juego.pausa.pausar()
		else:
			_apretar(dedo, _zona(p))
	elif juego.ingresando_tag:
		_tocar_tag(dedo, p - juego.margen)
	else:
		# En los menús vale al levantar el dedo: recién ahí el navegador deja sonar la música.
		_menu[dedo] = juego.estado


func _levantar(dedo: int, p: Vector2, cancelado: bool) -> void:
	if dedo == _dedo_flecha:
		_dedo_flecha = -1
	if _acciones.has(dedo):
		var accion: String = _acciones[dedo]
		_acciones.erase(dedo)
		if _ultimo_dedo.get(accion, -1) == dedo:
			_ultimo_dedo.erase(accion)
			_mandar(accion, false)
	if _menu.has(dedo):
		var mismo: bool = _menu[dedo] == juego.estado
		_menu.erase(dedo)
		if mismo and not cancelado and not juego.ingresando_tag:
			_tocar_menu(p - juego.margen)


func _boton_pausa() -> Rect2:
	return Rect2(Vector2(roundf((juego.pant.x - PAUSA_TAM.x) * 0.5), 3), PAUSA_TAM)


func _zona(p: Vector2) -> String:
	return ("mano_" if p.y < juego.pant.y * 0.5 else "cachete_") + ("izq" if p.x < juego.pant.x * 0.5 else "der")


func _apretar(dedo: int, accion: String) -> void:
	_acciones[dedo] = accion
	_ultimo_dedo[accion] = dedo
	_mandar(accion, true)


func _mandar(accion: String, apretada: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = apretada
	Input.parse_input_event(ev)


## Un toque sigue. Si te pausaste en un Agarre Largo, hay que volver a apoyar el dedo de
## ese lado (o, si nunca lo levantaste, tocar en cualquier parte).
func _tocar_en_pausa(dedo: int, p: Vector2) -> void:
	if juego.pausa.cuenta > 0.0 and not juego.sosteniendo:
		return
	if juego.sosteniendo and not Input.is_action_pressed(juego.tecla_largo):
		if _zona(p) == juego.tecla_largo:
			_apretar(dedo, juego.tecla_largo)
		return
	juego.pausa.seguir()


func _tocar_menu(p: Vector2) -> void:
	var fin: bool = juego.estado == juego.Estado.FIN
	if juego.tienda_abierta:
		juego.tienda.tocar(p)
	elif juego.ranking_abierto:
		if fin and BOTON_OTRA.grow(4.0).has_point(p):
			juego._toque(0)
		elif (BOTON_CERRAR_FIN if fin else BOTON_CERRAR).grow(4.0).has_point(p):
			juego._abrir_ranking(false)
	elif juego.panel_sonido.visible:
		juego._abrir_sonido(false)
	elif juego.ranking.activo() and (BOTON_RANKING_FIN if fin else BOTON_RANKING).grow(3.0).has_point(p):
		juego._abrir_ranking(true)
	elif not fin and BOTON_TIENDA.grow(3.0).has_point(p):
		juego._abrir_tienda(true)
	else:
		juego._toque(0)


# ---------------------------------------------------------------- Tag del ranking

static func caja_tag(i: int) -> Rect2:
	return Rect2(96 + 46 * i, 150, 36, 28)


func _tocar_tag(dedo: int, p: Vector2) -> void:
	if BOTON_GUARDAR.grow(3.0).has_point(p):
		juego.accion_tag("guardar")
		return
	if BOTON_NO_GUARDAR.grow(3.0).has_point(p):
		juego.accion_tag("saltear")
		return
	for i in Ranking.LARGO_TAG:
		var caja := caja_tag(i).grow_individual(5, 22, 5, 22)
		if not caja.has_point(p):
			continue
		juego.tag_cursor = i
		if p.y < caja_tag(i).position.y:
			_accion_flecha = "subir"
		elif p.y > caja_tag(i).end.y:
			_accion_flecha = "bajar"
		else:
			return
		juego.accion_tag(_accion_flecha)
		_dedo_flecha = dedo
		_t_flecha = REPETIR_ESPERA


func _process(delta: float) -> void:
	if _dedo_flecha < 0:
		return
	if not juego.ingresando_tag:
		_dedo_flecha = -1
		return
	_t_flecha -= delta
	if _t_flecha <= 0.0:
		_t_flecha += REPETIR_CADA
		juego.accion_tag(_accion_flecha)


# ---------------------------------------------------------------- Dibujo

func dibujar_menu(ci: CanvasItem) -> void:
	if juego.tienda_abierta or juego.ranking_abierto or juego.panel_sonido.visible:
		return
	if juego.ingresando_tag:
		boton(ci, BOTON_GUARDAR, "GUARDAR", Color(0.16, 0.45, 0.2))
		boton(ci, BOTON_NO_GUARDAR, "NO GUARDAR")
	elif juego.estado == juego.Estado.FIN:
		if juego.ranking.activo():
			boton(ci, BOTON_RANKING_FIN, "RANKING")
	else:
		boton(ci, BOTON_TIENDA, "TIENDA", Color(0.16, 0.45, 0.2))
		if juego.ranking.activo():
			boton(ci, BOTON_RANKING, "RANKING")


func dibujar_ranking(ci: CanvasItem) -> void:
	if juego.estado == juego.Estado.FIN:
		boton(ci, BOTON_CERRAR_FIN, "CERRAR")
		boton(ci, BOTON_OTRA, "JUGAR DE NUEVO", Color(0.16, 0.45, 0.2))
	else:
		boton(ci, BOTON_CERRAR, "CERRAR")


## Jugando: el botón de pausa y, en las primeras ramas, para qué es cada zona.
func dibujar_juego(ci: CanvasItem) -> void:
	var pausa := _boton_pausa()
	ci.draw_rect(pausa, Color(0.02, 0.02, 0.08, 0.55))
	for x in [5, 10]:
		ci.draw_rect(Rect2(pausa.position + Vector2(x, 4), Vector2(3, 8)), Color(1, 1, 1, 0.85))
	var a := clampf(float(GUIA_AGARRES - juego.agarres_total), 0.0, 1.0)
	if a <= 0.0:
		return
	var medio := roundf(juego.pant.y * 0.5)
	for lado in [-1, 1]:
		var borde: float = 0.0 if lado < 0 else juego.pant.x
		ci.draw_line(Vector2(borde, medio), Vector2(borde - 74.0 * lado, medio), Color(1, 1, 1, 0.6 * a), 1.0)
		var x: float = borde - 38.0 * lado
		_texto(ci, "AGARRAR", x, medio - 6, 9, Color(0.45, 0.8, 1.0, a) if lado < 0 else Color(1.0, 0.6, 0.2, a))
		_texto(ci, "CACHETAZO", x, medio + 13, 9, Color(1.0, 0.45, 0.35, a))


func boton(ci: CanvasItem, caja: Rect2, texto: String, fondo := Color(0.42, 0.25, 0.12)) -> void:
	ci.draw_rect(caja.grow(1.0), Color(0.05, 0.02, 0.0))
	ci.draw_rect(caja, fondo)
	ci.draw_rect(caja.grow(-0.5), Color(1.0, 0.86, 0.3), false, 1.0)
	_texto(ci, texto, caja.get_center().x, caja.get_center().y + 4.0, 10, Color.WHITE)


func _texto(ci: CanvasItem, txt: String, x: float, y: float, tam: int, color: Color) -> void:
	var fuente := ThemeDB.fallback_font
	var p := Vector2(roundf(x - fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5), y)
	ci.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.02, 0.02, 0.02, color.a))
	ci.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
