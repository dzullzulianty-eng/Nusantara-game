extends SceneTree
func ok(n: String, v: bool) -> void:
	print(n, ": ", "OK" if v else "GAGAL")
func sim(ai, seconds: float) -> void:
	for i in int(seconds * 5):
		ai.step(0.2)
		for u in ai.units: u.step(0.2)
		ai.army.tick(0.2)
func _initialize() -> void:
	for level in ["mudah", "normal", "sulit"]:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		await process_frame
		var ai = main.get_meta("start").call(level)
		ai.set_process(false)
		ai.army.set_process(false)
		for u in ai.units: u.set_process(false)
		ok(level + " awal tidak tahu posisi pemain", ai.known.is_empty())
		var k = ai.kingdom
		ai.eco.stock.kayu = 50
		for i in 60:
			k.begin("rumah", k.map.VILLAGE + Vector2.from_angle(i) * (6 + i % 12))
			var placed: bool = k.confirm()
			k.cancel()
			if placed: break
		var mine: Array = ai.army.list.filter(func(u): return u.team == 0)
		for i in 90:
			sim(ai, 10)
			for u in ai.units: u.set_process(false)
		print(level, " 15mnt: penduduk ", ai.units.size(), " prajurit ", ai.soldiers().size(), " bangunan ", ai.sites.map(func(d): return d.id), " tek ", ai.tech, " status ", ai.state, " tahu ", ai.known.size(), " stok ", ai.stock)
		print(level, " rumah pemain diserang: ", mine.any(func(u): return not is_instance_valid(u) or u.hp < u.max_hp), " (ada sasaran: ", mine.size(), ")")
		var intruder = ai.army.spawn("pedang", 0, ai.base + Vector2(0, 8))
		ai.vision()
		ai.decide()
		ok(level + " bertahan saat diserang", intruder == null or ai.state == "bertahan" or ai.soldiers().is_empty())
		if intruder: ai.army.die(intruder)
		var d: Dictionary = ai.barn
		d.s.hp -= 100
		ai.stock.kayu += 200
		sim(ai, 90)
		ok(level + " perbaikan sesuai tingkat", (d.s.hp == d.s.max_hp) == ai.cfg.repair)
		var t := Time.get_ticks_usec()
		for i in 600: ai.step(1.0 / 30)
		print(level, " AI ms/frame ", (Time.get_ticks_usec() - t) / 600000.0)
		main.free()
	quit()
