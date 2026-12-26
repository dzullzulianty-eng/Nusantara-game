# Kabut perang: gelap = belum dijelajahi, redup = pernah dilihat, terang = terlihat
extends Node3D
const Soldier = preload("res://scripts/military/soldier.gd")
const N := 112 # 1 sel = 2 x 2 petak
const DARK := 235
const DIM := 125
var g := {}
var data := PackedByteArray()
var lit: Array[int] = []
var image: Image
var tex: ImageTexture
var wait := 0.0

func _ready() -> void:
	data.resize(N * N * 2)
	for i in N * N:
		data[i * 2 + 1] = DARK
	image = Image.create_from_data(N, N, false, Image.FORMAT_LA8, data)
	tex = ImageTexture.create_from_image(image)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fog.gdshader")
	m.set_shader_parameter("fow", tex)
	m.render_priority = 100
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = m
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	g.kingdom.fog = self
	refresh()

func _index(p: Vector2) -> int:
	var c := Vector2i(((p + Vector2(112, 112)) / 2.0).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))
	return (c.y * N + c.x) * 2 + 1

func visible_at(p: Vector2) -> bool:
	return data[_index(p)] == 0

func explored(p: Vector2) -> bool:
	return data[_index(p)] < DARK

func _stamp(p: Vector2, sight: float) -> void:
	var c := (p + Vector2(112, 112)) / 2.0
	var r := sight / 2.0
	for y in range(maxi(0, int(c.y - r)), mini(N, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(N, int(c.x + r) + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_squared_to(c) <= r * r:
				var i := (y * N + x) * 2 + 1
				if data[i] != 0:
					data[i] = 0
					lit.append(i)

func refresh() -> void:
	for i in lit:
		data[i] = DIM
	lit.clear()
	_stamp(Vector2(g.eco.store.x, g.eco.store.z), 22.0)
	for u in g.eco.units:
		_stamp(Vector2(u.position.x, u.position.z), 11.0)
	for u in g.army.list:
		if u.team == 0:
			var sight: float = 16.0 if u.type == "bangunan" else Soldier.T[u.type][6] + 2.0
			_stamp(u.p2(), sight)
	image.set_data(N, N, false, Image.FORMAT_LA8, data)
	tex.update(image)
	_hide_enemies()

# pasukan musuh hanya tampak saat terlihat; bangunannya tetap tampak setelah ditemukan
func _hide_enemies() -> void:
	for u in g.army.list:
		if u.team == 1 and u.type != "bangunan":
			var seen := visible_at(u.p2())
			u.body.visible = seen
			u.bar.visible = seen and u.hp < u.max_hp
			u.item.hidden = not seen
	var ai = get_tree().get_first_node_in_group("musuh")
	if ai:
		for u in ai.units:
			u.visible = visible_at(Vector2(u.position.x, u.position.z))
		for d in ai.sites:
			var found := explored(Vector2(d.pos.x, d.pos.z))
			d.node.visible = found
			if d.has("s"):
				d.s.item.hidden = not found

func _process(d: float) -> void:
	wait -= d
	if wait <= 0.0:
		wait = 0.3
		refresh()
