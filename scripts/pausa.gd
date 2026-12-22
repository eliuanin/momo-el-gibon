class_name Pausa
extends CanvasLayer
## Pausa (v1.7.1). Mientras jugás: Esc (o Start en el joystick) pausa al instante,
## y también se pausa sola cuando el juego deja de estar a la vista (otra pestaña,
## minimizar, otra ventana encima). Congela todo el árbol: el juego, la música,
## los bichos y las partículas. Para seguir hay una cuenta de 3 tiempos de la
## música, así no volvés en medio de un balanceo sin aviso.
## Si te pausaste sosteniendo un Agarre Largo, se sigue manteniendo esa flecha.

const TIEMPOS_CUENTA := 3

var juego  # main.gd (sin tipo para no hacer una referencia circular)
var pausado := false
var cuenta := 0.0  # > 0: contando para volver
var _seg := 0.75  # duración de un tiempo de la música al pausar
var _dibujo: Control
var _js_visibilidad  # hay que guardarlo para que no se libere


func _init(p_juego) -> void:
	juego = p_juego
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.visible = false
	_dibujo.draw.connect(_dibujar)
	add_child(_dibujo)
	get_window().focus_exited.connect(_perdio_foco)
	# En el navegador, además, cuando la pestaña queda oculta.
	if OS.has_feature("web"):
		_js_visibilidad = JavaScriptBridge.create_callback(_visibilidad)
		var doc = JavaScriptBridge.get_interface("document")
		if doc:
			doc.addEventListener("visibilitychange", _js_visibilidad)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		_perdio_foco()


func _visibilidad(_args) -> void:
	if JavaScriptBridge.eval("document.hidden", true):
		_perdio_foco()


func _perdio_foco() -> void:
	if not juego.autoplay:  # la prueba automática corre sin ventana con foco
		pausar()


## Pausa al instante (o vuelve a la pausa si estaba contando para seguir).
func pausar() -> void:
	if not juego.se_puede_pausar():
		return
	if pausado and cuenta <= 0.0:
		return
	if not pausado:
		_seg = 60.0 / juego.bpm
	pausado = true
	cuenta = 0.0
	get_tree().paused = true
	_dibujo.visible = true
	_dibujo.queue_redraw()


## Arranca la cuenta de 3 tiempos; al terminar el juego sigue.
func seguir() -> void:
	if pausado and cuenta <= 0.0:
		cuenta = TIEMPOS_CUENTA * _seg


func _process(delta: float) -> void:
	if not pausado:
		return
	if cuenta > 0.0:
		cuenta -= delta
		if cuenta <= 0.0:
			pausado = false
			cuenta = 0.0
			_dibujo.visible = false
			get_tree().paused = false
			return
	_dibujo.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return  # los toques los maneja tactil.gd
	if not pausado:
		if _es_tecla_pausa(event) and juego.se_puede_pausar():
			pausar()
			get_viewport().set_input_as_handled()
		return
	# En pausa, ninguna tecla llega al juego.
	get_viewport().set_input_as_handled()
	if cuenta > 0.0:
		if _es_tecla_pausa(event):
			pausar()  # Esc durante la cuenta: de vuelta a la pausa
		return
	if _sosteniendo():
		# Agarre Largo: se sigue con esa flecha apretada (si ya la tenés apretada,
		# también con Esc / Enter).
		if event.is_action_pressed(juego.tecla_largo):
			seguir()
		elif (_es_tecla_pausa(event) or _es_tecla_seguir(event)) and Input.is_action_pressed(juego.tecla_largo):
			seguir()
		return
	if _es_tecla_pausa(event) or _es_tecla_seguir(event):
		seguir()


func _sosteniendo() -> bool:
	return juego.sosteniendo and juego.tecla_largo != ""


func _es_tecla_pausa(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == JOY_BUTTON_START
	return false


func _es_tecla_seguir(event: InputEvent) -> bool:
	if event.is_action_pressed("mano_izq") or event.is_action_pressed("mano_der"):
		return true
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == JOY_BUTTON_A
	return false


func _dibujar() -> void:
	var fuente := ThemeDB.fallback_font
	var tam_pantalla := _dibujo.size
	var centro_x := tam_pantalla.x * 0.5
	var bajar := (tam_pantalla.y - 240.0) * 0.5
	var amarillo := Color(1.0, 0.86, 0.3)
	var oscuro := Color(0.02, 0.02, 0.02)
	if cuenta > 0.0:
		# Cuenta 3, 2, 1 al ritmo de la música (que sigue congelada hasta el final).
		_dibujo.draw_rect(Rect2(Vector2.ZERO, tam_pantalla), Color(0, 0, 0, 0.25))
		var n := ceili(cuenta / _seg)
		var dentro := fposmod(cuenta, _seg) / _seg  # 1 al empezar el tiempo, 0 al terminar
		var tam := int(30.0 + 14.0 * dentro)
		var txt := str(n)
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(centro_x - w * 0.5, bajar + 112.0 + tam * 0.35)
		_dibujo.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, oscuro)
		_dibujo.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, amarillo)
		return
	_dibujo.draw_rect(Rect2(Vector2.ZERO, tam_pantalla), Color(0.0, 0.02, 0.03, 0.6))
	var lineas: Array = [["PAUSA", 22, amarillo, 100.0]]
	if _sosteniendo():
		var flecha := "izquierda" if juego.tecla_largo == "mano_izq" else "derecha"
		var que := "Apoyá y mantené el dedo arriba a la %s" if juego.tactil.activo else "Apretá y mantené la flecha %s para seguir"
		lineas.append([que % flecha, 9, Color.WHITE, 130.0])
	else:
		lineas.append(["Tocá la pantalla para seguir" if juego.tactil.activo else "Esc, Enter o una flecha: seguir", 9, Color.WHITE, 130.0])
	for l in lineas:
		var txt: String = l[0]
		var tam: int = l[1]
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(centro_x - w * 0.5, bajar + l[3])
		_dibujo.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, oscuro)
		_dibujo.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, l[2])
