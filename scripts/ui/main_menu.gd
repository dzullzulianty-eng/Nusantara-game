extends CanvasLayer
signal done
const T = preload("res://scripts/ui/ui_theme.gd")
const F = preload("res://scripts/factions.gd")
const S = preload("res://scripts/settings.gd")
const G = preload("res://scripts/session.gd")
const Save = preload("res://scripts/save.gd")
var box := VBoxContainer.new()

func _ready() -> void:
	var root := T.backdrop(self, 0.12)
	var side := CenterContainer.new()
	root.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.offset_left = 48
	side.offset_right = 568
	var panel := PanelContainer.new()
	side.add_child(panel)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := VBoxContainer.new()
	root.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	title.offset_left = -540
	title.offset_right = -40
	title.offset_top = 36
	T.text(title, "NUSANTARA", 76, T.GOLD)
	T.text(title, "Zaman Kerajaan", 34)
	home()

func clear(title: String) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	T.text(box, title, 30, T.GOLD)
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.25)

func btn(text: String, f: Callable, on := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(460, 76 if "\n" in text else 62)
	b.add_theme_font_size_override("font_size", 20 if "\n" in text else 26)
	b.pressed.connect(f)
	box.add_child(b)
	return b

func home() -> void:
	clear("Menu Utama")
	var saved: Dictionary = Save.read()
	if not saved.is_empty():
		btn("Lanjutkan Permainan", func():
			var x: Array = saved.session
			G.level = x[1]
			G.mission = x[2]
			G.faction = x[3]
			G.enemy = x[4]
			G.resume = true
			go(x[0], x[1]))
	btn("Mulai Permainan", start)
	btn("Kampanye", campaign)
	btn("Pertempuran Bebas", battle)
	var k := btn("Kerajaan: %s" % F.DATA[G.faction].nama, choose)
	k.icon = load("res://art/lambang_%s.png" % G.faction)
	k.add_theme_constant_override("icon_max_width", 48)
	btn("Pengaturan", func():
		clear("Pengaturan")
		S.rows(box, get_tree())
		btn("Kembali", home))
	btn("Keluar", func(): get_tree().quit())

func start() -> void:
	clear("Pilih mode")
	btn("Tutorial (pemain baru)", go.bind("tutorial"))
	btn("Kampanye Sejarah", campaign)
	btn("Pertempuran Bebas", battle)
	btn("Mode Bertahan", go.bind("bertahan"))
	btn("Pembangunan Kerajaan", go.bind("bangun"))
	btn("Kembali", home)

func campaign() -> void:
	clear("Kampanye (skenario rekaan)")
	for i in G.MISSIONS.size():
		var m: Array = G.MISSIONS[i]
		var pick := func():
			G.mission = i
			go("kampanye", m[3])
		btn("%d. %s · %s\n%s" % [i + 1, m[0], F.DATA[m[1]].nama, m[5]], pick, i <= int(S.data.mission))
	btn("Kembali", home)

func battle() -> void:
	clear("Pertempuran Bebas")
	for l in ["mudah", "normal", "sulit"]:
		btn("Musuh " + l.capitalize(), go.bind("bebas", l))
	btn("Kembali", home)

func choose() -> void:
	var p = preload("res://scripts/ui/faction_select.gd").new()
	p.layer = 3
	add_child(p)
	await p.done
	G.faction = F.ids[0]
	G.enemy = F.ids[1]
	p.queue_free()
	home()

func go(mode: String, level := "") -> void:
	G.mode = mode
	G.level = level
	var m: Array = G.MISSIONS[G.mission]
	F.ids = [m[1], m[2]] if mode == "kampanye" else [G.faction, G.enemy]
	done.emit()
