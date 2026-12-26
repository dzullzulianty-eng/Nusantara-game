# Hiasan hidup: hewan, burung, asap, LOD. Tidak bisa dipilih dan tidak memengaruhi gameplay.
extends Node3D
const S = preload("res://scripts/settings.gd")
const Arch = preload("res://scripts/economy/arch.gd")
var eco
var camera
var animals: Array = []
var birds: Array = []
var smokes: Array = []
var puff := SphereMesh.new()
var fade := Gradient.new()
var rng := RandomNumberGenerator.new()
var t := 0.0
var scan := 0.0

func _ready() -> void:
	puff.radius = 0.28
	puff.height = 0.56
	puff.radial_segments = 6
	puff.rings = 3
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	puff.material = m
	fade.colors = PackedColorArray([Color(0.85,0.84,0.82,0.3), Color(0.9,0.9,0.9,0.0)])
	for i in 10:
		_animal(i < 2)
	for i in 4:
		var bird := Node3D.new()
		for s in [-1.0, 1.0]:
			var wing := Node3D.new()
			bird.add_child(wing)
			Arch.box(wing, Vector3(0.5, 0.04, 0.16), Vector3(s * 0.25, 0, 0), Color(0.93,0.93,0.9))
		add_child(bird)
		birds.append(bird)

func _animal(buffalo: bool) -> void:
	var n := Node3D.new()
	var c := Color(0.22,0.19,0.18) if buffalo else Color(0.72,0.42,0.18)
	var s := 1.0 if buffalo else 0.35
	Arch.box(n, Vector3(0.6,0.55,1.1) * s, Vector3(0,0.65,0) * s, c)
	Arch.box(n, Vector3(0.38,0.38,0.4) * s, Vector3(0,0.95,0.65) * s, c)
	for x in [-0.2, 0.2]:
		for z in [-0.35, 0.35]:
			Arch.box(n, Vector3(0.14,0.45,0.14) * s, Vector3(x,0.22,z) * s, c.darkened(0.3))
	if buffalo:
		Arch.box(n, Vector3(1.0,0.07,0.09), Vector3(0,1.18,0.7), Color(0.75,0.7,0.58))
	else:
		Arch.box(n, Vector3(0.05,0.09,0.11), Vector3(0,0.42,0.23), Color(0.85,0.1,0.08))
	var at := Vector2(eco.store.x, eco.store.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.0, 11.0)
	var cell: Vector2i = eco.nav.spot(Vector3(at.x, 0, at.y))
	at = Vector2(cell) + Vector2(0.5, 0.5)
	n.position = Vector3(at.x, eco.terrain.get_height(at.x, at.y), at.y)
	add_child(n)
	animals.append({"n": n, "home": at, "to": at, "wait": rng.randf() * 4.0, "speed": 0.45 if buffalo else 1.0})

func _smoke(node: Node3D, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.mesh = puff
	p.amount = 8
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0.14, 0.03, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color_ramp = fade
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(p)
	node.set_meta("smoke", true)
	smokes.append(p)

func _process(d: float) -> void:
	t += d
	for a in animals:
		var n: Node3D = a.n
		var here := Vector2(n.position.x, n.position.z)
		if a.wait > 0.0:
			a.wait -= d
			n.rotation.x = maxf(0.0, sin(t * 3.0 + a.home.x)) * 0.15
			if a.wait <= 0.0:
				a.to = a.home + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
			continue
		n.rotation.x = 0.0
		var next := here.move_toward(a.to, a.speed * d)
		if next.distance_to(a.to) < 0.05 or eco.nav.solid(next):
			a.wait = rng.randf_range(1.5, 5.0)
			continue
		n.rotation.y = atan2(next.x - here.x, next.y - here.y)
		n.position = Vector3(next.x, eco.terrain.get_height(next.x, next.y), next.y)
	for i in birds.size():
		var ang := t * 0.16 + i * 0.35
		birds[i].position = eco.store + Vector3(cos(ang) * (18 + i), 13 + sin(t + i) * 0.4, sin(ang) * (18 + i))
		birds[i].rotation.y = -ang
		for k in 2:
			birds[i].get_child(k).rotation.z = sin(t * 7.0 + i) * (0.5 if k else -0.5)
	scan -= d
	if scan > 0.0:
		return
	scan = 0.7
	for m in get_tree().get_nodes_in_group("detail"):
		m.multimesh.visible_instance_count = m.multimesh.instance_count / 2 if camera.size > 58.0 or int(S.data.quality) == 0 else -1
	smokes = smokes.filter(func(p): return is_instance_valid(p))
	var spots := {"rumah": Vector3(0.5,2.6,0), "bengkel": Vector3(-1.0,3.1,-0.8), "balai": Vector3(1.3,3.4,0)}
	for e in eco.nodes:
		var id: String = e.get("id", "rumah" if e.get("name", "") == "Rumah" else "")
		if int(S.data.quality) > 0 and smokes.size() < 8 and spots.has(id) and not e.get("site", true) and is_instance_valid(e.get("node")) and not e.node.has_meta("smoke"):
			_smoke(e.node, spots[id])
