extends Control
const K := 1.25
var g := {}
var img: ImageTexture
var wait := 0.0

func _ready() -> void:
	size = Vector2(200, 200)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 4)
	var i := Image.create(80, 80, false, Image.FORMAT_RGB8)
	for x in 80:
		for y in 80:
			var p := Vector2(x * 2.8 - 110.6, y * 2.8 - 110.6)
			var h: float = g.terrain.get_height(p.x, p.y)
			var c := Color(0.25,0.42,0.18) if h < 4.0 else Color(0.45,0.42,0.36)
			if h < 0.6: c = Color(0.75,0.66,0.44)
			if h < 0.05 or p.distance_to(g.map.LAKE) < 9.0 or g.map.river_info(p).x < 2.6: c = Color(0.08,0.25,0.36)
			i.set_pixel(x, y, c)
	img = ImageTexture.create_from_image(i)

func dot(at: Vector2, s: float, c: Color) -> void:
	draw_rect(Rect2(at - Vector2(s, s) / 2, Vector2(s, s)), c)

func _draw() -> void:
	var h := size / 2
	var pts := PackedVector2Array([h + Vector2(0, -100), h + Vector2(100, 0), h + Vector2(0, 100), h + Vector2(-100, 0)])
	draw_colored_polygon(pts, Color(0.04,0.13,0.2,0.95))
	draw_set_transform(size / 2, PI / 4, Vector2(K, K))
	draw_texture_rect(img, Rect2(-56, -56, 112, 112), false, Color.WHITE)
	if g.has("fog"):
		draw_texture_rect(g.fog.tex, Rect2(-56, -56, 112, 112), false)
	for u in g.army.list:
		if u.item.get("hidden", false):
			continue
		dot(u.p2() * 0.5, 4.0 if u.type == "bangunan" else 2.5, Color.RED if u.team else Color.GREEN)
	for u in g.eco.units:
		dot(Vector2(u.position.x, u.position.z) * 0.5, 2.0, Color.WHITE)
	draw_arc(Vector2(g.camera.target.x, g.camera.target.z) * 0.5, 7.0, 0, TAU, 16, Color.WHITE, 1.0)
	draw_set_transform(Vector2.ZERO)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.82,0.63,0.25), 3.0)

func _process(d: float) -> void:
	wait -= d
	if wait <= 0.0:
		wait = 0.25
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		var p: Vector2 = (e.position - size / 2).rotated(-PI / 4) / (K * 0.5)
		g.camera.focus_on(Vector3(p.x, 1, p.y))
		accept_event()
