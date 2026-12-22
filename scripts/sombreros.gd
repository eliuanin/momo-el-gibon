class_name Sombreros
## Los sombreros de Momo. Cada uno es un Node3D con el origen en el centro de la
## cabeza (radio 0,2) que mira hacia -Z. En el juego se ven de atrás, así que se
## tienen que reconocer desde ahí. Las frutas van enteras y atadas con liana.

const LIANA := Color(0.20, 0.55, 0.15)
const HOJA := Color(0.25, 0.62, 0.18)
const CABITO := Color(0.36, 0.24, 0.12)
const NEGRO_PIRATA := Color(0.10, 0.09, 0.13)
const CALAVERA: PackedStringArray = [
	"................",
	"................",
	".....######.....",
	"....########....",
	"....#..##..#....",
	"....#..##..#....",
	"....###..###....",
	".....######.....",
	".##..#.##.#..##.",
	".###........###.",
	"...###....###...",
	".....######.....",
	"...###....###...",
	".###........###.",
	".##..........##.",
	"................",
]


static func crear(id: String) -> Node3D:
	var s := Node3D.new()
	match id:
		"manzana": _manzana(s)
		"sandia": _sandia(s)
		"uvas": _uvas(s)
		"mandarinas": _mandarinas(s)
		"pirata": _pirata(s)
		_: _banana(s)
	return s


## Banana curva de adelante hacia atrás (versión B, el casco de siempre).
static func _banana(s: Node3D) -> void:
	var banana := PS1.mat(Color(0.98, 0.82, 0.20))
	var r := 0.22
	var segs := 6
	for i in segs:
		var t := float(i) / float(segs - 1)  # 0 = frente, 1 = nuca
		var a := lerpf(-70.0, 70.0, t)
		var thick := 0.075 * (1.0 - absf(t - 0.5) * 0.8)
		var p := Vector3(0, r * cos(deg_to_rad(a)), r * sin(deg_to_rad(a)))
		PS1.add_mesh(s, PS1.box(Vector3(thick * 1.3, thick, 0.075)), banana, p, Vector3(a, 0, 0))
	PS1.add_mesh(s, PS1.box(Vector3(0.035, 0.035, 0.04)), PS1.mat(Color(0.25, 0.20, 0.10)), Vector3(0, r * cos(deg_to_rad(-84.0)), r * sin(deg_to_rad(-84.0))), Vector3(-84, 0, 0))
	PS1.add_mesh(s, PS1.box(Vector3(0.025, 0.025, 0.05)), PS1.mat(Color(0.45, 0.4, 0.15)), Vector3(0, r * cos(deg_to_rad(86.0)), r * sin(deg_to_rad(86.0))), Vector3(86, 0, 0))
	_atar(s)


static func _manzana(s: Node3D) -> void:
	var roja := _lustrada(Color(0.86, 0.10, 0.10), "", 0.6)
	var perfil := PackedVector2Array([Vector2(0.15, 0.05), Vector2(0.20, 0.09), Vector2(0.24, 0.19), Vector2(0.22, 0.29), Vector2(0.145, 0.345), Vector2(0.06, 0.33), Vector2(0.0, 0.28)])
	PS1.add_mesh(s, PS1.torneado(perfil, 9), roja)
	PS1.add_mesh(s, PS1.cylinder(0.014, 0.14, 4, 0.02), PS1.mat(CABITO), Vector3(0.01, 0.36, 0), Vector3(0, 0, -12))
	_hoja(s, Vector3(0.085, 0.40, 0.0), Vector3(0, 0, 20), 0.085)
	_atar(s)


## Media sandía puesta como casco: cáscara a rayas y, en el borde, lo blanco y lo rojo.
static func _sandia(s: Node3D) -> void:
	var casco := Node3D.new()
	casco.rotation_degrees.x = 14.0  # el frente levantado, para que se le vea la cara
	s.add_child(casco)
	var cascara := _lustrada(Color(0.30, 0.72, 0.20), "sandia", 0.35)
	cascara.set_shader_parameter("uv_scale", Vector2(3, 1))
	var perfil := PackedVector2Array([Vector2(0.265, 0.10), Vector2(0.262, 0.17), Vector2(0.225, 0.25), Vector2(0.15, 0.31), Vector2(0.0, 0.34)])
	PS1.add_mesh(casco, PS1.torneado(perfil, 12), cascara)
	PS1.add_mesh(casco, PS1.torneado(PackedVector2Array([Vector2(0.256, 0.075), Vector2(0.265, 0.10)]), 12), PS1.mat(Color(0.90, 0.97, 0.78)))
	PS1.add_mesh(casco, PS1.torneado(PackedVector2Array([Vector2(0.17, 0.03), Vector2(0.235, 0.03), Vector2(0.256, 0.075)]), 12), PS1.mat(Color(0.95, 0.20, 0.24)))
	var semilla := PS1.mat(Color(0.08, 0.05, 0.05))
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		PS1.add_mesh(casco, PS1.box(Vector3(0.018, 0.026, 0.018)), semilla, Vector3(0.238 * cos(a), 0.052, 0.238 * sin(a)))
	PS1.add_mesh(casco, PS1.cylinder(0.016, 0.07, 4, 0.01), PS1.mat(CABITO), Vector3(0, 0.36, 0), Vector3(20, 0, 15))
	_atar(s)


## Racimo de uvas: tres pisos que se achican, y un par que le cuelgan en la nuca.
static func _uvas(s: Node3D) -> void:
	var uva := _lustrada(Color(0.50, 0.16, 0.66), "", 0.7)
	var uva_clara := _lustrada(Color(0.64, 0.28, 0.80), "", 0.7)
	var pisos: Array[Vector3] = [Vector3(7, 0.165, 0.15), Vector3(5, 0.105, 0.245), Vector3(1, 0.0, 0.32)]  # cuántas, radio y altura
	for p in pisos.size():
		for i in int(pisos[p].x):
			var a := TAU * (i + 0.5 * p) / pisos[p].x + PI * 0.5
			var pos := Vector3(pisos[p].y * cos(a), pisos[p].z, pisos[p].y * sin(a))
			PS1.add_mesh(s, PS1.sphere(0.078, 7, 5), uva if (i + p) % 2 == 0 else uva_clara, pos)
	PS1.add_mesh(s, PS1.sphere(0.07, 7, 5), uva_clara, Vector3(-0.055, 0.05, 0.215))
	PS1.add_mesh(s, PS1.sphere(0.065, 7, 5), uva, Vector3(0.045, 0.0, 0.225))
	PS1.add_mesh(s, PS1.cylinder(0.014, 0.11, 4), PS1.mat(CABITO), Vector3(0, 0.425, 0), Vector3(0, 0, 14))
	_hoja(s, Vector3(0.09, 0.40, 0.01), Vector3(0, 0, -12), 0.10)
	_hoja(s, Vector3(-0.09, 0.39, 0.02), Vector3(0, 0, 14), 0.10)
	_atar(s)


## Montoncito de mandarinas: tres abajo y una arriba, cada una con su hojita.
static func _mandarinas(s: Node3D) -> void:
	var naranja := _lustrada(Color(1.0, 0.50, 0.06), "cascara", 0.45)
	naranja.set_shader_parameter("uv_scale", Vector2(2, 1))
	var lugares := [Vector3(-0.115, 0.21, 0.065), Vector3(0.115, 0.21, 0.065), Vector3(0.0, 0.21, -0.125), Vector3(0.0, 0.365, 0.005)]
	for i in lugares.size():
		var p: Vector3 = lugares[i]
		PS1.add_mesh(s, PS1.sphere(0.12, 8, 5), naranja, p, Vector3(0, 40.0 * i, 0), Vector3(1.0, 0.82, 1.0))
		PS1.add_mesh(s, PS1.box(Vector3(0.022, 0.025, 0.022)), PS1.mat(CABITO), p + Vector3(0, 0.10, 0))
		var hacia := 1.0 if p.x >= 0.0 else -1.0
		_hoja(s, p + Vector3(0.05 * hacia, 0.105, 0.0), Vector3(0, 0, 12.0 * hacia), 0.055)
	_atar(s)


## Sombrero pirata de dos alas levantadas, con ribete dorado. La calavera va adelante
## y también atrás, porque jugando Momo se ve de espaldas.
static func _pirata(s: Node3D) -> void:
	var negro := PS1.mat(NEGRO_PIRATA)
	var oro := _lustrada(Color(0.98, 0.76, 0.20), "", 0.6)
	var dibujo := PS1.mat(Color.WHITE)
	dibujo.set_shader_parameter("tex", PS1.textura_dibujo("calavera", CALAVERA, NEGRO_PIRATA))
	PS1.add_mesh(s, PS1.torneado(PackedVector2Array([Vector2(0.215, 0.06), Vector2(0.20, 0.20), Vector2(0.13, 0.29), Vector2(0.0, 0.31)]), 8), negro)
	# De una punta a la otra: x, borde de abajo, borde de arriba y separación del centro.
	var ala := [[-0.38, 0.08, 0.13, 0.0], [-0.30, 0.05, 0.22, 0.12], [-0.20, 0.04, 0.30, 0.20], [-0.09, 0.04, 0.37, 0.235],
		[0.09, 0.04, 0.37, 0.235], [0.20, 0.04, 0.30, 0.20], [0.30, 0.05, 0.22, 0.12], [0.38, 0.08, 0.13, 0.0]]
	for lado in [-1.0, 1.0]:
		var abajo := PackedVector3Array()
		var arriba := PackedVector3Array()
		var ribete_abajo := PackedVector3Array()
		var ribete_arriba := PackedVector3Array()
		for p in ala:
			abajo.append(Vector3(p[0], p[1], p[3] * lado))
			arriba.append(Vector3(p[0], p[2], p[3] * lado))
			ribete_abajo.append(Vector3(p[0] * 1.02, p[2] - 0.02, (p[3] + 0.012) * lado))
			ribete_arriba.append(Vector3(p[0] * 1.02, p[2] + 0.02, (p[3] + 0.012) * lado))
		PS1.add_mesh(s, PS1.lamina(abajo, arriba), negro)
		PS1.add_mesh(s, PS1.lamina(ribete_abajo, ribete_arriba), oro)
		var cuadro := QuadMesh.new()
		cuadro.size = Vector2(0.25, 0.25)
		PS1.add_mesh(s, cuadro, dibujo, Vector3(0, 0.195, 0.25 * lado), Vector3(0, 0.0 if lado > 0.0 else 180.0, 0))


static func _lustrada(color: Color, textura: String, brillo: float) -> ShaderMaterial:
	var m := PS1.mat(color, textura)
	m.set_shader_parameter("brillo", brillo)
	return m


static func _hoja(s: Node3D, pos: Vector3, rot: Vector3, largo: float) -> void:
	PS1.add_mesh(s, PS1.sphere(1.0, 4, 2), PS1.mat(HOJA), pos, rot, Vector3(largo, 0.016, largo * 0.55))


## Liana que baja por los costados y pasa por debajo del mentón.
static func _atar(s: Node3D) -> void:
	var liana := PS1.mat(LIANA)
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(s, PS1.box(Vector3(0.015, 0.3, 0.02)), liana, Vector3(0.19 * sx, -0.02, 0.0), Vector3(0, 0, 8.0 * sx))
	PS1.add_mesh(s, PS1.box(Vector3(0.36, 0.015, 0.02)), liana, Vector3(0, -0.17, -0.06))
