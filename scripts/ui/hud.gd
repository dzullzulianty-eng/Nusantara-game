# HUD ala RTS klasik: bar sumber daya di atas, minimap-info-perintah di bawah
extends CanvasLayer
const F = preload("res://scripts/factions.gd")
var home := Button.new()
var panel := PanelContainer.new()
var label := Label.new()
var close := Button.new()
var bar := PanelContainer.new()
var stats := Label.new()
var bottom := PanelContainer.new()
var top_row := HBoxContainer.new()
var tools := HFlowContainer.new()
var cmd := HFlowContainer.new()
var res := {}
var hp := ProgressBar.new()
var train := Button.new()
var house := Button.new()
var roles := HBoxContainer.new()
var eco
var extra: Array = []
var items: Array = []
signal role(job: String)

func _style(bg := Color(0.20, 0.13, 0.07, 0.96), pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(0.72, 0.56, 0.24)
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(pad)
	return s

func _button(b: Button, text: String) -> void:
	b.text = text
	b.custom_minimum_size = Vector2(104, 60)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color(0.97, 0.88, 0.60))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.50, 0.42))
	b.add_theme_stylebox_override("normal", _style(Color(0.33, 0.22, 0.11)))
	b.add_theme_stylebox_override("hover", _style(Color(0.40, 0.27, 0.13)))
	b.add_theme_stylebox_override("pressed", _style(Color(0.14, 0.09, 0.05)))
	b.add_theme_stylebox_override("disabled", _style(Color(0.18, 0.15, 0.12)))

# ukuran tombol untuk panel perintah bawah
func dock(b: Button) -> void:
	b.custom_minimum_size = Vector2(108, 56)
	b.add_theme_font_size_override("font_size", 15)

func _text(l: Label, font: int) -> void:
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", Color(0.97, 0.90, 0.70))

func _ready() -> void:
	# bar atas
	bar.add_theme_stylebox_override("panel", _style(Color(0.16, 0.10, 0.05, 0.96), 6))
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_row.add_theme_constant_override("separation", 10)
	bar.add_child(top_row)
	for r in [["makanan", Color(0.86, 0.30, 0.22)], ["kayu", Color(0.55, 0.36, 0.16)], ["batu", Color(0.62, 0.62, 0.66)], ["emas", Color(1.0, 0.78, 0.15)], ["warga", Color(0.35, 0.62, 0.90)]]:
		var icon := ColorRect.new()
		icon.color = r[1]
		icon.custom_minimum_size = Vector2(18, 18)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_row.add_child(icon)
		var v := Label.new()
		_text(v, 22)
		v.custom_minimum_size.x = 56
		top_row.add_child(v)
		res[r[0]] = v
	_text(stats, 20)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.clip_text = true
	top_row.add_child(stats)
	_button(home, "Desa")
	home.custom_minimum_size = Vector2(90, 40)
	top_row.add_child(home)

	# panel bawah: [minimap] [info pilihan] [perintah]
	bottom.add_theme_stylebox_override("panel", _style(Color(0.16, 0.10, 0.05, 0.97), 6))
	add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -208
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	bottom.add_child(row)
	var map_slot := Control.new()
	map_slot.custom_minimum_size = Vector2(200, 196)
	row.add_child(map_slot)
	var info_slot := PanelContainer.new()
	info_slot.add_theme_stylebox_override("panel", _style(Color(0.24, 0.17, 0.10), 4))
	info_slot.custom_minimum_size.x = 330
	row.add_child(info_slot)
	panel.add_theme_stylebox_override("panel", _style(Color(0.24, 0.17, 0.10), 6))
	panel.visible = false
	info_slot.add_child(panel)
	var info := VBoxContainer.new()
	panel.add_child(info)
	_text(label, 20)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 300
	info.add_child(label)
	hp.custom_minimum_size = Vector2(300, 18)
	hp.show_percentage = false
	hp.add_theme_stylebox_override("background", _style(Color(0.35, 0.08, 0.06), 0))
	hp.add_theme_stylebox_override("fill", _style(Color(0.25, 0.65, 0.22), 0))
	info.add_child(hp)
	_button(close, "Tutup")
	dock(close)
	close.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(close)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	right.add_child(tools)
	right.add_child(cmd)
	for b in [train, house]:
		_button(b, "")
		dock(b)
		tools.add_child(b)
	train.text = "Latih Warga\n50 Makanan"
	house.text = "Bangun Rumah\n50 Kayu"
	for r in [["makanan","Tani"], ["kayu","Kayu"], ["batu","Batu"], ["emas","Emas"], ["bangun","Bangun"], ["angkut","Angkut"]]:
		var b := Button.new()
		_button(b, r[1])
		dock(b)
		b.pressed.connect(func(): role.emit(r[0]))
		roles.add_child(b)
	roles.visible = false
	cmd.add_child(roles)

func _process(_d: float) -> void:
	for k in ["makanan", "kayu", "batu", "emas"]:
		res[k].text = str(eco.stock[k])
	res.warga.text = "%d/%d" % [eco.units.size(), eco.capacity]
	stats.text = F.AGES[F.age[0]] + (" · " + F.info(0).nama if F.ids[0] else "")
	train.disabled = not eco.can_train()
	house.disabled = not eco.can_build()
	hp.visible = false
	if items.size() == 1 and items[0].has("unit"):
		var u = items[0].unit
		label.text = "%s: %s (bawa %d)" % [items[0].name, u.state, u.carry]
	elif items.size() == 1 and items[0].has("mil") and is_instance_valid(items[0].mil) and items[0].mil.type != "bangunan":
		var m = items[0].mil
		var T: Array = preload("res://scripts/military/soldier.gd").T[m.type]
		label.text = "%s · HP %d/%d\nSerang %d · Armor %d · Jarak %.1f" % [items[0].name, m.hp, m.max_hp, T[2] * m.atk * F.unit(m.team, m.type)[1], T[5] + m.plate + F.armor(m.team, m.a.form), T[3]]
		hp.visible = true
		hp.max_value = m.max_hp
		hp.value = m.hp
	elif items.size() == 1:
		label.text = items[0].name

func show_selection(selection: Array) -> void:
	items = selection
	roles.visible = items.any(func(i): return i.has("unit"))
	panel.visible = not items.is_empty()
	if panel.visible:
		label.text = items[0].name if items.size() == 1 else "%d objek dipilih" % items.size()

func blocks(pos: Vector2) -> bool:
	for c in [home, panel, bar, bottom, train, house] + extra:
		if c.visible and c.get_global_rect().has_point(pos):
			return true
	return false
