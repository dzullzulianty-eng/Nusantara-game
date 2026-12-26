extends Node3D
const F = preload("res://scripts/factions.gd")
const MapData = preload("res://scripts/world/map_data.gd")

func _ready() -> void:
	F.ids = ["", ""]
	if "-s" in OS.get_cmdline_args():
		_start()
		return
	add_child(preload("res://scripts/ui/audio.gd").new())
	var menu = preload("res://scripts/ui/main_menu.gd").new()
	add_child(menu)
	await menu.done
	var loading = preload("res://scripts/ui/loading.gd").new()
	add_child(loading)
	await loading.step(5, "Menyiapkan langit…")
	menu.queue_free()
	await _start(loading)
	var ui = preload("res://scripts/ui/game_ui.gd").new()
	ui.main = self
	add_child(ui)
	loading.finish()

# loading kosong (saat uji) berarti semua berjalan tanpa jeda
func _start(loading = null) -> void:
	F.tech = [{}, {}]
	F.age = [0, 0]
	var map = MapData.new()
	add_child(preload("res://scripts/world/sky_light.gd").new())
	if loading:
		await loading.step(15, "Membentuk daratan dan gunung…")
	var terrain = preload("res://scripts/world/terrain.gd").new()
	terrain.build(map)
	add_child(terrain)
	var water = preload("res://scripts/world/water.gd").new()
	water.build(map, terrain)
	add_child(water)
	if loading:
		await loading.step(40, "Menanam hutan…")
	var plants = preload("res://scripts/world/vegetation.gd").new()
	plants.build(map, terrain)
	add_child(plants)
	var camera = preload("res://scripts/camera_rig.gd").new()
	add_child(camera)
	if loading:
		await loading.step(60, "Mendirikan desa…")
	var eco = preload("res://scripts/economy/economy.gd").new()
	add_child(eco)
	eco.setup(map, terrain, plants.selectables)
	var hud = preload("res://scripts/ui/hud.gd").new()
	hud.eco = eco
	add_child(hud)
	var selection = preload("res://scripts/selection_manager.gd").new()
	selection.camera = camera
	selection.terrain = terrain
	selection.map = map
	selection.selectables = plants.selectables
	add_child(selection)
	var kingdom = preload("res://scripts/economy/kingdom.gd").new()
	kingdom.eco = eco
	kingdom.map = map
	eco.kingdom = kingdom
	add_child(kingdom)
	var menu = preload("res://scripts/ui/build_menu.gd").new()
	menu.hud = hud
	menu.kingdom = kingdom
	menu.camera = camera
	add_child(menu)
	if loading:
		await loading.step(82, "Menyiapkan pasukan…")
	var army = preload("res://scripts/military/army.gd").new()
	army.eco = eco
	army.map = map
	army.camera = camera
	army.selection = selection
	add_child(army)
	army.setup()
	var army_ui = preload("res://scripts/military/army_ui.gd").new()
	army_ui.hud = hud
	army_ui.army = army
	add_child(army_ui)
	kingdom.army = army
	var life = preload("res://scripts/world/ambient.gd").new()
	life.eco = eco
	life.camera = camera
	add_child(life)
	var warga = preload("res://scripts/world/warga.gd").new()
	warga.eco = eco
	add_child(warga)
	var desa = preload("res://scripts/world/desa.gd").new()
	desa.eco = eco
	add_child(desa)
	var tech = preload("res://scripts/ui/tech_ui.gd").new()
	tech.hud = hud
	tech.kingdom = kingdom
	add_child(tech)
	var layer := CanvasLayer.new()
	var pick := HBoxContainer.new()
	pick.position = Vector2(400, 300)
	add_child(layer)
	layer.add_child(pick)
	hud.extra = hud.extra + [pick]
	var start := func(level: String):
		pick.hide()
		if level == "": return null
		var ai = preload("res://scripts/ai/ai.gd").new()
		add_child(ai)
		ai.setup(eco, kingdom, army, map, level)
		return ai
	set_meta("start", start)
	for o in [["mudah", "Musuh Mudah"], ["normal", "Musuh Normal"], ["sulit", "Musuh Sulit"], ["", "Tanpa Musuh"]]:
		var b := Button.new()
		hud._button(b, o[1])
		b.pressed.connect(start.bind(o[0]))
		pick.add_child(b)
	selection.command = func(sel, hit, ground) -> bool:
		if kingdom.ghost:
			kingdom.move(Vector2(ground.x, ground.z))
			return true
		return army.command(sel, hit, ground) or eco.command(sel, hit, ground)
	hud.train.pressed.connect(eco.train)
	hud.house.pressed.connect(eco.build_house)
	hud.role.connect(func(job):
		for it in selection.selected:
			if it.has("unit"):
				it.unit.order(job))
	var controls = preload("res://scripts/input_controller.gd").new()
	controls.camera = camera
	controls.hud = hud
	add_child(controls)
	controls.tapped.connect(selection.tap)
	selection.selection_changed.connect(hud.show_selection)
	hud.close.pressed.connect(selection.select.bind([]))
	hud.home.pressed.connect(func(): camera.focus_on(Vector3(map.VILLAGE.x, 1, map.VILLAGE.y)))
	var era = preload("res://scripts/ui/era.gd").new()
	era.hud = hud
	era.eco = eco
	era.kingdom = kingdom
	era.army = army
	era.camera = camera
	era.selection = selection
	add_child(era)
	set_meta("g", {"eco":eco,"army":army,"camera":camera,"map":map,"terrain":terrain,"hud":hud,"kingdom":kingdom,"selection":selection})
