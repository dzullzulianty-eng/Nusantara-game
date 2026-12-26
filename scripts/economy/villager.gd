extends Node3D
const Fx = preload("res://scripts/world/fx.gd")
const F = preload("res://scripts/factions.gd")
const CAP := 10
const JOBS := {"": "Penduduk", "makanan": "Petani", "kayu": "Penebang Kayu", "batu": "Penambang Batu", "emas": "Penambang Emas", "bangun": "Pembangun", "angkut": "Pengangkut"}
const COLORS := {"": Color(0.85,0.8,0.68), "makanan": Color(0.25,0.5,0.2), "kayu": Color(0.55,0.22,0.12), "batu": Color(0.4,0.42,0.48), "emas": Color(0.85,0.65,0.15), "bangun": Color(0.2,0.3,0.6), "angkut": Color(0.5,0.2,0.45)}
const Models = preload("res://scripts/economy/models.gd")
var eco
var item := {}
var job := ""
var state := "Menganggur"
var path := PackedVector2Array()
var target := {}
var skip: Array = []
var carry := 0
var carry_res := ""
var work := 0.0
var t := 0.0
var retry := 0.0
var legs: Array = []
var arm: Node3D
var pack: MeshInstance3D

var frac := 0.0

func cap() -> int:
	return CAP + (5 if job == "makanan" and F.knows(eco.side, "kumpul") else 0)

func order(j: String) -> void:
	job = j
	target = {}
	skip.clear()
	retry = 0.0
	path.clear()
	state = "Menganggur"
	Models.hold(self, j)
	item.name = JOBS[j]

func move_to(p: Vector3) -> void:
	order("")
	path = eco.nav.path(position, eco.nav.spot(p))
	state = "Berjalan"

func _process(delta: float) -> void:
	step(delta)

func step(d: float) -> void:
	t += d
	var walking := not path.is_empty()
	var working := false
	if walking:
		_walk(d)
	elif job == "":
		state = "Menganggur"
	else:
		working = _act(d)
	for i in legs.size():
		legs[i].rotation.x = sin(t * 9.0 + i * PI) * 0.6 if walking else 0.0
	arm.rotation.x = -1.2 + sin(t * 8.0) * 0.9 if working else 0.0
	pack.visible = carry > 0
	# hanya pose: posisi dan logika tidak berubah
	rotation.x = 0.28 if working and job == "makanan" else 0.0
	if not walking and job == "":
		rotation.y += sin(t * 0.6 + position.x) * d * 0.5
		arm.rotation.x = -0.25 + sin(t * 1.3 + position.z) * 0.2
	if carry > 0:
		pack.material_override.albedo_color = eco.RES_COLOR[carry_res]
	item.pos = position

func _walk(d: float) -> void:
	var left := 2.8 * d * (1.2 if F.knows(eco.side, "jalan") else 1.0)
	while left > 0.0 and not path.is_empty():
		var next := path[0]
		if eco.nav.solid(next):
			path.clear()
			return
		var here := Vector2(position.x, position.z)
		var m := minf(here.distance_to(next), left)
		if m > 0.001:
			rotation.y = atan2(next.x - here.x, next.y - here.y)
		here = here.move_toward(next, m)
		left -= m
		if here.distance_to(next) < 0.01:
			path.remove_at(0)
		position = Vector3(here.x, eco.terrain.get_height(here.x, here.y), here.y)

# true jika sudah sampai; jika belum, mulai berjalan
func _go(p: Vector3) -> bool:
	var c: Vector2i = eco.nav.spot(p)
	if Vector2(position.x, position.z).distance_to(Vector2(c.x + 0.5, c.y + 0.5)) < 0.1:
		return true
	path = eco.nav.path(position, c)
	if path.is_empty() and not target.is_empty():
		skip.append(target)
		target = {}
	return false

func _deliver() -> void:
	state = "Mengantar ke lumbung"
	if _go(eco.drop(position)):
		eco.stock[carry_res] += carry
		carry = 0

func _act(d: float) -> bool:
	if carry > 0 and (carry >= cap() or job == "angkut" or job != carry_res):
		_deliver()
		return false
	if target.is_empty() or target.get("gone", false) or (job == "bangun" and not target.site) or (job == "angkut" and target.pile == 0):
		target = {}
		if t >= retry:  # jeda pencarian agar hemat CPU
			target = eco.find(job, position, skip)
			if target.is_empty():
				retry = t + 1.0
	if target.is_empty():
		if carry > 0:
			_deliver()
		else:
			state = "Menunggu pekerjaan"
		return false
	state = "Menuju lokasi"
	if not _go(target.pos):
		return false
	if job == "angkut":
		carry = mini(cap(), target.pile)
		target.pile -= carry
		carry_res = "makanan"
		return false
	state = "Bekerja"
	work += d
	if work >= 1.0:
		work -= 1.0
		if job == "bangun":
			eco.build_step(target)
		else:
			frac += 2.0 * F.gather(eco.side, job)
			var take := mini(mini(int(frac), cap() - carry), target.amount)
			frac -= int(frac)
			target.amount -= take
			Fx.chip(target, eco)
			carry += take
			carry_res = job
			if target.amount <= 0:
				eco.deplete(target)
			if job == "makanan" and carry >= cap() and eco.has_porter():
				target.pile += carry
				carry = 0
	return true
