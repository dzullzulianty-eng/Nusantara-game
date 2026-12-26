# Naik zaman ala Age of Empires dan tombol warga menganggur
extends Node
const F = preload("res://scripts/factions.gd")
const G = preload("res://scripts/session.gd")
const COST := [{"makanan":250,"emas":50}, {"makanan":500,"emas":200}]
const ENEMY := {"mudah": 600.0, "normal": 420.0, "sulit": 300.0}
var hud
var eco
var kingdom
var army
var camera
var selection
var up := Button.new()
var idle := Button.new()
var left := 0.0
var clock := 0.0
var last := 0

func _ready() -> void:
	for b in [up, idle]:
		hud._button(b, "")
		b.custom_minimum_size = Vector2(120, 40)
		b.add_theme_font_size_override("font_size", 15)
		hud.top_row.add_child(b)
		hud.top_row.move_child(b, hud.home.get_index())
	up.pressed.connect(advance)
	idle.pressed.connect(next_idle)

func ready_to_advance() -> bool:
	var age: int = F.age[0]
	if left > 0.0 or age >= 2:
		return false
	if not kingdom.sites.any(func(s): return s.id == "balai" and not s.site):
		return false
	return COST[age].keys().all(func(k): return eco.stock[k] >= COST[age][k])

func advance() -> void:
	if not ready_to_advance():
		return
	var cost: Dictionary = COST[F.age[0]]
	for k in cost:
		eco.stock[k] -= cost[k]
	left = 30.0

func promote(side: int) -> void:
	F.age[side] += 1
	for u in army.list:
		if u.team == side and u.type != "bangunan":
			u.max_hp = int(u.max_hp * 1.15)
			u.hp = int(u.hp * 1.15)

func idlers() -> Array:
	return eco.units.filter(func(u): return u.job == "")

func next_idle() -> void:
	var list := idlers()
	if list.is_empty():
		return
	last = (last + 1) % list.size()
	selection.select([list[last].item])
	camera.focus_on(list[last].position)

func _process(d: float) -> void:
	clock += d
	if G.mode in ["bebas", "kampanye"] and ENEMY.has(G.level) and F.age[1] < mini(2, int(clock / ENEMY[G.level])):
		promote(1)
	if left > 0.0:
		left -= d
		if left <= 0.0:
			promote(0)
	var age: int = F.age[0]
	if left > 0.0:
		up.text = "Naik zaman %d dtk" % ceili(left)
	elif age >= 2:
		up.text = "Zaman Puncak"
	else:
		up.text = "Naik Zaman %dM %dE" % [COST[age].makanan, COST[age].emas]
	up.disabled = not ready_to_advance()
	var n := idlers().size()
	idle.text = "Nganggur: %d" % n
	idle.disabled = n == 0
