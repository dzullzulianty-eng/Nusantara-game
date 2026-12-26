extends Node3D
const F = preload("res://scripts/factions.gd")
const Models = preload("res://scripts/economy/models.gd")
const Arch = preload("res://scripts/economy/arch.gd")
# nama, hp, damage, jarak, jeda serang, armor, pandang, laju, biaya, bangunan
const T := {
	"tombak": ["Tombak",90,12,1.9,1.2,2,10,2.8,{"makanan":40,"kayu":20},["barak"]],
	"pedang": ["Pedang",110,15,1.3,1.0,3,10,2.8,{"makanan":50,"emas":10},["barak"]],
	"panah": ["Pemanah",65,11,7.5,1.5,0,12,2.8,{"makanan":40,"kayu":35},["barak"]],
	"kuda": ["Berkuda",140,17,1.6,1.2,3,12,5.0,{"makanan":80,"emas":30},["barak"]],
	"penjaga": ["Penjaga",200,18,1.5,1.2,6,10,2.4,{"makanan":80,"emas":50},["balai","benteng"]],
	"khusus": ["Pasukan Khusus",120,24,1.3,0.8,2,14,3.8,{"makanan":90,"emas":60},["benteng"]],
	"angkut": ["Kapal Angkut",220,0,0.0,1.0,3,8,3.2,{"kayu":80},["pelabuhan"]],
	"perang": ["Kapal Perang",320,24,9.0,2.0,5,14,3.0,{"kayu":120,"emas":40},["pelabuhan"]],
	"ketapel": ["Ketapel",90,40,10.0,3.5,0,12,1.6,{"kayu":120,"emas":60},["barak"]]}
static var meshes := {}
var a
var type := ""
var team := 0
var hp := 0
var max_hp := 0
var order := "idle"
var dest := Vector2.ZERO
var goal := Vector2.INF
var path := PackedVector2Array()
var target
var leader
var cargo: Array = []
var item := {}
var cool := 0.0
var swing := 0.0
var think := 0.0
var flash := 0.0
var run := 0.0
var radius := 0.0
var atk := 1.0
var plate := 0
var t := 0.0
var body := Node3D.new()
var arm := Node3D.new()
var bar: MeshInstance3D
var legs: Array = []

func ship() -> bool:
	return type in ["angkut", "perang"]

func p2() -> Vector2:
	return Vector2(position.x, position.z)

func b(p: Node3D, s: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	if not meshes.has(s):
		meshes[s] = BoxMesh.new()
		meshes[s].size = s
	return Arch.add(p, meshes[s], at, c)

func setup(kind: String, side: int) -> void:
	type = kind
	team = side
	max_hp = int(T[type][1] * F.unit(team, type)[0] * (1.0 + 0.15 * F.age[team]))
	hp = max_hp
	add_child(body)
	var cloth: Color = Color(0.75,0.1,0.08) if team else {"penjaga": Color(0.9,0.7,0.2), "khusus": Color(0.08,0.08,0.1)}.get(type, Color(0.1,0.3,0.65))
	if F.ids[team]: cloth = Color(F.info(team).warna)
	var wood := Color(0.35,0.2,0.1)
	var iron := Color(0.65,0.67,0.7)
	var skin := Color(0.55,0.35,0.22)
	if ship():
		b(body, Vector3(1.3,0.6,3.4), Vector3(0,0.3,0), wood)
		b(body, Vector3(0.7,0.5,0.9), Vector3(0,0.55,1.9), wood)
		for z in ([-0.7, 0.8] if type == "perang" else [0.0]):
			b(body, Vector3(0.12,2.4,0.12), Vector3(0,1.7,z), wood)
			b(body, Vector3(1.5,1.3,0.06), Vector3(0,2.0,z), cloth)
		for x in [-1.1, 1.1]:
			b(body, Vector3(0.16,0.16,2.8), Vector3(x,0.12,0), wood.lightened(0.15))
		for z in [-0.9, 0.9]:
			b(body, Vector3(2.3,0.09,0.12), Vector3(0,0.5,z), wood)
		b(body, Vector3(0.6,0.9,0.4), Vector3(0,0.8,-1.7), wood.darkened(0.2))
		if type == "perang":
			b(body, Vector3(1.8,0.2,0.25), Vector3(0,0.75,0.2), iron.darkened(0.6))
	elif type == "ketapel":
		b(body, Vector3(1.0,0.25,1.6), Vector3(0,0.45,0), wood)
		for x in [-0.6, 0.6]:
			for z in [-0.55, 0.55]:
				b(body, Vector3(0.16,0.55,0.55), Vector3(x,0.28,z), wood.darkened(0.4))
		b(body, Vector3(0.1,0.6,0.1), Vector3(0,0.8,0.2), wood)
		b(body, Vector3(0.7,0.2,0.1), Vector3(0,1.15,0.2), cloth)
		arm.position = Vector3(0,0.7,0.3)
		body.add_child(arm)
		b(arm, Vector3(0.12,0.12,1.5), Vector3(0,0.35,-0.5), wood)
		b(arm, Vector3(0.32,0.32,0.32), Vector3(0,0.45,-1.25), iron.darkened(0.5))
	else:
		var y := 0.0
		if type == "kuda":
			y = 0.55
			Models.capsule(body, 0.28, 1.35, Vector3(0, 0.8, 0), wood).rotation.x = PI / 2
			Models.capsule(body, 0.14, 0.7, Vector3(0, 1.15, 0.65), wood).rotation.x = 0.5
			Models.capsule(body, 0.12, 0.44, Vector3(0, 1.45, 0.9), wood).rotation.x = PI / 2
			Models.capsule(body, 0.06, 0.6, Vector3(0, 0.75, -0.75), wood.darkened(0.5)).rotation.x = 0.5
			for x in [-0.18, 0.18]:
				for z in [-0.4, 0.4]:
					var hip := Node3D.new()
					hip.position = Vector3(x, 0.65, z)
					body.add_child(hip)
					Models.tube(hip, 0.06, 0.09, 0.65, Vector3(0, -0.32, 0), wood.darkened(0.3))
					legs.append(hip)
		var rider: Array = []
		Models.figure(body, F.ids[team], rider if y else legs, arm, y, cloth, 0.3 if y else 0.12)
		match type:
			"tombak", "kuda":
				b(arm, Vector3(0.06,0.06,2.0), Vector3(0,-0.4,0.5), wood)
				b(arm, Vector3(0.09,0.09,0.3), Vector3(0,-0.4,1.6), iron)
			"panah":
				for k in [-1, 0, 1]:
					b(arm, Vector3(0.06,0.34,0.06), Vector3(0,-0.4 + k * 0.3,0.35 - absi(k) * 0.14), wood)
			_:
				b(arm, Vector3(0.06,0.14,0.8 if type != "khusus" else 0.5), Vector3(0,-0.42,0.4), iron)
		if type in ["pedang", "penjaga"]:
			Models.tube(body, 0.3, 0.3, 0.06, Vector3(-0.36, 0.92, 0.14), wood.lightened(0.2)).rotation.x = PI / 2
			Models.ball(body, 0.08, Vector3(-0.36, 0.92, 0.18), Color(0.85, 0.68, 0.22))
	bar = b(self, Vector3(1.0,0.09,0.09), Vector3(0, 3.2 if ship() else 2.3, 0), Color(0.9,0.15,0.1) if team else Color(0.2,0.85,0.25))
	bar.visible = false
	item = {"name": F.title(team, type, T[type][0]) + (" (musuh)" if team else ""), "pos": position, "height": 1.8, "radius": 1.6 if ship() else 0.8, "mil": self}

func command(o: String, p := Vector2.ZERO, who = null) -> void:
	order = o
	dest = p
	target = who if o == "attack" else null
	leader = who if o == "follow" else null
	goal = Vector2.INF
	path.clear()

func alive(u) -> bool:
	return is_instance_valid(u) and u.hp > 0 and u.visible

func tick(d: float) -> void:
	t += d
	cool -= d
	think -= d
	flash -= d
	if not alive(target):
		target = null
		if order == "attack": order = "idle"
	if order == "follow" and not alive(leader): order = "idle"
	if think <= 0.0:
		think = 0.3 + randf() * 0.2
		if T[type][2] > 0 and target == null and order != "move" and order != "board":
			target = a.nearest(self)
	if swing > 0.0:
		swing -= d
		if swing <= 0.0: strike()
	var go := Vector2.INF
	var busy := false
	var reach: float = T[type][3]
	if target and order != "move":
		var far: float = p2().distance_to(target.p2()) - target.radius
		if order == "hold" and target.p2().distance_to(dest) > maxf(reach, 6.0):
			target = null
		elif far <= reach:
			busy = true
			rotation.y = atan2(target.position.x - position.x, target.position.z - position.z)
			if cool <= 0.0:
				cool = T[type][4]
				swing = cool * 0.4
			elif reach < 3.0 and swing <= 0.0 and cool > 0.4:
				# gerak menyamping agar duel terlihat hidup
				shift((target.p2() - p2()).orthogonal().normalized() * sin(t * 2.0 + get_instance_id() % 7) * 0.7 * d)
		else:
			go = target.p2()
	if go == Vector2.INF and not busy:
		match order:
			"move", "amove":
				go = dest
				if p2().distance_to(dest) < 0.7: order = "idle"; go = Vector2.INF
			"hold":
				if p2().distance_to(dest) > 0.5: go = dest
			"follow":
				if p2().distance_to(leader.p2()) > 2.5: go = leader.p2()
			"board":
				if alive(leader): go = leader.p2()
				if alive(leader) and p2().distance_to(leader.p2()) < 6.0 and leader.cargo.size() < 8:
					a.board(self, leader)
					return
	var moving := go != Vector2.INF and walk(go, d)
	run = run + d if moving else (run if busy else 0.0)
	animate(moving)
	item.pos = position

func shift(v: Vector2) -> bool:
	var q := p2() + v
	var n = a.sea if ship() else a.eco.nav
	if absf(q.x) > 111.0 or absf(q.y) > 111.0 or n.solid(q):
		return false
	position = Vector3(q.x, a.ground(q, ship()), q.y)
	return true

func walk(to: Vector2, d: float) -> bool:
	var n = a.sea if ship() else a.eco.nav
	if (goal.distance_to(to) > 1.5 or path.is_empty()) and a.budget > 0:
		a.budget -= 1
		goal = to
		path = n.path(position, n.spot(Vector3(to.x, 0, to.y)))
		if path.size() > 1: path.remove_at(0)
		if path.is_empty():
			order = "idle"
			target = null
	if path.is_empty():
		return false
	var next := path[0]
	var step := minf(p2().distance_to(next), T[type][7] * d)
	var v := p2().direction_to(next) * step
	if step > 0.001:
		rotation.y = atan2(v.x, v.y)
		if not shift(v):
			path.clear()
			return false
	if p2().distance_to(next) < 0.15:
		path.remove_at(0)
		# tujuan petak terisi: anggap sampai bila sudah paling dekat
		if path.is_empty() and order in ["move", "amove"] and to == dest and p2().distance_to(dest) < 2.0: order = "idle"
	return true

func animate(moving: bool) -> void:
	var k: float = swing / (T[type][4] * 0.4) if swing > 0.0 else 0.0
	body.position.y = absf(sin(t * 9.0)) * 0.08 if moving and not ship() else (sin(t * 1.7) * 0.07 if ship() else 0.0)
	body.scale.y = 1.0 + sin(t * 2.2) * 0.015
	body.position.z = (1.0 - k) * 0.25 if swing > 0.0 and T[type][3] < 3.0 else 0.0
	body.rotation.x = -0.35 if flash > 0.0 else 0.0
	body.rotation.z = sin(t * 2.0) * 0.04 if ship() else 0.0
	arm.rotation.x = -2.2 * k if swing > 0.0 else 0.0
	for i in legs.size():
		legs[i].rotation.x = sin(t * 10.0 + i * PI) * 0.6 if moving else 0.0
	bar.visible = hp < max_hp and body.visible
	bar.scale.x = maxf(0.05, float(hp) / max_hp)
	bar.global_rotation.y = PI / 4

func strike() -> void:
	if not alive(target):
		return
	var dmg: float = T[type][2] * atk * F.unit(team, type)[1] * (1.0 + 0.15 * F.age[team])
	if type == "ketapel" and target.type == "bangunan": dmg *= 3.0
	if team == 0 and F.knows(0, "formasi") and a.form == 2: dmg *= 1.1
	if type == "tombak" and target.type == "kuda": dmg *= 2.0
	if type == "kuda" and run > 1.0: dmg *= 1.6
	run = 0.0
	if T[type][3] > 3.0:
		a.shoot(self, target, int(dmg))
	elif p2().distance_to(target.p2()) - target.radius <= T[type][3] + 0.7:
		target.hurt(int(dmg), self)

func hurt(dmg: int, from) -> void:
	if hp <= 0:
		return
	hp -= maxi(1, dmg - T[type][5] - plate - F.armor(team, a.form))
	flash = 0.15
	if hp <= 0:
		a.die(self)
	elif target == null and T[type][2] > 0 and order != "move" and alive(from) and (from.ship() == ship() or T[type][3] > 3.0):
		target = from
