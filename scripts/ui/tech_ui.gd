extends CanvasLayer
const F = preload("res://scripts/factions.gd")
var hud
var kingdom
var open := Button.new()
var panel := PanelContainer.new()
var buttons := {}

func _ready() -> void:
	hud._button(open, "Teknologi")
	hud.dock(open)
	open.pressed.connect(func(): panel.visible = not panel.visible)
	hud.tools.add_child(open)
	panel.add_theme_stylebox_override("panel", hud._style())
	panel.position = Vector2(170, 64)
	panel.visible = false
	var row := HBoxContainer.new()
	panel.add_child(row)
	add_child(panel)
	var cols := {}
	for c in ["Ekonomi", "Militer", "Budaya"]:
		cols[c] = VBoxContainer.new()
		var l := Label.new()
		l.text = c + " (perlu Balai)"
		cols[c].add_child(l)
		row.add_child(cols[c])
	var list: Array = F.TECH.keys()
	if F.ids[0]:
		list.append("khas")
	for id in list:
		var b := Button.new()
		hud._button(b, "")
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(300, 60)
		b.pressed.connect(research.bind(id))
		cols["Budaya" if id == "khas" else F.TECH[id][0]].add_child(b)
		buttons[id] = b
	hud.extra = hud.extra + [open, panel]

func built(id: String) -> bool:
	return kingdom.sites.any(func(s): return s.id == id and not s.site)

func can(id: String) -> bool:
	var cost := F.price(id)
	return not F.knows(0, id) and built("balai") and (id != "monumen" or built("candi")) and cost.keys().all(func(k): return kingdom.eco.stock[k] >= cost[k])

func research(id: String) -> void:
	if not can(id):
		return
	var cost := F.price(id)
	for k in cost:
		kingdom.eco.stock[k] -= cost[k]
	F.tech[0][id] = true
	if id == "monumen":
		kingdom.eco.capacity += 10
	if id == "kapal":
		for u in kingdom.army.list:
			if u.team == 0 and u.ship():
				u.max_hp = int(u.max_hp * 1.25)
				u.hp = int(u.hp * 1.25)

func _process(_d: float) -> void:
	if not panel.visible:
		return
	for id in buttons:
		var e: Array = F.info(0).spesial if id == "khas" else [F.TECH[id][1], F.TECH[id][2]]
		var cost := F.price(id)
		var tag := "✓" if F.knows(0, id) else ", ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], k]))
		buttons[id].text = "%s (%s)\n%s" % [e[0], tag, e[1]]
		buttons[id].disabled = not can(id)
