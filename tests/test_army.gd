extends SceneTree
var fails := 0
func ok(n: String, v: bool) -> void:
	if not v: fails += 1
	print(n, ": ", "OK" if v else "GAGAL")
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var a
	for c in main.get_children():
		if c.has_method("drill"): a = c
	a.set_process(false)
	var v: Vector2 = a.map.VILLAGE
	var groups := [[], []]
	for i in 60:
		var team := i % 2
		var u = a.spawn(["tombak","pedang","panah","kuda","penjaga","khusus"][i / 2 % 6], team, v + Vector2(-8 + team * 16 + i % 3, -6 + i / 10 * 2.5))
		groups[team].append(u)
	a.move(groups[0], v + Vector2(6, 2), "amove")
	a.move(groups[1], v + Vector2(-6, 2), "amove")
	var clipped := 0
	var arrows := 0
	var us := Time.get_ticks_usec()
	for i in 2400:
		a.tick(0.05)
		arrows = maxi(arrows, a.arrows.size())
		for u in a.list:
			if a.eco.nav.solid(u.p2()): clipped += 1
	print("rata-rata tick ms: ", (Time.get_ticks_usec() - us) / 2400000.0, " sisa: ", a.list.size())
	ok("ada korban", a.list.size() < 35)
	ok("panah terbang", arrows > 0)
	ok("tidak menembus rintangan", clipped == 0)
	for u in a.list.duplicate(): a.die(u)
	var x = a.spawn("pedang", 0, v + Vector2(0, 6))
	var y = a.spawn("pedang", 0, v + Vector2(-6, 6))
	y.command("follow", Vector2.ZERO, x)
	x.command("move", v + Vector2(8, 6))
	for i in 200: a.tick(0.05)
	ok("ikuti", y.p2().distance_to(x.p2()) < 4.0)
	x.command("hold", x.p2())
	var post: Vector2 = x.p2()
	a.spawn("panah", 1, post + Vector2(11, 0))
	for i in 20: a.tick(0.05)
	ok("bertahan tidak mengejar jauh", x.p2().distance_to(post) < 2.0)
	x.command("move", post + Vector2(0, 5))
	x.command("idle")
	ok("batal", x.order == "idle" and x.path.is_empty())
	var boat = a.spawn("angkut", 0, a.map.LAKE)
	ok("kapal di air", boat != null and not a.sea.solid(boat.p2()))
	a.board(x, boat)
	ok("naik kapal", boat.cargo.size() == 1)
	boat.position = Vector3(a.map.LAKE.x + 7.0, 1.0, a.map.LAKE.y)
	a.unload(boat)
	ok("turun kapal", boat.cargo.is_empty())
	quit(fails)
