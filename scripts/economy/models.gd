extends RefCounted
const F = preload("res://scripts/factions.gd")
const Factory = preload("res://scripts/world/mesh_factory.gd")

static var mats := {}
static var boxes := {}

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	if not mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.95
		mats[color] = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats[color]
	mi.position = pos
	parent.add_child(mi)
	return mi

static func box(p: Node3D, s: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	if not boxes.has(s):
		boxes[s] = BoxMesh.new()
		boxes[s].size = s
	return part(p, boxes[s], pos, c)

static func house(barn := false) -> Node3D:
	var n := Node3D.new()
	var wood := Color(0.42, 0.27, 0.14)
	for x in [-1.1, 1.1]:
		for z in [-0.9, 0.9]:
			box(n, Vector3(0.2, 0.8, 0.2), Vector3(x, 0.4, z), wood.darkened(0.3))
	box(n, Vector3(2.7, 0.15, 2.3), Vector3(0, 0.85, 0), wood.darkened(0.1))
	box(n, Vector3(2.2, 1.1, 1.8), Vector3(0, 1.45, 0), Color(0.62, 0.48, 0.28) if barn else wood)
	box(n, Vector3(0.5, 0.8, 0.1), Vector3(0, 1.3, 0.92), Color(0.15, 0.09, 0.05))
	var roof := PrismMesh.new()
	roof.size = Vector3(3.2, 1.8 if barn else 1.2, 2.8)
	part(n, roof, Vector3(0, 2.0 + roof.size.y * 0.5, 0), Color(0.45, 0.16, 0.09) if barn else Color(0.22, 0.17, 0.11))
	return n

static func paddy() -> Node3D:
	var n := Node3D.new()
	var mud := Color(0.30, 0.21, 0.11)
	box(n, Vector3(5, 0.2, 5), Vector3.ZERO, mud)
	box(n, Vector3(4.7, 0.02, 4.7), Vector3(0, 0.11, 0), Color(0.24, 0.36, 0.33)).material_override.roughness = 0.12
	for k in [-2.4, 0.0, 2.4]:
		box(n, Vector3(0.18, 0.14, 5), Vector3(k, 0.12, 0), mud.lightened(0.15))
		box(n, Vector3(5, 0.14, 0.18), Vector3(0, 0.12, k), mud.lightened(0.15))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Factory.make("rumput")
	mm.instance_count = 49
	for i in 49:
		var size := Vector3(0.7, 0.65 + (i * 7 % 5) * 0.11, 0.7)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(size), Vector3(i % 7 * 0.66 - 1.98, 0.08, i / 7 * 0.66 - 1.98)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.add_to_group("detail")
	n.add_child(mi)
	return n

# busana per wilayah: baju ("" = dada terbuka), kain, selempang, tutup kepala, warnanya
const BUSANA := {
	"majapahit": ["8c2f1c", "4a2a14", "e8b83a", "gelung", "e8b83a"],
	"sriwijaya": ["6d2a78", "8a1c28", "e8b83a", "tanjak", "8a1c28"],
	"mataram": ["", "d8c8a0", "c07818", "gelung", "c07818"],
	"sunda": ["1c1a18", "26221e", "2f7d48", "iket", "1d2f5c"],
	"": ["d9ccad", "4a3626", "8a6a3a", "caping", "cca859"]}
static var rounds := {}

static func _round(p: Node3D, key: Array, pos: Vector3, c: Color) -> MeshInstance3D:
	if not rounds.has(key):
		var m
		if key[0] == "kapsul":
			m = CapsuleMesh.new()
			m.radius = key[1]
			m.height = key[2]
			m.radial_segments = 8
			m.rings = 2
		elif key[0] == "bola":
			m = SphereMesh.new()
			m.radius = key[1]
			m.height = key[1] * 2.0
			m.radial_segments = 10
			m.rings = 5
		else:
			m = CylinderMesh.new()
			m.bottom_radius = key[1]
			m.top_radius = key[2]
			m.height = key[3]
			m.radial_segments = 10
			m.rings = 1
		rounds[key] = m
	var mi := part(p, rounds[key], pos, c)
	if key[1] < 0.1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func capsule(p: Node3D, r: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["kapsul", r, h], pos, c)

static func ball(p: Node3D, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["bola", r], pos, c)

static func tube(p: Node3D, bottom: float, top: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	return _round(p, ["tabung", bottom, top, h], pos, c)

# tubuh membulat; pinggul dimasukkan ke "hips" untuk animasi jalan
static func figure(p: Node3D, id: String, hips: Array, arm: Node3D, y := 0.0, tint = null, spread := 0.12) -> void:
	var s: Array = BUSANA.get(id, BUSANA[""])
	var skin := Color(0.62, 0.42, 0.27)
	var hair := Color(0.07, 0.05, 0.04)
	var kain := Color(s[1])
	var bare: bool = s[0] == "" and tint == null
	var top: Color = skin if bare else (tint if tint != null else Color(s[0]))
	for x in [-spread, spread]:
		var hip := Node3D.new()
		hip.position = Vector3(x, 0.55 + y, 0)
		p.add_child(hip)
		capsule(hip, 0.085, 0.4, Vector3(0, -0.18, 0), kain)
		capsule(hip, 0.06, 0.28, Vector3(0, -0.4, 0), skin)
		ball(hip, 0.075, Vector3(0, -0.5, 0.05), skin.darkened(0.3))
		hips.append(hip)
	tube(p, 0.27, 0.2, 0.3, Vector3(0, 0.62 + y, 0), kain)
	capsule(p, 0.2, 0.58, Vector3(0, 0.95 + y, 0), top)
	tube(p, 0.215, 0.215, 0.07, Vector3(0, 0.77 + y, 0), Color(s[2]))
	if bare:
		tube(p, 0.212, 0.212, 0.07, Vector3(0, 0.98 + y, 0), Color(s[2])).rotation.z = 0.7
	ball(p, 0.17, Vector3(0, 1.36 + y, 0), skin)
	ball(p, 0.17, Vector3(0, 1.41 + y, -0.04), hair)
	for x in [-0.06, 0.06]:
		ball(p, 0.022, Vector3(x, 1.37 + y, 0.16), hair)
	var c := Color(s[4])
	match s[3]:
		"caping":
			tube(p, 0.4, 0.02, 0.2, Vector3(0, 1.6 + y, 0), c)
		"gelung":
			ball(p, 0.09, Vector3(0, 1.62 + y, -0.05), hair)
			tube(p, 0.175, 0.17, 0.05, Vector3(0, 1.5 + y, -0.02), c)
		"tanjak":
			tube(p, 0.19, 0.16, 0.12, Vector3(0, 1.53 + y, -0.02), c)
			tube(p, 0.1, 0.0, 0.3, Vector3(0.08, 1.7 + y, 0), c).rotation.z = -0.4
		"iket":
			tube(p, 0.19, 0.16, 0.13, Vector3(0, 1.52 + y, -0.02), c)
			ball(p, 0.06, Vector3(0, 1.52 + y, -0.21), c)
	capsule(p, 0.062, 0.48, Vector3(-0.28, 0.93 + y, 0), skin).rotation.z = -0.14
	arm.position = Vector3(0.3, 1.12 + y, 0)
	p.add_child(arm)
	capsule(arm, 0.062, 0.48, Vector3(0, -0.2, 0), skin)
	ball(arm, 0.07, Vector3(0, -0.44, 0.02), skin)
	if not bare:
		capsule(arm, 0.078, 0.24, Vector3(0, -0.07, 0), top)

# petani/pekerja: baju tetap sesuai wilayah, tugas terlihat dari alatnya
static func person(u: Node3D) -> void:
	var side: int = u.eco.side
	u.arm = Node3D.new()
	figure(u, F.ids[side], u.legs, u.arm)
	if side == 1:
		tube(u, 0.225, 0.225, 0.09, Vector3(0, 1.08, 0), Color(0.8, 0.05, 0.05))
	var wood := Color(0.35, 0.22, 0.1)
	var iron := Color(0.5, 0.52, 0.56)
	var heads := {"makanan": [Vector3(0.24, 0.05, 0.1), iron], "kayu": [Vector3(0.05, 0.26, 0.16), iron], "batu": [Vector3(0.06, 0.44, 0.07), iron.darkened(0.3)], "bangun": [Vector3(0.14, 0.22, 0.14), wood.darkened(0.3)]}
	var tools := {}
	for job in heads:
		var n := Node3D.new()
		u.arm.add_child(n)
		tube(n, 0.028, 0.028, 0.62, Vector3(0, -0.45, 0.25), wood).rotation.x = PI / 2
		box(n, heads[job][0], Vector3(0, -0.45, 0.55), heads[job][1])
		n.visible = false
		tools[job] = n
	u.set_meta("alat", tools)
	u.pack = tube(u, 0.15, 0.22, 0.34, Vector3(0, 0.98, -0.32), Color.WHITE)
	u.pack.material_override = u.pack.material_override.duplicate()

static func hold(u: Node3D, job: String) -> void:
	var tools: Dictionary = u.get_meta("alat", {})
	for k in tools:
		tools[k].visible = k == ("batu" if job == "emas" else job)
