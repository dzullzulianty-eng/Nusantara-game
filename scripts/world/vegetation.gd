extends Node3D
const Factory = preload("res://scripts/world/mesh_factory.gd")
# jenis: [jumlah, tinggi min, tinggi maks, bayangan]
const KINDS := {"kelapa": [260,0.5,2.0,true], "rimba": [1500,1.2,11.0,true], "bambu": [250,1.2,6.0,true],
	"semak": [1100,1.0,10.0,false], "pakis": [2600,0.9,9.0,false], "batu": [550,0.3,18.0,true], "rumput": [7500,0.9,9.0,false]}

# jenis yang bisa dipilih: [nama, tinggi, radius]
const PICK := {"kelapa": ["Pohon Kelapa", 3.7, 0.9], "rimba": ["Pohon Rimba", 3.0, 1.1],
	"bambu": ["Rumpun Bambu", 3.0, 0.8], "batu": ["Batu", 0.4, 0.7]}
var selectables: Array = []

func build(map, terrain) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for kind in KINDS:
		var cfg: Array = KINDS[kind]
		var cells := {}
		var placed := 0
		for attempt in cfg[0] * 30:
			if placed >= cfg[0]:
				break
			var p := Vector2(rng.randf_range(-106, 106), rng.randf_range(-106, 106))
			var h: float = terrain.get_height(p.x, p.y)
			if h < cfg[1] or h > cfg[2] or p.distance_to(map.VILLAGE) < 18.0 or p.distance_to(map.LAKE) < 10.5:
				continue
			if map.river_info(p).x < (2.8 if kind == "batu" else 3.8):
				continue
			if kind in ["rimba", "bambu"] and map.noise.get_noise_2d(p.x * 1.4 + 40.0, p.y * 1.4) < -0.05:
				continue
			var yaw := rng.randf() * TAU
			var s := rng.randf_range(0.7, 1.3)
			var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, s * (0.85 + fposmod(p.x * 7.3, 0.35)), s))
			if PICK.has(kind):
				selectables.append({"name": PICK[kind][0], "pos": Vector3(p.x, h - 0.08, p.y), "height": PICK[kind][1] * s, "radius": PICK[kind][2] * s, "res": "batu" if kind == "batu" else "kayu", "amount": 60 if kind == "batu" else 40, "cell": Vector2i(floori(p.x / 40.0), floori(p.y / 40.0)), "kind": kind})
			var key := Vector2i(floori(p.x / 40.0), floori(p.y / 40.0))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(b, Vector3(p.x, h - 0.08, p.y)))
			placed += 1
		var mesh := Factory.make(kind)
		for key in cells:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = cells[key].size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, cells[key][i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			if not cfg[3]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.add_to_group("detail")
			add_child(mi)
			for it in selectables:
				if it.kind == kind and it.cell == key:
					it.mm = mm
					it.i = cells[key].find_custom(func(x): return x.origin.is_equal_approx(it.pos))
