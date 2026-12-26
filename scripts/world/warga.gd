extends Node3D
# warga desa dengan kegiatan harian (hiasan, tidak dihitung sebagai penduduk)
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
# [warna baju, barang, seruan, lama singgah, tujuan]
const ROLES := [
	["b5562f", "pikulan", "Sayuur! Sayur segar!", 5.0, "rumah"],
	["2f6f8f", "pikulan", "Jamu! Jamuu!", 5.0, "rumah"],
	["7a5a9a", "kendi", "Menimba air", 4.0, "selang"],
	["4f7d3a", "sapu", "Menyapu halaman", 8.0, "rumah"],
	["a8862c", "alu", "Menumbuk padi", 10.0, "lumbung"],
	["c04848", "", "Ayo kejar aku!", 0.5, "main"],
	["3f62a8", "", "Hore!", 0.5, "main"],
	["6b4a32", "", "Apa kabar, tetangga?", 7.0, "rumah"]]
const Langit = preload("res://scripts/world/sky_light.gd")
var eco
var list: Array = []
var t := 0.0

func _ready() -> void:
	for i in ROLES.size():
		var r: Array = ROLES[i]
		var n := Node3D.new()
		add_child(n)
		var legs := []
		var arm := Node3D.new()
		Models.figure(n, F.ids[0], legs, arm, 0.0, Color(r[0]))
		var wood := Color(0.45,0.3,0.15)
		match r[1]:
			"pikulan":
				Models.box(n, Vector3(1.3, 0.05, 0.05), Vector3(0, 1.18, -0.05), wood)
				for x in [-0.62, 0.62]:
					Models.box(n, Vector3(0.02, 0.55, 0.02), Vector3(x, 0.9, -0.05), wood)
					Models.tube(n, 0.14, 0.22, 0.22, Vector3(x, 0.55, -0.05), Color(0.75,0.6,0.3))
					for j in 3:
						Models.ball(n, 0.08, Vector3(x + (j - 1) * 0.1, 0.7, -0.05), Color(0.3,0.6,0.2) if x < 0 else Color(0.85,0.35,0.1))
			"kendi":
				Models.ball(n, 0.17, Vector3(0, 1.75, 0), Color(0.6,0.3,0.18))
			"sapu", "alu":
				Models.tube(arm, 0.035, 0.035, 1.1, Vector3(0, -0.4, 0.15), wood)
				if r[1] == "sapu":
					Models.tube(arm, 0.18, 0.03, 0.3, Vector3(0, -0.95, 0.15), Color(0.7,0.55,0.25))
		if r[4] == "main":
			n.scale = Vector3.ONE * 0.65
		var say := Label3D.new()
		say.text = r[2]
		say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		say.font_size = 40
		say.outline_size = 10
		say.pixel_size = 0.007
		say.position.y = 2.3
		n.add_child(say)
		var c: Vector2i = eco.nav.spot(eco.store + Vector3(i - 4, 0, 5))
		n.position = Vector3(c.x + 0.5, eco.terrain.get_height(c.x + 0.5, c.y + 0.5), c.y + 0.5)
		list.append({"n": n, "r": r, "legs": legs, "arm": arm, "say": say, "path": PackedVector2Array(), "wait": i * 0.7, "trip": 0, "night": false})

func _goal(w: Dictionary) -> Vector3:
	if Langit.malam > 0.5:
		var beds: Array = eco.nodes.filter(func(x): return str(x.name).begins_with("Rumah"))
		if not beds.is_empty():
			return beds.pick_random().pos + Vector3(0, 0, 2)
		return eco.store + Vector3(0, 0, 2)
	var around := Vector3(randf_range(-7, 7), 0, randf_range(-3, 8))
	var kind: String = w.r[4]
	w.trip += 1
	if kind == "lumbung":
		return eco.store + Vector3(2.5, 0, 3.2)
	if kind == "selang" and w.trip % 2 == 0:
		return eco.store + Vector3(randf_range(-3, 3), 0, 3)
	if kind == "selang":
		return eco.store + Vector3(-10, 0, 6)
	var homes: Array = eco.nodes.filter(func(x): return str(x.name).begins_with("Rumah"))
	if kind == "rumah" and not homes.is_empty():
		return homes.pick_random().pos + Vector3(randf_range(-1, 1), 0, 2.5)
	return eco.store + around

func _process(d: float) -> void:
	t += d
	for w in list:
		var n: Node3D = w.n
		var night: bool = Langit.malam > 0.5
		if night != w.night:
			w.night = night
			n.visible = true
			w.path = PackedVector2Array()
			w.wait = randf() * 3.0
			w.say.text = "Sudah malam, pulang dulu" if night else w.r[2]
		if not n.visible:
			continue
		var walking: bool = not w.path.is_empty()
		w.say.visible = not walking or (w.r[1] == "pikulan" and fmod(t, 6.0) < 2.0)
		if walking:
			var here := Vector2(n.position.x, n.position.z)
			var next: Vector2 = w.path[0]
			if eco.nav.solid(next):
				w.path = PackedVector2Array()
				continue
			if here.distance_to(next) > 0.01:
				n.rotation.y = atan2(next.x - here.x, next.y - here.y)
			here = here.move_toward(next, d * (2.8 if w.r[4] == "main" else 1.4))
			if here.distance_to(next) < 0.01:
				w.path.remove_at(0)
				if w.path.is_empty():
					w.wait = w.r[3]
					n.visible = not w.night
					if w.r[4] in ["lumbung", "selang"]:
						n.rotation.y = 0.0
			n.position = Vector3(here.x, eco.terrain.get_height(here.x, here.y), here.y)
		else:
			w.wait -= d
			if w.wait <= 0.0:
				w.path = eco.nav.path(n.position, eco.nav.spot(_goal(w)))
				w.wait = 2.0
		for i in w.legs.size():
			w.legs[i].rotation.x = sin(t * 8.0 + i * PI) * 0.55 if walking else 0.0
		var busy: bool = not walking and w.r[1] in ["sapu", "alu"]
		w.arm.rotation.x = -0.7 + sin(t * 5.0) * 0.6 if busy else 0.0
