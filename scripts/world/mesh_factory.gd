# Model 3D orisinal prosedural: batang pejal + kartu daun bertekstur
extends RefCounted
static var cache := {}

static func _blob(img: Image, c: Vector2, a: float, b: float, ang: float, shade: float) -> void:
	for y in range(maxi(0, int(c.y - a)), mini(128, int(c.y + a) + 1)):
		for x in range(maxi(0, int(c.x - a)), mini(128, int(c.x + a) + 1)):
			var q := (Vector2(x, y) - c).rotated(-ang)
			if pow(q.x / a, 2) + pow(q.y / b, 2) <= 1.0:
				var s := shade * (0.75 if absf(q.y) < 0.8 else 1.0)
				img.set_pixel(x, y, Color(s, s, s, 1))

static func _tex(kind: String) -> ImageTexture:
	if cache.has(kind):
		return cache[kind]
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.75, 0.75, 0.75, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 7
	if kind == "daun":
		for i in 110:
			var p := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 52.0
			_blob(img, p + Vector2(64, 64), 10.0, 4.5, r.randf() * TAU, r.randf_range(0.6, 1.0))
	elif kind == "pelepah":
		for k in 23:
			var f := sin(PI * (k + 2) / 27.0)
			for s in [-1.0, 1.0]:
				_blob(img, Vector2(6 + k * 5, 64 + s * 24 * f), 29 * f, 3.2, s * 1.05, r.randf_range(0.65, 1.0))
		_blob(img, Vector2(64, 64), 63, 2.0, 0.0, 0.9)
	else:
		for i in 34:
			var base := Vector2(r.randf_range(44, 84), 127)
			var tip := Vector2(r.randf_range(6, 122), r.randf_range(8, 70))
			_blob(img, (base + tip) * 0.5, base.distance_to(tip) * 0.5, 2.6, (tip - base).angle(), r.randf_range(0.6, 1.0))
	img.generate_mipmaps()
	cache[kind] = ImageTexture.create_from_image(img)
	return cache[kind]

static func _v(st: SurfaceTool, p: Vector3, uv: Vector2, n: Vector3, c: Color) -> void:
	st.set_uv(uv)
	st.set_normal(n)
	st.set_color(c)
	st.add_vertex(p)

static func _quad(st: SurfaceTool, p: Array, uv: Array, n: Vector3, c: Color) -> void:
	for i in [0, 1, 2, 1, 3, 2]:
		_v(st, p[i], uv[i], n, c)

static func _card(st: SurfaceTool, at: Vector3, x: Vector3, y: Vector3, n: Vector3, c: Color) -> void:
	_quad(st, [at - x + y, at + x + y, at - x - y, at + x - y], [Vector2(0,0), Vector2(1,0), Vector2(0,1), Vector2(1,1)], n, c)

static func _frond(st: SurfaceTool, base: Vector3, dir: Vector3, length: float, width: float, droop: float, c: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized() * width
	var prev := base
	for i in range(1, 5):
		var t := i / 4.0
		var p := base + dir * length * t + Vector3.UP * (sin(t * PI) * length * 0.28 - t * t * droop)
		var u0 := (i - 1) / 4.0
		_quad(st, [prev - side, p - side, prev + side, p + side], [Vector2(u0,0), Vector2(t,0), Vector2(u0,1), Vector2(t,1)], Vector3.UP, c)
		prev = p

static func _trunk(st: SurfaceTool, from: Vector3, to: Vector3, r: float, c: Color) -> void:
	var b := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	for i in 6:
		var a := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6))
		var d := Vector3(cos((i + 1) * TAU / 6), 0, sin((i + 1) * TAU / 6))
		var q := [to + b * a * r * 0.65, to + b * d * r * 0.65, from + b * a * r, from + b * d * r]
		var shade := c.darkened(0.2 * (i % 2))
		_quad(st, q, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], b * (a + d).normalized(), shade)

static func _clump(st: SurfaceTool, center: Vector3, ext: Vector3, count: int, size: float, c: Color, r: RandomNumberGenerator) -> void:
	for i in count:
		var d := Vector3(r.randf_range(-1,1), r.randf_range(-1,1), r.randf_range(-1,1)).limit_length(1.0)
		var x := Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU)
		var y := x.cross(Vector3.UP).rotated(x, r.randf_range(-0.7, 0.7))
		var n := (d + Vector3.UP * 0.6).normalized()
		_card(st, center + d * ext, x * size, y * size, n, c.lightened(maxf(d.y, 0.0) * 0.18).darkened(maxf(-d.y, 0.0) * 0.35))

static func _rock(st: SurfaceTool, at := Vector3.ZERO, s := 1.0) -> void:
	var m := SphereMesh.new()
	m.radius = 0.6
	m.height = 0.8
	m.radial_segments = 9
	m.rings = 4
	var a := m.get_mesh_arrays()
	var noise := FastNoiseLite.new()
	noise.frequency = 1.3
	st.set_smooth_group(-1)
	for i in a[Mesh.ARRAY_INDEX]:
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var k := noise.get_noise_3dv(p)
		st.set_color(Color(0.34,0.33,0.30).lerp(Color(0.24,0.27,0.17), clampf(p.y * 2.0, 0.0, 1.0)))
		st.add_vertex((p * (1.0 + k * 0.9) + Vector3.UP * 0.12) * s + at)

static func make(kind: String) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind)
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.33,0.25,0.17)
	var green := Color(0.27,0.40,0.14)
	var tex := "daun"
	match kind:
		"kelapa":
			tex = "pelepah"
			_trunk(solid, Vector3.ZERO, Vector3(0.2,1.4,0), 0.17, wood)
			_trunk(solid, Vector3(0.2,1.4,0), Vector3(0.45,2.6,0), 0.14, wood)
			_trunk(solid, Vector3(0.45,2.6,0), Vector3(0.8,3.7,0), 0.11, wood)
			for i in 11:
				_frond(leaves, Vector3(0.8,3.7,0), Vector3.RIGHT.rotated(Vector3.UP, i * 2.4), r.randf_range(1.7, 2.2), 0.5, r.randf_range(0.4, 1.2), Color(0.30,0.43,0.13))
		"rimba":
			_trunk(solid, Vector3.ZERO, Vector3(0,2.0,0), 0.22, wood)
			for i in 3:
				_trunk(solid, Vector3(0,1.3,0), Vector3(cos(i * 2.1) * 0.8, 2.5, sin(i * 2.1) * 0.8), 0.09, wood)
			_clump(leaves, Vector3(0,2.7,0), Vector3(1.1,0.8,1.1), 24, 0.55, green, r)
			_clump(leaves, Vector3(0.9,2.4,0.3), Vector3(0.6,0.5,0.6), 9, 0.45, green.darkened(0.12), r)
			_clump(leaves, Vector3(-0.6,3.2,-0.4), Vector3(0.6,0.5,0.6), 9, 0.45, green.lightened(0.08), r)
		"bambu":
			for i in 7:
				var base := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.3
				var top := base * 2.8 + Vector3.UP * r.randf_range(2.4, 3.6)
				_trunk(solid, base, top, 0.055, Color(0.47,0.50,0.22))
				_clump(leaves, top, Vector3(0.4,0.5,0.4), 5, 0.32, Color(0.42,0.52,0.18), r)
		"semak":
			_clump(leaves, Vector3(0,0.35,0), Vector3(0.45,0.25,0.45), 12, 0.32, green, r)
		"pakis":
			tex = "pelepah"
			for i in 8:
				_frond(leaves, Vector3(0,0.05,0), Vector3.RIGHT.rotated(Vector3.UP, i * 0.8), 0.75, 0.2, 0.15, Color(0.33,0.47,0.14))
		"rumput":
			tex = "rumput"
			for i in 3:
				var x := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 3) * 0.4
				_card(leaves, Vector3(0,0.28,0), x, Vector3.UP * 0.3, Vector3.UP, Color(0.45,0.52,0.20))
		"batu":
			_rock(solid)
			_rock(solid, Vector3(0.65,0,0.25), 0.45)
			_rock(solid, Vector3(-0.5,0,0.5), 0.3)
			solid.generate_normals()
	var mesh := ArrayMesh.new()
	if kind in ["kelapa", "rimba", "bambu", "batu"]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		mat.metallic_specular = 0.1
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		solid.set_material(mat)
		solid.commit(mesh)
	if kind != "batu":
		var leaf_mat := ShaderMaterial.new()
		leaf_mat.shader = preload("res://shaders/foliage.gdshader")
		leaf_mat.set_shader_parameter("tex", _tex(tex))
		leaves.set_material(leaf_mat)
		leaves.commit(mesh)
	return mesh
