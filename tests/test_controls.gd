extends SceneTree
var fails := 0
func check(n: String, ok: bool) -> void:
	print(("LULUS " if ok else "GAGAL ") + n)
	if not ok: fails += 1
func send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; send(e)
func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; send(e)
func tap(p: Vector2) -> void:
	touch(0, p, true); touch(0, p, false)
func wait(n := 40) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await wait(5)
	var cam; var hud; var sel
	for c in main.get_children():
		if c is Camera3D: cam = c
		if c is CanvasLayer: hud = c
		if c.has_method("select_in_rect"): sel = c
	var basis0 = cam.transform.basis
	var g = cam.goal
	touch(0, Vector2(400,300), true); drag(0, Vector2(600,360)); touch(0, Vector2(600,360), false)
	check("geser satu jari", g != cam.goal and sel.selected.is_empty())
	touch(0, Vector2(500,360), true); touch(1, Vector2(780,360), true); drag(1, Vector2(1100,360))
	check("cubit memperbesar", cam.goal_size < 46.0)
	for i in 8:
		drag(1, Vector2(520,360)); drag(1, Vector2(1200,360))
	drag(1, Vector2(520,360)); drag(1, Vector2(1200,360))
	check("batas zoom minimum", cam.goal_size >= 18.0)
	cam.zoom_at(99.0, Vector2(640,360))
	check("batas zoom maksimum", is_equal_approx(cam.goal_size, 85.0))
	touch(0, Vector2.ZERO, false); touch(1, Vector2.ZERO, false)
	for i in 30: cam.pan(Vector2(900, 700))
	check("batas peta", absf(cam.goal.x) <= cam.limit() + 0.01 and absf(cam.goal.z) <= cam.limit() + 0.01)
	cam.goal_size = 30.0; cam.focus_on(Vector3(26,1,8))
	await wait()
	check("bentuk tetap (hanya ukuran berubah)", cam.transform.basis.is_equal_approx(basis0))
	var spot: Vector2 = cam.unproject_position(Vector3(30, 1.7, 8))
	tap(spot)
	check("ketuk tanah pindah fokus", cam.goal.distance_to(Vector3(30,1,8)) < 2.0 and sel.selected.is_empty())
	var tree: Dictionary = sel.selectables.filter(func(i): return i.name == "Pohon Rimba")[0]
	cam.focus_on(tree.pos)
	await wait()
	tap(cam.unproject_position(tree.pos + Vector3.UP * tree.height * 0.8))
	await wait(3)
	check("ketuk objek memilih", sel.selected.size() == 1 and hud.panel.visible)
	var p: Vector2 = hud.close.get_global_rect().get_center()
	g = cam.goal
	tap(p)
	await wait(3)
	check("tombol Tutup", sel.selected.is_empty() and not hud.panel.visible and cam.goal == g)
	tap(hud.home.get_global_rect().get_center())
	await wait(3)
	check("tombol Desa", cam.goal.distance_to(Vector3(26,1,8)) < 0.1)
	await wait()
	sel.select_in_rect(Rect2(0, 0, 1280, 720))
	check("pilih banyak (API)", sel.selected.size() > 1)
	if DisplayServer.get_name() != "headless":
		sel.select([tree]); cam.focus_on(tree.pos); cam.goal_size = 40.0
		await wait(30)
		root.get_texture().get_image().save_png("/tmp/ui.png")
	print("GAGAL: ", fails)
	quit(fails)
