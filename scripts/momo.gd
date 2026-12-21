class_name Momo
extends Node3D
## Momo, la cría de gibón. Modelo low-poly armado con primitivas.
## Mira hacia -Z (hacia adelante del camino); la cámara lo ve de espaldas.
## El origen es el centro del torso. Ficha completa: docs/PERSONAJE_MOMO.md

const FUR := Color(0.30, 0.18, 0.10)
const FUR_LIGHT := Color(0.55, 0.38, 0.22)
const WHITE := Color(0.92, 0.90, 0.85)
const FACE := Color(0.12, 0.08, 0.06)
const BANANA := Color(0.98, 0.82, 0.20)
const BANANA_TIP := Color(0.25, 0.20, 0.10)
const VINE := Color(0.20, 0.55, 0.15)

const SHOULDER_L := Vector3(-0.22, 0.22, 0.0)
const SHOULDER_R := Vector3(0.22, 0.22, 0.0)
# Brazo articulado (versión B de blender/momo_brazos.py): hombro, brazo, codo,
# antebrazo y mano blanca con los dedos en gancho. Mismas formas que en Blender,
# pero más largo, porque en el juego las ramas quedan lejos.
const BRAZO := 0.56  # hombro → codo
const ANTEBRAZO := 0.52  # codo → muñeca
const MANO := 0.07  # muñeca → centro de la mano (donde agarra)
# Aunque la mano quede lejos, el codo nunca se estira del todo: el brazo se
# alarga como goma pero siempre se le ve la quebradita (es de dibujito).
const DOBLEZ_MIN := 0.94
const DOBLEZ_FLOJO := 0.8  # brazo suelto colgando: codo doblado, que se note
# Hacia dónde sale el codo (en el espacio de Momo, para el brazo derecho):
# hacia afuera y para atrás, como en la versión B.
const CODO_HACIA := Vector3(0.8, 0.1, 0.65)

var arm_l: Node3D  # brazo (hombro → codo)
var arm_r: Node3D
var forearm_l: Node3D  # antebrazo (codo → muñeca)
var forearm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var hand_l: Node3D
var hand_r: Node3D
var head: Node3D
var helmet: Node3D
var legs: Node3D


func _ready() -> void:
	_build()


func _build() -> void:
	var fur := PS1.mat(FUR, "pelo", Vector2(2, 2))
	var fur_light := PS1.mat(FUR_LIGHT, "pelo", Vector2(2, 2))
	var white := PS1.mat(WHITE)
	var face := PS1.mat(FACE)
	var eye_shine := PS1.mat(Color.WHITE, "", Vector2.ONE, false, true)

	# Torso chico de cría y panza más clara (adelante, -Z).
	PS1.add_mesh(self, PS1.sphere(0.22), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.25, 0.9))
	PS1.add_mesh(self, PS1.sphere(0.16), fur_light, Vector3(0, -0.02, -0.1), Vector3.ZERO, Vector3(1.0, 1.3, 0.7))

	# Cabeza grande (1,3× la de un adulto).
	head = Node3D.new()
	head.position = Vector3(0, 0.42, 0)
	add_child(head)
	PS1.add_mesh(head, PS1.sphere(0.2), fur)
	PS1.add_mesh(head, PS1.sphere(0.17), white, Vector3(0, -0.01, -0.09), Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
	PS1.add_mesh(head, PS1.sphere(0.13), face, Vector3(0, -0.02, -0.13), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(head, PS1.sphere(0.045, 5, 3), face, Vector3(0.05 * sx, 0.02, -0.19))
		PS1.add_mesh(head, PS1.box(Vector3(0.02, 0.02, 0.01)), eye_shine, Vector3(0.06 * sx, 0.035, -0.235))
	PS1.add_mesh(head, PS1.box(Vector3(0.06, 0.01, 0.01)), PS1.mat(Color(0.05, 0.03, 0.02)), Vector3(0, -0.08, -0.2))

	# Casco de banana (versión B): banana curva de adelante hacia atrás, atada con liana.
	helmet = Node3D.new()
	head.add_child(helmet)
	var banana := PS1.mat(BANANA)
	var r := 0.22
	var segs := 6
	for i in segs:
		var t := float(i) / float(segs - 1)  # 0 = frente, 1 = nuca
		var a := lerpf(-70.0, 70.0, t)
		var thick := 0.075 * (1.0 - absf(t - 0.5) * 0.8)
		var p := Vector3(0, r * cos(deg_to_rad(a)), r * sin(deg_to_rad(a)))
		PS1.add_mesh(helmet, PS1.box(Vector3(thick * 1.3, thick, 0.075)), banana, p, Vector3(a, 0, 0))
	PS1.add_mesh(helmet, PS1.box(Vector3(0.035, 0.035, 0.04)), PS1.mat(BANANA_TIP), Vector3(0, r * cos(deg_to_rad(-84.0)), r * sin(deg_to_rad(-84.0))), Vector3(-84, 0, 0))
	PS1.add_mesh(helmet, PS1.box(Vector3(0.025, 0.025, 0.05)), PS1.mat(Color(0.45, 0.4, 0.15)), Vector3(0, r * cos(deg_to_rad(86.0)), r * sin(deg_to_rad(86.0))), Vector3(86, 0, 0))
	var vine := PS1.mat(VINE)
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(helmet, PS1.box(Vector3(0.015, 0.3, 0.02)), vine, Vector3(0.19 * sx, -0.02, 0.0), Vector3(0, 0, 8.0 * sx))
	PS1.add_mesh(helmet, PS1.box(Vector3(0.36, 0.015, 0.02)), vine, Vector3(0, -0.17, -0.06))

	# Piernas cortas con pies blancos.
	legs = Node3D.new()
	legs.position = Vector3(0, -0.22, 0)
	add_child(legs)
	for sx in [-1.0, 1.0]:
		PS1.add_mesh(legs, PS1.cylinder(0.05, 0.22), fur, Vector3(0.09 * sx, -0.11, 0))
		PS1.add_mesh(legs, PS1.box(Vector3(0.08, 0.05, 0.12)), white, Vector3(0.09 * sx, -0.24, -0.02))

	# Brazos larguísimos y articulados. El hombro es una bola de pelo pegada al
	# torso, así el brazo no queda flotando al costado.
	for sh in [SHOULDER_L, SHOULDER_R]:
		PS1.add_mesh(self, PS1.sphere(0.085), fur, Vector3(sh.x * 0.95, sh.y + 0.015, 0.0))
	arm_l = _make_segment(0.052, 0.040, fur)
	arm_r = _make_segment(0.052, 0.040, fur)
	forearm_l = _make_segment(0.040, 0.030, fur)
	forearm_r = _make_segment(0.040, 0.030, fur)
	elbow_l = PS1.add_mesh(self, PS1.sphere(0.055), fur)
	elbow_r = PS1.add_mesh(self, PS1.sphere(0.055), fur)
	hand_l = _make_hand(white, -1.0)
	hand_r = _make_hand(white, 1.0)


## Un tramo de brazo: cilindro (que se afina) de largo 1, de 0 a 1 en el eje Y del pivote.
func _make_segment(r0: float, r1: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	PS1.add_mesh(pivot, PS1.cylinder(r0, 1.0, 5, r1), material, Vector3(0, 0.5, 0))
	return pivot


## Mano blanca de gibón: muñeca, palma alargada, pulgar corto y dedos en gancho.
## El origen es donde agarra; el eje Y apunta desde la muñeca hacia los dedos y
## el gancho se cierra hacia -Z (hacia adelante, sobre la rama).
func _make_hand(material: Material, side: float) -> Node3D:
	var hand := Node3D.new()
	add_child(hand)
	PS1.add_mesh(hand, PS1.sphere(0.032, 5, 3), material, Vector3(0, -MANO, 0))
	PS1.add_mesh(hand, PS1.sphere(1.0, 6, 4), material, Vector3(0, -0.015, 0), Vector3.ZERO, Vector3(0.040, 0.058, 0.026))
	PS1.add_mesh(hand, PS1.cylinder(0.012, 0.045, 4, 0.009), material, Vector3(-0.038 * side, -0.035, -0.02), Vector3(-35, 0, 30 * side))
	# Dedos: un bloquecito derecho y la punta doblada para adelante (el gancho).
	PS1.add_mesh(hand, PS1.box(Vector3(0.07, 0.045, 0.022)), material, Vector3(0, 0.045, 0))
	PS1.add_mesh(hand, PS1.box(Vector3(0.066, 0.035, 0.02)), material, Vector3(0, 0.072, -0.02), Vector3(-70, 0, 0))
	return hand


## Apunta cada brazo a un punto del mundo (la mano queda justo ahí).
func set_hands(left_target: Vector3, right_target: Vector3) -> void:
	_aim(arm_l, forearm_l, elbow_l, hand_l, SHOULDER_L, left_target, -1.0)
	_aim(arm_r, forearm_r, elbow_r, hand_r, SHOULDER_R, right_target, 1.0)


func shoulder_global(side: int) -> Vector3:
	return to_global(SHOULDER_L if side < 0 else SHOULDER_R)


## Brazo de dos tramos: con el hombro y la mano fijos, busca dónde va el codo
## (como un compás) y lo saca hacia afuera y para atrás.
func _aim(upper: Node3D, fore: Node3D, elbow: Node3D, hand: Node3D, shoulder: Vector3, target_global: Vector3, side: float) -> void:
	var s := to_global(shoulder)
	var d := target_global - s
	var dist := maxf(d.length(), 0.05)
	var dir := d / dist
	# La muñeca queda un poco antes del punto donde agarra la mano.
	var largo := maxf(dist - MANO, 0.05)
	var muneca := s + dir * largo
	# Si no llega, los dos tramos se alargan parejo pero el codo sigue quebrado.
	var estira := maxf(1.0, largo / (DOBLEZ_MIN * (BRAZO + ANTEBRAZO)))
	# Brazo suelto colgando para abajo: casi derecho y relajado (se acorta un poco
	# en vez de doblarse mucho).
	var floja := smoothstep(0.2, 0.7, -dir.dot(global_basis.y.normalized()))
	estira = lerpf(estira, minf(estira, largo / (DOBLEZ_FLOJO * (BRAZO + ANTEBRAZO))), floja)
	var l1 := BRAZO * estira
	var l2 := ANTEBRAZO * estira
	var a := clampf((largo * largo + l1 * l1 - l2 * l2) / (2.0 * largo), -l1, l1)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var hacia := global_basis * Vector3(CODO_HACIA.x * side, CODO_HACIA.y, CODO_HACIA.z)
	var perp := hacia - dir * hacia.dot(dir)
	if perp.length() < 0.05:
		perp = global_basis * Vector3(0, -1, 0.5)
		perp -= dir * perp.dot(dir)
	var codo := s + dir * a + perp.normalized() * h
	_tramo(upper, s, codo)
	_tramo(fore, codo, muneca)
	elbow.global_position = codo
	# La mano sigue la dirección del antebrazo, con el gancho mirando para adelante.
	var y := (muneca - codo).normalized()
	var x := y.cross(global_basis.z)
	if x.length() < 0.01:
		x = global_basis.x
	x = x.normalized()
	hand.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), target_global)


func _tramo(pivot: Node3D, desde: Vector3, hasta: Vector3) -> void:
	var d := hasta - desde
	var length := maxf(d.length(), 0.02)
	var y := d / length
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	pivot.global_transform = Transform3D(Basis(x, y * length, z), desde)
