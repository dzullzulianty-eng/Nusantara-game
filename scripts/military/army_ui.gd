extends CanvasLayer
const Arch = preload("res://scripts/economy/arch.gd")
const F = preload("res://scripts/factions.gd")
var hud
var army
var cmds := HBoxContainer.new()
var recruits := HBoxContainer.new()
var prod := HBoxContainer.new()
var flag := Node3D.new()
var side := VBoxContainer.new()
var info := Label.new()
var form: Button
var multi: Button
var unload: Button

func _button(p: Node, text: String, f: Callable) -> Button:
	var b := Button.new()
	hud._button(b, text)
	hud.dock(b)
	b.pressed.connect(f)
	p.add_child(b)
	return b

func mine() -> Array:
	return army.selection.selected.filter(func(i): return i.has("mil") and i.mil.team == 0).map(func(i): return i.mil)

func _ready() -> void:
	hud.cmd.add_child(cmds)
	hud.cmd.add_child(recruits)
	hud.cmd.add_child(prod)
	_button(prod, "Titik Kumpul", func(): army.mode = "kumpul")
	_button(prod, "Batal Antrean", func():
		if army.selection.selected.size() == 1:
			army.cancel_last(army.selection.selected[0]))
	prod.visible = false
	Arch.box(flag, Vector3(0.12, 2.4, 0.12), Vector3(0, 1.2, 0), Color(0.45, 0.3, 0.15))
	Arch.box(flag, Vector3(0.9, 0.5, 0.06), Vector3(0.45, 2.1, 0), Color(0.95, 0.8, 0.2))
	add_child(flag)
	for c in [side, info]:
		add_child(c)
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.offset_top = 64
	side.offset_left = -200
	side.offset_right = -32
	_button(side, "Semua Pasukan", func(): army.selection.select(army.own().map(func(u): return u.item)))
	multi = _button(side, "Pilih Banyak", func(): army.multi = not army.multi)
	_button(side, "Latihan Perang", func(): army.drill(Vector2(army.camera.goal.x, army.camera.goal.z)))
	info.position = Vector2(224, 476)
	info.add_theme_constant_override("outline_size", 6)
	info.add_theme_font_size_override("font_size", 22)
	_button(cmds, "Serang", func(): army.mode = "serang")
	_button(cmds, "Bertahan", func():
		for u in mine(): u.command("hold", u.p2()))
	form = _button(cmds, "", func():
		army.form = (army.form + 1) % 3
		var m := mine()
		if m:
			army.move(m, m[0].p2(), "move"))
	_button(cmds, "Ikuti", func(): army.mode = "ikuti")
	_button(cmds, "Batal", func():
		army.mode = ""
		for u in mine(): u.command("idle"))
	unload = _button(cmds, "Turunkan", func():
		for u in mine(): army.unload(u))
	for k in army.Soldier.T:
		var e: Array = army.Soldier.T[k]
		var cost := " ".join(e[8].keys().map(func(r): return "%d %s" % [e[8][r], r]))
		_button(recruits, "%s\n%s" % [F.title(0, k, e[0]), cost], func():
			army.note = ""
			if army.selection.selected:
				army.recruit(k, army.selection.selected[0])).set_meta("at", e[9])
	hud.extra = hud.extra + [side, cmds, recruits]

func _process(_d: float) -> void:
	var m := mine()
	cmds.visible = not m.is_empty()
	unload.visible = m.any(func(u): return not u.cargo.is_empty())
	form.text = "Formasi: " + army.FORMS[army.form]
	multi.text = "Pilih Banyak ✓" if army.multi else "Pilih Banyak"
	var s: Array = army.selection.selected
	var id: String = s[0].get("id", "") if s.size() == 1 and not s[0].get("site", true) else ""
	var any := false
	for b in recruits.get_children():
		b.visible = id in b.get_meta("at")
		any = any or b.visible
	recruits.visible = any
	prod.visible = any
	flag.visible = false
	if any:
		var d: Dictionary = s[0]
		var queue: Array = d.get("queue", [])
		prod.get_child(1).disabled = queue.is_empty()
		if d.has("rally"):
			flag.visible = true
			flag.position = Vector3(d.rally.x, army.ground(d.rally, false), d.rally.y)
		var line := "kosong"
		if not queue.is_empty():
			line = ", ".join(queue.map(func(k): return army.Soldier.T[k][0]))
			hud.hp.visible = true
			hud.hp.max_value = army.TIME[queue[0]]
			hud.hp.value = d.get("train", 0.0)
		hud.label.text = "%s\nAntrean %d/%d: %s" % [army.eco.kingdom.DATA[d.id][0], queue.size(), army.LIMIT, line]
	info.text = {"serang": "Ketuk tujuan serangan", "ikuti": "Ketuk kawan yang diikuti", "kumpul": "Ketuk tanah untuk titik kumpul"}.get(army.mode, army.note)
	if m.size() == 1:
		info.text += "  HP %d/%d" % [m[0].hp, m[0].max_hp]
