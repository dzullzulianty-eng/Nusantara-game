extends Node3D
const Fx = preload("res://scripts/world/fx.gd")
const F = preload("res://scripts/factions.gd")
const Arch = preload("res://scripts/economy/arch.gd")
# nama, ukuran x/z, biaya, HP, kerja (detik-pekerja), fungsi
const DATA := {
	"balai": ["Balai Kerajaan", 6, 5, {"kayu":100,"batu":60}, 800, 60, "Pusat kerajaan, +5 penduduk (maks 1)"],
	"rumah": ["Rumah Penduduk", 3, 3, {"kayu":50}, 200, 15, "+5 penduduk"],
	"sawah": ["Sawah", 5, 5, {"kayu":20}, 100, 12, "Sumber makanan"],
	"lumbung": ["Lumbung", 4, 4, {"kayu":60}, 300, 25, "Titik setor hasil"],
	"kayu": ["Penebangan Kayu", 4, 3, {"kayu":30}, 200, 18, "Sumber kayu (300)"],
	"tambang": ["Tambang", 4, 3, {"kayu":60}, 300, 25, "Sumber batu (600), dekat batu"],
	"pasar": ["Pasar", 5, 4, {"kayu":80,"batu":20}, 300, 30, "Jual 20 makanan = 5 emas"],
	"bengkel": ["Bengkel", 4, 4, {"kayu":70,"batu":40}, 350, 30, "Pembangunan 2x lebih cepat"],
	"barak": ["Barak", 5, 4, {"kayu":90,"batu":40}, 500, 40, "Rekrut prajurit"],
	"menara": ["Menara Pengawas", 2, 2, {"kayu":40,"batu":30}, 400, 25, "Memanah musuh otomatis"],
	"dinding": ["Dinding", 3, 1, {"batu":15}, 600, 8, "Penghalang"],
	"gerbang": ["Gerbang", 4, 1, {"batu":30,"kayu":20}, 700, 18, "Penghalang berpintu"],
	"pelabuhan": ["Pelabuhan", 5, 3, {"kayu":100}, 400, 35, "+5 makanan/10 dtk, tepi air"],
	"candi": ["Candi", 5, 5, {"batu":120,"emas":30}, 900, 70, "Lambang wibawa kerajaan"],
	"benteng": ["Benteng Kerajaan", 8, 8, {"kayu":150,"batu":200,"emas":50}, 2000, 120, "+10 penduduk (maks 1)"]}
var eco
var army
var fog
var map
var rects: Array[Rect2i] = []
var sites: Array = []
var ghost: Node3D
var ghost_id := ""
var turned := false
var at := Vector2.ZERO
var reason := ""
var clock := 0.0

func size_of(id: String, rot: bool) -> Vector2i:
	var s := Vector2i(DATA[id][1], DATA[id][2])
	return Vector2i(s.y, s.x) if rot else s

func cells(r: Rect2i) -> Array:
	var out := []
	for x in range(r.position.x, r.end.x):
		for z in range(r.position.y, r.end.y):
			out.append(Vector2i(x, z))
	return out

func taken(r: Rect2i) -> bool:
	return rects.any(func(o): return o.intersects(r))

func rect_at(id: String, p: Vector2, rot: bool) -> Rect2i:
	var s := size_of(id, rot)
	return Rect2i(Vector2i((p - Vector2(s) / 2).round()), s)

func affordable(id: String) -> bool:
	for k in DATA[id][3]:
		if eco.stock[k] < DATA[id][3][k]:
			return false
	return true

# "" berarti lokasi dan sumber daya valid
func check(id: String, p: Vector2, rot: bool) -> String:
	var r := rect_at(id, p, rot)
	var area := r if id in ["dinding", "gerbang", "menara"] else r.grow(1)
	if id in ["balai", "benteng"] and sites.any(func(s): return s.id == id):
		return "Hanya boleh satu"
	if taken(area):
		return "Bertabrakan dengan bangunan"
	var lo := 1e9
	var hi := -1e9
	for c in cells(area):
		if not eco.nav.grid.region.has_point(c) or eco.nav.grid.is_point_solid(c):
			return "Lahan terhalang / air / curam"
		var h: float = eco.terrain.get_height(c.x + 0.5, c.y + 0.5)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	for n in eco.nodes:
		if n.get("res", "") == "makanan" and area.intersects(Rect2i(floori(n.pos.x - 2.5), floori(n.pos.z - 2.5), 6, 6)):
			return "Menimpa sawah"
	if hi - lo > 1.0:
		return "Tanah tidak rata"
	if id == "tambang" and not eco.nodes.any(func(n): return n.get("res", "") in ["batu", "emas"] and Vector2(n.pos.x, n.pos.z).distance_to(p) < 12.0):
		return "Harus dekat batu atau emas"
	if id == "pelabuhan" and not cells(r.grow(5)).any(func(c): return eco.terrain.get_height(c.x + 0.5, c.y + 0.5) < 0.35 or Vector2(c).distance_to(map.LAKE) < 9.0 or map.river_info(Vector2(c)).x < 2.6):
		return "Harus di tepi air"
	if fog and not fog.explored(p):
		return "Wilayah belum dijelajahi"
	if not affordable(id):
		return "Sumber daya kurang"
	return ""

func _paint(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_override = m
	for c in n.get_children():
		_paint(c, m)

func begin(id: String, p: Vector2) -> void:
	cancel()
	ghost_id = id
	var s := size_of(id, false)
	ghost = Arch.make(id, s.x, s.y)
	add_child(ghost)
	move(p)

func move(p: Vector2) -> void:
	var r := rect_at(ghost_id, p, turned)
	at = Vector2(r.position) + Vector2(r.size) / 2
	ghost.position = Vector3(at.x, eco.terrain.get_height(at.x, at.y), at.y)
	ghost.rotation.y = PI / 2 if turned else 0.0
	refresh()

func refresh() -> void:
	var was := reason
	reason = check(ghost_id, at, turned)
	if reason != was or not ghost.has_meta("painted"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.2, 1, 0.3, 0.5) if reason == "" else Color(1, 0.2, 0.15, 0.5)
		_paint(ghost, m)
		ghost.set_meta("painted", true)

func rotate_ghost() -> void:
	if ghost:
		turned = not turned
		ghost.remove_meta("painted")
		move(at)

func cancel() -> void:
	if ghost:
		ghost.queue_free()
	ghost = null
	turned = false

# blokir petak; gerbang menyisakan 2 petak tengah
func _solid(id: String, r: Rect2i, rot: bool, n: int) -> void:
	for c in cells(r):
		var i: int = c.y - r.position.y if rot else c.x - r.position.x
		if id != "sawah" and not (id == "gerbang" and i in [1, 2]):
			eco.nav.block(c, n)

func confirm() -> bool:
	if not ghost or check(ghost_id, at, turned) != "":
		return false
	var id := ghost_id
	var rot := turned
	var r := rect_at(id, at, rot)
	_solid(id, r, rot, 1)
	# tolak jika penduduk jadi terputus dari lumbung utama
	var home: Vector2i = eco.nav.spot(eco.store)
	for u in eco.units:
		if eco.nav.path(u.position, home).is_empty():
			_solid(id, r, rot, -1)
			reason = "Menutup jalan penduduk"
			return false
	for k in DATA[id][3]:
		eco.stock[k] -= DATA[id][3][k]
	cancel()
	_raise(id, r, rot)
	return true

func _raise(id: String, r: Rect2i, rot: bool) -> void:
	rects.append(r)
	var s := size_of(id, false)
	var model := Arch.make(id, s.x, s.y)
	model.position = Vector3(at.x, eco.terrain.get_height(at.x, at.y), at.y)
	model.rotation.y = PI / 2 if rot else 0.0
	add_child(model)
	var scaffold: Node3D = Fx.site(model, s.x, s.y)
	Fx.rise(model, 0.0)
	var d := {"id": id, "name": "Proyek " + DATA[id][0], "pos": model.position, "height": 2.5, "radius": minf(s.x, s.y) * 0.5 + 0.3, "site": true, "progress": 0, "node": model, "hp": DATA[id][4] / 10, "scaffold": scaffold, "stage": 0}
	sites.append(d)
	eco._add(d)
	if army:
		d.s = army.add_structure(DATA[id][0], d.pos, 0, minf(s.x, s.y) * 0.5 + 0.5, DATA[id][4], destroy.bind(d, r, rot))
	for u in eco.units:
		if eco.nav.solid(Vector2(u.position.x, u.position.z)):
			var c: Vector2i = eco.nav.spot(u.position)
			u.position = Vector3(c.x + 0.5, eco.terrain.get_height(c.x + 0.5, c.y + 0.5), c.y + 0.5)
			u.item.pos = u.position
			u.path.clear()
	var idle: Array = eco.units.filter(func(u): return u.job == "")
	for u in (idle.slice(0, 2) if idle else eco.units.slice(0, 1)):
		u.order("bangun")
		u.target = d

func destroy(d: Dictionary, r: Rect2i, rot: bool) -> void:
	var done: bool = not d.site
	while army and not d.get("queue", []).is_empty():
		army.cancel_last(d)
	sites.erase(d)
	rects.erase(r)
	_solid(d.id, r, rot, -1)
	eco.selectables.erase(d)
	eco.nodes.erase(d)
	d.gone = true
	d.site = false
	d.node.queue_free()
	if done:
		eco.capacity -= {"balai": 5, "rumah": 5, "benteng": 10}.get(d.id, 0)
		eco.stores.erase(d.pos)
		for n in eco.nodes.duplicate():
			if n.pos == d.pos and n.has("res") and not n.has("mm"):
				n.gone = true
				eco.nodes.erase(n)
				eco.selectables.erase(n)
				if d.id != "sawah": eco.nav.block(eco.nav.cell(d.pos), -1)

func build_step(d: Dictionary) -> void:
	var info: Array = DATA[d.id]
	d.progress += (2 if sites.any(func(s): return s.id == "bengkel" and not s.site) else 1) * F.build_rate()
	var f := minf(float(d.progress) / info[5], 1.0)
	d.hp = int(info[4] * maxf(f, 0.1))
	d.name = "%s %d%% (HP %d)" % [info[0], f * 100, d.hp]
	var stage := 3 if f >= 1.0 else (2 if f >= 0.65 else (1 if f >= 0.25 else 0))
	while d.stage < stage:
		d.stage += 1
		if d.stage == 3:
			_finish(d)
	Fx.rise(d.node, f)
	Fx.dust(self, d.pos + Vector3.UP, Color(0.7,0.6,0.45))

func _finish(d: Dictionary) -> void:
	d.site = false
	d.scaffold.queue_free()
	if d.has("s") and d.id in ["menara", "benteng"]:
		d.s.reach = 10.0 if d.id == "menara" else 13.0
		d.s.dmg = 14 if d.id == "menara" else 24
	d.name = "%s · HP %d\n%s" % [DATA[d.id][0], d.hp, DATA[d.id][6]]
	eco.capacity += {"balai": 5, "rumah": 5, "benteng": 10}.get(d.id, 0)
	var res: String = {"sawah": "makanan", "kayu": "kayu", "tambang": "batu"}.get(d.id, "")
	if d.id == "lumbung":
		eco.stores.append(d.pos)
	if res != "":
		if d.id != "sawah":
			eco.nav.block(eco.nav.cell(d.pos), 1) # diimbangi saat sumber habis
		eco._add({"name": DATA[d.id][0], "pos": d.pos, "height": 3.0, "radius": 2.0, "res": res, "amount": {"sawah": 1000000000, "kayu": 300, "tambang": 600}[d.id], "pile": 0})
		eco.selectables.erase(d) # ketuk = perintah kerja

func sell() -> void:
	if eco.stock.makanan >= 20 and sites.any(func(s): return s.id == "pasar" and not s.site):
		eco.stock.makanan -= 20
		eco.stock.emas += 8 if F.knows(0, "dagang") else 5

func _process(delta: float) -> void:
	if ghost:
		refresh()
	clock += delta
	if clock >= 10.0:
		clock -= 10.0
		for s in sites:
			if s.id == "pelabuhan" and not s.site:
				eco.stock.makanan += 8 if F.knows(0, "kumpul") else 5
				if F.ids[0] == "sriwijaya" and F.knows(0, "khas"): eco.stock.emas += 8
			elif s.id == "candi" and not s.site and F.knows(0, "monumen"):
				eco.stock.emas += 5
