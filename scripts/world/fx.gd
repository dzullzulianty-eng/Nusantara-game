extends RefCounted
const Arch = preload("res://scripts/economy/arch.gd")
const WOOD := Color(0.62,0.45,0.22)

static func dust(p: Node, at: Vector3, c: Color) -> void:
	var e := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	m.material = mat
	e.mesh = m
	e.position = at
	e.amount = 10
	e.lifetime = 0.8
	e.one_shot = true
	e.explosiveness = 0.9
	e.direction = Vector3.UP
	e.spread = 65.0
	e.initial_velocity_min = 1.0
	e.initial_velocity_max = 2.5
	p.add_child(e)
	var tw := e.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(e.queue_free)

# pohon menipis seiring kayunya diambil
static func chip(n: Dictionary, p: Node) -> void:
	if not n.has("mm") or n.res != "kayu" or n.amount <= 0:
		return
	if not n.has("awal"):
		n.awal = n.mm.get_instance_transform(n.i)
	var k := clampf(n.amount / 40.0, 0.0, 1.0)
	var b: Basis = n.awal.basis.scaled(Vector3(lerpf(0.45, 1.0, k), lerpf(0.65, 1.0, k), lerpf(0.45, 1.0, k)))
	n.mm.set_instance_transform(n.i, Transform3D(b, n.awal.origin))
	dust(p, n.pos + Vector3.UP * 0.7, WOOD)

# tumbang, lalu mengecil dan memudar; tunggul tersisa sebentar
static func fell(n: Dictionary, p: Node) -> void:
	var start: Transform3D = n.mm.get_instance_transform(n.i)
	n.mm.set_instance_transform(n.i, Transform3D(Basis.from_scale(Vector3.ZERO), n.pos))
	if n.res != "kayu":
		return
	var tree := MeshInstance3D.new()
	tree.mesh = n.mm.mesh
	tree.transform = start
	p.add_child(tree)
	var tw := tree.create_tween()
	tw.tween_method(func(a: float): tree.basis = Basis(Vector3.RIGHT, a) * start.basis, 0.0, 1.5, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(dust.bind(p, n.pos, Color(0.45,0.36,0.22)))
	tw.tween_property(tree, "scale", Vector3.ONE * 0.01, 2.5)
	tw.parallel().tween_property(tree, "transparency", 1.0, 2.5)
	tw.tween_callback(tree.queue_free)
	var stump := Node3D.new()
	stump.position = n.pos
	p.add_child(stump)
	Arch.cone(stump, 0.24, 0.2, 0.4, Vector3(0, 0.2, 0), Color(0.4,0.26,0.13), 8)
	Arch.cone(stump, 0.19, 0.19, 0.03, Vector3(0, 0.41, 0), WOOD, 8)
	var st := stump.create_tween()
	st.tween_interval(25.0)
	st.tween_property(stump, "scale", Vector3.ONE * 0.01, 4.0)
	st.tween_callback(stump.queue_free)

# tanah galian, perancah bertingkat, tumpukan bata dan balok
static func site(model: Node3D, w: float, d: float) -> Node3D:
	var n := Node3D.new()
	model.add_child(n)
	Arch.box(n, Vector3(w + 0.5, 0.06, d + 0.5), Vector3(0, 0.03, 0), Color(0.42,0.3,0.18))
	for x in [-0.5, 0.0, 0.5]:
		for z in [-0.5, 0.5]:
			Arch.box(n, Vector3(0.1, 2.6, 0.1), Vector3(x * w, 1.3, z * d), WOOD)
	for y in [1.0, 2.0]:
		for z in [-0.5, 0.5]:
			Arch.box(n, Vector3(w, 0.07, 0.3), Vector3(0, y, z * d), WOOD.darkened(0.15))
		for x in [-0.5, 0.5]:
			Arch.box(n, Vector3(0.08, 0.08, d), Vector3(x * w, y, 0), WOOD)
	for i in 9:
		Arch.box(n, Vector3(0.34, 0.15, 0.18), Vector3(-w * 0.5 - 0.45, 0.1 + i / 3 * 0.16, i % 3 * 0.22), Color(0.66,0.27,0.16))
	for i in 5:
		Arch.cone(n, 0.11, 0.11, 1.6, Vector3(w * 0.5 + 0.35 + i % 3 * 0.22, 0.14 + i / 3 * 0.2, 0), WOOD.darkened(0.3), 8).rotation.x = PI / 2
	return n

# pondasi, badan, lalu atap tumbuh bertahap
static func rise(model: Node3D, f: float) -> void:
	var from := [0.0, 0.25, 0.65]
	var span := [0.25, 0.4, 0.35]
	for i in 3:
		var part: Node3D = model.get_child(i)
		part.visible = f >= from[i]
		part.scale.y = clampf((f - from[i]) / span[i], 0.05, 1.0)
