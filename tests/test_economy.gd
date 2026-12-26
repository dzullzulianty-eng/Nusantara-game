extends "res://tests/test_controls.gd"
var eco
var clipped := 0
func sim(seconds: float) -> void:
	for i in int(seconds * 10):
		for u in eco.units:
			u.step(0.1)
			if eco.nav.solid(Vector2(u.position.x, u.position.z)): clipped += 1

func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await wait(5)
	var sel; var cam
	for c in main.get_children():
		if c.has_method("train"): eco = c
		if c.has_method("select_in_rect"): sel = c
		if c is Camera3D: cam = c
	for u in eco.units: u.set_process(false)
	check("awal tanpa angka palsu", eco.stock.values() == [0,0,0,0] and eco.units.size() == 3 and eco.capacity == 5)
	var wood: Array = eco.nodes.filter(func(n): return n.get("res", "") == "kayu")
	var before := wood.size() * 40
	var u: Array = eco.units
	u[0].order("makanan"); u[1].order("kayu"); u[2].order("batu")
	sim(240)
	check("panen makanan, kayu, batu", eco.stock.makanan > 0 and eco.stock.kayu > 0 and eco.stock.batu > 0)
	var left := 0
	for n in wood: left += n.amount
	check("kayu seimbang dengan pohon", before - left == eco.stock.kayu + u[1].carry)
	u[2].order("emas"); sim(120)
	check("tambang emas", eco.stock.emas > 0)
	sim(120)
	var had: int = eco.stock.makanan
	eco.train()
	check("latih penduduk", eco.units.size() == 4 and eco.stock.makanan == had - 50)
	eco.units[3].set_process(false)
	had = eco.stock.kayu
	eco.build_house()
	check("kayu dipakai", eco.stock.kayu == had - 50)
	eco.units[3].order("bangun"); sim(90)
	check("rumah selesai, kapasitas 10", eco.capacity == 10)
	eco.units[3].order("angkut")
	had = eco.stock.makanan
	var piled := false
	for i in 120:
		sim(1)
		for n in eco.nodes:
			if n.get("pile", 0) > 0: piled = true
	check("pengangkut mengantar", piled and eco.stock.makanan > had)
	check("tidak menembus rintangan", clipped == 0)
	var w: Node3D = eco.units[0]
	w.order("")
	cam.focus_on(w.position); await wait()
	tap(cam.unproject_position(w.position + Vector3.UP * 0.8)); await wait(3)
	check("penduduk dipilih lewat sentuhan", sel.selected.size() == 1 and sel.selected[0].has("unit"))
	tap(cam.unproject_position(w.position + Vector3(3, 0, 0))); await wait(3)
	check("perintah jalan lewat sentuhan", not w.path.is_empty())
	if DisplayServer.get_name() != "headless":
		u[1].order("kayu"); u[2].order("batu"); sim(12)
		sel.select([w.item]); cam.focus_on(eco.store); cam.goal_size = 30.0
		await wait(30)
		root.get_texture().get_image().save_png("/tmp/eco.png")
	print("GAGAL: ", fails)
	quit(fails)
