extends Node3D
## Juego principal: Momo se balancea de rama en rama al ritmo.
## Control (ver docs/MECANICAS.md): un toque por mano. Solo en el Agarre Largo se
## mantiene la flecha apretada 1 o 2 tiempos y se suelta en el tiempo.
##   ◀ mano izquierda: ← / A / LB      ▶ mano derecha: → / D / RB
## Todo el mundo se arma por código para que sea fácil de cambiar desde acá.

enum Estado { INICIO, BALANCEO, CAYENDO, FIN }

## Versión del juego: se ve chiquita abajo a la izquierda antes de arrancar y al
## perder. Cambios grandes suben el del medio (1.5 → 1.6); parches chicos, el último
## (1.5 → 1.5.1 → 1.5.2).
const VERSION := "1.13"

## Reinicio de la economía: si la partida guardada de un jugador tiene un número
## menor, al abrir el juego se borran sus esmeraldas, lo comprado y el récord (una
## sola vez). Subirlo en 1 para volver a dejar a todos en cero.
const REINICIO_ECONOMIA := 1

# --- Ritmo y dificultad (valores para ir ajustando probando) ---
const BPM_INICIO := 80.0
const BPM_MAX := 160.0
const METROS_PARA_BPM_MAX := 1200.0
const VENTANA_PERFECTO := 0.06  # segundos, ± (propuesta de MECANICAS.md)
const VENTANA_BIEN := 0.14
const VENTANA_CASI := 0.22  # entre BIEN y esto: agarra igual, pero corta la racha
const CASI_DURACION := 0.35  # animación de resbalón al agarrar "casi"
const FOV_NORMAL := 75.0
const ANCHO_MINIMO := 0.5  # celular parado: cuánto se tiene que ver a los costados
const FOV_FRENESI := 81.0  # racha de 10: la cámara abre para dar velocidad
const IMPULSO_MAX := 5

# --- Geometría del camino ---
const RAMA_X := 0.85  # las ramas se agarran hacia los costados
const RAMA_Y := 5.5
const ESCALON_Y := 0.25  # ± alternado: 50 cm entre ramas seguidas
const SEPARACION_MIN := 2.2
const COLGADO := 0.85  # cuánto cuelga el torso debajo de la mano
const BAJADA := 0.6  # cuánto baja el péndulo en el medio del balanceo
# Hamaca (v1.8): cómo se mueve el cuerpo colgado de la rama.
const HAMACA_COSTADO := 0.65  # cuánto se va el cuerpo abajo de la mano (1 = justo abajo)
const HAMACA_ENVION := 0.5  # 0 = avanza parejo; más = lento en las puntas y rápido abajo
const HAMACA_CABECEO := 0.6  # radianes: atrás al agarrar, patas para adelante al subir
const HAMACA_LADEO := 0.42  # radianes: las patas quedan atrás del movimiento
const HAMACA_GIRO := 0.55  # radianes: gira sobre el brazo que agarra
const BRAZO_SUELTO := 1.0  # largo del brazo libre mientras pasa por abajo
const RAMAS_ALTERNADAS_AL_INICIO := 6
const MISMO_LADO_PROB_INICIO := 0.25  # chance de que la rama repita lado
const MISMO_LADO_PROB_MAX := 0.45
const MISMO_LADO_MAX := 3  # máximo de ramas seguidas del mismo lado
# Bichos y cachetazos (etapa 2)
const BICHOS_DESDE_RAMA := 8  # las primeras ramas no tienen bichos
const BICHO_PROB_INICIO := 0.3  # chance de bicho en cada clap a doble tiempo (uno por agarre)
const BICHO_PROB_MAX := 0.55
# Los cachetazos van al compás de la música: caen con el clap (tiempos 2 y 4).
# A doble tiempo el clap cae en el medio entre dos agarres; después, junto con un agarre.
const BICHO_SEPARACION := 1.5  # pulsos mínimos entre dos cachetazos ("pac, plac, pac")
const BICHO_PLAN_ADELANTE := 5.0  # pulsos: con cuánta anticipación se decide cada bicho (escondido)
const DESTIEMPO_MIN := 10  # cada 10 a 15 bichos, uno sale en el tiempo 3 (fuera del clap)
const DESTIEMPO_MAX := 15
const COCO_PROB := 0.35  # chance de cocodrilo (desde COCO_DESDE metros)
const COCO_DESDE := 40.0
# El cocodrilo también va al compás: gruñe en el mismo clap del compás anterior (4 tiempos
# de música antes del cachetazo), salta del agua un agarre antes y, si no lo cacheteás,
# muerde en el tiempo siguiente.
const COCO_AVISO_TIEMPOS := 4
const COCO_SALIDA := 1.0  # en agarres: cuánto antes del cachetazo salta del agua
# El círculo verde del cocodrilo aparece después del gruñido y del cartel: siempre la misma
# cantidad de ramas antes del cachetazo, vaya rápido o lento (cae justo en un agarre).
const COCO_ANILLO_RAMAS := 1.5
const TRAMPA_PROB := 0.25  # chance de que el bicho sea un panal de abejas (no cachetear)
const BICHO_SALIDA := 0.75  # en balanceos: cuánto antes del cachetazo asoma el bicho
const PERDIDOS_PARA_CASTIGO := 3
const CASTIGO_PUNTOS := 50.0
const CACHETE_DURACION := 0.22
const TRANSICION_VEL := 14.0  # qué tan rápido se acomoda el cuerpo al cambiar de rama (sin saltos)
const AGARRE_DURACION := 0.28  # rebote del cuerpo al agarrar la rama
# Eventos que aparecen al avanzar (tormenta y apagón)
const EVENTO_DESDE := 120.0  # metros para el primer evento
const EVENTO_CADA_MIN := 150.0  # metros entre eventos
const EVENTO_CADA_MAX := 260.0
const EVENTO_RAMAS := 22  # cuántas ramas dura cada evento
const ESTAMPIDA_RAMAS := 18
const ESTAMPIDA_AVISO := 2  # ramas de aviso antes de que arranque
const ESTAMPIDA_BPM := 1.3  # +30 % de velocidad
const ESTAMPIDA_VENTANA := 0.8  # y la ventana de toque 20 % más chica
const ESTAMPIDA_BPM_MAX := 185.0
const ESTAMPIDA_BONUS := 200.0
const VIENTO_ACTIVO := false  # apagado por ahora; poner true para volver a activarlo
const VIENTO_RAMAS := 15
const VIENTO_GRACIA := 2  # ramas antes de que se inviertan los controles
const VIENTO_BPM := 0.85  # el ritmo baja un poco para dar margen mental
const TAMBORES_RAMAS := 16
const TAMBORES_AVISO := 2
const BRILLO_DURACION := 0.15
# Agarre Largo: en algunas ramas hay que MANTENER la flecha 1 o 2 tiempos (como una nota
# larga) y soltarla justo en el tiempo. Momo toma impulso, suelta y vuela por arriba de
# las ramas que se cayeron al río, hasta la rama siguiente. Todo sigue al pulso: cada
# rama hundida es un tiempo, así el agarre que viene después cae a tiempo.
const PRIMER_EVENTO_LARGO := false  # true: el primer evento de cada partida es este (para probarlo)
const LARGO_AVISO := 2
const LARGO_PRIMERA := 7  # ramas desde el aviso hasta el primer agarre largo
const LARGO_RAMAS := 18  # hasta dónde puede haber agarres largos (contando desde el aviso)
const LARGO_ENTRE_MIN := 3  # agarres normales entre dos agarres largos
const LARGO_ENTRE_MAX := 4
const LARGO_TEMPRANO := 0.5  # soltar hasta medio tiempo antes: llega igual ("casi")
const LARGO_VENTANA_SOLTAR := 0.22  # segundos, ±: soltar acá mantiene la racha (más generosa que BIEN)
const LARGO_VUELO_GRACIA := 0.5  # en esta primera parte del vuelo, apretar de más no corta la racha
const LARGO_SOLTAR := 2.0  # ángulo (radianes) con que Momo suelta la rama, bien arriba adelante
const LARGO_VUELO_ALTO := 1.1  # cuánto sube el salto por arriba de las ramas hundidas
const TORMENTA_VENTANA := 0.65  # con lluvia las ramas resbalan: ventana más chica
const RACHA_MEDIA := 5  # la música suma bongós y clave
const RACHA_TENSA := 10  # la música se pone tensa
const VISTA_ADELANTE := 70.0
const VISTA_CELULAR := 50.0  # en el celular se dibuja menos selva a lo lejos (la tapa la niebla)
const PERFECTOS_BRILLO := 10  # perfectos seguidos para que Momo brille
const RACHA_PALPITO := 3  # desde esta racha cada Perfecto hace latir la pantalla
const CICLO_DIA_M := 500.0  # metros para una vuelta entera noche → día → noche
const BORRAR_ATRAS := 25.0

var estado := Estado.INICIO
var ramas: Array[Dictionary] = []  # {pos: Vector3, lado: int, nodo: Node3D}
var actual := 1  # índice de la rama de la que cuelga Momo
var t := 0.0  # tiempo dentro del balanceo actual
var duracion := 0.75
var p0 := 0.0  # desde qué punto del balanceo arranca (el primero arranca a la mitad)
var bpm := BPM_INICIO
var impulso := 0
var racha := 0  # agarres seguidos sin errores (Perfecto o Bien)
var perfectos_seguidos := 0  # racha aparte de la de la banana: un Bien también la corta
var errores_rama := 0  # toques antes de tiempo en este balanceo
var error_rama_anterior := false  # hubo toque antes de tiempo en el balanceo anterior
var distancia := 0.0
var puntaje := 0.0
var mejor := 0.0  # mejor puntaje
var mejor_distancia := 0.0
var combo := 0  # bichos cacheteados seguidos
var perdidos_seguidos := 0
var cachete_t := 0.0  # animación del cachetazo
var cachete_obj := Vector3.ZERO
var cachete_lado := 0
var textos: Array[Dictionary] = []  # textos que flotan: {texto, pos, t, color}
var gemas: Array[Dictionary] = []  # esmeraldas que saltan al cachetear: {pos, t, n}
var manotazo := 0.0
var vel_caida := Vector3.ZERO
var giro_caida := Vector3.ZERO
var rebotes := 0
var vel_casco := Vector3.ZERO
var estrellas_mareo: Node3D
var comido_por: Bicho  # si el cocodrilo se comió a Momo
var tiempo_comido := 0.0
var motivo_fin := "¡Momo se cayó!"

enum Evento { NINGUNO, TORMENTA, APAGON, ESTAMPIDA, VIENTO, TAMBORES, LARGO }
var evento := Evento.NINGUNO
var evento_visual := Evento.NINGUNO  # sigue hasta que se termina de ir el efecto
var evento_fin := 0  # en qué agarre termina
var mezcla_evento := 0.0  # 0 = noche normal, 1 = evento a pleno
var proximo_evento_m := EVENTO_DESDE
var agarres_total := 0
var rayo_t := 0.0
var proximo_rayo := 2.0
var lluvia: CPUParticles3D
var mat_cielo: ShaderMaterial
var fondo: Fondo  # selva lejana en capas
var tiempo_fin := 0.0
var autoplay := false
var z_inicio := 0.0
# Transición al cambiar de rama: diferencia entre la pose vieja y la nueva, que se
# va achicando sola. Así el cuerpo y las manos nunca saltan de golpe ("mini TP").
var _trans_pos := Vector3.ZERO
var _trans_rot := Vector3.ZERO
var _trans_mano_l := Vector3.ZERO
var _trans_mano_r := Vector3.ZERO
var agarre_t := 0.0  # tiempo desde el último agarre (rebote)
var casi_t := -1.0  # tiempo desde el último agarre "casi" (< 0: no hay resbalón)
var casi_anterior := false  # el agarre anterior también fue "casi"
var fov_base := FOV_NORMAL
var racha_antes := 0
var brillaba := false  # si Momo venía brillando en el cuadro anterior
var lineas := 0.0  # líneas de velocidad en los bordes (racha de 10)
var brillo_t := 0.0  # brillito del PERFECTO en el punto de agarre
var brillo_pos := Vector3.ZERO
var brillo_escala := 1.0
var salpicadura: CPUParticles3D
var hojas_viento: CPUParticles3D
var rayo_pendiente := false  # el relámpago espera al próximo pulso de la música
var flash_cuadros := 0
var sacudida := 0.0
# Estampida de monos
var estampida_desde := -1  # agarre en que arranca (incluye el aviso)
var sin_bichos_hasta := -1  # hasta qué agarre no salen bichos (estampida, viento)
var pulso_arranque := 0.0  # pulso del juego en que arrancó la partida
var planeado_hasta := 0.0  # hasta qué pulso ya se decidió si hay bicho
var ultimo_golpe := -100.0  # pulso del último cachetazo planeado
var bichos_para_destiempo := 0  # cuántos bichos al clap faltan antes del de destiempo
var log_ritmo := false  # --ritmo: imprime en qué tiempo del compás cae cada cachetazo
var viento_invierte_desde := -1  # agarre desde el que los controles van al revés
var viento_lean := 0.0  # inclinación de Momo por el viento
var viento_rafaga_t := 0.0
var cartel_invertido_t := 0.0
var esmeraldas := 0  # monedas guardadas entre partidas (user://save.cfg)
var esmeraldas_ganadas := 0  # las que juntó la partida (solo cacheteando bichos)
var tactil: Tactil
# Tamaño de la pantalla en píxeles del juego: 320×240 en la compu. En el celular se estira
# hasta llenarla (acostado es más ancha, parado más alta) y los carteles se corren con `margen`.
var pant := Vector2(320, 240)
var vista := VISTA_ADELANTE
var margen := Vector2.ZERO  # dónde empieza el cuadro de 320×240 de los menús, centrado
var tienda_abierta := false
var tienda: Tienda
# Ranking global (scripts/ranking.gd): tag de 3 letras al hacer récord.
var ranking: Ranking
var pausa: Pausa  # Esc o perder el foco congelan la partida (v1.7.1)
var tiempo_partida := 0.0  # segundos jugados (el ranking lo usa para descartar puntajes imposibles)
var ingresando_tag := false
var tag_letras: Array[int] = [0, 0, 0]  # posiciones en Ranking.ALFABETO
var tag_cursor := 0
var tag_mensaje := ""
var tag_mensaje_error := false
var ultimo_tag := ""
var ranking_abierto := false
var panel_ranking: Control
const ESMERALDAS_BICHO := 1  # cachetazo a un bicho
const ESMERALDAS_PERFECTO := 2  # cachetazo perfecto (★)
const ESMERALDAS_COCO := 3  # cachetazo a un cocodrilo
const ESMERALDAS_COMBO := 3  # premio cada 5 cachetazos seguidos
var tambores_desde := -1  # agarre en que se anunció el Ritmo de Tambores
var estampida_hasta := -1
var bpm_mult := 1.0
var proximo_grito := 0
var banana_salto := 0.0  # saltito de la banana al sumar racha
var banana_sacudon := 0.0  # sacudida corta al perder la racha
var cartel_t := 0.0  # tiempo que un cartel de evento no se deja pisar
# Agarre Largo
var largo_desde := -1  # agarre en que se anunció el evento
var largo_evento_fin := -1  # agarre en que termina (después del último agarre largo)
var sosteniendo := false  # Momo agarrado de una rama larga, con la flecha apretada
var volando := false  # soltó y va por el aire hasta la rama de después de las hundidas
var largo_ancla := Vector3.ZERO  # rama de la que se sostiene
var largo_lado := 0
var largo_k := 0  # 1 o 2 tiempos
var largo_agarre := 0  # agarres_total cuando agarró la rama larga
var tecla_ultima := ""  # acción de la última flecha apretada (la que hay que soltar)
var tecla_largo := ""
var forzar_largo := false  # --largo: el primer evento es siempre el Agarre Largo (pruebas)

var rng := RandomNumberGenerator.new()
var mundo: Node3D
var momo: Momo
var cam: Camera3D
var sfx: Sfx
var musica: Musica
var compas := 0.0  # pulso de la música en que arrancó el balanceo actual
var pulso := 0.0  # pulso de la música (los enteros son los agarres)
var luciernagas: Array[Node3D] = []  # un MultiMesh de luciérnagas por tramo
var _luciernagas_visibles := true

var hud: Control
var lbl_dist: Label
var lbl_metros: Label
var lbl_combo: Label
var lbl_centro: Label
var lbl_feedback: Label
var feedback_t := 0.0

var mat_bicho: ShaderMaterial

# Racha: pálpito de pantalla y estela de chispas.
var palpito := 0.0  # 1 justo al agarrar Perfecto en racha, baja rápido
var palpito_fuerza := 0.0
var chispas: CPUParticles3D
var destello: ColorRect
var dia := 0.0  # 0 = noche, 1 = día pleno (para el cielo y las luciérnagas)

# Ruedita de sonido: solo aparece antes de arrancar y cuando perdés.
var btn_ruedita: Button
var panel_sonido: PanelContainer
var slider_musica: HSlider
var slider_efectos: HSlider
var lbl_record_panel: Label


func _ready() -> void:
	rng.randomize()
	autoplay = "--autoplay" in OS.get_cmdline_user_args()
	log_ritmo = "--ritmo" in OS.get_cmdline_user_args()
	forzar_largo = "--largo" in OS.get_cmdline_user_args()
	if Tactil.es_celular() or "--celular" in OS.get_cmdline_user_args():
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		vista = VISTA_CELULAR
	_registrar_controles()
	_reiniciar_economia_si_toca()
	_cargar_record()
	_cargar_esmeraldas()
	_cargar_tag()
	_crear_materiales()
	Selva.crear_materiales()

	mundo = Node3D.new()
	add_child(mundo)
	sfx = Sfx.new()
	add_child(sfx)
	musica = Musica.new()
	musica.consulta_avisos = _avisos_en_pulso
	add_child(musica)
	ranking = Ranking.new()
	add_child(ranking)
	ranking.envio_listo.connect(_tag_enviado)
	ranking.process_mode = Node.PROCESS_MODE_ALWAYS  # que el top no quede trabado en una pausa
	pausa = Pausa.new(self)
	add_child(pausa)
	tactil = Tactil.new(self)
	add_child(tactil)  # después de la pausa: así recibe los toques antes que ella

	tienda = Tienda.new(self)
	momo = Momo.new()
	momo.vestir(tienda.skin, tienda.sombrero)
	add_child(momo)

	cam = Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.1
	cam.far = 100.0
	add_child(cam)
	var cielo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 90.0
	esfera.height = 180.0
	esfera.radial_segments = 16
	esfera.rings = 8
	cielo.mesh = esfera
	mat_cielo = ShaderMaterial.new()
	mat_cielo.shader = preload("res://shaders/sky.gdshader")
	cielo.material_override = mat_cielo
	cam.add_child(cielo)
	fondo = Fondo.new()
	add_child(fondo)

	# Primeras ramas: la 0 queda atrás, Momo arranca colgado de la 1.
	var z := 2.0
	for i in 2:
		_agregar_rama(z)
		z -= SEPARACION_MIN
	_generar_adelante()

	_crear_lluvia()
	_crear_chispas()
	_precalentar_shaders()
	_crear_hud()
	hud.add_child(tienda)
	_crear_ruedita()
	_cargar_ajustes()
	_acomodar_pantalla()
	get_viewport().size_changed.connect(_acomodar_pantalla)
	_posar_colgado(0.0)
	z_inicio = momo.position.z
	_cam_z = momo.position.z
	_actualizar_camara(1.0)
	cambio_de_controles()
	if ranking.activo() and not autoplay:
		ranking.cargar_top()
	if autoplay:
		_modo_prueba()


## Al arrancar y cada vez que cambia la forma de la pantalla (por ejemplo, al girar el celular).
func _acomodar_pantalla() -> void:
	pant = get_viewport().get_visible_rect().size
	margen = ((pant - Vector2(320, 240)) * 0.5).floor()
	lbl_combo.size.x = pant.x - 12.0
	lbl_centro.size.x = pant.x
	lbl_centro.position.y = margen.y + 60.0
	lbl_feedback.size.x = pant.x
	lbl_feedback.position.y = 34.0 + margen.y * 0.3
	panel_sonido.position = margen + Vector2(80, 70)
	tienda.position = margen
	if panel_ranking != null:
		panel_ranking.position = margen
	btn_ruedita.position = pant - (Vector2(30, 30) if tactil.activo else Vector2(24, 24))


## Con el celular parado la pantalla es angosta: se abre la cámara para que entren las ramas.
func _fov(grados: float) -> float:
	var tan_v := tan(deg_to_rad(grados) * 0.5)
	return rad_to_deg(2.0 * atan(maxf(tan_v, ANCHO_MINIMO * tan_v / tan(deg_to_rad(FOV_NORMAL) * 0.5) * pant.y / pant.x)))


## Dibuja en el HUD algo pensado para 320×240, corrido `d` píxeles.
func _corrido(d: Vector2, dibujar: Callable) -> void:
	hud.draw_set_transform(d)
	dibujar.call()
	hud.draw_set_transform(Vector2.ZERO)


## Teclado o dedos: cambia lo que dicen los carteles.
func cambio_de_controles() -> void:
	btn_ruedita.position = pant - (Vector2(30, 30) if tactil.activo else Vector2(24, 24))
	btn_ruedita.size = Vector2(26, 26) if tactil.activo else Vector2(20, 20)
	if estado == Estado.INICIO:
		var ayuda := "Tocá una flecha para arrancar\nFlechas: agarrar   A / D: cachetazo\nEsc: pausa"
		if tactil.activo:
			ayuda = "Tocá la pantalla para arrancar\nArriba: agarrar   Abajo: cachetazo"
		lbl_centro.text = "MOMO EL GIBÓN\n\n%s\n\nRécord: %d puntos (%d m)" % [ayuda, int(mejor), int(mejor_distancia)]


func _registrar_controles() -> void:
	var mapa := {
		"mano_izq": [KEY_LEFT, JOY_BUTTON_LEFT_SHOULDER],
		"mano_der": [KEY_RIGHT, JOY_BUTTON_RIGHT_SHOULDER],
	}
	# Cachetazos: A / D en el teclado, gatillos LT / RT en el joystick.
	var cachetes := {"cachete_izq": [KEY_A, JOY_AXIS_TRIGGER_LEFT], "cachete_der": [KEY_D, JOY_AXIS_TRIGGER_RIGHT]}
	for accion in cachetes:
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion, 0.5)
		var ev := InputEventKey.new()
		ev.physical_keycode = cachetes[accion][0]
		InputMap.action_add_event(accion, ev)
		var ja := InputEventJoypadMotion.new()
		ja.axis = cachetes[accion][1]
		ja.axis_value = 1.0
		InputMap.action_add_event(accion, ja)
	if not InputMap.has_action("ranking"):
		InputMap.add_action("ranking")
		var er := InputEventKey.new()
		er.physical_keycode = KEY_R
		InputMap.action_add_event("ranking", er)
		var jr := InputEventJoypadButton.new()
		jr.button_index = JOY_BUTTON_X
		InputMap.action_add_event("ranking", jr)
	if not InputMap.has_action("tienda"):
		InputMap.add_action("tienda")
		var et := InputEventKey.new()
		et.physical_keycode = KEY_T
		InputMap.action_add_event("tienda", et)
		var jt := InputEventJoypadButton.new()
		jt.button_index = JOY_BUTTON_Y
		InputMap.action_add_event("tienda", jt)
	for accion in mapa:
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion)
		var teclas: Array = mapa[accion]
		var ev := InputEventKey.new()
		ev.physical_keycode = teclas[0]
		InputMap.action_add_event(accion, ev)
		var jb := InputEventJoypadButton.new()
		jb.button_index = teclas[1]
		InputMap.action_add_event(accion, jb)


# ---------------------------------------------------------------- Entrada

func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return  # el "clic" que Godot inventa con cada toque: de los dedos se ocupa tactil.gd
	if ingresando_tag:
		_input_tag(event)
		return
	# Ranking: R (o X en el joystick) lo abre en el menú y al perder; R / Esc lo cierran.
	if ranking_abierto:
		var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
		if event.is_action_pressed("ranking") or esc:
			_abrir_ranking(false)
		elif event.is_action_pressed("mano_izq") or event.is_action_pressed("mano_der"):
			if estado == Estado.FIN:
				_toque(0)  # al perder, una flecha vuelve a jugar igual que siempre
			else:
				_abrir_ranking(false)
		return
	# Tienda: solo desde el menú principal. T (o Y en el joystick) / Esc la cierran.
	if tienda_abierta:
		if event.is_action_pressed("tienda") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
			_abrir_tienda(false)
		else:
			tienda.entrada(event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if btn_ruedita.visible:
			_abrir_sonido(not panel_sonido.visible)
		return
	if event.is_action_pressed("ranking") and ranking.activo() and estado in [Estado.INICIO, Estado.FIN] and not panel_sonido.visible:
		_abrir_ranking(true)
		return
	if event.is_action_pressed("tienda") and estado == Estado.INICIO and not panel_sonido.visible:
		_abrir_tienda(true)
		return
	if panel_sonido.visible:
		return  # con el panel abierto las teclas son para los controles
	if sosteniendo and tecla_largo != "" and event.is_action_released(tecla_largo):
		_soltar_largo()
		return
	if event.is_action_pressed("mano_izq"):
		tecla_ultima = "mano_izq"
		_toque(-1)
	elif event.is_action_pressed("mano_der"):
		tecla_ultima = "mano_der"
		_toque(1)
	elif event.is_action_pressed("cachete_izq") and estado == Estado.BALANCEO:
		_cachetazo(-1)
	elif event.is_action_pressed("cachete_der") and estado == Estado.BALANCEO:
		_cachetazo(1)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
		_toque(0)


## La pausa (Esc o perder el foco) solo vale mientras jugás.
func se_puede_pausar() -> bool:
	return estado == Estado.BALANCEO


func _toque(lado: int) -> void:
	match estado:
		Estado.INICIO:
			_arrancar()
		Estado.FIN:
			if tiempo_fin > 0.8:
				get_tree().reload_current_scene()
		Estado.BALANCEO:
			if lado == 0 or sosteniendo:
				return  # sosteniendo la rama larga, la otra flecha no hace nada
			if controles_invertidos():
				lado = -lado  # ¡viento! izquierda agarra la derecha y al revés
			if volando and t < duracion * LARGO_VUELO_GRACIA:
				return  # recién soltó la rama larga: apretó la otra flecha junto con soltar
			_intentar_agarre(lado)


func _arrancar() -> void:
	estado = Estado.BALANCEO
	_abrir_sonido(false)
	btn_ruedita.visible = false
	lbl_centro.text = ""
	bpm = BPM_INICIO
	# El primer balanceo dura dos pulsos, para que dé tiempo a ver el anillo.
	p0 = 0.5
	duracion = 2.0 * 60.0 / bpm
	compas = ceilf(pulso)  # el primer agarre cae 2 pulsos después, en tiempo
	t = 0.0
	musica.fijar_factor(bpm, compas)
	pulso_arranque = compas
	planeado_hasta = compas
	ultimo_golpe = -100.0
	bichos_para_destiempo = rng.randi_range(DESTIEMPO_MIN, DESTIEMPO_MAX) - 1
	_planear_bichos()
	_acomodar_desde(momo.position, momo.rotation, momo.hand_l.global_position, momo.hand_r.global_position)


func _intentar_agarre(lado: int) -> void:
	var prox := ramas[actual + 1]
	var dt := t - duracion
	if lado == prox.lado and absf(dt) <= ventana_bien():
		_agarrar(absf(dt) <= ventana_perfecto())
	elif lado == prox.lado and absf(dt) <= ventana_casi():
		_agarrar_casi(dt < 0.0)
	else:
		_toque_errado()


## Agarre "casi": llegó a la rama pero fuera de tiempo (141–220 ms). No te caés, pero
## se corta la racha y Momo resbala. Si el agarre anterior también fue "casi", se cae.
func _agarrar_casi(temprano: bool) -> void:
	var texto := "¡TEMPRANO!" if temprano else "¡TARDE!"
	if casi_anterior:
		_caer(texto)
		return
	racha = 0
	perfectos_seguidos = 0
	impulso = 0
	sfx.play("raspon")
	musica.envion_perdido()
	_feedback(texto, Color(0.62, 0.74, 0.42))
	_agarrar(false, true)
	casi_t = 0.0
	casi_anterior = true


## Toque antes de tiempo o con la mano equivocada. Para que no se pueda spamear:
## - si venías en racha, la primera vez solo te corta la racha;
## - si no estabas en racha, ya erraste en este balanceo o erraste en el anterior, te caés.
## (En la primera rama de la partida solo avisa.)
func _toque_errado() -> void:
	manotazo = 0.18
	impulso = 0
	sfx.play("aire")
	var perdonar := racha > 0 and errores_rama == 0 and not error_rama_anterior
	if perdonar or actual <= 1:
		errores_rama += 1
		racha = 0
		perfectos_seguidos = 0
		_feedback("¡AL AIRE! Racha perdida", Color(1.0, 0.45, 0.35))
	else:
		_caer("¡TE APURASTE!")


func _agarrar(perfecto: bool, casi := false) -> void:
	casi_anterior = false
	casi_t = -1.0
	if casi:
		pass  # el resbalón ya cortó la racha y avisó
	elif perfecto:
		impulso = mini(impulso + 1, IMPULSO_MAX)
		racha += 1
		perfectos_seguidos += 1
		# Snap brillante + pluck de sinte con la nota del arpegio sobre el acorde de la
		# música; la música lo repite en eco (corcheas) hasta el próximo agarre.
		var nota := musica.nota_perfecto(racha)
		var capa := Musica.capa_perfecto(racha)
		var vol: float = Musica.VOL_PERFECTO[capa]
		sfx.play("snap", 1.0, -4.0)
		sfx.play("pluck%d" % capa, pow(2.0, (nota - 69) / 12.0), linear_to_db(vol))
		# Toque de madera del agarre, debajo del pluck y afinado al acorde.
		sfx.play("madera", pow(2.0, (musica.nota_bien(racha) - Sfx.NOTA_MADERA) / 12.0), -6.0)
		musica.perfecto(compas + roundf(duracion * bpm / 60.0), racha, nota, vol)
		if racha >= RACHA_TENSA:
			lineas = 1.0  # líneas de velocidad en los bordes
		# Brillito en el punto de agarre (más grande y naranja con racha).
		brillo_t = BRILLO_DURACION
		brillo_pos = ramas[actual + 1].pos
		brillo_escala = 1.6 if racha >= RACHA_TENSA else (1.3 if racha >= RACHA_MEDIA else 1.0)
		_feedback("¡PERFECTO!", Color(1.0, 0.9, 0.3), 0.6, true)
		if racha >= RACHA_PALPITO:
			# ¡Pac! La pantalla late, más fuerte cuanto más larga la racha.
			palpito = 1.0
			palpito_fuerza = clampf(0.5 + 0.5 * float(racha - RACHA_PALPITO) / float(RACHA_TENSA - RACHA_PALPITO), 0.5, 1.0)
	else:
		impulso = 0
		racha += 1
		perfectos_seguidos = 0
		_feedback("BIEN", Color(0.7, 0.9, 1.0), 0.6, true)
	if not perfecto and not casi:
		# BIEN: golpe de conga apagado, afinado a un tono del acorde.
		sfx.play("conga", pow(2.0, (musica.nota_bien(racha) - 57) / 12.0), -3.0)
	_cambiar_de_rama()


## Pasa a colgar de la rama siguiente, conservando el ritmo. También la usa el Agarre
## Largo en las ramas hundidas del medio, que se pasan solas mientras se sostiene.
func _cambiar_de_rama() -> void:
	var pos_antes := momo.position
	var rot_antes := momo.rotation
	var mano_l_antes := momo.hand_l.global_position
	var mano_r_antes := momo.hand_r.global_position
	if evento == Evento.ESTAMPIDA:
		sacudida = maxf(sacudida, 0.45)  # la manada hace temblar los árboles
	if evento == Evento.TORMENTA:
		# Rama mojada: chorro de gotas al agarrar.
		salpicadura.global_position = ramas[actual + 1].pos
		salpicadura.restart()
		salpicadura.emitting = true
	error_rama_anterior = errores_rama > 0
	errores_rama = 0
	compas += roundf(duracion * bpm / 60.0)  # 2 pulsos el primer balanceo, 1 los demás
	actual += 1
	agarres_total += 1
	_estado_largo()
	_revisar_eventos()
	# Se conserva la fase para no perder el ritmo: si agarró antes, el próximo
	# balanceo arranca un poquito "atrasado", y si agarró tarde, adelantado.
	t -= duracion
	p0 = 0.0
	bpm_mult = _mult_en_agarre(agarres_total)
	bpm = _bpm_para(distancia, bpm_mult)
	duracion = 60.0 / bpm
	_generar_adelante()
	_borrar_atras()
	# La música cambia de doble tiempo a normal (o al revés) justo en este agarre.
	musica.fijar_factor(bpm, compas)
	_revisar_bichos_planeados()
	_planear_bichos()
	_acomodar_desde(pos_antes, rot_antes, mano_l_antes, mano_r_antes)


## Pasa a la pose del balanceo sin saltos: guarda cuánto difiere de la pose que tenía
## y esa diferencia se va achicando sola.
func _acomodar_desde(pos_antes: Vector3, rot_antes: Vector3, mano_l_antes: Vector3, mano_r_antes: Vector3) -> void:
	# Pose nueva sin transición, y guardamos cuánto difiere de la vieja.
	_trans_pos = Vector3.ZERO
	_trans_rot = Vector3.ZERO
	_trans_mano_l = Vector3.ZERO
	_trans_mano_r = Vector3.ZERO
	agarre_t = AGARRE_DURACION  # sin rebote para medir la pose limpia
	_posar_balanceo()
	_trans_pos = pos_antes - momo.position
	_trans_rot = rot_antes - momo.rotation
	_trans_rot.x = wrapf(_trans_rot.x, -PI, PI)  # el mortal del Agarre Largo da la vuelta entera
	_trans_mano_l = mano_l_antes - momo.hand_l.global_position
	_trans_mano_r = mano_r_antes - momo.hand_r.global_position
	agarre_t = 0.0
	_posar_balanceo()


# ---------------------------------------------------------------- Bucle

func _process(delta: float) -> void:
	match estado:
		Estado.INICIO:
			_posar_colgado(sin(Time.get_ticks_msec() / 600.0) * 0.08)
		Estado.BALANCEO:
			t += delta
			tiempo_partida += delta
			if sosteniendo and not autoplay and tecla_largo != "" and not Input.is_action_pressed(tecla_largo):
				_soltar_largo()  # por si se perdió el evento de soltar (por ejemplo, la ventana perdió el foco)
			if estado != Estado.BALANCEO:
				pass
			elif _hundida_del_medio():
				if t >= duracion:
					_cambiar_de_rama()  # sigue sosteniendo: este tiempo se pasa solo
			elif autoplay and t >= duracion - 0.01:
				if sosteniendo:
					_soltar_largo()
				else:
					_agarrar(true)
			_actualizar_bichos()
			if estado == Estado.BALANCEO and t > duracion + ventana_casi():
				_caer("¡SOLTÁ!" if sosteniendo else "¡TARDE!")
			else:
				manotazo = maxf(manotazo - delta, 0.0)
				var dec := exp(-TRANSICION_VEL * delta)
				_trans_pos *= dec
				_trans_rot *= dec
				_trans_mano_l *= dec
				_trans_mano_r *= dec
				agarre_t += delta
				if casi_t >= 0.0:
					casi_t += delta
				_posar_balanceo()
		Estado.CAYENDO:
			if comido_por:
				_animar_comido(delta)
			else:
				_animar_caida(delta)
		Estado.FIN:
			tiempo_fin += delta
			_animar_tirado(delta)

	if estado != Estado.CAYENDO and estado != Estado.FIN:
		var nueva := z_inicio - momo.position.z
		if nueva > distancia:
			puntaje += (nueva - distancia) * multiplicador()
			distancia = nueva
	cachete_t = maxf(cachete_t - delta, 0.0)
	_actualizar_musica(delta)
	_actualizar_evento(delta)
	_actualizar_camara(delta)
	fondo.seguir(cam.position.z)
	RenderingServer.global_shader_parameter_set("momo_pos", momo.position)
	_actualizar_escenario(delta)
	_actualizar_hud(delta)


## Momo quieto colgado de la rama actual (pantalla de inicio).
func _posar_colgado(vaiven: float) -> void:
	var a: Vector3 = ramas[actual].pos
	momo.position = Vector3(a.x * HAMACA_COSTADO + vaiven, a.y - COLGADO - BAJADA - 0.22, a.z + vaiven * 0.5)
	momo.rotation = Vector3(0, 0, -a.x * 0.15)
	var libre := momo.shoulder_global(-ramas[actual].lado) + Vector3(-0.35 * ramas[actual].lado, -0.9, -0.1)
	_manos(a, libre, ramas[actual].lado)


## Péndulo: el torso va del punto medio entre (anterior, actual) al punto medio
## entre (actual, próxima), pasando por debajo de la rama actual a mitad del balanceo.
func _posar_balanceo() -> void:
	if sosteniendo or volando:
		_posar_largo()
		return
	var prev: Vector3 = ramas[actual - 1].pos
	var a: Vector3 = ramas[actual].pos
	var b: Vector3 = ramas[actual + 1].pos
	var p := lerpf(p0, 1.0, clampf(t / duracion, 0.0, 1.0))
	var m0 := (prev + a) * 0.5
	var m1 := (a + b) * 0.5
	var bajada := BAJADA * (1.0 + 0.05 * impulso)
	# Todo sale de curvas que empalman con el balanceo siguiente (misma pose y misma
	# velocidad en p = 0 y p = 1): por eso no hay tirones en el agarre.
	var hondo := 0.5 - 0.5 * cos(TAU * p)  # 0 en las puntas, 1 abajo de todo
	var cuerpo := m0.lerp(m1, p)
	cuerpo.z = lerpf(m0.z, m1.z, p - HAMACA_ENVION * sin(TAU * p) / TAU)
	cuerpo.x = lerpf(cuerpo.x, a.x * HAMACA_COSTADO, sin(PI * p))
	cuerpo.y = lerpf(m0.y, m1.y, p) - COLGADO - bajada * hondo - 0.22
	# Rebote al agarrar: el brazo frena el peso, el cuerpo se hunde un poco,
	# se inclina hacia adelante y las piernas pegan una patadita.
	var k_ag := clampf(agarre_t / AGARRE_DURACION, 0.0, 1.0)
	var rebote := sin(PI * k_ag) * (1.0 - k_ag) * 1.6 if agarre_t < AGARRE_DURACION else 0.0
	var lado_rama: int = ramas[actual].lado
	var inclina := 0.0  # inclinación extra hacia el costado (resbalón)
	# Las piernas toman envión: atrás al bajar, patada para adelante al subir.
	var piernas := 0.6 * sin(TAU * (p - 0.35)) + 0.8 * rebote * (1.6 if racha >= RACHA_PALPITO else 1.0)
	var casco := Vector3.ZERO
	if casi_t >= 0.0 and casi_t < CASI_DURACION:
		# Resbalón: se hunde, se tuerce para el otro lado, patalea y el casco casi
		# se le sale; después un tirón seco para arriba y el casco vuelve rebotando.
		rebote = 0.0
		var hundido := 0.0
		if casi_t < 0.14:
			var u := casi_t / 0.14
			hundido = 0.25 * COLGADO * smoothstep(0.0, 1.0, u)
			inclina = 0.35 * u
			piernas = sin(u * 2.0 * TAU) * 0.9
			casco.z = 0.35 * u
		else:
			var u := (casi_t - 0.14) / (CASI_DURACION - 0.14)
			var e := 1.0 - pow(1.0 - u, 3.0)
			hundido = 0.25 * COLGADO * (1.0 - e) - 0.06 * sin(PI * u)
			inclina = 0.35 * (1.0 - e)
			casco.z = 0.35 * exp(-4.0 * u) * cos(3.0 * PI * u) * (1.0 - u)
		cuerpo.y -= hundido
		inclina *= -lado_rama
		casco.z *= -lado_rama
	elif racha >= RACHA_MEDIA:
		# Prendido fuego: patadita para atrás al soltar la rama y latigazo del casco.
		piernas -= 0.9 * sin(PI * clampf(p / 0.3, 0.0, 1.0))
		casco.x = 0.45 * sin(agarre_t * 22.0) * exp(-agarre_t * 7.0)
	cuerpo.y -= 0.1 * rebote
	# Viento: Momo inclinado hacia un costado y el casco flameando.
	inclina += viento_lean
	casco.z += 0.22 * sin(Time.get_ticks_msec() / 40.0) * (viento_lean / 0.2)
	momo.position = cuerpo + _trans_pos
	var lado_prox: int = ramas[actual + 1].lado
	var mismo_lado := lado_prox == lado_rama
	# Cabeceo: recién agarrado el cuerpo queda atrás de la mano; al subir se adelanta.
	var cabeceo := -HAMACA_CABECEO * cos(TAU * (p - 0.17))
	# Ladeo y giro: cuelga de una mano y termina colgando de la otra.
	var ladeo := -HAMACA_LADEO * lado_rama * cos(PI * p)
	var giro := HAMACA_GIRO * lado_rama * cos(PI * p)
	if mismo_lado:
		# Agarra y vuelve a agarrar con la misma mano: el cuerpo no cambia de lado.
		ladeo *= cos(PI * p)
		giro = -0.35 * lado_rama * sin(PI * p)
	# Frenesí: giro de cadera sobrado, para un lado y para el otro en cada rama.
	if racha >= RACHA_TENSA:
		giro += 0.25 * sin(PI * p) * (1.0 if actual % 2 == 0 else -1.0)
	momo.rotation = Vector3(cabeceo + 0.15 * rebote, giro, ladeo + inclina) + _trans_rot
	momo.legs.rotation.x = piernas
	momo.legs.scale.x = 1.4 if racha >= RACHA_TENSA else 1.0  # frenesí: piernas abiertas
	momo.helmet.rotation = casco
	# Brazo suelto: suelta la rama de atrás, cae, pasa por abajo al lado del cuerpo
	# y recién al final sube para adelante.
	var lado_libre := -lado_rama
	var hombro := momo.shoulder_global(lado_libre)
	var ang := lerpf(-0.9, 1.1, smoothstep(0.1, 0.8, p))  # negativo = atrás
	if mismo_lado:
		ang = -0.6 * cos(PI * p)  # queda colgando y se hamaca con el cuerpo
	var libre := hombro + Vector3(0.3 * lado_libre, -cos(ang), -sin(ang)) * BRAZO_SUELTO
	if ramas[actual - 1].lado == lado_libre:
		libre = prev.lerp(libre, smoothstep(0.0, 0.22, p))
	if mismo_lado:
		# Próxima rama del mismo lado: la misma mano suelta la rama al final del
		# balanceo y vuela a agarrar la próxima; la otra cuelga suelta.
		var k := smoothstep(0.6, 1.0, p)
		var mano := a.lerp(b, k) + Vector3(0, sin(PI * k) * 0.35, 0)
		if manotazo > 0.0:
			mano += Vector3(0.5 * lado_rama, 0.3, 0.2) * (manotazo / 0.18)
		_manos(mano, libre, lado_rama)
		return
	libre = libre.lerp(b, smoothstep(0.55, 0.98, p))
	if manotazo > 0.0:
		libre += Vector3(0.5 * lado_libre, 0.3, 0.2) * (manotazo / 0.18)
	_manos(a, libre, lado_rama)


func _manos(agarrada: Vector3, libre: Vector3, lado_agarrado: int) -> void:
	if cachete_t > 0.0:
		# Cachetazo: la mano libre sube un poco y barre hacia abajo hasta el bicho,
		# con el cuerpo girado hacia ese lado.
		var k := 1.0 - cachete_t / CACHETE_DURACION
		var giro := sin(PI * k)
		momo.rotation.y -= 0.4 * cachete_lado * giro
		var hombro := momo.shoulder_global(-lado_agarrado)
		var arriba := hombro + Vector3(0.5 * cachete_lado, 0.5, 0.1)
		libre = arriba.lerp(cachete_obj, smoothstep(0.0, 0.6, k))
		if k > 0.6:
			libre = cachete_obj.lerp(hombro + Vector3(0.4 * cachete_lado, -0.8, 0), (k - 0.6) / 0.4)
	if estado == Estado.BALANCEO:
		# Durante la transición las manos arrancan donde estaban y se acomodan.
		if lado_agarrado < 0:
			agarrada += _trans_mano_l
			libre += _trans_mano_r
		else:
			agarrada += _trans_mano_r
			libre += _trans_mano_l
	if lado_agarrado < 0:
		momo.set_hands(agarrada, libre)
	else:
		momo.set_hands(libre, agarrada)


func _caer(motivo := "¡TARDE!") -> void:
	estado = Estado.CAYENDO
	sosteniendo = false
	volando = false
	# Saltito para arriba (sorpresa) y después cae dando vueltas.
	var costado := -1.0 if rng.randf() < 0.5 else 1.0
	vel_caida = Vector3(costado * 0.7, 3.8, -2.2)
	giro_caida = Vector3(-8.5, costado * 2.0, costado * 5.0)
	rebotes = 0
	_soltar_casco(costado)
	impulso = 0
	racha = 0
	perfectos_seguidos = 0
	sfx.play("caida")
	_feedback(motivo, Color(1.0, 0.45, 0.35))


## Caída: vueltas en el aire, brazos revoleando, y rebotes al tocar el piso.
func _animar_caida(delta: float) -> void:
	vel_caida.y -= 13.0 * delta
	momo.position += vel_caida * delta
	momo.rotation += giro_caida * delta
	var arriba := momo.global_position + Vector3(0, 1.0, 0)
	var s := Time.get_ticks_msec() / 1000.0
	momo.set_hands(arriba + Vector3(-0.7, sin(s * 18.0) * 0.4, cos(s * 15.0) * 0.4),
		arriba + Vector3(0.7, cos(s * 17.0) * 0.4, sin(s * 14.0) * 0.4))
	momo.legs.rotation.x = sin(s * 20.0) * 0.8
	_animar_casco(delta)
	var piso := maxf(Selva.altura(momo.position.x, momo.position.z), -0.3) + 0.3
	if momo.position.y < piso and vel_caida.y < 0.0:
		momo.position.y = piso
		if rebotes < 2:
			# ¡Boing! Rebota cada vez más bajito y gira más lento.
			rebotes += 1
			vel_caida = Vector3(vel_caida.x * 0.5, -vel_caida.y * (0.45 if rebotes == 1 else 0.3), vel_caida.z * 0.4)
			giro_caida *= 0.5
			sfx.play("golpe_piso", 1.0 + 0.1 * rebotes, 3.0)
			sfx.play("boing", 1.0 + 0.15 * rebotes, -5.0)
		else:
			_terminar()


## Momo tirado boca arriba, mareado, con estrellitas girando arriba de la cabeza.
func _animar_tirado(delta: float) -> void:
	if comido_por:
		return
	var piso := maxf(Selva.altura(momo.position.x, momo.position.z), -0.3) + 0.25
	momo.position.y = lerpf(momo.position.y, piso, 1.0 - exp(-8.0 * delta))
	var objetivo := Vector3(-PI * 0.5, momo.rotation.y, 0.0)
	momo.rotation.x = lerp_angle(momo.rotation.x, objetivo.x, 1.0 - exp(-6.0 * delta))
	momo.rotation.z = lerp_angle(momo.rotation.z, 0.0, 1.0 - exp(-6.0 * delta))
	var s := Time.get_ticks_msec() / 1000.0
	var hombros := momo.global_position
	momo.set_hands(hombros + Vector3(-0.8, 0.05, 0.3 + sin(s * 2.0) * 0.1), hombros + Vector3(0.8, 0.05, 0.3 - sin(s * 2.0) * 0.1))
	_animar_casco(delta)
	if estrellas_mareo == null:
		estrellas_mareo = Node3D.new()
		add_child(estrellas_mareo)
		var mat := PS1.mat(Color(1.0, 0.92, 0.3), "", Vector2.ONE, false, true)
		for i in 5:
			var a := TAU * i / 5.0
			PS1.add_mesh(estrellas_mareo, PS1.box(Vector3(0.09, 0.09, 0.09)), mat, Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3(45, 45, 0))
	estrellas_mareo.global_position = momo.head.global_position + Vector3(0, 0.3, 0)
	estrellas_mareo.rotation.y += delta * 5.0


## El casco (o el sombrero que lleve) sale volando para su lado, dando vueltas.
func _soltar_casco(costado: float) -> void:
	var pos := momo.helmet.global_transform
	momo.helmet.get_parent().remove_child(momo.helmet)
	add_child(momo.helmet)
	momo.helmet.global_transform = pos
	vel_casco = Vector3(-costado * 1.5, 4.5, -1.0)


func _animar_casco(delta: float) -> void:
	var h := momo.helmet
	var piso := maxf(Selva.altura(h.position.x, h.position.z), -0.3) + 0.1
	if h.position.y > piso or vel_casco.y > 0.0:
		vel_casco.y -= 12.0 * delta
		h.position += vel_casco * delta
		h.rotation += Vector3(7.0, 3.0, 5.0) * delta
	else:
		h.position.y = piso


func _terminar() -> void:
	estado = Estado.FIN
	tiempo_fin = 0.0
	# El modo práctica (Momo juega solo) no cuenta para el récord.
	var record := puntaje > mejor and not autoplay
	if record:
		mejor = puntaje
	if not autoplay:
		mejor_distancia = maxf(mejor_distancia, distancia)
		_guardar_record()
		esmeraldas += esmeraldas_ganadas
		_guardar_esmeraldas()
	btn_ruedita.visible = true
	lbl_centro.text = _texto_fin(record)
	# Récord nuevo: como en los arcade, se deja un tag para el ranking global.
	if record and ranking.activo() and int(puntaje) > 0:
		_empezar_tag()
	if autoplay:
		print("Distancia: %d m  Puntaje: %d" % [int(distancia), int(puntaje)])


## Para los avisos de sonido: qué rama se agarra en el pulso `p` del juego y si
## hay un bicho para cachetear en p + 0.5 (bicho/trampa) o justo en p, junto con el
## agarre (bicho_agarre/trampa_agarre). Los pulsos los cuenta _actualizar_musica.
func _avisos_en_pulso(p: int) -> Dictionary:
	var res := {"rama": 0, "bicho": 0, "trampa": 0, "bicho_agarre": 0, "trampa_agarre": 0}
	if estado != Estado.BALANCEO:
		return res
	# La rama actual + 1 se agarra al final de este balanceo; las siguientes, de a un pulso.
	var fin := int(compas + roundf(duracion * bpm / 60.0))
	var i := actual + 1 + (p - fin)
	if i > actual and i < ramas.size() and not _es_hundida_del_medio(ramas[i]):
		res.rama = ramas[i].lado  # en la última hundida suena igual: es el tiempo de soltar
	for j in range(maxi(actual - 1, 0), ramas.size()):
		var b: Bicho = ramas[j].bicho
		if b == null or b.resuelto():
			continue
		var clave := ""
		if is_equal_approx(b.pulso_golpe, p + 0.5):
			clave = "trampa" if b.es_trampa() else "bicho"
		elif is_equal_approx(b.pulso_golpe, float(p)):
			clave = "trampa_agarre" if b.es_trampa() else "bicho_agarre"
		if clave != "":
			res[clave] = b.lado
	return res


## La música sigue el pulso de las ramas y se pone más tensa con la racha.
func _actualizar_musica(delta: float) -> void:
	var seg := 60.0 / bpm
	if estado == Estado.BALANCEO:
		pulso = compas + t / seg
		musica.volumen_objetivo = 0.85
	else:
		pulso += delta / seg
		musica.volumen_objetivo = 0.5 if estado == Estado.INICIO else 0.25
	var intensidad := 0
	if estado == Estado.BALANCEO:
		if racha >= RACHA_TENSA:
			intensidad = 2
		elif racha >= RACHA_MEDIA:
			intensidad = 1
	musica.estampida = evento == Evento.ESTAMPIDA
	musica.tambores = evento == Evento.TAMBORES
	musica.racha_actual = racha if estado == Estado.BALANCEO else 0
	musica.actualizar(pulso, seg, intensidad, delta)


# ---------------------------------------------------------------- Cocodrilo

## No cacheteó al cocodrilo: ¡ÑAM! Se lo lleva al agua y termina la partida.
func _comido(b: Bicho) -> void:
	b.comer(momo)
	comido_por = b
	tiempo_comido = 0.0
	estado = Estado.CAYENDO
	racha = 0
	perfectos_seguidos = 0
	combo = 0
	motivo_fin = "¡Al cocodrilo!"
	_soltar_casco(-b.lado)
	sfx.play("nam")
	_feedback("¡ÑAM! ¡EL COCODRILO!", Color(0.5, 1.0, 0.4), 1.2)


## Momo queda en la boca del cocodrilo con las patas afuera, pataleando, mientras
## lo mastica. Después lo escupe por el aire y cae rebotando como en una caída normal.
func _animar_comido(delta: float) -> void:
	tiempo_comido += delta
	var b := comido_por
	var en_boca := b.boca() + Vector3(0, 0.15, 0)
	momo.global_position = momo.global_position.lerp(en_boca, 1.0 - exp(-14.0 * delta))
	momo.rotation = Vector3(PI, 0.0, b.modelo.rotation.z)  # cabeza adentro, patas afuera
	var s := Time.get_ticks_msec() / 1000.0
	momo.legs.rotation.x = sin(s * 30.0) * 0.9  # patalea
	var p := momo.global_position
	momo.set_hands(p + Vector3(-0.35, sin(s * 25.0) * 0.2 - 0.3, 0.2), p + Vector3(0.35, cos(s * 23.0) * 0.2 - 0.3, 0.2))
	_animar_casco(delta)
	if tiempo_comido >= Bicho.ESCUPE + 0.08:
		# ¡PTUI! Sale volando hacia el centro del camino, dando vueltas.
		comido_por = null
		vel_caida = Vector3(-b.lado * 2.2, 5.5, -1.0)
		giro_caida = Vector3(-10.0, 0.0, -b.lado * 6.0)
		rebotes = 0
		sfx.play("ptui", 1.0, 5.0)
		sfx.play("boing", 0.7, -5.0)
		_feedback("¡PTUI!", Color(0.6, 1.0, 0.4), 1.0)


# ---------------------------------------------------------------- Eventos

func _factor_ventana() -> float:
	if evento == Evento.TORMENTA:
		return TORMENTA_VENTANA
	if evento == Evento.ESTAMPIDA:
		return ESTAMPIDA_VENTANA
	return 1.0


func ventana_bien() -> float:
	return VENTANA_BIEN * _factor_ventana()


func ventana_casi() -> float:
	return VENTANA_CASI * _factor_ventana()


func ventana_perfecto() -> float:
	return VENTANA_PERFECTO * _factor_ventana()


## En cada agarre: arranca un evento cuando toca, o termina el que está.
func _revisar_eventos() -> void:
	# Estampida anunciada: arranca después de las ramas de aviso.
	if evento == Evento.NINGUNO and estampida_desde >= 0 and agarres_total >= estampida_desde + ESTAMPIDA_AVISO:
		evento = Evento.ESTAMPIDA
		evento_visual = evento
		evento_fin = estampida_hasta
		proximo_grito = agarres_total + 2
		_feedback("¡ESTAMPIDA!\n¡A CORRER!", Color(1.0, 0.6, 0.25), 2.0)
		musica.efecto("orangutan_b", 1.0, -0.7)
		musica.efecto("orangutan", 0.95, 0.7)
		sacudida = 1.0
		return
	# Ritmo de Tambores anunciado: arranca después de las ramas de aviso.
	if evento == Evento.NINGUNO and tambores_desde >= 0 and agarres_total >= tambores_desde + TAMBORES_AVISO:
		tambores_desde = -1
		evento = Evento.TAMBORES
		evento_visual = evento
		evento_fin = agarres_total + TAMBORES_RAMAS
		_feedback("¡ESCUCHÁ!\nseguí el tambor", Color(1.0, 0.8, 0.5), 2.0)
		return
	# Agarre Largo anunciado: arranca después de las ramas de aviso.
	if evento == Evento.NINGUNO and largo_desde >= 0 and agarres_total >= largo_desde + LARGO_AVISO:
		largo_desde = -1
		evento = Evento.LARGO
		evento_visual = evento
		evento_fin = largo_evento_fin
		_feedback("¡MANTENÉ EL DEDO!\ny soltá en el tiempo" if tactil.activo else "¡MANTENÉ LA FLECHA!\ny soltala en el tiempo", Color(0.6, 1.0, 0.85), 2.2)
		return
	if evento == Evento.VIENTO and agarres_total == viento_invierte_desde:
		_feedback("¡izquierda agarra la derecha!", Color(0.7, 1.0, 0.9), 2.0)
		cartel_invertido_t = 2.8
		musica.efecto("rafaga", 0.6, 0.0)
	if evento == Evento.NINGUNO and estampida_desde < 0 and tambores_desde < 0 and largo_desde < 0 and distancia >= proximo_evento_m:
		# Chances (con el viento apagado): tambores 25 %; estampida, agarre largo, tormenta
		# y apagón 18,75 % cada uno. Con el viento prendido, él se lleva el 10 %.
		var tirada := rng.randf() * (1.0 if VIENTO_ACTIVO else 0.9)
		if forzar_largo or (PRIMER_EVENTO_LARGO and proximo_evento_m == EVENTO_DESDE):
			forzar_largo = false
			tirada = 0.4
		if tirada >= 0.9:
			_empezar_viento()
			return
		if tirada < 0.16875:
			_anunciar_estampida()
			return
		if tirada < 0.39375:
			_anunciar_tambores()
			return
		if tirada < 0.5625:
			_anunciar_largo()
			return
		evento = Evento.TORMENTA if tirada < 0.73125 else Evento.APAGON
		evento_visual = evento
		evento_fin = agarres_total + EVENTO_RAMAS
		if evento == Evento.TORMENTA:
			_feedback("¡TORMENTA TROPICAL!\nlas ramas resbalan", Color(0.7, 0.85, 1.0), 2.5)
			proximo_rayo = 1.5
		else:
			_feedback("¡APAGÓN DE LUCIÉRNAGAS!\nseguí el ritmo", Color(1.0, 0.95, 0.5), 2.5)
	elif evento != Evento.NINGUNO and agarres_total >= evento_fin:
		if evento == Evento.ESTAMPIDA:
			puntaje += ESTAMPIDA_BONUS
			estampida_desde = -1
			estampida_hasta = -1
			_feedback("¡TE ESCAPASTE!\n+%d pts" % int(ESTAMPIDA_BONUS), Color(1.0, 0.85, 0.3), 2.0)
		elif evento == Evento.VIENTO:
			viento_invierte_desde = -1
			_feedback("¡Pasó el viento!\ncontroles normales", Color(0.8, 1.0, 0.8), 2.0)
		else:
			_feedback("¡Pasó!", Color(0.8, 1.0, 0.8), 1.2)
		evento = Evento.NINGUNO
		proximo_evento_m = distancia + rng.randf_range(EVENTO_CADA_MIN, EVENTO_CADA_MAX)
	if evento == Evento.ESTAMPIDA and agarres_total >= proximo_grito:
		# Monos gritando a los costados cada 3 o 4 ramas.
		var gritos := ["orangutan", "orangutan_b", "orangutan", "chiflido", "risotada"]
		musica.efecto(gritos[rng.randi() % gritos.size()], 1.0, rng.randf_range(0.5, 0.9) * (-1.0 if rng.randf() < 0.5 else 1.0))
		proximo_grito = agarres_total + rng.randi_range(3, 4)


## Estampida: se avisa 2 ramas antes con monos aullando a lo lejos y la niebla
## ámbar. Durante la estampida no hay bichos (se sacan los que ya estaban).
func _anunciar_estampida() -> void:
	estampida_desde = agarres_total
	estampida_hasta = agarres_total + ESTAMPIDA_AVISO + ESTAMPIDA_RAMAS
	_sacar_bichos_hasta(estampida_hasta)
	# Aviso bien fuerte: manada de monos de un lado y del otro.
	musica.efecto("orangutan", 1.0, -0.8)
	get_tree().create_timer(0.5, false).timeout.connect(func(): musica.efecto("orangutan_b", 1.0, 0.8))
	get_tree().create_timer(1.1, false).timeout.connect(func(): musica.efecto("chiflido", 0.8, -0.6))
	_feedback("¡SE VIENE UNA\nESTAMPIDA DE MONOS!", Color(1.0, 0.65, 0.25), 2.0)


## Saca los bichos ya creados hasta el agarre `hasta`, y no deja que salgan nuevos.
func _sacar_bichos_hasta(hasta: int) -> void:
	sin_bichos_hasta = maxi(sin_bichos_hasta, hasta)
	for i in range(actual + 1, ramas.size()):
		var g := agarres_total + (i - actual)
		var b: Bicho = ramas[i].bicho
		if b != null and g <= hasta + 1:
			if b.destiempo:
				bichos_para_destiempo = 0  # el de destiempo sale después
			b.queue_free()
			ramas[i].bicho = null


## Viento Huracanado: 15 ramas, sin bichos, ritmo ×0,85. Las primeras 2 son de
## gracia; después los controles van al revés.
func _empezar_viento() -> void:
	evento = Evento.VIENTO
	evento_visual = evento
	evento_fin = agarres_total + VIENTO_RAMAS
	viento_invierte_desde = agarres_total + VIENTO_GRACIA
	_sacar_bichos_hasta(evento_fin)
	viento_rafaga_t = 0.0
	musica.efecto("rafaga", 0.7, -0.5)
	_feedback("¡VIENTO!\nen 2 ramas: ¡AL REVÉS!", Color(0.7, 1.0, 0.9), 2.5)


func controles_invertidos() -> bool:
	return evento == Evento.VIENTO and viento_invierte_desde >= 0 and agarres_total >= viento_invierte_desde


## Ritmo de Tambores: se avisa 2 ramas antes con un redoble seco y el ícono del tambor.
func _anunciar_tambores() -> void:
	tambores_desde = agarres_total
	for k in 3:
		get_tree().create_timer(0.07 * k, false).timeout.connect(func(): musica.efecto("redoble", 0.7, 0.0))
	get_tree().create_timer(0.3, false).timeout.connect(func(): musica.efecto("tambor_guia", 0.9, 0.0))
	_feedback("Se viene...\n¡RITMO DE TAMBORES!", Color(1.0, 0.8, 0.5), 2.0)


## Mezcla la noche normal con el evento: niebla, luz, cielo, lluvia y relámpagos.
func _actualizar_evento(delta: float) -> void:
	var objetivo := 1.0 if evento != Evento.NINGUNO else 0.0
	mezcla_evento = move_toward(mezcla_evento, objetivo, delta / 1.5)
	if mezcla_evento <= 0.0:
		evento_visual = Evento.NINGUNO
	var m := mezcla_evento
	var base := _ciclo_dia()
	var niebla: Color = base.niebla
	var luz: Color = base.luz
	var ambiente: float = base.ambiente
	var amb0 := ambiente
	var brillo := 1.0
	var nubes := 0.0
	lluvia.emitting = evento == Evento.TORMENTA
	match evento_visual:
		Evento.TORMENTA:
			niebla = niebla.lerp(Color(0.09, 0.11, 0.15), m)
			luz = luz.lerp(luz * 0.55, m)
			ambiente = lerpf(amb0, amb0 * 0.72, m)
			brillo = lerpf(1.0, 0.55, m)
			nubes = m
			# Relámpagos cada tanto, con trueno un ratito después.
			if evento == Evento.TORMENTA:
				proximo_rayo -= delta
				if proximo_rayo <= 0.0 and not rayo_pendiente:
					rayo_pendiente = true
					proximo_rayo = rng.randf_range(3.0, 7.0)
				# El relámpago cae justo en un pulso de la música (acento).
				if rayo_pendiente and fposmod(pulso, 1.0) < 0.12:
					rayo_pendiente = false
					rayo_t = 0.3
					flash_cuadros = 2
					get_tree().create_timer(rng.randf_range(0.2, 0.6), false).timeout.connect(func():
						sfx.play("trueno", rng.randf_range(0.85, 1.1))
						sacudida = 1.0)
			if rayo_t > 0.0:
				var f := rayo_t / 0.3 * (0.6 + 0.4 * sin(rayo_t * 80.0))
				ambiente += 0.9 * f
				brillo += 1.5 * f
				niebla = niebla.lerp(Color(0.6, 0.65, 0.8), 0.8 * f)
		Evento.ESTAMPIDA:
			# Polvareda ámbar: la niebla se tiñe y la luz se calienta.
			niebla = niebla.lerp(Color(0.6, 0.33, 0.12), 0.75 * m)
			luz = luz.lerp(Color(1.0, 0.7, 0.45), 0.4 * m)
		Evento.APAGON:
			# Todo oscuro; la selva se ilumina un instante en cada pulso (cada agarre).
			var p := exp(-fposmod(pulso, 1.0) * 5.0) if estado == Estado.BALANCEO else 0.3
			niebla = niebla.lerp(Color(0.01, 0.01, 0.03).lerp(Color(0.06, 0.08, 0.16), p), m)
			luz = luz.lerp(luz * (0.08 + 0.7 * p), m)
			ambiente = lerpf(amb0, 0.08 + 0.4 * p, m)
			brillo = lerpf(1.0, 0.15 + 0.4 * p, m)
	if estampida_desde >= 0 and evento == Evento.NINGUNO:
		niebla = niebla.lerp(Color(0.6, 0.33, 0.12), 0.35)  # aviso: tinte sutil
	hojas_viento.emitting = evento == Evento.TORMENTA or evento == Evento.VIENTO
	hojas_viento.speed_scale = 1.6 if evento == Evento.VIENTO else 1.0
	viento_lean = move_toward(viento_lean, 0.2 if evento == Evento.VIENTO and estado == Estado.BALANCEO else 0.0, delta * 0.4)
	if evento == Evento.VIENTO:
		# Ráfagas de fondo cada ~2 s, detrás de la música.
		viento_rafaga_t -= delta
		if viento_rafaga_t <= 0.0:
			viento_rafaga_t = rng.randf_range(1.6, 2.4)
			musica.efecto("rafaga", 0.32, rng.randf_range(-0.6, 0.6))
	rayo_t = maxf(rayo_t - delta, 0.0)
	RenderingServer.global_shader_parameter_set("fog_color", niebla)
	RenderingServer.global_shader_parameter_set("light_color", luz)
	RenderingServer.global_shader_parameter_set("ambient", ambiente)
	mat_cielo.set_shader_parameter("brillo", brillo)
	mat_cielo.set_shader_parameter("nubes", nubes)
	mat_cielo.set_shader_parameter("top_color", base.cielo)
	mat_cielo.set_shader_parameter("dia", dia)
	fondo.pintar(base.cielo, brillo)
	# Nublado o en el apagón no hay sol ni luna que hagan sombra.
	var tapado := m if evento_visual == Evento.TORMENTA or evento_visual == Evento.APAGON else 0.0
	RenderingServer.global_shader_parameter_set("luz_directa", 1.0 - tapado)
	# En el apagón se apagan las luciérnagas; de día tampoco se ven.
	var ver_luciernagas := not (evento_visual == Evento.APAGON and m > 0.5) and dia < 0.5
	if ver_luciernagas != _luciernagas_visibles:
		_luciernagas_visibles = ver_luciernagas
		for b in luciernagas:
			b.visible = ver_luciernagas


## Ciclo de día y noche según los metros: arranca de noche, amanece cerca de los
## 150 m, es de día un rato largo, atardece y vuelve la noche (cada CICLO_DIA_M).
const MOMENTOS := [
	# [fase, niebla, luz, ambiente, cielo arriba, día]
	[0.00, Color(0.118, 0.176, 0.333), Color(0.62, 0.74, 1.0), 0.5, Color(0.02, 0.03, 0.10), 0.0],
	[0.22, Color(0.118, 0.176, 0.333), Color(0.62, 0.74, 1.0), 0.5, Color(0.02, 0.03, 0.10), 0.0],
	[0.32, Color(0.80, 0.50, 0.45), Color(1.0, 0.72, 0.55), 0.8, Color(0.20, 0.25, 0.55), 0.6],
	[0.42, Color(0.55, 0.76, 0.82), Color(1.0, 0.97, 0.88), 1.15, Color(0.20, 0.45, 0.90), 1.0],
	[0.66, Color(0.55, 0.76, 0.82), Color(1.0, 0.97, 0.88), 1.15, Color(0.20, 0.45, 0.90), 1.0],
	[0.76, Color(0.88, 0.42, 0.28), Color(1.0, 0.6, 0.4), 0.8, Color(0.22, 0.12, 0.40), 0.6],
	[0.86, Color(0.118, 0.176, 0.333), Color(0.62, 0.74, 1.0), 0.5, Color(0.02, 0.03, 0.10), 0.0],
	[1.00, Color(0.118, 0.176, 0.333), Color(0.62, 0.74, 1.0), 0.5, Color(0.02, 0.03, 0.10), 0.0],
]


func _ciclo_dia() -> Dictionary:
	var f := fposmod(distancia / CICLO_DIA_M, 1.0)
	for i in MOMENTOS.size() - 1:
		var a: Array = MOMENTOS[i]
		var b: Array = MOMENTOS[i + 1]
		if f <= b[0]:
			var k := smoothstep(0.0, 1.0, (f - a[0]) / (b[0] - a[0]))
			dia = lerpf(a[5], b[5], k)
			return {
				"niebla": (a[1] as Color).lerp(b[1], k),
				"luz": (a[2] as Color).lerp(b[2], k),
				"ambiente": lerpf(a[3], b[3], k),
				"cielo": (a[4] as Color).lerp(b[4], k),
			}
	dia = 0.0
	var n: Array = MOMENTOS[0]
	return {"niebla": n[1], "luz": n[2], "ambiente": n[3], "cielo": n[4]}


## Lluvia: gotitas finas que caen alrededor de la cámara.
func _crear_lluvia() -> void:
	lluvia = CPUParticles3D.new()
	var gota := BoxMesh.new()
	gota.size = Vector3(0.012, 0.35, 0.012)
	lluvia.mesh = gota
	var mat := PS1.mat(Color(0.6, 0.72, 0.95), "", Vector2.ONE, false, true)
	lluvia.material_override = mat
	lluvia.amount = 500
	lluvia.lifetime = 0.7
	lluvia.local_coords = false
	lluvia.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	lluvia.emission_box_extents = Vector3(7.0, 0.2, 5.0)
	lluvia.direction = Vector3(0.45, -1.0, 0.0)  # viento lateral
	lluvia.spread = 3.0
	lluvia.particle_flag_align_y = true  # las gotas se inclinan con el viento
	lluvia.initial_velocity_min = 14.0
	lluvia.initial_velocity_max = 18.0
	lluvia.gravity = Vector3(0, -10, 0)
	lluvia.position = Vector3(0, 4.0, -7.5)
	lluvia.emitting = false
	cam.add_child(lluvia)

	# Hojas que cruzan con el viento.
	hojas_viento = CPUParticles3D.new()
	var hoja := QuadMesh.new()
	hoja.size = Vector2(0.12, 0.07)
	hojas_viento.mesh = hoja
	hojas_viento.material_override = PS1.mat(Color(0.3, 0.6, 0.2), "", Vector2.ONE, false, true)
	hojas_viento.amount = 24
	hojas_viento.lifetime = 1.6
	hojas_viento.local_coords = false
	hojas_viento.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	hojas_viento.emission_box_extents = Vector3(0.5, 2.0, 2.0)
	hojas_viento.position = Vector3(-7.0, 0.5, -5.5)
	hojas_viento.direction = Vector3(1.0, -0.15, 0.0)
	hojas_viento.spread = 12.0
	hojas_viento.initial_velocity_min = 6.0
	hojas_viento.initial_velocity_max = 9.0
	hojas_viento.gravity = Vector3(0, -1.0, 0)
	hojas_viento.angular_velocity_min = -400.0
	hojas_viento.angular_velocity_max = 400.0
	hojas_viento.emitting = false
	cam.add_child(hojas_viento)

	# Chorro de gotas al agarrar una rama mojada.
	salpicadura = CPUParticles3D.new()
	var gotita := BoxMesh.new()
	gotita.size = Vector3(0.03, 0.03, 0.03)
	salpicadura.mesh = gotita
	salpicadura.material_override = PS1.mat(Color(0.7, 0.82, 1.0), "", Vector2.ONE, false, true)
	salpicadura.amount = 14
	salpicadura.lifetime = 0.5
	salpicadura.one_shot = true
	salpicadura.explosiveness = 1.0
	salpicadura.local_coords = false
	salpicadura.direction = Vector3(0, 1, 0)
	salpicadura.spread = 70.0
	salpicadura.initial_velocity_min = 1.5
	salpicadura.initial_velocity_max = 3.0
	salpicadura.gravity = Vector3(0, -9.0, 0)
	salpicadura.emitting = false
	add_child(salpicadura)


## Estela de chispas que deja Momo cuando brilla (10 perfectos seguidos).
func _crear_chispas() -> void:
	chispas = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	chispas.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.disable_fog = true
	mat.no_depth_test = false
	chispas.material_override = mat
	chispas.amount = 60
	chispas.lifetime = 0.55
	chispas.local_coords = false
	chispas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	chispas.emission_sphere_radius = 0.25
	chispas.direction = Vector3(0, 0.3, 1)
	chispas.spread = 60.0
	chispas.initial_velocity_min = 0.4
	chispas.initial_velocity_max = 1.4
	chispas.gravity = Vector3(0, -2.0, 0)
	chispas.scale_amount_min = 0.6
	chispas.scale_amount_max = 2.6
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1.0, 0.95, 0.5, 1.0))
	rampa.set_color(1, Color(1.0, 0.35, 0.05, 0.0))
	chispas.color_ramp = rampa
	chispas.emitting = false
	momo.add_child(chispas)


## En el navegador cada shader se compila la primera vez que algo lo dibuja, y eso
## congela el juego un instante (el primer bicho, la primera lluvia, las primeras
## chispas de la racha...). Acá se dibuja una copia chiquitita e invisible de cada
## cosa frente a la cámara durante unos cuadros de la pantalla de inicio, así ya
## quedan compiladas antes de jugar.
func _precalentar_shaders() -> void:
	var caja := Node3D.new()
	cam.add_child(caja)
	caja.position = Vector3(0, 0, -1.0)
	# Halo de los bichos (es el único con un shader propio).
	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = preload("res://shaders/brillo.gdshader")
	PS1.add_mesh(caja, PS1.sphere(0.001), halo_mat)
	# Partículas: lluvia, hojas del viento, salpicadura y chispas de la racha.
	for p: CPUParticles3D in [lluvia, hojas_viento, salpicadura, chispas]:
		var copia := p.duplicate() as CPUParticles3D
		copia.amount = 1
		copia.one_shot = false
		copia.lifetime = 10.0
		copia.local_coords = true
		copia.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
		copia.direction = Vector3.ZERO
		copia.spread = 0.0
		copia.gravity = Vector3.ZERO
		copia.initial_velocity_min = 0.0
		copia.initial_velocity_max = 0.0
		copia.scale_amount_min = 0.001
		copia.scale_amount_max = 0.001
		copia.position = Vector3.ZERO
		copia.emitting = true
		caja.add_child(copia)
	for i in 4:
		await get_tree().process_frame
	caja.queue_free()


func _actualizar_racha(delta: float) -> void:
	palpito = maxf(palpito - delta * 6.0, 0.0)
	var p := palpito * palpito * palpito_fuerza
	# ¡Pac!: la cámara hace un golpe de zoom y la pantalla destella un toque.
	# Frenesí: el FOV abre de a poco hasta 81. Al perder la racha vuelve a 75 en 0,4 s.
	var en_frenesi := estado == Estado.BALANCEO and racha >= RACHA_TENSA
	var objetivo_fov := FOV_FRENESI if en_frenesi else FOV_NORMAL
	if evento == Evento.ESTAMPIDA and estado == Estado.BALANCEO:
		objetivo_fov += 5.0
		lineas = maxf(lineas, 0.55)  # líneas de velocidad todo el tiempo
	var vel_fov := 5.0 if objetivo_fov > fov_base else (FOV_FRENESI - FOV_NORMAL) / 0.4
	fov_base = move_toward(fov_base, objetivo_fov, vel_fov * delta)
	cam.fov = _fov(fov_base - 9.0 * p)
	lineas = maxf(lineas - delta * 4.0, 0.0)
	brillo_t = maxf(brillo_t - delta, 0.0)
	if destello:
		destello.color = Color(1.0, 0.95, 0.75, 0.22 * p)
		if flash_cuadros > 0:
			destello.color = Color(0.9, 0.93, 1.0, 0.7)  # relámpago: flash fuerte 2 cuadros
			flash_cuadros -= 1
	if racha > racha_antes:
		banana_salto = 1.0
	elif racha < racha_antes and racha_antes > 0:
		banana_sacudon = 1.0
	banana_salto = maxf(banana_salto - delta * 4.0, 0.0)
	banana_sacudon = maxf(banana_sacudon - delta / 0.25, 0.0)
	if racha < racha_antes:
		musica.cortar_eco()  # el eco del perfecto se apaga suave
	if racha_antes >= RACHA_MEDIA and racha < racha_antes:
		lineas = 0.0
	racha_antes = racha
	# Momo brilla con 10 perfectos seguidos y deja de brillar con cualquier otro agarre.
	var brilla := estado == Estado.BALANCEO and perfectos_seguidos >= PERFECTOS_BRILLO
	if brillaba and not brilla:
		chispas.restart()  # la estela se corta seca
	if brilla and not brillaba:
		sfx.play("grito_brillo", 1.0, -2.0)
	brillaba = brilla
	chispas.emitting = brilla


# ---------------------------------------------------------------- Cámara

const ALTURA_CAMARA := 0.15  # sobre la rama de la que cuelga Momo
const DISTANCIA_CAMARA := 2.6
const BAJADA_MIRADA := 4.0

var _cam_y := RAMA_Y + ALTURA_CAMARA
var _cam_z := 0.0
var _mirada_caida := Vector3.ZERO


func _actualizar_camara(delta: float) -> void:
	if estado == Estado.CAYENDO or estado == Estado.FIN:
		palpito = 0.0
		_actualizar_racha(delta)
		# Sigue la caída: baja y mira a Momo.
		var k2 := 1.0 - exp(-5.0 * delta)
		var obj := momo.position + Vector3(0, 1.3, 2.0)
		cam.position = cam.position.lerp(obj, k2)
		# Mira un poco por encima de Momo: así queda abajo, sin taparse con el texto.
		_mirada_caida = _mirada_caida.lerp(momo.position + Vector3(0, 0.9, -0.6), 1.0 - exp(-8.0 * delta))
		cam.look_at(_mirada_caida)
		return
	_mirada_caida = momo.position
	var a: Vector3 = ramas[actual].pos
	var k := 1.0 - exp(-4.0 * delta)
	_cam_y = lerpf(_cam_y, a.y + ALTURA_CAMARA, k)
	_cam_z = lerpf(_cam_z, momo.position.z, 1.0 - exp(-8.0 * delta))
	cam.position = Vector3(0, _cam_y, _cam_z + DISTANCIA_CAMARA)
	cam.look_at(Vector3(0, _cam_y - BAJADA_MIRADA, _cam_z - 30.0))
	if sacudida > 0.0:
		# Trueno: sacudida suave de cámara.
		cam.position += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * 0.06 * sacudida
		sacudida = maxf(sacudida - delta * 2.5, 0.0)
	_actualizar_racha(delta)


# ---------------------------------------------------------------- Mundo

func _crear_materiales() -> void:
	mat_bicho = PS1.mat(Color(0.75, 1.0, 0.35), "", Vector2.ONE, false, true)


func _agregar_rama(z: float) -> void:
	var lado := _elegir_lado()
	# Alturas escalonadas: alternan rama por rama (aunque estén del mismo lado).
	var escalon := ESCALON_Y if ramas.size() % 2 == 0 else -ESCALON_Y
	var y := RAMA_Y + escalon + rng.randf_range(-0.05, 0.05) + sin(z * 0.07) * 0.4
	var pos := Vector3(RAMA_X * lado, y, z)

	var nodo := Node3D.new()
	mundo.add_child(nodo)
	nodo.position = Vector3(0, 0, z)
	var z_atras := z + SEPARACION_MIN
	if ramas.size() > 0:
		z_atras = ramas[-1].pos.z
	# Cada tramo con su propio azar: así puede armarse de a poco (en partes, ya
	# jugando) sin mezclarse con el azar de los bichos.
	var rng_tramo := RandomNumberGenerator.new()
	rng_tramo.seed = rng.randi()
	var nuevas := Selva.construir_tramo(nodo, z_atras, z, pos, lado, rng_tramo, {"bicho": mat_bicho}, estado != Estado.INICIO)
	for b in nuevas:
		b.visible = _luciernagas_visibles
	luciernagas.append_array(nuevas)

	# largo: en esta rama hay que sostener 1 o 2 tiempos. hundida: rama caída al río
	# (1, 2: qué tiempo del agarre largo es; largo_k: cuántos tiene ese agarre largo).
	var rama := {"pos": pos, "lado": lado, "nodo": nodo, "bicho": null, "largo": 0, "hundida": 0, "largo_k": 0}
	ramas.append(rama)


## Lado de la próxima rama. Al principio alternan; después a veces se repite
## el lado (derecha, derecha), cada vez más seguido, hasta 3 veces seguidas.
func _elegir_lado() -> int:
	if ramas.is_empty():
		return -1
	var ultimo: int = ramas[-1].lado
	if ramas.size() < RAMAS_ALTERNADAS_AL_INICIO:
		return -ultimo
	var seguidas := 1
	while seguidas < ramas.size() and ramas[-1 - seguidas].lado == ultimo:
		seguidas += 1
	if seguidas >= MISMO_LADO_MAX:
		return -ultimo
	var dif := clampf(distancia / METROS_PARA_BPM_MAX, 0.0, 1.0)
	var prob := lerpf(MISMO_LADO_PROB_INICIO, MISMO_LADO_PROB_MAX, dif)
	return ultimo if rng.randf() < prob else -ultimo


func _generar_adelante() -> void:
	while ramas[-1].pos.z > momo_z() - VISTA_ADELANTE:
		var dif := clampf(distancia / METROS_PARA_BPM_MAX, 0.0, 1.0)
		var sep := SEPARACION_MIN + rng.randf_range(0.0, 0.4) + dif * 0.6
		_agregar_rama(ramas[-1].pos.z - sep)
	for r in ramas:
		r.nodo.visible = r.pos.z > momo_z() - vista


func _borrar_atras() -> void:
	while actual > 2 and ramas[0].pos.z > momo_z() + BORRAR_ATRAS:
		var r: Dictionary = ramas.pop_front()
		for b in r.nodo.get_children():
			luciernagas.erase(b)
		r.nodo.queue_free()
		actual -= 1


func momo_z() -> float:
	return momo.position.z if momo else 0.0


func _actualizar_escenario(_delta: float) -> void:
	if not _luciernagas_visibles:
		return  # escondidas (de día o en el apagón): no hace falta moverlas
	var s := Time.get_ticks_msec() / 1000.0
	# Con racha de 5 las luciérnagas laten con cada bombo de la música.
	var latido := 1.0
	if estado == Estado.BALANCEO and racha >= RACHA_MEDIA:
		var golpes := 2.0 if bpm < Musica.BPM_DOBLE_TIEMPO else 1.0
		latido = 1.0 + 0.9 * exp(-fposmod(pulso * golpes, 1.0) * 6.0)
	var escala := Basis.from_scale(Vector3.ONE * latido)
	for enjambre: MultiMeshInstance3D in luciernagas:
		var mm := enjambre.multimesh
		var bases: PackedVector3Array = enjambre.get_meta("bases")
		for k in bases.size():
			var base := bases[k]
			mm.set_instance_transform(k, Transform3D(escala, base + Vector3(sin(s * 0.7 + base.x) * 0.3, sin(s * 1.3 + base.z) * 0.2, 0)))


# ---------------------------------------------------------------- Bichos y cachetazos

## Cada 2 bichos seguidos sube el multiplicador de puntos en 1 (x1, x2, x3…).
func multiplicador() -> int:
	return 1 + combo / 2


## BPM del juego a una distancia dada (con el multiplicador de la estampida o el viento).
func _bpm_para(dist: float, mult: float) -> float:
	var b := lerpf(BPM_INICIO, BPM_MAX, clampf(dist / METROS_PARA_BPM_MAX, 0.0, 1.0))
	if mult > 1.0:
		b = minf(b * mult, maxf(ESTAMPIDA_BPM_MAX, b))
	elif mult < 1.0:
		b *= mult  # viento: un poco más lento
	return b


## Multiplicador de ritmo desde el agarre número `c` (contando agarres_total): la
## estampida acelera y el viento frena. Cambia justo en el agarre (antes subía o bajaba
## de a poco durante un balanceo, y los bichos ya planeados quedaban fuera del clap
## cuando la música volvía a doble tiempo al terminar la estampida).
func _mult_en_agarre(c: int) -> float:
	if estampida_desde >= 0 and c >= estampida_desde + ESTAMPIDA_AVISO and c < estampida_hasta:
		return ESTAMPIDA_BPM
	if evento == Evento.VIENTO and c < evento_fin:
		return VIENTO_BPM
	return 1.0


## Pulso del juego ahora mismo (los enteros son los agarres).
func _pulso_juego() -> float:
	return compas + t * bpm / 60.0


## Pulso en que se agarra (o se agarró) la rama i.
func _pulso_agarre(i: int) -> float:
	return compas + roundf(duracion * bpm / 60.0) - 1.0 + (i - actual)


## Tiempos de la música (negras) desde el agarre de la rama actual hasta el pulso
## `hasta`: [[pulso, tiempo, factor], ...]. posmod(tiempo, 4): 0 = tiempo 1 del compás,
## 1 = tiempo 2 (clap), 2 = tiempo 3, 3 = tiempo 4 (clap). A doble tiempo entran dos
## tiempos por agarre; para los balanceos que todavía no empezaron se adivina el BPM
## por la distancia de la rama (igual que hace musica.fijar_factor en cada agarre).
func _tiempos_musica(hasta: float) -> Array:
	var res := []
	var g := _pulso_agarre(actual)
	var tm := roundi(musica.tiempo_en(g))
	var f := musica.factor()
	var m := actual
	while g < hasta and m + 1 < ramas.size():
		for k in f:
			res.append([g + float(k) / f, tm + k, f])
		g += 1.0
		tm += f
		m += 1
		var dist: float = z_inicio - (ramas[m - 1].pos.z + ramas[m].pos.z) * 0.5
		var nf := Musica.factor_de(_bpm_para(maxf(dist, distancia), _mult_en_agarre(agarres_total + m - actual)))
		if nf == 2 and f == 1 and posmod(tm, 2) == 1:
			tm += 1  # al volver a doble tiempo la música saltea un tiempo
		f = nf
	return res


## Decide, unos pulsos antes (con el bicho todavía escondido), en qué claps de la
## música va a haber un bicho para cachetear. Cada 10 a 15 bichos, uno sale en el
## tiempo 3 del compás, fuera del clap.
func _planear_bichos() -> void:
	var hasta := _pulso_agarre(actual) + BICHO_PLAN_ADELANTE
	var tiempos := _tiempos_musica(hasta + 0.01)
	var pulso_de := _pulso_de_tiempo(tiempos)
	for tm in tiempos:
		var p: float = tm[0]
		if p <= planeado_hasta + 0.01 or p > hasta + 0.01:
			continue
		_quizas_bicho(p, tm[1], tm[2], pulso_de)
	planeado_hasta = maxf(planeado_hasta, hasta)


## ¿Va un bicho para cachetear cerca del tiempo `tiempo` de la música (que cae en el
## pulso `p_tiempo`)? Nunca dos cachetazos muy seguidos: así queda "pac, plac, pac".
## Nunca junto con un agarre (no da el tiempo de reacción para elegir entre la flecha y
## A/D): a doble tiempo el clap ya cae en el medio entre dos agarres; a tiempo normal el
## clap cae con el agarre, así que el cachetazo va medio agarre después (en el "y").
func _quizas_bicho(p_tiempo: float, tiempo: int, factor: int, pulso_de: Dictionary) -> void:
	var p := _golpe_en(p_tiempo, factor)
	if p < pulso_arranque + BICHOS_DESDE_RAMA or p - ultimo_golpe < BICHO_SEPARACION:
		return
	var base := _pulso_agarre(actual)
	var j := actual + int(floorf(p - base + 0.001))  # rama de la que cuelga Momo en ese momento
	if j < 1 or j + 1 >= ramas.size():
		return
	if agarres_total + (j - actual) <= sin_bichos_hasta + 1:
		return  # en la estampida y el viento no hay bichos
	if _cerca_de_largo(j):
		return  # ni cerca de un agarre largo: ahí la mano está ocupada sosteniendo
	var en_compas := posmod(tiempo, 4)
	# A doble tiempo el tiempo 3 cae junto con un agarre: el de destiempo espera a que la
	# música vaya a tiempo normal (ahí va en el "y" del 3).
	var destiempo := bichos_para_destiempo <= 0 and factor == 1
	if destiempo:
		if en_compas != 2:
			return  # el de destiempo espera al próximo tiempo 3
	else:
		if en_compas != 1 and en_compas != 3:
			return  # solo en el clap
		var dif := clampf(distancia / METROS_PARA_BPM_MAX, 0.0, 1.0)
		var prob := lerpf(BICHO_PROB_INICIO, BICHO_PROB_MAX, dif)
		if factor == 1:
			prob = 2.0 * prob / (1.0 + prob)  # hay la mitad de claps: misma cantidad de bichos
		if rng.randf() > prob:
			return
	var b := Bicho.new()
	var lado := -1 if rng.randf() < 0.5 else 1
	var tipo := Bicho.Tipo.CALAO if rng.randf() < 0.5 else Bicho.Tipo.LORIS
	if destiempo:
		pass  # el de destiempo es siempre un bicho para cachetear (ni panal ni cocodrilo)
	elif rng.randf() < TRAMPA_PROB:
		tipo = Bicho.Tipo.ABEJAS
	elif distancia >= COCO_DESDE and rng.randf() < COCO_PROB:
		tipo = Bicho.Tipo.COCODRILO
	var pulso_aviso := _pulso_aviso_coco(p, tiempo, factor, pulso_de)
	if tipo == Bicho.Tipo.COCODRILO and pulso_aviso <= _pulso_juego() + 0.25:
		tipo = Bicho.Tipo.CALAO  # no llega a gruñir a tiempo
	# Un solo anillo por lado: si este lado está ocupado probamos el otro, y si no, nada.
	var aviso_nuevo := (p - pulso_aviso) * 60.0 / bpm if tipo == Bicho.Tipo.COCODRILO else _tiempo_aviso()
	if not _lado_libre(p, lado, aviso_nuevo):
		lado = -lado
		if not _lado_libre(p, lado, aviso_nuevo):
			b.free()
			return
	b.armar(tipo, lado)
	b.pulso_golpe = p
	b.pulso_aviso = pulso_aviso
	b.destiempo = destiempo
	var rama: Dictionary = ramas[j]
	rama.nodo.add_child(b)
	# Sale un poco adelante de donde va a estar el cuerpo de Momo en el cachetazo.
	var f := p - (base + (j - actual))
	var m0: float = (ramas[j - 1].pos.z + rama.pos.z) * 0.5
	var m1: float = (rama.pos.z + ramas[j + 1].pos.z) * 0.5
	var z := lerpf(m0, m1, f) - 0.7
	var x := lado * 1.6
	b.position = Vector3(x, Selva.altura(x, z) - 0.1, z - rama.pos.z)
	rama.bicho = b
	ultimo_golpe = p
	if destiempo:
		bichos_para_destiempo = rng.randi_range(DESTIEMPO_MIN, DESTIEMPO_MAX) - 1
	else:
		bichos_para_destiempo -= 1
	if log_ritmo:
		print("bicho planeado: pulso %.1f  tiempo %d del compás%s  (%s)%s" % [p, en_compas + 1, "  DESTIEMPO" if destiempo else "", "doble tiempo" if factor == 2 else "tiempo normal", "  COCODRILO (gruñe en el pulso %.1f)" % pulso_aviso if b.es_coco() else ""])


## {tiempo de la música: pulso del juego} para la lista de _tiempos_musica.
func _pulso_de_tiempo(tiempos: Array) -> Dictionary:
	var res := {}
	for tm in tiempos:
		res[int(tm[1])] = float(tm[0])
	return res


## Pulso del cachetazo para un bicho que va con el tiempo de la música que cae en
## `p_tiempo`: a doble tiempo el mismo (clap, en el medio entre agarres); a tiempo
## normal, medio agarre después (en el "y"), para no chocar con la flecha.
func _golpe_en(p_tiempo: float, factor: int) -> float:
	return p_tiempo if factor == 2 else p_tiempo + 0.5


## Pulso en que gruñe el cocodrilo que se cachetea en el pulso `p` (tiempo `tiempo` de
## la música): el mismo lugar del compás anterior, 4 tiempos antes. A tiempo normal es
## un compás = 4 agarres antes. Si ese tiempo no está en la lista (la música salteó uno
## al cambiar de ritmo), se cuenta con el factor.
func _pulso_aviso_coco(p: float, tiempo: int, factor: int, pulso_de: Dictionary) -> float:
	if factor == 1:
		return p - float(COCO_AVISO_TIEMPOS)
	var antes := tiempo - COCO_AVISO_TIEMPOS
	if pulso_de.has(antes):
		return pulso_de[antes]
	return p - float(COCO_AVISO_TIEMPOS) / factor


## Si el ritmo cambió distinto de lo que se adivinó (el BPM cruzó los 95 antes o
## después, o arrancó una estampida), un bicho todavía escondido podría quedar
## fuera del clap: se saca (nadie lo vio todavía).
func _revisar_bichos_planeados() -> void:
	var hasta := _pulso_agarre(actual) + BICHO_PLAN_ADELANTE + 1.0
	var tiempos := {}
	var lista := _tiempos_musica(hasta)
	var pulso_de := _pulso_de_tiempo(lista)
	# {pulso del cachetazo: [tiempo de la música, factor]} para cada tiempo de la lista.
	for tm in lista:
		tiempos[snappedf(_golpe_en(tm[0], tm[2]), 0.5)] = [tm[1], tm[2]]
	for i in range(actual, ramas.size()):
		var b: Bicho = ramas[i].bicho
		if b == null or b.fase != Bicho.Fase.ESCONDIDO:
			continue
		var clave := snappedf(b.pulso_golpe, 0.5)
		var bien := false
		if tiempos.has(clave):
			var en_compas := posmod(int(tiempos[clave][0]), 4)
			var fac: int = tiempos[clave][1]
			if b.destiempo:
				bien = en_compas == 2 and fac == 1
			else:
				bien = en_compas == 1 or en_compas == 3
		elif b.pulso_golpe > hasta:
			bien = true  # todavía no se puede saber
		if bien and b.es_coco() and tiempos.has(clave):
			# Si el ritmo cambió, el gruñido se vuelve a acomodar al compás anterior.
			b.pulso_aviso = _pulso_aviso_coco(b.pulso_golpe, int(tiempos[clave][0]), tiempos[clave][1], pulso_de)
		if not bien:
			if b.destiempo:
				bichos_para_destiempo = 0  # que salga en el próximo tiempo 3
			b.queue_free()
			ramas[i].bicho = null


## Tiempo (segundos) que falta para el cachetazo del bicho `b`.
func _restante(b: Bicho) -> float:
	return (b.pulso_golpe - _pulso_juego()) * 60.0 / bpm


## Aviso de hojitas: más corto cuanto más lejos llegaste (MECANICAS.md).
func _tiempo_aviso() -> float:
	if distancia < 300.0:
		return 1.5
	if distancia < 800.0:
		return 1.0
	if distancia < 1500.0:
		return 0.6
	return 0.35


## Un solo anillo por lado: el bicho que se cachetea en el pulso `p` del lado `lado`
## no puede empezar a avisar mientras el anillo de un bicho anterior de ese lado siga abierto.
func _lado_libre(p: float, lado: int, aviso_nuevo: float) -> bool:
	var dur := duracion * 0.9  # margen por si el ritmo se acelera
	for j in range(maxi(actual - 1, 0), ramas.size()):
		var b: Bicho = ramas[j].bicho
		if b == null or b.lado != lado or b.resuelto() or b.pulso_golpe >= p:
			continue
		# Anillo nuevo arranca en p·dur − aviso; el viejo termina en su pulso·dur + ventana.
		if (p - b.pulso_golpe) * dur - aviso_nuevo < ventana_bien() + 0.15:
			return false
	return true


func _actualizar_bichos() -> void:
	var aviso := _tiempo_aviso()
	for i in ramas.size():
		var b: Bicho = ramas[i].bicho
		if b == null or b.resuelto():
			continue
		var r := _restante(b)
		# El cocodrilo va al compás: gruñe en el clap del compás anterior y salta del agua
		# un agarre antes del cachetazo.
		var aviso_b := (b.pulso_golpe - b.pulso_aviso) * 60.0 / bpm if b.es_coco() else aviso
		var salida_b := COCO_SALIDA * 60.0 / bpm if b.es_coco() else BICHO_SALIDA * duracion
		if b.actualizar(r, aviso_b, salida_b):
			if log_ritmo and b.es_coco():
				print("GRRR: pulso %.2f (planeado %.1f)  música en el tiempo %.2f del compás" % [_pulso_juego(), b.pulso_aviso, fposmod(musica.tiempo_en(_pulso_juego()), 4.0) + 1.0])
			if b.es_coco():
				musica.efecto("grunido", 0.8, 0.9 * b.lado)  # gruñido corto del lado del cocodrilo
			else:
				musica.efecto("hojas", 0.5, 0.9 * b.lado)  # suena del lado del bicho
		if b.fase == Bicho.Fase.AFUERA:
			if autoplay and r <= 0.0 and not b.es_trampa():
				_cachetazo(b.lado)
			elif r < -ventana_bien():
				if b.es_trampa():
					b.perder()  # dejar pasar el panal está bien: no cuenta como perdido
					_texto("¡bien!", b.punto_golpe(), Color(0.6, 1.0, 0.6))
				elif b.es_coco():
					# ¡ÑAM! en el tiempo siguiente de la música: medio agarre después (a doble
					# tiempo es el tiempo siguiente; a tiempo normal, el agarre que sigue al "y").
					if _pulso_juego() >= b.pulso_golpe + 0.5 - 0.001:
						if log_ritmo:
							print("ÑAM: pulso %.2f  música en el tiempo %.2f del compás" % [_pulso_juego(), fposmod(musica.tiempo_en(_pulso_juego()), 4.0) + 1.0])
						_comido(b)
						return
				else:
					_bicho_perdido(b)


func _bicho_mas_cercano() -> Dictionary:
	var mejor_b: Bicho = null
	var mejor_r := INF
	for i in range(maxi(actual - 1, 0), mini(actual + 3, ramas.size())):
		var b: Bicho = ramas[i].bicho
		if b == null or b.resuelto():
			continue
		var r := _restante(b)
		if absf(r) < absf(mejor_r):
			mejor_b = b
			mejor_r = r
	return {"bicho": mejor_b, "restante": mejor_r}


func _cachetazo(lado: int) -> void:
	var c := _bicho_mas_cercano()
	var b: Bicho = c.bicho
	cachete_t = CACHETE_DURACION
	cachete_lado = lado
	var abajo := momo.global_position + Vector3(1.3 * lado, -1.4, -0.3)
	if b != null and b.es_trampa() and b.lado == lado and absf(c.restante) <= ventana_bien():
		# ¡Cacheteó el panal! Salen las abejas y se pierde el combo.
		cachete_obj = b.punto_golpe()
		b.golpear(momo)
		combo = 0
		musica.efecto("zumbido", 0.6, 0.9 * lado)
		_texto("¡AY! ¡ABEJAS!  Combo perdido", momo.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.2))
	elif b != null and b.lado == lado and absf(c.restante) <= ventana_bien():
		cachete_obj = b.punto_golpe()
		b.golpear()
		combo += 1
		perdidos_seguidos = 0
		# Slap de conga seco al frente + "plop" de mono, afinados a la canción.
		musica.duck()
		var nota := musica.nota_cachetazo()
		sfx.play("slap", pow(2.0, (nota - 57) / 12.0), 0.0)
		sfx.play("cachetazo", 1.0, 3.0)
		var nota_plop := nota + (19 if racha >= RACHA_MEDIA else 12)  # quinta/octava arriba
		get_tree().create_timer(0.05, false).timeout.connect(func(): sfx.play("plop", pow(2.0, (nota_plop - 69) / 12.0), -5.0))
		get_tree().create_timer(0.14, false).timeout.connect(func(): sfx.play("risa", 1.0 + 0.05 * mini(combo, 10), -6.0))
		var perfecto := absf(c.restante) <= ventana_perfecto()
		if log_ritmo:
			var tm := musica.tiempo_en(_pulso_juego())
			print("PLAC: pulso %.2f (planeado %.1f)  música en el tiempo %.2f del compás  %s" % [_pulso_juego(), b.pulso_golpe, fposmod(tm, 4.0) + 1.0, "doble tiempo" if musica.factor() == 2 else "tiempo normal"])
		_texto("¡PLAC!" if not perfecto else "¡SÚPER PLAC!", b.punto_golpe() + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.3))
		# Esmeraldas (la moneda de la tienda): solo se ganan cacheteando bichos.
		var gana := ESMERALDAS_COCO if b.es_coco() else (ESMERALDAS_PERFECTO if perfecto else ESMERALDAS_BICHO)
		if combo % 5 == 0:
			gana += ESMERALDAS_COMBO
		if not autoplay:
			esmeraldas_ganadas += gana
		gemas.append({"pos": b.punto_golpe() + Vector3(0, 0.75, 0), "t": 1.1, "n": gana})
		var risa := "jaja" if combo < 4 else ("jajaja" if combo < 8 else "¡JAJAJAJA!")
		_texto(risa, momo.global_position + Vector3(-0.5 * lado, 0.9, 0), Color(1.0, 1.0, 1.0))
	else:
		# Cachetazo al aire: corta el combo (si no, se podría spamear A/D).
		cachete_obj = abajo
		sfx.play("aire")
		if combo > 0:
			combo = 0
			_texto("¡AL AIRE! Combo perdido", momo.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.45, 0.35))


func _bicho_perdido(b: Bicho) -> void:
	b.perder()
	perdidos_seguidos += 1
	combo = 0
	if perdidos_seguidos >= PERDIDOS_PARA_CASTIGO:
		perdidos_seguidos = 0
		puntaje = maxf(puntaje - CASTIGO_PUNTOS, 0.0)
		_texto("-%d  (3 bichos seguidos)" % int(CASTIGO_PUNTOS), momo.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.35, 0.3))
	else:
		_texto("se escapó", b.punto_golpe(), Color(0.8, 0.8, 0.9))


## Esmeralda que salta del bicho cacheteado y sube con "+N".
func _dibujar_gemas() -> void:
	var fuente := ThemeDB.fallback_font
	for g in gemas:
		if cam.is_position_behind(g.pos):
			continue
		var vida: float = 1.1 - g.t
		# Salta para arriba (rebotito) y después flota.
		var p := cam.unproject_position(g.pos) + Vector2(0, -vida * 20.0 - sin(minf(vida / 0.35, 1.0) * PI) * 8.0)
		var a := clampf(g.t / 0.3, 0.0, 1.0)
		var esc := 5.5 + 3.0 * maxf(0.0, 1.0 - vida / 0.15)  # aparece grande y se acomoda
		_dibujar_gema(hud, p + Vector2(-10, -4), esc, a)
		var txt := "+%d" % g.n
		hud.draw_string_outline(fuente, p + Vector2(-1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0.0, 0.06, 0.02, a))
		hud.draw_string(fuente, p + Vector2(-1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.55, 1.0, 0.65, a))


## Esmeralda pixelada (corte esmeralda: corona chata arriba, punta abajo).
func _dibujar_gema(ci: CanvasItem, c: Vector2, s: float, a: float = 1.0) -> void:
	var pts := PackedVector2Array([Vector2(-1.0, -0.35), Vector2(-0.5, -1.0), Vector2(0.5, -1.0), Vector2(1.0, -0.35), Vector2(0.0, 1.1)])
	var forma := PackedVector2Array()
	for q in pts:
		forma.append(c + q * s)
	ci.draw_colored_polygon(forma, Color(0.1, 0.72, 0.35, a))
	# Facetas: mesa clara arriba, lado oscuro a la derecha.
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.5, -1.0) * s, c + Vector2(0.5, -1.0) * s, c + Vector2(0.3, -0.35) * s, c + Vector2(-0.3, -0.35) * s]), Color(0.55, 1.0, 0.7, a))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.3, -0.35) * s, c + Vector2(1.0, -0.35) * s, c + Vector2(0.0, 1.1) * s]), Color(0.03, 0.45, 0.22, a))
	var cerrada := forma.duplicate()
	cerrada.append(forma[0])
	ci.draw_polyline(cerrada, Color(0.0, 0.08, 0.03, a), maxf(1.0, s * 0.12))
	ci.draw_rect(Rect2(c + Vector2(-0.55, -0.8) * s, Vector2(maxf(1.0, s * 0.2), maxf(1.0, s * 0.2))), Color(1, 1, 1, 0.9 * a))  # brillito


func _texto(texto: String, pos: Vector3, color: Color) -> void:
	textos.append({"texto": texto, "pos": pos, "t": 0.9, "color": color})


func _dibujar_textos() -> void:
	var fuente := ThemeDB.fallback_font
	for tx in textos:
		if cam.is_position_behind(tx.pos):
			continue
		var p := cam.unproject_position(tx.pos) + Vector2(0, -(0.9 - tx.t) * 18.0)
		var col: Color = tx.color
		col.a = clampf(tx.t / 0.3, 0.0, 1.0)
		var ancho := fuente.get_string_size(tx.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		p.x -= ancho * 0.5
		hud.draw_string_outline(fuente, p, tx.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.02, 0.02, 0.08, col.a))
		hud.draw_string(fuente, p, tx.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


## Anillo rojo que se cierra sobre cada bicho que asoma, con la tecla al costado.
func _dibujar_anillos_bichos() -> void:
	var fuente := ThemeDB.fallback_font
	# Si hay dos cocodrilos seguidos, el cartel grande es solo del más cercano.
	var coco_cartel: Bicho = null
	var coco_r := INF
	for i in ramas.size():
		var bc: Bicho = ramas[i].bicho
		if bc != null and bc.es_coco() and (bc.fase == Bicho.Fase.AFUERA or bc.fase == Bicho.Fase.AVISO):
			var rr := _restante(bc)
			if rr < coco_r:
				coco_r = rr
				coco_cartel = bc
	if coco_cartel != null:
		_dibujar_vineta_coco(coco_cartel.lado)
	for i in ramas.size():
		var b: Bicho = ramas[i].bicho
		if b == null or not (b.fase == Bicho.Fase.AFUERA or b.fase == Bicho.Fase.AVISO):
			continue
		if b == coco_cartel:
			# Fijo abajo, del lado del charco: no tapa los anillos de las ramas.
			_dibujar_cartel_coco(fuente, Vector2(pant.x * 0.5 + (pant.x * 0.5 - 55.0) * b.lado, pant.y - 62.0))
		# El círculo del cocodrilo espera: primero solo el gruñido, el cartel y los ojos.
		var aviso_anillo := b.aviso_total
		if b.es_coco():
			aviso_anillo = COCO_ANILLO_RAMAS * 60.0 / bpm
			if _restante(b) > aviso_anillo:
				continue
		var pos := b.punto_golpe()
		if cam.is_position_behind(pos):
			continue
		var real := cam.unproject_position(pos)
		# Si el bicho queda fuera de la pantalla, el anillo se pega al borde con una flecha.
		var centro := Vector2(clampf(real.x, 40.0, pant.x - 40.0), clampf(real.y, 40.0, pant.y - 40.0))
		var rojo := Color(1.0, 0.25, 0.2)
		if b.es_coco():
			rojo = COCO_VERDE
		if centro.distance_to(real) > 1.0:
			var dir := (real - centro).normalized()
			var punta := centro + dir * 44.0
			var lado_f := Vector2(-dir.y, dir.x) * 7.0
			hud.draw_colored_polygon(PackedVector2Array([punta, punta - dir * 11.0 + lado_f, punta - dir * 11.0 - lado_f]), rojo)
		# El anillo arranca con el aviso de hojas y se cierra en el momento del cachetazo.
		var r := clampf(1.0 - _restante(b) / aviso_anillo, 0.0, 1.0)
		var radio := lerpf(34.0, 5.0, r)
		hud.draw_arc(centro, 5.0, 0.0, TAU, 16, Color.WHITE, 1.0)
		if b.es_trampa():
			# Trampa: anillo a rayas amarillas y negras, y "NO" en vez de la tecla.
			for k in 12:
				var col := Color(1.0, 0.85, 0.1) if k % 2 == 0 else Color(0.05, 0.05, 0.05)
				hud.draw_arc(centro, radio, TAU * k / 12.0, TAU * (k + 1) / 12.0, 4, col, 3.0)
			var np := centro + Vector2(16.0 * b.lado - 8.0, 4.0)
			hud.draw_string_outline(fuente, np, "NO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.02, 0.02, 0.08))
			hud.draw_string(fuente, np, "NO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.85, 0.1))
			continue
		if b.es_coco():
			# Anillo grueso que titila y cartel arriba: no se puede pasar por alto.
			# Anillo verde intenso con borde rojo que destella (choque de peligro).
			var titila := 0.25 + 0.75 * _golpe_de_tiempo()  # destella con cada tiempo de la música
			hud.draw_arc(centro, radio + 2.5, 0.0, TAU, 20, Color(COCO_ROJO, titila), 2.0)
			hud.draw_arc(centro, radio, 0.0, TAU, 20, COCO_VERDE, 3.0)
		else:
			hud.draw_arc(centro, radio, 0.0, TAU, 20, rojo, 2.0)
		if tactil.activo:  # flechita para abajo: se cachetea tocando abajo
			var fp := centro + Vector2(19.0 * b.lado, 0.0)
			hud.draw_colored_polygon(PackedVector2Array([fp + Vector2(-7, -5), fp + Vector2(7, -5), fp + Vector2(0, 7)]), Color(0.02, 0.02, 0.08))
			hud.draw_colored_polygon(PackedVector2Array([fp + Vector2(-5, -4), fp + Vector2(5, -4), fp + Vector2(0, 5)]), rojo)
			continue
		var letra := "A" if b.lado < 0 else "D"
		var lp := centro + Vector2(16.0 * b.lado - 4.0, 4.0)
		hud.draw_string_outline(fuente, lp, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.02, 0.02, 0.08))
		hud.draw_string(fuente, lp, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, rojo)


const COCO_VERDE := Color(0.45, 1.0, 0.35)  # #73FF59
const COCO_ROJO := Color(1.0, 0.25, 0.2)  # #FF4033
const COCO_AMARILLO := Color(0.98, 0.82, 0.2)  # #FAD133


## Cartel "¡COCO!" de peligro: caja negra con borde amarillo, dientes en zigzag
## arriba y abajo (una mandíbula), texto que alterna verde/rojo, tiembla y late.
func _dibujar_cartel_coco(fuente: Font, c: Vector2) -> void:
	var ms := Time.get_ticks_msec()
	var late := _golpe_de_tiempo()  # late con cada tiempo de la música
	c += Vector2(sin(ms / 23.0), cos(ms / 31.0)) * 1.2  # temblor leve
	c.x = clampf(c.x, 30.0, pant.x - 30.0)
	c.y = clampf(c.y, 22.0, pant.y - 20.0)
	var ancho := 46.0 + 4.0 * late
	var alto := 15.0
	var caja := Rect2(c - Vector2(ancho, alto) * 0.5, Vector2(ancho, alto))
	hud.draw_rect(caja.grow(2.0), Color(0.02, 0.02, 0.02))
	hud.draw_rect(caja, Color(0.08, 0.05, 0.03))
	hud.draw_rect(caja, COCO_AMARILLO, false, 1.0)
	# Mandíbula: dientes blancos que muerden hacia el cartel, arriba y abajo.
	var n := 6
	var paso := caja.size.x / n
	var diente := 4.0 + 2.0 * late
	for k in n:
		var x0 := caja.position.x + paso * k
		var arriba := PackedVector2Array([Vector2(x0, caja.position.y - 2.0), Vector2(x0 + paso, caja.position.y - 2.0), Vector2(x0 + paso * 0.5, caja.position.y - 2.0 - diente)])
		var abajo := PackedVector2Array([Vector2(x0, caja.end.y + 2.0), Vector2(x0 + paso, caja.end.y + 2.0), Vector2(x0 + paso * 0.5, caja.end.y + 2.0 + diente)])
		for tri in [arriba, abajo]:
			hud.draw_colored_polygon(tri, Color(0.97, 0.95, 0.85))
			hud.draw_polyline(PackedVector2Array([tri[0], tri[2], tri[1]]), Color(0.02, 0.02, 0.02), 1.0)
	var col := COCO_VERDE if posmod(floori(musica.tiempo_en(_pulso_juego())), 2) == 0 else COCO_ROJO  # cambia en cada tiempo
	var tam := 10 + int(late * 1.5)
	var tp := Vector2(c.x - 18.0, c.y + 4.0)
	hud.draw_string_outline(fuente, tp, "¡COCO!", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.02, 0.02, 0.02))
	hud.draw_string(fuente, tp, "¡COCO!", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


## 1 justo en cada tiempo de la música y se apaga rápido hasta el siguiente (para que
## lo del cocodrilo titile al compás).
func _golpe_de_tiempo() -> float:
	var fase := fposmod(musica.tiempo_en(_pulso_juego()), 1.0)
	return pow(1.0 - fase, 2.0)


## Brillo rojo abajo, del lado del charco por donde sale el cocodrilo.
func _dibujar_vineta_coco(lado: int) -> void:
	var a := 0.32 + 0.22 * _golpe_de_tiempo()
	var x0 := 0.0 if lado < 0 else pant.x * 0.5 + 10.0
	var x1 := pant.x * 0.5 - 10.0 if lado < 0 else pant.x
	var borde := x0 if lado < 0 else x1
	var lejos := x1 if lado < 0 else x0
	var y := pant.y
	var rojo := Color(1.0, 0.15, 0.1, a)
	var nada := Color(1.0, 0.15, 0.1, 0.0)
	hud.draw_polygon(PackedVector2Array([Vector2(borde, y), Vector2(lejos, y), Vector2(lejos, y - 65.0), Vector2(borde, y - 90.0)]),
		PackedColorArray([rojo, nada, nada, nada]))
	hud.draw_polygon(PackedVector2Array([Vector2(borde, y), Vector2(lejos, y), Vector2(borde, y - 90.0)]),
		PackedColorArray([rojo, rojo * Color(1, 1, 1, 0.4), nada]))


## Etapas de la banana de racha (más espaciadas que las de la música).
const BANANA_ETAPAS := [5, 10, 20, 35]  # brillante, dorada, en llamas, legendaria


func _etapa_banana() -> int:
	var e := 0
	for u in BANANA_ETAPAS:
		if racha >= u:
			e += 1
	return e


## Ritmo de Tambores: hojas que tapan el anillo de la rama (se mueven con el viento
## y dejan ver solo pedacitos): hay que guiarse por el tambor.
func _dibujar_hojas_tapan(c: Vector2) -> void:
	var ms := Time.get_ticks_msec() / 1000.0
	for k in 11:
		var a := TAU * k / 11.0 + 0.35 * sin(ms * 1.3 + k)
		var d := 6.0 + 9.0 * float(k % 3)
		var p := c + Vector2(cos(a), sin(a)) * d * 0.8
		var ang := a + 0.6 * sin(ms * 2.0 + k * 1.7)
		var largo := 26.0 + 5.0 * float(k % 2)
		var ancho := 10.0
		var dir := Vector2(cos(ang), sin(ang))
		var n := Vector2(-dir.y, dir.x)
		var hoja := PackedVector2Array([
			p - dir * largo * 0.5, p - dir * largo * 0.15 + n * ancho, p + dir * largo * 0.25 + n * ancho * 0.8,
			p + dir * largo * 0.5, p + dir * largo * 0.25 - n * ancho * 0.8, p - dir * largo * 0.15 - n * ancho])
		var verde := Color(0.12, 0.38 + 0.08 * float(k % 3), 0.12)
		hud.draw_colored_polygon(hoja, verde)
		hud.draw_line(p - dir * largo * 0.45, p + dir * largo * 0.45, Color(0.25, 0.55, 0.2), 1.0)  # nervio


## Cartel grande al centro cuando se invierten los controles.
func _dibujar_cartel_invertido() -> void:
	if cartel_invertido_t <= 0.0:
		return
	var fuente := ThemeDB.fallback_font
	var a := clampf(cartel_invertido_t / 0.4, 0.0, 1.0)
	var late := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 70.0)
	var caja := Rect2(Vector2(60, 150), Vector2(200, 50))  # abajo: no tapa los anillos
	hud.draw_rect(caja.grow(2.0), Color(0.0, 0.0, 0.0, 0.75 * a))
	hud.draw_rect(caja, Color(0.05, 0.25, 0.22, 0.85 * a))
	hud.draw_rect(caja, Color(0.7, 1.0, 0.9, a), false, 2.0)
	var tam := int(16 * late)
	for fila in [["¡CONTROLES", 170.0], ["INVERTIDOS!", 190.0]]:
		var txt: String = fila[0]
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var pos := Vector2(160.0 - w * 0.5, fila[1])
		hud.draw_string_outline(fuente, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, a))
		hud.draw_string(fuente, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.75, 1.0, 0.9, a))


## Íconos de evento abajo al centro: flechas cruzadas (viento, controles al revés)
## y tambor (Ritmo de Tambores, también durante el aviso).
func _dibujar_iconos_evento() -> void:
	var c := Vector2(160.0, 222.0)
	var late := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
	if evento == Evento.VIENTO:
		var col := Color(0.7, 1.0, 0.9, late) if controles_invertidos() else Color(0.7, 1.0, 0.9, 0.45)
		hud.draw_rect(Rect2(c - Vector2(16, 10), Vector2(32, 20)), Color(0.02, 0.05, 0.05, 0.7))
		for k in [-1.0, 1.0]:
			var a := c + Vector2(-10, -5.0 * k)
			var bb := c + Vector2(10, 5.0 * k)
			hud.draw_line(a, bb, col, 2.0)
			# Puntas en los dos extremos (↔ cruzadas).
			var d := (bb - a).normalized()
			var n := Vector2(-d.y, d.x)
			hud.draw_colored_polygon(PackedVector2Array([bb + d * 2.0, bb - d * 4.0 + n * 3.0, bb - d * 4.0 - n * 3.0]), col)
			hud.draw_colored_polygon(PackedVector2Array([a - d * 2.0, a + d * 4.0 + n * 3.0, a + d * 4.0 - n * 3.0]), col)
	elif evento == Evento.LARGO or largo_desde >= 0:
		# Nota larga: barra con un círculo en cada punta.
		hud.draw_rect(Rect2(c - Vector2(16, 10), Vector2(32, 20)), Color(0.02, 0.05, 0.05, 0.7))
		var col_l := Color(0.6, 1.0, 0.85, late)
		hud.draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), col_l, 4.0)
		hud.draw_circle(c + Vector2(-9, 0), 4.0, col_l)
		hud.draw_arc(c + Vector2(9, 0), 4.0, 0.0, TAU, 12, col_l, 1.5)
	elif evento == Evento.TAMBORES or tambores_desde >= 0:
		var golpe := exp(-fposmod(pulso, 1.0) * 6.0) if estado == Estado.BALANCEO else 0.0
		var s := 1.0 + 0.25 * golpe
		hud.draw_rect(Rect2(c - Vector2(16, 12), Vector2(32, 24)), Color(0.05, 0.02, 0.0, 0.7))
		var cuerpo := Rect2(c + Vector2(-9, -3) * s, Vector2(18, 11) * s)
		hud.draw_rect(cuerpo, Color(0.75, 0.3, 0.15))
		for k in 4:
			var x := cuerpo.position.x + cuerpo.size.x * (k + 0.5) / 4.0
			hud.draw_line(Vector2(x, cuerpo.position.y), Vector2(x + 3, cuerpo.end.y), Color(1.0, 0.85, 0.5), 1.0)
		# Parche de arriba (elipse aplastada).
		var parche := PackedVector2Array()
		for k in 12:
			var a := TAU * k / 12.0
			parche.append(c + Vector2(cos(a) * 9.0, -3.0 + sin(a) * 3.0) * s)
		hud.draw_colored_polygon(parche, Color(0.95, 0.9, 0.75))
		hud.draw_line(c + Vector2(4, -12) * s, c + Vector2(1, -4) * s, Color(0.6, 0.4, 0.2), 2.0)  # baqueta


## Contador de esmeraldas (monedas) arriba a la derecha: esmeralda grande con el
## número adentro, con borde negro grueso.
func _dibujar_contador_esmeraldas() -> void:
	var fuente := ThemeDB.fallback_font
	var c := Vector2(282.0, 22.0)
	_dibujar_gema(hud, c + Vector2(0, -2), 17.0)
	# Destello que titila.
	var br := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
	hud.draw_line(c + Vector2(-13, -17), c + Vector2(-13, -11), Color(1, 1, 1, br), 1.0)
	hud.draw_line(c + Vector2(-16, -14), c + Vector2(-10, -14), Color(1, 1, 1, br), 1.0)
	var num := str(esmeraldas)
	var tam := 13
	var w := fuente.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var np := Vector2(c.x - w * 0.5, c.y + 4.0)
	hud.draw_string_outline(fuente, np, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0.02, 0.02, 0.02))
	hud.draw_string(fuente, np, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)


## Número de versión, chiquito abajo a la izquierda (a la derecha está la ruedita).
func _dibujar_version() -> void:
	var fuente := ThemeDB.fallback_font
	var txt := "v" + VERSION
	var p := Vector2(4.0, 235.0)
	hud.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0.02, 0.02, 0.08))
	hud.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.7))


## Aviso abajo en el menú: "APRETÁ T PARA ABRIR LA TIENDA", con brillo suave.
func _dibujar_aviso_tienda() -> void:
	var fuente := ThemeDB.fallback_font
	var txt := "APRETÁ T PARA ABRIR LA TIENDA"
	var tam := 10
	var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := Vector2(160.0 - w * 0.5, 226.0)
	var brillo := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 260.0)
	hud.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.02, 0.02, 0.02))
	hud.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1.0, 0.9, 0.3).lerp(Color.WHITE, brillo - 0.65))
	hud.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1.0, 0.95, 0.6, (brillo - 0.65) * 1.5))


func _abrir_tienda(abrir: bool) -> void:
	tienda_abierta = abrir
	tienda.abrir(abrir)
	lbl_centro.visible = not abrir
	btn_ruedita.visible = not abrir


## La racha es una banana pixelada que evoluciona:
## 0-4 apagada · 5-9 brillante · 10-19 dorada con destellos · 20-34 en llamas ·
## 35+ legendaria (blanca-dorada con chispas de colores). Cada agarre hace un "pop"
## con chispitas; al subir de etapa, un estallido más grande.
func _dibujar_banana() -> void:
	var fuente := ThemeDB.fallback_font
	var ms := Time.get_ticks_msec()
	var etapa := _etapa_banana()
	var c := Vector2(292.0, 30.0)
	var bombo := exp(-fposmod(pulso, 1.0) * 6.0)
	var pop := sin(PI * banana_salto)  # 0..1 justo después de sumar
	var escala := 1.0 + 0.25 * pop * (0.4 + 0.2 * etapa)
	var relleno := Color(0.78, 0.72, 0.42)  # apagada
	var borde := Color(0.3, 0.24, 0.1)
	var grosor := 1.0
	match etapa:
		1:
			relleno = Color(1.0, 0.92, 0.25)
			borde = Color(0.02, 0.02, 0.02)
			grosor = 2.0
		2:
			relleno = Color(1.0, 0.78, 0.12).lerp(Color(1.0, 0.95, 0.5), 0.4 * bombo)
			borde = Color(0.05, 0.03, 0.0)
			grosor = 2.0
			escala += 0.12 * bombo
		3:
			relleno = Color(1.0, 0.42, 0.1).lerp(Color(1.0, 0.18, 0.08), 0.5 + 0.5 * sin(ms / 40.0))
			borde = Color(1.0, 0.9, 0.2) if (ms / 70) % 2 == 0 else Color(0.05, 0.02, 0.0)
			grosor = 2.0
			escala += 0.15 + 0.12 * bombo
			c += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		4:
			relleno = Color(1.0, 1.0, 0.85).lerp(Color(1.0, 0.85, 0.3), 0.5 + 0.5 * sin(ms / 60.0))
			borde = Color.from_hsv(fposmod(ms / 900.0, 1.0), 0.8, 1.0)
			grosor = 2.0
			escala += 0.22 + 0.15 * bombo
			c += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	c.y -= 6.0 * pop
	c.x += sin(banana_sacudon * 40.0) * 3.0 * banana_sacudon
	# Halo que late con el bombo (desde dorada).
	if etapa >= 2:
		var halo := Color(1.0, 0.85, 0.3) if etapa == 2 else (Color(1.0, 0.4, 0.1) if etapa == 3 else Color(1.0, 1.0, 0.9))
		for k in 3:
			hud.draw_circle(c + Vector2(0, -3), (14.0 + 4.0 * k + 3.0 * bombo) * escala, Color(halo, 0.10 - 0.03 * k))
	# Medialuna: arco de afuera y arco de adentro.
	var afuera := PackedVector2Array()
	var adentro := PackedVector2Array()
	for k in 9:
		var a := lerpf(0.12, 0.88, k / 8.0) * PI
		afuera.append(c + Vector2(cos(a) * 15.0, sin(a) * 12.0 - 8.0) * escala)
	for k in 9:
		var a := lerpf(0.88, 0.12, k / 8.0) * PI
		adentro.append(c + Vector2(cos(a) * 13.0, sin(a) * 7.0 - 9.0) * escala)
	var forma := afuera + adentro
	hud.draw_colored_polygon(forma, relleno)
	# Llamitas arriba (en llamas y legendaria).
	if etapa >= 3:
		for k in 5:
			var bx := c.x + (-12.0 + 6.0 * k) * escala
			var alto := 7.0 + 4.0 * sin(ms / 50.0 + k * 1.7) + 3.0 * bombo
			var col := Color(1.0, 0.6 + 0.3 * (k % 2), 0.1, 0.9) if etapa == 3 else Color.from_hsv(fposmod(ms / 700.0 + k * 0.2, 1.0), 0.6, 1.0, 0.9)
			hud.draw_colored_polygon(PackedVector2Array([Vector2(bx - 3, c.y - 7), Vector2(bx + 3, c.y - 7), Vector2(bx, c.y - 7 - alto)]), col)
	var cerrada := forma.duplicate()
	cerrada.append(forma[0])
	hud.draw_polyline(cerrada, borde, grosor)
	hud.draw_rect(Rect2(afuera[0] - Vector2(1, 3), Vector2(3, 3)), Color(0.35, 0.22, 0.08))
	hud.draw_rect(Rect2(afuera[8] - Vector2(2, 2), Vector2(2, 2)), Color(0.25, 0.16, 0.06))
	if etapa >= 1:
		# Brillito de la cáscara que recorre la banana.
		var u := fposmod(ms / 700.0, 1.0)
		var bp := c + Vector2(lerpf(-9.0, 7.0, u), 1.0 + 2.0 * sin(PI * u)) * escala
		hud.draw_line(bp - Vector2(3, 0), bp + Vector2(3, 0), Color(1, 1, 0.9, 0.95), 1.0)
		hud.draw_rect(Rect2(bp - Vector2(0.5, 1.5), Vector2(1, 3)), Color(1, 1, 1, 0.9))
	if etapa >= 2:
		# Destellos en cruz que giran alrededor; más y más grandes con cada etapa.
		var n := 4 + 2 * (etapa - 2)
		for k in n:
			var a := ms / (400.0 - 60.0 * etapa) + k * TAU / n
			var sp := c + Vector2(cos(a) * 21.0, sin(a) * 15.0 - 2.0) * escala
			var l := 2.0 + 1.5 * bombo + 0.5 * etapa * (0.5 + 0.5 * sin(ms / 80.0 + k))
			var col := Color(1, 1, 0.7) if etapa < 4 else Color.from_hsv(fposmod(k / float(n) + ms / 1500.0, 1.0), 0.5, 1.0)
			hud.draw_line(sp - Vector2(l, 0), sp + Vector2(l, 0), col, 1.0)
			hud.draw_line(sp - Vector2(0, l), sp + Vector2(0, l), col, 1.0)
	if pop > 0.0 and etapa >= 1:
		# "Pop" de chispitas al sumar: salen del centro y se abren.
		var abre := 1.0 - banana_salto
		var n2 := 6 + 2 * etapa
		for k in n2:
			var a := k * TAU / n2 + 0.3
			var sp := c + Vector2(cos(a), sin(a) * 0.8) * (8.0 + 22.0 * abre) * escala
			hud.draw_rect(Rect2(sp, Vector2(2, 2)), Color(1.0, 0.95, 0.5, banana_salto))
	var num := str(racha)
	var tam: int = [11, 12, 12, 13, 14][etapa] + int(3.0 * pop)
	var col_num: Color = [Color(1, 1, 1), Color(1.0, 0.95, 0.4), Color(1.0, 0.85, 0.25), Color(1.0, 0.5, 0.15), Color.from_hsv(fposmod(ms / 900.0, 1.0), 0.35, 1.0)][etapa]
	var np := Vector2(c.x - 24.0 - 6.0 * num.length(), 34.0)
	hud.draw_string_outline(fuente, np, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.02, 0.02, 0.05))
	hud.draw_string(fuente, np, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col_num)


# ---------------------------------------------------------------- HUD

func _crear_hud() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_dibujar_hud)
	capa.add_child(hud)

	destello = ColorRect.new()
	destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	destello.color = Color(1, 1, 1, 0)
	hud.add_child(destello)
	# Cartel de madera roto, con una liana, detrás de los puntos.
	var cartel := Control.new()
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel.size = Vector2(100, 44)
	cartel.draw.connect(_dibujar_cartel.bind(cartel))
	hud.add_child(cartel)
	lbl_dist = _label(Vector2(9, 5), HORIZONTAL_ALIGNMENT_LEFT, 12)
	lbl_metros = _label(Vector2(9, 20), HORIZONTAL_ALIGNMENT_LEFT, 9)
	lbl_metros.label_settings.font_color = Color(1.0, 0.92, 0.7)
	lbl_combo = _label(Vector2(6, 48), HORIZONTAL_ALIGNMENT_RIGHT, 10)
	lbl_centro = _label(Vector2(0, 60), HORIZONTAL_ALIGNMENT_CENTER, 12)
	lbl_feedback = _label(Vector2(0, 34), HORIZONTAL_ALIGNMENT_CENTER, 12)


## Ruedita abajo a la derecha: abre el panel para ajustar el volumen.
## Solo se ve antes de arrancar y cuando perdés (nunca mientras jugás).
func _crear_ruedita() -> void:
	var capa := hud.get_parent()
	var tema := Theme.new()
	tema.default_font_size = 9
	btn_ruedita = Button.new()
	btn_ruedita.flat = true
	btn_ruedita.focus_mode = Control.FOCUS_NONE
	btn_ruedita.position = Vector2(296, 216)
	btn_ruedita.size = Vector2(20, 20)
	btn_ruedita.tooltip_text = "Sonido (Esc)"
	btn_ruedita.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_ruedita.draw.connect(_dibujar_ruedita)
	btn_ruedita.pressed.connect(func(): _abrir_sonido(not panel_sonido.visible))
	capa.add_child(btn_ruedita)

	panel_sonido = PanelContainer.new()
	panel_sonido.theme = tema
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.03, 0.06, 0.05, 0.9)
	fondo.border_color = Color(0.98, 0.82, 0.2)
	fondo.set_border_width_all(1)
	fondo.set_content_margin_all(8)
	panel_sonido.add_theme_stylebox_override("panel", fondo)
	panel_sonido.position = Vector2(80, 70)
	panel_sonido.custom_minimum_size = Vector2(160, 0)
	panel_sonido.visible = false
	capa.add_child(panel_sonido)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	panel_sonido.add_child(caja)
	var titulo := Label.new()
	titulo.text = "SONIDO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", Color(0.98, 0.82, 0.2))
	caja.add_child(titulo)
	slider_musica = _fila_volumen(caja, "Música")
	slider_efectos = _fila_volumen(caja, "Efectos")
	slider_musica.value_changed.connect(func(v: float):
		musica.vol_musica = v
		_guardar_ajustes())
	slider_efectos.value_changed.connect(func(v: float):
		sfx.volumen = v
		musica.vol_efectos = v
		sfx.play("conga")  # para escuchar cómo queda
		_guardar_ajustes())
	lbl_record_panel = Label.new()
	lbl_record_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(lbl_record_panel)
	var listo := Button.new()
	listo.text = "Listo"
	listo.pressed.connect(func(): _abrir_sonido(false))
	caja.add_child(listo)


func _fila_volumen(caja: VBoxContainer, nombre: String) -> HSlider:
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	var l := Label.new()
	l.text = nombre
	l.custom_minimum_size = Vector2(44, 0)
	fila.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = 1.0
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(sl)
	return sl


func _abrir_sonido(abrir: bool) -> void:
	if panel_sonido == null:
		return
	panel_sonido.visible = abrir
	lbl_centro.visible = not abrir
	if abrir:
		lbl_record_panel.text = "Récord: %d pts  (%d m)" % [int(mejor), int(mejor_distancia)]
		slider_musica.grab_focus()
	else:
		var foco := get_viewport().gui_get_focus_owner()
		if foco:
			foco.release_focus()


func _dibujar_ruedita() -> void:
	var c := btn_ruedita.size * 0.5
	var color := Color(0.98, 0.82, 0.2) if not panel_sonido.visible else Color.WHITE
	var puntos := PackedVector2Array()
	for i in 32:
		var ang := TAU * i / 32.0
		var diente := 1.0 if (i / 2) % 2 == 0 else 0.0  # 8 dientes
		puntos.append(c + Vector2.from_angle(ang) * lerpf(5.5, 8.0, diente))
	btn_ruedita.draw_colored_polygon(puntos, Color(0.02, 0.02, 0.08))
	var borde := PackedVector2Array()
	for i in 32:
		var ang := TAU * i / 32.0
		var diente := 1.0 if (i / 2) % 2 == 0 else 0.0
		borde.append(c + Vector2.from_angle(ang) * lerpf(4.5, 7.0, diente))
	btn_ruedita.draw_colored_polygon(borde, color)
	btn_ruedita.draw_circle(c, 2.3, Color(0.02, 0.02, 0.08))


func _cargar_ajustes() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://ajustes.cfg") == OK:
		slider_musica.set_value_no_signal(cf.get_value("sonido", "musica", 1.0))
		slider_efectos.set_value_no_signal(cf.get_value("sonido", "efectos", 1.0))
	musica.vol_musica = slider_musica.value
	musica.vol_efectos = slider_efectos.value
	sfx.volumen = slider_efectos.value


func _guardar_ajustes() -> void:
	var cf := ConfigFile.new()
	cf.set_value("sonido", "musica", slider_musica.value)
	cf.set_value("sonido", "efectos", slider_efectos.value)
	cf.save("user://ajustes.cfg")


## Tabla de madera rota (esquina partida abajo a la derecha), con vetas, dos clavos
## y una liana que la cruza y cuelga con hojitas. Pixelada, como el resto del HUD.
func _dibujar_cartel(c: Control) -> void:
	var madera := Color(0.47, 0.29, 0.14)
	var oscura := Color(0.27, 0.15, 0.07)
	var clara := Color(0.6, 0.4, 0.2)
	var tabla := PackedVector2Array([
		Vector2(3, 3), Vector2(80, 2), Vector2(83, 10), Vector2(81, 22),
		Vector2(76, 25), Vector2(78, 29), Vector2(71, 33), Vector2(64, 31),  # parte rota
		Vector2(58, 36), Vector2(4, 35), Vector2(2, 20)])
	var borde := PackedVector2Array()
	for v in tabla:
		borde.append(v + (v - Vector2(42, 19)).normalized() * 1.5)
	c.draw_colored_polygon(borde, oscura)
	c.draw_colored_polygon(tabla, madera)
	# Tres tablones de tonos un poco distintos, separados por juntas oscuras.
	var tonos := [Color(0.5, 0.31, 0.15), Color(0.44, 0.27, 0.13), Color(0.49, 0.3, 0.16)]
	var juntas := [3, 13, 24, 36]
	for k in 3:
		var y0: int = juntas[k] + 1
		var y1: int = juntas[k + 1]
		var ancho := 79 if k < 2 else 56
		c.draw_rect(Rect2(4, y0, ancho, y1 - y0), tonos[k])
		c.draw_line(Vector2(4, y0), Vector2(4 + ancho, y0), clara, 1.0)  # canto con luz
		# Vetas cortas y nudos en cada tablón.
		var r := RandomNumberGenerator.new()
		r.seed = 31 + k
		for v in 5:
			var vx := r.randf_range(6, ancho - 10)
			var vy := r.randf_range(y0 + 2, y1 - 2)
			c.draw_line(Vector2(vx, vy).floor(), Vector2(vx + r.randf_range(8, 18), vy + r.randf_range(-1, 1)).floor(), oscura * Color(1, 1, 1, 0.7), 1.0)
		var nudo := Vector2(r.randf_range(20, ancho - 6), (y0 + y1) / 2.0).floor()
		c.draw_rect(Rect2(nudo, Vector2(3, 2)), oscura)
		c.draw_rect(Rect2(nudo + Vector2(-1, 0), Vector2(1, 2)), clara)
	for y in [13, 24]:
		c.draw_line(Vector2(3, y), Vector2(81, y + (1 if y == 24 else 0)), oscura, 2.0)
	# Grietas de la madera.
	c.draw_polyline(PackedVector2Array([Vector2(30, 14), Vector2(34, 18), Vector2(33, 21)]), oscura, 1.0)
	c.draw_polyline(PackedVector2Array([Vector2(48, 36), Vector2(50, 31), Vector2(47, 28)]), oscura, 1.0)
	# Grieta de la rotura.
	c.draw_polyline(PackedVector2Array([Vector2(71, 33), Vector2(68, 27), Vector2(72, 22), Vector2(69, 16)]), oscura, 1.0)
	# Clavos.
	for p in [Vector2(7, 8), Vector2(76, 7)]:
		c.draw_rect(Rect2(p, Vector2(2, 2)), Color(0.75, 0.75, 0.7))
	# Liana: cruza la tabla en diagonal, cuelga por la izquierda y tiene hojitas.
	var verde := Color(0.25, 0.6, 0.2)
	var verde_osc := Color(0.12, 0.35, 0.1)
	var liana := PackedVector2Array([Vector2(0, 4), Vector2(20, 8), Vector2(44, 5), Vector2(62, 9), Vector2(92, 2)])
	c.draw_polyline(liana, verde_osc, 3.0)
	c.draw_polyline(liana, verde, 1.0)
	var cuelga := PackedVector2Array([Vector2(3, 3), Vector2(1, 14), Vector2(3, 26), Vector2(1, 40)])
	c.draw_polyline(cuelga, verde_osc, 3.0)
	c.draw_polyline(cuelga, verde, 1.0)
	for h in [[Vector2(20, 8), 1.0], [Vector2(54, 7), -1.0], [Vector2(2, 18), 1.0], [Vector2(2, 34), -1.0]]:
		var p: Vector2 = h[0]
		var sx: float = h[1]
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(5 * sx, -3), p + Vector2(7 * sx, 1)]), verde)


func _label(pos: Vector2, align: HorizontalAlignment, size: int) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.outline_size = 3
	ls.outline_color = Color(0.02, 0.02, 0.08)
	l.label_settings = ls
	l.horizontal_alignment = align
	l.position = pos
	l.size = Vector2(320 - pos.x * 2.0 if pos.x > 0 else 320, 20)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud.add_child(l)
	return l


## Los carteles largos (eventos) no se pisan con un PERFECTO/BIEN durante 1,2 s.
func _feedback(texto: String, color: Color, dur := 0.6, menor := false) -> void:
	if menor and cartel_t > 0.0:
		return
	cartel_t = 1.2 if dur >= 1.5 else 0.0
	lbl_feedback.text = texto
	lbl_feedback.modulate = color
	feedback_t = dur


func _actualizar_hud(delta: float) -> void:
	lbl_dist.text = "%d pts" % int(puntaje)
	lbl_metros.text = "%d m" % int(distancia)
	lbl_combo.text = ("Combo %d  x%d" % [combo, multiplicador()]) if combo > 0 else ""
	if not textos.is_empty():
		for tx in textos:
			tx.t -= delta
		textos = textos.filter(func(tx): return tx.t > 0.0)
	if not gemas.is_empty():
		for g in gemas:
			g.t -= delta
		gemas = gemas.filter(func(g): return g.t > 0.0)
	feedback_t = maxf(feedback_t - delta, 0.0)
	cartel_t = maxf(cartel_t - delta, 0.0)
	cartel_invertido_t = maxf(cartel_invertido_t - delta, 0.0)
	lbl_feedback.modulate.a = clampf(feedback_t / 0.3, 0.0, 1.0)
	hud.queue_redraw()
	if ranking_abierto:
		panel_ranking.queue_redraw()


## Brillito del PERFECTO: anillo que se abre rápido y chispitas pixeladas hacia afuera.
func _dibujar_brillito() -> void:
	var k := 1.0 - brillo_t / BRILLO_DURACION
	var c := cam.unproject_position(brillo_pos).floor()
	var col := Color(1.0, 0.92, 0.45).lerp(Color(1.0, 0.55, 0.15), (brillo_escala - 1.0) / 0.6)
	col.a = 1.0 - k
	var e := brillo_escala
	hud.draw_arc(c, lerpf(3.0, 13.0 * e, k), 0.0, TAU, 14, Color(1, 1, 1, col.a), 2.0)
	hud.draw_arc(c, lerpf(2.0, 10.0 * e, k), 0.0, TAU, 12, col, 1.0)
	var n := 6 if e > 1.0 else 5
	for i in n:
		var dir := Vector2.from_angle(TAU * i / n + 0.4)
		var pos := (c + dir * lerpf(4.0, 18.0 * e, k)).floor()
		hud.draw_rect(Rect2(pos, Vector2(2, 2)), col)


## Líneas de velocidad tipo anime/PS1 en los bordes, en cada PERFECTO del frenesí.
func _dibujar_lineas_velocidad() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = agarres_total
	var centro := pant * 0.5
	var col := Color(1.0, 0.97, 0.85, 0.7 * lineas)
	for i in 18:
		var ang := TAU * (i + r.randf() * 0.6) / 18.0
		var dir := Vector2.from_angle(ang)
		# Punto en el borde de la pantalla en esa dirección.
		var k := minf(centro.x / maxf(absf(dir.x), 0.001), centro.y / maxf(absf(dir.y), 0.001))
		var borde := centro + dir * k
		var largo := r.randf_range(25.0, 55.0) * (0.6 + 0.4 * lineas)
		var desde := (borde - dir * largo).floor()
		hud.draw_line(desde, borde.floor(), col, 2.0 if i % 3 == 0 else 1.0)


## Anillo que se cierra sobre la próxima rama (celeste = izquierda, naranja = derecha).
func _dibujar_hud() -> void:
	_dibujar_textos()
	_dibujar_gemas()
	if estado == Estado.INICIO or estado == Estado.FIN:
		_corrido(Vector2(pant.x - 320.0, 0), _dibujar_contador_esmeraldas)
		_corrido(Vector2(0, pant.y - 240.0), _dibujar_version)
		if tactil.activo:
			_corrido(margen, tactil.dibujar_menu.bind(hud))
		elif estado == Estado.INICIO and not tienda_abierta and not ranking_abierto:
			_corrido(margen, _dibujar_aviso_tienda)
			if ranking.activo():
				_corrido(margen, _dibujar_aviso_ranking)
		if ingresando_tag:
			_corrido(margen, _dibujar_tag)
	if estado != Estado.BALANCEO:
		return
	if lineas > 0.0:
		_dibujar_lineas_velocidad()
	if brillo_t > 0.0 and not cam.is_position_behind(brillo_pos):
		_dibujar_brillito()
	_dibujar_anillos_bichos()
	_corrido(Vector2(pant.x - 320.0, 0), _dibujar_banana)
	_corrido(Vector2(margen.x, pant.y - 240.0), _dibujar_iconos_evento)
	_corrido(Vector2(margen.x, pant.y - 240.0), _dibujar_cartel_invertido)
	_dibujar_largos()
	if tactil.activo:
		tactil.dibujar_juego(hud)
	var prox: Dictionary = ramas[actual + 1]
	if sosteniendo or cam.is_position_behind(prox.pos):
		return  # sosteniendo, el anillo es el de soltar (en _dibujar_largos)
	var centro := cam.unproject_position(prox.pos)
	# Color y flecha según la TECLA que hay que apretar: con el viento al revés, la
	# rama izquierda se ve naranja con flecha → (y la derecha celeste con ←).
	var tecla: int = -prox.lado if controles_invertidos() else prox.lado
	var color := Color(0.45, 0.8, 1.0) if tecla < 0 else Color(1.0, 0.6, 0.2)
	var r := clampf(t / duracion, 0.0, 1.0)
	var radio_objetivo := 5.0
	if prox.largo > 0:
		_dibujar_nota_larga(centro, tecla, color, prox.largo)
	else:
		hud.draw_arc(centro, radio_objetivo, 0.0, TAU, 16, Color.WHITE, 1.0)
		hud.draw_arc(centro, lerpf(28.0, radio_objetivo, r), 0.0, TAU, 20, color, 2.0)
	# Ícono de la tecla al costado de la rama, apuntando hacia la tecla.
	var ic := centro + Vector2(14.0 * prox.lado, -12.0)
	var s := 4.0
	var tri := PackedVector2Array([
		ic + Vector2(s * tecla, 0), ic + Vector2(-s * tecla, -s), ic + Vector2(-s * tecla, s)])
	hud.draw_colored_polygon(tri, color)
	if tecla != prox.lado:
		hud.draw_arc(centro, lerpf(28.0, radio_objetivo, r) + 3.0, 0.0, TAU, 20, Color(color, 0.5), 1.0)
	if evento == Evento.TAMBORES:
		_dibujar_hojas_tapan(centro)


# ---------------------------------------------------------------- Agarre Largo

## Se anuncia 2 ramas antes, como los tambores. Las ramas que se van a saltar se caen
## al río ya mismo, así se ven venir de lejos.
func _anunciar_largo() -> void:
	largo_desde = agarres_total
	_marcar_agarres_largos()
	sfx.play("boing", 0.8, -4.0)
	_feedback("Se viene...\n¡AGARRE LARGO!", Color(0.6, 1.0, 0.85), 2.0)


## Elige en qué ramas hay agarre largo (1 tiempo el primero, después 1 o 2 al azar) y
## hunde las ramas que se saltan. Entre uno y otro, 3 o 4 agarres normales.
func _marcar_agarres_largos() -> void:
	var i := actual + LARGO_PRIMERA
	var fin := mini(actual + LARGO_AVISO + LARGO_RAMAS, ramas.size() - 2)
	var k := 1
	var ultima := actual + LARGO_PRIMERA
	while i + k + 1 <= fin:
		ramas[i].largo = k
		for h in range(1, k + 1):
			ramas[i + h].hundida = h
			ramas[i + h].largo_k = k
			Selva.hundir_rama(ramas[i + h].nodo)
		# Si ya había un bicho escondido planeado ahí cerca, se saca (nadie lo vio).
		for q in range(i - 1, mini(i + k + 2, ramas.size())):
			var b: Bicho = ramas[q].bicho
			if b != null and b.fase == Bicho.Fase.ESCONDIDO:
				if b.destiempo:
					bichos_para_destiempo = 0
				b.queue_free()
				ramas[q].bicho = null
		ultima = i + k + 1  # la rama de después de las hundidas
		i = ultima + rng.randi_range(LARGO_ENTRE_MIN, LARGO_ENTRE_MAX)
		k = rng.randi_range(1, 2)
	largo_evento_fin = agarres_total + (ultima - actual) + 1


## Al pasar a una rama nueva: ¿empieza a sostener, sigue, o suelta y vuela?
func _estado_largo() -> void:
	var r: Dictionary = ramas[actual]
	if log_ritmo and (r.largo > 0 or r.hundida > 0):
		print("LARGO: agarre %d  rama largo=%d hundida=%d/%d  pulso %.2f  música tiempo %.2f" % [agarres_total, r.largo, r.hundida, r.largo_k, _pulso_juego(), fposmod(musica.tiempo_en(_pulso_juego()), 4.0) + 1.0])
	if r.largo > 0:
		sosteniendo = true
		volando = false
		largo_ancla = r.pos
		largo_lado = r.lado
		largo_k = r.largo
		largo_agarre = agarres_total
		tecla_largo = tecla_ultima
	elif r.hundida > 0 and r.hundida >= r.largo_k:
		sosteniendo = false
		volando = true
	elif r.hundida == 0:
		sosteniendo = false
		volando = false


func _es_hundida_del_medio(r: Dictionary) -> bool:
	return r.hundida > 0 and r.hundida < r.largo_k


## Sosteniendo un agarre largo de 2 tiempos, antes del tiempo de soltar.
func _hundida_del_medio() -> bool:
	return sosteniendo and _es_hundida_del_medio(ramas[actual + 1])


## Soltó la flecha (o la soltó el autoplay). Se juzga contra el tiempo de la última rama
## hundida: a tiempo (± LARGO_VENTANA_SOLTAR) vuela y suma a la racha; hasta medio tiempo
## antes llega igual pero se corta la racha, como un agarre "casi"; antes de eso, Momo cae
## al río.
func _soltar_largo() -> void:
	if not sosteniendo or estado != Estado.BALANCEO:
		return
	var prox: Dictionary = ramas[actual + 1]
	var dt := t - duracion
	var es_ultima: bool = prox.hundida > 0 and prox.hundida >= prox.largo_k
	if es_ultima and absf(dt) <= LARGO_VENTANA_SOLTAR:
		_agarrar(absf(dt) <= ventana_perfecto())
		_feedback("¡A VOLAR!" if absf(dt) <= ventana_perfecto() else "¡VUELA!", Color(0.6, 1.0, 0.85), 0.7, true)
	elif es_ultima and dt < 0.0 and dt >= -LARGO_TEMPRANO * duracion:
		_agarrar_casi(true)
	else:
		_caer("¡SOLTASTE ANTES!")
		return
	if estado == Estado.BALANCEO:
		sfx.play("aire", 1.3, -2.0)
		sfx.play("boing", 1.2, -6.0)


## Pose del Agarre Largo. Sosteniendo: Momo hace péndulo grande colgado de la rama
## (con 2 tiempos va y vuelve para tomar impulso) y termina bien arriba, adelante.
## Volando: sale despedido con un mortal por arriba de las ramas hundidas y estira el
## brazo para agarrar la rama siguiente justo en el tiempo.
func _posar_largo() -> void:
	var largo_brazo := COLGADO + 0.37
	var k_ag := clampf(agarre_t / AGARRE_DURACION, 0.0, 1.0)
	var rebote := sin(PI * k_ag) * (1.0 - k_ag) * 1.6 if agarre_t < AGARRE_DURACION else 0.0
	if sosteniendo:
		var u := float(agarres_total - largo_agarre) + clampf(t / duracion, 0.0, 1.2)
		var th := _angulo_largo(u)
		var cuerpo := largo_ancla + Vector3(-largo_ancla.x * 0.5, -cos(th) * largo_brazo, -sin(th) * largo_brazo)
		cuerpo.y -= 0.16 * rebote
		momo.position = cuerpo + _trans_pos
		momo.rotation = Vector3(th + 0.25 * rebote, 0, 0) + _trans_rot
		momo.legs.rotation.x = 0.5 - 0.5 * th  # patea para adelante en la subida
		momo.legs.scale.x = 1.0
		momo.helmet.rotation = Vector3(0.3 * sin(th), 0, 0)
		var base := momo.transform.basis
		var libre := momo.shoulder_global(-largo_lado) + base * Vector3(-0.3 * largo_lado, -0.85, -0.15)
		_manos(largo_ancla, libre, largo_lado)
		return
	# Volando.
	var p := clampf(t / duracion, 0.0, 1.0)
	var desde := largo_ancla + Vector3(-largo_ancla.x * 0.5, -cos(LARGO_SOLTAR) * largo_brazo, -sin(LARGO_SOLTAR) * largo_brazo)
	var a: Vector3 = ramas[actual].pos
	var b: Vector3 = ramas[actual + 1].pos
	var hasta := (a + b) * 0.5 + Vector3(0, -COLGADO - 0.22, 0)
	var cuerpo := desde.lerp(hasta, p)
	cuerpo.y += LARGO_VUELO_ALTO * 4.0 * p * (1.0 - p)
	momo.position = cuerpo + _trans_pos
	# Mortal para adelante: termina derecho (como al arrancar un balanceo) para agarrar.
	var giro := lerpf(LARGO_SOLTAR, TAU + 0.25, smoothstep(0.0, 0.8, p))
	momo.rotation = Vector3(wrapf(giro, -PI, PI), 0, 0) + _trans_rot
	var hecho := smoothstep(0.55, 1.0, p)
	momo.legs.rotation.x = lerpf(1.4, 0.3, hecho)  # piernas encogidas en el mortal
	momo.helmet.rotation = Vector3.ZERO
	var base2 := momo.transform.basis
	var lado_b: int = ramas[actual + 1].lado
	var recogida := momo.shoulder_global(lado_b) + base2 * Vector3(0.35 * lado_b, 0.55, -0.2)
	var a_la_rama := recogida.lerp(b, hecho)
	var otra := momo.shoulder_global(-lado_b) + base2 * Vector3(-0.35 * lado_b, 0.45 - 1.1 * hecho, -0.2)
	_manos(otra, a_la_rama, -lado_b)


## Ángulo del péndulo largo (0 = colgado derecho, negativo = atrás, positivo = adelante)
## a los `u` tiempos de haber agarrado la rama larga.
func _angulo_largo(u: float) -> float:
	if largo_k >= 2 and u < 1.0:
		# Primer tiempo: va para adelante y vuelve, más atrás, tomando impulso.
		return lerpf(-0.7, -0.95, u) + 1.7 * sin(PI * u)
	var desde := -0.95 if largo_k >= 2 else -0.7
	var v := clampf(u - float(largo_k - 1), 0.0, 1.2)
	var e := smoothstep(0.0, 1.0, minf(v, 1.0))
	return lerpf(desde, LARGO_SOLTAR, e) + 0.3 * maxf(v - 1.0, 0.0)


## ¿La rama j (de la que cuelga Momo) está pegada a un agarre largo? Ahí no van bichos.
func _cerca_de_largo(j: int) -> bool:
	for q in range(j - 1, j + 2):
		if q >= 0 and q < ramas.size() and (ramas[q].largo > 0 or ramas[q].hundida > 0):
			return true
	return false


## Nota larga en pantalla (como las notas largas de los juegos de guitarra): en vez de
## un círculo es una cápsula estirada hacia el lado de la flecha (derecha → para la
## derecha, izquierda ← para la izquierda), más larga si son 2 tiempos, con un puntito
## por tiempo. El anillo que se acerca también es estirado, así se ve desde antes de
## apretar que hay que mantener. Sosteniendo, la barra se va vaciando hacia la rama y
## cuando se termina, ¡SOLTÁ!
const LARGO_PX_TIEMPO := 24.0  # largo de la cápsula por cada tiempo


func _dibujar_largos() -> void:
	# Solo se dibuja la nota de la próxima rama (en _dibujar_nota_larga) y la que se está
	# sosteniendo: si se mostraban antes, con dos ramas seguidas del mismo lado la cápsula
	# se pisaba con la anterior y parecía que la larga era esa.
	if not sosteniendo:
		return
	# Sosteniendo: la nota está pegada a la rama de la que cuelga.
	if cam.is_position_behind(largo_ancla):
		return
	var centro := cam.unproject_position(largo_ancla)
	var tecla2: int = -largo_lado if controles_invertidos() else largo_lado
	var color := Color(0.45, 0.8, 1.0) if tecla2 < 0 else Color(1.0, 0.6, 0.2)
	var u := float(agarres_total - largo_agarre) + clampf(t / duracion, 0.0, 1.0)
	var resta := clampf(1.0 - u / float(largo_k), 0.0, 1.0)
	var largo := LARGO_PX_TIEMPO * largo_k
	var late := 0.5 + 0.5 * cos(u * TAU)  # late con cada tiempo
	# Lo que falta sostener: la barra se vacía hacia la rama.
	_capsula(centro, float(tecla2), largo * resta, 6.0 + 1.5 * late, Color(1.0, 1.0, 0.85, 0.9), true)
	_capsula(centro, float(tecla2), largo, 6.0, Color(color, 0.9), false, 1.5)
	for h in range(1, largo_k):
		var tp := centro + Vector2(tecla2 * LARGO_PX_TIEMPO * h, 0)
		hud.draw_circle(tp, 2.0, Color(color, 0.9))
	hud.draw_circle(centro, 4.0, Color.WHITE)
	var fuente := ThemeDB.fallback_font
	# "¡SOLTÁ!" aparece recién cuando soltar ya vale: si le hacés caso, no perdés la racha.
	var soltar_ya := (float(largo_k) - u) * duracion <= LARGO_VENTANA_SOLTAR
	var txt := "¡SOLTÁ!" if soltar_ya else "MANTENÉ"
	var tc := Color(1.0, 1.0, 0.6) if soltar_ya else Color(0.85, 1.0, 0.95)
	var tpos := centro + Vector2(-20.0, -16.0)
	hud.draw_string_outline(fuente, tpos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.02, 0.02, 0.08))
	hud.draw_string(fuente, tpos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tc)


## La próxima rama es un agarre largo: cápsula estirada como objetivo y anillo estirado
## que se cierra sobre ella en el tiempo de apretar.
func _dibujar_nota_larga(centro: Vector2, tecla: int, color: Color, k: int) -> void:
	var r := clampf(t / duracion, 0.0, 1.0)
	var largo := LARGO_PX_TIEMPO * k
	# Objetivo: la cápsula rellena, con un puntito por tiempo y la punta marcada.
	_capsula(centro, float(tecla), largo, 6.0, Color(0.02, 0.02, 0.08, 0.6), true)
	_capsula(centro, float(tecla), largo, 4.5, Color(color, 0.75), true)
	for h in range(1, k + 1):
		hud.draw_circle(centro + Vector2(tecla * LARGO_PX_TIEMPO * h, 0), 2.0, Color(1.0, 1.0, 0.9))
	hud.draw_circle(centro, 3.0, Color.WHITE)
	# Anillo que se acerca: también estirado.
	_capsula(centro, float(tecla), largo, lerpf(28.0, 6.0, r), color, false, 2.0)
	var fuente := ThemeDB.fallback_font
	var et := "MANTENÉ %d" % k
	var ep := centro + Vector2(-24.0 + tecla * largo * 0.5, -20.0)
	hud.draw_string_outline(fuente, ep, et, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.02, 0.02, 0.08))
	hud.draw_string(fuente, ep, et, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 1.0, 0.95))


## Cápsula horizontal (rectángulo con puntas redondas) desde `c` hacia el lado `dir`
## (-1 izquierda, 1 derecha), de largo `largo` y radio `radio`. Rellena o solo el borde.
func _capsula(c: Vector2, dir: float, largo: float, radio: float, color: Color, relleno: bool, ancho := 1.0) -> void:
	var a := c
	var b := c + Vector2(dir * largo, 0)
	var izq := a if a.x <= b.x else b
	var der := b if a.x <= b.x else a
	if relleno:
		hud.draw_rect(Rect2(izq.x, izq.y - radio, der.x - izq.x, radio * 2.0), color)
		hud.draw_circle(izq, radio, color)
		hud.draw_circle(der, radio, color)
		return
	hud.draw_arc(izq, radio, PI * 0.5, PI * 1.5, 12, color, ancho)
	hud.draw_arc(der, radio, -PI * 0.5, PI * 0.5, 12, color, ancho)
	if der.x > izq.x:
		hud.draw_line(izq + Vector2(0, -radio), der + Vector2(0, -radio), color, ancho)
		hud.draw_line(izq + Vector2(0, radio), der + Vector2(0, radio), color, ancho)

# ---------------------------------------------------------------- Prueba automática

## Con `-- --autoplay` Momo juega solo (siempre PERFECTO) y se sacan capturas
## en la carpeta de datos del usuario. Sirve para probar cambios sin jugar.
func _modo_prueba() -> void:
	var capturas := [0.5, 4.0, 9.0, 20.0]
	for i in capturas.size():
		get_tree().create_timer(capturas[i]).timeout.connect(func():
			var img := get_viewport().get_texture().get_image()
			var ruta := "user://captura_%d.png" % i
			img.save_png(ruta)
			print("Captura: ", ProjectSettings.globalize_path(ruta), "  distancia: %d m  bpm: %d" % [int(distancia), int(bpm)]))
	get_tree().create_timer(1.0).timeout.connect(_arrancar)
	if "--pausas" in OS.get_cmdline_user_args():
		_probar_pausas()
	if "--pausa-largo" in OS.get_cmdline_user_args():
		_probar_pausa_largo()


## --pausa-largo (con --largo): pausa sosteniendo un Agarre Largo y prueba que
## Enter solo no siga, que sí siga al apretar la flecha y que el vuelo salga bien.
func _probar_pausa_largo() -> void:
	while not sosteniendo:
		await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
	tecla_largo = "mano_izq"  # el autoplay no aprieta teclas: se simula que la tiene apretada
	_tecla_prueba(KEY_ESCAPE)
	await get_tree().create_timer(0.5).timeout
	var t_pausa := t
	print("LARGO PAUSA: pausado=%s sosteniendo=%s t=%.3f" % [get_tree().paused, sosteniendo, t])
	_tecla_prueba(KEY_ENTER)
	await get_tree().create_timer(0.5).timeout
	print("LARGO ENTER SIN FLECHA: contando=%s (tiene que ser false)" % (pausa.cuenta > 0.0))
	var ev := InputEventKey.new()
	ev.keycode = KEY_LEFT
	ev.physical_keycode = KEY_LEFT
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.1).timeout
	print("LARGO FLECHA: contando=%s t=%.3f (igual a %.3f)" % [pausa.cuenta > 0.0, t, t_pausa])
	while get_tree().paused:
		await get_tree().process_frame
	while sosteniendo and estado == Estado.BALANCEO:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	print("LARGO DESPUÉS: estado=%s volando=%s racha=%d motivo=%s" % [Estado.keys()[estado], volando, racha, motivo_fin if estado != Estado.BALANCEO else "-"])
	var suelta := ev.duplicate()
	suelta.pressed = false
	Input.parse_input_event(suelta)


## --pausas: aprieta Esc cada tanto en medio de la partida y vuelve con Esc o una
## flecha, para ver que el pulso no avance en pausa y el ritmo siga igual.
func _probar_pausas() -> void:
	for i in 12:
		await get_tree().create_timer(5.0 + rng.randf() * 3.0).timeout
		_tecla_prueba(KEY_ESCAPE)
		print("PAUSA: pulso %.3f  pausado=%s" % [pulso, get_tree().paused])
		await get_tree().create_timer(1.0 + rng.randf()).timeout
		print("EN PAUSA: pulso %.3f  pausado=%s" % [pulso, get_tree().paused])
		if i == 0:
			get_viewport().get_texture().get_image().save_png("user://captura_pausa.png")
		_tecla_prueba(KEY_LEFT if i % 2 == 0 else KEY_ESCAPE)
		await get_tree().create_timer(0.1).timeout
		print("CONTANDO: pulso %.3f  pausado=%s" % [pulso, get_tree().paused])
		if i == 0:
			get_viewport().get_texture().get_image().save_png("user://captura_cuenta.png")
		while get_tree().paused:
			await get_tree().process_frame
		print("SIGUE: pulso %.3f" % pulso)


func _tecla_prueba(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	Input.parse_input_event(ev)
	var suelta := ev.duplicate()
	suelta.pressed = false
	Input.parse_input_event(suelta)


# ---------------------------------------------------------------- Ranking global

func _texto_fin(record: bool) -> String:
	var txt := motivo_fin + "\n\n%d puntos  (%d m)%s\n+%d esmeraldas\n\n%s para volver a jugar" % [
		int(puntaje), int(distancia), "\n¡NUEVO RÉCORD!" if record else "\nRécord: %d puntos" % int(mejor), esmeraldas_ganadas,
		"Tocá la pantalla" if tactil.activo else "Tocá una flecha"]
	if ranking.activo() and not autoplay and not tactil.activo:
		txt += "\nR: ver el ranking"
	return txt


func _empezar_tag() -> void:
	ingresando_tag = true
	btn_ruedita.visible = false
	_abrir_sonido(false)
	tag_cursor = 0
	tag_mensaje = ""
	tag_mensaje_error = false
	for i in Ranking.LARGO_TAG:
		var ch := ultimo_tag[i] if i < ultimo_tag.length() else "A"
		tag_letras[i] = maxi(Ranking.ALFABETO.find(ch), 0)
	lbl_centro.text = motivo_fin + "\n%d puntos  (%d m)\n¡NUEVO RÉCORD!\nDejá tu tag para el ranking" % [int(puntaje), int(distancia)]


func _tag_actual() -> String:
	var tag := ""
	for i in tag_letras:
		tag += Ranking.ALFABETO[i]
	return tag


## Cargar el tag: se puede escribir directo, o como en los arcade, arriba/abajo
## cambia la letra e izquierda/derecha cambia de casillero. Enter guarda, Esc no.
func _input_tag(event: InputEvent) -> void:
	if ranking.estado_envio == Ranking.Estado.CARGANDO:
		return  # esperando a que se guarde
	var accion := ""
	if event is InputEventKey and event.pressed:
		var k: int = event.keycode
		var ch := char(event.unicode).to_upper() if event.unicode > 0 else ""
		if k == KEY_UP or k == KEY_KP_8:
			accion = "subir"
		elif k == KEY_DOWN or k == KEY_KP_2:
			accion = "bajar"
		elif event.echo:
			return
		elif k == KEY_LEFT or k == KEY_BACKSPACE:
			accion = "izq"
		elif k == KEY_RIGHT:
			accion = "der"
		elif k == KEY_ENTER or k == KEY_KP_ENTER:
			accion = "guardar"
		elif k == KEY_ESCAPE:
			accion = "saltear"
		elif ch.length() == 1 and Ranking.ALFABETO.contains(ch):
			tag_letras[tag_cursor] = Ranking.ALFABETO.find(ch)
			tag_cursor = mini(tag_cursor + 1, Ranking.LARGO_TAG - 1)
			tag_mensaje = ""
			sfx.play("conga", 2.0, -6.0)
			return
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: accion = "subir"
			JOY_BUTTON_DPAD_DOWN: accion = "bajar"
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: accion = "izq"
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: accion = "der"
			JOY_BUTTON_A, JOY_BUTTON_START: accion = "guardar"
			JOY_BUTTON_B: accion = "saltear"
	accion_tag(accion)


## La usan el teclado, el joystick y los dedos (tactil.gd).
func accion_tag(accion: String) -> void:
	if ranking.estado_envio == Ranking.Estado.CARGANDO:
		return
	var n := Ranking.ALFABETO.length()
	if accion in ["subir", "bajar", "izq", "der"]:
		sfx.play("conga", 2.0, -6.0)
	match accion:
		"subir":
			tag_letras[tag_cursor] = (tag_letras[tag_cursor] + 1) % n
			tag_mensaje = ""
		"bajar":
			tag_letras[tag_cursor] = (tag_letras[tag_cursor] - 1 + n) % n
			tag_mensaje = ""
		"izq":
			tag_cursor = maxi(tag_cursor - 1, 0)
		"der":
			tag_cursor = mini(tag_cursor + 1, Ranking.LARGO_TAG - 1)
		"guardar":
			var tag := _tag_actual()
			if not Ranking.tag_valido(tag):
				tag_mensaje = "Ese tag no se puede. Probá otro"
				tag_mensaje_error = true
				return
			ultimo_tag = tag
			_guardar_tag()
			tag_mensaje = "Guardando..."
			tag_mensaje_error = false
			ranking.enviar(tag, int(puntaje), int(distancia), agarres_total, maxi(int(tiempo_partida), 1), VERSION)
		"saltear":
			_terminar_tag()


func _tag_enviado() -> void:
	if not ingresando_tag:
		return
	if ranking.estado_envio == Ranking.Estado.LISTO:
		_terminar_tag()
		_abrir_ranking(true)
	else:
		tag_mensaje = "No se pudo guardar. ¿Probás de nuevo?" if tactil.activo else "No se pudo guardar. Enter: reintentar   Esc: dejarlo"
		tag_mensaje_error = true


func _terminar_tag() -> void:
	ingresando_tag = false
	tag_mensaje = ""
	lbl_centro.text = _texto_fin(true)
	btn_ruedita.visible = true


## Los tres casilleros del tag, el elegido titila y tiene flechitas arriba y abajo.
func _dibujar_tag() -> void:
	var fuente := ThemeDB.fallback_font
	var ms := Time.get_ticks_msec()
	var y := 150.0
	var ancho := 22.0
	var sep := 6.0
	var x0 := 160.0 - (ancho * 3.0 + sep * 2.0) * 0.5
	var amarillo := Color(1.0, 0.86, 0.3)
	for i in Ranking.LARGO_TAG:
		var caja := Rect2(Vector2(x0 + (ancho + sep) * i, y), Vector2(ancho, 26))
		if tactil.activo:
			caja = Tactil.caja_tag(i)
		var elegido := i == tag_cursor
		hud.draw_rect(caja.grow(1.0), Color(0.02, 0.02, 0.02))
		hud.draw_rect(caja, Color(0.2, 0.11, 0.05) if not elegido else Color(0.36, 0.2, 0.08))
		var borde := amarillo if elegido else Color(1, 1, 1, 0.35)
		if elegido and (ms / 250) % 2 == 0:
			borde = Color.WHITE
		hud.draw_rect(caja, borde, false, 1.0)
		var letra := Ranking.ALFABETO[tag_letras[i]]
		var tam := 18
		var w := fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(caja.get_center().x - w * 0.5, caja.end.y - 6.0)
		hud.draw_string_outline(fuente, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.02, 0.02, 0.02))
		hud.draw_string(fuente, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, amarillo if elegido else Color.WHITE)
		if tactil.activo:  # flechas grandes en las tres letras, para tocarlas
			var fx := caja.get_center().x
			hud.draw_colored_polygon(PackedVector2Array([Vector2(fx, y - 15), Vector2(fx - 11, y - 5), Vector2(fx + 11, y - 5)]), amarillo)
			hud.draw_colored_polygon(PackedVector2Array([Vector2(fx, caja.end.y + 15), Vector2(fx - 11, caja.end.y + 5), Vector2(fx + 11, caja.end.y + 5)]), amarillo)
		elif elegido:  # flechitas dibujadas (la fuente no tiene esos caracteres)
			var cx := caja.get_center().x
			hud.draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 7), Vector2(cx - 4, y - 3), Vector2(cx + 4, y - 3)]), amarillo)
			hud.draw_colored_polygon(PackedVector2Array([Vector2(cx, caja.end.y + 7), Vector2(cx - 4, caja.end.y + 3), Vector2(cx + 4, caja.end.y + 3)]), amarillo)
	var lineas_ayuda := ["Escribí las letras, o cambialas con arriba y abajo", "Enter: guardar      Esc: no guardar"]
	if tactil.activo:
		lineas_ayuda = []
	if tag_mensaje != "":
		lineas_ayuda = [tag_mensaje]
	for j in lineas_ayuda.size():
		var txt: String = lineas_ayuda[j]
		var tam := 9
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(160.0 - w * 0.5, (204.0 if tactil.activo else 198.0) + 11.0 * j)
		var col := Color(1, 1, 1, 0.85)
		if tag_mensaje != "":
			col = Color(1.0, 0.45, 0.35) if tag_mensaje_error else amarillo
		hud.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.02, 0.02, 0.02))
		hud.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


## Aviso en el menú, arriba del de la tienda.
func _dibujar_aviso_ranking() -> void:
	var fuente := ThemeDB.fallback_font
	var txt := "R: RANKING GLOBAL"
	var tam := 9
	var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := Vector2(160.0 - w * 0.5, 212.0)
	hud.draw_string_outline(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.02, 0.02, 0.02))
	hud.draw_string(fuente, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.75, 0.95, 1.0))


func _abrir_ranking(abrir: bool) -> void:
	ranking_abierto = abrir
	if panel_ranking == null:
		panel_ranking = Control.new()
		panel_ranking.size = Vector2(320, 240)
		panel_ranking.position = margen
		panel_ranking.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_ranking.draw.connect(_dibujar_ranking)
		hud.add_child(panel_ranking)
	panel_ranking.visible = abrir
	lbl_centro.visible = not abrir
	btn_ruedita.visible = not abrir and not ingresando_tag
	if abrir:
		_abrir_sonido(false)
		if ranking.estado_top != Ranking.Estado.CARGANDO:
			ranking.cargar_top()
	panel_ranking.queue_redraw()


## Tabla del ranking: top 10 de todos los jugadores. Tu puntaje recién guardado
## titila; si no entró en el top, va abajo con su puesto.
func _dibujar_ranking() -> void:
	var c := panel_ranking
	var fuente := ThemeDB.fallback_font
	var amarillo := Color(1.0, 0.86, 0.3)
	var panel := Rect2(Vector2(36, 10), Vector2(248, 214))
	c.draw_rect(Rect2(-margen, pant), Color(0, 0, 0, 0.6))
	c.draw_rect(panel.grow(2.0), Color(0.08, 0.04, 0.02))
	c.draw_rect(panel, Color(0.3, 0.17, 0.08))
	c.draw_rect(panel.grow(-3.0), Color(1.0, 0.86, 0.3, 0.35), false, 1.0)
	var titulo := "RANKING GLOBAL"
	var tw := fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_string_outline(fuente, Vector2(160 - tw * 0.5, 31), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0.05, 0.02, 0.0))
	c.draw_string(fuente, Vector2(160 - tw * 0.5, 31), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, amarillo)
	# Columnas: puesto, tag, puntos, metros.
	var cols := [74.0, 84.0, 206.0, 262.0]
	var gris := Color(1, 1, 1, 0.6)
	_celda(c, "TAG", cols[1], 44, 8, gris, false)
	_celda(c, "PUNTOS", cols[2], 44, 8, gris, true)
	_celda(c, "METROS", cols[3], 44, 8, gris, true)
	var top := ranking.top
	var y := 58.0
	var paso := 13.0
	var estoy := false
	var titila := (Time.get_ticks_msec() / 220) % 2 == 0
	for i in top.size():
		var fila: Dictionary = top[i]
		var mia: bool = ranking.mi_id != "" and fila.id == ranking.mi_id
		estoy = estoy or mia
		_fila_ranking(c, i + 1, fila, y, cols, mia, titila)
		y += paso
	var aviso := ""
	if top.is_empty():
		match ranking.estado_top:
			Ranking.Estado.CARGANDO, Ranking.Estado.NADA:
				aviso = "Cargando..."
			Ranking.Estado.ERROR:
				aviso = "No se pudo cargar el ranking.\nRevisá la conexión."
			_:
				aviso = "Todavía no hay nadie.\n¡Sé el primero!"
	elif ranking.estado_top == Ranking.Estado.ERROR:
		aviso = "(sin conexión: puede estar viejo)"
	if aviso != "":
		var ay := 112.0 if top.is_empty() else 58.0 + paso * top.size() + 4.0
		for linea in aviso.split("\n"):
			var w := fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			c.draw_string(fuente, Vector2(160 - w * 0.5, ay), linea, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.85))
			ay += 13.0
	# Tu puntaje recién guardado, si quedó afuera del top.
	if not estoy and ranking.mi_id != "" and ranking.mi_posicion > Ranking.CANTIDAD_TOP and not top.is_empty():
		var yy := 58.0 + paso * Ranking.CANTIDAD_TOP + 2.0
		_celda(c, "...", cols[0], yy - 4.0, 9, gris, true)
		_fila_ranking(c, ranking.mi_posicion, ranking.mi_entrada, yy + 9.0, cols, true, titila)
	if tactil.activo:
		tactil.dibujar_ranking(c)
		return
	var pie := "R o Esc: cerrar" + ("      Flecha: jugar de nuevo" if estado == Estado.FIN else "")
	var fw := fuente.get_string_size(pie, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	c.draw_string(fuente, Vector2(160 - fw * 0.5, 219), pie, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.75))


func _fila_ranking(c: Control, puesto: int, fila: Dictionary, y: float, cols: Array, mia: bool, titila: bool) -> void:
	var col := Color.WHITE
	if puesto == 1:
		col = Color(1.0, 0.86, 0.3)  # oro
	elif puesto == 2:
		col = Color(0.85, 0.88, 0.95)  # plata
	elif puesto == 3:
		col = Color(0.95, 0.65, 0.4)  # bronce
	if mia:
		c.draw_rect(Rect2(Vector2(44, y - 10), Vector2(232, 13)), Color(1.0, 0.86, 0.3, 0.35 if titila else 0.15))
		col = Color(1.0, 1.0, 0.6) if titila else Color.WHITE
	_celda(c, str(puesto), cols[0], y, 10, col, true)
	_celda(c, str(fila.get("tag", "???")), cols[1], y, 10, col, false)
	_celda(c, str(fila.get("puntaje", 0)), cols[2], y, 10, col, true)
	_celda(c, "%d m" % int(fila.get("distancia", 0)), cols[3], y, 10, col, true)


## Texto en una columna: `derecha` alinea el final en x (números), si no el comienzo.
func _celda(c: Control, txt: String, x: float, y: float, tam: int, col: Color, derecha: bool) -> void:
	var fuente := ThemeDB.fallback_font
	var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x if derecha else 0.0
	c.draw_string_outline(fuente, Vector2(x - w, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.05, 0.02, 0.0))
	c.draw_string(fuente, Vector2(x - w, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


func _cargar_tag() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		ultimo_tag = str(cf.get_value("momo", "tag", ""))


func _guardar_tag() -> void:
	var cf := ConfigFile.new()
	cf.load("user://save.cfg")  # conserva lo que haya
	cf.set_value("momo", "tag", ultimo_tag)
	cf.save("user://save.cfg")


# ---------------------------------------------------------------- Récord

## Una sola vez por jugador: deja esmeraldas, tienda y récord en cero. Se queda
## solo con el tag del ranking; el volumen y demás ajustes están en otro archivo.
func _reiniciar_economia_si_toca() -> void:
	var cf := ConfigFile.new()
	var habia := cf.load("user://save.cfg") == OK
	if habia and int(cf.get_value("momo", "reinicio", 0)) >= REINICIO_ECONOMIA:
		return
	var nuevo := ConfigFile.new()
	nuevo.set_value("momo", "reinicio", REINICIO_ECONOMIA)
	var tag := str(cf.get_value("momo", "tag", "")) if habia else ""
	if tag != "":
		nuevo.set_value("momo", "tag", tag)
	nuevo.save("user://save.cfg")
	if FileAccess.file_exists("user://record.cfg"):
		DirAccess.remove_absolute("user://record.cfg")

func _cargar_record() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://record.cfg") == OK:
		mejor = cf.get_value("momo", "mejor_puntaje", 0.0)
		mejor_distancia = cf.get_value("momo", "mejor_distancia", 0.0)


func _cargar_esmeraldas() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		# Si venía de la versión con bananas, se pasan a esmeraldas.
		esmeraldas = cf.get_value("momo", "esmeraldas", cf.get_value("momo", "bananas", 0))


func _guardar_esmeraldas() -> void:
	var cf := ConfigFile.new()
	cf.load("user://save.cfg")  # conserva lo que haya (skins, sombreros, etc.)
	cf.set_value("momo", "esmeraldas", esmeraldas)
	if cf.has_section_key("momo", "bananas"):
		cf.erase_section_key("momo", "bananas")
	cf.save("user://save.cfg")


func _guardar_record() -> void:
	var cf := ConfigFile.new()
	cf.set_value("momo", "mejor_puntaje", mejor)
	cf.set_value("momo", "mejor_distancia", mejor_distancia)
	cf.save("user://record.cfg")
