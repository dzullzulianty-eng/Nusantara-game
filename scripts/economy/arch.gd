extends RefCounted
const F = preload("res://scripts/factions.gd")
# Arsitektur Nusantara prosedural. Anak: 0 pondasi, 1 badan, 2 atap.
const Models = preload("res://scripts/economy/models.gd")
const WOOD := Color(0.40,0.24,0.12)
const BRICK := Color(0.62,0.24,0.14)
const STONE := Color(0.47,0.46,0.43)
const THATCH := Color(0.20,0.14,0.09)
const TILE := Color(0.52,0.18,0.09)
const GOLD := Color(0.92,0.70,0.20)
const LAMP := Color(0.55,0.42,0.2)
static var mats := {}
static var f := {}
static var boxes := {}

static func add(p: Node3D, mesh: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	if not mats.has(c):
		mats[c] = StandardMaterial3D.new()
		mats[c].albedo_color = c
		mats[c].roughness = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats[c]
	mi.position = pos
	# benda kecil tidak perlu masuk pass bayangan
	if mesh is BoxMesh and mesh.size[mesh.size.max_axis_index()] < 0.4:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

static func box(p: Node3D, s: Vector3, pos: Vector3, c: Color) -> void:
	if not boxes.has(s):
		boxes[s] = BoxMesh.new()
		boxes[s].size = s
	add(p, boxes[s], pos, c)

static func cone(p: Node3D, r: float, top: float, h: float, pos: Vector3, c: Color, sides := 4) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = top
	m.height = h
	m.radial_segments = sides
	var mi := add(p, m, pos, c)
	mi.rotation.y = PI / sides
	return mi

# atap tumpang (limasan bersusun) dengan mustaka emas
static func roof(p: Node3D, w: float, d: float, y: float, tiers: int, c: Color) -> void:
	if f and f.gaya == "pelana":
		var m := PrismMesh.new()
		m.size = Vector3(w * 1.25, 0.6 + tiers * 0.35, d * 1.25)
		add(p, m, Vector3(0, y + m.size.y / 2, 0), c)
		var horn := BoxMesh.new()
		horn.size = Vector3(0.08, 0.8, 0.08)
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				add(p, horn, Vector3(x * 0.12, y + m.size.y + 0.2, z * d * 0.6), GOLD if f.nama == "Sriwijaya" else WOOD).rotation.z = -x * 0.6
		return
	for i in tiers:
		var k := 1.0 - i * 0.27
		var r := cone(p, w * 0.82 * k, w * 0.25 * k, 0.65, Vector3(0, y + 0.33 + i * 0.75, 0), c)
		r.scale.z = d / w
		box(p, Vector3(w * k * 1.18, 0.09, d * k * 1.18), Vector3(0, y + i * 0.75, 0), WOOD)
	if f and f.gaya == "stupa":
		var bell := SphereMesh.new()
		bell.radius = 0.3
		bell.height = 0.5
		add(p, bell, Vector3(0, y + tiers * 0.75, 0), STONE)
	cone(p, 0.16, 0.0, 0.6, Vector3(0, y + tiers * 0.75 + 0.2, 0), GOLD, 8)

static func hall(g: Array, w: float, d: float, h: float, wall: Color, tiers: int, rc: Color, open := false) -> void:
	var lift := 0.0
	if f:
		lift = f.panggung
		wall = Color(f.dinding)
		rc = Color(f.atap)
	var y := 0.4 + lift
	if lift > 0.0:
		box(g[0], Vector3(w, 0.15, d), Vector3(0, y, 0), WOOD)
		for x in [-0.4, 0.4]:
			for z in [-0.4, 0.4]:
				cone(g[0], 0.13, 0.11, lift, Vector3(x * w, 0.35 + lift / 2, z * d), WOOD, 10)
	box(g[0], Vector3(w, 0.35, d), Vector3(0, 0.17, 0), Color(f.dasar) if f else BRICK)
	box(g[0], Vector3(w + 0.15, 0.1, d + 0.15), Vector3(0, 0.36, 0), STONE)
	for x in [-0.42, 0.42]:
		for z in [-0.42, 0.42]:
			cone(g[1], 0.12, 0.09, h, Vector3(x * w, y + h / 2, z * d), WOOD, 10)
			cone(g[0], 0.2, 0.15, 0.16, Vector3(x * w, y + 0.06, z * d), STONE, 10) # umpak
	if not open:
		box(g[1], Vector3(w * 0.75, h, d * 0.7), Vector3(0, y + h / 2, 0), wall)
		box(g[1], Vector3(0.5, h * 0.75, 0.08), Vector3(0, y + h * 0.37, d * 0.36), THATCH)
		for x in [-0.25, 0.25]:
			box(g[1], Vector3(0.26, 0.3, 0.06), Vector3(x * w, y + h * 0.6, d * 0.355), THATCH)
		box(g[1], Vector3(0.7, 0.12, 0.12), Vector3(0, y + 0.05 + h * 0.75, d * 0.37), GOLD)
	if lift > 0.0: # tangga depan
		for i in 3:
			box(g[0], Vector3(0.8, 0.12, 0.25), Vector3(0, 0.4 + lift * (i + 0.5) / 3.0, d * 0.5 + 0.55 - i * 0.22), WOOD)
	cone(g[0], 0.2, 0.13, 0.42, Vector3(-w * 0.4, 0.55, d * 0.52), BRICK.darkened(0.2), 10) # gentong
	if f:
		cone(g[1], 0.04, 0.03, h + 1.6, Vector3(w * 0.54, (h + 1.6) / 2, d * 0.5), WOOD, 8)
		box(g[1], Vector3(0.05, 0.9, 0.3), Vector3(w * 0.54, h + 1.05, d * 0.5 + 0.17), Color(f.warna)) # umbul-umbul
		if not open:
			match f.nama:
				"Majapahit":
					for x in [-0.3, 0.3]:
						box(g[1], Vector3(0.22, h, 0.14), Vector3(x * w, y + h / 2, d * 0.37), BRICK)
						cone(g[1], 0.13, 0.0, 0.3, Vector3(x * w, y + h + 0.1, d * 0.39), GOLD, 8)
				"Sunda":
					for i in 7:
						cone(g[1], 0.035, 0.035, h, Vector3((i - 3) * w * 0.11, y + h / 2, -d * 0.36), Color(0.75, 0.65, 0.35), 6)
				"Mataram Kuno":
					box(g[1], Vector3(w * 0.78, 0.14, d * 0.73), Vector3(0, y + h * 0.5, 0), STONE.lightened(0.15))
				"Sriwijaya":
					box(g[1], Vector3(w * 0.78, 0.09, d * 0.73), Vector3(0, y + h - 0.08, 0), GOLD)
	roof(g[2], w, d, y + h, tiers, rc)

static func make(id: String, w: float, d: float, side := 0) -> Node3D:
	f = F.info(side)
	var n := Node3D.new()
	var g := []
	for i in 3:
		g.append(Node3D.new())
		n.add_child(g[i])
	match id:
		"balai": hall(g, w - 0.4, d - 0.4, 1.7, WOOD, 3, THATCH, true)
		"rumah": hall(g, w - 0.5, d - 0.6, 1.2, WOOD.lightened(0.15), 1, THATCH)
		"lumbung":
			hall(g, w - 0.8, d - 0.8, 1.5, Color(0.64,0.48,0.26), 1, TILE)
		"pasar":
			hall(g, w - 0.4, d - 0.6, 1.2, WOOD, 1, TILE, true)
			for x in [-1.2, 0.0, 1.2]:
				box(g[1], Vector3(0.7, 0.5, 0.6), Vector3(x, 0.65, 0.6), Color(0.75,0.5,0.15))
		"bengkel":
			hall(g, w - 0.5, d - 0.5, 1.3, STONE, 1, THATCH, true)
			box(g[1], Vector3(0.7, 0.6, 0.7), Vector3(-0.5, 0.7, 0), STONE.darkened(0.3))
			box(g[2], Vector3(0.35, 2.2, 0.35), Vector3(-1.0, 1.9, -0.8), BRICK)
		"barak":
			hall(g, w - 0.4, d - 0.4, 1.3, WOOD.darkened(0.2), 1, TILE)
			for i in 5:
				box(g[1], Vector3(0.06, 1.7, 0.06), Vector3(i * 0.3 - 2.0, 0.9, d * 0.45), STONE)
		"candi":
			for i in 5:
				var s := w * (1.0 - i * 0.17)
				box(g[mini(i, 2)], Vector3(s, 0.65, s), Vector3(0, 0.33 + i * 0.65, 0), STONE.darkened(0.06 * (i % 2)))
				for x in [-0.45, 0.45]:
					for z in [-0.45, 0.45]:
						cone(g[mini(i, 2)], 0.16, 0.0, 0.45, Vector3(x * s, 0.85 + i * 0.65, z * s), STONE, 6)
			box(g[0], Vector3(0.7, 0.3, 1.2), Vector3(0, 0.15, d * 0.5), STONE)
			cone(g[2], 0.45, 0.0, 1.3, Vector3(0, 3.9, 0), STONE, 8)
		"menara":
			box(g[0], Vector3(w, 0.5, d), Vector3(0, 0.25, 0), STONE)
			for x in [-0.6, 0.6]:
				for z in [-0.6, 0.6]:
					box(g[1], Vector3(0.18, 3.2, 0.18), Vector3(x, 2.0, z), WOOD)
			box(g[1], Vector3(1.8, 0.2, 1.8), Vector3(0, 3.4, 0), WOOD)
			roof(g[2], 1.7, 1.7, 4.2, 1, THATCH)
			box(g[2], Vector3(0.1, 0.9, 0.1), Vector3(0, 3.8, 0), WOOD)
		"dinding":
			box(g[0], Vector3(w, 0.4, d), Vector3(0, 0.2, 0), STONE)
			box(g[1], Vector3(w, 1.4, d * 0.7), Vector3(0, 1.1, 0), BRICK)
			for i in 3:
				box(g[1], Vector3(w + 0.02, 0.05, d * 0.72), Vector3(0, 0.75 + i * 0.35, 0), BRICK.lightened(0.3))
				box(g[2], Vector3(0.6, 0.35, d * 0.75), Vector3(i - 1.0, 1.98, 0), BRICK)
		"gerbang":
			# candi bentar: dua sayap, tengah terbuka
			for s in [-1.0, 1.0]:
				box(g[0], Vector3(1.0, 0.4, d), Vector3(s * 1.5, 0.2, 0), STONE)
				for i in 5:
					var bw := 1.0 - i * 0.17
					box(g[1 if i < 3 else 2], Vector3(bw, 0.65, d * (0.9 - i * 0.1)), Vector3(s * (1.0 + bw / 2), 0.7 + i * 0.65, 0), BRICK)
					box(g[1 if i < 3 else 2], Vector3(bw + 0.12, 0.1, d * (0.95 - i * 0.1)), Vector3(s * (1.0 + bw / 2), 1.05 + i * 0.65, 0), STONE)
		"benteng":
			box(g[0], Vector3(w, 0.5, d), Vector3(0, 0.25, 0), STONE)
			for s in [-1.0, 1.0]:
				box(g[1], Vector3(w - 0.5, 1.6, 0.5), Vector3(0, 1.3, s * (d / 2 - 0.4)), BRICK)
				box(g[1], Vector3(0.5, 1.6, d - 0.5), Vector3(s * (w / 2 - 0.4), 1.3, 0), BRICK)
				for z in [-1.0, 1.0]:
					var at := Vector3(s * (w / 2 - 0.5), 1.6, z * (d / 2 - 0.5))
					box(g[1], Vector3(1.0, 2.4, 1.0), at, STONE)
					cone(g[2], 1.0, 0.0, 0.9, at + Vector3.UP * 1.65, TILE)
			hall(g, w * 0.5, d * 0.5, 2.2, WOOD, 3, THATCH)
		"pelabuhan":
			box(g[0], Vector3(w, 0.2, d), Vector3(0, 0.2, 0), WOOD)
			for i in 8:
				box(g[0], Vector3(0.2, 1.4, 0.2), Vector3((i % 4) * 1.2 - 1.8, -0.2, (i / 4) * (d - 0.4) - d / 2 + 0.2), WOOD.darkened(0.3))
			hall(g, 2.0, 1.8, 1.0, WOOD, 1, THATCH)
			box(g[1], Vector3(0.6, 0.6, 0.6), Vector3(1.8, 0.6, 0), Color(0.6,0.45,0.2))
		"sawah":
			var field: Node3D = Models.paddy()
			field.scale = Vector3(w / 5.0, 1.0, d / 5.0)
			g[0].add_child(field)
		"kayu", "tambang":
			hall(g, 2.0, 1.8, 1.1, WOOD, 1, THATCH, true)
			for i in 4:
				if id == "kayu":
					cone(g[1], 0.2, 0.2, 1.8, Vector3(1.4, 0.2 + i % 2 * 0.35, i * 0.3 - 0.5), WOOD.lightened(0.2), 8).rotation.x = PI / 2
				else:
					box(g[1], Vector3(0.6, 0.5, 0.6), Vector3(1.4, 0.25 + i % 2 * 0.3, i * 0.4 - 0.6), STONE)
	detail(g, id, w, d)
	return n

# ciri khas tiap bangunan agar mudah dikenali
static func detail(g: Array, id: String, w: float, d: float) -> void:
	var front := d * 0.5
	match id:
		"rumah":
			var y: float = 0.4 + (f.panggung if f else 0.0)
			for x in [-0.25, 0.25]:
				box(g[1], Vector3(0.2, 0.22, 0.03), Vector3(x * (w - 0.5), y + 0.72, (d - 0.6) * 0.355 + 0.045), LAMP)
			for i in 9: # pagar bambu
				if i != 4:
					box(g[0], Vector3(0.07, 0.5, 0.07), Vector3((i - 4) * w / 9.0, 0.25, front), WOOD.lightened(0.35))
			for x in [-1.0, 1.0]:
				box(g[1], Vector3(0.06, 0.4, 0.45), Vector3(x * (w - 0.5) * 0.39, 1.2, 0), GOLD.darkened(0.4))
				cone(g[0], 0.22, 0.0, 0.5, Vector3(x * w * 0.45, 0.35, front - 0.15), Color(0.2,0.5,0.2), 7)
		"lumbung":
			for i in 6: # karung padi
				cone(g[0], 0.24, 0.14, 0.45, Vector3(w * 0.42, 0.25 + i / 4 * 0.4, (i % 4) * 0.45 - 0.7), Color(0.82,0.72,0.45), 8)
		"pasar":
			for i in 8: # tenda belang dan dagangan
				box(g[2], Vector3(w / 8.0, 0.06, 0.9), Vector3((i - 3.5) * w / 8.0, 1.55, front), Color(0.75,0.15,0.1) if i % 2 == 0 else Color(0.93,0.9,0.8))
				for j in 3:
					box(g[1], Vector3(0.18, 0.16, 0.18), Vector3((i - 3.5) * 0.4, 0.98, 0.45 + j * 0.2), Color.from_hsv(i * 0.11, 0.75, 0.8))
		"bengkel":
			box(g[1], Vector3(0.6, 0.2, 0.28), Vector3(0.6, 0.85, front - 0.5), STONE.darkened(0.6))
			box(g[1], Vector3(0.22, 0.4, 0.2), Vector3(0.6, 0.55, front - 0.5), WOOD)
			box(g[1], Vector3(0.4, 0.2, 0.05), Vector3(-0.5, 0.75, 0.38), Color(1.0,0.45,0.05))
		"barak":
			for i in 4: # perisai
				cone(g[1], 0.3, 0.3, 0.08, Vector3(i * 0.55 + 0.3, 0.75, front), Color(0.65,0.12,0.08), 10).rotation.x = PI / 2
				cone(g[1], 0.09, 0.09, 0.12, Vector3(i * 0.55 + 0.3, 0.75, front), GOLD, 8).rotation.x = PI / 2
		"balai":
			for i in 3:
				box(g[0], Vector3(2.0 - i * 0.3, 0.13, 0.4), Vector3(0, 0.07 + i * 0.13, front + 0.4 - i * 0.25), STONE)
			for x in [-1.0, 1.0]:
				cone(g[1], 0.22, 0.0, 0.7, Vector3(x * 1.3, 0.75, front), GOLD, 6)
		"menara":
			for i in 10: # tangga dan kentongan
				box(g[1], Vector3(0.5, 0.06, 0.06), Vector3(0, 0.6 + i * 0.3, 0.72), WOOD)
			cone(g[1], 0.14, 0.14, 0.6, Vector3(0.55, 3.9, 0.55), WOOD.darkened(0.3), 8)
		"pelabuhan":
			box(g[0], Vector3(2.0, 0.3, 0.7), Vector3(-1.0, 0.0, front + 0.6), WOOD.darkened(0.15))
			box(g[1], Vector3(0.07, 1.6, 0.07), Vector3(-1.0, 0.9, front + 0.6), WOOD)
			box(g[1], Vector3(0.9, 0.8, 0.04), Vector3(-0.55, 1.2, front + 0.6), Color(0.92,0.88,0.75))
		"tambang":
			box(g[1], Vector3(1.1, 1.0, 0.1), Vector3(0, 0.9, -0.6), Color(0.06,0.05,0.05))
			box(g[0], Vector3(0.7, 0.35, 0.5), Vector3(-0.6, 0.45, front), STONE.darkened(0.35))
			for x in [-0.8, -0.4]:
				box(g[0], Vector3(0.06, 0.05, 1.8), Vector3(x, 0.08, front - 0.3), STONE.darkened(0.5))
		"kayu":
			for i in 3:
				cone(g[0], 0.22, 0.2, 0.35, Vector3(-1.4, 0.18, i * 0.55 - 0.6), WOOD, 8)
			box(g[1], Vector3(0.07, 0.55, 0.07), Vector3(-1.4, 0.6, -0.6), WOOD)
			box(g[1], Vector3(0.25, 0.18, 0.06), Vector3(-1.3, 0.8, -0.6), STONE)
		"candi":
			for i in 6:
				box(g[0], Vector3(0.8, 0.22, 0.25), Vector3(0, 0.11 + i * 0.2, front + 0.55 - i * 0.2), STONE.lightened(0.15))
			box(g[0], Vector3(0.5, 0.8, 0.1), Vector3(0, 1.7, w * 0.34), Color(0.08,0.07,0.06))
