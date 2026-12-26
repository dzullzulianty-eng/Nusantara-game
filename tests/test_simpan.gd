extends SceneTree
const G = preload("res://scripts/session.gd")
const Save = preload("res://scripts/save.gd")
var fails := 0
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1
func game() -> Array:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 3: await process_frame
	var ui = load("res://scripts/ui/game_ui.gd").new()
	ui.main = main
	main.add_child(ui)
	return [main, ui]
func _initialize() -> void:
	G.mode = "bebas"
	G.level = "normal"
	var a: Array = await game()
	var ui = a[1]
	var g = ui.g
	var k = g.kingdom
	for r in g.eco.stock: g.eco.stock[r] = 5000
	var placed := false
	for x in range(8, 46, 2):
		for z in range(-10, 30, 2):
			if not placed and k.check("barak", Vector2(x, z), false) == "":
				k.begin("barak", Vector2(x, z))
				placed = k.confirm()
	ok("barak ditempatkan", placed)
	var barak = k.sites.back()
	barak.progress = 39
	k.build_step(barak)
	g.eco.build_house()
	g.eco.deplete(g.eco.nodes.filter(func(n): return n.get("res", "") == "kayu" and n.has("mm"))[0])
	g.army.spawn("tombak", 0, Vector2(26, 22))
	ui.ai._add_building("rumah", ui.ai.base + Vector2(9, 9), false)
	var before := [g.eco.stock.duplicate(), k.sites.size(), g.eco.nodes.size(), g.army.list.size(), ui.ai.sites.size(), g.eco.capacity]
	ok("simpan", Save.write(ui))
	a[0].free()
	await process_frame
	G.resume = true
	var b: Array = await game()
	var h = b[1].g
	ok("sumber daya", h.eco.stock == before[0])
	ok("bangunan", h.kingdom.sites.size() == before[1] and not h.kingdom.sites.back().site)
	ok("pohon dan sumber", h.eco.nodes.size() == before[2])
	ok("pasukan", h.army.list.size() == before[3])
	ok("musuh", b[1].ai.sites.size() == before[4])
	ok("batas penduduk", h.eco.capacity == before[5])
	DirAccess.remove_absolute(Save.FILE)
	quit(fails)
