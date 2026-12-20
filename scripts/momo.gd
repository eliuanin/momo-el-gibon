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

var arm_l: Node3D
var arm_r: Node3D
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

	# Brazos larguísimos: un pivote en el hombro que se estira hacia el objetivo.
	arm_l = _make_arm(SHOULDER_L, fur)
	arm_r = _make_arm(SHOULDER_R, fur)
	hand_l = PS1.add_mesh(self, PS1.sphere(0.06, 5, 3), white)
	hand_r = PS1.add_mesh(self, PS1.sphere(0.06, 5, 3), white)


func _make_arm(shoulder: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = shoulder
	add_child(pivot)
	# Cilindro de largo 1 que va de 0 a 1 en el eje Y del pivote.
	PS1.add_mesh(pivot, PS1.cylinder(0.045, 1.0, 5, 0.04), material, Vector3(0, 0.5, 0))
	return pivot


## Apunta cada brazo a un punto del mundo (la mano queda justo ahí).
func set_hands(left_target: Vector3, right_target: Vector3) -> void:
	_aim(arm_l, hand_l, SHOULDER_L, left_target)
	_aim(arm_r, hand_r, SHOULDER_R, right_target)


func shoulder_global(side: int) -> Vector3:
	return to_global(SHOULDER_L if side < 0 else SHOULDER_R)


func _aim(pivot: Node3D, hand: Node3D, shoulder: Vector3, target_global: Vector3) -> void:
	var s := to_global(shoulder)
	var d := target_global - s
	var length := maxf(d.length(), 0.05)
	var y := d / length
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	pivot.global_transform = Transform3D(Basis(x, y * length, z), s)
	hand.global_position = target_global
