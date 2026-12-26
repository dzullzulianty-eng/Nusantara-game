extends RefCounted
const PATH := "user://nusantara.cfg"
const ROWS := {"quality":["Kualitas grafis",0,2,1],"scale":["Resolusi render",0.5,1.0,0.1],"shadow":["Kualitas bayangan",0,2,1],"music":["Volume musik",0.0,1.0,0.1],"sfx":["Volume efek suara",0.0,1.0,0.1],"sens":["Sensitivitas kamera",0.5,2.0,0.25]}
static var data := {"quality":1,"scale":1.0,"shadow":2,"music":0.7,"sfx":0.8,"sens":1.0,"mission":0}

static func load_file() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in data:
			data[k] = c.get_value("s", k, data[k])

static func save() -> void:
	var c := ConfigFile.new()
	for k in data:
		c.set_value("s", k, data[k])
	c.save(PATH)

static func apply(tree: SceneTree) -> void:
	var q := int(data.quality)
	tree.root.scaling_3d_scale = data.scale
	tree.root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	Engine.max_fps = 30 if q == 0 else 60
	for s in tree.get_nodes_in_group("sun"):
		s.shadow_enabled = int(data.shadow) > 0
	RenderingServer.directional_shadow_atlas_set_size(2048 if int(data.shadow) == 2 else 1024, true)
	for pair in [["Musik", data.music], ["Efek", data.sfx]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pair[1], 0.001)))
			AudioServer.set_bus_mute(i, pair[1] <= 0.001)

static func rows(box: Container, tree: SceneTree) -> void:
	for k in ROWS:
		var r: Array = ROWS[k]
		var row := HBoxContainer.new()
		var l := Label.new()
		l.custom_minimum_size.x = 380
		var show := func():
			var names := {"quality": ["Rendah","Sedang","Tinggi"], "shadow": ["Mati","Rendah","Tinggi"]}
			l.text = "%s: %s" % [r[0], names[k][int(data[k])] if names.has(k) else "%d%%" % roundi(data[k] * 100)]
		show.call()
		row.add_child(l)
		for dir in [-1, 1]:
			var b := Button.new()
			b.text = "−" if dir < 0 else "+"
			b.custom_minimum_size = Vector2(96, 58)
			b.pressed.connect(func():
				data[k] = clampf(snappedf(data[k] + dir * r[3], 0.05), r[1], r[2])
				save()
				apply(tree)
				show.call())
			row.add_child(b)
		box.add_child(row)
