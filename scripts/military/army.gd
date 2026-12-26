extends Node3D
const F = preload("res://scripts/factions.gd")
const Soldier = preload("res://scripts/military/soldier.gd")
const CAP := 60
const LIMIT := 5 # panjang antrean per bangunan
const TIME := {"tombak":8.0, "pedang":10.0, "panah":10.0, "kuda":14.0, "penjaga":16.0, "khusus":18.0, "ketapel":22.0, "angkut":15.0, "perang":22.0}
const FORMS := ["Baris", "Kotak", "Baji"]
var eco
var map
var camera
var selection
var sea = preload("res://scripts/economy/nav.gd").new()
var list: Array = []
var arrows: Array = []
var hash := {}
var budget := 0
var form := 0
var mode := ""
var multi := false
var note := ""
var arrow_mesh := BoxMesh.new()

func setup() -> void:
	arrow_mesh.size = Vector3(0.07, 0.07, 0.6)
	sea.grid.region = Rect2i(-112, -112, 224, 224)
	sea.grid.offset = Vector2(0.5, 0.5)
	sea.grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	sea.grid.update()
	for x in range(-112, 112):
		for z in range(-112, 112):
			var p := Vector2(x + 0.5, z + 0.5)
			if not (eco.terrain.get_height(p.x, p.y) < -0.3 or p.distance_to(map.LAKE) < 8.0):
				sea.base[Vector2i(x, z)] = true
				sea.grid.set_point_solid(Vector2i(x, z))

func ground(p: Vector2, water: bool) -> float:
	if water:
		return 1.0 if p.distance_to(map.LAKE) < 9.0 else 0.0
	return eco.terrain.get_height(p.x, p.y)

func own() -> Array:
	return list.filter(func(u): return u.team == 0 and u.visible and u.type != "bangunan")

func spawn(kind: String, team: int, near: Vector2):
	var u := Soldier.new()
	u.a = self
	u.setup(kind, team)
	var n = sea if u.ship() else eco.nav
	var c: Vector2i = n.spot(Vector3(near.x, 0, near.y))
	if n.grid.is_point_solid(c):
		u.free()
		return null
	var p := Vector2(c.x + 0.5, c.y + 0.5)
	u.position = Vector3(p.x, ground(p, u.ship()), p.y)
	u.item.pos = u.position
	add_child(u)
	list.append(u)
	eco.selectables.append(u.item)
	return u

func recruit(kind: String, building: Dictionary) -> bool:
	var cost: Dictionary = Soldier.T[kind][8]
	if building.get("site", true) or not building.id in Soldier.T[kind][9] or own().size() >= CAP:
		return false
	if kind == "ketapel" and F.age[0] < 1:
		note = "Ketapel perlu Zaman Kerajaan"
		return false
	for k in cost:
		if eco.stock[k] < cost[k]:
			note = "Sumber daya kurang"
			return false
	var queue: Array = building.get("queue", [])
	if queue.size() >= LIMIT or own().size() + queued() >= CAP:
		note = "Antrean atau batas pasukan penuh"
		return false
	if kind in ["angkut", "perang"] and sea.grid.is_point_solid(sea.spot(Vector3(building.pos.x, 0, building.pos.z + 4))):
		note = "Tidak ada perairan dalam di dekat pelabuhan"
		return false
	for k in cost:
		eco.stock[k] -= cost[k]
	queue.append(kind)
	building.queue = queue
	return true

func queued() -> int:
	var n := 0
	if eco.kingdom:
		for d in eco.kingdom.sites:
			n += d.get("queue", []).size()
	return n

# batalkan pesanan terakhir, biaya dikembalikan penuh
func cancel_last(d: Dictionary) -> void:
	var queue: Array = d.get("queue", [])
	if queue.is_empty():
		return
	var kind: String = queue.pop_back()
	var cost: Dictionary = Soldier.T[kind][8]
	for k in cost:
		eco.stock[k] += cost[k]
	if queue.is_empty():
		d.train = 0.0

func produce(delta: float) -> void:
	if not eco.kingdom:
		return
	for d in eco.kingdom.sites:
		var queue: Array = d.get("queue", [])
		if queue.is_empty():
			continue
		var kind: String = queue[0]
		d.train = minf(d.get("train", 0.0) + delta, TIME[kind])
		if d.train < TIME[kind]:
			continue
		var u = spawn(kind, 0, Vector2(d.pos.x, d.pos.z) + Vector2(randf_range(-2, 2), 4))
		if u == null:
			continue
		queue.pop_front()
		d.train = 0.0
		if d.has("rally"):
			u.command("amove", d.rally)

func nearest(s):
	var best = null
	var bd: float = Soldier.T[s.type][6]
	var r := ceili(bd / 6.0)
	var c := Vector2i((s.p2() / 6.0).floor())
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			for u in hash.get(c + Vector2i(x, z), []):
				if u.team != s.team and s.alive(u) and (Soldier.T[s.type][3] > 3.0 or u.ship() == s.ship()):
					var d: float = s.p2().distance_to(u.p2()) + (5.0 if u.type == "bangunan" and s.type != "ketapel" else 0.0)
					if d < bd:
						bd = d
						best = u
	return best

func shoot(from, to, dmg: int) -> void:
	var m := MeshInstance3D.new()
	m.mesh = arrow_mesh
	add_child(m)
	m.position = from.position + Vector3.UP * 1.3
	if from.type == "ketapel":
		m.scale = Vector3(5, 5, 0.6)
	arrows.append({"m": m, "a": m.position, "from": from, "to": to, "dmg": dmg, "t": 0.0, "dur": maxf(0.15, from.p2().distance_to(to.p2()) / 16.0)})

func add_structure(title: String, at: Vector3, team: int, radius: float, hp: int, gone: Callable):
	var s = preload("res://scripts/military/structure.gd").new()
	s.a = self
	s.team = team
	s.radius = radius
	s.hp = hp
	s.max_hp = hp
	s.position = at
	s.on_destroy = gone
	s.item = {"name": title + (" (musuh)" if team else ""), "pos": at, "height": 3.0, "radius": radius, "mil": s}
	add_child(s)
	list.append(s)
	if team: eco.selectables.append(s.item)
	return s

func die(u) -> void:
	list.erase(u)
	if u.type == "bangunan":
		u.hp = 0
		eco.selectables.erase(u.item)
		u.item.gone = true
		u.on_destroy.call()
		u.queue_free()
		return
	eco.selectables.erase(u.item)
	u.item.gone = true
	u.bar.hide()
	for c in u.cargo:
		die(c)
	var tw: Tween = u.create_tween()
	if u.ship():
		tw.tween_property(u, "position:y", u.position.y - 2.5, 2.0)
	else:
		tw.tween_property(u.body, "rotation:x", -PI / 2, 0.4)
		tw.tween_interval(2.5)
		tw.tween_property(u, "position:y", u.position.y - 1.0, 1.0)
	tw.tween_callback(u.queue_free)

func board(u, boat) -> void:
	u.command("idle")
	u.hide()
	list.erase(u)
	eco.selectables.erase(u.item)
	u.item.gone = true
	boat.cargo.append(u)

func unload(boat) -> void:
	for u in boat.cargo.duplicate():
		var c: Vector2i = eco.nav.spot(boat.position)
		if eco.nav.grid.is_point_solid(c) or Vector2(c).distance_to(boat.p2()) > 8.0:
			note = "Kapal terlalu jauh dari daratan"
			return
		var p := Vector2(c.x + 0.5, c.y + 0.5)
		boat.cargo.erase(u)
		u.position = Vector3(p.x, ground(p, false), p.y)
		u.item.pos = u.position
		u.item.erase("gone")
		u.show()
		list.append(u)
		eco.selectables.append(u.item)

func move(units: Array, to: Vector2, o: String) -> void:
	if units.is_empty():
		return
	var mid := Vector2.ZERO
	for u in units:
		mid += u.p2() / units.size()
	var f := mid.direction_to(to) if mid.distance_to(to) > 1.0 else Vector2(0, 1)
	var side := f.orthogonal()
	var sorted := units.duplicate()
	sorted.sort_custom(func(x, y): return Soldier.T[x.type][3] < Soldier.T[y.type][3])
	var n := sorted.size()
	var cols := mini(n, 10) if form == 0 else ceili(sqrt(n))
	var row := 0
	var col := 0
	for i in n:
		var w: int = mini(2 * row + 1, n - i + col) if form == 2 else mini(cols, n - i + col)
		var gap := 3.5 if sorted[i].ship() else 1.3
		sorted[i].command(o, to + (side * (col - (w - 1) * 0.5) - f * row) * gap)
		col += 1
		if col >= w:
			col = 0
			row += 1

# dipanggil dari ketukan; true = ketukan sudah dipakai
func command(sel: Array, hit: Dictionary, at: Vector3) -> bool:
	if mode == "kumpul" and sel.size() == 1 and sel[0].has("id"):
		sel[0].rally = Vector2(at.x, at.z)
		mode = ""
		note = "Titik kumpul dipasang"
		return true
	var u = hit.get("mil")
	if multi and u and u.team == 0:
		var next := sel.filter(func(i): return i.has("mil") and i.mil.team == 0)
		if hit in next: next.erase(hit)
		else: next.append(hit)
		selection.select(next)
		return true
	var mine: Array = sel.filter(func(i): return i.has("mil") and i.mil.team == 0).map(func(i): return i.mil)
	if mine.is_empty():
		return false
	if u and mode == "ikuti" and u.team == 0:
		for m in mine:
			if m != u: m.command("follow", Vector2.ZERO, u)
	elif u and u.team == 1:
		for m in mine:
			m.command("attack", Vector2.ZERO, u)
	elif u and u.type == "angkut" and not u in mine:
		for m in mine:
			if not m.ship(): m.command("board", Vector2.ZERO, u)
	elif u:
		return false
	else:
		move(mine, Vector2(at.x, at.z), "amove" if mode == "serang" else "move")
	mode = ""
	return true

func drill(at: Vector2) -> void:
	var home := Vector2(eco.store.x, eco.store.z)
	for i in 10:
		var u = spawn(["tombak", "pedang", "panah", "kuda"][i % 4], 1, at + Vector2(14 + i / 5 * 1.5, i % 5 * 1.5))
		if u: u.command("amove", home)

func tick(d: float) -> void:
	produce(d)
	budget = 6  # batas pencarian jalur per frame
	hash.clear()
	for u in list:
		var c := Vector2i((u.p2() / 6.0).floor())
		if not hash.has(c): hash[c] = []
		hash[c].append(u)
	for u in list.duplicate():
		if u.hp > 0 and u.visible:
			u.tick(d)
	# pemisahan agar tidak menumpuk
	for cell in hash.values():
		for i in cell.size():
			for j in range(i + 1, cell.size()):
				var x = cell[i]
				var y = cell[j]
				if x.ship() == y.ship() and x.hp > 0 and y.hp > 0 and x.visible and y.visible:
					var v: Vector2 = x.p2() - y.p2()
					var min_d := 2.4 if x.ship() else 0.75
					if v.length_squared() < min_d * min_d:
						var push := (v.normalized() if v.length() > 0.01 else Vector2.RIGHT) * d * 1.2
						x.shift(push)
						y.shift(-push)
	for s in arrows.duplicate():
		s.t += d / s.dur
		var alive: bool = is_instance_valid(s.to) and s.to.hp > 0
		if alive:
			var end: Vector3 = s.to.position + Vector3.UP
			var p: Vector3 = s.a.lerp(end, minf(s.t, 1.0)) + Vector3.UP * sin(minf(s.t, 1.0) * PI) * 1.2
			if p.distance_to(s.m.position) > 0.05: s.m.look_at_from_position(s.m.position, p)
			s.m.position = p
		if s.t >= 1.0 or not alive:
			if alive: s.to.hurt(s.dmg, s.from if is_instance_valid(s.from) else null)
			s.m.queue_free()
			arrows.erase(s)

func _process(d: float) -> void:
	tick(d)
