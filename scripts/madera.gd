class_name Madera
## Piezas 3D para los carteles, con el mismo material PS1 que la selva: tablas de corteza,
## troncos, hojas, lianas y teclas. Se miden en píxeles del HUD: (x, y) desde la esquina de
## arriba a la izquierda de la vista, y `z` hacia la cámara.

const PX := 0.025  # cuánto mide un píxel en el espacio 3D
const LEJOS := 7.0  # cámara: antes de donde arranca la niebla
const BANANA := Color(1.35, 1.02, 0.14)  # la cresta de Momo, con más luz para que resalte
const BRILLO_LETRAS := 0.35
const LIANA := Color(0.30, 0.58, 0.18)

static var _mats := {}


## Una vista transparente donde armar un cartel. Las piezas van adentro de `piezas(vista)`.
static func vista(tam: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = tam
	v.own_world_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var c := Camera3D.new()
	c.position.z = LEJOS
	c.fov = rad_to_deg(2.0 * atan(tam.y * PX * 0.5 / LEJOS))
	v.add_child(c)
	var raiz := Node3D.new()
	raiz.name = "Piezas"
	raiz.scale = Vector3.ONE * PX
	raiz.position = Vector3(-tam.x, tam.y, 0) * PX * 0.5
	v.add_child(raiz)
	return v


static func piezas(v: SubViewport) -> Node3D:
	return v.get_node("Piezas")


## Los mismos tonos de la selva, que los pinta más cargados que un material común.
static func _de_la_selva(color: Color, luz: float) -> Color:
	var c := color.srgb_to_linear()
	return Color(c.r * luz, c.g * luz, c.b * luz)


static func _mat(color: Color, textura := "", uv := Vector2.ONE) -> ShaderMaterial:
	var clave := [color, textura, uv]
	if not _mats.has(clave):
		_mats[clave] = PS1.mat(color, textura, uv)
	return _mats[clave]


## Tabla de corteza despareja: puntas rotas, bordes torcidos y la cara con facetas.
static func tabla(donde: Node3D, r: Rect2, semilla: int, giro := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var n := maxi(3, roundi(r.size.x / 26.0))
	var filas := []  # por columna: borde de arriba, medio y borde de abajo
	for i in n + 1:
		var x := r.size.x * (float(i) / n - 0.5)
		var punta := i == 0 or i == n
		if not punta:
			x += rng.randf_range(-5, 5)
		var alto := r.size.y * 0.5
		var col := []
		for k: int in [1, 0, -1]:
			var afuera := rng.randf_range(-3.5, 1.0) * (-1.0 if i == 0 else 1.0) if punta else 0.0
			var y := k * alto + (rng.randf_range(-1.2, 0.6) * k if k != 0 else rng.randf_range(-2, 2))
			col.append(Vector3(x + afuera, y, rng.randf_range(1.5, 5.0) if k == 0 else 0.0))
		filas.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var atras := Vector3(0, 0, -7)
	for i in n:
		var a: Array = filas[i]
		var b: Array = filas[i + 1]
		for k in 2:
			_cara(st, a[k], b[k], b[k + 1], a[k + 1])
		_cara(st, a[0] + atras, b[0] + atras, b[0], a[0])
		_cara(st, a[2], b[2], b[2] + atras, a[2] + atras)
	PS1.add_mesh(donde, st.commit(), _mat(_de_la_selva(Selva.CORTEZA[semilla % 3], 3.6), "corteza"), Vector3(r.get_center().x, -r.get_center().y, 0), Vector3(0, 0, giro))


## Cuadrado visto de frente (a, b arriba; c, d abajo), con la veta a lo largo.
static func _cara(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		st.set_uv(Vector2((p.y + p.z) / 13.0, p.x / 60.0))
		st.add_vertex(p)


## Tronquito de seis caras entre dos puntos.
static func palo(donde: Node3D, de: Vector2, hasta: Vector2, radio: float, color: Color, textura := "", z := 0.0) -> void:
	var eje := Vector3(hasta.x - de.x, de.y - hasta.y, 0)
	var medio := (de + hasta) * 0.5
	PS1.add_mesh(donde, PS1.cylinder(radio, eje.length(), 6), _mat(color, textura, Vector2(1, 1)),
			Vector3(medio.x, -medio.y, z), Vector3(0, 0, rad_to_deg(Vector2(eje.x, eje.y).angle()) - 90.0))


## Letra de MOMO armada con palos gordos color banana. Devuelve el nodo, para hamacarla.
static func letra(donde: Node3D, l: String, centro: Vector2, radio := 4.6) -> Node3D:
	var nodo := Node3D.new()
	nodo.position = Vector3(centro.x, -centro.y, 0)
	donde.add_child(nodo)
	var pts := PackedVector2Array()
	if l == "O":
		for i in 9:
			pts.append(Vector2(11.0, 12.5) * Vector2.from_angle(TAU * (i + 0.5) / 8.0))
	else:
		pts = PackedVector2Array([Vector2(-11, 12), Vector2(-10, -12), Vector2(0, 3), Vector2(10, -12), Vector2(11, 12)])
	_mat(BANANA, "pelo").set_shader_parameter("brillo", BRILLO_LETRAS)
	for i in pts.size() - 1:
		palo(nodo, pts[i], pts[i + 1], radio, BANANA, "pelo")
	for p in pts:
		PS1.add_mesh(nodo, PS1.sphere(radio, 6, 4), _mat(BANANA, "pelo"), Vector3(p.x, -p.y, 0))
	return nodo


## Liana que cuelga desde `de` hasta `hasta`, con alguna hoja.
static func liana(donde: Node3D, de: Vector2, hasta: Vector2, z := -4.0) -> void:
	var medio := (de + hasta) * 0.5 + Vector2(1.5, 0)
	palo(donde, de, medio, 1.1, LIANA, "", z)
	palo(donde, medio, hasta, 1.1, LIANA, "", z)


## Mata de hojas de dos caras, abiertas en abanico alrededor de `p`.
static func hojas(donde: Node3D, p: Vector2, angulos: Array, largo := 13.0) -> void:
	for i in angulos.size():
		var dir := Vector2.from_angle(deg_to_rad(angulos[i]))
		var ancho := Vector2(-dir.y, dir.x) * largo * 0.27
		var eje := PackedVector3Array()
		var arriba := PackedVector3Array()
		var abajo := PackedVector3Array()
		for k in 4:
			var c := dir * largo * k / 3.0
			var g: float = [0.25, 1.0, 0.8, 0.0][k]
			eje.append(Vector3(c.x, -c.y, 5.0 + [0.0, 3.0, 3.0, 0.0][k]))
			arriba.append(Vector3(c.x + ancho.x * g, -c.y - ancho.y * g, 5.0))
			abajo.append(Vector3(c.x - ancho.x * g, -c.y + ancho.y * g, 5.0))
		var mat := _mat(_de_la_selva(Selva.VERDES[i % Selva.VERDES.size()], 2.2), "pelo")
		for lado in [arriba, abajo]:
			PS1.add_mesh(donde, PS1.lamina(eje, lado), mat, Vector3(p.x, -p.y, i * 0.5))


## Tecla de piedra teñida, con los cantos en bisel. Devuelve el nodo, para poder hundirla.
static func tecla(donde: Node3D, r: Rect2, color: Color) -> Node3D:
	var a := r.size * 0.5
	var b := a - Vector2(3, 3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := [Vector3(-a.x, a.y, 3), Vector3(a.x, a.y, 3), Vector3(a.x, -a.y, 3), Vector3(-a.x, -a.y, 3)]
	var cara := [Vector3(-b.x, b.y, 8), Vector3(b.x, b.y, 8), Vector3(b.x, -b.y, 8), Vector3(-b.x, -b.y, 8)]
	_cara(st, cara[0], cara[1], cara[2], cara[3])
	for i in 4:
		_cara(st, base[i], base[(i + 1) % 4], cara[(i + 1) % 4], cara[i])
	return PS1.add_mesh(donde, st.commit(), _mat(color, "pasto"), Vector3(r.get_center().x, -r.get_center().y, 0))
