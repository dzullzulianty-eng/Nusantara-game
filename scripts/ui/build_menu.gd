extends CanvasLayer
const F = preload("res://scripts/factions.gd")
var fort: Button
var hud
var kingdom
var camera
var open := Button.new()
var list := PanelContainer.new()
var grid := GridContainer.new()
var placing := HBoxContainer.new()
var info := Label.new()
var sell := Button.new()

func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	hud._button(b, text)
	if parent == hud.tools:
		hud.dock(b)
	else:
		b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _ready() -> void:
	open = _button(hud.tools, "Bangunan", func():
		kingdom.cancel()
		list.visible = not list.visible)
	sell = _button(hud.tools, "Jual\n20 Makanan", kingdom.sell)
	list.add_theme_stylebox_override("panel", hud._style())
	list.position = Vector2(170, 64)
	list.visible = false
	grid.columns = 3
	list.add_child(grid)
	add_child(list)
	for id in kingdom.DATA:
		var e: Array = kingdom.DATA[id]
		var cost := ", ".join(e[3].keys().map(func(k): return "%d %s" % [e[3][k], k]))
		var btn := _button(grid, "%s\n%s" % [e[0], cost], func():
			list.hide()
			kingdom.begin(id, Vector2(camera.goal.x, camera.goal.z)))
		btn.custom_minimum_size = Vector2(250, 72)
		if id == "benteng":
			fort = btn
			fort.text += "\n(perlu Zaman Kerajaan)"
	add_child(placing)
	placing.position = Vector2(16, 112)
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_constant_override("outline_size", 6)
	_button(placing, "Putar", kingdom.rotate_ghost)
	_button(placing, "Bangun", kingdom.confirm)
	_button(placing, "Batal", kingdom.cancel)
	placing.add_child(info)
	hud.extra = [open, sell, list, placing]

func _process(_d: float) -> void:
	fort.disabled = F.age[0] < 1
	placing.visible = kingdom.ghost != null
	sell.visible = kingdom.sites.any(func(s): return s.id == "pasar" and not s.site)
	sell.disabled = kingdom.eco.stock.makanan < 20
	if placing.visible:
		info.text = kingdom.reason if kingdom.reason else "Lokasi valid · ketuk tanah untuk memindah"
