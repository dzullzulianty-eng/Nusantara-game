extends Node3D
# detail desa: jalan setapak, sumur, lesung, gapura, obor, kunang-kunang
const Arch = preload("res://scripts/economy/arch.gd")
const Langit = preload("res://scripts/world/sky_light.gd")
var eco
var lights: Array = []
var flies := CPUParticles3D.new()
var t := 0.0

func _at(p: Vector3) -> Vector3:
	var h: float = eco.terrain.get_height(p.x, p.z)
	return Vector3(p.x, h, p.z)

func _prop(p: Vector3, solid := false) -> Node3D:
	var n := Node3D.new()
	n.position = _at(p)
	add_child(n)
	if solid:
		eco.nav.block(eco.nav.cell(n.position), 1)
	return n

# jembatan kayu: buka jalur warga menyeberangi sungai
func _bridge(z: int) -> Vector3:
	var map = eco.kingdom.map
	var cx := 0.0
	var best := 1e9
	for i in range(-60, 61):
		var r: Vector2 = map.river_info(Vector2(i * 0.5, z + 1.0))
		if r.x < best:
			best = r.x
			cx = roundf(i * 0.5)
	var water: float = map.river_info(Vector2(cx, z + 1.0)).y
	var h := water + 0.6
	eco.terrain.decks.append([Rect2(cx - 5.0, z, 10.0, 2.0), h])
	for x in range(int(cx) - 5, int(cx) + 5):
		for j in 2:
			var c := Vector2i(x, z + j)
			eco.nav.base.erase(c)
			eco.nav.grid.set_point_solid(c, eco.nav.count.get(c, 0) > 0)
	var n := Node3D.new()
	n.position = Vector3(cx, h, z + 1.0)
	add_child(n)
	var wood := Color(0.45,0.29,0.15)
	for i in 20:
		Arch.box(n, Vector3(0.46, 0.14, 2.2), Vector3(-4.75 + i * 0.5, -0.07, 0), wood.lightened((i % 3) * 0.08))
	for s in [-1.05, 1.05]:
		Arch.box(n, Vector3(10.0, 0.1, 0.1), Vector3(0, 0.75, s), wood)
		for x in [-4.9, -2.5, 0.0, 2.5, 4.9]:
			Arch.box(n, Vector3(0.14, 0.8, 0.14), Vector3(x, 0.35, s), wood.darkened(0.2))
			Arch.box(n, Vector3(0.24, 1.6, 0.24), Vector3(x, -0.85, s), wood.darkened(0.45))
	return Vector3(cx + 5.5, 0, z + 1.0)

func _ready() -> void:
	var s: Vector3 = eco.store
	var stone := Color(0.47,0.46,0.43)
	var wood := Color(0.40,0.24,0.12)
	var well := _prop(s + Vector3(-10, 0, 7), true)
	Arch.cone(well, 0.6, 0.55, 0.6, Vector3(0, 0.3, 0), stone, 10)
	Arch.cone(well, 0.45, 0.45, 0.05, Vector3(0, 0.61, 0), Color(0.15,0.35,0.5), 10)
	for x in [-0.65, 0.65]:
		Arch.box(well, Vector3(0.1, 1.5, 0.1), Vector3(x, 0.75, 0), wood)
	Arch.cone(well, 1.0, 0.0, 0.5, Vector3(0, 1.75, 0), Color(0.2,0.14,0.09), 4)
	var mortar := _prop(s + Vector3(2.5, 0, 3.9), true)
	Arch.box(mortar, Vector3(1.2, 0.35, 0.4), Vector3(0, 0.2, 0), wood)
	Arch.box(mortar, Vector3(0.9, 0.04, 0.22), Vector3(0, 0.39, 0), Color(0.85,0.7,0.3))
	var gate := Arch.make("gerbang", 4, 1)
	gate.position = _at(s + Vector3(0, 0, 9))
	add_child(gate)
	for x in [-2, 1]:
		eco.nav.block(eco.nav.cell(gate.position) + Vector2i(x, 0), 1)
	# jalan setapak dari lumbung
	var ends: Array = [s + Vector3(-10, 0, 6), s + Vector3(2.5, 0, 3), s + Vector3(0, 0, 11)]
	for v in eco.SLOTS:
		ends.append(Vector3(v.x, 0, v.y + 2.0))
	for z in [10, 34]:
		ends.append(_bridge(z))
	var from := s + Vector3(0, 0, 2.3)
	var tiles: Array = []
	for e in ends:
		var steps := int(from.distance_to(e) / 0.55) + 1
		for i in steps:
			var p: Vector3 = _at(from.lerp(e, float(i) / steps))
			tiles.append(Transform3D(Basis(Vector3.UP, i * 1.3), p + Vector3.UP * 0.02))
	var tile := CylinderMesh.new()
	tile.top_radius = 0.42
	tile.bottom_radius = 0.45
	tile.height = 0.04
	tile.radial_segments = 7
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.50,0.38,0.24)
	tile.material = dirt
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tile
	mm.instance_count = tiles.size()
	for i in tiles.size():
		mm.set_instance_transform(i, tiles[i])
	var road := MultiMeshInstance3D.new()
	road.multimesh = mm
	add_child(road)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0,0.6,0.15)
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.34
	ball.material = fire
	for v in [Vector3(-2.2,0,9.8), Vector3(2.2,0,9.8), Vector3(-3,0,3), Vector3(5,0,2), Vector3(-9,0,5), Vector3(7,0,7)]:
		var post := _prop(s + v)
		Arch.box(post, Vector3(0.09, 1.4, 0.09), Vector3(0, 0.7, 0), wood)
		var flame := MeshInstance3D.new()
		flame.mesh = ball
		flame.position.y = 1.55
		post.add_child(flame)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0,0.65,0.3)
		lamp.omni_range = 7.0
		lamp.position.y = 1.8
		post.add_child(lamp)
		lights.append([flame, lamp])
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE * 0.07
	var glow: StandardMaterial3D = fire.duplicate()
	glow.albedo_color = Color(0.8,1.0,0.35)
	dot.material = glow
	flies.mesh = dot
	flies.amount = 30
	flies.lifetime = 4.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(12, 0.8, 10)
	flies.gravity = Vector3.ZERO
	flies.spread = 180.0
	flies.initial_velocity_min = 0.2
	flies.initial_velocity_max = 0.5
	flies.position = _at(s) + Vector3.UP * 1.2
	add_child(flies)

func _process(d: float) -> void:
	t += d
	var m: float = Langit.malam
	for i in lights.size():
		lights[i][0].visible = m > 0.05
		lights[i][1].visible = m > 0.05
		lights[i][0].scale.y = 1.0 + sin(t * 11.0 + i) * 0.2
		lights[i][1].light_energy = m * (1.8 + sin(t * 9.0 + i) * 0.2)
	flies.emitting = m > 0.6
	var win: StandardMaterial3D = Arch.mats.get(Arch.LAMP)
	if win:
		win.emission_enabled = m > 0.05
		win.emission = Color(1.0,0.7,0.3)
		win.emission_energy_multiplier = m * 2.0
