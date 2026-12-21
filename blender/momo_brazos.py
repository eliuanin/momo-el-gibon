"""Momo el Gibón: comparación de brazos (A = actual, recto / B = articulado).

Correr:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --python momo_brazos.py

Arma las dos versiones lado a lado, guarda momo_brazos.blend, renders .png
y exporta la versión B (con esqueleto) a momo_brazos_B.glb.

Medidas copiadas de juego/scripts/momo.gd. Godot es Y-arriba con Momo mirando a -Z;
acá se convierte a Blender (Z-arriba, Momo mira a +Y): (x, y, z)_godot -> (x, -z, y).
"""
import math
import os

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RENDERS = os.path.join(AQUI, "renders")
os.makedirs(RENDERS, exist_ok=True)

# ---------------------------------------------------------------- colores (de momo.gd)
def lin(r, g, b):
    return tuple(c ** 2.2 for c in (r, g, b)) + (1.0,)

COL = {
    "pelo": lin(0.30, 0.18, 0.10),
    "pecho": lin(0.55, 0.38, 0.22),
    "blanco": lin(0.92, 0.90, 0.85),
    "cara": lin(0.12, 0.08, 0.06),
    "banana": lin(0.98, 0.82, 0.20),
    "punta": lin(0.25, 0.20, 0.10),
    "cabo": lin(0.45, 0.40, 0.15),
    "liana": lin(0.20, 0.55, 0.15),
    "boca": lin(0.05, 0.03, 0.02),
    "brillo": (1, 1, 1, 1),
    "corteza": lin(0.49, 0.34, 0.24),
    "texto": lin(0.98, 0.82, 0.20),
}

# ---------------------------------------------------------------- escena limpia
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

MATS = {}
def mat(nombre):
    if nombre not in MATS:
        m = bpy.data.materials.new("momo_" + nombre)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = COL[nombre]
        bsdf.inputs["Roughness"].default_value = 0.85
        if nombre == "brillo":
            bsdf.inputs["Emission Color"].default_value = (1, 1, 1, 1)
            bsdf.inputs["Emission Strength"].default_value = 2.0
        MATS[nombre] = m
    return MATS[nombre]


def G(x, y, z):
    """Posición de Godot -> Blender."""
    return Vector((x, -z, y))


def GS(x, y, z):
    """Tamaño/escala de Godot -> Blender."""
    return Vector((x, z, y))


def _fin(obj, nombre, material, parent, plano=True):
    obj.name = nombre
    obj.data.materials.append(mat(material))
    if parent is not None:
        mw = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_world = mw
    for p in obj.data.polygons:
        p.use_smooth = not plano
    return obj


def esfera(nombre, radio, pos, material, parent=None, escala=(1, 1, 1), seg=6, anillos=4, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=anillos, radius=radio, location=pos,
                                         rotation=[math.radians(a) for a in rot])
    o = bpy.context.object
    o.scale = escala
    bpy.context.view_layer.update()
    return _fin(o, nombre, material, parent)


def caja(nombre, tam, pos, material, parent=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=[math.radians(a) for a in rot])
    o = bpy.context.object
    o.scale = tam
    bpy.context.view_layer.update()
    return _fin(o, nombre, material, parent)


def tubo(nombre, a, b, r_a, r_b, material, parent=None, seg=5):
    """Cilindro (cono truncado) que va del punto a (radio r_a) al punto b (radio r_b)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r_a, radius2=r_b, depth=d.length,
                                    location=(a + b) / 2)
    o = bpy.context.object
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    bpy.context.view_layer.update()
    return _fin(o, nombre, material, parent)


# ---------------------------------------------------------------- cuerpo (igual en A y B)
def cuerpo(raiz):
    esfera("torso", 0.22, G(0, 0, 0), "pelo", raiz, escala=GS(1.0, 1.25, 0.9))
    esfera("panza", 0.16, G(0, -0.02, -0.1), "pecho", raiz, escala=GS(1.0, 1.3, 0.7))

    hy = 0.42
    esfera("cabeza", 0.2, G(0, hy, 0), "pelo", raiz)
    esfera("anillo_cara", 0.17, G(0, hy - 0.01, -0.09), "blanco", raiz, escala=GS(1.0, 1.0, 0.6))
    esfera("cara", 0.13, G(0, hy - 0.02, -0.13), "cara", raiz, escala=GS(1.0, 1.0, 0.5))
    for sx in (-1, 1):
        esfera("ojo", 0.045, G(0.05 * sx, hy + 0.02, -0.19), "cara", raiz, seg=5, anillos=3)
        caja("brillo_ojo", GS(0.02, 0.02, 0.01), G(0.06 * sx, hy + 0.035, -0.235), "brillo", raiz)
    caja("boca", GS(0.06, 0.01, 0.01), G(0, hy - 0.08, -0.2), "boca", raiz)

    # Casco de banana.
    r = 0.22
    for i in range(6):
        t = i / 5
        ang = -70 + 140 * t
        grueso = 0.075 * (1.0 - abs(t - 0.5) * 0.8)
        p = G(0, hy + r * math.cos(math.radians(ang)), r * math.sin(math.radians(ang)))
        caja("banana", GS(grueso * 1.3, grueso, 0.075), p, "banana", raiz, rot=(ang, 0, 0))
    caja("banana_punta", GS(0.035, 0.035, 0.04),
         G(0, hy + r * math.cos(math.radians(-84)), r * math.sin(math.radians(-84))), "punta", raiz, rot=(-84, 0, 0))
    caja("banana_cabo", GS(0.025, 0.025, 0.05),
         G(0, hy + r * math.cos(math.radians(86)), r * math.sin(math.radians(86))), "cabo", raiz, rot=(86, 0, 0))
    for sx in (-1, 1):
        caja("liana", GS(0.015, 0.3, 0.02), G(0.19 * sx, hy - 0.02, 0.0), "liana", raiz, rot=(0, -8 * sx, 0))
    caja("liana_menton", GS(0.36, 0.015, 0.02), G(0, hy - 0.17, -0.06), "liana", raiz)

    # Piernas cortas, colgando un poco hacia adelante (pose de balanceo).
    for sx in (-1, 1):
        tubo("pierna", G(0.09 * sx, -0.22, 0), G(0.09 * sx, -0.44, -0.03), 0.05, 0.05, "pelo", raiz)
        caja("pie", GS(0.08, 0.05, 0.12), G(0.09 * sx, -0.46, -0.05), "blanco", raiz)


HOMBRO = {-1: G(-0.22, 0.22, 0.0), 1: G(0.22, 0.22, 0.0)}

# Pose para comparar: Momo colgado de la mano izquierda, la derecha libre y relajada.
RAMA_Z = 1.0
OBJ_MANO = {-1: Vector((-0.46, 0.06, RAMA_Z - 0.04)),   # agarrando la rama
            1: Vector((0.42, 0.22, -0.28))}            # brazo libre, colgando hacia adelante
POLO_CODO = {-1: Vector((-1.0, -0.6, 0.7)),            # codo hacia afuera y atrás
             1: Vector((0.9, -0.7, 0.1))}


def rama(raiz, x0):
    tubo("rama", Vector((x0 - 0.8, 0.06, RAMA_Z)), Vector((x0 + 0.5, 0.06, RAMA_Z)), 0.045, 0.035, "corteza", None, seg=6)


# ---------------------------------------------------------------- versión A: brazo recto actual
def version_a(desplazo):
    raiz = bpy.data.objects.new("Momo_A_actual", None)
    scene.collection.objects.link(raiz)
    cuerpo(raiz)
    for lado in (-1, 1):
        h = HOMBRO[lado]
        mano = OBJ_MANO[lado] + (Vector((0, 0, 0.06)) if lado < 0 else Vector())
        tubo("brazo_recto", h, mano, 0.045, 0.04, "pelo", raiz)
        esfera("mano", 0.06, mano, "blanco", raiz, seg=5, anillos=3)
    raiz.location.x = desplazo
    rama(raiz, desplazo)
    return raiz


# ---------------------------------------------------------------- versión B: brazo articulado
LARGO_BRAZO = 0.45
LARGO_ANTEBRAZO = 0.44
LARGO_MANO = 0.10


def version_b(desplazo):
    arm_data = bpy.data.armatures.new("Momo_B_esqueleto")
    arm = bpy.data.objects.new("Momo_B_articulado", arm_data)
    scene.collection.objects.link(arm)
    arm.show_in_front = True
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    torso = eb.new("torso")
    torso.head, torso.tail = Vector((0, 0, -0.2)), Vector((0, 0, 0.3))
    for lado, suf in ((-1, ".L"), (1, ".R")):
        h = HOMBRO[lado]
        # En reposo el brazo cuelga derecho, con el codo apenas hacia atrás (para que la IK sepa doblar).
        codo = h + Vector((0, -0.02, -LARGO_BRAZO))
        muneca = h + Vector((0, 0, -LARGO_BRAZO - LARGO_ANTEBRAZO))
        b1 = eb.new("brazo" + suf); b1.head, b1.tail, b1.parent = h, codo, torso
        b2 = eb.new("antebrazo" + suf); b2.head, b2.tail, b2.parent, b2.use_connect = codo, muneca, b1, True
        b3 = eb.new("mano" + suf); b3.head, b3.tail, b3.parent, b3.use_connect = muneca, muneca + Vector((0, 0, -LARGO_MANO)), b2, True
        b4 = eb.new("dedos" + suf); b4.head, b4.tail, b4.parent, b4.use_connect = b3.tail, b3.tail + Vector((0, 0, -0.05)), b3, True
    bpy.ops.object.mode_set(mode="OBJECT")

    def pegar(obj, hueso):
        b = arm_data.bones[hueso]
        mw = obj.matrix_world.copy()
        obj.parent = arm
        obj.parent_type = "BONE"
        obj.parent_bone = hueso
        obj.matrix_parent_inverse = (arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
        obj.matrix_world = mw

    # Cuerpo pegado al hueso del torso.
    tmp = bpy.data.objects.new("tmp", None)
    scene.collection.objects.link(tmp)
    cuerpo(tmp)
    for o in list(tmp.children):
        pegar(o, "torso")
    bpy.data.objects.remove(tmp)

    for lado, suf in ((-1, ".L"), (1, ".R")):
        h = HOMBRO[lado]
        codo = h + Vector((0, -0.02, -LARGO_BRAZO))
        muneca = h + Vector((0, 0, -LARGO_BRAZO - LARGO_ANTEBRAZO))
        base = muneca + Vector((0, 0, -LARGO_MANO))
        # Hombro redondeado, brazo que se afina, codo marcado, antebrazo más fino.
        pegar(esfera("hombro" + suf, 0.058, h, "pelo"), "brazo" + suf)
        pegar(tubo("brazo" + suf, h, codo, 0.052, 0.040, "pelo"), "brazo" + suf)
        pegar(esfera("codo" + suf, 0.043, codo, "pelo", seg=6, anillos=4), "antebrazo" + suf)
        pegar(tubo("antebrazo" + suf, codo, muneca, 0.040, 0.030, "pelo"), "antebrazo" + suf)
        # Muñeca y mano blanca: palma alargada, pulgar corto, dedos en gancho (agarre de gibón).
        pegar(esfera("muneca" + suf, 0.032, muneca, "blanco", seg=5, anillos=3), "mano" + suf)
        pegar(esfera("palma" + suf, 1.0, muneca + Vector((0, 0.005, -0.055)), "blanco",
                     escala=(0.040, 0.024, 0.058), seg=6, anillos=4), "mano" + suf)
        pegar(tubo("pulgar" + suf, muneca + Vector((-0.03 * lado, 0.01, -0.03)),
                   muneca + Vector((-0.05 * lado, 0.035, -0.06)), 0.012, 0.009, "blanco", seg=4), "mano" + suf)
        for i, dx in enumerate((-0.024, -0.008, 0.008, 0.024)):
            largo = 0.045 if i in (1, 2) else 0.038
            p0 = base + Vector((dx, 0.0, 0.01))
            p1 = p0 + Vector((0, 0.0, -largo))
            pegar(tubo("dedo%d%s" % (i, suf), p0, p1, 0.011, 0.010, "blanco", seg=4), "mano" + suf)
            # Punta del dedo: el hueso "dedos" la dobla hacia adelante (gancho).
            pegar(tubo("punta%d%s" % (i, suf), p1, p1 + Vector((0, 0.0, -0.035)), 0.010, 0.008, "blanco", seg=4), "dedos" + suf)

    # Objetivos de IK (vacíos) y polos de codo.
    for lado, suf in ((-1, ".L"), (1, ".R")):
        obj = bpy.data.objects.new("IK_mano" + suf, None)
        obj.empty_display_type, obj.empty_display_size = "SPHERE", 0.05
        obj.location = OBJ_MANO[lado]
        scene.collection.objects.link(obj)
        polo = bpy.data.objects.new("polo_codo" + suf, None)
        polo.empty_display_type, polo.empty_display_size = "CUBE", 0.04
        polo.location = POLO_CODO[lado]
        scene.collection.objects.link(polo)
        obj.parent = polo.parent = arm
        c = arm.pose.bones["antebrazo" + suf].constraints.new("IK")
        c.target, c.pole_target, c.chain_count = obj, polo, 2
        _elegir_angulo_polo(arm, c, "antebrazo" + suf, polo)

    # Mano que agarra: dedos bien cerrados sobre la rama. Mano libre: dedos a medio cerrar.
    pb = arm.pose.bones
    pb["mano.L"].rotation_mode = pb["dedos.L"].rotation_mode = "XYZ"
    pb["mano.R"].rotation_mode = pb["dedos.R"].rotation_mode = "XYZ"
    pb["mano.L"].rotation_euler = (math.radians(-20), 0, 0)
    pb["dedos.L"].rotation_euler = (math.radians(-110), 0, 0)
    pb["mano.R"].rotation_euler = (math.radians(15), 0, 0)
    pb["dedos.R"].rotation_euler = (math.radians(-55), 0, 0)

    arm.location.x = desplazo
    rama(arm, desplazo)
    return arm


def _elegir_angulo_polo(arm, c, hueso, polo):
    """Prueba ángulos de polo y se queda con el que deja el codo más cerca del polo."""
    mejor = None
    for ang in range(-180, 180, 15):
        c.pole_angle = math.radians(ang)
        bpy.context.view_layer.update()
        codo = arm.matrix_world @ arm.pose.bones[hueso].head
        d = (codo - polo.matrix_world.translation).length
        if mejor is None or d < mejor[0]:
            mejor = (d, ang)
    c.pole_angle = math.radians(mejor[1])
    bpy.context.view_layer.update()


def etiqueta(texto, x):
    bpy.ops.object.text_add(location=(x, 0, -0.95), rotation=(math.radians(90), 0, 0))
    t = bpy.context.object
    t.data.body = texto
    t.data.align_x = "CENTER"
    t.data.size = 0.16
    t.data.extrude = 0.01
    t.data.materials.append(mat("texto"))
    t.name = "rotulo_" + texto
    return t


# ---------------------------------------------------------------- armar todo
SEP = 0.95
a = version_a(-SEP)
b = version_b(SEP)
ra = etiqueta("A  actual", -SEP)
rb = etiqueta("B  articulado", SEP)

# ---------------------------------------------------------------- luz, mundo y render
world = bpy.data.worlds.new("selva")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = lin(0.55, 0.76, 0.82)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9

sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
sol.data.energy = 3.5
sol.rotation_euler = (math.radians(50), math.radians(-20), math.radians(-30))
scene.collection.objects.link(sol)
relleno = bpy.data.objects.new("relleno", bpy.data.lights.new("relleno", "SUN"))
relleno.data.energy = 1.2
relleno.rotation_euler = (math.radians(60), 0, math.radians(160))
scene.collection.objects.link(relleno)

for motor in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "BLENDER_WORKBENCH"):
    try:
        scene.render.engine = motor
        break
    except TypeError:
        pass
print("MOTOR:", scene.render.engine)
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1280, 720
scene.render.film_transparent = False

cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 35


def mirar(pos, objetivo):
    cam.location = pos
    cam.rotation_euler = (Vector(objetivo) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()


def render(nombre, ocultar=()):
    for o in ocultar:
        o.hide_render = True
        for c in o.children_recursive:
            c.hide_render = True
    scene.render.filepath = os.path.join(RENDERS, nombre)
    bpy.ops.render.render(write_still=True)
    for o in ocultar:
        o.hide_render = False
        for c in o.children_recursive:
            c.hide_render = False
    print("RENDER:", scene.render.filepath)


# 1) Como lo ve el jugador: de espaldas, detrás y un poco arriba.
mirar((0, -3.6, 1.1), (0, 0, 0.25))
render("1_espalda_comparacion.png")
# 2) Tres cuartos de frente, los dos.
mirar((2.2, 3.2, 1.0), (0, 0, 0.25))
render("2_frente_comparacion.png")
# 3) Primer plano de la versión B, de espaldas y tres cuartos.
cam.data.lens = 40
mirar((SEP + 1.5, -2.6, 1.3), (SEP, 0, 0.35))
render("3_B_espalda_cerca.png", ocultar=(a, ra, rb))
mirar((SEP - 1.6, 2.4, 1.0), (SEP, 0, 0.35))
render("4_B_frente_cerca.png", ocultar=(a, ra, rb))

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, "momo_brazos.blend"))

# Exportar solo la versión B (con esqueleto) para probar en Godot.
bpy.ops.object.select_all(action="DESELECT")
b.select_set(True)
for o in b.children_recursive:
    if o.type == "MESH":
        o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(AQUI, "momo_brazos_B.glb"),
                          use_selection=True, export_format="GLB")
print("LISTO")
