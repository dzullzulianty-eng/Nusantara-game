extends CanvasLayer
var had_balai := false
const Save = preload("res://scripts/save.gd")
const S = preload("res://scripts/settings.gd")
const G = preload("res://scripts/session.gd")
const TUTOR := ["Ketuk seorang penduduk","Tekan tombol Kayu","Pilih penduduk lain, tekan Tani","Tugaskan ke Batu sampai punya 40","Bangunan > Barak > Bangun, tunggu jadi","Ketuk Barak, rekrut prajurit","Pilih prajurit, ketuk tanah"]
var main
var bar := HBoxContainer.new()
var g := {}
var ai
var text := Label.new()
var top := CanvasLayer.new()
var over := PanelContainer.new()
var box := VBoxContainer.new()
var step := 0
var time := 0.0
var wave := 0
var next := 90.0
var lives := 10
var raiders: Array = []
var ended := false

func _ready() -> void:
	layer = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	g = main.get_meta("g")
	ai = main.get_meta("start").call(G.level if G.mode in ["bebas", "kampanye"] else "")
	if G.mode in ["tutorial", "bertahan"] or (G.mode == "kampanye" and G.level == ""):
		for k in {"makanan":150,"kayu":200,"batu":0,"emas":60}:
			g.eco.stock[k] += {"makanan":150,"kayu":200,"batu":0,"emas":60}[k]
		if G.mode != "tutorial":
			g.eco.stock.batu += 80
	for n in main.get_children():
		if n.get_script() == preload("res://scripts/ui/audio.gd"):
			n.game = g
	var peta = preload("res://scripts/ui/minimap.gd").new()
	peta.g = g
	g.hud.add_child(peta)
	var fog = preload("res://scripts/world/fog.gd").new()
	fog.g = g
	g.fog = fog
	fog.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(fog)
	bar.position = Vector2(330, 64)
	add_child(bar)
	var pause := Button.new()
	g.hud._button(pause, "Jeda")
	pause.pressed.connect(show_pause)
	g.hud.top_row.add_child(pause)
	pause.custom_minimum_size = Vector2(90, 40)
	text.custom_minimum_size.x = 540
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 20)
	text.add_theme_constant_override("outline_size", 6)
	text.add_theme_color_override("font_outline_color", Color.BLACK)
	bar.add_child(text)
	g.hud.extra = g.hud.extra + [peta, pause]
	top.layer = 5
	add_child(top)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_theme_stylebox_override("panel", g.hud._style())
	over.add_child(box)
	mid.add_child(over)
	over.hide()
	S.apply(get_tree())
	if G.resume:
		G.resume = false
		var data: Dictionary = Save.read()
		if not data.is_empty():
			Save.restore(self, data)

func save_game() -> void:
	overlay("Permainan tersimpan" if Save.write(self) else "Gagal menyimpan", [["Kembali", show_pause]])

func overlay(title: String, items: Array) -> void:
	for c in box.get_children():
		c.queue_free()
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 30)
	box.add_child(l)
	for it in items:
		var b := Button.new()
		g.hud._button(b, it[0])
		b.pressed.connect(it[1])
		box.add_child(b)
	over.show()

func show_pause() -> void:
	if ended:
		return
	get_tree().paused = true
	overlay("Jeda", [["Lanjut", resume], ["Simpan", save_game], ["Pengaturan", options], ["Menu Utama", quit_menu]])

func options() -> void:
	overlay("Pengaturan", [["Kembali", show_pause]])
	S.rows(box, get_tree())

func resume() -> void:
	over.hide()
	get_tree().paused = false

func quit_menu() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func finish(win: bool) -> void:
	ended = true
	get_tree().paused = true
	overlay("Menang!" if win else "Kalah", [["Menu Utama", quit_menu]])

func _notification(what: int) -> void:
	# simpan otomatis saat aplikasi ditinggalkan di HP
	if what == NOTIFICATION_APPLICATION_PAUSED and not g.is_empty():
		Save.write(self)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		show_pause()

func built(id: String) -> bool:
	return g.kingdom.sites.any(func(s): return s.id == id and not s.site)

# 5/10 gelombang; musuh yang mencapai lumbung mengurangi nyawa
func defend(total: int) -> void:
	var home := Vector2(g.eco.store.x, g.eco.store.z)
	raiders = raiders.filter(func(u): return is_instance_valid(u) and u.hp > 0)
	if wave < total and time >= next:
		wave += 1
		next = time + 75.0
		for i in 2 + wave:
			var kind: String = ["tombak","pedang","panah","kuda"][i % mini(4, 1 + wave / 2)]
			var u = g.army.spawn(kind, 1, home + Vector2(42 + i / 4, (i % 4) * 1.5 - 3.0))
			if u:
				raiders.append(u)
	for u in raiders.duplicate():
		if u.p2().distance_to(home) < 4.0:
			raiders.erase(u)
			g.army.die(u)
			lives -= 1
		elif u.order == "idle" and u.target == null:
			u.command("amove", home)
	text.text = "Gelombang %d/%d · Lumbung %d/10 · berikutnya %d dtk" % [wave, total, lives, maf()]
	if lives <= 0:
		finish(false)
	elif wave >= total and raiders.is_empty():
		finish(true)

func maf() -> int:
	return maxi(0, int(next - time))

func tutorial() -> void:
	var u: Array = g.eco.units
	var ok := [
		g.selection.selected.any(func(i): return i.has("unit")),
		u.any(func(v): return v.job == "kayu"),
		u.any(func(v): return v.job == "makanan"),
		g.eco.stock.batu >= 40 or built("barak"),
		built("barak"),
		not g.army.own().is_empty(),
		g.army.own().any(func(s): return s.order == "move")]
	if ok[step]:
		step += 1
	if step >= TUTOR.size():
		finish(true)
	else:
		text.text = "Tutorial %d/%d: %s" % [step + 1, TUTOR.size(), TUTOR[step]]

func _process(d: float) -> void:
	if get_tree().paused or ended:
		return
	time += d
	var win := false
	match G.mode:
		"tutorial":
			tutorial()
		"bertahan":
			defend(10)
		"bangun":
			var goals := {"Balai": built("balai"), "Pasar": built("pasar"), "Candi": built("candi"), "Benteng": built("benteng"), "20 warga": g.eco.units.size() >= 20}
			text.text = "  ".join(goals.keys().map(func(k): return ("✓ " if goals[k] else "○ ") + k))
			win = goals.values().all(func(v): return v)
		"bebas":
			text.text = "Hancurkan lumbung utama lawan · jaga Balai Anda"
			win = ai != null and not ai.alive
		"kampanye":
			var m: Array = G.MISSIONS[G.mission]
			text.text = "%s · %s" % [m[0], m[5]]
			match m[4]:
				"bandar": win = built("pelabuhan") and built("pasar") and g.eco.stock.emas >= 60
				"candi": win = built("candi")
				"hancur": win = ai != null and not ai.alive
				"tahan": defend(5)
			if (win or (ended and lives > 0)) and int(S.data.mission) <= G.mission:
				S.data.mission = G.mission + 1
				S.save()
	if ai != null and not ended:
		if built("balai"):
			had_balai = true
		elif had_balai and not g.kingdom.sites.any(func(x): return x.id == "balai"):
			finish(false) # Balai Kerajaan hancur
	if win and not ended:
		finish(true)
