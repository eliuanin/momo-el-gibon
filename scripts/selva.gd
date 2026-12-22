class_name Selva
## Arma cada tramo de selva: piso con relieve, río que serpentea, árboles en capas,
## sotobosque (helechos, arbustos, raíces, piedras, troncos caídos) y lianas.
## Todo lo estático de un tramo se junta en pocas mallas con colores por vértice,
## así se puede poner mucha vegetación sin que el juego se ponga lento.

const ANCHO := 24.0  # el piso va de -ANCHO a +ANCHO en X
const PASO_X := 1.2
const RIO_ANCHO := 1.1  # medio ancho del agua
const HACIA_LUZ := Vector3(0.45, 1.0, -0.35)  # igual que en ps1.gdshader

# Paletas (se varía el brillo cara por cara para que quede manchado, como las láminas).
const VERDES := [Color(0.27, 0.74, 0.30), Color(0.19, 0.61, 0.27), Color(0.35, 0.81, 0.34), Color(0.16, 0.51, 0.32)]
const VERDES_OSCUROS := [Color(0.14, 0.41, 0.24), Color(0.11, 0.35, 0.27), Color(0.18, 0.46, 0.22)]
const HELECHOS := [Color(0.41, 0.84, 0.30), Color(0.30, 0.70, 0.24), Color(0.51, 0.89, 0.35)]
const PISO := [Color(0.14, 0.41, 0.41), Color(0.19, 0.49, 0.35), Color(0.11, 0.32, 0.38), Color(0.22, 0.54, 0.32), Color(0.15, 0.38, 0.30)]
const CORTEZA := [Color(0.49, 0.34, 0.24), Color(0.41, 0.28, 0.22), Color(0.57, 0.41, 0.30)]
const FLORES := [Color(0.95, 0.30, 0.35), Color(0.98, 0.55, 0.20), Color(0.95, 0.85, 0.30), Color(0.85, 0.40, 0.85)]
const HONGOS := [Color(0.90, 0.25, 0.20), Color(0.95, 0.60, 0.25), Color(0.85, 0.80, 0.70)]
const PIEDRA := [Color(0.50, 0.52, 0.50), Color(0.42, 0.46, 0.44), Color(0.56, 0.56, 0.52)]

static var _arrays := {}
static var mat_piso: ShaderMaterial
static var mat_verde: ShaderMaterial
static var mat_madera: ShaderMaterial
static var mat_piedra: ShaderMaterial
static var mat_agua: ShaderMaterial
static var mat_flor: ShaderMaterial
static var mat_rayo: ShaderMaterial


static func crear_materiales() -> void:
	mat_piso = PS1.mat(Color.WHITE, "pasto", Vector2(0.6, 0.6), true, false, true)
	mat_verde = PS1.mat(Color.WHITE, "pelo", Vector2(2, 2), false, false, true)
	mat_madera = PS1.mat(Color.WHITE, "corteza", Vector2(2, 3), false, false, true)
	mat_piedra = PS1.mat(Color.WHITE, "piedra", Vector2(1, 1), false, false, true)
	mat_flor = PS1.mat(Color.WHITE, "", Vector2.ONE, false, false, true)
	mat_rayo = ShaderMaterial.new()
	mat_rayo.shader = preload("res://shaders/rayo.gdshader")
	mat_agua = PS1.mat(Color(0.22, 0.40, 0.80), "agua", Vector2(0.5, 0.5), true)
	for m: ShaderMaterial in [mat_piso, mat_verde, mat_madera, mat_piedra, mat_flor, mat_agua]:
		m.set_shader_parameter("recibe_sombra", true)
		m.set_shader_parameter("hojas", PS1.textura_hojas())


## Centro del río para cada Z: serpentea despacio por debajo del camino de Momo.
static func rio_x(z: float) -> float:
	return sin(z * 0.06) * 1.6 + sin(z * 0.017 + 1.3) * 1.2


## Altura del piso: cauce hundido en el río, orillas que suben y lomitas.
static func altura(x: float, z: float) -> float:
	var d := absf(x - rio_x(z))
	var lomas := 0.35 * (sin(x * 0.55 + z * 0.31) * 0.5 + sin(x * 0.23 - z * 0.47) * 0.5) + 0.25
	if d < RIO_ANCHO + 0.3:
		return -0.4
	var orilla := smoothstep(RIO_ANCHO + 0.3, RIO_ANCHO + 2.0, d)
	return lerpf(-0.1, lomas, orilla)


## Construye un tramo entre z0 (atrás) y z1 (adelante, más negativo).
## Devuelve las luciérnagas creadas (se animan desde main.gd).
## Con `en_partes`, el resto de la vegetación se arma de a poco en los cuadros
## siguientes (el tramo nuevo está lejos, tapado por la niebla): armarlo entero
## de golpe en el agarre hacía pegar un tirón en el navegador.
static func construir_tramo(nodo: Node3D, z0: float, z1: float, rama: Vector3, lado: int, rng: RandomNumberGenerator, mats: Dictionary, en_partes := false) -> Array[Node3D]:
	var luciernagas: Array[Node3D] = []
	var zc := nodo.position.z  # el nodo está en z = rama.z; todo se arma en local
	# Luciérnagas: las 5 del tramo van juntas en un MultiMesh (un solo dibujo
	# en vez de 5); main.gd las mueve con set_instance_transform.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = PS1.box(Vector3(0.05, 0.05, 0.05))
	mm.instance_count = 5
	var bases := PackedVector3Array()
	for k in 5:
		var base := Vector3(rng.randf_range(-6, 6), rng.randf_range(0.6, 5.0), rng.randf_range(z1 - zc, z0 - zc))
		bases.append(base)
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, base))
	var enjambre := MultiMeshInstance3D.new()
	enjambre.multimesh = mm
	enjambre.material_override = mats.bicho
	enjambre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enjambre.set_meta("bases", bases)
	nodo.add_child(enjambre)
	luciernagas.append(enjambre)
	_vegetacion(nodo, z0, z1, rama, lado, rng, en_partes)
	return luciernagas


## Agarre Largo: la rama de este tramo se quebró y cayó al río (la punta queda en el
## agua, inclinada). Si el tramo todavía no la armó, queda anotado y se hunde al armarla.
static func hundir_rama(nodo: Node3D) -> void:
	nodo.set_meta("hundida", true)
	if not nodo.has_meta("rama"):
		return
	var r: Node3D = nodo.get_meta("rama")
	var piv: Vector3 = nodo.get_meta("pivote")
	var lado: int = nodo.get_meta("lado")
	# Gira sobre el tronco para que la punta baje al agua, y se tuerce un poco.
	var b := Basis(Vector3.UP, 0.35 * lado) * Basis(Vector3.BACK, 0.5 * lado)
	var destino := Vector3(piv.x, 0.85, piv.z)
	r.transform = Transform3D(b, destino - b * piv)


## Espera al cuadro siguiente si el tramo se arma en partes. Devuelve false si
## el tramo ya no existe (por ejemplo, se reinició la partida).
static func _pausa(nodo: Node3D, en_partes: bool) -> bool:
	if en_partes:
		await nodo.get_tree().process_frame
	return is_instance_valid(nodo) and nodo.is_inside_tree()


static func _vegetacion(nodo: Node3D, z0: float, z1: float, rama: Vector3, lado: int, rng: RandomNumberGenerator, en_partes: bool) -> void:
	var verde := _st()
	var madera := _st()
	var piedra := _st()
	var flores := _st()
	var rayos := _st()
	var zc := nodo.position.z

	_piso(nodo, z0, z1, zc, rng)
	if not await _pausa(nodo, en_partes):
		return

	# 1) El árbol de la rama: tronco al costado, rama hacia el centro, copa grande arriba.
	var tronco_x := lado * rng.randf_range(2.8, 3.4)
	var alto := rama.y + 2.2
	_arbol(verde, madera, Vector3(tronco_x, 0, 0), alto, 0.38, rng, true)
	var largo := absf(tronco_x - rama.x) + 0.45
	var centro_rama := Vector3((tronco_x + rama.x - 0.45 * lado) * 0.5, rama.y + 0.05, 0)
	# La rama va en su propio nodo: en el Agarre Largo se hunde en el río (hundir_rama).
	var rama_madera := _st()
	var rama_verde := _st()
	_agregar(rama_madera, "cil", Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)).scaled_local(Vector3(0.11, largo, 0.11)), centro_rama), _de(CORTEZA, rng), rng)
	# Ramitas con hojas sobre la rama (sin tapar el punto donde se agarra Momo).
	for k in 2:
		var px := lerpf(tronco_x, rama.x, rng.randf_range(0.25, 0.6))
		_agregar(rama_verde, "esf", _xf(Vector3(px, rama.y + 0.35, rng.randf_range(-0.3, 0.3)), Vector3(0.6, 0.35, 0.5), rng.randf() * TAU), _de(VERDES, rng), rng)
	var nodo_rama := Node3D.new()
	nodo.add_child(nodo_rama)
	_cerrar(nodo_rama, rama_madera, mat_madera)
	_cerrar(nodo_rama, rama_verde, mat_verde)
	nodo.set_meta("rama", nodo_rama)
	nodo.set_meta("pivote", Vector3(tronco_x, rama.y, 0))
	nodo.set_meta("lado", lado)
	if nodo.get_meta("hundida", false):
		hundir_rama(nodo)

	if not await _pausa(nodo, en_partes):
		return
	# 2) Más árboles cerca del camino, de los dos lados (ahí van a estar los bichos).
	for k in 2:
		var s := -lado if k == 0 else lado
		var x := s * rng.randf_range(3.8, 6.0)
		var z := rng.randf_range(z1 - zc, z0 - zc)
		_arbol(verde, madera, Vector3(x, 0, z), rama.y + rng.randf_range(1.5, 3.5), rng.randf_range(0.3, 0.5), rng, true)

	# 3) Pared de árboles de fondo que se pierde en la niebla.
	for k in 6:
		var s := -1 if k % 2 == 0 else 1
		var x := s * rng.randf_range(6.5, 20.0)
		var z := rng.randf_range(z1 - zc, z0 - zc)
		_arbol(verde, madera, Vector3(x, 0, z), rng.randf_range(7.0, 12.0), rng.randf_range(0.35, 0.7), rng, rng.randf() < 0.7)

	if not await _pausa(nodo, en_partes):
		return
	# 4) Sotobosque: que casi no se vea pasto pelado.
	for k in 16:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 1.7, ANCHO * 0.6, rng)
		if p.y < -9.0:
			continue
		_helecho(verde, p, rng.randf_range(0.5, 1.1), rng)
	for k in 8:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 2.0, ANCHO * 0.7, rng)
		if p.y < -9.0:
			continue
		var r := rng.randf_range(0.4, 1.0)
		_agregar(verde, "esf", _xf(p + Vector3(0, r * 0.4, 0), Vector3(r * 1.3, r * 0.8, r * 1.1), rng.randf() * TAU), _de(VERDES_OSCUROS, rng), rng)
	for k in 10:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 1.5, ANCHO * 0.5, rng)
		if p.y < -9.0:
			continue
		_pasto(verde, p, rng)

	if not await _pausa(nodo, en_partes):
		return
	# 5) Piedras en la orilla del río y alguna roca grande.
	for k in 4:
		var z := rng.randf_range(z1 - zc, z0 - zc)
		var rx := rio_x(z + zc) + (RIO_ANCHO + rng.randf_range(0.0, 0.6)) * (-1 if rng.randf() < 0.5 else 1)
		var r := rng.randf_range(0.15, 0.4)
		var pp := Vector3(rx, altura(rx, z + zc) + r * 0.2, z)
		_agregar(piedra, "esf", _xf(pp, Vector3(r * 1.4, r * 0.8, r), rng.randf() * TAU), _de(PIEDRA, rng), rng)
		_agregar(verde, "esf", _xf(pp + Vector3(0, r * 0.45, 0), Vector3(r * 1.1, r * 0.4, r * 0.8), rng.randf() * TAU), _de(VERDES, rng), rng)

	# 5b) Nenúfares flotando en el río, a veces con flor.
	for k in 3:
		var z := rng.randf_range(z1 - zc, z0 - zc)
		var nx := rio_x(z + zc) + rng.randf_range(-RIO_ANCHO * 0.8, RIO_ANCHO * 0.8)
		var r := rng.randf_range(0.18, 0.32)
		_agregar(flores, "cil", _xf(Vector3(nx, -0.12, z), Vector3(r, 0.02, r), rng.randf() * TAU), Color(0.30, 0.70, 0.30), rng)
		if rng.randf() < 0.4:
			_flor(flores, Vector3(nx, -0.1, z), 0.12, Color(0.98, 0.70, 0.85), rng)

	# 5c) Flores grandes y hongos en el piso de los costados.
	for k in 5:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 2.0, 10.0, rng)
		if p.y > -9.0:
			_flor(flores, p + Vector3(0, rng.randf_range(0.15, 0.45), 0), rng.randf_range(0.15, 0.3), _de(FLORES, rng), rng)
	for k in 4:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 1.8, 9.0, rng)
		if p.y > -9.0:
			for h in rng.randi_range(1, 3):
				var hp := p + Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
				var alto_h := rng.randf_range(0.12, 0.3)
				_agregar(flores, "cil", _xf(hp + Vector3(0, alto_h * 0.5, 0), Vector3(0.04, alto_h, 0.04), 0.0), Color(0.92, 0.88, 0.80), rng)
				_agregar(flores, "esf", _xf(hp + Vector3(0, alto_h, 0), Vector3(0.14, 0.07, 0.14), 0.0), _de(HONGOS, rng), rng)

	# 5d) Rayos de luna o de sol que bajan entre las copas, de a manojos y todos con la
	# misma inclinación. A los costados: a la altura de Momo no cruzan el centro.
	if rng.randf() < 0.5:
		var x := rng.randf_range(-9.0, -4.8) if rng.randf() < 0.5 else rng.randf_range(0.5, 5.0)
		var z := rng.randf_range(z1 - zc, z0 - zc)
		for k in rng.randi_range(2, 4):
			_rayo(rayos, Vector3(x, 0, z), rng.randf_range(0.3, 1.1))
			x += rng.randf_range(0.5, 1.1)
			z += rng.randf_range(-0.4, 0.4)

	# 6) Tronco caído de vez en cuando.
	if rng.randf() < 0.6:
		var p := _punto_seco(z0 - zc, z1 - zc, zc, 2.5, 9.0, rng)
		if p.y > -9.0:
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, PI * 0.5))
			_agregar(madera, "cil", Transform3D(b.scaled_local(Vector3(0.3, rng.randf_range(2.0, 4.0), 0.3)), p + Vector3(0, 0.2, 0)), _de(CORTEZA, rng), rng)

	# 7) Lianas colgando de las copas (fuera del pasillo por donde pasa Momo).
	for k in 4:
		var s := -1 if rng.randf() < 0.5 else 1
		var x := s * rng.randf_range(2.3, 5.5)
		var z := rng.randf_range(z1 - zc, z0 - zc)
		var arriba := rama.y + rng.randf_range(1.5, 2.5)
		var largo_l := rng.randf_range(1.5, 4.5)
		_agregar(verde, "caja", _xf(Vector3(x, arriba - largo_l * 0.5, z), Vector3(0.05, largo_l, 0.05), 0.0), Color(0.24, 0.48, 0.16), rng)
		if rng.randf() < 0.5:
			_agregar(verde, "esf", _xf(Vector3(x, arriba - largo_l, z), Vector3(0.12, 0.2, 0.12), 0.0), _de(HELECHOS, rng), rng)

	if not await _pausa(nodo, en_partes):
		return
	_cerrar(nodo, verde, mat_verde)
	_cerrar(nodo, madera, mat_madera)
	_cerrar(nodo, piedra, mat_piedra)
	_cerrar(nodo, flores, mat_flor)
	_cerrar(nodo, rayos, mat_rayo)


# ------------------------------------------------------------- Piezas

static func _arbol(verde: Malla, madera: Malla, base: Vector3, alto: float, radio: float, rng: RandomNumberGenerator, con_copa: bool) -> void:
	var col := _de(CORTEZA, rng)
	_agregar(madera, "cil_fino", _xf(base + Vector3(0, alto * 0.5 - 0.3, 0), Vector3(radio, alto, radio), rng.randf() * TAU), col, rng)
	# Raíces que salen en diagonal.
	for k in 3:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var b := Basis.looking_at(dir) * Basis(Vector3.RIGHT, 0.45)
		_agregar(madera, "caja", Transform3D(b.scaled_local(Vector3(radio * 0.5, radio * 0.5, radio * 2.2)), base + dir * radio * 1.3 + Vector3(0, 0.2, 0)), col.darkened(0.1), rng)
	if not con_copa:
		return
	# Copa: varios bultos achatados, grandes y verdes.
	var top := base + Vector3(0, alto, 0)
	var r := rng.randf_range(1.8, 2.8)
	for k in 4:
		var off := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.4, 0.5), rng.randf_range(-1.2, 1.2))
		var rr := r * rng.randf_range(0.6, 1.0)
		_agregar(verde, "esf", _xf(top + off, Vector3(rr * 1.2, rr * 0.55, rr), rng.randf() * TAU), _de(VERDES, rng), rng)


## Selva lejana (fondo.gd): una hilera de árboles de `-ancho` a `ancho`, más baja en el
## medio para que se vea el cielo. Solo siluetas: pocas caras y sin textura.
static func capa_lejana(nodo: Node3D, ancho: float, alto: float, mat: Material, rng: RandomNumberGenerator) -> void:
	var st := _st()
	var x := -ancho
	while x < ancho:
		var h := alto * rng.randf_range(0.65, 1.1) * lerpf(0.75, 1.0, smoothstep(4.0, 30.0, absf(x)))
		var base := Vector3(x, 0, rng.randf_range(-3.0, 3.0))
		_agregar(st, "cil_fino", _xf(base + Vector3(0, h * 0.5, 0), Vector3(alto * 0.04, h, alto * 0.04), 0.0), Color(0.8, 0.85, 0.85), rng)
		for k in 3:
			var r := alto * rng.randf_range(0.16, 0.26)
			var off := Vector3(rng.randf_range(-r, r), h - r * 0.7 * k, 0)
			_agregar(st, "esf", _xf(base + off, Vector3(r * 1.3, r * 0.7, r), rng.randf() * TAU), Color(0.85, 0.98, 0.9), rng)
		x += alto * rng.randf_range(0.2, 0.45)
	_cerrar(nodo, st, mat)


## Un rayo: franja plana desde el piso hasta las copas. UV.x cruza el ancho, UV.y sube.
static func _rayo(st: Malla, p: Vector3, ancho: float) -> void:
	var a := p - Vector3(ancho * 0.5, 0, 0)
	var b := p + Vector3(ancho * 0.5, 0, 0)
	var sube := HACIA_LUZ * 9.0
	st.v.append_array(PackedVector3Array([a, a + sube, b, b, a + sube, b + sube]))
	st.uv.append_array(PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]))
	for k in 6:
		st.col.append(Color.WHITE)


static func _helecho(st: Malla, p: Vector3, tam: float, rng: RandomNumberGenerator) -> void:
	var hojas := rng.randi_range(5, 8)
	var col: Color = _de(HELECHOS, rng)
	for k in hojas:
		var a := TAU * k / hojas + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var lado := dir.cross(Vector3.UP).normalized() * 0.12 * tam
		var largo := tam * rng.randf_range(0.7, 1.1)
		var punta := p + dir * largo + Vector3(0, tam * rng.randf_range(0.2, 0.5), 0)
		var medio := p + dir * largo * 0.45 + Vector3(0, tam * 0.45, 0)
		var c := col * rng.randf_range(0.85, 1.12)
		_tri_doble(st, [p, medio + lado, punta], c)
		_tri_doble(st, [p, punta, medio - lado], c * 0.9)


static func _flor(st: Malla, p: Vector3, tam: float, color: Color, rng: RandomNumberGenerator) -> void:
	var petalos := 5
	var giro := rng.randf() * TAU
	for k in petalos:
		var a := giro + TAU * k / petalos
		var dir := Vector3(cos(a), 0.25, sin(a))
		var lado := Vector3(-sin(a), 0, cos(a)) * tam * 0.45
		_tri_doble(st, [p, p + dir * tam + lado, p + dir * tam * 1.6], color * rng.randf_range(0.9, 1.1))
		_tri_doble(st, [p, p + dir * tam * 1.6, p + dir * tam - lado], color * 0.85)
	_agregar(st, "esf", _xf(p + Vector3(0, 0.03, 0), Vector3.ONE * tam * 0.3, 0.0), Color(1.0, 0.9, 0.3), rng)


static func _pasto(st: Malla, p: Vector3, rng: RandomNumberGenerator) -> void:
	var col: Color = _de(HELECHOS, rng)
	for k in 5:
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var alto := rng.randf_range(0.25, 0.5)
		var incl := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		var ancho := Vector3(0.04, 0, 0.0).rotated(Vector3.UP, rng.randf() * PI)
		_tri_doble(st, [p + off - ancho, p + off + ancho, p + off + incl + Vector3(0, alto, 0)], col * rng.randf_range(0.8, 1.15))


## Piso del tramo (relieve con parches de color) y el agua del río.
static func _piso(nodo: Node3D, z0: float, z1: float, zc: float, rng: RandomNumberGenerator) -> void:
	var st := _st()
	var filas := maxi(1, ceili(absf(z0 - z1) / 1.2))
	var columnas := int(ANCHO * 2.0 / PASO_X)
	for j in filas:
		var za := lerpf(z0, z1, float(j) / filas)
		var zb := lerpf(z0, z1, float(j + 1) / filas)
		for i in columnas:
			var xa := -ANCHO + i * PASO_X
			var xb := xa + PASO_X
			var a := Vector3(xa, altura(xa, za), za - zc)
			var b := Vector3(xb, altura(xb, za), za - zc)
			var c := Vector3(xa, altura(xa, zb), zb - zc)
			var d := Vector3(xb, altura(xb, zb), zb - zc)
			# El color sale de la posición, así dos tramos vecinos combinan.
			_tri(st, [a, c, b], _color_piso(xa, za, 0))
			_tri(st, [b, c, d], _color_piso(xa, za, 1))
	_cerrar(nodo, st, mat_piso)

	# Agua: una franja que sigue al cauce, un poco por debajo de las orillas.
	var agua := _st()
	for j in filas * 2:
		var za := lerpf(z0, z1, float(j) / (filas * 2))
		var zb := lerpf(z0, z1, float(j + 1) / (filas * 2))
		var ca := rio_x(za)
		var cb := rio_x(zb)
		var w := RIO_ANCHO + 0.5
		var a := Vector3(ca - w, -0.15, za - zc)
		var b := Vector3(ca + w, -0.15, za - zc)
		var c := Vector3(cb - w, -0.15, zb - zc)
		var d := Vector3(cb + w, -0.15, zb - zc)
		_tri(agua, [a, c, b], Color.WHITE)
		_tri(agua, [b, c, d], Color.WHITE)
	_cerrar(nodo, agua, mat_agua)


static func _color_piso(x: float, z: float, mitad: int) -> Color:
	var h := absi(hash(Vector3i(roundi(x * 10.0), roundi(z * 10.0), mitad)))
	var col: Color = PISO[h % PISO.size()]
	return col * (0.85 + float((h / 7) % 30) / 100.0)


## Punto al azar sobre el piso seco (lejos del agua y fuera del centro si hace falta).
## Devuelve y = -10 si no encontró lugar.
static func _punto_seco(za: float, zb: float, zc: float, x_min: float, x_max: float, rng: RandomNumberGenerator) -> Vector3:
	for intento in 4:
		var x := rng.randf_range(x_min, x_max) * (-1 if rng.randf() < 0.5 else 1)
		var z := rng.randf_range(minf(za, zb), maxf(za, zb))
		if absf(x - rio_x(z + zc)) > RIO_ANCHO + 0.6:
			return Vector3(x, altura(x, z + zc), z)
	return Vector3(0, -10, 0)


# ------------------------------------------------------------- Mallas juntas

## Malla en construcción: los vértices se juntan en arrays empaquetados y se
## arma la malla de una sola vez (mucho más rápido que SurfaceTool vértice por
## vértice, que en el navegador hacía pegar un tirón con cada rama nueva).
class Malla:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()


static func _st() -> Malla:
	return Malla.new()


static func _cerrar(nodo: Node3D, st: Malla, mat: Material) -> void:
	if st.v.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st.v
	arr[Mesh.ARRAY_TEX_UV] = st.uv
	arr[Mesh.ARRAY_COLOR] = st.col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)


static func _xf(pos: Vector3, escala: Vector3, giro_y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro_y).scaled_local(escala), pos)


static func _de(paleta: Array, rng: RandomNumberGenerator) -> Color:
	return paleta[rng.randi() % paleta.size()]


## Formas base de tamaño 1 (low-poly), guardadas una sola vez.
static func _forma(nombre: String) -> Array:
	if not _arrays.has(nombre):
		var m: PrimitiveMesh
		match nombre:
			"esf":
				m = PS1.sphere(1.0, 7, 4)
			"caja":
				m = PS1.box(Vector3.ONE)
			"cil":
				m = PS1.cylinder(1.0, 1.0, 5)
			"cil_fino":
				m = PS1.cylinder(1.0, 1.0, 6, 0.7)
		_arrays[nombre] = m.get_mesh_arrays()
	return _arrays[nombre]


## Agrega una forma transformada, con el color variando un poco en cada cara.
static func _agregar(st: Malla, nombre: String, xf: Transform3D, color: Color, rng: RandomNumberGenerator) -> void:
	var forma := _expandida(nombre)
	var v: PackedVector3Array = forma[0]
	st.v.append_array(xf * v)
	st.uv.append_array(forma[1])
	var n := st.col.size()
	st.col.resize(n + v.size())
	for k in v.size() / 3:
		var cara := color * rng.randf_range(0.82, 1.12)
		cara.a = 1.0
		st.col[n] = cara
		st.col[n + 1] = cara
		st.col[n + 2] = cara
		n += 3


static var _expandidas := {}


## La forma base con los vértices ya repetidos en el orden de los triángulos
## (sin índices), para agregarla entera de un saque.
static func _expandida(nombre: String) -> Array:
	if not _expandidas.has(nombre):
		var arr := _forma(nombre)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var ev := PackedVector3Array()
		var euv := PackedVector2Array()
		for i in idx:
			ev.append(v[i])
			euv.append(uv[i])
		_expandidas[nombre] = [ev, euv]
	return _expandidas[nombre]


static func _tri(st: Malla, p: Array, color: Color) -> void:
	color.a = 1.0
	for k in 3:
		var q: Vector3 = p[k]
		st.col.append(color)
		st.uv.append(Vector2(q.x, q.z))
		st.v.append(q)


static func _tri_doble(st: Malla, p: Array, color: Color) -> void:
	_tri(st, p, color)
	_tri(st, [p[0], p[2], p[1]], color)
