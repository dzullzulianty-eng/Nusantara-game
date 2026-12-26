extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	var eco = main.get_meta("g").eco
	var path: PackedVector2Array = eco.nav.path(eco.store, eco.nav.spot(Vector3(-12, 0, 11)))
	ok("jalur lewat jembatan", Array(path).any(func(p): return eco.terrain.decks[0][0].has_point(p)) and path[path.size() - 1].x < -8.0)
	var tree: Dictionary = eco.nodes.filter(func(n): return n.get("res", "") == "kayu" and n.has("mm"))[0]
	var full: Transform3D = tree.mm.get_instance_transform(tree.i)
	eco.deplete(tree)
	await frames(10)
	ok("pohon hilang", not tree in eco.nodes)
	eco._regrow(tree, full)
	ok("pohon tumbuh lagi", tree in eco.nodes)
	for c in main.get_children():
		if "sun" in c: c.clock = 522.0
	var ai = main.get_meta("start").call("normal")
	await frames(120)
	ok("malam dengan musuh berjalan", ai != null)
	ok("layar akhir terkompilasi", load("res://scripts/ui/game_ui.gd").can_instantiate())
	quit(fails)
