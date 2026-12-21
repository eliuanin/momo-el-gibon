class_name Bicho
extends Node3D
## Un bicho del camino: vive escondido en un tocón, abajo, a un costado del río.
## main.gd le dice cuánto falta para el momento del cachetazo y el bicho
## hace solo el aviso de hojitas, la salida, la reacción al golpe o la vuelta al tocón.
## Ficha de cada bicho: docs/MECANICAS.md (sección 4b) y docs/bichos/.

enum Tipo { CALAO, LORIS, ABEJAS, COCODRILO }  # ABEJAS = trampa: no cachetear. COCODRILO: si no lo cacheteás, te come
enum Fase { ESCONDIDO, AVISO, AFUERA, GOLPEADO, PERDIDO, COMIENDO }

const ALTO_TOCON := 2.5  # tronco roto alto: el bicho asoma cerca de Momo
const SALIDA_CALAO := 1.05  # cuánto sube sobre el tocón
const SALIDA_LORIS := 0.55
const SALIDA_ABEJAS := 0.6
const SALIDA_COCODRILO := 0.3
const ESCUPE := 1.3  # segundos que el cocodrilo mastica a Momo antes de escupirlo
const ASOMA := 0.3  # durante el aviso se le ve la cabeza arriba del tocón

var tipo := Tipo.CALAO
var lado := 1  # -1 izquierda, 1 derecha
var fase := Fase.ESCONDIDO
var pulso_golpe := 0.0  # pulso del juego en que se lo cachetea (main.gd)
var pulso_aviso := 0.0  # cocodrilo: pulso del juego en que gruñe (el clap del compás anterior)
var destiempo := false  # sale en el tiempo 3 del compás, fuera del clap

var modelo: Node3D
var tocon_hojas: Node3D
var estrellas: Node3D
var ojos_espiral: Array[Node3D] = []
var _t_fase := 0.0
var _hojas_sueltas: Array[Dictionary] = []  # {nodo, vel}
var _mat_hoja: ShaderMaterial
var _mat_estrella: ShaderMaterial
var aviso_total := 1.0  # cuánto duró el aviso (para el anillo)
var abejas: Array[Node3D] = []
var perseguir: Node3D  # a quién persiguen las abejas (o a quién se come el cocodrilo)
var mandibula_arriba: Node3D
var mandibula_abajo: Node3D


## Material de bicho: no recibe la luz de la luna ni la niebla, así brilla
## un poco y se despega del fondo oscuro.
static func _mat(color: Color, tex := "") -> ShaderMaterial:
	var m := PS1.mat(color, tex, Vector2.ONE, false, true)
	m.set_shader_parameter("use_fog", false)
	return m


func armar(t: Tipo, l: int) -> void:
	tipo = t
	lado = l
	if es_coco():
		_armar_charco()
	else:
		_armar_tocon()
	modelo = Node3D.new()
	modelo.scale = Vector3.ONE * 1.7
	add_child(modelo)
	match tipo:
		Tipo.CALAO: _armar_calao()
		Tipo.LORIS: _armar_loris()
		Tipo.ABEJAS: _armar_abejas()
		Tipo.COCODRILO: _armar_cocodrilo()
	# Estrellitas que giran sobre la cabeza al recibir el cachetazo.
	estrellas = Node3D.new()
	estrellas.visible = false
	modelo.add_child(estrellas)
	_mat_estrella = PS1.mat(Color(1.0, 0.92, 0.3), "", Vector2.ONE, false, true)
	for i in 4:
		var a := TAU * i / 4.0
		PS1.add_mesh(estrellas, PS1.box(Vector3(0.07, 0.07, 0.07)), _mat_estrella, Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), Vector3(45, 45, 0))
	estrellas.position = Vector3(0, 0.55, 0)
	# Halo suave detrás del bicho (luz que se suma, sin puntitos).
	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = preload("res://shaders/brillo.gdshader")
	halo_mat.set_shader_parameter("color", Color(1.0, 0.45, 0.3) if es_trampa() else Color(1.0, 0.92, 0.6))
	var esfera := SphereMesh.new()
	esfera.radius = 0.55
	esfera.height = 1.1
	esfera.radial_segments = 16
	esfera.rings = 8
	var halo := MeshInstance3D.new()
	halo.mesh = esfera
	halo.material_override = halo_mat
	halo.position = Vector3(0, 0.18, -0.15)
	halo.scale = Vector3(1.0, 1.2, 0.6)
	modelo.add_child(halo)
	modelo.position.y = _y_escondido()
	modelo.visible = false


## Punto donde se cachetea (para el anillo rojo y la mano de Momo).
func punto_golpe() -> Vector3:
	return global_position + Vector3(0, ALTO_TOCON + _salida() * 0.4 + 0.35, 0)


func es_coco() -> bool:
	return tipo == Tipo.COCODRILO


## Dónde está la boca del cocodrilo (para llevarse a Momo).
func boca() -> Vector3:
	return mandibula_arriba.global_position if mandibula_arriba else modelo.global_position


func es_trampa() -> bool:
	return tipo == Tipo.ABEJAS


func resuelto() -> bool:
	return fase == Fase.GOLPEADO or fase == Fase.PERDIDO or fase == Fase.COMIENDO


## Lo llama main.gd cada cuadro con el tiempo que falta para el cachetazo.
## Devuelve true en el cuadro en que arranca el aviso (para el sonido de hojas).
func actualizar(restante: float, aviso: float, salida: float) -> bool:
	var empezo_aviso := false
	if fase == Fase.ESCONDIDO and restante <= aviso:
		fase = Fase.AVISO
		empezo_aviso = true
		aviso_total = maxf(restante, 0.01)
		_soltar_hojas()
		modelo.visible = true
	if fase == Fase.AVISO:
		# Se asoma desde el tronco y espía: así se lo ve venir desde lejos.
		var a := clampf(_t_fase / 0.25, 0.0, 1.0)
		modelo.position.y = _y_escondido() + ASOMA * a + sin(_t_fase * 9.0) * 0.04
		if es_coco():
			modelo.rotation.x = PI * 0.5  # acostado en el agua: se le ven los ojos
	if (fase == Fase.AVISO or fase == Fase.ESCONDIDO) and restante <= salida:
		fase = Fase.AFUERA
		aviso_total = maxf(aviso_total, restante)
		modelo.visible = true
	if fase == Fase.AFUERA:
		var e := clampf(1.0 - restante / salida, 0.0, 1.0)
		e = 1.0 - pow(1.0 - e, 3.0)  # sale rápido y frena arriba
		modelo.position.y = lerpf(_y_escondido() + ASOMA, ALTO_TOCON + _salida() * 0.4, e)
		if es_coco():
			# Salta del agua con la boca abierta, apuntando para arriba.
			modelo.rotation.x = lerpf(PI * 0.5, 0.0, e)
			_abrir_boca(0.3 + 0.7 * e)
		if tipo == Tipo.CALAO:
			modelo.rotation.z = sin(Time.get_ticks_msec() / 70.0) * 0.12  # aletea
	return empezo_aviso


func golpear(quien: Node3D = null) -> void:
	fase = Fase.GOLPEADO
	_t_fase = 0.0
	perseguir = quien
	if es_trampa():
		return  # el panal no se marea: salen las abejas
	estrellas.visible = true
	for o in ojos_espiral:
		o.visible = true


## El cocodrilo no fue cacheteado: cierra la boca sobre Momo y se lo lleva al agua.
func comer(quien: Node3D) -> void:
	fase = Fase.COMIENDO
	_t_fase = 0.0
	perseguir = quien


func perder() -> void:
	fase = Fase.PERDIDO
	_t_fase = 0.0


func _process(delta: float) -> void:
	_t_fase += delta
	match fase:
		Fase.AVISO:
			# El tocón se sacude del lado por donde va a salir (el charco no tiene tocón).
			if tocon_hojas:
				tocon_hojas.rotation.z = sin(_t_fase * 40.0) * 0.18
				tocon_hojas.position.y = ALTO_TOCON + absf(sin(_t_fase * 25.0)) * 0.06
		Fase.GOLPEADO:
			estrellas.rotation.y += delta * 9.0
			if es_trampa():
				_abejas_persiguen(delta)
			elif es_coco():
				# Gira mareado y cae de panza al agua.
				modelo.rotation.z += delta * 14.0
				modelo.position += Vector3(lado * 1.2, 2.0 - _t_fase * 9.0, 0) * delta
				_abrir_boca(0.2)
			elif tipo == Tipo.CALAO:
				# Gira como trompo y sale volando para afuera.
				modelo.rotation.y += delta * 25.0
				modelo.position += Vector3(lado * 2.5, 1.5 - _t_fase * 3.0, -0.5) * delta
			else:
				# Se queda mareado bamboleándose, con los ojos en espiral.
				modelo.rotation.z = sin(_t_fase * 12.0) * 0.35
				for o in ojos_espiral:
					o.rotation.z += delta * 14.0
				if _t_fase > 1.0:
					modelo.position.y -= delta * 1.5
			if _t_fase > (2.2 if es_trampa() else 1.6):
				modelo.visible = false
				for b in abejas:
					b.visible = false
		Fase.COMIENDO:
			# ¡Ñam! cierra la boca, mastica sacudiendo la cabeza, se da cuenta de que
			# Momo tiene gusto feo, lo escupe (¡PTUI!) y vuelve a su charco.
			if _t_fase < 0.2:
				_abrir_boca(maxf(1.0 - _t_fase * 6.0, 0.0))
			elif _t_fase < ESCUPE:
				_abrir_boca(0.12 + 0.12 * absf(sin(_t_fase * 22.0)))
				modelo.rotation.z = sin(_t_fase * 28.0) * 0.35
			elif _t_fase < ESCUPE + 0.25:
				_abrir_boca(1.0)
				modelo.rotation.z = lerpf(modelo.rotation.z, 0.0, 0.3)
				modelo.rotation.x = lerpf(modelo.rotation.x, -0.5, 0.3)  # tira la cabeza para atrás
			else:
				_abrir_boca(maxf(_abrir_boca_actual() - delta * 3.0, 0.0))
				modelo.rotation.x = lerpf(modelo.rotation.x, PI * 0.5, 0.08)
				modelo.position.y = move_toward(modelo.position.y, _y_escondido() + ASOMA, delta * 1.5)
		Fase.PERDIDO:
			modelo.position.y = move_toward(modelo.position.y, _y_escondido(), delta * 2.5)
			if modelo.position.y <= _y_escondido() + 0.01:
				modelo.visible = false
	if fase != Fase.AVISO and tocon_hojas:
		tocon_hojas.rotation.z = lerpf(tocon_hojas.rotation.z, 0.0, 0.2)
		tocon_hojas.position.y = ALTO_TOCON

	# Las abejas zumban alrededor del panal mientras está afuera.
	if es_trampa() and fase != Fase.GOLPEADO:
		var s := Time.get_ticks_msec() / 1000.0
		for k in abejas.size():
			var a := s * 5.0 + k * TAU / abejas.size()
			abejas[k].position = Vector3(cos(a) * 0.35, 0.15 + sin(s * 7.0 + k) * 0.12, sin(a) * 0.35)

	for h in _hojas_sueltas:
		h.vel.y -= 4.0 * delta
		h.nodo.position += h.vel * delta
		h.nodo.rotation.x += delta * 8.0
	if _hojas_sueltas.size() > 0 and _t_fase > 1.2 and fase != Fase.AVISO:
		for h in _hojas_sueltas:
			h.nodo.queue_free()
		_hojas_sueltas.clear()


func _salida() -> float:
	match tipo:
		Tipo.CALAO: return SALIDA_CALAO
		Tipo.LORIS: return SALIDA_LORIS
		Tipo.COCODRILO: return SALIDA_COCODRILO
	return SALIDA_ABEJAS


func _y_escondido() -> float:
	if es_coco():
		return -0.9  # bajo el agua del charco
	return ALTO_TOCON - 0.6


# ---------------------------------------------------------------- Modelos

func _armar_tocon() -> void:
	var corteza := PS1.mat(Color(0.36, 0.24, 0.15), "corteza", Vector2(1, 2))
	var musgo := PS1.mat(Color(0.25, 0.62, 0.26), "pasto")
	# Tronco roto, hueco arriba, con musgo y unas hojas en el borde.
	PS1.add_mesh(self, PS1.cylinder(0.42, ALTO_TOCON, 6, 0.34), corteza, Vector3(0, ALTO_TOCON * 0.5, 0))
	PS1.add_mesh(self, PS1.cylinder(0.5, 0.18, 6, 0.5), musgo, Vector3(0, 0.09, 0))
	tocon_hojas = Node3D.new()
	tocon_hojas.position.y = ALTO_TOCON
	add_child(tocon_hojas)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		PS1.add_mesh(tocon_hojas, PS1.sphere(0.16, 5, 3), musgo, Vector3(cos(a) * 0.36, 0.02, sin(a) * 0.36), Vector3.ZERO, Vector3(1.2, 0.5, 1.0))
	_mat_hoja = PS1.mat(Color(0.45, 0.85, 0.3))


func _soltar_hojas() -> void:
	_t_fase = 0.0
	for i in 7:
		var h := PS1.add_mesh(self, PS1.box(Vector3(0.09, 0.02, 0.06)), _mat_hoja, Vector3(randf_range(-0.3, 0.3), (0.15 if es_coco() else ALTO_TOCON + 0.1), randf_range(-0.3, 0.3)))
		_hojas_sueltas.append({"nodo": h, "vel": Vector3(randf_range(-1.2, 1.2), randf_range(1.8, 3.0), randf_range(-1.0, 1.0))})


func _armar_calao() -> void:
	var negro := _mat(Color(0.2, 0.2, 0.28), "pelo")
	var blanco := _mat(Color(0.95, 0.95, 1.0))
	var pico := _mat(Color(1.0, 0.62, 0.15))
	var casco := _mat(Color(1.0, 0.85, 0.25))
	PS1.add_mesh(modelo, PS1.sphere(0.24), negro, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 1.2, 1.0))
	PS1.add_mesh(modelo, PS1.sphere(0.13), blanco, Vector3(0, -0.12, -0.15), Vector3.ZERO, Vector3(1.0, 0.8, 0.6))
	PS1.add_mesh(modelo, PS1.sphere(0.17), negro, Vector3(0, 0.33, -0.02))
	# Pico largo naranja mirando hacia Momo (hacia la cámara, +Z) y casco amarillo arriba.
	PS1.add_mesh(modelo, PS1.cylinder(0.07, 0.42, 4, 0.0), pico, Vector3(0, 0.28, 0.25), Vector3(90, 0, 0))
	PS1.add_mesh(modelo, PS1.box(Vector3(0.1, 0.1, 0.24)), casco, Vector3(0, 0.45, 0.1))
	# Alas a los costados y cola blanca.
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(modelo, PS1.box(Vector3(0.05, 0.28, 0.32)), negro, Vector3(0.24 * sx, 0.02, 0), Vector3(0, 0, -20.0 * sx))
	PS1.add_mesh(modelo, PS1.box(Vector3(0.12, 0.3, 0.04)), blanco, Vector3(0, -0.3, 0.2), Vector3(-30, 0, 0))
	for sx in [-1.0, 1.0]:
		var ojo := PS1.mat(Color.WHITE, "", Vector2.ONE, false, true)
		PS1.add_mesh(modelo, PS1.box(Vector3(0.04, 0.04, 0.02)), ojo, Vector3(0.08 * sx, 0.37, 0.13))


func _armar_loris() -> void:
	var pelo := _mat(Color(0.85, 0.76, 0.62), "pelo")
	var mancha := _mat(Color(0.38, 0.25, 0.16))
	var ojo := PS1.mat(Color(0.75, 0.85, 1.0), "", Vector2.ONE, false, true)
	var pupila := PS1.mat(Color(0.03, 0.03, 0.05))
	PS1.add_mesh(modelo, PS1.sphere(0.26), pelo, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 1.05, 1.0))
	PS1.add_mesh(modelo, PS1.sphere(0.2), pelo, Vector3(0, 0.36, 0))
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(modelo, PS1.sphere(0.06, 5, 3), mancha, Vector3(0.16 * sx, 0.52, 0.0))  # orejas
		PS1.add_mesh(modelo, PS1.sphere(0.075, 5, 3), mancha, Vector3(0.08 * sx, 0.38, 0.15))  # antifaz
		PS1.add_mesh(modelo, PS1.sphere(0.055, 5, 3), ojo, Vector3(0.08 * sx, 0.39, 0.19))  # ojos enormes
		var p := Node3D.new()
		p.position = Vector3(0.08 * sx, 0.39, 0.245)
		modelo.add_child(p)
		PS1.add_mesh(p, PS1.box(Vector3(0.05, 0.05, 0.01)), pupila)
		# Ojos en espiral (aparecen al recibir el cachetazo).
		var esp := Node3D.new()
		esp.position = p.position + Vector3(0, 0, 0.01)
		esp.visible = false
		modelo.add_child(esp)
		PS1.add_mesh(esp, PS1.box(Vector3(0.09, 0.015, 0.01)), mancha)
		PS1.add_mesh(esp, PS1.box(Vector3(0.015, 0.09, 0.01)), mancha)
		ojos_espiral.append(esp)
		# Bracitos levantados a los costados de la cabeza.
		PS1.add_mesh(modelo, PS1.cylinder(0.04, 0.35, 4), pelo, Vector3(0.24 * sx, 0.3, 0.02), Vector3(0, 0, -25.0 * sx))


## Panal de abejas (trampa): panal a rayas con abejas zumbando alrededor.
func _armar_abejas() -> void:
	var panal := _mat(Color(0.95, 0.7, 0.2))
	var raya := _mat(Color(0.55, 0.32, 0.1))
	var amarillo := _mat(Color(1.0, 0.9, 0.2))
	var negro := _mat(Color(0.05, 0.05, 0.05))
	for k in 4:
		var y := 0.38 - k * 0.12
		var r := 0.13 + sin(PI * (k + 0.5) / 4.0) * 0.12
		PS1.add_mesh(modelo, PS1.cylinder(r, 0.1, 7, r * 0.92), panal if k % 2 == 0 else raya, Vector3(0, y, 0))
	PS1.add_mesh(modelo, PS1.sphere(0.05, 5, 3), negro, Vector3(0, 0.08, 0.2))  # entrada
	for k in 6:
		var b := Node3D.new()
		modelo.add_child(b)
		PS1.add_mesh(b, PS1.box(Vector3(0.07, 0.05, 0.05)), amarillo)
		PS1.add_mesh(b, PS1.box(Vector3(0.025, 0.055, 0.055)), negro)
		abejas.append(b)


## Después del cachetazo al panal, las abejas salen a perseguir a Momo.
func _abejas_persiguen(delta: float) -> void:
	modelo.rotation.z = sin(_t_fase * 30.0) * 0.15
	if perseguir == null:
		return
	var s := _t_fase
	for k in abejas.size():
		var b := abejas[k]
		var obj := perseguir.global_position + Vector3(cos(s * 9.0 + k) * 0.5, 0.3 + sin(s * 11.0 + k * 2.0) * 0.3, sin(s * 8.0 + k) * 0.4)
		b.global_position = b.global_position.lerp(obj, 1.0 - exp(-6.0 * delta))


## Charco donde vive el cocodrilo (en vez del tocón).
func _armar_charco() -> void:
	var agua := PS1.mat(Color(0.2, 0.38, 0.75), "agua", Vector2(0.5, 0.5), true)
	var barro := PS1.mat(Color(0.25, 0.3, 0.2), "pasto")
	PS1.add_mesh(self, PS1.cylinder(0.95, 0.12, 8, 1.05), barro, Vector3(0, -0.02, 0))
	PS1.add_mesh(self, PS1.cylinder(0.85, 0.05, 8), agua, Vector3(0, 0.06, 0))
	_mat_hoja = PS1.mat(Color(0.55, 0.75, 1.0))  # gotas de agua en vez de hojas


func _abrir_boca_actual() -> float:
	return mandibula_abajo.rotation.x / 0.9 if mandibula_abajo else 0.0


func _abrir_boca(cuanto: float) -> void:
	if mandibula_arriba == null:
		return
	mandibula_arriba.rotation.x = -0.9 * cuanto
	mandibula_abajo.rotation.x = 0.9 * cuanto


## Cocodrilo armado con el hocico para arriba (+Y). El lomo con los ojos mira a -Z
## y la panza clara a +Z; acostado en el agua se lo rota 90° y quedan los ojos arriba.
func _armar_cocodrilo() -> void:
	var verde := _mat(Color(0.3, 0.6, 0.25), "pelo")
	var panza := _mat(Color(0.75, 0.8, 0.5))
	var diente := _mat(Color(1.0, 1.0, 0.95))
	var ojo := _mat(Color(1.0, 0.85, 0.1))
	var pupila := _mat(Color(0.05, 0.05, 0.05))
	var boca_mat := _mat(Color(0.85, 0.3, 0.3))
	PS1.add_mesh(modelo, PS1.box(Vector3(0.32, 0.7, 0.22)), verde, Vector3(0, -0.3, 0))
	PS1.add_mesh(modelo, PS1.box(Vector3(0.26, 0.6, 0.05)), panza, Vector3(0, -0.3, 0.12))
	for k in 3:  # escamas del lomo
		PS1.add_mesh(modelo, PS1.box(Vector3(0.08, 0.08, 0.06)), verde, Vector3(0, -0.5 + k * 0.18, -0.13), Vector3(45, 0, 0))
	PS1.add_mesh(modelo, PS1.box(Vector3(0.28, 0.2, 0.22)), verde, Vector3(0, 0.12, 0))
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(modelo, PS1.sphere(0.06, 5, 3), ojo, Vector3(0.09 * sx, 0.14, -0.12))
		PS1.add_mesh(modelo, PS1.box(Vector3(0.02, 0.06, 0.02)), pupila, Vector3(0.09 * sx, 0.14, -0.175))
		PS1.add_mesh(modelo, PS1.cylinder(0.04, 0.3, 4), verde, Vector3(0.2 * sx, -0.2, 0.0), Vector3(0, 0, 50.0 * sx))  # patitas
	# Mandíbulas largas con dientes, que se abren hacia adelante y atrás.
	mandibula_arriba = Node3D.new()
	mandibula_arriba.position = Vector3(0, 0.2, -0.04)
	modelo.add_child(mandibula_arriba)
	PS1.add_mesh(mandibula_arriba, PS1.box(Vector3(0.22, 0.45, 0.08)), verde, Vector3(0, 0.22, -0.02))
	mandibula_abajo = Node3D.new()
	mandibula_abajo.position = Vector3(0, 0.2, 0.06)
	modelo.add_child(mandibula_abajo)
	PS1.add_mesh(mandibula_abajo, PS1.box(Vector3(0.2, 0.42, 0.06)), panza, Vector3(0, 0.21, 0.0))
	PS1.add_mesh(mandibula_abajo, PS1.box(Vector3(0.16, 0.38, 0.02)), boca_mat, Vector3(0, 0.2, -0.035))
	for k in 4:
		var y := 0.08 + k * 0.1
		for sx in [-1.0, 1.0]:
			PS1.add_mesh(mandibula_arriba, PS1.box(Vector3(0.03, 0.04, 0.05)), diente, Vector3(0.09 * sx, y, 0.03))
			PS1.add_mesh(mandibula_abajo, PS1.box(Vector3(0.03, 0.04, 0.05)), diente, Vector3(0.08 * sx, y, -0.04))
	_abrir_boca(0.3)
