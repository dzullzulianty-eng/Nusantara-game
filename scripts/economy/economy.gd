extends Node3D
const Fx = preload("res://scripts/world/fx.gd")
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Arch = preload("res://scripts/economy/arch.gd")
const Villager = preload("res://scripts/economy/villager.gd")
const RES_COLOR := {"makanan": Color(0.9,0.8,0.35), "kayu": Color(0.45,0.27,0.12), "batu": Color(0.55,0.55,0.58), "emas": Color(1.0,0.75,0.1)}
const TRAIN_COST := 50
const HOUSE_COST := 50
const SLOTS := [Vector2(19,2), Vector2(25,0), Vector2(31,2), Vector2(35,8), Vector2(18,8), Vector2(19,-4), Vector2(31,-4), Vector2(25,-6)]
var stock := {"makanan": 0, "kayu": 0, "batu": 0, "emas": 0}
var capacity := 0
var side := 0
var units: Array = []
var nodes: Array = []
var selectables: Array
var nav = preload("res://scripts/economy/nav.gd").new()
var terrain
var store := Vector3(26, 0, 8)
var slot := 0
var stores: Array = []
var kingdom

func drop(from: Vector3) -> Vector3:
	var best := store
	for s in stores:
		if from.distance_squared_to(s) < from.distance_squared_to(best):
			best = s
	return best

func _place(n: Node3D, p: Vector2) -> Vector3:
	n.position = Vector3(p.x, terrain.get_height(p.x, p.y), p.y)
	add_child(n)
	return n.position

func _footprint(p: Vector3) -> void:
	for x in range(-1, 2):
		for z in range(-1, 2):
			nav.block(nav.cell(p) + Vector2i(x, z), 1)

func _add(d: Dictionary) -> Dictionary:
	selectables.append(d)
	nodes.append(d)
	return d

func setup(map, ter, items: Array) -> void:
	terrain = ter
	selectables = items
	nav.setup(map, ter)
	for it in items:
		nav.block(nav.cell(it.pos), 1)
		nodes.append(it)
	var barn := Arch.make("lumbung", 4, 4)
	store = _place(barn, map.VILLAGE)
	_footprint(store)
	_site(true)
	for p in [Vector2(21, 16), Vector2(31, 16)]:
		var at := _place(Models.paddy(), p)
		_add({"name": "Sawah", "pos": at, "height": 0.3, "radius": 2.6, "res": "makanan", "amount": 1000000000, "pile": 0})
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.70, 0.12)
	gold.metallic = 0.8
	gold.roughness = 0.35
	for p in [Vector2(39, -1), Vector2(41, 5), Vector2(13, -2)]:
		var c: Vector2i = nav.spot(Vector3(p.x, 0, p.y))
		var rock := MeshInstance3D.new()
		rock.mesh = Models.Factory.make("batu")
		rock.material_override = gold
		rock.scale = Vector3.ONE * 1.4
		var at := _place(rock, Vector2(c.x + 0.5, c.y + 0.5))
		nav.block(c, 1)
		_add({"name": "Tambang Emas", "pos": at, "height": 0.6, "radius": 1.0, "res": "emas", "amount": 500, "node": rock})
	for i in 3:
		spawn()

func spawn() -> Node3D:
	var u := Villager.new()
	u.eco = self
	Models.person(u)
	var c: Vector2i = nav.spot(store + Vector3(units.size() % 5 - 2, 0, 4))
	_place(u, Vector2(c.x + 0.5, c.y + 0.5))
	u.item = {"name": "Penduduk", "pos": u.position, "height": 1.6, "radius": 0.9, "unit": u}
	selectables.append(u.item)
	units.append(u)
	return u

func can_train() -> bool:
	return stock.makanan >= TRAIN_COST and units.size() < capacity

func train() -> void:
	if can_train():
		stock.makanan -= TRAIN_COST
		spawn()

func can_build() -> bool:
	while kingdom and slot < SLOTS.size() and kingdom.taken(Rect2i(Vector2i(SLOTS[slot]) - Vector2i(2, 2), Vector2i(5, 5))):
		slot += 1
	return stock.kayu >= HOUSE_COST and slot < SLOTS.size()

func build_house() -> void:
	if can_build():
		stock.kayu -= HOUSE_COST
		_site(false)

func _site(done: bool) -> void:
	var h := Arch.make("rumah", 3, 3)
	var at := _place(h, SLOTS[slot])
	slot += 1
	_footprint(at)
	# geser penduduk yang tertimpa fondasi
	for u in units:
		if nav.solid(Vector2(u.position.x, u.position.z)):
			var c: Vector2i = nav.spot(u.position)
			u.position = Vector3(c.x + 0.5, terrain.get_height(c.x + 0.5, c.y + 0.5), c.y + 0.5)
			u.item.pos = u.position
			u.path.clear()
	var d := {"name": "Proyek Rumah", "pos": at, "height": 2.5, "radius": 1.8, "site": true, "progress": 0, "node": h}
	_add(d)
	d.scaffold = Fx.site(h, 3, 3)
	Fx.rise(h, 0.0)
	if done:
		d.progress = 14
		build_step(d)

func build_step(d: Dictionary) -> void:
	if not d.site:
		return
	if d.has("id"):
		kingdom.build_step(d)
		return
	d.progress += 1
	Fx.rise(d.node, minf(d.progress / 15.0, 1.0))
	Fx.dust(self, d.pos + Vector3.UP, Color(0.7,0.6,0.45))
	if d.progress >= 15:
		d.site = false
		d.scaffold.queue_free()
		d.name = "Rumah"
		capacity += 5

func has_porter() -> bool:
	return units.any(func(u): return u.job == "angkut")

func find(job: String, from: Vector3, skip: Array) -> Dictionary:
	var best := {}
	var bd := 1e9
	for n in nodes:
		var ok: bool = n.get("site", false) if job == "bangun" else (n.get("pile", 0) > 0 if job == "angkut" else n.get("res", "") == job)
		var d := from.distance_squared_to(n.pos)
		if ok and d < bd and not n in skip:
			best = n
			bd = d
	return best

func deplete(n: Dictionary) -> void:
	n.gone = true
	nodes.erase(n)
	selectables.erase(n)
	nav.block(nav.cell(n.pos), -1)
	if n.has("mm"):
		if n.res == "kayu":
			var full: Transform3D = n.awal if n.has("awal") else n.mm.get_instance_transform(n.i)
			get_tree().create_timer(150.0, false).timeout.connect(_regrow.bind(n, full))
		Fx.fell(n, self)
	elif n.has("node"):
		n.node.hide()

# pohon tumbuh lagi bila lahannya masih kosong
func _regrow(n: Dictionary, full: Transform3D) -> void:
	var c: Vector2i = nav.cell(n.pos)
	if nav.grid.is_point_solid(c):
		return
	n.erase("awal")
	n.erase("gone")
	n.amount = 40
	_add(n)
	nav.block(c, 1)
	var mm: MultiMesh = n.mm
	var i: int = n.i
	create_tween().tween_method(func(k: float): mm.set_instance_transform(i, Transform3D(full.basis.scaled(Vector3.ONE * k), full.origin)), 0.1, 1.0, 10.0)

# perintah ketuk saat penduduk terpilih
func command(selected: Array, hit: Dictionary, ground: Vector3) -> bool:
	var workers := selected.filter(func(s): return s.has("unit"))
	if workers.is_empty() or hit.has("unit"):
		return false
	var job: String = "bangun" if hit.get("site", false) else hit.get("res", "")
	for w in workers:
		if job == "":
			w.unit.move_to(ground)
		else:
			w.unit.order(job)
			w.unit.target = hit
	return true
