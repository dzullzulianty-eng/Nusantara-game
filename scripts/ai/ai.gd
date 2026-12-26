# Kerajaan musuh: biaya sama dengan pemain, hanya tahu apa yang pernah dilihat
extends Node3D
const Fx = preload("res://scripts/world/fx.gd")
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Villager = preload("res://scripts/economy/villager.gd")
const Arch = preload("res://scripts/economy/arch.gd")
const Soldier = preload("res://scripts/military/soldier.gd")
const RES_COLOR := {"makanan": Color(0.9,0.8,0.35), "kayu": Color(0.45,0.27,0.12), "batu": Color(0.55,0.55,0.58), "emas": Color(1.0,0.75,0.1)}
const LEVELS := {
	"mudah": {"every":4.0, "workers":6, "wave":8, "ratio":1.6, "first":420.0, "repair":false, "tech":0, "towers":0, "smart":false, "units":["tombak","pedang"]},
	"normal": {"every":2.5, "workers":9, "wave":7, "ratio":1.2, "first":300.0, "repair":true, "tech":1, "towers":1, "smart":false, "units":["tombak","pedang","panah"]},
	"sulit": {"every":1.2, "workers":12, "wave":6, "ratio":1.0, "first":180.0, "repair":true, "tech":2, "towers":2, "smart":true, "units":["tombak","pedang","panah","kuda"]}}
var eco
var kingdom
var army
var terrain
var nav
var cfg: Dictionary
var stock := {"makanan": 0, "kayu": 0, "batu": 0, "emas": 0}
var units: Array = []
var sites: Array = []
var farms: Array = []
var barn: Dictionary
var capacity := 5
var side := 1
var store := Vector3.ZERO
var base := Vector2.ZERO
var seen := {}
var now := {}
var known := {}
var clock := 0.0
var think := 0.0
var look := 0.0
var tech := 0
var made := 0
var scout
var walker
var state := "membangun"
var alive := true
var wait := 0.0

func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, terrain.get_height(p.x, p.y), p.y)

func setup(e, k, a, map, level: String) -> void:
	eco = e
	kingdom = k
	army = a
	terrain = e.terrain
	nav = e.nav
	cfg = LEVELS[level]
	add_to_group("musuh")
	var best := -1.0
	for min_d in [90.0, 75.0, 60.0, 40.0]:
		for x in range(-80, 81, 8):
			for z in range(-80, 81, 8):
				var p := Vector2(x, z)
				var dist: float = p.distance_to(map.VILLAGE)
				if dist < min_d or nav.solid(p):
					continue
				var free := 0
				for i in range(-10, 11, 2):
					for j in range(-10, 11, 2):
						free += int(not nav.solid(p + Vector2(i, j)))
				var score := free + dist * 0.3
				# jalur dicek hanya untuk calon terbaik (A* mahal)
				if score > best and not nav.path(ground(map.VILLAGE), Vector2i(p)).is_empty():
					best = score
					base = p
		if best >= 0.0:
			break
	store = ground(base)
	barn = _add_building("lumbung", base, true)
	for o in [Vector2(-6, 5), Vector2(6, 5)]:
		_farm(ground(Vector2(nav.spot(ground(base + o)))))
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.7, 0.12)
	for o in [Vector2(8, -6), Vector2(-9, -4)]:
		var c: Vector2i = nav.spot(ground(base + o))
		var rock := MeshInstance3D.new()
		rock.mesh = Models.Factory.make("batu")
		rock.material_override = gold
		rock.position = ground(Vector2(c) + Vector2(0.5, 0.5))
		add_child(rock)
		nav.block(c, 1)
		eco._add({"name": "Tambang Emas", "pos": rock.position, "height": 0.6, "radius": 1.0, "res": "emas", "amount": 500, "node": rock})
	for i in 3:
		spawn_worker()
	vision()

func _farm(at: Vector3) -> void:
	var m := Models.paddy()
	m.position = at
	add_child(m)
	farms.append({"name": "Sawah musuh", "pos": at, "res": "makanan", "amount": 1000000000, "pile": 0})

func _add_building(id: String, p: Vector2, done: bool) -> Dictionary:
	var r: Rect2i = kingdom.rect_at(id, p, false)
	kingdom._solid(id, r, false, 1)
	kingdom.rects.append(r)
	var s: Vector2i = kingdom.size_of(id, false)
	var c := Vector2(r.position) + Vector2(r.size) / 2
	var m := Arch.make(id, s.x, s.y, 1)
	m.position = ground(c)
	add_child(m)
	var d := {"id": id, "pos": m.position, "node": m, "site": not done, "progress": 0, "repair": false}
	d.s = army.add_structure(kingdom.DATA[id][0], m.position, 1, minf(s.x, s.y) * 0.5 + 0.5, kingdom.DATA[id][4], destroyed.bind(d, r))
	if not done:
		d.scaffold = Fx.site(m, s.x, s.y)
		Fx.rise(m, 0.0)
	sites.append(d)
	return d

func destroyed(d: Dictionary, r: Rect2i) -> void:
	sites.erase(d)
	kingdom.rects.erase(r)
	kingdom._solid(d.id, r, false, -1)
	d.gone = true
	d.site = false
	d.node.queue_free()
	if d.id == "rumah" and d.progress >= kingdom.DATA.rumah[5]: capacity -= 5
	if is_same(d, barn): alive = false

func count(id: String) -> int:
	return sites.filter(func(d): return d.id == id).size()

func can_pay(cost: Dictionary) -> bool:
	return cost.keys().all(func(k): return stock[k] >= cost[k])

func pay(cost: Dictionary) -> void:
	for k in cost:
		stock[k] -= cost[k]

func place(id: String) -> bool:
	if clock < wait or not can_pay(kingdom.DATA[id][3]):
		return false
	for radius in range(5, 46, 2):
		for i in 32:
			var p := base + Vector2.from_angle(i * TAU / 32) * radius
			if kingdom.check(id, p, false) in ["", "Sumber daya kurang"]:
				pay(kingdom.DATA[id][3])
				_add_building(id, p, false)
				return true
	wait = clock + 20.0
	return false

func spawn_worker() -> void:
	var u := Villager.new()
	u.eco = self
	Models.person(u)
	var c: Vector2i = nav.spot(ground(base + Vector2(units.size() % 5 - 2, 4)))
	u.position = ground(Vector2(c) + Vector2(0.5, 0.5))
	add_child(u)
	units.append(u)

# antarmuka yang dipakai skrip penduduk
func has_porter() -> bool:
	return false
func deplete(n: Dictionary) -> void:
	eco.deplete(n)
func drop(from: Vector3) -> Vector3:
	var best := store
	for d in sites:
		if d.id == "lumbung" and not d.site and from.distance_squared_to(d.pos) < from.distance_squared_to(best):
			best = d.pos
	return best

func find(job: String, from: Vector3, skip: Array) -> Dictionary:
	var best := {}
	var bd := 1e9
	for n in (sites if job == "bangun" else (farms if job == "makanan" else eco.nodes)):
		var ok: bool = n.site if job == "bangun" else (n.get("res", "") == job and (job == "makanan" or ((n.has("mm") or n.has("node")) and seen.has(cell(Vector2(n.pos.x, n.pos.z))))))
		var d := from.distance_squared_to(n.pos)
		if ok and d < bd and not n in skip:
			best = n
			bd = d
	return best

func build_step(d: Dictionary) -> void:
	if not d.site:
		return
	if d.repair:
		if stock.kayu < 1: return
		stock.kayu -= 1
		d.s.hp = mini(d.s.max_hp, d.s.hp + d.s.max_hp / 25)
		if d.s.hp >= d.s.max_hp:
			d.site = false
			d.repair = false
		return
	d.progress += 1
	var f: float = float(d.progress) / kingdom.DATA[d.id][5]
	Fx.rise(d.node, minf(f, 1.0))
	if f >= 1.0:
		d.site = false
		if d.has("scaffold"):
			d.scaffold.queue_free()
		if d.id == "rumah": capacity += 5
		if d.id == "sawah": _farm(d.pos)
		if d.id == "menara":
			d.s.reach = 9.0
			d.s.dmg = 10

func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / 8.0).floor())

func reveal(p: Vector2, sight: float) -> void:
	var r := ceili(sight / 8.0)
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			var c := cell(p) + Vector2i(x, z)
			if (Vector2(c) * 8.0 + Vector2(4, 4)).distance_to(p) <= sight + 2.0:
				now[c] = true
				seen[c] = true

func vision() -> void:
	now.clear()
	for u in units:
		reveal(Vector2(u.position.x, u.position.z), 10.0)
	for u in army.list:
		if u.team == 1:
			reveal(u.p2(), (18.0 if u.radius > 0 else Soldier.T[u.type][6]))
	for k in known.keys():
		if now.has(cell(known[k].pos)) or (known[k].type != "bangunan" and clock - known[k].time > 60.0):
			known.erase(k)
	for u in army.list:
		if u.team == 0 and u.visible and now.has(cell(u.p2())):
			var power: float = 0.0 if u.type == "bangunan" else u.hp * Soldier.T[u.type][2] / 1000.0
			known[u.get_instance_id()] = {"pos": u.p2(), "time": clock, "type": u.type, "power": power, "name": u.item.get("name", "")}

func soldiers() -> Array:
	return army.list.filter(func(u): return u.team == 1 and u.type != "bangunan")

func power(list: Array) -> float:
	var p := 0.0
	for u in list:
		p += u.hp * Soldier.T[u.type][2] * u.atk / 1000.0
	return p

# ancaman = pasukan pemain yang TERLIHAT di dekat bangunan sendiri
func threats() -> Array:
	return known.values().filter(func(k): return k.type != "bangunan" and sites.any(func(d): return Vector2(d.pos.x, d.pos.z).distance_to(k.pos) < 18.0))

func unseen_spot(from: Vector2) -> Vector2:
	var best := base
	var bd := 1e9
	for x in range(-10, 10):
		for z in range(-10, 10):
			var p := Vector2(x, z) * 8.0 + Vector2(4, 4)
			var d := p.distance_to(from)
			if not seen.has(cell(p)) and d < bd and not nav.solid(p):
				bd = d
				best = p
	seen[cell(best)] = true
	return best

func send(list: Array, to: Vector2) -> void:
	var idle := list.filter(func(u): return u.order == "idle" or u.dest.distance_to(to) > 6.0)
	army.move(idle, to, "amove")

func decide() -> void:
	var mine := soldiers()
	var danger := threats()
	if danger:
		state = "bertahan"
		send(mine, danger[0].pos)
	else:
		if state == "bertahan" or (state == "menyerang" and cfg.smart and mine.size() < cfg.wave / 2):
			send(mine, base + Vector2(0, 6))
			state = "membangun"
		var enemy := 0.0
		for k in known.values():
			enemy += k.power
		if clock > cfg.first and (mine.size() >= cfg.wave or (state == "menyerang" and mine.size() >= cfg.wave / 2)) and power(mine) >= enemy * cfg.ratio:
			state = "menyerang"
			var targets := known.values()
			if targets:
				var score := func(k): return base.distance_to(k.pos) - (40.0 if cfg.smart and k.name in ["Sawah", "Lumbung", "Rumah Penduduk"] else 0.0)
				targets.sort_custom(func(x, y): return score.call(x) < score.call(y))
				send(mine, targets[0].pos)
			else:
				var idle := mine.filter(func(u): return u.order == "idle")
				if idle: army.move(idle, unseen_spot(idle[0].p2()), "amove")
		elif mine and state == "membangun":
			if not is_instance_valid(scout) or scout.hp <= 0: scout = mine[0]
			if scout.order == "idle": scout.command("move", unseen_spot(scout.p2()))
	economy(danger.is_empty())

func economy(safe: bool) -> void:
	if units.size() < mini(cfg.workers, capacity) and stock.makanan >= eco.TRAIN_COST:
		stock.makanan -= eco.TRAIN_COST
		spawn_worker()
	if not sites.any(func(d): return d.site):
		if units.size() >= capacity and capacity < cfg.workers: place("rumah")
		elif count("barak") == 0: place("barak")
		elif count("lumbung") < 2: place("lumbung")
		elif count("sawah") < 1 and cfg.tech > 0: place("sawah")
		elif count("menara") < cfg.towers: place("menara")
	for d in sites:
		if d.id == "barak" and not d.site and not d.repair and soldiers().size() < cfg.wave + 4:
			var kind: String = cfg.units[made % cfg.units.size()]
			if cfg.smart:
				var horses := known.values().filter(func(k): return k.type == "kuda").size()
				var bows := known.values().filter(func(k): return k.type == "panah").size()
				if horses > 2: kind = "tombak"
				elif bows > 2: kind = "kuda"
			if not can_pay(Soldier.T[kind][8]): kind = "tombak"
			if can_pay(Soldier.T[kind][8]):
				var u = army.spawn(kind, 1, Vector2(d.pos.x, d.pos.z + 4))
				if u:
					pay(Soldier.T[kind][8])
					made += 1
					u.atk = 1.0 + 0.15 * tech
					u.plate = tech
	var cost := {"kayu": 100, "emas": 40 * (tech + 1)}
	if tech < cfg.tech and count("barak") > 0 and can_pay(cost):
		pay(cost)
		tech += 1
		for u in soldiers():
			u.atk = 1.0 + 0.15 * tech
			u.plate = tech
	if cfg.repair and safe:
		for d in sites:
			if not d.site and d.s.hp < d.s.max_hp and stock.kayu > 10:
				d.site = true
				d.repair = true
	assign()

func assign() -> void:
	var jobs := ["makanan", "kayu", "makanan", "kayu", "batu", "emas"]
	var builders := (2 if cfg.smart else 1) if sites.any(func(d): return d.site) else 0
	for i in units.size():
		var u = units[i]
		if u == walker and not u.path.is_empty(): continue
		var j: String = "bangun" if i < builders else jobs[(i - builders) % jobs.size()]
		if j in ["batu", "emas"] and find(j, u.position, []).is_empty():
			if not is_instance_valid(walker) or walker.path.is_empty():
				walker = u
				u.move_to(ground(unseen_spot(Vector2(u.position.x, u.position.z))))
				continue
			j = "kayu"
		if u.job != j: u.order(j)

func step(d: float) -> void:
	clock += d
	look -= d
	think -= d
	if not alive:
		return
	if look <= 0.0:
		look = 1.0
		vision()
	if think <= 0.0:
		think = cfg.every
		decide()

func _process(d: float) -> void:
	step(d)
