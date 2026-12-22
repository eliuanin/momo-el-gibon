class_name PS1
## Ayudas para armar todo con el look PS1: materiales, texturas 16×16 y mallas low-poly.

const SHADER := preload("res://shaders/ps1.gdshader")

static var _tex_cache := {}


## Material PS1 con un color y, opcional, una textura de 16×16.
static func mat(color: Color, tex_kind := "", uv_scale := Vector2.ONE, world_uv := false, emissive := false, vertex_color := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo", color)
	if tex_kind != "":
		m.set_shader_parameter("tex", texture(tex_kind))
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("world_uv", world_uv)
	m.set_shader_parameter("emissive", emissive)
	m.set_shader_parameter("vertex_color", vertex_color)
	return m


## Texturas procedurales de 16×16 en escala de grises (el color lo pone el material).
static func texture(kind: String) -> ImageTexture:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var v := 1.0
			match kind:
				"corteza":
					v = 0.75 + 0.25 * sin(x * 1.7 + rng.randf() * 0.8) - (0.25 if rng.randf() < 0.12 else 0.0)
				"piedra":
					var joint := (y % 8 == 0) or ((x + (8 if (y / 8) % 2 == 1 else 0)) % 16 == 0)
					v = 0.45 if joint else 0.8 + rng.randf() * 0.2
				"pasto":
					v = 0.6 + rng.randf() * 0.4
				"agua":
					v = 0.7 + 0.3 * sin(x * 0.8 + y * 0.4) * (0.5 + rng.randf() * 0.5)
				"pelo":
					v = 0.8 + rng.randf() * 0.2 - (0.15 if (x + y) % 5 == 0 else 0.0)
				"sandia":  # rayas verticales con el borde en zigzag
					var borde := (y / 2) % 2
					v = 0.42 if x % 8 >= 4 + borde and x % 8 <= 6 + borde else 0.95 + rng.randf() * 0.05
				"cascara":  # poritos de cítrico
					v = 0.95 if rng.randf() > 0.15 else 0.8
				_:
					v = 1.0
			img.set_pixel(x, y, Color(v, v, v))
	var t := ImageTexture.create_from_image(img)
	_tex_cache[kind] = t
	return t


## Textura de 16×16 dibujada a mano: una fila de texto por línea, "#" = blanco y
## cualquier otra cosa = `fondo`.
static func textura_dibujo(clave: String, filas: PackedStringArray, fondo: Color) -> ImageTexture:
	if not _tex_cache.has(clave):
		var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
		for y in 16:
			for x in 16:
				img.set_pixel(x, y, Color(0.95, 0.93, 0.86) if filas[y][x] == "#" else fondo)
		_tex_cache[clave] = ImageTexture.create_from_image(img)
	return _tex_cache[clave]


## Manchas de sombra de las copas (blanco = sombra). Se repite sin que se note el borde.
static func textura_hojas() -> ImageTexture:
	if _tex_cache.has("hojas"):
		return _tex_cache["hojas"]
	const LADO := 32
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var claros: Array[Vector3] = []  # x, y, radio: por dónde pasa la luz
	for k in 22:
		claros.append(Vector3(rng.randf() * LADO, rng.randf() * LADO, rng.randf_range(2.0, 4.5)))
	var img := Image.create(LADO, LADO, false, Image.FORMAT_L8)
	for y in LADO:
		for x in LADO:
			var luz := 0.0
			for c in claros:
				var d := Vector2(absf(x - c.x), absf(y - c.y))
				d = d.min(Vector2(LADO, LADO) - d)
				luz = maxf(luz, 1.0 - d.length() / c.z)
			img.set_pixel(x, y, Color.from_hsv(0, 0, 1.0 - clampf(luz * 1.6, 0.0, 1.0)))
	_tex_cache["hojas"] = ImageTexture.create_from_image(img)
	return _tex_cache["hojas"]


## Esfera low-poly (pocas caras para que se vea facetada).
static func sphere(radius: float, segments := 6, rings := 4) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cylinder(radius: float, height: float, segments := 5, top_radius := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top_radius < 0.0 else top_radius
	c.height = height
	c.radial_segments = segments
	c.rings = 0
	return c


## Sólido de revolución: gira un perfil de puntos (radio, altura), de abajo hacia arriba.
static func torneado(perfil: PackedVector2Array, segmentos := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in perfil.size() - 1:
		for i in segmentos:
			for q: Vector2i in [Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 0)]:
				var p := perfil[k + q.y]
				var u := float(i + q.x) / segmentos
				st.set_uv(Vector2(u, float(k + q.y) / (perfil.size() - 1)))
				st.add_vertex(Vector3(p.x * cos(u * TAU), p.y, p.x * sin(u * TAU)))
	return st.commit()


## Lámina entre dos bordes de igual cantidad de puntos; se ve de los dos lados.
static func lamina(abajo: PackedVector3Array, arriba: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in abajo.size() - 1:
		var a := abajo[i]
		var b := abajo[i + 1]
		var c := arriba[i + 1]
		var d := arriba[i]
		for v: Vector3 in [a, c, b, a, d, c, a, b, c, a, c, d]:
			st.add_vertex(v)
	return st.commit()


## Crea un MeshInstance3D listo, lo agrega a parent y lo devuelve.
static func add_mesh(parent: Node, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
