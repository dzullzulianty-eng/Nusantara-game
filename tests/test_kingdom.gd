extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
	if not v: fails += 1
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var k
	for c in main.get_children():
		if c.has_method("confirm"): k = c
	var eco = k.eco
	for u in eco.units: u.set_process(false)
	for r in eco.stock: eco.stock[r] = 99999
	var built := 0
	var keys: Array = k.DATA.keys()
	keys.erase("benteng")
	keys.push_front("benteng")
	for id in keys:
		var placed := false
		for radius in range(4, 70, 2):
			for a in 32:
				var p: Vector2 = k.map.VILLAGE + Vector2.from_angle(a * TAU / 32) * radius
				if not placed and k.check(id, p, false) == "":
					k.begin(id, p)
					placed = k.confirm()
					k.cancel()
		ok("tempatkan " + id, placed)
		if placed:
			built += 1
			var d: Dictionary = k.sites.back()
			var u = eco.units[0]
			u.order("bangun")
			for i in 4000:
				u.step(0.1)
				if not d.site: break
			ok("dibangun penduduk " + id, not d.site)
	var overlap := false
	for i in k.rects.size():
		for j in range(i + 1, k.rects.size()):
			if k.rects[i].intersects(k.rects[j]): overlap = true
	ok("tanpa tabrakan", not overlap)
	eco.stock.kayu = 0
	ok("sumber daya kurang ditolak", not k.affordable("rumah"))
	quit(fails)
