extends CanvasLayer
signal done
const T = preload("res://scripts/ui/ui_theme.gd")
const F = preload("res://scripts/factions.gd")
var box := VBoxContainer.new()
var mine := ""
var cross := false

func _ready() -> void:
	var root := T.backdrop(self, 0.55)
	var mid := CenterContainer.new()
	root.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 16)
	mid.add_child(box)
	refresh()

func add(p: Node, text: String, f: Callable, size := Vector2(590, 180)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(f)
	p.add_child(b)
	return b

func refresh() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	T.text(box, "Pilih Kerajaan Musuh" if mine else "Pilih Kerajaanmu", 36, T.GOLD)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	box.add_child(grid)
	var list: Array = F.DATA.keys()
	if mine:
		list = list.filter(func(k): return k != mine) if cross else F.DATA[mine].sezaman
	for id in list:
		var d: Dictionary = F.DATA[id]
		var card := add(grid, "%s\n%s\n%s" % [d.nama, d.periode, d.info.replace(" | ", "\n")], pick.bind(id))
		card.icon = load("res://art/lambang_%s.png" % id)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_constant_override("icon_max_width", 116)
		card.add_theme_constant_override("h_separation", 18)
		card.add_theme_stylebox_override("normal", T.box(Color(d.warna).darkened(0.35)))
	if mine:
		add(box, "Kembali", func():
			mine = ""
			refresh(), Vector2(0, 64))
	else:
		add(box, "Mode: Lintas Zaman (fiksi)" if cross else "Mode: Sezaman (lawan yang periodenya bertemu)", func():
			cross = not cross
			refresh(), Vector2(0, 64))

func pick(id: String) -> void:
	if mine:
		F.ids = [mine, id]
		done.emit()
	else:
		mine = id
		refresh()
